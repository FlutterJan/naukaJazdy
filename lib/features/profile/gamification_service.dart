import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:nauka_jazdy/features/profile/widgets/gamification_widgets.dart';

/// Provider udostępniający singleton [GamificationService].
final gamificationServiceProvider = Provider<GamificationService>(
  (ref) => GamificationService.instance,
);

/// Provider sygnału odświeżania widoków po zmianie postępu grywalizacji.
final gamificationRevisionProvider =
    NotifierProvider<GamificationRevisionNotifier, int>(
  GamificationRevisionNotifier.new,
);

class GamificationRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Identyfikatory wszystkich 12 odznak osiągnięć dostępnych w aplikacji.
enum AchievementId {
  firstWheel,
  signMaster,
  sniper74,
  trapSlayer,
  streak7Days,
  firstDailyGoal,
  streak3Days,
  firstPass,
  examHatTrick,
  sprintWinner,
  suddenDeath15,
  allTopicsVeteran,
  wordStressResistant,
}

/// Dzienna aktywność użytkownika zapisana dla konkretnej daty (`YYYY-MM-DD`).
@immutable
class DailyActivityRecord {
  final int questionsAnswered;
  final int examsCompleted;

  const DailyActivityRecord({
    this.questionsAnswered = 0,
    this.examsCompleted = 0,
  });

  /// Dzień zalicza się do Daily Streak po rozwiązaniu min. 20 pytań LUB 1 egzaminu próbnego.
  bool get qualifiesForStreak =>
      questionsAnswered >= GamificationService.minQuestionsForStreak ||
      examsCompleted >= GamificationService.minExamsForStreak;

  DailyActivityRecord copyWith({
    int? questionsAnswered,
    int? examsCompleted,
  }) {
    return DailyActivityRecord(
      questionsAnswered: questionsAnswered ?? this.questionsAnswered,
      examsCompleted: examsCompleted ?? this.examsCompleted,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'questions': questionsAnswered,
        'exams': examsCompleted,
      };

  factory DailyActivityRecord.fromJson(Map<String, dynamic> json) {
    final int q = (json['questions'] as num?)?.toInt() ?? 0;
    final int e = (json['exams'] as num?)?.toInt() ?? 0;
    return DailyActivityRecord(
      questionsAnswered: q < 0 ? 0 : q,
      examsCompleted: e < 0 ? 0 : e,
    );
  }
}

/// Pojedynczy dzień tygodnia (`Pn..Nd`) w animowanym kalendarzu aktywności.
@immutable
class WeekDayActivity {
  final DateTime date;
  final int weekday;
  final String shortLabelKey;
  final int questionsCount;
  final int examsCount;
  final bool isCompleted;
  final bool isToday;
  final bool isFuture;

  const WeekDayActivity({
    required this.date,
    required this.weekday,
    required this.shortLabelKey,
    required this.questionsCount,
    required this.examsCount,
    required this.isCompleted,
    required this.isToday,
    required this.isFuture,
  });

  bool get isPartial =>
      !isCompleted && !isFuture && (questionsCount > 0 || examsCount > 0);
}

/// Pojedyncza odznaka osiągnięcia użytkownika z aktualnym postępem.
@immutable
class AchievementBadge {
  final AchievementId id;
  final String titleKey;
  final String descriptionKey;
  final IconData icon;
  final Color accentColor;
  final int currentValue;
  final int targetValue;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  const AchievementBadge({
    required this.id,
    required this.titleKey,
    required this.descriptionKey,
    required this.icon,
    required this.accentColor,
    required this.currentValue,
    required this.targetValue,
    required this.isUnlocked,
    this.unlockedAt,
  });

  double get progressRatio {
    if (isUnlocked) return 1.0;
    if (targetValue <= 0) return 0.0;
    return (currentValue / targetValue).clamp(0.0, 1.0);
  }
}

/// Pełny snapshot grywalizacji w stylu Duolingo (Streak, Kalendarz Pn–Nd, Dzienny Cel, 12 Odznak).
@immutable
class GamificationSnapshot {
  final int currentStreakDays;
  final int bestStreakDays;
  final bool isTodayQualifiedForStreak;
  final int todayQuestionsCount;
  final int todayExamsCount;
  final int dailyGoalTarget;
  final List<WeekDayActivity> weekDays;
  final List<AchievementBadge> achievements;
  final int current3PtCorrectStreak;
  final int best3PtCorrectStreak;

