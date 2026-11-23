import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block3_participants_conditions.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 15 (1h) — Piesi, rowerzyści, hulajnogi elektryczne, UTO i UWR — Kompletna doktryna egzaminacyjna 2026',
    () {
      final OskModule module15 =
          OskModulesBlock3ParticipantsConditions.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 15,
      );

      test('metadata matches 1h Block 3 specification with 10 slides', () {
        expect(module15.id, 'osk_module_15');
        expect(module15.legalHoursCount, 1);
        expect(module15.block, OskModuleBlock.maneuversAndSafety);
        expect(module15.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module15.slides.length; i++) {
          final OskLessonSlide slide = module15.slides[i];
          final String expectedId =
              'osk_m15_s${(i + 1).toString().padLeft(2, '0')}';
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
          'covers PoRD 2026 rules for pedestrians, tram trap, cyclists, e-scooters, UTO, UWR and disabilities',
          () {
        final String combinedText = module15.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl}',
            )
            .join(' ');

        expect(combinedText, contains('D-6'));
        expect(combinedText, contains('telefon'));
        expect(combinedText, contains('tramwaj'));
        expect(combinedText, contains('LEWĄ stroną'));
        expect(combinedText, contains('odblask'));
        expect(combinedText, contains('D-6a'));
        expect(combinedText, contains('P-11'));
        expect(combinedText, contains('1 metr'));
        expect(combinedText, contains('Śluza dla rowerów'));
        expect(combinedText, contains('T-22'));
        expect(combinedText, contains('przeprowadzić'));
        expect(combinedText, contains('10'));
        expect(combinedText, contains('2 metry'));
        expect(combinedText, contains('50 km/h'));
        expect(combinedText, contains('20 km/h'));
        expect(combinedText, contains('30 km/h'));
        expect(combinedText, contains('~6 km/h'));
        expect(combinedText, contains('UTO'));
        expect(combinedText, contains('UWR'));
        expect(combinedText, contains('art. 2 pkt 18a'));
        expect(combinedText, contains('białej laski'));
        expect(combinedText, contains('art. 26 ust. 7'));
      });
    },
  );
}
