import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/screens/exam_center_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('OfflineRuleBasedAiInstructorService', () {
    test(
        'analyzes signs, category, double-negation, 3-pt weight, and CSV explanation across all 3 quick prompts & follow-ups',
        () async {
      await RoadSignRepository.instance.ensureInitialized();
      final offlineService = OfflineRuleBasedAiInstructorService(
        signRepository: RoadSignRepository.instance,
      );

      const contextB36 = AiQuestionContext(
        questionId: 777,
        questionText:
            'Czy za znakiem B-36 zabrania się zatrzymania pojazdu na chodniku po tej samej stronie drogi?',
        isYesNo: true,
        answerOptions: <String>['Tak', 'Nie'],
        correctAnswer: 'Tak',
        userAnswer: 'Nie',
        points: 3,
        thematicCategory: 'Zatrzymanie i postój',
        explanationPl:
            'Tak. Znak B-36 "zakaz zatrzymywania się" dotyczy również chodnika i pobocza.',
        languageCode: 'pl',
        licenseCode: 'B',
        questionTextPl:
            'Czy za znakiem B-36 zabrania się zatrzymania pojazdu na chodniku po tej samej stronie drogi?',
        optionsPl: <String>['Tak', 'Nie'],
      );

      // 1. Proste słowa + zauważenie błędnej odpowiedzi użytkownika + wyjaśnienie z CSV
      final simpleReply = await offlineService.ask(
        context: contextB36,
        userMessage: AiQuickPrompt.simpleExplanation.keyPl,
        quickPrompt: AiQuickPrompt.simpleExplanation,
      );
      expect(simpleReply.source, AiResponseSource.offlineRuleEngine);
      expect(simpleReply.detectedSignCodes, contains('B-36'));
      expect(simpleReply.text, contains('Poprawna odpowiedź: Tak'));
      expect(simpleReply.text, contains('Wybrałeś odpowiedź **Nie**'));
      expect(simpleReply.text, contains('B-36'));

      // 2. Artykuł Kodeksu Drogowego
      final lawReply = await offlineService.ask(
        context: contextB36,
        userMessage: AiQuickPrompt.trafficCodeArticle.keyPl,
        quickPrompt: AiQuickPrompt.trafficCodeArticle,
      );
      expect(lawReply.citedLaw, contains('Art. 46'));
      expect(lawReply.text, contains('Art. 46'));

      // 3. Pułapki egzaminacyjne (3 pkt + podwójne przeczenie + znaki)
      final trapsReply = await offlineService.ask(
        context: contextB36,
        userMessage: AiQuickPrompt.examTrapsAdvice.keyPl,
        quickPrompt: AiQuickPrompt.examTrapsAdvice,
      );
      expect(trapsReply.text, contains('3 pkt'));
      expect(trapsReply.text, contains('zabrania się'));

      // 4. Własne pytanie o mandat i warianty
      final customFineReply = await offlineService.ask(
        context: contextB36,
        userMessage: 'Ile wynosi mandat za złamanie tego przepisu?',
      );
      expect(customFineReply.text.toLowerCase(), contains('taryfikator'));

      // 5. Wielojęzyczność (EN / DE / UK)
      for (final lang in const <AppLanguage>[
        AppLanguage.en,
        AppLanguage.de,
        AppLanguage.uk,
      ]) {
        final localizedCtx = AiQuestionContext(
          questionId: 101,
          questionText: 'Do you have to yield to the tram?',
          isYesNo: true,
          answerOptions: <String>[
            T.t('Tak', language: lang),
            T.t('Nie', language: lang),
          ],
          correctAnswer: 'Tak',
          points: 3,
          thematicCategory: 'Pierwszeństwo przejazdu',
          explanationPl: 'Tramwaj ma pierwszeństwo na skrzyżowaniu równorzędnym.',
          languageCode: lang.code,
          licenseCode: 'B',
          questionTextPl: 'Czy na skrzyżowaniu równorzędnym ustępujesz tramwajowi?',
        );
        final reply = await offlineService.ask(
          context: localizedCtx,
          userMessage: AiQuickPrompt.trafficCodeArticle.localizedLabel(language: lang),
          quickPrompt: AiQuickPrompt.trafficCodeArticle,
        );
        expect(reply.citedLaw, contains('Art. 25'));
        expect(reply.text.trim(), isNotEmpty);
      }
    });
  });

  group('GeminiAiInstructorService', () {
    const sampleCtx = AiQuestionContext(
      questionId: 42,
      questionText: 'Czy na skrzyżowaniu ze znakiem A-7 należy ustąpić pierwszeństwa?',
      isYesNo: true,
      answerOptions: <String>['Tak', 'Nie'],
      correctAnswer: 'Tak',
      points: 3,
      thematicCategory: 'Pierwszeństwo przejazdu',
      explanationPl: 'Znak A-7 nakazuje ustąpienie pierwszeństwa.',
      languageCode: 'pl',
      licenseCode: 'B',
    );

    test(
        'sends full context with x-goog-api-key header (never query param) and parses response',
        () async {
      late http.Request capturedRequest;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedRequest = request;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'candidates': <Map<String, dynamic>>[
              <String, dynamic>{
                'content': <String, dynamic>{
                  'parts': <Map<String, String>>[
                    <String, String>{
                      'text':
                          'Zgodnie z **Art. 25 PRD** i znakiem **A-7**, musisz ustąpić pierwszeństwa pojazdom na drodze poprzecznej.',
                    },
                  ],
                },
              },
            ],
          }),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      });

      final service = GeminiAiInstructorService(
        apiKey: 'secret-gemini-key',
        httpClient: mockClient,
      );

      final reply = await service.ask(
        context: sampleCtx,
        userMessage: 'Jaki artykuł Kodeksu Drogowego o tym mówi?',
        quickPrompt: AiQuickPrompt.trafficCodeArticle,
      );

      expect(reply.source, AiResponseSource.geminiOnline);
      expect(reply.text, contains('Art. 25 PRD'));
      expect(reply.detectedSignCodes, contains('A-7'));
      expect(reply.citedLaw, contains('Art. 25'));
      expect(capturedRequest.headers['x-goog-api-key'], 'secret-gemini-key');
      expect(capturedRequest.url.toString(), isNot(contains('secret-gemini-key')));

      final sysText = capturedBody['system_instruction']['parts'][0]['text'] as String;
      expect(sysText, contains('ID pytania: 42'));
      expect(sysText, contains('Waga punktowa: 3 pkt'));
      expect(sysText, contains('Pierwszeństwo przejazdu'));
      expect(sysText, contains('Znak A-7 nakazuje ustąpienie pierwszeństwa.'));
    });

    test('falls back cleanly to OfflineRuleBasedAiInstructorService on network error',
        () async {
      final failingClient = MockClient(
        (_) async => http.Response('{"error":"quota"}', 503),
      );
      final service = GeminiAiInstructorService(
        apiKey: 'secret-gemini-key',
        httpClient: failingClient,
        fallbackService: const OfflineRuleBasedAiInstructorService(),
      );

      final reply = await service.ask(
        context: sampleCtx,
        userMessage: AiQuickPrompt.simpleExplanation.keyPl,
        quickPrompt: AiQuickPrompt.simpleExplanation,
      );

      expect(reply.source, AiResponseSource.offlineRuleEngine);
      expect(reply.text, contains('Poprawna odpowiedź'));
      expect(reply.detectedSignCodes, contains('A-7'));
    });

    test('throws AiInstructorException when missing key and no fallback is configured',
        () async {
      final service = GeminiAiInstructorService(
        apiKey: '',
        fallbackService: null,
      );
      await expectLater(
        service.ask(context: sampleCtx, userMessage: 'Dlaczego?'),
        throwsA(isA<AiInstructorException>()),
      );
    });
  });

  group('QuestionScreen (Tryb Nauki) AI Instructor Integration', () {
    testWidgets(
        'renders "✨ Zapytaj AI Instruktora" PRO button under each question and opens ModalBottomSheet chat with full context & 3 quick prompts',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late QuestionModel sampleQ;
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
        sampleQ = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .firstWhere(
              (q) =>
                  q.mediaType == MediaType.none &&
                  q.points == 3 &&
                  q.explanationPl.trim().isNotEmpty,
            );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[],
            questionIds: <int>[sampleQ.id],
            akutlanyIndexPyt: 0,
            indexKategorii: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('question_ask_ai_button')), findsOneWidget);
      expect(find.text('✨ Zapytaj AI Instruktora'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('question_ask_ai_button')),
          matching: find.text('PRO'),
        ),
        findsOneWidget,
      );

      // Otwieramy dolny arkusz czatu AI Instruktora
      await tester.ensureVisible(find.byKey(const Key('question_ask_ai_button')));
      await tester.tap(find.byKey(const Key('question_ask_ai_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ai_instructor_sheet')), findsOneWidget);
      expect(find.text('Wirtualny AI Instruktor WORD'), findsOneWidget);

      // Wszystkie 3 Quick Prompts są widoczne od razu
      expect(find.text('Wytłumacz mi to prostymi słowami'), findsOneWidget);
      expect(
        find.text('Jaki artykuł Kodeksu Drogowego o tym mówi?'),
        findsOneWidget,
      );
      expect(
        find.text('Na co uważać w podobnych pytaniach na egzaminie?'),
        findsOneWidget,
      );

      // Rozwijamy kontekst pytania w arkuszu i weryfikujemy przekazane dane
      await tester.tap(find.byKey(const Key('ai_context_toggle_button')));
      await tester.pumpAndSettle();
      expect(find.text(sampleQ.explanationPl.trim()), findsOneWidget);

      // Klikamy Quick Prompt o artykuł Kodeksu Drogowego
      await tester.tap(
        find.byKey(const Key('ai_quick_prompt_trafficCodeArticle')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Podstawa prawna:'), findsOneWidget);

      // Wpisujemy własne pytanie kursanta
      await tester.enterText(
        find.byKey(const Key('ai_instructor_input_field')),
        'Na co szczególnie uważać?',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('ai_instructor_send_button')));
      await tester.pumpAndSettle();

      final chatScrollable = find
          .descendant(
            of: find.byKey(const Key('ai_instructor_sheet')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Na co szczególnie uważać?'),
        -150,
        scrollable: chatScrollable,
      );
      expect(find.text('Na co szczególnie uważać?'), findsOneWidget);
    });
  });

  group('ExamResultsScreen & ExamQuestionScreen AI Instructor Integration', () {
    testWidgets(
        'ExamResultsScreen shows AI Instructor PRO button in summary cards and question details sheet',
        (tester) async {
      tester.view.physicalSize = const Size(500, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      late QuestionModel wrongQ;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
        wrongQ = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .firstWhere(
              (q) =>
                  q.mediaType == MediaType.none &&
                  q.points == 3 &&
                  q.explanationPl.trim().isNotEmpty,
            );
      });

      final wrongChoice = wrongQ.isYesNo
          ? (wrongQ.correctAnswer == 'Tak' ? 'Nie' : 'Tak')
          : (wrongQ.correctAnswer == 'A' ? 'B' : 'A');

      final results = <Map<String, dynamic>>[
        <String, dynamic>{
          'questionModel': wrongQ,
          'questionText': wrongQ.getQuestion('pl'),
          'userAnswer': wrongChoice,
          'correctAnswer': wrongQ.correctAnswer,
          'isCorrect': false,
          'points': 0,
          'pointsPossible': wrongQ.points,
          'questionId': wrongQ.id.toString(),
          'mediaFile': '',
          'mediaType': 'zdjecie',
          'thematicCategory': wrongQ.thematicCategory,
          'explanation': wrongQ.explanationPl,
        },
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appRouterProvider.overrideWith(
              (ref) => createAppRouter(ref, initialLocation: '/exam'),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ExamCenterScreen)),
      );
      container.read(appRouterProvider).push(
            '/exam/results',
            extra: TestResultsRouteArgs(
              score: 0,
              totalQuestions: 1,
              results: results,
              kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
            ),
          );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('exam_summary_ask_ai_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('exam_report_ai_button_1')),
        findsOneWidget,
      );

      // Otwieramy czat bezpośrednio z kafelka pytania w podsumowaniu egzaminu
      await tester.ensureVisible(
        find.byKey(const Key('exam_report_ai_button_1')),
      );
      await tester.tap(find.byKey(const Key('exam_report_ai_button_1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ai_instructor_sheet')), findsOneWidget);
      // AI zauważa błędną odpowiedź kursanta od razu w powitaniu
      expect(find.textContaining('Wybrałeś odpowiedź'), findsNothing);
      expect(find.textContaining(wrongQ.correctAnswer), findsWidgets);

      // Zamykamy arkusz AI i sprawdzamy też przycisk wewnątrz szczegółów pytania
      await tester.tap(find.byKey(const Key('ai_instructor_close_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('exam_report_question_card_1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('exam_sheet_ask_ai_button')),
        findsOneWidget,
      );
    });

    testWidgets(
        'ExamQuestionScreen reveals AI Instructor button only in Training mode after confirming answer',
        (tester) async {
      tester.view.physicalSize = const Size(500, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late int questionLp;
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        final repo = QuestionRepository.instance;
        final model = repo.getAllQuestionsForLicense('B').firstWhere(
              (q) =>
                  !q.isYesNo &&
                  q.mediaType == MediaType.none &&
                  q.explanationPl.trim().isNotEmpty,
            );
        questionLp = model.lp;
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ExamQuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: <int>[questionLp],
            akutlanyIndexPyt: 0,
            indexTestu: -1,
            currentScore: 0,
            examMode: ExamSimulationMode.training,
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();
      await tester.pump();

      // Przed wyborem/zatwierdzeniem odpowiedzi przycisk AI jest ukryty
      expect(
        find.byKey(const Key('exam_training_ask_ai_button')),
        findsNothing,
      );

      await tester.ensureVisible(find.byKey(const ValueKey('abc_option_1')));
      await tester.tap(find.byKey(const ValueKey('abc_option_1')));
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('exam_confirm_answer_button')),
      );
      await tester.tap(find.byKey(const Key('exam_confirm_answer_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.byKey(const Key('exam_training_ask_ai_button')),
        findsOneWidget,
      );
    });
  });
}
