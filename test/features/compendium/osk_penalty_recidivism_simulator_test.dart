import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/compendium/presentation/osk_penalty_recidivism_simulator_screen.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _buildTestApp(Widget child) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  test('calculateSpeedPenalty2026 zwraca poprawne stawki, recydywę 2x i punkty',
      () {
    final t10 = calculateSpeedPenalty2026(excessKmh: 10, inBuiltUpArea: true);
    expect(t10.baseFinePln, 50);
    expect(t10.recidivismApplies, isFalse);
    expect(t10.penaltyPoints, 1);
    expect(t10.losesLicenseFor3Months, isFalse);

    final t35 = calculateSpeedPenalty2026(excessKmh: 35, inBuiltUpArea: true);
    expect(t35.baseFinePln, 800);
    expect(t35.recidivismFinePln, 1600);
    expect(t35.recidivismApplies, isTrue);
    expect(t35.penaltyPoints, 9);

    final t45 = calculateSpeedPenalty2026(excessKmh: 45, inBuiltUpArea: true);
    expect(t45.baseFinePln, 1000);
    expect(t45.recidivismFinePln, 2000);
    expect(t45.penaltyPoints, 11);

    final t55BuiltUp =
        calculateSpeedPenalty2026(excessKmh: 55, inBuiltUpArea: true);
    expect(t55BuiltUp.baseFinePln, 1500);
    expect(t55BuiltUp.recidivismFinePln, 3000);
    expect(t55BuiltUp.penaltyPoints, 13);
    expect(t55BuiltUp.losesLicenseFor3Months, isTrue);

    final t65Outside =
        calculateSpeedPenalty2026(excessKmh: 65, inBuiltUpArea: false);
    expect(t65Outside.baseFinePln, 2000);
    expect(t65Outside.recidivismFinePln, 4000);
    expect(t65Outside.penaltyPoints, 14);
    expect(t65Outside.losesLicenseFor3Months, isFalse);

    final t75BuiltUp =
        calculateSpeedPenalty2026(excessKmh: 75, inBuiltUpArea: true);
    expect(t75BuiltUp.baseFinePln, 2500);
    expect(t75BuiltUp.recidivismFinePln, 5000);
    expect(t75BuiltUp.penaltyPoints, 15);
    expect(t75BuiltUp.losesLicenseFor3Months, isTrue);
  });

  testWidgets(
      'Symulator przelicza recydywę 2x, alert >50 km/h oraz limit 20 pkt młodego kierowcy',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      await _buildTestApp(const OskPenaltyRecidivismSimulatorScreen()),
    );
    await tester.pumpAndSettle();

    // Domyślnie +35 km/h: 800 zł i 9 pkt
    expect(
      tester.widget<Text>(find.byKey(const Key('penalty_sim_fine_result'))).data,
      '800 zł',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('penalty_sim_points_result')))
          .data,
      '9 pkt',
    );

    // Włączenie recydywy podwaja mandat na 1 600 zł
    await tester.tap(find.byKey(const Key('penalty_sim_recidivism_switch')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('penalty_sim_fine_result'))).data,
      '1 600 zł',
    );

    // Przekroczenie +55 km/h w obszarze zabudowanym -> alert utraty PJ na 3 mies.
    await tester.tap(find.byKey(const Key('penalty_sim_preset_55')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('penalty_sim_fine_result'))).data,
      '3 000 zł',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('penalty_sim_points_result')))
          .data,
      '13 pkt',
    );
    expect(
      find.byKey(const Key('penalty_sim_license_loss_alert')),
      findsOneWidget,
    );

    // Przełączenie na Poza obszarem zabudowanym chowa czerwony alert D-42
    await tester.tap(find.byKey(const Key('penalty_sim_zone_outside')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('penalty_sim_license_loss_alert')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('penalty_sim_outside_50_note')),
      findsOneWidget,
    );

    // Koszyk młodego kierowcy (limit 20 pkt):
    // Wyprzedzanie na przejściu (15 pkt) + Telefon w ręku (12 pkt) = 27 pkt > 20 pkt
    await tester.ensureVisible(
      find.byKey(const Key('penalty_sim_offense_overtaking_crosswalk')),
    );
    await tester.tap(
      find.byKey(const Key('penalty_sim_offense_overtaking_crosswalk')),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('penalty_sim_offense_phone_in_hand')),
    );
    await tester.tap(
      find.byKey(const Key('penalty_sim_offense_phone_in_hand')),
    );
    await tester.pumpAndSettle();

    expect(find.text('27 / 20 pkt'), findsOneWidget);
    expect(
      find.byKey(const Key('penalty_sim_revocation_alert')),
      findsOneWidget,
    );
    expect(
      find.textContaining('CAŁKOWITE COFNIĘCIE UPRAWNIEŃ (27 pkt > 20 pkt)'),
      findsOneWidget,
    );
  });

  testWidgets('Przycisk na ekranie Taryfikatora otwiera Symulator Mandatów',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      await _buildTestApp(const HighwayCodeCheatsheetScreen()),
    );
    await tester.pumpAndSettle();

    final btn = find.byKey(const Key('cheatsheet_open_penalty_simulator_btn'));
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    await tester.pumpAndSettle();

    expect(find.byType(OskPenaltyRecidivismSimulatorScreen), findsOneWidget);
  });
}
