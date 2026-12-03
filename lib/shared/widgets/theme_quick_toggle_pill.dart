import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Szybki przełącznik motywu `Jasny ↔ Ciemny OLED` jednym kliknięciem.
///
/// Odczytuje stan z [appSettingsProvider], przełącza pomiędzy [ThemeMode.light]
/// a [ThemeMode.dark], utrwala wybór w `SharedPreferences` i wyzwala lekki
/// impuls haptyczny [HapticService.selectionClick].
class ThemeQuickTogglePill extends ConsumerStatefulWidget {
  /// Opcjonalne wyświetlenie krótkiej etykiety tekstowej obok ikony.
  final bool showLabel;

  const ThemeQuickTogglePill({
    super.key = const Key('theme_quick_toggle_pill'),
    this.showLabel = false,
  });

  @override
  ConsumerState<ThemeQuickTogglePill> createState() =>
      _ThemeQuickTogglePillState();
}

class _ThemeQuickTogglePillState extends ConsumerState<ThemeQuickTogglePill> {
  bool _isHovered = false;
  bool _isFocused = false;
  bool _isPressed = false;

  Future<void> _toggleTheme(bool currentlyDark) async {
    unawaited(HapticService.selectionClick());
    final ThemeMode nextMode =
        currentlyDark ? ThemeMode.light : ThemeMode.dark;
    await ref.read(appSettingsProvider.notifier).setThemeMode(nextMode);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode = ref.watch(
      appSettingsProvider.select((s) => s.themeMode),
    );
    final colors = context.appColors;
    final bool isDark = switch (themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => Theme.of(context).brightness == Brightness.dark,
    };

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final String tooltipMessage = T.t('Przełącz motyw jasny / ciemny');
    final IconData iconData =
        isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded;
    final Color iconColor = isDark ? AppColors.secondary : AppColors.warning;

    final Color backgroundColor = _isPressed
        ? colors.surfaceElevated
        : _isHovered
            ? (isDark ? colors.surfaceElevated : AppColors.lightSurfaceHover)
            : colors.card;

    final Color borderColor = _isFocused
        ? colors.primary
        : _isHovered
            ? (isDark ? AppColors.darkBorderStrong : AppColors.lightBorderStrong)
            : colors.border;

    return Semantics(
      container: true,
      button: true,
      toggled: isDark,
      label: tooltipMessage,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltipMessage,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _toggleTheme(isDark),
              onFocusChange: (focused) => setState(() => _isFocused = focused),
              onHighlightChanged: (pressed) =>
                  setState(() => _isPressed = pressed),
              borderRadius: BorderRadius.circular(999),
              focusColor: colors.primary.withValues(alpha: 0.14),
              hoverColor: Colors.transparent,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Center(
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: AnimatedContainer(
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    constraints: const BoxConstraints(minHeight: 32, minWidth: 36),
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.showLabel ? 11 : 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: backgroundColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: borderColor,
                        width: _isFocused ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedSwitcher(
                          duration: animDuration,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeOutCubic,
                          child: Icon(
                            iconData,
                            key: ValueKey<bool>(isDark),
                            size: 16,
                            color: iconColor,
                          ),
                        ),
                        if (widget.showLabel) ...[
                          const SizedBox(width: 6),
                          Text(
                            isDark ? T.t('Ciemny') : T.t('Jasny'),
                            style: AppTypography.labelMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
