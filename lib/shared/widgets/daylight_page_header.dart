import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Pojedynczy element ścieżki okruszków (breadcrumbs) w nagłówku
/// [DaylightPageHeader] lub [AppHeader].
@immutable
class DaylightBreadcrumbItem {
  /// Tekst etykiety wyświetlany na ścieżce okruszków.
  final String label;

  /// Akcja po kliknięciu okruszka. Gdy `null`, element traktowany jest
  /// jako nieklikalny (np. bieżąca strona na końcu ścieżki).
  final VoidCallback? onTap;

  /// Opcjonalna ikona wyświetlana przed etykietą.
  final IconData? icon;

  /// Opcjonalny klucz [Key] przypisywany do interaktywnego elementu okruszka.
  final Key? itemKey;

  const DaylightBreadcrumbItem({
    required this.label,
    this.onTap,
    this.icon,
    this.itemKey,
  });
}

/// Współdzielony pasek klikalnych okruszków nawigacyjnych („Daylight Precision 2026”).
///
/// Automatycznie obsługuje stany `hover`, `focus` (klawiatura) i `pressed`,
/// animacje respektujące `MediaQuery.disableAnimationsOf(context)` oraz
/// dostępność (`Semantics`).
class DaylightBreadcrumbTrail extends StatelessWidget {
  /// Lista elementów ścieżki od korzenia do bieżącego ekranu.
  final List<DaylightBreadcrumbItem> items;

  /// Wyrównanie ścieżki w osi poziomej.
  final MainAxisAlignment alignment;

