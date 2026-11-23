import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/shared/widgets/daylight_page_header.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Standardowy przycisk powrotu `44×44 pt` zgodny z Apple HIG i WCAG 2.1 AA.
class AppBackButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String? tooltip;

  const AppBackButton({
    super.key,
    required this.onPressed,
    this.tooltip,
  });

  @override
  State<AppBackButton> createState() => _AppBackButtonState();
}

class _AppBackButtonState extends State<AppBackButton> {
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String effectiveTooltip = widget.tooltip ?? T.t('Wstecz');

    final Color bgColor = (_isHovered || _isFocused)
        ? (isDark ? colors.surfaceElevated : AppColors.lightSurfaceHover)
        : colors.surfaceElevated;
    final Color borderColor = _isFocused
        ? colors.primary
        : (_isHovered ? colors.primary.withValues(alpha: 0.45) : colors.border);

    return Center(
      child: Semantics(
        button: true,
        label: effectiveTooltip,
        excludeSemantics: true,
        child: Tooltip(
          message: effectiveTooltip,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _isHovered = true),
            onExit: (_) => setState(() => _isHovered = false),
            child: Material(
              color: bgColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: borderColor,
                  width: _isFocused ? 1.5 : 1.0,
                ),
              ),
              child: InkWell(
                onTap: widget.onPressed,
                onFocusChange: (bool value) =>
                    setState(() => _isFocused = value),
                borderRadius: BorderRadius.circular(12),
                hoverColor: Colors.transparent,
                focusColor: Colors.transparent,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 5),
                    child: Icon(
                      Icons.arrow_back_ios,
                      size: 18,
                      color: (_isHovered || _isFocused)
                          ? colors.primary
                          : colors.textPrimary,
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

/// Nowoczesny nagłówek ekranu z przyciskiem powrotu `40x40` w stylu iOS,
/// czytelnym tytułem, opcjonalnymi okruszkami nawigacji ([breadcrumbs])
/// oraz akcjami po prawej stronie.
///
/// Implementuje [PreferredSizeWidget], dzięki czemu może być używany zarówno
/// jako `Scaffold.appBar`, jak i bezpośrednio w kolumnie nagłówka ekranu.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final List<Widget>? actions;
  final bool centerTitle;
  final bool includeTopSafeArea;
  final EdgeInsetsGeometry padding;
  final double height;
  final String? backTooltip;
  final List<DaylightBreadcrumbItem> breadcrumbs;
  final double breadcrumbMinWidth;
  final bool? showBottomBorder;
  final Color? backgroundColor;

  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBackButton = true,
    this.onBackPressed,
    this.actions,
    this.centerTitle = false,
    this.includeTopSafeArea = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.height = 64.0,
    this.backTooltip,
    this.breadcrumbs = const <DaylightBreadcrumbItem>[],
    this.breadcrumbMinWidth = 768.0,
    this.showBottomBorder,
    this.backgroundColor,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        breadcrumbs.isNotEmpty ? height + 24.0 : height,
      );

  void _handleBack(BuildContext context) {
    unawaited(HapticService.lightImpact());
    if (onBackPressed != null) {
      onBackPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final hasActions = actions != null && actions!.isNotEmpty;
    final bool effectiveBottomBorder = showBottomBorder ?? isLight;
    final Color effectiveBackground =
        backgroundColor ?? (isLight ? colors.card : Colors.transparent);

    final Widget? leading = showBackButton
        ? _IosBackButton(
            tooltip: backTooltip ?? T.t('Wstecz'),
            onPressed: () => _handleBack(context),
          )
        : null;

    final Widget? trailing = hasActions
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < actions!.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                actions![i],
              ],
            ],
          )
        : null;

    final Widget barContent = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final bool showBreadcrumbs =
            breadcrumbs.isNotEmpty && availableWidth >= breadcrumbMinWidth;

        final Widget titleWidget = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              centerTitle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            if (showBreadcrumbs) ...[
              DaylightBreadcrumbTrail(
                items: breadcrumbs,
                alignment: centerTitle
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
              ),
              const SizedBox(height: 3),
            ],
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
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

        return SizedBox(
          height: showBreadcrumbs ? height + 24.0 : height,
          child: Padding(
            padding: padding,
            child: NavigationToolbar(
              leading: leading,
              middle: titleWidget,
              trailing: trailing,
              centerMiddle: centerTitle,
              middleSpacing: showBackButton ? 12 : 0,
            ),
          ),
        );
      },
    );

    final Widget wrappedBar = includeTopSafeArea
        ? SafeArea(
            top: true,
            bottom: false,
            child: barContent,
          )
        : barContent;

    if (effectiveBackground == Colors.transparent && !effectiveBottomBorder) {
      return wrappedBar;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: effectiveBackground,
        border: effectiveBottomBorder
            ? Border(bottom: BorderSide(color: colors.border, width: 1))
            : null,
      ),
      child: wrappedBar,
    );
  }
}

class _IosBackButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String tooltip;

  const _IosBackButton({
    required this.onPressed,
    required this.tooltip,
  });

  @override
  State<_IosBackButton> createState() => _IosBackButtonState();
}

class _IosBackButtonState extends State<_IosBackButton> {
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(12);

    final Color bgColor = (_isHovered || _isFocused)
        ? (isDark ? colors.surfaceElevated : AppColors.lightSurfaceHover)
        : colors.card;
    final Color borderColor = _isFocused
        ? colors.primary
        : (_isHovered ? colors.primary.withValues(alpha: 0.45) : colors.border);
    final double borderWidth = _isFocused ? 1.5 : 1.0;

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
              borderRadius: borderRadius,
              hoverColor: Colors.transparent,
              focusColor: Colors.transparent,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: borderRadius,
                        border: Border.all(
                          color: borderColor,
                          width: borderWidth,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          CupertinoIcons.chevron_left,
                          size: 20,
                          color: (_isHovered || _isFocused)
                              ? colors.primary
                              : colors.textPrimary,
                        ),
                      ),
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

