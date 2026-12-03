import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';

/// Reużywalna karta UI klasy premium z zaokrągleniem `20px`, subtelną ramką `1px`,
/// miękkim cieniem i sprężystym efektem wciśnięcia (`SpringSimulation` + `Transform.scale` -> `0.98`).
class AppCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final Color? hoverBackgroundColor;
  final Color? hoverBorderColor;
  final double? hoverBorderWidth;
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
    this.hoverBackgroundColor,
    this.hoverBorderColor,
    this.hoverBorderWidth,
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

  /// Domyślny wielowarstwowy cień Daylight Precision dla kart design systemu.
  static List<BoxShadow> get defaultShadow => AppColors.lightCardShadows;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> with SingleTickerProviderStateMixin {
  static final SpringDescription _pressSpring =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 520.0,
    ratio: 1.0,
  );

  late final AnimationController _scaleController;
  bool _isPressed = false;
  bool _isHovered = false;
  bool _disableAnimations = false;
  double _targetScale = 1.0;

  bool get _isInteractive => widget.onTap != null || widget.onLongPress != null;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    )..addStatusListener(_handleScaleStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_disableAnimations != disableAnimations) {
      _disableAnimations = disableAnimations;
      if (_disableAnimations &&
          (_scaleController.isAnimating || _scaleController.value != 1.0)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _disableAnimations) {
            _targetScale = 1.0;
            _scaleController.value = 1.0;
          }
        });
      }
    }
  }

  @override
  void didUpdateWidget(covariant AppCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isInteractive &&
        (_isPressed ||
            _isHovered ||
            _scaleController.isAnimating ||
            _scaleController.value != 1.0)) {
      _isPressed = false;
      _isHovered = false;
      _targetScale = 1.0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isInteractive) {
          _scaleController.value = 1.0;
        }
      });
    }
  }

  @override
  void dispose() {
    _scaleController.removeStatusListener(_handleScaleStatus);
    _scaleController.dispose();
    super.dispose();
  }

  void _handleScaleStatus(AnimationStatus status) {
    if (mounted &&
        status == AnimationStatus.completed &&
        !_scaleController.isAnimating) {
      setState(() {});
    }
  }

  void _setPressed(bool pressed) {
    if (_isPressed == pressed || !mounted) return;
    _isPressed = pressed;
    if (_disableAnimations || !_isInteractive) {
      _targetScale = 1.0;
      if (_scaleController.isAnimating || _scaleController.value != 1.0) {
        _scaleController.value = 1.0;
      }
      return;
    }
    final double targetScale = pressed ? widget.pressedScale : 1.0;
    _targetScale = targetScale;
    final double currentScale = _scaleController.value;
    if ((currentScale - targetScale).abs() < 1e-4) {
      _scaleController.value = targetScale;
      return;
    }
    _scaleController.animateWith(
      SpringSimulation(
        _pressSpring,
        currentScale,
        targetScale,
        0.0,
      ),
    );
  }

  void _setHovered(bool hovered) {
    if (_isHovered == hovered || !mounted) return;
    setState(() {
      _isHovered = hovered;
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
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(widget.borderRadius);
    final effectiveBackground =
        (_isInteractive && _isHovered && widget.hoverBackgroundColor != null)
            ? widget.hoverBackgroundColor!
            : (widget.backgroundColor ?? colors.card);
    final Color baseBorderColor = widget.borderColor ?? colors.border;
    final Color effectiveBorderColor = (_isInteractive && _isHovered)
        ? (widget.hoverBorderColor ??
            (!isDark
                ? (Color.lerp(baseBorderColor, colors.primary, 0.32) ??
                    baseBorderColor)
                : baseBorderColor))
        : baseBorderColor;
    final double effectiveBorderWidth =
        (_isInteractive && _isHovered && widget.hoverBorderWidth != null)
            ? widget.hoverBorderWidth!
            : widget.borderWidth;
    final List<BoxShadow>? effectiveShadows = !widget.showShadow
        ? null
        : (widget.boxShadow ??
            (isDark
                ? <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : (_isInteractive && _isHovered
                    ? AppColors.lightHeroShadows
                    : AppCard.defaultShadow)));

    Widget content = Padding(
      padding: widget.padding,
      child: widget.child,
    );

    if (_isInteractive) {
      content = MouseRegion(
        onEnter: (_) => _setHovered(true),
        onExit: (_) => _setHovered(false),
        child: InkWell(
          borderRadius: radius,
          hoverColor: widget.hoverBackgroundColor != null
              ? Colors.transparent
              : (isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : AppColors.lightSurfaceHover.withValues(alpha: 0.45)),
          splashColor: colors.primary.withValues(alpha: 0.08),
          highlightColor: colors.primary.withValues(alpha: 0.04),
          onTap: widget.onTap != null ? _handleTap : null,
          onLongPress: widget.onLongPress != null ? _handleLongPress : null,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          child: content,
        ),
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
          width: effectiveBorderWidth,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: widget.clipBehavior,
        child: content,
      ),
    );

    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Widget scaledCard = (disableAnimations || !_isInteractive)
        ? Transform.scale(
            scale: 1.0,
            child: cardBody,
          )
        : AnimatedBuilder(
            animation: _scaleController,
            builder: (BuildContext context, Widget? child) {
              final double effectiveScale = _scaleController.isAnimating
                  ? _scaleController.value
                  : _targetScale;
              return Transform.scale(
                scale: effectiveScale,
                child: child,
              );
            },
            child: cardBody,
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
        child: scaledCard,
      ),
    );
  }
}

