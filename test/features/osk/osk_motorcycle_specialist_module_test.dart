import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_motorcycle_specialist_module_screen.dart';

void main() {
  Widget buildSubject({
    Size size = const Size(1440, 900),
    VoidCallback? onStartTraining,
  }) {
    return ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(size: size),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: OskMotorcycleSpecialistModuleScreen(
            onStartTraining: onStartTraining,
          ),
        ),
      ),
    );
  }

  group('OskMotorcycleSpecialistModuleScreen', () {
    testWidgets(
      'wyświetla 4 kategorie AM/A1/A2/A, kalkulator wieku i weryfikator dławienia A2',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.textContaining('AM'), findsWidgets);
        expect(find.textContaining('A1'), findsWidgets);
        expect(find.textContaining('A2'), findsWidgets);
        expect(find.textContaining('50 cm³'), findsWidgets);
        expect(find.textContaining('125 cm³'), findsWidgets);
        expect(find.textContaining('35 kW'), findsWidgets);
        expect(find.textContaining('24 lat'), findsWidgets);

        // Domyślny wiek 18 lat -> A2 dostępna, A zablokowana
        expect(find.text('✓ Kat. A2 dostępna'), findsOneWidget);
        expect(find.text('Kat. A zablokowana'), findsOneWidget);

        // Weryfikator dławienia A2 (domyślnie 65 kW -> dozwolone)
        expect(find.textContaining('DOZWOLONE na A2'), findsOneWidget);

        // Przesunięcie suwaka powyżej 70 kW -> zabronione
        final powerSlider = find.byKey(const Key('motorcycle_a2_power_slider'));
        await tester.drag(powerSlider, const Offset(250, 0));
        await tester.pumpAndSettle();
        expect(find.textContaining('ZABRONIONE na A2'), findsOneWidget);
      },
    );

    testWidgets(
      'obsługuje zakładkę kontroli WORD (łańcuch 20-30 mm, 5 m do tyłu) i checklistę',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('motorcycle_tab_inspection')));
        await tester.pumpAndSettle();

        expect(find.textContaining('0 / 5 zaliczonych'), findsOneWidget);
        expect(find.textContaining('20–30 mm'), findsWidgets);
        expect(find.textContaining('5 metrów do tyłu'), findsWidgets);

        await tester.tap(find.byKey(const Key('motorcycle_inspection_chain')));
        await tester.pumpAndSettle();
        expect(find.textContaining('1 / 5 zaliczonych'), findsOneWidget);
      },
    );

    testWidgets(
      'wyświetla schematy zadań placu WORD (ósemka, slalom szybki 30 km/h, ominięcie 50 km/h)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('motorcycle_tab_maneuvers')));
        await tester.pumpAndSettle();

        expect(find.textContaining('Ósemka'), findsWidgets);

        await tester.tap(
          find.byKey(const Key('motorcycle_maneuver_chip_fast_slalom')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('min. 30 km/h'), findsWidgets);
        expect(find.textContaining('2. lub 3. biegu'), findsWidgets);

        await tester.tap(
          find.byKey(const Key('motorcycle_maneuver_chip_obstacle')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('min. 50 km/h'), findsWidgets);
      },
    );

    testWidgets(
      'wyświetla fizykę jazdy (przeciwskręt, 70-80% przód, szyny) i uruchamia trening Kat. A',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        bool trainingStarted = false;
        await tester.pumpWidget(
          buildSubject(onStartTraining: () => trainingStarted = true),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('motorcycle_tab_physics')));
        await tester.pumpAndSettle();

        expect(find.textContaining('pochyla się i skręca W PRAWO'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('motorcycle_countersteer_left_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('pochyla się i skręca W LEWO'), findsOneWidget);

        expect(find.textContaining('70–80% hamulec przedni'), findsWidgets);
        expect(find.textContaining('szyny tramwajowe'), findsWidgets);

        final ctaFinder =
            find.byKey(const Key('motorcycle_start_training_button'));
        await tester.ensureVisible(ctaFinder);
        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        expect(trainingStarted, isTrue);
      },
    );
  });
}
