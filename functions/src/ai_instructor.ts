import { FieldValue } from "firebase-admin/firestore";
import { defineSecret } from "firebase-functions/params";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { db } from "./firebase";
import { getWarsawDateKey, requireAuthUid, sanitizeText } from "./utils";

const geminiApiKey = defineSecret("GEMINI_API_KEY");

const DAILY_AI_LIMIT = 40;
const MAX_PROMPT_LENGTH = 2000;
const GEMINI_ENDPOINT =
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent";

interface AiQuestionContextInput {
  questionId?: unknown;
  questionText?: unknown;
  correctAnswer?: unknown;
  userAnswer?: unknown;
  points?: unknown;
  thematicCategory?: unknown;
  explanationPl?: unknown;
  licenseCode?: unknown;
  options?: unknown;
}

interface AiHistoryMessageInput {
  isUser?: unknown;
  text?: unknown;
}

interface AskAiInstructorRequestData {
  prompt?: unknown;
  languageCode?: unknown;
  quickPrompt?: unknown;
  context?: unknown;
  history?: unknown;
}

function resolveLanguageName(languageCode: string): string {
  switch (languageCode.toLowerCase()) {
    case "en":
      return "English";
    case "de":
      return "German";
    case "uk":
    case "ua":
      return "Ukrainian";
    case "pl":
    default:
      return "Polish";
  }
}

function resolveQuickPromptInstruction(quickPrompt: string): string {
  switch (quickPrompt) {
    case "simpleExplanation":
      return "Skup się na bardzo prostym, życiowym wytłumaczeniu, dlaczego ta odpowiedź jest poprawna.";
    case "trafficCodeArticle":
      return "Wskaż konkretne artykuły Ustawy Prawo o ruchu drogowym (PRD) lub paragrafy Rozporządzenia w sprawie znaków i sygnałów drogowych oraz krótko je omów.";
    case "examTrapsAdvice":
      return "Wskaż typowe pułapki egzaminacyjne WORD, mylone znaki i na co uważać w podobnych pytaniach.";
    default:
      return "Odpowiedz precyzyjnie na pytanie kursanta w oparciu o powyższy kontekst.";
  }
}

function extractGeminiReplyText(rawJson: unknown): string {
  if (typeof rawJson !== "object" || rawJson === null) {
    throw new HttpsError(
      "unavailable",
      "Nieprawidłowa odpowiedź z Gemini API."
    );
  }
  const candidates = (rawJson as { candidates?: unknown }).candidates;
  if (!Array.isArray(candidates) || candidates.length === 0) {
    throw new HttpsError("unavailable", "Brak odpowiedzi z Gemini API.");
  }
  const first = candidates[0] as { content?: { parts?: unknown } } | undefined;
  const parts = first?.content?.parts;
  if (!Array.isArray(parts) || parts.length === 0) {
    throw new HttpsError("unavailable", "Pusta struktura odpowiedzi Gemini API.");
  }
  const joined = parts
    .map((part) => {
      if (typeof part === "object" && part !== null && "text" in part) {
        const text = (part as { text?: unknown }).text;
        return typeof text === "string" ? text : "";
      }
      return "";
    })
    .filter((text) => text.trim().length > 0)
    .join("\n")
    .trim();

  if (!joined) {
    throw new HttpsError("unavailable", "Pusty tekst odpowiedzi Gemini API.");
  }
  return joined;
}

/**
 * Serwerowe proxy Gemini API dla AI Instruktora WORD z dziennym limitem 40 zapytań.
 */
