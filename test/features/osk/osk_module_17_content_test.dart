import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block3_participants_conditions.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 17 (1h) — Autostrady, drogi ekspresowe, tunele i awaria/holowanie — Kompletna doktryna egzaminacyjna 2026',
    () {
      final OskModule module17 =
          OskModulesBlock3ParticipantsConditions.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 17,
      );

      test('metadata matches 1h Block 3 specification with 10 slides', () {
        expect(module17.id, 'osk_module_17');
        expect(module17.legalHoursCount, 1);
        expect(module17.block, OskModuleBlock.maneuversAndSafety);
        expect(module17.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module17.slides.length; i++) {
          final OskLessonSlide slide = module17.slides[i];
          final String expectedId =
              'osk_m17_s${(i + 1).toString().padLeft(2, '0')}';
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
          'covers PoRD 2026 rules for motorways, expressways, tunnels, emergency triangles, tunnel fire evacuation and towing',
          () {
        final String combinedText = module17.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.legalBasisPl ?? ''}',
            )
            .join(' ');

        expect(combinedText, contains('D-9'));
        expect(combinedText, contains('D-7'));
        expect(combinedText, contains('D-37'));
        expect(combinedText, contains('D-38'));
        expect(combinedText, contains('40 km/h'));
        expect(combinedText, contains('5 m'));
        expect(combinedText, contains('100 m'));
        expect(combinedText, contains('30–50'));
        expect(combinedText, contains('4–6 m'));
        expect(combinedText, contains('3 m'));
        expect(combinedText, contains('30 km/h'));
        expect(combinedText, contains('60 km/h'));
        expect(combinedText, contains('art. 31'));
        expect(combinedText, contains('art. 47a'));
        expect(combinedText, contains('art. 50'));
        expect(combinedText.toLowerCase(), contains('kluczyki'));
        expect(combinedText.toLowerCase(), contains('dymu'));

        final OskLessonSlide triangleSlide = module17.slides.firstWhere(
          (OskLessonSlide s) => s.id == 'osk_m17_s05',
        );
        expect(triangleSlide.visualDiagramId, 'breakdown_triangle_distances');
      });
    },
  );
}
