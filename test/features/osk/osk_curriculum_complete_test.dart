import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/osk_curriculum_part2_data.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

void main() {
  group('OskCurriculumPart2Data (Moduły 09–15) i OskCourseCurriculumCatalog',
      () {
    late Set<String> validSignCodes;

    setUpAll(() async {
      final File signsFile = File('assets/road_signs_pl.json');
      expect(
        signsFile.existsSync(),
        isTrue,
        reason: 'Plik assets/road_signs_pl.json musi istnieć w projekcie',
      );
      final Object? decoded = jsonDecode(await signsFile.readAsString());
      final List<dynamic> signsList = decoded is List<dynamic>
          ? decoded
          : ((decoded as Map<String, dynamic>)['signs'] as List<dynamic>? ??
              const <dynamic>[]);
      validSignCodes = signsList
          .whereType<Map<String, dynamic>>()
          .map((Map<String, dynamic> s) => (s['code'] as String?) ?? '')
          .where((String code) => code.isNotEmpty)
          .toSet();
      expect(validSignCodes, isNotEmpty);
    });

    test('Część 2 zawiera dokładnie 7 modułów (09..15) o łącznym wymiarze 14h',
        () {
      const List<OskModule> part2 = OskCurriculumPart2Data.modules;
      expect(part2.length, OskCurriculumPart2Data.expectedModulesCount);

      final int part2Hours = part2.fold<int>(
        0,
        (int sum, OskModule m) => sum + m.legalHoursCount,
      );
      expect(part2Hours, OskCurriculumPart2Data.expectedTotalLegalHours);

      for (int i = 0; i < part2.length; i++) {
        final OskModule module = part2[i];
        final int expectedNumber = i + 9;
        expect(module.moduleNumber, expectedNumber);
        expect(
          module.id,
          'osk_module_${expectedNumber.toString().padLeft(2, '0')}',
        );
        expect(module.legalHoursCount, 2);
        expect(module.slides.length, greaterThanOrEqualTo(6));
      }
    });

    test(
        'OskCourseCurriculumCatalog.allModules ma 22 moduły = 30h (1350 min) i >=220 slajdów',
        () {
      const List<OskModule> allModules = OskCourseCurriculumCatalog.allModules;
      const OskCourseCurriculumModel curriculum =
          OskCourseCurriculumCatalog.fullCategoryBCurriculum;

      expect(allModules.length, 22);
      expect(curriculum.isLegallyCompliant, isTrue);
      expect(curriculum.totalLegalHours, 30);
      expect(curriculum.totalLegalMinutes, 1350);
      expect(curriculum.totalSlidesCount, greaterThanOrEqualTo(220));

      final Set<String> allModuleIds = <String>{};
      final Set<String> allSlideIds = <String>{};

      for (int i = 0; i < allModules.length; i++) {
        final OskModule module = allModules[i];
        expect(module.moduleNumber, i + 1);
        expect(allModuleIds.add(module.id), isTrue);
        expect(module.slides.length, greaterThanOrEqualTo(6));

        for (final OskLessonSlide slide in module.slides) {
          expect(slide.id, isNotEmpty);
          expect(
            allSlideIds.add(slide.id),
            isTrue,
            reason: 'Zduplikowane ID slajdu: ${slide.id}',
          );
          expect(slide.titlePl.trim(), isNotEmpty);
          expect(slide.bodyParagraphsPl, isNotEmpty);
          for (final String paragraph in slide.bodyParagraphsPl) {
            expect(paragraph.trim(), isNotEmpty);
          }
          expect(slide.keyRuleHighlightPl.trim(), isNotEmpty);
          expect(slide.wordTrapWarningPl.trim(), isNotEmpty);
          expect(slide.minimumReadSeconds, greaterThanOrEqualTo(30));
        }
      }
    });

    test('wszystkie relatedSignCodes w Części 2 istnieją w road_signs_pl.json',
        () {
      for (final OskModule module in OskCurriculumPart2Data.modules) {
        for (final OskLessonSlide slide in module.slides) {
          for (final String code in slide.relatedSignCodes) {
            expect(
              validSignCodes.contains(code),
              isTrue,
              reason:
                  'Nieznany kod znaku "$code" w slajdzie ${slide.id} (Moduł ${module.moduleNumber})',
            );
          }
        }
      }
    });

    test('moduły 09..15 (OskCurriculumPart2Data) zawierają kluczowe normy PoRD 2026 i procedury WORD/BLS',
        () {
      String moduleText(int moduleNumber) {
        final OskModule module = OskCurriculumPart2Data.modules
            .firstWhere((OskModule m) => m.moduleNumber == moduleNumber);
        return module.slides
            .map((OskLessonSlide s) =>
                '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.wordTrapWarningPl}')
            .join(' ');
      }

      expect(moduleText(9), contains('G-1a'));
      expect(moduleText(9), contains('G-3'));
      expect(moduleText(9), contains('zajezdni'));

      expect(moduleText(10), contains('100 m'));
      expect(moduleText(10), contains('korytarz życia'));
      expect(moduleText(10), contains('5 m'));

      expect(moduleText(11), contains('50 metrów'));
      expect(moduleText(11), contains('4 m do 6 m'));
      expect(moduleText(11), contains('30 km/h'));
      expect(moduleText(11), contains('60 km/h'));

      expect(moduleText(12), contains('1,6 mm'));
      expect(moduleText(12), contains('gaśnic'));
      expect(moduleText(12), contains('9 rodzajów świateł'));

      expect(moduleText(13), contains('10 sekund'));
      expect(moduleText(13), contains('5–6 cm'));
      expect(moduleText(13), contains('100–120'));
      expect(moduleText(13), contains('5 wdechów'));

      expect(moduleText(14), contains('ABS'));
      expect(moduleText(14), contains('aquaplaning'));
      expect(moduleText(14), contains('0,0 l/100 km'));

      expect(moduleText(15), contains('0,2‰'));
      expect(moduleText(15), contains('0,5‰'));
      expect(moduleText(15), contains('20 punktów'));
      expect(moduleText(15), contains('24 punkty'));
    });
  });
}
