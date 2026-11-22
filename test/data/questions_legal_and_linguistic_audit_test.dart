import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';

void main() {
  group(
    'Strażnik Jakości Merytorycznej CI/CD — 3549 pytań, 22 działy CSV i 359 znaków (PROMPT 97)',
    () {
      late QuestionRepository repository;
      late List<RoadSignModel> roadSigns;

      setUpAll(() async {
        final File mainFile = File('assets/DANE1.csv');
        expect(
          mainFile.existsSync(),
          isTrue,
          reason: 'Brak pliku głównego bazy pytań: assets/DANE1.csv',
        );
        final String mainCsv = mainFile.readAsStringSync();

        final List<String> thematicCsvs = <String>[];
        for (var i = 1; i <= QuestionRepository.thematicCategoryCount; i++) {
          final File thematicFile = File('assets/pogrupowaneBazy/$i.csv');
          expect(
            thematicFile.existsSync(),
            isTrue,
            reason: 'Brak pliku działowego: assets/pogrupowaneBazy/$i.csv',
          );
          thematicCsvs.add(thematicFile.readAsStringSync());
        }

        repository = QuestionRepository.detached();
        await repository.initializeFromCsvStrings(
          mainCsv: mainCsv,
          thematicCsvs: thematicCsvs,
        );

        final File signsFile = File('assets/road_signs_pl.json');
        expect(
          signsFile.existsSync(),
          isTrue,
          reason: 'Brak pliku bazy znaków drogowych: assets/road_signs_pl.json',
        );
        final Map<String, dynamic> decodedSigns =
            jsonDecode(signsFile.readAsStringSync()) as Map<String, dynamic>;
        final List<dynamic> rawSigns = decodedSigns['signs'] as List<dynamic>;
        roadSigns = rawSigns
            .map((dynamic item) =>
                RoadSignModel.fromJson(item as Map<String, dynamic>))
            .toList(growable: false);
      });

      test(
        '1–5. Wszystkie 3549 pytań w QuestionRepository spełniają rygor spójności, języka, długości i PoRD 2026',
        () {
          expect(repository.totalQuestionsCount, 3549);
          expect(repository.allQuestions.length, 3549);

          final RegExp startsWithYes =
              RegExp(r'^\s*tak\b', caseSensitive: false);
          final RegExp startsWithNo =
              RegExp(r'^\s*nie\b', caseSensitive: false);

          // Wzorce znanych halucynacji prawnych PoRD 2026:
          final RegExp bus140Hallucination = RegExp(
            r'autobus\w*[^.\n]{0,60}140\s*km/h|140\s*km/h[^.\n]{0,60}autobus',
            caseSensitive: false,
          );
          final RegExp b25MotorcycleHallucination = RegExp(
            r'B-25[^.\n]{0,80}zakazuje\s+wyprzedzania\s+(wszystkich\s+)?(pojazd[oó]w\s+w\s+tym\s+)?motocykl\w*\s+jedno[sś]ladow',
            caseSensitive: false,
          );
          final RegExp night60BuiltUpHallucination = RegExp(
            r'w\s+obszarze\s+zabudowanym[^.\n]{0,60}(w\s+nocy|23:00|godz\.?\s*23)[^.\n]{0,50}60\s*km/h',
            caseSensitive: false,
          );

          final List<String> violations = <String>[];

          for (final QuestionModel q in repository.allQuestions) {
            final int id = q.id;
            final String ans = q.correctAnswer.trim();
            final String explanation = q.explanationPl.trim();

            // 1. Spójność Tak/Nie między poprawną odpowiedzią a pierwszym słowem wyjaśnienia.
            if (ans == 'Tak' && startsWithNo.hasMatch(explanation)) {
              violations.add(
                'ID=$id [Sprzeczność Tak/Nie]: poprawna odp="Tak", a wyjaśnienie zaczyna się od "Nie" ("$explanation").',
              );
            } else if (ans == 'Nie' && startsWithYes.hasMatch(explanation)) {
              violations.add(
                'ID=$id [Sprzeczność Tak/Nie]: poprawna odp="Nie", a wyjaśnienie zaczyna się od "Tak" ("$explanation").',
              );
            }

            // 2. Puste lub zbyt krótkie wyjaśnienie (< 25 znaków).
            if (explanation.length < 25) {
              violations.add(
                'ID=$id [Krótkie wyjaśnienie]: długość=${explanation.length} < 25 ("$explanation").',
              );
            }

            // 3. Puste tłumaczenie treści pytania w którymkolwiek z 4 języków (PL, EN, DE, UA).
            for (final String lang in const <String>['pl', 'en', 'de', 'uk']) {
              final String text = (q.questionText[lang] ?? '').trim();
              if (text.isEmpty) {
                violations.add(
                  'ID=$id [Puste pytanie]: brak treści pytania dla języka "${lang.toUpperCase()}".',
                );
              }
            }

            // 4. Pytanie specjalistyczne (A/B/C) — niepuste odpowiedzi A, B, C w PL, EN, DE, UA.
            final bool isSpecialist = ans == 'A' || ans == 'B' || ans == 'C';
            if (isSpecialist) {
              for (final String lang
                  in const <String>['pl', 'en', 'de', 'uk']) {
                final List<String> options =
                    q.answers[lang] ?? const <String>[];
                if (options.length != 3) {
                  violations.add(
                    'ID=$id [Brak opcji A/B/C]: język "${lang.toUpperCase()}" ma ${options.length} opcji zamiast 3.',
                  );
                } else {
                  const List<String> letters = <String>['A', 'B', 'C'];
                  for (var idx = 0; idx < 3; idx++) {
                    if (options[idx].trim().isEmpty) {
                      violations.add(
                        'ID=$id [Pusta opcja ${letters[idx]}]: język "${lang.toUpperCase()}" ma pustą odpowiedź ${letters[idx]}.',
                      );
                    }
                  }
                }
              }
            } else if (ans != 'Tak' && ans != 'Nie') {
              violations.add(
                'ID=$id [Nieznana odpowiedź]: correctAnswer="$ans".',
              );
            }

            // 5. Znane halucynacje prawne w wyjaśnieniu.
            if (bus140Hallucination.hasMatch(explanation)) {
              violations.add(
                'ID=$id [Halucynacja prawna]: limit 140 km/h przypisany do autobusu ("$explanation").',
              );
            }
            if (b25MotorcycleHallucination.hasMatch(explanation)) {
              violations.add(
                'ID=$id [Halucynacja prawna]: znak B-25 rzekomo zakazuje wyprzedzania motocykli jednośladowych ("$explanation").',
              );
            }
            if (night60BuiltUpHallucination.hasMatch(explanation)) {
              violations.add(
                'ID=$id [Halucynacja prawna]: nieaktualny limit 60 km/h w nocy w obszarze zabudowanym ("$explanation").',
              );
            }
          }

          expect(
            violations,
            isEmpty,
            reason:
                'Wykryto ${violations.length} naruszeń jakości merytorycznej:\n${violations.take(30).join('\n')}',
          );
        },
      );

      test(
        'Wszystkie 22 działy CSV (assets/pogrupowaneBazy/1..22.csv) są kompletne i spójne z bazą główną',
        () {
          expect(QuestionRepository.thematicCategoryCount, 22);
          final Set<int> mainIds =
              repository.allQuestions.map((QuestionModel q) => q.id).toSet();
          expect(mainIds.length, 3549);

          var totalThematicQuestions = 0;
          final List<String> thematicIssues = <String>[];

          for (var catIdx = 0;
              catIdx < QuestionRepository.thematicCategoryCount;
              catIdx++) {
            final List<QuestionModel> categoryQuestions =
                repository.getAllQuestionsForThematicCategory(catIdx);
            if (categoryQuestions.isEmpty) {
              thematicIssues.add(
                'Dział ${catIdx + 1}.csv jest pusty po wczytaniu przez QuestionRepository.',
              );
              continue;
            }
            totalThematicQuestions += categoryQuestions.length;

            for (final QuestionModel q in categoryQuestions) {
              if (!mainIds.contains(q.id)) {
                thematicIssues.add(
                  'ID=${q.id} z działu ${catIdx + 1}.csv nie występuje w DANE1.csv.',
                );
              }
              for (final String lang
                  in const <String>['pl', 'en', 'de', 'uk']) {
                if ((q.questionText[lang] ?? '').trim().isEmpty) {
                  thematicIssues.add(
                    'ID=${q.id} (dział ${catIdx + 1}.csv): puste pytanie w języku ${lang.toUpperCase()}.',
                  );
                }
              }
            }
          }

          expect(totalThematicQuestions, 3549);
          expect(
            thematicIssues,
            isEmpty,
            reason:
                'Wykryto problemy w 22 działach CSV:\n${thematicIssues.take(30).join('\n')}',
          );
        },
      );

      test(
        '6. Wszystkie 359 znaków w assets/road_signs_pl.json mają plik .svg w assets/signs_svg/ oraz niepuste nazwy PL/EN/DE/UA',
        () {
          expect(roadSigns.length, greaterThanOrEqualTo(359));

          final List<String> signViolations = <String>[];

          for (final RoadSignModel sign in roadSigns) {
            if (sign.code.isEmpty) {
              signViolations.add('Znak bez kodu w assets/road_signs_pl.json.');
              continue;
            }

            if (sign.namePl.isEmpty) {
              signViolations.add('Znak ${sign.code}: pusta nazwa PL.');
            }
            if (sign.nameEn.isEmpty) {
              signViolations.add('Znak ${sign.code}: pusta nazwa EN.');
            }
            if (sign.nameDe.isEmpty) {
              signViolations.add('Znak ${sign.code}: pusta nazwa DE.');
            }
            if (sign.nameUk.isEmpty) {
              signViolations.add('Znak ${sign.code}: pusta nazwa UA.');
            }

            final String svgPath = sign.officialAssetPath;
            if (!svgPath.startsWith('assets/signs_svg/') ||
                !svgPath.endsWith('.svg')) {
              signViolations.add(
                'Znak ${sign.code}: nieprawidłowa ścieżka SVG "$svgPath".',
              );
              continue;
            }

            final File svgFile = File(svgPath);
            if (!svgFile.existsSync()) {
              signViolations.add(
                'Znak ${sign.code}: brak pliku wektorowego "$svgPath".',
              );
              continue;
            }

            final String svgContent = svgFile.readAsStringSync().trim();
            if (svgContent.isEmpty || !svgContent.contains('<svg')) {
              signViolations.add(
                'Znak ${sign.code}: plik "$svgPath" jest pusty lub uszkodzony.',
              );
            }
          }

          expect(
            signViolations,
            isEmpty,
            reason:
                'Wykryto naruszenia w bazie znaków drogowych:\n${signViolations.take(30).join('\n')}',
          );
        },
      );
    },
  );
}
