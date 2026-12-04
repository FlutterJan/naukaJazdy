import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_internal_exam_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_integrity_guard_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_protocol_generator.dart';
import 'package:nauka_jazdy/features/osk/services/osk_internal_exam_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubWordExamGenerator extends WordExamGenerator {
  @override
  Future<WordExamSheet> generateExam({
    required LicenseCategory category,
    Set<int> excludeQuestionIds = const <int>{},
    bool excludeVideoQuestions = false,
    dynamic random,
  }) async {
    final List<QuestionModel> basic = <QuestionModel>[
      for (int i = 0; i < 10; i++) _makeBasic(1000 + i, 3),
      for (int i = 0; i < 6; i++) _makeBasic(1100 + i, 2),
      for (int i = 0; i < 4; i++) _makeBasic(1200 + i, 1),
    ];
    final List<QuestionModel> specialized = <QuestionModel>[
      for (int i = 0; i < 6; i++) _makeSpec(2000 + i, 3),
      for (int i = 0; i < 4; i++) _makeSpec(2100 + i, 2),
      for (int i = 0; i < 2; i++) _makeSpec(2200 + i, 1),
    ];
    return WordExamSheet(
      category: category,
      basicQuestions: basic,
      specializedQuestions: specialized,
      generatedAt: DateTime(2026, 11, 22, 14, 0),
    );
  }

  static QuestionModel _makeBasic(int id, int points) {
    return QuestionModel(
      lp: id,
      id: id,
      questionText: <String, String>{
        'pl': 'Pytanie podstawowe #$id ($points pkt)',
      },
      answers: const <String, List<String>>{},
      correctAnswer: 'Tak',
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: const <String>['B'],
      points: points,
      thematicCategory: 'Przepisy ogólne',
      explanationPl: 'Wyjaśnienie ukryte w trakcie egzaminu.',
    );
  }

  static QuestionModel _makeSpec(int id, int points) {
    return QuestionModel(
      lp: id,
      id: id,
      questionText: <String, String>{
        'pl': 'Pytanie specjalistyczne #$id ($points pkt)',
      },
      answers: const <String, List<String>>{
        'pl': <String>['Opcja A', 'Opcja B', 'Opcja C'],
      },
      correctAnswer: 'A',
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: const <String>['B'],
      points: points,
      thematicCategory: 'Manewry na drodze',
      explanationPl: 'Wyjaśnienie ukryte w trakcie egzaminu.',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskExamIntegrityGuardService — testy jednostkowe', () {
    test('rejestruje zmianę AppLifecycleState, numer pytania i ostrzeżenie 1/3', () {
      DateTime now = DateTime(2026, 11, 22, 14, 15, 0);
      final OskExamIntegrityGuardService guard = OskExamIntegrityGuardService(
        clock: () => now,
      );

      guard.startMonitoring(
        strictProctoringEnabled: false,
        currentQuestionNumber: 4,
      );
      expect(guard.focusLostCount, 0);
      expect(guard.integrityScorePercent, 100);
      expect(
        guard.protocolVerificationSummary,
        'Weryfikacja samodzielności sesji: 100% (0 opuszczeń okna egzaminacyjnego)',
      );

      // Sekwencja inactive -> paused -> hidden w jednym wyjściu nie dubluje licznika
      guard.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      guard.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      guard.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      expect(guard.focusLostCount, 1);
      expect(guard.events.length, 1);
      expect(guard.events.first.questionNumber, 4);
      expect(guard.events.first.timestamp, now);
      expect(
        guard.activeWarningMessage,
        '⚠️ Ostrzeżenie 1/3: Wykryto opuszczenie okna podczas Oficjalnego Egzaminu Wewnętrznego. Kolejne opuszczenia zostaną odnotowane na protokole dla instruktora OSK',
      );

      // Powrót i ponowne opuszczenie przy pytaniu nr 12
      guard.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      guard.updateCurrentQuestionNumber(12);
      now = now.add(const Duration(seconds: 30));
      guard.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(guard.focusLostCount, 2);
      expect(guard.events.last.questionNumber, 12);
      expect(guard.shouldTerminateExam, isFalse);
      expect(guard.integrityScorePercent, 60);
    });

    test('w trybie rygorystycznym przerywa egzamin przy 3. opuszczeniu okna', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskCourseRepository repo = OskCourseRepository.detached();
      await repo.ensureInitialized(prefs: prefs);
      final OskInternalExamService service = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
        instructorPinProvider: () => '4321',
        clock: () => DateTime(2026, 11, 22, 14, 20),
      );

      expect(await service.unlockWithInstructorPin('4321'), isTrue);
      final bool started = await service.confirmRegistrationAndStart(
        studentFullName: 'Jan Kowalski',
        pkkNumber: '12345678901234567890',
        oskSchoolName: 'OSK Wzorcowy',
        category: LicenseCategory.b,
        strictProctoringEnabled: true,
      );
      expect(started, isTrue);

      for (int i = 0; i < 3; i++) {
        service.integrityGuard.handleAppLifecycleStateChanged(
          AppLifecycleState.paused,
        );
        service.integrityGuard.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      }

      expect(service.integrityGuard.focusLostCount, 3);
      expect(service.integrityGuard.shouldTerminateExam, isTrue);
      expect(service.integrityGuard.wasTerminatedForViolation, isTrue);

      final OskInternalExamAttemptRecord? attempt =
          await service.abortDueToIntegrityViolation();
      expect(attempt, isNotNull);
      expect(attempt!.terminatedByIntegrityGuard, isTrue);
      expect(attempt.passed, isFalse);
      expect(attempt.focusLostCount, 3);
      expect(service.state.phase, OskInternalExamPhase.finished);
      service.dispose();
    });

    test('protokół A4 zawiera wskaźnik rzetelności dla czystej i naruszonej sesji', () {
      const OskExamProtocolGenerator generator = OskExamProtocolGenerator();
      const OskStudentCourseProgress progress = OskStudentCourseProgress(
        studentFullName: 'Anna Nowak',
        pkkNumber: '12345678901234567890',
        oskSchoolName: 'OSK Test',
        oskAccessCode: 'OSK-TEST-01',
      );

      final OskInternalExamAttemptRecord cleanAttempt =
          OskInternalExamAttemptRecord(
        attemptId: 'clean_1',
        attemptedAt: DateTime(2026, 11, 22, 14, 30),
        score: 72,
        durationSeconds: 420,
        questions: const <OskInternalExamQuestionRecord>[],
        focusLostCount: 0,
        integrityScorePercent: 100,
      );
      final OskExamProtocolDocument cleanDoc = generator.generate(
        progress: progress,
        attempt: cleanAttempt,
      );
      expect(
        cleanDoc.integrityVerificationSummary,
        'Weryfikacja samodzielności sesji: 100% (0 opuszczeń okna egzaminacyjnego)',
      );
      expect(
        generator.formatPlainText(cleanDoc),
        contains(
          'Weryfikacja samodzielności sesji: 100% (0 opuszczeń okna egzaminacyjnego)',
        ),
      );
      expect(
        generator.generatePrintableHtml(cleanDoc),
        contains(
          'Weryfikacja samodzielności sesji: 100% (0 opuszczeń okna egzaminacyjnego)',
        ),
      );

      final OskInternalExamAttemptRecord flaggedAttempt =
          OskInternalExamAttemptRecord(
        attemptId: 'flagged_1',
        attemptedAt: DateTime(2026, 11, 22, 14, 35),
        score: 70,
        durationSeconds: 450,
        questions: const <OskInternalExamQuestionRecord>[],
        focusLostCount: 2,
        integrityScorePercent: 60,
      );
      final OskExamProtocolDocument flaggedDoc = generator.generate(
        progress: progress,
        attempt: flaggedAttempt,
      );
      expect(
        flaggedDoc.integrityVerificationSummary,
        'Weryfikacja samodzielności sesji: 60% (2 opuszczenia okna egzaminacyjnego)',
      );
    });
  });

  group('OskInternalExamScreen — integracja z AppLifecycleState', () {
    testWidgets('wyświetla ostrzeżenie po wyjściu z okna i przerywa przy 3. opuszczeniu',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskCourseRepository repo = OskCourseRepository.detached();
      await repo.ensureInitialized(prefs: prefs);
      final OskInternalExamService service = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
        instructorPinProvider: () => '4321',
      );

      await service.unlockWithInstructorPin('4321');
      await service.confirmRegistrationAndStart(
        studentFullName: 'Marek Zieliński',
        pkkNumber: '12345678901234567890',
        oskSchoolName: 'OSK Pro',
        category: LicenseCategory.b,
        strictProctoringEnabled: true,
      );

      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskInternalExamScreen(
              service: service,
              enableAutoTimer: false,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // 1. opuszczenie okna -> baner ostrzegawczy
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(
        find.byKey(const Key('osk_exam_integrity_warning_banner')),
        findsOneWidget,
      );
      expect(
        find.textContaining('⚠️ Ostrzeżenie 1/3: Wykryto opuszczenie okna'),
        findsOneWidget,
      );

      // 2. i 3. opuszczenie -> automatyczne przerwanie egzaminu z wynikiem negatywnym
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      expect(service.state.phase, OskInternalExamPhase.finished);
      expect(
        find.byKey(const Key('osk_exam_failed_banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('osk_exam_integrity_termination_note')),
        findsOneWidget,
      );
      service.dispose();
    });
  });
}
