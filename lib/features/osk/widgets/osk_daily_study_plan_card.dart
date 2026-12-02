import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_ai_adaptive_study_planner_service.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';

/// Karta Adaptacyjnego Planera Nauki AI „Zdaję za X dni”.
///
/// Prezentuje 3 konkretne, osiągalne w 20–35 minut zadania na dziś
/// oraz automatycznie przełącza się w „🚨 Tryb Ratunkowy Ostatnich 72 Godzin przed WORD”,
/// gdy do egzaminu zostało `<= 3 dni`.
class OskDailyStudyPlanCard extends ConsumerWidget {
  final EdgeInsetsGeometry margin;
  final OskCourseRepository? courseRepository;
  final ProgressRepository? progressRepository;
  final QuestionRepository? questionRepository;
  final OskAiAdaptiveStudyPlannerService plannerService;
  final int? daysUntilExamOverride;
  final int? completedModulesOverride;
  final int? unresolvedMistakesOverride;
  final int? topTrapsMasteredOverride;
  final ValueChanged<OskDailyPlanTask>? onTaskTap;

  const OskDailyStudyPlanCard({
    super.key,
    this.margin = EdgeInsets.zero,
    this.courseRepository,
    this.progressRepository,
    this.questionRepository,
    this.plannerService = OskAiAdaptiveStudyPlannerService.instance,
    this.daysUntilExamOverride,
    this.completedModulesOverride,
    this.unresolvedMistakesOverride,
    this.topTrapsMasteredOverride,
    this.onTaskTap,
  });

  ({int topTrapsMastered, int unresolvedMistakes, int? weakestCategoryIdx})
      _computeLiveMetrics({
    required String licenseCode,
    required ProgressRepository progressRepo,
    required QuestionRepository questionRepo,
  }) {
    int trapsMastered = topTrapsMasteredOverride ?? 0;
    int wrongCount = unresolvedMistakesOverride ?? 0;
    int? weakestCategoryIdx;

    if ((topTrapsMasteredOverride == null ||
            unresolvedMistakesOverride == null) &&
        questionRepo.isInitialized &&
        progressRepo.isInitialized) {
      final List<QuestionModel> allQuestions =
          questionRepo.getAllQuestionsForLicense(licenseCode);
      final Map<int, QuestionProgress> progressMap =
          progressRepo.getProgressMapForLicense(licenseCode);

      if (topTrapsMasteredOverride == null) {
        int counted = 0;
        for (final QuestionModel q in allQuestions) {
          if (q.points == 3) {
            final QuestionStatus? status = progressMap[q.id]?.status;
            if (status != null && status != QuestionStatus.unseen) {
              counted++;
              if (counted >= 100) break;
            }
          }
        }
        trapsMastered = counted;
      }

      if (unresolvedMistakesOverride == null) {
        int wrong = 0;
        for (final QuestionModel q in allQuestions) {
          if (progressMap[q.id]?.status == QuestionStatus.wrong) {
            wrong++;
          }
        }
        wrongCount = wrong;
      }
    }

    if (progressRepo.isInitialized) {
      final int? lastCat = progressRepo.getLastThematicCategoryIndex(
        progressRepo.selectedLicenseIndex,
      );
      if (lastCat != null &&
          lastCat >= 0 &&
          lastCat <
              OskAiAdaptiveStudyPlannerService.thematicCategoryTitlesPl.length) {
        weakestCategoryIdx = lastCat;
      }
    }

    return (
      topTrapsMastered: trapsMastered,
      unresolvedMistakes: wrongCount,
      weakestCategoryIdx: weakestCategoryIdx,
    );
  }

