import { DocumentReference, FieldValue } from "firebase-admin/firestore";
import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { db } from "./firebase";

const TOTAL_THEMATIC_MODULES = 22;
const HARDEST_QUESTIONS_LIMIT = 10;

interface ModuleAccumulator {
  moduleId: number;
  quizScoreSum: number;
  quizSamples: number;
  wrongCount: number;
  attemptsCount: number;
}

interface QuestionMistakeAccumulator {
  questionId: string;
  officialQuestionNumber: string;
  moduleId: number | null;
  wrongCount: number;
  attemptsCount: number;
}

function roundToOneDecimal(value: number): number {
  return Math.round(value * 10) / 10;
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value));
}

function parseModuleId(rawKey: string): number | null {
  const num = Number.parseInt(rawKey, 10);
  if (
    Number.isInteger(num) &&
    num >= 1 &&
    num <= TOTAL_THEMATIC_MODULES
  ) {
    return num;
  }
  return null;
}

function recordQuestionStat(
  target: Map<string, QuestionMistakeAccumulator>,
  questionId: string,
  wrongDelta: number,
  attemptsDelta: number,
  moduleId: number | null,
  officialQuestionNumber: string
): void {
  if (!questionId) {
    return;
  }
  const existing = target.get(questionId) ?? {
    questionId,
    officialQuestionNumber,
    moduleId,
    wrongCount: 0,
    attemptsCount: 0,
  };
  existing.wrongCount += Math.max(0, wrongDelta);
  existing.attemptsCount += Math.max(0, attemptsDelta);
  if (!existing.officialQuestionNumber && officialQuestionNumber) {
    existing.officialQuestionNumber = officialQuestionNumber;
  }
  if (existing.moduleId === null && moduleId !== null) {
    existing.moduleId = moduleId;
  }
  target.set(questionId, existing);
}

