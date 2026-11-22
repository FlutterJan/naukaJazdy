import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_voice_examiner_simulator_screen.dart';

Widget _wrapTestApp(
  Widget child, {
  Size size = const Size(1440, 900),
}) {
  return MediaQuery(
    data: MediaQueryData(size: size, disableAnimations: true),
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  group('OskVoiceExaminerSimulatorScreen', () {
    testWidgets(
      'przechodzi pełne Zadanie 1 (olej + światło cofania bez silnika + kolejność w kabinie) i wystawia pozytywny werdykt',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          _wrapTestApp(
            const OskVoiceExaminerSimulatorScreen(
              initialScenario: VoiceExaminerScenario(
                car: ExamCarModel.hyundaiI20,
                engineElement: EngineBayHotspotId.engineOil,
                lightElement: VoiceExaminerLightId.reverse,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('AI Egzaminator Głosowy – Zadanie 1 na Placu WORD'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('voice_examiner_timer')), findsOneWidget);
        expect(find.byKey(const Key('drawn_engine_task_chip')), findsOneWidget);
        expect(find.byKey(const Key('drawn_light_task_chip')), findsOneWidget);

        // Krok 1: Wskazanie oleju silnikowego na schemacie + prawidłowa reguła
        await tester.ensureVisible(
          find.byKey(const Key('engine_hotspot_engineOil')),
        );
        await tester.tap(find.byKey(const Key('engine_hotspot_engineOil')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('engine_rule_oil_correct')),
        );
        await tester.tap(find.byKey(const Key('engine_rule_oil_correct')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('step1_next_button')),
        );
        await tester.tap(find.byKey(const Key('step1_next_button')));
        await tester.pumpAndSettle();

        // Krok 2: Światło cofania — zapłon ON + bieg R (BEZ silnika) + strefa tył
        await tester.ensureVisible(
          find.byKey(const Key('light_ctrl_ignition')),
        );
        await tester.tap(find.byKey(const Key('light_ctrl_ignition')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('light_ctrl_reverse_gear')),
        );
        await tester.tap(find.byKey(const Key('light_ctrl_reverse_gear')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('light_zone_rearReverse')),
        );
        await tester.tap(find.byKey(const Key('light_zone_rearReverse')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('step2_next_button')),
        );
        await tester.tap(find.byKey(const Key('step2_next_button')));
        await tester.pumpAndSettle();

        // Krok 3: Kolejność Fotel -> Zagłówek -> Lusterka -> Pasy -> Drzwi
        for (final keyName in <String>[
          'cockpit_item_seat',
          'cockpit_item_headrest',
          'cockpit_item_mirrors',
          'cockpit_item_seatbelt',
          'cockpit_item_doors',
        ]) {
          await tester.ensureVisible(find.byKey(Key(keyName)));
          await tester.tap(find.byKey(Key(keyName)));
          await tester.pumpAndSettle();
        }

        await tester.ensureVisible(
          find.byKey(const Key('step3_finish_button')),
        );
        await tester.tap(find.byKey(const Key('step3_finish_button')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'ZADANIE 1 WYKONANE PRAWIDŁOWO – ZAPRASZAM NA PAS RUCHU (ŁUK)',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'wykrywa pułapki WORD (drogowe bez mijania + zła kolejność w kabinie) i proponuje drugą próbę',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          _wrapTestApp(
            const OskVoiceExaminerSimulatorScreen(
              initialScenario: VoiceExaminerScenario(
                car: ExamCarModel.toyotaYaris,
                engineElement: EngineBayHotspotId.coolant,
                lightElement: VoiceExaminerLightId.highBeam,
              ),
            ),
            size: const Size(390, 844),
          ),
        );
        await tester.pumpAndSettle();

        // Krok 1: poprawny płyn chłodniczy
        await tester.ensureVisible(
          find.byKey(const Key('engine_hotspot_coolant')),
        );
        await tester.tap(find.byKey(const Key('engine_hotspot_coolant')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('engine_rule_coolant_correct')),
        );
        await tester.tap(find.byKey(const Key('engine_rule_coolant_correct')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('step1_next_button')),
        );
        await tester.tap(find.byKey(const Key('step1_next_button')));
        await tester.pumpAndSettle();

        // Krok 2: pułapka — włączone drogowe BEZ świateł mijania
        await tester.ensureVisible(
          find.byKey(const Key('light_ctrl_ignition')),
        );
        await tester.tap(find.byKey(const Key('light_ctrl_ignition')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('light_ctrl_high_beam')),
        );
        await tester.tap(find.byKey(const Key('light_ctrl_high_beam')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('light_zone_frontMain')),
        );
        await tester.tap(find.byKey(const Key('light_zone_frontMain')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('step2_next_button')),
        );
        await tester.tap(find.byKey(const Key('step2_next_button')));
        await tester.pumpAndSettle();

        // Krok 3: błędna kolejność (Lusterka przed Fotelem)
        for (final keyName in <String>[
          'cockpit_item_mirrors',
          'cockpit_item_seat',
          'cockpit_item_headrest',
          'cockpit_item_seatbelt',
          'cockpit_item_doors',
        ]) {
          await tester.ensureVisible(find.byKey(Key(keyName)));
          await tester.tap(find.byKey(Key(keyName)));
          await tester.pumpAndSettle();
        }

        await tester.ensureVisible(
          find.byKey(const Key('step3_finish_button')),
        );
        await tester.tap(find.byKey(const Key('step3_finish_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('WYMAGANA DRUGA PRÓBA / BŁĄD W ZADANIU 1 WORD'),
          findsOneWidget,
        );
        expect(find.textContaining('Światła drogowe'), findsWidgets);
        expect(find.textContaining('Kolejność w kabinie'), findsOneWidget);
        expect(
          find.byKey(const Key('voice_examiner_retry_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'kończy symulację błędem po upływie limitu czasu',
      (tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            const OskVoiceExaminerSimulatorScreen(
              timeLimit: Duration(seconds: 2),
              initialScenario: VoiceExaminerScenario(
                car: ExamCarModel.skodaFabia,
                engineElement: EngineBayHotspotId.brakeFluid,
                lightElement: VoiceExaminerLightId.brake,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        expect(
          find.text('WYMAGANA DRUGA PRÓBA / BŁĄD W ZADANIU 1 WORD'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Przekroczono regulaminowy limit 5 minut'),
          findsOneWidget,
        );
      },
    );
  });
}
