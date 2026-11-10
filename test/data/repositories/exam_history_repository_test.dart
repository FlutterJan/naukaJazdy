import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExamAttempt & ExamHistoryRepository', () {
    test('ExamAttempt round-trips JSON cleanly with defaults and normalization', () {
      final date = DateTime(2026, 11, 10, 14, 30);
      final attempt = ExamAttempt(
        id: 'att_1',
        date: date,
        licenseCategory: 'b',
        score: 70,
        durationSeconds: 512,
        wrongQuestionIds: const <int>[12, 88],
        testIndex: -1,
        examMode: ExamSimulationMode.officialWord,
      );

      expect(attempt.licenseCategory, 'B');
      expect(attempt.maxPoints, 74);
      expect(attempt.passed, isTrue);
      expect(attempt.isRandomWordExam, isTrue);

      final decoded = ExamAttempt.fromJson(attempt.toJson());
      expect(decoded, equals(attempt));
    });

    test('records multiple attempts in SharedPreferences without overwriting previous runs',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = ExamHistoryRepository.detached();
      await repo.ensureInitialized();

      final t0 = DateTime(2026, 11, 10, 10, 0);
      await repo.recordAttempt(
        id: 'r1',
        date: t0,
        licenseCategory: 'B',
        score: 60,
        durationSeconds: 700,
        wrongQuestionIds: const <int>[10, 20],
        testIndex: -1,
      );
      await repo.recordAttempt(
        id: 'r2',
        date: t0.add(const Duration(hours: 1)),
        licenseCategory: 'B',
        score: 68,
        durationSeconds: 540,
        wrongQuestionIds: const <int>[30],
        testIndex: -1,
      );
      await repo.recordAttempt(
        id: 'r3',
        date: t0.add(const Duration(hours: 2)),
        licenseCategory: 'A',
        score: 74,
        durationSeconds: 410,
        wrongQuestionIds: const <int>[],
        testIndex: 2,
      );

      // Ponowny odczyt z tego samego SharedPreferences przez świeże repozytorium:
      final reloadedRepo = ExamHistoryRepository.detached();
      final all = await reloadedRepo.loadAttempts();
      expect(all.map((e) => e.id).toList(), <String>['r3', 'r2', 'r1']);

      final onlyB = reloadedRepo.getAttempts(licenseCategory: 'B');
      expect(onlyB.map((e) => e.id).toList(), <String>['r2', 'r1']);
    });

    test('computes averageLast5Score, passRatePercent, bestScore, fastestDuration and 10-20 chart window',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = ExamHistoryRepository.detached();
      await repo.ensureInitialized();

      // Dodaj 12 podejść chronologicznie:
      // #1..7: niskie wyniki (< 68, długi czas)
      // #8..12 (ostatnie 5): 62, 68, 70, 74, 71 -> średnia = 345 / 5 = 69.0
      final scores = <int>[45, 50, 55, 60, 64, 66, 67, 62, 68, 70, 74, 71];
      final durations = <int>[900, 880, 860, 840, 820, 800, 780, 520, 490, 315, 450, 610];
      final base = DateTime(2026, 11, 1, 9, 0);

      for (int i = 0; i < scores.length; i++) {
        await repo.recordAttempt(
          id: 'att_${i + 1}',
          date: base.add(Duration(days: i)),
          licenseCategory: 'B',
          score: scores[i],
          durationSeconds: durations[i],
          wrongQuestionIds: scores[i] < 74 ? <int>[100 + i] : const <int>[],
        );
      }

      final metrics20 = repo.computeMetrics(licenseCategory: 'B', chartLimit: 20);
      expect(metrics20.totalAttempts, 12);
      expect(metrics20.passedCount, 4); // 68, 70, 74, 71
      expect(metrics20.averageLast5Count, 5);
      expect(metrics20.averageLast5Score, closeTo(69.0, 0.001));
      expect(metrics20.passRatePercent, closeTo((4 / 12) * 100.0, 0.001));
      expect(metrics20.bestScore, 74);
      expect(metrics20.bestAttempt?.id, 'att_11');
      expect(metrics20.fastestDurationSeconds, 315);
      expect(metrics20.fastestAttempt?.id, 'att_10');
      expect(metrics20.chartAttempts, hasLength(12));
      expect(metrics20.chartAttempts.first.id, 'att_1');
      expect(metrics20.chartAttempts.last.id, 'att_12');

      final metrics10 = repo.computeMetrics(licenseCategory: 'B', chartLimit: 10);
      expect(metrics10.chartAttempts, hasLength(10));
      expect(metrics10.chartAttempts.first.id, 'att_3');
      expect(metrics10.chartAttempts.last.id, 'att_12');
    });

    test('supports deleting single attempt, category-scoped clear, and ignores corrupt JSON entries',
        () async {
      final validJson = ExamAttempt(
        id: 'ok_1',
        date: DateTime(2026, 11, 10, 12, 0),
        licenseCategory: 'B',
        score: 72,
        durationSeconds: 400,
      ).toJson();

      SharedPreferences.setMockInitialValues(<String, Object>{
        ExamHistoryRepository.storageKey: jsonEncode([
          validJson,
          'not-a-map',
          42,
        ]),
      });

      final repo = ExamHistoryRepository.detached();
      await repo.ensureInitialized();
      expect(repo.getAttempts(), hasLength(1));

      await repo.recordAttempt(
        id: 'ok_a',
        date: DateTime(2026, 11, 10, 13, 0),
        licenseCategory: 'A',
        score: 69,
        durationSeconds: 360,
      );
      expect(repo.getAttempts(), hasLength(2));

      final removed = await repo.deleteAttempt('ok_1');
      expect(removed, isTrue);
      expect(repo.getAttempts(licenseCategory: 'B'), isEmpty);
      expect(repo.getAttempts(licenseCategory: 'A'), hasLength(1));

      await repo.clearHistory(licenseCategory: 'A');
      expect(repo.getAttempts(), isEmpty);
    });
  });
}

