import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block4_tech_firstaid_law.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 20 (2h) — Budowa pojazdu, Zadanie 1 WORD, ADAS, EV i Eco-Driving — Kompletna doktryna 2026',
    () {
      final OskModule module20 =
          OskModulesBlock4TechFirstAidLaw.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 20,
      );

      test('metadata matches 2h Block 4 specification with 12 slides', () {
        expect(module20.id, 'osk_module_20');
        expect(module20.legalHoursCount, 2);
        expect(module20.block, OskModuleBlock.vehicleAndTech);
        expect(module20.slides.length, 12);
      });

      test('all 12 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;
        bool hasBlindSpotDiagram = false;

        for (int i = 0; i < module20.slides.length; i++) {
          final OskLessonSlide slide = module20.slides[i];
          final String expectedId =
              'osk_m20_s${(i + 1).toString().padLeft(2, '0')}';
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
            if (slide.visualDiagramId == 'blind_spot_mirrors') {
              hasBlindSpotDiagram = true;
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

        expect(inlineChecksCount, 12);
        expect(hasBlindSpotDiagram, isTrue);
      });

      test(
          'covers WORD Task 1, tires (1,6/3/4 mm), mandatory equipment (ABC extinguisher & triangle), ABS/EBD/BAS/ASR/ESP, ADAS (GSR2), EV/AVAS, eco-driving and dashboard lights',
          () {
        final String combinedText = module20.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.wordTrapWarningPl} ${s.legalBasisPl ?? ''}',
            )
            .join(' ');

        expect(combinedText, contains('MIN'));
        expect(combinedText, contains('MAX'));
        expect(combinedText, contains('1,6 mm'));
        expect(combinedText, contains('4 mm'));
        expect(combinedText, contains('3 mm'));
        expect(combinedText, contains('gaśnic'));
        expect(combinedText, contains('trójkąt'));
        expect(combinedText, contains('ABS'));
        expect(combinedText, contains('EBD'));
        expect(combinedText, contains('BAS'));
        expect(combinedText, contains('ASR'));
        expect(combinedText, contains('ESP'));
        expect(combinedText, contains('Podsterowność'));
        expect(combinedText, contains('Nadsterowność'));
        expect(combinedText, contains('GSR2'));
        expect(combinedText, contains('AEB'));
        expect(combinedText, contains('LKA'));
        expect(combinedText, contains('ISA'));
        expect(combinedText, contains('ACC'));
        expect(combinedText, contains('eCall'));
        expect(combinedText, contains('AVAS'));
        expect(combinedText, contains('0,0 l/100 km'));
        expect(combinedText, contains('/osk/dashboard-lights'));
      });
    },
  );
}
