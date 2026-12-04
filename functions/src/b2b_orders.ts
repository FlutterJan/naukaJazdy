import { FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { db } from "./firebase";
import {
  normalizeSchoolCode,
  requireAuthUid,
  requireNonAnonymousAuth,
  requireValidPolishNip,
  sanitizeOptionalEmail,
  sanitizeSingleLine,
} from "./utils";

type B2bPlanId = "starter_trial_10" | "starter" | "pro" | "enterprise";
type B2bPaymentMethod = "bank_transfer" | "blik_phone" | "free_trial";

interface PlanPricingRule {
  b2bPlan: "starter" | "pro" | "enterprise";
  unitPriceNetGrosze: number;
  minQuantity: number;
  maxQuantity: number;
  defaultQuantity: number;
}

const DEFAULT_PLAN_PRICING: Record<B2bPlanId, PlanPricingRule> = {
  starter_trial_10: {
    b2bPlan: "starter",
    unitPriceNetGrosze: 0,
    minQuantity: 10,
    maxQuantity: 10,
    defaultQuantity: 10,
  },
  starter: {
    b2bPlan: "starter",
    unitPriceNetGrosze: 990,
    minQuantity: 10,
    maxQuantity: 500,
    defaultQuantity: 20,
  },
  pro: {
    b2bPlan: "pro",
    unitPriceNetGrosze: 790,
    minQuantity: 20,
    maxQuantity: 1000,
    defaultQuantity: 50,
  },
  enterprise: {
    b2bPlan: "enterprise",
    unitPriceNetGrosze: 590,
    minQuantity: 50,
    maxQuantity: 5000,
    defaultQuantity: 200,
  },
};

interface CreateB2bOrderRequestData {
  schoolId?: unknown;
  schoolCode?: unknown;
  schoolName?: unknown;
  nip?: unknown;
  registryNumber?: unknown;
  billingEmail?: unknown;
  city?: unknown;
  address?: unknown;
  phone?: unknown;
  leadInstructorName?: unknown;
  wordCenterName?: unknown;
  accentColorHex?: unknown;
  planId?: unknown;
  vouchersQuantity?: unknown;
  paymentMethod?: unknown;
  rodoDocumentSha256?: unknown;
}

interface ApproveB2bOrderRequestData {
  orderId?: unknown;
  settlementReference?: unknown;
}

function resolvePlanId(rawPlanId: unknown): B2bPlanId {
  const value = sanitizeSingleLine(rawPlanId, 32);
  if (
    value === "starter_trial_10" ||
    value === "starter" ||
    value === "pro" ||
    value === "enterprise"
  ) {
    return value;
  }
  throw new HttpsError(
    "invalid-argument",
    `Nieobsługiwany plan B2B: ${value || "brak"}.`
  );
}

function resolvePaymentMethod(
  planId: B2bPlanId,
  rawMethod: unknown
): B2bPaymentMethod {
  if (planId === "starter_trial_10") {
    return "free_trial";
  }
  const value = sanitizeSingleLine(rawMethod, 32);
  if (value === "bank_transfer" || value === "blik_phone") {
    return value;
  }
  throw new HttpsError(
    "invalid-argument",
    "Dla zamówień B2B obsługiwane są wyłącznie metody 'bank_transfer' oraz 'blik_phone'."
  );
}

function resolveTierPricing(
  planId: B2bPlanId,
  pricingDocData: Record<string, unknown> | undefined
): PlanPricingRule {
  const base = DEFAULT_PLAN_PRICING[planId];
  if (planId === "starter_trial_10" || !pricingDocData) {
    return base;
  }
  const rawTier = pricingDocData[planId];
  if (typeof rawTier !== "object" || rawTier === null) {
    return base;
  }
  const tier = rawTier as Record<string, unknown>;
  const unitPriceNetGrosze =
    typeof tier.unitPriceNetGrosze === "number" &&
    Number.isInteger(tier.unitPriceNetGrosze) &&
    tier.unitPriceNetGrosze >= 0
      ? tier.unitPriceNetGrosze
      : base.unitPriceNetGrosze;
  const minQuantity =
    typeof tier.minQuantity === "number" &&
    Number.isInteger(tier.minQuantity) &&
    tier.minQuantity >= 1
      ? tier.minQuantity
      : base.minQuantity;
  const maxQuantity =
    typeof tier.maxQuantity === "number" &&
    Number.isInteger(tier.maxQuantity) &&
    tier.maxQuantity >= minQuantity
      ? tier.maxQuantity
      : base.maxQuantity;

  return {
    ...base,
    unitPriceNetGrosze,
    minQuantity,
    maxQuantity,
  };
}

function buildPaymentReference(orderId: string, nip: string): string {
  const now = new Date();
  const ym = `${now.getUTCFullYear()}${String(now.getUTCMonth() + 1).padStart(
    2,
    "0"
  )}`;
  return `OSK-${ym}-${orderId.slice(0, 6).toUpperCase()}-${nip.slice(-4)}`;
}

/**
 * Tworzy zamówienie B2B OSK w `b2b_orders/{orderId}` z walidacją NIP
 * i kopiowaniem danych płatności (`iban`, `blikPhone`) z `platform_config/legal_entity`.
 * Dla pakietu startowego `starter_trial_10` (limit 1 na NIP) atomowo ustawia
 * status `'paid'` oraz zasila szkołę pulą 10 kodów startowych.
 */
export const createB2bOrder = onCall(async (request) => {
  const uid = requireNonAnonymousAuth(request);
  const data = (request.data ?? {}) as CreateB2bOrderRequestData;

  const nip = requireValidPolishNip(data.nip);
  const schoolName = sanitizeSingleLine(data.schoolName, 160);
  if (schoolName.length < 2) {
    throw new HttpsError(
      "invalid-argument",
      "Pełna nazwa szkoły OSK jest wymagana."
    );
  }

  const registryNumber = sanitizeSingleLine(data.registryNumber, 64);
  if (registryNumber.length < 2) {
    throw new HttpsError(
      "invalid-argument",
      "Numer ewidencyjny OSK ze Starostwa jest wymagany."
    );
  }

  const authEmail = sanitizeOptionalEmail(request.auth?.token?.email);
  const billingEmail = sanitizeOptionalEmail(data.billingEmail) || authEmail;
  if (!billingEmail) {
    throw new HttpsError(
      "invalid-argument",
      "Adres e-mail do proformy i rozliczeń B2B jest wymagany."
    );
  }

  const rodoDocumentSha256 = sanitizeSingleLine(
    data.rodoDocumentSha256,
    64
  ).toLowerCase();
  if (!/^[a-f0-9]{64}$/.test(rodoDocumentSha256)) {
    throw new HttpsError(
      "invalid-argument",
      "Wymagana jest akceptacja umowy powierzenia RODO art. 28 wraz z sumą SHA-256."
    );
  }

  const planId = resolvePlanId(data.planId);
  const paymentMethod = resolvePaymentMethod(planId, data.paymentMethod);

  const requestedSchoolId = sanitizeSingleLine(data.schoolId, 64);
  if (requestedSchoolId && !/^[a-zA-Z0-9_-]{4,64}$/.test(requestedSchoolId)) {
    throw new HttpsError(
      "invalid-argument",
      "Nieprawidłowy format identyfikatora schoolId."
    );
  }

  const city = sanitizeSingleLine(data.city, 80);
  const address = sanitizeSingleLine(data.address, 200);
  const phone = sanitizeSingleLine(data.phone, 32);
  const tokenName = sanitizeSingleLine(request.auth?.token?.name, 120);
  const leadInstructorName =
    sanitizeSingleLine(data.leadInstructorName, 120) ||
    tokenName ||
    billingEmail;
  const wordCenterName = sanitizeSingleLine(data.wordCenterName, 120);
  const accentColorHex =
    typeof data.accentColorHex === "number" && Number.isInteger(data.accentColorHex)
      ? data.accentColorHex >>> 0
      : 0xff2563eb;
  const explicitSchoolCode = sanitizeSingleLine(data.schoolCode, 32);

  return db.runTransaction(async (tx) => {
    const legalRef = db.collection("platform_config").doc("legal_entity");
    const pricingRef = db.collection("platform_config").doc("b2b_pricing");
    const trialClaimRef = db.collection("b2b_trial_claims").doc(nip);

    const existingSchoolRef = requestedSchoolId
      ? db.collection("schools").doc(requestedSchoolId)
      : null;
    const existingMemberRef = existingSchoolRef
      ? existingSchoolRef.collection("members").doc(uid)
      : null;

    const [
      legalSnap,
      pricingSnap,
      trialClaimSnap,
      existingSchoolSnap,
      existingMemberSnap,
    ] = await Promise.all([
      tx.get(legalRef),
      tx.get(pricingRef),
      planId === "starter_trial_10"
        ? tx.get(trialClaimRef)
        : Promise.resolve(null),
      existingSchoolRef ? tx.get(existingSchoolRef) : Promise.resolve(null),
      existingMemberRef ? tx.get(existingMemberRef) : Promise.resolve(null),
    ]);

    if (requestedSchoolId) {
      if (!existingSchoolSnap?.exists) {
        throw new HttpsError(
          "not-found",
          "Nie znaleziono wskazanej szkoły OSK."
        );
      }
      if (
        !existingMemberSnap?.exists ||
        existingMemberSnap.data()?.active !== true ||
        existingMemberSnap.data()?.role !== "owner"
      ) {
        throw new HttpsError(
          "permission-denied",
          "Tylko właściciel szkoły OSK może składać zamówienia B2B dla tej szkoły."
        );
      }
    }

    const legalData = legalSnap.exists ? legalSnap.data() : undefined;
    const iban = sanitizeSingleLine(legalData?.iban, 64);
    const blikPhone = sanitizeSingleLine(legalData?.blikPhone, 32);

    if (planId !== "starter_trial_10") {
      if (paymentMethod === "bank_transfer" && !iban) {
        throw new HttpsError(
          "failed-precondition",
          "Numer rachunku IBAN w platform_config/legal_entity nie został skonfigurowany."
        );
      }
      if (paymentMethod === "blik_phone" && !blikPhone) {
        throw new HttpsError(
          "failed-precondition",
          "Numer telefonu BLIK w platform_config/legal_entity nie został skonfigurowany."
        );
      }
    }

    const pricingRule = resolveTierPricing(
      planId,
      pricingSnap.exists ? pricingSnap.data() : undefined
    );

    let vouchersQuantity: number;
    if (planId === "starter_trial_10") {
      vouchersQuantity = 10;
    } else if (data.vouchersQuantity === undefined) {
      vouchersQuantity = pricingRule.defaultQuantity;
    } else if (
      typeof data.vouchersQuantity === "number" &&
      Number.isInteger(data.vouchersQuantity) &&
      data.vouchersQuantity >= pricingRule.minQuantity &&
      data.vouchersQuantity <= pricingRule.maxQuantity
    ) {
      vouchersQuantity = data.vouchersQuantity;
    } else {
      throw new HttpsError(
        "invalid-argument",
        `Dla planu ${planId} liczba kodów musi mieścić się w przedziale ${pricingRule.minQuantity}..${pricingRule.maxQuantity}.`
      );
    }

    const vatRatePercent =
      typeof legalData?.vatRatePercent === "number" &&
      Number.isFinite(legalData.vatRatePercent) &&
      legalData.vatRatePercent > 0
        ? legalData.vatRatePercent
        : 0;

    const amountNetGrosze = pricingRule.unitPriceNetGrosze * vouchersQuantity;
    const amountGrossGrosze =
      vatRatePercent > 0
        ? Math.round(amountNetGrosze * (1 + vatRatePercent / 100))
        : amountNetGrosze;

    const orderRef = db.collection("b2b_orders").doc();
    const orderId = orderRef.id;
    const paymentReference = buildPaymentReference(orderId, nip);

    if (planId === "starter_trial_10") {
      if (trialClaimSnap?.exists) {
        throw new HttpsError(
          "already-exists",
          "Bezpłatny pakiet startowy 10 kodów został już wykorzystany dla tego numeru NIP."
        );
      }

      const targetSchoolRef =
        existingSchoolRef ?? db.collection("schools").doc();
      const targetSchoolId = targetSchoolRef.id;
      const schoolCode = normalizeSchoolCode(
        explicitSchoolCode,
        `${city || "OSK"}${schoolName}`
      );

      if (existingSchoolRef && existingSchoolSnap?.exists) {
        tx.update(targetSchoolRef, {
          availableVouchersCount: FieldValue.increment(10),
          totalVouchersPool: FieldValue.increment(10),
          updatedAt: FieldValue.serverTimestamp(),
        });
      } else {
        tx.set(targetSchoolRef, {
          schoolId: targetSchoolId,
          schoolCode,
          schoolName,
          registryNumber,
          nip,
          city,
          address,
          leadInstructorName,
          wordCenterName,
          accentColorHex,
          b2bPlan: "starter",
          availableVouchersCount: 10,
          totalVouchersPool: 10,
          billingEmail,
          createdAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });

        tx.set(targetSchoolRef.collection("public").doc("branding"), {
          schoolId: targetSchoolId,
          schoolCode,
          schoolName,
          city,
          phone,
          email: billingEmail,
          websiteUrl: "",
          logoUrl: "",
          accentColorHex,
          googleMapsReviewUrl: "",
          referralBonusText: "",
          updatedAt: FieldValue.serverTimestamp(),
        });

        tx.set(targetSchoolRef.collection("members").doc(uid), {
          uid,
          role: "owner",
          assignedInstructorId: null,
          active: true,
          displayName: leadInstructorName,
          email: billingEmail,
          createdAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });
      }

      tx.set(trialClaimRef, {
        nip,
        orderId,
        ownerUid: uid,
        schoolId: targetSchoolId,
        claimedAt: FieldValue.serverTimestamp(),
      });

      tx.set(orderRef, {
        orderId,
        ownerUid: uid,
        schoolId: targetSchoolId,
        schoolName,
        nip,
        registryNumber,
        billingEmail,
        city,
        address,
        phone,
        leadInstructorName,
        wordCenterName,
        accentColorHex,
        ...(explicitSchoolCode ? { schoolCode: explicitSchoolCode } : {}),
        planId,
        vouchersQuantity: 10,
        amountNetGrosze: 0,
        amountGrossGrosze: 0,
        currency: "PLN",
        paymentMethod: "free_trial",
        paymentReference,
        iban,
        blikPhone,
        status: "paid",
        rodoAcceptedAt: FieldValue.serverTimestamp(),
        rodoDocumentSha256,
        paidAt: FieldValue.serverTimestamp(),
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      return {
        orderId,
        status: "paid",
        schoolId: targetSchoolId,
        planId,
        vouchersQuantity: 10,
        amountNetGrosze: 0,
        amountGrossGrosze: 0,
        currency: "PLN",
        paymentMethod: "free_trial",
        paymentReference,
        iban,
        blikPhone,
      };
    }

    tx.set(orderRef, {
      orderId,
      ownerUid: uid,
      schoolId: requestedSchoolId || null,
      schoolName,
      nip,
      registryNumber,
      billingEmail,
      city,
      address,
      phone,
      leadInstructorName,
      wordCenterName,
      accentColorHex,
      ...(explicitSchoolCode ? { schoolCode: explicitSchoolCode } : {}),
      planId,
      vouchersQuantity,
      amountNetGrosze,
      amountGrossGrosze,
      currency: "PLN",
      paymentMethod,
      paymentReference,
      iban,
      blikPhone,
      status: "pending_transfer",
      rodoAcceptedAt: FieldValue.serverTimestamp(),
      rodoDocumentSha256,
      paidAt: null,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    return {
      orderId,
      status: "pending_transfer",
      schoolId: requestedSchoolId || null,
      planId,
      vouchersQuantity,
      amountNetGrosze,
      amountGrossGrosze,
      currency: "PLN",
      paymentMethod,
      paymentReference,
      iban,
      blikPhone,
    };
  });
});

/**
 * Zatwierdzenie opłaconego zamówienia B2B (przelew / BLIK na telefon)
 * wyłącznie przez super-admina platformy z custom claim `platformAdmin: true`.
 */
export const approveB2bOrder = onCall(async (request) => {
  const adminUid = requireAuthUid(request);
  const isPlatformAdmin = request.auth?.token?.platformAdmin === true;
  if (!isPlatformAdmin) {
    throw new HttpsError(
      "permission-denied",
      "Zatwierdzanie zamówień B2B wymaga uprawnień super-admina platformy (claim platformAdmin: true)."
    );
  }

  const data = (request.data ?? {}) as ApproveB2bOrderRequestData;
  const orderId = sanitizeSingleLine(data.orderId, 128);
  if (!orderId) {
    throw new HttpsError("invalid-argument", "Wymagany identyfikator orderId.");
  }
  const settlementReference = sanitizeSingleLine(data.settlementReference, 200);

  return db.runTransaction(async (tx) => {
    const orderRef = db.collection("b2b_orders").doc(orderId);
    const orderSnap = await tx.get(orderRef);
    if (!orderSnap.exists) {
      throw new HttpsError(
        "not-found",
        "Nie znaleziono zamówienia B2B o podanym ID."
      );
    }

    const order = orderSnap.data() ?? {};
    if (order.status === "paid") {
      throw new HttpsError(
        "already-exists",
        "To zamówienie B2B zostało już zatwierdzone i rozliczone."
      );
    }
    if (order.status !== "pending_transfer") {
      throw new HttpsError(
        "failed-precondition",
        `Nie można zatwierdzić zamówienia o statusie '${String(order.status)}'.`
      );
    }

    const ownerUid = sanitizeSingleLine(order.ownerUid, 128);
    if (!ownerUid) {
      throw new HttpsError(
        "failed-precondition",
        "Zamówienie nie zawiera identyfikatora właściciela (ownerUid)."
      );
    }

    const vouchersQuantity =
      typeof order.vouchersQuantity === "number" &&
      Number.isInteger(order.vouchersQuantity) &&
      order.vouchersQuantity > 0
        ? order.vouchersQuantity
        : 0;
    if (vouchersQuantity <= 0) {
      throw new HttpsError(
        "failed-precondition",
        "Zamówienie posiada nieprawidłową liczbę kodów."
      );
    }

    const rawPlanId = sanitizeSingleLine(order.planId, 32);
    const b2bPlan =
      rawPlanId === "enterprise" || rawPlanId === "pro" ? rawPlanId : "starter";

    const existingSchoolId = sanitizeSingleLine(order.schoolId, 64);
    const schoolRef = existingSchoolId
      ? db.collection("schools").doc(existingSchoolId)
      : db.collection("schools").doc();
    const targetSchoolId = schoolRef.id;
    const ownerMemberRef = schoolRef.collection("members").doc(ownerUid);

    const [schoolSnap, ownerMemberSnap] = await Promise.all([
      tx.get(schoolRef),
      tx.get(ownerMemberRef),
    ]);

    const schoolName = sanitizeSingleLine(order.schoolName, 160) || "Szkoła OSK";
    const nip = sanitizeSingleLine(order.nip, 20);
    const registryNumber = sanitizeSingleLine(order.registryNumber, 64);
    const billingEmail = sanitizeSingleLine(order.billingEmail, 254);
    const city = sanitizeSingleLine(order.city, 80);
    const address = sanitizeSingleLine(order.address, 200);
    const phone = sanitizeSingleLine(order.phone, 32);
    const leadInstructorName =
      sanitizeSingleLine(order.leadInstructorName, 120) || "Właściciel OSK";
    const wordCenterName = sanitizeSingleLine(order.wordCenterName, 120);
    const accentColorHex =
      typeof order.accentColorHex === "number" &&
      Number.isInteger(order.accentColorHex)
        ? order.accentColorHex >>> 0
        : 0xff2563eb;

    if (schoolSnap.exists) {
      tx.update(schoolRef, {
        availableVouchersCount: FieldValue.increment(vouchersQuantity),
        totalVouchersPool: FieldValue.increment(vouchersQuantity),
        b2bPlan,
        ...(billingEmail ? { billingEmail } : {}),
        updatedAt: FieldValue.serverTimestamp(),
      });
    } else {
      const schoolCode = normalizeSchoolCode(
        order.schoolCode,
        `${city || "OSK"}${schoolName}`
      );
      tx.set(schoolRef, {
        schoolId: targetSchoolId,
        schoolCode,
        schoolName,
        registryNumber,
        nip,
        city,
        address,
        leadInstructorName,
        wordCenterName,
        accentColorHex,
        b2bPlan,
        availableVouchersCount: vouchersQuantity,
        totalVouchersPool: vouchersQuantity,
        ...(billingEmail ? { billingEmail } : {}),
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      tx.set(schoolRef.collection("public").doc("branding"), {
        schoolId: targetSchoolId,
        schoolCode,
        schoolName,
        city,
        phone,
        email: billingEmail,
        websiteUrl: "",
        logoUrl: "",
        accentColorHex,
        googleMapsReviewUrl: "",
        referralBonusText: "",
        updatedAt: FieldValue.serverTimestamp(),
      });
    }

    if (!ownerMemberSnap.exists) {
      tx.set(ownerMemberRef, {
        uid: ownerUid,
        role: "owner",
        assignedInstructorId: null,
        active: true,
        displayName: leadInstructorName,
        ...(billingEmail ? { email: billingEmail } : {}),
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
    }

    tx.update(orderRef, {
      status: "paid",
      schoolId: targetSchoolId,
      paidAt: FieldValue.serverTimestamp(),
      approvedByUid: adminUid,
      ...(settlementReference ? { settlementReference } : {}),
      updatedAt: FieldValue.serverTimestamp(),
    });

    return {
      orderId,
      status: "paid",
      schoolId: targetSchoolId,
      creditedVouchers: vouchersQuantity,
    };
  });
});
