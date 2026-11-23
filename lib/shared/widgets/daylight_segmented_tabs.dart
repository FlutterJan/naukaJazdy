import 'dart:async';

import 'package:flutter/material.dart';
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
class DaylightSegmentedTabs extends StatelessWidget {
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

  void _selectIndex(int index) {
    if (index < 0 || index >= items.length || index == selectedIndex) {
      return;
    }
    unawaited(HapticService.selectionClick());
    onChanged(index);
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color containerColor = isDark
        ? AppColors.darkSurfaceElevated
        : AppColors.lightSurfaceElevated;
    final Color containerBorderColor =
        isDark ? AppColors.darkBorder : AppColors.lightBorder;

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
                constraints.maxWidth < (items.length * 124);

            final List<Widget> children = <Widget>[];
            for (int index = 0; index < items.length; index++) {
              if (index > 0) {
                children.add(const SizedBox(width: 4));
              }

              final Widget tabButton = _DaylightSegmentTabButton(
                key: items[index].tabKey,
                item: items[index],
                index: index,
                totalCount: items.length,
                isSelected: index == selectedIndex,
                isCompact: isCompact,
                onSelect: () => _selectIndex(index),
                onStepFocusAndSelect: (int delta) {
                  if (items.length <= 1) return;
                  final int targetIndex =
                      (index + delta + items.length) % items.length;
                  _selectIndex(targetIndex);
                  if (delta > 0) {
                    FocusScope.of(context).nextFocus();
                  } else if (delta < 0) {
                    FocusScope.of(context).previousFocus();
                  }
                },
              );

              children.add(
                expand ? Expanded(child: tabButton) : tabButton,
              );
            }

            return Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              children: children,
            );
          },
        ),
      ),
    );
  }
}

class _DaylightSegmentTabButton extends StatefulWidget {
  final DaylightTabItem item;
  final int index;
  final int totalCount;
  final bool isSelected;
  final bool isCompact;
  final VoidCallback onSelect;
  final ValueChanged<int> onStepFocusAndSelect;

  const _DaylightSegmentTabButton({
    super.key,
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
  late final FocusNode _focusNode;
  bool _isHovered = false;
  bool _isFocused = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'daylight_tab_${widget.item.id}',
      onKeyEvent: _handleKeyEvent,
    );
  }

  @override
  void dispose() {
    _focusNode.dispose();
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
      backgroundColor = isDark ? AppColors.darkCard : Colors.white;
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
    } else if (isSelected && isDark) {
      border = Border.all(
        color: colors.primary.withValues(alpha: 0.45),
        width: 1,
      );
    } else if (_isHovered && !isSelected) {
      border = Border.all(
        color: (isDark ? AppColors.darkBorder : AppColors.lightBorder)
            .withValues(alpha: 0.8),
        width: 1,
      );
    } else {
      border = null;
    }

    final List<BoxShadow>? shadows =
        isSelected && !isDark ? AppColors.lightCardShadows : null;

    final Color foregroundColor = isSelected
        ? colors.primary
        : (_isHovered ? colors.textPrimary : colors.textSecondary);

    final String? badge = widget.item.badgeText?.trim();
    final bool hasBadge = badge != null && badge.isNotEmpty;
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
            focusNode: _focusNode,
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
                  Icon(
                    widget.item.icon,
                    size: widget.isCompact ? 16 : 18,
                    color: foregroundColor,
                  ),
                  SizedBox(width: widget.isCompact ? 5 : 7),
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
                    AnimatedContainer(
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
                                : AppColors.lightBorder.withValues(alpha: 0.8)),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: AppTypography.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color:
                              isSelected ? colors.primary : colors.textSecondary,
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
