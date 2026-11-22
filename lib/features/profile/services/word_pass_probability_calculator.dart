import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Provider udostępniający bezstanowy kalkulator predykcji zdania egzaminu WORD.
final wordPassProbabilityCalculatorProvider =
    Provider<WordPassProbabilityCalculator>(
  (ref) => const WordPassProbabilityCalculator(),
);

/// Poziom gotowości kursanta do egzaminu państwowego w WORD.
enum WordReadinessTier {
  low,
  medium,
  high,
  expert,
}

/// Pojedynczy krok rekomendowany przez model predykcyjny.
@immutable
class WordBoostAction {
  final String description;
  final int estimatedGainPercent;
  final String routePath;

  const WordBoostAction({
    required this.description,
    required this.estimatedGainPercent,
    required this.routePath,
  });
}

/// Statystyka pojedynczego z 22 działów używana w modelu predykcyjnym.
@immutable
class WordCategoryProgressInput {
  final int categoryIndex;
  final String categoryName;
  final int totalQuestions;
  final int answeredQuestions;
  final int wrongQuestions;
  final int threePointWrongCount;

  const WordCategoryProgressInput({
    required this.categoryIndex,
    required this.categoryName,
    required this.totalQuestions,
    required this.answeredQuestions,
    this.wrongQuestions = 0,
    this.threePointWrongCount = 0,
  });

  double get coverageRatio => totalQuestions <= 0
      ? 0.0
      : (answeredQuestions / totalQuestions).clamp(0.0, 1.0);
}

/// Dane wejściowe do modelu predykcyjnego [WordPassProbabilityCalculator].
@immutable
class WordPassPredictionInput {
  final String licenseCode;
  final List<ExamAttempt> recentWordExams;
  final int threePointTotalCount;
  final int threePointAnsweredCount;
  final int threePointWrongCount;
  final String? weakestThreePointCategoryName;
  final int weakestThreePointCategoryWrongCount;
  final List<WordCategoryProgressInput> categoriesProgress;
  final int completedOskModulesCount;
  final int totalOskModulesCount;
  final int activeWrongQuestionsCount;
  final int totalAnsweredQuestionsCount;
  final int masteredTop100TrapsCount;
  final int totalTop100TrapsCount;

  const WordPassPredictionInput({
    this.licenseCode = 'B',
    this.recentWordExams = const <ExamAttempt>[],
    this.threePointTotalCount = 0,
    this.threePointAnsweredCount = 0,
    this.threePointWrongCount = 0,
    this.weakestThreePointCategoryName,
    this.weakestThreePointCategoryWrongCount = 0,
    this.categoriesProgress = const <WordCategoryProgressInput>[],
    this.completedOskModulesCount = 0,
    this.totalOskModulesCount = 15,
    this.activeWrongQuestionsCount = 0,
    this.totalAnsweredQuestionsCount = 0,
    this.masteredTop100TrapsCount = 0,
    this.totalTop100TrapsCount = 100,
  });
}

/// Wynik predykcji zdania egzaminu państwowego w WORD za pierwszym razem (`0..99%`).
@immutable
class WordPassPredictionReport {
  final String licenseCode;
  final int probabilityPercent;
  final WordReadinessTier readinessTier;
  final String readinessLevel;
  final List<String> top3ActionsToBoostScore;
  final List<WordBoostAction> boostActions;

  /// Składowe modelu (`0.0 .. 1.0`).
  final double examStabilityRatio;
  final double threePointMasteryRatio;
  final double curriculumCoverageRatio;
  final double mistakesAndTrapsRatio;

  /// Szczegółowe metryki do prezentacji na karcie.
  final int recentExamsCount;
  final int recentExamsPassedCount;
  final double averageLast5Score;
  final int threePointAccuracyPercent;
  final int coveredCategoriesCount;
  final int totalCategoriesCount;
  final int blindSpotCategoriesCount;
  final int completedOskModulesCount;
  final int totalOskModulesCount;
  final int activeWrongQuestionsCount;
  final int masteredTop100TrapsCount;

