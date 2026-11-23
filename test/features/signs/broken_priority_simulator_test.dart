import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/features/signs/widgets/broken_priority_simulator.dart';

Widget _wrapWithApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: SingleChildScrollView(child: child),
    ),
  );
}

void main() {
  group('BrokenPriorityIntersectionSimulator', () {
    test('supportsBrokenPrioritySimulator rozpoznaje wymagane znaki', () {
      for (final code in const [
        'D-1',
        'A-7',
        'B-20',
        'A-5',
        'T-6a',
        'T-6b',
        'T-6c',
        'T-6d',
        'C-12',
      ]) {
        expect(supportsBrokenPrioritySimulator(code), isTrue, reason: code);
      }
      expect(supportsBrokenPrioritySimulator('B-36'), isFalse);
    });

    testWidgets('przełącza 4 scenariusze WORD oraz wariant ronda C-12', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const BrokenPriorityIntersectionSimulator(signCode: 'D-1'),
        ),
      );
      await tester.pumpAndSettle();

      // Domyślnie scenariusz 1 (D-1 + T-6a)
      expect(
        find.textContaining('Łamane pierwszeństwo (D-1 + T-6a)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('1. Jedzie pojazd B'),
        findsOneWidget,
      );

      // Przełączenie na scenariusz 2 (A-7 + T-6c)
      await tester.tap(find.byKey(const Key('simulator_scenario_1')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Wjazd z podporządkowanej (A-7 + T-6c)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('1. Jedzie pojazd C'),
        findsOneWidget,
      );

      // Przełączenie na scenariusz 3 (A-5 równorzędne)
      await tester.tap(find.byKey(const Key('simulator_scenario_2')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Skrzyżowanie równorzędne (A-5)'),
        findsOneWidget,
      );

      // Przełączenie na scenariusz 4 (Rondo C-12 + A-7 vs samo C-12)
      await tester.tap(find.byKey(const Key('simulator_scenario_3')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Rondo z C-12 + A-7'),
        findsOneWidget,
      );
      expect(
        find.textContaining('2. Jedzie pojazd B'),
        findsOneWidget,
      );

      // Przełączenie na wariant bez A-7 (tramwaj + prawa ręka dla A)
      await tester.tap(
        find.byKey(const Key('simulator_roundabout_without_a7')),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Rondo bez A-7 (samo C-12)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('1. Jedzie Tramwaj T'),
        findsOneWidget,
      );
      expect(
        find.textContaining('2. Jedzie nasz pojazd A'),
        findsOneWidget,
      );
    });

    testWidgets('uruchamia animację kolejności przejazdu (1 -> 2 -> 3) i reset', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const BrokenPriorityIntersectionSimulator(signCode: 'D-1'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('simulator_play_button')));
      await tester.tap(find.byKey(const Key('simulator_play_button')));

      // Krok pośredni w trakcie animacji
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('simulator_intersection_canvas')), findsOneWidget);

      // Zakończenie pełnej sekwencji 3600 ms
      await tester.pump(const Duration(milliseconds: 3500));
      await tester.pumpAndSettle();

      // Krok ręczny oraz reset
      await tester.tap(find.byKey(const Key('simulator_next_step_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('simulator_reset_button')));
      await tester.pumpAndSettle();
    });

    testWidgets('wbudowuje się w RoadSignDetailScreen tylko dla znaków pierwszeństwa', (
      tester,
    ) async {
      const signD1 = RoadSignModel(
        code: 'D-1',
        category: 'informacyjne',
        namePl: 'Droga z pierwszeństwem',
        nameEn: 'Priority road',
        nameDe: 'Vorfahrtstraße',
        nameUk: 'Головна дорога',
        descriptionPl: 'Oznacza początek lub kontynuację drogi z pierwszeństwem.',
        legalRule: 'Art. 25 PoRD',
        svgOrIconType: 'D-1',
      );
      const signB36 = RoadSignModel(
        code: 'B-36',
        category: 'zakazu',
        namePl: 'Zakaz zatrzymywania się',
        nameEn: 'No stopping',
        nameDe: 'Haltverbot',
        nameUk: 'Зупинку заборонено',
        descriptionPl: 'Zabrania zatrzymywania pojazdu.',
        legalRule: '§ 28 Rozporządzenia',
        svgOrIconType: 'B-36',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoadSignDetailScreen(
            key: ValueKey('D-1'),
            initialSign: signD1,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const Key('broken_priority_simulator_card')),
        findsOneWidget,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoadSignDetailScreen(
            key: ValueKey('B-36'),
            initialSign: signB36,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const Key('broken_priority_simulator_card')),
        findsNothing,
      );
    });

    testWidgets('szybkie przejście do symulatora z RoadSignsHomeScreen', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoadSignsHomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('knowledge_tab_simulators')));
      await tester.pumpAndSettle();

      final btn = find.byKey(
        const Key('knowledge_broken_priority_simulator_button'),
      );
      expect(btn, findsOneWidget);
      await tester.ensureVisible(btn);
      await tester.tap(btn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('broken_priority_simulator_card')),
        findsOneWidget,
      );
    });
  });
}
