import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart'
    show AchievementBadge, GamificationSnapshot, WeekDayActivity;
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

/// Karta dziennego celu („Pierścień Celu Dziennego”) + animowany kalendarz tygodnia
/// (`Pn Wt Śr Cz Pt So Nd`) + szybki podgląd odznak na ekranie głównym `DashboardScreen`.
class DailyGoalAndStreakCard extends StatelessWidget {
  final GamificationSnapshot snapshot;
  final DailyStudyGoal currentGoal;
  final ValueChanged<DailyStudyGoal> onSelectGoal;
  final VoidCallback onOpenAchievements;

  const DailyGoalAndStreakCard({
    super.key,
    required this.snapshot,
    required this.currentGoal,
    required this.onSelectGoal,
    required this.onOpenAchievements,
  });

  void _openGoalPickerSheet(BuildContext context) {
    final colors = context.appColors;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                T.t('Dzienny cel nauki'),
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              for (final goal in DailyStudyGoal.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: goal == currentGoal
                        ? colors.primary.withValues(alpha: 0.12)
                        : colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticService.selectionClick();
                        onSelectGoal(goal);
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                T.t(goal.label),
                                style: AppTypography.titleSmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              T.tf('{questions} pyt. / dzień', {
                                'questions': goal.questions,
                              }),
                              style: AppTypography.labelMedium.copyWith(
                                color: goal == currentGoal
                                    ? colors.primary
                                    : colors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (goal == currentGoal) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: colors.primary,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool completed = snapshot.isDailyGoalCompleted;
    final Color ringColor = completed ? colors.success : colors.primary;

    return AppCard(
      key: const Key('dashboard_daily_gamification_card'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Dzienny Cel Ring (np. 35 / 50 pytań dzisiaj)
          Row(
            children: [
              Semantics(
                label: T.t('Dzienny cel'),
                value: T.tf('{done} / {target} pytań dzisiaj', {
                  'done': snapshot.todayQuestionsCount,
                  'target': snapshot.dailyGoalTarget,
                }),
                excludeSemantics: true,
                child: CircularPercentIndicator(
                  key: const Key('dashboard_daily_goal_ring'),
                  radius: 33,
                  lineWidth: 7,
                  percent: snapshot.dailyGoalRatio,
                  animation: true,
                  animationDuration: 500,
                  circularStrokeCap: CircularStrokeCap.round,
                  backgroundColor: colors.border,
                  progressColor: ringColor,
                  center: Icon(
                    completed
                        ? Icons.local_fire_department_rounded
                        : CupertinoIcons.bolt_fill,
                    size: 20,
                    color: ringColor,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            T.t('Dzienny cel'),
                            style: AppTypography.labelMedium.copyWith(
                              color: ringColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: T.t('Dzienny cel nauki'),
                            value: T.t(currentGoal.label),
                            excludeSemantics: true,
                            child: InkWell(
                              key: const Key('dashboard_goal_picker_button'),
                              onTap: () => _openGoalPickerSheet(context),
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Text(
                                  T.t(currentGoal.label),
                                  style: AppTypography.labelSmall.copyWith(
                                    color: colors.textSecondary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      T.tf('{done} / {target} pytań dzisiaj', {
                        'done': snapshot.todayQuestionsCount,
                        'target': snapshot.dailyGoalTarget,
                      }),
                      key: const Key('dashboard_daily_goal_text'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      completed
                          ? T.t('Cel dnia osiągnięty! 🔥')
                          : T.tf('Brakuje jeszcze {remaining} pyt.', {
                              'remaining': snapshot.remainingTodayQuestions,
                            }),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: completed ? colors.success : colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // 2. Animowany kalendarz tygodnia (Pn Wt Śr Cz Pt So Nd)
          WeeklyStreakCalendar(
            key: const Key('dashboard_weekly_calendar'),
            snapshot: snapshot,
          ),
          const SizedBox(height: 12),

          // 3. Pasek odznak osiągnięć (X / 12)
          Semantics(
            container: true,
            button: true,
            label:
                '${T.t('Odznaki osiągnięć')}, ${T.tf('Odblokowano {unlocked} / {total}', {
              'unlocked': snapshot.unlockedCount,
              'total': snapshot.achievements.length,
            })}',
            excludeSemantics: true,
            child: InkWell(
              key: const Key('dashboard_achievements_banner'),
              onTap: onOpenAchievements,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.emoji_events_rounded,
                          size: 18,
                          color: colors.warning,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${T.t('Odznaki osiągnięć')} • ${T.tf('Odblokowano {unlocked} / {total}', {
                              'unlocked': snapshot.unlockedCount,
                              'total': snapshot.achievements.length,
                            })}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            T.t('Wszystkie (12)'),
                            softWrap: true,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          CupertinoIcons.chevron_forward,
                          size: 13,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animowany kalendarz tygodnia (`Pn Wt Śr Cz Pt So Nd`) oznaczający dni zaliczone
/// do passy Duolingo (min. 20 pytań lub 1 egzamin próbny dziennie).
class WeeklyStreakCalendar extends StatelessWidget {
  final GamificationSnapshot snapshot;

  const WeeklyStreakCalendar({
    super.key,
    required this.snapshot,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String streakUnit =
        snapshot.currentStreakDays == 1 ? T.t('dzień') : T.t('dni');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    T.t('Kalendarz tygodnia'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    T.t('Min. 20 pytań lub 1 egzamin dziennie'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: colors.warningSurface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: colors.warning.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.flame_fill,
                    size: 12.5,
                    color: colors.warning,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${snapshot.currentStreakDays} $streakUnit',
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (int i = 0; i < snapshot.weekDays.length; i++)
              Expanded(
                child: _AnimatedWeekDayPill(
                  index: i,
                  day: snapshot.weekDays[i],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AnimatedWeekDayPill extends StatelessWidget {
  final int index;
  final WeekDayActivity day;

  const _AnimatedWeekDayPill({
    required this.index,
    required this.day,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    final Color circleColor = day.isCompleted
        ? colors.warning
        : day.isPartial
            ? colors.primary.withValues(alpha: 0.16)
            : colors.surfaceElevated;
    final Color borderColor = day.isCompleted
        ? colors.warning
        : day.isToday
            ? colors.primary
            : colors.border;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.72, end: 1.0),
      duration: Duration(milliseconds: 240 + index * 55),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: borderColor,
                width: day.isToday ? 2.0 : 1.2,
              ),
            ),
            child: Center(
              child: day.isCompleted
                  ? const Icon(
                      Icons.local_fire_department_rounded,
                      size: 17,
                      color: Colors.white,
                    )
                  : day.isPartial
                      ? Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: colors.primary,
                        )
                      : Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: day.isFuture
                                ? colors.border
                                : colors.textSecondary.withValues(alpha: 0.4),
                            shape: BoxShape.circle,
                          ),
                        ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              T.t(day.shortLabelKey),
              maxLines: 1,
              style: AppTypography.labelSmall.copyWith(
                color: day.isToday
                    ? colors.primary
                    : (day.isCompleted
                        ? colors.textPrimary
                        : colors.textSecondary),
                fontSize: 11,
                fontWeight: (day.isToday || day.isCompleted)
                    ? FontWeight.w800
                    : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pełna siatka 12 odznak osiągnięć wyświetlana na ekranie Profilu lub w arkuszu modalnym.
class AchievementsShowcaseCard extends StatelessWidget {
  final GamificationSnapshot snapshot;
  final bool embeddedInCard;

  const AchievementsShowcaseCard({
    super.key,
    required this.snapshot,
    this.embeddedInCard = true,
  });

  void _showBadgeDetails(BuildContext context, AchievementBadge badge) {
    final colors = context.appColors;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: badge.isUnlocked
                    ? badge.accentColor
                    : colors.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(
                badge.icon,
                size: 20,
                color: badge.isUnlocked ? Colors.white : colors.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                T.t(badge.titleKey),
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              T.t(badge.descriptionKey),
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: badge.progressRatio,
                minHeight: 8,
                backgroundColor: colors.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(
                  badge.isUnlocked ? badge.accentColor : colors.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              badge.isUnlocked
                  ? T.t('Zdobyto')
                  : T.tf('W toku: {progress}', {
                      'progress': '${badge.currentValue} / ${badge.targetValue}',
                    }),
              style: AppTypography.labelMedium.copyWith(
                color: badge.isUnlocked ? colors.success : colors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(T.t('Zamknij')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final int crossCount = constraints.maxWidth >= 500
            ? 3
            : (constraints.maxWidth < 380 && textScale >= 1.45 ? 1 : 2);
        const double spacing = 10;
        final double tileWidth =
            (constraints.maxWidth - spacing * (crossCount - 1)) / crossCount;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.emoji_events_rounded,
                      size: 20,
                      color: colors.warning,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        T.t('Odznaki osiągnięć'),
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    T.tf('Odblokowano {unlocked} / {total}', {
                      'unlocked': snapshot.unlockedCount,
                      'total': snapshot.achievements.length,
                    }),
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final badge in snapshot.achievements)
                  SizedBox(
                    width: tileWidth,
                    child: _AchievementBadgeTile(
                      key: Key('achievement_badge_${badge.id.name}'),
                      badge: badge,
                      onTap: () => _showBadgeDetails(context, badge),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );

    if (!embeddedInCard) return content;

    return AppCard(
      key: const Key('profile_achievements_card'),
      padding: const EdgeInsets.all(16),
      child: content,
    );
  }
}

class _AchievementBadgeTile extends StatelessWidget {
  final AchievementBadge badge;
  final VoidCallback onTap;

  const _AchievementBadgeTile({
    super.key,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool unlocked = badge.isUnlocked;

    return Material(
      color: unlocked
          ? badge.accentColor.withValues(alpha: 0.11)
          : colors.surfaceElevated,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: unlocked
                  ? badge.accentColor.withValues(alpha: 0.45)
                  : colors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: unlocked ? badge.accentColor : colors.card,
                      shape: BoxShape.circle,
                      border: unlocked
                          ? null
                          : Border.all(color: colors.border),
                    ),
                    child: Icon(
                      badge.icon,
                      size: 18,
                      color: unlocked ? Colors.white : colors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (unlocked)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.successSurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          T.t('Zdobyto'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.success,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: Text(
                        '${badge.currentValue}/${badge.targetValue}',
                        textAlign: TextAlign.end,
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                T.t(badge.titleKey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                T.t(badge.descriptionKey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  fontSize: 10.5,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: badge.progressRatio,
                  minHeight: 4.5,
                  backgroundColor: colors.card,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    unlocked ? badge.accentColor : colors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Otwiera pełnoekranowy dolny arkusz wszystkich 12 odznak osiągnięć z poziomu Dashboardu.
Future<void> showAllAchievementsSheet(
  BuildContext context, {
  required GamificationSnapshot snapshot,
}) {
  final colors = context.appColors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => FractionallySizedBox(
      heightFactor: 0.88,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: Container(
            key: const Key('achievements_modal_sheet'),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          T.t('Odznaki osiągnięć'),
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: T.t('Zamknij'),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    child: AchievementsShowcaseCard(
                      snapshot: snapshot,
                      embeddedInCard: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
