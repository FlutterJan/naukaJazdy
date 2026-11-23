import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/accessibility/pjm_and_dyslexia_support.dart';
import 'package:nauka_jazdy/core/theme/adaptive_layout.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Dedykowany widok stanowiska egzaminacyjnego WORD 1:1 na laptopy (>= 1024 px).
///
/// Odwzorowuje układ monitora na państwowym egzaminie teoretycznym w WORD
/// w proporcjach 16:9 bez przewijania:
/// - Górny pasek statusu WORD (kategoria, licznik części, punkty, duży zegar z paskiem postępu, Zakończ egzamin),
/// - Lewa kolumna (64% szerokości): okno multimedialne 16:9 + treść pytania 22–24 px,
/// - Prawa kolumna (36% szerokości): kafelki odpowiedzi TAK/NIE lub A/B/C,
///   sekcja treningowa (AI Instruktor + powiązane znaki 1:1) oraz przycisk „Następne pytanie ➔”.
class DesktopWordExamStationLayout extends StatelessWidget {
  final String licenseCategoryCode;
  final String partCounterLabel;
  final int pointsValue;
  final bool isTrainingMode;
  final String phaseLabel;
  final int countdownSeconds;
  final int totalSeconds;
  final double timerProgress;
  final Color timerColor;
  final bool isClockPaused;
  final bool isBuffering;
  final bool isPlayingVideo;
  final bool isCriticalTime;
  final Animation<double> pulseAnimation;
  final VoidCallback onFinishExamPressed;
  final Widget mediaSection;
  final String questionText;
  final String questionId;
  final bool isYesNo;
  final bool showHintShortcut;
  final Widget answersSection;
  final Widget accessibilitySection;
  final Widget? trainingFeedbackSection;
  final Widget? relatedSignsStrip;
  final Widget primaryActionButton;
  final Widget? topAccessibilityToggles;
  final bool dyslexiaModeEnabled;
  final Widget? pjmStatusBadge;
  final Widget? pjmPanelSection;

