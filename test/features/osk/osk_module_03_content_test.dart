import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 03 (2h) — Kierujący ruchem (Policjant) i Sygnalizacja świetlna S-1..S-7',
    () {
      final OskModule module03 = OskModulesBlock1RulesSigns.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 3,
      );

      test('metadata matches 2h Block 1 specification with 11 slides', () {
        expect(module03.id, 'osk_module_03');
        expect(module03.legalHoursCount, 2);
        expect(module03.block, OskModuleBlock.rulesAndSigns);
        expect(module03.slides.length, 11);
      });

      test('all 11 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module03.slides.length; i++) {
          final OskLessonSlide slide = module03.slides[i];
          final String expectedId =
              'osk_m03_s${(i + 1).toString().padLeft(2, '0')}';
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

      test('diagrams, comparison tables and sign codes match Prompt 09', () {
        final OskLessonSlide s02 = module03.slides[1];
        expect(s02.visualDiagramId, 'police_gestures_6');
        expect(s02.comparisonRows, isNotEmpty);

        final OskLessonSlide s05 = module03.slides[4];
        expect(s05.relatedSignCodes, containsAll(<String>['S-2', 'P-14', 'B-23']));
        expect(s05.comparisonRows, isNotEmpty);

        final OskLessonSlide s06 = module03.slides[5];
        expect(s06.relatedSignCodes, contains('S-3'));

        final OskLessonSlide s07 = module03.slides[6];
        expect(s07.comparisonRows.length, greaterThanOrEqualTo(3));
        expect(s07.relatedSignCodes, containsAll(<String>['S-1', 'S-2', 'S-3']));

        final OskLessonSlide s08 = module03.slides[7];
        expect(s08.relatedSignCodes, containsAll(<String>['S-4', 'S-7']));

        final OskLessonSlide s09 = module03.slides[8];
        expect(s09.relatedSignCodes, containsAll(<String>['S-5', 'S-6']));

        final OskLessonSlide s10 = module03.slides[9];
        expect(s10.relatedSignCodes, contains('SB'));

        final OskLessonSlide s11 = module03.slides[10];
        expect(s11.visualDiagramId, 'road_hierarchy_pyramid');
        expect(s11.relatedSignCodes, containsAll(<String>['D-1', 'A-7', 'B-20']));
      });
    },
  );
}
