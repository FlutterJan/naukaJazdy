import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/listyTestow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const int expectedColumnCount = 28;
  const int expectedQuestionCount = 3549;
  const Set<String> allowedCorrectAnswers = <String>{
    'Tak',
    'Nie',
    'A',
    'B',
    'C',
  };

  late String mainCsvRaw;
  late List<String> thematicCsvRaws;
  late List<List<dynamic>> mainParsedRows;
  late QuestionRepository repository;

  setUpAll(() async {
    mainCsvRaw = await rootBundle.loadString(QuestionRepository.mainCsvAssetPath);
    thematicCsvRaws = await Future.wait<String>(
      List<Future<String>>.generate(
        QuestionRepository.thematicCategoryCount,
        (index) => rootBundle.loadString(
          'assets/pogrupowaneBazy/${index + 1}.csv',
        ),
      ),
    );

    mainParsedRows = QuestionRepository.parseCsvRows(mainCsvRaw);

    repository = QuestionRepository.detached();
    await repository.initializeFromCsvStrings(
      mainCsv: mainCsvRaw,
      thematicCsvs: thematicCsvRaws,
    );
  });

  group('Real CSV assets integrity (DANE1.csv & pogrupowaneBazy/1..22.csv)', () {
    test('parses all 3549 rows in DANE1.csv without column errors', () {
      expect(mainParsedRows, hasLength(expectedQuestionCount + 1));
      expect(mainParsedRows.first, hasLength(expectedColumnCount));

      final Set<int> seenIds = <int>{};
      final Set<int> seenLps = <int>{};

      for (int rowIndex = 1; rowIndex < mainParsedRows.length; rowIndex++) {
        final List<dynamic> row = mainParsedRows[rowIndex];
        expect(
          row.length,
          expectedColumnCount,
          reason: 'Wiersz $rowIndex w DANE1.csv powinien mieć 28 kolumn',
        );

        final int? lp = int.tryParse(row[0].toString().trim());
        final int? id = int.tryParse(row[1].toString().trim());
        final String questionPl = row[2].toString().trim();
        final String correctAnswer = row[6].toString().trim();
        final String rawCategory = row[26].toString().trim();

        expect(lp, rowIndex, reason: 'Niezgodne Lp. w wierszu $rowIndex');
        expect(id, isNotNull, reason: 'Brak ID w wierszu $rowIndex');
        expect(id, greaterThan(0));
        expect(questionPl, isNotEmpty, reason: 'Puste pytanie w wierszu $rowIndex');
        expect(
          allowedCorrectAnswers.contains(correctAnswer),
          isTrue,
          reason: 'Nieprawidłowa odpowiedź "$correctAnswer" w wierszu $rowIndex',
        );
        expect(rawCategory, isNotEmpty, reason: 'Brak działu w wierszu $rowIndex');

        expect(seenLps.add(lp!), isTrue, reason: 'Duplikat Lp. $lp');
        expect(seenIds.add(id!), isTrue, reason: 'Duplikat ID $id');
      }

      expect(repository.totalQuestionsCount, expectedQuestionCount);
      expect(repository.allQuestions, hasLength(expectedQuestionCount));
    });

    test('parses all pogrupowaneBazy/1..22.csv files cleanly and matches DANE1.csv',
        () {
      int totalThematicQuestions = 0;

      for (int index = 0;
          index < QuestionRepository.thematicCategoryCount;
          index++) {
        final List<List<dynamic>> rows =
            QuestionRepository.parseCsvRows(thematicCsvRaws[index]);
        expect(
          rows.length,
          greaterThan(1),
          reason: 'Plik ${index + 1}.csv nie zawiera wierszy pytań',
        );
        expect(
          rows.first.length,
          expectedColumnCount,
          reason: 'Nagłówek ${index + 1}.csv powinien mieć 28 kolumn',
        );

        for (int rowIndex = 1; rowIndex < rows.length; rowIndex++) {
          final List<dynamic> row = rows[rowIndex];
          expect(
            row.length,
            expectedColumnCount,
            reason:
                'Wiersz $rowIndex w ${index + 1}.csv powinien mieć 28 kolumn',
          );

          final int? id = int.tryParse(row[1].toString().trim());
          expect(id, isNotNull);
          expect(
            repository.getQuestionById(id!),
            isNotNull,
            reason: 'Pytanie ID $id z ${index + 1}.csv brakuje w DANE1.csv',
          );
        }

        final loadedCategory =
            repository.getAllQuestionsForThematicCategory(index);
        expect(loadedCategory.length, rows.length - 1);
        totalThematicQuestions += loadedCategory.length;
      }

      expect(totalThematicQuestions, expectedQuestionCount);
    });

    test(
        'normalizes "Manewry na drodze" into 22 canonical thematic categories and handles mixed EOLs',
        () async {
      final Set<String> distinctCategories = repository.allQuestions
          .map((q) => q.thematicCategory)
          .toSet();

      expect(distinctCategories, hasLength(QuestionRepository.thematicCategoryCount));
      expect(
        distinctCategories.contains(QuestionRepository.shortManeuversCategory),
        isFalse,
      );
      expect(
        distinctCategories,
        equals(dashboardThematicCategories.toSet()),
      );

      // Dział 10 (indeks 9 -> 10.csv) obejmuje wszystkie 374 pytania z manewrów.
      final List<QuestionModel> maneuversQuestions =
          repository.getAllQuestionsForThematicCategory(9);
      expect(maneuversQuestions, hasLength(374));
      expect(
        maneuversQuestions.every(
          (q) =>
              q.thematicCategory ==
              QuestionRepository.canonicalManeuversCategory,
        ),
        isTrue,
      );

      // Weryfikacja regresyjna dla mieszanych końców linii (\r\n, \n, \r).
      String buildCsvRow({
        required int lp,
        required int id,
        required String category,
      }) {
        final cells = List<String>.filled(expectedColumnCount, '');
        cells[0] = '$lp';
        cells[1] = '$id';
        cells[2] = 'Pytanie testowe $id';
        cells[6] = 'Tak';
        cells[8] = 'B';
        cells[25] = '3';
        cells[26] = category;
        cells[27] = 'Wyjaśnienie $id';
        return cells.join(';');
      }

      final header = List<String>.generate(expectedColumnCount, (i) => 'Col$i')
          .join(';');
      final mixedEolCsv = '$header\r\n'
          '${buildCsvRow(lp: 1, id: 1001, category: 'Manewry na drodze')}\n'
          '${buildCsvRow(lp: 2, id: 1002, category: QuestionRepository.canonicalManeuversCategory)}\r'
          '${buildCsvRow(lp: 3, id: 1003, category: 'Znaki zakazu')}';

      final mixedRepo = QuestionRepository.detached();
      await mixedRepo.initializeFromCsvStrings(
        mainCsv: mixedEolCsv,
        thematicCsvs: List<String>.filled(
          QuestionRepository.thematicCategoryCount,
          header,
        ),
      );

      expect(mixedRepo.totalQuestionsCount, 3);
      expect(
        mixedRepo.getQuestionById(1001)?.thematicCategory,
        QuestionRepository.canonicalManeuversCategory,
      );
      expect(
        mixedRepo.getQuestionById(1002)?.thematicCategory,
        QuestionRepository.canonicalManeuversCategory,
      );
      expect(mixedRepo.getQuestionById(1003)?.thematicCategory, 'Znaki zakazu');
    });

    test('every question reference in lib/listyTestow.dart exists in DANE1.csv',
        () {
      final presets = listy();
      final Map<String, List<List<int>>> tablesByCategory =
          <String, List<List<int>>>{
        'A': presets.tabelaA,
        'B': presets.tabelaB,
        'C': presets.tabelaC,
        'D': presets.tabelaD,
        'T': presets.tabelaT,
      };

      for (final entry in tablesByCategory.entries) {
        final String categoryCode = entry.key;
        final List<List<int>> sets = entry.value;
        expect(sets, hasLength(40), reason: 'Brak 40 arkuszy dla kat. $categoryCode');

        for (int sheetIndex = 0; sheetIndex < sets.length; sheetIndex++) {
          final List<int> rowIndices = sets[sheetIndex];
          expect(
            rowIndices,
            hasLength(WordExamGenerator.totalQuestionsCount),
            reason:
                'Arkusz #$sheetIndex dla kat. $categoryCode nie ma 32 pytań',
          );

          for (final int csvRowLp in rowIndices) {
            final QuestionModel? question =
                repository.getQuestionByCsvRow(csvRowLp);
            expect(
              question,
              isNotNull,
              reason:
                  'Indeks Lp. $csvRowLp (kat. $categoryCode, arkusz $sheetIndex) nie istnieje w DANE1.csv',
            );
            expect(question!.lp, csvRowLp);
            expect(repository.getQuestionById(question.id), isNotNull);
          }
        }
      }
    });

    test(
        'all 5 license categories (A, B, C, D, T) have sufficient WORD exam pools (20 basic + 12 specialized)',
        () {
      final generator = WordExamGenerator(questionRepository: repository);

      for (final category in LicenseCategory.values) {
        final List<QuestionModel> pool =
            repository.getAllQuestionsForLicense(category.code);
        expect(pool, isNotEmpty);

        final Map<int, int> basicByPoints = <int, int>{1: 0, 2: 0, 3: 0};
        final Map<int, int> specByPoints = <int, int>{1: 0, 2: 0, 3: 0};

        for (final question in pool) {
          final bucket = question.isYesNo ? basicByPoints : specByPoints;
          bucket[question.points] = (bucket[question.points] ?? 0) + 1;
        }

        for (final quota in WordExamGenerator.basicPointQuotas.entries) {
          expect(
            basicByPoints[quota.key] ?? 0,
            greaterThanOrEqualTo(quota.value),
            reason:
                'Niewystarczająca pula pytań podstawowych za ${quota.key} pkt dla kat. ${category.code}',
          );
        }

        for (final quota in WordExamGenerator.specializedPointQuotas.entries) {
          expect(
            specByPoints[quota.key] ?? 0,
            greaterThanOrEqualTo(quota.value),
            reason:
                'Niewystarczająca pula pytań specjalistycznych za ${quota.key} pkt dla kat. ${category.code}',
          );
        }

        final WordExamSheet sheet = generator.generateExamSync(
          category: category,
          random: math.Random(2026 + category.legacyIndex),
        );

        expect(sheet.totalQuestions, 32);
        expect(sheet.basicQuestions, hasLength(20));
        expect(sheet.specializedQuestions, hasLength(12));
        expect(sheet.maxPoints, 74);
        expect(sheet.passingScore, 68);
        expect(sheet.isStatutoryCompliant, isTrue);
      }
    });
  });
}
