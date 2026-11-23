import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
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

  Future<void> pumpPracticalTab(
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
                home: const RoadSignsHomeScreen(initialTabIndex: 2),
              ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('PROMPT 19: RoadSignsHomeScreen Tab 2 (Plac WORD & Auto)', () {
    testWidgets(
      'displays grouped sections and all 6 practical module cards with expected keys on mobile (375x812, Light Mode)',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpPracticalTab(
          tester,
          prefs: prefs,
          surfaceSize: const Size(375, 812),
          themeMode: ThemeMode.light,
        );

        expect(
          find.byKey(const Key('knowledge_practical_tab_scroll')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_practical_maneuvers_section')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_practical_cockpit_section')),
          findsOneWidget,
        );
        expect(find.text('Plac Manewrowy WORD i Obsługa Auta'), findsOneWidget);
        expect(find.text('Kokpit Pojazdu i Dziennik 30h Jazd'), findsOneWidget);

        const expectedKeys = <Key>[
          Key('knowledge_practical_button'),
          Key('knowledge_yard_simulator_button'),
          Key('knowledge_voice_examiner_button'),
          Key('knowledge_word_cars_button'),
          Key('knowledge_cockpit_32_lights_button'),
          Key('knowledge_lights_button'),
          Key('knowledge_lessons_tracker_button'),
          Key('knowledge_lessons_button'),
        ];

        for (final key in expectedKeys) {
          await tester.scrollUntilVisible(
            find.byKey(key),
            120,
            scrollable: find.descendant(
              of: find.byKey(const Key('knowledge_practical_tab_scroll')),
              matching: find.byType(Scrollable),
            ),
          );
          expect(find.byKey(key), findsOneWidget);
        }

        // Kolejność sekcji: plac manewrowy nad kokpitem i dziennikiem 30h.
        await tester.scrollUntilVisible(
          find.byKey(const Key('knowledge_practical_maneuvers_section')),
          -120,
          scrollable: find.descendant(
            of: find.byKey(const Key('knowledge_practical_tab_scroll')),
            matching: find.byType(Scrollable),
          ),
        );
        final double maneuversTop = tester
            .getTopLeft(
              find.byKey(const Key('knowledge_practical_maneuvers_section')),
            )
            .dy;
        final double cockpitTop = tester
            .getTopLeft(
              find.byKey(const Key('knowledge_practical_cockpit_section')),
            )
            .dy;
        expect(maneuversTop, lessThan(cockpitTop));

        // Układ jednokolumnowy na mobile: 1. i 2. karta jedna pod drugą.
        expect(
          tester
              .getTopLeft(
                find.byKey(const Key('knowledge_yard_simulator_button')),
              )
              .dy,
          greaterThan(
            tester
                    .getBottomLeft(
                      find.byKey(const Key('knowledge_practical_button')),
                    )
                    .dy -
                1.0,
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'navigates to every practical module route from Tab 2 including both lights routes',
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
              builder: (_, __) => const RoadSignsHomeScreen(initialTabIndex: 2),
            ),
            for (final route in const <String>[
              '/knowledge/practical',
              '/osk/yard-simulator',
              '/osk/voice-examiner',
              '/osk/word-cars',
              '/osk/dashboard-lights',
              '/knowledge/lights',
              '/knowledge/lessons',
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

        await pumpPracticalTab(
          tester,
          prefs: prefs,
          surfaceSize: const Size(1280, 860),
          router: router,
        );

        const routeChecks = <(Key, String)>[
          (Key('knowledge_practical_button'), '/knowledge/practical'),
          (Key('knowledge_yard_simulator_button'), '/osk/yard-simulator'),
          (Key('knowledge_voice_examiner_button'), '/osk/voice-examiner'),
          (Key('knowledge_word_cars_button'), '/osk/word-cars'),
          (Key('knowledge_cockpit_32_lights_button'), '/osk/dashboard-lights'),
          (Key('knowledge_lights_button'), '/knowledge/lights'),
          (Key('knowledge_lessons_tracker_button'), '/knowledge/lessons'),
        ];

        for (final (buttonKey, expectedRoute) in routeChecks) {
          await tester.ensureVisible(find.byKey(buttonKey));
          await tester.tap(find.byKey(buttonKey));
          await tester.pumpAndSettle();
          expect(find.byKey(ValueKey('route_$expectedRoute')), findsOneWidget);
          router.pop();
          await tester.pumpAndSettle();
        }

        // Zachowana kompatybilność wsteczna dla klucza knowledge_lessons_button.
        await tester.ensureVisible(
          find.byKey(const Key('knowledge_lessons_button')),
        );
        await tester.tap(find.byKey(const Key('knowledge_lessons_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('route_/knowledge/lessons')),
          findsOneWidget,
        );
        router.pop();
        await tester.pumpAndSettle();

        expect(navigatedRoutes, <String>[
          '/knowledge/practical',
          '/osk/yard-simulator',
          '/osk/voice-examiner',
          '/osk/word-cars',
          '/osk/dashboard-lights',
          '/knowledge/lights',
          '/knowledge/lessons',
          '/knowledge/lessons',
        ]);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders 2-column grid cleanly on desktop (1440x900) in Dark Mode OLED without overflow',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpPracticalTab(
          tester,
          prefs: prefs,
          surfaceSize: const Size(1440, 900),
          themeMode: ThemeMode.dark,
        );

        final firstCard = find.byKey(const Key('knowledge_practical_button'));
        final secondCard =
            find.byKey(const Key('knowledge_yard_simulator_button'));
        final thirdCard =
            find.byKey(const Key('knowledge_voice_examiner_button'));
        final cockpitCard =
            find.byKey(const Key('knowledge_cockpit_32_lights_button'));
        final lessonsCard =
            find.byKey(const Key('knowledge_lessons_tracker_button'));

        expect(firstCard, findsOneWidget);
        expect(secondCard, findsOneWidget);
        expect(thirdCard, findsOneWidget);
        expect(cockpitCard, findsOneWidget);
        expect(lessonsCard, findsOneWidget);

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

        // Druga sekcja (Kokpit + Dziennik 30h) również w układzie 2-kolumnowym.
        expect(
          tester.getTopLeft(cockpitCard).dy,
          closeTo(tester.getTopLeft(lessonsCard).dy, 1.0),
        );
        expect(
          tester.getTopLeft(lessonsCard).dx,
          greaterThan(tester.getTopRight(cockpitCard).dx),
        );

        expect(tester.takeException(), isNull);
      },
    );
  });
}
