import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block4_tech_firstaid_law.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

void main() {
  group(
    'Module 22 (2h) — Dokumenty, badania, alkohol, punkty karne i Egzamin WORD — Kompletna doktryna 2026',
    () {
      final OskModule module22 =
          OskModulesBlock4TechFirstAidLaw.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 22,
      );

      test('metadata matches 2h Block 4 rescueAndLaw specification with 11 slides',
          () {
        expect(module22.id, 'osk_module_22');
        expect(module22.legalHoursCount, 2);
        expect(module22.block, OskModuleBlock.rescueAndLaw);
        expect(module22.slides.length, 11);
      });

      test('all 11 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module22.slides.length; i++) {
          final OskLessonSlide slide = module22.slides[i];
          final String expectedId =
              'osk_m22_s${(i + 1).toString().padLeft(2, '0')}';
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

      test(
          'covers CEPiK/mObywatel/Zielona Karta, OC/AC/NNW/UFG, 3-2-1 inspections, 0.2/0.5/1.5‰, 20 vs 24 pts, recidivism, art. 135, WORD theory & practical exam, appeal to Marszalek and OSK internal exam',
          () {
        final String combinedText = module22.slides
            .map(
              (OskLessonSlide s) =>
                  '${s.titlePl} ${s.bodyParagraphsPl.join(' ')} ${s.keyRuleHighlightPl} ${s.wordTrapWarningPl} ${s.legalBasisPl ?? ''}',
            )
            .join(' ');

        expect(combinedText, contains('CEPiK'));
        expect(combinedText, contains('mObywatel'));
        expect(combinedText, contains('Zielonej Karty'));
        expect(combinedText, contains('UFG'));
        expect(combinedText, contains('3 – 2 – 1'));
        expect(combinedText, contains('LPG'));
        expect(combinedText, contains('0,2‰'));
        expect(combinedText, contains('0,5‰'));
        expect(combinedText, contains('178a'));
        expect(combinedText, contains('1,5‰'));
        expect(combinedText, contains('20 punktów'));
        expect(combinedText, contains('24 punktów'));
        expect(combinedText, contains('5000 zł'));
        expect(combinedText, contains('135'));
        expect(combinedText, contains('50 km/h'));
        expect(combinedText, contains('68'));
        expect(combinedText, contains('74'));
        expect(combinedText, contains('25 minut'));
        expect(combinedText, contains('40 minut'));
        expect(combinedText, contains('Tabela nr 1'));
        expect(combinedText, contains('Marszałka Województwa'));
        expect(combinedText, contains('Egzamin Wewnętrzny OSK'));
      });
    },
  );
}
