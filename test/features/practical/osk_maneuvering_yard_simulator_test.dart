import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_maneuvering_yard_simulator_screen.dart';

Widget _wrapTestApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  group('OskManeuveringYardSimulatorScreen', () {
    testWidgets(
      'Sekcja 1: Losowanie WORD + zegar 05:00 + zaliczenie elementu pod maską i światła',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            const OskManeuveringYardSimulatorScreen(drawSeed: 7),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Symulator Placu Manewrowego WORD'), findsOneWidget);
        expect(find.byKey(const Key('yard_task1_timer_badge')), findsOneWidget);
        expect(find.text('05:00'), findsOneWidget);

        // Start i zatrzymanie zegara 5 min
        await tester.tap(
          find.byKey(const Key('yard_task1_timer_toggle_button')),
        );
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('04:58'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('yard_task1_timer_toggle_button')),
        );
        await tester.pump();

        // Wyznaczamy wylosowany element pod maską i światło z seed=7
        final expectedDraw = generateWordYardDraw(
          ExamCarModel.hyundaiI20,
          random: null,
        );
        expect(expectedDraw.car, ExamCarModel.hyundaiI20);

        // Wybieramy poprawny chip elementu pod maską (szukamy pasującego z 5 hotspotów)
        for (final h in hotspotsForCarModel(ExamCarModel.hyundaiI20)) {
          final chipFinder = find.byKey(Key('yard_hotspot_pick_${h.id.name}'));
          await tester.ensureVisible(chipFinder);
          await tester.tap(chipFinder);
          await tester.pump();
          if (find
              .textContaining('Poprawnie wskazano!')
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        expect(find.textContaining('Poprawnie wskazano!'), findsOneWidget);

        // Wybieramy poprawną opcję światła
        for (final light in wordExternalLights) {
          final optionFinder = find.byKey(Key('yard_light_option_${light.id}'));
          if (optionFinder.evaluate().isEmpty) continue;
          await tester.ensureVisible(optionFinder);
          await tester.tap(optionFinder);
          await tester.pump();
          if (find
              .textContaining('Zadanie 1 ZALICZONE!')
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        expect(find.textContaining('Zadanie 1 ZALICZONE!'), findsOneWidget);
      },
    );

    testWidgets(
      'Sekcja 2: Kolejność 5 kroków przygotowania do jazdy i ostrzeżenie o błędzie kolejności',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            const OskManeuveringYardSimulatorScreen(
              initialSection: YardSimulatorSection.prepSequence,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Próba kliknięcia kroku 3 przed 1 -> błąd kolejności
        await tester.ensureVisible(find.byKey(const Key('yard_prep_step_3')));
        await tester.tap(find.byKey(const Key('yard_prep_step_3')));
        await tester.pump();
        expect(find.byKey(const Key('yard_prep_warning_box')), findsOneWidget);

        // Kliknięcie wszystkich 5 kroków w prawidłowej kolejności: 1 -> 2 -> 3 -> 4 -> 5
        for (int i = 1; i <= 5; i++) {
          final stepFinder = find.byKey(Key('yard_prep_step_$i'));
          await tester.ensureVisible(stepFinder);
          await tester.tap(stepFinder);
          await tester.pump();
        }

        await tester.ensureVisible(
          find.byKey(const Key('yard_prep_verify_drive_button')),
        );
        await tester.tap(
          find.byKey(const Key('yard_prep_verify_drive_button')),
        );
        await tester.pump();
        expect(find.byKey(const Key('yard_prep_success_box')), findsOneWidget);
      },
    );

    testWidgets(
      'Sekcja 3: Schemat 2D Łuku z suwakiem postępu i wskazówkami obserwacji lusterek/tylnej szyby',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            const OskManeuveringYardSimulatorScreen(
              initialSection: YardSimulatorSection.archManeuver,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('yard_arch_canvas')), findsOneWidget);
        expect(
          find.byKey(const Key('yard_arch_progress_slider')),
          findsOneWidget,
        );
        expect(find.textContaining('Faza 1:'), findsOneWidget);

        // Przejście do fazy cofania po łuku (75%)
        await tester.ensureVisible(find.text('75% Łuk tył'));
        await tester.tap(find.text('75% Łuk tył'));
        await tester.pump();
        expect(find.textContaining('Faza 4: Cofanie po łuku'), findsOneWidget);
        expect(find.textContaining('TYLNĄ SZYBĘ'), findsOneWidget);

        // Przejście do odkręcenia kierownicy (90%)
        await tester.ensureVisible(find.text('90% Odkręć koła'));
        await tester.tap(find.text('90% Odkręć koła'));
        await tester.pump();
        expect(
          find.textContaining('Faza 5: Odkręcenie kierownicy'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Sekcja 4: Górka (limit 0,2 m / 20 cm) oraz Tabela 12 Błędów Przerywających Egzamin',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            const OskManeuveringYardSimulatorScreen(
              initialSection: YardSimulatorSection.hillAndErrors,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('yard_hill_canvas')), findsOneWidget);
        expect(find.textContaining('0,2 metra (20 cm)'), findsOneWidget);

        // Etap 2 górki: moment brania
        await tester.tap(find.byKey(const Key('yard_hill_stage_1')));
        await tester.pump();
        expect(find.textContaining('momentu brania'), findsOneWidget);

        // Wszystkie 12 błędów w tabeli
        expect(find.byKey(const Key('yard_critical_error_1')), findsOneWidget);
        expect(
          find.byKey(const Key('yard_critical_error_12')),
          findsOneWidget,
        );

        // Filtr "Plac manewrowy" pokazuje tylko błąd 12
        await tester.ensureVisible(
          find.byKey(const Key('yard_error_filter_yard')),
        );
        await tester.tap(find.byKey(const Key('yard_error_filter_yard')));
        await tester.pump();
        expect(find.byKey(const Key('yard_critical_error_1')), findsNothing);
        expect(
          find.byKey(const Key('yard_critical_error_12')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Sekcja Parkowania WORD: Prostopadłe (przodem/tyłem), Skośne i Równoległe („koperta”) z punktami w lusterkach i zasadą 1 korekty',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            const OskManeuveringYardSimulatorScreen(
              initialSection: YardSimulatorSection.parkingTrainer,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('yard_parking_canvas')), findsOneWidget);
        expect(
          find.byKey(const Key('yard_parking_correction_rule_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('1 korekta'), findsWidgets);

        // Przełączenie na prostopadłe tyłem i krok 35%
        await tester.tap(find.byKey(const Key('yard_parking_perp_reverse')));
        await tester.pump();
        await tester.ensureVisible(find.text('35% Punkt w lusterku'));
        await tester.tap(find.text('35% Punkt w lusterku'));
        await tester.pump();
        expect(find.textContaining('bieg wsteczny (R)'), findsOneWidget);

        // Skośne przodem
        await tester.ensureVisible(
          find.byKey(const Key('yard_parking_type_diagonal')),
        );
        await tester.tap(find.byKey(const Key('yard_parking_type_diagonal')));
        await tester.pump();
        expect(find.textContaining('45°'), findsWidgets);

        // Równoległe tyłem („koperta”)
        await tester.ensureVisible(
          find.byKey(const Key('yard_parking_type_parallel')),
        );
        await tester.tap(find.byKey(const Key('yard_parking_type_parallel')));
        await tester.pump();
        await tester.ensureVisible(find.text('100% Finał'));
        await tester.tap(find.text('100% Finał'));
        await tester.pump();
        expect(find.textContaining('koperta'), findsWidgets);
      },
    );
  });
}
