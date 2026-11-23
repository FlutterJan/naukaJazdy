import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 08 (1h) — Znaki kierunku (E), uzupełniające (F), dodatkowe (G), T i poziome (P)',
    () {
      final OskModule module08 = OskModulesBlock1RulesSigns.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 8,
      );

      test('metadata matches 1h Block 1 specification with 11 slides', () {
        expect(module08.id, 'osk_module_08');
        expect(module08.legalHoursCount, 1);
        expect(module08.block, OskModuleBlock.rulesAndSigns);
        expect(module08.slides.length, 11);
      });

      test('all 11 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module08.slides.length; i++) {
          final OskLessonSlide slide = module08.slides[i];
          final String expectedId =
              'osk_m08_s${(i + 1).toString().padLeft(2, '0')}';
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

      test('covers required E, F, G, T and P road signs and PoRD 2026 rules', () {
        final Set<String> allSignCodes = <String>{
          for (final OskLessonSlide slide in module08.slides)
            ...slide.relatedSignCodes,
        };

        const List<String> requiredSigns = <String>[
          'E-1',
          'F-10',
          'F-11',
          'F-15',
          'F-18',
          'F-21',
          'G-1a',
          'G-1b',
          'G-1c',
          'G-2',
          'G-3',
          'G-4',
          'T-6a',
          'T-24',
          'T-27',
          'T-29',
          'T-30a',
          'P-1a',
          'P-2',
          'P-3a',
          'P-4',
          'P-7a',
          'P-7b',
          'P-8a',
          'P-8b',
          'P-9a',
          'P-9b',
          'P-10',
          'P-11',
          'P-12',
          'P-13',
          'P-14',
          'P-17',
          'P-18',
          'P-20',
          'P-21',
          'P-25',
        ];

        for (final String code in requiredSigns) {
          expect(
            allSignCodes.contains(code),
            isTrue,
            reason: 'Module 08 should reference sign $code',
          );
        }

        final String combinedText = module08.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.wordTrapWarningPl}',
            )
            .join(' ');

        expect(combinedText, contains('B-23'));
        expect(combinedText, contains('S-3'));
        expect(combinedText, contains('300'));
        expect(combinedText, contains('200'));
        expect(combinedText, contains('100'));
        expect(combinedText, contains('Agatka'));
        expect(combinedText, contains('2,5 t'));
        expect(combinedText, contains('ŻÓŁTEJ'));
      });
    },
  );
}
