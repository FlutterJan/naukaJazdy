import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/features/signs/widgets/twin_signs_duel_view.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tryb pracy ekranu quizu ze znaków drogowych.
enum RoadSignQuizMode {
  standard,
  twinSigns,
}

/// Wynik pojedynczego pytania w quizie ze znaków drogowych.
@immutable
class _SignQuizAnswerRecord {
  final RoadSignQuizQuestion question;
  final int? selectedOptionIndex;
  final bool timedOut;
  final int spentSeconds;

  const _SignQuizAnswerRecord({
    required this.question,
    required this.selectedOptionIndex,
    required this.timedOut,
    required this.spentSeconds,
  });

  bool get isCorrect =>
      !timedOut && selectedOptionIndex == question.correctIndex;
}

/// Szybki test rozpoznawania polskich znaków drogowych na czas
/// oraz moduł „Bliźniacze Znaki WORD (25 Par)”.
class RoadSignQuizScreen extends StatefulWidget {
  final String? initialCategoryFilter;
  final int questionCount;
  final int secondsPerQuestion;
  final RoadSignQuizMode initialMode;
  final TwinSignsSubMode initialTwinSubMode;
  final int twinDuelQuestionCount;
  final int twinDuelSecondsPerQuestion;
  @visibleForTesting
  final List<RoadSignQuizQuestion>? initialQuestions;
  @visibleForTesting
  final int? randomSeed;

  const RoadSignQuizScreen({
    super.key,
    this.initialCategoryFilter,
    this.questionCount = 10,
    this.secondsPerQuestion = 10,
    this.initialMode = RoadSignQuizMode.standard,
    this.initialTwinSubMode = TwinSignsSubMode.compare,
    this.twinDuelQuestionCount = 12,
    this.twinDuelSecondsPerQuestion = 8,
    this.initialQuestions,
    this.randomSeed,
  });

  @override
  State<RoadSignQuizScreen> createState() => _RoadSignQuizScreenState();
}

class _RoadSignQuizScreenState extends State<RoadSignQuizScreen> {
  static const String _bestScoreKey = 'road_sign_quiz_best_score_v1';
  static const String _bestStreakKey = 'road_sign_quiz_best_streak_v1';

  bool _isLoading = true;
  String? _loadError;
  String? _activeCategoryFilter;
  late RoadSignQuizMode _quizMode;
  int _languageIndex = 0;

  List<RoadSignQuizQuestion> _questions = const <RoadSignQuizQuestion>[];
  final List<_SignQuizAnswerRecord> _records = <_SignQuizAnswerRecord>[];

  int _currentIndex = 0;
  int? _selectedOptionIndex;
  bool _timedOut = false;
  late int _remainingSeconds;

  int _correctCount = 0;
  int _currentStreak = 0;
  int _maxStreak = 0;

  int _bestScore = 0;
  int _bestStreak = 0;
  bool _isNewBestScore = false;
  bool _isFinished = false;

