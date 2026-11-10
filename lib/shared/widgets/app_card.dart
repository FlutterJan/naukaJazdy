import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';

/// Reużywalna karta UI klasy premium z zaokrągleniem `20px`, subtelną ramką `1px`,
/// miękkim cieniem i sprężystym efektem wciśnięcia (`AnimatedScale` -> `0.98`).
class AppCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final double borderRadius;
  final Gradient? gradient;
  final List<BoxShadow>? boxShadow;
  final bool showShadow;
  final bool enableHaptics;
  final double pressedScale;
  final Clip clipBehavior;
  final bool? semanticButton;
  final bool? semanticSelected;
  final bool semanticEnabled;
  final String? semanticLabel;
  final String? semanticValue;
  final String? semanticHint;
  final bool excludeChildSemantics;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.borderRadius = 20.0,
    this.gradient,
    this.boxShadow,
    this.showShadow = true,
    this.enableHaptics = true,
    this.pressedScale = 0.98,
    this.clipBehavior = Clip.antiAlias,
    this.semanticButton,
    this.semanticSelected,
    this.semanticEnabled = true,
    this.semanticLabel,
    this.semanticValue,
    this.semanticHint,
    this.excludeChildSemantics = false,
  });

  /// Domyślny miękki cień kart design systemu (`blurRadius: 16`, `offset: (0, 4)`, `opacity: 0.04`).
  static List<BoxShadow> get defaultShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  static const Duration _scaleDuration = Duration(milliseconds: 120);
  bool _isPressed = false;

  bool get _isInteractive => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool pressed) {
    if (_isPressed == pressed || !mounted) return;
    setState(() {
      _isPressed = pressed;
    });
  }

  void _handleTap() {
    _setPressed(false);
    if (widget.enableHaptics) {
      HapticService.lightImpact();
    }
    widget.onTap?.call();
  }

  void _handleLongPress() {
    _setPressed(false);
    if (widget.enableHaptics) {
      HapticService.mediumImpact();
    }
    widget.onLongPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radius = BorderRadius.circular(widget.borderRadius);
    final effectiveBackground = widget.backgroundColor ?? colors.card;
    final effectiveBorderColor = widget.borderColor ?? colors.border;
    final effectiveShadows =
        widget.showShadow ? (widget.boxShadow ?? AppCard.defaultShadow) : null;

    Widget content = Padding(
      padding: widget.padding,
      child: widget.child,
    );

    if (_isInteractive) {
      content = InkWell(
        borderRadius: radius,
        onTap: widget.onTap != null ? _handleTap : null,
        onLongPress: widget.onLongPress != null ? _handleLongPress : null,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: content,
      );
    }

    final Widget cardBody = Container(
      decoration: BoxDecoration(
        color: widget.gradient == null ? effectiveBackground : null,
        gradient: widget.gradient,
        borderRadius: radius,
        boxShadow: effectiveShadows,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: effectiveBorderColor,
          width: widget.borderWidth,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: widget.clipBehavior,
        child: content,
      ),
    );

    return Semantics(
      container: true,
      button: widget.semanticButton ?? _isInteractive,
      enabled: _isInteractive ? widget.semanticEnabled : null,
      selected: widget.semanticSelected,
      label: widget.semanticLabel,
      value: widget.semanticValue,
      hint: widget.semanticHint,
      excludeSemantics: widget.excludeChildSemantics,
      child: Padding(
        padding: widget.margin,
        child: AnimatedScale(
          scale: (_isInteractive && _isPressed) ? widget.pressedScale : 1.0,
          duration: _scaleDuration,
          curve: Curves.easeOutCubic,
          child: cardBody,
        ),
      ),
    );
  }
}

