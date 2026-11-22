import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/screens/exam_center_screen.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('ExamResultsScreen analytics helpers', () {
    test('analyzeCategoryPointLosses groups and sorts lost points with Polish plurals',
        () {
      final sampleResults = <Map<String, dynamic>>[
        {
          'questionId': '101',
          'isCorrect': false,
          'points': 0,
          'pointsPossible': 3,
          'thematicCategory': 'Pierwszeństwo przejazdu',
        },
        {
          'questionId': '102',
          'isCorrect': false,
          'points': 0,
          'pointsPossible': 3,
          'thematicCategory': 'Pierwszeństwo przejazdu',
        },
        {
          'questionId': '103',
          'isCorrect': false,
          'points': 0,
          'pointsPossible': 3,
          'thematicCategory': 'Znaki zakazu',
        },
        {
          'questionId': '104',
          'isCorrect': false,
          'points': 0,
          'pointsPossible': 2,
          'thematicCategory': 'Znaki zakazu',
        },
        {
          'questionId': '105',
          'isCorrect': true,
          'points': 3,
          'pointsPossible': 3,
          'thematicCategory': 'Pierwsza pomoc',
        },
      ];

      final losses = analyzeCategoryPointLosses(sampleResults);
      expect(losses, hasLength(2));
      expect(losses[0].categoryName, 'Pierwszeństwo przejazdu');
      expect(losses[0].lostPoints, 6);
      expect(losses[0].wrongCount, 2);
      expect(
        losses[0].formattedSummary,
        'Pierwszeństwo przejazdu: -6 pkt (2 błędy za 3 pkt)',
      );

      expect(losses[1].categoryName, 'Znaki zakazu');
      expect(losses[1].lostPoints, 5);
      expect(
        losses[1].formattedSummary,
        'Znaki zakazu: -5 pkt (1 błąd za 3 pkt, 1 błąd za 2 pkt)',
      );

      expect(
        extractWrongExamQuestionIds(sampleResults),
        equals(<int>[101, 102, 103, 104]),
      );
      expect(formatExamDuration(const Duration(minutes: 12, seconds: 4)), '12m 04s');
      expect(formatExamDuration(null), '—');
    });
  });

  group('ExamResultsScreen UI & actions', () {
    testWidgets(
      'shows failed header with missing points, ring chart, category loss breakdown, 3 filters and practices wrong questions',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_completed': true,
          'kategoriaIndex': LicenseCategory.b.legacyIndex,
          'jezykIndex': AppLanguage.pl.legacyIndex,
        });

        late SharedPreferences prefs;
        late List<QuestionModel> noMediaB;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          noMediaB = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .where((q) => q.mediaType == MediaType.none)
              .toList();
        });

        final wrongQ1 = noMediaB[0];
        final wrongQ2 = noMediaB[1];
        final rightQ = noMediaB[2];

        // Tworzymy 32-pytaniowy raport z 63/74 pkt (zabrakło 5 pkt do progu 68).
        final results = <Map<String, dynamic>>[
          {
            'questionText': wrongQ1.getQuestion('pl'),
            'userAnswer': 'Brak',
            'correctAnswer': wrongQ1.correctAnswer,
            'isCorrect': false,
            'points': 0,
            'pointsPossible': 3,
            'questionId': wrongQ1.id.toString(),
            'mediaFile': '',
            'mediaType': 'zdjecie',
            'thematicCategory': 'Pierwszeństwo przejazdu',
            'explanation': wrongQ1.explanationPl,
          },
          {
            'questionText': wrongQ2.getQuestion('pl'),
            'userAnswer': wrongQ2.isYesNo ? 'Nie' : 'B',
            'correctAnswer': wrongQ2.correctAnswer,
            'isCorrect': false,
            'points': 0,
            'pointsPossible': 3,
            'questionId': wrongQ2.id.toString(),
            'mediaFile': '',
            'mediaType': 'zdjecie',
            'thematicCategory': 'Pierwszeństwo przejazdu',
            'explanation': wrongQ2.explanationPl,
          },
          for (int i = 2; i < 32; i++)
            {
              'questionText': rightQ.getQuestion('pl'),
              'userAnswer': rightQ.correctAnswer,
              'correctAnswer': rightQ.correctAnswer,
              'isCorrect': i != 2 && i != 3,
              'points': (i == 2 || i == 3) ? 0 : 2,
              'pointsPossible': i < 16 ? 3 : 2,
              'questionId': rightQ.id.toString(),
              'mediaFile': '',
              'mediaType': 'zdjecie',
              'thematicCategory': (i == 2 || i == 3)
                  ? 'Prędkość i hamowanie'
                  : 'Znaki nakazu',
              'explanation': rightQ.explanationPl,
            },
        ];

        final wrongCount = results.where((r) => r['isCorrect'] != true).length;
        final correctCount = 32 - wrongCount;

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
                score: 63,
                totalQuestions: 32,
                results: results,
                elapsedDuration: const Duration(minutes: 11, seconds: 5),
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
              ),
            );
        await tester.pumpAndSettle();

        // 1. Nagłówek wyniku + CircularPercentIndicator.
        expect(find.text('EGZAMIN NIEZDANY'), findsOneWidget);
        expect(
          find.text('Zabrakło Ci tylko 5 pkt do progu 68 pkt'),
          findsOneWidget,
        );
        expect(find.byType(CircularPercentIndicator), findsOneWidget);
        expect(find.text('63 / 74'), findsOneWidget);
        expect(find.text('$correctCount / 32'), findsOneWidget);
        expect(find.text('11m 05s'), findsOneWidget);

        // 2. Rozbicie strat punktowych na działy tematyczne.
        expect(find.text('Analiza strat punktowych'), findsOneWidget);
        expect(
          find.text('Pierwszeństwo przejazdu: -6 pkt (2 błędy za 3 pkt)'),
          findsOneWidget,
        );
        expect(
          find.text('Prędkość i hamowanie: -6 pkt (2 błędy za 3 pkt)'),
          findsOneWidget,
        );

        // 3. Filtry: Wszystkie (32) / Tylko błędy (4) / Pytania za 3 pkt.
        expect(find.text('Wszystkie (32)'), findsOneWidget);
        expect(find.text('Tylko błędy ($wrongCount)'), findsOneWidget);
        expect(find.text('Pytania za 3 pkt'), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('exam_filter_mistakes')));
        await tester.tap(find.byKey(const Key('exam_filter_mistakes')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('exam_report_question_card_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('exam_report_question_card_32')),
          findsNothing,
        );

        await tester.tap(find.byKey(const Key('exam_filter_three_pts')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('exam_report_question_card_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('exam_report_question_card_32')),
          findsNothing,
        );

        // 4. „Przećwicz teraz błędy z tego egzaminu” uruchamia QuestionScreen wyłącznie z błędnymi pytaniami.
        await tester.tap(find.byKey(const Key('exam_practice_mistakes_button')));
        await tester.pumpAndSettle();

        final questionScreen =
            tester.widget<QuestionScreen>(find.byType(QuestionScreen));
        final expectedWrongIds = extractWrongExamQuestionIds(results);
        expect(questionScreen.questionIds, equals(expectedWrongIds));

        await tester.tap(find.byIcon(Icons.arrow_back_ios));
        await tester.pumpAndSettle();
        expect(find.byType(ExamResultsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'shows EGZAMIN ZDANY 🎉 on passing exam, starts new random exam and returns to menu',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_completed': true,
          'kategoriaIndex': LicenseCategory.b.legacyIndex,
          'jezykIndex': AppLanguage.pl.legacyIndex,
        });

        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
        });

        final perfectResults = List<Map<String, dynamic>>.generate(
          32,
          (i) => {
            'questionText': 'Pytanie $i',
            'userAnswer': 'Tak',
            'correctAnswer': 'Tak',
            'isCorrect': true,
            'points': i < 16 ? 3 : (i < 26 ? 2 : 1),
            'pointsPossible': i < 16 ? 3 : (i < 26 ? 2 : 1),
            'questionId': '${200 + i}',
            'mediaFile': '',
            'mediaType': 'zdjecie',
            'thematicCategory': 'Znaki informacyjne',
          },
        );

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
        final router = container.read(appRouterProvider);
        router.push(
          '/exam/results',
          extra: TestResultsRouteArgs(
            score: 74,
            totalQuestions: 32,
            results: perfectResults,
            elapsedDuration: const Duration(minutes: 9, seconds: 15),
            kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('EGZAMIN ZDANY 🎉'), findsOneWidget);
        expect(find.text('74 / 74'), findsOneWidget);
        expect(find.text('32 / 32'), findsOneWidget);
        expect(find.byKey(const Key('exam_no_losses_card')), findsOneWidget);

        // Przy braku błędów przycisk przećwiczenia błędów jest nieaktywny.
        final practiceBtn = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('exam_practice_mistakes_button')),
        );
        expect(practiceBtn.onPressed, isNull);

        // „Nowy egzamin losowy” losuje nowy 32-pytaniowy egzamin i uruchamia TestQuestion.
        await tester.tap(find.byKey(const Key('exam_new_random_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final newExam = tester.widget<TestQuestion>(find.byType(TestQuestion));
        expect(newExam.indexTestu, -1);
        expect(newExam.index, hasLength(32));

        Navigator.of(tester.element(find.byType(TestQuestion))).pop();
        await tester.pumpAndSettle();

        // „Powrót do menu” wraca z raportu poegzaminacyjnego do /exam.
        router.push(
          '/exam/results',
          extra: TestResultsRouteArgs(
            score: 70,
            totalQuestions: 32,
            results: perfectResults,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('exam_back_to_menu_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ExamResultsScreen), findsNothing);
        expect(find.byType(ExamCenterScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tapping a question opens full ModalBottomSheet with ExamMediaViewer, full A/B/C texts, colored badges, explanation and favorite heart toggle',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_completed': true,
          'kategoriaIndex': LicenseCategory.b.legacyIndex,
          'jezykIndex': AppLanguage.pl.legacyIndex,
        });

        late SharedPreferences prefs;
        late QuestionModel abcQuestion;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          abcQuestion = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere(
                (q) =>
                    !q.isYesNo &&
                    q.mediaType == MediaType.none &&
                    q.explanationPl.trim().isNotEmpty &&
                    q.getAnswers('pl').length == 3,
              );
        });

        final answers = abcQuestion.getAnswers('pl');
        final String wrongLetter =
            abcQuestion.correctAnswer.trim().toUpperCase() == 'A' ? 'B' : 'A';
        final String rightLetter =
            abcQuestion.correctAnswer.trim().toUpperCase();

        final resultWithModel = <Map<String, dynamic>>[
          {
            'questionModel': abcQuestion,
            'questionText': abcQuestion.getQuestion('pl'),
            'userAnswer': wrongLetter,
            'correctAnswer': rightLetter,
            'isCorrect': false,
            'points': 0,
            'pointsPossible': abcQuestion.points,
            'questionId': abcQuestion.id.toString(),
            'mediaFile': abcQuestion.mediaFileName,
            'mediaType': 'zdjecie',
            'thematicCategory': abcQuestion.thematicCategory,
            'explanation': abcQuestion.explanationPl,
            'answers': answers,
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
                results: resultWithModel,
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
              ),
            );
        await tester.pumpAndSettle();

        // Klikamy kartę pytania na liście wyników.
        await tester.ensureVisible(
          find.byKey(const Key('exam_report_question_card_1')),
        );
        await tester.tap(find.byKey(const Key('exam_report_question_card_1')));
        await tester.pumpAndSettle();

        // Pełnowymiarowy ModalBottomSheet z mediami, treścią, punktacją, pełnymi odpowiedziami A/B/C, oznaczeniami i wyjaśnieniem.
        expect(
          find.byKey(const Key('exam_question_details_sheet')),
          findsOneWidget,
        );
        expect(find.byType(ExamMediaViewer), findsOneWidget);
        expect(find.text(abcQuestion.getQuestion('pl')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('exam_sheet_points_badge')),
            matching: find.text('${abcQuestion.points} pkt'),
          ),
          findsOneWidget,
        );

        for (final answerText in answers) {
          expect(find.text(answerText), findsOneWidget);
        }

        expect(find.text('Twoja odpowiedź (✗)'), findsOneWidget);
        expect(find.text('Poprawna odpowiedź (✓)'), findsOneWidget);
        expect(find.byType(ExamExplanationCard), findsOneWidget);
        expect(find.textContaining(abcQuestion.explanationPl), findsOneWidget);

        // Przycisk serduszka zapisuje pytanie do ulubionych w ProgressRepository.
        expect(
          ProgressRepository.instance.isQuestionFavorite(
            abcQuestion.id,
            licenseCode: 'B',
          ),
          isFalse,
        );
        await tester.tap(find.byKey(const Key('exam_result_favorite_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();

        expect(
          ProgressRepository.instance.isQuestionFavorite(
            abcQuestion.id,
            licenseCode: 'B',
          ),
          isTrue,
        );

        // Zamknięcie arkusza i ponowne otwarcie potwierdza utrzymanie ulubionego serduszka.
        await tester.tap(find.byKey(const Key('exam_sheet_close_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('exam_question_details_sheet')),
          findsNothing,
        );

        await tester.tap(find.byKey(const Key('exam_report_question_card_1')));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Usuń z ulubionych'), findsOneWidget);
      },
    );
  });
}