  const DaylightBreadcrumbTrail({
    super.key,
    required this.items,
    this.alignment = MainAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final AppColorExtension colors = context.appColors;

    return Semantics(
      label: items.map((DaylightBreadcrumbItem e) => e.label).join(' / '),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: alignment,
          children: <Widget>[
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: colors.textSecondary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              _BreadcrumbChip(
                key: items[i].itemKey,
                item: items[i],
                isCurrent: i == items.length - 1,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BreadcrumbChip extends StatefulWidget {
  final DaylightBreadcrumbItem item;
  final bool isCurrent;

  const _BreadcrumbChip({
    super.key,
    required this.item,
    required this.isCurrent,
  });

  @override
  State<_BreadcrumbChip> createState() => _BreadcrumbChipState();
}

class _BreadcrumbChipState extends State<_BreadcrumbChip> {
  bool _isHovered = false;
  bool _isFocused = false;
  bool _isPressed = false;

  bool get _isInteractive => widget.item.onTap != null;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 160);

    final Color activeBg = isDark
        ? colors.surfaceElevated
        : AppColors.lightSurfaceHover;

    final Color backgroundColor = _isInteractive && (_isHovered || _isFocused)
        ? (_isPressed
            ? colors.primary.withValues(alpha: isDark ? 0.22 : 0.14)
            : activeBg)
        : Colors.transparent;

    final Color textColor = _isInteractive
        ? ((_isHovered || _isFocused) ? colors.primary : colors.textSecondary)
        : (widget.isCurrent ? colors.textPrimary : colors.textSecondary);

    final Widget content = AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: _isFocused
            ? Border.all(color: colors.primary, width: 1.5)
            : Border.all(color: Colors.transparent, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (widget.item.icon != null) ...[
            Icon(
              widget.item.icon,
              size: 13,
              color: textColor,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            widget.item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
              color: textColor,
              fontWeight:
                  widget.isCurrent ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );

    if (!_isInteractive) {
      return content;
    }

    return Semantics(
      button: true,
      label: widget.item.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () {
              unawaited(HapticService.selectionClick());
              widget.item.onTap?.call();
            },
            onFocusChange: (bool value) =>
                setState(() => _isFocused = value),
            onHighlightChanged: (bool value) =>
                setState(() => _isPressed = value),
            borderRadius: BorderRadius.circular(8),
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            splashColor: colors.primary.withValues(alpha: 0.12),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Zunifikowany nagłówek ekranów podrzędnych w stylu „Daylight Precision 2026”.
///
/// Zapewnia kursantowi czytelną orientację „gdzie jestem i jak stąd wrócić”:
/// - Na ekranach mobilnych (`< 768 px`) pokazuje czysty przycisk powrotu
///   (`Key('daylight_header_back_btn')`), tytuł, opcjonalny podtytuł oraz pigułkę statusu.
/// - Na tabletach i desktopie (`>= 768 px`) dodatkowo wyświetla klikalną ścieżkę
///   okruszków ([breadcrumbs]), np. `Znaki i Praktyka › Znaki zakazu › B-20 STOP`.
class DaylightPageHeader extends StatelessWidget
    implements PreferredSizeWidget {
  /// Tytuł bieżącego ekranu lub sekcji.
  final String title;

  /// Opcjonalny podtytuł pod tytułem.
  final String? subtitle;

  /// Opcjonalna etykieta pigułki statusu wyświetlana przy tytule.
  final String? statusLabel;

  /// Kolor akcentowy pigułki statusu (domyślnie `colors.primary`).
  final Color? statusColor;

  /// Opcjonalna ikona pigułki statusu.
  final IconData? statusIcon;

  /// Opcjonalny niestandardowy widżet pigułki statusu (nadpisuje [statusLabel]).
  final Widget? statusWidget;

  /// Ścieżka okruszków wyświetlana na ekranach o szerokości `>= breadcrumbMinWidth`.
  final List<DaylightBreadcrumbItem> breadcrumbs;

  /// Minimalna szerokość dostępnej przestrzeni wymagana do pokazania okruszków.
  final double breadcrumbMinWidth;

  /// Czy wyświetlać przycisk powrotu z kluczem `Key('daylight_header_back_btn')`.
  final bool showBackButton;

  /// Niestandardowa akcja cofnięcia (domyślnie `GoRouter.pop` lub `Navigator.maybePop`).
  final VoidCallback? onBackPressed;

  /// Tooltip i etykieta czytników ekranu dla przycisku powrotu.
  final String? backTooltip;

  /// Akcje wyświetlane po prawej stronie nagłówka.
  final List<Widget>? actions;

  /// Czy opakować nagłówek w górny `SafeArea`.
  final bool includeTopSafeArea;

  /// Czy rysować dolną linię separującą `1px solid colors.border`.
  final bool showBottomBorder;

  /// Niestandardowy kolor tła paska nagłówka (domyślnie `colors.card`).
  final Color? backgroundColor;

  /// Wewnętrzny odstęp zawartości paska nagłówka.
  final EdgeInsetsGeometry? padding;

  /// Opcjonalna maksymalna szerokość wewnętrznej treści na szerokich ekranach.
  final double? maxContentWidth;

  /// Czy wyśrodkować tytuł (używane głównie bez okruszków na mobile).
  final bool centerTitle;

  const DaylightPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.statusLabel,
    this.statusColor,
    this.statusIcon,
    this.statusWidget,
    this.breadcrumbs = const <DaylightBreadcrumbItem>[],
    this.breadcrumbMinWidth = 768.0,
    this.showBackButton = true,
    this.onBackPressed,
    this.backTooltip,
    this.actions,
    this.includeTopSafeArea = true,
    this.showBottomBorder = true,
    this.backgroundColor,
    this.padding,
    this.maxContentWidth,
    this.centerTitle = false,
  });

  @override
  Size get preferredSize {
    final bool hasBreadcrumbs = breadcrumbs.isNotEmpty;
    final bool hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    final double baseHeight = hasBreadcrumbs
        ? (hasSubtitle ? 96.0 : 84.0)
        : (hasSubtitle ? 72.0 : 64.0);
    return Size.fromHeight(baseHeight);
  }

  void _handleBack(BuildContext context) {
    unawaited(HapticService.lightImpact());
    if (onBackPressed != null) {
      onBackPressed!();
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color effectiveBackground = backgroundColor ?? colors.card;
    final String effectiveBackTooltip = backTooltip ?? T.t('Wstecz');
    final bool hasActions = actions != null && actions!.isNotEmpty;
    final bool hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    final Widget? effectiveStatus = statusWidget ??
        (statusLabel != null && statusLabel!.isNotEmpty
            ? _DaylightStatusPill(
                label: statusLabel!,
                color: statusColor ?? colors.primary,
                icon: statusIcon,
              )
            : null);

    Widget content = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final bool showBreadcrumbs =
            breadcrumbs.isNotEmpty && availableWidth >= breadcrumbMinWidth;

        final EdgeInsetsGeometry effectivePadding = padding ??
            EdgeInsets.symmetric(
              horizontal: availableWidth >= breadcrumbMinWidth ? 24 : 16,
              vertical: showBreadcrumbs ? 10 : 10,
            );

        final Widget titleRow = Row(
          mainAxisSize:
              centerTitle && !showBreadcrumbs ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: centerTitle && !showBreadcrumbs
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (effectiveStatus != null) ...[
              const SizedBox(width: 10),
              effectiveStatus,
            ],
          ],
        );

        final Widget middleSection = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: centerTitle && !showBreadcrumbs
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: <Widget>[
            if (showBreadcrumbs) ...[
              DaylightBreadcrumbTrail(items: breadcrumbs),
              const SizedBox(height: 4),
            ],
            titleRow,
            if (hasSubtitle) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ],
        );

        Widget innerRow = Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            if (showBackButton) ...[
              _DaylightHeaderBackButton(
                key: const Key('daylight_header_back_btn'),
                tooltip: effectiveBackTooltip,
                onPressed: () => _handleBack(context),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(child: middleSection),
            if (hasActions) ...[
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < actions!.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    actions![i],
                  ],
                ],
              ),
            ],
          ],
        );

        if (maxContentWidth != null) {
          innerRow = Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentWidth!),
              child: innerRow,
            ),
          );
        }

        return Padding(
          padding: effectivePadding,
          child: innerRow,
        );
      },
    );

    if (includeTopSafeArea) {
      content = SafeArea(
        top: true,
        bottom: false,
        child: content,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: effectiveBackground,
        border: showBottomBorder
            ? Border(
                bottom: BorderSide(color: colors.border, width: 1),
              )
            : null,
      ),
      child: content,
    );
  }
}

