import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block2_priority_maneuvers.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 12 (2h) — Wyprzedzanie (art. 24 PoRD) — Kompletna doktryna egzaminacyjna',
    () {
      final OskModule module12 =
          OskModulesBlock2PriorityManeuvers.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 12,
      );

      test('metadata matches 2h Block 2 specification with 11 slides', () {
        expect(module12.id, 'osk_module_12');
        expect(module12.legalHoursCount, 2);
        expect(module12.block, OskModuleBlock.maneuversAndSafety);
        expect(module12.slides.length, 11);
      });

      test('all 11 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module12.slides.length; i++) {
          final OskLessonSlide slide = module12.slides[i];
          final String expectedId =
              'osk_m12_s${(i + 1).toString().padLeft(2, '0')}';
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

      test('covers PoRD 2026 overtaking rules, exceptions and right-side diagram',
          () {
        final String combinedText = module12.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl}',
            )
            .join(' ');
        final Set<String?> allDiagrams = <String?>{
          for (final OskLessonSlide slide in module12.slides)
            slide.visualDiagramId,
        };

        expect(combinedText, contains('1 metr'));
        expect(combinedText, contains('2 pasy'));
        expect(combinedText, contains('3 pasy'));
        expect(combinedText, contains('Tramwaj'));
        expect(combinedText, contains('C-12'));
        expect(combinedText, contains('D-6'));
        expect(combinedText, contains('D-6a'));
        expect(combinedText, contains('pojazdu uprzywilejowanego'));
        expect(combinedText, contains('> 3,5 t'));
        expect(combinedText, contains('B-25'));
        expect(allDiagrams, contains('overtaking_right_side'));
      });
    },
  );
}
