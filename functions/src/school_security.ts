import { randomBytes } from "node:crypto";
import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { db } from "./firebase";
import {
  hashPinWithSalt,
  normalizeSchoolCode,
  parseDateValue,
  requireAuthUid,
  requireNonAnonymousAuth,
  requireValidPolishNip,
  sanitizeOptionalEmail,
  sanitizeOptionalHttpUrl,
  sanitizeSingleLine,
  verifyPinTimingSafe,
} from "./utils";

const DEFAULT_ACCENT_COLOR_HEX = 0xff2563eb;
const MAX_PIN_ATTEMPTS = 5;
const PIN_LOCKOUT_MS = 15 * 60 * 1000;

interface RegisterOskSchoolOwnerRequestData {
  schoolId?: unknown;
  schoolCode?: unknown;
  schoolName?: unknown;
  registryNumber?: unknown;
  nip?: unknown;
  city?: unknown;
  address?: unknown;
  phone?: unknown;
  email?: unknown;
  leadInstructorName?: unknown;
  wordCenterName?: unknown;
  websiteUrl?: unknown;
  logoUrl?: unknown;
  googleMapsReviewUrl?: unknown;
  referralBonusText?: unknown;
  accentColorHex?: unknown;
  kioskPin?: unknown;
}

interface VerifySchoolPinRequestData {
  schoolId?: unknown;
  pin?: unknown;
}

function parseAccentColor(value: unknown): number {
  if (typeof value === "number" && Number.isInteger(value)) {
    return value >>> 0;
  }
  return DEFAULT_ACCENT_COLOR_HEX;
}

function requireValidFourDigitPin(value: unknown): string {
  const pin = typeof value === "string" ? value.trim() : "";
  if (!/^\d{4}$/.test(pin)) {
    throw new HttpsError(
      "invalid-argument",
      "PIN stanowiska Kiosk musi składać się z dokładnie 4 cyfr."
    );
  }
  return pin;
}

/**
 * Rejestracja właściciela OSK i atomowe utworzenie szkoły, publicznego brandingu,
 * posolonego PIN-u Kiosku (`settings/security`) oraz członkostwa `owner`.
 */
