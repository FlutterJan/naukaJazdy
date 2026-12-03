import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';

export 'package:nauka_jazdy/data/models/user_progress_model.dart'
    show MasteryLevel, SpacedRepetitionState;

/// Podsumowanie rozkładu pytań według poziomów opanowania SuperMemo SM-2.
@immutable
class SpacedRepetitionSummary {
  final int newCount;
  final int learningCount;
  final int hardMistakeCount;
  final int masteredCount;
  final int dueTodayCount;

  const SpacedRepetitionSummary({
    required this.newCount,
    required this.learningCount,
    required this.hardMistakeCount,
    required this.masteredCount,
    required this.dueTodayCount,
  });

  int get totalQuestions =>
      newCount + learningCount + hardMistakeCount + masteredCount;
}

/// Zegar używany przy wyliczaniu kolejki powtórek na dziś (można nadpisać w testach).
final reviewClockProvider = Provider<DateTime>((ref) => DateTime.now());

/// Provider zwracający priorytetową kolejkę pytań zaplanowanych do powtórki na dziś
/// (wg algorytmu SuperMemo SM-2) dla aktualnie wybranej kategorii prawa jazdy.
final dueForReviewQuestionsProvider = Provider<List<QuestionModel>>((ref) {
  final String licenseCode = ref.watch(
    appSettingsProvider.select((state) => state.licenseCategory.code),
  );
  ref.watch(progressRevisionProvider);

  final questionRepo = ref.watch(questionRepositoryProvider);
  final progressRepo = ref.watch(progressRepositoryProvider);
  final DateTime now = ref.watch(reviewClockProvider);

  if (!questionRepo.isInitialized || !progressRepo.isInitialized) {
    return const <QuestionModel>[];
  }

  return SpacedRepetitionService.buildDueReviewQueue(
    licenseCode: licenseCode,
    licenseQuestions: questionRepo.getAllQuestionsForLicense(licenseCode),
    progressRepo: progressRepo,
    now: now,
  );
});

/// Provider zwracający statystyki poziomów opanowania SM-2 dla aktywnej kategorii prawa jazdy.
final spacedRepetitionSummaryProvider = Provider<SpacedRepetitionSummary>((ref) {
  final String licenseCode = ref.watch(
    appSettingsProvider.select((state) => state.licenseCategory.code),
  );
  ref.watch(progressRevisionProvider);

  final questionRepo = ref.watch(questionRepositoryProvider);
  final progressRepo = ref.watch(progressRepositoryProvider);
  final DateTime now = ref.watch(reviewClockProvider);

  if (!questionRepo.isInitialized || !progressRepo.isInitialized) {
    return const SpacedRepetitionSummary(
      newCount: 0,
      learningCount: 0,
      hardMistakeCount: 0,
      masteredCount: 0,
      dueTodayCount: 0,
    );
  }

  return SpacedRepetitionService.getSummaryForLicense(
    licenseCode: licenseCode,
    licenseQuestions: questionRepo.getAllQuestionsForLicense(licenseCode),
    progressRepo: progressRepo,
    now: now,
  );
});

/// Fasada instancyjna [SpacedRepetitionService] delegująca do metod statycznych.
class SpacedRepetitionServiceClient {
  const SpacedRepetitionServiceClient._();

  /// Zapisuje odpowiedź w [ProgressRepository] i zwraca zaktualizowany stan SM-2.
  Future<SpacedRepetitionState> recordAnswer({
    required String licenseCode,
    required int questionId,
    required bool isCorrect,
    ProgressRepository? progressRepo,
    DateTime? answeredAt,
    int? quality,
  }) =>
      SpacedRepetitionService.recordAnswer(
        licenseCode: licenseCode,
        questionId: questionId,
        isCorrect: isCorrect,
        progressRepo: progressRepo,
        answeredAt: answeredAt,
        quality: quality,
      );
}

/// Inteligentny serwis powtórek oparty o algorytm SuperMemo SM-2.
abstract final class SpacedRepetitionService {
  static const SpacedRepetitionServiceClient instance =
      SpacedRepetitionServiceClient._();
  static const double initialEaseFactor = SpacedRepetitionState.initialEaseFactor;
  static const double minEaseFactor = SpacedRepetitionState.minEaseFactor;
  static const int masteryRepetitionsThreshold =
      SpacedRepetitionState.masteryRepetitionsThreshold;

  /// Zwraca datę obciętą do północy (początek dnia) na potrzeby porównań kalendarzowych.
  static DateTime normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Oblicza kolejny stan SM-2 po odpowiedzi użytkownika (`isCorrect` lub jawne `quality` 0..5).
  static SpacedRepetitionState evaluateAnswer({
    required SpacedRepetitionState current,
    required bool isCorrect,
    DateTime? now,
    int? quality,
  }) {
    return current.evaluateAnswer(
      isCorrect: isCorrect,
      now: now,
      quality: quality,
    );
  }

  /// Odczytuje aktualny (nie-nullowy) stan SM-2 dla podanego pytania i kategorii prawa jazdy.
  static SpacedRepetitionState getStateForQuestion({
    required String licenseCode,
    required int questionId,
    ProgressRepository? progressRepo,
    DateTime? now,
  }) {
    final repo = progressRepo ?? ProgressRepository.instance;
    return repo
        .getQuestionProgress(licenseCode, questionId)
        .toSm2State(fallbackNow: now);
  }

