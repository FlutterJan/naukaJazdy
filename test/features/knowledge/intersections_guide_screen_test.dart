import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/knowledge/intersections_guide_screen.dart';
import 'package:nauka_jazdy/features/knowledge/models/intersection_lesson_model.dart';
import 'package:nauka_jazdy/features/knowledge/widgets/intersection_diagram_painter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Intersections curriculum integrity', () {
    test('provides exactly 8 valid visual cards covering all hierarchy & WORD topics',
        () {
      expect(intersectionLessons, hasLength(8));

      for (int i = 0; i < intersectionLessons.length; i++) {
        final lesson = intersectionLessons[i];
        expect(lesson.index, i + 1);
        expect(lesson.title, isNotEmpty);
        expect(lesson.subtitle, isNotEmpty);
        expect(lesson.keyRuleSummary, isNotEmpty);
        expect(lesson.detailedExplanation, isNotEmpty);
        expect(lesson.vehicles, hasLength(3));
        expect(lesson.correctOrder, hasLength(3));
        expect(lesson.correctOrder.toSet(), equals(<String>{'A', 'B', 'C'}));
        expect(
          lesson.vehicles.map((v) => v.id).toSet(),
          equals(<String>{'A', 'B', 'C'}),
        );
      }

      // Weryfikacja kluczowych reguł Prawa o ruchu drogowym na poszczególnych kartach:
      expect(intersectionLessons[0].policeStance,
          PoliceOfficerStance.openEastWestCloseNorthSouth);
      expect(intersectionLessons[0].correctOrder, equals(<String>['A', 'C', 'B']));

      expect(intersectionLessons[1].correctOrder, equals(<String>['A', 'C', 'B']));
      expect(intersectionLessons[2].correctOrder, equals(<String>['B', 'A', 'C']));

      // Karta 4: Równorzędne z wyjątkiem dla tramwaju (A = tramwaj jedzie 1.)
      expect(intersectionLessons[3].hasTramTracks, isTrue);
      expect(intersectionLessons[3].vehicles.first.kind,
          IntersectionVehicleKind.tram);
      expect(intersectionLessons[3].correctOrder, equals(<String>['A', 'B', 'C']));

      // Karta 5: Łamane pierwszeństwo D-1 + T-6a (B z prawej przed C, A na A-7 ostatni)
      expect(intersectionLessons[4].correctOrder, equals(<String>['B', 'C', 'A']));

      // Karta 6: Sygnalizacja świetlna + skręcający tramwaj ustępuje prosto jadącemu B
      expect(intersectionLessons[5].hasTramTracks, isTrue);
      expect(intersectionLessons[5].correctOrder, equals(<String>['B', 'A', 'C']));

      // Karty 7 i 8: Rondo C-12 + A-7 vs samo C-12
      expect(intersectionLessons[6].layoutType,
          IntersectionLayoutType.roundaboutSingleLane);
      expect(intersectionLessons[6].correctOrder, equals(<String>['A', 'B', 'C']));
      expect(intersectionLessons[7].layoutType,
          IntersectionLayoutType.roundaboutDualLane);
      expect(intersectionLessons[7].correctOrder, equals(<String>['A', 'B', 'C']));
    });
  });

  group('IntersectionsGuideScreen UI & Interactive Ordering', () {
    testWidgets(
        'renders Canvas schema, evaluates 1 -> 2 -> 3 selection, supports retry, persists progress and switches all 8 cards',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const IntersectionsGuideScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Karta 1 + Canvas + pytanie sprawdzające
      expect(find.text('Skrzyżowania i Pierwszeństwo'), findsOneWidget);
      expect(find.byType(IntersectionDiagramCanvas), findsOneWidget);
      expect(
        find.text(
          'Który pojazd przejedzie jako pierwszy? Kliknij właściwą kolejność (1 -> 2 -> 3)',
        ),
        findsOneWidget,
      );
      expect(find.text('0 / 8'), findsOneWidget);

      // Błędna kolejność na Karcie 1: B -> A -> C
      for (final id in const ['B', 'A', 'C']) {
        await tester.ensureVisible(find.byKey(Key('intersection_vehicle_$id')));
        await tester.tap(find.byKey(Key('intersection_vehicle_$id')));
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const Key('intersection_feedback_box')), findsOneWidget);
      expect(
        find.textContaining('Twoja kolejność: B → A → C. Poprawna: A → C → B'),
        findsOneWidget,
      );
      expect(find.text('0 / 8'), findsOneWidget);

      // Reset („Spróbuj ponownie”) i wybór właściwej kolejności: A -> C -> B
      await tester.ensureVisible(
          find.byKey(const Key('intersection_retry_button')));
      await tester.tap(find.byKey(const Key('intersection_retry_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('intersection_feedback_box')), findsNothing);

      for (final id in const ['A', 'C', 'B']) {
        await tester.ensureVisible(find.byKey(Key('intersection_vehicle_$id')));
        await tester.tap(find.byKey(Key('intersection_vehicle_$id')));
        await tester.pumpAndSettle();
      }
      expect(
        find.text('Dobrze! Właściwa kolejność: A → C → B'),
        findsOneWidget,
      );
      expect(find.text('1 / 8'), findsOneWidget);

      // Zapis postępu w SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('intersections_completed_cards_v1'),
        contains('1'),
      );

      // Przejście po kolejnych kartach (np. Karta 4 Tramwaj, Karta 5 T-6a, Karta 8 Rondo bez A-7)
      await tester.tap(find.byKey(const Key('intersection_next_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sygnalizacja świetlna wyłącza znaki'),
          findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('intersection_tab_4')));
      await tester.tap(find.byKey(const Key('intersection_tab_4')));
      await tester.pumpAndSettle();
      expect(find.textContaining('WYJĄTEK dla tramwaju'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('intersection_tab_8')));
      await tester.tap(find.byKey(const Key('intersection_tab_8')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Rondo z samym C-12'), findsOneWidget);

      // Rozwiązanie Karty 8 (A -> B -> C) w podsumowaniu podbija licznik do 2 / 8
      for (final id in const ['A', 'B', 'C']) {
        await tester.ensureVisible(find.byKey(Key('intersection_vehicle_$id')));
        await tester.tap(find.byKey(Key('intersection_vehicle_$id')));
        await tester.pumpAndSettle();
      }
      expect(find.text('2 / 8'), findsOneWidget);
    });

    testWidgets('renders cleanly in OLED Dark Mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const IntersectionsGuideScreen(initialCardIndex: 4),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Łamane pierwszeństwo'), findsOneWidget);
      expect(find.byType(IntersectionDiagramCanvas), findsOneWidget);
    });
  });
}