  const GamificationSnapshot({
    required this.currentStreakDays,
    required this.bestStreakDays,
    required this.isTodayQualifiedForStreak,
    required this.todayQuestionsCount,
    required this.todayExamsCount,
    required this.dailyGoalTarget,
    required this.weekDays,
    required this.achievements,
    required this.current3PtCorrectStreak,
    required this.best3PtCorrectStreak,
  });

  double get dailyGoalRatio => dailyGoalTarget <= 0
      ? 0.0
      : (todayQuestionsCount / dailyGoalTarget).clamp(0.0, 1.0);

  bool get isDailyGoalCompleted =>
      dailyGoalTarget > 0 && todayQuestionsCount >= dailyGoalTarget;

  int get remainingTodayQuestions =>
      math.max(0, dailyGoalTarget - todayQuestionsCount);

  int get unlockedCount =>
      achievements.where((badge) => badge.isUnlocked).length;
}

/// System grywalizacji w stylu Duolingo:
/// - **Daily Streak** (min. 20 pytań lub 1 egzamin dziennie) + kalendarz tygodnia `Pn Wt Śr Cz Pt So Nd`
/// - **Dzienny Cel (Daily Goal Ring)** np. `35 / 50 pytań dzisiaj`
/// - **12 Odznak Osiągnięć** z trwałym zapisem daty odblokowania w `SharedPreferences`.
class GamificationService {
  static const String storageKey = 'gamification_state_v1';
  static const String signQuizBestScoreKey = 'road_sign_quiz_best_score_v1';
  static const int minQuestionsForStreak = 20;
  static const int minExamsForStreak = 1;
  static const int totalBadgesCount = 13;

  static const List<String> weekdayShortKeys = <String>[
    'Pn',
    'Wt',
    'Śr',
    'Cz',
    'Pt',
    'So',
    'Nd',
  ];

  static final GamificationService instance = GamificationService._internal();

  factory GamificationService() => instance;

  GamificationService._internal();

  @visibleForTesting
  GamificationService.detached();

  SharedPreferences? _loadedPrefs;
  String? _lastRawJson;
  bool _isInitialized = false;

  final Map<String, DailyActivityRecord> _dailyActivity =
      <String, DailyActivityRecord>{};
  final Map<String, DateTime> _unlockedAchievementDates = <String, DateTime>{};
  int _current3PtStreak = 0;
  int _best3PtStreak = 0;
  int _bestStreakDays = 0;
  int _totalQuestionsAnswered = 0;

  bool get isInitialized => _isInitialized;

  void resetCache() {
    _loadedPrefs = null;
    _lastRawJson = null;
    _isInitialized = false;
    _dailyActivity.clear();
    _unlockedAchievementDates.clear();
    _current3PtStreak = 0;
    _best3PtStreak = 0;
    _bestStreakDays = 0;
    _totalQuestionsAnswered = 0;
  }

