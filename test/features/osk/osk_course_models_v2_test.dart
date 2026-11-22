import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

void main() {
  group('OskSlideComparisonRow', () {
    test('supports copyWith, json round-trip, and value equality', () {
      const OskSlideComparisonRow row = OskSlideComparisonRow(
        leftLabelPl: 'B-35 (zakaz postoju > 1 min)',
        rightLabelPl: 'B-36 (zakaz nawet 1s zatrzymania)',
        leftGood: true,
        rightGood: false,
      );

      final OskSlideComparisonRow restored =
          OskSlideComparisonRow.fromJson(row.toJson());
      expect(restored, equals(row));
      expect(restored.hashCode, equals(row.hashCode));

      final OskSlideComparisonRow modified = row.copyWith(rightGood: true);
      expect(modified, isNot(equals(row)));
      expect(modified.rightGood, isTrue);
      expect(modified.leftLabelPl, equals(row.leftLabelPl));
    });
  });

  group('OskSlideInlineCheck', () {
    test('supports copyWith, json round-trip, and clamps index safely', () {
      const OskSlideInlineCheck check = OskSlideInlineCheck(
        questionPl:
            'Czy na skrzyżowaniu o ruchu okrężnym ze znakiem C-12 i A-7 musisz włączyć kierunkowskaz przy wjeździe na rondo?',
        optionsPl: <String>[
          'Nie — wjazd na rondo nie jest zmianą kierunku jazdy',
          'Tak — zawsze lewy kierunkowskaz przed wjazdem',
        ],
        correctOptionIndex: 0,
        explanationPl:
            'Kierunkowskaz (prawy) włączamy przy zjeździe z ronda lub przy zmianie pasa ruchu na rondzie wielopasmowym.',
      );

      final OskSlideInlineCheck restored =
          OskSlideInlineCheck.fromJson(check.toJson());
      expect(restored, equals(check));
      expect(restored.hashCode, equals(check.hashCode));

      final OskSlideInlineCheck clamped = OskSlideInlineCheck.fromJson(
        <String, dynamic>{
          ...check.toJson(),
          'correctOptionIndex': 99,
        },
      );
      expect(clamped.correctOptionIndex, equals(1));

      final OskSlideInlineCheck updated = check.copyWith(correctOptionIndex: 1);
      expect(updated, isNot(equals(check)));
      expect(updated.correctOptionIndex, equals(1));
    });
  });

  group('OskLessonSlide V2', () {
    test('remains backwards-compatible with legacy JSON without V2 fields', () {
      final Map<String, dynamic> legacyJson = <String, dynamic>{
        'id': 'osk_m01_s01',
        'titlePl': 'Hierarchia norm na drodze',
        'bodyParagraphsPl': <String>['Akapit 1', 'Akapit 2'],
        'keyRuleHighlightPl': 'Policjant > Sygnalizacja > Znaki > Zasady ogólne',
        'relatedSignCodes': <String>['A-7', 'D-1'],
        'wordTrapWarningPl': 'Uwaga na strzałkę S-2.',
        'minimumReadSeconds': 45,
      };

      final OskLessonSlide slide = OskLessonSlide.fromJson(legacyJson);
      expect(slide.id, equals('osk_m01_s01'));
      expect(slide.legalBasisPl, isNull);
      expect(slide.mnemonicTipPl, isNull);
      expect(slide.practicalExamplePl, isNull);
      expect(slide.visualDiagramId, isNull);
      expect(slide.comparisonRows, isEmpty);
      expect(slide.inlineCheck, isNull);
    });

    test('serializes and deserializes all V2 didactic fields with equality',
        () {
      const OskLessonSlide slide = OskLessonSlide(
        id: 'osk_m06_s03',
        titlePl: 'Zakaz postoju (B-35) vs Zakaz zatrzymywania (B-36)',
        bodyParagraphsPl: <String>[
          'Znak B-35 zabrania postoju pojazdu trwającego dłużej niż 1 minutę.',
          'Znak B-36 zabrania nawet krótkotrwałego zatrzymania niewynikającego z warunków ruchu.',
        ],
        keyRuleHighlightPl:
            'Pod B-35 możesz wysadzić pasażera w czasie do 1 minuty; pod B-36 nie wolno stanąć nawet na sekundę.',
        relatedSignCodes: <String>['B-35', 'B-36', 'T-25a'],
        wordTrapWarningPl:
            'Zatrzymanie przed czerwonym światłem pod znakiem B-36 jest dozwolone (wynika z przepisów ruchu).',
        minimumReadSeconds: 40,
        legalBasisPl:
            'Art. 46–49 Ustawy Prawo o ruchu drogowym oraz § 28 Rozporządzenia ZSD',
        mnemonicTipPl:
            'B-35 = JEDNA kreska = zakaz postoju (długiego). B-36 = DWIE kreski (X) = zakaz WSZYSTKIEGO (nawet na 1 sekundę)!',
        practicalExamplePl:
            'Na trasie WORD egzaminator prosi o zatrzymanie w wyznaczonym miejscu — sprawdź najpierw, czy nie stoisz w zasięgu B-36.',
        visualDiagramId: 'prohibition_cancellation_rules',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'B-35: postój do 1 min (np. wysadzenie pasażera)',
            rightLabelPl: 'B-36: zatrzymanie niewynikające z ruchu',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy pod znakiem B-35 wolno zatrzymać samochód na 30 sekund, aby wysadzić pasażera?',
          optionsPl: <String>[
            'Tak — zatrzymanie do 1 minuty jest dozwolone',
            'Nie — zakaz obejmuje każde zatrzymanie',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Znak B-35 zakazuje wyłącznie postoju (unieruchomienia pojazdu ponad 1 minutę).',
        ),
      );

      final Map<String, dynamic> json = slide.toJson();
      final OskLessonSlide restored = OskLessonSlide.fromJson(json);

      expect(restored, equals(slide));
      expect(restored.hashCode, equals(slide.hashCode));
      expect(restored.legalBasisPl, equals(slide.legalBasisPl));
      expect(restored.mnemonicTipPl, equals(slide.mnemonicTipPl));
      expect(restored.practicalExamplePl, equals(slide.practicalExamplePl));
      expect(restored.visualDiagramId, equals(slide.visualDiagramId));
      expect(restored.comparisonRows, hasLength(1));
      expect(restored.inlineCheck, isNotNull);

      final OskLessonSlide copy = slide.copyWith(
        visualDiagramId: 'parking_distances_10_15_1_5',
      );
      expect(copy, isNot(equals(slide)));
      expect(copy.visualDiagramId, equals('parking_distances_10_15_1_5'));
    });
  });

  group('OskModule V2 (OskModuleBlock)', () {
    test('defaults block to rulesAndSigns for legacy JSON and unknown values',
        () {
      final OskModule fromLegacy = OskModule.fromJson(const <String, dynamic>{
        'moduleNumber': 1,
        'id': 'osk_module_01',
        'titlePl': 'Podstawowe pojęcia',
        'subtitlePl': 'Art. 2 PoRD',
        'legalHoursCount': 2,
      });
      expect(fromLegacy.block, equals(OskModuleBlock.rulesAndSigns));

      final OskModule fromUnknown = OskModule.fromJson(const <String, dynamic>{
        'moduleNumber': 2,
        'id': 'osk_module_02',
        'titlePl': 'Znaki',
        'subtitlePl': 'ZSD',
        'legalHoursCount': 1,
        'block': 'non_existent_block',
      });
      expect(fromUnknown.block, equals(OskModuleBlock.rulesAndSigns));
    });

    test('persists every OskModuleBlock value across JSON, copyWith, and ==',
        () {
      for (final OskModuleBlock block in OskModuleBlock.values) {
        final OskModule module = OskModule(
          moduleNumber: 12,
          id: 'osk_module_12',
          titlePl: 'Manewry na drodze',
          subtitlePl: 'Wyprzedzanie i suwak',
          legalHoursCount: 2,
          block: block,
        );

        final OskModule restored = OskModule.fromJson(module.toJson());
        expect(restored, equals(module));
        expect(restored.hashCode, equals(module.hashCode));
        expect(restored.block, equals(block));
      }

      const OskModule base = OskModule(
        moduleNumber: 21,
        id: 'osk_module_21',
        titlePl: 'Pierwsza pomoc',
        subtitlePl: 'ERC 2026',
        legalHoursCount: 2,
        block: OskModuleBlock.rescueAndLaw,
      );
      final OskModule moved = base.copyWith(
        block: OskModuleBlock.vehicleAndTech,
      );
      expect(moved, isNot(equals(base)));
      expect(moved.block, equals(OskModuleBlock.vehicleAndTech));
    });
  });
}
