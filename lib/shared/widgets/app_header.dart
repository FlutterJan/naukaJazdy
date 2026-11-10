import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Standardowy przycisk powrotu `44×44 pt` zgodny z Apple HIG i WCAG 2.1 AA.
class AppBackButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String? tooltip;

  const AppBackButton({
    super.key,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String effectiveTooltip = tooltip ?? T.t('Wstecz');

    return Center(
      child: Semantics(
        button: true,
        label: effectiveTooltip,
        excludeSemantics: true,
        child: Tooltip(
          message: effectiveTooltip,
          child: Material(
            color: colors.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colors.border),
            ),
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.only(left: 5),
                  child: Icon(
                    Icons.arrow_back_ios,
                    size: 18,
                    color: colors.textPrimary,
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
/// czytelnym tytułem oraz opcjonalnymi akcjami po prawej stronie.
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
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  void _handleBack(BuildContext context) {
    HapticService.lightImpact();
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
    final hasActions = actions != null && actions!.isNotEmpty;

    final Widget? leading = showBackButton
        ? _IosBackButton(
            tooltip: backTooltip ?? 'Wstecz',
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

    final Widget titleWidget = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          centerTitle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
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
            style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
          ),
        ],
      ],
    );

    final Widget barContent = SizedBox(
      height: height,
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

    if (!includeTopSafeArea) {
      return barContent;
    }

    return SafeArea(
      top: true,
      bottom: false,
      child: barContent,
    );
  }
}

class _IosBackButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String tooltip;

  const _IosBackButton({
    required this.onPressed,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final borderRadius = BorderRadius.circular(12);

    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: borderRadius,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: borderRadius,
                      border: Border.all(color: colors.border, width: 1),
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
                        color: colors.textPrimary,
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

