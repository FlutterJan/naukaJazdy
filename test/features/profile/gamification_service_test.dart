import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ExamHistoryRepository.instance.resetCache();
    GamificationService.instance.resetCache();
  });

  group('GamificationService Duolingo Rules & Persistence', () {
    test(
        'qualifies daily streak only with >= 20 questions or >= 1 exam, builds Pn..Nd week strip, and computes 35/50 Daily Goal',
        () {
      final today = DateTime(2026, 11, 12); // Czwartek (weekday 4)
      final daily = <String, DailyActivityRecord>{
        // Poniedziałek: tylko 19 pytań i 0 egzaminów -> NIE zalicza passy!
        '2026-11-09': const DailyActivityRecord(questionsAnswered: 19, examsCompleted: 0),
        // Wtorek: 1 egzamin próbny (nawet przy 0 luźnych pytaniach) -> ZALICZA!
        '2026-11-10': const DailyActivityRecord(questionsAnswered: 0, examsCompleted: 1),
        // Środa: 20 pytań -> ZALICZA!
        '2026-11-11': const DailyActivityRecord(questionsAnswered: 20, examsCompleted: 0),
        // Czwartek (dziś): 35 pytań -> ZALICZA i 35 / 50 celu dziennego!
        '2026-11-12': const DailyActivityRecord(questionsAnswered: 35, examsCompleted: 0),
      };

      final snap = GamificationService.computeSnapshot(
        dailyRecords: daily,
        dailyGoalTarget: 50,
        now: today,
      );

      // Wt, Śr, Cz = 3 dni (Poniedziałek z 19 pytaniami przerywa ciąg wcześniej)
      expect(snap.currentStreakDays, 3);
      expect(snap.isTodayQualifiedForStreak, isTrue);
      expect(snap.todayQuestionsCount, 35);
      expect(snap.dailyGoalTarget, 50);
      expect(snap.dailyGoalRatio, closeTo(0.70, 0.001));
      expect(snap.isDailyGoalCompleted, isFalse);

      expect(snap.weekDays, hasLength(7));
      expect(
        snap.weekDays.map((d) => d.shortLabelKey).toList(),
        equals(const <String>['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd']),
      );
      expect(snap.weekDays[0].isCompleted, isFalse);
      expect(snap.weekDays[0].isPartial, isTrue); // 19/20 pytań = aktywność częściowa
      expect(snap.weekDays[1].isCompleted, isTrue); // Wtorek (1 egzamin)
      expect(snap.weekDays[2].isCompleted, isTrue); // Środa (20 pyt.)
      expect(snap.weekDays[3].isCompleted, isTrue); // Czwartek (35 pyt.)
      expect(snap.weekDays[3].isToday, isTrue);
      expect(snap.weekDays[4].isFuture, isTrue); // Piątek
    });

    test('tracks all 12 achievements including 5 signature Duolingo badges',
        () {
      final today = DateTime(2026, 11, 12);
      final sevenDays = <String, DailyActivityRecord>{
        for (int i = 0; i < 7; i++)
          GamificationService.dateKeyFor(today.subtract(Duration(days: i))):
              const DailyActivityRecord(questionsAnswered: 50),
      };

      final attempts = <ExamAttempt>[
        for (int i = 0; i < 3; i++)
          ExamAttempt(
            id: 'full_$i',
            date: today.subtract(Duration(days: i)),
            licenseCategory: 'B',
            score: i == 0 ? 74 : 70,
            maxPoints: 74,
            passed: true,
            durationSeconds: 600,
          ),
        ExamAttempt(
          id: 'sprint_1',
          date: today,
          licenseCategory: 'B',
          score: 23,
          maxPoints: WordExamGenerator.sprintMaxPoints,
          passed: true,
          durationSeconds: 120,
        ),
      ];

      final snap = GamificationService.computeSnapshot(
        dailyRecords: sevenDays,
        dailyGoalTarget: 50,
        examAttempts: attempts,
        signQuizBestScore: 10,
        coveredCategoriesCount: 22,
        suddenDeathBestStreak: 15,
        best3PtCorrectStreak: 50,
        now: today,
      );

      expect(snap.achievements, hasLength(13));
      expect(snap.unlockedCount, 12);

      final Map<AchievementId, AchievementBadge> byId = {
        for (final a in snap.achievements) a.id: a,
      };
      expect(byId[AchievementId.firstWheel]?.titleKey, 'Pierwsze Kółko');
      expect(byId[AchievementId.signMaster]?.titleKey, 'Mistrz Znaków');
      expect(byId[AchievementId.sniper74]?.titleKey, 'Snajper 74/74');
      expect(byId[AchievementId.trapSlayer]?.titleKey, 'Pogromca Pułapek');
      expect(byId[AchievementId.streak7Days]?.titleKey, '7 Dni w Gazie');
      expect(
        snap.achievements
            .where((b) => b.id != AchievementId.wordStressResistant)
            .every((b) => b.isUnlocked),
        isTrue,
      );
    });

    test('persists daily question counters and resets 3-pt error-free streak on mistake',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final service = GamificationService.detached();
      await service.ensureInitialized(prefs: prefs);

      final day = DateTime(2026, 11, 10, 10, 0);
      for (int i = 0; i < 4; i++) {
        await service.recordQuestionAnswered(
          isCorrect: true,
          points: 3,
          timestamp: day,
          prefs: prefs,
        );
      }
      // Błąd przerywa aktualną serię, ale zachowuje rekord (4)
      await service.recordQuestionAnswered(
        isCorrect: false,
        points: 3,
        timestamp: day,
        prefs: prefs,
      );
      await service.recordQuestionAnswered(
        isCorrect: true,
        points: 3,
        timestamp: day,
        prefs: prefs,
      );

      // Odtwarzamy z nowej instancji na tych samych SharedPreferences
      final reloaded = GamificationService.detached();
      final snap = reloaded.buildSnapshot(
        licenseCategory: LicenseCategory.b,
        dailyGoal: DailyStudyGoal.regular,
        prefs: prefs,
        now: day,
      );
      expect(snap.todayQuestionsCount, 6);
      expect(snap.current3PtCorrectStreak, 1);
      expect(snap.best3PtCorrectStreak, 4);
    });
  });

  group('DashboardScreen & ProfileScreen Gamification UI', () {
    testWidgets(
        'renders Daily Goal Ring (35 / 50), animated Pn..Nd Weekly Calendar & 12 Achievement Badges without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
        AppSettingsNotifier.keyDailyGoalMinutes: 15, // 50 pytań/dzień
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
        await ExamHistoryRepository.instance.ensureInitialized(prefs: prefs);
        await GamificationService.instance.ensureInitialized(prefs: prefs);

        // Wpisujemy 35 pytań rozwiązanych dzisiaj + 1 egzamin próbny
        final now = DateTime.now();
        for (int i = 0; i < 35; i++) {
          await GamificationService.instance.recordQuestionAnswered(
            isCorrect: true,
            points: 2,
            timestamp: now,
            prefs: prefs,
          );
        }
        await ExamHistoryRepository.instance.recordAttempt(
          licenseCategory: 'B',
          score: 74,
          maxPoints: 74,
          passed: true,
          durationSeconds: 500,
          date: now,
          prefs: prefs,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Dashboard: Dzienny Cel Ring (35 / 50 pytań dzisiaj) + Kalendarz Pn..Nd
      expect(
        find.byKey(const Key('dashboard_daily_gamification_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dashboard_daily_goal_ring')), findsOneWidget);
      expect(find.text('35 / 50 pytań dzisiaj'), findsOneWidget);

      final calendar = find.byKey(const Key('dashboard_weekly_calendar'));
      expect(calendar, findsOneWidget);
      for (final dayLabel in const <String>[
        'Pn',
        'Wt',
        'Śr',
        'Cz',
        'Pt',
        'So',
        'Nd',
      ]) {
        expect(
          find.descendant(of: calendar, matching: find.text(dayLabel)),
          findsOneWidget,
        );
      }

      // 2. Otwarcie wszystkich 12 odznak z poziomu Dashboardu
      await tester.ensureVisible(
        find.byKey(const Key('dashboard_achievements_banner')),
      );
      await tester.tap(find.byKey(const Key('dashboard_achievements_banner')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('achievements_modal_sheet')), findsOneWidget);
      expect(find.text('Pierwsze Kółko'), findsOneWidget);
      expect(find.text('Snajper 74/74'), findsOneWidget);
      expect(find.text('Mistrz Znaków'), findsOneWidget);
      expect(find.text('Pogromca Pułapek'), findsOneWidget);
      expect(find.text('7 Dni w Gazie'), findsOneWidget);

      Navigator.of(tester.element(find.byKey(const Key('achievements_modal_sheet'))))
          .pop();
      await tester.pumpAndSettle();

      // 3. Profil: Kalendarz Tygodnia, wybór Dziennego Celu i wszystkie 12 odznak
      final navBar = find.byType(NavigationBar);
      await tester.tap(find.descendant(of: navBar, matching: find.text('Profil')));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile_streak_card')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile_streak_card')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('profile_achievements_card')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('profile_achievements_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('achievement_badge_firstWheel')), findsOneWidget);
      expect(
        find.byKey(const Key('achievement_badge_allTopicsVeteran')),
        findsOneWidget,
      );
    });
  });
}
