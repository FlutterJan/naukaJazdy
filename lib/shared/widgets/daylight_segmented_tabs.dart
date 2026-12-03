import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';

/// Pojedyncza zakładka komponentu [DaylightSegmentedTabs].
@immutable
class DaylightTabItem {
  /// Stabilny identyfikator logiczny zakładki (np. `'categories'`, `'signs'`).
  final String id;

  /// Etykieta wyświetlana użytkownikowi.
  final String label;

  /// Ikona reprezentująca pod-widok.
  final IconData icon;

  /// Opcjonalny tekst krótkiej odznaki licznikowej (np. `'22'`, `'418'`, `'30h'`).
  final String? badgeText;

  /// Opcjonalny klucz [Key] przypisywany bezpośrednio do przycisku zakładki.
  final Key? tabKey;

  const DaylightTabItem({
    required this.id,
    required this.label,
    required this.icon,
    this.badgeText,
    this.tabKey,
  });
}

/// Przełącznik segmentowy klasy Apple/Linear („Daylight Precision 2026”).
///
/// Służy do czystego podziału złożonych ekranów (np. `/learn`, `/knowledge`)
/// na 2–4 pod-widoki bez zbędnego przewijania, z pełnym wsparciem dla jasnego
/// i ciemnego motywu OLED, stanów hover/focus, klawiatury oraz dostępności.
class DaylightSegmentedTabs extends StatefulWidget {
  /// Lista zakładek wyświetlanych w przełączniku.
  final List<DaylightTabItem> items;

  /// Indeks aktualnie wybranej zakładki.
  final int selectedIndex;

  /// Wywołanie zwrotne po wybraniu innej zakładki.
  final ValueChanged<int> onChanged;

  /// Czy segmenty mają równomiernie wypełniać dostępną szerokość.
  final bool expand;

  const DaylightSegmentedTabs({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.expand = true,
  });

  @override
  State<DaylightSegmentedTabs> createState() => _DaylightSegmentedTabsState();
}

