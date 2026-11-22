import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/knowledge/models/dashboard_light_model.dart';
import 'package:nauka_jazdy/features/knowledge/models/highway_code_cheatsheet_model.dart';
import 'package:nauka_jazdy/features/knowledge/models/intersection_lesson_model.dart';

void main() {
  group('Audyt merytoryczny Kompendium Wiedzy PoRD 2026', () {
    test('Kompletna Tabela Dopuszczalnych Prędkości 2026 dla wszystkich kategorii', () {
      expect(SpeedVehicleProfile.values, hasLength(8));

      final passengerLimits =
          speedLimitsForProfile(SpeedVehicleProfile.passengerCarB);
      expect(
        passengerLimits.map((e) => e.speedLimitKmh).toList(),
        <int>[20, 50, 90, 100, 100, 120, 140],
      );

      final trailerLimits =
          speedLimitsForProfile(SpeedVehicleProfile.withTrailer);
      expect(
        trailerLimits.map((e) => e.speedLimitKmh).toList(),
        <int>[20, 50, 70, 80, 80, 80],
      );

      final truckLimits = speedLimitsForProfile(SpeedVehicleProfile.truckC);
      expect(
        truckLimits.map((e) => e.speedLimitKmh).toList(),
        <int>[20, 50, 70, 80, 80, 80],
      );

      final bus100Limits = speedLimitsForProfile(SpeedVehicleProfile.bus100);
      expect(
        bus100Limits.map((e) => e.speedLimitKmh).toList(),
        <int>[20, 50, 70, 80, 100, 100],
      );

      final tractorLimits = speedLimitsForProfile(SpeedVehicleProfile.tractorT);
      expect(
        tractorLimits.map((e) => e.speedLimitKmh).toList(),
        <int>[20, 30, 30],
      );

      final slowMovingLimits =
          speedLimitsForProfile(SpeedVehicleProfile.slowMovingVehicle);
      expect(
        slowMovingLimits.map((e) => e.speedLimitKmh).toList(),
        <int>[20, 25],
      );

      final utoLimits =
          speedLimitsForProfile(SpeedVehicleProfile.electricScooterUto);
      expect(
        utoLimits.map((e) => e.speedLimitKmh).toList(),
        <int>[20, 20],
      );
    });

    test('Tabela Odległości Ustawiania Trójkąta Ostrzegawczego i Świateł Awaryjnych (Art. 50 PoRD)', () {
      expect(warningTriangleAndHazardRules2026, hasLength(3));

      final motorway = warningTriangleAndHazardRules2026[0];
      expect(motorway.minDistanceMeters, 100);
      expect(motorway.maxDistanceMeters, 100);
      expect(motorway.hazardLightsRequired, isTrue);
      expect(motorway.hazardLightsNotePl.toLowerCase(), contains('zawsze'));

      final outsideBuiltUp = warningTriangleAndHazardRules2026[1];
      expect(outsideBuiltUp.minDistanceMeters, 30);
      expect(outsideBuiltUp.maxDistanceMeters, 50);
      expect(outsideBuiltUp.hazardLightsRequired, isTrue);

      final builtUp = warningTriangleAndHazardRules2026[2];
      expect(builtUp.maxDistanceMeters, 1);
      expect(builtUp.distanceLabel, contains('1 m'));
      expect(builtUp.hazardLightsRequired, isTrue);
    });

    test('Tabela Wymiarów i Odległości Zakazów Zatrzymywania (Art. 49 i Art. 47 PoRD)', () {
      expect(stoppingProhibitionRules2026, hasLength(4));

      final junctionRule = stoppingProhibitionRules2026[0];
      expect(junctionRule.numericValueMeters, 10.0);

      final crossingRule = stoppingProhibitionRules2026[1];
      expect(crossingRule.numericValueMeters, 10.0);
      expect(crossingRule.exceptionOrDetailPl, contains('1 pasie ruchu'));
      expect(crossingRule.exceptionOrDetailPl, contains('dozwolone'));

      final busStopRule = stoppingProhibitionRules2026[2];
      expect(busStopRule.numericValueMeters, 15.0);
      expect(busStopRule.distanceOrWidthLabel, contains('zatoka'));

      final sidewalkRule = stoppingProhibitionRules2026[3];
      expect(sidewalkRule.numericValueMeters, 1.5);
    });

    test('Tabele Limitów Alkoholu, Badań Technicznych (3-2-1) i Punktów Karnych (20/24 pkt)', () {
      expect(alcoholLimits2026, hasLength(3));
      expect(alcoholLimits2026[0].bloodPromilleRange, '< 0,2 ‰');
      expect(alcoholLimits2026[1].bloodPromilleRange, '0,2 ‰ – 0,5 ‰');
      expect(alcoholLimits2026[2].bloodPromilleRange, '> 0,5 ‰');

      expect(technicalInspectionSchedule2026, hasLength(4));
      expect(technicalInspectionSchedule2026[0].intervalYears, <int>[3, 2, 1]);
      expect(technicalInspectionSchedule2026[0].scheduleLabel, '3 – 2 – 1 rok');

      expect(penaltyPointsLimits2026, hasLength(2));
      expect(penaltyPointsLimits2026[0].maxPointsLimit, 20);
      expect(penaltyPointsLimits2026[1].maxPointsLimit, 24);
    });

    test('Spójność merytoryczna 8 lekcji skrzyżowań oraz 18 kontrolek deski rozdzielczej', () {
      expect(intersectionLessons, hasLength(8));
      for (int i = 0; i < intersectionLessons.length; i++) {
        final lesson = intersectionLessons[i];
        expect(lesson.index, i + 1);
        final vehicleIds = lesson.vehicles.map((v) => v.id).toSet();
        expect(lesson.correctOrder.toSet(), equals(vehicleIds));
      }

      expect(wordDashboardLights, hasLength(18));
      final highBeam = wordDashboardLights
          .firstWhere((item) => item.symbol == DashboardLightSymbol.highBeam);
      expect(highBeam.group, DashboardLightGroup.greenBlue);
      expect(highBeam.iconColor, const Color(0xFF3B82F6));

      final rearFog = wordDashboardLights
          .firstWhere((item) => item.symbol == DashboardLightSymbol.rearFogLight);
      expect(rearFog.group, DashboardLightGroup.yellowAmber);
      expect(rearFog.whatToDo, contains('50 m'));
    });
  });
}
