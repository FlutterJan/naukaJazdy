import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_professional_truck_bus_module_screen.dart';

void main() {
  group('TachographWe561Calculator (unit)', () {
    test('akceptuje jazdę ciągłą 4,5 h (270 min) z przerwą 15+30 min oraz 56h + 34h = 90h', () {
      final eval = TachographWe561Calculator.evaluate(
        continuousMinutes: 270,
        breakPattern: ContinuousBreakPattern.split15Then30,
        extended10hDaysUsed: 2,
        week1Hours: 56,
        week2Hours: 34,
      );

      expect(eval.isFullyCompliant, isTrue);
      expect(eval.remainingWeek2Hours, 34);
      expect(eval.biweeklyTotalHours, 90);
      expect(eval.violations, isEmpty);
    });

    test('odrzuca odwróconą przerwę 30 min + 15 min oraz przekroczenie 2 dni 10h i 90h/2tyg.', () {
      final eval = TachographWe561Calculator.evaluate(
        continuousMinutes: 285,
        breakPattern: ContinuousBreakPattern.split30Then15Invalid,
        extended10hDaysUsed: 3,
        week1Hours: 56,
        week2Hours: 40,
      );

      expect(eval.isFullyCompliant, isFalse);
      expect(eval.continuousDrivingOk, isFalse);
      expect(eval.breakPatternOk, isFalse);
      expect(eval.dailyExtendedOk, isFalse);
      expect(eval.biweeklyOk, isFalse);
      expect(eval.remainingWeek2Hours, 34);
      expect(eval.violations.length, 4);
    });

    test('egzekwuje limit 10 h łącznej pracy w dobie przy pracy w porze nocnej', () {
      final okEval = TachographWe561Calculator.evaluate(
        continuousMinutes: 270,
        breakPattern: ContinuousBreakPattern.single45,
        extended10hDaysUsed: 1,
        week1Hours: 40,
        week2Hours: 40,
        isNightWork: true,
        totalNightShiftWorkHours: 10,
      );
      expect(okEval.isFullyCompliant, isTrue);
      expect(okEval.nightWorkOk, isTrue);

      final badEval = TachographWe561Calculator.evaluate(
        continuousMinutes: 270,
        breakPattern: ContinuousBreakPattern.single45,
        extended10hDaysUsed: 1,
        week1Hours: 40,
        week2Hours: 40,
        isNightWork: true,
        totalNightShiftWorkHours: 11,
      );
      expect(badEval.isFullyCompliant, isFalse);
      expect(badEval.nightWorkOk, isFalse);
      expect(badEval.violations.single, contains('10 h'));
    });
  });

  group('CargoSecuringEn12195Calculator (unit)', () {
    test('wylicza siły 0,8 G przód / 0,5 G boki / 0,5 G tył oraz wpływ maty antypoślizgowej', () {
      final withMat = CargoSecuringEn12195Calculator.evaluate(
        cargoMassKg: 10000,
        useAntiSlipMat: true,
        angleDegrees: 60,
        stfDan: 500,
      );
      final withoutMat = CargoSecuringEn12195Calculator.evaluate(
        cargoMassKg: 10000,
        useAntiSlipMat: false,
        angleDegrees: 60,
        stfDan: 500,
      );

      expect(withMat.forwardForceDan, 8000);
      expect(withMat.lateralForceDan, 5000);
      expect(withMat.backwardForceDan, 5000);
      expect(withMat.frictionCoeff, 0.60);
      expect(withoutMat.frictionCoeff, 0.25);
      expect(withMat.requiredStrapsTopOver, lessThan(withoutMat.requiredStrapsTopOver));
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
          home: OskProfessionalTruckBusModuleScreen(
            onStartTraining: onStartTraining,
          ),
        ),
      ),
    );
  }

  group('OskProfessionalTruckBusModuleScreen (widget)', () {
    testWidgets(
      'symulator tachografu wyświetla normy 4,5h/45min, 15+30 vs 30+15 oraz 56h/90h (34h)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Zgodne z Rozporządzeniem (WE) nr 561/2006'),
          findsOneWidget,
        );
        expect(find.textContaining('90 - 56 = 34 h'), findsOneWidget);

        // Kliknięcie pułapki 30 min + 15 min -> natychmiastowe naruszenie
        await tester.tap(
          find.byKey(const Key('tachograph_break_split_30_15')),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Wykryto naruszenie czasu pracy kierowcy!'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Kolejność 30 min + 15 min jest niedozwolona'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'obsługuje zakładkę odpoczynków (11h, 3+9=12h, 9h max 3x, 45h, 24h)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('truck_bus_tab_rest')));
        await tester.pumpAndSettle();

        expect(find.textContaining('Regularny: min. 11 h'), findsWidgets);
        expect(find.textContaining('Dzielony: 3 h + 9 h = 12 h'), findsWidgets);
        expect(find.textContaining('Regularny: min. 45 h'), findsWidgets);
        expect(find.textContaining('Skrócony: min. 24 h'), findsWidgets);

        await tester.tap(find.byKey(const Key('rest_daily_reduced_9')));
        await tester.pumpAndSettle();

        final slider = find.byKey(const Key('rest_reduced_count_slider'));
        await tester.drag(slider, const Offset(300, 0));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Przekroczono limit skróconych odpoczynków dziennych!'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'wyświetla wymiary pojazdów (12 m, 13,5 m, 15 m, 16,50 m, 18,75 m, 2,55/2,60 m, 4,00 m)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('truck_bus_tab_dimensions')));
        await tester.pumpAndSettle();

        expect(find.textContaining('12,00 m'), findsWidgets);
        expect(find.textContaining('13,50 m'), findsWidgets);
        expect(find.textContaining('15,00 m'), findsWidgets);
        expect(find.textContaining('16,50 m'), findsWidgets);
        expect(find.textContaining('18,75 m'), findsWidgets);
        expect(find.textContaining('2,55 m'), findsWidgets);
        expect(find.textContaining('2,60 m'), findsWidgets);
        expect(find.textContaining('4,00 m'), findsWidgets);

        await tester.tap(find.byKey(const Key('dimension_chip_semi_trailer')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Ciągnik siodłowy z naczepą'), findsWidgets);
      },
    );

    testWidgets(
      'obsługuje sprzęganie/rozprzęganie (kliny pod koła) oraz przyciski treningu Kat. C i Kat. D',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final startedCategories = <String>[];
        await tester.pumpWidget(
          buildSubject(onStartTraining: startedCategories.add),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('truck_bus_tab_coupling')));
        await tester.pumpAndSettle();

        expect(find.textContaining('klinami'), findsWidgets);
        expect(find.text('0 / 5'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coupling_step_couple_chocks')));
        await tester.pumpAndSettle();
        expect(find.text('1 / 5'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coupling_mode_uncouple')));
        await tester.pumpAndSettle();
        expect(find.text('0 / 4'), findsOneWidget);

        final ctaC = find.byKey(
          const Key('truck_bus_start_training_c_button'),
        );
        await tester.ensureVisible(ctaC);
        await tester.tap(ctaC);
        await tester.pumpAndSettle();

        final ctaD = find.byKey(
          const Key('truck_bus_start_training_d_button'),
        );
        await tester.ensureVisible(ctaD);
        await tester.tap(ctaD);
        await tester.pumpAndSettle();

        expect(startedCategories, ['C', 'D']);
      },
    );

    testWidgets(
      'wyświetla Pakiet Mobilności (G2V2, OUT, pora nocna, prom 11h, załoga 9h/30h, oś 11,5 t)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.textContaining('G2V2'), findsWidgets);
        expect(find.textContaining('Tryb OUT'), findsOneWidget);
        expect(find.textContaining('porze nocnej'), findsWidgets);

        await tester.tap(find.byKey(const Key('truck_bus_tab_rest')));
        await tester.pumpAndSettle();

        expect(find.textContaining('Prom / Pociąg'), findsOneWidget);
        expect(find.textContaining('30 h'), findsWidgets);
        expect(find.textContaining('fakultatywna'), findsOneWidget);

        await tester.tap(find.byKey(const Key('truck_bus_tab_dimensions')));
        await tester.pumpAndSettle();
        expect(find.textContaining('11,5 t'), findsWidgets);
      },
    );

    testWidgets(
      'obsługuje zakładki Mocowanie EN 12195-1 oraz Hamulce / Retarder / Specyfika Kat. D',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final cargoTab = find.byKey(const Key('truck_bus_tab_cargo'));
        await tester.ensureVisible(cargoTab);
        await tester.tap(cargoTab);
        await tester.pumpAndSettle();

        expect(find.textContaining('0,8 G'), findsWidgets);
        expect(find.textContaining('0,5 G'), findsWidgets);
        expect(find.textContaining('LC (Lashing Capacity)'), findsOneWidget);
        expect(find.textContaining('STF'), findsWidgets);

        final antiSlipSwitch = find.byKey(const Key('cargo_antislip_switch'));
        await tester.ensureVisible(antiSlipSwitch);
        await tester.tap(antiSlipSwitch);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Brak maty antypoślizgowej'),
          findsOneWidget,
        );

        final brakesTab = find.byKey(const Key('truck_bus_tab_brakes_bus'));
        await tester.ensureVisible(brakesTab);
        await tester.tap(brakesTab);
        await tester.pumpAndSettle();

        expect(find.textContaining('Retarder / Intarder'), findsWidgets);
        expect(find.text('Wyjścia awaryjne i młoteczki'), findsOneWidget);
        expect(find.text('Gaśnice w autobusie'), findsOneWidget);
        expect(find.text('Przejazdy kolejowe'), findsOneWidget);
        expect(find.textContaining('Strefy ślepe'), findsWidgets);

        final slipperyChip = find.byKey(const Key('brakes_slippery_descent_chip'));
        await tester.ensureVisible(slipperyChip);
        await tester.tap(slipperyChip);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('UWAGA NA ŚLISKIEJ NAWIERZCHNI'),
          findsOneWidget,
        );
      },
    );
  });
}
