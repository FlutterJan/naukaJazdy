import 'dart:math' as math;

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
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/profile/services/readiness_calculator.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _StrengthChartMode {
  bar,
  radar,
}

/// Ekran szczegółowych statystyk, prawdopodobieństwa zdania egzaminu w WORD (0%–99%)
/// oraz wykresów mocnych/słabych stron i podziału bazy pytań (`fl_chart`).
class StatisticsScreen extends ConsumerStatefulWidget {
  final String? initialLicenseCode;

  const StatisticsScreen({
    super.key,
    this.initialLicenseCode,
  });

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  bool _isLoading = true;
  Object? _loadError;
  _StrengthChartMode _chartMode = _StrengthChartMode.bar;
  int _touchedPieIndex = -1;

  @override
  void initState() {
    super.initState();
    _syncOrInitialize();
  }

  void _syncOrInitialize() {
    final providedPrefs = ref.read(sharedPreferencesProvider);
    if (providedPrefs != null) {
      ExamHistoryRepository.instance.syncFromPrefs(providedPrefs);
    }
    if (QuestionRepository.instance.isInitialized &&
        ProgressRepository.instance.isInitialized &&
        ExamHistoryRepository.instance.isInitialized) {
      _isLoading = false;
    } else {
      _initializeRepositories();
    }
  }

