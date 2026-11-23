import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block2_priority_maneuvers.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 09 (2h) — Pierwszeństwo na skrzyżowaniach cz. 1: Równorzędne i reguły bazowe',
    () {
      final OskModule module09 =
          OskModulesBlock2PriorityManeuvers.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 9,
      );

      test('metadata matches 2h Block 2 specification with 11 slides', () {
        expect(module09.id, 'osk_module_09');
        expect(module09.legalHoursCount, 2);
        expect(module09.block, OskModuleBlock.maneuversAndSafety);
        expect(module09.slides.length, 11);
      });

      test('all 11 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module09.slides.length; i++) {
          final OskLessonSlide slide = module09.slides[i];
          final String expectedId =
              'osk_m09_s${(i + 1).toString().padLeft(2, '0')}';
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

      test('covers required priority rules, signs and PoRD 2026 articles', () {
        final Set<String> allSignCodes = <String>{
          for (final OskLessonSlide slide in module09.slides)
            ...slide.relatedSignCodes,
        };

        const List<String> requiredSigns = <String>[
          'A-5',
          'A-7',
          'B-20',
          'D-1',
          'D-6',
          'D-40',
          'D-41',
          'S-1',
          'S-3',
          'SB',
          'T-6a',
          'T-6c',
        ];

        for (final String code in requiredSigns) {
          expect(
            allSignCodes.contains(code),
            isTrue,
            reason: 'Module 09 should reference sign $code',
          );
        }

        final String combinedText = module09.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.wordTrapWarningPl} ${s.legalBasisPl ?? ''}',
            )
            .join(' ');

        expect(combinedText, contains('art. 25 ust. 1'));
        expect(combinedText, contains('art. 25 ust. 2'));
        expect(combinedText, contains('art. 25 ust. 4'));
        expect(combinedText, contains('art. 26'));
        expect(combinedText, contains('art. 27'));
        expect(combinedText, contains('art. 17'));
        expect(combinedText, contains('art. 22 ust. 5'));
        expect(combinedText, contains('zajezdni'));
        expect(combinedText, contains('przed sobą'));
        expect(combinedText, contains('Algorytm 4 Pytań'));
      });
    },
  );
}
