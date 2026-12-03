import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/localization/multilingual_question_explanation_service.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/review_prompt_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/exam/exam_history_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/exam/widgets/shareable_result_card.dart';
import 'package:nauka_jazdy/features/exam/widgets/word_exam_offline_guard.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/related_road_signs_strip.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/shared/widgets/question_report_sheet.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

/// Wsteczny alias zachowujący pełną kompatybilność z istniejącym routingiem i testami.
typedef TestResultsScreen = ExamResultsScreen;

/// Filtry listy pytań w raporcie poegzaminacyjnym WORD.
enum ExamResultsFilter {
  all,
  mistakesOnly,
  threePointsOnly,
}

/// Zbiorcza strata punktowa dla pojedynczego działu tematycznego na egzaminie.
@immutable
class CategoryPointLoss {
  final String categoryName;
  final int lostPoints;
  final int wrongCount;
  final Map<int, int> wrongCountByPoints;

  const CategoryPointLoss({
    required this.categoryName,
    required this.lostPoints,
    required this.wrongCount,
    required this.wrongCountByPoints,
  });

  /// Czytelne rozbicie błędów po wagach, np. `2 błędy za 3 pkt` lub `1 błąd za 3 pkt, 1 błąd za 2 pkt`.
  String get weightBreakdownLabel {
    final parts = <String>[];
    for (final weight in const <int>[3, 2, 1]) {
      final int count = wrongCountByPoints[weight] ?? 0;
      if (count <= 0) continue;
      parts.add(
        T.tf('{errors} za {weight} pkt', {
          'errors': _pluralErrors(count),
          'weight': weight,
        }),
      );
    }
    return parts.join(', ');
  }

  /// Pełny format linii raportu, np. `Pierwszeństwo przejazdu: -6 pkt (2 błędy za 3 pkt)`.
  String get formattedSummary {
    final String cat = T.t(categoryName);
    final breakdown = weightBreakdownLabel;
    if (breakdown.isEmpty) {
      return T.tf('{cat}: -{lost} pkt', {
        'cat': cat,
        'lost': lostPoints,
      });
    }
    return T.tf('{cat}: -{lost} pkt ({breakdown})', {
      'cat': cat,
      'lost': lostPoints,
      'breakdown': breakdown,
    });
  }

  static String _pluralErrors(int n) {
    if (n == 1) return T.t('1 błąd');
    final int mod10 = n % 10;
    final int mod100 = n % 100;
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return T.tf('{n} błędy', {'n': n});
    }
    return T.tf('{n} błędów', {'n': n});
  }
}

/// Wylicza rozbicie straconych punktów na działy tematyczne na podstawie [results].
@visibleForTesting
List<CategoryPointLoss> analyzeCategoryPointLosses(
  List<Map<String, dynamic>> results, {
  QuestionRepository? questionRepository,
}) {
  final repo = questionRepository ?? QuestionRepository.instance;
  final Map<String, _MutableCategoryLoss> grouped =
      <String, _MutableCategoryLoss>{};

  for (final item in results) {
    final bool isCorrect = item['isCorrect'] == true;
    if (isCorrect) continue;

    final int? qId = int.tryParse(item['questionId']?.toString().trim() ?? '');
    final QuestionModel? model =
        (qId != null && repo.isInitialized) ? repo.getQuestionById(qId) : null;

    final int pointsPossible =
        _parseInt(item['pointsPossible']) ?? model?.points ?? 2;
    final int pointsEarned = _parseInt(item['points']) ?? 0;
    final int lostPoints =
        math.max(pointsPossible - pointsEarned, pointsPossible);
    if (lostPoints <= 0) continue;

    final String rawCategory =
        (item['thematicCategory']?.toString().trim() ?? '').isNotEmpty
            ? item['thematicCategory'].toString().trim()
            : (model?.thematicCategory.trim().isNotEmpty == true
                ? model!.thematicCategory.trim()
                : 'Pozostałe przepisy');

    final entry = grouped.putIfAbsent(
      rawCategory,
      () => _MutableCategoryLoss(rawCategory),
    );
    entry.lostPoints += lostPoints;
    entry.wrongCount++;
    final int bucketWeight = pointsPossible.clamp(1, 3);
    entry.wrongCountByPoints[bucketWeight] =
        (entry.wrongCountByPoints[bucketWeight] ?? 0) + 1;
  }

  final list = grouped.values
      .map(
        (e) => CategoryPointLoss(
          categoryName: e.categoryName,
          lostPoints: e.lostPoints,
          wrongCount: e.wrongCount,
          wrongCountByPoints:
              Map<int, int>.unmodifiable(e.wrongCountByPoints),
        ),
      )
      .toList(growable: false);

  list.sort((a, b) {
    final byLost = b.lostPoints.compareTo(a.lostPoints);
    if (byLost != 0) return byLost;
    final byWrong = b.wrongCount.compareTo(a.wrongCount);
    if (byWrong != 0) return byWrong;
    return a.categoryName.compareTo(b.categoryName);
  });

  return list;
}

/// Zwraca unikalną listę ID pytań, na których użytkownik popełnił błąd lub nie odpowiedział na czas.
List<int> extractWrongExamQuestionIds(List<Map<String, dynamic>> results) {
  final ids = <int>[];
  final seen = <int>{};
  for (final item in results) {
    if (item['isCorrect'] == true) continue;
    final int? qId = int.tryParse(item['questionId']?.toString().trim() ?? '');
    if (qId != null && seen.add(qId)) {
      ids.add(qId);
    }
  }
  return List<int>.unmodifiable(ids);
}

/// Formatuje czas trwania egzaminu (np. `12m 34s` lub `—` przy braku pomiaru).
String formatExamDuration(Duration? duration) {
  if (duration == null) return '—';
  final int totalSeconds = duration.inSeconds.clamp(0, 359999);
  final int minutes = totalSeconds ~/ 60;
  final int seconds = totalSeconds % 60;
  return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
}

int? _parseInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw?.toString().trim() ?? '');
}

QuestionModel? _resolveExamQuestionModel(Map<String, dynamic> result) {
  final dynamic embedded = result['questionModel'];
  if (embedded is QuestionModel) {
    return embedded;
  }
  final int? qId = _parseInt(result['questionId']);
  if (qId != null && QuestionRepository.instance.isInitialized) {
    return QuestionRepository.instance.getQuestionById(qId);
  }
  return null;
}

AiQuestionContext _buildExamAiContext(
  Map<String, dynamic> result, {
  required String languageCode,
  required String licenseCode,
}) {
  return AiQuestionContext.fromExamResult(
    result,
    languageCode: languageCode,
    model: _resolveExamQuestionModel(result),
    licenseCode: licenseCode,
  );
}

class _MutableCategoryLoss {
  final String categoryName;
  int lostPoints = 0;
  int wrongCount = 0;
  final Map<int, int> wrongCountByPoints = <int, int>{3: 0, 2: 0, 1: 0};

  _MutableCategoryLoss(this.categoryName);
}