  const WordPassPredictionReport({
    required this.licenseCode,
    required this.probabilityPercent,
    required this.readinessTier,
    required this.readinessLevel,
    required this.top3ActionsToBoostScore,
    required this.boostActions,
    required this.examStabilityRatio,
    required this.threePointMasteryRatio,
    required this.curriculumCoverageRatio,
    required this.mistakesAndTrapsRatio,
    required this.recentExamsCount,
    required this.recentExamsPassedCount,
    required this.averageLast5Score,
    required this.threePointAccuracyPercent,
    required this.coveredCategoriesCount,
    required this.totalCategoriesCount,
    required this.blindSpotCategoriesCount,
    required this.completedOskModulesCount,
    required this.totalOskModulesCount,
    required this.activeWrongQuestionsCount,
    required this.masteredTop100TrapsCount,
  });

  int get examStabilityPercent =>
      (examStabilityRatio * 100).round().clamp(0, 100);
  int get threePointMasteryPercent =>
      (threePointMasteryRatio * 100).round().clamp(0, 100);
  int get curriculumCoveragePercent =>
      (curriculumCoverageRatio * 100).round().clamp(0, 100);
  int get mistakesAndTrapsPercent =>
      (mistakesAndTrapsRatio * 100).round().clamp(0, 100);
}

/// Matematyczny model predykcyjny wyliczający prawdopodobieństwo zdania
/// egzaminu państwowego w WORD za pierwszym razem (`0% .. 99%`).
///
/// Wagi modelu:
/// - **40%** — stabilność ostatnich 5 pełnych symulacji WORD (`>= 68/74 pkt`),
/// - **25%** — opanowanie pytań o wadze 3 punktów,
/// - **20%** — pokrycie 22 działów i 15 modułów Kursu OSK (brak białych plam),
/// - **15%** — wyczyszczenie błędów i opanowanie Top 100 Pułapek WORD.
class WordPassProbabilityCalculator {
  static const double weightExamStability = 0.40;
  static const double weightThreePointMastery = 0.25;
  static const double weightCurriculumCoverage = 0.20;
  static const double weightMistakesAndTraps = 0.15;

  static const int recentExamsWindow = 5;
  static const int passingScoreThreshold = WordExamGenerator.passingScore;
  static const int maxExamScore = WordExamGenerator.maxPoints;
  static const int totalThematicCategories = 22;
  static const int totalOskModules = 15;
  static const int totalTopTraps = 100;

  static const String levelLowLabel =
      'Niska – nie zapisuj się jeszcze na WORD';
  static const String levelMediumLabel =
      'Średnia – na granicy 66–68 pkt';
  static const String levelHighLabel =
      'Wysoka – gotowy na egzamin wewnętrzny';
  static const String levelExpertLabel =
      '🟢 Ekspercka (>92%) – Pewniak na WORD za 1. razem!';

  const WordPassProbabilityCalculator();

