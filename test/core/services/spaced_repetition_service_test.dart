import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/testQuestion.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SpacedRepetitionService SM-2 algorithm', () {
    test(
        'correct answers progress 1 -> 3 -> 7 -> 14 days and reach mastered after 3 consecutive hits',
        () {
      final day0 = DateTime(2026, 11, 10, 14, 30);
      final initial = SpacedRepetitionState.initial(now: day0);

      expect(initial.repetitions, 0);
      expect(initial.easeFactor, 2.5);
      expect(initial.intervalDays, 0);
      expect(initial.nextReviewDate, DateTime(2026, 11, 10));
      expect(initial.masteryLevel, MasteryLevel.newQuestion);

      // 1. poprawna -> 1 dzień, learning
      final s1 = SpacedRepetitionService.evaluateAnswer(
        current: initial,
        isCorrect: true,
        now: day0,
      );
      expect(s1.repetitions, 1);
      expect(s1.intervalDays, 1);
      expect(s1.nextReviewDate, DateTime(2026, 11, 11));
      expect(s1.masteryLevel, MasteryLevel.learning);
      expect(s1.easeFactor, 2.5);

      // 2. poprawna (dzień 1) -> 3 dni, learning
      final day1 = DateTime(2026, 11, 11, 9, 0);
      final s2 = SpacedRepetitionService.evaluateAnswer(
        current: s1,
        isCorrect: true,
        now: day1,
      );
      expect(s2.repetitions, 2);
      expect(s2.intervalDays, 3);
      expect(s2.nextReviewDate, DateTime(2026, 11, 14));
      expect(s2.masteryLevel, MasteryLevel.learning);

      // 3. poprawna (dzień 4) -> 7 dni, mastered (100% opanowane!)
      final day4 = DateTime(2026, 11, 14, 18, 0);
      final s3 = SpacedRepetitionService.evaluateAnswer(
        current: s2,
        isCorrect: true,
        now: day4,
      );
      expect(s3.repetitions, 3);
      expect(s3.intervalDays, 7);
      expect(s3.nextReviewDate, DateTime(2026, 11, 21));
      expect(s3.masteryLevel, MasteryLevel.mastered);

      // 4. poprawna (dzień 11) -> 14 dni, nadal mastered
      final day11 = DateTime(2026, 11, 21, 10, 0);
      final s4 = SpacedRepetitionService.evaluateAnswer(
        current: s3,
        isCorrect: true,
        now: day11,
      );
      expect(s4.repetitions, 4);
      expect(s4.intervalDays, 14);
      expect(s4.nextReviewDate, DateTime(2026, 12, 5));
      expect(s4.masteryLevel, MasteryLevel.mastered);

      // 5. poprawna -> interwał skalowany współczynnikiem łatwości EF
      final s5 = SpacedRepetitionService.evaluateAnswer(
        current: s4,
        isCorrect: true,
        now: DateTime(2026, 12, 5),
      );
      expect(s5.repetitions, 5);
      expect(s5.intervalDays, (14 * s5.easeFactor).round());
      expect(s5.masteryLevel, MasteryLevel.mastered);
    });

    test(
        'wrong answer resets repetitions to 0, marks hardMistake, sets nextReviewDate to today and clamps easeFactor >= 1.3',
        () {
      final day10 = DateTime(2026, 11, 20, 16, 45);
      var state = SpacedRepetitionState(
        repetitions: 3,
        easeFactor: 2.5,
        intervalDays: 7,
        nextReviewDate: DateTime(2026, 11, 20),
        masteryLevel: MasteryLevel.mastered,
      );

      state = SpacedRepetitionService.evaluateAnswer(
        current: state,
        isCorrect: false,
        now: day10,
      );

      expect(state.repetitions, 0);
      expect(state.intervalDays, 0);
      expect(state.masteryLevel, MasteryLevel.hardMistake);
      expect(state.nextReviewDate, DateTime(2026, 11, 20));
      expect(state.easeFactor, lessThan(2.5));
      expect(state.easeFactor, greaterThanOrEqualTo(1.3));

      // Wielokrotne błędy nigdy nie obniżają easeFactor poniżej minimum 1.3
      for (int i = 0; i < 10; i++) {
        state = SpacedRepetitionService.evaluateAnswer(
          current: state,
          isCorrect: false,
          now: day10,
          quality: 0,
        );
      }
      expect(state.easeFactor, 1.3);
      expect(state.repetitions, 0);
      expect(state.masteryLevel, MasteryLevel.hardMistake);
    });
  });

  group('ProgressRepository persistence & migration for SM-2', () {
    test('persists SM-2 parameters across reloads and migrates legacy v2 progress',
        () async {
      final legacyTimestamp = DateTime(2026, 11, 8, 12, 0);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'user_progress_v2_B': jsonEncode(<String, dynamic>{
          '55': <String, dynamic>{
            'questionId': 55,
            'status': 'wrong',
            'lastAnsweredAt': legacyTimestamp.toIso8601String(),
            'mistakeCount': 2,
            'isFavorite': false,
          },
          '56': <String, dynamic>{
            'questionId': 56,
            'status': 'correct',
            'lastAnsweredAt': legacyTimestamp.toIso8601String(),
            'mistakeCount': 0,
            'isFavorite': true,
          },
        }),
      });

      final repo = ProgressRepository.detached();
      await repo.ensureInitialized();

      final migratedWrong = repo.getQuestionProgress('B', 55);
      expect(migratedWrong.masteryLevel, MasteryLevel.hardMistake);
      expect(migratedWrong.repetitions, 0);
      expect(migratedWrong.nextReviewDate, DateTime(2026, 11, 8));

      final migratedCorrect = repo.getQuestionProgress('B', 56);
      expect(migratedCorrect.masteryLevel, MasteryLevel.learning);
      expect(migratedCorrect.repetitions, 1);
      expect(migratedCorrect.intervalDays, 1);
      expect(migratedCorrect.nextReviewDate, DateTime(2026, 11, 9));

      // Zapis nowej poprawnej serii dla pytania 55:
      await SpacedRepetitionService.recordAnswer(
        licenseCode: 'B',
        questionId: 55,
        isCorrect: true,
        progressRepo: repo,
        answeredAt: DateTime(2026, 11, 10),
      );
      final updated = repo.getQuestionProgress('B', 55);
      expect(updated.repetitions, 1);
      expect(updated.intervalDays, 1);
      expect(updated.masteryLevel, MasteryLevel.learning);
      expect(updated.nextReviewDate, DateTime(2026, 11, 11));

      // Wczytanie z SharedPreferences przez świeżą instancję repozytorium:
      final reloadedRepo = ProgressRepository.detached();
      await reloadedRepo.ensureInitialized();
      final reloaded = reloadedRepo.getQuestionProgress('B', 55);
      expect(reloaded.repetitions, 1);
      expect(reloaded.intervalDays, 1);
      expect(reloaded.easeFactor, updated.easeFactor);
      expect(reloaded.masteryLevel, MasteryLevel.learning);
      expect(reloaded.nextReviewDate, DateTime(2026, 11, 11));
    });
  });

  group('dueForReviewQuestionsProvider & Exam integration', () {
    test('returns sorted due queue for today and advances dynamically by review date',
        () async {
      await QuestionRepository.instance.ensureInitialized();
      final bQuestions = QuestionRepository.instance.getAllQuestionsForLicense('B');
      final qA = bQuestions[0];
      final qB = bQuestions[1];
      final qC = bQuestions[2];

      final day0 = DateTime(2026, 11, 10, 10, 0);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = ProgressRepository.detached();
      await repo.ensureInitialized();

      // qA: 1 błąd -> hardMistake (due dzisiaj)
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: qA.id,
        isCorrect: false,
        answeredAt: day0,
      );
      // qB: 2 błędy -> hardMistake z większą liczbą pomyłek (najwyższy priorytet!)
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: qB.id,
        isCorrect: false,
        answeredAt: day0,
      );
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: qB.id,
        isCorrect: false,
        answeredAt: day0,
      );
      // qC: 1 poprawna -> learning, nextReview = day0 + 1 dzień (nie jest due na day0!)
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: qC.id,
        isCorrect: true,
        answeredAt: day0,
      );

      final containerDay0 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          progressRepositoryProvider.overrideWithValue(repo),
          reviewClockProvider.overrideWithValue(day0),
        ],
      );
      addTearDown(containerDay0.dispose);

      final queueDay0 = containerDay0.read(dueForReviewQuestionsProvider);
      expect(queueDay0.map((q) => q.id).toList(), <int>[qB.id, qA.id]);

      // Po przesunięciu zegara na dzień +1: qC wchodzi do kolejki po hardMistake!
      final containerDay1 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          progressRepositoryProvider.overrideWithValue(repo),
          reviewClockProvider.overrideWithValue(day0.add(const Duration(days: 1))),
        ],
      );
      addTearDown(containerDay1.dispose);

      final queueDay1 = containerDay1.read(dueForReviewQuestionsProvider);
      expect(queueDay1.map((q) => q.id).toList(), <int>[qB.id, qA.id, qC.id]);

      // Odpowiedź poprawna na qB na day0 przenosi qB na day0+1 (znika z kolejki day0).
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: qB.id,
        isCorrect: true,
        answeredAt: day0,
      );
      containerDay0.read(progressRevisionProvider.notifier).bump();
      final afterFixingQb = containerDay0.read(dueForReviewQuestionsProvider);
      expect(afterFixingQb.map((q) => q.id).toList(), <int>[qA.id]);

      final summary = containerDay0.read(spacedRepetitionSummaryProvider);
      expect(summary.hardMistakeCount, 1);
      expect(summary.learningCount, 2);
      expect(summary.dueTodayCount, 1);
    });

    testWidgets(
        'answering wrongly during Exam simulation marks question as hardMistake due today',
        (tester) async {
      late QuestionModel noMediaYesNo;
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        noMediaYesNo = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .firstWhere((q) => q.mediaType == MediaType.none && q.isYesNo);
      });

      final String wrongOptionKey =
          noMediaYesNo.correctAnswer == 'Tak' ? 'yes_no_option_1' : 'yes_no_option_2';

      final router = GoRouter(
        initialLocation: '/sim',
        routes: [
          GoRoute(
            path: '/sim',
            builder: (_, __) => TestQuestion(
              index: <int>[noMediaYesNo.lp],
              kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
              akutlanyIndexPyt: 0,
              indexTestu: 0,
              currentScore: 0,
            ),
          ),
          GoRoute(
            path: '/exam/results',
            builder: (_, __) => const Scaffold(body: Text('Results')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.ensureVisible(find.byKey(Key(wrongOptionKey)));
      await tester.pump();
      await tester.tap(find.byKey(Key(wrongOptionKey)));
      await tester.pump();

      // Zakończ / przejdź do następnego w symulacji egzaminu -> wyzwala _calculateAndGoNext().
      await tester.ensureVisible(find.byIcon(Icons.arrow_forward));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.arrow_forward));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      final stored = ProgressRepository.instance
          .getQuestionProgress('B', noMediaYesNo.id);
      expect(stored.status, QuestionStatus.wrong);
      expect(stored.repetitions, 0);
      expect(stored.masteryLevel, MasteryLevel.hardMistake);
      expect(
        SpacedRepetitionService.isDueForReview(stored),
        isTrue,
      );
    });
  });
}
