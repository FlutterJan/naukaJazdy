import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block2_priority_maneuvers.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 13 (1h) — Omijanie, wymijanie, suwak, zawracanie i cofanie — Kompletna doktryna egzaminacyjna',
    () {
      final OskModule module13 =
          OskModulesBlock2PriorityManeuvers.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 13,
      );

      test('metadata matches 1h Block 2 specification with 10 slides', () {
        expect(module13.id, 'osk_module_13');
        expect(module13.legalHoursCount, 1);
        expect(module13.block, OskModuleBlock.maneuversAndSafety);
        expect(module13.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module13.slides.length; i++) {
          final OskLessonSlide slide = module13.slides[i];
          final String expectedId =
              'osk_m13_s${(i + 1).toString().padLeft(2, '0')}';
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
          'covers PoRD 2026 passing/overtaking/zipper-merge/turning/reversing rules and diagram',
          () {
        final String combinedText = module13.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl}',
            )
            .join(' ');
        final Set<String?> allDiagrams = <String?>{
          for (final OskLessonSlide slide in module13.slides)
            slide.visualDiagramId,
        };

        expect(combinedText, contains('OMIJANIE'));
        expect(combinedText, contains('WYMIJANIE'));
        expect(combinedText, contains('wysepka'));
        expect(combinedText, contains('PRAWEJ strony'));
        expect(combinedText, contains('art. 22 ust. 4a'));
        expect(combinedText, contains('D-3'));
        expect(combinedText, contains('B-21'));
        expect(combinedText, contains('B-23'));
        expect(combinedText, contains('S-3'));
        expect(combinedText, contains('POMOC INNEJ OSOBY'));
        expect(combinedText, contains('ŁUK DROGI'));
        expect(allDiagrams, contains('zipper_merge_suwak'));
      });
    },
  );
}
