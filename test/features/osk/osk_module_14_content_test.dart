import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block2_priority_maneuvers.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 14 (1h) — Zatrzymanie i postój (art. 46–50 PoRD) — Kompletna doktryna egzaminacyjna',
    () {
      final OskModule module14 =
          OskModulesBlock2PriorityManeuvers.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 14,
      );

      test('metadata matches 1h Block 2 specification with 10 slides', () {
        expect(module14.id, 'osk_module_14');
        expect(module14.legalHoursCount, 1);
        expect(module14.block, OskModuleBlock.maneuversAndSafety);
        expect(module14.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module14.slides.length; i++) {
          final OskLessonSlide slide = module14.slides[i];
          final String expectedId =
              'osk_m14_s${(i + 1).toString().padLeft(2, '0')}';
          expect(slide.id, expectedId);
          expect(seenIds.add(slide.id), isTrue);
          expect(slide.titlePl.trim(), isNotEmpty);
          expect(slide.bodyParagraphsPl.length, greaterThanOrEqualTo(3));
          expect(slide.keyRuleHighlightPl.trim(), isNotEmpty);
          expect(
            slide.legalBasisPl?.trim(),
            isNotEmpty,
            reason: '${slide.id} missing legalBasisPl',
          );
          expect(
            slide.mnemonicTipPl?.trim(),
            isNotEmpty,
            reason: '${slide.id} missing mnemonicTipPl',
          );
          expect(
            slide.practicalExamplePl?.trim(),
            isNotEmpty,
            reason: '${slide.id} missing practicalExamplePl',
          );
          expect(
            slide.wordTrapWarningPl.trim(),
            isNotEmpty,
            reason: '${slide.id} missing wordTrapWarningPl',
          );
          expect(
            slide.relatedSignCodes,
            isNotEmpty,
            reason: '${slide.id} missing relatedSignCodes',
          );
          expect(
            slide.comparisonRows,
            isNotEmpty,
            reason: '${slide.id} missing comparisonRows',
          );

          if (slide.visualDiagramId != null) {
            expect(
              kOskVisualDiagrams.containsKey(slide.visualDiagramId),
              isTrue,
              reason: 'Unknown visualDiagramId ${slide.visualDiagramId}',
            );
          }

          final OskSlideInlineCheck? check = slide.inlineCheck;
          if (check != null) {
            inlineChecksCount++;
            expect(check.questionPl.trim(), isNotEmpty);
            expect(check.optionsPl.length, greaterThanOrEqualTo(2));
            expect(
              check.correctOptionIndex,
              inInclusiveRange(0, check.optionsPl.length - 1),
            );
            expect(check.explanationPl.trim(), isNotEmpty);
          }
        }

        expect(inlineChecksCount, 10);
      });

      test(
          'covers PoRD 2026 stopping/parking distances, sidewalk, Dutch Reach, towing and diagram',
          () {
        final String combinedText = module14.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl}',
            )
            .join(' ');
        final Set<String?> allDiagrams = <String?>{
          for (final OskLessonSlide slide in module14.slides)
            slide.visualDiagramId,
        };

        expect(combinedText, contains('B-35'));
        expect(combinedText, contains('B-36'));
        expect(combinedText, contains('D-3'));
        expect(combinedText, contains('T-30'));
        expect(combinedText, contains('2,5 t'));
        expect(combinedText, contains('1,5 m'));
        expect(combinedText, contains('10 m'));
        expect(combinedText, contains('15 m'));
        expect(combinedText, contains('P-21'));
        expect(combinedText, contains('D-40'));
        expect(combinedText, contains('art. 52'));
        expect(combinedText, contains('Holenderski chwyt'));
        expect(combinedText, contains('art. 130a'));
        expect(combinedText, contains('T-24'));
        expect(combinedText, contains('P-20'));
        expect(combinedText, contains('T-29'));
        expect(allDiagrams, contains('parking_distances_49'));
      });
    },
  );
}
