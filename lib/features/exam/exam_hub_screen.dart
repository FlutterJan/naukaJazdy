import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/presets/word_exam_presets.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_history_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/screens/custom_exam_builder_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/exam/widgets/word_exam_offline_guard.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wsteczne aliasy zachowujące pełną kompatybilność z routingiem i testami.
typedef ExamCenterScreen = ExamHubScreen;
typedef Testy = ExamHubScreen;

@immutable
class _ExamScoreRecord {
  final int score;
  final int maxPoints;

  const _ExamScoreRecord({
    required this.score,
    required this.maxPoints,
  });

  int get percentage {
    if (maxPoints <= 0) return 0;
    return ((score / maxPoints) * 100).round().clamp(0, 100);
  }

  /// Zaliczenie zestawu WORD: `>= 92%` (czyli `>= 68 / 74 pkt`).
  bool get passed => WordExamGenerator.isPercentagePassing(
        score: score,
        maxPoints: maxPoints,
      );
}

/// Zakładka Centrum Egzaminu oferująca 4 formaty symulacji:
/// 1. Pełny Egzamin Państwowy WORD (32 pytania / 74 pkt)
/// 2. Szybki Sprint Egzaminacyjny (10 pytań / 25 pkt: 6 podstawowych + 4 specjalistyczne)
/// 3. Egzamin „Nagła Śmierć" (Sudden Death — trwa do pierwszego błędu)
/// 4. Zestawy Egzaminacyjne 1–40 (zielony pierścień dla >= 92%, czyli >= 68/74 pkt).
class ExamHubScreen extends ConsumerStatefulWidget {
  const ExamHubScreen({super.key});

  @override
  ConsumerState<ExamHubScreen> createState() => _ExamHubScreenState();
}

