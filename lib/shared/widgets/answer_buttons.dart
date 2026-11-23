import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/exam/widgets/exam_keyboard_shortcuts_controller.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Tryb prezentacji komponentów odpowiedzi.
enum AnswerMode {
  /// Tryb nauki: natychmiastowe wskazanie poprawności oraz odpowiednia haptyka.
  study,

  /// Tryb egzaminu WORD: neutralne zaznaczenie wybranej opcji kolorem marki `#2563EB`.
  exam,
}

enum _OptionVisualState {
  idle,
  examSelected,
  studyCorrectSelected,
  studyWrongSelected,
  studyCorrectRevealed,
}

@immutable
class _OptionStyleSpec {
  final _OptionVisualState state;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final Color? hoverBackgroundColor;
  final Color? hoverBorderColor;
  final Color contentColor;

  const _OptionStyleSpec({
    required this.state,
    required this.backgroundColor,
    required this.borderColor,
    required this.borderWidth,
    this.hoverBackgroundColor,
    this.hoverBorderColor,
    required this.contentColor,
  });
}

bool _isOptionSelected(_OptionVisualState visualState) {
  return visualState == _OptionVisualState.examSelected ||
      visualState == _OptionVisualState.studyCorrectSelected ||
      visualState == _OptionVisualState.studyWrongSelected;
}

String? _semanticStatusValue(_OptionVisualState visualState) {
  return switch (visualState) {
    _OptionVisualState.studyCorrectSelected =>
      T.t('Wybrano, poprawna odpowiedź'),
    _OptionVisualState.studyWrongSelected => T.t('Wybrano, błędna odpowiedź'),
    _OptionVisualState.studyCorrectRevealed => T.t('Poprawna odpowiedź'),
    _OptionVisualState.examSelected => T.t('Wybrano'),
    _OptionVisualState.idle => null,
  };
}

int? _normalizeYesNoCorrect(String? raw) {
  final normalized = raw?.trim().toLowerCase() ?? '';
  if (normalized.isEmpty) return null;
  if (normalized.contains('nie') || normalized == 'no') return 1;
  if (normalized.contains('tak') || normalized == 'yes') return 2;
  return null;
}

int? _normalizeAbcCorrect(String? raw) {
  final normalized = raw?.trim().toUpperCase() ?? '';
  return switch (normalized) {
    'A' => 1,
    'B' => 2,
    'C' => 3,
    _ => null,
  };
}

_OptionVisualState _resolveOptionState({
  required int optionValue,
  required int? selectedValue,
  required int? correctValue,
  required AnswerMode mode,
}) {
  final int? effectiveSelected =
      (selectedValue == null || selectedValue == 0) ? null : selectedValue;
  if (effectiveSelected == null) {
    return _OptionVisualState.idle;
  }

  final bool isSelected = effectiveSelected == optionValue;
  if (mode == AnswerMode.exam) {
    return isSelected
        ? _OptionVisualState.examSelected
        : _OptionVisualState.idle;
  }

  final bool isCorrectOption =
      correctValue != null && correctValue == optionValue;
  if (isSelected) {
    return isCorrectOption
        ? _OptionVisualState.studyCorrectSelected
        : _OptionVisualState.studyWrongSelected;
  }

  // Jeśli użytkownik wybrał błędną opcję, obrysuj poprawną na zielono.
  final bool userPickedWrong =
      correctValue != null && effectiveSelected != correctValue;
  if (userPickedWrong && isCorrectOption) {
    return _OptionVisualState.studyCorrectRevealed;
  }

  return _OptionVisualState.idle;
}

Future<void> _triggerAnswerHaptic({
  required int optionValue,
  required int? correctValue,
  required AnswerMode mode,
  required bool enableHaptics,
}) async {
  if (!enableHaptics) return;
  if (mode == AnswerMode.exam || correctValue == null) {
    await HapticService.lightImpact();
    return;
  }
  if (optionValue == correctValue) {
    await HapticService.mediumImpact();
  } else {
    await HapticService.heavyImpact();
  }
}

