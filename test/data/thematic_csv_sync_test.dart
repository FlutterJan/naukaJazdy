import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';

String _normalizeInlineWhitespace(String value) =>
    value.replaceAll(RegExp(r'\s*[\r\n]+\s*'), ' ').trim();

void main() {
  group('Synchronizacja 22 działów tematycznych z DANE1.csv (PROMPT 80 + PROMPT 10)', () {
    late String mainCsvContent;
    late List<String> archivedThematicCsvContents;
    late QuestionRepository repository;

    setUpAll(() async {
      final mainFile = File('assets/DANE1.csv');
      expect(mainFile.existsSync(), isTrue);
      mainCsvContent = mainFile.readAsStringSync();

      archivedThematicCsvContents = <String>[];
      final archiveDir = Directory('tool/archive_pogrupowaneBazy');
      if (archiveDir.existsSync()) {
        for (var i = 1; i <= QuestionRepository.thematicCategoryCount; i++) {
          final file = File('tool/archive_pogrupowaneBazy/$i.csv');
          expect(file.existsSync(), isTrue, reason: 'Brak pliku $i.csv');
          archivedThematicCsvContents.add(file.readAsStringSync());
        }
      }

      repository = QuestionRepository.detached();
      await repository.initializeFromCsvStrings(
        mainCsv: mainCsvContent,
      );
    });

    test('suma pytań we wszystkich 22 działach jest w 100% spójna z DANE1.csv', () {
      expect(repository.totalQuestionsCount, 3549);
      expect(repository.allQuestions.length, 3549);

      final Set<int> mainIds =
          repository.allQuestions.map((QuestionModel q) => q.id).toSet();
      final Set<int> thematicIds = <int>{};
      var thematicSum = 0;

      for (var categoryIndex = 0;
          categoryIndex < QuestionRepository.thematicCategoryCount;
          categoryIndex++) {
        final categoryQuestions =
            repository.getAllQuestionsForThematicCategory(categoryIndex);
        expect(
          categoryQuestions,
          isNotEmpty,
          reason: 'Dział ${categoryIndex + 1} nie może być pusty',
        );

        thematicSum += categoryQuestions.length;
        for (final q in categoryQuestions) {
          expect(
            thematicIds.add(q.id),
            isTrue,
            reason: 'Duplikat ID=${q.id} w działach tematycznych',
          );
          expect(
            q.thematicCategory,
            dashboardThematicCategories[categoryIndex],
            reason: 'Pytanie ID=${q.id} w ${categoryIndex + 1}.csv ma złą kategorię',
          );
        }
      }

      expect(thematicSum, repository.totalQuestionsCount);
      expect(thematicIds, equals(mainIds));
    });

    test('każde pytanie w zarchiwizowanych 1..22.csv ma identyczne dane i Podpowiedz jak w DANE1.csv', () {
      if (archivedThematicCsvContents.isEmpty) return;
      final Map<int, QuestionModel> mainById = <int, QuestionModel>{
        for (final q in repository.allQuestions) q.id: q,
      };

      for (var categoryIndex = 0;
          categoryIndex < archivedThematicCsvContents.length;
          categoryIndex++) {
        final rows = QuestionRepository.parseCsvRows(
          archivedThematicCsvContents[categoryIndex],
        );
        for (var r = 1; r < rows.length; r++) {
          final thematicQ = QuestionRepository.buildNormalizedQuestion(rows[r]);
          final mainQ = mainById[thematicQ.id];
          expect(mainQ, isNotNull, reason: 'Brak ID=${thematicQ.id} w DANE1.csv');

          for (final lang in const <String>['pl', 'en', 'de', 'uk']) {
            expect(
              _normalizeInlineWhitespace(thematicQ.questionText[lang] ?? ''),
              _normalizeInlineWhitespace(mainQ!.questionText[lang] ?? ''),
            );
            expect(
              thematicQ.answers[lang]?.map(_normalizeInlineWhitespace).toList(),
              mainQ.answers[lang]?.map(_normalizeInlineWhitespace).toList(),
            );
          }
          expect(
            thematicQ.correctAnswer.trim(),
            mainQ!.correctAnswer.trim(),
          );
          expect(
            _normalizeInlineWhitespace(thematicQ.explanationPl),
            _normalizeInlineWhitespace(mainQ.explanationPl),
          );
          expect(
            thematicQ.thematicCategory,
            mainQ.thematicCategory,
          );
        }
      }
    });

    test('żadne pytanie o wypadek lub światła nie znajduje się omyłkowo w dziale Pierwszeństwo przejazdu', () {
      final priorityIndex =
          dashboardThematicCategories.indexOf('Pierwszeństwo przejazdu');
      expect(priorityIndex, 7);

      final priorityQuestions =
          repository.getAllQuestionsForThematicCategory(priorityIndex);
      expect(priorityQuestions, isNotEmpty);

      final forbiddenTopicPattern = RegExp(
        r'\b(wypadek|wypadku|wypadkiem|katastrof|krwotok|resuscytacj|'
        r'światła mijania|świateł mijania|światła drogowe|świateł drogowych|'
        r'światła przeciwmgłowe|świateł przeciwmgłowych|'
        r'światła do jazdy dziennej|świateł do jazdy dziennej|'
        r'światła pozycyjne|świateł pozycyjnych|światła postojowe)\b',
        caseSensitive: false,
      );

      final misplaced = <String>[];
      for (final q in priorityQuestions) {
        final pl = q.questionText['pl'] ?? '';
        if (forbiddenTopicPattern.hasMatch(pl)) {
          misplaced.add('ID=${q.id}: $pl');
        }
      }

      expect(
        misplaced,
        isEmpty,
        reason: 'Pytania o wypadek lub światła w dziale Pierwszeństwo przejazdu: $misplaced',
      );
    });

    test('DANE1.csv i zarchiwizowane 22 pliki CSV nie zawierają złamanych wierszy ani pustych wyjaśnień', () {
      final mainPhysicalLines = mainCsvContent
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .toList(growable: false);
      final mainParsedRows = QuestionRepository.parseCsvRows(mainCsvContent);
      expect(mainPhysicalLines.length, mainParsedRows.length);
      for (var r = 1; r < mainParsedRows.length; r++) {
        final row = mainParsedRows[r];
        expect(row.length, 28);
        expect(row[27].toString().trim(), isNotEmpty);
      }

      for (var i = 0; i < archivedThematicCsvContents.length; i++) {
        final content = archivedThematicCsvContents[i];
        final physicalLines = content
            .split('\n')
            .where((line) => line.trim().isNotEmpty)
            .toList(growable: false);
        final parsedRows = QuestionRepository.parseCsvRows(content);

        expect(
          physicalLines.length,
          parsedRows.length,
          reason:
              'Plik ${i + 1}.csv zawiera złamane wieloliniowe wiersze '
              '(linie fizyczne: ${physicalLines.length}, rekordy CSV: ${parsedRows.length})',
        );

        for (var r = 1; r < parsedRows.length; r++) {
          final row = parsedRows[r];
          expect(
            row.length,
            28,
            reason: 'Plik ${i + 1}.csv wiersz ${r + 1} ma ${row.length} kolumn zamiast 28',
          );
          final id = row[1].toString().trim();
          final explanation = row[27].toString().trim();
          expect(
            explanation,
            isNotEmpty,
            reason: 'Plik ${i + 1}.csv ID=$id ma puste wyjaśnienie Podpowiedz',
          );
        }
      }
    });
  });
}
