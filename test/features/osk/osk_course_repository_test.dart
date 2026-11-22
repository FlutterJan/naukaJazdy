import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<OskInternalExamQuestionRecord> build32ExamQuestions({
    required int targetScore,
  }) {
    // 20 podstawowych + 12 specjalistycznych = 32 pytania.
    // Uproszczona dystrybucja punktów sumująca się do 74 pkt:
    // 16 x 3 pkt (48) + 10 x 2 pkt (20) + 6 x 1 pkt (6) = 74 pkt.
    final List<int> pointWeights = <int>[
      ...List<int>.filled(16, 3),
      ...List<int>.filled(10, 2),
      ...List<int>.filled(6, 1),
    ];
    int accumulated = 0;
    return List<OskInternalExamQuestionRecord>.generate(32, (int index) {
      final int pts = pointWeights[index];
      final bool correct = accumulated + pts <= targetScore;
      if (correct) {
        accumulated += pts;
      }
      return OskInternalExamQuestionRecord(
        questionId: 1000 + index,
        officialNumber: 5000 + index,
        points: pts,
        selectedAnswer: correct ? 'T' : 'N',
        correctAnswer: 'T',
        isCorrect: correct,
      );
    });
  }

  group('OskCourseCurriculumModel & 30h legal compliance', () {
    test('standardCategoryB has 15 modules summing to 30h (1350 minutes)', () {
      final OskCourseCurriculumModel curriculum =
          OskCourseCurriculumModel.standardCategoryB();

      expect(curriculum.modules.length, 15);
      expect(curriculum.totalLegalHours, 30);
      expect(curriculum.totalLegalMinutes, 1350);
      expect(curriculum.isLegallyCompliant, isTrue);

      for (int i = 1; i <= 15; i++) {
        final OskModule? module = curriculum.moduleByNumber(i);
        expect(module, isNotNull);
        expect(module!.moduleNumber, i);
        expect(module.legalHoursCount, greaterThan(0));
        expect(module.legalMinutesCount, module.legalHoursCount * 45);
        expect(module.passingQuizScorePercent, 80);
        expect(module.slides, isNotEmpty);
      }
    });
  });

  group('OskStudentCourseProgress sequential module unlocking (1..15)', () {
    test('module 1 is always unlocked and modules 2..15 unlock sequentially',
        () {
      final OskCourseCurriculumModel curriculum =
          OskCourseCurriculumModel.standardCategoryB();
      OskStudentCourseProgress progress =
          OskStudentCourseProgress(curriculum: curriculum);

      expect(progress.isModuleUnlocked(0), isFalse);
      expect(progress.isModuleUnlocked(16), isFalse);
      expect(progress.isModuleUnlocked(1), isTrue);
      for (int m = 2; m <= 15; m++) {
        expect(progress.isModuleUnlocked(m), isFalse);
      }

      // Ukończenie samych slajdów Modułu 1 bez testu >= 80% nie odblokowuje Modułu 2.
      final OskModule module1 = curriculum.moduleByNumber(1)!;
      progress = progress.copyWith(
        completedSlideIds: module1.slides.map((OskLessonSlide s) => s.id).toSet(),
        moduleQuizBestScores: const <int, int>{1: 79},
      );
      expect(progress.isModuleUnlocked(2), isFalse);

      // Zaliczenie testu Modułu 1 na 80% bez ukończenia slajdów nie odblokowuje Modułu 2.
      progress = progress.copyWith(
        completedSlideIds: const <String>{},
        moduleQuizBestScores: const <int, int>{1: 80},
      );
      expect(progress.isModuleUnlocked(2), isFalse);

      // Sekwencyjne odblokowywanie modułów 1..15 po spełnieniu obu warunków.
      final Set<String> completedSlides = <String>{};
      final Map<int, int> quizScores = <int, int>{};

      for (int m = 1; m <= 14; m++) {
        final OskModule current = curriculum.moduleByNumber(m)!;
        completedSlides.addAll(current.slides.map((OskLessonSlide s) => s.id));
        quizScores[m] = 80;
        progress = progress.copyWith(
          completedSlideIds: Set<String>.from(completedSlides),
          moduleQuizBestScores: Map<int, int>.from(quizScores),
        );
        expect(progress.isModuleUnlocked(m + 1), isTrue,
            reason: 'Moduł ${m + 1} powinien być odblokowany po Module $m');
        if (m + 2 <= 15) {
          expect(progress.isModuleUnlocked(m + 2), isFalse,
              reason: 'Moduł ${m + 2} powinien pozostać zablokowany');
        }
      }
    });
  });

  group('Car practical lessons readiness (Przepustka do Auta)', () {
    test('returns true only when all 15 modules, traps, mistakes & 68/74 exam pass',
        () {
      final OskCourseCurriculumModel curriculum =
          OskCourseCurriculumModel.standardCategoryB();
      final Map<int, int> allPassedScores = <int, int>{
        for (int i = 1; i <= 15; i++) i: 85,
      };
      final Set<String> allSlides = curriculum.modules
          .expand((OskModule m) => m.slides)
          .map((OskLessonSlide s) => s.id)
          .toSet();

      // Brak zaliczonych modułów -> false.
      final OskStudentCourseProgress incompleteModules =
          OskStudentCourseProgress(
        curriculum: curriculum,
        completedSlideIds: allSlides,
        moduleQuizBestScores: <int, int>{
          for (int i = 1; i <= 14; i++) i: 90,
        },
        internalExamAttempts: <OskInternalExamAttemptRecord>[
          OskInternalExamAttemptRecord(
            attemptId: 'att_pass',
            attemptedAt: DateTime(2026, 11, 20),
            score: 70,
            questions: build32ExamQuestions(targetScore: 70),
          ),
        ],
      );
      expect(incompleteModules.areAllModulesCompleted, isFalse);
      expect(
        incompleteModules.isReadyForCarPracticalLessons(
          topTrapsMastered: 95,
          unresolvedMistakesCount: 0,
        ),
        isFalse,
      );

      // Wszystkie 15 modułów zaliczone, ale egzamin wewnętrzny 67/74 (< 68) -> false.
      final OskStudentCourseProgress failedExam = OskStudentCourseProgress(
        curriculum: curriculum,
        completedSlideIds: allSlides,
        moduleQuizBestScores: allPassedScores,
        internalExamAttempts: <OskInternalExamAttemptRecord>[
          OskInternalExamAttemptRecord(
            attemptId: 'att_fail',
            attemptedAt: DateTime(2026, 11, 21),
            score: 67,
            questions: build32ExamQuestions(targetScore: 67),
          ),
        ],
      );
      expect(failedExam.areAllModulesCompleted, isTrue);
      expect(failedExam.hasPassedInternalExam, isFalse);
      expect(
        failedExam.isReadyForCarPracticalLessons(
          topTrapsMastered: 95,
          unresolvedMistakesCount: 0,
        ),
        isFalse,
      );

      // Zdany egzamin 68/74, wszystkie moduły, ale za mało pułapek lub są błędy -> false.
      final OskStudentCourseProgress readyProgress = failedExam.copyWith(
        internalExamAttempts: <OskInternalExamAttemptRecord>[
          OskInternalExamAttemptRecord(
            attemptId: 'att_68',
            attemptedAt: DateTime(2026, 11, 22),
            score: 68,
            questions: build32ExamQuestions(targetScore: 68),
          ),
        ],
      );
      expect(
        readyProgress.isReadyForCarPracticalLessons(
          topTrapsMastered: 79,
          unresolvedMistakesCount: 0,
        ),
        isFalse,
      );
      expect(
        readyProgress.isReadyForCarPracticalLessons(
          topTrapsMastered: 90,
          unresolvedMistakesCount: 2,
        ),
        isFalse,
      );

      // Wszystkie warunki spełnione -> true.
      expect(
        readyProgress.isReadyForCarPracticalLessons(
          topTrapsMastered: 80,
          unresolvedMistakesCount: 0,
        ),
        isTrue,
      );
    });
  });

  group('OskCourseRepository SharedPreferences persistence & Riverpod', () {
    test('persists and restores progress JSON via SharedPreferences', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final OskCourseRepository repo = OskCourseRepository.detached();
      await repo.ensureInitialized(prefs: prefs);

      int notifications = 0;
      repo.progressNotifier.addListener(() => notifications++);

      await repo.updateStudentProfile(
        studentFullName: 'Jan Kowalski',
        pkkNumber: '12345678901234567890',
        oskSchoolName: 'OSK Turbo',
        oskAccessCode: 'OSK-2026-PL',
      );
      await repo.markSlideCompleted('osk_m01_s01');
      await repo.addActiveStudySeconds(1, 125);
      await repo.addActiveStudySeconds(1, 45);
      await repo.recordModuleQuizScore(1, 75);
      await repo.recordModuleQuizScore(1, 92);
      await repo.recordModuleQuizScore(1, 60); // nie nadpisuje lepszego wyniku
      await repo.recordInternalExamAttempt(
        OskInternalExamAttemptRecord(
          attemptId: 'exam_1',
          attemptedAt: DateTime(2026, 11, 22, 10, 30),
          score: 71,
          durationSeconds: 980,
          questions: build32ExamQuestions(targetScore: 71),
        ),
      );

      expect(notifications, greaterThanOrEqualTo(6));
      expect(repo.progress.moduleQuizBestScores[1], 92);
      expect(repo.progress.activeStudySecondsPerModule[1], 170);
      expect(repo.progress.isModuleUnlocked(2), isTrue);

      // Odtworzenie w nowej instancji repozytorium z tego samego SharedPreferences.
      final OskCourseRepository reloaded = OskCourseRepository.detached();
      await reloaded.ensureInitialized(prefs: prefs);

      expect(reloaded.progress.studentFullName, 'Jan Kowalski');
      expect(reloaded.progress.pkkNumber, '12345678901234567890');
      expect(reloaded.progress.oskSchoolName, 'OSK Turbo');
      expect(reloaded.progress.oskAccessCode, 'OSK-2026-PL');
      expect(reloaded.progress.completedSlideIds, contains('osk_m01_s01'));
      expect(reloaded.progress.moduleQuizBestScores[1], 92);
      expect(reloaded.progress.activeStudySecondsPerModule[1], 170);
      expect(reloaded.progress.internalExamAttempts.length, 1);
      expect(reloaded.progress.internalExamAttempts.first.questions.length, 32);
      expect(reloaded.progress.internalExamAttempts.first.formattedScore, '71/74');
      expect(reloaded.progress.internalExamAttempts.first.passed, isTrue);
    });

    test('oskCourseProgressProvider reacts to repository mutations', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      OskCourseRepository.instance.syncFromPrefs(prefs);
      await OskCourseRepository.instance.resetProgress();

      final ProviderContainer container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(oskCourseProgressProvider).isModuleUnlocked(2),
          isFalse);

      await container
          .read(oskCourseProgressProvider.notifier)
          .markSlideCompleted('osk_m01_s01');
      await container
          .read(oskCourseProgressProvider.notifier)
          .recordModuleQuizScore(1, 88);

      final OskStudentCourseProgress state =
          container.read(oskCourseProgressProvider);
      expect(state.isModuleUnlocked(2), isTrue);
      expect(state.moduleQuizBestScores[1], 88);
    });
  });
}
