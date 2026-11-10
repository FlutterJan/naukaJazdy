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

/// Provider udostępniający bezstanowy kalkulator gotowości egzaminacyjnej WORD.
final readinessCalculatorProvider = Provider<ReadinessCalculator>(
  (ref) => const ReadinessCalculator(),
);

/// Cztery wzajemnie rozłączne stany opanowania pytania przez kursanta.
enum QuestionKnowledgeBucket {
  mastered,
  learning,
  needsReview,
  unseen,
}

/// Podział całej puli pytań dla danej kategorii na 4 stany nauki.
@immutable
class QuestionKnowledgeBreakdown {
  final int masteredCount;
  final int learningCount;
  final int needsReviewCount;
  final int unseenCount;

  const QuestionKnowledgeBreakdown({
    this.masteredCount = 0,
    this.learningCount = 0,
    this.needsReviewCount = 0,
    this.unseenCount = 0,
  });

  int get totalQuestions =>
      masteredCount + learningCount + needsReviewCount + unseenCount;

  double get masteredRatio =>
      totalQuestions <= 0 ? 0.0 : masteredCount / totalQuestions;

  double get learningRatio =>
      totalQuestions <= 0 ? 0.0 : learningCount / totalQuestions;

  double get needsReviewRatio =>
      totalQuestions <= 0 ? 0.0 : needsReviewCount / totalQuestions;

  double get unseenRatio =>
      totalQuestions <= 0 ? 0.0 : unseenCount / totalQuestions;
}

/// Statystyka pojedynczego z 22 działów tematycznych na potrzeby analizy mocnych i słabych stron.
@immutable
class ThematicStrengthStat {
  final int categoryIndex;
  final String categoryName;
  final int totalQuestions;
  final int answeredQuestions;
  final int masteredCount;
  final int learningCount;
  final int activeWrongCount;
  final int totalMistakeEvents;

  const ThematicStrengthStat({
    required this.categoryIndex,
    required this.categoryName,
    required this.totalQuestions,
    required this.answeredQuestions,
    required this.masteredCount,
    required this.learningCount,
    required this.activeWrongCount,
    required this.totalMistakeEvents,
  });

  double get coverageRatio => totalQuestions <= 0
      ? 0.0
      : (answeredQuestions / totalQuestions).clamp(0.0, 1.0);

  double get accuracyRatio => answeredQuestions <= 0
      ? 0.0
      : ((answeredQuestions - activeWrongCount) / answeredQuestions)
          .clamp(0.0, 1.0);

  double get effectiveMasteryRatio => totalQuestions <= 0
      ? 0.0
      : ((masteredCount + 0.5 * learningCount) / totalQuestions)
          .clamp(0.0, 1.0);

  /// Wskaźnik siły działu (`0..100`) łączący skuteczność bezbłędnych odpowiedzi i pokrycie.
  double get strengthScorePercent {
    if (answeredQuestions <= 0) return 0.0;
    return ((0.70 * accuracyRatio + 0.30 * coverageRatio) * 100.0)
        .clamp(0.0, 100.0);
  }
}

/// Pełny raport gotowości egzaminacyjnej WORD (`0% – 99%`) oraz analiza działów.
@immutable
class WordReadinessReport {
  final String licenseCode;
  final int probabilityPercent;
  final double examComponentRatio;
  final double threePointMasteryRatio;
  final double thematicCoverageRatio;
  final int fullExamsConsideredCount;
  final double averageLast5Score;
  final int threePointTotalCount;
  final int threePointMasteredCount;
  final int threePointLearningCount;
  final int coveredCategoriesCount;
  final int totalCategoriesCount;
  final QuestionKnowledgeBreakdown breakdown;
  final List<ThematicStrengthStat> allCategoryStats;
  final List<ThematicStrengthStat> weakestTop3Categories;
  final List<ThematicStrengthStat> strongestTop3Categories;
  final ThematicStrengthStat? recommendedTrainingCategory;

  const WordReadinessReport({
    required this.licenseCode,
    required this.probabilityPercent,
    required this.examComponentRatio,
    required this.threePointMasteryRatio,
    required this.thematicCoverageRatio,
    required this.fullExamsConsideredCount,
    required this.averageLast5Score,
    required this.threePointTotalCount,
    required this.threePointMasteredCount,
    required this.threePointLearningCount,
    required this.coveredCategoriesCount,
    required this.totalCategoriesCount,
    required this.breakdown,
    required this.allCategoryStats,
    required this.weakestTop3Categories,
    required this.strongestTop3Categories,
    required this.recommendedTrainingCategory,
  });

  int get examPercent => (examComponentRatio * 100).round().clamp(0, 100);
  int get threePointPercent =>
      (threePointMasteryRatio * 100).round().clamp(0, 100);
  int get coveragePercent =>
      (thematicCoverageRatio * 100).round().clamp(0, 100);
}