  Future<void> _initializeRepositories() async {
    try {
      final prefs = ref.read(sharedPreferencesProvider) ??
          await SharedPreferences.getInstance();
      await Future.wait([
        QuestionRepository.instance.ensureInitialized(),
        ProgressRepository.instance.ensureInitialized(),
        ExamHistoryRepository.instance.ensureInitialized(prefs: prefs),
      ]);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error;
      });
    }
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/profile');
    }
  }

  void _openCategoryTraining(
    ThematicStrengthStat stat,
    LicenseCategory licenseCategory,
  ) {
    HapticService.mediumImpact();
    final int catIndex = stat.categoryIndex;
    final int resumePos = ProgressRepository.instance.isInitialized
        ? ProgressRepository.instance.getLastQuestionIndex(
            catIndex,
            licenseCategory.legacyIndex,
          )
        : 0;
    final questions = QuestionRepository.instance.getQuestionsForThematicCategory(
      catIndex,
      licenseCategory.code,
    );
    final int safeStart =
        questions.isEmpty ? 0 : resumePos.clamp(0, questions.length - 1);

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/learn/category/$catIndex?q=$safeStart',
        extra: QuestionRouteArgs(
          kategoriaPrawaJazdy: licenseCategory.legacyIndex,
          index: const <int>[],
          questionIds: questions.map((q) => q.id).toList(),
          currentPos: safeStart,
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: licenseCategory.legacyIndex,
            index: const <int>[],
            questionIds: questions.map((q) => q.id).toList(),
            akutlanyIndexPyt: safeStart,
            indexKategorii: catIndex,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);
    ref.watch(progressRevisionProvider);
    ref.watch(examHistoryRevisionProvider);

    final providedPrefs = ref.watch(sharedPreferencesProvider);
    if (providedPrefs != null) {
      ExamHistoryRepository.instance.syncFromPrefs(providedPrefs);
    }

    final colors = context.appColors;
    final LicenseCategory activeLicense = widget.initialLicenseCode != null
        ? LicenseCategory.fromCode(widget.initialLicenseCode)
        : settings.licenseCategory;
    final double rawWidth = MediaQuery.of(context).size.width;
    final bool isTablet = rawWidth > 600;

    final WordReadinessReport report = ref
        .read(readinessCalculatorProvider)
        .calculateFromRepositories(licenseCode: activeLicense.code);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        leading: IconButton(
          key: const Key('stats_back_button'),
          tooltip: T.t('Wstecz'),
          icon: Icon(Icons.arrow_back_ios, color: colors.textPrimary, size: 20),
          onPressed: _handleBack,
        ),
        title: Text(
          T.t('Statystyki i Gotowość'),
          style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
        ),
        actions: [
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
                  T.tf('Kat. {code}', {'code': activeLicense.code}),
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
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                semanticsLabel: T.t('Ładowanie statystyk'),
              ),
            )
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _loadError.toString(),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium
                          .copyWith(color: colors.error),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isTablet ? 760 : 640),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _WordReadinessHeroCard(report: report),
                          const SizedBox(height: 16),
                          _QuestionBreakdownCard(
                            report: report,
                            touchedIndex: _touchedPieIndex,
                            onTouchedIndexChanged: (idx) {
                              if (_touchedPieIndex != idx) {
                                setState(() => _touchedPieIndex = idx);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          _StrengthsAndWeaknessesCard(
                            report: report,
                            chartMode: _chartMode,
                            onChartModeChanged: (mode) {
                              HapticService.selectionClick();
                              setState(() => _chartMode = mode);
                            },
                            onTapCategory: (stat) =>
                                _openCategoryTraining(stat, activeLicense),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}

class _WordReadinessHeroCard extends StatelessWidget {
  final WordReadinessReport report;

  const _WordReadinessHeroCard({required this.report});

  String _readinessHeadline(int pct) {
    if (pct >= 75) return T.t('Wysoka gotowość do egzaminu!');
    if (pct >= 45) return T.t('Dobry poziom — dopnij słabsze działy.');
    if (pct > 0) {
      return T.t('Budujesz bazę — trenuj regularnie i zdaj za 1. razem.');
    }
    return T.t('Rozpocznij naukę i pełne testy, aby wyliczyć gotowość.');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int pct = report.probabilityPercent;
    final Color accent = pct >= 75
        ? colors.success
        : pct >= 45
            ? colors.primary
            : colors.warning;

    return AppCard(
      key: const Key('stats_readiness_hero_card'),
      padding: const EdgeInsets.all(20),
      borderColor: accent.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        T.t('Skala 0% – 99% • Algorytm ważony'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      T.t('Prawdopodobieństwo zdania egzaminu w WORD'),
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _readinessHeadline(pct),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Semantics(
                container: true,
                label: T.t('Prawdopodobieństwo zdania egzaminu w WORD'),
                value: '$pct%',
                excludeSemantics: true,
                child: CircularPercentIndicator(
                  key: const Key('stats_readiness_gauge'),
                  radius: 48,
                  lineWidth: 10,
                  percent: (pct / 100.0).clamp(0.0, 1.0),
                  animation: true,
                  animationDuration: 550,
                  circularStrokeCap: CircularStrokeCap.round,
                  backgroundColor: colors.border,
                  progressColor: accent,
                  center: Padding(
                    padding: const EdgeInsets.all(8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$pct%',
                        key: const Key('stats_readiness_percent_text'),
                        style: AppTypography.headlineSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Text(
            T.t('Wagi algorytmu gotowości WORD'),
            style: AppTypography.labelMedium.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _WeightedPillarRow(
            title: T.t('40% • Ostatnie 5 pełnych egzaminów'),
            subtitle: report.fullExamsConsideredCount > 0
                ? T.tf('Śr. {avg} / 74 pkt ({count}/5 podejść • próg 68)', {
                    'avg': report.averageLast5Score.toStringAsFixed(1),
                    'count': report.fullExamsConsideredCount,
                  })
                : T.t('Brak ukończonych pełnych symulacji (74 pkt)'),
            ratio: report.examComponentRatio,
            percent: report.examPercent,
            color: colors.primary,
          ),
          const SizedBox(height: 12),
          _WeightedPillarRow(
            title: T.t('35% • Opanowane pytania za 3 pkt'),
            subtitle: T.tf(
              '{mastered} opanowane • {learning} w trakcie z {total}',
              {
                'mastered': report.threePointMasteredCount,
                'learning': report.threePointLearningCount,
                'total': report.threePointTotalCount,
              },
            ),
            ratio: report.threePointMasteryRatio,
            percent: report.threePointPercent,
            color: colors.success,
          ),
          const SizedBox(height: 12),
          _WeightedPillarRow(
            title: T.t('25% • Pokrycie 22 działów tematycznych'),
            subtitle: T.tf(
              'Rozpoczęto {started} / {total} działów tematycznych',
              {
                'started': report.coveredCategoriesCount,
                'total': report.totalCategoriesCount,
              },
            ),
            ratio: report.thematicCoverageRatio,
            percent: report.coveragePercent,
            color: colors.secondary,
          ),
        ],
      ),
    );
  }
}

class _WeightedPillarRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final double ratio;
  final int percent;
  final Color color;

  const _WeightedPillarRow({
    required this.title,
    required this.subtitle,
    required this.ratio,
    required this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$percent%',
              style: AppTypography.labelMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: colors.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(color),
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
    );
  }
}

class _QuestionBreakdownCard extends StatelessWidget {
  final WordReadinessReport report;
  final int touchedIndex;
  final ValueChanged<int> onTouchedIndexChanged;

  const _QuestionBreakdownCard({
    required this.report,
    required this.touchedIndex,
    required this.onTouchedIndexChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final b = report.breakdown;

    final List<({String label, int count, Color color})> slices = [
      (label: T.t('Opanowane'), count: b.masteredCount, color: colors.success),
      (
        label: T.t('W trakcie nauki'),
        count: b.learningCount,
        color: colors.primary,
      ),
      (
        label: T.t('Wymagają powtórki (Błędy)'),
        count: b.needsReviewCount,
        color: colors.error,
      ),
      (
        label: T.t('Jeszcze nieznane'),
        count: b.unseenCount,
        color: colors.textSecondary.withValues(alpha: 0.45),
      ),
    ];

    final List<PieChartSectionData> chartSections = <PieChartSectionData>[];
    for (int i = 0; i < slices.length; i++) {
      final item = slices[i];
      if (item.count <= 0) continue;
      final bool isTouched = i == touchedIndex;
      chartSections.add(
        PieChartSectionData(
          value: item.count.toDouble(),
          color: item.color,
          radius: isTouched ? 30 : 24,
          showTitle: false,
        ),
      );
    }

    if (chartSections.isEmpty) {
      chartSections.add(
        PieChartSectionData(
          value: 1,
          color: colors.border,
          radius: 22,
          showTitle: false,
        ),
      );
    }

    return AppCard(
      key: const Key('stats_breakdown_card'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            T.t('Podział pytań w bazie'),
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            T.tf('Razem {total} pytań dla kategorii {code}', {
              'total': b.totalQuestions,
              'code': report.licenseCode,
            }),
            style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 170,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  key: const Key('stats_breakdown_pie_chart'),
                  PieChartData(
                    sections: chartSections,
                    centerSpaceRadius: 46,
                    sectionsSpace: 3,
                    startDegreeOffset: -90,
                    pieTouchData: PieTouchData(
                      touchCallback: (event, pieTouchResponse) {
                        if (!event.isInterestedForInteractions ||
                            pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          onTouchedIndexChanged(-1);
                          return;
                        }
                        onTouchedIndexChanged(
                          pieTouchResponse.touchedSection!.touchedSectionIndex,
                        );
                      },
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${b.totalQuestions}',
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      T.t('Pytania'),
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _KnowledgeBucketTile(
                  label: slices[0].label,
                  count: slices[0].count,
                  total: b.totalQuestions,
                  color: slices[0].color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KnowledgeBucketTile(
                  label: slices[1].label,
                  count: slices[1].count,
                  total: b.totalQuestions,
                  color: slices[1].color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _KnowledgeBucketTile(
                  label: slices[2].label,
                  count: slices[2].count,
                  total: b.totalQuestions,
                  color: slices[2].color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KnowledgeBucketTile(
                  label: slices[3].label,
                  count: slices[3].count,
                  total: b.totalQuestions,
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

class _KnowledgeBucketTile extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;

  const _KnowledgeBucketTile({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int pct = total <= 0 ? 0 : ((count / total) * 100).round().clamp(0, 100);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$count ($pct%)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _StrengthsAndWeaknessesCard extends StatelessWidget {
  final WordReadinessReport report;
  final _StrengthChartMode chartMode;
  final ValueChanged<_StrengthChartMode> onChartModeChanged;
  final ValueChanged<ThematicStrengthStat> onTapCategory;

  const _StrengthsAndWeaknessesCard({
    required this.report,
    required this.chartMode,
    required this.onChartModeChanged,
    required this.onTapCategory,
  });

  List<({ThematicStrengthStat stat, bool isWeak})> _buildChartItems() {
    final List<({ThematicStrengthStat stat, bool isWeak})> items = [];
    final Set<int> usedIndices = <int>{};

    for (final w in report.weakestTop3Categories) {
      if (usedIndices.add(w.categoryIndex)) {
        items.add((stat: w, isWeak: true));
      }
    }
    for (final s in report.strongestTop3Categories) {
      if (usedIndices.add(s.categoryIndex)) {
        items.add((stat: s, isWeak: false));
      }
    }
    return items;
  }

  List<({ThematicStrengthStat stat, bool isWeak})> _buildRadarItems(
    List<({ThematicStrengthStat stat, bool isWeak})> primaryItems,
  ) {
    final List<({ThematicStrengthStat stat, bool isWeak})> result =
        List<({ThematicStrengthStat stat, bool isWeak})>.from(primaryItems);
    final Set<int> used = result.map((e) => e.stat.categoryIndex).toSet();

    for (final stat in report.allCategoryStats) {
      if (result.length >= 3) break;
      if (stat.totalQuestions <= 0) continue;
      if (used.add(stat.categoryIndex)) {
        result.add((stat: stat, isWeak: stat.totalMistakeEvents > 0));
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final chartItems = _buildChartItems();
    final recommended = report.recommendedTrainingCategory;

    return AppCard(
      key: const Key('stats_strengths_card'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 10,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      T.t('Mocne i słabe strony'),
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      T.t('Skuteczność (%) oraz najczęstsze błędy w działach'),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                _ChartTypeToggle(
                  mode: chartMode,
                  onChanged: onChartModeChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (chartItems.isEmpty)
            Container(
              key: const Key('stats_strengths_empty_box'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                T.t(
                  'Rozwiąż pytania z działów lub test próbny, aby wykres pokazał mocne i słabe strony.',
                ),
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
            )
          else ...[
            if (chartMode == _StrengthChartMode.bar)
              _StrengthsBarChart(items: chartItems)
            else
              _StrengthsRadarChart(items: _buildRadarItems(chartItems)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _LegendDotLabel(
                  color: colors.error,
                  label: T.t('Słabe'),
                ),
                _LegendDotLabel(
                  color: colors.success,
                  label: T.t('Mocne'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Text(
            T.t('Top 3 działy, w których najczęściej robisz błędy'),
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          if (report.weakestTop3Categories.isEmpty)
            Container(
              key: const Key('stats_no_mistakes_banner'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.successSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_rounded, color: colors.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      T.t('Brak popełnionych błędów w działach — świetna robota!'),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            for (int i = 0; i < report.weakestTop3Categories.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _WeakestCategoryTile(
                key: Key('stats_weakest_card_$i'),
                rank: i + 1,
                stat: report.weakestTop3Categories[i],
                onTap: () => onTapCategory(report.weakestTop3Categories[i]),
              ),
            ],
          if (recommended != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('stats_train_weakest_button'),
              onPressed: () => onTapCategory(recommended),
              style: FilledButton.styleFrom(
                backgroundColor: report.weakestTop3Categories.isNotEmpty
                    ? colors.error
                    : colors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(CupertinoIcons.flame_fill, size: 18),
              label: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    T.t('Trenuj najsłabszy dział'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    T.tf('Priorytet: {name}', {
                      'name': T.t(recommended.categoryName),
                    }),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChartTypeToggle extends StatelessWidget {
  final _StrengthChartMode mode;
  final ValueChanged<_StrengthChartMode> onChanged;

  const _ChartTypeToggle({
    required this.mode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _ToggleChip(
            key: const Key('stats_chart_mode_bar'),
            label: T.t('Słupkowy'),
            selected: mode == _StrengthChartMode.bar,
            onTap: () => onChanged(_StrengthChartMode.bar),
          ),
          _ToggleChip(
            key: const Key('stats_chart_mode_radar'),
            label: T.t('Radarowy'),
            selected: mode == _StrengthChartMode.radar,
            onTap: () => onChanged(_StrengthChartMode.radar),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleChip({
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? colors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: selected ? Colors.white : colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _StrengthsBarChart extends StatelessWidget {
  final List<({ThematicStrengthStat stat, bool isWeak})> items;

  const _StrengthsBarChart({required this.items});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);

    return SizedBox(
      key: const Key('stats_strengths_bar_chart'),
      height: 210 + (scale - 1.0) * 40,
      child: BarChart(
        BarChartData(
          maxY: 100,
          minY: 0,
          alignment: BarChartAlignment.spaceAround,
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
                reservedSize: 34 * scale,
                interval: 25,
                getTitlesWidget: (value, meta) {
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      '${value.round()}%',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28 * scale,
                getTitlesWidget: (value, meta) {
                  final int idx = value.round();
                  if (idx < 0 || idx >= items.length) {
                    return const SizedBox.shrink();
                  }
                  final entry = items[idx];
                  final String tag = entry.isWeak
                      ? '#${idx + 1}'
                      : 'D${entry.stat.categoryIndex + 1}';
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: entry.isWeak ? colors.error : colors.success,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => colors.surfaceElevated,
              tooltipBorder: BorderSide(color: colors.border),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                if (groupIndex < 0 || groupIndex >= items.length) return null;
                final entry = items[groupIndex];
                final int acc = (entry.stat.accuracyRatio * 100).round();
                return BarTooltipItem(
                  '${T.t(entry.stat.categoryName)}\n',
                  AppTypography.labelSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                  children: [
                    TextSpan(
                      text:
                          '$acc% • ${T.tf('{errors} błędy / pomyłki', {'errors': entry.stat.totalMistakeEvents})}',
                      style: AppTypography.labelSmall.copyWith(
                        color: entry.isWeak ? colors.error : colors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          barGroups: <BarChartGroupData>[
            for (int i = 0; i < items.length; i++)
              BarChartGroupData(
                x: i,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: math.max(
                      6.0,
                      (items[i].stat.accuracyRatio * 100.0).clamp(0.0, 100.0),
                    ),
                    color: items[i].isWeak ? colors.error : colors.success,
                    width: 22,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: 100,
                      color: colors.surfaceElevated,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StrengthsRadarChart extends StatelessWidget {
  final List<({ThematicStrengthStat stat, bool isWeak})> items;

  const _StrengthsRadarChart({required this.items});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return SizedBox(
      key: const Key('stats_strengths_radar_chart'),
      height: 220,
      child: RadarChart(
        RadarChartData(
          radarShape: RadarShape.polygon,
          tickCount: 4,
          ticksTextStyle: AppTypography.labelSmall.copyWith(
            color: Colors.transparent,
            fontSize: 9,
          ),
          tickBorderData: BorderSide(
            color: colors.border.withValues(alpha: 0.5),
            width: 1,
          ),
          gridBorderData: BorderSide(
            color: colors.border.withValues(alpha: 0.7),
            width: 1,
          ),
          radarBorderData: BorderSide(color: colors.border, width: 1.5),
          titleTextStyle: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
          titlePositionPercentageOffset: 0.16,
          getTitle: (index, angle) {
            if (index < 0 || index >= items.length) {
              return const RadarChartTitle(text: '');
            }
            final String full = T.t(items[index].stat.categoryName);
            final String shortName =
                full.length > 14 ? '${full.substring(0, 13)}…' : full;
            return RadarChartTitle(text: shortName);
          },
          dataSets: <RadarDataSet>[
            RadarDataSet(
              fillColor: colors.primary.withValues(alpha: 0.22),
              borderColor: colors.primary,
              borderWidth: 2.2,
              entryRadius: 3.5,
              dataEntries: <RadarEntry>[
                for (final entry in items)
                  RadarEntry(
                    value: (entry.stat.accuracyRatio * 100.0).clamp(5.0, 100.0),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WeakestCategoryTile extends StatelessWidget {
  final int rank;
  final ThematicStrengthStat stat;
  final VoidCallback onTap;

  const _WeakestCategoryTile({
    super.key,
    required this.rank,
    required this.stat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int accPct = (stat.accuracyRatio * 100).round();
    final int covPct = (stat.coverageRatio * 100).round();

    return Material(
      color: colors.errorSurface.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.error.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.error,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '#$rank',
                    style: AppTypography.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      T.t(stat.categoryName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      T.tf('Skuteczność: {acc}% • Pokrycie: {cov}%', {
                        'acc': accPct,
                        'cov': covPct,
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colors.error.withValues(alpha: 0.35)),
                ),
                child: Text(
                  T.tf('{errors} błędy / pomyłki', {
                    'errors': stat.totalMistakeEvents,
                  }),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w800,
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

class _LegendDotLabel extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDotLabel({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