/// Dwa ergonomiczne przyciski „Nie” (`1`) oraz „Tak” (`2`) w odstępie `16px`,
/// o wysokości `64px` i zaokrągleniu `18px`.
class YesNoAnswerBar extends StatelessWidget {
  final int? selectedValue;
  final String? correctAnswer;
  final AnswerMode mode;
  final ValueChanged<int> onSelected;
  final bool enableHaptics;
  final bool enabled;
  final bool? showKeyboardHints;

  const YesNoAnswerBar({
    super.key,
    required this.selectedValue,
    this.correctAnswer,
    this.mode = AnswerMode.study,
    required this.onSelected,
    this.enableHaptics = true,
    this.enabled = true,
    this.showKeyboardHints,
  });

  _OptionStyleSpec _styleForOption(
    _OptionVisualState state,
    AppColorExtension colors,
    bool isDark,
  ) {
    return switch (state) {
      _OptionVisualState.studyCorrectSelected => _OptionStyleSpec(
          state: state,
          backgroundColor: colors.success,
          borderColor: colors.success,
          borderWidth: 2.0,
          contentColor: Colors.white,
        ),
      _OptionVisualState.studyWrongSelected => _OptionStyleSpec(
          state: state,
          backgroundColor: colors.error,
          borderColor: colors.error,
          borderWidth: 2.0,
          contentColor: Colors.white,
        ),
      _OptionVisualState.studyCorrectRevealed => _OptionStyleSpec(
          state: state,
          backgroundColor: colors.successSurface,
          borderColor: colors.success,
          borderWidth: 2.0,
          contentColor: isDark ? colors.success : const Color(0xFF047857),
        ),
      _OptionVisualState.examSelected => _OptionStyleSpec(
          state: state,
          backgroundColor: colors.primary,
          borderColor: colors.primary,
          borderWidth: 2.0,
          contentColor: Colors.white,
        ),
      _OptionVisualState.idle => _OptionStyleSpec(
          state: state,
          backgroundColor: isDark ? colors.card : AppColors.lightCard,
          borderColor:
              isDark ? AppColors.darkBorderStrong : AppColors.lightBorderStrong,
          borderWidth: 1.5,
          hoverBackgroundColor: enabled
              ? (isDark
                  ? colors.primary.withValues(alpha: 0.14)
                  : AppColors.lightSurfaceHover)
              : null,
          hoverBorderColor: enabled ? AppColors.primary : null,
          contentColor: colors.textPrimary,
        ),
    };
  }

