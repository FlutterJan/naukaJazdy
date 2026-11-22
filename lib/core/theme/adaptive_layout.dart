import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wspólne punkty przełamania i helpery responsywne dla telefonów, tabletów
/// (`shortestSide >= 600`), trybu iPad Split View oraz ekranów desktopowych.
abstract final class AdaptiveLayout {
  static const double tabletShortestSide = 600.0;
  static const double twoColumnMinWidth = 760.0;
  static const double expandedRailMinWidth = 840.0;
  static const double maxWorkstationWidth = 1240.0;
  static const double maxCompactContentWidth = 600.0;

  /// Wyznacza dozwolone orientacje ekranu na podstawie rozmiaru logicznego wyświetlacza:
  /// - Tablety / iPad (`shortestSide >= 600`) oraz desktop -> wszystkie 4 orientacje.
  /// - Smartfony (`shortestSide < 600`) -> orientacja pionowa.
  static List<DeviceOrientation> preferredOrientationsForDisplaySize(
    Size logicalDisplaySize,
  ) {
    if (logicalDisplaySize == Size.zero ||
        logicalDisplaySize.shortestSide >= tabletShortestSide) {
      return DeviceOrientation.values;
    }
    return const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ];
  }

  /// Zwraca `true`, gdy ekran lub okno aplikacji ma rozmiar tabletowy (`shortestSide >= 600`).
  static bool isTabletWindow(BuildContext context) {
    return MediaQuery.sizeOf(context).shortestSide >= tabletShortestSide;
  }

  /// Zwraca `true`, gdy w oknie o rozmiarze tabletowym w poziomie jest dość miejsca
  /// na dwukolumnowy układ stanowiska WORD (`exam`/`learn`): wideo po lewej, treść po prawej.
  static bool useTwoColumnQuestionLayout(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    final Size windowSize = MediaQuery.sizeOf(context);
    return windowSize.shortestSide >= tabletShortestSide &&
        constraints.maxWidth > constraints.maxHeight &&
        constraints.maxWidth >= twoColumnMinWidth;
  }

  /// Zwraca `true`, gdy szerokość okna pozwala na boczny `NavigationRail`
  /// zamiast dolnego paska `NavigationBar` (Material 3 expanded >= 840 dp).
  static bool useNavigationRail(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    return MediaQuery.sizeOf(context).shortestSide >= tabletShortestSide &&
        constraints.maxWidth >= expandedRailMinWidth;
  }

  /// Ogranicza szerokość jednokolumnowej treści na większych ekranach.
  static double compactContentWidth(double availableWidth) {
    return availableWidth > maxCompactContentWidth
        ? maxCompactContentWidth
        : availableWidth;
  }
}

/// Globalna obsługa skrótów klawiaturowych (iPadOS / macOS) dla ekranów pytań:
/// - `T` / `N`: Tak / Nie (dla pytań podstawowych)
/// - `1` / `2` / `3`: Odpowiedzi A / B / C (dla pytań specjalistycznych)
/// - `Enter` / `Spacja`: zatwierdzenie lub przejście do następnego pytania
/// - `H`: podpowiedź / wyjaśnienie (w trybie nauki / treningowym)
class QuestionKeyboardShortcuts extends StatefulWidget {
  final bool isYesNo;
  final bool canSelectAnswer;
  final ValueChanged<int> onSelectOption;
  final VoidCallback? onAdvanceOrSubmit;
  final VoidCallback? onHintRequested;
  final Widget child;

  const QuestionKeyboardShortcuts({
    super.key,
    required this.isYesNo,
    this.canSelectAnswer = true,
    required this.onSelectOption,
    this.onAdvanceOrSubmit,
    this.onHintRequested,
    required this.child,
  });

  @override
  State<QuestionKeyboardShortcuts> createState() =>
      _QuestionKeyboardShortcutsState();
}

