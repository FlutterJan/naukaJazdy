import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';

/// Wariant wizualny przycisku [PrimaryButton] w systemie Daylight Precision 2026.
enum PrimaryButtonVariant {
  /// Główny przycisk akcji w kolorze marki (`#2563EB` -> `#1D4ED8`).
  primary,

  /// Drugoplanowy przycisk powierzchniowy z wyraźnym obramowaniem w trybie jasnym i ciemnym.
  secondary,

  /// Miękki przycisk tonowany (`#EFF6FF` z tekstem `#1D4ED8` w Light Mode).
  tonal,

  /// Przycisk akcji destrukcyjnej (`AppColors.error`).
  destructive,
}

@immutable
class _ButtonPalette {
  final Color background;
  final Color hoverBackground;
  final Color foreground;
  final Color border;
  final List<BoxShadow>? shadows;

  const _ButtonPalette({
    required this.background,
    required this.hoverBackground,
    required this.foreground,
    required this.border,
    this.shadows,
  });
}

/// Główny reużywalny przycisk akcji systemu Daylight Precision 2026.
///
/// Obsługuje pełne stany `hover`, `active` (skala `0.98`), `disabled`, `focus`
/// (pierścień fokusu dla nawigacji klawiaturą na desktopie), stan ładowania
/// [isLoading], opcjonalne ikony oraz flagę dostępności `reduceMotion`.
class PrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final PrimaryButtonVariant variant;
  final bool isLoading;
  final bool fullWidth;
  final bool enableHaptics;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = PrimaryButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = false,
    this.enableHaptics = true,
    this.borderRadius = 14.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _isHovered = false;
  bool _isPressed = false;
  bool _isFocused = false;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  void _handleTap() {
    if (!_isEnabled) return;
    _setPressed(false);
    if (widget.enableHaptics) {
      HapticService.lightImpact();
    }
    widget.onPressed?.call();
  }

  void _setHovered(bool value) {
    if (_isHovered == value || !mounted) return;
    setState(() => _isHovered = value);
  }

  void _setPressed(bool value) {
    if (_isPressed == value || !mounted) return;
    setState(() => _isPressed = value);
  }

  void _setFocused(bool value) {
    if (_isFocused == value || !mounted) return;
    setState(() => _isFocused = value);
  }

  _ButtonPalette _resolvePalette(AppColorExtension colors, bool isDark) {
    if (!_isEnabled) {
      return _ButtonPalette(
        background: isDark
            ? AppColors.darkSurfaceElevated
            : AppColors.lightSurfaceElevated,
        hoverBackground: isDark
            ? AppColors.darkSurfaceElevated
            : AppColors.lightSurfaceElevated,
        foreground: colors.textSecondary,
        border: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        shadows: null,
      );
    }

    switch (widget.variant) {
      case PrimaryButtonVariant.primary:
        return _ButtonPalette(
          background: AppColors.primary,
          hoverBackground: AppColors.primaryHover,
          foreground: Colors.white,
          border: Colors.transparent,
          shadows: isDark
              ? null
              : <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primary.withValues(
                      alpha: _isHovered ? 0.28 : 0.20,
                    ),
                    blurRadius: _isHovered ? 16 : 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        );
      case PrimaryButtonVariant.secondary:
        return _ButtonPalette(
          background: isDark ? AppColors.darkCard : AppColors.lightCard,
          hoverBackground: isDark
              ? AppColors.darkSurfaceElevated
              : AppColors.lightSurfaceHover,
          foreground: colors.textPrimary,
          border: isDark
              ? AppColors.darkBorderStrong
              : (_isHovered
                  ? AppColors.primary.withValues(alpha: 0.45)
                  : AppColors.lightBorderStrong),
          shadows: isDark ? null : AppColors.lightCardShadows,
        );
      case PrimaryButtonVariant.tonal:
        return _ButtonPalette(
          background: isDark
              ? AppColors.primaryContainerDark
              : AppColors.lightSurfaceHover,
          hoverBackground: isDark
              ? AppColors.primary.withValues(alpha: 0.28)
              : AppColors.primaryContainerLight,
          foreground: isDark
              ? AppColors.onPrimaryContainerDark
              : AppColors.primaryHover,
          border: isDark
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.primaryContainerLight,
          shadows: null,
        );
      case PrimaryButtonVariant.destructive:
        return _ButtonPalette(
          background: AppColors.error,
          hoverBackground: const Color(0xFFDC2626),
          foreground: Colors.white,
          border: Colors.transparent,
          shadows: isDark
              ? null
              : <BoxShadow>[
                  BoxShadow(
                    color: AppColors.error.withValues(
                      alpha: _isHovered ? 0.26 : 0.18,
                    ),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 140);
    final _ButtonPalette palette = _resolvePalette(colors, isDark);
    final BorderRadius radius = BorderRadius.circular(widget.borderRadius);

    final Color currentBg =
        (_isEnabled && _isHovered) ? palette.hoverBackground : palette.background;

    final Widget labelContent = Row(
      mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: 17,
            height: 17,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(palette.foreground),
            ),
          ),
          const SizedBox(width: 10),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: palette.foreground),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.labelLarge.copyWith(
              color: palette.foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (!widget.isLoading && widget.trailingIcon != null) ...[
          const SizedBox(width: 8),
          Icon(widget.trailingIcon, size: 17, color: palette.foreground),
        ],
      ],
    );

    final Widget buttonSurface = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minWidth: 64, minHeight: 48),
      decoration: BoxDecoration(
        color: currentBg,
        borderRadius: radius,
        border: Border.all(
          color: _isFocused ? AppColors.primary : palette.border,
          width: _isFocused ? 2.0 : 1.0,
        ),
        boxShadow: <BoxShadow>[
          ...?palette.shadows,
          if (_isFocused)
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.28),
              blurRadius: 0,
              spreadRadius: 2.5,
            ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          borderRadius: radius,
          mouseCursor: _isEnabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onHover: _setHovered,
          onFocusChange: _setFocused,
          onTap: _isEnabled ? _handleTap : null,
          onTapDown: _isEnabled ? (_) => _setPressed(true) : null,
          onTapUp: _isEnabled ? (_) => _setPressed(false) : null,
          onTapCancel: _isEnabled ? () => _setPressed(false) : null,
          splashColor: palette.foreground.withValues(alpha: 0.12),
          highlightColor: palette.foreground.withValues(alpha: 0.06),
          child: Padding(
            padding: widget.padding,
            child: labelContent,
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.semanticLabel ?? widget.label,
      child: AnimatedScale(
        scale: (_isEnabled && _isPressed) ? 0.98 : 1.0,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: widget.fullWidth
            ? SizedBox(width: double.infinity, child: buttonSurface)
            : buttonSurface,
      ),
    );
  }
}
