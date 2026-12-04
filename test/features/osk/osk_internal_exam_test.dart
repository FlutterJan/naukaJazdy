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
import 'package:nauka_jazdy/features/osk/services/osk_internal_exam_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';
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
      generatedAt: DateTime(2026, 11, 22, 12, 0),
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

  Future<OskCourseRepository> createRepo({
    bool completeAllModules = false,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final OskCourseRepository repo = OskCourseRepository.detached();
    await repo.ensureInitialized(prefs: prefs);
    if (completeAllModules) {
      for (int m = 1; m <= 22; m++) {
        await repo.recordModuleQuizScore(m, 90);
      }
    }
    return repo;
  }

  group('OskInternalExamService', () {
    test('remains locked without 22 modules and unlocks with valid Instructor PIN', () async {
      final OskCourseRepository repo = await createRepo();
      final OskInternalExamService service = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
        instructorPinProvider: () => '4321',
      );

      expect(service.state.phase, OskInternalExamPhase.locked);
      expect(service.state.isUnlocked, isFalse);

      expect(await service.unlockWithInstructorPin('0000'), isFalse);
      expect(service.state.isUnlocked, isFalse);
      expect(service.state.errorMessage, isNotNull);

      expect(await service.unlockWithInstructorPin('4321'), isTrue);
      expect(service.state.isUnlocked, isTrue);
      expect(
        service.state.unlockReason,
        OskInternalExamUnlockReason.instructorPinOverride,
      );
      expect(service.state.phase, OskInternalExamPhase.preExamRegistration);
    });

    test('verifies PIN through verifySchoolPin cloud verifier and reports unconfigured PIN cleanly', () async {
      final OskCourseRepository repo = await createRepo();
      final OskInternalExamService unconfiguredService = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
        schoolIdProvider: () => 'school_unconfigured',
        pinVerifier: ({required String schoolId, required String pin}) async {
          return const OskSchoolPinVerificationResult(
            isValid: false,
            pinNotConfigured: true,
            errorMessagePl:
                'PIN szkoły nie został jeszcze ustawiony. Właściciel OSK musi ustawić 4-cyfrowy PIN.',
          );
        },
      );

      expect(await unconfiguredService.unlockWithInstructorPin('5555'), isFalse);
      expect(
        unconfiguredService.state.errorMessage,
        contains('PIN szkoły nie został jeszcze ustawiony'),
      );

      final OskInternalExamService cloudService = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
        schoolIdProvider: () => 'school_live_01',
        pinVerifier: ({required String schoolId, required String pin}) async {
          expect(schoolId, 'school_live_01');
          return OskSchoolPinVerificationResult(
            isValid: pin == '7391',
            errorMessagePl: pin == '7391' ? null : 'Nieprawidłowy PIN szkoły.',
          );
        },
      );

      expect(await cloudService.unlockWithInstructorPin('1111'), isFalse);
      expect(await cloudService.unlockWithInstructorPin('7391'), isTrue);
      expect(cloudService.state.isUnlocked, isTrue);
    });

    test('unlocks automatically when all 22 modules are completed', () async {
      final OskCourseRepository repo = await createRepo(completeAllModules: true);
      final OskInternalExamService service = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
      );

      expect(service.state.isUnlocked, isTrue);
      expect(
        service.state.unlockReason,
        OskInternalExamUnlockReason.allModulesCompleted,
      );
      expect(service.state.phase, OskInternalExamPhase.preExamRegistration);
    });

    test('validates registration, enforces 32-question WORD rigor, records all fields, and persists passing attempt', () async {
      final OskCourseRepository repo = await createRepo(completeAllModules: true);
      final OskInternalExamService service = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
      );

      final bool badName = await service.confirmRegistrationAndStart(
        studentFullName: 'Jan',
        category: LicenseCategory.b,
      );
      expect(badName, isFalse);
      expect(service.state.errorMessage, isNotNull);

      final bool badPkk = await service.confirmRegistrationAndStart(
        studentFullName: 'Jan Kowalski',
        pkkNumber: '12345',
        category: LicenseCategory.b,
      );
      expect(badPkk, isFalse);

      final bool started = await service.confirmRegistrationAndStart(
        studentFullName: 'Jan Kowalski',
        pkkNumber: '12345678901234567890',
        oskSchoolName: 'OSK Wzorcowa',
        category: LicenseCategory.b,
      );
      expect(started, isTrue);
      expect(service.state.phase, OskInternalExamPhase.inProgress);
      expect(service.state.hintsAllowed, isFalse);
      expect(service.state.aiInstructorAllowed, isFalse);
      expect(service.state.sheet!.isStatutoryCompliant, isTrue);

      await service.tickSecond();
      expect(service.state.totalElapsedSeconds, 1);

      for (int i = 0; i < 32; i++) {
        final QuestionModel q = service.state.currentQuestion!;
        await service.submitAnswer(q.isYesNo ? 'Tak' : 'A');
      }

      expect(service.state.phase, OskInternalExamPhase.finished);
      final OskInternalExamAttemptRecord? attempt =
          service.state.completedAttempt;
      expect(attempt, isNotNull);
      expect(attempt!.score, 74);
      expect(attempt.passed, isTrue);
      expect(attempt.questions.length, 32);
      expect(attempt.questions.first.timeSpentSeconds, 1);
      expect(attempt.questions.first.officialQuestionCode, '1000');
      expect(attempt.questions.first.pointsValue, 3);

      expect(repo.progress.hasPassedInternalExam, isTrue);
      expect(repo.progress.studentFullName, 'Jan Kowalski');
      expect(repo.progress.pkkNumber, '12345678901234567890');
      expect(repo.progress.oskSchoolName, 'OSK Wzorcowa');
    });

    test('records failing attempt when score is below 68/74', () async {
      final OskCourseRepository repo = await createRepo(completeAllModules: true);
      final OskInternalExamService service = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
      );

      await service.confirmRegistrationAndStart(
        studentFullName: 'Anna Nowak',
        category: LicenseCategory.b,
      );

      // Answer first 3 questions wrong (3x3 = 9 pts lost -> 65/74)
      for (int i = 0; i < 32; i++) {
        final QuestionModel q = service.state.currentQuestion!;
        if (i < 3) {
          await service.submitAnswer('Nie');
        } else {
          await service.submitAnswer(q.isYesNo ? 'Tak' : 'A');
        }
      }

      expect(service.state.phase, OskInternalExamPhase.finished);
      expect(service.state.completedAttempt!.score, 65);
      expect(service.state.completedAttempt!.passed, isFalse);
      expect(repo.progress.hasPassedInternalExam, isFalse);
    });
  });

  group('OskInternalExamScreen widget', () {
    Future<void> pumpExamScreen(
      WidgetTester tester, {
      required OskInternalExamService service,
    }) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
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
      await tester.pumpAndSettle();
    }

    testWidgets('unlocks via Instructor PIN, runs exam without hints/AI, and shows passed protocol buttons', (WidgetTester tester) async {
      final OskCourseRepository repo = await createRepo();
      final OskInternalExamService service = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
        instructorPinProvider: () => '9999',
      );

      await pumpExamScreen(tester, service: service);

      expect(find.byKey(const Key('osk_instructor_pin_field')), findsOneWidget);
      expect(find.text('Wpisz kod instruktora (domyślnie 1234)'), findsNothing);
      await tester.enterText(
        find.byKey(const Key('osk_instructor_pin_field')),
        '9999',
      );
      await tester.tap(find.byKey(const Key('osk_unlock_pin_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_exam_student_name_field')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('osk_exam_student_name_field')),
        'Piotr Zieliński',
      );
      await tester.tap(find.byKey(const Key('osk_exam_start_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_exam_question_counter')), findsOneWidget);
      expect(find.text('Pytanie 1 / 32'), findsOneWidget);
      expect(
        find.byKey(const Key('osk_exam_strict_mode_badge')),
        findsOneWidget,
      );
      expect(find.textContaining('Zapytaj AI'), findsNothing);

      for (int i = 0; i < 32; i++) {
        final QuestionModel q = service.state.currentQuestion!;
        if (q.isYesNo) {
          await tester.tap(find.byKey(const Key('osk_exam_answer_tak')));
        } else {
          await tester.tap(find.byKey(const Key('osk_exam_answer_a')));
        }
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_exam_passed_banner')), findsOneWidget);
      expect(
        find.text(
          '🟢 EGZAMIN WEWNĘTRZNY ZALICZONY – DOPUSZCZONY DO JAZD PRAKTYCZNYCH',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('osk_generate_protocol_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('osk_diagnostic_report_button')),
        findsOneWidget,
      );
    });

    testWidgets('shows failed banner and retry button on early finish', (WidgetTester tester) async {
      final OskCourseRepository repo = await createRepo(completeAllModules: true);
      final OskInternalExamService service = OskInternalExamService(
        courseRepository: repo,
        examGenerator: _StubWordExamGenerator(),
      );

      await pumpExamScreen(tester, service: service);

      await tester.enterText(
        find.byKey(const Key('osk_exam_student_name_field')),
        'Marek Nowak',
      );
      await tester.tap(find.byKey(const Key('osk_exam_start_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('osk_exam_finish_early_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_exam_failed_banner')), findsOneWidget);
      expect(find.byKey(const Key('osk_exam_retry_button')), findsOneWidget);
    });
  });
}
