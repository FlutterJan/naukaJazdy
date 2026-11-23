import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block4_tech_firstaid_law.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 21 (2h) — Pierwsza Pomoc Przedmedyczna (ERC 2026) i Wypadek Drogowy — Kompletna doktryna 2026',
    () {
      final OskModule module21 =
          OskModulesBlock4TechFirstAidLaw.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 21,
      );

      test('metadata matches 2h Block 4 rescueAndLaw specification with 12 slides', () {
        expect(module21.id, 'osk_module_21');
        expect(module21.legalHoursCount, 2);
        expect(module21.block, OskModuleBlock.rescueAndLaw);
        expect(module21.slides.length, 12);
      });

      test('all 12 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;
        bool hasTriangleDiagram = false;

        for (int i = 0; i < module21.slides.length; i++) {
          final OskLessonSlide slide = module21.slides[i];
          final String expectedId =
              'osk_m21_s${(i + 1).toString().padLeft(2, '0')}';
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
            if (slide.visualDiagramId == 'breakdown_triangle_distances') {
              hasTriangleDiagram = true;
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
        expect(hasTriangleDiagram, isTrue);
      });

      test(
          'covers art. 162 KK, art. 44 PoRD, 112/999, 10s check, agonal breathing, 30:2 adult, AED, 5 rescue breaths child, recovery position, Rautek, helmet, bleeding/burns/shock/choking and first-aid kit',
          () {
        final String combinedText = module21.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.wordTrapWarningPl} ${s.legalBasisPl ?? ''}',
            )
            .join(' ');

        expect(combinedText, contains('162'));
        expect(combinedText, contains('3 lat'));
        expect(combinedText, contains('44'));
        expect(combinedText, contains('112'));
        expect(combinedText, contains('999'));
        expect(combinedText, contains('10'));
        expect(combinedText, contains('agonalny'));
        expect(combinedText, contains('30 : 2'));
        expect(combinedText, contains('100–120/min'));
        expect(combinedText, contains('5–6 cm'));
        expect(combinedText, contains('AED'));
        expect(combinedText, contains('5'));
        expect(combinedText, contains('1/3'));
        expect(combinedText, contains('co 1 minut'));
        expect(combinedText, contains('Rauteka'));
        expect(combinedText, contains('kask'));
        expect(combinedText, contains('5 uderzeń między łopatki'));
        expect(combinedText, contains('5 uciśnięć nadbrzusza'));
        expect(combinedText, contains('NRC'));
        expect(combinedText, contains('BRAK leków'));
      });
    },
  );
}
