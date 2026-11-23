import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

void main() {
  group(
      'CI/CD Guard — Audytor Głębokości i Zgodności Prawnej Kursu OSK (2026)',
      () {
    late Set<String> validSignCodes;

    setUpAll(() async {
      final File signsFile = File('assets/road_signs_pl.json');
      expect(
        signsFile.existsSync(),
        isTrue,
        reason: 'Plik assets/road_signs_pl.json musi istnieć w projekcie',
      );
      final Object? decoded = jsonDecode(await signsFile.readAsString());
      final List<dynamic> signsList = decoded is List<dynamic>
          ? decoded
          : ((decoded as Map<String, dynamic>)['signs'] as List<dynamic>? ??
              const <dynamic>[]);
      validSignCodes = signsList
          .whereType<Map<String, dynamic>>()
          .map((Map<String, dynamic> s) => (s['code'] as String?) ?? '')
          .where((String code) => code.isNotEmpty)
          .toSet();
      expect(validSignCodes, isNotEmpty);
    });

    test(
        '1. Katalog zawiera dokładnie 22 moduły (1..22) o łącznym wymiarze 30h lekcyjnych',
        () {
      const List<OskModule> modules = OskCourseCurriculumCatalog.allModules;
      expect(modules.length, 22);

      int totalHours = 0;
      final Set<String> moduleIds = <String>{};
      for (int i = 0; i < modules.length; i++) {
        final OskModule module = modules[i];
        expect(
          module.moduleNumber,
          i + 1,
          reason: 'Moduł na indeksie $i powinien mieć numer ${i + 1}',
        );
        expect(
          moduleIds.add(module.id),
          isTrue,
          reason: 'Zduplikowane ID modułu: ${module.id}',
        );
        expect(module.legalHoursCount, greaterThan(0));
        totalHours += module.legalHoursCount;
      }

      expect(totalHours, 30);
      expect(
        OskCourseCurriculumCatalog.fullCategoryBCurriculum.isLegallyCompliant,
        isTrue,
      );
    });

    test(
        '2. Łączna liczba slajdów >= 220, a każdy moduł ma minimum 10 slajdów',
        () {
      const List<OskModule> modules = OskCourseCurriculumCatalog.allModules;
      int totalSlides = 0;

      for (final OskModule module in modules) {
        expect(
          module.slides.length,
          greaterThanOrEqualTo(10),
          reason:
              'Moduł ${module.moduleNumber} (${module.id}) ma tylko ${module.slides.length} slajdów (min. 10)',
        );
        totalSlides += module.slides.length;
      }

      expect(
        totalSlides,
        greaterThanOrEqualTo(220),
        reason: 'Łączna liczba slajdów to $totalSlides (wymagane >= 220)',
      );
    });

    test(
        '3. Każdy slajd ma komplet pól dydaktycznych, >= 3 akapity i poprawne kody znaków SVG/JSON',
        () {
      const List<OskModule> modules = OskCourseCurriculumCatalog.allModules;
      final Set<String> allSlideIds = <String>{};
      final List<String> violations = <String>[];

      for (final OskModule module in modules) {
        for (final OskLessonSlide slide in module.slides) {
          if (slide.id.trim().isEmpty) {
            violations.add('${module.id}: puste id slajdu');
          } else if (!allSlideIds.add(slide.id)) {
            violations.add('${slide.id}: zduplikowane ID slajdu');
          }
          if (slide.titlePl.trim().isEmpty) {
            violations.add('${slide.id}: puste titlePl');
          }
          if ((slide.legalBasisPl?.trim() ?? '').isEmpty) {
            violations.add('${slide.id}: puste legalBasisPl');
          }
          if ((slide.mnemonicTipPl?.trim() ?? '').isEmpty) {
            violations.add('${slide.id}: puste mnemonicTipPl');
          }
          if ((slide.practicalExamplePl?.trim() ?? '').isEmpty) {
            violations.add('${slide.id}: puste practicalExamplePl');
          }
          if (slide.keyRuleHighlightPl.trim().isEmpty) {
            violations.add('${slide.id}: puste keyRuleHighlightPl');
          }
          if (slide.wordTrapWarningPl.trim().isEmpty) {
            violations.add('${slide.id}: puste wordTrapWarningPl');
          }
          if (slide.bodyParagraphsPl.length < 3) {
            violations.add(
              '${slide.id}: ${slide.bodyParagraphsPl.length} akapitów (min. 3)',
            );
          }
          for (final String paragraph in slide.bodyParagraphsPl) {
            if (paragraph.trim().isEmpty) {
              violations.add('${slide.id}: pusty akapit w bodyParagraphsPl');
            }
          }

          final List<String> missingSignCodes = slide.relatedSignCodes
              .where((String signCode) => !validSignCodes.contains(signCode))
              .toList(growable: false);
          if (missingSignCodes.isNotEmpty) {
            violations.add(
              '${slide.id}: nieistniejące znaki [${missingSignCodes.join(', ')}]',
            );
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Naruszenia wymagań slajdów (${violations.length}):\n${violations.join('\n')}',
      );
    });

    test(
        '4. Minimum 60% slajdów w każdym module ma poprawne mikro-pytanie kontrolne inlineCheck',
        () {
      const List<OskModule> modules = OskCourseCurriculumCatalog.allModules;

      for (final OskModule module in modules) {
        int checksCount = 0;
        for (final OskLessonSlide slide in module.slides) {
          final OskSlideInlineCheck? check = slide.inlineCheck;
          if (check == null) continue;

          checksCount++;
          expect(
            check.questionPl.trim(),
            isNotEmpty,
            reason: 'Puste pytanie inlineCheck w slajdzie ${slide.id}',
          );
          expect(
            check.optionsPl.length,
            greaterThanOrEqualTo(2),
            reason:
                'inlineCheck w slajdzie ${slide.id} musi mieć min. 2 opcje',
          );
          for (final String option in check.optionsPl) {
            expect(
              option.trim(),
              isNotEmpty,
              reason: 'Pusta opcja w inlineCheck slajdu ${slide.id}',
            );
          }
          expect(
            check.correctOptionIndex,
            inInclusiveRange(0, check.optionsPl.length - 1),
            reason:
                'Niepoprawny correctOptionIndex w slajdzie ${slide.id}: ${check.correctOptionIndex}',
          );
          expect(
            check.explanationPl.trim(),
            isNotEmpty,
            reason: 'Puste wyjaśnienie inlineCheck w slajdzie ${slide.id}',
          );
        }

        final double ratio = checksCount / module.slides.length;
        expect(
          ratio,
          greaterThanOrEqualTo(0.60),
          reason:
              'Moduł ${module.moduleNumber} (${module.id}) ma tylko ${(ratio * 100).toStringAsFixed(1)}% slajdów z inlineCheck (wymagane >= 60%)',
        );
      }
    });

    test(
        '5. Zakaz przestarzałych lub błędnych informacji prawnych (stan prawny PoRD 2026)',
        () {
      const List<OskModule> modules = OskCourseCurriculumCatalog.allModules;

      final RegExp night60CurrentClaim = RegExp(
        r'(?:w\s+nocy|23[:.]?00\s*[–-]\s*5[:.]?00|nocny\s+limit)[^.\n]{0,80}(?:obowi[aą]zuje|wynosi|limit\s+to|dopuszczalna[^.\n]{0,20}to)\s*60\s*km/h',
        caseSensitive: false,
      );
      final RegExp child12YearsLimitClaim = RegExp(
        r'(?:fotelik[ua]?|dzieck[ao]|podstawk[aeęi])[^.\n]{0,80}(?:do\s+12\.?\s*lat|limit\s+wieku\s+12\s*lat|obowi[aą]zek\s+do\s+12\s*lat)',
        caseSensitive: false,
      );
      final RegExp b25MotorcycleProhibitionClaim = RegExp(
        r'B-25[^.\n]{0,90}zakazuje\s+wyprzedzania\s+(?:wszystkich\s+pojazd[oó]w|motocykl[ai]|jedno[sś]lad[oó]w)',
        caseSensitive: false,
      );
      final RegExp bus140HighwayClaim = RegExp(
        r'(?:zwyk[lł]y\s+)?autobus[^.\n]{0,70}(?:na\s+autostradzie|autostrada)[^.\n]{0,50}(?:ma|jedzie|mo[zż]e|limit|wynosi|dopuszczaln[aąe])[^.\n]{0,25}140\s*km/h',
        caseSensitive: false,
      );

      for (final OskModule module in modules) {
        for (final OskLessonSlide slide in module.slides) {
          final List<String> segments = _extractAuditableSegments(slide);

          for (final String segment in segments) {
            final String lower = segment.toLowerCase();
            final bool isNegationOrHistoricalContext =
                lower.contains('zniesion') ||
                    lower.contains('nieaktualn') ||
                    lower.contains('mit') ||
                    lower.contains('błęd') ||
                    lower.contains('pułapk') ||
                    lower.contains('dawniej') ||
                    lower.contains('zamiast') ||
                    lower.contains('nie zakazuje') ||
                    lower.contains('nie dotyczy') ||
                    lower.contains('nie obowiązuje') ||
                    lower.contains('wyjątek') ||
                    lower.contains('niezależnie od wieku') ||
                    lower.contains('bez limitu wieku');

            if (!isNegationOrHistoricalContext) {
              expect(
                night60CurrentClaim.hasMatch(segment),
                isFalse,
                reason:
                    'Slajd ${slide.id} zawiera przestarzały limit 60 km/h w nocy: "$segment"',
              );
              expect(
                child12YearsLimitClaim.hasMatch(segment),
                isFalse,
                reason:
                    'Slajd ${slide.id} zawiera nieaktualny limit wieku 12 lat dla fotelika: "$segment"',
              );
              expect(
                b25MotorcycleProhibitionClaim.hasMatch(segment),
                isFalse,
                reason:
                    'Slajd ${slide.id} błędnie twierdzi, że B-25 zakazuje wyprzedzania motocykla jednośladowego: "$segment"',
              );
              expect(
                bus140HighwayClaim.hasMatch(segment),
                isFalse,
                reason:
                    'Slajd ${slide.id} błędnie przypisuje zwykłemu autobusowi 140 km/h na autostradzie: "$segment"',
              );
            }

            // Twarde sprawdzenie błędnych odpowiedzi w inlineCheck:
            final OskSlideInlineCheck? check = slide.inlineCheck;
            if (check != null) {
              final String correctOption =
                  check.optionsPl[check.correctOptionIndex].toLowerCase();
              expect(
                correctOption.contains('60 km/h') &&
                    check.questionPl.toLowerCase().contains('noc'),
                isFalse,
                reason:
                    'Slajd ${slide.id} ma błędną poprawną odpowiedź 60 km/h w nocy w inlineCheck',
              );
              expect(
                correctOption.contains('12 lat') &&
                    (check.questionPl.toLowerCase().contains('fotelik') ||
                        check.questionPl.toLowerCase().contains('dzieck')),
                isFalse,
                reason:
                    'Slajd ${slide.id} ma błędną poprawną odpowiedź 12 lat dla fotelika w inlineCheck',
              );
              expect(
                correctOption.contains('140 km/h') &&
                    check.questionPl.toLowerCase().contains('autobus'),
                isFalse,
                reason:
                    'Slajd ${slide.id} ma błędną poprawną odpowiedź 140 km/h dla autobusu w inlineCheck',
              );
            }
          }
        }
      }
    });
  });
}

List<String> _extractAuditableSegments(OskLessonSlide slide) {
  final List<String> segments = <String>[
    slide.titlePl,
    ...slide.bodyParagraphsPl,
    slide.keyRuleHighlightPl,
    slide.wordTrapWarningPl,
    if (slide.legalBasisPl != null) slide.legalBasisPl!,
    if (slide.mnemonicTipPl != null) slide.mnemonicTipPl!,
    if (slide.practicalExamplePl != null) slide.practicalExamplePl!,
    for (final OskSlideComparisonRow row in slide.comparisonRows) ...<String>[
      row.leftLabelPl,
      row.rightLabelPl,
    ],
    if (slide.inlineCheck != null) ...<String>[
      slide.inlineCheck!.questionPl,
      slide.inlineCheck!.explanationPl,
    ],
  ];
  return segments;
}
