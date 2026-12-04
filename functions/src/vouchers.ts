import { randomBytes } from "node:crypto";
import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { db } from "./firebase";
import {
  generateSecureGroupedCode,
  normalizeVoucherCode,
  parseDateValue,
  requireAuthUid,
  resolveLicenseCategory,
  sanitizeOptionalEmail,
  sanitizeSingleLine,
  sanitizeText,
  sha256Hex,
} from "./utils";

interface RedeemVoucherRequestData {
  code?: unknown;
  studentFullName?: unknown;
  pkkNumber?: unknown;
}

interface IssueVoucherBatchRequestData {
  schoolId?: unknown;
  count?: unknown;
  licenseCategory?: unknown;
  durationDays?: unknown;
  expiresInDays?: unknown;
  batchLabel?: unknown;
}

const MAX_BATCH_COUNT = 100;

/**
 * Generowanie paczki jednorazowych kodów aktywacyjnych OSK po stronie serwera.
 * Zapisuje w Firestore wyłącznie SHA-256 `codeHash` i pomniejsza pulę `availableVouchersCount`.
 * Jawne kody zwracane są jednorazowo w odpowiedzi funkcji do druku/SMS.
 */
export const issueOskVoucherBatch = onCall(async (request) => {
  const uid = requireAuthUid(request);
  const data = (request.data ?? {}) as IssueVoucherBatchRequestData;

  const schoolId = sanitizeSingleLine(data.schoolId, 128);
  if (!schoolId) {
    throw new HttpsError("invalid-argument", "Wymagany identyfikator szkoły.");
  }

  const rawCount = data.count;
  if (
    typeof rawCount !== "number" ||
    !Number.isInteger(rawCount) ||
    rawCount < 1 ||
    rawCount > MAX_BATCH_COUNT
  ) {
    throw new HttpsError(
      "invalid-argument",
      `Liczba kodów w paczce musi być liczbą całkowitą z zakresu 1..${MAX_BATCH_COUNT}.`
    );
  }

  const licenseCategory = resolveLicenseCategory(data.licenseCategory, "B");
  const rawDuration = data.durationDays;
  const durationDays =
    typeof rawDuration === "number" &&
    Number.isInteger(rawDuration) &&
    rawDuration >= 1 &&
    rawDuration <= 1095
      ? rawDuration
      : 90;

  const rawExpiresInDays = data.expiresInDays;
  const expiresInDays =
    typeof rawExpiresInDays === "number" &&
    Number.isInteger(rawExpiresInDays) &&
    rawExpiresInDays >= 1 &&
    rawExpiresInDays <= 1095
      ? rawExpiresInDays
      : 365;

  const batchLabel = sanitizeSingleLine(data.batchLabel, 80);

  return db.runTransaction(async (tx) => {
    const schoolRef = db.collection("schools").doc(schoolId);
    const memberRef = schoolRef.collection("members").doc(uid);

    const [schoolSnap, memberSnap] = await Promise.all([
      tx.get(schoolRef),
      tx.get(memberRef),
    ]);

    if (!schoolSnap.exists) {
      throw new HttpsError(
        "not-found",
        "Nie znaleziono szkoły OSK o podanym identyfikatorze."
      );
    }

    if (
      !memberSnap.exists ||
      memberSnap.data()?.active !== true ||
      memberSnap.data()?.role !== "owner"
    ) {
      throw new HttpsError(
        "permission-denied",
        "Tylko aktywny właściciel szkoły OSK może generować paczki kodów."
      );
    }

    const schoolData = schoolSnap.data() ?? {};
    const available =
      typeof schoolData.availableVouchersCount === "number" &&
      Number.isFinite(schoolData.availableVouchersCount)
        ? Math.floor(schoolData.availableVouchersCount)
        : 0;

    if (available < rawCount) {
      throw new HttpsError(
        "failed-precondition",
        `Niewystarczająca pula dostępnych kodów (${available} < ${rawCount}). Zasil konto zamówieniem B2B.`
      );
    }

    const rawSchoolCode = sanitizeSingleLine(schoolData.schoolCode, 16)
      .toUpperCase()
      .replace(/[^A-Z0-9]/g, "")
      .slice(0, 8);
    const codePrefix = rawSchoolCode.length >= 2 ? rawSchoolCode : "OSK";
    const schoolName = sanitizeSingleLine(schoolData.schoolName, 160);

    const now = new Date();
    const expiresAtDate = new Date(
      now.getTime() + expiresInDays * 24 * 60 * 60 * 1000
    );
    const expiresAtIso = expiresAtDate.toISOString();
    const expiresAtTs = Timestamp.fromDate(expiresAtDate);
    const batchId = `batch_${now.getTime()}_${randomBytes(3).toString("hex")}`;

    const seenHashes = new Set<string>();
    const issuedCodes: Array<{
      voucherId: string;
      code: string;
      licenseCategory: string;
      durationDays: number;
      expiresAtIso: string;
    }> = [];

    tx.update(schoolRef, {
      availableVouchersCount: FieldValue.increment(-rawCount),
      updatedAt: FieldValue.serverTimestamp(),
    });

    for (let i = 0; i < rawCount; i++) {
      let plainCode = "";
      let codeHash = "";
      do {
        plainCode = `${codePrefix}-${generateSecureGroupedCode(3, 4)}`;
        const normalized = normalizeVoucherCode(plainCode);
        codeHash = sha256Hex(normalized);
      } while (seenHashes.has(codeHash));
      seenHashes.add(codeHash);

      const voucherRef = schoolRef.collection("vouchers").doc();
      tx.set(voucherRef, {
        voucherId: voucherRef.id,
        batchId,
        codeHash,
        codeLast4: plainCode.slice(-4),
        ...(schoolName ? { schoolName } : {}),
        ...(batchLabel ? { batchLabel } : {}),
        licenseCategory,
        durationDays,
        status: "unused",
        poolDecrementedOnIssue: true,
        redeemedByUid: null,
        redeemedAt: null,
        expiresAt: expiresAtTs,
        createdAt: FieldValue.serverTimestamp(),
        createdByUid: uid,
      });

      issuedCodes.push({
        voucherId: voucherRef.id,
        code: plainCode,
        licenseCategory,
        durationDays,
        expiresAtIso,
      });
    }

    return {
      schoolId,
      batchId,
      count: rawCount,
      remainingAvailableVouchers: available - rawCount,
      codes: issuedCodes,
    };
  });
});