/// Serwis analityczny wyliczający prawdopodobieństwo zdania egzaminu w WORD (`0% – 99%`)
/// według ważonego modelu:
/// - **40%** – średni wynik z ostatnich 5 pełnych symulacji egzaminu względem progu `68/74 pkt`,
/// - **35%** – procent opanowanych pytań za `3 pkt`,
/// - **25%** – pokrycie wszystkich 22 działów tematycznych.
class ReadinessCalculator {
  static const double weightRecentExams = 0.40;
  static const double weightThreePointMastery = 0.35;
  static const double weightThematicCoverage = 0.25;

  static const int recentExamsWindow = 5;
  static const int examPassingScore = WordExamGenerator.passingScore; // 68
  static const int examMaxScore = WordExamGenerator.maxPoints; // 74
  static const int thematicCategoriesTotal = QuestionRepository.thematicCategoryCount; // 22
  static const int maxProbabilityPercent = 99;

  const ReadinessCalculator();

  /// Klasyfikuje pojedynczy obiekt [QuestionProgress] do jednego ze stanów wiedzy.
  static QuestionKnowledgeBucket classifyProgress(QuestionProgress progress) {
    if (progress.status == QuestionStatus.wrong ||
        progress.masteryLevel == MasteryLevel.hardMistake) {
      return QuestionKnowledgeBucket.needsReview;
    }
    if (progress.masteryLevel == MasteryLevel.mastered) {
      return QuestionKnowledgeBucket.mastered;
    }
    if (progress.masteryLevel == MasteryLevel.learning ||
        progress.status == QuestionStatus.correct) {
      return QuestionKnowledgeBucket.learning;
    }
    return QuestionKnowledgeBucket.unseen;
  }

  /// Przelicza średni wynik pełnych egzaminów (`0..74 pkt`) na znormalizowany wynik (`0.0..1.0`)
  /// względem państwowego progu zdawalności `68/74 pkt`.
  static double normalizeExamScoreToThreshold(double averageScore) {
    if (averageScore <= 0) return 0.0;
    if (averageScore >= examPassingScore) {
      final double span = (examMaxScore - examPassingScore).toDouble();
      final double excessRatio =
          span <= 0 ? 1.0 : ((averageScore - examPassingScore) / span).clamp(0.0, 1.0);
      return 0.88 + excessRatio * 0.12;
    }
    return (averageScore / examPassingScore).clamp(0.0, 1.0) * 0.88;
  }

  /// Oblicza pełny raport gotowości dla wskazanej kategorii prawa jazdy na podstawie repozytoriów.
  WordReadinessReport calculateFromRepositories({
    required String licenseCode,
    QuestionRepository? questionRepository,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
  }) {
    final qRepo = questionRepository ?? QuestionRepository.instance;
    final pRepo = progressRepository ?? ProgressRepository.instance;
    final eRepo = examHistoryRepository ?? ExamHistoryRepository.instance;
    final normalizedCode = UserProgressModel.normalizeLicenseCode(licenseCode);

    if (!qRepo.isInitialized) {
      return WordReadinessReport(
        licenseCode: normalizedCode,
        probabilityPercent: 0,
        examComponentRatio: 0.0,
        threePointMasteryRatio: 0.0,
        thematicCoverageRatio: 0.0,
        fullExamsConsideredCount: 0,
        averageLast5Score: 0.0,
        threePointTotalCount: 0,
        threePointMasteredCount: 0,
        threePointLearningCount: 0,
        coveredCategoriesCount: 0,
        totalCategoriesCount: thematicCategoriesTotal,
        breakdown: const QuestionKnowledgeBreakdown(),
        allCategoryStats: const <ThematicStrengthStat>[],
        weakestTop3Categories: const <ThematicStrengthStat>[],
        strongestTop3Categories: const <ThematicStrengthStat>[],
        recommendedTrainingCategory: null,
      );
    }

    final allQuestions = qRepo.getAllQuestionsForLicense(normalizedCode);
    final byCategory = List<List<QuestionModel>>.generate(
      thematicCategoriesTotal,
      (idx) => qRepo.getQuestionsForThematicCategory(idx, normalizedCode),
      growable: false,
    );
    final progressMap = pRepo.isInitialized
        ? pRepo.getProgressMapForLicense(normalizedCode)
        : const <int, QuestionProgress>{};
    final attempts = eRepo.isInitialized
        ? eRepo.getAttempts(licenseCategory: normalizedCode, newestFirst: true)
        : const <ExamAttempt>[];

    return compute(
      licenseCode: normalizedCode,
      allLicenseQuestions: allQuestions,
      questionsByThematicCategory: byCategory,
      progressByQuestionId: progressMap,
      examAttempts: attempts,
    );
  }

