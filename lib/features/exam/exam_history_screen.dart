import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/exam/widgets/word_exam_offline_guard.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';

/// Ekran historii podejść do egzaminów WORD z wykresem trendu (`fl_chart`),
/// linią progu zdawalności 68 pkt, metrykami skuteczności oraz listą podejść.
class ExamHistoryScreen extends ConsumerStatefulWidget {
  final String? initialLicenseCode;
  final bool showAllCategoriesInitially;

  const ExamHistoryScreen({
    super.key,
    this.initialLicenseCode,
    this.showAllCategoriesInitially = false,
  });

  @override
  ConsumerState<ExamHistoryScreen> createState() => _ExamHistoryScreenState();
}

class _ExamHistoryScreenState extends ConsumerState<ExamHistoryScreen> {
  String? _selectedCategoryCode;
  int _chartWindowSize = ExamHistoryRepository.maxChartWindow;
  bool _isLoading = true;
  bool _isStartingRandomExam = false;

  @override
  void initState() {
    super.initState();
    final activeCode = ref.read(appSettingsProvider).licenseCategory.code;
    _selectedCategoryCode = widget.showAllCategoriesInitially
        ? null
        : (widget.initialLicenseCode ?? activeCode);

    final providedPrefs = ref.read(sharedPreferencesProvider);
    if (providedPrefs != null) {
      ExamHistoryRepository.instance.syncFromPrefs(providedPrefs);
      _isLoading = false;
    } else {
      _loadHistory();
    }
  }