  /// Wylicza raport na podstawie jawnie przekazanych danych wejściowych.
  WordPassPredictionReport calculate(WordPassPredictionInput input) {
    final List<ExamAttempt> last5 = _selectLast5FullWordExams(
      input.recentWordExams,
    );

    final _ExamStabilityStats examStats = _computeExamStability(last5);
    final _ThreePointStats threePointStats = _computeThreePointMastery(input);
    final _CurriculumCoverageStats coverageStats =
        _computeCurriculumCoverage(input);
    final double mistakesAndTrapsRatio = _computeMistakesAndTrapsRatio(input);

    final bool hasAnyActivity = last5.isNotEmpty ||
        input.totalAnsweredQuestionsCount > 0 ||
        input.threePointAnsweredCount > 0 ||
        input.completedOskModulesCount > 0 ||
        input.masteredTop100TrapsCount > 0;

    final int probabilityPercent;
    if (!hasAnyActivity) {
      probabilityPercent = 0;
    } else {
      final double weighted = (weightExamStability * examStats.ratio +
              weightThreePointMastery * threePointStats.ratio +
              weightCurriculumCoverage * coverageStats.ratio +
              weightMistakesAndTraps * mistakesAndTrapsRatio) *
          100.0;
      probabilityPercent = weighted.round().clamp(0, 99);
    }

    final WordReadinessTier tier = _resolveTier(probabilityPercent);
    final String readinessLabel = _labelForTier(tier);

    final List<WordBoostAction> actions = _buildTop3BoostActions(
      input: input,
      examStats: examStats,
      threePointStats: threePointStats,
      coverageStats: coverageStats,
      mistakesAndTrapsRatio: mistakesAndTrapsRatio,
    );

    return WordPassPredictionReport(
      licenseCode: input.licenseCode,
      probabilityPercent: probabilityPercent,
      readinessTier: tier,
      readinessLevel: readinessLabel,
      top3ActionsToBoostScore:
          actions.map((a) => a.description).toList(growable: false),
      boostActions: actions,
      examStabilityRatio: examStats.ratio,
      threePointMasteryRatio: threePointStats.ratio,
      curriculumCoverageRatio: coverageStats.ratio,
      mistakesAndTrapsRatio: mistakesAndTrapsRatio,
      recentExamsCount: last5.length,
      recentExamsPassedCount: examStats.passedCount,
      averageLast5Score: examStats.averageScore,
      threePointAccuracyPercent: threePointStats.accuracyPercent,
      coveredCategoriesCount: coverageStats.coveredCategoriesCount,
      totalCategoriesCount: coverageStats.totalCategoriesCount,
      blindSpotCategoriesCount: coverageStats.blindSpotCount,
      completedOskModulesCount: input.completedOskModulesCount.clamp(
        0,
        input.totalOskModulesCount,
      ),
      totalOskModulesCount: input.totalOskModulesCount,
      activeWrongQuestionsCount: math.max(0, input.activeWrongQuestionsCount),
      masteredTop100TrapsCount: input.masteredTop100TrapsCount.clamp(
        0,
        input.totalTop100TrapsCount,
      ),
    );
  }

