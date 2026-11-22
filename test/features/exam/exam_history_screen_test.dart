import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_history_screen.dart';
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
    ExamHistoryRepository.instance.resetCache();
  });

  group('ExamHistoryScreen UI & End-to-End Recording', () {
    testWidgets(
      'renders fl_chart with 68 pt green passing line, 10/20 window switch, metrics and mistake review action',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1200);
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
        late int wrongId;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          await RoadSignRepository.instance.ensureInitialized();

          wrongId = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => q.mediaType == MediaType.none)
              .id;

          final baseDate = DateTime(2026, 11, 1, 10, 0);
          // 12 podejść dla kategorii B:
          // Pierwsze 7 słabsze; ostatnie 5: 65, 68, 70, 74, 73 -> średnia = 350 / 5 = 70.0
          // Łącznie zdanych >= 68: 5 z 12 (68, 70, 74, 73 i 69 na #5) -> niech będzie dokładnie:
          final scores = <int>[50, 56, 60, 62, 69, 64, 66, 65, 68, 70, 74, 73];
          final durations = <int>[720, 690, 650, 640, 600, 580, 550, 510, 480, 305, 420, 460];

          for (int i = 0; i < scores.length; i++) {
            await ExamHistoryRepository.instance.recordAttempt(
              id: 'b_${i + 1}',
              date: baseDate.add(Duration(hours: i * 4)),
              licenseCategory: 'B',
              score: scores[i],
              durationSeconds: durations[i],
              wrongQuestionIds: i == scores.length - 1
                  ? <int>[wrongId]
                  : (scores[i] < 74 ? <int>[wrongId] : const <int>[]),
              testIndex: i % 2 == 0 ? -1 : i,
              prefs: prefs,
            );
          }

          // Dodatkowe podejście dla Kat. A (nie miesza się domyślnie w Kat. B)
          await ExamHistoryRepository.instance.recordAttempt(
            id: 'a_1',
            date: baseDate.add(const Duration(days: 5)),
            licenseCategory: 'A',
            score: 71,
            durationSeconds: 250,
            prefs: prefs,
          );
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ExamHistoryScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Historia egzaminów WORD'), findsOneWidget);

        // 1. Wykres liniowy fl_chart dla ostatnich 20 wyników (tu 12 dla Kat. B) z zieloną linią odcięcia 68 pkt.
        final lineChart = tester.widget<LineChart>(find.byType(LineChart));
        final spots = lineChart.data.lineBarsData.single.spots;
        expect(spots, hasLength(12));
        expect(spots.last.y, 73.0);

        final hLines = lineChart.data.extraLinesData.horizontalLines;
        expect(hLines, hasLength(1));
        expect(hLines.single.y, 68.0);
        expect(hLines.single.color, AppColors.success);
        expect(find.text('Próg zdawalności WORD: 68 pkt'), findsOneWidget);

        // Przełącznik 10 / 20 ogranicza wykres do ostatnich 10 wyników.
        await tester.tap(find.byKey(const Key('exam_history_window_10')));
        await tester.pumpAndSettle();
        final lineChart10 = tester.widget<LineChart>(find.byType(LineChart));
        expect(lineChart10.data.lineBarsData.single.spots, hasLength(10));

        // 2. Kluczowe metryki dla Kat. B:
        // Średnia ost. 5: (65+68+70+74+73)/5 = 70
        // Zdane: 5 z 12 (69, 68, 70, 74, 73) -> 41.7%
        // Najlepszy wynik: 74 / 74 pkt
        // Najszybszy czas: 305s -> 5m 05s
        expect(
          find.descendant(
            of: find.byKey(const Key('exam_history_avg5_value')),
            matching: find.text('70 / 74 pkt'),
            matchRoot: true,
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('exam_history_pass_rate_value')),
            matching: find.text('41.7%'),
            matchRoot: true,
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('exam_history_best_score_value')),
            matching: find.text('74 / 74 pkt'),
            matchRoot: true,
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('exam_history_fastest_time_value')),
            matching: find.text('5m 05s'),
            matchRoot: true,
          ),
          findsOneWidget,
        );

        // Przełączenie filtra na "Wszystkie" uwzględnia także Kat. A (najszybszy czas 250s = 4m 10s).
        await tester.tap(find.byKey(const Key('exam_history_filter_ALL')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const Key('exam_history_fastest_time_value')),
            matching: find.text('4m 10s'),
            matchRoot: true,
          ),
          findsOneWidget,
        );

        // Powrót do Kat. B i kliknięcie „Powtórz (1)” otwiera QuestionScreen z błędnym pytaniem.
        await tester.tap(find.byKey(const Key('exam_history_filter_B')));
        await tester.pumpAndSettle();

        final firstMistakeBtn = find.text('Powtórz (1)').first;
        await tester.ensureVisible(firstMistakeBtn);
        await tester.tap(firstMistakeBtn);
        await tester.pumpAndSettle();

        final questionScreen =
            tester.widget<QuestionScreen>(find.byType(QuestionScreen));
        expect(questionScreen.questionIds, equals(<int>[wrongId]));
      },
    );

    testWidgets(
      'completing multiple exams appends ExamAttempt history without overwriting and is reachable via /exam',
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
        late QuestionModel noMediaBasic;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          await RoadSignRepository.instance.ensureInitialized();

          // Wcześniejsze zapisane podejście losowe (-1) przed nowym testem:
          await ExamHistoryRepository.instance.recordAttempt(
            id: 'earlier_random',
            date: DateTime(2026, 11, 9, 18, 0),
            licenseCategory: 'B',
            score: 69,
            durationSeconds: 420,
            testIndex: -1,
            prefs: prefs,
          );

          noMediaBasic = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => q.isYesNo && q.mediaType == MediaType.none);
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(
          tester.element(find.byType(Scaffold).first),
        );
        final router = container.read(appRouterProvider);

        // Przechodzimy do centrum egzaminów i uruchamiamy krótką 1-pytaniową symulację losową (-1).
        router.go('/exam');
        await tester.pumpAndSettle();
        expect(find.byType(ExamCenterScreen), findsOneWidget);

        router.push(
          '/exam/simulation/-1',
          extra: TestSimulationRouteArgs(
            kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
            index: <int>[noMediaBasic.lp],
            currentPos: 0,
            currentScore: 0,
            examMode: ExamSimulationMode.officialWord,
            examStartedAt: DateTime.now().subtract(const Duration(seconds: 95)),
          ),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        // Wybieramy poprawną odpowiedź i kończymy podejście:
        final String rightOptionKey =
            noMediaBasic.correctAnswer.contains('Tak')
                ? 'yes_no_option_2'
                : 'yes_no_option_1';
        await tester.ensureVisible(find.byKey(Key(rightOptionKey)));
        await tester.tap(find.byKey(Key(rightOptionKey)));
        await tester.pump();

        await tester.ensureVisible(find.byKey(const Key('exam_next_button')));
        await tester.tap(find.byKey(const Key('exam_next_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pumpAndSettle();

        // Nowe podejście nie nadpisało 'earlier_random' -> mamy teraz 2 podejścia w historii!
        final stored = ExamHistoryRepository.instance.getAttempts(
          licenseCategory: 'B',
        );
        expect(stored, hasLength(2));
        expect(stored.last.id, 'earlier_random');
        expect(stored.first.score, noMediaBasic.points);
        expect(stored.first.durationSeconds, greaterThanOrEqualTo(90));
        expect(stored.first.testIndex, -1);

        // Kliknięcie przycisku historii w AppBar raportu otwiera ExamHistoryScreen z 2 punktami na wykresie.
        await tester.tap(find.byKey(const Key('exam_results_history_button')));
        await tester.pumpAndSettle();

        expect(find.byType(ExamHistoryScreen), findsOneWidget);
        final lineChart = tester.widget<LineChart>(find.byType(LineChart));
        expect(lineChart.data.lineBarsData.single.spots, hasLength(2));
      },
    );

    testWidgets(
      'shows empty state when no attempts exist and navigates via ExamCenterScreen and ProfileScreen',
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
          await RoadSignRepository.instance.ensureInitialized();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(
          tester.element(find.byType(Scaffold).first),
        );
        final router = container.read(appRouterProvider);

        // 1. Otwieramy historię z przycisku w ExamCenterScreen -> pusty stan.
        router.go('/exam');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('exam_center_history_button')));
        await tester.pumpAndSettle();

        expect(find.byType(ExamHistoryScreen), findsOneWidget);
        expect(find.byKey(const Key('exam_history_empty_card')), findsOneWidget);
        expect(find.text('Brak zapisanych egzaminów'), findsOneWidget);

        await tester.tap(find.byKey(const Key('exam_history_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ExamHistoryScreen), findsNothing);

        // 2. Otwieramy historię z ProfileScreen.
        router.go('/profile');
        await tester.pumpAndSettle();

        final historyTile = find.byKey(const Key('profile_exam_history_tile'));
        await tester.scrollUntilVisible(
          historyTile,
          300,
          maxScrolls: 60,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(historyTile);
        await tester.pumpAndSettle();
        expect(find.byType(ExamHistoryScreen), findsOneWidget);
      },
    );
  });
}