  /// Czysta, deterministyczna funkcja obliczeniowa idealna do testów jednostkowych i UI.
  static WordReadinessReport compute({
    required String licenseCode,
    required List<QuestionModel> allLicenseQuestions,
    required List<List<QuestionModel>> questionsByThematicCategory,
    required Map<int, QuestionProgress> progressByQuestionId,
    required List<ExamAttempt> examAttempts,
    List<String> categoryNames = dashboardThematicCategories,
  }) {
    final String normalizedCode =
        UserProgressModel.normalizeLicenseCode(licenseCode);

    // 1. Podział wszystkich unikalnych pytań na 4 stany + analiza pytań za 3 pkt.
    int mastered = 0;
    int learning = 0;
    int needsReview = 0;
    int unseen = 0;

    int threePtTotal = 0;
    int threePtMastered = 0;
    int threePtLearning = 0;

    final Set<int> seenIds = <int>{};
    for (final q in allLicenseQuestions) {
      if (!seenIds.add(q.id)) continue;
      final progress =
          progressByQuestionId[q.id] ?? QuestionProgress.unseen(q.id);
      final bucket = classifyProgress(progress);

      switch (bucket) {
        case QuestionKnowledgeBucket.mastered:
          mastered++;
        case QuestionKnowledgeBucket.learning:
          learning++;
        case QuestionKnowledgeBucket.needsReview:
          needsReview++;
        case QuestionKnowledgeBucket.unseen:
          unseen++;
      }

      if (q.points == 3) {
        threePtTotal++;
        if (bucket == QuestionKnowledgeBucket.mastered) {
          threePtMastered++;
        } else if (bucket == QuestionKnowledgeBucket.learning) {
          threePtLearning++;
        }
      }
    }

    final QuestionKnowledgeBreakdown breakdown = QuestionKnowledgeBreakdown(
      masteredCount: mastered,
      learningCount: learning,
      needsReviewCount: needsReview,
      unseenCount: unseen,
    );

    final double threePointRatio = threePtTotal <= 0
        ? 0.0
        : ((threePtMastered + 0.5 * threePtLearning) / threePtTotal)
            .clamp(0.0, 1.0);

    // 2. Ostatnie 5 pełnych symulacji egzaminu (74 pkt) względem progu 68 pkt.
    final List<ExamAttempt> sortedFullAttempts = examAttempts
        .where(
          (a) =>
              a.licenseCategory == normalizedCode &&
              a.maxPoints >= examMaxScore,
        )
        .toList(growable: false)
      ..sort((a, b) => b.date.compareTo(a.date));

    final List<ExamAttempt> last5 =
        sortedFullAttempts.take(recentExamsWindow).toList(growable: false);
    final int fullCount = last5.length;
    final double avgScore = fullCount == 0
        ? 0.0
        : last5.fold<int>(0, (sum, item) => sum + item.score) / fullCount;
    final double examRatio = normalizeExamScoreToThreshold(avgScore);

    // 3. Pokrycie wszystkich 22 działów tematycznych i statystyki błędów wg działów.
    final int catCount = math.max(
      thematicCategoriesTotal,
      questionsByThematicCategory.length,
    );
    final List<ThematicStrengthStat> stats = <ThematicStrengthStat>[];
    double coverageRatioSum = 0.0;
    int coveredCategories = 0;

    for (int i = 0; i < catCount; i++) {
      final List<QuestionModel> catQuestions =
          i < questionsByThematicCategory.length
              ? questionsByThematicCategory[i]
              : const <QuestionModel>[];
      final String catName = i < categoryNames.length
          ? categoryNames[i]
          : 'Dział ${i + 1}';

      int catTotal = 0;
      int catAnswered = 0;
      int catMastered = 0;
      int catLearning = 0;
      int catActiveWrong = 0;
      int catMistakeEvents = 0;
      final Set<int> catSeenIds = <int>{};

      for (final q in catQuestions) {
        if (!catSeenIds.add(q.id)) continue;
        catTotal++;
        final progress =
            progressByQuestionId[q.id] ?? QuestionProgress.unseen(q.id);
        final bucket = classifyProgress(progress);

        if (bucket != QuestionKnowledgeBucket.unseen) {
          catAnswered++;
        }
        if (bucket == QuestionKnowledgeBucket.mastered) {
          catMastered++;
        } else if (bucket == QuestionKnowledgeBucket.learning) {
          catLearning++;
        } else if (bucket == QuestionKnowledgeBucket.needsReview) {
          catActiveWrong++;
        }

        final int mistakeSum = progress.mistakeCount > 0
            ? progress.mistakeCount
            : (bucket == QuestionKnowledgeBucket.needsReview ? 1 : 0);
        catMistakeEvents += mistakeSum;
      }

      final stat = ThematicStrengthStat(
        categoryIndex: i,
        categoryName: catName,
        totalQuestions: catTotal,
        answeredQuestions: catAnswered,
        masteredCount: catMastered,
        learningCount: catLearning,
        activeWrongCount: catActiveWrong,
        totalMistakeEvents: catMistakeEvents,
      );
      stats.add(stat);
      coverageRatioSum += stat.coverageRatio;
      if (catAnswered > 0) {
        coveredCategories++;
      }
    }

    final double thematicCoverage = catCount <= 0
        ? 0.0
        : (coverageRatioSum / catCount).clamp(0.0, 1.0);

    // Top 3 najsłabsze działy (z największą liczbą popełnionych błędów).
    final List<ThematicStrengthStat> weakest = stats
        .where((s) => s.totalQuestions > 0 && s.totalMistakeEvents > 0)
        .toList(growable: false)
      ..sort((a, b) {
        final byMistakes = b.totalMistakeEvents.compareTo(a.totalMistakeEvents);
        if (byMistakes != 0) return byMistakes;
        final byActive = b.activeWrongCount.compareTo(a.activeWrongCount);
        if (byActive != 0) return byActive;
        final byAccuracy = a.accuracyRatio.compareTo(b.accuracyRatio);
        if (byAccuracy != 0) return byAccuracy;
        return a.categoryIndex.compareTo(b.categoryIndex);
      });
    final List<ThematicStrengthStat> weakestTop3 =
        weakest.take(3).toList(growable: false);

    // Top 3 najmocniejsze działy (wyćwiczone z najwyższą skutecznością i opanowaniem).
    final Set<int> weakIndices =
        weakestTop3.map((e) => e.categoryIndex).toSet();
    final List<ThematicStrengthStat> strongestCandidates = stats
        .where(
          (s) =>
              s.totalQuestions > 0 &&
              s.answeredQuestions > 0 &&
              !weakIndices.contains(s.categoryIndex),
        )
        .toList(growable: false)
      ..sort((a, b) {
        final byStrength =
            b.strengthScorePercent.compareTo(a.strengthScorePercent);
        if (byStrength != 0) return byStrength;
        final byMastery =
            b.effectiveMasteryRatio.compareTo(a.effectiveMasteryRatio);
        if (byMastery != 0) return byMastery;
        return a.categoryIndex.compareTo(b.categoryIndex);
      });
    final List<ThematicStrengthStat> strongestTop3 =
        strongestCandidates.take(3).toList(growable: false);

    // Wybór działu rekomendowanego do przycisku „Trenuj najsłabszy dział”.
    ThematicStrengthStat? recommended;
    if (weakestTop3.isNotEmpty) {
      recommended = weakestTop3.first;
    } else {
      final nonEmpty = stats.where((s) => s.totalQuestions > 0).toList();
      if (nonEmpty.isNotEmpty) {
        // Jeśli kursant nie ma jeszcze błędów, wskazujemy kluczowy dział o najniższym pokryciu.
        nonEmpty.sort((a, b) {
          final byCov = a.coverageRatio.compareTo(b.coverageRatio);
          if (byCov != 0) return byCov;
          // Preferujemy dział 7 („Pierwszeństwo przejazdu”) przy równym pokryciu początkowym.
          if (a.categoryIndex == 7) return -1;
          if (b.categoryIndex == 7) return 1;
          return a.categoryIndex.compareTo(b.categoryIndex);
        });
        recommended = nonEmpty.first;
      }
    }

    // Końcowy wynik prawdopodobieństwa zdania WORD: 0% - 99%.
    final double weightedTotal = (weightRecentExams * examRatio) +
        (weightThreePointMastery * threePointRatio) +
        (weightThematicCoverage * thematicCoverage);
    final int probability =
        (weightedTotal * 100.0).round().clamp(0, maxProbabilityPercent);

    return WordReadinessReport(
      licenseCode: normalizedCode,
      probabilityPercent: probability,
      examComponentRatio: examRatio,
      threePointMasteryRatio: threePointRatio,
      thematicCoverageRatio: thematicCoverage,
      fullExamsConsideredCount: fullCount,
      averageLast5Score: avgScore,
      threePointTotalCount: threePtTotal,
      threePointMasteredCount: threePtMastered,
      threePointLearningCount: threePtLearning,
      coveredCategoriesCount: coveredCategories,
      totalCategoriesCount: catCount,
      breakdown: breakdown,
      allCategoryStats: List<ThematicStrengthStat>.unmodifiable(stats),
      weakestTop3Categories: List<ThematicStrengthStat>.unmodifiable(weakestTop3),
      strongestTop3Categories:
          List<ThematicStrengthStat>.unmodifiable(strongestTop3),
      recommendedTrainingCategory: recommended,
    );
  }
}