  Future<void> _pickExamDate(BuildContext context, WidgetRef ref) async {
    HapticService.lightImpact();
    final DateTime now = DateTime.now();
    final DateTime initial = ref.read(appSettingsProvider).examDate ??
        now.add(const Duration(days: 14));
    final DateTime firstDate = DateTime(now.year, now.month, now.day);
    final DateTime lastDate = now.add(const Duration(days: 365));
    final DateTime clampedInitial = initial.isBefore(firstDate)
        ? firstDate
        : (initial.isAfter(lastDate) ? lastDate : initial);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Wybierz datę egzaminu WORD / OSK',
      confirmText: 'Zapisz',
      cancelText: 'Anuluj',
    );
    if (picked != null) {
      await ref.read(appSettingsProvider.notifier).setExamDate(picked);
    }
  }

  void _handleTaskAction(
    BuildContext context,
    OskDailyPlanTask task,
    OskStudentCourseProgress progress,
  ) {
    HapticService.lightImpact();
    if (onTaskTap != null) {
      onTaskTap!(task);
      return;
    }

    switch (task.actionType) {
      case OskDailyTaskActionType.openModule:
        final int targetNum = task.targetModuleNumber ?? 1;
        const List<OskModule> allModules =
            OskCourseCurriculumCatalog.allModules;
        final OskModule module = allModules.firstWhere(
          (OskModule m) => m.moduleNumber == targetNum,
          orElse: () => allModules.first,
        );
        if (!progress.isModuleUnlocked(module.moduleNumber)) {
          context.go('/osk/course');
          return;
        }
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => OskLecturePlayerScreen(
              module: module,
              repository: courseRepository ?? OskCourseRepository.instance,
            ),
          ),
        );
      case OskDailyTaskActionType.openThematicCategory:
        final int catIndex = (task.targetThematicCategoryIndex ?? 7).clamp(0, 21);
        context.push('/learn/category/$catIndex');
      case OskDailyTaskActionType.startWordExam:
        context.push('/exam/simulation/-1');
      case OskDailyTaskActionType.openTopTraps:
        context.push('/learn/traps');
      case OskDailyTaskActionType.openTwinSigns:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const RoadSignQuizScreen(
              initialMode: RoadSignQuizMode.twinSigns,
            ),
          ),
        );
      case OskDailyTaskActionType.openMistakesReview:
        context.push('/learn/saved?tab=mistakes');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    ref.watch(progressRevisionProvider);

    final OskCourseRepository resolvedCourseRepo =
        courseRepository ?? OskCourseRepository.instance;
    final ProgressRepository resolvedProgressRepo =
        progressRepository ?? ProgressRepository.instance;
    final QuestionRepository resolvedQuestionRepo =
        questionRepository ?? QuestionRepository.instance;

    return ValueListenableBuilder<OskStudentCourseProgress>(
      valueListenable: resolvedCourseRepo.progressNotifier,
      builder: (
        BuildContext context,
        OskStudentCourseProgress courseProgress,
        Widget? _,
      ) {
        final metrics = _computeLiveMetrics(
          licenseCode: settings.licenseCategory.code,
          progressRepo: resolvedProgressRepo,
          questionRepo: resolvedQuestionRepo,
        );

        final int daysUntilExam = daysUntilExamOverride ??
            OskAiAdaptiveStudyPlannerService.computeDaysUntilExam(
              settings.examDate,
            );
        final Set<int> passedModuleNumbers = <int>{
          for (final OskModule module in OskCourseCurriculumCatalog.allModules)
            if ((courseProgress.moduleQuizBestScores[module.moduleNumber] ??
                    0) >=
                module.passingQuizScorePercent)
              module.moduleNumber,
        };
        final int completedModules =
            completedModulesOverride ?? passedModuleNumbers.length;

        final OskAdaptiveStudyPlan plan = plannerService.generateDailyPlan(
          OskStudyPlannerInput(
            daysUntilExam: daysUntilExam,
            completedModulesCount: completedModules,
            passedModuleNumbers: passedModuleNumbers,
            unresolvedMistakesCount: metrics.unresolvedMistakes,
            topTrapsMasteredCount: metrics.topTrapsMastered,
            weakestCategoryIndex: metrics.weakestCategoryIdx,
            curriculumModules: OskCourseCurriculumCatalog.allModules,
          ),
        );

        return _buildCard(
          context: context,
          ref: ref,
          plan: plan,
          hasExamDate: settings.examDate != null || daysUntilExamOverride != null,
          courseProgress: courseProgress,
        );
      },
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required WidgetRef ref,
    required OskAdaptiveStudyPlan plan,
    required bool hasExamDate,
    required OskStudentCourseProgress courseProgress,
  }) {
    final AppColorExtension colors = context.appColors;
    final bool isEmergency = plan.isEmergencyMode;
    final Color accentColor = isEmergency ? colors.error : colors.primary;
    final Color badgeBg = isEmergency
        ? colors.error.withValues(alpha: 0.12)
        : colors.primary.withValues(alpha: 0.10);
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return AnimatedContainer(
      key: const Key('osk_daily_study_plan_card'),
      duration: animDuration,
      curve: Curves.easeOutCubic,
      margin: margin,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: isEmergency ? 0.55 : 0.35),
          width: isEmergency ? 1.8 : 1.3,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double textScale =
                  MediaQuery.textScalerOf(context).scale(1.0);
              final bool stackHeaderButton =
                  constraints.maxWidth < 340 || textScale >= 1.4;
              final Widget examDateButton = Semantics(
                button: true,
                label: hasExamDate
                    ? 'Zmień datę egzaminu'
                    : 'Ustaw datę egzaminu',
                child: OutlinedButton.icon(
                  key: const Key('osk_daily_plan_exam_date_btn'),
                  onPressed: () => _pickExamDate(context, ref),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    side: BorderSide(
                      color: accentColor.withValues(alpha: 0.4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    CupertinoIcons.calendar,
                    size: 16,
                    color: accentColor,
                  ),
                  label: Text(
                    hasExamDate
                        ? 'Za ${plan.daysUntilExam} dni'
                        : 'Ustaw datę',
                    style: AppTypography.labelMedium.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );

              final Widget titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    plan.headlinePl,
                    key: const Key('osk_daily_plan_headline'),
                    style: AppTypography.titleMedium.copyWith(
                      color: isEmergency ? colors.error : colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    plan.summaryPl,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              );

              final Widget badgeIcon = Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isEmergency
                      ? CupertinoIcons.exclamationmark_triangle_fill
                      : CupertinoIcons.sparkles,
                  color: accentColor,
                  size: 22,
                ),
              );

              if (stackHeaderButton) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        badgeIcon,
                        const SizedBox(width: 12),
                        Expanded(child: titleBlock),
                      ],
                    ),
                    const SizedBox(height: 10),
                    examDateButton,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  badgeIcon,
                  const SizedBox(width: 12),
                  Expanded(child: titleBlock),
                  const SizedBox(width: 8),
                  examDateButton,
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _MetricChip(
                icon: CupertinoIcons.clock_fill,
                label: 'Czas dziś: ~${plan.totalEstimatedMinutes} min',
                color: accentColor,
              ),
              _MetricChip(
                icon: CupertinoIcons.book_fill,
                label: 'Moduły: ${plan.completedModulesCount}/22',
                color: colors.success,
              ),
              _MetricChip(
                icon: CupertinoIcons.flame_fill,
                label:
                    'Pułapki: ${plan.topTrapsMasteredCount}/${plan.totalTopTrapsCount}',
                color: colors.warning,
              ),
              _MetricChip(
                icon: CupertinoIcons.arrow_counterclockwise_circle_fill,
                label: 'Błędy: ${plan.unresolvedMistakesCount}',
                color: plan.unresolvedMistakesCount > 0
                    ? colors.error
                    : colors.success,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...plan.tasks.map((OskDailyPlanTask task) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: task.stepNumber == plan.tasks.length ? 0 : 10,
              ),
              child: _DailyPlanTaskRow(
                task: task,
                accentColor: accentColor,
                onPressed: () =>
                    _handleTaskAction(context, task, courseProgress),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetricChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyPlanTaskRow extends StatelessWidget {
  final OskDailyPlanTask task;
  final Color accentColor;
  final VoidCallback onPressed;

  const _DailyPlanTaskRow({
    required this.task,
    required this.accentColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Container(
      key: Key('osk_daily_plan_task_${task.stepNumber}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool compactWidth = constraints.maxWidth < 520;
          final Widget infoBlock = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${task.stepNumber}',
                  style: AppTypography.labelMedium.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            '${task.categoryLabelPl} • ~${task.estimatedMinutes} min',
                            style: AppTypography.labelSmall.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task.titlePl,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task.subtitlePl,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final Widget actionBtn = Semantics(
            button: true,
            label: task.ctaLabelPl,
            child: FilledButton(
              key: Key('osk_daily_plan_task_btn_${task.stepNumber}'),
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(132, 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                task.ctaLabelPl,
                style: AppTypography.labelMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );

          if (compactWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                infoBlock,
                const SizedBox(height: 10),
                actionBtn,
              ],
            );
          }

          return Row(
            children: <Widget>[
              Expanded(child: infoBlock),
              const SizedBox(width: 12),
              actionBtn,
            ],
          );
        },
      ),
    );
  }
}
