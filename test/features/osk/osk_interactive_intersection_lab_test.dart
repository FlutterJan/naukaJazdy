import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/data/osk_intersection_lab_catalog.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_interactive_intersection_lab_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('OskIntersectionLabCatalog', () {
    test('zawiera dokładnie 30 scenariuszy (po 6 na każdy z 5 poziomów)', () {
      expect(OskIntersectionLabCatalog.scenarios.length, 30);

      for (final IntersectionLabDifficulty diff
          in IntersectionLabDifficulty.values) {
        final List<LabIntersectionScenario> byLevel = OskIntersectionLabCatalog
            .scenarios
            .where((s) => s.difficulty == diff)
            .toList();
        expect(
          byLevel.length,
          6,
          reason: 'Poziom ${diff.level} musi mieć dokładnie 6 scenariuszy',
        );
      }

      final Set<String> ids = <String>{};
      for (int i = 0; i < OskIntersectionLabCatalog.scenarios.length; i++) {
        final LabIntersectionScenario s =
            OskIntersectionLabCatalog.scenarios[i];
        expect(s.number, i + 1);
        expect(ids.add(s.id), isTrue);
        expect(s.vehicles.length, inInclusiveRange(3, 4));

        final List<int> orders =
            s.vehicles.map((v) => v.correctOrder).toList()..sort();
        expect(
          orders,
          List<int>.generate(s.vehicles.length, (idx) => idx + 1),
          reason: 'Scenariusz #${s.number} musi mieć spójne kolejności 1..N',
        );
      }
    });
  });

  group('OskInteractiveIntersectionLabScreen Widget Tests', () {
    Future<Widget> buildSubject({int initialScenarioIndex = 0}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: OskInteractiveIntersectionLabScreen(
            initialScenarioIndex: initialScenarioIndex,
          ),
        ),
      );
    }

    testWidgets(
      'poprawna kolejność przejazdu zalicza scenariusz i odblokowuje odznakę',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(await buildSubject());
        await tester.pumpAndSettle();

        expect(find.text('Laboratorium 30 Skrzyżowań WORD'), findsOneWidget);
        expect(find.text('Scenariusz 1 z 30'), findsOneWidget);

        // Scenariusz #1: poprawna kolejność to B -> A -> C
        await tester.tap(find.byKey(const Key('lab_vehicle_B')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lab_vehicle_A')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lab_vehicle_C')));
        await tester.pump();

        await tester.tap(find.byKey(const Key('lab_run_simulation_btn')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('lab_outcome_passed')), findsOneWidget);
        expect(find.byKey(const Key('lab_passed_badge')), findsOneWidget);
        expect(find.text('1/30'), findsOneWidget);
      },
    );

    testWidgets(
      'błędna kolejność wyświetla kolizję, przepis i przycisk AI Instruktora',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(await buildSubject());
        await tester.pumpAndSettle();

        // Błędna kolejność: A -> B -> C zamiast B -> A -> C
        await tester.tap(find.byKey(const Key('lab_vehicle_A')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lab_vehicle_B')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lab_vehicle_C')));
        await tester.pump();

        await tester.tap(find.byKey(const Key('lab_run_simulation_btn')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('lab_outcome_collision')), findsOneWidget);
        expect(
          find.textContaining('Wymuszenie pierwszeństwa na pozycji 1'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('lab_ask_ai_instructor_btn')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'przełączanie poziomów 3, 4 i 5 oraz responsywność na mobile 390x844',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(await buildSubject());
        await tester.pumpAndSettle();

        final Finder levelList = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        );

        await tester.drag(levelList, const Offset(-240, 0));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lab_level_3')));
        await tester.pumpAndSettle();
        expect(find.text('Scenariusz 13 z 30'), findsOneWidget);

        await tester.drag(levelList, const Offset(-400, 0));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lab_level_4')));
        await tester.pumpAndSettle();
        expect(find.text('Scenariusz 19 z 30'), findsOneWidget);

        await tester.drag(levelList, const Offset(-400, 0));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lab_level_5')));
        await tester.pumpAndSettle();
        expect(find.text('Scenariusz 25 z 30'), findsOneWidget);
      },
    );
  });
}
