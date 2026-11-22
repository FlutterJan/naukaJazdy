import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/osk_curriculum_part1_data.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

void main() {
  group('OskCurriculumPart1Data (Moduły 01–08)', () {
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

    test('zawiera dokładnie 8 modułów (01..08) o łącznym wymiarze 16h lekcyjnych',
        () {
      const List<OskModule> modules = OskCurriculumPart1Data.modules;
      expect(modules.length, OskCurriculumPart1Data.expectedModulesCount);

      final int totalHours = modules.fold<int>(
        0,
        (int sum, OskModule m) => sum + m.legalHoursCount,
      );
      expect(totalHours, OskCurriculumPart1Data.expectedTotalLegalHours);

      for (int i = 0; i < modules.length; i++) {
        final OskModule module = modules[i];
        expect(module.moduleNumber, i + 1);
        expect(
          module.id,
          'osk_module_${(i + 1).toString().padLeft(2, '0')}',
        );
        expect(module.legalHoursCount, 2);
      }
    });

    test('każdy z modułów 01..08 ma min. 6 kompletnych slajdów wykładowych', () {
      final Set<String> allSlideIds = <String>{};

      for (final OskModule module in OskCurriculumPart1Data.modules) {
        expect(
          module.slides.length,
          greaterThanOrEqualTo(6),
          reason:
              'Moduł ${module.moduleNumber} (${module.titlePl}) musi mieć min. 6 slajdów',
        );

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

    test('wszystkie relatedSignCodes w slajdach istnieją w road_signs_pl.json',
        () {
      int totalSignRefs = 0;
      for (final OskModule module in OskCurriculumPart1Data.modules) {
        for (final OskLessonSlide slide in module.slides) {
          for (final String code in slide.relatedSignCodes) {
            totalSignRefs++;
            expect(
              validSignCodes.contains(code),
              isTrue,
              reason:
                  'Nieznany kod znaku "$code" w slajdzie ${slide.id} (Moduł ${module.moduleNumber})',
            );
          }
        }
      }
      expect(totalSignRefs, greaterThan(40));
    });
  });
}
