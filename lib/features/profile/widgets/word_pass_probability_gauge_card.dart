import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/profile/services/word_pass_probability_calculator.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';

/// Karta predykcji zdania egzaminu państwowego w WORD za 1. razem (`0% .. 99%`)
/// z zegarem półkolistym, oceną gotowości, rozbiciem 4 wag i Top 3 krokami.
class WordPassProbabilityGaugeCard extends StatelessWidget {
  final WordPassPredictionReport report;
  final ValueChanged<String>? onBoostActionTap;
  final VoidCallback? onOpenDetailsTap;
  final bool isInstructorView;
  final EdgeInsetsGeometry? margin;

  const WordPassProbabilityGaugeCard({
    super.key,
    required this.report,
    this.onBoostActionTap,
    this.onOpenDetailsTap,
    this.isInstructorView = false,
    this.margin,
  });

  Color _accentForTier(AppColorExtension colors, WordReadinessTier tier) {
    switch (tier) {
      case WordReadinessTier.expert:
      case WordReadinessTier.high:
        return colors.success;
      case WordReadinessTier.medium:
        return colors.warning;
      case WordReadinessTier.low:
        return colors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color accent = _accentForTier(colors, report.readinessTier);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget card = AppCard(
      key: const Key('word_pass_probability_gauge_card'),
      padding: const EdgeInsets.all(20),
      borderColor: accent.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints headerConstraints) {
              final bool stackDetailsButton =
                  onOpenDetailsTap != null &&
                  (headerConstraints.maxWidth < 340 ||
                      MediaQuery.textScalerOf(context).scale(1.0) > 1.35);
              final Widget detailsButton = TextButton.icon(
                key: const Key('word_pass_gauge_details_btn'),
                onPressed: onOpenDetailsTap,
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
                label: const Text('Szczegóły'),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.analytics_rounded,
                          color: accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              isInstructorView
                                  ? 'Predykcja zdania WORD (Kat. ${report.licenseCode})'
                                  : 'Szansa zdania WORD za 1. razem',
                              style: AppTypography.titleMedium.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Model matematyczny 4 wag (symulacje, 3 pkt, 22 działy, pułapki)',
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onOpenDetailsTap != null && !stackDetailsButton)
                        detailsButton,
                    ],
                  ),
                  if (stackDetailsButton) ...<Widget>[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: detailsButton,
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= 520;
              final Widget gauge = _ProbabilityArcGauge(
                probabilityPercent: report.probabilityPercent,
                accentColor: accent,
                reduceMotion: reduceMotion,
              );
              final Widget breakdown = _FactorBreakdownGrid(
                report: report,
                accentColor: accent,
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    SizedBox(width: 190, child: gauge),
                    const SizedBox(width: 20),
                    Expanded(child: breakdown),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(child: SizedBox(width: 190, child: gauge)),
                  const SizedBox(height: 16),
                  breakdown,
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Semantics(
            label: 'Poziom gotowości: ${report.readinessLevel}',
            child: Container(
              key: const Key('word_pass_readiness_level_badge'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    report.readinessTier == WordReadinessTier.expert ||
                            report.readinessTier == WordReadinessTier.high
                        ? Icons.verified_rounded
                        : (report.readinessTier == WordReadinessTier.medium
                            ? Icons.trending_up_rounded
                            : Icons.warning_amber_rounded),
                    color: accent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      report.readinessLevel,
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isInstructorView
                ? 'Top 3 rekomendacje podnoszące wynik kursanta:'
                : 'Top 3 kroki, które najszybciej podniosą Twój wynik:',
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...List<Widget>.generate(
            report.boostActions.length,
            (int index) {
              final WordBoostAction action = report.boostActions[index];
              final bool clickable =
                  !isInstructorView && onBoostActionTap != null;
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == report.boostActions.length - 1 ? 0 : 8,
                ),
                child: Material(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    key: Key('word_pass_boost_action_$index'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: clickable
                        ? () => onBoostActionTap!(action.routePath)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${index + 1}',
                              style: AppTypography.labelSmall.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              action.description,
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (clickable) ...<Widget>[
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: colors.textSecondary,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );

    if (margin != null) {
      card = Padding(padding: margin!, child: card);
    }
    return card;
  }
}

class _ProbabilityArcGauge extends StatelessWidget {
  final int probabilityPercent;
  final Color accentColor;
  final bool reduceMotion;

  const _ProbabilityArcGauge({
    required this.probabilityPercent,
    required this.accentColor,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final double target = (probabilityPercent / 100.0).clamp(0.0, 0.99);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: target),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double animatedRatio, Widget? child) {
        return SizedBox(
          height: 128,
          child: CustomPaint(
            painter: _ProbabilityArcPainter(
              progress: animatedRatio,
              trackColor: colors.border,
              fillColor: accentColor,
            ),
            child: Align(
              alignment: const Alignment(0, 0.42),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    '$probabilityPercent%',
                    key: const Key('word_pass_probability_percent_text'),
                    style: AppTypography.displaySmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'szans w WORD',
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProbabilityArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color fillColor;

  const _ProbabilityArcPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 14.0;
    final double radius = math.min(size.width / 2, size.height) - strokeWidth;
    if (radius <= 0) return;

    final Offset center = Offset(size.width / 2, size.height - 16);
    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final Paint fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const double startAngle = math.pi;
    const double sweepFull = math.pi;

    canvas.drawArc(arcRect, startAngle, sweepFull, false, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        arcRect,
        startAngle,
        sweepFull * progress.clamp(0.0, 1.0),
        false,
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProbabilityArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.fillColor != fillColor;
  }
}

class _FactorBreakdownGrid extends StatelessWidget {
  final WordPassPredictionReport report;
  final Color accentColor;

  const _FactorBreakdownGrid({
    required this.report,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    final String examDetail = report.recentExamsCount == 0
        ? 'Brak pełnych symulacji'
        : '${report.recentExamsPassedCount}/${report.recentExamsCount} zdanych · śr. ${report.averageLast5Score.toStringAsFixed(1)}/74 pkt';

    final String threePtDetail =
        'Skuteczność ${report.threePointAccuracyPercent}% w pytaniach 3 pkt';

    final String coverageDetail =
        '${report.coveredCategoriesCount}/${report.totalCategoriesCount} działów · ${report.completedOskModulesCount}/${report.totalOskModulesCount} mod. OSK';

    final String trapsDetail =
        '${report.masteredTop100TrapsCount}/100 pułapek · ${report.activeWrongQuestionsCount} błędów';

    return Column(
      children: <Widget>[
        _FactorRow(
          label: '1. Stabilność 5 WORD (40%)',
          detail: examDetail,
          percent: report.examStabilityPercent,
          barColor: colors.primary,
        ),
        const SizedBox(height: 10),
        _FactorRow(
          label: '2. Pytania 3-punktowe (25%)',
          detail: threePtDetail,
          percent: report.threePointMasteryPercent,
          barColor: accentColor,
        ),
        const SizedBox(height: 10),
        _FactorRow(
          label: '3. Działy i Kurs OSK (20%)',
          detail: coverageDetail,
          percent: report.curriculumCoveragePercent,
          barColor: colors.secondary,
        ),
        const SizedBox(height: 10),
        _FactorRow(
          label: '4. Błędy i Top 100 Pułapek (15%)',
          detail: trapsDetail,
          percent: report.mistakesAndTrapsPercent,
          barColor: colors.warning,
        ),
      ],
    );
  }
}

class _FactorRow extends StatelessWidget {
  final String label;
  final String detail;
  final int percent;
  final Color barColor;

  const _FactorRow({
    required this.label,
    required this.detail,
    required this.percent,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$percent%',
              style: AppTypography.labelMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (percent / 100.0).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: colors.border,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          detail,
          style: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}
