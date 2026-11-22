import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_word_exam_cars_guide_screen.dart';
import 'package:nauka_jazdy/features/practical/widgets/engine_bay_interactive_diagram.dart';

void main() {
  Widget buildTestApp({
    Size viewportSize = const Size(1440, 900),
    ExamCarModel initialCar = ExamCarModel.toyotaYaris,
  }) {
    return ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(size: viewportSize),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: OskWordExamCarsGuideScreen(initialCar: initialCar),
        ),
      ),
    );
  }

  group('OskWordExamCarsGuideScreen', () {
    test('katalog zawiera 5 kompletnych modeli WORD z 4 płynami/bagnetem i 9 światłami', () {
      expect(wordExamCarProfiles.length, 5);
      final models = wordExamCarProfiles.map((e) => e.carModel).toSet();
      expect(
        models,
        containsAll(<ExamCarModel>[
          ExamCarModel.toyotaYaris,
          ExamCarModel.hyundaiI20,
          ExamCarModel.suzukiSwift,
          ExamCarModel.skodaFabia,
          ExamCarModel.kiaRio,
        ]),
      );

      for (final profile in wordExamCarProfiles) {
        expect(profile.wordCities.length, greaterThanOrEqualTo(5));
        expect(profile.engineFluids.length, 4);
        expect(profile.nineLights.length, 9);
        expect(profile.hoodLeverLocation, isNotEmpty);
        expect(profile.hoodLatchDirection, isNotEmpty);
        expect(profile.reverseGearMethod, isNotEmpty);
        expect(profile.dimensionsLabel, isNotEmpty);
      }
    });

    testWidgets('renderuje widok desktopowy 16:9 i przełącza modele oraz elementy pod maską', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Atlas Aut WORD'), findsOneWidget);
      expect(find.byKey(const Key('selected_word_car_title')), findsOneWidget);
      expect(find.text('Toyota Yaris IV'), findsWidgets);
      expect(find.byType(EngineBayInteractiveDiagram), findsOneWidget);
      expect(find.text('Światło przeciwmgłowe tylne'), findsOneWidget);

      // Przełączenie na Skodę Fabię IV (pokrętło na desce + wciskany R)
      await tester.tap(find.byKey(const Key('word_car_tab_skoda_fabia')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('selected_word_car_title'))).data,
        'Skoda Fabia IV',
      );
      expect(find.textContaining('Pokrętło na desce'), findsWidgets);
      expect(find.textContaining('Wciśnij gałkę w dół'), findsWidgets);

      // Kliknięcie elementu pod maską aktualizuje aktywny płyn
      await tester.ensureVisible(find.byKey(const Key('fluid_card_coolant')));
      await tester.tap(find.byKey(const Key('fluid_card_coolant')));
      await tester.pumpAndSettle();
      expect(find.textContaining('KULISTY zbiorniczek'), findsOneWidget);
    });

    testWidgets('obsługuje przełączanie modeli z klawiatury (strzałki i cyfry 1-5)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Fokusujemy ekran i naciskamy klawisz 3 (Suzuki Swift Hybrid)
      await tester.tap(find.byKey(const Key('word_car_tab_toyota_yaris')));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('selected_word_car_title'))).data,
        'Suzuki Swift Hybrid',
      );
      expect(find.textContaining('3845 × 1735 mm'), findsOneWidget);
    });

    testWidgets('renderuje układ mobilny z zakładkami sekcji bez błędów przepełnienia', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(
          viewportSize: const Size(390, 844),
          initialCar: ExamCarModel.hyundaiI20,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EngineBayInteractiveDiagram), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('word_car_section_lightsAndHood')),
      );
      await tester.tap(find.byKey(const Key('word_car_section_lightsAndHood')));
      await tester.pumpAndSettle();
      expect(find.text('Otwieranie maski i zatrzask bezpieczeństwa'), findsOneWidget);
      expect(find.text('Wszystkie 9 świateł zewnętrznych (Hyundai i20 III)'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('word_car_section_gearboxAndArch')),
      );
      await tester.tap(find.byKey(const Key('word_car_section_gearboxAndArch')));
      await tester.pumpAndSettle();
      expect(find.text('Sprzęgło, bieg wsteczny (R) i wymiary na łuku'), findsOneWidget);
    });
  });
}
