import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';

void main() {
  group('100% pokrycie 4 języków (PL, EN, DE, UA) w bazie pytań (PROMPT 81)', () {
    late QuestionRepository repository;

    setUpAll(() async {
      final mainFile = File('assets/DANE1.csv');
      expect(mainFile.existsSync(), isTrue, reason: 'Brak pliku assets/DANE1.csv');
      final mainCsv = mainFile.readAsStringSync();

      final thematicCsvs = <String>[];
      for (var i = 1; i <= QuestionRepository.thematicCategoryCount; i++) {
        final file = File('assets/pogrupowaneBazy/$i.csv');
        expect(file.existsSync(), isTrue, reason: 'Brak pliku $i.csv');
        thematicCsvs.add(file.readAsStringSync());
      }

      repository = QuestionRepository.detached();
      await repository.initializeFromCsvStrings(
        mainCsv: mainCsv,
        thematicCsvs: thematicCsvs,
      );
    });

    test('wszystkie 3549 pytań mają kompletne tłumaczenia PL, EN, DE, UA (missingEn == 0, missingDe == 0, missingUa == 0)', () {
      expect(repository.totalQuestionsCount, 3549);
      expect(repository.allQuestions.length, 3549);

      var missingPl = 0;
      var missingEn = 0;
      var missingDe = 0;
      var missingUa = 0;

      for (final QuestionModel q in repository.allQuestions) {
        final plQ = (q.questionText['pl'] ?? '').trim();
        final enQ = (q.questionText['en'] ?? '').trim();
        final deQ = (q.questionText['de'] ?? '').trim();
        final uaQ = (q.questionText['uk'] ?? '').trim();

        final isYesNo =
            q.correctAnswer == 'Tak' || q.correctAnswer == 'Nie';

        bool hasCompleteAnswers(String lang) {
          if (isYesNo) return true;
          final list = q.answers[lang] ?? const <String>[];
          return list.length == 3 && list.every((a) => a.trim().isNotEmpty);
        }

        if (plQ.isEmpty || !hasCompleteAnswers('pl')) {
          missingPl++;
        }
        if (enQ.isEmpty || !hasCompleteAnswers('en')) {
          missingEn++;
        }
        if (deQ.isEmpty || !hasCompleteAnswers('de')) {
          missingDe++;
        }
        if (uaQ.isEmpty || !hasCompleteAnswers('uk')) {
          missingUa++;
        }
      }

      expect(missingPl, 0, reason: 'Brakujące tłumaczenia PL');
      expect(missingEn, 0, reason: 'Brakujące tłumaczenia EN');
      expect(missingDe, 0, reason: 'Brakujące tłumaczenia DE');
      expect(missingUa, 0, reason: 'Brakujące tłumaczenia UA');
    });

    test('pliki działowe assets/pogrupowaneBazy/1..22.csv mają 100% pokrycia UA', () {
      var missingThematicUa = 0;
      for (var categoryIndex = 0;
          categoryIndex < QuestionRepository.thematicCategoryCount;
          categoryIndex++) {
        final questions =
            repository.getAllQuestionsForThematicCategory(categoryIndex);
        expect(questions, isNotEmpty);

        for (final q in questions) {
          final uaQ = (q.questionText['uk'] ?? '').trim();
          final isYesNo =
              q.correctAnswer == 'Tak' || q.correctAnswer == 'Nie';
          final uaAnswers = q.answers['uk'] ?? const <String>[];
          final hasUaAnswers = isYesNo ||
              (uaAnswers.length == 3 &&
                  uaAnswers.every((a) => a.trim().isNotEmpty));

          if (uaQ.isEmpty || !hasUaAnswers) {
            missingThematicUa++;
          }
        }
      }

      expect(missingThematicUa, 0);
    });
  });
}
