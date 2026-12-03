import { createHash } from "node:crypto";
import { initializeApp } from "firebase-admin/app";
import { FieldValue, Timestamp, getFirestore } from "firebase-admin/firestore";
import { defineSecret } from "firebase-functions/params";
import { HttpsError, onCall } from "firebase-functions/v2/https";

initializeApp();

const db = getFirestore();
const geminiApiKey = defineSecret("GEMINI_API_KEY");

const DAILY_AI_LIMIT = 40;
const MAX_PROMPT_LENGTH = 2000;
const GEMINI_ENDPOINT =
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent";

interface RedeemVoucherRequestData {
  code?: unknown;
  studentFullName?: unknown;
  pkkNumber?: unknown;
}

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

function parseDateValue(value: unknown): Date | null {
  if (value === null || value === undefined) {
    return null;
  }
  if (value instanceof Timestamp) {
    return value.toDate();
  }
  if (typeof value === "object" && value !== null && "toDate" in value) {
    const candidate = value as { toDate?: unknown };
    if (typeof candidate.toDate === "function") {
      return (candidate.toDate as () => Date)();
    }
  }
  if (typeof value === "string") {
    const parsed = new Date(value);
    return Number.isNaN(parsed.getTime()) ? null : parsed;
  }
  if (typeof value === "number" && Number.isFinite(value)) {
    const parsed = new Date(value);
    return Number.isNaN(parsed.getTime()) ? null : parsed;
  }
  return null;
}

function normalizeVoucherCode(rawCode: string): string {
  const withoutBranding = rawCode.includes("~")
    ? rawCode.slice(0, rawCode.indexOf("~"))
    : rawCode;
  return withoutBranding
    .trim()
    .toUpperCase()
    .replace(/[^A-Z0-9-]/g, "")
    .replace(/-{2,}/g, "-");
}

function getWarsawDateKey(now: Date): string {
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: "Europe/Warsaw",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(now);
}