export const registerOskSchoolOwner = onCall(async (request) => {
  const uid = requireNonAnonymousAuth(request);
  const data = (request.data ?? {}) as RegisterOskSchoolOwnerRequestData;

  const schoolName = sanitizeSingleLine(data.schoolName, 160);
  if (schoolName.length < 2) {
    throw new HttpsError(
      "invalid-argument",
      "Nazwa szkoły OSK musi zawierać co najmniej 2 znaki."
    );
  }

  const registryNumber = sanitizeSingleLine(data.registryNumber, 64);
  if (registryNumber.length < 2) {
    throw new HttpsError(
      "invalid-argument",
      "Numer ewidencyjny OSK ze Starostwa jest wymagany."
    );
  }

  const nip = requireValidPolishNip(data.nip);

  const city = sanitizeSingleLine(data.city, 80);
  if (city.length < 2) {
    throw new HttpsError("invalid-argument", "Miasto siedziby OSK jest wymagane.");
  }

  const address = sanitizeSingleLine(data.address, 200);
  if (address.length < 3) {
    throw new HttpsError(
      "invalid-argument",
      "Adres siedziby OSK jest wymagany."
    );
  }

  const kioskPin = requireValidFourDigitPin(data.kioskPin);

  const rawSchoolId = sanitizeSingleLine(data.schoolId, 64);
  if (rawSchoolId && !/^[a-zA-Z0-9_-]{4,64}$/.test(rawSchoolId)) {
    throw new HttpsError(
      "invalid-argument",
      "Nieprawidłowy format identyfikatora schoolId."
    );
  }

  const authEmail = sanitizeOptionalEmail(request.auth?.token?.email);
  const email = sanitizeOptionalEmail(data.email) || authEmail;
  const phone = sanitizeSingleLine(data.phone, 32);
  const tokenName = sanitizeSingleLine(request.auth?.token?.name, 120);
  const leadInstructorName =
    sanitizeSingleLine(data.leadInstructorName, 120) ||
    tokenName ||
    email ||
    "Właściciel OSK";
  const wordCenterName = sanitizeSingleLine(data.wordCenterName, 120);
  const websiteUrl = sanitizeOptionalHttpUrl(data.websiteUrl, "websiteUrl");
  const logoUrl = sanitizeOptionalHttpUrl(data.logoUrl, "logoUrl");
  const googleMapsReviewUrl = sanitizeOptionalHttpUrl(
    data.googleMapsReviewUrl,
    "googleMapsReviewUrl"
  );
  const referralBonusText = sanitizeSingleLine(data.referralBonusText, 240);
  const accentColorHex = parseAccentColor(data.accentColorHex);

  const explicitSchoolCode = sanitizeSingleLine(data.schoolCode, 32);
  let resolvedSchoolCode = normalizeSchoolCode(
    explicitSchoolCode,
    `${city}${schoolName}`
  );

  const pinSalt = randomBytes(16).toString("hex");
  const kioskPinSha256 = hashPinWithSalt(kioskPin, pinSalt);

  return db.runTransaction(async (tx) => {
    const schoolRef = rawSchoolId
      ? db.collection("schools").doc(rawSchoolId)
      : db.collection("schools").doc();
    const schoolId = schoolRef.id;
    const memberRef = schoolRef.collection("members").doc(uid);
    const brandingRef = schoolRef.collection("public").doc("branding");
    const securityRef = schoolRef.collection("settings").doc("security");

    const [schoolSnap, memberSnap, securitySnap, codeCollisionSnap] =
      await Promise.all([
        tx.get(schoolRef),
        tx.get(memberRef),
        tx.get(securityRef),
        tx.get(
          db
            .collection("schools")
            .where("schoolCode", "==", resolvedSchoolCode)
            .limit(1)
        ),
      ]);

    if (schoolSnap.exists) {
      const memberData = memberSnap.exists ? memberSnap.data() : undefined;
      const isExistingOwner =
        memberSnap.exists &&
        memberData?.active === true &&
        memberData?.role === "owner";
      if (!isExistingOwner) {
        throw new HttpsError(
          "already-exists",
          "Szkoła o podanym identyfikatorze już istnieje."
        );
      }
      if (securitySnap.exists && securitySnap.data()?.pinConfigured === true) {
        throw new HttpsError(
          "already-exists",
          "Szkoła została już skonfigurowana."
        );
      }
    }

    if (
      !codeCollisionSnap.empty &&
      codeCollisionSnap.docs[0].id !== schoolId
    ) {
      if (explicitSchoolCode) {
        throw new HttpsError(
          "already-exists",
          `Kod szkoły ${resolvedSchoolCode} jest już zajęty.`
        );
      }
      resolvedSchoolCode = `${resolvedSchoolCode}-${randomBytes(2)
        .toString("hex")
        .toUpperCase()}`;
    }

    const existingSchool = schoolSnap.exists ? schoolSnap.data() : undefined;
    const availableVouchersCount =
      typeof existingSchool?.availableVouchersCount === "number"
        ? existingSchool.availableVouchersCount
        : 0;
    const totalVouchersPool =
      typeof existingSchool?.totalVouchersPool === "number"
        ? existingSchool.totalVouchersPool
        : 0;
    const b2bPlan =
      typeof existingSchool?.b2bPlan === "string" && existingSchool.b2bPlan
        ? existingSchool.b2bPlan
        : "starter";

    tx.set(
      schoolRef,
      {
        schoolId,
        schoolCode: resolvedSchoolCode,
        schoolName,
        registryNumber,
        nip,
        city,
        address,
        leadInstructorName,
        wordCenterName,
        accentColorHex,
        b2bPlan,
        availableVouchersCount,
        totalVouchersPool,
        ...(email ? { billingEmail: email } : {}),
        ...(schoolSnap.exists ? {} : { createdAt: FieldValue.serverTimestamp() }),
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    tx.set(
      brandingRef,
      {
        schoolId,
        schoolCode: resolvedSchoolCode,
        schoolName,
        city,
        phone,
        email,
        websiteUrl,
        logoUrl,
        accentColorHex,
        googleMapsReviewUrl,
        referralBonusText,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    tx.set(securityRef, {
      kioskPinSha256,
      pinSalt,
      pinConfigured: true,
      failedAttempts: 0,
      lastFailedAt: null,
      lockedUntil: null,
      updatedByUid: uid,
      updatedAt: FieldValue.serverTimestamp(),
    });

    tx.set(
      memberRef,
      {
        uid,
        role: "owner",
        assignedInstructorId: null,
        active: true,
        displayName: leadInstructorName,
        ...(email ? { email } : {}),
        ...(memberSnap.exists ? {} : { createdAt: FieldValue.serverTimestamp() }),
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    return {
      schoolId,
      schoolCode: resolvedSchoolCode,
      schoolName,
      pinConfigured: true,
    };
  });
});

type PinTxOutcome =
  | { kind: "verified" }
  | {
      kind: "locked";
      retryAfterSeconds: number;
      lockedUntilIso: string;
    }
  | {
      kind: "invalid";
      remainingAttempts: number;
      locked: boolean;
      lockedUntilIso: string | null;
      retryAfterSeconds: number;
    };

/**
 * Bezpieczna weryfikacja 4-cyfrowego PIN-u Kiosku z `crypto.timingSafeEqual`
 * oraz ochroną brute-force (maks. 5 błędnych prób / 15 minut).
 */
export const verifySchoolPin = onCall(async (request) => {
  const uid = requireAuthUid(request);
  const data = (request.data ?? {}) as VerifySchoolPinRequestData;

  const schoolId = sanitizeSingleLine(data.schoolId, 128);
  if (!schoolId) {
    throw new HttpsError("invalid-argument", "Wymagany identyfikator szkoły.");
  }

  const pin = requireValidFourDigitPin(data.pin);

  const outcome = await db.runTransaction<PinTxOutcome>(async (tx) => {
    const schoolRef = db.collection("schools").doc(schoolId);
    const memberRef = schoolRef.collection("members").doc(uid);
    const securityRef = schoolRef.collection("settings").doc("security");

    const [memberSnap, securitySnap] = await Promise.all([
      tx.get(memberRef),
      tx.get(securityRef),
    ]);

    if (!memberSnap.exists || memberSnap.data()?.active !== true) {
      throw new HttpsError(
        "permission-denied",
        "Brak aktywnego członkostwa w tej szkole OSK."
      );
    }

    if (!securitySnap.exists) {
      throw new HttpsError(
        "failed-precondition",
        "PIN Kiosku nie został jeszcze skonfigurowany dla tej szkoły."
      );
    }

    const security = securitySnap.data() ?? {};
    const pinConfigured = security.pinConfigured === true;
    const pinSalt = typeof security.pinSalt === "string" ? security.pinSalt : "";
    const expectedHash =
      typeof security.kioskPinSha256 === "string"
        ? security.kioskPinSha256
        : "";

    if (!pinConfigured || !pinSalt || !expectedHash) {
      throw new HttpsError(
        "failed-precondition",
        "PIN Kiosku nie został jeszcze skonfigurowany dla tej szkoły."
      );
    }

    const now = new Date();
    const lockedUntil = parseDateValue(security.lockedUntil);
    if (lockedUntil !== null && lockedUntil.getTime() > now.getTime()) {
      const retryAfterSeconds = Math.max(
        1,
        Math.ceil((lockedUntil.getTime() - now.getTime()) / 1000)
      );
      return {
        kind: "locked",
        retryAfterSeconds,
        lockedUntilIso: lockedUntil.toISOString(),
      };
    }

    const lastFailedAt = parseDateValue(security.lastFailedAt);
    const windowExpired =
      (lockedUntil !== null && lockedUntil.getTime() <= now.getTime()) ||
      (lastFailedAt !== null &&
        now.getTime() - lastFailedAt.getTime() >= PIN_LOCKOUT_MS);

    const currentFailures =
      !windowExpired && typeof security.failedAttempts === "number"
        ? Math.max(0, Math.floor(security.failedAttempts))
        : 0;

    if (verifyPinTimingSafe(pin, pinSalt, expectedHash)) {
      tx.update(securityRef, {
        failedAttempts: 0,
        lastFailedAt: null,
        lockedUntil: null,
        updatedAt: FieldValue.serverTimestamp(),
      });
      return { kind: "verified" };
    }

    const nextFailures = currentFailures + 1;
    const isNowLocked = nextFailures >= MAX_PIN_ATTEMPTS;
    const nextLockedUntil = isNowLocked
      ? new Date(now.getTime() + PIN_LOCKOUT_MS)
      : null;

    tx.update(securityRef, {
      failedAttempts: nextFailures,
      lastFailedAt: FieldValue.serverTimestamp(),
      lockedUntil: nextLockedUntil
        ? Timestamp.fromDate(nextLockedUntil)
        : null,
      updatedAt: FieldValue.serverTimestamp(),
    });

    return {
      kind: "invalid",
      remainingAttempts: Math.max(0, MAX_PIN_ATTEMPTS - nextFailures),
      locked: isNowLocked,
      lockedUntilIso: nextLockedUntil ? nextLockedUntil.toISOString() : null,
      retryAfterSeconds: isNowLocked ? Math.ceil(PIN_LOCKOUT_MS / 1000) : 0,
    };
  });

  if (outcome.kind === "locked") {
    throw new HttpsError(
      "resource-exhausted",
      `Zbyt wiele błędnych prób PIN. Stanowisko zablokowane na ${Math.ceil(
        outcome.retryAfterSeconds / 60
      )} min.`,
      {
        retryAfterSeconds: outcome.retryAfterSeconds,
        lockedUntilIso: outcome.lockedUntilIso,
      }
    );
  }

  if (outcome.kind === "verified") {
    return {
      valid: true,
      schoolId,
      verifiedAtIso: new Date().toISOString(),
    };
  }

  return {
    valid: false,
    schoolId,
    remainingAttempts: outcome.remainingAttempts,
    locked: outcome.locked,
    lockedUntilIso: outcome.lockedUntilIso,
    retryAfterSeconds: outcome.retryAfterSeconds,
  };
});
