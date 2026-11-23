import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';

/// Odświeżony pasek postępu z płynnie animowanym samochodzikiem ([AnimatedPositioned])
/// oraz pełnym dopasowaniem do motywu jasnego/ciemnego i dowolnej szerokości kontenera.
class ProgressBar extends StatelessWidget {
  final double progress;
  final Color? accentColor;
  final Duration animationDuration;

  const ProgressBar({
    super.key,
    required this.progress,
    this.accentColor,
    this.animationDuration = const Duration(milliseconds: 520),
  });

  static const double _height = 40.0;
  static const double _badgeSize = 36.0;
  static const double _carWidth = 36.0;
  static const double _railHeight = 7.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration effectiveDuration =
        reduceMotion ? Duration.zero : animationDuration;
    final clamped = progress.isNaN ? 0.0 : progress.clamp(0.0, 1.0);
    final activeColor = accentColor ?? colors.primary;
    final int percent = (clamped * 100).round();
    final Color unfilledTrackColor =
        isDark ? colors.border : AppColors.lightBorder;

    return Semantics(
      label: '$percent%',
      excludeSemantics: true,
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double maxWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.of(context).size.width;
            const double railStart = _badgeSize / 2;
            final double railEnd = math.max(
              railStart,
              maxWidth - _badgeSize / 2,
            );
            final double railSpan = math.max(0.0, railEnd - railStart);

            const double carStart = _badgeSize * 0.65;
            final double carEnd = math.max(
              carStart,
              maxWidth - _badgeSize * 0.65 - _carWidth,
            );
            final double carLeft = carStart + (carEnd - carStart) * clamped;

            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Tło toru jazdy
                Positioned(
                  left: railStart,
                  width: railSpan,
                  child: Container(
                    key: const Key('progress_bar_track'),
                    height: _railHeight,
                    decoration: BoxDecoration(
                      color: unfilledTrackColor,
                      borderRadius: BorderRadius.circular(_railHeight),
                    ),
                  ),
                ),
                // Wypełnienie postępu
                Positioned(
                  left: railStart,
                  child: AnimatedContainer(
                    duration: effectiveDuration,
                    curve: Curves.easeOutCubic,
                    height: _railHeight,
                    width: railSpan * clamped,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          activeColor,
                          colors.secondary,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(_railHeight),
                    ),
                  ),
                ),
                // Lewy znacznik procentowy oraz prawa meta
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _TrackBadge(
                      colors: colors,
                      isDark: isDark,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$percent%',
                            style: AppTypography.labelMedium.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    _TrackBadge(
                      colors: colors,
                      isDark: isDark,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Image.asset(
                          'assets/goal.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ],
                ),
                // Płynnie przesuwające się autko
                AnimatedPositioned(
                  duration: effectiveDuration,
                  curve: Curves.easeOutCubic,
                  left: carLeft,
                  top: 0,
                  bottom: 0,
                  child: SizedBox(
                    width: _carWidth,
                    child: Center(
                      child: Image.asset(
                        'assets/car.png',
                        height: 28,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TrackBadge extends StatelessWidget {
  final AppColorExtension colors;
  final bool isDark;
  final Widget child;

  const _TrackBadge({
    required this.colors,
    required this.isDark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ProgressBar._badgeSize,
      height: ProgressBar._badgeSize,
      decoration: BoxDecoration(
        color: isDark ? colors.card : AppColors.lightCard,
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark ? colors.border : AppColors.lightBorder,
          width: 1,
        ),
        boxShadow: isDark ? null : AppColors.lightCardShadows,
      ),
      child: Center(child: child),
    );
  }
}
