import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/connectivity_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _initTestRepositories() async {
  T.aktualnyJezyk = 0;
  SharedPreferences.setMockInitialValues(<String, Object>{
    'onboarding_completed': true,
    'kategoriaIndex': LicenseCategory.b.legacyIndex,
    'jezykIndex': AppLanguage.pl.legacyIndex,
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
  void Function(TestSimulationRouteArgs? args)? onRandomExamPush,
}) {
  final ConnectivityService onlineConnectivity = ConnectivityService.detached(
    checkConnectivity: () async => const <ConnectivityResult>[
      ConnectivityResult.wifi,
    ],
    onConnectivityChanged: const Stream<List<ConnectivityResult>>.empty(),
  );

  final GoRouter router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/learn/traps',
        builder: (_, __) => const Scaffold(body: Text('TRAPS_SCREEN')),
      ),
      GoRoute(
        path: '/learn/flashcards',
        builder: (_, __) => const Scaffold(body: Text('FLASHCARDS_SCREEN')),
      ),
      GoRoute(
        path: '/learn/search',
        builder: (_, __) => const Scaffold(body: Text('SEARCH_SCREEN')),
      ),
      GoRoute(
        path: '/exam/simulation/:testIndex',
        builder: (_, state) {
          final TestSimulationRouteArgs? args =
              state.extra as TestSimulationRouteArgs?;
          onRandomExamPush?.call(args);
          return Scaffold(
            body: Text(
              'EXAM_SIMULATION_${args?.index.length ?? 0}',
            ),
          );
        },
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
        path: '/learn/saved',
        builder: (_, __) => const Scaffold(body: Text('SAVED_SCREEN')),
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
        path: '/profile/statistics',
        builder: (_, __) => const Scaffold(body: Text('STATISTICS_SCREEN')),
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
      connectivityServiceProvider.overrideWithValue(onlineConnectivity),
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

  group('Dashboard QuickToolsPillRow 2x2 Grid (PROMPT 09)', () {
    testWidgets(
      'renderuje kompaktową siatkę 2x2 „Szybki Trening i Narzędzia” o wysokości ~74 px bez dużych banerów pionowych',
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

        final Finder quickToolsFinder = find.byType(QuickToolsPillRow);
        expect(quickToolsFinder, findsOneWidget);
        expect(find.byKey(const Key('quick_tools_pill_row')), findsOneWidget);
        expect(find.text('Szybki Trening i Narzędzia'), findsOneWidget);

        // Brak starych rozciągniętych tytułów pełnoszerokościowych banerów
        expect(
          find.text('Top 100 Pułapek Egzaminacyjnych WORD'),
          findsNothing,
        );
        expect(find.text('Wyszukaj pytanie w całej bazie'), findsNothing);
        expect(find.text('Szybkie Fiszki (Swipe Mode)'), findsNothing);

        final Finder trapsTile =
            find.byKey(const Key('dashboard_exam_traps_card'));
        final Finder flashcardsTile =
            find.byKey(const Key('dashboard_flashcards_card'));
        final Finder searchTile =
            find.byKey(const Key('dashboard_search_questions_card'));
        final Finder randomExamTile =
            find.byKey(const Key('dashboard_random_word_exam_card'));

        expect(trapsTile, findsOneWidget);
        expect(flashcardsTile, findsOneWidget);
        expect(searchTile, findsOneWidget);
        expect(randomExamTile, findsOneWidget);

        expect(find.text('Top 100 Pułapek Egzaminacyjnych'), findsOneWidget);
        expect(find.text('Szybkie Fiszki Egzaminacyjne'), findsOneWidget);
        expect(find.text('Wyszukiwarka Pytań'), findsOneWidget);
        expect(find.text('Losowy Egzamin WORD 1-Click'), findsOneWidget);

        final Rect trapsRect = tester.getRect(trapsTile);
        final Rect flashcardsRect = tester.getRect(flashcardsTile);
        final Rect searchRect = tester.getRect(searchTile);
        final Rect randomExamRect = tester.getRect(randomExamTile);

        // Układ 2x2: wiersz 1 (Pułapki + Fiszki), wiersz 2 (Szukaj + Losowy WORD)
        expect(trapsRect.top, closeTo(flashcardsRect.top, 1.0));
        expect(searchRect.top, closeTo(randomExamRect.top, 1.0));
        expect(searchRect.top, greaterThan(trapsRect.bottom));
        expect(flashcardsRect.left, greaterThan(trapsRect.right));
        expect(randomExamRect.left, greaterThan(searchRect.right));
        expect(trapsRect.width, closeTo(flashcardsRect.width, 1.0));
        expect(searchRect.width, closeTo(randomExamRect.width, 1.0));

        // Kompaktowa wysokość kafelków (~74 px zamiast ~130 px)
        expect(trapsRect.height, inInclusiveRange(68.0, 88.0));
        expect(flashcardsRect.height, inInclusiveRange(68.0, 88.0));
        expect(searchRect.height, inInclusiveRange(68.0, 88.0));
        expect(randomExamRect.height, inInclusiveRange(68.0, 88.0));

        // Jasny motyw Daylight Precision (#FFFFFF tło kart)
        final Container tileContainer = tester.widget<Container>(
          find
              .descendant(
                of: trapsTile,
                matching: find.byType(Container),
              )
              .first,
        );
        final BoxDecoration? decoration =
            tileContainer.decoration as BoxDecoration?;
        expect(decoration?.color, AppColors.lightCard);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renderuje się bez przepełnień na wąskim telefonie 375x667 oraz w Ciemnym Motywie OLED',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories();
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(375, 667);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _buildRouterApp(
            prefs: prefs,
            theme: AppTheme.darkTheme,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(QuickToolsPillRow), findsOneWidget);
        expect(
          find.byKey(const Key('dashboard_exam_traps_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('dashboard_flashcards_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('dashboard_search_questions_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('dashboard_random_word_exam_card')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'wszystkie 4 kafelki nawigują lub uruchamiają Losowy Egzamin WORD 32 pytań',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories();
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(393, 852);
        addTearDown(tester.view.reset);

        final List<(Key, String)> routeCases = <(Key, String)>[
          (const Key('dashboard_exam_traps_card'), 'TRAPS_SCREEN'),
          (const Key('dashboard_flashcards_card'), 'FLASHCARDS_SCREEN'),
          (const Key('dashboard_search_questions_card'), 'SEARCH_SCREEN'),
        ];

        TestSimulationRouteArgs? capturedExamArgs;

        for (final (Key tileKey, String expectedScreenText) in routeCases) {
          await tester.pumpWidget(
            _buildRouterApp(
              prefs: prefs,
              onRandomExamPush: (args) => capturedExamArgs = args,
            ),
          );
          await tester.pumpAndSettle();

          final Finder tileFinder = find.byKey(tileKey);
          await tester.ensureVisible(tileFinder);
          await tester.pumpAndSettle();
          await tester.tap(tileFinder);
          await tester.pumpAndSettle();

          expect(find.text(expectedScreenText), findsOneWidget);
        }

        // 4. Losowy Egzamin WORD 1-Click -> arkusz 32 pytań
        await tester.pumpWidget(
          _buildRouterApp(
            prefs: prefs,
            onRandomExamPush: (args) => capturedExamArgs = args,
          ),
        );
        await tester.pumpAndSettle();

        final Finder randomExamFinder =
            find.byKey(const Key('dashboard_random_word_exam_card'));
        await tester.ensureVisible(randomExamFinder);
        await tester.pumpAndSettle();
        await tester.tap(randomExamFinder);
        await tester.pumpAndSettle();

        expect(capturedExamArgs, isNotNull);
        expect(capturedExamArgs!.index.length, 32);
        expect(find.text('EXAM_SIMULATION_32'), findsOneWidget);
      },
    );
  });
}
