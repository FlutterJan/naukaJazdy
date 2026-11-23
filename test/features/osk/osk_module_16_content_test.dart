import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block3_participants_conditions.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 16 (1h) — Przejazdy kolejowe, tramwaje, autobusy i pojazdy uprzywilejowane — Kompletna doktryna egzaminacyjna 2026',
    () {
      final OskModule module16 =
          OskModulesBlock3ParticipantsConditions.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 16,
      );

      test('metadata matches 1h Block 3 specification with 10 slides', () {
        expect(module16.id, 'osk_module_16');
        expect(module16.legalHoursCount, 1);
        expect(module16.block, OskModuleBlock.maneuversAndSafety);
        expect(module16.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module16.slides.length; i++) {
          final OskLessonSlide slide = module16.slides[i];
          final String expectedId =
              'osk_m16_s${(i + 1).toString().padLeft(2, '0')}';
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
          'covers PoRD 2026 rules for rail crossings, emergency barriers, buses, school buses, privileged vehicles, yellow beacons, emergency corridor and columns',
          () {
        final String combinedText = module16.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.legalBasisPl ?? ''}',
            )
            .join(' ');

        expect(combinedText, contains('A-9'));
        expect(combinedText, contains('A-10'));
        expect(combinedText, contains('G-3'));
        expect(combinedText, contains('G-4'));
        expect(combinedText, contains('300'));
        expect(combinedText, contains('200'));
        expect(combinedText, contains('100'));
        expect(combinedText, contains('art. 28 ust. 3'));
        expect(combinedText, contains('112'));
        expect(combinedText, contains('art. 18'));
        expect(combinedText, contains('art. 18a'));
        expect(combinedText, contains('57a'));
        expect(combinedText, contains('art. 53'));
        expect(combinedText, contains('art. 54'));
        expect(combinedText, contains('art. 9 ust. 2'));
        expect(combinedText, contains('15'));

        final OskLessonSlide corridorSlide = module16.slides.firstWhere(
          (OskLessonSlide s) => s.id == 'osk_m16_s08',
        );
        expect(corridorSlide.visualDiagramId, 'emergency_corridor');
      });
    },
  );
}
