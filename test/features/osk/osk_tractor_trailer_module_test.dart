import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_tractor_trailer_module_screen.dart';

void main() {
  group('TractorTrailerRulesCalculator (unit)', () {
    test('Kat. T od 16 lat, ciągnik 30 km/h, 2 przyczepy 22 m, zakaz D-9 i D-7',
        () {
      final eval = TractorTrailerRulesCalculator.evaluate(
        preset: TractorVehiclePreset.tractorTwoTrailers,
        driverAge: 16,
        carryingWorkCrewOnTrailer: false,
      );

      expect(eval.ageEligible, isTrue);
      expect(eval.effectiveMaxSpeedKmh, 30);
      expect(eval.maxLengthMeters, 22.0);
      expect(eval.canEnterHighways, isFalse);
    });

    test('pojazd wolnobieżny max 25 km/h, a z drużyną roboczą spada do 20 km/h',
        () {
      final slowEval = TractorTrailerRulesCalculator.evaluate(
        preset: TractorVehiclePreset.slowMovingVehicle,
        driverAge: 16,
        carryingWorkCrewOnTrailer: false,
      );
      expect(slowEval.effectiveMaxSpeedKmh, 25);

      final crewEval = TractorTrailerRulesCalculator.evaluate(
        preset: TractorVehiclePreset.tractorOneTrailer,
        driverAge: 18,
        carryingWorkCrewOnTrailer: true,
      );
      expect(crewEval.effectiveMaxSpeedKmh, 20);
    });

    test('odrzuca kursanta poniżej 16 lat dla Kat. T', () {
      final eval = TractorTrailerRulesCalculator.evaluate(
        preset: TractorVehiclePreset.tractorSolo,
        driverAge: 15,
        carryingWorkCrewOnTrailer: false,
      );

      expect(eval.ageEligible, isFalse);
      expect(eval.statusSummary, contains('16 lat'));
    });
  });

  Widget buildSubject({
    Size size = const Size(1440, 900),
    void Function(String categoryCode)? onStartTraining,
  }) {
    return ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(size: size),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: OskTractorTrailerModuleScreen(
            onStartTraining: onStartTraining,
          ),
        ),
      ),
    );
  }

  group('OskTractorTrailerModuleScreen (widget)', () {
    testWidgets(
      'wyświetla uprawnienia Kat. T (16 lat, AM), limity 30/25 km/h i zakaz D-9/D-7',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.textContaining('30 km/h'), findsWidgets);
        expect(find.textContaining('22 m'), findsWidgets);
        expect(find.text('ZAKAZ WJAZDU'), findsOneWidget);
        expect(find.textContaining('kategorii AM'), findsOneWidget);

        // Przełączenie na pojazd wolnobieżny -> 25 km/h
        await tester.tap(
          find.byKey(const Key('tractor_preset_slow_moving')),
        );
        await tester.pumpAndSettle();
        expect(find.text('25 km/h'), findsOneWidget);
      },
    );

    testWidgets(
      'zakładka Wyposażenie i hamulce ostrzega o rozpiętych pedałach na drodze publicznej',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('tractor_tab_equipment')));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('trójkąt ze ściętymi wierzchołkami'),
          findsWidgets,
        );
        expect(
          find.textContaining('pneumatyczny (1- i 2-przewodowy)'),
          findsOneWidget,
        );
        expect(
          find.textContaining('MUSZĄ być spięte razem'),
          findsOneWidget,
        );

        // Rozpięcie pedałów -> komunikat o zagrożeniu
        await tester.tap(
          find.byKey(const Key('tractor_brake_pedals_switch')),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('NIEBEZPIECZNE NA DRODZE PUBLICZNEJ'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'zakładka Zestaw 22 m i przyczepy weryfikuje długość 22 m, przewóz osób oraz przycisk treningu Kat. T',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        String? launchedCategory;
        await tester.pumpWidget(
          buildSubject(onStartTraining: (cat) => launchedCategory = cat),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('tractor_tab_trailer_rules')));
        await tester.pumpAndSettle();

        expect(find.textContaining('22 m'), findsWidgets);
        expect(find.textContaining('drużyny roboczej'), findsWidgets);
        expect(find.textContaining('B oraz B+E'), findsOneWidget);

        // Próba 3 przyczep -> ZABRONIONE
        await tester.tap(find.byKey(const Key('tractor_trailer_count_3')));
        await tester.pumpAndSettle();
        expect(find.textContaining('ZABRONIONE'), findsOneWidget);

        // Przejście do zakładki Trening Kat. T i kliknięcie przycisku
        final trainingTab = find.byKey(const Key('tractor_tab_training'));
        await tester.ensureVisible(trainingTab);
        await tester.tap(trainingTab);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('tractor_training_card_btn_t')),
        );
        await tester.pumpAndSettle();
        expect(launchedCategory, 'T');
      },
    );
  });
}