  /// Zapisuje odpowiedź (z Nauki lub Egzaminu) w [ProgressRepository]
  /// i zwraca zaktualizowany stan SM-2 pytania.
  static Future<SpacedRepetitionState> recordAnswer({
    required String licenseCode,
    required int questionId,
    required bool isCorrect,
    ProgressRepository? progressRepo,
    DateTime? answeredAt,
    int? quality,
  }) async {
    final repo = progressRepo ?? ProgressRepository.instance;
    await repo.recordQuestionAnswer(
      licenseCode: licenseCode,
      questionId: questionId,
      isCorrect: isCorrect,
      answeredAt: answeredAt,
      quality: quality,
    );
    return repo
        .getQuestionProgress(licenseCode, questionId)
        .toSm2State(fallbackNow: answeredAt);
  }

  /// Zwraca `true`, jeśli pytanie powinno trafić do kolejki powtórek na dzień [now].
  static bool isDueForReview(
    QuestionProgress progress, {
    DateTime? now,
  }) {
    if (progress.masteryLevel == MasteryLevel.newQuestion) {
      return false;
    }

    final DateTime today = normalizeDate(now ?? DateTime.now());
    final DateTime? rawNext = progress.nextReviewDate;
    if (rawNext == null) {
      return progress.masteryLevel == MasteryLevel.hardMistake;
    }

    final DateTime reviewDay = normalizeDate(rawNext);
    return !reviewDay.isAfter(today);
  }

  /// Buduje priorytetową kolejkę pytań do powtórki na dzień [now]:
  /// 1. Najpierw trudne błędy (`hardMistake`), posortowane od najczęstszych błędów.
  /// 2. Następnie pytania w trakcie nauki (`learning`) oraz opanowane (`mastered`) wymagalne dziś/zaległe.
  static List<QuestionModel> buildDueReviewQueue({
    required String licenseCode,
    required Iterable<QuestionModel> licenseQuestions,
    ProgressRepository? progressRepo,
    DateTime? now,
  }) {
    final repo = progressRepo ?? ProgressRepository.instance;
    final progressMap = repo.getProgressMapForLicense(licenseCode);
    final DateTime reference = now ?? DateTime.now();

    final List<({QuestionModel question, QuestionProgress progress})> due = [];
    for (final question in licenseQuestions) {
      final progress =
          progressMap[question.id] ?? QuestionProgress.unseen(question.id);
      if (isDueForReview(progress, now: reference)) {
        due.add((question: question, progress: progress));
      }
    }

    due.sort((a, b) {
      final int priorityCompare =
          _priorityRank(a.progress.masteryLevel)
              .compareTo(_priorityRank(b.progress.masteryLevel));
      if (priorityCompare != 0) return priorityCompare;

      final DateTime aDate =
          normalizeDate(a.progress.nextReviewDate ?? reference);
      final DateTime bDate =
          normalizeDate(b.progress.nextReviewDate ?? reference);
      final int dateCompare = aDate.compareTo(bDate);
      if (dateCompare != 0) return dateCompare;

      final int mistakeCompare =
          b.progress.mistakeCount.compareTo(a.progress.mistakeCount);
      if (mistakeCompare != 0) return mistakeCompare;

      return a.question.id.compareTo(b.question.id);
    });

    return List<QuestionModel>.unmodifiable(due.map((e) => e.question));
  }

  /// Oblicza pełne statystyki opanowania SM-2 dla podanej kategorii prawa jazdy.
  static SpacedRepetitionSummary getSummaryForLicense({
    required String licenseCode,
    required Iterable<QuestionModel> licenseQuestions,
    ProgressRepository? progressRepo,
    DateTime? now,
  }) {
    final repo = progressRepo ?? ProgressRepository.instance;
    final progressMap = repo.getProgressMapForLicense(licenseCode);
    final DateTime reference = now ?? DateTime.now();

    int newCount = 0;
    int learningCount = 0;
    int hardMistakeCount = 0;
    int masteredCount = 0;
    int dueTodayCount = 0;

    for (final question in licenseQuestions) {
      final progress =
          progressMap[question.id] ?? QuestionProgress.unseen(question.id);
      switch (progress.masteryLevel) {
        case MasteryLevel.newQuestion:
          newCount++;
        case MasteryLevel.learning:
          learningCount++;
        case MasteryLevel.hardMistake:
          hardMistakeCount++;
        case MasteryLevel.mastered:
          masteredCount++;
      }
      if (isDueForReview(progress, now: reference)) {
        dueTodayCount++;
      }
    }

    return SpacedRepetitionSummary(
      newCount: newCount,
      learningCount: learningCount,
      hardMistakeCount: hardMistakeCount,
      masteredCount: masteredCount,
      dueTodayCount: dueTodayCount,
    );
  }

  static int _priorityRank(MasteryLevel level) {
    return switch (level) {
      MasteryLevel.hardMistake => 0,
      MasteryLevel.learning => 1,
      MasteryLevel.mastered => 2,
      MasteryLevel.newQuestion => 3,
    };
  }
}