class _ExamHubScreenState extends ConsumerState<ExamHubScreen> {
  final WordExamPresets _testTables = WordExamPresets();
  int _activeCategoryIndex = LicenseCategory.b.legacyIndex;
  List<List<int>> _currentTestList = const <List<int>>[];
  Map<int, _ExamScoreRecord> _testResults = const <int, _ExamScoreRecord>{};
  _ExamScoreRecord? _lastRandomResult;
  _ExamScoreRecord? _lastSprintResult;
  _ExamScoreRecord? _hardcoreStressLastResult;
  int _hardcoreStressBestScore = 0;
  bool _hasWordStressBadge = false;
  int _suddenDeathBestStreak = 0;
  Set<int> _lastRandomQuestionIds = const <int>{};
  bool _isStartingExam = false;
  ExamFormat? _startingFormat;
  bool _isStartingHardcoreStress = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(appSettingsProvider);
    _activeCategoryIndex = settings.licenseCategory.legacyIndex;
    _currentTestList = _getTestListForCategory(_activeCategoryIndex);
    _syncSavedScoresSyncIfPossible();
    _loadAllSavedScores();
  }

  List<List<int>> _getTestListForCategory(int categoryIndex) {
    return switch (categoryIndex) {
      0 => _testTables.tabelaA,
      1 => _testTables.tabelaB,
      2 => _testTables.tabelaC,
      3 => _testTables.tabelaD,
      4 => _testTables.tabelaT,
      _ => _testTables.tabelaB,
    };
  }

  void _syncSavedScoresSyncIfPossible() {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    ExamHistoryRepository.instance.syncFromPrefs(prefs);
    GamificationService.instance.syncFromPrefs(prefs);
    final parsed = _readScoresFromPrefs(
      prefs,
      categoryIndex: _activeCategoryIndex,
      setCount: _currentTestList.length,
    );
    _testResults = parsed.trainingResults;
    _lastRandomResult = parsed.randomResult;
    _lastSprintResult = parsed.sprintResult;
    _hardcoreStressLastResult = parsed.hardcoreStressResult;
    _hardcoreStressBestScore = parsed.hardcoreStressBestScore;
    _hasWordStressBadge =
        GamificationService.instance.isWordStressResistantUnlocked;
    _suddenDeathBestStreak = parsed.suddenDeathBestStreak;
  }

  Future<void> _loadAllSavedScores() async {
    final LicenseCategory activeCategory =
        ref.read(appSettingsProvider).licenseCategory;
    final int categoryIndex = activeCategory.legacyIndex;
    final List<List<int>> testList = _getTestListForCategory(categoryIndex);
    final prefs =
        ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
    await ExamHistoryRepository.instance.ensureInitialized(prefs: prefs);
    await GamificationService.instance.ensureInitialized(prefs: prefs);

    final parsed = _readScoresFromPrefs(
      prefs,
      categoryIndex: categoryIndex,
      setCount: testList.length,
    );

    if (!mounted) return;
    setState(() {
      _activeCategoryIndex = categoryIndex;
      _currentTestList = testList;
      _testResults = parsed.trainingResults;
      _lastRandomResult = parsed.randomResult;
      _lastSprintResult = parsed.sprintResult;
      _hardcoreStressLastResult = parsed.hardcoreStressResult;
      _hardcoreStressBestScore = parsed.hardcoreStressBestScore;
      _hasWordStressBadge =
          GamificationService.instance.isWordStressResistantUnlocked;
      _suddenDeathBestStreak = parsed.suddenDeathBestStreak;
    });
  }

  ({
    Map<int, _ExamScoreRecord> trainingResults,
    _ExamScoreRecord? randomResult,
    _ExamScoreRecord? sprintResult,
    _ExamScoreRecord? hardcoreStressResult,
    int hardcoreStressBestScore,
    int suddenDeathBestStreak,
  }) _readScoresFromPrefs(
    SharedPreferences prefs, {
    required int categoryIndex,
    required int setCount,
  }) {
    final Map<int, _ExamScoreRecord> trainingResults =
        <int, _ExamScoreRecord>{};

    for (int i = 0; i < setCount; i++) {
      final record = _parseScoreJson(
        prefs.getString('test_result_kat_${categoryIndex}_index_$i'),
      );
      if (record != null) {
        trainingResults[i] = record;
      }
    }

    final randomResult = _parseScoreJson(
      prefs.getString('test_result_kat_${categoryIndex}_index_-1'),
    );

    final sprint = ExamFormatStatsStore.readSprintLastResult(
      prefs,
      categoryIndex,
    );
    final _ExamScoreRecord? sprintResult = sprint == null
        ? null
        : _ExamScoreRecord(
            score: sprint.score,
            maxPoints: sprint.maxPoints,
          );
    final hardcore = WordExamStressStore.readHardcoreStressLastResult(
      prefs,
      categoryIndex,
    );
    final _ExamScoreRecord? hardcoreStressResult = hardcore == null
        ? null
        : _ExamScoreRecord(
            score: hardcore.score,
            maxPoints: hardcore.maxPoints,
          );
    final int hardcoreBest = WordExamStressStore.readHardcoreStressBestScore(
      prefs,
      categoryIndex,
    );
    final int bestStreak = ExamFormatStatsStore.readSuddenDeathBestStreak(
      prefs,
      categoryIndex,
    );

    return (
      trainingResults: trainingResults,
      randomResult: randomResult,
      sprintResult: sprintResult,
      hardcoreStressResult: hardcoreStressResult,
      hardcoreStressBestScore: hardcoreBest,
      suddenDeathBestStreak: bestStreak,
    );
  }

  _ExamScoreRecord? _parseScoreJson(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return null;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      final int score = (decoded['score'] as num?)?.toInt() ?? 0;
      final int maxPoints =
          (decoded['maxPoints'] as num?)?.toInt() ?? WordExamGenerator.maxPoints;
      return _ExamScoreRecord(score: score, maxPoints: maxPoints);
    } catch (_) {
      return null;
    }
  }

  Future<void> _startRandomWordExam(LicenseCategory category) async {
    if (_isStartingExam) return;
    HapticService.lightImpact();

    final sheet = await WordExamOfflineGuard.guardAndGenerateWordSheet(
      context,
      ref: ref,
      category: category,
      excludeQuestionIds: _lastRandomQuestionIds,
      beforeGeneration: () {
        if (!mounted) return;
        setState(() {
          _isStartingExam = true;
          _startingFormat = ExamFormat.fullWord;
        });
      },
    );
    if (!mounted) return;
    if (sheet == null) {
      setState(() {
        _isStartingExam = false;
        _startingFormat = null;
      });
      return;
    }

    try {
      if (sheet.rowIndices.isEmpty) {
        _showEmptyPoolMessage(category);
        return;
      }
      _lastRandomQuestionIds = sheet.questionIds.toSet();
      await _openTestSimulation(
        testIndex: -1,
        licenseIndex: category.legacyIndex,
        rowIndices: sheet.rowIndices,
        examFormat: ExamFormat.fullWord,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isStartingExam = false;
          _startingFormat = null;
        });
      }
    }
  }

  Future<void> _startHardcoreWordStressExam(LicenseCategory category) async {
    if (_isStartingExam) return;
    HapticService.heavyImpact();

    final action = await WordExamOfflineGuard.checkBeforeStart(
      context,
      ref: ref,
      category: category,
    );
    if (action == WordExamOfflineAction.cancelled || !mounted) return;

    setState(() {
      _isStartingExam = true;
      _startingFormat = ExamFormat.fullWord;
      _isStartingHardcoreStress = true;
    });

    try {
      final bool excludeVideos =
          action == WordExamOfflineAction.continueWithPhotosOnly;
      final prefs = ref.read(sharedPreferencesProvider);
      final sheet =
          await ref.read(wordExamGeneratorProvider).generateHardcoreWordStressExam(
                category: category,
                excludeQuestionIds: _lastRandomQuestionIds,
                excludeVideoQuestions: excludeVideos,
                prefs: prefs,
              );
      if (!mounted) return;
      if (sheet.rowIndices.isEmpty) {
        _showEmptyPoolMessage(category);
        return;
      }
      _lastRandomQuestionIds = sheet.questionIds.toSet();
      await _openTestSimulation(
        testIndex: -1,
        licenseIndex: category.legacyIndex,
        rowIndices: sheet.rowIndices,
        examFormat: ExamFormat.fullWord,
        difficultyMode: ExamDifficultyMode.hardcoreWordStress,
        forcedExamMode: ExamSimulationMode.officialWord,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isStartingExam = false;
          _startingFormat = null;
          _isStartingHardcoreStress = false;
        });
      }
    }
  }

  Future<void> _startSprintExam(LicenseCategory category) async {
    if (_isStartingExam) return;
    HapticService.lightImpact();

    final action = await WordExamOfflineGuard.checkBeforeStart(
      context,
      ref: ref,
      category: category,
    );
    if (action == WordExamOfflineAction.cancelled || !mounted) return;

    setState(() {
      _isStartingExam = true;
      _startingFormat = ExamFormat.sprint;
    });

    try {
      final bool excludeVideos =
          action == WordExamOfflineAction.continueWithPhotosOnly;
      final sheet =
          await ref.read(wordExamGeneratorProvider).generateSprintExam(
                category: category,
                excludeVideoQuestions: excludeVideos,
              );
      if (!mounted) return;
      if (sheet.rowIndices.isEmpty) {
        _showEmptyPoolMessage(category);
        return;
      }
      await _openTestSimulation(
        testIndex: -2,
        licenseIndex: category.legacyIndex,
        rowIndices: sheet.rowIndices,
        examFormat: ExamFormat.sprint,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isStartingExam = false;
          _startingFormat = null;
        });
      }
    }
  }

  Future<void> _startSuddenDeathExam(LicenseCategory category) async {
    if (_isStartingExam) return;
    HapticService.mediumImpact();

    final action = await WordExamOfflineGuard.checkBeforeStart(
      context,
      ref: ref,
      category: category,
    );
    if (action == WordExamOfflineAction.cancelled || !mounted) return;

    setState(() {
      _isStartingExam = true;
      _startingFormat = ExamFormat.suddenDeath;
    });

    try {
      final bool excludeVideos =
          action == WordExamOfflineAction.continueWithPhotosOnly;
      final indices = await ref
          .read(wordExamGeneratorProvider)
          .generateSuddenDeathRowIndices(
            category: category,
            excludeVideoQuestions: excludeVideos,
          );
      if (!mounted) return;
      if (indices.isEmpty) {
        _showEmptyPoolMessage(category);
        return;
      }
      await _openTestSimulation(
        testIndex: -3,
        licenseIndex: category.legacyIndex,
        rowIndices: indices,
        examFormat: ExamFormat.suddenDeath,
        suddenDeathInitialBest: _suddenDeathBestStreak,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isStartingExam = false;
          _startingFormat = null;
        });
      }
    }
  }

  void _showEmptyPoolMessage(LicenseCategory category) {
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
  }

  Future<void> _startTrainingSet(int index) async {
    if (_isStartingExam) return;
    if (index < 0 || index >= _currentTestList.length) return;
    HapticService.lightImpact();
    await _openTestSimulation(
      testIndex: index,
      licenseIndex: _activeCategoryIndex,
      rowIndices: _currentTestList[index],
      examFormat: ExamFormat.trainingSet,
    );
  }

  Future<void> _openTestSimulation({
    required int testIndex,
    required int licenseIndex,
    required List<int> rowIndices,
    required ExamFormat examFormat,
    ExamDifficultyMode difficultyMode = ExamDifficultyMode.standard,
    ExamSimulationMode? forcedExamMode,
    int? suddenDeathInitialBest,
  }) async {
    final ExamSimulationMode selectedMode =
        forcedExamMode ?? ref.read(examSimulationModeProvider);
    final DateTime startedAt = DateTime.now();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push(
        '/exam/simulation/$testIndex',
        extra: TestSimulationRouteArgs(
          currentScore: 0,
          kategoriaPrawaJazdy: licenseIndex,
          index: rowIndices,
          currentPos: 0,
          examMode: selectedMode,
          examFormat: examFormat,
          difficultyMode: difficultyMode,
          suddenDeathInitialBest: suddenDeathInitialBest,
          examStartedAt: startedAt,
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TestQuestion(
            kategoriaPrawaJazdy: licenseIndex,
            index: rowIndices,
            akutlanyIndexPyt: 0,
            indexTestu: testIndex,
            currentScore: 0,
            examMode: selectedMode,
            examFormat: examFormat,
            difficultyMode: difficultyMode,
            suddenDeathInitialBest: suddenDeathInitialBest,
            examStartedAt: startedAt,
          ),
        ),
      );
    }

    if (mounted) {
      await _loadAllSavedScores();
    }
  }

  void _openExamHistory() {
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
  }

  void _openCustomExamBuilder() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/exam/custom');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const CustomExamBuilderScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    ref.watch(examHistoryRevisionProvider);
    final providedPrefs = ref.watch(sharedPreferencesProvider);
    if (providedPrefs != null) {
      ExamHistoryRepository.instance.syncFromPrefs(providedPrefs);
    }
    final examMode = ref.watch(examSimulationModeProvider);
    T.syncFromLanguage(settings.language);

    ref.listen<AppSettingsState>(appSettingsProvider, (previous, next) {
      if (previous?.licenseCategory != next.licenseCategory) {
        _lastRandomQuestionIds = const <int>{};
        _loadAllSavedScores();
      }
    });
    ref.listen<int>(progressRevisionProvider, (previous, next) {
      _loadAllSavedScores();
    });

    final subscription = ref.watch(subscriptionProvider);
    final colors = context.appColors;
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isTablet = screenWidth > 600;
    final GoRouter? router = GoRouter.maybeOf(context);
    final bool canPop = router?.canPop() ?? Navigator.of(context).canPop();

    final int completedCount = _testResults.length;
    final int passedCount = _testResults.values.where((r) => r.passed).length;
    final historyMetrics = ExamHistoryRepository.instance.computeMetrics(
      licenseCategory: settings.licenseCategory.code,
    );

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                tooltip: T.t('Wstecz'),
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: () {
                  if (router?.canPop() ?? false) {
                    context.pop();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              )
            : null,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.background,
        title: Text(
          T.tf(
            'Centrum Egzaminu • Kat. {code}',
            {'code': settings.licenseCategory.code},
          ),
          style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              key: const Key('exam_center_history_button'),
              onPressed: _openExamHistory,
              style: TextButton.styleFrom(
                foregroundColor: colors.primary,
                backgroundColor: colors.primary.withValues(alpha: 0.1),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(CupertinoIcons.chart_bar_alt_fill, size: 15),
              label: Text(
                historyMetrics.totalAttempts > 0
                    ? T.tf(
                        'Historia ({count})',
                        {'count': historyMetrics.totalAttempts},
                      )
                    : T.t('Historia'),
                style: AppTypography.labelMedium.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isTablet ? 920 : 640),
          child: CustomScrollView(
            scrollCacheExtent: const ScrollCacheExtent.pixels(500),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _ExamModeSelectorCard(
                    selectedMode: examMode,
                    onModeSelected: (mode) {
                      HapticService.selectionClick();
                      ref.read(examSimulationModeProvider.notifier).setMode(mode);
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _WordRandomExamHeroCard(
                    licenseCode: settings.licenseCategory.code,
                    lastResult: _lastRandomResult,
                    isGenerating: _isStartingExam &&
                        _startingFormat == ExamFormat.fullWord &&
                        !_isStartingHardcoreStress,
                    isProUser: subscription.isProUser,
                    remainingFreeExamsToday: subscription.remainingFreeExamsToday,
                    onStartTap: () =>
                        _startRandomWordExam(settings.licenseCategory),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _HardcoreWordStressExamCard(
                    licenseCode: settings.licenseCategory.code,
                    lastResult: _hardcoreStressLastResult,
                    bestScore: _hardcoreStressBestScore,
                    hasBadge: _hasWordStressBadge,
                    isGenerating: _isStartingExam && _isStartingHardcoreStress,
                    onStartTap: () =>
                        _startHardcoreWordStressExam(settings.licenseCategory),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _AlternativeFormatsRow(
                    lastSprintResult: _lastSprintResult,
                    suddenDeathBestStreak: _suddenDeathBestStreak,
                    isStartingSprint: _isStartingExam &&
                        _startingFormat == ExamFormat.sprint,
                    isStartingSuddenDeath: _isStartingExam &&
                        _startingFormat == ExamFormat.suddenDeath,
                    onStartSprint: () =>
                        _startSprintExam(settings.licenseCategory),
                    onStartSuddenDeath: () =>
                        _startSuddenDeathExam(settings.licenseCategory),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _CustomExamBuilderEntryCard(
                    onTap: _openCustomExamBuilder,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _TrainingSetsHeader(
                    totalSets: _currentTestList.length,
                    completedCount: completedCount,
                    passedCount: passedCount,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverGrid(
                  gridDelegate: () {
                    final double textScale =
                        MediaQuery.textScalerOf(context).scale(1.0);
                    if (isTablet) {
                      return textScale > 1.15
                          ? SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 210,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              mainAxisExtent: 205.0 *
                                  (textScale * 0.85).clamp(1.0, 2.0),
                            )
                          : const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 210,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 0.96,
                            );
                    }
                    if (textScale > 1.15) {
                      return SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: textScale >= 1.65 ? 1 : 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent:
                            185.0 * (textScale * 0.85).clamp(1.0, 2.0),
                      );
                    }
                    return const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.94,
                    );
                  }(),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => KeyedSubtree(
                      key: ValueKey('exam_set_item_$index'),
                      child: _TrainingSetCard(
                        index: index,
                        result: _testResults[index],
                        onTap: () => _startTrainingSet(index),
                      ),
                    ),
                    childCount: _currentTestList.length,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExamModeSelectorCard extends StatelessWidget {
  final ExamSimulationMode selectedMode;
  final ValueChanged<ExamSimulationMode> onModeSelected;

  const _ExamModeSelectorCard({
    required this.selectedMode,
    required this.onModeSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isTraining = selectedMode == ExamSimulationMode.training;

    return AppCard(
      key: const Key('exam_mode_selector_card'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      borderColor:
          isTraining ? colors.warning.withValues(alpha: 0.4) : colors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (MediaQuery.textScalerOf(context).scale(1.0) >= 1.5)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ModeToggleOption(
                  key: const Key('exam_mode_official_option'),
                  title: T.t('Tryb Państwowy (Czysty WORD)'),
                  icon: CupertinoIcons.shield_lefthalf_fill,
                  isSelected: !isTraining,
                  accentColor: colors.primary,
                  onTap: () => onModeSelected(ExamSimulationMode.officialWord),
                ),
                const SizedBox(height: 8),
                _ModeToggleOption(
                  key: const Key('exam_mode_training_option'),
                  title: T.t('Tryb Treningowy Egzaminu'),
                  icon: CupertinoIcons.checkmark_seal_fill,
                  isSelected: isTraining,
                  accentColor: colors.warning,
                  onTap: () => onModeSelected(ExamSimulationMode.training),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: _ModeToggleOption(
                    key: const Key('exam_mode_official_option'),
                    title: T.t('Tryb Państwowy (Czysty WORD)'),
                    icon: CupertinoIcons.shield_lefthalf_fill,
                    isSelected: !isTraining,
                    accentColor: colors.primary,
                    onTap: () => onModeSelected(ExamSimulationMode.officialWord),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeToggleOption(
                    key: const Key('exam_mode_training_option'),
                    title: T.t('Tryb Treningowy Egzaminu'),
                    icon: CupertinoIcons.checkmark_seal_fill,
                    isSelected: isTraining,
                    accentColor: colors.warning,
                    onTap: () => onModeSelected(ExamSimulationMode.training),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 5),
          Text(
            isTraining
                ? T.t(
                    'Po zatwierdzeniu odpowiedzi od razu zobaczysz zdobyte punkty i wyjaśnienie.',
                  )
                : T.t(
                    'Jak w WORD: zmiana odpowiedzi możliwa przed przejściem dalej; wynik na końcu.',
                  ),
            key: const Key('exam_mode_description'),
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeToggleOption extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  const _ModeToggleOption({
    super.key,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: title,
      excludeSemantics: true,
      child: Material(
        color: isSelected
            ? accentColor.withValues(alpha: 0.12)
            : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? accentColor : colors.border,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? accentColor : colors.textSecondary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: isSelected ? accentColor : colors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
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

class _WordRandomExamHeroCard extends StatelessWidget {
  final String licenseCode;
  final _ExamScoreRecord? lastResult;
  final bool isGenerating;
  final bool isProUser;
  final int remainingFreeExamsToday;
  final VoidCallback onStartTap;

  const _WordRandomExamHeroCard({
    required this.licenseCode,
    required this.lastResult,
    required this.isGenerating,
    this.isProUser = true,
    this.remainingFreeExamsToday = 1,
    required this.onStartTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final last = lastResult;

    return AppCard(
      key: const Key('word_random_exam_card'),
      onTap: isGenerating ? null : onStartTap,
      padding: const EdgeInsets.all(13),
      backgroundColor: colors.card,
      borderColor: colors.primary.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.shuffle,
                        size: 12,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          T.tf(
                            'TRYB GŁÓWNY • KAT. {code}',
                            {'code': licenseCode},
                          ),
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.successSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    T.tf('Próg {pass}/{max} pkt', {
                      'pass': WordExamGenerator.passingScore,
                      'max': WordExamGenerator.maxPoints,
                    }),
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!isProUser)
                  Container(
                    key: const Key('exam_free_daily_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.proPurple.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      T.tf('Darmowy egzamin dzisiaj: {left}/1', <String, Object?>{
                        'left': remainingFreeExamsToday.clamp(0, 1),
                      }),
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.proPurple,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Text(
            T.t('Symulacja Egzaminu Państwowego WORD (Losowy Arkusz)'),
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            T.tf(
              'Pełny Egzamin Państwowy WORD ({count} pytania / {max} pkt)',
              {
                'count': WordExamGenerator.totalQuestionsCount,
                'max': WordExamGenerator.maxPoints,
              },
            ),
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: [
              _RuleBadge(
                label: T.t('20 Tak/Nie (10×3, 6×2, 4×1 pkt)'),
                icon: CupertinoIcons.check_mark_circled,
                color: colors.primary,
                surfaceColor: colors.primary.withValues(alpha: 0.12),
              ),
              _RuleBadge(
                label: T.t('12 A/B/C (6×3, 4×2, 2×1 pkt)'),
                icon: CupertinoIcons.list_bullet,
                color: colors.secondary,
                surfaceColor: colors.secondary.withValues(alpha: 0.12),
              ),
            ],
          ),
          if (last != null) ...[
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color:
                    last.passed ? colors.successSurface : colors.errorSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    last.passed
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded,
                    size: 14,
                    color: last.passed ? colors.success : colors.error,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      T.tf(
                        'Ostatni losowy wynik: {score} / {max} pkt • {status}',
                        {
                          'score': last.score,
                          'max': last.maxPoints,
                          'status':
                              last.passed ? T.t('Zdany') : T.t('Do poprawy'),
                        },
                      ),
                      style: AppTypography.labelSmall.copyWith(
                        color: last.passed ? colors.success : colors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('word_random_exam_start_button'),
              onPressed: isGenerating ? null : onStartTap,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: isGenerating
                  ? const ExcludeSemantics(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : const Icon(CupertinoIcons.play_arrow_solid, size: 17),
              label: Text(
                isGenerating
                    ? T.t('Losowanie arkusza WORD...')
                    : T.t('Rozpocznij pełny egzamin WORD'),
                style: AppTypography.titleSmall.copyWith(
                  color: Colors.white,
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

class _CustomExamBuilderEntryCard extends StatelessWidget {
  final VoidCallback onTap;

  const _CustomExamBuilderEntryCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        key: const Key('exam_hub_custom_builder_button'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: colors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      T.t('Kreator Egzaminu Celowanego'),
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      T.t(
                        'Tylko pytania za 3 pkt, skrzyżowania, znaki lub własne działy',
                      ),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: colors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlternativeFormatsRow extends StatelessWidget {
  final _ExamScoreRecord? lastSprintResult;
  final int suddenDeathBestStreak;
  final bool isStartingSprint;
  final bool isStartingSuddenDeath;
  final VoidCallback onStartSprint;
  final VoidCallback onStartSuddenDeath;

  const _AlternativeFormatsRow({
    required this.lastSprintResult,
    required this.suddenDeathBestStreak,
    required this.isStartingSprint,
    required this.isStartingSuddenDeath,
    required this.onStartSprint,
    required this.onStartSuddenDeath,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sprint = lastSprintResult;
    final String sprintStatusText = sprint != null
        ? T.tf('Ostatni: {score}/{max} pkt • {status}', {
            'score': sprint.score,
            'max': sprint.maxPoints,
            'status': sprint.passed ? T.t('Zdany') : T.t('Do poprawy'),
          })
        : T.t('6 Tak/Nie + 4 A/B/C • ~3 min');

    final String suddenDeathStatusText = suddenDeathBestStreak > 0
        ? T.tf('Rekord serii: {streak} pyt.', {'streak': suddenDeathBestStreak})
        : T.t('Rekord: 0 • Pobij wynik!');

    final Widget sprintCard = _FormatActionCard(
      cardKey: const Key('exam_sprint_card'),
      buttonKey: const Key('exam_sprint_start_button'),
      badgeText: T.t('10 PYTAŃ / 25 PKT'),
      title: T.t('Szybki Sprint Egzaminacyjny'),
      subtitle: sprintStatusText,
      ctaText: isStartingSprint ? T.t('Losowanie...') : T.t('Start Sprintu'),
      icon: CupertinoIcons.bolt_fill,
      accentColor: colors.secondary,
      isLoading: isStartingSprint,
      onTap: onStartSprint,
    );

    final Widget suddenDeathCard = _FormatActionCard(
      cardKey: const Key('exam_sudden_death_card'),
      buttonKey: const Key('exam_sudden_death_start_button'),
      badgeText: T.t('DO 1. BŁĘDU'),
      title: T.t('Egzamin „Nagła Śmierć"'),
      subtitle: suddenDeathStatusText,
      ctaText:
          isStartingSuddenDeath ? T.t('Ładowanie...') : T.t('Graj serię'),
      icon: CupertinoIcons.flame_fill,
      accentColor: colors.warning,
      isLoading: isStartingSuddenDeath,
      onTap: onStartSuddenDeath,
    );

    if (MediaQuery.textScalerOf(context).scale(1.0) >= 1.45) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sprintCard,
          const SizedBox(height: 10),
          suddenDeathCard,
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: sprintCard),
          const SizedBox(width: 10),
          Expanded(child: suddenDeathCard),
        ],
      ),
    );
  }
}

class _FormatActionCard extends StatelessWidget {
  final Key cardKey;
  final Key buttonKey;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaText;
  final IconData icon;
  final Color accentColor;
  final bool isLoading;
  final VoidCallback onTap;

  const _FormatActionCard({
    required this.cardKey,
    required this.buttonKey,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaText,
    required this.icon,
    required this.accentColor,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      key: cardKey,
      onTap: isLoading ? null : onTap,
      padding: const EdgeInsets.all(10),
      borderColor: accentColor.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(icon, size: 13, color: accentColor),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      badgeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: buttonKey,
              onPressed: isLoading ? null : onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: accentColor,
                side: BorderSide(color: accentColor.withValues(alpha: 0.55)),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                ctaText,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMedium.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color surfaceColor;

  const _RuleBadge({
    required this.label,
    required this.icon,
    required this.color,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainingSetsHeader extends StatelessWidget {
  final int totalSets;
  final int completedCount;
  final int passedCount;

  const _TrainingSetsHeader({
    required this.totalSets,
    required this.completedCount,
    required this.passedCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          T.tf('Zestawy Treningowe 1–{total}', {'total': totalSets}),
          key: const Key('training_sets_section_header'),
          style: AppTypography.titleMedium.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          T.tf(
            'Zestawy Egzaminacyjne 1–{total} • Zielony pierścień ≥ {percent}% (≥ {pass}/{max} pkt) • Ukończone: {completed}/{total} • Zdane: {passed}',
            {
              'total': totalSets,
              'percent': WordExamGenerator.passingPercentage,
              'pass': WordExamGenerator.passingScore,
              'max': WordExamGenerator.maxPoints,
              'completed': completedCount,
              'passed': passedCount,
            },
          ),
          style: AppTypography.bodySmall.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _TrainingSetCard extends StatelessWidget {
  final int index;
  final _ExamScoreRecord? result;
  final VoidCallback onTap;

  const _TrainingSetCard({
    required this.index,
    required this.result,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final res = result;
    final bool hasResult = res != null;
    final bool passed = res?.passed ?? false;
    final int percent = res?.percentage ?? 0;

    final Color accentColor = !hasResult
        ? colors.primary
        : passed
            ? colors.success
            : colors.error;

    final Color borderColor = !hasResult
        ? colors.border
        : accentColor.withValues(alpha: 0.4);

    final String setTitle = T.tf('Zestaw {num}', {'num': index + 1});
    final String semanticSummary = hasResult
        ? T.tf('{percent}%, {score} / {max} pkt, {status}', {
            'percent': percent,
            'score': res.score,
            'max': res.maxPoints,
            'status': passed ? T.t('Zdany') : T.t('Do poprawy'),
          })
        : T.tf('{count} pytań, nieukończony', {
            'count': WordExamGenerator.totalQuestionsCount,
          });

    return AppCard(
      key: Key('training_set_card_$index'),
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: borderColor,
      semanticButton: true,
      semanticLabel: setTitle,
      semanticValue: semanticSummary,
      excludeChildSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#${index + 1}',
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (hasResult) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: passed
                          ? colors.successSurface
                          : colors.errorSurface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      passed ? T.t('Zdany') : T.t('Do poprawy'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    key: Key('training_set_ring_$index'),
                    value: hasResult ? (percent / 100.0).clamp(0.0, 1.0) : 0.0,
                    strokeWidth: 5,
                    backgroundColor: colors.border.withValues(alpha: 0.55),
                    color: accentColor,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$percent%',
                      style: AppTypography.titleSmall.copyWith(
                        color: hasResult ? accentColor : colors.textSecondary,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                T.tf('Zestaw {num}', {'num': index + 1}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hasResult
                    ? T.tf('{score} / {max} pkt', {
                        'score': res.score,
                        'max': res.maxPoints,
                      })
                    : T.tf('{count} pytań', {
                        'count': WordExamGenerator.totalQuestionsCount,
                      }),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HardcoreWordStressExamCard extends StatelessWidget {
  final String licenseCode;
  final _ExamScoreRecord? lastResult;
  final int bestScore;
  final bool hasBadge;
  final bool isGenerating;
  final VoidCallback onStartTap;

  const _HardcoreWordStressExamCard({
    required this.licenseCode,
    required this.lastResult,
    required this.bestScore,
    required this.hasBadge,
    required this.isGenerating,
    required this.onStartTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool hasPassedBefore =
        hasBadge || WordExamGenerator.isPassingScore(bestScore);

    return AppCard(
      key: const Key('exam_hub_hardcore_stress_card'),
      padding: const EdgeInsets.all(16),
      backgroundColor: colors.card,
      borderColor: AppColors.error.withValues(alpha: 0.45),
      borderWidth: 1.4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'HARDCORE WORD • KAT. $licenseCode',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: hasPassedBefore
                      ? colors.successSurface
                      : colors.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  hasPassedBefore
                      ? '🛡️ Odporny na Stres WORD'
                      : 'Odznaka: >= 68/74 pkt',
                  style: AppTypography.labelSmall.copyWith(
                    color: hasPassedBefore
                        ? colors.success
                        : colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '🔥 Tryb Stresu Egzaminacyjnego WORD (Najtrudniejszy Zestaw 32 Pytań)',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '20 pytań podstawowych + 12 specjalistycznych (74 pkt, próg 68/74). Priorytetyzuje Twoje błędy, odpowiedzi z ostatniej sekundy, Top 100 Pułapek WORD oraz skrzyżowania i tramwaje. Tykający zegar w ostatnich 5 s i brak podglądu odpowiedzi do 32. pytania.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
              height: 1.35,
            ),
          ),
          if (lastResult != null || bestScore > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Najlepszy wynik: $bestScore/74 pkt${lastResult != null ? ' • Ostatnio: ${lastResult!.score}/${lastResult!.maxPoints} pkt' : ''}',
              style: AppTypography.labelMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('exam_hub_hardcore_stress_start_button'),
            onPressed: isGenerating ? null : onStartTap,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: isGenerating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.local_fire_department_rounded),
            label: Text(
              isGenerating
                  ? 'Losowanie najtrudniejszego zestawu...'
                  : 'Rozpocznij Tryb Stresu WORD',
              style: AppTypography.titleSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
