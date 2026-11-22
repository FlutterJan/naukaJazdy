import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 02 (1h) — Obszar zabudowany, strefa zamieszkania, strefa ruchu i droga wewnętrzna',
    () {
      final OskModule module02 = OskModulesBlock1RulesSigns.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 2,
      );

      test('metadata matches 1h Block 1 specification', () {
        expect(module02.id, 'osk_module_02');
        expect(module02.legalHoursCount, 1);
        expect(module02.block, OskModuleBlock.rulesAndSigns);
        expect(module02.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and valid sign codes', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (final OskLessonSlide slide in module02.slides) {
          expect(seenIds.add(slide.id), isTrue, reason: 'Duplicate id ${slide.id}');
          expect(slide.titlePl.trim(), isNotEmpty);
          expect(slide.bodyParagraphsPl, isNotEmpty);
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

        expect(inlineChecksCount, greaterThanOrEqualTo(8));
      });

      test('comparison tables and diagrams match specification', () {
        final OskLessonSlide s03 = module02.slides.firstWhere(
          (OskLessonSlide s) => s.id == 'osk_m02_s03',
        );
        expect(s03.comparisonRows, isNotEmpty);
        expect(s03.relatedSignCodes, containsAll(<String>['D-42', 'E-17a']));

        final OskLessonSlide s08 = module02.slides.firstWhere(
          (OskLessonSlide s) => s.id == 'osk_m02_s08',
        );
        expect(s08.visualDiagramId, 'prohibition_cancel_intersection');
        expect(s08.relatedSignCodes, containsAll(<String>['D-41', 'D-47', 'D-53']));

        final OskLessonSlide s09 = module02.slides.firstWhere(
          (OskLessonSlide s) => s.id == 'osk_m02_s09',
        );
        expect(s09.comparisonRows.length, greaterThanOrEqualTo(4));
        expect(
          s09.relatedSignCodes,
          containsAll(<String>['D-42', 'D-40', 'D-52', 'D-46']),
        );
      });
    },
  );
}
