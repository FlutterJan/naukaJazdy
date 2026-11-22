import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block2_priority_maneuvers.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block3_participants_conditions.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block4_tech_firstaid_law.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('22-Module OSK Curriculum Architecture (30h)', () {
    test('OskCourseCurriculumCatalog.allModules combines 4 blocks = 22 modules / 30h',
        () {
      expect(OskCourseCurriculumModel.totalModulesCount, 22);

      expect(OskModulesBlock1RulesSigns.modules.length, 8);
      expect(
        OskModulesBlock1RulesSigns.modules
            .fold<int>(0, (int s, OskModule m) => s + m.legalHoursCount),
        10,
      );

      expect(OskModulesBlock2PriorityManeuvers.modules.length, 6);
      expect(
        OskModulesBlock2PriorityManeuvers.modules
            .fold<int>(0, (int s, OskModule m) => s + m.legalHoursCount),
        9,
      );

      expect(OskModulesBlock3ParticipantsConditions.modules.length, 5);
      expect(
        OskModulesBlock3ParticipantsConditions.modules
            .fold<int>(0, (int s, OskModule m) => s + m.legalHoursCount),
        5,
      );

      expect(OskModulesBlock4TechFirstAidLaw.modules.length, 3);
      expect(
        OskModulesBlock4TechFirstAidLaw.modules
            .fold<int>(0, (int s, OskModule m) => s + m.legalHoursCount),
        6,
      );

      const List<OskModule> allModules = OskCourseCurriculumCatalog.allModules;
      const OskCourseCurriculumModel curriculum =
          OskCourseCurriculumCatalog.fullCategoryBCurriculum;

      expect(allModules.length, 22);
      expect(curriculum.totalLegalHours, 30);
      expect(curriculum.totalLegalMinutes, 1350);
      expect(curriculum.isLegallyCompliant, isTrue);

      for (int i = 0; i < allModules.length; i++) {
        final OskModule module = allModules[i];
        final int expectedNum = i + 1;
        expect(module.moduleNumber, expectedNum);
        expect(
          module.id,
          'osk_module_${expectedNum.toString().padLeft(2, '0')}',
        );
        expect(module.legalHoursCount, inInclusiveRange(1, 2));
        expect(module.slides, isNotEmpty);
      }
    });

    test('standardCategoryB has 22 modules summing to 30h (1350 minutes)', () {
      final OskCourseCurriculumModel standard =
          OskCourseCurriculumModel.standardCategoryB();
      expect(standard.modules.length, 22);
      expect(standard.totalLegalHours, 30);
      expect(standard.totalLegalMinutes, 1350);
      expect(standard.isLegallyCompliant, isTrue);
    });
  });

  group('Legacy 15-module progress migration & 22-module repository', () {
    test('fromJson safely migrates legacy 15-module state preserving slides & study time',
        () {
      final Map<String, dynamic> legacyJson = <String, dynamic>{
        'studentFullName': 'Anna Nowak',
        'pkkNumber': '12345678901234567890',
        'oskSchoolName': 'OSK Test',
        'oskAccessCode': 'OSK-2026-TEST',
        'completedSlideIds': <dynamic>[
          'osk_m01_s01',
          'osk_m01_s02',
          'osk_m15_s06',
          null,
          '',
        ],
        'moduleQuizBestScores': <String, dynamic>{
          '1': 95,
          '15': 88,
          '99': 100, // poza zakresem — ma być bezpiecznie pominięte
          '0': 50,
          'invalid': 80,
        },
        'activeStudySecondsPerModule': <String, dynamic>{
          '1': 5400,
          '15': '2700', // stringified liczba z starszej wersji
          '5': -10, // ujemna wartość — znormalizowana do 0
        },
        'updatedAt': '2026-10-01T12:00:00.000Z',
      };

      final OskStudentCourseProgress migrated =
          OskStudentCourseProgress.fromJson(
        legacyJson,
        curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
      );

      expect(migrated.studentFullName, 'Anna Nowak');
      expect(
        migrated.completedSlideIds,
        containsAll(<String>['osk_m01_s01', 'osk_m01_s02', 'osk_m15_s06']),
      );
      expect(migrated.completedSlideIds.length, 3);
      expect(migrated.moduleQuizBestScores[1], 95);
      expect(migrated.moduleQuizBestScores[15], 88);
      expect(migrated.moduleQuizBestScores.containsKey(99), isFalse);
      expect(migrated.moduleQuizBestScores.containsKey(0), isFalse);
      expect(migrated.activeStudySecondsPerModule[1], 5400);
      expect(migrated.activeStudySecondsPerModule[15], 2700);
      expect(migrated.totalActiveStudySeconds, 8100);
      expect(migrated.areAllModulesCompleted, isFalse);
    });

    test('OskCourseRepository loads legacy prefs and records progress up to module 22',
        () async {
      final Map<String, dynamic> legacyPrefsPayload = <String, dynamic>{
        'studentFullName': 'Jan Kowalski',
        'completedSlideIds': <String>['osk_m01_s01', 'osk_m15_s01'],
        'moduleQuizBestScores': <String, int>{'1': 90, '15': 85},
        'activeStudySecondsPerModule': <String, int>{'1': 3600, '15': 1800},
      };

      SharedPreferences.setMockInitialValues(<String, Object>{
        OskCourseRepository.storageKey: jsonEncode(legacyPrefsPayload),
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final OskCourseRepository repo = OskCourseRepository.detached(
        curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
      );
      await repo.ensureInitialized(prefs: prefs);

      expect(repo.progress.studentFullName, 'Jan Kowalski');
      expect(
        repo.progress.completedSlideIds,
        containsAll(<String>['osk_m01_s01', 'osk_m15_s01']),
      );
      expect(repo.progress.totalActiveStudySeconds, 5400);

      await repo.addActiveStudySeconds(22, 300);
      await repo.recordModuleQuizScore(22, 92);

      expect(repo.progress.activeStudySecondsPerModule[22], 300);
      expect(repo.progress.totalActiveStudySeconds, 5700);
      expect(repo.progress.moduleQuizBestScores[22], 92);
    });
  });
}
