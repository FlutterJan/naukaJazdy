import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/practical/widgets/engine_bay_interactive_diagram.dart';

void main() {
  group('PracticalExam domain model & WORD Zadanie 1 draw', () {
    test('provides 5 exam car models each with 5 engine bay hotspots', () {
      expect(ExamCarModel.values, hasLength(5));
      expect(
        ExamCarModel.values.map((m) => m.displayName).toList(),
        equals(<String>[
          'Hyundai i20',
          'Toyota Yaris',
          'Skoda Fabia',
          'Suzuki Swift',
          'Kia Rio',
        ]),
      );

      for (final car in ExamCarModel.values) {
        final spots = hotspotsForCarModel(car);
        expect(spots, hasLength(5));
        expect(
          spots.map((s) => s.id).toSet(),
          equals(EngineBayHotspotId.values.toSet()),
        );
        for (final s in spots) {
          expect(s.normalizedPos.dx, inInclusiveRange(0.05, 0.95));
          expect(s.normalizedPos.dy, inInclusiveRange(0.05, 0.95));
          expect(s.locationHint, isNotEmpty);
          expect(s.whatToSayToExaminer, isNotEmpty);
          expect(s.checkSteps, isNotEmpty);
        }
      }
    });

    test('generateWordYardDraw selects 1 engine item + 1 external light', () {
      expect(wordExternalLights, hasLength(8));

      final draw = generateWordYardDraw(
        ExamCarModel.toyotaYaris,
        random: math.Random(123),
      );
      expect(draw.car, ExamCarModel.toyotaYaris);
      expect(
        hotspotsForCarModel(ExamCarModel.toyotaYaris)
            .any((s) => s.id == draw.engineElement.id),
        isTrue,
      );
      expect(wordExternalLights.contains(draw.lightElement), isTrue);

      expect(wordCockpitPrepSteps, hasLength(5));
      expect(wordPlacManeuvers, hasLength(2));
    });
  });

  group('PracticalExamScreen UI & Interactions', () {
    testWidgets(
        'switches 5 WORD cars, taps hotspots, runs WORD draw simulator, checks cockpit prep and views maneuvers',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PracticalExamScreen(drawSeed: 7),
        ),
      );
      await tester.pumpAndSettle();

      // Domyślnie aktywna zakładka 1 + schemat komory silnika Hyundai i20
      expect(find.byType(EngineBayInteractiveDiagram), findsOneWidget);
      expect(find.textContaining('Hyundai i20'), findsWidgets);

      // Przełączenie auta na Skoda Fabia + wybór Hotspota #2 (Chłodniczy)
      await tester.ensureVisible(find.byKey(const Key('car_model_skodaFabia')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('car_model_skodaFabia')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('engine_hotspot_coolant')));
      await tester.tap(find.byKey(const Key('engine_hotspot_coolant')));
      await tester.pumpAndSettle();
      expect(find.textContaining('kulisty zbiorniczek'), findsWidgets);

      // Sprawdzenie punktu dotykowego #3 (Płyn hamulcowy)
      await tester
          .ensureVisible(find.byKey(const Key('engine_hotspot_brakeFluid')));
      await tester.tap(find.byKey(const Key('engine_hotspot_brakeFluid')));
      await tester.pumpAndSettle();
      final inspectionCard = find.byKey(const Key('hotspot_inspection_card'));
      expect(
        find.descendant(
          of: inspectionCard,
          matching: find.text('Płyn hamulcowy'),
        ),
        findsOneWidget,
      );

      // Symulator Losowania na Placu WORD
      await tester.ensureVisible(find.byKey(const Key('practical_draw_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('practical_draw_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('practical_draw_result')), findsOneWidget);
      expect(find.textContaining('1. Maska:'), findsOneWidget);
      expect(find.textContaining('2. Światła:'), findsOneWidget);

      // Zakładka 2: Przygotowanie (Fotel -> Lusterka -> Pasy -> Drzwi)
      await tester
          .ensureVisible(find.byKey(const Key('practical_tab_preparation')));
      await tester.tap(find.byKey(const Key('practical_tab_preparation')));
      await tester.pumpAndSettle();

      expect(find.text('0 / 5'), findsOneWidget);
      await tester.tap(find.text('1. Fotel kierowcy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2. Lusterka (wewnętrzne i boczne)'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 5'), findsOneWidget);

      // Zakładka 3: Łuk („Koperta”) i Górka
      await tester
          .ensureVisible(find.byKey(const Key('practical_tab_maneuvers')));
      await tester.tap(find.byKey(const Key('practical_tab_maneuvers')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Jazda pasem ruchu do przodu i do tyłu'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Ruszanie z miejsca do przodu na wzniesieniu'),
        findsOneWidget,
      );
    });

    testWidgets('renders cleanly in OLED Dark Mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const PracticalExamScreen(
            initialCar: ExamCarModel.suzukiSwift,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EngineBayInteractiveDiagram), findsOneWidget);
      expect(find.text('Suzuki Swift'), findsWidgets);
    });
  });
}

