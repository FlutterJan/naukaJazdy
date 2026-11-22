import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/practical/models/osk_dashboard_warning_light.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_dashboard_warning_lights_simulator_screen.dart';

void main() {
  Widget wrapScreen({
    Size size = const Size(1440, 900),
    OskCockpitSimulatorMode initialMode = OskCockpitSimulatorMode.exploration,
    int? quizSeed = 42,
  }) {
    return MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: OskDashboardWarningLightsSimulatorScreen(
          initialMode: initialMode,
          quizSeed: quizSeed,
        ),
      ),
    );
  }

  group('OskDashboardWarningLightsSimulatorScreen', () {
    test('katalog zawiera dokładnie 32 unikalne kontrolki z kompletnymi danymi WORD', () {
      expect(oskDashboardWarningLights32.length, 32);

      final ids = oskDashboardWarningLights32.map((e) => e.id).toSet();
      expect(ids.length, 32);

      final redCount = oskDashboardWarningLights32
          .where((e) => e.group == OskWarningLightColorGroup.red)
          .length;
      final amberCount = oskDashboardWarningLights32
          .where((e) => e.group == OskWarningLightColorGroup.yellowAmber)
          .length;
      final greenBlueCount = oskDashboardWarningLights32
          .where((e) => e.group == OskWarningLightColorGroup.greenBlue)
          .length;

      expect(redCount, 10);
      expect(amberCount, 14);
      expect(greenBlueCount, 8);

      for (final light in oskDashboardWarningLights32) {
        expect(light.name, isNotEmpty);
        expect(light.meaning, isNotEmpty);
        expect(light.wordExamRule, isNotEmpty);
        expect(light.examTrap, isNotEmpty);
        expect(light.quizCorrectAction, isNotEmpty);
        expect(light.quizDistractors.length, 3);
      }

      final highBeam = oskDashboardWarningLights32
          .firstWhere((e) => e.id == 'high_beam');
      expect(highBeam.activeColor, const Color(0xFF3B82F6));
    });

    testWidgets(
      'Tryb Eksploracji Kokpitu renderuje 32 kontrolki, filtruje kolory i pokazuje opis po kliknięciu',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(wrapScreen());
        await tester.pumpAndSettle();

        expect(find.text('Wirtualny Kokpit WORD — 32 Kontrolki'), findsOneWidget);
        expect(find.text('Wszystkie (32)'), findsOneWidget);
        expect(find.text('Co oznacza?'), findsOneWidget);
        expect(
          find.text('Czy wolno kontynuować jazdę na egzaminie w WORD?'),
          findsOneWidget,
        );
        expect(
          find.text('Jaki jest najczęstszy haczyk w pytaniach testowych?'),
          findsOneWidget,
        );

        // Kliknięcie kontrolki tylnego światła przeciwmgłowego
        await tester.ensureVisible(
          find.byKey(const Key('dashboard_light_rear_fog_light')),
        );
        await tester.tap(
          find.byKey(const Key('dashboard_light_rear_fog_light')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Światło przeciwmgłowe tylne'), findsWidgets);
        expect(find.textContaining('poniżej 50 metrów'), findsOneWidget);

        // Filtrowanie po czerwonych kontrolkach (10 szt.)
        await tester.tap(find.byKey(const Key('cockpit_filter_red')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('dashboard_light_oil_pressure')), findsOneWidget);
        expect(find.byKey(const Key('dashboard_light_high_beam')), findsNothing);

        // Powrót do wszystkich 32 i test zapłonu
        await tester.tap(find.byKey(const Key('cockpit_filter_all')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('cockpit_ignition_test_button')));
        await tester.pumpAndSettle();
        expect(find.text('Zapłon: TEST (32 ON)'), findsOneWidget);
      },
    );

    testWidgets(
      'Tryb Szybkiego Egzaminu z Kontrolek przeprowadza 10 pytań i wyświetla wynik końcowy',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(wrapScreen());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('cockpit_mode_quiz_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Podczas jazdy zapaliła się ta kontrolka. Co musisz zrobić?'),
          findsOneWidget,
        );
        expect(find.text('Pytanie 1 / 10'), findsOneWidget);

        // Pierwsze pytanie kliknięciem myszy
        await tester.tap(find.byKey(const Key('cockpit_quiz_option_0')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('cockpit_quiz_next_button')), findsOneWidget);
        await tester.tap(find.byKey(const Key('cockpit_quiz_next_button')));
        await tester.pumpAndSettle();

        expect(find.text('Pytanie 2 / 10'), findsOneWidget);

        // Pytania 2..10 z użyciem klawiatury fizycznej (1 + Enter)
        for (int i = 2; i <= 10; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
        }

        expect(find.byKey(const Key('cockpit_quiz_summary_card')), findsOneWidget);
        expect(
          find.text('Wynik Szybkiego Egzaminu z Kontrolek'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('cockpit_quiz_restart_button')), findsOneWidget);
      },
    );

    testWidgets(
      'Ekran renderuje się poprawnie na wąskim ekranie mobilnym (390x844)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(wrapScreen(size: const Size(390, 844)));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('dashboard_light_high_beam')), findsOneWidget);
      },
    );
  });
}
