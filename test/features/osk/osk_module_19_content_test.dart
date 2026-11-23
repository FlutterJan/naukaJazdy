import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block3_participants_conditions.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 19 (1h) — Przewóz osób, dzieci, ładunków i przyczep — Kompletna doktryna egzaminacyjna 2026',
    () {
      final OskModule module19 =
          OskModulesBlock3ParticipantsConditions.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 19,
      );

      test('metadata matches 1h Block 3 specification with 10 slides', () {
        expect(module19.id, 'osk_module_19');
        expect(module19.legalHoursCount, 1);
        expect(module19.block, OskModuleBlock.maneuversAndSafety);
        expect(module19.slides.length, 10);
      });

      test('all 10 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;
        bool hasLoadingDiagram = false;

        for (int i = 0; i < module19.slides.length; i++) {
          final OskLessonSlide slide = module19.slides[i];
          final String expectedId =
              'osk_m19_s${(i + 1).toString().padLeft(2, '0')}';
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
            if (slide.visualDiagramId == 'loading_overhang_limits') {
              hasLoadingDiagram = true;
            }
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
        expect(hasLoadingDiagram, isTrue);
      });

      test(
          'covers PoRD 2026 rules for seatbelts, child seats (150/135 cm), active airbag trap, S.1 passenger limit, cargo overhang (0,5/2,0/2,55 m) and trailers (750 kg / 4250 kg / Kod 96 / B+E)',
          () {
        final String combinedText = module19.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.wordTrapWarningPl} ${s.legalBasisPl ?? ''}',
            )
            .join(' ');

        expect(combinedText, contains('Art. 39'));
        expect(combinedText, contains('150 cm'));
        expect(combinedText, contains('135 cm'));
        expect(combinedText.toLowerCase(), contains('airbag'));
        expect(combinedText, contains('S.1'));
        expect(combinedText, contains('3 miesiące'));
        expect(combinedText, contains('Art. 61'));
        expect(combinedText, contains('0,5 m'));
        expect(combinedText, contains('1,5 m'));
        expect(combinedText, contains('2,0 m'));
        expect(combinedText, contains('2,55 m'));
        expect(combinedText, contains('23 cm'));
        expect(combinedText, contains('50 × 50 cm'));
        expect(combinedText, contains('750 kg'));
        expect(combinedText, contains('4250 kg'));
        expect(combinedText, contains('Kod 96'));
        expect(combinedText, contains('B+E'));
        expect(combinedText, contains('70 km/h'));
        expect(combinedText, contains('80 km/h'));
        expect(combinedText.toLowerCase(), contains('wężykowani'));
        expect(combinedText.toLowerCase(), contains('hamulec najazdowy'));
      });
    },
  );
}
