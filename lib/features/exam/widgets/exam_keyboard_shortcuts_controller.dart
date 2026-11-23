import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';

/// Kontroler obsługi fizycznej klawiatury na laptopach i komputerach stacjonarnych
/// dla ekranów egzaminu WORD oraz nauki pytań.
///
/// Przechwytuje zdarzenia [KeyDownEvent] (ignorując powtórzenia klawiszy `KeyRepeatEvent`
/// oraz zdarzenia ze wciśniętym `Ctrl` / `Meta` / `Alt`) i mapuje je na akcje:
/// - Pytania **TAK / NIE**: `T`, `1`, `ArrowLeft` -> TAK (`2`); `N`, `2`, `ArrowRight` -> NIE (`1`).
/// - Pytania **A / B / C**: `A` / `1` -> A (`1`), `B` / `2` -> B (`2`), `C` / `3` -> C (`3`).
/// - `Space` / `Enter` -> przejście dalej z zabezpieczeniem `debounce` (`350 ms`).
/// - `I` (w trybie nauki) -> otwarcie / zamknięcie panelu *„✨ Zapytaj AI Instruktora”*.
/// - `R` (w trybie nauki) -> ponowne odtworzenie wideo.
/// - `H` -> podpowiedź / wyjaśnienie pytania.
class ExamKeyboardShortcutsController {
  /// Domyślny czas blokady między kolejnymi przejściami dalej (`Space` / `Enter`).
  static const Duration defaultAdvanceDebounce = Duration(milliseconds: 350);

  /// Próg szerokości ekranu (`>= 1024 px`), powyżej którego wyświetlane są badge klawiszy.
  static const double wideScreenBreakpoint = 1024.0;

  final Duration advanceDebounceDuration;

  bool isYesNo;
  bool canSelectAnswer;
  bool isStudyMode;
  ValueChanged<int> onSelectOption;
  VoidCallback? onAdvanceOrSubmit;
  VoidCallback? onToggleAiInstructor;
  VoidCallback? onReplayVideo;
  VoidCallback? onHintRequested;

  Timer? _advanceDebounceTimer;
  bool _isAdvanceDebounced = false;

  ExamKeyboardShortcutsController({
    required this.isYesNo,
    this.canSelectAnswer = true,
    this.isStudyMode = false,
    required this.onSelectOption,
    this.onAdvanceOrSubmit,
    this.onToggleAiInstructor,
    this.onReplayVideo,
    this.onHintRequested,
    this.advanceDebounceDuration = defaultAdvanceDebounce,
  });

  /// Czy akcja przejścia dalej jest aktualnie zablokowana przez okno debounce.
  bool get isAdvanceDebounced => _isAdvanceDebounced;

  /// Resetuje timer debounce (np. po ręcznej zmianie stanu testu).
  void resetAdvanceDebounce() {
    _advanceDebounceTimer?.cancel();
    _advanceDebounceTimer = null;
    _isAdvanceDebounced = false;
  }

  void dispose() {
    resetAdvanceDebounce();
  }

  /// Obsługuje pojedyncze zdarzenie klawiatury. Przetwarza wyłącznie [KeyDownEvent].
  KeyEventResult handleKeyEvent(
    KeyEvent event, {
    bool Function()? canHandle,
  }) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (canHandle != null && !canHandle()) {
      return KeyEventResult.ignored;
    }
    if (_hasSystemModifierPressed()) {
      return KeyEventResult.ignored;
    }

    final LogicalKeyboardKey key = event.logicalKey;

    if (isYesNo) {
      if (key == LogicalKeyboardKey.keyT ||
          key == LogicalKeyboardKey.digit1 ||
          key == LogicalKeyboardKey.numpad1 ||
          key == LogicalKeyboardKey.arrowLeft) {
        if (!canSelectAnswer) return KeyEventResult.ignored;
        onSelectOption(2);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyN ||
          key == LogicalKeyboardKey.digit2 ||
          key == LogicalKeyboardKey.numpad2 ||
          key == LogicalKeyboardKey.arrowRight) {
        if (!canSelectAnswer) return KeyEventResult.ignored;
        onSelectOption(1);
        return KeyEventResult.handled;
      }
    } else {
      if (key == LogicalKeyboardKey.keyA ||
          key == LogicalKeyboardKey.digit1 ||
          key == LogicalKeyboardKey.numpad1) {
        if (!canSelectAnswer) return KeyEventResult.ignored;
        onSelectOption(1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyB ||
          key == LogicalKeyboardKey.digit2 ||
          key == LogicalKeyboardKey.numpad2) {
        if (!canSelectAnswer) return KeyEventResult.ignored;
        onSelectOption(2);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyC ||
          key == LogicalKeyboardKey.digit3 ||
          key == LogicalKeyboardKey.numpad3) {
        if (!canSelectAnswer) return KeyEventResult.ignored;
        onSelectOption(3);
        return KeyEventResult.handled;
      }
    }

    if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (onAdvanceOrSubmit == null) {
        return KeyEventResult.ignored;
      }
      if (_isAdvanceDebounced) {
        return KeyEventResult.handled;
      }
      _startAdvanceDebounce();
      onAdvanceOrSubmit!.call();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyI &&
        isStudyMode &&
        onToggleAiInstructor != null) {
      onToggleAiInstructor!.call();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyR &&
        isStudyMode &&
        onReplayVideo != null) {
      onReplayVideo!.call();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyH && onHintRequested != null) {
      onHintRequested!.call();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _startAdvanceDebounce() {
    _advanceDebounceTimer?.cancel();
    if (advanceDebounceDuration <= Duration.zero) {
      _isAdvanceDebounced = false;
      return;
    }
    _isAdvanceDebounced = true;
    _advanceDebounceTimer = Timer(advanceDebounceDuration, () {
      _isAdvanceDebounced = false;
      _advanceDebounceTimer = null;
    });
  }

  bool _hasSystemModifierPressed() {
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    return keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed;
  }
}

/// Widżet nasłuchujący zdarzeń fizycznej klawiatury ([KeyDownEvent]) dla ekranów
/// egzaminu WORD oraz nauki pytań poprzez [ExamKeyboardShortcutsController].
class ExamKeyboardListener extends StatefulWidget {
  final bool isYesNo;
  final bool canSelectAnswer;
  final bool isStudyMode;
  final ValueChanged<int> onSelectOption;
  final VoidCallback? onAdvanceOrSubmit;
  final VoidCallback? onToggleAiInstructor;
  final VoidCallback? onReplayVideo;
  final VoidCallback? onHintRequested;
  final Duration advanceDebounceDuration;
  final bool autofocus;
  final FocusNode? focusNode;
  final ExamKeyboardShortcutsController? controller;
  final Widget child;