/**
 * Jednorazowa, transakcyjna realizacja vouchera OSK po stronie serwera.
 */
export const redeemOskVoucher = onCall(async (request) => {
  const uid = requireAuthUid(request);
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

  const codeHash = sha256Hex(normalizedCode);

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
    const studentRef = schoolRef.collection("students").doc(uid);
    const entitlementRef = db
      .collection("users")
      .doc(uid)
      .collection("entitlements")
      .doc("pro");

    const [schoolSnap, memberSnap, studentSnap, entitlementSnap] =
      await Promise.all([
        tx.get(schoolRef),
        tx.get(memberRef),
        tx.get(studentRef),
        tx.get(entitlementRef),
      ]);

    const schoolData = schoolSnap.exists ? schoolSnap.data() : undefined;
    const schoolName =
      sanitizeText(voucherData.schoolName, 160) ||
      sanitizeText(schoolData?.schoolName, 160) ||
      `OSK ${schoolId}`;

    const rawCategory = sanitizeText(
      voucherData.licenseCategory,
      8
    ).toUpperCase();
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

    const authEmail = sanitizeOptionalEmail(request.auth?.token?.email);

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
    if (authEmail) {
      memberPayload.email = authEmail;
    }
    tx.set(memberRef, memberPayload, { merge: true });

    if (studentSnap.exists) {
      const studentPatch: Record<string, unknown> = {
        licenseCategory,
        updatedAt: FieldValue.serverTimestamp(),
      };
      if (studentFullName) {
        studentPatch.fullName = studentFullName;
      }
      if (rawPkk) {
        studentPatch.pkkNumber = rawPkk;
      }
      if (authEmail) {
        studentPatch.email = authEmail;
      }
      tx.set(studentRef, studentPatch, { merge: true });
    } else {
      const existingDisplayName = sanitizeText(existingMember?.displayName, 120);
      tx.set(studentRef, {
        studentId: uid,
        fullName: studentFullName || existingDisplayName || "Kursant OSK",
        pkkNumber: rawPkk,
        phone: "",
        email: authEmail,
        languageCode: "PL",
        licenseCategory,
        groupName: "",
        assignedInstructorId: "",
        examReadiness: 0,
        completedModules: 0,
        totalModules: 22,
        studyHoursCompleted: 0,
        internalExamScore: null,
        internalExamAttempts: 0,
        internalExamUnlocked: false,
        practicalDrivesApproved: false,
        practicalHoursCompleted: 0,
        wordStressResistantBadge: false,
        enrolledAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
    }

    const existingEntitlement = entitlementSnap.exists
      ? entitlementSnap.data()
      : undefined;
    const existingCategories = Array.isArray(existingEntitlement?.licenseCategories)
      ? existingEntitlement.licenseCategories.filter(
          (item): item is string => typeof item === "string"
        )
      : [];
    const mergedCategories = Array.from(
      new Set([...existingCategories, licenseCategory])
    );

    tx.set(
      entitlementRef,
      {
        uid,
        isPro: true,
        source: "osk_voucher",
        productId: null,
        licenseCategories: mergedCategories,
        schoolId,
        expiresAt: Timestamp.fromDate(proExpiresAt),
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    if (
      voucherData.poolDecrementedOnIssue !== true &&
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