  const DesktopWordExamStationLayout({
    super.key,
    required this.licenseCategoryCode,
    required this.partCounterLabel,
    required this.pointsValue,
    required this.isTrainingMode,
    required this.phaseLabel,
    required this.countdownSeconds,
    required this.totalSeconds,
    required this.timerProgress,
    required this.timerColor,
    required this.isClockPaused,
    required this.isBuffering,
    required this.isPlayingVideo,
    required this.isCriticalTime,
    required this.pulseAnimation,
    required this.onFinishExamPressed,
    required this.mediaSection,
    required this.questionText,
    required this.questionId,
    required this.isYesNo,
    required this.showHintShortcut,
    required this.answersSection,
    required this.accessibilitySection,
    this.trainingFeedbackSection,
    this.relatedSignsStrip,
    required this.primaryActionButton,
    this.topAccessibilityToggles,
    this.dyslexiaModeEnabled = false,
    this.pjmStatusBadge,
    this.pjmPanelSection,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ColoredBox(
      key: const Key('desktop_word_exam_station_layout'),
      color: colors.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DesktopWordTopStatusBar(
                licenseCategoryCode: licenseCategoryCode,
                partCounterLabel: partCounterLabel,
                pointsValue: pointsValue,
                isTrainingMode: isTrainingMode,
                phaseLabel: phaseLabel,
                countdownSeconds: countdownSeconds,
                totalSeconds: totalSeconds,
                timerProgress: timerProgress,
                timerColor: timerColor,
                isClockPaused: isClockPaused,
                isBuffering: isBuffering,
                isPlayingVideo: isPlayingVideo,
                isCriticalTime: isCriticalTime,
                pulseAnimation: pulseAnimation,
                reduceMotion: reduceMotion,
                onFinishExamPressed: onFinishExamPressed,
                topAccessibilityToggles: topAccessibilityToggles,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 64,
                      child: _DesktopLeftMediaAndQuestionPane(
                        mediaSection: mediaSection,
                        questionText: questionText,
                        questionId: questionId,
                        isYesNo: isYesNo,
                        showHintShortcut: showHintShortcut,
                        dyslexiaModeEnabled: dyslexiaModeEnabled,
                        pjmStatusBadge: pjmStatusBadge,
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      flex: 36,
                      child: _DesktopRightAnswerPane(
                        answersSection: answersSection,
                        accessibilitySection: accessibilitySection,
                        pjmPanelSection: pjmPanelSection,
                        trainingFeedbackSection: trainingFeedbackSection,
                        relatedSignsStrip: relatedSignsStrip,
                        primaryActionButton: primaryActionButton,
                      ),
                    ),
                  ],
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

class _DesktopWordTopStatusBar extends StatelessWidget {
  final String licenseCategoryCode;
  final String partCounterLabel;
  final int pointsValue;
  final bool isTrainingMode;
  final String phaseLabel;
  final int countdownSeconds;
  final int totalSeconds;
  final double timerProgress;
  final Color timerColor;
  final bool isClockPaused;
  final bool isBuffering;
  final bool isPlayingVideo;
  final bool isCriticalTime;
  final Animation<double> pulseAnimation;
  final bool reduceMotion;
  final VoidCallback onFinishExamPressed;
  final Widget? topAccessibilityToggles;

  const _DesktopWordTopStatusBar({
    required this.licenseCategoryCode,
    required this.partCounterLabel,
    required this.pointsValue,
    required this.isTrainingMode,
    required this.phaseLabel,
    required this.countdownSeconds,
    required this.totalSeconds,
    required this.timerProgress,
    required this.timerColor,
    required this.isClockPaused,
    required this.isBuffering,
    required this.isPlayingVideo,
    required this.isCriticalTime,
    required this.pulseAnimation,
    required this.reduceMotion,
    required this.onFinishExamPressed,
    this.topAccessibilityToggles,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color pointsAccent = switch (pointsValue) {
      3 => isDark ? AppColors.error : const Color(0xFFB91C1C),
      2 => isDark ? AppColors.warning : const Color(0xFFB45309),
      _ => isDark ? AppColors.primary : AppColors.primaryHover,
    };

    return Container(
      key: const Key('desktop_word_top_bar'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCriticalTime
              ? AppColors.error.withValues(alpha: 0.55)
              : colors.border,
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : AppColors.lightCardShadows,
      ),
      child: Row(
        children: [
          // Lewa sekcja: Kategoria + Licznik części + Punkty
          Expanded(
            flex: 5,
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _TopWordBadge(
                  key: const Key('desktop_word_category_badge'),
                  icon: Icons.directions_car_rounded,
                  label: '${T.t('Kategoria')} $licenseCategoryCode',
                  foregroundColor: colors.primary,
                  backgroundColor: colors.primary.withValues(alpha: 0.12),
                  borderColor: colors.primary.withValues(alpha: 0.30),
                ),
                _TopWordBadge(
                  key: const Key('desktop_word_part_counter'),
                  icon: Icons.fact_check_outlined,
                  label: partCounterLabel,
                  foregroundColor: colors.textPrimary,
                  backgroundColor: colors.surfaceElevated,
                  borderColor: colors.border,
                ),
                _TopWordBadge(
                  key: const Key('desktop_word_points_badge'),
                  icon: Icons.stars_rounded,
                  label: T.tf('Wartość punktowa: {points} pkt', {
                    'points': pointsValue,
                  }),
                  foregroundColor: pointsAccent,
                  backgroundColor: pointsAccent.withValues(alpha: 0.12),
                  borderColor: pointsAccent.withValues(alpha: 0.35),
                ),
                if (isTrainingMode)
                  _TopWordBadge(
                    icon: Icons.school_rounded,
                    label: T.t('Tryb Treningowy'),
                    foregroundColor:
                        isDark ? colors.warning : const Color(0xFFB45309),
                    backgroundColor: colors.warningSurface,
                    borderColor: colors.warning.withValues(alpha: 0.35),
                  ),
                if (topAccessibilityToggles != null) topAccessibilityToggles!,
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Środkowa sekcja: Duży cyfrowy zegar WORD + pasek postępu
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isCriticalTime
                      ? AppColors.error.withValues(alpha: 0.45)
                      : colors.border,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        isPlayingVideo
                            ? Icons.play_circle_outline_rounded
                            : isClockPaused
                                ? Icons.pause_circle_outline_rounded
                                : Icons.timer_outlined,
                        size: 18,
                        color: isCriticalTime
                            ? AppColors.error
                            : isClockPaused
                                ? colors.secondary
                                : colors.textPrimary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          phaseLabel,
                          key: const Key('exam_phase_label'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelMedium.copyWith(
                            color: isCriticalTime
                                ? AppColors.error
                                : isClockPaused
                                    ? colors.secondary
                                    : colors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      AnimatedBuilder(
                        animation: pulseAnimation,
                        builder: (context, child) {
                          final double pulseValue =
                              (isCriticalTime && !reduceMotion)
                                  ? pulseAnimation.value
                                  : 0.0;
                          return Transform.scale(
                            scale: 1.0 + (0.04 * pulseValue),
                            child: child,
                          );
                        },
                        child: Text(
                          isClockPaused
                              ? (isPlayingVideo
                                  ? T.t('Wideo')
                                  : T.t('Pauza'))
                              : '${countdownSeconds}s',
                          key: const Key('desktop_word_timer_display'),
                          style: AppTypography.headlineMedium.copyWith(
                            fontSize: 22,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: isCriticalTime
                                ? AppColors.error
                                : isClockPaused
                                    ? colors.secondary
                                    : colors.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(begin: timerColor, end: timerColor),
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    builder: (context, animatedColor, _) {
                      final resolvedColor = animatedColor ?? timerColor;
                      return TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: timerProgress,
                          end: timerProgress,
                        ),
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        builder: (context, animatedValue, _) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              key: const Key('desktop_word_timer_progress'),
                              value: isBuffering ? null : animatedValue,
                              minHeight: 7,
                              backgroundColor: colors.border,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                resolvedColor,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Prawa sekcja: Przycisk Zakończ egzamin
          OutlinedButton.icon(
            key: const Key('desktop_word_finish_button'),
            onPressed: onFinishExamPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: BorderSide(
                color: AppColors.error.withValues(alpha: 0.45),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.close_rounded, size: 18),
            label: Text(
              T.t('Zakończ egzamin'),
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopWordBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;

  const _TopWordBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foregroundColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopLeftMediaAndQuestionPane extends StatelessWidget {
  final Widget mediaSection;
  final String questionText;
  final String questionId;
  final bool isYesNo;
  final bool showHintShortcut;
  final bool dyslexiaModeEnabled;
  final Widget? pjmStatusBadge;

  const _DesktopLeftMediaAndQuestionPane({
    required this.mediaSection,
    required this.questionText,
    required this.questionId,
    required this.isYesNo,
    required this.showHintShortcut,
    this.dyslexiaModeEnabled = false,
    this.pjmStatusBadge,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxMediaHeight =
            (constraints.maxHeight * 0.64).clamp(220.0, 560.0);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxMediaHeight),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: mediaSection,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                key: const Key('desktop_word_question_card'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? colors.border
                        : AppColors.lightBorderStrong,
                  ),
                  boxShadow: isDark ? null : AppColors.lightCardShadows,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SingleChildScrollView(
                          primary: false,
                          child: Text(
                            questionText,
                            key: const Key('desktop_word_question_text'),
                            style: PjmAndAccessibilitySupport
                                .applyDyslexiaTextStyle(
                              AppTypography.headlineMedium.copyWith(
                                fontSize: 23,
                                height: 1.32,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                              enabled: dyslexiaModeEnabled,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          T.tf('ID: #{id}', {'id': questionId}),
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        if (pjmStatusBadge != null) ...[
                          const SizedBox(width: 10),
                          pjmStatusBadge!,
                        ],
                        const Spacer(),
                        Flexible(
                          child: KeyboardShortcutsStrip(
                            isYesNo: isYesNo,
                            showHintShortcut: showHintShortcut,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DesktopRightAnswerPane extends StatelessWidget {
  final Widget answersSection;
  final Widget accessibilitySection;
  final Widget? pjmPanelSection;
  final Widget? trainingFeedbackSection;
  final Widget? relatedSignsStrip;
  final Widget primaryActionButton;

  const _DesktopRightAnswerPane({
    required this.answersSection,
    required this.accessibilitySection,
    this.pjmPanelSection,
    this.trainingFeedbackSection,
    this.relatedSignsStrip,
    required this.primaryActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      key: const Key('desktop_word_right_pane'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: isDark ? null : AppColors.lightCardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                T.t('Wybierz odpowiedź'),
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              accessibilitySection,
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              primary: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (pjmPanelSection != null) ...[
                    pjmPanelSection!,
                    const SizedBox(height: 12),
                  ],
                  answersSection,
                  if (trainingFeedbackSection != null) ...[
                    const SizedBox(height: 12),
                    trainingFeedbackSection!,
                  ],
                  if (relatedSignsStrip != null) ...[
                    const SizedBox(height: 8),
                    relatedSignsStrip!,
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          primaryActionButton,
        ],
      ),
    );
  }
}
