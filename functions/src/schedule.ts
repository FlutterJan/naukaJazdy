import { FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { db } from "./firebase";
import {
  parseDateValue,
  requireAuthUid,
  sanitizeSingleLine,
  sanitizeText,
} from "./utils";

const MAX_PRACTICAL_HOURS = 30;
const MIN_CANCEL_HOURS = 24;
const INTERNAL_EXAM_PASS_SCORE = 68;
const HOUR_MS = 60 * 60 * 1000;

interface BookDrivingSlotRequestData {
  schoolId?: unknown;
  slotId?: unknown;
  action?: unknown;
  studentId?: unknown;
  notes?: unknown;
  override24hRule?: unknown;
}

/**
 * Transakcyjna rezerwacja lub odwołanie (>= 24h) terminu jazdy praktycznej
 * w `schools/{schoolId}/schedule/{slotId}` z weryfikacją członkostwa,
 * Przepustki do Auta oraz limitu 30h jazd praktycznych.
 */
export const bookDrivingSlot = onCall(async (request) => {
  const uid = requireAuthUid(request);
  const data = (request.data ?? {}) as BookDrivingSlotRequestData;

  const schoolId = sanitizeSingleLine(data.schoolId, 128);
  const slotId = sanitizeSingleLine(data.slotId, 128);
  if (!schoolId || !slotId) {
    throw new HttpsError(
      "invalid-argument",
      "Wymagane są identyfikatory schoolId oraz slotId."
    );
  }

  const action =
    sanitizeSingleLine(data.action, 16).toLowerCase() || "book";
  if (action !== "book" && action !== "cancel") {
    throw new HttpsError(
      "invalid-argument",
      "Dozwolone akcje grafiku to wyłącznie 'book' lub 'cancel'."
    );
  }

  const requestedStudentId = sanitizeSingleLine(data.studentId, 128);
  const notes = sanitizeText(data.notes, 500);
  const override24hRule = data.override24hRule === true;

  return db.runTransaction(async (tx) => {
    const schoolRef = db.collection("schools").doc(schoolId);
    const callerMemberRef = schoolRef.collection("members").doc(uid);
    const slotRef = schoolRef.collection("schedule").doc(slotId);

    const [callerMemberSnap, slotSnap] = await Promise.all([
      tx.get(callerMemberRef),
      tx.get(slotRef),
    ]);

    if (!callerMemberSnap.exists || callerMemberSnap.data()?.active !== true) {
      throw new HttpsError(
        "permission-denied",
        "Brak aktywnego członkostwa w tej szkole OSK."
      );
    }

    if (!slotSnap.exists) {
      throw new HttpsError(
        "not-found",
        "Wybrany termin w grafiku jazd nie istnieje."
      );
    }

    const callerRole = callerMemberSnap.data()?.role;
    const isStaff = callerRole === "owner" || callerRole === "instructor";
    if (!isStaff && callerRole !== "student") {
      throw new HttpsError(
        "permission-denied",
        "Brak uprawnień do zarządzania rezerwacjami jazd."
      );
    }

    const slotData = slotSnap.data() ?? {};
    const slotStart = parseDateValue(slotData.startAt);
    const slotEnd = parseDateValue(slotData.endAt);
    if (
      !slotStart ||
      !slotEnd ||
      slotEnd.getTime() <= slotStart.getTime()
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Termin w grafiku posiada nieprawidłowy przedział czasowy."
      );
    }

    if (callerRole === "student" && requestedStudentId && requestedStudentId !== uid) {
      throw new HttpsError(
        "permission-denied",
        "Kursant może rezerwować i odwoływać wyłącznie własne terminy."
      );
    }

    const targetStudentId =
      callerRole === "student"
        ? uid
        : requestedStudentId ||
          (typeof slotData.studentId === "string" ? slotData.studentId : "");

    if (!targetStudentId) {
      throw new HttpsError(
        "invalid-argument",
        "Brak identyfikatora kursanta dla wybranego terminu."
      );
    }

    const studentRef = schoolRef.collection("students").doc(targetStudentId);
    const studentMemberRef = schoolRef.collection("members").doc(targetStudentId);
    const studentSlotsQuery = schoolRef
      .collection("schedule")
      .where("studentId", "==", targetStudentId);

    const [studentSnap, studentMemberSnap, studentSlotsSnap] =
      await Promise.all([
        tx.get(studentRef),
        tx.get(studentMemberRef),
        tx.get(studentSlotsQuery),
      ]);

    const now = new Date();

    if (action === "cancel") {
      if (slotData.status !== "booked" || slotData.studentId !== targetStudentId) {
        throw new HttpsError(
          "failed-precondition",
          "Ten termin nie jest zarezerwowany przez wskazanego kursanta."
        );
      }

      const hoursUntilStart = (slotStart.getTime() - now.getTime()) / HOUR_MS;
      if (
        hoursUntilStart < MIN_CANCEL_HOURS &&
        !(isStaff && override24hRule)
      ) {
        throw new HttpsError(
          "failed-precondition",
          `Odwołanie terminu wymaga co najmniej ${MIN_CANCEL_HOURS} godzin wyprzedzenia przed rozpoczęciem jazdy.`
        );
      }

      tx.update(slotRef, {
        studentId: null,
        status: "open",
        ...(notes ? { notes } : {}),
        cancelledAt: FieldValue.serverTimestamp(),
        cancelledByUid: uid,
        updatedAt: FieldValue.serverTimestamp(),
      });

      return {
        schoolId,
        slotId,
        action: "cancel",
        status: "open",
        studentId: null,
      };
    }

    // action === "book"
    if (
      studentMemberSnap.exists &&
      studentMemberSnap.data()?.active !== true
    ) {
      throw new HttpsError(
        "permission-denied",
        "Konto kursanta w tej szkole OSK jest nieaktywne."
      );
    }

    if (!studentSnap.exists) {
      throw new HttpsError(
        "failed-precondition",
        "Brak karty kursanta w bazie szkoły OSK."
      );
    }

    if (slotData.status !== "open" || slotData.studentId) {
      throw new HttpsError(
        "failed-precondition",
        "Wybrany termin został już zarezerwowany lub zamknięty."
      );
    }

    if (slotStart.getTime() <= now.getTime()) {
      throw new HttpsError(
        "failed-precondition",
        "Nie można zarezerwować terminu z przeszłości."
      );
    }

    const studentData = studentSnap.data() ?? {};
    const hasCarPass =
      studentData.practicalDrivesApproved === true ||
      (typeof studentData.internalExamScore === "number" &&
        studentData.internalExamScore >= INTERNAL_EXAM_PASS_SCORE);

    if (!hasCarPass) {
      throw new HttpsError(
        "failed-precondition",
        "Brak aktywnej Przepustki do Auta (wymagany zdany egzamin wewnętrzny >= 68/74 pkt lub zgoda instruktora)."
      );
    }

    const slotHours = (slotEnd.getTime() - slotStart.getTime()) / HOUR_MS;
    if (!Number.isFinite(slotHours) || slotHours <= 0 || slotHours > 8) {
      throw new HttpsError(
        "failed-precondition",
        "Nieprawidłowa długość okna jazdy praktycznej."
      );
    }

    const completedHours =
      typeof studentData.practicalHoursCompleted === "number" &&
      Number.isFinite(studentData.practicalHoursCompleted)
        ? Math.max(0, studentData.practicalHoursCompleted)
        : 0;

    let futureBookedHours = 0;
    for (const bookedDoc of studentSlotsSnap.docs) {
      if (bookedDoc.id === slotId) {
        continue;
      }
      const booked = bookedDoc.data();
      if (booked.status !== "booked") {
        continue;
      }
      const bStart = parseDateValue(booked.startAt);
      const bEnd = parseDateValue(booked.endAt);
      if (!bStart || !bEnd || bEnd.getTime() <= bStart.getTime()) {
        continue;
      }
      if (
        bStart.getTime() < slotEnd.getTime() &&
        bEnd.getTime() > slotStart.getTime()
      ) {
        throw new HttpsError(
          "already-exists",
          "Kursant ma już inną rezerwację kolidującą z tym przedziałem czasowym."
        );
      }
      if (bEnd.getTime() > now.getTime()) {
        futureBookedHours += (bEnd.getTime() - bStart.getTime()) / HOUR_MS;
      }
    }

    const totalProjectedHours = completedHours + futureBookedHours + slotHours;
    if (totalProjectedHours > MAX_PRACTICAL_HOURS + 1e-6) {
      throw new HttpsError(
        "failed-precondition",
        `Przekroczono ustawowy limit ${MAX_PRACTICAL_HOURS} godzin jazd praktycznych (zrealizowane: ${completedHours.toFixed(
          1
        )}h, zarezerwowane: ${futureBookedHours.toFixed(1)}h).`
      );
    }

    tx.update(slotRef, {
      studentId: targetStudentId,
      status: "booked",
      ...(notes ? { notes } : {}),
      bookedAt: FieldValue.serverTimestamp(),
      bookedByUid: uid,
      updatedAt: FieldValue.serverTimestamp(),
    });

    return {
      schoolId,
      slotId,
      action: "book",
      status: "booked",
      studentId: targetStudentId,
      remainingHours: Math.max(
        0,
        Number((MAX_PRACTICAL_HOURS - totalProjectedHours).toFixed(2))
      ),
    };
  });
});
