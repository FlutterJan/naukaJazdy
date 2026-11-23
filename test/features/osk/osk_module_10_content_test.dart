import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block2_priority_maneuvers.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group(
    'Module 10 (2h) — Pierwszeństwo na skrzyżowaniach cz. 2: Łamane, STOP i Ronda',
    () {
      final OskModule module10 =
          OskModulesBlock2PriorityManeuvers.modules.firstWhere(
        (OskModule m) => m.moduleNumber == 10,
      );

      test('metadata matches 2h Block 2 specification with 11 slides', () {
        expect(module10.id, 'osk_module_10');
        expect(module10.legalHoursCount, 2);
        expect(module10.block, OskModuleBlock.maneuversAndSafety);
        expect(module10.slides.length, 11);
      });

      test('all 11 slides have complete didactic fields and inline checks', () {
        final Set<String> seenIds = <String>{};
        int inlineChecksCount = 0;

        for (int i = 0; i < module10.slides.length; i++) {
          final OskLessonSlide slide = module10.slides[i];
          final String expectedId =
              'osk_m10_s${(i + 1).toString().padLeft(2, '0')}';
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

      test('covers T-6a/c, STOP, roundabouts, turbine, tram and diagrams', () {
        final Set<String> allSignCodes = <String>{
          for (final OskLessonSlide slide in module10.slides)
            ...slide.relatedSignCodes,
        };
        final Set<String?> allDiagrams = <String?>{
          for (final OskLessonSlide slide in module10.slides)
            slide.visualDiagramId,
        };

        const List<String> requiredSigns = <String>[
          'D-1',
          'T-6a',
          'A-7',
          'T-6c',
          'B-20',
          'C-12',
          'S-1',
          'F-10',
          'P-8a',
          'P-12',
          'P-13',
        ];
        for (final String code in requiredSigns) {
          expect(
            allSignCodes.contains(code),
            isTrue,
            reason: 'Missing sign code $code in Module 10',
          );
        }

        expect(allDiagrams.contains('broken_priority_t6'), isTrue);
        expect(allDiagrams.contains('roundabout_types'), isTrue);

        expect(module10.slides[0].visualDiagramId, 'broken_priority_t6');
        expect(module10.slides[4].visualDiagramId, 'roundabout_types');
        expect(
          module10.slides[5].keyRuleHighlightPl.toLowerCase(),
          contains('równorzędne'),
        );
        expect(
          module10.slides[6].keyRuleHighlightPl.toLowerCase(),
          contains('turbinowe'),
        );
        expect(
          module10.slides[7].keyRuleHighlightPl.toLowerCase(),
          contains('tramwaj'),
        );
        expect(
          module10.slides[9].keyRuleHighlightPl,
          contains('0 km/h'),
        );
      });
    },
  );
}
