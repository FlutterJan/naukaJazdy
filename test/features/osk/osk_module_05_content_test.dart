import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 05 (1h) — Znaki zakazu B-1..B-32 cz. 1',
    () {
      final OskModule module05 = OskModulesBlock1RulesSigns.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 5,
      );

      test('metadata matches 1h Block 1 specification with 10 slides', () {
        expect(module05.id, 'osk_module_05');
        expect(module05.legalHoursCount, 1);
        expect(module05.block, OskModuleBlock.rulesAndSigns);
        expect(module05.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module05.slides.length; i++) {
          final OskLessonSlide slide = module05.slides[i];
          final String expectedId =
              'osk_m05_s${(i + 1).toString().padLeft(2, '0')}';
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

      test('covers all prohibition signs B-1..B-32, B-42, D-5, C-18 and WORD traps', () {
        final Set<String> allSignCodes = <String>{
          for (final OskLessonSlide slide in module05.slides)
            ...slide.relatedSignCodes,
        };

        const List<String> requiredSigns = <String>[
          'B-1',
          'B-2',
          'B-3',
          'B-3a',
          'B-4',
          'B-5',
          'B-6',
          'B-7',
          'B-8',
          'B-9',
          'B-10',
          'B-11',
          'B-12',
          'B-13',
          'B-13a',
          'B-14',
          'B-15',
          'B-16',
          'B-17',
          'B-18',
          'B-19',
          'B-20',
          'B-21',
          'B-22',
          'B-23',
          'B-24',
          'B-25',
          'B-26',
          'B-27',
          'B-28',
          'B-29',
          'B-30',
          'B-31',
          'B-32',
          'B-42',
          'D-5',
          'C-18',
          'C-19',
          'P-12',
        ];

        for (final String sign in requiredSigns) {
          expect(
            allSignCodes.contains(sign),
            isTrue,
            reason: 'Module 05 missing sign $sign',
          );
        }

        expect(module05.slides[3].bodyParagraphsPl.join(' '), contains('RMC'));
        expect(module05.slides[4].bodyParagraphsPl.join(' '), contains('P-12'));
        expect(module05.slides[4].bodyParagraphsPl.join(' '), contains('0 km/h'));
        expect(
          module05.slides[6].bodyParagraphsPl.join(' '),
          contains('WIELOŚLADOWYCH'),
        );
        expect(
          module05.slides[7].visualDiagramId,
          'prohibition_cancel_intersection',
        );
      });
    },
  );
}
