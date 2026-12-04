import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { auth, db } from "./firebase";
import {
  generateSecureGroupedCode,
  normalizeVoucherCode,
  parseDateValue,
  requireAuthUid,
  sanitizeSingleLine,
  sha256Hex,
  verifySha256HexTimingSafe,
} from "./utils";

const PAIRING_TTL_MS = 5 * 60 * 1000;
const MAX_PAIRING_GUESSES = 5;

interface PairingRequestData {
  action?: unknown;
  ticketId?: unknown;
  code?: unknown;
  deviceId?: unknown;
}

type RedeemOutcome =
  | { kind: "ok"; ticketId: string; creatorUid: string }
  | { kind: "expired" }
  | { kind: "invalid_code" };

/**
 * Tworzy lub realizuje jednorazowy bilet parowania Telefon ↔ Laptop (TTL 5 min)
 * i zwraca Firebase Custom Token dla docelowego konta użytkownika.
 */
export const createPairingCustomToken = onCall(async (request) => {
  const data = (request.data ?? {}) as PairingRequestData;
  const rawAction = sanitizeSingleLine(data.action, 16).toLowerCase();
  const hasCode = typeof data.code === "string" && data.code.trim().length > 0;
  const action = rawAction || (hasCode ? "redeem" : "create");

  if (action === "create") {
    const uid = requireAuthUid(request);
    const now = new Date();
    const expiresAt = new Date(now.getTime() + PAIRING_TTL_MS);
    const pairingCode = generateSecureGroupedCode(2, 5);
    const codeHash = sha256Hex(normalizeVoucherCode(pairingCode));
    const ticketRef = db.collection("pairing_tickets").doc();

    await ticketRef.set({
      ticketId: ticketRef.id,
      creatorUid: uid,
      codeHash,
      status: "active",
      redeemedByDeviceId: null,
      failedAttempts: 0,
      createdAt: FieldValue.serverTimestamp(),
      expiresAt: Timestamp.fromDate(expiresAt),
      redeemedAt: null,
    });

    return {
      action: "create",
      ticketId: ticketRef.id,
      pairingCode,
      expiresAtIso: expiresAt.toISOString(),
      ttlSeconds: Math.round(PAIRING_TTL_MS / 1000),
    };
  }

  if (action !== "redeem") {
    throw new HttpsError(
      "invalid-argument",
      "Obsługiwane akcje parowania to wyłącznie 'create' oraz 'redeem'."
    );
  }

  const rawCode = typeof data.code === "string" ? data.code : "";
  const normalizedCode = normalizeVoucherCode(rawCode);
  if (normalizedCode.length < 8 || normalizedCode.length > 64) {
    throw new HttpsError(
      "invalid-argument",
      "Nieprawidłowy format jednorazowego kodu parowania."
    );
  }

  const candidateHash = sha256Hex(normalizedCode);
  const ticketIdInput = sanitizeSingleLine(data.ticketId, 128);
  const deviceId =
    sanitizeSingleLine(data.deviceId, 128) || "paired-client-device";

  const outcome = await db.runTransaction<RedeemOutcome>(async (tx) => {
    let ticketDocSnap;

    if (ticketIdInput) {
      const ref = db.collection("pairing_tickets").doc(ticketIdInput);
      const snap = await tx.get(ref);
      if (!snap.exists) {
        throw new HttpsError(
          "not-found",
          "Nie znaleziono biletu parowania o podanym identyfikatorze."
        );
      }
      ticketDocSnap = snap;
    } else {
      const querySnap = await tx.get(
        db
          .collection("pairing_tickets")
          .where("codeHash", "==", candidateHash)
          .limit(1)
      );
      if (querySnap.empty) {
        throw new HttpsError(
          "not-found",
          "Nie znaleziono aktywnego biletu parowania dla podanego kodu."
        );
      }
      ticketDocSnap = querySnap.docs[0];
    }

    const ticketRef = ticketDocSnap.ref;
    const ticket = ticketDocSnap.data() ?? {};

    if (ticket.status === "redeemed") {
      throw new HttpsError(
        "already-exists",
        "Ten bilet parowania został już wykorzystany."
      );
    }

    if (ticket.status !== "active") {
      throw new HttpsError(
        "failed-precondition",
        "Bilet parowania jest nieaktywny lub wygasł."
      );
    }

    const now = new Date();
    const expiresAt = parseDateValue(ticket.expiresAt);
    if (!expiresAt || expiresAt.getTime() <= now.getTime()) {
      tx.update(ticketRef, {
        status: "expired",
      });
      return { kind: "expired" };
    }

    const expectedHash =
      typeof ticket.codeHash === "string" ? ticket.codeHash : "";
    if (!verifySha256HexTimingSafe(candidateHash, expectedHash)) {
      const prevFailures =
        typeof ticket.failedAttempts === "number" ? ticket.failedAttempts : 0;
      const nextFailures = prevFailures + 1;
      tx.update(ticketRef, {
        failedAttempts: nextFailures,
        ...(nextFailures >= MAX_PAIRING_GUESSES ? { status: "expired" } : {}),
      });
      return { kind: "invalid_code" };
    }

    const creatorUid =
      typeof ticket.creatorUid === "string" ? ticket.creatorUid : "";
    if (!creatorUid) {
      throw new HttpsError(
        "failed-precondition",
        "Bilet parowania nie zawiera identyfikatora konta źródłowego."
      );
    }

    tx.update(ticketRef, {
      status: "redeemed",
      redeemedByDeviceId: deviceId,
      redeemedAt: FieldValue.serverTimestamp(),
    });

    return {
      kind: "ok",
      ticketId: ticketRef.id,
      creatorUid,
    };
  });

  if (outcome.kind === "expired") {
    throw new HttpsError(
      "failed-precondition",
      "Bilet parowania stracił ważność (TTL 5 min). Wygeneruj nowy kod na pierwszym urządzeniu."
    );
  }

  if (outcome.kind === "invalid_code") {
    throw new HttpsError(
      "permission-denied",
      "Nieprawidłowy kod parowania urządzeń."
    );
  }

  const customToken = await auth.createCustomToken(outcome.creatorUid, {
    pairedViaTicketId: outcome.ticketId,
  });

  return {
    action: "redeem",
    ticketId: outcome.ticketId,
    targetUid: outcome.creatorUid,
    customToken,
  };
});
