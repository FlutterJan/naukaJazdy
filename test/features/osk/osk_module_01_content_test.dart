import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group('Module 01 (2h) — Podstawowe pojęcia PoRD, drogi, skrzyżowania i hierarchia', () {
    final OskModule module01 = OskModulesBlock1RulesSigns.modules.firstWhere(
      (OskModule m) => m.moduleNumber == 1,
    );

    test('metadata matches 2h Block 1 specification', () {
      expect(module01.id, 'osk_module_01');
      expect(module01.legalHoursCount, 2);
      expect(module01.block, OskModuleBlock.rulesAndSigns);
      expect(module01.slides.length, greaterThanOrEqualTo(10));
    });

    test('all 10 slides have complete didactic fields and valid sign codes', () {
      final Set<String> seenIds = <String>{};
      int inlineChecksCount = 0;

      for (final OskLessonSlide slide in module01.slides) {
        expect(seenIds.add(slide.id), isTrue, reason: 'Duplicate id ${slide.id}');
        expect(slide.titlePl.trim(), isNotEmpty);
        expect(slide.bodyParagraphsPl, isNotEmpty);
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

      expect(inlineChecksCount, greaterThanOrEqualTo(6));
    });

    test('key slides include required visual diagrams and comparison table', () {
      final OskLessonSlide s04 = module01.slides.firstWhere(
        (OskLessonSlide s) => s.id == 'osk_m01_s04',
      );
      expect(s04.comparisonRows, isNotEmpty);
      expect(s04.visualDiagramId, 'prohibition_cancel_intersection');

      final OskLessonSlide s09 = module01.slides.firstWhere(
        (OskLessonSlide s) => s.id == 'osk_m01_s09',
      );
      expect(s09.visualDiagramId, 'road_hierarchy_pyramid');
    });
  });
}
