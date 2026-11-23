import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block3_participants_conditions.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 18 (1h) — Światła zewnętrzne i jazda w trudnych warunkach — Kompletna doktryna egzaminacyjna 2026',
    () {
      final OskModule module18 =
          OskModulesBlock3ParticipantsConditions.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 18,
      );

      test('metadata matches 1h Block 3 specification with 10 slides', () {
        expect(module18.id, 'osk_module_18');
        expect(module18.legalHoursCount, 1);
        expect(module18.block, OskModuleBlock.maneuversAndSafety);
        expect(module18.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module18.slides.length; i++) {
          final OskLessonSlide slide = module18.slides[i];
          final String expectedId =
              'osk_m18_s${(i + 1).toString().padLeft(2, '0')}';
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
          'covers PoRD 2026 rules for DRL vs dipped beams, high beams, fog lights (< 50 m), aquaplaning, black ice, glare/microsleep, crosswind and dashboard indicators',
          () {
        final String combinedText = module18.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.legalBasisPl ?? ''}',
            )
            .join(' ');

        expect(combinedText, contains('DRL'));
        expect(combinedText, contains('50 m'));
        expect(combinedText, contains('T-5'));
        expect(combinedText, contains('D-37'));
        expect(combinedText, contains('A-19'));
        expect(combinedText, contains('Art. 51'));
        expect(combinedText, contains('Art. 30'));
        expect(combinedText.toLowerCase(), contains('aquaplaning'));
        expect(combinedText.toLowerCase(), contains('czarny lód'));
        expect(combinedText.toLowerCase(), contains('2. biegu'));
        expect(combinedText.toLowerCase(), contains('mikrosen'));
        expect(combinedText, contains('66 m'));
        expect(combinedText.toLowerCase(), contains('prawą krawędź'));
        expect(combinedText.toLowerCase(), contains('obiema rękami'));
        expect(combinedText.toLowerCase(), contains('niebieska'));
      });
    },
  );
}
