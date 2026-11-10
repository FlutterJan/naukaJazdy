import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';

void main() {
  group('SpacedRepetitionService SM-2 algorithm', () {
    test(
        'increases review interval across consecutive correct answers and transitions to mastered',
        () {
      final DateTime day0 = DateTime(2026, 11, 10, 12, 0);
      var sm2 = SpacedRepetitionState.initial(now: day0);

      expect(sm2.repetitions, 0);
      expect(sm2.intervalDays, 0);
      expect(sm2.masteryLevel, MasteryLevel.newQuestion);

      // 1. poprawna odpowiedź -> repetitions: 1, interval: 1 dzień, learning
      sm2 = SpacedRepetitionService.evaluateAnswer(
        current: sm2,
        isCorrect: true,
        now: day0,
        quality: 4,
      );
      expect(sm2.repetitions, 1);
      expect(sm2.intervalDays, 1);
      expect(sm2.masteryLevel, MasteryLevel.learning);
      expect(sm2.nextReviewDate, DateTime(2026, 11, 11));

      // 2. poprawna odpowiedź -> repetitions: 2, interval: 3 dni, learning
      final DateTime day1 = DateTime(2026, 11, 11);
      sm2 = SpacedRepetitionService.evaluateAnswer(
        current: sm2,
        isCorrect: true,
        now: day1,
        quality: 4,
      );
      expect(sm2.repetitions, 2);
      expect(sm2.intervalDays, 3);
      expect(sm2.masteryLevel, MasteryLevel.learning);
      expect(sm2.nextReviewDate, DateTime(2026, 11, 14));

      // 3. poprawna odpowiedź -> repetitions: 3, interval: 7 dni, mastered!
      final DateTime day4 = DateTime(2026, 11, 14);
      sm2 = SpacedRepetitionService.evaluateAnswer(
        current: sm2,
        isCorrect: true,
        now: day4,
        quality: 5,
      );
      expect(sm2.repetitions, 3);
      expect(sm2.intervalDays, 7);
      expect(sm2.masteryLevel, MasteryLevel.mastered);
      expect(sm2.nextReviewDate, DateTime(2026, 11, 21));

      // 4. i 5. poprawna odpowiedź -> dalsze wydłużanie interwału (14 -> >= 30 dni)
      final DateTime day11 = DateTime(2026, 11, 21);
      sm2 = SpacedRepetitionService.evaluateAnswer(
        current: sm2,
        isCorrect: true,
        now: day11,
        quality: 5,
      );
      expect(sm2.repetitions, 4);
      expect(sm2.intervalDays, 14);
      expect(sm2.masteryLevel, MasteryLevel.mastered);

      final DateTime day25 = DateTime(2026, 12, 5);
      sm2 = SpacedRepetitionService.evaluateAnswer(
        current: sm2,
        isCorrect: true,
        now: day25,
        quality: 5,
      );
      expect(sm2.repetitions, 5);
      expect(sm2.intervalDays, greaterThan(14));
      expect(sm2.masteryLevel, MasteryLevel.mastered);
    });

    test(
        'resets repetition count and interval to today with hardMistake status on wrong answer',
        () {
      final DateTime day10 = DateTime(2026, 11, 20);
      final masteredState = SpacedRepetitionState(
        repetitions: 4,
        easeFactor: 2.5,
        intervalDays: 14,
        nextReviewDate: DateTime(2026, 12, 4),
        masteryLevel: MasteryLevel.mastered,
      );

      final resetState = SpacedRepetitionService.evaluateAnswer(
        current: masteredState,
        isCorrect: false,
        now: day10,
      );

      expect(resetState.repetitions, 0);
      expect(resetState.intervalDays, 0);
      expect(resetState.masteryLevel, MasteryLevel.hardMistake);
      expect(resetState.nextReviewDate, DateTime(2026, 11, 20));
      expect(resetState.easeFactor, lessThan(masteredState.easeFactor));
      expect(
        resetState.easeFactor,
        greaterThanOrEqualTo(SpacedRepetitionService.minEaseFactor),
      );
    });
  });
}
