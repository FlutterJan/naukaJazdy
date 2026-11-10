import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/listaZnak%C3%B3w.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RoadSignRepository & RoadSignBadge', () {
    test('loads all 10 categories offline from assets/road_signs_pl.json', () async {
      final repo = RoadSignRepository.instance;
      await repo.ensureInitialized();

      const expectedCategories = <String>[
        'warning',
        'prohibition',
        'mandatory',
        'information',
        'direction',
        'complementary',
        'plates',
        'horizontal',
        'traffic_lights',
        'additional',
      ];

      for (final category in expectedCategories) {
        final signs = repo.getSignsForCategory(category);
        expect(signs, isNotEmpty, reason: 'Category $category should not be empty');
        for (final sign in signs) {
          expect(sign.code, isNotEmpty);
          expect(sign.namePl, isNotEmpty);
          expect(sign.nameEn, isNotEmpty);
          expect(sign.nameDe, isNotEmpty);
          expect(sign.nameUk, isNotEmpty);
          expect(sign.descriptionPl, isNotEmpty);
          expect(sign.legalRule, isNotEmpty);
          expect(sign.svgOrIconType, isNotEmpty);
        }
      }

      expect(repo.allSigns.length, 359);
      expect(
        RoadSignRepository.resolveCategoryId(
          'https://znaki-drogowe.pl/znaki-ostrzegawcze',
        ),
        'warning',
      );
      expect(
        RoadSignRepository.resolveCategoryId(
          'https://znaki-drogowe.pl/tabliczki-do-znakow',
        ),
        'plates',
      );
    });

    testWidgets('RoadSignBadge renders vector shields for all sign families', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Wrap(
              children: [
                RoadSignBadge(code: 'A-1', category: 'warning'),
                RoadSignBadge(code: 'A-7', category: 'warning'),
                RoadSignBadge(code: 'B-20', category: 'prohibition'),
                RoadSignBadge(code: 'B-33', category: 'prohibition'),
                RoadSignBadge(code: 'C-5', category: 'mandatory'),
                RoadSignBadge(code: 'D-1', category: 'information'),
                RoadSignBadge(code: 'E-15a', category: 'direction'),
                RoadSignBadge(code: 'F-14a', category: 'complementary'),
                RoadSignBadge(code: 'T-6a', category: 'plates'),
                RoadSignBadge(code: 'P-10', category: 'horizontal'),
                RoadSignBadge(code: 'S-2', category: 'traffic_lights'),
                RoadSignBadge(code: 'G-3', category: 'additional'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('A-1'), findsOneWidget);
      expect(find.text('B-20'), findsOneWidget);
      expect(find.text('STOP'), findsOneWidget);
      expect(find.text('T-6a'), findsOneWidget);
      expect(find.text('G-3'), findsOneWidget);
    });

    testWidgets('ListaZnakow loads signs offline and supports search filtering', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ListaZnakow(
            categoryId: 'warning',
            name: 'Znaki ostrzegawcze',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('A-1'), findsOneWidget);
      expect(find.text('Niebezpieczny zakręt w prawo'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'A-7');
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(RoadSignBadge),
          matching: find.text('A-7'),
        ),
        findsOneWidget,
      );
      expect(find.text('Ustąp pierwszeństwa'), findsOneWidget);
      expect(find.text('A-1'), findsNothing);

      // Otwarcie modalu szczegółów z zasadą na egzamin WORD.
      await tester.tap(find.text('Ustąp pierwszeństwa'));
      await tester.pumpAndSettle();
      expect(find.text('Zasada na egzamin WORD'), findsOneWidget);
    });
  });
}
