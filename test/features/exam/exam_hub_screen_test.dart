import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_history_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    ExamHistoryRepository.instance.resetCache();
  });

  group('ExamHubScreen & Multi-Format Simulator', () {
    testWidgets(
      'displays all 4 exam formats, renders green ring on >= 92% (68/74) and launches Sprint (10 q / 25 pts)',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1150);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Zestaw 1: dokładnie 68/74 (92% -> zielony pierścień).
        // Zestaw 2: 67/74 (91% -> czerwony pierścień).
        SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_completed': true,
          'kategoriaIndex': LicenseCategory.b.legacyIndex,
          'jezykIndex': AppLanguage.pl.legacyIndex,
          'test_result_kat_${LicenseCategory.b.legacyIndex}_index_0':
              jsonEncode({'score': 68, 'maxPoints': 74}),
          'test_result_kat_${LicenseCategory.b.legacyIndex}_index_1':
              jsonEncode({'score': 67, 'maxPoints': 74}),
          'sudden_death_best_streak_kat_${LicenseCategory.b.legacyIndex}': 7,
        });

        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          await RoadSignRepository.instance.ensureInitialized();
        });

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

        expect(find.byType(ExamHubScreen), findsOneWidget);

        // 1. Pełny Egzamin Państwowy WORD (32 pytania / 74 pkt)
        expect(
          find.textContaining('Pełny Egzamin Państwowy WORD (32 pytania / 74 pkt)'),
          findsOneWidget,
        );
        // 2. Szybki Sprint Egzaminacyjny (10 pytań / 25 pkt)
        expect(find.byKey(const Key('exam_sprint_card')), findsOneWidget);
        expect(find.text('10 PYTAŃ / 25 PKT'), findsOneWidget);
        expect(find.text('Szybki Sprint Egzaminacyjny'), findsOneWidget);
        // 3. Nagła Śmierć (Sudden Death) z rekordem serii
        expect(find.byKey(const Key('exam_sudden_death_card')), findsOneWidget);
        expect(find.text('Egzamin „Nagła Śmierć"'), findsOneWidget);
        expect(find.text('Rekord serii: 7 pyt.'), findsOneWidget);

        // 4. Siatka Zestawów 1-40: zielony pierścień dla >= 92% (68/74), czerwony dla 67/74 (91%).
        await tester.scrollUntilVisible(
          find.byKey(const Key('training_set_card_0')),
          300,
          maxScrolls: 60,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('92%'), findsOneWidget);
        expect(find.text('91%'), findsOneWidget);

        final ringPass = tester.widget<CircularProgressIndicator>(
          find.byKey(const Key('training_set_ring_0')),
        );
        final ringFail = tester.widget<CircularProgressIndicator>(
          find.byKey(const Key('training_set_ring_1')),
        );
        expect(ringPass.color, AppColorExtension.light.success);
        expect(ringFail.color, AppColorExtension.light.error);

        // Uruchamiamy Szybki Sprint Egzaminacyjny -> 10 pytań (6 Tak/Nie + 4 A/B/C, 25 pkt).
        await tester.scrollUntilVisible(
          find.byKey(const Key('exam_sprint_start_button')),
          -250,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('exam_sprint_start_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final sprintQuestion =
            tester.widget<ExamQuestionScreen>(find.byType(ExamQuestionScreen));
        expect(sprintQuestion.indexTestu, -2);
        expect(sprintQuestion.examFormat, ExamFormat.sprint);
        expect(sprintQuestion.index, hasLength(10));

        int totalSprintPoints = 0;
        for (int i = 0; i < 10; i++) {
          final q = QuestionRepository.instance
              .getQuestionByCsvRow(sprintQuestion.index[i]);
          expect(q, isNotNull);
          expect(q!.isYesNo, i < 6);
          totalSprintPoints += q.points;
        }
        expect(totalSprintPoints, 25);
      },
    );

    testWidgets(
      'Sudden Death ends immediately on first mistake, updates personal best streak record and renders Sudden Death summary',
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
          'sudden_death_best_streak_kat_${LicenseCategory.b.legacyIndex}': 1,
        });

        late SharedPreferences prefs;
        late List<QuestionModel> noMediaQuestions;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          noMediaQuestions = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .where((q) => q.isYesNo && q.mediaType == MediaType.none)
              .take(5)
              .toList();
          expect(noMediaQuestions.length, greaterThanOrEqualTo(3));
        });

        final router = GoRouter(
          initialLocation: '/sd',
          routes: [
            GoRoute(
              path: '/sd',
              builder: (_, __) => ExamQuestionScreen(
                index: noMediaQuestions.map((q) => q.lp).toList(),
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: -3,
                currentScore: 0,
                examMode: ExamSimulationMode.officialWord,
                examFormat: ExamFormat.suddenDeath,
                suddenDeathInitialBest: 1,
              ),
            ),
            GoRoute(
              path: '/exam/simulation/:testIndex',
              builder: (_, state) {
                final extra = state.extra! as TestSimulationRouteArgs;
                final int idx = int.parse(state.pathParameters['testIndex']!);
                return ExamQuestionScreen(
                  key: ValueKey('sd_${extra.currentPos}'),
                  kategoriaPrawaJazdy: extra.kategoriaPrawaJazdy,
                  index: extra.index,
                  akutlanyIndexPyt: extra.currentPos,
                  indexTestu: idx,
                  currentScore: extra.currentScore,
                  resultsList: extra.resultsList,
                  examMode: extra.examMode,
                  examFormat: extra.examFormat,
                  suddenDeathInitialBest: extra.suddenDeathInitialBest,
                  examStartedAt: extra.examStartedAt,
                );
              },
            ),
            GoRoute(
              path: '/exam/results',
              builder: (_, state) {
                final extra = state.extra! as TestResultsRouteArgs;
                return ExamResultsScreen(
                  score: extra.score,
                  totalQuestions: extra.totalQuestions,
                  results: extra.results,
                  elapsedDuration: extra.elapsedDuration,
                  kategoriaPrawaJazdy: extra.kategoriaPrawaJazdy,
                  examMode: extra.examMode,
                  examFormat: extra.examFormat,
                  suddenDeathBestStreak: extra.suddenDeathBestStreak,
                  isNewRecord: extra.isNewRecord,
                );
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );

        Future<void> waitQuestionLoaded() async {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 250)),
          );
          await tester.pump();
          await tester.pump();
        }

        // Pytanie 1 (indeks 0): odpowiadamy POPRAWNIE -> seria rośnie do 1.
        await waitQuestionLoaded();
        expect(find.textContaining('Seria: 0 • Rekord: 1'), findsOneWidget);
        final String rightKey0 = noMediaQuestions[0].correctAnswer.contains('Tak')
            ? 'yes_no_option_2'
            : 'yes_no_option_1';
        await tester.ensureVisible(find.byKey(Key(rightKey0)));
        await tester.tap(find.byKey(Key(rightKey0)));
        await tester.pump();
        await tester.ensureVisible(find.byKey(const Key('exam_next_button')));
        await tester.tap(find.byKey(const Key('exam_next_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();

        // Pytanie 2 (indeks 1): odpowiadamy POPRAWNIE -> seria 2 (pobija rekord 1!).
        await waitQuestionLoaded();
        expect(find.textContaining('Seria: 1 • Rekord: 1'), findsOneWidget);
        final String rightKey1 = noMediaQuestions[1].correctAnswer.contains('Tak')
            ? 'yes_no_option_2'
            : 'yes_no_option_1';
        await tester.ensureVisible(find.byKey(Key(rightKey1)));
        await tester.tap(find.byKey(Key(rightKey1)));
        await tester.pump();
        await tester.ensureVisible(find.byKey(const Key('exam_next_button')));
        await tester.tap(find.byKey(const Key('exam_next_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();

        // Pytanie 3 (indeks 2): odpowiadamy BŁĘDNIE -> NATYCHMIASTOWY KONIEC MIMO ŻE W TALII SĄ JESZCZE PYTANIA!
        await waitQuestionLoaded();
        expect(find.textContaining('Seria: 2 • Rekord: 2'), findsOneWidget);
        final String wrongKey2 = noMediaQuestions[2].correctAnswer.contains('Tak')
            ? 'yes_no_option_1'
            : 'yes_no_option_2';
        await tester.ensureVisible(find.byKey(Key(wrongKey2)));
        await tester.tap(find.byKey(Key(wrongKey2)));
        await tester.pump();
        await tester.ensureVisible(find.byKey(const Key('exam_next_button')));
        await tester.tap(find.byKey(const Key('exam_next_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ExamResultsScreen), findsOneWidget);
        expect(
          find.byKey(const Key('sudden_death_result_hero_card')),
          findsOneWidget,
        );
        expect(find.text('NOWY REKORD SERII 🏆'), findsOneWidget);
        expect(
          find.text('Bezbłędna seria: 2 pytań • Rekord: 2'),
          findsOneWidget,
        );
        expect(
          ExamFormatStatsStore.readSuddenDeathBestStreak(
            prefs,
            LicenseCategory.b.legacyIndex,
          ),
          2,
        );
        // Nagła Śmierć nie nadpisuje 74-punktowej historii egzaminów WORD.
        expect(ExamHistoryRepository.instance.getAttempts(), isEmpty);
      },
    );

    testWidgets(
      'Sprint ExamResultsScreen evaluates passing score 23/25 (>= 92%) cleanly',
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
        });
        final prefs = await SharedPreferences.getInstance();

        final sprintResults = List<Map<String, dynamic>>.generate(
          10,
          (i) => {
            'questionText': 'Sprint pytanie $i',
            'userAnswer': i == 9 ? 'Nie' : 'Tak',
            'correctAnswer': 'Tak',
            'isCorrect': i != 9,
            'points': i == 9 ? 0 : (i < 6 ? 2 : 3),
            'pointsPossible': i == 9 ? 2 : (i < 6 ? 2 : 3),
            'questionId': '${500 + i}',
            'mediaFile': '',
            'mediaType': 'zdjecie',
            'thematicCategory': 'Pierwszeństwo przejazdu',
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamResultsScreen(
                score: 23,
                totalQuestions: 10,
                results: sprintResults,
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                examFormat: ExamFormat.sprint,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Raport ze Sprintu 10/25'), findsOneWidget);
        expect(find.text('EGZAMIN ZDANY 🎉'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('exam_result_ring_score')),
            matching: find.text('23 / 25'),
            matchRoot: true,
          ),
          findsOneWidget,
        );
        expect(find.text('Próg Sprint'), findsOneWidget);
        expect(find.text('Nowy Sprint (10 pytań)'), findsOneWidget);
      },
    );
  });
}