  static String dateKeyFor(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  void syncFromPrefs(SharedPreferences prefs) {
    final String? rawJson = prefs.getString(storageKey);
    if (_isInitialized &&
        identical(_loadedPrefs, prefs) &&
        _lastRawJson == rawJson) {
      return;
    }

    _loadedPrefs = prefs;
    _lastRawJson = rawJson;
    _dailyActivity.clear();
    _unlockedAchievementDates.clear();
    _current3PtStreak = 0;
    _best3PtStreak = 0;
    _bestStreakDays = 0;
    _totalQuestionsAnswered = 0;

    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is Map<String, dynamic>) {
          final rawDaily = decoded['dailyActivity'];
          if (rawDaily is Map) {
            for (final entry in rawDaily.entries) {
              if (entry.value is Map) {
                _dailyActivity[entry.key.toString()] =
                    DailyActivityRecord.fromJson(
                  Map<String, dynamic>.from(entry.value as Map),
                );
              }
            }
          }

          final rawUnlocked = decoded['unlockedAchievements'];
          if (rawUnlocked is Map) {
            for (final entry in rawUnlocked.entries) {
              final dt = DateTime.tryParse(entry.value?.toString() ?? '');
              if (dt != null) {
                _unlockedAchievementDates[entry.key.toString()] = dt;
              }
            }
          }

          _current3PtStreak =
              math.max(0, (decoded['current3PtStreak'] as num?)?.toInt() ?? 0);
          _best3PtStreak =
              math.max(0, (decoded['best3PtStreak'] as num?)?.toInt() ?? 0);
          _bestStreakDays =
              math.max(0, (decoded['bestStreakDays'] as num?)?.toInt() ?? 0);
          _totalQuestionsAnswered = math.max(
            0,
            (decoded['totalQuestionsAnswered'] as num?)?.toInt() ?? 0,
          );
        }
      } catch (_) {
        // Przy uszkodzonym JSON startujemy czysto bez przerywania działania aplikacji.
      }
    }