  /// Buduje raport z globalnych repozytoriów aplikacji dla aktualnej kategorii.
  WordPassPredictionReport calculateFromRepositories({
    required String licenseCode,
    OskStudentCourseProgress? oskProgress,
    QuestionRepository? questionRepository,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    int? masteredTop100TrapsOverride,
  }) {
    final String normalizedLicense =
        UserProgressModel.normalizeLicenseCode(licenseCode);
    final QuestionRepository qRepo =
        questionRepository ?? QuestionRepository.instance;
    final ProgressRepository pRepo =
        progressRepository ?? ProgressRepository.instance;
    final ExamHistoryRepository eRepo =
        examHistoryRepository ?? ExamHistoryRepository.instance;

    final List<QuestionModel> questions = qRepo.isInitialized
        ? qRepo.getAllQuestionsForLicense(normalizedLicense)
        : const <QuestionModel>[];

    final Map<int, QuestionProgress> progressMap = pRepo.isInitialized
        ? pRepo.getProgressMapForLicense(normalizedLicense)
        : const <int, QuestionProgress>{};

    final List<ExamAttempt> recentExams = eRepo.isInitialized
        ? eRepo.getAttempts(
            licenseCategory: normalizedLicense,
            newestFirst: true,
          )
        : const <ExamAttempt>[];

    int threePointTotal = 0;
    int threePointAnswered = 0;
    int threePointWrong = 0;
    int totalAnswered = 0;
    int activeWrong = 0;

    for (final QuestionModel q in questions) {
      final QuestionProgress prog =
          progressMap[q.id] ?? QuestionProgress.unseen(q.id);
      final bool isAnswered = prog.status != QuestionStatus.unseen;
      final bool isWrong = prog.status == QuestionStatus.wrong;

      if (isAnswered) totalAnswered++;
      if (isWrong) activeWrong++;

      if (q.points == 3) {
        threePointTotal++;
        if (isAnswered) threePointAnswered++;
        if (isWrong) threePointWrong++;
      }
    }

    String? weakest3PtCat;
    int weakest3PtCatWrong = 0;

    final List<WordCategoryProgressInput> categoriesInput =
        <WordCategoryProgressInput>[];
    for (int i = 0; i < dashboardThematicCategories.length; i++) {
      final int catIndex = i + 1;
      final String catName = dashboardThematicCategories[i];
      final List<QuestionModel> catQuestions = qRepo.isInitialized
          ? qRepo.getQuestionsForThematicCategory(i, normalizedLicense)
          : const <QuestionModel>[];
      int catAnswered = 0;
      int catWrong = 0;
      int cat3PtWrong = 0;
      for (final QuestionModel q in catQuestions) {
        final QuestionStatus st =
            progressMap[q.id]?.status ?? QuestionStatus.unseen;
        if (st != QuestionStatus.unseen) catAnswered++;
        if (st == QuestionStatus.wrong) {
          catWrong++;
          if (q.points == 3) cat3PtWrong++;
        }
      }
      if (cat3PtWrong > weakest3PtCatWrong) {
        weakest3PtCatWrong = cat3PtWrong;
        weakest3PtCat = catName;
      }
      categoriesInput.add(
        WordCategoryProgressInput(
          categoryIndex: catIndex,
          categoryName: catName,
          totalQuestions: catQuestions.length,
          answeredQuestions: catAnswered,
          wrongQuestions: catWrong,
          threePointWrongCount: cat3PtWrong,
        ),
      );
    }

    final int completedOskModules = oskProgress == null
        ? 0
        : oskProgress.moduleQuizBestScores.values
            .where(
              (int score) =>
                  score >= OskCourseCurriculumModel.defaultPassingQuizPercent,
            )
            .length;

    final int masteredTraps = masteredTop100TrapsOverride ??
        (qRepo.isInitialized && pRepo.isInitialized
            ? countMasteredTop100Traps(
                licenseQuestions: questions,
                progressMap: progressMap,
              )
            : 0);

    return calculate(
      WordPassPredictionInput(
        licenseCode: normalizedLicense,
        recentWordExams: recentExams,
        threePointTotalCount: threePointTotal,
        threePointAnsweredCount: threePointAnswered,
        threePointWrongCount: threePointWrong,
        weakestThreePointCategoryName: weakest3PtCat,
        weakestThreePointCategoryWrongCount: weakest3PtCatWrong,
        categoriesProgress: categoriesInput,
        completedOskModulesCount: completedOskModules,
        totalOskModulesCount: totalOskModules,
        activeWrongQuestionsCount: activeWrong,
        totalAnsweredQuestionsCount: totalAnswered,
        masteredTop100TrapsCount: masteredTraps,
        totalTop100TrapsCount: totalTopTraps,
      ),
    );
  }

