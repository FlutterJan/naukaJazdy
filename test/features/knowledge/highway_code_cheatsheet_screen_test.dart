import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:nauka_jazdy/features/knowledge/models/highway_code_cheatsheet_model.dart';

void main() {
  group('HighwayCodeCheatsheet domain logic', () {
    test('provides accurate Polish speed limits for all 4 vehicle profiles', () {
      final carLimits = speedLimitsForProfile(SpeedVehicleProfile.passengerCarB);
      expect(
        carLimits.map((e) => e.speedLimitKmh).toList(),
        equals(<int>[20, 50, 90, 100, 100, 120, 140]),
      );

      final trailerLimits =
          speedLimitsForProfile(SpeedVehicleProfile.withTrailer);
      expect(
        trailerLimits.map((e) => e.speedLimitKmh).toList(),
        equals(<int>[20, 50, 70, 80, 80, 80]),
      );

      final truckLimits = speedLimitsForProfile(SpeedVehicleProfile.truckC);
      expect(
        truckLimits.map((e) => e.speedLimitKmh).toList(),
        equals(<int>[20, 50, 70, 80, 80, 80]),
      );

      final busLimits = speedLimitsForProfile(SpeedVehicleProfile.busD);
      expect(
        busLimits.map((e) => e.speedLimitKmh).toList(),
        equals(<int>[20, 50, 70, 80, 80, 80]),
      );
      expect(busLimits.last.specialTechLimitKmh, 100);
    });

    test('calculates safe highway/expressway half-speed distance in meters',
        () {
      expect(calculateSafeFollowingDistanceMeters(140), 70.0);
      expect(calculateSafeFollowingDistanceMeters(120), 60.0);
      expect(calculateSafeFollowingDistanceMeters(100), 50.0);
      expect(calculateSafeFollowingDistanceMeters(80), 40.0);
      expect(calculateSafeFollowingDistanceMeters(0), 0.0);
      expect(calculateMetersPerSecond(108), closeTo(30.0, 0.01));
    });

    test('contains required WORD numbers, dimensions, and 2026 tariff entries',
        () {
      final highlights =
          wordKeyDimensionsAndDates.map((e) => e.valueHighlight).toList();
      expect(highlights, contains('3,5 t'));
      expect(highlights, contains('3 - 2 - 1'));
      expect(highlights, contains('1,6 mm'));
      expect(highlights, contains('10 m'));
      expect(highlights, contains('15 m'));

      expect(speedTariffEntries2026, hasLength(10));
      expect(keyOffenseTariffEntries2026, isNotEmpty);
      expect(
        speedTariffEntries2026.last.recidivismPln,
        '5 000 zł',
      );
      expect(speedTariffEntries2026.last.penaltyPoints, '15 pkt');
    });
  });

  group('HighwayCodeCheatsheetScreen UI', () {
    testWidgets(
        'switches vehicle speed profiles, calculates spacing dynamically, and displays dimensions & 2026 tariff',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HighwayCodeCheatsheetScreen(
            initialProfile: SpeedVehicleProfile.passengerCarB,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sekcja 1: Limity prędkości dla Kat. B
      final speedSection = find.byKey(const Key('speed_limits_section'));
      expect(
        find.descendant(of: speedSection, matching: find.text('140 km/h')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speedSection, matching: find.text('120 km/h')),
        findsOneWidget,
      );

      // Przełącznik na „Z przyczepą”
      await tester
          .tap(find.byKey(const Key('speed_profile_withTrailer')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: speedSection, matching: find.text('140 km/h')),
        findsNothing,
      );
      expect(
        find.descendant(of: speedSection, matching: find.text('70 km/h')),
        findsOneWidget,
      );

      // Przełącznik na „Autobus (Kat. D)”
      await tester.tap(find.byKey(const Key('speed_profile_busD')));
      await tester.pumpAndSettle();
      expect(find.text('80 km/h (100*)'), findsNWidgets(2));

      // Sekcja 2: Kalkulator odstępu (domyślnie 120 km/h -> 60 m)
      await tester.ensureVisible(
          find.byKey(const Key('distance_result_meters')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('distance_result_meters'))).data,
        '60 m',
      );

      await tester.ensureVisible(find.byKey(const Key('distance_preset_140')));
      await tester.tap(find.byKey(const Key('distance_preset_140')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('distance_result_meters'))).data,
        '70 m',
      );

      expect(find.text('min. 50 m'), findsOneWidget);
      expect(find.text('min. 80 m'), findsOneWidget);

      // Sekcja 3: Wymiary i terminy (3,5 t, 3-2-1, 1,6 mm, 10 m, 15 m)
      await tester.ensureVisible(find.text('3 - 2 - 1'));
      await tester.pumpAndSettle();
      expect(find.text('3,5 t'), findsOneWidget);
      expect(find.text('3 - 2 - 1'), findsOneWidget);
      expect(find.text('1,6 mm'), findsOneWidget);
      expect(find.text('10 m'), findsOneWidget);
      expect(find.text('15 m'), findsOneWidget);

      // Sekcja 4: Taryfikator Mandatów 2026 + filtr recydywy prędkości
      await tester.ensureVisible(find.byKey(const Key('tariff_filter_speed')));
      await tester.tap(find.byKey(const Key('tariff_filter_speed')));
      await tester.pumpAndSettle();
      expect(find.text('Przekroczenie powyżej 70 km/h (utrata PJ na 3 mies.*)'),
          findsOneWidget);
      expect(find.text('Recydywa (w 2 lata): 5 000 zł'), findsOneWidget);
    });

    testWidgets('renders cleanly in OLED Dark Mode with section filter',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const HighwayCodeCheatsheetScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
          find.byKey(const Key('cheatsheet_section_tariffs')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const Key('cheatsheet_section_tariffs')));
      await tester.pumpAndSettle();

      expect(find.text('Taryfikator Mandatów i Punktów 2026'), findsOneWidget);
      expect(find.text('Limity prędkości w Polsce'), findsNothing);
    });
  });
}