class _QuestionKeyboardShortcutsState extends State<QuestionKeyboardShortcuts> {
  final FocusNode _focusNode = FocusNode(
    debugLabel: 'question_keyboard_shortcuts_focus',
  );

  @override
  void dispose() {
    _focusNode.dispose();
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

  void _handleYesNoKey(int value) {
    if (!_canHandleShortcut() || !widget.canSelectAnswer || !widget.isYesNo) {
      return;
    }
    widget.onSelectOption(value);
  }

  void _handleAbcKey(int value) {
    if (!_canHandleShortcut() || !widget.canSelectAnswer || widget.isYesNo) {
      return;
    }
    widget.onSelectOption(value);
  }

  void _handleAdvance() {
    if (!_canHandleShortcut()) return;
    widget.onAdvanceOrSubmit?.call();
  }

  void _handleHint() {
    if (!_canHandleShortcut()) return;
    widget.onHintRequested?.call();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyT, includeRepeats: false):
            () => _handleYesNoKey(2),
        const SingleActivator(LogicalKeyboardKey.keyN, includeRepeats: false):
            () => _handleYesNoKey(1),
        const SingleActivator(LogicalKeyboardKey.digit1, includeRepeats: false):
            () => _handleAbcKey(1),
        const SingleActivator(LogicalKeyboardKey.numpad1, includeRepeats: false):
            () => _handleAbcKey(1),
        const SingleActivator(LogicalKeyboardKey.digit2, includeRepeats: false):
            () => _handleAbcKey(2),
        const SingleActivator(LogicalKeyboardKey.numpad2, includeRepeats: false):
            () => _handleAbcKey(2),
        const SingleActivator(LogicalKeyboardKey.digit3, includeRepeats: false):
            () => _handleAbcKey(3),
        const SingleActivator(LogicalKeyboardKey.numpad3, includeRepeats: false):
            () => _handleAbcKey(3),
        const SingleActivator(LogicalKeyboardKey.enter, includeRepeats: false):
            _handleAdvance,
        const SingleActivator(
          LogicalKeyboardKey.numpadEnter,
          includeRepeats: false,
        ): _handleAdvance,
        const SingleActivator(LogicalKeyboardKey.space, includeRepeats: false):
            _handleAdvance,
        const SingleActivator(LogicalKeyboardKey.keyH, includeRepeats: false):
            _handleHint,
      },
      child: Focus(
        focusNode: _focusNode,
        autofocus: true,
        child: widget.child,
      ),
    );
  }
}

/// Dyskretna legenda skrótów klawiaturowych prezentowana w trybie poziomym na tabletach/desktopie.
class KeyboardShortcutsStrip extends StatelessWidget {
  final bool isYesNo;
  final bool showHintShortcut;

  const KeyboardShortcutsStrip({
    super.key,
    required this.isYesNo,
    this.showHintShortcut = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      key: const Key('keyboard_shortcuts_strip'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.keyboard_rounded,
                size: 14,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                T.t('Skróty:'),
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (isYesNo)
            _ShortcutItem(keyCap: 'T / 1 / ←  |  N / 2 / →', label: T.t('Tak / Nie'))
          else
            _ShortcutItem(keyCap: 'A / B / C (1–3)', label: T.t('Odpowiedzi A/B/C')),
          if (showHintShortcut) ...[
            _ShortcutItem(keyCap: 'I', label: T.t('AI Instruktor')),
            _ShortcutItem(keyCap: 'R', label: T.t('Powtórz wideo')),
          ],
          _ShortcutItem(
            keyCap: 'Enter / ${T.t('Spacja')}',
            label: T.t('Dalej'),
          ),
        ],
      ),
    );
  }
}

class _ShortcutItem extends StatelessWidget {
  final String keyCap;
  final String label;

  const _ShortcutItem({
    required this.keyCap,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        '$keyCap · $label',
        style: AppTypography.labelSmall.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

