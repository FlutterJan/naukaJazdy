import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/core/services/question_report_service.dart';
import 'package:nauka_jazdy/core/services/review_prompt_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_results_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/learning/session_summary_screen.dart';
import 'package:nauka_jazdy/shared/widgets/question_report_sheet.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeInAppReviewGateway implements InAppReviewGateway {
  bool available = true;
  int isAvailableCalls = 0;
  int requestReviewCalls = 0;

  @override
  Future<bool> isAvailable() async {
    isAvailableCalls++;
    return available;
  }

  @override
  Future<void> requestReview() async {
    requestReviewCalls++;
  }
}

class _FakeQuestionReportTransport implements QuestionReportTransport {
  bool mailtoResult = true;
  bool webhookResult = true;
  final List<Uri> launchedMailtos = <Uri>[];
  final List<({Uri uri, Map<String, dynamic> body})> postedWebhooks =
      <({Uri uri, Map<String, dynamic> body})>[];

  @override
  Future<bool> launchMailto(Uri mailtoUri) async {
    launchedMailtos.add(mailtoUri);
    return mailtoResult;
  }

  @override
  Future<bool> postWebhook(Uri webhookUri, Map<String, dynamic> body) async {
    postedWebhooks.add((uri: webhookUri, body: body));
    return webhookResult;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    ReviewPromptService.instance.resetForTest();
    QuestionReportService.instance.resetForTest();
  });

  tearDown(() {
    ReviewPromptService.instance.resetForTest();
    QuestionReportService.instance.resetForTest();
  });

  group('ReviewPromptService (in_app_review gating & 45-day cooldown)', () {
    test('enforces >= 3 app sessions, >= 68/74 WORD or >= 90% full category, and 45-day cooldown',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final fakeGateway = _FakeInAppReviewGateway();
      DateTime currentTime = DateTime(2026, 11, 10, 12, 0);

      final service = ReviewPromptService.detached(
        gateway: fakeGateway,
        nowProvider: () => currentTime,
      );

      // Sesje 1 i 2 -> za wcześnie nawet przy wyniku 74/74 lub 100% działu
      expect(await service.recordAppSession(prefs: prefs, forceIncrement: true), 1);
      expect(await service.recordAppSession(prefs: prefs, forceIncrement: true), 2);

      expect(
        await service.maybeRequestReviewAfterExam(
          score: 74,
          maxPoints: 74,
          examFormat: ExamFormat.fullWord,
          prefs: prefs,
        ),
        isFalse,
      );
      expect(
        await service.maybeRequestReviewAfterCategory(
          correctCount: 10,
          totalCount: 10,
          isFullCategoryCompleted: true,
          prefs: prefs,
        ),
        isFalse,
      );
      expect(fakeGateway.requestReviewCalls, 0);

      // Od 3. sesji w aplikacji warunki merytoryczne mogą wywołać requestReview()
      expect(await service.recordAppSession(prefs: prefs, forceIncrement: true), 3);

      // Niezdany egzamin WORD (67/74) -> NIE prosi o ocenę
      expect(
        await service.maybeRequestReviewAfterExam(
          score: 67,
          maxPoints: 74,
          examFormat: ExamFormat.fullWord,
          prefs: prefs,
        ),
        isFalse,
      );
      // Sprint / Nagła Śmierć -> NIE prosi o ocenę
      expect(
        await service.maybeRequestReviewAfterExam(
          score: 25,
          maxPoints: 25,
          examFormat: ExamFormat.sprint,
          prefs: prefs,
        ),
        isFalse,
      );
      // Powtórka samych błędów lub < 90% działu -> NIE prosi o ocenę
      expect(
        await service.maybeRequestReviewAfterCategory(
          correctCount: 5,
          totalCount: 5,
          isFullCategoryCompleted: false,
          prefs: prefs,
        ),
        isFalse,
      );
      expect(
        await service.maybeRequestReviewAfterCategory(
          correctCount: 89,
          totalCount: 100,
          isFullCategoryCompleted: true,
          prefs: prefs,
        ),
        isFalse,
      );
      expect(fakeGateway.requestReviewCalls, 0);

      // Zdany egzamin WORD z wynikiem 68/74 -> wywołuje requestReview()
      expect(
        await service.maybeRequestReviewAfterExam(
          score: 68,
          maxPoints: 74,
          examFormat: ExamFormat.fullWord,
          prefs: prefs,
        ),
        isTrue,
      );
      expect(fakeGateway.requestReviewCalls, 1);
      expect(await service.getLastPromptAt(prefs: prefs), currentTime);

      // Karencja 45 dni: po 44 dniach i 23h nadal zablokowane
      currentTime = currentTime.add(const Duration(days: 44, hours: 23));
      expect(
        await service.maybeRequestReviewAfterCategory(
          correctCount: 9,
          totalCount: 10,
          isFullCategoryCompleted: true,
          prefs: prefs,
        ),
        isFalse,
      );
      expect(fakeGateway.requestReviewCalls, 1);

      // Po pełnych 45 dniach -> ponowne wywołanie przy całym dziale >= 90%
      currentTime = currentTime.add(const Duration(hours: 1));
      expect(
        await service.maybeRequestReviewAfterCategory(
          correctCount: 9,
          totalCount: 10,
          isFullCategoryCompleted: true,
          prefs: prefs,
        ),
        isTrue,
      );
      expect(fakeGateway.requestReviewCalls, 2);
    });

    testWidgets(
        'ExamResultsScreen (>=68/74) and SessionSummaryScreen (full category >=90%) invoke ReviewPromptService cleanly',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        ReviewPromptService.keyAppSessionCount: 3,
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeGateway = _FakeInAppReviewGateway();
      ReviewPromptService.instance.configureForTest(
        gateway: fakeGateway,
        prefs: prefs,
        nowProvider: () => DateTime(2026, 11, 10, 12, 0),
      );

      // 1. ExamResultsScreen z wynikiem 67/74 -> brak wywołania
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExamResultsScreen(
              key: ValueKey('exam_67'),
              score: 67,
              totalQuestions: 32,
              results: <Map<String, dynamic>>[],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fakeGateway.requestReviewCalls, 0);

      // 2. ExamResultsScreen z wynikiem 70/74 -> wywołuje requestReview()
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExamResultsScreen(
              key: ValueKey('exam_70'),
              score: 70,
              totalQuestions: 32,
              results: <Map<String, dynamic>>[],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fakeGateway.requestReviewCalls, 1);

      // 3. SessionSummaryScreen po 45 dniach z pełnym działem 90% -> wywołuje requestReview()
      ReviewPromptService.instance.configureForTest(
        gateway: fakeGateway,
        prefs: prefs,
        nowProvider: () => DateTime(2026, 12, 26, 12, 0),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SessionSummaryScreen(
              key: ValueKey('summary_90'),
              categoryIndex: 0,
              licenseIndex: 1,
              correctCount: 18,
              totalCount: 20,
              isFullCategoryCompleted: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fakeGateway.requestReviewCalls, 2);
    });
  });

  group('Question issue reporting (QuestionScreen, ExamResultsScreen & QuestionReportSheet)',
      () {
    testWidgets(
        'QuestionScreen exposes report button #ID, copies diagnostics, persists locally and sends mailto/webhook',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
        AppSettingsNotifier.keyLicenseIndex: 1,
      });

      late SharedPreferences prefs;
      late QuestionModel sampleQuestion;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        sampleQuestion = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .firstWhere((q) => q.mediaType == MediaType.none);
      });

      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText =
                (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      final fakeTransport = _FakeQuestionReportTransport();
      PlatformLegalConfigService.instance.setConfigForTesting(
        const PlatformLegalEntityConfig(
          publisherName: 'Wydawca Testowy',
          supportEmail: 'pomoc@naukajazdy.test',
        ),
      );
      addTearDown(PlatformLegalConfigService.instance.resetForTesting);
      QuestionReportService.instance.configureForTest(
        transport: fakeTransport,
        webhookUri: Uri.parse('https://feedback.prawkopro.pl/report'),
        prefs: prefs,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: QuestionScreen(
              kategoriaPrawaJazdy: 1,
              index: const <int>[],
              questionIds: <int>[sampleQuestion.id],
              akutlanyIndexPyt: 0,
              indexKategorii: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final reportBtn = find.byKey(const Key('question_report_button'));
      await tester.ensureVisible(reportBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('🚩 Zgłoś uwagę do pytania #${sampleQuestion.id}'),
        findsOneWidget,
      );

      await tester.tap(reportBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('question_report_sheet')), findsOneWidget);
      expect(find.text('Film się nie ładuje'), findsOneWidget);
      expect(find.text('Błąd w tłumaczeniu'), findsOneWidget);
      expect(find.text('Nieaktualny przepis'), findsOneWidget);
      expect(find.text('Niejasne wyjaśnienie'), findsOneWidget);

      // Wybór problemu: Nieaktualny przepis + własny komentarz
      await tester.tap(
        find.byKey(Key('report_issue_${QuestionIssueType.outdatedLaw.name}')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('report_comment_input')),
        'Zmiana limitu prędkości w nocy.',
      );
      await tester.pumpAndSettle();

      // Najpierw sprawdź kopiowanie diagnostyki
      await tester.ensureVisible(
        find.byKey(const Key('report_copy_diagnostics_button')),
      );
      await tester.tap(find.byKey(const Key('report_copy_diagnostics_button')));
      await tester.pumpAndSettle();

      expect(copiedText, isNotNull);
      expect(copiedText, contains('Pytanie: #${sampleQuestion.id}'));
      expect(copiedText, contains('Nieaktualny przepis'));
      expect(copiedText, contains(QuestionReportService.defaultAppVersion));
      expect(copiedText, contains('Kategoria: B'));
      expect(copiedText, contains('Zmiana limitu prędkości w nocy.'));

      // Następnie wyślij zgłoszenie (zapis + mailto + webhook)
      await tester.ensureVisible(find.byKey(const Key('report_submit_button')));
      await tester.tap(find.byKey(const Key('report_submit_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('question_report_sheet')), findsNothing);
      expect(fakeTransport.launchedMailtos, hasLength(1));
      expect(fakeTransport.launchedMailtos.first.scheme, 'mailto');
      expect(
        fakeTransport.launchedMailtos.first.path,
        'pomoc@naukajazdy.test',
      );
      expect(
        fakeTransport.launchedMailtos.first.toString(),
        contains('${sampleQuestion.id}'),
      );
      expect(fakeTransport.postedWebhooks, hasLength(1));
      expect(
        fakeTransport.postedWebhooks.first.body['questionId'],
        sampleQuestion.id,
      );

      final saved = await QuestionReportService.instance.getSavedReports(
        prefs: prefs,
      );
      expect(saved, hasLength(1));
      expect(saved.first['issueType'], QuestionIssueType.outdatedLaw.name);
    });

    testWidgets(
        'ExamResultsScreen exposes report option on card and inside details sheet without overflow at TextScaler 1.8',
        (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
        AppSettingsNotifier.keyLicenseIndex: 1,
      });

      late SharedPreferences prefs;
      late QuestionModel sampleQuestion;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        sampleQuestion = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .firstWhere((q) => q.mediaType == MediaType.none);
      });

      final results = <Map<String, dynamic>>[
        <String, dynamic>{
          'questionModel': sampleQuestion,
          'questionText': sampleQuestion.getQuestion('pl'),
          'userAnswer': 'Nie',
          'correctAnswer': sampleQuestion.correctAnswer,
          'isCorrect': false,
          'points': 0,
          'pointsPossible': sampleQuestion.points,
          'questionId': sampleQuestion.id.toString(),
          'mediaFile': '',
          'mediaType': 'zdjecie',
          'thematicCategory': sampleQuestion.thematicCategory,
          'explanation': sampleQuestion.explanationPl,
        },
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.8),
              ),
              child: child ?? const SizedBox.shrink(),
            ),
            home: ExamResultsScreen(
              score: 60,
              totalQuestions: 1,
              results: results,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardReportBtn = find.byKey(
        const Key('exam_report_issue_button_1'),
      );
      await tester.ensureVisible(cardReportBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('🚩 Zgłoś #${sampleQuestion.id}'),
        findsOneWidget,
      );

      // Otwarcie arkusza szczegółów pytania i weryfikacja przycisku zgłoszenia w arkuszu
      await tester.tap(find.byKey(const Key('exam_report_question_card_1')));
      await tester.pumpAndSettle();
      final sheetReportBtn = find.byKey(
        const Key('exam_sheet_report_question_button'),
      );
      await tester.ensureVisible(sheetReportBtn);
      expect(
        find.text('🚩 Zgłoś uwagę do pytania #${sampleQuestion.id}'),
        findsOneWidget,
      );
      await tester.tap(sheetReportBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('question_report_sheet')), findsOneWidget);
    });

    testWidgets(
        'QuestionReportSheet renders without overflow at TextScaler 1.8 on 375x812',
        (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.8),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
          home: const Scaffold(
            body: QuestionReportSheet(
              questionId: 404,
              licenseCategory: 'B',
              thematicCategory: 'Pierwszeństwo przejazdu',
              languageCode: 'pl',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('question_report_sheet')), findsOneWidget);
      expect(find.byKey(const Key('report_submit_button')), findsOneWidget);
      expect(
        find.byKey(const Key('report_copy_diagnostics_button')),
        findsOneWidget,
      );
    });
  });
}