async function recomputeSchoolAnalytics(schoolId: string): Promise<void> {
  if (!schoolId) {
    return;
  }

  const schoolRef = db.collection("schools").doc(schoolId);
  const [schoolSnap, studentsSnap, protocolsSnap] = await Promise.all([
    schoolRef.get(),
    schoolRef.collection("students").get(),
    schoolRef.collection("protocols").get(),
  ]);

  if (!schoolSnap.exists) {
    return;
  }

  const snapshotRefs: DocumentReference[] = studentsSnap.docs.map((doc) =>
    doc.ref.collection("progress").doc("snapshot")
  );

  const snapshotDocs: FirebaseFirestore.DocumentSnapshot[] = [];
  for (let i = 0; i < snapshotRefs.length; i += 100) {
    const chunk = snapshotRefs.slice(i, i + 100);
    if (chunk.length > 0) {
      const fetched = await db.getAll(...chunk);
      snapshotDocs.push(...fetched);
    }
  }

  const snapshotByStudentId = new Map<
    string,
    FirebaseFirestore.DocumentData
  >();
  for (const snap of snapshotDocs) {
    if (snap.exists) {
      const parentStudentId = snap.ref.parent.parent?.id;
      const data = snap.data();
      if (parentStudentId && data) {
        snapshotByStudentId.set(parentStudentId, data);
      }
    }
  }

  const moduleMap = new Map<number, ModuleAccumulator>();
  for (let m = 1; m <= TOTAL_THEMATIC_MODULES; m++) {
    moduleMap.set(m, {
      moduleId: m,
      quizScoreSum: 0,
      quizSamples: 0,
      wrongCount: 0,
      attemptsCount: 0,
    });
  }

  const questionStats = new Map<string, QuestionMistakeAccumulator>();

  let activeStudents = 0;
  for (const studentDoc of studentsSnap.docs) {
    const student = studentDoc.data();
    const snap = snapshotByStudentId.get(studentDoc.id);

    const answeredCount =
      typeof snap?.answeredCount === "number" ? snap.answeredCount : 0;
    const completedModulesCount = Array.isArray(snap?.completedModuleIds)
      ? snap.completedModuleIds.length
      : typeof student.completedModules === "number"
        ? student.completedModules
        : 0;
    const studyHours =
      typeof student.studyHoursCompleted === "number"
        ? student.studyHoursCompleted
        : 0;
    const examAttempts =
      typeof student.internalExamAttempts === "number"
        ? student.internalExamAttempts
        : 0;

    if (
      answeredCount > 0 ||
      completedModulesCount > 0 ||
      studyHours > 0 ||
      examAttempts > 0
    ) {
      activeStudents += 1;
    }

    if (!snap) {
      continue;
    }

    const moduleQuizScores = snap.moduleQuizScores;
    if (typeof moduleQuizScores === "object" && moduleQuizScores !== null) {
      for (const [key, rawVal] of Object.entries(
        moduleQuizScores as Record<string, unknown>
      )) {
        const moduleId = parseModuleId(key);
        if (moduleId === null) {
          continue;
        }
        const acc = moduleMap.get(moduleId)!;
        if (typeof rawVal === "number" && Number.isFinite(rawVal)) {
          const scorePct = clamp(rawVal, 0, 100);
          acc.quizScoreSum += scorePct;
          acc.quizSamples += 1;
          acc.attemptsCount += 1;
        } else if (typeof rawVal === "object" && rawVal !== null) {
          const entry = rawVal as Record<string, unknown>;
          const wrong =
            typeof entry.wrongCount === "number" ? Math.max(0, entry.wrongCount) : 0;
          const total =
            typeof entry.totalCount === "number" ? Math.max(0, entry.totalCount) : 0;
          const pct =
            typeof entry.scorePercent === "number"
              ? clamp(entry.scorePercent, 0, 100)
              : total > 0
                ? clamp(((total - wrong) / total) * 100, 0, 100)
                : null;
          acc.wrongCount += wrong;
          acc.attemptsCount += total > 0 ? total : wrong > 0 ? wrong : 0;
          if (pct !== null) {
            acc.quizScoreSum += pct;
            acc.quizSamples += 1;
          }
        }
      }
    }

    const wrongByModule = snap.wrongCountByModule ?? snap.weaknessByModule;
    if (typeof wrongByModule === "object" && wrongByModule !== null) {
      for (const [key, rawVal] of Object.entries(
        wrongByModule as Record<string, unknown>
      )) {
        const moduleId = parseModuleId(key);
        if (moduleId === null) {
          continue;
        }
        const acc = moduleMap.get(moduleId)!;
        if (typeof rawVal === "number" && Number.isFinite(rawVal) && rawVal > 0) {
          acc.wrongCount += Math.round(rawVal);
        }
      }
    }

    const questionMistakes =
      snap.questionMistakes ?? snap.wrongQuestionCounts;
    if (typeof questionMistakes === "object" && questionMistakes !== null) {
      for (const [qId, rawVal] of Object.entries(
        questionMistakes as Record<string, unknown>
      )) {
        if (typeof rawVal === "number" && Number.isFinite(rawVal) && rawVal > 0) {
          recordQuestionStat(
            questionStats,
            qId,
            Math.round(rawVal),
            Math.round(rawVal),
            null,
            ""
          );
        } else if (typeof rawVal === "object" && rawVal !== null) {
          const entry = rawVal as Record<string, unknown>;
          const wrong =
            typeof entry.wrongCount === "number" ? Math.round(entry.wrongCount) : 0;
          const attempts =
            typeof entry.attemptsCount === "number"
              ? Math.round(entry.attemptsCount)
              : wrong;
          const modId =
            typeof entry.moduleId === "number"
              ? parseModuleId(String(entry.moduleId))
              : null;
          const officialNum =
            typeof entry.officialQuestionNumber === "string"
              ? entry.officialQuestionNumber
              : "";
          if (wrong > 0) {
            recordQuestionStat(
              questionStats,
              qId,
              wrong,
              attempts,
              modId,
              officialNum
            );
          }
        }
      }
    }
  }

  let totalProtocolsCount = 0;
  let passedProtocolsCount = 0;
  let scoreSum = 0;

  for (const protoDoc of protocolsSnap.docs) {
    const proto = protoDoc.data();
    const score =
      typeof proto.score === "number" && Number.isFinite(proto.score)
        ? clamp(proto.score, 0, 74)
        : 0;
    const passed =
      typeof proto.passed === "boolean" ? proto.passed : score >= 68;

    totalProtocolsCount += 1;
    scoreSum += score;
    if (passed) {
      passedProtocolsCount += 1;
    }

    const answers = proto.answers ?? proto.questionResults;
    if (Array.isArray(answers)) {
      for (const item of answers) {
        if (typeof item !== "object" || item === null) {
          continue;
        }
        const entry = item as Record<string, unknown>;
        const qId =
          typeof entry.questionId === "string" ||
          typeof entry.questionId === "number"
            ? String(entry.questionId)
            : "";
        const isCorrect = entry.isCorrect === true;
        const modId =
          typeof entry.moduleId === "number"
            ? parseModuleId(String(entry.moduleId))
            : typeof entry.categoryId === "number"
              ? parseModuleId(String(entry.categoryId))
              : null;
        const officialNum =
          typeof entry.officialQuestionNumber === "string"
            ? entry.officialQuestionNumber
            : "";
        if (modId !== null) {
          const modAcc = moduleMap.get(modId)!;
          modAcc.attemptsCount += 1;
          if (!isCorrect) {
            modAcc.wrongCount += 1;
          }
        }
        if (qId) {
          recordQuestionStat(
            questionStats,
            qId,
            isCorrect ? 0 : 1,
            1,
            modId,
            officialNum
          );
        }
      }
    }
  }

  const schoolPassRatePercent =
    totalProtocolsCount > 0
      ? roundToOneDecimal((passedProtocolsCount / totalProtocolsCount) * 100)
      : 0;
  const averageExamScore =
    totalProtocolsCount > 0
      ? roundToOneDecimal(scoreSum / totalProtocolsCount)
      : 0;

  const weaknessByModule: Record<
    string,
    {
      moduleId: number;
      errorRatePercent: number;
      wrongCount: number;
      samplesCount: number;
      averageQuizScorePercent: number | null;
    }
  > = {};

  for (const [moduleId, acc] of moduleMap.entries()) {
    const avgQuizScore =
      acc.quizSamples > 0
        ? roundToOneDecimal(acc.quizScoreSum / acc.quizSamples)
        : null;
    const errorRatePercent =
      acc.attemptsCount > 0 && acc.wrongCount > 0
        ? roundToOneDecimal(
            clamp((acc.wrongCount / acc.attemptsCount) * 100, 0, 100)
          )
        : avgQuizScore !== null
          ? roundToOneDecimal(clamp(100 - avgQuizScore, 0, 100))
          : 0;

    weaknessByModule[String(moduleId)] = {
      moduleId,
      errorRatePercent,
      wrongCount: acc.wrongCount,
      samplesCount: Math.max(acc.attemptsCount, acc.quizSamples),
      averageQuizScorePercent: avgQuizScore,
    };
  }

  const hardestQuestions = Array.from(questionStats.values())
    .filter((item) => item.wrongCount > 0)
    .sort((a, b) => {
      if (b.wrongCount !== a.wrongCount) {
        return b.wrongCount - a.wrongCount;
      }
      const rateA = a.attemptsCount > 0 ? a.wrongCount / a.attemptsCount : 0;
      const rateB = b.attemptsCount > 0 ? b.wrongCount / b.attemptsCount : 0;
      return rateB - rateA;
    })
    .slice(0, HARDEST_QUESTIONS_LIMIT)
    .map((item) => ({
      questionId: item.questionId,
      ...(item.officialQuestionNumber
        ? { officialQuestionNumber: item.officialQuestionNumber }
        : {}),
      ...(item.moduleId !== null ? { moduleId: item.moduleId } : {}),
      wrongCount: item.wrongCount,
      attemptsCount: item.attemptsCount,
      errorRatePercent:
        item.attemptsCount > 0
          ? roundToOneDecimal((item.wrongCount / item.attemptsCount) * 100)
          : 100,
    }));

  await schoolRef.collection("analytics").doc("summary").set({
    schoolId,
    totalStudents: studentsSnap.size,
    activeStudents,
    totalProtocolsCount,
    passedProtocolsCount,
    schoolPassRatePercent,
    averageExamScore,
    weaknessByModule,
    hardestQuestions,
    updatedAt: FieldValue.serverTimestamp(),
  });
}

/**
 * Trigger przeliczający statystyki szkoły OSK po zmianie migawki postępów kursanta.
 */
export const aggregateSchoolAnalytics = onDocumentWritten(
  "schools/{schoolId}/students/{studentId}/progress/snapshot",
  async (event) => {
    const schoolId = event.params.schoolId;
    await recomputeSchoolAnalytics(schoolId);
  }
);

/**
 * Trigger przeliczający statystyki szkoły OSK po zapisaniu protokołu egzaminu wewnętrznego.
 */
export const aggregateSchoolAnalyticsOnProtocol = onDocumentWritten(
  "schools/{schoolId}/protocols/{protocolId}",
  async (event) => {
    const schoolId = event.params.schoolId;
    await recomputeSchoolAnalytics(schoolId);
  }
);
