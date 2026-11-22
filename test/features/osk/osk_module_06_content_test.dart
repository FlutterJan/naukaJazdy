import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 06 (1h) — Znaki zakazu B cz. 2 i Reguły Odwoływania Zakazów',
    () {
      final OskModule module06 = OskModulesBlock1RulesSigns.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 6,
      );

      test('metadata matches 1h Block 1 specification with 10 slides', () {
        expect(module06.id, 'osk_module_06');
        expect(module06.legalHoursCount, 1);
        expect(module06.block, OskModuleBlock.rulesAndSigns);
        expect(module06.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module06.slides.length; i++) {
          final OskLessonSlide slide = module06.slides[i];
          final String expectedId =
              'osk_m06_s${(i + 1).toString().padLeft(2, '0')}';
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

      test('covers speed, parking, T-25/T-26, cancellation rules and WORD traps', () {
        final Set<String> allSignCodes = <String>{
          for (final OskLessonSlide slide in module06.slides)
            ...slide.relatedSignCodes,
        };

        const List<String> requiredSigns = <String>[
          'B-33',
          'B-34',
          'B-35',
          'B-36',
          'B-37',
          'B-38',
          'B-39',
          'B-40',
          'B-41',
          'B-42',
          'B-43',
          'B-44',
          'T-25a',
          'T-25b',
          'T-25c',
          'T-26',
          'D-42',
          'E-17a',
        ];

        for (final String sign in requiredSigns) {
          expect(
            allSignCodes.contains(sign),
            isTrue,
            reason: 'Module 06 missing sign $sign',
          );
        }

        expect(
          module06.slides[2].bodyParagraphsPl.join(' '),
          contains('chodnik'),
        );
        expect(
          module06.slides[4].bodyParagraphsPl.join(' '),
          contains('21:00'),
        );
        expect(
          module06.slides[5].visualDiagramId,
          'prohibition_cancel_intersection',
        );
        expect(
          module06.slides[6].bodyParagraphsPl.join(' '),
          contains('dwujezdniowej'),
        );
        expect(
          module06.slides[9].bodyParagraphsPl.join(' '),
          contains('Mikro-pytanie'),
        );
      });
    },
  );
}