/// Profesjonalny raport poegzaminacyjny WORD zastępujący dawny prosty ekran wyników.
class ExamResultsScreen extends ConsumerStatefulWidget {
  final int score;
  final int totalQuestions;
  final List<Map<String, dynamic>> results;
  final Duration? elapsedDuration;
  final int? kategoriaPrawaJazdy;
  final ExamSimulationMode? examMode;
  final ExamFormat examFormat;
  final ExamDifficultyMode difficultyMode;
  final int? suddenDeathBestStreak;
  final bool isNewRecord;
  @visibleForTesting
  final AiInstructorService? aiInstructorService;

  const ExamResultsScreen({
    super.key,
    required this.score,
    required this.totalQuestions,
    required this.results,
    this.elapsedDuration,
    this.kategoriaPrawaJazdy,
    this.examMode,
    this.examFormat = ExamFormat.fullWord,
    this.difficultyMode = ExamDifficultyMode.standard,
    this.suddenDeathBestStreak,
    this.isNewRecord = false,
    this.aiInstructorService,
  });

  @override
  ConsumerState<ExamResultsScreen> createState() => _ExamResultsScreenState();
}

class _ExamResultsScreenState extends ConsumerState<ExamResultsScreen> {
  ExamResultsFilter _activeFilter = ExamResultsFilter.all;
  bool _isStartingRandomExam = false;
  bool _hasEvaluatedReviewPrompt = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasEvaluatedReviewPrompt) return;
      _hasEvaluatedReviewPrompt = true;
      final int maxPoints = switch (widget.examFormat) {
        ExamFormat.sprint => WordExamGenerator.sprintMaxPoints,
        ExamFormat.custom => _resolveCustomMaxPoints(),
        _ => WordExamGenerator.maxPoints,
      };
      unawaited(
        ReviewPromptService.instance.maybeRequestReviewAfterExam(
          score: widget.score,
          maxPoints: maxPoints,
          examFormat: widget.examFormat,
          prefs: ref.read(sharedPreferencesProvider),
        ),
      );
    });
  }

  int get _resolvedTotalQuestions =>
      widget.results.isNotEmpty ? widget.results.length : widget.totalQuestions;

  int get _correctAnswersCount =>
      widget.results.where((r) => r['isCorrect'] == true).length;

  int get _mistakesCount =>
      widget.results.where((r) => r['isCorrect'] != true).length;

  int _resolveLicenseIndex() {
    return widget.kategoriaPrawaJazdy ??
        ref.read(appSettingsProvider).licenseCategory.legacyIndex;
  }

  List<({int originalIndex, Map<String, dynamic> data})> _filteredEntries() {
    final out = <({int originalIndex, Map<String, dynamic> data})>[];
    for (int i = 0; i < widget.results.length; i++) {
      final item = widget.results[i];
      switch (_activeFilter) {
        case ExamResultsFilter.all:
          out.add((originalIndex: i, data: item));
        case ExamResultsFilter.mistakesOnly:
          if (item['isCorrect'] != true) {
            out.add((originalIndex: i, data: item));
          }
        case ExamResultsFilter.threePointsOnly:
          final int weight = _resolveItemPoints(item);
          if (weight == 3) {
            out.add((originalIndex: i, data: item));
          }
      }
    }
    return out;
  }

  int _resolveItemPoints(Map<String, dynamic> item) {
    final int? fromField = _parseInt(item['pointsPossible']);
    if (fromField != null && fromField > 0) return fromField;
    final int? fromEarned = _parseInt(item['points']);
    if (fromEarned != null && fromEarned > 0) return fromEarned;
    final int? qId = _parseInt(item['questionId']);
    if (qId != null && QuestionRepository.instance.isInitialized) {
      final q = QuestionRepository.instance.getQuestionById(qId);
      if (q != null) return q.points;
    }
    return 0;
  }

  void _practiceMistakes(List<int> wrongIds) {
    if (wrongIds.isEmpty) return;
    HapticService.mediumImpact();
    final int licenseIndex = _resolveLicenseIndex();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/learn/category/0?q=0',
        extra: QuestionRouteArgs(
          kategoriaPrawaJazdy: licenseIndex,
          index: const <int>[],
          questionIds: wrongIds,
          currentPos: 0,
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: licenseIndex,
            index: const <int>[],
            questionIds: wrongIds,
            akutlanyIndexPyt: 0,
            indexKategorii: 0,
          ),
        ),
      );
    }
  }

  Future<void> _startNewRandomExam() async {
    if (_isStartingRandomExam) return;
    HapticService.lightImpact();

    final int licenseIndex = _resolveLicenseIndex();
    final LicenseCategory category = LicenseCategory.fromIndex(licenseIndex);

    final action = await WordExamOfflineGuard.checkBeforeStart(
      context,
      ref: ref,
      category: category,
    );
    if (action == WordExamOfflineAction.cancelled || !mounted) return;

    if (widget.examFormat == ExamFormat.fullWord) {
      final bool allowed = await SubscriptionPaywallTriggers.guardDailyExam(
        context,
        ref: ref,
      );
      if (!allowed || !mounted) return;
    }
    setState(() {
      _isStartingRandomExam = true;
    });

    try {
      final bool excludeVideos =
          action == WordExamOfflineAction.continueWithPhotosOnly;
      final ExamSimulationMode mode =
          widget.examMode ?? ref.read(examSimulationModeProvider);

      final Set<int> finishedIds = widget.results
          .map((e) => _parseInt(e['questionId']))
          .whereType<int>()
          .toSet();

      final generator = ref.read(wordExamGeneratorProvider);
      final List<int> nextIndices;
      final int nextTestIndex;
      final ExamFormat nextFormat;

      if (widget.examFormat == ExamFormat.sprint) {
        final sheet = await generator.generateSprintExam(
          category: category,
          excludeQuestionIds: finishedIds,
          excludeVideoQuestions: excludeVideos,
        );
        nextIndices = sheet.rowIndices;
        nextTestIndex = -2;
        nextFormat = ExamFormat.sprint;
      } else if (widget.examFormat == ExamFormat.suddenDeath) {
        nextIndices = await generator.generateSuddenDeathRowIndices(
          category: category,
          excludeVideoQuestions: excludeVideos,
        );
        nextTestIndex = -3;
        nextFormat = ExamFormat.suddenDeath;
      } else {
        final sheet = await generator.generateExam(
          category: category,
          excludeQuestionIds: finishedIds,
          excludeVideoQuestions: excludeVideos,
        );
        nextIndices = sheet.rowIndices;
        nextTestIndex = -1;
        nextFormat = ExamFormat.fullWord;
      }
      if (!mounted) return;

      if (nextIndices.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              T.tf(
                'Brak dostępnych pytań dla kategorii {code}.',
                {'code': category.code},
              ),
            ),
          ),
        );
        return;
      }

      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.pushReplacement(
          '/exam/simulation/$nextTestIndex',
          extra: TestSimulationRouteArgs(
            kategoriaPrawaJazdy: category.legacyIndex,
            index: nextIndices,
            currentPos: 0,
            currentScore: 0,
            examMode: mode,
            examFormat: nextFormat,
            examStartedAt: DateTime.now(),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ExamQuestionScreen(
              kategoriaPrawaJazdy: category.legacyIndex,
              index: nextIndices,
              akutlanyIndexPyt: 0,
              indexTestu: nextTestIndex,
              currentScore: 0,
              examMode: mode,
              examFormat: nextFormat,
              examStartedAt: DateTime.now(),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isStartingRandomExam = false;
        });
      }
    }
  }

  void _backToMenu() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/exam');
      }
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _openQuestionDetailsSheet(
    BuildContext context,
    Map<String, dynamic> result,
    int displayNumber,
  ) {
    final settings = ref.read(appSettingsProvider);
    final int licenseIndex = _resolveLicenseIndex();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ExamQuestionDetailsSheet(
        result: result,
        displayNumber: displayNumber,
        licenseIndex: licenseIndex,
        languageCode: settings.language.code,
        aiInstructorService: widget.aiInstructorService,
      ),
    );
  }

  Future<void> _openAiInstructorForResult(
    BuildContext context,
    Map<String, dynamic> result,
  ) async {
    final bool allowed = await SubscriptionPaywallTriggers.guardFeatureTrial(
      context,
      ProTrialFeature.aiInstructor,
      ref: ref,
    );
    if (!allowed || !context.mounted) return;

    final settings = ref.read(appSettingsProvider);
    final licenseCode = LicenseCategory.fromIndex(_resolveLicenseIndex()).code;
    showAiInstructorSheet(
      context,
      questionContext: _buildExamAiContext(
        result,
        languageCode: settings.language.code,
        licenseCode: licenseCode,
      ),
      service: widget.aiInstructorService,
    );
  }

  Future<void> _openReportForResult(
    BuildContext context,
    Map<String, dynamic> result,
  ) async {
    final int? qId = _parseInt(result['questionId']) ??
        _resolveExamQuestionModel(result)?.id;
    if (qId == null) return;
    final settings = ref.read(appSettingsProvider);
    final licenseCode = LicenseCategory.fromIndex(_resolveLicenseIndex()).code;
    final QuestionModel? model = _resolveExamQuestionModel(result);
    final String category =
        (result['thematicCategory']?.toString().trim() ?? '').isNotEmpty
            ? result['thematicCategory'].toString().trim()
            : (model?.thematicCategory ?? '');
    final String mediaFile = (model?.mediaFileName.isNotEmpty == true)
        ? model!.mediaFileName
        : (result['mediaFile']?.toString() ?? '');
    await showQuestionReportSheet(
      context,
      questionId: qId,
      licenseCategory: licenseCode,
      thematicCategory: category,
      languageCode: settings.language.code,
      mediaFileName: mediaFile,
    );
  }

  Map<String, dynamic>? _pickFeaturedAiQuestion() {
    if (widget.results.isEmpty) return null;
    final mistakes = widget.results
        .where((r) => r['isCorrect'] != true)
        .toList(growable: false);
    if (mistakes.isNotEmpty) {
      mistakes.sort(
        (a, b) => _resolveItemPoints(b).compareTo(_resolveItemPoints(a)),
      );
      return mistakes.first;
    }
    return widget.results.first;
  }

  int _resolveCustomMaxPoints() {
    final int sum = widget.results.fold<int>(
      0,
      (acc, item) => acc + _resolveItemPoints(item),
    );
    return sum > 0 ? sum : 1;
  }

  Future<void> _openCustomExamBuilder() async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.pushReplacement('/exam/custom');
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsWatch = ref.watch(appSettingsProvider);
    final bool isProUser = ref.watch(
      subscriptionProvider.select((s) => s.isProUser),
    );
    T.syncFromLanguage(settingsWatch.language);
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final bool isTablet = rawWidth > 600;
    final LicenseCategory licenseCategory =
        LicenseCategory.fromIndex(_resolveLicenseIndex());

    final bool isSprint = widget.examFormat == ExamFormat.sprint;
    final bool isSuddenDeath = widget.examFormat == ExamFormat.suddenDeath;
    final bool isCustom = widget.examFormat == ExamFormat.custom;
    final int maxPoints = isSprint
        ? WordExamGenerator.sprintMaxPoints
        : isCustom
            ? _resolveCustomMaxPoints()
            : WordExamGenerator.maxPoints;
    final int passingScore = isSprint
        ? WordExamGenerator.sprintPassingScore
        : isCustom
            ? (maxPoints * 68 / 74).ceil().clamp(0, maxPoints)
            : WordExamGenerator.passingScore;
    final bool passed = isSprint
        ? WordExamGenerator.isSprintPassingScore(widget.score)
        : isCustom
            ? WordExamGenerator.isPercentagePassing(
                score: widget.score,
                maxPoints: maxPoints,
              )
            : WordExamGenerator.isPassingScore(widget.score);
    final int pointsMissing = math.max(0, passingScore - widget.score);
    final int totalQuestionsCount = _resolvedTotalQuestions;
    final int correctCount = _correctAnswersCount;
    final int resolvedBestStreak = math.max(
      widget.score,
      widget.suddenDeathBestStreak ?? widget.score,
    );

    final List<CategoryPointLoss> losses =
        analyzeCategoryPointLosses(widget.results);
    final int totalLostPoints =
        losses.fold<int>(0, (sum, item) => sum + item.lostPoints);
    final List<int> wrongIds = extractWrongExamQuestionIds(widget.results);
    final filteredEntries = _filteredEntries();

    final String appBarTitle =
        widget.difficultyMode == ExamDifficultyMode.hardcoreWordStress
            ? T.t('🔥 Raport: Tryb Stresu WORD')
            : switch (widget.examFormat) {
                ExamFormat.sprint => T.t('Raport ze Sprintu 10/25'),
                ExamFormat.suddenDeath => T.t('Nagła Śmierć • Podsumowanie'),
                ExamFormat.custom => T.t('Raport z egzaminu celowanego'),
                _ => T.t('Raport z egzaminu WORD'),
              };
    final String restartLabel = switch (widget.examFormat) {
      ExamFormat.sprint => T.t('Nowy Sprint (10 pytań)'),
      ExamFormat.suddenDeath => T.t('Zagraj ponownie'),
      ExamFormat.custom => T.t('Nowy egzamin celowany'),
      _ => T.t('Nowy egzamin losowy'),
    };

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          appBarTitle,
          style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
        ),
        actions: [
          IconButton(
            key: const Key('exam_results_history_button'),
            tooltip: T.t('Historia egzaminów'),
            onPressed: () {
              HapticService.lightImpact();
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.push('/exam/history');
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ExamHistoryScreen(),
                  ),
                );
              }
            },
            icon: Icon(
              CupertinoIcons.chart_bar_alt_fill,
              color: colors.primary,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  T.tf('Kat. {code}', {'code': licenseCategory.code}),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isTablet ? 760 : 640),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isSuddenDeath)
                        _SuddenDeathResultHeroCard(
                          streak: widget.score,
                          bestStreak: resolvedBestStreak,
                          isNewRecord: widget.isNewRecord,
                          perfectDeckCleared:
                              _mistakesCount == 0 && totalQuestionsCount > 0,
                          totalAnswered: totalQuestionsCount,
                          durationLabel:
                              formatExamDuration(widget.elapsedDuration),
                        )
                      else
                        _ExamResultHeroCard(
                          score: widget.score,
                          maxPoints: maxPoints,
                          passingScore: passingScore,
                          passed: passed,
                          pointsMissing: pointsMissing,
                          correctCount: correctCount,
                          totalQuestionsCount: totalQuestionsCount,
                          durationLabel:
                              formatExamDuration(widget.elapsedDuration),
                          thresholdLabel:
                              isSprint ? T.t('Próg Sprint') : T.t('Próg WORD'),
                        ),
                      if (widget.difficultyMode ==
                              ExamDifficultyMode.hardcoreWordStress &&
                          passed) ...[
                        const SizedBox(height: 12),
                        Container(
                          key: const Key('hardcore_stress_badge_unlocked_banner'),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.shield_rounded,
                                color: AppColors.error,
                                size: 26,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Zdobyto odznakę: 🛡️ Odporny na Stres WORD (Zdany Najtrudniejszy Zestaw) — widoczną również w Panelu OSK!',
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (!isSuddenDeath) ...[
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          key: const Key('exam_share_result_button'),
                          onPressed: () {
                            HapticService.lightImpact();
                            showShareableResultSheet(
                              context,
                              score: widget.score,
                              maxPoints: maxPoints,
                              passed: passed,
                              licenseCode: licenseCategory.code,
                              durationLabel:
                                  formatExamDuration(widget.elapsedDuration),
                            );
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(CupertinoIcons.share, size: 18),
                          label: Text(T.t('Udostępnij wynik')),
                        ),
                      ],
                      const SizedBox(height: 16),
                      _CategoryLossAnalysisCard(
                        losses: losses,
                        totalLostPoints: totalLostPoints,
                      ),
                      if (!isProUser) ...[
                        const SizedBox(height: 14),
                        _ExamResultsProUpsellCard(
                          worstLoss: losses.isNotEmpty ? losses.first : null,
                          onOpenPaywall: () =>
                              SubscriptionPaywallTriggers.openPaywall(
                            context,
                            initialPlan: PaywallPlan.quarterly,
                            triggerReason: losses.isNotEmpty
                                ? 'Straciłeś najwięcej punktów w: ${losses.first.categoryName} — odblokuj pełne 22 działy i Top 100 Pułapek'
                                : 'Odblokuj pełne 22 działy, Top 100 Pułapek i nielimitowane egzaminy WORD z PRO.',
                          ),
                        ),
                      ],
                      if (_pickFeaturedAiQuestion() case final featuredQuestion?) ...[
                        const SizedBox(height: 14),
                        AskAiInstructorButton(
                          key: const Key('exam_summary_ask_ai_button'),
                          subtitle: _mistakesCount > 0
                              ? T.t('Zapytaj AI o ten błąd')
                              : T.t(
                                  'Rozbierz to pytanie na czynniki pierwsze z AI Instruktorem',
                                ),
                          onPressed: () =>
                              _openAiInstructorForResult(context, featuredQuestion),
                        ),
                      ],
                      const SizedBox(height: 20),
                      _ExamResultsFilterBar(
                        activeFilter: _activeFilter,
                        allCount: widget.results.length,
                        mistakesCount: _mistakesCount,
                        onFilterChanged: (filter) {
                          HapticService.selectionClick();
                          setState(() {
                            _activeFilter = filter;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      if (filteredEntries.isEmpty)
                        _EmptyFilteredQuestionsCard(filter: _activeFilter)
                      else
                        for (final entry in filteredEntries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ExamQuestionReportTile(
                              displayNumber: entry.originalIndex + 1,
                              result: entry.data,
                              pointsPossible: _resolveItemPoints(entry.data),
                              onTap: () => _openQuestionDetailsSheet(
                                context,
                                entry.data,
                                entry.originalIndex + 1,
                              ),
                              onAskAi: () => _openAiInstructorForResult(
                                context,
                                entry.data,
                              ),
                              onReportIssue: () => _openReportForResult(
                                context,
                                entry.data,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _BottomActionBar(
            wrongCount: wrongIds.length,
            isStartingRandomExam: _isStartingRandomExam,
            restartButtonLabel: restartLabel,
            onPracticeMistakes:
                wrongIds.isNotEmpty ? () => _practiceMistakes(wrongIds) : null,
            onNewRandomExam: isCustom
                ? _openCustomExamBuilder
                : _startNewRandomExam,
            onBackToMenu: _backToMenu,
          ),
        ],
      ),
    );
  }
}

class _ExamResultHeroCard extends StatelessWidget {
  final int score;
  final int maxPoints;
  final int passingScore;
  final bool passed;
  final int pointsMissing;
  final int correctCount;
  final int totalQuestionsCount;
  final String durationLabel;
  final String thresholdLabel;

  const _ExamResultHeroCard({
    required this.score,
    required this.maxPoints,
    required this.passingScore,
    required this.passed,
    required this.pointsMissing,
    required this.correctCount,
    required this.totalQuestionsCount,
    required this.durationLabel,
    this.thresholdLabel = 'Próg WORD',
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color accent = passed ? colors.success : colors.error;
    final Color surface = passed ? colors.successSurface : colors.errorSurface;
    final int percent =
        maxPoints <= 0 ? 0 : ((score / maxPoints) * 100).round().clamp(0, 100);

    return AppCard(
      key: const Key('exam_result_hero_card'),
      padding: const EdgeInsets.all(20),
      borderColor: accent.withValues(alpha: 0.45),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Text(
                  passed ? T.t('EGZAMIN ZDANY 🎉') : T.t('EGZAMIN NIEZDANY'),
                  key: const Key('exam_result_status_title'),
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSmall.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  passed
                      ? T.tf(
                          'Gratulacje! Osiągnąłeś wymagany próg {pass} pkt.',
                          {'pass': passingScore},
                        )
                      : T.tf(
                          'Zabrakło Ci tylko {missing} pkt do progu {pass} pkt',
                          {'missing': pointsMissing, 'pass': passingScore},
                        ),
                  key: const Key('exam_result_status_subtitle'),
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: passed ? accent : colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            container: true,
            label: T.t('Wynik egzaminu'),
            value: T.tf('{score} / {max} pkt ({percent}%)', {
              'score': score,
              'max': maxPoints,
              'percent': percent,
            }),
            excludeSemantics: true,
            child: CircularPercentIndicator(
              key: const Key('exam_result_ring_chart'),
              radius: 66,
              lineWidth: 12,
              percent:
                  maxPoints <= 0 ? 0.0 : (score / maxPoints).clamp(0.0, 1.0),
              animation: true,
              animationDuration: 600,
              circularStrokeCap: CircularStrokeCap.round,
              backgroundColor: colors.border,
              progressColor: accent,
              center: Padding(
                padding: const EdgeInsets.all(10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$score / $maxPoints',
                        key: const Key('exam_result_ring_score'),
                        style: AppTypography.titleLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        T.tf('pkt ({percent}%)', {'percent': percent}),
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _ResponsiveMetricRow(
            tiles: [
              _MetricTile(
                key: const Key('exam_result_correct_count'),
                icon: Icons.check_circle_outline_rounded,
                label: T.t('Poprawne'),
                value: '$correctCount / $totalQuestionsCount',
                color: accent,
              ),
              _MetricTile(
                key: const Key('exam_result_duration'),
                icon: Icons.timer_outlined,
                label: T.t('Czas trwania'),
                value: durationLabel,
                color: colors.primary,
              ),
              _MetricTile(
                icon: Icons.verified_outlined,
                label: thresholdLabel,
                value: '$passingScore / $maxPoints',
                color: colors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SuddenDeathResultHeroCard extends StatelessWidget {
  final int streak;
  final int bestStreak;
  final bool isNewRecord;
  final bool perfectDeckCleared;
  final int totalAnswered;
  final String durationLabel;

  const _SuddenDeathResultHeroCard({
    required this.streak,
    required this.bestStreak,
    required this.isNewRecord,
    required this.perfectDeckCleared,
    required this.totalAnswered,
    required this.durationLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color accent = perfectDeckCleared || isNewRecord
        ? colors.success
        : (streak > 0 ? colors.warning : colors.error);
    final Color surface = perfectDeckCleared || isNewRecord
        ? colors.successSurface
        : (streak > 0 ? colors.warningSurface : colors.errorSurface);
    final double ringPercent =
        bestStreak <= 0 ? 0.0 : (streak / bestStreak).clamp(0.0, 1.0);

    return AppCard(
      key: const Key('sudden_death_result_hero_card'),
      padding: const EdgeInsets.all(20),
      borderColor: accent.withValues(alpha: 0.45),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Text(
                  perfectDeckCleared
                      ? T.t('CAŁA PULA BEZ BŁĘDU 🎉')
                      : isNewRecord
                          ? T.t('NOWY REKORD SERII 🏆')
                          : T.t('KONIEC SERII • NAGŁA ŚMIERĆ'),
                  key: const Key('exam_result_status_title'),
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSmall.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  T.tf('Bezbłędna seria: {streak} pytań • Rekord: {best}', {
                    'streak': streak,
                    'best': bestStreak,
                  }),
                  key: const Key('exam_result_status_subtitle'),
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            container: true,
            label: T.t('Bezbłędna seria'),
            value: '$streak',
            excludeSemantics: true,
            child: CircularPercentIndicator(
              key: const Key('exam_result_ring_chart'),
              radius: 66,
              lineWidth: 12,
              percent: ringPercent,
              animation: true,
              animationDuration: 600,
              circularStrokeCap: CircularStrokeCap.round,
              backgroundColor: colors.border,
              progressColor: accent,
              center: Padding(
                padding: const EdgeInsets.all(10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$streak',
                        key: const Key('exam_result_ring_score'),
                        style: AppTypography.headlineMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        T.t('seria bez błędu'),
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _ResponsiveMetricRow(
            tiles: [
              _MetricTile(
                key: const Key('exam_result_correct_count'),
                icon: CupertinoIcons.flame_fill,
                label: T.t('Seria'),
                value: T.tf('{count} pytań', {'count': streak}),
                color: accent,
              ),
              _MetricTile(
                icon: CupertinoIcons.rosette,
                label: T.t('Rekord'),
                value: T.tf('{count} pytań', {'count': bestStreak}),
                color: colors.proGold,
              ),
              _MetricTile(
                key: const Key('exam_result_duration'),
                icon: Icons.timer_outlined,
                label: T.tf('Czas ({count} pyt.)', {'count': totalAnswered}),
                value: durationLabel,
                color: colors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResponsiveMetricRow extends StatelessWidget {
  final List<Widget> tiles;

  const _ResponsiveMetricRow({required this.tiles});

  @override
  Widget build(BuildContext context) {
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    if (textScale >= 1.45) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            tiles[i],
          ],
        ],
      );
    }
    return Row(
      children: [
        for (int i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: tiles[i]),
        ],
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryLossAnalysisCard extends StatelessWidget {
  final List<CategoryPointLoss> losses;
  final int totalLostPoints;

  const _CategoryLossAnalysisCard({
    required this.losses,
    required this.totalLostPoints,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      key: const Key('exam_category_losses_card'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.analytics_outlined,
                size: 20,
                color: losses.isEmpty ? colors.success : colors.error,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  T.t('Analiza strat punktowych'),
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (totalLostPoints > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.errorSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '-${T.tf('{points} pkt', {'points': totalLostPoints})}',
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.error,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            T.t('Rozbicie straconych punktów na działy tematyczne'),
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          if (losses.isEmpty)
            Container(
              key: const Key('exam_no_losses_card'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.successSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    color: colors.success,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      T.t(
                        'Brak strat punktowych — bezbłędny wynik w każdym dziale!',
                      ),
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            for (int i = 0; i < losses.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _CategoryLossRow(
                loss: losses[i],
                totalLostPoints: totalLostPoints,
              ),
            ],
        ],
      ),
    );
  }
}

class _ExamResultsProUpsellCard extends StatelessWidget {
  final CategoryPointLoss? worstLoss;
  final VoidCallback onOpenPaywall;

  const _ExamResultsProUpsellCard({
    required this.worstLoss,
    required this.onOpenPaywall,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surface = isDark
        ? AppColors.proContainerDark.withValues(alpha: 0.45)
        : AppColors.proContainerLight.withValues(alpha: 0.55);
    final Color borderColor = AppColors.proPurple.withValues(
      alpha: isDark ? 0.45 : 0.25,
    );
    final Color accentText =
        isDark ? AppColors.onProContainerDark : AppColors.onProContainerLight;

    final String message = worstLoss != null
        ? T.tf(
            'Straciłeś najwięcej punktów w: {category} — odblokuj pełne 22 działy i Top 100 Pułapek',
            {'category': worstLoss!.categoryName},
          )
        : T.t(
            'Świetny wynik! Odblokuj pełne 22 działy, Top 100 Pułapek i nielimitowane egzaminy WORD.',
          );

    return AppCard(
      key: const Key('exam_results_pro_upsell_card'),
      padding: const EdgeInsets.all(16),
      backgroundColor: surface,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  gradient: AppColors.proGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  T.t('PRO'),
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  T.t('Odblokuj trening słabszych działów'),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            softWrap: true,
            style: AppTypography.bodyMedium.copyWith(
              color: accentText,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('exam_results_pro_upsell_cta'),
              onPressed: onOpenPaywall,
              style: OutlinedButton.styleFrom(
                foregroundColor: accentText,
                side: BorderSide(color: borderColor),
                backgroundColor: colors.card.withValues(alpha: 0.72),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(CupertinoIcons.sparkles, size: 16),
              label: Text(
                T.t('Zobacz plan PRO'),
                style: AppTypography.labelLarge.copyWith(
                  color: accentText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryLossRow extends StatelessWidget {
  final CategoryPointLoss loss;
  final int totalLostPoints;

  const _CategoryLossRow({
    required this.loss,
    required this.totalLostPoints,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double ratio = totalLostPoints <= 0
        ? 0.0
        : (loss.lostPoints / totalLostPoints).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          loss.formattedSummary,
          style: AppTypography.bodyMedium.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: colors.errorSurface,
            valueColor: AlwaysStoppedAnimation<Color>(colors.error),
          ),
        ),
      ],
    );
  }
}

class _ExamResultsFilterBar extends StatelessWidget {
  final ExamResultsFilter activeFilter;
  final int allCount;
  final int mistakesCount;
  final ValueChanged<ExamResultsFilter> onFilterChanged;

  const _ExamResultsFilterBar({
    required this.activeFilter,
    required this.allCount,
    required this.mistakesCount,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      key: const Key('exam_results_filter_bar'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          T.t('Przegląd pytań z egzaminu (dotknij, aby zobaczyć szczegóły)'),
          style: AppTypography.titleSmall.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipTab(
                key: const Key('exam_filter_all'),
                label: '${T.t('Wszystkie')} ($allCount)',
                selected: activeFilter == ExamResultsFilter.all,
                onTap: () => onFilterChanged(ExamResultsFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterChipTab(
                key: const Key('exam_filter_mistakes'),
                label: T.tf('Tylko błędy ({count})', {'count': mistakesCount}),
                selected: activeFilter == ExamResultsFilter.mistakesOnly,
                onTap: () => onFilterChanged(ExamResultsFilter.mistakesOnly),
              ),
              const SizedBox(width: 8),
              _FilterChipTab(
                key: const Key('exam_filter_three_pts'),
                label: T.t('Pytania za 3 pkt'),
                selected: activeFilter == ExamResultsFilter.threePointsOnly,
                onTap: () => onFilterChanged(ExamResultsFilter.threePointsOnly),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChipTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.primary : colors.card,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? colors.primary : colors.border,
              ),
            ),
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: selected ? Colors.white : colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExamQuestionReportTile extends StatelessWidget {
  final int displayNumber;
  final Map<String, dynamic> result;
  final int pointsPossible;
  final VoidCallback onTap;
  final VoidCallback? onAskAi;
  final VoidCallback? onReportIssue;

  const _ExamQuestionReportTile({
    required this.displayNumber,
    required this.result,
    required this.pointsPossible,
    required this.onTap,
    this.onAskAi,
    this.onReportIssue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isCorrect = result['isCorrect'] == true;
    final String userAnswer = result['userAnswer']?.toString() ?? '';
    final String correctAnswer = result['correctAnswer']?.toString() ?? '';
    final String categoryName =
        result['thematicCategory']?.toString().trim() ?? '';
    final Color statusColor = isCorrect ? colors.success : colors.error;

    return AppCard(
      key: Key('exam_report_question_card_$displayNumber'),
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: statusColor.withValues(alpha: 0.35),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isCorrect ? colors.successSurface : colors.errorSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: statusColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        T.tf(
                          'Pytanie {num} (ID: #{id})',
                          {'num': displayNumber, 'id': result['questionId']},
                        ),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        T.tf('{points} pkt', {'points': pointsPossible}),
                        style: AppTypography.labelSmall.copyWith(
                          color: pointsPossible == 3
                              ? colors.error
                              : colors.textSecondary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (categoryName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    T.t(categoryName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  isCorrect
                      ? T.tf('Poprawna odpowiedź: {correct} (+{points} pkt)', {
                          'correct': T.t(correctAnswer),
                          'points': result['points'],
                        })
                      : T.tf(
                          'Twoja odp.: {user} • Poprawna: {correct} (-{possible} pkt)',
                          {
                            'user': T.t(userAnswer),
                            'correct': T.t(correctAnswer),
                            'possible': pointsPossible,
                          },
                        ),
                  style: AppTypography.bodySmall.copyWith(
                    color: isCorrect ? colors.success : colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (onAskAi != null || onReportIssue != null) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (onAskAi != null)
                        AskAiInstructorButton.compact(
                          key: Key('exam_report_ai_button_$displayNumber'),
                          onPressed: onAskAi!,
                        ),
                      if (onReportIssue != null)
                        Semantics(
                          button: true,
                          label: T.tf(
                            '🚩 Zgłoś uwagę do pytania #{id}',
                            <String, Object?>{
                              'id': result['questionId'] ?? '',
                            },
                          ),
                          child: Material(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              key: Key('exam_report_issue_button_$displayNumber'),
                              onTap: onReportIssue,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Text(
                                  T.tf(
                                    '🚩 Zgłoś #{id}',
                                    <String, Object?>{
                                      'id': result['questionId'] ?? '',
                                    },
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: colors.textSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyFilteredQuestionsCard extends StatelessWidget {
  final ExamResultsFilter filter;

  const _EmptyFilteredQuestionsCard({required this.filter});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String message = switch (filter) {
      ExamResultsFilter.mistakesOnly =>
        T.t('Brak błędnych odpowiedzi w tym egzaminie!'),
      ExamResultsFilter.threePointsOnly =>
        T.t('Brak pytań za 3 punkty na tym liście wyników.'),
      ExamResultsFilter.all => T.t('Brak zapisanych pytań do wyświetlenia.'),
    };

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ExamQuestionDetailsSheet extends ConsumerStatefulWidget {
  final Map<String, dynamic> result;
  final int displayNumber;
  final int licenseIndex;
  final String languageCode;
  final AiInstructorService? aiInstructorService;

  const _ExamQuestionDetailsSheet({
    required this.result,
    required this.displayNumber,
    required this.licenseIndex,
    required this.languageCode,
    this.aiInstructorService,
  });

  @override
  ConsumerState<_ExamQuestionDetailsSheet> createState() =>
      _ExamQuestionDetailsSheetState();
}

class _ExamQuestionDetailsSheetState
    extends ConsumerState<_ExamQuestionDetailsSheet> {
  bool _isFavorite = false;
  bool _isUpdatingFavorite = false;

  QuestionModel? _resolveModel() => _resolveExamQuestionModel(widget.result);

  int? get _questionId =>
      _resolveModel()?.id ?? _parseInt(widget.result['questionId']);

  String get _licenseCode =>
      UserProgressModel.licenseCodeForIndex(widget.licenseIndex);

  String _resolvedExplanation(QuestionModel? model) {
    final raw = widget.result['explanation']?.toString().trim() ?? '';
    if (raw.isNotEmpty) return raw;
    return model?.explanationPl ?? '';
  }

  @override
  void initState() {
    super.initState();
    _syncFavoriteState();
  }

  Future<void> _syncFavoriteState() async {
    final int? qId = _questionId;
    if (qId == null) return;
    if (!ProgressRepository.instance.isInitialized) {
      await ProgressRepository.instance.ensureInitialized();
    }
    if (!mounted) return;
    final bool fav = ProgressRepository.instance.isQuestionFavorite(
      qId,
      licenseCode: _licenseCode,
    );
    if (fav != _isFavorite) {
      setState(() {
        _isFavorite = fav;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final int? qId = _questionId;
    if (qId == null || _isUpdatingFavorite) return;

    final bool nextFavorite = !_isFavorite;
    if (nextFavorite) {
      HapticService.mediumImpact();
    } else {
      HapticService.lightImpact();
    }

    setState(() {
      _isFavorite = nextFavorite;
      _isUpdatingFavorite = true;
    });

    try {
      await ProgressRepository.instance.ensureInitialized();
      final QuestionModel? model = _resolveModel();
      await ProgressRepository.instance.setFavorite(
        licenseCode: _licenseCode,
        questionId: qId,
        isFavorite: nextFavorite,
        explanationHint: _resolvedExplanation(model),
      );
      if (mounted) {
        ref.read(progressRevisionProvider.notifier).bump();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingFavorite = false;
        });
      }
    }
  }

  static String? _normalizeChoiceKey(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower == 'brak' ||
        lower == 'none' ||
        lower == 'keine' ||
        lower == 'немає') {
      return null;
    }
    if (lower == 'tak' || lower == 'yes' || lower == 'ja' || lower == 'так') {
      return 'TAK';
    }
    if (lower == 'nie' || lower == 'no' || lower == 'nein' || lower == 'ні') {
      return 'NIE';
    }
    final upper = trimmed.toUpperCase();
    if (upper == 'A' || upper == 'B' || upper == 'C') {
      return upper;
    }
    return upper;
  }

  List<({String key, String badge, String text})> _buildOptions(
    QuestionModel? model,
    String correctKey,
  ) {
    final bool yesNo =
        model?.isYesNo ?? (correctKey == 'TAK' || correctKey == 'NIE');
    if (yesNo) {
      return <({String key, String badge, String text})>[
        (key: 'TAK', badge: 'Tak', text: T.t('Tak')),
        (key: 'NIE', badge: 'Nie', text: T.t('Nie')),
      ];
    }

    List<String> abcTexts = model != null
        ? model.getAnswers(widget.languageCode)
        : const <String>[];

    if (abcTexts.isEmpty) {
      final rawList = widget.result['answers'];
      if (rawList is List) {
        abcTexts = rawList.map((e) => e.toString()).toList(growable: false);
      } else {
        final fallback = <String>[
          widget.result['answerA']?.toString() ?? '',
          widget.result['answerB']?.toString() ?? '',
          widget.result['answerC']?.toString() ?? '',
        ];
        if (fallback.any((s) => s.trim().isNotEmpty)) {
          abcTexts = fallback;
        }
      }
    }

    const letters = <String>['A', 'B', 'C'];
    return <({String key, String badge, String text})>[
      for (int i = 0; i < letters.length; i++)
        (
          key: letters[i],
          badge: letters[i],
          text: i < abcTexts.length && abcTexts[i].trim().isNotEmpty
              ? abcTexts[i].trim()
              : T.tf('Odpowiedź {letter}', {'letter': letters[i]}),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final QuestionModel? model = _resolveModel();
    final bool isCorrect = widget.result['isCorrect'] == true;
    final int pointsEarned = _parseInt(widget.result['points']) ?? 0;
    final int pointsPossible =
        _parseInt(widget.result['pointsPossible']) ?? model?.points ?? 2;

    final String mediaFile = (model?.mediaFileName.isNotEmpty == true)
        ? model!.mediaFileName
        : (widget.result['mediaFile']?.toString() ?? '');
    final MediaType mediaType = model != null
        ? model.mediaType
        : ((widget.result['mediaType']?.toString() ?? '') == 'film'
            ? MediaType.video
            : (mediaFile.isEmpty ? MediaType.none : MediaType.image));

    final String questionText = model != null
        ? model.getQuestion(widget.languageCode)
        : (widget.result['questionText']?.toString() ?? '');
    final String categoryName =
        (widget.result['thematicCategory']?.toString().trim() ?? '').isNotEmpty
            ? widget.result['thematicCategory'].toString().trim()
            : (model?.thematicCategory ?? '');
    final String explanationPl = _resolvedExplanation(model);

    final String rawCorrect =
        model?.correctAnswer ?? (widget.result['correctAnswer']?.toString() ?? '');
    final String rawUser = widget.result['userAnswer']?.toString() ?? '';
    final String normalizedCorrect = _normalizeChoiceKey(rawCorrect) ?? '';
    final String? normalizedUser = _normalizeChoiceKey(rawUser);

    final options = _buildOptions(model, normalizedCorrect);
    final Color pointsAccent = switch (pointsPossible) {
      3 => AppColors.error,
      2 => AppColors.warning,
      _ => AppColors.primary,
    };

    return FractionallySizedBox(
      heightFactor: 0.92,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Container(
            key: const Key('exam_question_details_sheet'),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              T.tf('Pytanie {num} • ID: #{id}', {
                                'num': widget.displayNumber,
                                'id': _questionId ?? widget.result['questionId'],
                              }),
                              style: AppTypography.titleMedium.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (categoryName.isNotEmpty)
                              Text(
                                T.t(categoryName),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        key: const Key('exam_sheet_points_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: pointsAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: pointsAccent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          T.tf('{points} pkt', {'points': pointsPossible}),
                          style: AppTypography.labelSmall.copyWith(
                            color: pointsAccent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('exam_result_favorite_button'),
                        tooltip: _isFavorite
                            ? T.t('Usuń z ulubionych')
                            : T.t('Zapisz do ulubionych'),
                        onPressed: _questionId != null ? _toggleFavorite : null,
                        icon: Icon(
                          _isFavorite
                              ? CupertinoIcons.heart_fill
                              : CupertinoIcons.heart,
                          color: _isFavorite
                              ? AppColors.error
                              : colors.textSecondary,
                        ),
                      ),
                      IconButton(
                        key: const Key('exam_sheet_close_button'),
                        tooltip: T.t('Zamknij'),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ExamMediaViewer(
                          mediaFileName: mediaFile,
                          mediaType: mediaType,
                          autoPlay: false,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          questionText,
                          key: const Key('exam_sheet_question_text'),
                          style: AppTypography.titleMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (normalizedUser == null) ...[
                          Container(
                            key: const Key('exam_sheet_no_answer_notice'),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: colors.errorSurface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colors.error.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              T.t('Nie udzielono odpowiedzi (✗)'),
                              style: AppTypography.labelMedium.copyWith(
                                color: colors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        for (int i = 0; i < options.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _ReviewOptionTile(
                            optionKey: options[i].key,
                            badgeLabel: options[i].badge,
                            optionText: options[i].text,
                            isCorrectOption:
                                options[i].key == normalizedCorrect,
                            isUserSelected: options[i].key == normalizedUser,
                          ),
                        ],
                        ExamExplanationCard(
                          isVisible: true,
                          isCorrect: isCorrect,
                          points: pointsEarned,
                          correctAnswerLabel: rawCorrect,
                          explanationPl: explanationPl,
                          languageCode: widget.languageCode,
                          localizedExplanation: model != null
                              ? MultilingualQuestionExplanationService.instance
                                  .localizedExplanationFor(
                                  model,
                                  AppLanguage.fromCode(widget.languageCode),
                                )
                              : MultilingualQuestionExplanationService.instance
                                  .localizedExplanationFromText(
                                  explanationPl: explanationPl,
                                  language:
                                      AppLanguage.fromCode(widget.languageCode),
                                  questionTextPl: questionText,
                                  correctAnswer: rawCorrect,
                                  thematicCategory: categoryName,
                                ),
                        ),
                        RelatedRoadSignsStrip.fromQuestionData(
                          questionText: questionText,
                          explanationPl: explanationPl,
                          thematicCategory: categoryName,
                          answers: options.map((o) => o.text).toList(),
                          languageCode: widget.languageCode,
                        ),
                        const SizedBox(height: 12),
                        AskAiInstructorButton(
                          key: const Key('exam_sheet_ask_ai_button'),
                          subtitle: T.t(
                            'Rozbierz to pytanie na czynniki pierwsze z AI Instruktorem',
                          ),
                          onPressed: () async {
                            final bool allowed =
                                await SubscriptionPaywallTriggers
                                    .guardFeatureTrial(
                              context,
                              ProTrialFeature.aiInstructor,
                            );
                            if (!allowed || !context.mounted) return;
                            showAiInstructorSheet(
                              context,
                              questionContext: _buildExamAiContext(
                                widget.result,
                                languageCode: widget.languageCode,
                                licenseCode: _licenseCode,
                              ),
                              service: widget.aiInstructorService,
                            );
                          },
                        ),
                        if ((_questionId ??
                                _parseInt(widget.result['questionId'])) !=
                            null) ...[
                          const SizedBox(height: 10),
                          OutlinedButton(
                            key: const Key('exam_sheet_report_question_button'),
                            onPressed: () {
                              final int targetId = (_questionId ??
                                  _parseInt(widget.result['questionId']))!;
                              showQuestionReportSheet(
                                context,
                                questionId: targetId,
                                licenseCategory: _licenseCode,
                                thematicCategory: categoryName,
                                languageCode: widget.languageCode,
                                mediaFileName: mediaFile,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 46),
                              foregroundColor: colors.textSecondary,
                              side: BorderSide(color: colors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              T.tf(
                                '🚩 Zgłoś uwagę do pytania #{id}',
                                <String, Object?>{
                                  'id': _questionId ??
                                      _parseInt(widget.result['questionId']),
                                },
                              ),
                              textAlign: TextAlign.center,
                              softWrap: true,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewOptionTile extends StatelessWidget {
  final String optionKey;
  final String badgeLabel;
  final String optionText;
  final bool isCorrectOption;
  final bool isUserSelected;

  const _ReviewOptionTile({
    required this.optionKey,
    required this.badgeLabel,
    required this.optionText,
    required this.isCorrectOption,
    required this.isUserSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isWrongSelection = isUserSelected && !isCorrectOption;

    final Color bgColor = isCorrectOption
        ? colors.successSurface
        : isWrongSelection
            ? colors.errorSurface
            : colors.card;
    final Color borderColor = isCorrectOption
        ? colors.success
        : isWrongSelection
            ? colors.error
            : colors.border;
    final double borderWidth =
        (isCorrectOption || isWrongSelection) ? 1.8 : 1.0;

    return Container(
      key: Key('exam_sheet_option_$optionKey'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isCorrectOption
                      ? colors.success
                      : isWrongSelection
                          ? colors.error
                          : colors.surfaceElevated,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    badgeLabel.length <= 2 ? badgeLabel : badgeLabel[0],
                    style: AppTypography.labelMedium.copyWith(
                      color: (isCorrectOption || isWrongSelection)
                          ? Colors.white
                          : colors.textSecondary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  optionText,
                  style: AppTypography.bodyLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: (isCorrectOption || isWrongSelection)
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (isCorrectOption || isWrongSelection) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (isWrongSelection)
                  _OptionTagPill(
                    label: T.t('Twoja odpowiedź (✗)'),
                    color: colors.error,
                    backgroundColor: colors.error.withValues(alpha: 0.14),
                  ),
                if (isCorrectOption)
                  _OptionTagPill(
                    label: T.t('Poprawna odpowiedź (✓)'),
                    color: colors.success,
                    backgroundColor: colors.success.withValues(alpha: 0.14),
                  ),
                if (isCorrectOption && isUserSelected)
                  _OptionTagPill(
                    label: T.t('Twoja odpowiedź'),
                    color: colors.success,
                    backgroundColor: colors.card,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionTagPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;

  const _OptionTagPill({
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  final int wrongCount;
  final bool isStartingRandomExam;
  final String restartButtonLabel;
  final VoidCallback? onPracticeMistakes;
  final VoidCallback onNewRandomExam;
  final VoidCallback onBackToMenu;

  const _BottomActionBar({
    required this.wrongCount,
    required this.isStartingRandomExam,
    this.restartButtonLabel = 'Nowy egzamin losowy',
    required this.onPracticeMistakes,
    required this.onNewRandomExam,
    required this.onBackToMenu,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    key: const Key('exam_practice_mistakes_button'),
                    onPressed: onPracticeMistakes,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(CupertinoIcons.book_fill, size: 18),
                    label: Text(
                      wrongCount > 0
                          ? T.tf(
                              'Przećwicz teraz błędy z tego egzaminu ({count})',
                              {'count': wrongCount},
                            )
                          : T.t('Przećwicz teraz błędy z tego egzaminu'),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (MediaQuery.textScalerOf(context).scale(1.0) >= 1.5)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('exam_new_random_button'),
                          onPressed:
                              isStartingRandomExam ? null : onNewRandomExam,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: isStartingRandomExam
                              ? const ExcludeSemantics(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : const Icon(CupertinoIcons.shuffle, size: 16),
                          label: Text(
                            restartButtonLabel,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: const Key('exam_back_to_menu_button'),
                          onPressed: onBackToMenu,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.home_outlined,
                            size: 18,
                          ),
                          label: Text(
                            T.t('Powrót do menu'),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('exam_new_random_button'),
                            onPressed:
                                isStartingRandomExam ? null : onNewRandomExam,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: isStartingRandomExam
                                ? const ExcludeSemantics(
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : const Icon(CupertinoIcons.shuffle, size: 16),
                            label: Text(
                              restartButtonLabel,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('exam_back_to_menu_button'),
                            onPressed: onBackToMenu,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(
                              Icons.home_outlined,
                              size: 18,
                            ),
                            label: Text(
                              T.t('Powrót do menu'),
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