class _DaylightStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const _DaylightStatusPill({
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = color.withValues(alpha: isDark ? 0.18 : 0.10);
    final Color borderColor = color.withValues(alpha: isDark ? 0.42 : 0.25);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DaylightHeaderBackButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String tooltip;

  const _DaylightHeaderBackButton({
    super.key,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  State<_DaylightHeaderBackButton> createState() =>
      _DaylightHeaderBackButtonState();
}

class _DaylightHeaderBackButtonState extends State<_DaylightHeaderBackButton> {
  bool _isHovered = false;
  bool _isFocused = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 160);
    final BorderRadius borderRadius = BorderRadius.circular(12);

    final Color idleBg = isDark ? colors.surfaceElevated : colors.background;
    final Color hoverBg =
        isDark ? colors.surfaceElevated.withValues(alpha: 0.9) : AppColors.lightSurfaceHover;
    final Color bgColor = _isPressed
        ? colors.primary.withValues(alpha: isDark ? 0.24 : 0.14)
        : ((_isHovered || _isFocused) ? hoverBg : idleBg);

    final Color borderColor = _isFocused
        ? colors.primary
        : (_isHovered
            ? colors.primary.withValues(alpha: 0.45)
            : colors.border);
    final double borderWidth = _isFocused ? 1.5 : 1.0;

    final Color iconColor =
        (_isHovered || _isFocused) ? colors.primary : colors.textPrimary;

    return Semantics(
      button: true,
      label: widget.tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: widget.tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onPressed,
              onFocusChange: (bool value) =>
                  setState(() => _isFocused = value),
              onHighlightChanged: (bool value) =>
                  setState(() => _isPressed = value),
              borderRadius: borderRadius,
              hoverColor: Colors.transparent,
              focusColor: Colors.transparent,
              splashColor: colors.primary.withValues(alpha: 0.12),
              child: AnimatedScale(
                scale: (!reduceMotion && _isPressed) ? 0.95 : 1.0,
                duration: animDuration,
                curve: Curves.easeOutCubic,
                child: AnimatedContainer(
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: borderRadius,
                    border: Border.all(color: borderColor, width: borderWidth),
                  ),
                  child: Center(
                    child: Icon(
                      CupertinoIcons.chevron_left,
                      size: 19,
                      color: iconColor,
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
