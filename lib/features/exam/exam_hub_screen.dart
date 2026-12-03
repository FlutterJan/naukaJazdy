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
import 'package:nauka_jazdy/features/osk/presentation/osk_internal_exam_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wsteczne aliasy zachowujące pełną kompatybilność z routingiem i testami.
typedef ExamCenterScreen = ExamHubScreen;
typedef Testy = ExamHubScreen;

/// Filtr statusu dla sekcji 40 gotowych arkuszy egzaminacyjnych w [ExamHubScreen].
enum ExamSheetStatusFilter {
  all,
  unfinished,
  passed,
  failed,
}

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

/// Zakładka Centrum Egzaminu w architekturze 3 czystych stref (Daylight Precision):
/// 1. Strefa 1: Hero Egzaminu Państwowego WORD 1:1 (Oficjalny WORD / Treningowy / Nagła Śmierć)
/// 2. Strefa 2: Tryby Specjalne Egzaminu (Kreator Własny, Tryb Stresu WORD, Egzamin Wewnętrzny OSK)
///    + Szybki Sprint, Nagła Śmierć i Historia Egzaminów
/// 3. Strefa 3: Zwijana sekcja 40 Gotowych Arkuszy Egzaminacyjnych z filtrem statusu.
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
  bool _heroSuddenDeathSelected = false;
  bool _isTrainingSetsExpanded = true;
  ExamSheetStatusFilter _sheetFilter = ExamSheetStatusFilter.all;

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

  Future<void> _openOskInternalExam() async {
    HapticService.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const OskInternalExamScreen(),
      ),
    );
    if (mounted) {
      await _loadAllSavedScores();
    }
  }

  List<int> _filteredTrainingSetIndices() {
    final List<int> result = <int>[];
    for (int i = 0; i < _currentTestList.length; i++) {
      final _ExamScoreRecord? record = _testResults[i];
      final bool matches = switch (_sheetFilter) {
        ExamSheetStatusFilter.all => true,
        ExamSheetStatusFilter.unfinished => record == null,
        ExamSheetStatusFilter.passed => record != null && record.passed,
        ExamSheetStatusFilter.failed => record != null && !record.passed,
      };
      if (matches) {
        result.add(i);
      }
    }
    return result;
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

    final int totalSets = _currentTestList.length;
    final int completedCount = _testResults.length;
    final int passedCount = _testResults.values.where((r) => r.passed).length;
    final int failedCount = (completedCount - passedCount).clamp(0, totalSets);
    final int unfinishedCount = (totalSets - completedCount).clamp(0, totalSets);
    final List<int> filteredIndices = _filteredTrainingSetIndices();

    final historyMetrics = ExamHistoryRepository.instance.computeMetrics(
      licenseCategory: settings.licenseCategory.code,
    );

    final bool isHeroGenerating = _heroSuddenDeathSelected
        ? (_isStartingExam && _startingFormat == ExamFormat.suddenDeath)
        : (_isStartingExam &&
            _startingFormat == ExamFormat.fullWord &&
            !_isStartingHardcoreStress);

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
          constraints: BoxConstraints(maxWidth: isTablet ? 960 : 640),
          child: CustomScrollView(
            scrollCacheExtent: const ScrollCacheExtent.pixels(500),
            slivers: [
              // STREFA 1: Hero Egzaminu Państwowego WORD 1:1
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: KeyedSubtree(
                    key: const Key('exam_hub_zone1_hero'),
                    child: _WordRandomExamHeroCard(
                      licenseCode: settings.licenseCategory.code,
                      selectedMode: examMode,
                      isSuddenDeathSelected: _heroSuddenDeathSelected,
                      lastResult: _lastRandomResult,
                      suddenDeathBestStreak: _suddenDeathBestStreak,
                      isGenerating: isHeroGenerating,
                      isProUser: subscription.isProUser,
                      remainingFreeExamsToday:
                          subscription.remainingFreeExamsToday,
                      onModeSelected: (mode) {
                        HapticService.selectionClick();
                        setState(() {
                          _heroSuddenDeathSelected = false;
                        });
                        ref
                            .read(examSimulationModeProvider.notifier)
                            .setMode(mode);
                      },
                      onSuddenDeathSelected: () {
                        HapticService.selectionClick();
                        setState(() {
                          _heroSuddenDeathSelected = true;
                        });
                      },
                      onStartTap: () {
                        if (_heroSuddenDeathSelected) {
                          _startSuddenDeathExam(settings.licenseCategory);
                        } else {
                          _startRandomWordExam(settings.licenseCategory);
                        }
                      },
                    ),
                  ),
                ),
              ),

              // STREFA 2: Tryby Specjalne Egzaminu (3 kafelki główne + szybkie formaty & historia)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: KeyedSubtree(
                    key: const Key('exam_hub_zone2_special_modes'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          T.t('Tryby Specjalne Egzaminu'),
                          style: AppTypography.titleMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _SpecialModesRow(
                          key: const Key('exam_hub_special_modes_row'),
                          licenseCode: settings.licenseCategory.code,
                          hardcoreLastResult: _hardcoreStressLastResult,
                          hardcoreBestScore: _hardcoreStressBestScore,
                          hasWordStressBadge: _hasWordStressBadge,
                          isGeneratingHardcore:
                              _isStartingExam && _isStartingHardcoreStress,
                          onOpenCustomBuilder: _openCustomExamBuilder,
                          onStartHardcoreStress: () =>
                              _startHardcoreWordStressExam(
                            settings.licenseCategory,
                          ),
                          onOpenOskInternalExam: _openOskInternalExam,
                        ),
                        const SizedBox(height: 10),
                        _SecondaryFormatsAndHistoryRow(
                          key: const Key('exam_hub_quick_formats_row'),
                          lastSprintResult: _lastSprintResult,
                          suddenDeathBestStreak: _suddenDeathBestStreak,
                          historyTotalAttempts: historyMetrics.totalAttempts,
                          historyPassedAttempts: historyMetrics.passedCount,
                          isStartingSprint: _isStartingExam &&
                              _startingFormat == ExamFormat.sprint,
                          isStartingSuddenDeath: _isStartingExam &&
                              _startingFormat == ExamFormat.suddenDeath,
                          onStartSprint: () =>
                              _startSprintExam(settings.licenseCategory),
                          onStartSuddenDeath: () =>
                              _startSuddenDeathExam(settings.licenseCategory),
                          onOpenHistory: _openExamHistory,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // STREFA 3: Zwijana sekcja 40 Gotowych Arkuszy Egzaminacyjnych z filtrem statusu
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: KeyedSubtree(
                    key: const Key('exam_hub_zone3_training_sets'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TrainingSetsHeader(
                          totalSets: totalSets,
                          completedCount: completedCount,
                          passedCount: passedCount,
                          isExpanded: _isTrainingSetsExpanded,
                          onToggleExpanded: () {
                            HapticService.selectionClick();
                            setState(() {
                              _isTrainingSetsExpanded =
                                  !_isTrainingSetsExpanded;
                            });
                          },
                        ),
                        if (_isTrainingSetsExpanded) ...[
                          const SizedBox(height: 10),
                          _TrainingSetsFilterBar(
                            selectedFilter: _sheetFilter,
                            totalCount: totalSets,
                            unfinishedCount: unfinishedCount,
                            passedCount: passedCount,
                            failedCount: failedCount,
                            onSelected: (filter) {
                              HapticService.selectionClick();
                              setState(() {
                                _sheetFilter = filter;
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              if (_isTrainingSetsExpanded && filteredIndices.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      key: const Key('exam_training_sets_empty_filter'),
                      borderRadius: 18,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            CupertinoIcons.doc_text_search,
                            size: 28,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            T.tf(
                              'Brak arkuszy dla filtra „{filter}”.',
                              <String, Object?>{
                                'filter': switch (_sheetFilter) {
                                  ExamSheetStatusFilter.all => T.t('Wszystkie'),
                                  ExamSheetStatusFilter.unfinished =>
                                    T.t('Nieukończone'),
                                  ExamSheetStatusFilter.passed => T.t('Zdane'),
                                  ExamSheetStatusFilter.failed =>
                                    T.t('Do poprawy'),
                                },
                              },
                            ),
                            textAlign: TextAlign.center,
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            key: const Key('exam_sets_reset_filter_button'),
                            onPressed: () {
                              HapticService.selectionClick();
                              setState(() {
                                _sheetFilter = ExamSheetStatusFilter.all;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(T.t('Wyczyść filtr')),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (_isTrainingSetsExpanded)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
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
                      (context, gridPosition) {
                        final int originalIndex =
                            filteredIndices[gridPosition];
                        return KeyedSubtree(
                          key: ValueKey('exam_set_item_$originalIndex'),
                          child: _TrainingSetCard(
                            index: originalIndex,
                            result: _testResults[originalIndex],
                            onTap: () => _startTrainingSet(originalIndex),
                          ),
                        );
                      },
                      childCount: filteredIndices.length,
                    ),
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordRandomExamHeroCard extends StatelessWidget {
  final String licenseCode;
  final ExamSimulationMode selectedMode;
  final bool isSuddenDeathSelected;
  final _ExamScoreRecord? lastResult;
  final int suddenDeathBestStreak;
  final bool isGenerating;
  final bool isProUser;
  final int remainingFreeExamsToday;
  final ValueChanged<ExamSimulationMode> onModeSelected;
  final VoidCallback onSuddenDeathSelected;
  final VoidCallback onStartTap;

  const _WordRandomExamHeroCard({
    required this.licenseCode,
    required this.selectedMode,
    required this.isSuddenDeathSelected,
    required this.lastResult,
    required this.suddenDeathBestStreak,
    required this.isGenerating,
    this.isProUser = true,
    this.remainingFreeExamsToday = 1,
    required this.onModeSelected,
    required this.onSuddenDeathSelected,
    required this.onStartTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final last = lastResult;
    final bool isTraining =
        !isSuddenDeathSelected && selectedMode == ExamSimulationMode.training;
    final bool isOfficial =
        !isSuddenDeathSelected && selectedMode == ExamSimulationMode.officialWord;

    final Color heroAccent = isSuddenDeathSelected
        ? colors.warning
        : isTraining
            ? colors.warning
            : colors.primary;

    return AppCard(
      key: const Key('word_random_exam_card'),
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      backgroundColor: colors.card,
      borderColor: heroAccent.withValues(alpha: 0.35),
      borderWidth: 1.3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.shield_lefthalf_fill,
                        size: 13,
                        color: colors.primaryText,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          T.tf(
                            'Tryb główny, kat. {code}',
                            {'code': licenseCode},
                          ),
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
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
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.successText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!isProUser)
                  Container(
                    key: const Key('exam_free_daily_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.proPurple.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      T.tf('Darmowy egzamin dzisiaj: {left}/1', <String, Object?>{
                        'left': remainingFreeExamsToday.clamp(0, 1),
                      }),
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.proPurple,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            T.t('Symulacja Egzaminu Państwowego WORD (Losowy Arkusz)'),
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            T.tf(
              'Pełny Egzamin Państwowy WORD ({count} pytania / {max} pkt)',
              {
                'count': WordExamGenerator.totalQuestionsCount,
                'max': WordExamGenerator.maxPoints,
              },
            ),
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            T.t('32 pytania • 20 podst. + 12 spec. • próg 68/74 pkt'),
            key: const Key('exam_hub_hero_rules_summary'),
            style: AppTypography.labelMedium.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _RuleBadge(
                label: T.t('20 Tak/Nie (10×3, 6×2, 4×1 pkt)'),
                icon: CupertinoIcons.check_mark_circled,
                color: colors.primaryText,
                surfaceColor: colors.primary.withValues(alpha: 0.10),
              ),
              _RuleBadge(
                label: T.t('12 A/B/C (6×3, 4×2, 2×1 pkt)'),
                icon: CupertinoIcons.list_bullet,
                color: colors.secondaryText,
                surfaceColor: colors.secondary.withValues(alpha: 0.10),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Zintegrowany przełącznik 3 trybów w Strefie 1
          Container(
            key: const Key('exam_mode_selector_card'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isTraining || isSuddenDeathSelected
                    ? heroAccent.withValues(alpha: 0.4)
                    : colors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final double textScale =
                        MediaQuery.textScalerOf(context).scale(1.0);
                    final bool stackVertically =
                        constraints.maxWidth < 480 || textScale >= 1.45;
                    final Widget officialBtn = _ModeToggleOption(
                      key: const Key('exam_mode_official_option'),
                      title: T.t('Tryb Państwowy (Czysty WORD)'),
                      icon: CupertinoIcons.shield_lefthalf_fill,
                      isSelected: isOfficial,
                      accentColor: colors.primary,
                      onTap: () =>
                          onModeSelected(ExamSimulationMode.officialWord),
                    );
                    final Widget trainingBtn = _ModeToggleOption(
                      key: const Key('exam_mode_training_option'),
                      title: T.t('Tryb Treningowy Egzaminu'),
                      icon: CupertinoIcons.checkmark_seal_fill,
                      isSelected: isTraining,
                      accentColor: colors.warning,
                      onTap: () => onModeSelected(ExamSimulationMode.training),
                    );
                    final Widget suddenDeathBtn = _ModeToggleOption(
                      key: const Key('exam_mode_sudden_death_option'),
                      title: T.t('Nagła Śmierć'),
                      icon: CupertinoIcons.flame_fill,
                      isSelected: isSuddenDeathSelected,
                      accentColor: colors.warning,
                      onTap: onSuddenDeathSelected,
                    );

                    if (stackVertically) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          officialBtn,
                          const SizedBox(height: 8),
                          trainingBtn,
                          const SizedBox(height: 8),
                          suddenDeathBtn,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: officialBtn),
                        const SizedBox(width: 8),
                        Expanded(child: trainingBtn),
                        const SizedBox(width: 8),
                        Expanded(child: suddenDeathBtn),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  isSuddenDeathSelected
                      ? T.t(
                          'Tryb „Nagła Śmierć”: egzamin trwa do pierwszego błędu — pobij swój rekord serii!',
                        )
                      : isTraining
                          ? T.t(
                              'Po zatwierdzeniu odpowiedzi od razu zobaczysz zdobyte punkty i wyjaśnienie.',
                            )
                          : T.t(
                              'Jak w WORD: zmiana odpowiedzi możliwa przed przejściem dalej; wynik na końcu.',
                            ),
                  key: const Key('exam_mode_description'),
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textCaption,
                  ),
                ),
              ],
            ),
          ),

          if (isSuddenDeathSelected && suddenDeathBestStreak > 0) ...[
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.flame_fill,
                    size: 14,
                    color: colors.warningText,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    T.tf('Rekord serii: {streak} pyt.', {
                      'streak': suddenDeathBestStreak,
                    }),
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.warningText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ] else if (!isSuddenDeathSelected && last != null) ...[
            const SizedBox(height: 9),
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
                    color: last.passed ? colors.successText : colors.error,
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
                      style: AppTypography.labelMedium.copyWith(
                        color: last.passed ? colors.successText : colors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('word_random_exam_start_button'),
              onPressed: isGenerating ? null : onStartTap,
              style: FilledButton.styleFrom(
                backgroundColor: heroAccent,
                foregroundColor: Colors.white,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: isGenerating
                  ? const ExcludeSemantics(
                      child: SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : Icon(
                      isSuddenDeathSelected
                          ? CupertinoIcons.flame_fill
                          : CupertinoIcons.play_arrow_solid,
                      size: 18,
                    ),
              label: Text(
                isGenerating
                    ? (isSuddenDeathSelected
                        ? T.t('Ładowanie serii...')
                        : T.t('Losowanie arkusza WORD...'))
                    : (isSuddenDeathSelected
                        ? T.t('Rozpocznij Egzamin „Nagła Śmierć"')
                        : T.t('Rozpocznij pełny egzamin WORD')),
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
            ? colors.card
            : colors.card.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          hoverColor: accentColor.withValues(alpha: 0.08),
          focusColor: accentColor.withValues(alpha: 0.14),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? accentColor : colors.border,
                width: isSelected ? 1.5 : 1.0,
              ),
              boxShadow: isSelected &&
                      Theme.of(context).brightness == Brightness.light
                  ? [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.10),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: isSelected
                      ? _accessibleTextAccent(colors, accentColor)
                      : colors.textCaption,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMedium.copyWith(
                      color: isSelected
                          ? _accessibleTextAccent(colors, accentColor)
                          : colors.textPrimary,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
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

class _SpecialModesRow extends StatelessWidget {
  final String licenseCode;
  final _ExamScoreRecord? hardcoreLastResult;
  final int hardcoreBestScore;
  final bool hasWordStressBadge;
  final bool isGeneratingHardcore;
  final VoidCallback onOpenCustomBuilder;
  final VoidCallback onStartHardcoreStress;
  final VoidCallback onOpenOskInternalExam;

  const _SpecialModesRow({
    super.key,
    required this.licenseCode,
    required this.hardcoreLastResult,
    required this.hardcoreBestScore,
    required this.hasWordStressBadge,
    required this.isGeneratingHardcore,
    required this.onOpenCustomBuilder,
    required this.onStartHardcoreStress,
    required this.onOpenOskInternalExam,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool hasPassedHardcore =
        hasWordStressBadge || WordExamGenerator.isPassingScore(hardcoreBestScore);

    final Widget customTile = _SpecialModeTileCard(
      cardKey: const Key('exam_hub_custom_builder_button'),
      badgeText: T.t('WŁASNY ZESTAW'),
      title: T.t('Kreator Własny'),
      description: T.t(
        'Tylko pytania za 3 pkt, skrzyżowania, znaki lub własne działy',
      ),
      ctaText: T.t('Otwórz kreator'),
      icon: Icons.tune_rounded,
      accentColor: colors.primary,
      onTap: onOpenCustomBuilder,
    );

    final Widget hardcoreTile = AppCard(
      key: const Key('exam_hub_hardcore_stress_card'),
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      backgroundColor: colors.card,
      borderColor: AppColors.error.withValues(alpha: 0.42),
      borderWidth: 1.3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Hardcore WORD, kat. $licenseCode',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: hasPassedHardcore
                          ? colors.successSurface
                          : colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: hasPassedHardcore
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 13,
                                color: colors.successText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                T.t('Odporny na stres WORD'),
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.successText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            T.t('Próg 68/74 pkt'),
                            style: AppTypography.labelMedium.copyWith(
                              color: colors.textCaption,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      size: 18,
                      color: colors.warning,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      T.t(
                        'Tryb stresu egzaminacyjnego WORD (Najtrudniejszy zestaw 32 pytań)',
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                T.t(
                  'Priorytetyzuje Twoje błędy, odpowiedzi z ostatniej sekundy i Top 100 Pułapek + tykanie w ostatnich 5 s.',
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textCaption,
                  height: 1.3,
                ),
              ),
              if (hardcoreLastResult != null || hardcoreBestScore > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Najlepszy wynik: $hardcoreBestScore/74 pkt${hardcoreLastResult != null ? ' • Ostatnio: ${hardcoreLastResult!.score}/${hardcoreLastResult!.maxPoints} pkt' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const Key('exam_hub_hardcore_stress_start_button'),
            onPressed: isGeneratingHardcore ? null : onStartHardcoreStress,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: isGeneratingHardcore
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.local_fire_department_rounded, size: 17),
            label: Text(
              isGeneratingHardcore
                  ? T.t('Losowanie zestawu...')
                  : T.t('Rozpocznij Tryb Stresu WORD'),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    final Widget oskTile = _SpecialModeTileCard(
      cardKey: const Key('exam_hub_osk_internal_card'),
      buttonKey: const Key('exam_hub_osk_internal_button'),
      badgeText: T.t('SZKOŁA JAZDY OSK'),
      title: T.t('Egzamin Wewnętrzny OSK'),
      description: T.t(
        'Oficjalny egzamin 32 pyt. (68/74 pkt), protokół A4 i Przepustka do Auta',
      ),
      ctaText: T.t('Przejdź do egzaminu OSK'),
      icon: CupertinoIcons.rosette,
      accentColor: colors.success,
      onTap: onOpenOskInternalExam,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final bool stackVertically =
            constraints.maxWidth < 580 || textScale >= 1.45;
        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              customTile,
              const SizedBox(height: 10),
              hardcoreTile,
              const SizedBox(height: 10),
              oskTile,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: customTile),
              const SizedBox(width: 10),
              Expanded(child: hardcoreTile),
              const SizedBox(width: 10),
              Expanded(child: oskTile),
            ],
          ),
        );
      },
    );
  }
}

class _SpecialModeTileCard extends StatelessWidget {
  final Key cardKey;
  final Key? buttonKey;
  final String badgeText;
  final String title;
  final String description;
  final String ctaText;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _SpecialModeTileCard({
    required this.cardKey,
    this.buttonKey,
    required this.badgeText,
    required this.title,
    required this.description,
    required this.ctaText,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color textAccent = _accessibleTextAccent(colors, accentColor);

    return AppCard(
      key: cardKey,
      onTap: onTap,
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      borderColor: accentColor.withValues(alpha: 0.30),
      semanticButton: true,
      semanticLabel: '$badgeText, $title — $ctaText',
      semanticHint: description,
      excludeChildSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 16, color: textAccent),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      badgeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        color: textAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textCaption,
                  height: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: Container(
              key: buttonKey,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                ctaText,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMedium.copyWith(
                  color: textAccent,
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

class _SecondaryFormatsAndHistoryRow extends StatelessWidget {
  final _ExamScoreRecord? lastSprintResult;
  final int suddenDeathBestStreak;
  final int historyTotalAttempts;
  final int historyPassedAttempts;
  final bool isStartingSprint;
  final bool isStartingSuddenDeath;
  final VoidCallback onStartSprint;
  final VoidCallback onStartSuddenDeath;
  final VoidCallback onOpenHistory;

  const _SecondaryFormatsAndHistoryRow({
    super.key,
    required this.lastSprintResult,
    required this.suddenDeathBestStreak,
    required this.historyTotalAttempts,
    required this.historyPassedAttempts,
    required this.isStartingSprint,
    required this.isStartingSuddenDeath,
    required this.onStartSprint,
    required this.onStartSuddenDeath,
    required this.onOpenHistory,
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

    final String historySubtitle = historyTotalAttempts > 0
        ? T.tf('{total} podejść • {passed} zdanych', {
            'total': historyTotalAttempts,
            'passed': historyPassedAttempts,
          })
        : T.t('Analiza wyników i postępów WORD');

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

    final Widget historyCard = _FormatActionCard(
      cardKey: const Key('exam_hub_history_card'),
      buttonKey: const Key('exam_hub_history_open_button'),
      badgeText: T.t('ARCHIWUM WYNIKÓW'),
      title: T.t('Historia Egzaminów'),
      subtitle: historySubtitle,
      ctaText: T.t('Zobacz historię'),
      icon: CupertinoIcons.chart_bar_alt_fill,
      accentColor: colors.primary,
      isLoading: false,
      onTap: onOpenHistory,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
        if (constraints.maxWidth < 580 || textScale >= 1.45) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              sprintCard,
              const SizedBox(height: 10),
              suddenDeathCard,
              const SizedBox(height: 10),
              historyCard,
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
              const SizedBox(width: 10),
              Expanded(child: historyCard),
            ],
          ),
        );
      },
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
    final Color textAccent = _accessibleTextAccent(colors, accentColor);

    return AppCard(
      key: cardKey,
      borderRadius: 18,
      onTap: isLoading ? null : onTap,
      padding: const EdgeInsets.all(12),
      borderColor: accentColor.withValues(alpha: 0.30),
      semanticButton: true,
      semanticEnabled: !isLoading,
      semanticLabel: '$title, $subtitle — $ctaText',
      excludeChildSemantics: true,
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
                    child: Icon(icon, size: 13, color: textAccent),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      badgeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        color: textAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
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
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textCaption,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: Container(
              key: buttonKey,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                ctaText,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMedium.copyWith(
                  color: textAccent,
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
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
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
  final bool isExpanded;
  final VoidCallback onToggleExpanded;

  const _TrainingSetsHeader({
    required this.totalSets,
    required this.completedCount,
    required this.passedCount,
    required this.isExpanded,
    required this.onToggleExpanded,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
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
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            toggled: isExpanded,
            label: isExpanded
                ? T.t('Zwiń gotowe arkusze')
                : T.t('Rozwiń gotowe arkusze'),
            child: OutlinedButton.icon(
              key: const Key('exam_training_sets_collapse_toggle'),
              onPressed: onToggleExpanded,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.primary,
                side: BorderSide(color: colors.border),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 18,
              ),
              label: Text(
                isExpanded ? T.t('Zwiń') : T.t('Rozwiń'),
                style: AppTypography.labelMedium.copyWith(
                  color: colors.primary,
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

class _TrainingSetsFilterBar extends StatelessWidget {
  final ExamSheetStatusFilter selectedFilter;
  final int totalCount;
  final int unfinishedCount;
  final int passedCount;
  final int failedCount;
  final ValueChanged<ExamSheetStatusFilter> onSelected;

  const _TrainingSetsFilterBar({
    required this.selectedFilter,
    required this.totalCount,
    required this.unfinishedCount,
    required this.passedCount,
    required this.failedCount,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    final List<({
      ExamSheetStatusFilter filter,
      Key key,
      String label,
      int count,
      Color? activeColor,
    })> options = [
      (
        filter: ExamSheetStatusFilter.all,
        key: const Key('exam_sets_filter_all'),
        label: T.t('Wszystkie'),
        count: totalCount,
        activeColor: colors.primary,
      ),
      (
        filter: ExamSheetStatusFilter.unfinished,
        key: const Key('exam_sets_filter_unfinished'),
        label: T.t('Nieukończone'),
        count: unfinishedCount,
        activeColor: colors.primary,
      ),
      (
        filter: ExamSheetStatusFilter.passed,
        key: const Key('exam_sets_filter_passed'),
        label: T.t('Zdane'),
        count: passedCount,
        activeColor: colors.success,
      ),
      (
        filter: ExamSheetStatusFilter.failed,
        key: const Key('exam_sets_filter_failed'),
        label: T.t('Do poprawy'),
        count: failedCount,
        activeColor: colors.error,
      ),
    ];

    return Wrap(
      key: const Key('exam_training_sets_filter_bar'),
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final opt in options)
          Builder(
            builder: (context) {
              final bool selected = opt.filter == selectedFilter;
              final Color accent = opt.activeColor ?? colors.primary;
              return ChoiceChip(
                key: opt.key,
                selected: selected,
                showCheckmark: false,
                label: Text('${opt.label} (${opt.count})'),
                labelStyle: AppTypography.labelMedium.copyWith(
                  color: selected ? accent : colors.textPrimary,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
                backgroundColor: colors.card,
                selectedColor: accent.withValues(alpha: 0.12),
                side: BorderSide(
                  color: selected ? accent : colors.border,
                  width: selected ? 1.4 : 1.0,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onSelected: (_) => onSelected(opt.filter),
              );
            },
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
    final Color textAccentColor = !hasResult
        ? colors.primaryText
        : passed
            ? colors.successText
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
      borderRadius: 18,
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
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textCaption,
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
                      style: AppTypography.labelMedium.copyWith(
                        color: textAccentColor,
                        fontWeight: FontWeight.w700,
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
                        color: hasResult ? textAccentColor : colors.textCaption,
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
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textCaption,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Color _accessibleTextAccent(AppColorExtension colors, Color accent) {
  if (accent == colors.primary) return colors.primaryText;
  if (accent == colors.success) return colors.successText;
  if (accent == colors.warning) return colors.warningText;
  if (accent == colors.secondary) return colors.secondaryText;
  return accent;
}