export const askAiInstructor = onCall(
  { secrets: [geminiApiKey], timeoutSeconds: 30 },
  async (request) => {
    const uid = requireAuthUid(request);

    const data = (request.data ?? {}) as AskAiInstructorRequestData;
    const prompt = typeof data.prompt === "string" ? data.prompt.trim() : "";
    if (!prompt) {
      throw new HttpsError(
        "invalid-argument",
        "Pytanie do AI nie może być puste."
      );
    }
    if (prompt.length > MAX_PROMPT_LENGTH) {
      throw new HttpsError(
        "invalid-argument",
        `Zapytanie przekracza maksymalny limit ${MAX_PROMPT_LENGTH} znaków.`
      );
    }

    const now = new Date();
    const todayKey = getWarsawDateKey(now);
    const rateLimitRef = db.collection("ai_rate_limits").doc(uid);

    const newCount = await db.runTransaction(async (tx) => {
      const rateSnap = await tx.get(rateLimitRef);
      const rateData = rateSnap.exists ? rateSnap.data() : undefined;
      const currentCount =
        rateData?.dateKey === todayKey && typeof rateData?.count === "number"
          ? rateData.count
          : 0;

      if (currentCount >= DAILY_AI_LIMIT) {
        throw new HttpsError(
          "resource-exhausted",
          `Osiągnięto dzienny limit ${DAILY_AI_LIMIT} zapytań do AI Instruktora.`
        );
      }

      const updatedCount = currentCount + 1;
      tx.set(
        rateLimitRef,
        {
          uid,
          dateKey: todayKey,
          count: updatedCount,
          limit: DAILY_AI_LIMIT,
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
      return updatedCount;
    });

    const apiKey = geminiApiKey.value().trim();
    if (!apiKey) {
      throw new HttpsError(
        "failed-precondition",
        "Brak skonfigurowanego sekretu GEMINI_API_KEY po stronie serwera."
      );
    }

    const languageCode = sanitizeText(data.languageCode, 8) || "pl";
    const targetLanguageName = resolveLanguageName(languageCode);
    const quickPrompt = sanitizeText(data.quickPrompt, 64);
    const focusInstruction = resolveQuickPromptInstruction(quickPrompt);

    const ctx =
      typeof data.context === "object" && data.context !== null
        ? (data.context as AiQuestionContextInput)
        : {};
    const optionsList = Array.isArray(ctx.options)
      ? ctx.options
          .slice(0, 6)
          .map((opt) => `  * ${sanitizeText(opt, 300)}`)
          .join("\n")
      : "";

    const contextPrompt = [
      "KONTEKST PYTANIA EGZAMINACYJNEGO WORD:",
      `- ID pytania: ${ctx.questionId ?? "brak"}`,
      `- Kategoria prawa jazdy: ${sanitizeText(ctx.licenseCode, 16) || "B"}`,
      `- Waga punktowa: ${typeof ctx.points === "number" ? ctx.points : 2} pkt`,
      `- Dział tematyczny: ${sanitizeText(ctx.thematicCategory, 160) || "Ogólne"}`,
      `- Treść pytania: ${sanitizeText(ctx.questionText, 1000)}`,
      `- Warianty odpowiedzi:\n${optionsList}`,
      `- Poprawna odpowiedź: ${sanitizeText(ctx.correctAnswer, 300)}`,
      `- Odpowiedź kursanta: ${sanitizeText(ctx.userAnswer, 300) || "jeszcze nie wybrano"}`,
      `- Oficjalne wyjaśnienie z bazy CSV: ${sanitizeText(ctx.explanationPl, 1200) || "brak dodatkowego opisu"}`,
    ].join("\n");

    const rawHistory = Array.isArray(data.history) ? data.history.slice(-8) : [];
    const contents: Array<{ role: string; parts: Array<{ text: string }> }> = [];
    for (const item of rawHistory) {
      if (typeof item !== "object" || item === null) continue;
      const msg = item as AiHistoryMessageInput;
      const msgText = sanitizeText(msg.text, 1000);
      if (!msgText) continue;
      contents.push({
        role: msg.isUser === true ? "user" : "model",
        parts: [{ text: msgText }],
      });
    }
    contents.push({
      role: "user",
      parts: [{ text: `${focusInstruction}\n\nPytanie kursanta: ${prompt}` }],
    });

    const geminiPayload = {
      system_instruction: {
        parts: [
          {
            text:
              "Jesteś Wirtualnym AI Instruktorem WORD pomagającym zdać polski egzamin na prawo jazdy. " +
              `Odpowiadaj zwięźle, konkretnie i bez lania wody w języku: ${targetLanguageName}. ` +
              "Opieraj się wyłącznie na polskim Prawie o ruchu drogowym i Rozporządzeniu ws. znaków i sygnałów drogowych. " +
              "Możesz wyróżniać kluczowe zasady pogrubieniem **tekst**.\n\n" +
              contextPrompt,
          },
        ],
      },
      contents,
      generationConfig: {
        temperature: 0.35,
        maxOutputTokens: 700,
      },
    };

    const response = await fetch(GEMINI_ENDPOINT, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": apiKey,
      },
      body: JSON.stringify(geminiPayload),
      signal: AbortSignal.timeout(20000),
    });

    if (!response.ok) {
      throw new HttpsError(
        "unavailable",
        `Błąd komunikacji z Gemini API (HTTP ${response.status}).`
      );
    }

    const responseJson = (await response.json()) as unknown;
    const replyText = extractGeminiReplyText(responseJson);

    return {
      text: replyText,
      model: "gemini-2.5-flash",
      remainingDailyQuota: Math.max(0, DAILY_AI_LIMIT - newCount),
    };
  }
);
