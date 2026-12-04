import { createHash, randomBytes, timingSafeEqual } from "node:crypto";
import { Timestamp } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/v2/https";

export const VALID_LICENSE_CATEGORIES = new Set([
  "A",
  "A1",
  "A2",
  "AM",
  "B",
  "B+E",
  "C",
  "C+E",
  "D",
  "T",
]);

const CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // 32 chars -> zero modulo bias with (byte & 31)
const NIP_WEIGHTS = [6, 5, 7, 2, 3, 4, 5, 6, 7] as const;

export function requireAuthUid(request: CallableRequest<unknown>): string {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError(
      "unauthenticated",
      "Wymagane jest uwierzytelnione konto przed wykonaniem tej operacji."
    );
  }
  return uid;
}

export function requireNonAnonymousAuth(
  request: CallableRequest<unknown>
): string {
  const uid = requireAuthUid(request);
  const firebaseClaim = request.auth?.token?.firebase as
    | { sign_in_provider?: unknown }
    | undefined;
  if (firebaseClaim?.sign_in_provider === "anonymous") {
    throw new HttpsError(
      "permission-denied",
      "Ta operacja wymaga stałego konta (logowanie anonimowe jest niedozwolone)."
    );
  }
  return uid;
}

export function sanitizeText(value: unknown, maxLen: number): string {
  if (typeof value !== "string") {
    return "";
  }
  return value.trim().slice(0, maxLen);
}

export function sanitizeSingleLine(value: unknown, maxLen: number): string {
  if (typeof value !== "string") {
    return "";
  }
  return value
    .replace(/[\r\n\t]+/g, " ")
    .replace(/\s{2,}/g, " ")
    .trim()
    .slice(0, maxLen);
}

export function sanitizeOptionalHttpUrl(
  value: unknown,
  fieldLabel: string,
  maxLen = 512
): string {
  const raw = sanitizeSingleLine(value, maxLen);
  if (!raw) {
    return "";
  }
  let parsed: URL;
  try {
    parsed = new URL(raw);
  } catch {
    throw new HttpsError(
      "invalid-argument",
      `Pole ${fieldLabel} musi być prawidłowym adresem URL (https://...).`
    );
  }
  if (parsed.protocol !== "https:" && parsed.protocol !== "http:") {
    throw new HttpsError(
      "invalid-argument",
      `Pole ${fieldLabel} musi używać protokołu https:// lub http://.`
    );
  }
  return parsed.toString().slice(0, maxLen);
}

export function sanitizeOptionalEmail(value: unknown, maxLen = 254): string {
  const raw = sanitizeSingleLine(value, maxLen).toLowerCase();
  if (!raw) {
    return "";
  }
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(raw)) {
    throw new HttpsError(
      "invalid-argument",
      "Podano nieprawidłowy format adresu e-mail."
    );
  }
  return raw;
}

export function normalizeSchoolCode(
  rawCode: unknown,
  fallbackSeed = "OSK"
): string {
  const cleaned = sanitizeSingleLine(rawCode, 32)
    .toUpperCase()
    .replace(/[^A-Z0-9-]+/g, "-")
    .replace(/-{2,}/g, "-")
    .replace(/^-|-$/g, "");
  if (cleaned.length >= 3) {
    return cleaned;
  }
  const seedCleaned = fallbackSeed
    .toUpperCase()
    .replace(/[^A-Z0-9]+/g, "")
    .slice(0, 6);
  const prefix = seedCleaned.length >= 2 ? seedCleaned : "OSK";
  const suffix = randomBytes(2).toString("hex").toUpperCase();
  return `${prefix}-${suffix}`;
}

