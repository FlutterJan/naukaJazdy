import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 07 (1h) — Znaki nakazu (C-1..C-19) i informacyjne (D-1..D-53)',
    () {
      final OskModule module07 = OskModulesBlock1RulesSigns.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 7,
      );

      test('metadata matches 1h Block 1 specification with 11 slides', () {
        expect(module07.id, 'osk_module_07');
        expect(module07.legalHoursCount, 1);
        expect(module07.block, OskModuleBlock.rulesAndSigns);
        expect(module07.slides.length, 11);
      });

      test('all 11 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module07.slides.length; i++) {
          final OskLessonSlide slide = module07.slides[i];
          final String expectedId =
              'osk_m07_s${(i + 1).toString().padLeft(2, '0')}';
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

        expect(inlineChecksCount, 11);
      });

      test('covers required C and D road signs and key PoRD 2026 rules', () {
        final Set<String> allSignCodes = <String>{
          for (final OskLessonSlide slide in module07.slides)
            ...slide.relatedSignCodes,
        };

        const List<String> requiredSigns = <String>[
          'C-1',
          'C-2',
          'C-5',
          'C-9',
          'C-10',
          'C-11',
          'C-12',
          'C-13',
          'C-14',
          'C-16',
          'C-17',
          'C-18',
          'D-1',
          'D-2',
          'T-6a',
          'T-6b',
          'D-3',
          'D-4a',
          'D-4b',
          'D-6',
          'D-6a',
          'D-6b',
          'D-7',
          'D-8',
          'D-9',
          'D-10',
          'D-11',
          'D-12',
          'D-13',
          'D-14',
          'D-15',
          'D-16',
          'D-17',
          'D-18',
          'D-18a',
          'D-18b',
          'D-19',
          'D-20',
          'D-37',
          'D-38',
          'D-44',
          'D-45',
          'D-48',
          'D-49',
        ];

        for (final String sign in requiredSigns) {
          expect(
            allSignCodes.contains(sign),
            isTrue,
            reason: 'Module 07 missing sign $sign',
          );
        }

        final String fullText = module07.slides
            .map(
              (OskLessonSlide s) => <String>[
                s.titlePl,
                ...s.bodyParagraphsPl,
                s.keyRuleHighlightPl,
                s.wordTrapWarningPl,
              ].join(' '),
            )
            .join(' ');

        expect(fullText, contains('140 km/h'));
        expect(fullText, contains('120 km/h'));
        expect(fullText, contains('100 km/h'));
        expect(fullText, contains('suwak'));
        expect(fullText, contains('5 m'));
      });
    },
  );
}