  Widget _buildOption({
    required BuildContext context,
    required int optionValue,
    required String label,
    required IconData defaultIcon,
    required int? correctValue,
    required AppColorExtension colors,
    required bool isDark,
  }) {
    final visualState = _resolveOptionState(
      optionValue: optionValue,
      selectedValue: selectedValue,
      correctValue: correctValue,
      mode: mode,
    );
    final spec = _styleForOption(visualState, colors, isDark);

    final IconData effectiveIcon = switch (visualState) {
      _OptionVisualState.studyCorrectSelected ||
      _OptionVisualState.studyCorrectRevealed =>
        CupertinoIcons.checkmark_circle_fill,
      _OptionVisualState.studyWrongSelected =>
        CupertinoIcons.xmark_circle_fill,
      _ => defaultIcon,
    };

    final bool isSelected = _isOptionSelected(visualState);
    final String? statusValue = _semanticStatusValue(visualState);
    final bool showHintBadge = showKeyboardHints ??
        (MediaQuery.sizeOf(context).width >=
            ExamKeyboardShortcutsController.wideScreenBreakpoint);
    final String keyHint = optionValue == 2 ? 'T' : 'N';
    final bool invertedBadge = visualState == _OptionVisualState.examSelected ||
        visualState == _OptionVisualState.studyCorrectSelected ||
        visualState == _OptionVisualState.studyWrongSelected;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: AppCard(
        key: ValueKey('yes_no_option_$optionValue'),
        borderRadius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        backgroundColor: spec.backgroundColor,
        borderColor: spec.borderColor,
        borderWidth: spec.borderWidth,
        hoverBackgroundColor: spec.hoverBackgroundColor,
        hoverBorderColor: spec.hoverBorderColor,
        hoverBorderWidth: spec.hoverBorderColor != null ? 1.5 : null,
        enableHaptics: false,
        semanticButton: true,
        semanticSelected: isSelected,
        semanticEnabled: enabled,
        semanticLabel: label,
        semanticValue: statusValue,
        excludeChildSemantics: true,
        onTap: enabled
            ? () {
                _triggerAnswerHaptic(
                  optionValue: optionValue,
                  correctValue: correctValue,
                  mode: mode,
                  enableHaptics: enableHaptics,
                );
                onSelected(optionValue);
              }
            : null,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              effectiveIcon,
              size: 20,
              color: spec.contentColor,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(
                  color: spec.contentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (showHintBadge) ...[
              const SizedBox(width: 8),
              KeyboardShortcutKeyBadge(
                key: Key('key_hint_$keyHint'),
                label: keyHint,
                inverted: invertedBadge,
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final int? correctValue = _normalizeYesNoCorrect(correctAnswer);

    return Row(
      children: [
        Expanded(
          child: _buildOption(
            context: context,
            optionValue: 1,
            label: T.t('Nie'),
            defaultIcon: CupertinoIcons.xmark,
            correctValue: correctValue,
            colors: colors,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildOption(
            context: context,
            optionValue: 2,
            label: T.t('Tak'),
            defaultIcon: CupertinoIcons.checkmark,
            correctValue: correctValue,
            colors: colors,
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

/// Trzy osobne karty odpowiedzi A/B/C oparte na [AppCard] z okrągłą odznaką litery
/// po lewej stronie oraz obsługą trybu nauki i trybu egzaminu.
class AbcAnswerList extends StatelessWidget {
  static const List<String> _letters = <String>['A', 'B', 'C'];

  final List<String> options;
  final int? selectedValue;
  final String? correctAnswer;
  final AnswerMode mode;
  final ValueChanged<int> onSelected;
  final bool enableHaptics;
  final bool enabled;
  final bool? showKeyboardHints;

  const AbcAnswerList({
    super.key,
    required this.options,
    required this.selectedValue,
    this.correctAnswer,
    this.mode = AnswerMode.study,
    required this.onSelected,
    this.enableHaptics = true,
    this.enabled = true,
    this.showKeyboardHints,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int? correctValue = _normalizeAbcCorrect(correctAnswer);
    final bool showHintBadge = showKeyboardHints ??
        (MediaQuery.sizeOf(context).width >=
            ExamKeyboardShortcutsController.wideScreenBreakpoint);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < options.length && i < _letters.length; i++)
          _AbcAnswerCard(
            key: ValueKey('abc_option_${i + 1}'),
            letter: _letters[i],
            text: options[i],
            visualState: _resolveOptionState(
              optionValue: i + 1,
              selectedValue: selectedValue,
              correctValue: correctValue,
              mode: mode,
            ),
            colors: colors,
            showHintBadge: showHintBadge,
            onTap: enabled
                ? () {
                    final optionValue = i + 1;
                    _triggerAnswerHaptic(
                      optionValue: optionValue,
                      correctValue: correctValue,
                      mode: mode,
                      enableHaptics: enableHaptics,
                    );
                    onSelected(optionValue);
                  }
                : null,
          ),
      ],
    );
  }
}

class _AbcAnswerCard extends StatelessWidget {
  final String letter;
  final String text;
  final _OptionVisualState visualState;
  final AppColorExtension colors;
  final bool showHintBadge;
  final VoidCallback? onTap;

  const _AbcAnswerCard({
    super.key,
    required this.letter,
    required this.text,
    required this.visualState,
    required this.colors,
    this.showHintBadge = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isInteractive = onTap != null;
    final Color cardBg;
    final Color borderColor;
    final double borderWidth;
    final Color? hoverBg;
    final Color? hoverBorder;
    final Color badgeBg;
    final Color badgeBorder;
    final Color badgeText;
    final IconData? trailingIcon;
    final Color? trailingColor;

    switch (visualState) {
      case _OptionVisualState.studyCorrectSelected:
        cardBg = colors.successSurface;
        borderColor = colors.success;
        borderWidth = 2.0;
        hoverBg = null;
        hoverBorder = null;
        badgeBg = colors.success;
        badgeBorder = colors.success;
        badgeText = Colors.white;
        trailingIcon = CupertinoIcons.checkmark_circle_fill;
        trailingColor = isDark ? colors.success : const Color(0xFF047857);
      case _OptionVisualState.studyWrongSelected:
        cardBg = colors.errorSurface;
        borderColor = colors.error;
        borderWidth = 2.0;
        hoverBg = null;
        hoverBorder = null;
        badgeBg = colors.error;
        badgeBorder = colors.error;
        badgeText = Colors.white;
        trailingIcon = CupertinoIcons.xmark_circle_fill;
        trailingColor = isDark ? colors.error : const Color(0xFFB91C1C);
      case _OptionVisualState.studyCorrectRevealed:
        cardBg = colors.successSurface;
        borderColor = colors.success;
        borderWidth = 2.0;
        hoverBg = null;
        hoverBorder = null;
        badgeBg = colors.success;
        badgeBorder = colors.success;
        badgeText = Colors.white;
        trailingIcon = CupertinoIcons.checkmark_circle_fill;
        trailingColor = isDark ? colors.success : const Color(0xFF047857);
      case _OptionVisualState.examSelected:
        cardBg = isDark
            ? colors.primary.withValues(alpha: 0.16)
            : AppColors.lightSurfaceHover;
        borderColor = colors.primary;
        borderWidth = 2.0;
        hoverBg = null;
        hoverBorder = null;
        badgeBg = colors.primary;
        badgeBorder = colors.primary;
        badgeText = Colors.white;
        trailingIcon = CupertinoIcons.checkmark_circle_fill;
        trailingColor = colors.primary;
      case _OptionVisualState.idle:
        cardBg = isDark ? colors.card : AppColors.lightCard;
        borderColor =
            isDark ? AppColors.darkBorderStrong : AppColors.lightBorderStrong;
        borderWidth = 1.5;
        hoverBg = isInteractive
            ? (isDark
                ? colors.primary.withValues(alpha: 0.14)
                : AppColors.lightSurfaceHover)
            : null;
        hoverBorder = isInteractive ? AppColors.primary : null;
        badgeBg = colors.surfaceElevated;
        badgeBorder =
            isDark ? AppColors.darkBorderStrong : AppColors.lightBorderStrong;
        badgeText = isDark ? colors.textPrimary : AppColors.lightTextPrimary;
        trailingIcon = null;
        trailingColor = null;
    }

    final bool isSelected = _isOptionSelected(visualState);
    final String? statusValue = _semanticStatusValue(visualState);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderRadius: 18,
      backgroundColor: cardBg,
      borderColor: borderColor,
      borderWidth: borderWidth,
      hoverBackgroundColor: hoverBg,
      hoverBorderColor: hoverBorder,
      hoverBorderWidth: hoverBorder != null ? 1.5 : null,
      enableHaptics: false,
      semanticButton: true,
      semanticSelected: isSelected,
      semanticEnabled: onTap != null,
      semanticLabel: '$letter. $text',
      semanticValue: statusValue,
      excludeChildSemantics: true,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
                border: Border.all(color: badgeBorder, width: 1),
              ),
              child: Center(
                child: Text(
                  letter,
                  style: AppTypography.labelLarge.copyWith(
                    color: badgeText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyLarge.copyWith(
                color: colors.textPrimary,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ),
          if (showHintBadge && trailingIcon == null) ...[
            const SizedBox(width: 8),
            KeyboardShortcutKeyBadge(
              key: Key('key_hint_$letter'),
              label: letter,
            ),
          ],
          if (trailingIcon != null) ...[
            const SizedBox(width: 10),
            Icon(
              trailingIcon,
              size: 22,
              color: trailingColor,
            ),
          ],
        ],
      ),
    );
  }
}

