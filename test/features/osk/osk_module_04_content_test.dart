import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 04 (1h) — Znaki ostrzegawcze A-1..A-34 i tabliczki T',
    () {
      final OskModule module04 = OskModulesBlock1RulesSigns.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 4,
      );

      test('metadata matches 1h Block 1 specification with 10 slides', () {
        expect(module04.id, 'osk_module_04');
        expect(module04.legalHoursCount, 1);
        expect(module04.block, OskModuleBlock.rulesAndSigns);
        expect(module04.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module04.slides.length; i++) {
          final OskLessonSlide slide = module04.slides[i];
          final String expectedId =
              'osk_m04_s${(i + 1).toString().padLeft(2, '0')}';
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

      test('covers all warning signs A-1..A-34, T-1..T-3 and visual diagram', () {
        final OskLessonSlide s01 = module04.slides[0];
        expect(s01.visualDiagramId, 'warning_sign_distances');
        expect(s01.bodyParagraphsPl.join(' '), contains('150–300 m'));
        expect(s01.bodyParagraphsPl.join(' '), contains('do 100 m'));

        final Set<String> allSignCodes = <String>{
          for (final OskLessonSlide slide in module04.slides)
            ...slide.relatedSignCodes,
        };

        const List<String> requiredSigns = <String>[
          'A-1', 'A-2', 'A-3', 'A-4', 'A-5',
          'A-6a', 'A-6b', 'A-6c', 'A-6d', 'A-6e',
          'A-7', 'A-8', 'A-9', 'A-10', 'A-11', 'A-11a',
          'A-12a', 'A-12b', 'A-12c', 'A-13', 'A-14', 'A-15',
          'A-16', 'A-17', 'A-18a', 'A-18b', 'A-19', 'A-20',
          'A-21', 'A-22', 'A-23', 'A-24', 'A-25', 'A-26',
          'A-27', 'A-28', 'A-29', 'A-30', 'A-31', 'A-32',
          'A-33', 'A-34',
          'T-1', 'T-2', 'T-3',
        ];

        expect(allSignCodes, containsAll(requiredSigns));
      });
    },
  );
}
