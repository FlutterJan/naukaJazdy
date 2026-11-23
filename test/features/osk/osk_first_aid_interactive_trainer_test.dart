import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_first_aid_interactive_trainer_screen.dart';

Widget _buildTestApp({
  Size size = const Size(1280, 800),
  FirstAidTrainerTab initialTab = FirstAidTrainerTab.cprMetronome,
}) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: OskFirstAidInteractiveTrainerScreen(initialTab: initialTab),
      ),
    ),
  );
}

void main() {
  group('OskFirstAidInteractiveTrainerScreen', () {
    testWidgets(
      'Metronom RKO 30:2 odlicza 110 BPM (1..30), przełącza na 2 oddechy ratownicze i wraca do kolejnego cyklu',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(_buildTestApp(size: const Size(1280, 900)));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('osk_first_aid_trainer_screen')), findsOneWidget);
        expect(find.text('110 BPM'), findsWidgets);
        expect(find.text('0 / 30'), findsOneWidget);
        expect(find.text('Cykle 30:2: 0'), findsOneWidget);

        // Start metronomu (1. uciśnięcie startuje natychmiast)
        await tester.tap(find.byKey(const Key('rko_metronome_toggle_btn')));
        await tester.pump();
        expect(find.text('1 / 30'), findsOneWidget);

        // 110 BPM => ~545 ms na uciśnięcie; przejdźmy przez kolejne 29 uciśnięć do 30 / 30
        for (int i = 2; i <= 30; i++) {
          await tester.pump(const Duration(milliseconds: 545));
        }
        expect(find.text('30 / 30'), findsOneWidget);

        // Kolejny takt po 30. uciśnięciu przełącza na fazę 2 oddechów ratowniczych
        await tester.pump(const Duration(milliseconds: 545));
        expect(
          find.textContaining('2 Oddechy Ratownicze (odchyl głowę, zatkaj nos'),
          findsOneWidget,
        );
        expect(find.text('1 / 2'), findsOneWidget);

        // Drugi oddech ratowniczy po 1500 ms
        await tester.pump(const Duration(milliseconds: 1500));
        expect(find.text('2 / 2'), findsOneWidget);

        // Powrót do kolejnego cyklu uciśnięć 30:2 i inkrementacja licznika cykli
        await tester.pump(const Duration(milliseconds: 1500));
        expect(find.text('Cykle 30:2: 1'), findsOneWidget);
        expect(find.text('1 / 30'), findsOneWidget);

        // Reset zatrzymuje metronom i zeruje licznik
        await tester.tap(find.byKey(const Key('rko_metronome_reset_btn')));
        await tester.pump();
        expect(find.text('0 / 30'), findsOneWidget);
        expect(find.text('Cykle 30:2: 0'), findsOneWidget);
      },
    );

    testWidgets(
      'Symulator decyzyjny wypadku drogowego zawiera wszystkie 7 scenariuszy (w tym zadławienia i oparzenia) i zalicza poprawne decyzje',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('tab_accident_simulator')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('accident_simulator_view')), findsOneWidget);
        expect(kOskFirstAidScenarios.length, 7);
        expect(find.text('Scenariusze: 0/7'), findsOneWidget);

        // Przejście przez wszystkie 7 scenariuszy i wybór poprawnych odpowiedzi
        for (final FirstAidAccidentScenario scenario in kOskFirstAidScenarios) {
          final navFinder = find.byKey(Key('scenario_nav_${scenario.id}'));
          await tester.ensureVisible(navFinder);
          await tester.tap(navFinder);
          await tester.pumpAndSettle();

          expect(
            find.byKey(Key('scenario_detail_${scenario.id}')),
            findsOneWidget,
          );

          for (int d = 0; d < scenario.decisions.length; d++) {
            final int correctIdx = scenario.decisions[d].correctIndex;
            final optFinder = find.byKey(
              Key('decision_${scenario.id}_${d}_opt_$correctIdx'),
            );
            await tester.ensureVisible(optFinder);
            await tester.tap(optFinder);
            await tester.pumpAndSettle();
          }
        }

        expect(find.text('Scenariusze: 7/7'), findsOneWidget);
        expect(
          find.textContaining('wtopionego ubrania'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'Symulator Defibrylatora AED: rozmieszcza 2 elektrody, analizuje rytm, zaleca wyładowanie i wraca do metronomu 30:2',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(_buildTestApp(size: const Size(1280, 900)));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('tab_aed_simulator')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('aed_simulator_view')), findsOneWidget);
        expect(find.byKey(const Key('aed_torso_canvas')), findsOneWidget);

        // Naklejenie obu elektrod na tułowiu
        await tester.tap(find.byKey(const Key('aed_pad_right_clavicle')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('aed_pad_left_axillary')));
        await tester.pump();

        // Faza analizy rytmu
        expect(
          find.text('Trwa analiza rytmu – nie dotykaj pacjenta'),
          findsWidgets,
        );

        // Po 2 sekundach AED zaleca wyładowanie
        await tester.pump(const Duration(seconds: 2));
        expect(
          find.text('Zalecane wyładowanie – wciśnij migający przycisk'),
          findsWidgets,
        );
        expect(find.byKey(const Key('aed_shock_button')), findsOneWidget);

        // Wciśnięcie przycisku wyładowania i powrót do RKO 30:2
        await tester.tap(find.byKey(const Key('aed_shock_button')));
        await tester.pump();
        expect(find.byKey(const Key('aed_return_to_cpr_btn')), findsOneWidget);

        await tester.tap(find.byKey(const Key('aed_return_to_cpr_btn')));
        await tester.pump();
        expect(find.byKey(const Key('rko_metronome_view')), findsOneWidget);
        expect(find.text('1 / 30'), findsOneWidget);

        // Zatrzymanie metronomu przed końcem testu
        await tester.tap(find.byKey(const Key('rko_metronome_reset_btn')));
        await tester.pump();
      },
    );
  });
}