class _DaylightSegmentedTabsState extends State<DaylightSegmentedTabs>
    with SingleTickerProviderStateMixin {
  static const double _tabGap = 4.0;
  static final SpringDescription _pillSpring =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 950.0,
    ratio: 1.0,
  );

  late final AnimationController _pillController;
  final List<FocusNode> _focusNodes = <FocusNode>[];
  final List<GlobalKey> _slotKeys = <GlobalKey>[];
  final GlobalKey _stackKey = GlobalKey();
  List<({double start, double width})> _measuredSlots =
      <({double start, double width})>[];
  bool _disableAnimations = false;
  bool _measureScheduled = false;

  int get _clampedSelectedIndex {
    if (widget.items.isEmpty) return 0;
    return widget.selectedIndex.clamp(0, widget.items.length - 1);
  }

  @override
  void initState() {
    super.initState();
    _pillController = AnimationController.unbounded(
      vsync: this,
      value: _clampedSelectedIndex.toDouble(),
    )..addStatusListener(_handlePillStatus);
    _syncItemsTracking();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_disableAnimations != disableAnimations) {
      _disableAnimations = disableAnimations;
      if (_disableAnimations && _pillController.isAnimating) {
        final double target = _clampedSelectedIndex.toDouble();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _disableAnimations) {
            _pillController.value = target;
          }
        });
      }
    }
  }

  @override
  void didUpdateWidget(covariant DaylightSegmentedTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncItemsTracking();
    final int maxIndex = widget.items.isEmpty ? 0 : widget.items.length - 1;
    final double target = _clampedSelectedIndex.toDouble();
    if (widget.items.length != oldWidget.items.length) {
      _measuredSlots = <({double start, double width})>[];
      final double clamped =
          _pillController.value.clamp(0.0, maxIndex.toDouble());
      if (_pillController.value != clamped) {
        _pillController.value = clamped;
      }
    }
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _animatePillTo(target);
    }
  }

  @override
  void dispose() {
    _pillController.removeStatusListener(_handlePillStatus);
    _pillController.dispose();
    for (final FocusNode node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _handlePillStatus(AnimationStatus status) {
    if (mounted &&
        status == AnimationStatus.completed &&
        !_pillController.isAnimating) {
      setState(() {});
    }
  }

  void _syncItemsTracking() {
    final int count = widget.items.length;
    while (_focusNodes.length < count) {
      final int i = _focusNodes.length;
      _focusNodes.add(
        FocusNode(debugLabel: 'daylight_tab_${widget.items[i].id}'),
      );
      _slotKeys.add(GlobalKey());
    }
    while (_focusNodes.length > count) {
      _focusNodes.removeLast().dispose();
      _slotKeys.removeLast();
    }
  }

  void _animatePillTo(double target) {
    if (_disableAnimations || (_pillController.value - target).abs() < 1e-4) {
      if (_pillController.isAnimating || _pillController.value != target) {
        _pillController.value = target;
      }
      return;
    }
    final SpringSimulation simulation = SpringSimulation(
      _pillSpring,
      _pillController.value,
      target,
      _pillController.velocity,
    );
    _pillController.animateWith(simulation);
  }

  void _selectIndex(int index) {
    if (index < 0 ||
        index >= widget.items.length ||
        index == widget.selectedIndex) {
      return;
    }
    unawaited(HapticService.selectionClick());
    widget.onChanged(index);
  }

  void _scheduleMeasureSlots(TextDirection textDirection) {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted) return;
      final RenderObject? stackRenderObject =
          _stackKey.currentContext?.findRenderObject();
      if (stackRenderObject is! RenderBox || !stackRenderObject.hasSize) {
        return;
      }
      final double stackWidth = stackRenderObject.size.width;
      final List<({double start, double width})> measured =
          <({double start, double width})>[];
      for (final GlobalKey key in _slotKeys) {
        final RenderObject? slotRenderObject =
            key.currentContext?.findRenderObject();
        if (slotRenderObject is! RenderBox || !slotRenderObject.hasSize) {
          return;
        }
        final Offset topLeft = slotRenderObject.localToGlobal(
          Offset.zero,
          ancestor: stackRenderObject,
        );
        final double width = slotRenderObject.size.width;
        final double start = textDirection == TextDirection.rtl
            ? (stackWidth - topLeft.dx - width).clamp(0.0, stackWidth)
            : topLeft.dx.clamp(0.0, stackWidth);
        measured.add((start: start, width: width));
      }
      bool changed = measured.length != _measuredSlots.length;
      if (!changed) {
        for (int i = 0; i < measured.length; i++) {
          if ((measured[i].start - _measuredSlots[i].start).abs() > 0.2 ||
              (measured[i].width - _measuredSlots[i].width).abs() > 0.2) {
            changed = true;
            break;
          }
        }
      }
      if (changed) {
        setState(() {
          _measuredSlots = measured;
        });
      }
    });
  }

  ({double start, double width})? _resolveMeasuredGeometry(double pos) {
    if (_measuredSlots.length != widget.items.length || _measuredSlots.isEmpty) {
      return null;
    }
    final int maxIndex = _measuredSlots.length - 1;
    final double clamped = pos.clamp(0.0, maxIndex.toDouble());
    final int low = clamped.floor();
    final int high = clamped.ceil();
    if (low == high) {
      return _measuredSlots[low];
    }
    final double t = clamped - low;
    final ({double start, double width}) a = _measuredSlots[low];
    final ({double start, double width}) b = _measuredSlots[high];
    return (
      start: lerpDouble(a.start, b.start, t) ?? a.start,
      width: lerpDouble(a.width, b.width, t) ?? a.width,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final AppColorExtension colors = context.appColors;
    final bool isDark = theme.brightness == Brightness.dark;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final TextDirection textDirection = Directionality.of(context);
    final Color containerColor = isDark
        ? AppColors.darkSurfaceElevated
        : AppColors.lightSurfaceElevated;
    final Color containerBorderColor =
        isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final int selected = _clampedSelectedIndex;
    final int maxIndex = widget.items.length - 1;

    final Widget slidingPill = IgnorePointer(
      child: ExcludeSemantics(
        child: Container(
          key: const Key('daylight_segmented_tabs_sliding_pill'),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: isDark
                ? Border.all(
                    color: colors.primary.withValues(alpha: 0.45),
                    width: 1,
                  )
                : null,
            boxShadow: !isDark ? AppColors.lightCardShadows : null,
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: containerBorderColor, width: 1),
      ),
      padding: const EdgeInsets.all(4),
      child: FocusTraversalGroup(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool isCompact = constraints.hasBoundedWidth &&
                constraints.maxWidth < (widget.items.length * 124);
            final bool useEqualWidths =
                widget.expand && constraints.hasBoundedWidth;
            final double segmentWidth = useEqualWidths
                ? ((constraints.maxWidth -
                            _tabGap * (widget.items.length - 1)) /
                        widget.items.length)
                    .clamp(0.0, double.infinity)
                : 0.0;

            if (!useEqualWidths) {
              _scheduleMeasureSlots(textDirection);
            }

            final List<Widget> children = <Widget>[];
            for (int index = 0; index < widget.items.length; index++) {
              if (index > 0) {
                children.add(const SizedBox(width: _tabGap));
              }

              final Widget tabButton = KeyedSubtree(
                key: _slotKeys[index],
                child: _DaylightSegmentTabButton(
                  key: widget.items[index].tabKey,
                  focusNode: _focusNodes[index],
                  item: widget.items[index],
                  index: index,
                  totalCount: widget.items.length,
                  isSelected: index == selected,
                  isCompact: isCompact,
                  onSelect: () => _selectIndex(index),
                  onStepFocusAndSelect: (int delta) {
                    if (widget.items.length <= 1) return;
                    final int targetIndex =
                        (index + delta + widget.items.length) %
                            widget.items.length;
                    _selectIndex(targetIndex);
                    _focusNodes[targetIndex].requestFocus();
                  },
                ),
              );

              children.add(
                widget.expand ? Expanded(child: tabButton) : tabButton,
              );
            }

            return Stack(
              key: _stackKey,
              children: <Widget>[
                AnimatedBuilder(
                  animation: _pillController,
                  builder: (BuildContext context, Widget? child) {
                    final double pos =
                        (disableAnimations || !_pillController.isAnimating)
                            ? selected.toDouble()
                            : _pillController.value
                                .clamp(0.0, maxIndex.toDouble());
                    if (useEqualWidths) {
                      return Positioned.directional(
                        textDirection: textDirection,
                        top: 0,
                        bottom: 0,
                        start: pos * (segmentWidth + _tabGap),
                        width: segmentWidth,
                        child: child!,
                      );
                    }
                    final ({double start, double width})? geometry =
                        _resolveMeasuredGeometry(pos);
                    if (geometry == null) {
                      return const Positioned(
                        left: 0,
                        top: 0,
                        width: 0,
                        height: 0,
                        child: SizedBox.shrink(),
                      );
                    }
                    return Positioned.directional(
                      textDirection: textDirection,
                      top: 0,
                      bottom: 0,
                      start: geometry.start,
                      width: geometry.width,
                      child: child!,
                    );
                  },
                  child: slidingPill,
                ),
                Row(
                  mainAxisSize:
                      widget.expand ? MainAxisSize.max : MainAxisSize.min,
                  children: children,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DaylightSegmentTabButton extends StatefulWidget {
  final FocusNode focusNode;
  final DaylightTabItem item;
  final int index;
  final int totalCount;
  final bool isSelected;
  final bool isCompact;
  final VoidCallback onSelect;
  final ValueChanged<int> onStepFocusAndSelect;

  const _DaylightSegmentTabButton({
    super.key,
    required this.focusNode,
    required this.item,
    required this.index,
    required this.totalCount,
    required this.isSelected,
    required this.isCompact,
    required this.onSelect,
    required this.onStepFocusAndSelect,
  });

  @override
  State<_DaylightSegmentTabButton> createState() =>
      _DaylightSegmentTabButtonState();
}

class _DaylightSegmentTabButtonState extends State<_DaylightSegmentTabButton> {
  bool _isHovered = false;
  bool _isFocused = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.onKeyEvent = _handleKeyEvent;
  }

  @override
  void didUpdateWidget(covariant _DaylightSegmentTabButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      if (oldWidget.focusNode.onKeyEvent == _handleKeyEvent) {
        oldWidget.focusNode.onKeyEvent = null;
      }
      widget.focusNode.onKeyEvent = _handleKeyEvent;
    }
  }

  @override
  void dispose() {
    if (widget.focusNode.onKeyEvent == _handleKeyEvent) {
      widget.focusNode.onKeyEvent = null;
    }
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.totalCount <= 1) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      widget.onStepFocusAndSelect(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      widget.onStepFocusAndSelect(-1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isSelected = widget.isSelected;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);

    final Color backgroundColor;
    if (isSelected) {
      // Aktywne tło rysuje wspólny przesuwny wskaźnik pod etykietami.
      backgroundColor = Colors.transparent;
    } else if (_isPressed) {
      backgroundColor = isDark
          ? AppColors.darkCard.withValues(alpha: 0.78)
          : Colors.white.withValues(alpha: 0.85);
    } else if (_isHovered) {
      backgroundColor = isDark
          ? AppColors.darkCard.withValues(alpha: 0.52)
          : Colors.white.withValues(alpha: 0.65);
    } else {
      backgroundColor = Colors.transparent;
    }

    final BoxBorder? border;
    if (_isFocused) {
      border = Border.all(color: colors.primary, width: 1.5);
    } else if (_isHovered && !isSelected) {
      border = Border.all(
        color: (isDark ? AppColors.darkBorder : AppColors.lightBorder)
            .withValues(alpha: 0.8),
        width: 1,
      );
    } else {
      border = null;
    }

    const List<BoxShadow>? shadows = null;

    final Color foregroundColor = isSelected
        ? colors.primary
        : (_isHovered ? colors.textPrimary : colors.textSecondary);

    final String? badge = widget.item.badgeText?.trim();
    final bool hasBadge = badge != null && badge.isNotEmpty;
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final bool hideCompactIcon = widget.isCompact && textScale >= 1.35;
    final String semanticLabel =
        hasBadge ? '${widget.item.label}, $badge' : widget.item.label;

    final TextStyle labelStyle = (widget.isCompact
            ? AppTypography.labelMedium
            : AppTypography.labelLarge)
        .copyWith(
      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
      color: foregroundColor,
    );

    return Semantics(
      container: true,
      selected: isSelected,
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            focusNode: widget.focusNode,
            onTap: widget.onSelect,
            onFocusChange: (bool focused) {
              if (_isFocused != focused) {
                setState(() => _isFocused = focused);
              }
            },
            onHighlightChanged: (bool pressed) {
              if (_isPressed != pressed) {
                setState(() => _isPressed = pressed);
              }
            },
            borderRadius: BorderRadius.circular(12),
            hoverColor: Colors.transparent,
            highlightColor: Colors.transparent,
            focusColor: colors.primary.withValues(alpha: 0.12),
            splashColor: colors.primary.withValues(alpha: 0.08),
            child: AnimatedContainer(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 40),
              padding: EdgeInsets.symmetric(
                horizontal: widget.isCompact ? 8 : 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: border,
                boxShadow: shadows,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (!hideCompactIcon) ...<Widget>[
                    Icon(
                      widget.item.icon,
                      size: widget.isCompact ? 16 : 18,
                      color: foregroundColor,
                    ),
                    SizedBox(width: widget.isCompact ? 5 : 7),
                  ],
                  Flexible(
                    child: Text(
                      widget.item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                      style: labelStyle,
                    ),
                  ),
                  if (hasBadge) ...<Widget>[
                    SizedBox(width: widget.isCompact ? 4 : 6),
                    Flexible(
                      flex: 0,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AnimatedContainer(
                          duration: animDuration,
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colors.primary
                                    .withValues(alpha: isDark ? 0.22 : 0.12)
                                : (isDark
                                    ? AppColors.darkBorderStrong
                                        .withValues(alpha: 0.6)
                                    : AppColors.lightBorder
                                        .withValues(alpha: 0.8)),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            softWrap: false,
                            style: AppTypography.labelSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? colors.primary
                                  : colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
