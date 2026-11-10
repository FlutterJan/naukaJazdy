import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wyróżniony przycisk „✨ Zapytaj AI Instruktora” z odznaką PRO,
/// prezentowany pod pytaniami w Trybie Nauki oraz w podsumowaniu Egzaminu.
class AskAiInstructorButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool compact;
  final String? subtitle;

  const AskAiInstructorButton({
    super.key,
    required this.onPressed,
    this.compact = false,
    this.subtitle,
  });

  const AskAiInstructorButton.compact({
    super.key,
    required this.onPressed,
    this.subtitle,
  }) : compact = true;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.appColors;
    final Color foreground =
        isDark ? AppColors.onProContainerDark : AppColors.onProContainerLight;
    final Color borderColor =
        colors.proPurple.withValues(alpha: isDark ? 0.55 : 0.40);
    final BorderRadius radius = BorderRadius.circular(compact ? 12 : 16);

    return Semantics(
      button: true,
      label: '${T.t('✨ Zapytaj AI Instruktora')} (PRO)',
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[
                colors.proPurple.withValues(alpha: isDark ? 0.24 : 0.12),
                colors.proGold.withValues(alpha: isDark ? 0.18 : 0.12),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: radius,
            border: Border.all(color: borderColor, width: compact ? 1.1 : 1.4),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: Padding(
              padding: compact
                  ? const EdgeInsets.symmetric(horizontal: 10, vertical: 7)
                  : const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                children: [
                  Flexible(
                    fit: compact ? FlexFit.loose : FlexFit.tight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize:
                              compact ? MainAxisSize.min : MainAxisSize.max,
                          children: [
                            Flexible(
                              child: Text(
                                T.t('✨ Zapytaj AI Instruktora'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: (compact
                                        ? AppTypography.labelMedium
                                        : AppTypography.titleSmall)
                                    .copyWith(
                                  color: foreground,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _ProGradientBadge(compact: compact),
                          ],
                        ),
                        if (!compact &&
                            subtitle != null &&
                            subtitle!.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: compact ? 12 : 14,
                    color: foreground,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProGradientBadge extends StatelessWidget {
  final bool compact;

  const _ProGradientBadge({required this.compact});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        gradient: AppColors.proGradient,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppColors.proPurple.withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        'PRO',
        style: AppTypography.labelSmall.copyWith(
          color: Colors.white,
          fontSize: compact ? 9.5 : 10.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
