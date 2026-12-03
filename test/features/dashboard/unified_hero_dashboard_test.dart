import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/dashboard/widgets/desktop_bento_dashboard.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/widgets/compact_osk_status_strip.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_daily_study_plan_card.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/profile/services/word_pass_probability_calculator.dart';
import 'package:nauka_jazdy/features/profile/widgets/word_pass_probability_gauge_card.dart';
import 'package:nauka_jazdy/shared/widgets/progress_bar.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _initTestRepositories({
  Map<String, Object> initialPrefs = const <String, Object>{},
}) async {
  T.aktualnyJezyk = 0;
  SharedPreferences.setMockInitialValues(<String, Object>{
    'onboarding_completed': true,
    'kategoriaIndex': LicenseCategory.b.legacyIndex,
    'jezykIndex': AppLanguage.pl.legacyIndex,
    ...initialPrefs,
  });

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await QuestionRepository.instance.ensureInitialized();
  await ProgressRepository.instance.ensureInitialized();
  await RoadSignRepository.instance.ensureInitialized();
  await OskCourseRepository.instance.ensureInitialized();
  return prefs;
}

Widget _buildRouterApp({
  required SharedPreferences prefs,
  ThemeData? theme,
}) {
  final GoRouter router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/profile/statistics',
        builder: (_, __) => const Scaffold(body: Text('STATISTICS_SCREEN')),
      ),
      GoRoute(
        path: '/learn/category/:categoryId',
        builder: (_, __) => const Scaffold(body: Text('CATEGORY_SCREEN')),
      ),
      GoRoute(
        path: '/learn/traps',
        builder: (_, __) => const Scaffold(body: Text('TRAPS_SCREEN')),
      ),
      GoRoute(
        path: '/learn/saved',
        builder: (_, __) => const Scaffold(body: Text('SAVED_SCREEN')),
      ),
      GoRoute(
        path: '/learn/search',
        builder: (_, __) => const Scaffold(body: Text('SEARCH_SCREEN')),
      ),
      GoRoute(
        path: '/learn/flashcards',
        builder: (_, __) => const Scaffold(body: Text('FLASHCARDS_SCREEN')),
      ),
      GoRoute(
        path: '/learn',
        builder: (_, __) => const Scaffold(body: Text('LEARN_SCREEN')),
      ),
      GoRoute(
        path: '/exam',
        builder: (_, __) => const Scaffold(body: Text('EXAM_SCREEN')),
      ),
      GoRoute(
        path: '/exam/simulation/:id',
        builder: (_, __) => const Scaffold(body: Text('SIMULATION_SCREEN')),
      ),
      GoRoute(
        path: '/knowledge',
        builder: (_, __) => const Scaffold(body: Text('KNOWLEDGE_SCREEN')),
      ),
      GoRoute(
        path: '/osk/course',
        builder: (_, __) => const Scaffold(body: Text('OSK_COURSE_SCREEN')),
      ),
      GoRoute(
        path: '/paywall',
        builder: (_, __) => const Scaffold(body: Text('PAYWALL_SCREEN')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
    child: MaterialApp.router(
      theme: theme ?? AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GlobalCommandPaletteDialog.resetShowingStateForTest();
  });

  group('UnifiedHeroNextStepCard & DashboardScreen consolidation', () {
    testWidgets(
      'konsoliduje 3 karty w 1 UnifiedHeroNextStepCard i rozwija szczegóły AI + plan dnia po kliknięciu',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories(
            initialPrefs: <String, Object>{
              'test_result_kat_1_index_0':
                  jsonEncode({'score': 70, 'maxPoints': 74}),
              'last_test_score_kat_1': 70,
            },
          );
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(393, 852);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_buildRouterApp(prefs: prefs));
        await tester.pumpAndSettle();

        // Karta Hero jest widoczna od razu; szczegółowe raporty są zwinięte domyślnie.
        expect(
          find.byKey(const Key('unified_hero_next_step_card')),
          findsOneWidget,
        );
        expect(find.byType(UnifiedHeroNextStepCard), findsOneWidget);
        expect(
          find.byKey(const Key('dashboard_open_statistics_gauge')),
          findsOneWidget,
        );
        expect(find.byType(ProgressBar), findsOneWidget);
        expect(
          find.byKey(const Key('unified_hero_daily_streak_strip')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('unified_hero_recommended_step_text')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('unified_hero_continue_cta')),
          findsOneWidget,
        );

        // Domyślnie obie ciężkie karty są schowane w rozwijanym panelu.
        expect(
          find.byKey(const Key('word_pass_probability_gauge_card')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('osk_daily_study_plan_card')),
          findsNothing,
        );

        // Kliknięcie przełącznika rozwija raport AI i 3-krokowy plan dnia.
        final Finder toggleFinder = find.byKey(
          const Key('dashboard_expand_ai_plan_toggle'),
        );
        await tester.ensureVisible(toggleFinder);
        await tester.pumpAndSettle();
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('unified_hero_expanded_panel')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_daily_study_plan_card')),
          findsOneWidget,
        );
        expect(find.byType(OskDailyStudyPlanCard), findsOneWidget);
        expect(
          find.byKey(const Key('osk_daily_plan_task_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_daily_plan_task_2')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_daily_plan_task_3')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('word_pass_probability_gauge_card')),
          findsOneWidget,
        );
        expect(find.byType(WordPassProbabilityGaugeCard), findsOneWidget);

        // Ponowne kliknięcie zwija szczegóły.
        await tester.ensureVisible(toggleFinder);
        await tester.pumpAndSettle();
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('word_pass_probability_gauge_card')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('osk_daily_study_plan_card')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'przycisk lupki w _DashboardTopBar otwiera GlobalCommandPaletteDialog',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories();
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(393, 852);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_buildRouterApp(prefs: prefs));
        await tester.pumpAndSettle();

        final Finder searchBtn = find.byKey(
          const Key('dashboard_global_search_button'),
        );
        expect(searchBtn, findsOneWidget);

        await tester.tap(searchBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('global_command_palette_input')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renderuje się bez przepełnienia na 375x667 w Jasnym i Ciemnym Motywie (także z reduceMotion)',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories();
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(375, 667);
        addTearDown(tester.view.reset);

        for (final ThemeData theme in <ThemeData>[
          AppTheme.lightTheme,
          AppTheme.darkTheme,
        ]) {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(375, 667),
                disableAnimations: true,
              ),
              child: _buildRouterApp(prefs: prefs, theme: theme),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('unified_hero_next_step_card')),
            findsOneWidget,
          );

          final Finder toggleFinder = find.byKey(
            const Key('dashboard_expand_ai_plan_toggle'),
          );
          await tester.ensureVisible(toggleFinder);
          await tester.pumpAndSettle();
          await tester.tap(toggleFinder);
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('word_pass_probability_gauge_card')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'UnifiedHeroNextStepCard wywołuje onOpenStats, onContinueTap i prezentuje odliczanie do egzaminu',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories();
        });

        bool statsTapped = false;
        bool continueTapped = false;

        final WordPassPredictionReport report =
            const WordPassProbabilityCalculator().calculate(
          const WordPassPredictionInput(licenseCode: 'B'),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: UnifiedHeroNextStepCard(
                    data: const UnifiedHeroNextStepData(
                      passChancePercent: 78,
                      overallProgress: 0.65,
                      answeredQuestions: 450,
                      totalQuestions: 1000,
                      completedTestsCount: 3,
                      resumeCategoryTitle: 'Pierwszeństwo przejazdu',
                    ),
                    gamification: const GamificationSnapshot(
                      currentStreakDays: 4,
                      bestStreakDays: 7,
                      isTodayQualifiedForStreak: true,
                      todayQuestionsCount: 25,
                      todayExamsCount: 1,
                      dailyGoalTarget: 50,
                      weekDays: <WeekDayActivity>[],
                      achievements: <AchievementBadge>[],
                      current3PtCorrectStreak: 3,
                      best3PtCorrectStreak: 5,
                    ),
                    wordPassReport: report,
                    examDate: DateTime.now().add(const Duration(days: 5)),
                    onOpenStats: () => statsTapped = true,
                    onContinueTap: () => continueTapped = true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('78%'), findsOneWidget);
        expect(find.text('Cel dnia: 25/50'), findsOneWidget);
        expect(find.text('4 dni'), findsOneWidget);
        expect(find.text('Do egzaminu zostało 5 dni.'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('dashboard_open_statistics_gauge')),
        );
        await tester.pump();
        expect(statsTapped, isTrue);

        await tester.tap(find.byKey(const Key('unified_hero_continue_cta')));
        await tester.pump();
        expect(continueTapped, isTrue);
      },
    );

    testWidgets(
      'ukrywa banery OSK (CompactOskStatusStrip, MobileOskCourseBanner, OskPassCard) w trybie selfStudyB2c bez vouchera i pokazuje je dla oskSchoolStudent lub aktywnego vouchera',
      (WidgetTester tester) async {
        // 1. Tryb B2C bez vouchera (mobile): brak banerów OSK
        late SharedPreferences b2cPrefs;
        await tester.runAsync(() async {
          b2cPrefs = await _initTestRepositories(
            initialPrefs: <String, Object>{
              AppSettingsKeys.userJourneyMode:
                  AppUserJourneyMode.selfStudyB2c.name,
            },
          );
          SubscriptionService.instance.loadFromPrefs(b2cPrefs);
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(393, 852);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_buildRouterApp(prefs: b2cPrefs));
        await tester.pumpAndSettle();

        expect(find.byType(CompactOskStatusStrip), findsNothing);
        expect(find.byType(MobileOskCourseBanner), findsNothing);
        expect(find.byKey(const Key('mobile_osk_course_banner')), findsNothing);

        // 1b. Tryb B2C bez vouchera (desktop >= 1024px): brak paska OSK i OskPassCard
        tester.view.physicalSize = const Size(1440, 900);
        await tester.pumpWidget(_buildRouterApp(prefs: b2cPrefs));
        await tester.pumpAndSettle();

        expect(find.byType(CompactOskStatusStrip), findsNothing);
        expect(
          find.byKey(const Key('desktop_bento_osk_pass_card')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('desktop_bento_hero_card')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // 2. Tryb oskSchoolStudent (mobile i desktop): banery OSK są widoczne
        late SharedPreferences oskPrefs;
        await tester.runAsync(() async {
          oskPrefs = await _initTestRepositories(
            initialPrefs: <String, Object>{
              AppSettingsKeys.userJourneyMode:
                  AppUserJourneyMode.oskSchoolStudent.name,
            },
          );
          SubscriptionService.instance.loadFromPrefs(oskPrefs);
        });

        tester.view.physicalSize = const Size(393, 852);
        await tester.pumpWidget(_buildRouterApp(prefs: oskPrefs));
        await tester.pumpAndSettle();

        expect(find.byType(CompactOskStatusStrip), findsOneWidget);
        expect(find.byType(MobileOskCourseBanner), findsOneWidget);
        expect(
          find.byKey(const Key('mobile_osk_course_banner')),
          findsOneWidget,
        );

        tester.view.physicalSize = const Size(1440, 900);
        await tester.pumpWidget(_buildRouterApp(prefs: oskPrefs));
        await tester.pumpAndSettle();

        expect(find.byType(CompactOskStatusStrip), findsOneWidget);
        expect(
          find.byKey(const Key('desktop_bento_osk_pass_card')),
          findsOneWidget,
        );

        // 3. Tryb B2C + aktywny voucher OSK: banery OSK są widoczne
        late SharedPreferences voucherPrefs;
        await tester.runAsync(() async {
          voucherPrefs = await _initTestRepositories(
            initialPrefs: <String, Object>{
              AppSettingsKeys.userJourneyMode:
                  AppUserJourneyMode.selfStudyB2c.name,
              SubscriptionService.keyIsProUser: true,
              SubscriptionService.keyEntitlementSource:
                  EntitlementSource.oskSchoolVoucher.name,
              SubscriptionService.keyOskVoucherExpiresAtMs: DateTime.now()
                  .add(const Duration(days: 30))
                  .millisecondsSinceEpoch,
            },
          );
          SubscriptionService.instance.loadFromPrefs(voucherPrefs);
        });

        tester.view.physicalSize = const Size(393, 852);
        await tester.pumpWidget(_buildRouterApp(prefs: voucherPrefs));
        await tester.pumpAndSettle();

        expect(find.byType(CompactOskStatusStrip), findsOneWidget);
        expect(find.byType(MobileOskCourseBanner), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
