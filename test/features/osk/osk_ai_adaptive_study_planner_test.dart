import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_ai_adaptive_study_planner_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_daily_study_plan_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const OskAiAdaptiveStudyPlannerService planner =
      OskAiAdaptiveStudyPlannerService.instance;

  group('OskAiAdaptiveStudyPlannerService', () {
    test('generates 30-day long-term plan with 3 tasks within 20-35 min', () {
      final OskAdaptiveStudyPlan plan = planner.generateDailyPlan(
        const OskStudyPlannerInput(
          daysUntilExam: 30,
          completedModulesCount: 4,
          passedModuleNumbers: <int>{1, 2, 3, 4},
          unresolvedMistakesCount: 6,
          topTrapsMasteredCount: 25,
        ),
      );

      expect(plan.daysUntilExam, 30);
      expect(plan.mode, OskDailyPlanMode.longTerm);
      expect(plan.isEmergencyMode, isFalse);
      expect(plan.remainingModulesCount, 11);
      expect(plan.recommendedModulesPerDay, 1);
      expect(plan.totalEstimatedMinutes, inInclusiveRange(20, 35));
      expect(plan.tasks, hasLength(3));

      expect(plan.tasks[0].kind, OskDailyTaskKind.lectureModule);
      expect(plan.tasks[0].actionType, OskDailyTaskActionType.openModule);
      expect(plan.tasks[0].targetModuleNumber, 5);
      expect(plan.tasks[0].titlePl, contains('Moduł 05'));

      expect(plan.tasks[1].kind, OskDailyTaskKind.weakPointsPractice);
      expect(
        plan.tasks[1].actionType,
        OskDailyTaskActionType.openThematicCategory,
      );
      expect(plan.tasks[1].targetQuestionCount, 20);

      expect(plan.tasks[2].kind, OskDailyTaskKind.wordExamSimulation);
      expect(plan.tasks[2].actionType, OskDailyTaskActionType.startWordExam);
      expect(plan.tasks[2].titlePl, contains('68/74'));
    });

    test('generates 10-day balanced plan accelerating module pace', () {
      final OskAdaptiveStudyPlan plan = planner.generateDailyPlan(
        const OskStudyPlannerInput(
          daysUntilExam: 10,
          completedModulesCount: 3,
          passedModuleNumbers: <int>{1, 2, 3},
          unresolvedMistakesCount: 15,
          topTrapsMasteredCount: 40,
          weakestCategoryIndex: 7,
        ),
      );

      expect(plan.daysUntilExam, 10);
      expect(plan.mode, OskDailyPlanMode.balanced);
      expect(plan.isEmergencyMode, isFalse);
      expect(plan.remainingModulesCount, 12);
      expect(plan.recommendedModulesPerDay, 2);
      expect(plan.totalEstimatedMinutes, inInclusiveRange(20, 35));
      expect(plan.tasks, hasLength(3));

      expect(plan.tasks[0].targetModuleNumber, 4);
      expect(plan.tasks[1].kind, OskDailyTaskKind.mistakesCleanup);
      expect(
        plan.tasks[1].actionType,
        OskDailyTaskActionType.openMistakesReview,
      );
      expect(plan.tasks[1].titlePl, contains('15 błędów'));
      expect(plan.tasks[2].kind, OskDailyTaskKind.wordExamSimulation);
    });

    test(
      'switches automatically to emergency 72h mode when 2 days remain',
      () {
        final OskAdaptiveStudyPlan plan = planner.generateDailyPlan(
          const OskStudyPlannerInput(
            daysUntilExam: 2,
            completedModulesCount: 11,
            unresolvedMistakesCount: 9,
            topTrapsMasteredCount: 62,
          ),
        );

        expect(plan.daysUntilExam, 2);
        expect(plan.mode, OskDailyPlanMode.emergency72h);
        expect(plan.isEmergencyMode, isTrue);
        expect(
          plan.headlinePl,
          '🚨 Tryb Ratunkowy Ostatnich 72 Godzin przed WORD',
        );
        expect(plan.totalEstimatedMinutes, inInclusiveRange(20, 35));
        expect(plan.tasks, hasLength(3));

        expect(plan.tasks[0].kind, OskDailyTaskKind.topTrapsDrill);
        expect(plan.tasks[0].actionType, OskDailyTaskActionType.openTopTraps);

        expect(plan.tasks[1].kind, OskDailyTaskKind.twinSignsDuel);
        expect(plan.tasks[1].actionType, OskDailyTaskActionType.openTwinSigns);

        expect(plan.tasks[2].kind, OskDailyTaskKind.mistakesCleanup);
        expect(
          plan.tasks[2].actionType,
          OskDailyTaskActionType.openMistakesReview,
        );
        expect(plan.tasks[2].titlePl, contains('9 własnych błędów'));
      },
    );

    test('computes daysUntilExam safely and handles completed 15/15 edge case', () {
      final DateTime now = DateTime(2026, 11, 22, 17, 0);
      expect(
        OskAiAdaptiveStudyPlannerService.computeDaysUntilExam(null, now: now),
        14,
      );
      expect(
        OskAiAdaptiveStudyPlannerService.computeDaysUntilExam(
          DateTime(2026, 11, 24, 9, 0),
          now: now,
        ),
        2,
      );
      expect(
        OskAiAdaptiveStudyPlannerService.computeDaysUntilExam(
          DateTime(2026, 11, 20),
          now: now,
        ),
        0,
      );

      final OskAdaptiveStudyPlan completedPlan = planner.generateDailyPlan(
        const OskStudyPlannerInput(
          daysUntilExam: 12,
          completedModulesCount: 15,
          unresolvedMistakesCount: 0,
          topTrapsMasteredCount: 100,
        ),
      );
      expect(completedPlan.remainingModulesCount, 0);
      expect(completedPlan.recommendedModulesPerDay, 0);
      expect(completedPlan.tasks, hasLength(3));
      expect(completedPlan.tasks[0].actionType, OskDailyTaskActionType.openTopTraps);
    });
  });

  group('OskDailyStudyPlanCard widget', () {
    testWidgets(
      'renders 3 tasks and emergency 72h banner and triggers task callback',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCourseRepository courseRepo = OskCourseRepository.detached();
        final ProgressRepository progressRepo = ProgressRepository.detached();
        final QuestionRepository questionRepo = QuestionRepository.detached();

        OskDailyPlanTask? tappedTask;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: OskDailyStudyPlanCard(
                    courseRepository: courseRepo,
                    progressRepository: progressRepo,
                    questionRepository: questionRepo,
                    daysUntilExamOverride: 2,
                    completedModulesOverride: 10,
                    unresolvedMistakesOverride: 7,
                    topTrapsMasteredOverride: 55,
                    onTaskTap: (OskDailyPlanTask task) => tappedTask = task,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_daily_study_plan_card')),
          findsOneWidget,
        );
        expect(
          find.text('🚨 Tryb Ratunkowy Ostatnich 72 Godzin przed WORD'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_daily_plan_task_1')), findsOneWidget);
        expect(find.byKey(const Key('osk_daily_plan_task_2')), findsOneWidget);
        expect(find.byKey(const Key('osk_daily_plan_task_3')), findsOneWidget);

        await tester.tap(find.byKey(const Key('osk_daily_plan_task_btn_1')));
        await tester.pump();
        expect(tappedTask?.stepNumber, 1);
        expect(tappedTask?.actionType, OskDailyTaskActionType.openTopTraps);
      },
    );
  });
}
