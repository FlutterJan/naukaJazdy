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
  });
}