  Timer? _countdownTimer;
  final Stopwatch _totalStopwatch = Stopwatch();
  int _totalElapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _quizMode = widget.initialMode;
    _activeCategoryFilter = widget.initialCategoryFilter;
    _remainingSeconds = math.max(1, widget.secondsPerQuestion);
    _loadStatsAndInit();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLanguageFromContext();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _totalStopwatch.stop();
    super.dispose();
  }

  void _syncLanguageFromContext() {
    AppLanguage lang = AppLanguage.fromIndex(T.aktualnyJezyk);
    try {
      final settings =
          ProviderScope.containerOf(context, listen: false).read(appSettingsProvider);
      lang = settings.language;
      T.syncFromLanguage(lang);
    } catch (_) {}
    _languageIndex = lang.legacyIndex;
  }

  Future<void> _loadStatsAndInit() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        _bestScore = prefs.getInt(_bestScoreKey) ?? 0;
        _bestStreak = prefs.getInt(_bestStreakKey) ?? 0;
      }
    } catch (_) {
      // Testy jednostkowe bez zamockowanych preferencji działają bezpiecznie.
    }

    if (widget.initialQuestions != null) {
      if (!mounted) return;
      _startWithQuestions(widget.initialQuestions!);
      return;
    }

    if (RoadSignRepository.instance.isInitialized) {
      _buildAndStartQuiz();
      return;
    }

    try {
      await RoadSignRepository.instance.ensureInitialized();
      if (!mounted) return;
      _buildAndStartQuiz();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error.toString();
      });
    }
  }

  void _buildAndStartQuiz({String? categoryFilter}) {
    final String? nextFilter = categoryFilter == null
        ? _activeCategoryFilter
        : (categoryFilter.isEmpty ? null : categoryFilter);

    final generated = generateRoadSignQuiz(
      RoadSignRepository.instance.allSigns,
      count: widget.questionCount,
      categoryFilter: nextFilter,
      random: widget.randomSeed != null ? math.Random(widget.randomSeed) : null,
    );

    if (generated.isEmpty) {
      setState(() {
        _isLoading = false;
        _loadError = 'Brak wystarczającej liczby znaków do uruchomienia quizu.';
      });
      return;
    }

    _activeCategoryFilter = nextFilter;
    _startWithQuestions(generated);
  }

  void _startWithQuestions(List<RoadSignQuizQuestion> questions) {
    _countdownTimer?.cancel();
    _totalStopwatch
      ..reset()
      ..start();

    setState(() {
      _isLoading = false;
      _loadError = null;
      _questions = questions;
      _records.clear();
      _currentIndex = 0;
      _selectedOptionIndex = null;
      _timedOut = false;
      _remainingSeconds = math.max(1, widget.secondsPerQuestion);
      _correctCount = 0;
      _currentStreak = 0;
      _maxStreak = 0;
      _isNewBestScore = false;
      _isFinished = false;
      _totalElapsedSeconds = 0;
    });

    _startQuestionTimer();
  }

  void _startQuestionTimer() {
    _countdownTimer?.cancel();
    _remainingSeconds = math.max(1, widget.secondsPerQuestion);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isFinished || _hasAnsweredCurrent) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _handleTimeout();
      } else {
        setState(() {
          _remainingSeconds -= 1;
        });
      }
    });
  }

  bool get _hasAnsweredCurrent => _selectedOptionIndex != null || _timedOut;

  void _handleSelectOption(int optionIndex) {
    if (_hasAnsweredCurrent || _isFinished) return;
    _countdownTimer?.cancel();

    final current = _questions[_currentIndex];
    final bool isCorrect = optionIndex == current.correctIndex;
    final int spent =
        math.max(1, widget.secondsPerQuestion - _remainingSeconds);

    if (isCorrect) {
      HapticService.mediumImpact();
      _correctCount += 1;
      _currentStreak += 1;
      if (_currentStreak > _maxStreak) {
        _maxStreak = _currentStreak;
      }
    } else {
      HapticService.heavyImpact();
      _currentStreak = 0;
    }

    _records.add(
      _SignQuizAnswerRecord(
        question: current,
        selectedOptionIndex: optionIndex,
        timedOut: false,
        spentSeconds: spent,
      ),
    );

    setState(() {
      _selectedOptionIndex = optionIndex;
    });
  }

  void _handleTimeout() {
    if (_hasAnsweredCurrent || _isFinished) return;
    HapticService.heavyImpact();

    final current = _questions[_currentIndex];
    _currentStreak = 0;
    _records.add(
      _SignQuizAnswerRecord(
        question: current,
        selectedOptionIndex: null,
        timedOut: true,
        spentSeconds: widget.secondsPerQuestion,
      ),
    );

    setState(() {
      _remainingSeconds = 0;
      _timedOut = true;
    });
  }

  Future<void> _goToNext() async {
    HapticService.lightImpact();
    if (_currentIndex + 1 < _questions.length) {
      setState(() {
        _currentIndex += 1;
        _selectedOptionIndex = null;
        _timedOut = false;
      });
      _startQuestionTimer();
      return;
    }

    _countdownTimer?.cancel();
    _totalStopwatch.stop();
    final int elapsed = math.max(1, _totalStopwatch.elapsed.inSeconds);
    final bool isNewBest = _correctCount > _bestScore && _correctCount > 0;

    if (_correctCount > _bestScore) {
      _bestScore = _correctCount;
    }
    if (_maxStreak > _bestStreak) {
      _bestStreak = _maxStreak;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_bestScoreKey, _bestScore);
      await prefs.setInt(_bestStreakKey, _bestStreak);
      if (mounted) {
        ProviderScope.containerOf(context, listen: false)
            .read(gamificationRevisionProvider.notifier)
            .bump();
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isFinished = true;
      _totalElapsedSeconds = elapsed;
      _isNewBestScore = isNewBest;
    });
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/knowledge');
    }
  }

  void _openSignDetail(RoadSignModel sign) {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/knowledge/sign/${Uri.encodeComponent(sign.code)}',
        extra: sign,
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoadSignDetailScreen(initialSign: sign),
        ),
      );
    }
  }

  void _switchQuizMode(RoadSignQuizMode nextMode) {
    if (_quizMode == nextMode) return;
    HapticService.lightImpact();
    if (nextMode == RoadSignQuizMode.twinSigns) {
      _countdownTimer?.cancel();
      _totalStopwatch.stop();
      setState(() => _quizMode = nextMode);
    } else {
      setState(() => _quizMode = nextMode);
      if (_questions.isNotEmpty && !_isFinished && !_hasAnsweredCurrent) {
        _startQuestionTimer();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: AppBackButton(onPressed: _handleBack),
        title: Text(
          _quizMode == RoadSignQuizMode.twinSigns
              ? T.t('Bliźniacze Znaki WORD')
              : T.t('Quiz ze znaków drogowych'),
          style: AppTypography.titleMedium.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_bestScore > 0 && _quizMode == RoadSignQuizMode.standard)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: colors.proGold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: colors.proGold.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.emoji_events_rounded,
                        size: 15,
                        color: colors.proGold,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        T.tf('Rekord: {best}', {'best': _bestScore}),
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  uiWidth * 0.042,
                  4,
                  uiWidth * 0.042,
                  4,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        key: const Key('sign_quiz_mode_standard_chip'),
                        label: Text(T.t('Szybki Quiz')),
                        selected: _quizMode == RoadSignQuizMode.standard,
                        onSelected: (_) =>
                            _switchQuizMode(RoadSignQuizMode.standard),
                      ),
                      ChoiceChip(
                        key: const Key('sign_quiz_mode_twin_chip'),
                        label: Text(T.t('Bliźniacze Znaki (25 Par)')),
                        selected: _quizMode == RoadSignQuizMode.twinSigns,
                        onSelected: (_) =>
                            _switchQuizMode(RoadSignQuizMode.twinSigns),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _quizMode == RoadSignQuizMode.twinSigns
                    ? TwinSignsDuelView(
                        uiWidth: uiWidth,
                        duelQuestionCount: widget.twinDuelQuestionCount,
                        duelSecondsPerQuestion: widget.twinDuelSecondsPerQuestion,
                        initialSubMode: widget.initialTwinSubMode,
                        randomSeed: widget.randomSeed,
                        shuffleDuelScenarios: widget.randomSeed == null,
                      )
                    : (_isLoading
                        ? Center(
                            child: CircularProgressIndicator(
                              color: colors.primary,
                            ),
                          )
                        : _loadError != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    _loadError!,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodyLarge.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              )
                            : _isFinished
                                ? _buildResultsView(colors, uiWidth)
                                : _buildQuestionView(colors, uiWidth)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionView(AppColorExtension colors, double uiWidth) {
    final question = _questions[_currentIndex];
    final target = question.targetSign;
    final bool answered = _hasAnsweredCurrent;
    final double ratio = widget.secondsPerQuestion > 0
        ? (_remainingSeconds / widget.secondsPerQuestion).clamp(0.0, 1.0)
        : 0.0;

    final Color timerColor;
    if (_timedOut || _remainingSeconds <= 2) {
      timerColor = colors.error;
    } else if (_remainingSeconds <= 5) {
      timerColor = colors.warning;
    } else {
      timerColor = colors.success;
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            uiWidth * 0.042,
            8,
            uiWidth * 0.042,
            6,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _QuizStatusChip(
                    label: T.tf('Pytanie {current} / {total}', {
                      'current': _currentIndex + 1,
                      'total': _questions.length,
                    }),
                    fg: colors.textPrimary,
                    bg: colors.surfaceElevated,
                    borderColor: colors.border,
                  ),
                  const SizedBox(width: 8),
                  _QuizStatusChip(
                    label: T.tf('Wynik: {count}', {'count': _correctCount}),
                    fg: colors.success,
                    bg: colors.successSurface,
                  ),
                  if (_currentStreak >= 2) ...[
                    const SizedBox(width: 8),
                    _QuizStatusChip(
                      label: T.tf('Seria {streak}', {'streak': _currentStreak}),
                      fg: colors.proGold,
                      bg: colors.warningSurface,
                    ),
                  ],
                  const Spacer(),
                  _QuizStatusChip(
                    key: const Key('sign_quiz_timer_chip'),
                    icon: Icons.timer_outlined,
                    label: _timedOut ? '0 s' : '$_remainingSeconds s',
                    fg: timerColor,
                    bg: timerColor.withValues(alpha: 0.14),
                    borderColor: timerColor.withValues(alpha: 0.35),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  backgroundColor: colors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              uiWidth * 0.042,
              8,
              uiWidth * 0.042,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: colors.border.withValues(alpha: 0.7),
                          ),
                        ),
                        child: RoadSignBadge(
                          code: target.code,
                          category: target.category,
                          svgOrIconType: target.svgOrIconType,
                          imageUrl: target.imageUrl,
                          officialAssetPath: target.officialAssetPath,
                          size: 124,
                          // Ukrywamy kod znaku do czasu udzielenia odpowiedzi!
                          showCodeLabel: answered,
                          interactiveZoomOnTap: answered,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        T.t('Co oznacza ten znak drogowy?'),
                        textAlign: TextAlign.center,
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        T.t(getCategoryMeta(target.category).titlePl),
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (int i = 0; i < question.options.length; i++) ...[
                  _QuizOptionCard(
                    key: Key('sign_quiz_option_$i'),
                    letter: String.fromCharCode(65 + i),
                    option: question.options[i],
                    languageIndex: _languageIndex,
                    isAnswered: answered,
                    isCorrectOption: i == question.correctIndex,
                    isSelectedOption: i == _selectedOptionIndex,
                    onTap: answered ? null : () => _handleSelectOption(i),
                  ),
                  const SizedBox(height: 10),
                ],
                if (answered) ...[
                  const SizedBox(height: 4),
                  _QuizFeedbackBanner(
                    target: target,
                    isCorrect: _selectedOptionIndex == question.correctIndex &&
                        !_timedOut,
                    timedOut: _timedOut,
                    onInspectDetail: () => _openSignDetail(target),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      key: const Key('sign_quiz_next_button'),
                      onPressed: _goToNext,
                      icon: Icon(
                        _currentIndex + 1 < _questions.length
                            ? Icons.arrow_forward_rounded
                            : Icons.flag_rounded,
                      ),
                      label: Text(
                        _currentIndex + 1 < _questions.length
                            ? T.t('Następny znak →')
                            : T.t('Zobacz wynik'),
                        style: AppTypography.titleSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsView(AppColorExtension colors, double uiWidth) {
    final int total = _questions.length;
    final double accuracy = total > 0 ? (_correctCount / total) : 0.0;
    final int accuracyPct = (accuracy * 100).round();
    final String avgSec = total > 0
        ? (_totalElapsedSeconds / total).toStringAsFixed(1)
        : '0.0';
    final bool isHigh = accuracy >= 0.8;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        uiWidth * 0.042,
        12,
        uiWidth * 0.042,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            borderColor: isHigh
                ? colors.success.withValues(alpha: 0.4)
                : colors.primary.withValues(alpha: 0.35),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: isHigh
                        ? colors.successSurface
                        : colors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isHigh ? Icons.emoji_events_rounded : Icons.speed_rounded,
                    size: 34,
                    color: isHigh ? colors.success : colors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  isHigh
                      ? T.t('Świetny refleks i znajomość znaków!')
                      : T.t('Dobra rozgrzewka — sprawdź pułapki!'),
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (_isNewBestScore) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.warningSurface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      T.t('Nowy rekord osobisty!'),
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _QuizStatTile(
                        label: T.t('Wynik'),
                        value: '$_correctCount / $total',
                        accent: isHigh ? colors.success : colors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuizStatTile(
                        label: T.t('Skuteczność'),
                        value: '$accuracyPct%',
                        accent: isHigh ? colors.success : colors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _QuizStatTile(
                        label: T.t('Czas łączny'),
                        value: T.tf('{sec} s ({avg} s/zn.)', {
                          'sec': _totalElapsedSeconds,
                          'avg': avgSec,
                        }),
                        accent: colors.secondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuizStatTile(
                        label: T.t('Najdłuższa seria'),
                        value: '$_maxStreak',
                        accent: colors.proGold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            T.t('Zagraj w kategorii:'),
            style: AppTypography.labelLarge.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(T.t('Wszystkie znaki')),
                selected: _activeCategoryFilter == null,
                onSelected: (_) {
                  if (RoadSignRepository.instance.isInitialized) {
                    _buildAndStartQuiz(categoryFilter: '');
                  }
                },
              ),
              for (final meta in roadSignCategoriesMeta.take(6))
                ChoiceChip(
                  label: Text(T.t(meta.titlePl)),
                  selected: _activeCategoryFilter == meta.id,
                  onSelected: (_) {
                    if (RoadSignRepository.instance.isInitialized) {
                      _buildAndStartQuiz(categoryFilter: meta.id);
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              key: const Key('sign_quiz_restart_button'),
              onPressed: () {
                HapticService.mediumImpact();
                if (widget.initialQuestions != null) {
                  _startWithQuestions(widget.initialQuestions!);
                } else {
                  _buildAndStartQuiz();
                }
              },
              icon: const Icon(Icons.refresh_rounded),
              label: Text(T.t('Zagraj ponownie')),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            T.t('Podsumowanie znaków (kliknij, aby przeanalizować):'),
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final rec in _records) ...[
            _QuizReviewSignTile(
              record: rec,
              languageIndex: _languageIndex,
              onTap: () => _openSignDetail(rec.question.targetSign),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _QuizStatusChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color fg;
  final Color bg;
  final Color? borderColor;

  const _QuizStatusChip({
    super.key,
    this.icon,
    required this.label,
    required this.fg,
    required this.bg,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizOptionCard extends StatelessWidget {
  final String letter;
  final RoadSignModel option;
  final int languageIndex;
  final bool isAnswered;
  final bool isCorrectOption;
  final bool isSelectedOption;
  final VoidCallback? onTap;

  const _QuizOptionCard({
    super.key,
    required this.letter,
    required this.option,
    required this.languageIndex,
    required this.isAnswered,
    required this.isCorrectOption,
    required this.isSelectedOption,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    Color bg = colors.card;
    Color borderColor = colors.border;
    Color badgeBg = colors.surfaceElevated;
    Color badgeFg = colors.textPrimary;
    Widget? trailingIcon;

    if (isAnswered) {
      if (isCorrectOption) {
        bg = colors.successSurface;
        borderColor = colors.success;
        badgeBg = colors.success;
        badgeFg = Colors.white;
        trailingIcon = Icon(Icons.check_circle_rounded, color: colors.success);
      } else if (isSelectedOption) {
        bg = colors.errorSurface;
        borderColor = colors.error;
        badgeBg = colors.error;
        badgeFg = Colors.white;
        trailingIcon = Icon(Icons.cancel_rounded, color: colors.error);
      }
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: isAnswered && (isCorrectOption || isSelectedOption) ? 1.8 : 1.0),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  letter,
                  style: AppTypography.labelLarge.copyWith(
                    color: badgeFg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option.getLocalizedName(languageIndex),
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                trailingIcon,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QuizFeedbackBanner extends StatelessWidget {
  final RoadSignModel target;
  final bool isCorrect;
  final bool timedOut;
  final VoidCallback onInspectDetail;

  const _QuizFeedbackBanner({
    required this.target,
    required this.isCorrect,
    required this.timedOut,
    required this.onInspectDetail,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color accent = isCorrect ? colors.success : colors.error;
    final Color surface = isCorrect ? colors.successSurface : colors.errorSurface;
    final String heading = isCorrect
        ? T.tf('Dobrze! Znak {code}', {'code': target.code})
        : (timedOut
            ? T.tf('Czas minął — to znak {code}', {'code': target.code})
            : T.tf('Błędna odpowiedź — to znak {code}', {'code': target.code}));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCorrect ? Icons.verified_rounded : Icons.info_outline_rounded,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  heading,
                  style: AppTypography.titleSmall.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (target.legalRule.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              target.legalRule,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onInspectDetail,
              icon: const Icon(Icons.menu_book_rounded, size: 17),
              label: Text(T.t('Szczegóły i powiązane pytania')),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizStatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _QuizStatTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleSmall.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizReviewSignTile extends StatelessWidget {
  final _SignQuizAnswerRecord record;
  final int languageIndex;
  final VoidCallback onTap;

  const _QuizReviewSignTile({
    required this.record,
    required this.languageIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sign = record.question.targetSign;
    final bool ok = record.isCorrect;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.border),
            ),
            child: RoadSignBadge(
              code: sign.code,
              category: sign.category,
              svgOrIconType: sign.svgOrIconType,
              imageUrl: sign.imageUrl,
              officialAssetPath: sign.officialAssetPath,
              size: 46,
              showCodeLabel: false,
              interactiveZoomOnTap: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      sign.code,
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${record.spentSeconds} s',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  sign.getLocalizedName(languageIndex),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            ok
                ? Icons.check_circle_rounded
                : (record.timedOut
                    ? Icons.timer_off_rounded
                    : Icons.cancel_rounded),
            color: ok ? colors.success : colors.error,
          ),
        ],
      ),
    );
  }
}