  /// Buduje raport dla kursanta w Panelu Instruktora OSK na podstawie [OskAdminStudentRecord].
  WordPassPredictionReport calculateForOskStudent(
    OskAdminStudentRecord student,
  ) {
    final int modules = student.completedModules.clamp(0, totalOskModules);
    final int traps = (student.topTrapsMastered ?? (modules * 6)).clamp(0, 100);
    final List<ExamAttempt> simulatedExams = <ExamAttempt>[];
    if (student.internalExamScore != null) {
      final int baseScore = student.internalExamScore!.clamp(0, maxExamScore);
      final int attemptsCount = student.internalExamAttempts.clamp(1, 5);
      for (int i = 0; i < attemptsCount; i++) {
        final int offset = i == 0 ? 0 : -(attemptsCount - i);
        simulatedExams.add(
          ExamAttempt(
            id: 'osk_${student.id}_$i',
            date: DateTime.now().subtract(Duration(days: attemptsCount - i)),
            licenseCategory: student.category,
            score: (baseScore + offset).clamp(0, maxExamScore),
            maxPoints: maxExamScore,
            durationSeconds: 980,
          ),
        );
      }
    }

    // Estymacja pokrycia 22 działów z ukończonych modułów i godzin nauki.
    final int estimatedCoveredCats =
        ((modules / totalOskModules) * totalThematicCategories)
            .round()
            .clamp(0, totalThematicCategories);
    final double moduleRatio = (modules / totalOskModules).clamp(0.0, 1.0);
    final List<WordCategoryProgressInput> cats =
        List<WordCategoryProgressInput>.generate(
      totalThematicCategories,
      (int index) {
        final bool covered = index < estimatedCoveredCats;
        final bool isWeak = dashboardThematicCategories[index]
            .toLowerCase()
            .contains(student.weakestTopic.toLowerCase());
        return WordCategoryProgressInput(
          categoryIndex: index + 1,
          categoryName: dashboardThematicCategories[index],
          totalQuestions: 50,
          answeredQuestions: covered
              ? (isWeak ? 22 : (50 * (0.55 + 0.45 * moduleRatio)).round())
              : 0,
          wrongQuestions: isWeak ? 9 : (covered ? 2 : 0),
          threePointWrongCount: isWeak ? 6 : (covered ? 1 : 0),
        );
      },
    );

    const int threePtTotal = 300;
    final int threePtAnswered = (threePtTotal * moduleRatio).round();
    final int threePtWrong = student.internalExamScore != null &&
            student.internalExamScore! >= 68
        ? (threePtAnswered * 0.06).round()
        : (threePtAnswered * 0.22).round();

    final int activeWrong = student.status == OskStudentStatus.readyForCar
        ? 4
        : (student.status == OskStudentStatus.needsIntervention ? 28 : 14);

    return calculate(
      WordPassPredictionInput(
        licenseCode: student.category,
        recentWordExams: simulatedExams,
        threePointTotalCount: threePtTotal,
        threePointAnsweredCount: threePtAnswered,
        threePointWrongCount: threePtWrong,
        weakestThreePointCategoryName: student.weakestTopic,
        weakestThreePointCategoryWrongCount:
            student.status == OskStudentStatus.readyForCar ? 3 : 10,
        categoriesProgress: cats,
        completedOskModulesCount: modules,
        totalOskModulesCount: totalOskModules,
        activeWrongQuestionsCount: activeWrong,
        totalAnsweredQuestionsCount: math.max(50, threePtAnswered * 3),
        masteredTop100TrapsCount: traps,
        totalTop100TrapsCount: totalTopTraps,
      ),
    );
  }

  List<ExamAttempt> _selectLast5FullWordExams(List<ExamAttempt> attempts) {
    final List<ExamAttempt> fullExams = attempts
        .where((a) => a.maxPoints >= 60)
        .toList(growable: false)
      ..sort((a, b) => b.date.compareTo(a.date));
    if (fullExams.length <= recentExamsWindow) return fullExams;
    return fullExams.sublist(0, recentExamsWindow);
  }

  _ExamStabilityStats _computeExamStability(List<ExamAttempt> last5) {
    if (last5.isEmpty) {
      return const _ExamStabilityStats(
        ratio: 0.0,
        passedCount: 0,
        averageScore: 0.0,
      );
    }
    int passedCount = 0;
    int scoreSum = 0;
    for (final ExamAttempt attempt in last5) {
      if (attempt.score >= passingScoreThreshold || attempt.passed) {
        passedCount++;
      }
      scoreSum += attempt.score;
    }

    final double averageScore = scoreSum / last5.length;
    final double passRate = passedCount / last5.length;
    final double scoreFactor;
    if (averageScore >= passingScoreThreshold) {
      final double margin =
          (averageScore - passingScoreThreshold) / (maxExamScore - passingScoreThreshold);
      scoreFactor = 0.78 + 0.22 * margin.clamp(0.0, 1.0);
    } else {
      scoreFactor =
          ((averageScore / passingScoreThreshold) * 0.78).clamp(0.0, 0.78);
    }

    // Mniejsza liczba podejść niż 5 obniża pewność stabilności wyniku.
    final double sampleConfidence =
        0.55 + 0.45 * (last5.length / recentExamsWindow).clamp(0.0, 1.0);
    final double ratio =
        ((0.55 * passRate + 0.45 * scoreFactor) * sampleConfidence)
            .clamp(0.0, 1.0);

    return _ExamStabilityStats(
      ratio: ratio,
      passedCount: passedCount,
      averageScore: averageScore,
    );
  }