export function isValidPolishNip(rawNip: unknown): {
  valid: boolean;
  normalized: string;
} {
  if (typeof rawNip !== "string") {
    return { valid: false, normalized: "" };
  }
  const normalized = rawNip.replace(/[\s-]+/g, "").trim();
  if (!/^\d{10}$/.test(normalized) || /^0{10}$/.test(normalized)) {
    return { valid: false, normalized };
  }

  let checksumSum = 0;
  for (let i = 0; i < 9; i++) {
    checksumSum += Number(normalized[i]) * NIP_WEIGHTS[i];
  }
  const expectedDigit = checksumSum % 11;
  const actualDigit = Number(normalized[9]);
  const valid = expectedDigit !== 10 && expectedDigit === actualDigit;
  return { valid, normalized };
}

export function requireValidPolishNip(rawNip: unknown): string {
  const result = isValidPolishNip(rawNip);
  if (!result.valid) {
    throw new HttpsError(
      "invalid-argument",
      "Nieprawidłowy numer NIP (wymagane 10 cyfr z poprawną sumą kontrolną)."
    );
  }
  return result.normalized;
}

export function sha256Hex(input: string): string {
  return createHash("sha256").update(input, "utf8").digest("hex");
}

export function hashPinWithSalt(pin: string, salt: string): string {
  return sha256Hex(`${salt}:${pin}`);
}

export function verifySha256HexTimingSafe(
  candidateHex: string,
  expectedHex: string
): boolean {
  if (
    !/^[a-f0-9]{64}$/i.test(candidateHex) ||
    !/^[a-f0-9]{64}$/i.test(expectedHex)
  ) {
    return false;
  }
  const candidateBuf = Buffer.from(candidateHex.toLowerCase(), "hex");
  const expectedBuf = Buffer.from(expectedHex.toLowerCase(), "hex");
  if (candidateBuf.length !== expectedBuf.length || candidateBuf.length !== 32) {
    return false;
  }
  return timingSafeEqual(candidateBuf, expectedBuf);
}

export function verifyPinTimingSafe(
  pin: string,
  salt: string,
  expectedHashHex: string
): boolean {
  const candidateHex = hashPinWithSalt(pin, salt);
  return verifySha256HexTimingSafe(candidateHex, expectedHashHex);
}

export function generateSecureGroupedCode(
  groups: number,
  groupLength: number,
  separator = "-"
): string {
  const totalChars = groups * groupLength;
  const bytes = randomBytes(totalChars);
  const parts: string[] = [];
  for (let g = 0; g < groups; g++) {
    let chunk = "";
    for (let i = 0; i < groupLength; i++) {
      const byte = bytes[g * groupLength + i];
      chunk += CODE_ALPHABET[byte & 31];
    }
    parts.push(chunk);
  }
  return parts.join(separator);
}

export function normalizeVoucherCode(rawCode: string): string {
  const withoutBranding = rawCode.includes("~")
    ? rawCode.slice(0, rawCode.indexOf("~"))
    : rawCode;
  return withoutBranding
    .trim()
    .toUpperCase()
    .replace(/[^A-Z0-9-]/g, "")
    .replace(/-{2,}/g, "-");
}

export function parseDateValue(value: unknown): Date | null {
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
  if (
    typeof value === "object" &&
    value !== null &&
    ("_seconds" in value || "seconds" in value)
  ) {
    const candidate = value as { _seconds?: unknown; seconds?: unknown };
    const sec =
      typeof candidate._seconds === "number"
        ? candidate._seconds
        : typeof candidate.seconds === "number"
          ? candidate.seconds
          : null;
    if (sec !== null && Number.isFinite(sec)) {
      return new Date(sec * 1000);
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

export function getWarsawDateKey(now: Date): string {
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: "Europe/Warsaw",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(now);
}

export function resolveLicenseCategory(
  rawCategory: unknown,
  fallback = "B"
): string {
  const normalized = sanitizeSingleLine(rawCategory, 8).toUpperCase();
  if (!normalized) {
    return fallback;
  }
  if (!VALID_LICENSE_CATEGORIES.has(normalized)) {
    throw new HttpsError(
      "invalid-argument",
      `Nieobsługiwana kategoria prawa jazdy: ${normalized}.`
    );
  }
  return normalized;
}