  Future<void> _loadHistory() async {
    final prefs =
        ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
    await ExamHistoryRepository.instance.ensureInitialized(prefs: prefs);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _confirmClearHistory() async {
    final colors = context.appColors;
    final String scopeLabel = _selectedCategoryCode == null
        ? T.t('wszystkich kategorii')
        : T.tf('kategorii {code}', {'code': _selectedCategoryCode!});

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(T.t('Wyczyścić historię egzaminów?')),
        content: Text(
          T.tf(
            'Usuniesz zapisane podejścia oraz wykres postępów dla {scope}.',
            {'scope': scopeLabel},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(T.t('Anuluj')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(T.t('Wyczyść')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final prefs =
        ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
    await ExamHistoryRepository.instance.clearHistory(
      licenseCategory: _selectedCategoryCode,
      prefs: prefs,
    );
    if (!mounted) return;
    ref.read(examHistoryRevisionProvider.notifier).bump();
    ref.read(progressRevisionProvider.notifier).bump();
    setState(() {});
  }

  Future<void> _startRandomWordExam() async {
    if (_isStartingRandomExam) return;
    HapticService.mediumImpact();

    final LicenseCategory targetCategory = _selectedCategoryCode != null
        ? LicenseCategory.fromCode(_selectedCategoryCode!)
        : ref.read(appSettingsProvider).licenseCategory;
    final ExamSimulationMode mode = ref.read(examSimulationModeProvider);

    final sheet = await WordExamOfflineGuard.guardAndGenerateWordSheet(
      context,
      ref: ref,
      category: targetCategory,
      guardDailyQuota: false,
      beforeGeneration: () {
        if (mounted) {
          setState(() {
            _isStartingRandomExam = true;
          });
        }
      },
    );
    if (!mounted || sheet == null) {
      if (mounted) {
        setState(() {
          _isStartingRandomExam = false;
        });
      }
      return;
    }

    try {

      if (sheet.rowIndices.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              T.tf(
                'Brak dostępnych pytań dla kategorii {code}.',
                {'code': targetCategory.code},
              ),
            ),
          ),
        );
        return;
      }

      final router = GoRouter.maybeOf(context);
      if (router != null) {
        await router.push(
          '/exam/simulation/-1',
          extra: TestSimulationRouteArgs(
            kategoriaPrawaJazdy: targetCategory.legacyIndex,
            index: sheet.rowIndices,
            currentPos: 0,
            currentScore: 0,
            examMode: mode,
            examStartedAt: DateTime.now(),
          ),
        );
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TestQuestion(
              kategoriaPrawaJazdy: targetCategory.legacyIndex,
              index: sheet.rowIndices,
              akutlanyIndexPyt: 0,
              indexTestu: -1,
              currentScore: 0,
              examMode: mode,
              examStartedAt: DateTime.now(),
            ),
          ),
        );
      }

      if (mounted) {
        await _loadHistory();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isStartingRandomExam = false;
        });
      }
    }
  }

  void _practiceWrongQuestions(ExamAttempt attempt) {
    if (attempt.wrongQuestionIds.isEmpty) return;
    HapticService.mediumImpact();
    final int licenseIndex =
        LicenseCategory.fromCode(attempt.licenseCategory).legacyIndex;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/learn/category/0?q=0',
        extra: QuestionRouteArgs(
          kategoriaPrawaJazdy: licenseIndex,
          index: const <int>[],
          questionIds: attempt.wrongQuestionIds,
          currentPos: 0,
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: licenseIndex,
            index: const <int>[],
            questionIds: attempt.wrongQuestionIds,
            akutlanyIndexPyt: 0,
            indexKategorii: 0,
          ),
        ),
      );
    }
  }

  void _handleBack() {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/exam');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    ref.watch(examHistoryRevisionProvider);
    ref.watch(progressRevisionProvider);
    final providedPrefs = ref.watch(sharedPreferencesProvider);
    if (providedPrefs != null) {
      ExamHistoryRepository.instance.syncFromPrefs(providedPrefs);
    }
    T.syncFromLanguage(settings.language);

    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final bool isTablet = rawWidth > 600;

    final repo = ExamHistoryRepository.instance;
    final List<ExamAttempt> attemptsNewestFirst = repo.getAttempts(
      licenseCategory: _selectedCategoryCode,
      newestFirst: true,
    );
    final ExamHistoryMetrics metrics = repo.computeMetrics(
      licenseCategory: _selectedCategoryCode,
      chartLimit: _chartWindowSize,
    );

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          key: const Key('exam_history_back_button'),
          tooltip: T.t('Wstecz'),
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: _handleBack,
        ),
        title: Text(
          T.t('Historia egzaminów WORD'),
          style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
        ),
        actions: [
          if (attemptsNewestFirst.isNotEmpty)
            IconButton(
              key: const Key('exam_history_clear_button'),
              tooltip: T.t('Wyczyść historię'),
              onPressed: _confirmClearHistory,
              icon: Icon(
                CupertinoIcons.trash,
                size: 20,
                color: colors.textSecondary,
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isTablet ? 780 : 640),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: _CategoryFilterStrip(
                          selectedCode: _selectedCategoryCode,
                          activeCode: settings.licenseCategory.code,
                          onSelect: (code) {
                            HapticService.selectionClick();
                            setState(() {
                              _selectedCategoryCode = code;
                            });
                          },
                        ),
                      ),
                    ),
                    if (metrics.totalAttempts == 0)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        sliver: SliverToBoxAdapter(
                          child: _EmptyHistoryCard(
                            categoryLabel: _selectedCategoryCode == null
                                ? T.t('wszystkich kategorii')
                                : T.tf('kategorii {code}', {
                                    'code': _selectedCategoryCode!,
                                  }),
                            isStarting: _isStartingRandomExam,
                            onStartExam: _startRandomWordExam,
                          ),
                        ),
                      )
                    else ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: _ExamScoreTrendChartCard(
                            attemptsChronological: metrics.chartAttempts,
                            chartWindowSize: _chartWindowSize,
                            onWindowSizeChanged: (nextWindow) {
                              HapticService.selectionClick();
                              setState(() {
                                _chartWindowSize = nextWindow;
                              });
                            },
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: _KeyMetricsGrid(
                            metrics: metrics,
                            isTablet: isTablet,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  T.tf(
                                    'Wszystkie podejścia ({count})',
                                    {'count': attemptsNewestFirst.length},
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.titleMedium.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                T.tf('Próg: {pass}/{max} pkt', {
                                  'pass': WordExamGenerator.passingScore,
                                  'max': WordExamGenerator.maxPoints,
                                }),
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.success,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                        sliver: SliverList.separated(
                          itemCount: attemptsNewestFirst.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final attempt = attemptsNewestFirst[index];
                            return KeyedSubtree(
                              key: ValueKey('exam_attempt_${attempt.id}'),
                              child: _ExamAttemptCard(
                                attempt: attempt,
                                attemptNumber:
                                    attemptsNewestFirst.length - index,
                                onPracticeMistakes:
                                    attempt.wrongQuestionIds.isNotEmpty
                                        ? () => _practiceWrongQuestions(attempt)
                                        : null,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _CategoryFilterStrip extends StatelessWidget {
  final String? selectedCode;
  final String activeCode;
  final ValueChanged<String?> onSelect;

  const _CategoryFilterStrip({
    required this.selectedCode,
    required this.activeCode,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final List<({String? code, String label})> items = [
      (code: null, label: T.t('Wszystkie')),
      for (final cat in LicenseCategory.values)
        (
          code: cat.code,
          label: cat.code == activeCode
              ? '${T.tf('Kat. {code}', {'code': cat.code})} •'
              : T.tf('Kat. {code}', {'code': cat.code}),
        ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              key: Key('exam_history_filter_${items[i].code ?? 'ALL'}'),
              label: Text(
                items[i].label,
                style: AppTypography.labelMedium.copyWith(
                  color: selectedCode == items[i].code
                      ? colors.primary
                      : colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              selected: selectedCode == items[i].code,
              selectedColor: colors.primary.withValues(alpha: 0.14),
              backgroundColor: colors.card,
              side: BorderSide(
                color: selectedCode == items[i].code
                    ? colors.primary
                    : colors.border,
              ),
              onSelected: (_) => onSelect(items[i].code),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExamScoreTrendChartCard extends StatelessWidget {
  final List<ExamAttempt> attemptsChronological;
  final int chartWindowSize;
  final ValueChanged<int> onWindowSizeChanged;

  const _ExamScoreTrendChartCard({
    required this.attemptsChronological,
    required this.chartWindowSize,
    required this.onWindowSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int count = attemptsChronological.length;
    final List<FlSpot> spots = [
      for (int i = 0; i < count; i++)
        FlSpot(
          (i + 1).toDouble(),
          attemptsChronological[i].score
              .clamp(0, WordExamGenerator.maxPoints)
              .toDouble(),
        ),
    ];

    final double minX = count <= 1 ? 0.5 : 1.0;
    final double maxX = count <= 1 ? 1.5 : count.toDouble();
    final double bottomInterval = count <= 6
        ? 1.0
        : (count <= 12 ? 2.0 : 4.0);

    return AppCard(
      key: const Key('exam_history_chart_card'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      T.t('Postęp wyników egzaminów'),
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      T.tf('Ostatnie {count} z max {window} podejść', {
                        'count': count,
                        'window': chartWindowSize,
                      }),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _WindowTogglePill(
                chartWindowSize: chartWindowSize,
                onChanged: onWindowSizeChanged,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minX: minX,
                maxX: maxX,
                minY: 0,
                maxY: WordExamGenerator.maxPoints.toDouble(),
                clipData: const FlClipData.all(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: colors.border.withValues(alpha: 0.7),
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border(
                    bottom: BorderSide(color: colors.border),
                    left: BorderSide(color: colors.border),
                  ),
                ),
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    HorizontalLine(
                      y: WordExamGenerator.passingScore.toDouble(),
                      color: AppColors.success,
                      strokeWidth: 2,
                      dashArray: const [6, 4],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        padding: const EdgeInsets.only(right: 6, bottom: 4),
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.w800,
                        ),
                        labelResolver: (_) => T.tf(
                          'Próg {pass} pkt',
                          {'pass': WordExamGenerator.passingScore},
                        ),
                      ),
                    ),
                  ],
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      interval: 25,
                      minIncluded: true,
                      maxIncluded: true,
                      getTitlesWidget: (value, meta) {
                        final int rounded = value.round();
                        if (rounded != 0 &&
                            rounded != 25 &&
                            rounded != 50 &&
                            rounded != 74) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            '$rounded',
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: bottomInterval,
                      minIncluded: true,
                      maxIncluded: true,
                      getTitlesWidget: (value, meta) {
                        if ((value - value.roundToDouble()).abs() > 0.01) {
                          return const SizedBox.shrink();
                        }
                        final int idx = value.round();
                        if (idx < 1 || idx > count) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            '#$idx',
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    tooltipBorderRadius: BorderRadius.circular(10),
                    getTooltipColor: (_) => colors.surfaceElevated,
                    tooltipBorder: BorderSide(color: colors.border),
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final int idx = spot.spotIndex;
                        if (idx < 0 || idx >= attemptsChronological.length) {
                          return null;
                        }
                        final attempt = attemptsChronological[idx];
                        return LineTooltipItem(
                          '${attempt.score} / ${attempt.maxPoints} pkt\n',
                          AppTypography.labelMedium.copyWith(
                            color: attempt.passed
                                ? colors.success
                                : colors.error,
                            fontWeight: FontWeight.w800,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  '${_formatShortDate(attempt.date)} • ${attempt.passed ? T.t('Zdany') : T.t('Niezdany')}',
                              style: AppTypography.labelSmall.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        );
                      }).toList(growable: false);
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: count > 2,
                    preventCurveOverShooting: true,
                    curveSmoothness: 0.25,
                    color: colors.primary,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        final bool passed =
                            spot.y >= WordExamGenerator.passingScore;
                        return FlDotCirclePainter(
                          radius: 4.5,
                          color: passed ? AppColors.success : AppColors.error,
                          strokeWidth: 2,
                          strokeColor: colors.card,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          colors.primary.withValues(alpha: 0.22),
                          colors.primary.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _ChartLegendItem(
                color: AppColors.success,
                label: T.tf(
                  'Próg zdawalności WORD: {pass} pkt',
                  {'pass': WordExamGenerator.passingScore},
                ),
                isDashed: true,
              ),
              _ChartLegendItem(
                color: AppColors.success,
                label: T.t('Zdany (≥ 68 pkt)'),
              ),
              _ChartLegendItem(
                color: AppColors.error,
                label: T.t('Niezdany (< 68 pkt)'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WindowTogglePill extends StatelessWidget {
  final int chartWindowSize;
  final ValueChanged<int> onChanged;

  const _WindowTogglePill({
    required this.chartWindowSize,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final size in const <int>[
            ExamHistoryRepository.minChartWindow,
            ExamHistoryRepository.maxChartWindow,
          ])
            GestureDetector(
              key: Key('exam_history_window_$size'),
              onTap: () => onChanged(size),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: chartWindowSize == size
                      ? colors.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '$size',
                  style: AppTypography.labelSmall.copyWith(
                    color: chartWindowSize == size
                        ? Colors.white
                        : colors.textSecondary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChartLegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDashed;

  const _ChartLegendItem({
    required this.color,
    required this.label,
    this.isDashed = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isDashed)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 6, height: 2.5, color: color),
              const SizedBox(width: 2),
              Container(width: 6, height: 2.5, color: color),
            ],
          )
        else
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _KeyMetricsGrid extends StatelessWidget {
  final ExamHistoryMetrics metrics;
  final bool isTablet;

  const _KeyMetricsGrid({
    required this.metrics,
    required this.isTablet,
  });

  String _formatAverage(double? value) {
    if (value == null) return '—';
    final String formatted = (value - value.roundToDouble()).abs() < 0.05
        ? value.round().toString()
        : value.toStringAsFixed(1);
    return '$formatted / ${WordExamGenerator.maxPoints} pkt';
  }

  String _formatPassRate(double? value) {
    if (value == null) return '—';
    final String formatted = (value - value.roundToDouble()).abs() < 0.05
        ? value.round().toString()
        : value.toStringAsFixed(1);
    return '$formatted%';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final best = metrics.bestAttempt;
    final fastest = metrics.fastestAttempt;

    final List<Widget> cards = [
      _MetricTile(
        valueKey: const Key('exam_history_avg5_value'),
        title: T.t('Średnia (ost. 5)'),
        value: _formatAverage(metrics.averageLast5Score),
        subtitle: metrics.averageLast5Count > 0
            ? T.tf('Ostatnie {count} egz.', {'count': metrics.averageLast5Count})
            : T.t('Brak danych'),
        icon: CupertinoIcons.graph_circle_fill,
        accentColor: (metrics.averageLast5Score ?? 0) >=
                WordExamGenerator.passingScore
            ? colors.success
            : colors.primary,
      ),
      _MetricTile(
        valueKey: const Key('exam_history_pass_rate_value'),
        title: T.t('Zdawalność (Pass Rate %)'),
        value: _formatPassRate(metrics.passRatePercent),
        subtitle: T.tf('Zdanych: {passed} / {total}', {
          'passed': metrics.passedCount,
          'total': metrics.totalAttempts,
        }),
        icon: CupertinoIcons.checkmark_seal_fill,
        accentColor: (metrics.passRatePercent ?? 0) >= 50
            ? colors.success
            : colors.warning,
      ),
      _MetricTile(
        valueKey: const Key('exam_history_best_score_value'),
        title: T.t('Najlepszy wynik'),
        value: best != null
            ? T.tf('{score} / {max} pkt', {
                'score': best.score,
                'max': best.maxPoints,
              })
            : '—',
        subtitle: best != null
            ? '${T.tf('Kat. {code}', {'code': best.licenseCategory})} • ${_formatShortDate(best.date)}'
            : T.t('Brak prób'),
        icon: CupertinoIcons.rosette,
        accentColor: colors.proGold,
      ),
      _MetricTile(
        valueKey: const Key('exam_history_fastest_time_value'),
        title: T.t('Najszybszy czas'),
        value: fastest != null ? formatExamDuration(fastest.duration) : '—',
        subtitle: fastest != null
            ? T.tf('Wynik: {score}/{max} pkt', {
                'score': fastest.score,
                'max': fastest.maxPoints,
              })
            : T.t('Brak prób'),
        icon: CupertinoIcons.bolt_fill,
        accentColor: colors.secondary,
      ),
    ];

    if (isTablet) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: cards[i]),
            ],
          ],
        ),
      );
    }

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 10),
              Expanded(child: cards[1]),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 10),
              Expanded(child: cards[3]),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final Key valueKey;
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;

  const _MetricTile({
    required this.valueKey,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 16, color: accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            key: valueKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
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
    );
  }
}

class _ExamAttemptCard extends StatelessWidget {
  final ExamAttempt attempt;
  final int attemptNumber;
  final VoidCallback? onPracticeMistakes;

  const _ExamAttemptCard({
    required this.attempt,
    required this.attemptNumber,
    required this.onPracticeMistakes,
  });

  String _attemptTitle() {
    if (attempt.testIndex == null) {
      return T.tf('Egzamin WORD #{num}', {'num': attemptNumber});
    }
    if (attempt.testIndex! < 0) {
      return T.t('Losowy arkusz WORD');
    }
    return T.tf('Zestaw treningowy #{num}', {'num': attempt.testIndex! + 1});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color statusColor = attempt.passed ? colors.success : colors.error;
    final Color statusSurface =
        attempt.passed ? colors.successSurface : colors.errorSurface;
    final int percent = attempt.scorePercentage.round();

    return AppCard(
      key: Key('exam_attempt_card_${attempt.id}'),
      padding: const EdgeInsets.all(14),
      borderColor: statusColor.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  attempt.passed ? T.t('Zdany') : T.t('Niezdany'),
                  style: AppTypography.labelSmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  T.tf('Kat. {code}', {'code': attempt.licenseCategory}),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                T.tf('{score} / {max} pkt', {
                  'score': attempt.score,
                  'max': attempt.maxPoints,
                }),
                style: AppTypography.titleSmall.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _attemptTitle(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      T.tf('{date} • Czas: {duration} • {percent}%', {
                        'date': _formatFullDateTime(attempt.date),
                        'duration': formatExamDuration(attempt.duration),
                        'percent': percent,
                      }),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onPracticeMistakes != null) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: onPracticeMistakes,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    T.tf('Powtórz ({count})', {
                      'count': attempt.wrongQuestionIds.length,
                    }),
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  final String categoryLabel;
  final bool isStarting;
  final VoidCallback onStartExam;

  const _EmptyHistoryCard({
    required this.categoryLabel,
    required this.isStarting,
    required this.onStartExam,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      key: const Key('exam_history_empty_card'),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              CupertinoIcons.chart_bar_alt_fill,
              size: 28,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            T.t('Brak zapisanych egzaminów'),
            textAlign: TextAlign.center,
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            T.tf(
              'Ukończ symulację egzaminu WORD lub zestaw treningowy dla {scope}, aby śledzić wykres wyników, średnią oraz czas rozwiązywania.',
              {'scope': categoryLabel},
            ),
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('exam_history_start_exam_button'),
              onPressed: isStarting ? null : onStartExam,
              icon: isStarting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(CupertinoIcons.play_arrow_solid, size: 18),
              label: Text(
                isStarting
                    ? T.t('Losowanie arkusza WORD...')
                    : T.t('Rozpocznij losowy egzamin WORD'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatShortDate(DateTime date) {
  final String d = date.day.toString().padLeft(2, '0');
  final String m = date.month.toString().padLeft(2, '0');
  return '$d.$m';
}

String _formatFullDateTime(DateTime date) {
  final String d = date.day.toString().padLeft(2, '0');
  final String m = date.month.toString().padLeft(2, '0');
  final String y = date.year.toString();
  final String hh = date.hour.toString().padLeft(2, '0');
  final String mm = date.minute.toString().padLeft(2, '0');
  return '$d.$m.$y • $hh:$mm';
}