function sanitizeText(value: unknown, maxLen: number): string {
  if (typeof value !== "string") {
    return "";
  }
  return value.trim().slice(0, maxLen);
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
    throw new HttpsError("unavailable", "Nieprawidłowa odpowiedź z Gemini API.");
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
 * Jednorazowa, transakcyjna realizacja vouchera OSK po stronie serwera.
 */
export const redeemOskVoucher = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError(
      "unauthenticated",
      "Wymagane jest zalogowanie do konta przed aktywacją kodu OSK."
    );
  }

  const data = (request.data ?? {}) as RedeemVoucherRequestData;
  const rawCode = typeof data.code === "string" ? data.code : "";
  const normalizedCode = normalizeVoucherCode(rawCode);
  if (normalizedCode.length < 8 || normalizedCode.length > 64) {
    throw new HttpsError(
      "invalid-argument",
      "Nieprawidłowy format kodu aktywacyjnego OSK."
    );
  }

  const studentFullName = sanitizeText(data.studentFullName, 120);
  const rawPkk =
    typeof data.pkkNumber === "string"
      ? data.pkkNumber.replace(/[\s-]/g, "").trim()
      : "";
  if (rawPkk.length > 0 && !/^\d{20}$/.test(rawPkk)) {
    throw new HttpsError(
      "invalid-argument",
      "Numer PKK musi składać się z dokładnie 20 cyfr."
    );
  }

  const codeHash = createHash("sha256")
    .update(normalizedCode, "utf8")
    .digest("hex");

  return db.runTransaction(async (tx) => {
    const voucherQuery = db
      .collectionGroup("vouchers")
      .where("codeHash", "==", codeHash)
      .limit(1);
    const voucherQuerySnap = await tx.get(voucherQuery);

    if (voucherQuerySnap.empty) {
      throw new HttpsError(
        "not-found",
        "Nie znaleziono takiego kodu OSK w bazie szkoły jazdy."
      );
    }

    const voucherDoc = voucherQuerySnap.docs[0];
    const voucherRef = voucherDoc.ref;
    const voucherData = voucherDoc.data();
    const schoolRef = voucherRef.parent.parent;

    if (!schoolRef) {
      throw new HttpsError(
        "failed-precondition",
        "Voucher nie jest powiązany z żadną szkołą OSK."
      );
    }

    const schoolId = schoolRef.id;

    if (voucherData.status === "redeemed") {
      throw new HttpsError(
        "already-exists",
        "Ten kod OSK został już wykorzystany."
      );
    }

    if (voucherData.status !== "unused") {
      throw new HttpsError(
        "failed-precondition",
        "Ten kod OSK został unieważniony lub jest nieaktywny."
      );
    }

    const now = new Date();
    const voucherExpiry = parseDateValue(
      voucherData.expiresAt ?? voucherData.validUntil
    );
    if (voucherExpiry !== null && voucherExpiry.getTime() <= now.getTime()) {
      throw new HttpsError(
        "failed-precondition",
        "Ten kod OSK stracił ważność."
      );
    }

    const memberRef = schoolRef.collection("members").doc(uid);
    const [schoolSnap, memberSnap] = await Promise.all([
      tx.get(schoolRef),
      tx.get(memberRef),
    ]);

    const schoolData = schoolSnap.exists ? schoolSnap.data() : undefined;
    const schoolName =
      sanitizeText(voucherData.schoolName, 160) ||
      sanitizeText(schoolData?.schoolName, 160) ||
      `OSK ${schoolId}`;

    const rawCategory = sanitizeText(voucherData.licenseCategory, 8).toUpperCase();
    const licenseCategory = rawCategory || "B";

    const rawDuration = voucherData.durationDays;
    const durationDays =
      typeof rawDuration === "number" &&
      Number.isFinite(rawDuration) &&
      rawDuration > 0
        ? Math.min(Math.round(rawDuration), 1095)
        : 90;

    const proExpiresAt = new Date(
      now.getTime() + durationDays * 24 * 60 * 60 * 1000
    );
    const expiresAtIso = proExpiresAt.toISOString();

    tx.update(voucherRef, {
      status: "redeemed",
      redeemedByUid: uid,
      redeemedAt: FieldValue.serverTimestamp(),
      ...(studentFullName ? { redeemedStudentName: studentFullName } : {}),
      ...(rawPkk ? { redeemedPkkNumber: rawPkk } : {}),
    });

    const existingMember = memberSnap.exists ? memberSnap.data() : undefined;
    const existingRole =
      typeof existingMember?.role === "string" ? existingMember.role : null;
    const resolvedRole =
      existingRole === "owner" || existingRole === "instructor"
        ? existingRole
        : "student";

    const authEmail =
      typeof request.auth?.token?.email === "string"
        ? request.auth.token.email.trim().slice(0, 254)
        : "";

    const memberPayload: Record<string, unknown> = {
      uid,
      role: resolvedRole,
      active: true,
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (!memberSnap.exists) {
      memberPayload.createdAt = FieldValue.serverTimestamp();
    }
    if (studentFullName) {
      memberPayload.displayName = studentFullName;
    }
    if (authEmail.length >= 5) {
      memberPayload.email = authEmail;
    }

    tx.set(memberRef, memberPayload, { merge: true });

    if (
      schoolSnap.exists &&
      typeof schoolData?.availableVouchersCount === "number" &&
      schoolData.availableVouchersCount > 0
    ) {
      tx.update(schoolRef, {
        availableVouchersCount: FieldValue.increment(-1),
        updatedAt: FieldValue.serverTimestamp(),
      });
    }

    return {
      schoolId,
      schoolName,
      licenseCategory,
      durationDays,
      expiresAtIso,
    };
  });
});

/**
 * Serwerowe proxy Gemini API dla AI Instruktora WORD z dziennym limitem 40 zapytań.
 */
export const askAiInstructor = onCall(
  { secrets: [geminiApiKey], timeoutSeconds: 30 },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError(
        "unauthenticated",
        "Wymagane jest zalogowanie do korzystania z AI Instruktora."
      );
    }

    const data = (request.data ?? {}) as AskAiInstructorRequestData;
    const prompt = typeof data.prompt === "string" ? data.prompt.trim() : "";
    if (!prompt) {
      throw new HttpsError("invalid-argument", "Pytanie do AI nie może być puste.");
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