  _ThreePointStats _computeThreePointMastery(WordPassPredictionInput input) {
    if (input.threePointTotalCount <= 0 || input.threePointAnsweredCount <= 0) {
      return const _ThreePointStats(ratio: 0.0, accuracyPercent: 0);
    }
    final int answered = input.threePointAnsweredCount;
    final int wrong = input.threePointWrongCount.clamp(0, answered);
    final double accuracy = ((answered - wrong) / answered).clamp(0.0, 1.0);
    final double coverage =
        (answered / input.threePointTotalCount).clamp(0.0, 1.0);

    final double ratio = (0.70 * accuracy + 0.30 * coverage).clamp(0.0, 1.0);
    return _ThreePointStats(
      ratio: ratio,
      accuracyPercent: (accuracy * 100).round().clamp(0, 100),
    );
  }

  _CurriculumCoverageStats _computeCurriculumCoverage(
    WordPassPredictionInput input,
  ) {
    final List<WordCategoryProgressInput> cats = input.categoriesProgress;
    final int totalCats = cats.isEmpty ? totalThematicCategories : cats.length;

    int coveredCats = 0;
    double coverageSum = 0.0;
    for (final WordCategoryProgressInput cat in cats) {
      if (cat.answeredQuestions > 0) {
        coveredCats++;
      }
      coverageSum += cat.coverageRatio;
    }

    final int blindSpots = math.max(0, totalCats - coveredCats);
    final double avgCatCoverage =
        cats.isEmpty ? 0.0 : (coverageSum / totalCats).clamp(0.0, 1.0);
    final double nonBlindRatio =
        totalCats <= 0 ? 0.0 : (coveredCats / totalCats).clamp(0.0, 1.0);
    final double thematicScore =
        (0.55 * avgCatCoverage + 0.45 * nonBlindRatio).clamp(0.0, 1.0);

    final double modulesRatio = input.totalOskModulesCount <= 0
        ? 0.0
        : (input.completedOskModulesCount / input.totalOskModulesCount)
            .clamp(0.0, 1.0);

    final double ratio = (0.60 * thematicScore + 0.40 * modulesRatio)
        .clamp(0.0, 1.0);

    return _CurriculumCoverageStats(
      ratio: ratio,
      coveredCategoriesCount: coveredCats,
      totalCategoriesCount: totalCats,
      blindSpotCount: blindSpots,
    );
  }

  double _computeMistakesAndTrapsRatio(WordPassPredictionInput input) {
    final double trapsRatio = input.totalTop100TrapsCount <= 0
        ? 0.0
        : (input.masteredTop100TrapsCount / input.totalTop100TrapsCount)
            .clamp(0.0, 1.0);

    final double errorClearanceRatio;
    if (input.totalAnsweredQuestionsCount <= 0 &&
        input.activeWrongQuestionsCount <= 0) {
      errorClearanceRatio = 0.0;
    } else if (input.activeWrongQuestionsCount <= 0) {
      errorClearanceRatio = 1.0;
    } else {
      final double denominator = math.max(
        20.0,
        input.totalAnsweredQuestionsCount * 0.25,
      );
      errorClearanceRatio =
          (1.0 - (input.activeWrongQuestionsCount / denominator))
              .clamp(0.0, 1.0);
    }

    return (0.50 * trapsRatio + 0.50 * errorClearanceRatio).clamp(0.0, 1.0);
  }

