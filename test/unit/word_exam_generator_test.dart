import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';

void main() {
  QuestionModel buildPoolQuestion({
    required int id,
    required bool isYesNo,
    required int points,
    List<String> categories = const <String>['A', 'B', 'C', 'D', 'T'],
  }) {
    return QuestionModel(
      lp: id,
      id: id,
      questionText: <String, String>{'pl': 'Pytanie #$id'},
      answers: isYesNo
          ? const <String, List<String>>{}
          : const <String, List<String>>{
              'pl': <String>['A1', 'B2', 'C3'],
            },
      correctAnswer: isYesNo ? 'Tak' : 'A',
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: categories,
      points: points,
      thematicCategory: 'Zasady ogólne',
      explanationPl: 'Wyjaśnienie #$id',
    );
  }

  List<QuestionModel> buildSyntheticPool() {
    final pool = <QuestionModel>[];
    int idCounter = 1;

    // Część podstawowa (Tak/Nie): zapas pytań 3, 2, 1 pkt.
    for (int i = 0; i < 20; i++) {
      pool.add(buildPoolQuestion(id: idCounter++, isYesNo: true, points: 3));
    }
    for (int i = 0; i < 15; i++) {
      pool.add(buildPoolQuestion(id: idCounter++, isYesNo: true, points: 2));
    }
    for (int i = 0; i < 12; i++) {
      pool.add(buildPoolQuestion(id: idCounter++, isYesNo: true, points: 1));
    }

    // Część specjalistyczna (ABC): zapas pytań 3, 2, 1 pkt.
    for (int i = 0; i < 15; i++) {
      pool.add(buildPoolQuestion(id: idCounter++, isYesNo: false, points: 3));
    }
    for (int i = 0; i < 12; i++) {
      pool.add(buildPoolQuestion(id: idCounter++, isYesNo: false, points: 2));
    }
    for (int i = 0; i < 10; i++) {
      pool.add(buildPoolQuestion(id: idCounter++, isYesNo: false, points: 1));
    }

    return pool;
  }

  group('WordExamGenerator official WORD exam specification', () {
    test(
        'always generates exactly 32 questions (20 Yes/No basic + 12 ABC specialized)',
        () {
      final pool = buildSyntheticPool();
      final generator = WordExamGenerator(random: math.Random(42));

      for (final category in LicenseCategory.values) {
        final sheet = generator.generateFromPool(
          pool,
          category: category,
        );

        expect(sheet.totalQuestions, 32);
        expect(sheet.questions.length, 32);
        expect(sheet.basicQuestions.length, 20);
        expect(sheet.specializedQuestions.length, 12);
        expect(sheet.basicQuestions.every((q) => q.isYesNo), isTrue);
        expect(sheet.specializedQuestions.every((q) => !q.isYesNo), isTrue);
        expect(sheet.questionIds.toSet().length, 32);
        expect(sheet.isStatutoryCompliant, isTrue);
      }
    });

    test(
        'enforces exact 74 max points (10x3 + 6x2 + 4x1 + 6x3 + 4x2 + 2x1) and 68 passing threshold',
        () {
      final pool = buildSyntheticPool();
      final generator = WordExamGenerator(random: math.Random(99));

      final sheet = generator.generateFromPool(
        pool,
        category: LicenseCategory.b,
      );

      final basicCounts = sheet.basicPointDistribution;
      final specCounts = sheet.specializedPointDistribution;

      expect(basicCounts[3], 10);
      expect(basicCounts[2], 6);
      expect(basicCounts[1], 4);
      expect(
        10 * 3 + 6 * 2 + 4 * 1,
        46,
      );

      expect(specCounts[3], 6);
      expect(specCounts[2], 4);
      expect(specCounts[1], 2);
      expect(
        6 * 3 + 4 * 2 + 2 * 1,
        28,
      );

      final int sumPoints =
          sheet.questions.fold<int>(0, (sum, q) => sum + q.points);
      expect(sumPoints, 74);
      expect(sheet.maxPoints, 74);

      expect(WordExamGenerator.passingScore, 68);
      expect(WordExamGenerator.isPassingScore(67), isFalse);
      expect(WordExamGenerator.isPassingScore(68), isTrue);
      expect(WordExamGenerator.isPassingScore(74), isTrue);
    });
  });
}
