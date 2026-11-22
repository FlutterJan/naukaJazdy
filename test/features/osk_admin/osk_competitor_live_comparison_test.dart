import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_competitor_live_comparison_modal.dart';

void main() {
  Widget wrapWithTheme(
    Widget child, {
    Size surfaceSize = const Size(1440, 900),
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(size: surfaceSize),
        child: Scaffold(body: child),
      ),
    );
  }

  group('OskCompetitorLiveComparisonModal', () {
    testWidgets(
      'renderuje wszystkie 5 scenariuszy i przyciski Pokaż tę funkcję na żywo na desktopie',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          wrapWithTheme(
            Builder(
              builder: (BuildContext context) {
                return Center(
                  child: ElevatedButton(
                    onPressed: () =>
                        showOskCompetitorLiveComparisonModal(context),
                    child: const Text('Otwórz porównywarkę'),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Otwórz porównywarkę'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_competitor_live_comparison_modal')),
          findsOneWidget,
        );
        expect(
          find.text('Stary Program OSK vs. Nauka Jazdy AI 2026'),
          findsOneWidget,
        );
        expect(
          find.text(OskCompetitorComparisonCatalog.legacyColumnTitle),
          findsNWidgets(5),
        );
        expect(
          find.text(OskCompetitorComparisonCatalog.ourColumnTitle),
          findsNWidgets(5),
        );
        expect(
          find.text('▶ Pokaż tę funkcję na żywo'),
          findsNWidgets(5),
        );

        for (final OskCompetitorScenario scenario
            in OskCompetitorComparisonCatalog.scenarios) {
          expect(
            find.byKey(Key('comparison_scenario_card_${scenario.id}')),
            findsOneWidget,
          );
          expect(
            find.byKey(Key('live_demo_btn_${scenario.id}')),
            findsOneWidget,
          );
          expect(find.text(scenario.title), findsOneWidget);
        }
      },
    );

    testWidgets(
      'filtruje scenariusze i powraca do pełnej listy bez błędów layoutu na mobile',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          wrapWithTheme(
            const OskCompetitorLiveComparisonModal(),
            surfaceSize: const Size(390, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('▶ Pokaż tę funkcję na żywo'), findsNWidgets(5));

        final Finder filter3 = find.byKey(const Key('comparison_filter_3'));
        await tester.ensureVisible(filter3);
        await tester.tap(filter3);
        await tester.pumpAndSettle();

        expect(find.text('▶ Pokaż tę funkcję na żywo'), findsOneWidget);
        expect(
          find.text('Dopuszczenie kursanta do pierwszej jazdy w aucie'),
          findsOneWidget,
        );

        final Finder filterAll = find.byKey(const Key('comparison_filter_all'));
        await tester.ensureVisible(filterAll);
        await tester.tap(filterAll);
        await tester.pumpAndSettle();

        expect(find.text('▶ Pokaż tę funkcję na żywo'), findsNWidgets(5));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'przycisk Pokaż tę funkcję na żywo przekazuje właściwą trasę modułu i zamyka modal',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final List<String> launchedRoutes = <String>[];

        for (final OskCompetitorScenario scenario
            in OskCompetitorComparisonCatalog.scenarios) {
          await tester.pumpWidget(
            wrapWithTheme(
              Builder(
                builder: (BuildContext context) {
                  return Center(
                    child: ElevatedButton(
                      onPressed: () => showOskCompetitorLiveComparisonModal(
                        context,
                        onShowLiveModule: (String route, _) {
                          launchedRoutes.add(route);
                        },
                      ),
                      child: const Text('Start'),
                    ),
                  );
                },
              ),
            ),
          );

          await tester.tap(find.text('Start'));
          await tester.pumpAndSettle();

          final Finder btnFinder =
              find.byKey(Key('live_demo_btn_${scenario.id}'));
          await tester.ensureVisible(btnFinder);
          await tester.tap(btnFinder);
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('osk_competitor_live_comparison_modal')),
            findsNothing,
          );
          expect(launchedRoutes.last, scenario.liveModuleRoute);
        }

        expect(
          launchedRoutes,
          <String>[
            '/osk/intersection-lab',
            '/osk-admin',
            '/osk/car-pass',
            '/osk/protocol',
            '/osk/glossary',
          ],
        );
      },
    );

    testWidgets(
      'nawiguje przez GoRouter i zamyka się klawiszem Escape',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final GoRouter router = GoRouter(
          initialLocation: '/pitch',
          routes: <RouteBase>[
            GoRoute(
              path: '/pitch',
              builder: (BuildContext context, GoRouterState state) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () =>
                          showOskCompetitorLiveComparisonModal(context),
                      child: const Text('Porównywarka'),
                    ),
                  ),
                );
              },
            ),
            GoRoute(
              path: '/osk/car-pass',
              builder: (BuildContext context, GoRouterState state) {
                return const Scaffold(
                  body: Center(child: Text('Ekran Przepustki do Auta')),
                );
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        // Test zamknięcia przez Escape.
        await tester.tap(find.text('Porównywarka'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('osk_competitor_live_comparison_modal')),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('osk_competitor_live_comparison_modal')),
          findsNothing,
        );

        // Test nawigacji GoRouter po kliknięciu „▶ Pokaż tę funkcję na żywo”.
        await tester.tap(find.text('Porównywarka'));
        await tester.pumpAndSettle();

        final Finder carPassBtn =
            find.byKey(const Key('live_demo_btn_first_car_drive_readiness'));
        await tester.ensureVisible(carPassBtn);
        await tester.tap(carPassBtn);
        await tester.pumpAndSettle();

        expect(find.text('Ekran Przepustki do Auta'), findsOneWidget);
      },
    );
  });
}