  WordReadinessTier _resolveTier(int probabilityPercent) {
    if (probabilityPercent > 92) return WordReadinessTier.expert;
    if (probabilityPercent >= 75) return WordReadinessTier.high;
    if (probabilityPercent >= 50) return WordReadinessTier.medium;
    return WordReadinessTier.low;
  }

  String _labelForTier(WordReadinessTier tier) {
    switch (tier) {
      case WordReadinessTier.expert:
        return levelExpertLabel;
      case WordReadinessTier.high:
        return levelHighLabel;
      case WordReadinessTier.medium:
        return levelMediumLabel;
      case WordReadinessTier.low:
        return levelLowLabel;
    }
  }

  List<WordBoostAction> _buildTop3BoostActions({
    required WordPassPredictionInput input,
    required _ExamStabilityStats examStats,
    required _ThreePointStats threePointStats,
    required _CurriculumCoverageStats coverageStats,
    required double mistakesAndTrapsRatio,
  }) {
    final List<WordBoostAction> candidates = <WordBoostAction>[];

    // 1. Błędne pytania za 3 punkty
    if (input.threePointWrongCount > 0) {
      final int gain = math.max(
        2,
        ((1.0 - threePointStats.ratio) * weightThreePointMastery * 100)
            .round()
            .clamp(2, 18),
      );
      final String catName = input.weakestThreePointCategoryName ??
          'Pierwszeństwo przejazdu';
      final int countInCat = input.weakestThreePointCategoryWrongCount > 0
          ? input.weakestThreePointCategoryWrongCount
          : input.threePointWrongCount;
      candidates.add(
        WordBoostAction(
          description:
              '+$gain% szans: popraw $countInCat błędnych pytań za 3 punkty z działu $catName',
          estimatedGainPercent: gain,
          routePath: '/learn/saved',
        ),
      );
    } else if (threePointStats.ratio < 0.85) {
      final int gain = math.max(
        2,
        ((1.0 - threePointStats.ratio) * weightThreePointMastery * 100)
            .round()
            .clamp(2, 16),
      );
      candidates.add(
        WordBoostAction(
          description:
              '+$gain% szans: przerób pytania za 3 punkty (obecnie opanowano ${threePointStats.accuracyPercent}% z przerobionych)',
          estimatedGainPercent: gain,
          routePath: '/learn/search',
        ),
      );
    }

    // 2. Stabilność ostatnich 5 egzaminów WORD
    if (examStats.ratio < 0.90) {
      final int gain = math.max(
        3,
        ((1.0 - examStats.ratio) * weightExamStability * 100)
            .round()
            .clamp(3, 24),
      );
      if (examStats.averageScore == 0) {
        candidates.add(
          WordBoostAction(
            description:
                '+$gain% szans: rozwiąż 5 pełnych symulacji WORD i przekrocz próg 68/74 pkt',
            estimatedGainPercent: gain,
            routePath: '/exam',
          ),
        );
      } else {
        final int missingExams = math.max(1, 5 - examStats.passedCount);
        candidates.add(
          WordBoostAction(
            description:
                '+$gain% szans: zdaj $missingExams pełne symulacje WORD >= 68/74 pkt (średnia: ${examStats.averageScore.toStringAsFixed(1)}/74 pkt)',
            estimatedGainPercent: gain,
            routePath: '/exam',
          ),
        );
      }
    }

    // 3. Białe plamy w 22 działach
    if (coverageStats.blindSpotCount > 0) {
      final int gain = math.max(
        2,
        ((1.0 - coverageStats.ratio) * weightCurriculumCoverage * 100)
            .round()
            .clamp(2, 14),
      );
      final String firstBlind = input.categoriesProgress
              .where((c) => c.answeredQuestions == 0)
              .map((c) => c.categoryName)
              .firstOrNull ??
          'wszystkie działy';
      candidates.add(
        WordBoostAction(
          description:
              '+$gain% szans: usuń białe plamy — przerób ${coverageStats.blindSpotCount} nieotwartych działów (zacznij od: $firstBlind)',
          estimatedGainPercent: gain,
          routePath: '/learn',
        ),
      );
    }

    // 4. Moduły Kursu OSK
    if (input.completedOskModulesCount < input.totalOskModulesCount) {
      final int remaining =
          input.totalOskModulesCount - input.completedOskModulesCount;
      final int gain = math.max(
        2,
        ((remaining / math.max(1, input.totalOskModulesCount)) * 10)
            .round()
            .clamp(2, 10),
      );
      candidates.add(
        WordBoostAction(
          description:
              '+$gain% szans: ukończ $remaining pozostałych modułów Kursu Teoretycznego OSK',
          estimatedGainPercent: gain,
          routePath: '/osk/course',
        ),
      );
    }

    // 5. Top 100 Pułapek WORD i czyszczenie błędów
    if (input.masteredTop100TrapsCount < input.totalTop100TrapsCount ||
        mistakesAndTrapsRatio < 0.85) {
      final int remainingTraps = math.max(
        0,
        input.totalTop100TrapsCount - input.masteredTop100TrapsCount,
      );
      final int gain = math.max(
        2,
        ((1.0 - mistakesAndTrapsRatio) * weightMistakesAndTraps * 100)
            .round()
            .clamp(2, 12),
      );
      candidates.add(
        WordBoostAction(
          description: remainingTraps > 0
              ? '+$gain% szans: opanuj $remainingTraps pytań z Top 100 Pułapek Egzaminacyjnych WORD'
              : '+$gain% szans: wyczyść ${input.activeWrongQuestionsCount} błędnych pytań w Centrum Powtórek',
          estimatedGainPercent: gain,
          routePath: remainingTraps > 0 ? '/learn/traps' : '/learn/saved',
        ),
      );
    }

    candidates.sort(
      (a, b) => b.estimatedGainPercent.compareTo(a.estimatedGainPercent),
    );

    if (candidates.length >= 3) {
      return candidates.sublist(0, 3);
    }

    final List<WordBoostAction> fallback = <WordBoostAction>[
      const WordBoostAction(
        description:
            '+2% szans: powtórz najtrudniejsze pytania w trybie Top 100 Pułapek WORD',
        estimatedGainPercent: 2,
        routePath: '/learn/traps',
      ),
      const WordBoostAction(
        description:
            '+2% szans: wykonaj kontrolną symulację egzaminu WORD dla utrzymania formy',
        estimatedGainPercent: 2,
        routePath: '/exam',
      ),
      const WordBoostAction(
        description:
            '+1% szans: utrwal znaki i pierwszeństwo przejazdu na skrzyżowaniach',
        estimatedGainPercent: 1,
        routePath: '/knowledge',
      ),
    ];

    for (final WordBoostAction fb in fallback) {
      if (candidates.length >= 3) break;
      if (!candidates.any((c) => c.description == fb.description)) {
        candidates.add(fb);
      }
    }

    return candidates.sublist(0, 3);
  }
}

class _ExamStabilityStats {
  final double ratio;
  final int passedCount;
  final double averageScore;

  const _ExamStabilityStats({
    required this.ratio,
    required this.passedCount,
    required this.averageScore,
  });
}

class _ThreePointStats {
  final double ratio;
  final int accuracyPercent;

  const _ThreePointStats({
    required this.ratio,
    required this.accuracyPercent,
  });
}

class _CurriculumCoverageStats {
  final double ratio;
  final int coveredCategoriesCount;
  final int totalCategoriesCount;
  final int blindSpotCount;

  const _CurriculumCoverageStats({
    required this.ratio,
    required this.coveredCategoriesCount,
    required this.totalCategoriesCount,
    required this.blindSpotCount,
  });
}