    _isInitialized = true;
  }

  Future<void> ensureInitialized({SharedPreferences? prefs}) async {
    final targetPrefs =
        prefs ?? _loadedPrefs ?? await SharedPreferences.getInstance();
    syncFromPrefs(targetPrefs);
  }

  Future<void> recordQuestionAnswered({
    required bool isCorrect,
    int? points,
    DateTime? timestamp,
    SharedPreferences? prefs,
  }) async {
    await ensureInitialized(prefs: prefs);
    final DateTime ts = timestamp ?? DateTime.now();
    final String key = dateKeyFor(ts);

    final existing = _dailyActivity[key] ?? const DailyActivityRecord();
    _dailyActivity[key] = existing.copyWith(
      questionsAnswered: existing.questionsAnswered + 1,
    );
    _totalQuestionsAnswered += 1;

    if (points == 3) {
      if (isCorrect) {
        _current3PtStreak += 1;
        if (_current3PtStreak > _best3PtStreak) {
          _best3PtStreak = _current3PtStreak;
        }
      } else {
        _current3PtStreak = 0;
      }
    }

    await _persist();
    unawaited(
      NotificationService.instance.syncIfInitialized(
        prefs: prefs ?? _loadedPrefs,
      ),
    );
  }

  Future<void> recordExamCompleted({
    DateTime? timestamp,
    SharedPreferences? prefs,
  }) async {
    await ensureInitialized(prefs: prefs);
    final DateTime ts = timestamp ?? DateTime.now();
    final String key = dateKeyFor(ts);

    final existing = _dailyActivity[key] ?? const DailyActivityRecord();
    _dailyActivity[key] = existing.copyWith(
      examsCompleted: existing.examsCompleted + 1,
    );

    await _persist();
    unawaited(
      NotificationService.instance.syncIfInitialized(
        prefs: prefs ?? _loadedPrefs,
      ),
    );
  }

  /// Czy odznaka „🛡️ Odporny na Stres WORD” została zdobyta.
  bool get isWordStressResistantUnlocked =>
      _unlockedAchievementDates.containsKey(
        AchievementId.wordStressResistant.name,
      );

  /// Odblokowuje specjalną odznakę za zdanie Trybu Stresu Egzaminacyjnego WORD (`>= 68/74 pkt`).
  Future<bool> unlockWordStressResistantBadge({
    SharedPreferences? prefs,
    DateTime? now,
  }) async {
    await ensureInitialized(prefs: prefs);
    final String key = AchievementId.wordStressResistant.name;
    final bool alreadyUnlocked = _unlockedAchievementDates.containsKey(key);
    if (!alreadyUnlocked) {
      _unlockedAchievementDates[key] = now ?? DateTime.now();
      await _persist();
    }
    return !alreadyUnlocked;
  }

  Future<void> _persist() async {
    final prefs = _loadedPrefs ?? await SharedPreferences.getInstance();
    _loadedPrefs = prefs;

    // Zachowujemy maksymalnie ostatnie 400 dni historii aktywności.
    if (_dailyActivity.length > 400) {
      final sortedKeys = _dailyActivity.keys.toList()..sort();
      final int toRemove = _dailyActivity.length - 400;
      for (int i = 0; i < toRemove; i++) {
        _dailyActivity.remove(sortedKeys[i]);
      }
    }

    final encoded = jsonEncode(<String, dynamic>{
      'dailyActivity': <String, dynamic>{
        for (final entry in _dailyActivity.entries)
          entry.key: entry.value.toJson(),
      },
      'unlockedAchievements': <String, String>{
        for (final entry in _unlockedAchievementDates.entries)
          entry.key: entry.value.toIso8601String(),
      },
      'current3PtStreak': _current3PtStreak,
      'best3PtStreak': _best3PtStreak,
      'bestStreakDays': _bestStreakDays,
      'totalQuestionsAnswered': _totalQuestionsAnswered,
    });
    _lastRawJson = encoded;
    await prefs.setString(storageKey, encoded);
  }

  /// Buduje aktualny [GamificationSnapshot] w oparciu o zapis grywalizacji oraz repozytoria aplikacji.
  GamificationSnapshot buildSnapshot({
    required LicenseCategory licenseCategory,
    required DailyStudyGoal dailyGoal,
    SharedPreferences? prefs,
    QuestionRepository? questionRepository,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DateTime? now,
  }) {
    if (prefs != null) {
      syncFromPrefs(prefs);
    }

    final qRepo = questionRepository ?? QuestionRepository.instance;
    final pRepo = progressRepository ?? ProgressRepository.instance;
    final eRepo = examHistoryRepository ?? ExamHistoryRepository.instance;
    final DateTime reference = now ?? DateTime.now();

    final Map<String, int> progressQuestionsByDay = <String, int>{};
    if (pRepo.isInitialized) {
      for (final code in UserProgressModel.supportedLicenses) {
        final map = pRepo.getProgressMapForLicense(code);
        for (final item in map.values) {
          final answeredAt = item.lastAnsweredAt;
          if (answeredAt == null) continue;
          final k = dateKeyFor(answeredAt);
          progressQuestionsByDay[k] = (progressQuestionsByDay[k] ?? 0) + 1;
        }
      }
    }

    final List<ExamAttempt> allAttempts = eRepo.isInitialized
        ? eRepo.getAttempts(newestFirst: true)
        : const <ExamAttempt>[];
    final Map<String, int> attemptsByDay = <String, int>{};
    for (final attempt in allAttempts) {
      final k = dateKeyFor(attempt.date);
      attemptsByDay[k] = (attemptsByDay[k] ?? 0) + 1;
    }

    final Set<String> allKeys = <String>{
      ..._dailyActivity.keys,
      ...progressQuestionsByDay.keys,
      ...attemptsByDay.keys,
    };

    final Map<String, DailyActivityRecord> mergedDaily =
        <String, DailyActivityRecord>{};
    for (final key in allKeys) {
      final stored = _dailyActivity[key];
      final int qCount = math.max(
        stored?.questionsAnswered ?? 0,
        progressQuestionsByDay[key] ?? 0,
      );
      final int eCount = math.max(
        stored?.examsCompleted ?? 0,
        attemptsByDay[key] ?? 0,
      );
      mergedDaily[key] = DailyActivityRecord(
        questionsAnswered: qCount,
        examsCompleted: eCount,
      );
    }

    // Statystyki potrzebne do 12 odznak
    final String licCode = licenseCategory.code;
    final int licIndex = licenseCategory.legacyIndex;
    final int signQuizBest =
        (prefs ?? _loadedPrefs)?.getInt(signQuizBestScoreKey) ?? 0;

    int suddenDeathBest = 0;
    bool sprintPassed = false;
    final targetPrefs = prefs ?? _loadedPrefs;
    if (targetPrefs != null) {
      for (int idx = 0; idx < LicenseCategory.values.length; idx++) {
        final sd =
            ExamFormatStatsStore.readSuddenDeathBestStreak(targetPrefs, idx);
        if (sd > suddenDeathBest) suddenDeathBest = sd;
        final sprint =
            ExamFormatStatsStore.readSprintLastResult(targetPrefs, idx);
        if (sprint != null && sprint.passed) {
          sprintPassed = true;
        }
      }
      final currentSd =
          ExamFormatStatsStore.readSuddenDeathBestStreak(targetPrefs, licIndex);
      if (currentSd > suddenDeathBest) suddenDeathBest = currentSd;
    }

    int signTotal = 0;
    int signCorrect = 0;
    int coveredCategoriesCount = 0;
    if (qRepo.isInitialized && pRepo.isInitialized) {
      final progressMap = pRepo.getProgressMapForLicense(licCode);
      final Set<int> seenSignIds = <int>{};

      for (int cat = 0; cat < QuestionRepository.thematicCategoryCount; cat++) {
        final catQs = qRepo.getQuestionsForThematicCategory(cat, licCode);
        bool anyAnswered = false;
        for (final q in catQs) {
          final p = progressMap[q.id];
          if (p != null && p.isAnswered) {
            anyAnswered = true;
          }
          if (cat <= 4 && seenSignIds.add(q.id)) {
            signTotal++;
            if (p != null && p.status == QuestionStatus.correct) {
              signCorrect++;
            }
          }
        }
        if (anyAnswered) coveredCategoriesCount++;
      }
    }

    // Liczymy streak 3-pkt również z unikalnych bezbłędnych pytań 3-pkt jeśli nie był inkrementowany ręcznie.
    int resolvedBest3Pt = _best3PtStreak;
    if (qRepo.isInitialized && pRepo.isInitialized && resolvedBest3Pt < 50) {
      final progressMap = pRepo.getProgressMapForLicense(licCode);
      int flawless3Pt = 0;
      for (final q in qRepo.getAllQuestionsForLicense(licCode)) {
        if (q.points != 3) continue;
        final p = progressMap[q.id];
        if (p != null &&
            p.status == QuestionStatus.correct &&
            p.mistakeCount == 0) {
          flawless3Pt++;
        }
      }
      if (flawless3Pt > resolvedBest3Pt) {
        resolvedBest3Pt = flawless3Pt;
      }
    }

    final snapshot = computeSnapshot(
      dailyRecords: mergedDaily,
      dailyGoalTarget: dailyGoal.questions,
      examAttempts: allAttempts,
      signQuizBestScore: signQuizBest,
      signCategoryCorrectCount: signCorrect,
      signCategoryTotalCount: signTotal,
      coveredCategoriesCount: coveredCategoriesCount,
      suddenDeathBestStreak: suddenDeathBest,
      sprintPassed: sprintPassed,
      current3PtCorrectStreak: _current3PtStreak,
      best3PtCorrectStreak: resolvedBest3Pt,
      historicalBestStreakDays: _bestStreakDays,
      persistedUnlockDates: _unlockedAchievementDates,
      now: reference,
    );

    if (snapshot.bestStreakDays > _bestStreakDays) {
      _bestStreakDays = snapshot.bestStreakDays;
    }

    bool unlockedChanged = false;
    for (final badge in snapshot.achievements) {
      if (badge.isUnlocked &&
          !_unlockedAchievementDates.containsKey(badge.id.name)) {
        _unlockedAchievementDates[badge.id.name] =
            badge.unlockedAt ?? reference;
        unlockedChanged = true;
      }
    }
    if (unlockedChanged && targetPrefs != null) {
      _persist();
    }

    return snapshot;
  }

  /// Czysta, deterministyczna funkcja wyliczająca passę, kalendarz tygodnia (Pn..Nd),
  /// postęp dziennego celu oraz wszystkie 12 odznak osiągnięć.
  static GamificationSnapshot computeSnapshot({
    required Map<String, DailyActivityRecord> dailyRecords,
    int dailyGoalTarget = 50,
    List<ExamAttempt> examAttempts = const <ExamAttempt>[],
    int signQuizBestScore = 0,
    int signCategoryCorrectCount = 0,
    int signCategoryTotalCount = 0,
    int coveredCategoriesCount = 0,
    int suddenDeathBestStreak = 0,
    bool sprintPassed = false,
    int current3PtCorrectStreak = 0,
    int best3PtCorrectStreak = 0,
    int historicalBestStreakDays = 0,
    Map<String, DateTime> persistedUnlockDates = const <String, DateTime>{},
    DateTime? now,
  }) {
    final DateTime ref = now ?? DateTime.now();
    final DateTime today = _dayOnly(ref);
    final String todayKey = dateKeyFor(today);
    final DailyActivityRecord todayRecord =
        dailyRecords[todayKey] ?? const DailyActivityRecord();

    // 1. Wyliczanie Daily Streak (min. 20 pytań LUB 1 egzamin dziennie)
    bool isQualified(DateTime d) =>
        dailyRecords[dateKeyFor(d)]?.qualifiesForStreak ?? false;

    int currentStreak = 0;
    DateTime? cursor;
    if (isQualified(today)) {
      cursor = today;
    } else {
      final yesterday = today.subtract(const Duration(days: 1));
      if (isQualified(yesterday)) {
        cursor = yesterday;
      }
    }
    while (cursor != null && isQualified(cursor)) {
      currentStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    // Maksymalny historyczny streak ze wszystkich zapisanych dni
    final int computedBestStreak = math.max(
      math.max(currentStreak, historicalBestStreakDays),
      _computeLongestStreak(dailyRecords),
    );

    // 2. Kalendarz bieżącego tygodnia (Poniedziałek -> Niedziela)
    final DateTime monday = today.subtract(Duration(days: today.weekday - 1));
    final List<WeekDayActivity> weekDays = List<WeekDayActivity>.generate(7, (i) {
      final DateTime dayDate = monday.add(Duration(days: i));
      final rec = dailyRecords[dateKeyFor(dayDate)] ?? const DailyActivityRecord();
      return WeekDayActivity(
        date: dayDate,
        weekday: dayDate.weekday,
        shortLabelKey: weekdayShortKeys[i],
        questionsCount: rec.questionsAnswered,
        examsCount: rec.examsCompleted,
        isCompleted: rec.qualifiesForStreak,
        isToday: dayDate == today,
        isFuture: dayDate.isAfter(today),
      );
    }, growable: false);

    // 3. Ocena warunków wszystkich 12 odznak
    final int examsCount = examAttempts.length;
    int bestFullScore = 0;
    int passedFullExamsCount = 0;
    bool sprintPassedFromAttempts = sprintPassed;

    for (final attempt in examAttempts) {
      if (attempt.maxPoints >= WordExamGenerator.maxPoints) {
        if (attempt.score > bestFullScore) bestFullScore = attempt.score;
        if (attempt.passed || attempt.score >= WordExamGenerator.passingScore) {
          passedFullExamsCount++;
        }
      } else if (attempt.maxPoints == WordExamGenerator.sprintMaxPoints &&
          attempt.passed) {
        sprintPassedFromAttempts = true;
      }
    }

    final int signPercent = signCategoryTotalCount > 0 &&
            signCategoryCorrectCount >= signCategoryTotalCount
        ? 100
        : math.max(
            (signQuizBestScore * 10).clamp(0, 100),
            signCategoryTotalCount > 0
                ? ((signCategoryCorrectCount / signCategoryTotalCount) * 100)
                    .floor()
                    .clamp(0, 99)
                : 0,
          );

    final bool anyDailyGoalReached = dailyGoalTarget > 0 &&
        dailyRecords.values.any((r) => r.questionsAnswered >= dailyGoalTarget);

    AchievementBadge makeBadge({
      required AchievementId id,
      required String titleKey,
      required String descriptionKey,
      required IconData icon,
      required Color accentColor,
      required int currentValue,
      required int targetValue,
      required bool conditionMet,
    }) {
      final DateTime? savedUnlock = persistedUnlockDates[id.name];
      final bool unlocked = conditionMet || savedUnlock != null;
      return AchievementBadge(
        id: id,
        titleKey: titleKey,
        descriptionKey: descriptionKey,
        icon: icon,
        accentColor: accentColor,
        currentValue: unlocked ? targetValue : currentValue.clamp(0, targetValue),
        targetValue: targetValue,
        isUnlocked: unlocked,
        unlockedAt: unlocked ? (savedUnlock ?? ref) : null,
      );
    }

    final List<AchievementBadge> badges = <AchievementBadge>[
      makeBadge(
        id: AchievementId.firstWheel,
        titleKey: 'Pierwsze Kółko',
        descriptionKey: 'Ukończ swój pierwszy egzamin próbny w aplikacji.',
        icon: CupertinoIcons.car_detailed,
        accentColor: AppColors.primary,
        currentValue: examsCount,
        targetValue: 1,
        conditionMet: examsCount >= 1,
      ),
      makeBadge(
        id: AchievementId.signMaster,
        titleKey: 'Mistrz Znaków',
        descriptionKey:
            'Osiągnij 100% poprawności w działach znaków lub 10/10 w Quizie Znaków.',
        icon: CupertinoIcons.exclamationmark_triangle_fill,
        accentColor: AppColors.warning,
        currentValue: signPercent,
        targetValue: 100,
        conditionMet: signPercent >= 100,
      ),
      makeBadge(
        id: AchievementId.sniper74,
        titleKey: 'Snajper 74/74',
        descriptionKey:
            'Zdobądź maksymalny wynik 74/74 pkt na pełnym egzaminie WORD.',
        icon: CupertinoIcons.scope,
        accentColor: AppColors.success,
        currentValue: bestFullScore,
        targetValue: 74,
        conditionMet: bestFullScore >= 74,
      ),
      makeBadge(
        id: AchievementId.trapSlayer,
        titleKey: 'Pogromca Pułapek',
        descriptionKey:
            'Rozwiąż serię 50 pytań za 3 punkty pod rząd bez ani jednego błędu.',
        icon: CupertinoIcons.shield_lefthalf_fill,
        accentColor: AppColors.proPurple,
        currentValue: best3PtCorrectStreak,
        targetValue: 50,
        conditionMet: best3PtCorrectStreak >= 50,
      ),
      makeBadge(
        id: AchievementId.streak7Days,
        titleKey: '7 Dni w Gazie',
        descriptionKey:
            'Utrzymaj 7-dniową passę nauki (min. 20 pytań lub 1 egzamin dziennie).',
        icon: CupertinoIcons.flame_fill,
        accentColor: AppColors.warning,
        currentValue: computedBestStreak,
        targetValue: 7,
        conditionMet: computedBestStreak >= 7,
      ),
      makeBadge(
        id: AchievementId.firstDailyGoal,
        titleKey: 'Cel Dzienny',
        descriptionKey: 'Wypełnij 100% pierścienia dziennego celu pytań.',
        icon: CupertinoIcons.check_mark_circled_solid,
        accentColor: AppColors.success,
        currentValue: anyDailyGoalReached ? dailyGoalTarget : todayRecord.questionsAnswered,
        targetValue: math.max(1, dailyGoalTarget),
        conditionMet: anyDailyGoalReached,
      ),
      makeBadge(
        id: AchievementId.streak3Days,
        titleKey: 'Rozgrzewka 3 Dni',
        descriptionKey:
            'Utrzymaj passę codziennej aktywności przez 3 dni z rzędu.',
        icon: CupertinoIcons.bolt_fill,
        accentColor: AppColors.secondary,
        currentValue: computedBestStreak,
        targetValue: 3,
        conditionMet: computedBestStreak >= 3,
      ),
      makeBadge(
        id: AchievementId.firstPass,
        titleKey: 'Próg 68/74',
        descriptionKey:
            'Zdaj po raz pierwszy pełną symulację egzaminu WORD (min. 68 pkt).',
        icon: CupertinoIcons.rosette,
        accentColor: AppColors.success,
        currentValue: bestFullScore,
        targetValue: 68,
        conditionMet: passedFullExamsCount >= 1 || bestFullScore >= 68,
      ),
      makeBadge(
        id: AchievementId.examHatTrick,
        titleKey: 'Hat-Trick WORD',
        descriptionKey: 'Zdaj co najmniej 3 pełne egzaminy próbne WORD.',
        icon: Icons.emoji_events_rounded,
        accentColor: AppColors.proGold,
        currentValue: passedFullExamsCount,
        targetValue: 3,
        conditionMet: passedFullExamsCount >= 3,
      ),
      makeBadge(
        id: AchievementId.sprintWinner,
        titleKey: 'Błyskawica Sprintu',
        descriptionKey: 'Zalicz Szybki Sprint Egzaminacyjny (10 pytań / 25 pkt).',
        icon: CupertinoIcons.timer_fill,
        accentColor: AppColors.secondaryDark,
        currentValue: sprintPassedFromAttempts ? 1 : 0,
        targetValue: 1,
        conditionMet: sprintPassedFromAttempts,
      ),
      makeBadge(
        id: AchievementId.suddenDeath15,
        titleKey: 'Stalowe Nerwy',
        descriptionKey:
            'Odpowiedz poprawnie na 15 pytań z rzędu w trybie „Nagła Śmierć”.',
        icon: CupertinoIcons.heart_slash_fill,
        accentColor: AppColors.error,
        currentValue: suddenDeathBestStreak,
        targetValue: 15,
        conditionMet: suddenDeathBestStreak >= 15,
      ),
      makeBadge(
        id: AchievementId.allTopicsVeteran,
        titleKey: 'Mistrz 22 Działów',
        descriptionKey:
            'Rozwiąż co najmniej jedno pytanie w każdym z 22 działów tematycznych.',
        icon: CupertinoIcons.map_fill,
        accentColor: AppColors.primary,
        currentValue: coveredCategoriesCount,
        targetValue: 22,
        conditionMet: coveredCategoriesCount >= 22,
      ),
      makeBadge(
        id: AchievementId.wordStressResistant,
        titleKey: 'Odporny na Stres WORD',
        descriptionKey:
            '🛡️ Odporny na Stres WORD (Zdany Najtrudniejszy Zestaw) — zdaj na min. 68/74 pkt.',
        icon: Icons.shield_rounded,
        accentColor: AppColors.error,
        currentValue: persistedUnlockDates.containsKey(
          AchievementId.wordStressResistant.name,
        )
            ? 1
            : 0,
        targetValue: 1,
        conditionMet: persistedUnlockDates.containsKey(
          AchievementId.wordStressResistant.name,
        ),
      ),
    ];

    return GamificationSnapshot(
      currentStreakDays: currentStreak,
      bestStreakDays: computedBestStreak,
      isTodayQualifiedForStreak: todayRecord.qualifiesForStreak,
      todayQuestionsCount: todayRecord.questionsAnswered,
      todayExamsCount: todayRecord.examsCompleted,
      dailyGoalTarget: dailyGoalTarget,
      weekDays: weekDays,
      achievements: List<AchievementBadge>.unmodifiable(badges),
      current3PtCorrectStreak: current3PtCorrectStreak,
      best3PtCorrectStreak: best3PtCorrectStreak,
    );
  }

  static int _computeLongestStreak(Map<String, DailyActivityRecord> dailyRecords) {
    final List<DateTime> qualifiedDays = <DateTime>[];
    for (final entry in dailyRecords.entries) {
      if (!entry.value.qualifiesForStreak) continue;
      final parsed = DateTime.tryParse(entry.key);
      if (parsed != null) {
        qualifiedDays.add(_dayOnly(parsed));
      }
    }
    if (qualifiedDays.isEmpty) return 0;
    qualifiedDays.sort();

    int best = 1;
    int run = 1;
    for (int i = 1; i < qualifiedDays.length; i++) {
      final int diff = qualifiedDays[i].difference(qualifiedDays[i - 1]).inDays;
      if (diff == 1) {
        run++;
        if (run > best) best = run;
      } else if (diff > 1) {
        run = 1;
      }
    }
    return best;
  }
}
