import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/features/signs/widgets/broken_priority_simulator.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  Future<SharedPreferences> prepareRepositories(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'kategoriaIndex': LicenseCategory.b.legacyIndex,
      'jezykIndex': AppLanguage.pl.legacyIndex,
    });
    late SharedPreferences prefs;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      await RoadSignRepository.instance.ensureInitialized();
    });
    return prefs;
  }

  Future<void> pumpSimulatorsTab(
    WidgetTester tester, {
    required SharedPreferences prefs,
    required Size surfaceSize,
    ThemeMode themeMode = ThemeMode.light,
    GoRouter? router,
  }) async {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: router != null
            ? MaterialApp.router(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
                routerConfig: router,
              )
            : MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
                home: const RoadSignsHomeScreen(initialTabIndex: 1),
              ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('PROMPT 18: RoadSignsHomeScreen Tab 1 (Symulatory & Ściąga)', () {
    testWidgets(
      'displays 2 grouped sections and all 7 theoretical simulator cards with expected keys on mobile (375x812, Light Mode)',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpSimulatorsTab(
          tester,
          prefs: prefs,
          surfaceSize: const Size(375, 812),
          themeMode: ThemeMode.light,
        );

        expect(
          find.byKey(const Key('knowledge_simulators_tab_scroll')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_simulators_intersections_section')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_simulators_rules_section')),
          findsOneWidget,
        );
        expect(find.text('Skrzyżowania i Pierwszeństwo'), findsOneWidget);
        expect(find.text('Przepisy, Fizyka i Ratownictwo'), findsOneWidget);

        const expectedKeys = <Key>[
          Key('knowledge_intersection_lab_30_button'),
          Key('knowledge_broken_priority_simulator_button'),
          Key('knowledge_intersections_button'),
          Key('knowledge_cheatsheet_button'),
          Key('knowledge_braking_lab_button'),
          Key('knowledge_penalty_simulator_button'),
          Key('knowledge_first_aid_trainer_button'),
        ];

        for (final key in expectedKeys) {
          await tester.scrollUntilVisible(
            find.byKey(key),
            120,
            scrollable: find.descendant(
              of: find.byKey(const Key('knowledge_simulators_tab_scroll')),
              matching: find.byType(Scrollable),
            ),
          );
          expect(find.byKey(key), findsOneWidget);
        }

        // Kolejność grup: sekcja skrzyżowań nad sekcją przepisów/fizyki/ratownictwa.
        await tester.scrollUntilVisible(
          find.byKey(const Key('knowledge_simulators_intersections_section')),
          -120,
          scrollable: find.descendant(
            of: find.byKey(const Key('knowledge_simulators_tab_scroll')),
            matching: find.byType(Scrollable),
          ),
        );
        final double intersectionsTop = tester
            .getTopLeft(
              find.byKey(
                const Key('knowledge_simulators_intersections_section'),
              ),
            )
            .dy;
        final double rulesTop = tester
            .getTopLeft(
              find.byKey(const Key('knowledge_simulators_rules_section')),
            )
            .dy;
        expect(intersectionsTop, lessThan(rulesTop));

        // Układ jednokolumnowy na mobile: 1. i 2. karta jedna pod drugą.
        expect(
          tester
              .getTopLeft(
                find.byKey(const Key('knowledge_broken_priority_simulator_button')),
              )
              .dy,
          greaterThan(
            tester
                    .getBottomLeft(
                      find.byKey(
                        const Key('knowledge_intersection_lab_30_button'),
                      ),
                    )
                    .dy -
                1.0,
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'navigates to every expected route and broken-priority simulator from Tab 1',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        final List<String> navigatedRoutes = <String>[];

        Widget stubPage(String route) {
          return Scaffold(
            body: Center(
              child: Text('ROUTE:$route', key: ValueKey('route_$route')),
            ),
          );
        }

        final router = GoRouter(
          initialLocation: '/knowledge',
          routes: <RouteBase>[
            GoRoute(
              path: '/knowledge',
              builder: (_, __) => const RoadSignsHomeScreen(initialTabIndex: 1),
            ),
            for (final route in const <String>[
              '/osk/intersection-lab',
              '/knowledge/intersections',
              '/knowledge/cheatsheet',
              '/osk/braking-lab',
              '/compendium/penalty-simulator',
              '/osk/first-aid',
            ])
              GoRoute(
                path: route,
                builder: (_, __) {
                  navigatedRoutes.add(route);
                  return stubPage(route);
                },
              ),
          ],
        );

        await pumpSimulatorsTab(
          tester,
          prefs: prefs,
          surfaceSize: const Size(1280, 860),
          router: router,
        );

        const routeChecks = <(Key, String)>[
          (
            Key('knowledge_intersection_lab_30_button'),
            '/osk/intersection-lab',
          ),
          (
            Key('knowledge_intersections_button'),
            '/knowledge/intersections',
          ),
          (
            Key('knowledge_cheatsheet_button'),
            '/knowledge/cheatsheet',
          ),
          (
            Key('knowledge_braking_lab_button'),
            '/osk/braking-lab',
          ),
          (
            Key('knowledge_penalty_simulator_button'),
            '/compendium/penalty-simulator',
          ),
          (
            Key('knowledge_first_aid_trainer_button'),
            '/osk/first-aid',
          ),
        ];

        for (final (buttonKey, expectedRoute) in routeChecks) {
          await tester.ensureVisible(find.byKey(buttonKey));
          await tester.tap(find.byKey(buttonKey));
          await tester.pumpAndSettle();
          expect(find.byKey(ValueKey('route_$expectedRoute')), findsOneWidget);
          router.pop();
          await tester.pumpAndSettle();
        }

        expect(navigatedRoutes, <String>[
          '/osk/intersection-lab',
          '/knowledge/intersections',
          '/knowledge/cheatsheet',
          '/osk/braking-lab',
          '/compendium/penalty-simulator',
          '/osk/first-aid',
        ]);

        // Symulator Łamanego Pierwszeństwa 2D otwierany bezpośrednio przez Navigator.
        await tester.ensureVisible(
          find.byKey(const Key('knowledge_broken_priority_simulator_button')),
        );
        await tester.tap(
          find.byKey(const Key('knowledge_broken_priority_simulator_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BrokenPrioritySimulatorScreen), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders 2-column grid cleanly on desktop (1440x900) in Dark Mode OLED without overflow',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpSimulatorsTab(
          tester,
          prefs: prefs,
          surfaceSize: const Size(1440, 900),
          themeMode: ThemeMode.dark,
        );

        final firstCard =
            find.byKey(const Key('knowledge_intersection_lab_30_button'));
        final secondCard =
            find.byKey(const Key('knowledge_broken_priority_simulator_button'));
        final thirdCard =
            find.byKey(const Key('knowledge_intersections_button'));

        expect(firstCard, findsOneWidget);
        expect(secondCard, findsOneWidget);
        expect(thirdCard, findsOneWidget);

        // Na desktopie 1440x900 dwie pierwsze karty leżą w jednym wierszu obok siebie.
        expect(
          tester.getTopLeft(firstCard).dy,
          closeTo(tester.getTopLeft(secondCard).dy, 1.0),
        );
        expect(
          tester.getTopLeft(secondCard).dx,
          greaterThan(tester.getTopRight(firstCard).dx),
        );
        expect(
          tester.getTopLeft(thirdCard).dy,
          greaterThan(tester.getBottomLeft(firstCard).dy),
        );

        // Druga sekcja również w układzie 2-kolumnowym.
        final cheatsheetCard =
            find.byKey(const Key('knowledge_cheatsheet_button'));
        final brakingCard =
            find.byKey(const Key('knowledge_braking_lab_button'));
        expect(
          tester.getTopLeft(cheatsheetCard).dy,
          closeTo(tester.getTopLeft(brakingCard).dy, 1.0),
        );

        expect(tester.takeException(), isNull);
      },
    );
  });
}
