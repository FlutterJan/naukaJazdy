import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/knowledge/dashboard_lights_screen.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:nauka_jazdy/features/knowledge/intersections_guide_screen.dart';
import 'package:nauka_jazdy/features/paywall/presentation/paywall_screen.dart';
import 'package:nauka_jazdy/features/practical/driving_lessons_tracker_screen.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/lista_znakow.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/question.dart';
import 'package:nauka_jazdy/testQuestion.dart';
import 'package:nauka_jazdy/testy.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:nauka_jazdy/zapisanePyt.dart';
import 'package:nauka_jazdy/znakiDrogowe.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
      'kategoriaIndex': 1,
      'jezykIndex': 0,
    });
  });

  Future<SharedPreferences> initRepositories(WidgetTester tester) async {
    late SharedPreferences prefs;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      await QuestionRepository.instance.ensureInitialized();
      await ProgressRepository.instance.ensureInitialized();
      await RoadSignRepository.instance.ensureInitialized();
    });
    return prefs;
  }

  group('Declarative go_router architecture', () {
    testWidgets(
        'MyApp starts at /dashboard and switches all 5 StatefulShellRoute tabs',
        (tester) async {
      final prefs = await initRepositories(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(5));

      final navBar = find.byType(NavigationBar);

      await tester.tap(find.descendant(of: navBar, matching: find.text('Nauka')));
      await tester.pumpAndSettle();
      expect(find.byType(Kategorie), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios), findsNothing);

      await tester.tap(find.descendant(of: navBar, matching: find.text('Testy')));
      await tester.pumpAndSettle();
      expect(find.byType(Testy), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios), findsNothing);

      await tester
          .tap(find.descendant(of: navBar, matching: find.text('Wiedza')));
      await tester.pumpAndSettle();
      expect(find.byType(ZnakiDrogowe), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios), findsNothing);

      await tester
          .tap(find.descendant(of: navBar, matching: find.text('Profil')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Profil i Ustawienia'), findsOneWidget);

      await tester
          .tap(find.descendant(of: navBar, matching: find.text('Start')));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);
    });

    testWidgets(
        'Full-screen sub-routes hide NavigationBar and restore it when popped',
        (tester) async {
      final prefs = await initRepositories(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(DashboardScreen)),
      );
      final router = container.read(appRouterProvider);
      final navBar = find.byType(NavigationBar);

      // 1. /learn/saved from Start tile
      await tester.ensureVisible(find.text('Powtórka Błędów i Zapisane'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Powtórka Błędów i Zapisane'));
      await tester.pumpAndSettle();
      expect(find.byType(ZapisanePyt), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(ZapisanePyt), findsNothing);
      expect(navBar, findsOneWidget);

      // 2. /knowledge/signs/:signCategoryIndex from Wiedza tab
      await tester
          .tap(find.descendant(of: navBar, matching: find.text('Wiedza')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Znaki\nostrzegawcze'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Znaki\nostrzegawcze'));
      await tester.pumpAndSettle();
      expect(find.byType(ListaZnakow), findsOneWidget);
      expect(find.text('A-1'), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(ListaZnakow), findsNothing);
      expect(find.byType(ZnakiDrogowe), findsOneWidget);
      expect(navBar, findsOneWidget);

      // 2b. /knowledge/quiz from ZnakiDrogowe button (powrót na Tab 0: Znaki)
      await tester.tap(find.byKey(const Key('knowledge_tab_signs')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('signs_quiz_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('signs_quiz_button')));
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignQuizScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignQuizScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2d. /knowledge/intersections from ZnakiDrogowe button (Tab 1: Symulatory & Ściąga)
      await tester.tap(find.byKey(const Key('knowledge_tab_simulators')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_intersections_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_intersections_button')));
      await tester.pumpAndSettle();
      expect(find.byType(IntersectionsGuideScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(IntersectionsGuideScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2e. /knowledge/cheatsheet from ZnakiDrogowe button (Tab 1: Symulatory & Ściąga)
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_cheatsheet_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_cheatsheet_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HighwayCodeCheatsheetScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(HighwayCodeCheatsheetScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2f. /knowledge/practical from ZnakiDrogowe button (Tab 2: Plac WORD & Auto)
      await tester.tap(find.byKey(const Key('knowledge_tab_practical')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_practical_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_practical_button')));
      await tester.pumpAndSettle();
      expect(find.byType(PracticalExamScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(PracticalExamScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2g. /knowledge/lights from ZnakiDrogowe button (Tab 2: Plac WORD & Auto)
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_lights_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_lights_button')));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardLightsScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardLightsScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2h. /knowledge/lessons from ZnakiDrogowe button (Tab 2: Plac WORD & Auto)
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_lessons_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_lessons_button')));
      await tester.pumpAndSettle();
      expect(find.byType(DrivingLessonsTrackerScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(DrivingLessonsTrackerScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2d. /knowledge/intersections from ZnakiDrogowe button (Tab 1: Symulatory & Ściąga)
      await tester.tap(find.byKey(const Key('knowledge_tab_simulators')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_intersections_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_intersections_button')));
      await tester.pumpAndSettle();
      expect(find.byType(IntersectionsGuideScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(IntersectionsGuideScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2e. /knowledge/cheatsheet from ZnakiDrogowe button (Tab 1: Symulatory & Ściąga)
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_cheatsheet_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_cheatsheet_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HighwayCodeCheatsheetScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(HighwayCodeCheatsheetScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2f. /knowledge/practical from ZnakiDrogowe button (Tab 2: Plac WORD & Auto)
      await tester.tap(find.byKey(const Key('knowledge_tab_practical')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_practical_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_practical_button')));
      await tester.pumpAndSettle();
      expect(find.byType(PracticalExamScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(PracticalExamScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2g. /knowledge/lights from ZnakiDrogowe button (Tab 2: Plac WORD & Auto)
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_lights_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_lights_button')));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardLightsScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardLightsScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2h. /knowledge/lessons from ZnakiDrogowe button (Tab 2: Plac WORD & Auto)
      await tester.ensureVisible(
          find.byKey(const Key('knowledge_lessons_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('knowledge_lessons_button')));
      await tester.pumpAndSettle();
      expect(find.byType(DrivingLessonsTrackerScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(DrivingLessonsTrackerScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2c. /knowledge/sign/B-36 deep link
      router.push('/knowledge/sign/B-36');
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignDetailScreen), findsOneWidget);
      expect(find.text('Zakaz zatrzymywania się'), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignDetailScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2b. /knowledge/quiz from ZnakiDrogowe button (powrót na Tab 0: Znaki)
      await tester.tap(find.byKey(const Key('knowledge_tab_signs')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('signs_quiz_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('signs_quiz_button')));
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignQuizScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignQuizScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 2c. /knowledge/sign/B-36 deep link
      router.push('/knowledge/sign/B-36');
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignDetailScreen), findsOneWidget);
      expect(find.text('Zakaz zatrzymywania się'), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignDetailScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 3. /paywall from Profil tab
      await tester
          .tap(find.descendant(of: navBar, matching: find.text('Profil')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nauka Jazdy PRO'));
      await tester.pumpAndSettle();
      expect(find.byType(PaywallScreen), findsOneWidget);
      expect(
        find.text('Zdaj teorię w WORD za pierwszym razem'),
        findsOneWidget,
      );
      expect(find.text('19,99 PLN / 3 mies.'), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(CupertinoIcons.xmark));
      await tester.pumpAndSettle();
      expect(find.byType(PaywallScreen), findsNothing);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(navBar, findsOneWidget);

      // 4. /learn/category/:categoryId (Question without network media)
      final noMediaQuestion = QuestionRepository.instance.allQuestions
          .firstWhere((q) => q.mediaType == MediaType.none);
      router.push(
        '/learn/category/0',
        extra: QuestionRouteArgs(
          kategoriaPrawaJazdy: 1,
          questionIds: <int>[noMediaQuestion.id],
          currentPos: 0,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Question), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(Question), findsNothing);
      expect(navBar, findsOneWidget);

      // 5. /exam/results
      router.push(
        '/exam/results',
        extra: const TestResultsRouteArgs(
          score: 70,
          totalQuestions: 32,
          results: <Map<String, dynamic>>[],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TestResultsScreen), findsOneWidget);
      expect(navBar, findsNothing);

      await tester.tap(find.text('Powrót do menu'));
      await tester.pumpAndSettle();
      expect(find.byType(TestResultsScreen), findsNothing);
      expect(navBar, findsOneWidget);

      // 6. /exam/simulation/:testIndex
      router.push(
        '/exam/simulation/0',
        extra: const TestSimulationRouteArgs(
          kategoriaPrawaJazdy: 1,
          index: <int>[],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TestQuestion), findsOneWidget);
      expect(navBar, findsNothing);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(TestQuestion), findsNothing);
      expect(navBar, findsOneWidget);
    });

    testWidgets(
      'Uses CupertinoPage on TargetPlatform.iOS and MaterialPage on Android',
      (tester) async {
        final prefs = await initRepositories(tester);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(
          tester.element(find.byType(DashboardScreen)),
        );
        container.read(appRouterProvider).push('/paywall');
        await tester.pumpAndSettle();

        final paywallRoute =
            ModalRoute.of(tester.element(find.byType(PaywallScreen)));
        if (Theme.of(tester.element(find.byType(PaywallScreen))).platform ==
            TargetPlatform.iOS) {
          expect(paywallRoute?.settings, isA<CupertinoPage<dynamic>>());
        } else {
          expect(paywallRoute?.settings, isA<MaterialPage<dynamic>>());
        }
      },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  });
}