  const ExamKeyboardListener({
    super.key,
    required this.isYesNo,
    this.canSelectAnswer = true,
    this.isStudyMode = false,
    required this.onSelectOption,
    this.onAdvanceOrSubmit,
    this.onToggleAiInstructor,
    this.onReplayVideo,
    this.onHintRequested,
    this.advanceDebounceDuration =
        ExamKeyboardShortcutsController.defaultAdvanceDebounce,
    this.autofocus = true,
    this.focusNode,
    this.controller,
    required this.child,
  });

  @override
  State<ExamKeyboardListener> createState() => _ExamKeyboardListenerState();
}

class _ExamKeyboardListenerState extends State<ExamKeyboardListener> {
  FocusNode? _internalFocusNode;
  ExamKeyboardShortcutsController? _internalController;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ??
      (_internalFocusNode ??= FocusNode(
        debugLabel: 'exam_keyboard_listener_focus',
      ));

  ExamKeyboardShortcutsController get _effectiveController =>
      widget.controller ??
      (_internalController ??= ExamKeyboardShortcutsController(
        isYesNo: widget.isYesNo,
        canSelectAnswer: widget.canSelectAnswer,
        isStudyMode: widget.isStudyMode,
        onSelectOption: widget.onSelectOption,
        onAdvanceOrSubmit: widget.onAdvanceOrSubmit,
        onToggleAiInstructor: widget.onToggleAiInstructor,
        onReplayVideo: widget.onReplayVideo,
        onHintRequested: widget.onHintRequested,
        advanceDebounceDuration: widget.advanceDebounceDuration,
      ));

  @override
  void didUpdateWidget(covariant ExamKeyboardListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controller = _effectiveController;
    controller
      ..isYesNo = widget.isYesNo
      ..canSelectAnswer = widget.canSelectAnswer
      ..isStudyMode = widget.isStudyMode
      ..onSelectOption = widget.onSelectOption
      ..onAdvanceOrSubmit = widget.onAdvanceOrSubmit
      ..onToggleAiInstructor = widget.onToggleAiInstructor
      ..onReplayVideo = widget.onReplayVideo
      ..onHintRequested = widget.onHintRequested;
  }

  @override
  void dispose() {
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  bool _canHandleShortcut() {
    if (!mounted) return false;
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return false;
    }
    final FocusNode? primary = FocusManager.instance.primaryFocus;
    if (primary?.context?.widget is EditableText) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _effectiveFocusNode,
      autofocus: widget.autofocus,
      onKeyEvent: (FocusNode node, KeyEvent event) {
        return _effectiveController.handleKeyEvent(
          event,
          canHandle: _canHandleShortcut,
        );
      },
      child: widget.child,
    );
  }
}

/// Dyskretny badge klawisza (np. `[T]`, `[N]`, `[A]`, `[B]`, `[C]`, `[Spacja ➔]`)
/// wyświetlany na szerokich ekranach (`>= 1024 px`).
class KeyboardShortcutKeyBadge extends StatelessWidget {
  final String label;
  final bool inverted;

  const KeyboardShortcutKeyBadge({
    super.key,
    required this.label,
    this.inverted = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = inverted
        ? Colors.white.withValues(alpha: 0.22)
        : (isDark ? colors.surfaceElevated : AppColors.lightSurfaceElevated);
    final Color borderColor = inverted
        ? Colors.white.withValues(alpha: 0.40)
        : (isDark ? AppColors.darkBorderStrong : AppColors.lightBorderStrong);
    final Color bottomLipColor = inverted
        ? Colors.white.withValues(alpha: 0.52)
        : (isDark ? AppColors.darkBorderStrong : AppColors.lightBorderStrong);
    final Color textColor = inverted
        ? Colors.white
        : (isDark ? colors.textPrimary : AppColors.lightTextPrimary);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bottomLipColor,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Text(
            '[$label]',
            style: AppTypography.labelSmall.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }
}
