import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _buildTestApp({
  required SharedPreferences prefs,
}) async {
  final GoRouter router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/learn',
        builder: (_, __) => const Scaffold(body: Text('LEARN')),
      ),
      GoRoute(
        path: '/learn/category/:categoryId',
        builder: (_, __) => const Scaffold(body: Text('CATEGORY')),
      ),
      GoRoute(
        path: '/learn/traps',
        builder: (_, __) => const Scaffold(body: Text('TRAPS')),
      ),
      GoRoute(
        path: '/learn/saved',
        builder: (_, __) => const Scaffold(body: Text('SAVED')),
      ),
      GoRoute(
        path: '/learn/search',
        builder: (_, __) => const Scaffold(body: Text('SEARCH')),
      ),
      GoRoute(
        path: '/learn/flashcards',
        builder: (_, __) => const Scaffold(body: Text('FLASHCARDS')),
      ),
      GoRoute(
        path: '/exam',
        builder: (_, __) => const Scaffold(body: Text('EXAM')),
      ),
      GoRoute(
        path: '/knowledge',
        builder: (_, __) => const Scaffold(body: Text('KNOWLEDGE')),
      ),
      GoRoute(
        path: '/knowledge/intersections',
        builder: (_, __) => const Scaffold(body: Text('INTERSECTIONS')),
      ),
      GoRoute(
        path: '/knowledge/practical',
        builder: (_, __) => const Scaffold(body: Text('PRACTICAL')),
      ),
      GoRoute(
        path: '/profile/statistics',
        builder: (_, __) => const Scaffold(body: Text('STATS')),
      ),
      GoRoute(
        path: '/paywall',
        builder: (_, __) => const Scaffold(body: Text('PAYWALL')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'Desktop (>= 1024px) renders 2/3+1/3 Bento Grid with OSK Pass, 3 bottom columns and gov.pl disclaimer',
      (tester) async {
    final DateTime futureExam = DateTime.now().add(const Duration(days: 10));
    SharedPreferences.setMockInitialValues(<String, Object>{
      'exam_date_iso': futureExam.toIso8601String(),
      AppSettingsKeys.userJourneyMode:
          AppUserJourneyMode.oskSchoolStudent.name,
    });
    late SharedPreferences prefs;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      await QuestionRepository.instance.ensureInitialized();
      await ProgressRepository.instance.ensureInitialized();
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await _buildTestApp(prefs: prefs));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('desktop_bento_dashboard')), findsOneWidget);
    expect(find.byKey(const Key('mobile_dashboard_scroll')), findsNothing);

    // Górny rząd Bento: 2/3 Hero + 1/3 Przepustka do Auta
    final Finder heroFinder = find.byKey(const Key('desktop_bento_hero_card'));
    final Finder oskFinder = find.byKey(const Key('desktop_bento_osk_pass_card'));
    expect(heroFinder, findsOneWidget);
    expect(oskFinder, findsOneWidget);

    final Rect heroRect = tester.getRect(heroFinder);
    final Rect oskRect = tester.getRect(oskFinder);
    expect(heroRect.top, closeTo(oskRect.top, 2.0));
    expect(heroRect.width, greaterThan(oskRect.width * 1.7));

    expect(find.byKey(const Key('desktop_hero_exam_countdown')), findsOneWidget);
    expect(
      find.byKey(const Key('desktop_hero_start_word_exam_button')),
      findsOneWidget,
    );

    // Karta Przepustka do Auta – 5 etapów i przycisk
    expect(
      find.text('Przepustka do Auta – Kurs Teoretyczny OSK'),
      findsOneWidget,
    );
    expect(find.textContaining('Moduły E-Wykładów:'), findsOneWidget);
    expect(find.textContaining('Top 100 Pułapek:'), findsOneWidget);
    expect(find.textContaining('Egzamin Wewnętrzny: Oczekuje'), findsOneWidget);
    expect(
      find.byKey(const Key('desktop_osk_continue_lecture_button')),
      findsOneWidget,
    );
    expect(find.text('Kontynuuj Moduł Wykładowy ➔'), findsOneWidget);

    // Dolny rząd Bento: 3 równe kolumny w jednym rzędzie + odznaka 418 znaków
    expect(find.text('418 znaków'), findsOneWidget);
    final Finder trapsFinder = find.byKey(const Key('desktop_bento_traps_card'));
    final Finder signsFinder = find.byKey(const Key('desktop_bento_signs_card'));
    final Finder practicalFinder =
        find.byKey(const Key('desktop_bento_practical_card'));
    expect(trapsFinder, findsOneWidget);
    expect(signsFinder, findsOneWidget);
    expect(practicalFinder, findsOneWidget);

    final Rect trapsRect = tester.getRect(trapsFinder);
    final Rect signsRect = tester.getRect(signsFinder);
    final Rect practicalRect = tester.getRect(practicalFinder);
    expect(trapsRect.top, closeTo(signsRect.top, 2.0));
    expect(signsRect.top, closeTo(practicalRect.top, 2.0));
    expect(trapsRect.width, closeTo(signsRect.width, 4.0));
    expect(signsRect.width, closeTo(practicalRect.width, 4.0));

    // Zintegrowany 2-kolumnowy wiersz analityczny 50% / 50%
    final Finder analyticsRowFinder =
        find.byKey(const Key('desktop_bento_analytics_row'));
    final Finder passGaugeFinder =
        find.byKey(const Key('word_pass_probability_gauge_card'));
    final Finder studyPlanFinder =
        find.byKey(const Key('osk_daily_study_plan_card'));
    expect(analyticsRowFinder, findsOneWidget);
    expect(passGaugeFinder, findsOneWidget);
    expect(studyPlanFinder, findsOneWidget);

    final Rect passRect = tester.getRect(passGaugeFinder);
    final Rect planRect = tester.getRect(studyPlanFinder);
    expect(passRect.top, closeTo(planRect.top, 2.0));
    expect(passRect.width, closeTo(planRect.width, 4.0));
    expect(passRect.right, lessThan(planRect.left));

    // Jasny Motyw: czyste białe karty #FFFFFF z cieniem AppColors.lightCardShadows
    final AppCard heroAppCard = tester.widget<AppCard>(heroFinder);
    expect(heroAppCard.backgroundColor, AppColors.lightCard);
    expect(heroAppCard.boxShadow, AppColors.lightCardShadows);
    final AppCard oskAppCard = tester.widget<AppCard>(oskFinder);
    expect(oskAppCard.backgroundColor, AppColors.lightCard);
    expect(oskAppCard.boxShadow, AppColors.lightCardShadows);

    // Baner prawny na dole z linkiem gov.pl
    expect(
      find.byKey(const Key('dashboard_bottom_disclaimer_banner')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('dashboard_bottom_gov_link')),
      findsOneWidget,
    );
    expect(
      find.text('https://www.gov.pl/web/infrastruktura'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Mobile (< 1024px) preserves single-column layout with OSK Course banner and gov.pl disclaimer',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppSettingsKeys.userJourneyMode:
          AppUserJourneyMode.oskSchoolStudent.name,
    });
    late SharedPreferences prefs;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      await QuestionRepository.instance.ensureInitialized();
      await ProgressRepository.instance.ensureInitialized();
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await _buildTestApp(prefs: prefs));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mobile_dashboard_scroll')), findsOneWidget);
    expect(find.byKey(const Key('desktop_bento_dashboard')), findsNothing);
    expect(find.byKey(const Key('mobile_osk_course_banner')), findsOneWidget);
    expect(find.text('Twój Kurs OSK – Przepustka do Auta'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('dashboard_bottom_disclaimer_banner')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.byKey(const Key('dashboard_bottom_disclaimer_banner')),
      findsOneWidget,
    );
    expect(
      find.text('https://www.gov.pl/web/infrastruktura'),
      findsOneWidget,
    );
  });

  for (final Size viewportSize in const <Size>[
    Size(1366, 768),
    Size(1920, 1080),
  ]) {
    testWidgets(
      'Laptop ${viewportSize.width.toInt()}x${viewportSize.height.toInt()} renders 50/50 analytics row without overflow',
      (tester) async {
        final DateTime futureExam =
            DateTime.now().add(const Duration(days: 7));
        SharedPreferences.setMockInitialValues(<String, Object>{
          'exam_date_iso': futureExam.toIso8601String(),
        });
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = viewportSize;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(await _buildTestApp(prefs: prefs));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('desktop_bento_dashboard')), findsOneWidget);
        expect(
          find.byKey(const Key('desktop_bento_analytics_row')),
          findsOneWidget,
        );
        expect(find.text('418 znaków'), findsOneWidget);

        final Rect passRect = tester.getRect(
          find.byKey(const Key('word_pass_probability_gauge_card')),
        );
        final Rect planRect = tester.getRect(
          find.byKey(const Key('osk_daily_study_plan_card')),
        );
        expect(passRect.top, closeTo(planRect.top, 2.0));
        expect(passRect.width, closeTo(planRect.width, 4.0));
        expect(passRect.right, lessThan(planRect.left));
      },
    );
  }
}
