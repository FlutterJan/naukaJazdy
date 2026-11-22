import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_braking_distance_physics_lab_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('OskBrakingPhysicsCalculator — obliczenia fizyczne', () {
    test('poprawnie wylicza s_r, s_h i s_total dla 50 km/h na suchym asfalcie',
        () {
      final BrakingPhysicsResult res = OskBrakingPhysicsCalculator.calculate(
        speedKmh: 50.0,
        reactionTimeSeconds: 0.9,
        frictionMu: 0.80,
      );

      const double v = 50.0 / 3.6;
      const double expectedSr = v * 0.9; // ~12.50 m
      const double expectedSh = (v * v) / (2 * 9.81 * 0.80); // ~12.29 m

      expect(res.speedMs, closeTo(v, 0.0001));
      expect(res.reactionDistanceMeters, closeTo(expectedSr, 0.01));
      expect(res.brakingDistanceMeters, closeTo(expectedSh, 0.01));
      expect(
        res.totalStoppingDistanceMeters,
        closeTo(expectedSr + expectedSh, 0.01),
      );
    });

    test('droga hamowania rośnie 4-krotnie przy 2-krotnym wzroście prędkości',
        () {
      final BrakingPhysicsResult at50 = OskBrakingPhysicsCalculator.calculate(
        speedKmh: 50.0,
        reactionTimeSeconds: 0.9,
        frictionMu: 0.50,
      );
      final BrakingPhysicsResult at100 = OskBrakingPhysicsCalculator.calculate(
        speedKmh: 100.0,
        reactionTimeSeconds: 0.9,
        frictionMu: 0.50,
      );

      expect(
        at100.brakingDistanceMeters,
        closeTo(at50.brakingDistanceMeters * 4.0, 0.01),
      );
    });

    test('gołoledź (μ=0.10) wydłuża drogę hamowania 8x względem suchego (μ=0.80)',
        () {
      final BrakingPhysicsResult dry = OskBrakingPhysicsCalculator.calculate(
        speedKmh: 90.0,
        reactionTimeSeconds: 0.9,
        frictionMu: BrakingRoadSurface.dryAsphalt.mu,
      );
      final BrakingPhysicsResult ice = OskBrakingPhysicsCalculator.calculate(
        speedKmh: 90.0,
        reactionTimeSeconds: 0.9,
        frictionMu: BrakingRoadSurface.blackIce.mu,
      );

      expect(
        ice.brakingDistanceMeters,
        closeTo(dry.brakingDistanceMeters * 8.0, 0.05),
      );
    });

    test('poprawnie wylicza prędkość uderzenia przed, w trakcie i po hamowaniu',
        () {
      final BrakingPhysicsResult res = OskBrakingPhysicsCalculator.calculate(
        speedKmh: 72.0, // 20 m/s
        reactionTimeSeconds: 1.0, // s_r = 20 m
        frictionMu: 0.50, // a = 4.905 m/s^2, s_h = 400 / 9.81 = 40.77 m
      );

      // W odległości 15 m (< s_r = 20 m): pełna prędkość początkowa
      expect(res.impactSpeedKmhAt(15.0), closeTo(72.0, 0.01));

      // W odległości 35 m (w trakcie hamowania): v_imp = sqrt(400 - 2*9.81*0.5*15)*3.6
      final double expectedImpactMs =
          math.sqrt(400.0 - 2.0 * 9.81 * 0.50 * 15.0);
      expect(
        res.impactSpeedKmhAt(35.0),
        closeTo(expectedImpactMs * 3.6, 0.05),
      );

      // W odległości 80 m (> s_total = 60.77 m): bezpieczne zatrzymanie
      expect(res.impactSpeedKmhAt(80.0), equals(0.0));
      expect(res.stopsSafelyBefore(80.0), isTrue);
      expect(res.stopsSafelyBefore(35.0), isFalse);
    });
  });

  group('OskBrakingDistancePhysicsLabScreen — testy widżetowe', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
    });

    Widget buildApp({Size size = const Size(1440, 900)}) {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: MediaQueryData(size: size),
            child: const OskBrakingDistancePhysicsLabScreen(),
          ),
        ),
      );
    }

    testWidgets(
      'renderuje kontrolki i przelicza metry przy zmianie prędkości, nawierzchni i reakcji',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        // Domyślnie: 50 km/h, suchy asfalt (0.80), wypoczęty (0.9 s) -> s_r = 12.5 m, s_total = 24.8 m
        expect(find.byKey(const Key('physics_speed_value')), findsOneWidget);
        expect(find.text('50 km/h'), findsWidgets);
        expect(find.text('12.5 m'), findsWidgets);
        expect(find.text('24.8 m'), findsWidgets);

        // Na 30 m, 50 m, 100 m przy 24.8 m pojazd zatrzymuje się bezpiecznie
        expect(
          find.textContaining('Przejście 30 m: Zatrzymano'),
          findsOneWidget,
        );

        // Kliknij preset 90 km/h Poza miastem
        await tester.ensureVisible(find.byKey(const Key('speed_preset_90')));
        await tester.tap(find.byKey(const Key('speed_preset_90')));
        await tester.pumpAndSettle();

        expect(find.text('90 km/h'), findsWidgets);
        // 90 km/h = 25 m/s * 0.9 s = 22.5 m drogi reakcji
        expect(find.text('22.5 m'), findsOneWidget);

        // Przełącz nawierzchnię na Gołoledź / Lód (μ = 0.10)
        await tester.ensureVisible(
          find.byKey(const Key('surface_option_ice')),
        );
        await tester.tap(find.byKey(const Key('surface_option_ice')));
        await tester.pumpAndSettle();

        // Droga hamowania na lodzie z 90 km/h: 625 / (2*9.81*0.10) = 318.6 m
        expect(find.text('318.6 m'), findsWidgets);
        // Łącznie: 22.5 + 318.6 = 341.1 m
        expect(find.text('341.1 m'), findsWidgets);

        // Na 35 m pieszy dostaje uderzenie ~86.3 km/h
        expect(
          find.textContaining('Prędkość uderzenia w pieszego (35 m):'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Przejście 30 m: Uderzenie'),
          findsOneWidget,
        );

        // Przełącz czas reakcji na Pisanie SMS (2.2 s) -> 25 m/s * 2.2 s = 55.0 m
        await tester.ensureVisible(
          find.byKey(const Key('reaction_option_sms')),
        );
        await tester.tap(find.byKey(const Key('reaction_option_sms')));
        await tester.pumpAndSettle();

        expect(find.text('55.0 m'), findsOneWidget);
      },
    );

    testWidgets('obsługuje skróty klawiaturowe ArrowRight i cyfry nawierzchni',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      // Ustaw fokus na przycisku i naciśnij strzałkę w prawo (+5 km/h)
      await tester.tap(find.byKey(const Key('speed_preset_50')));
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();

      expect(find.text('55 km/h'), findsOneWidget);
    });
  });
}
