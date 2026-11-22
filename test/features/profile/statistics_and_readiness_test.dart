import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/profile/services/readiness_calculator.dart';
import 'package:nauka_jazdy/features/profile/statistics_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

QuestionModel _fakeQuestion(int id, {int points = 2}) {
  return QuestionModel(
    lp: id,
    id: id,
    questionText: <String, String>{'pl': 'Pytanie $id'},
    answers: const <String, List<String>>{'pl': <String>[]},
    correctAnswer: 'Tak',
    mediaFileName: '',
    mediaType: MediaType.none,
    licenseCategories: const <String>['B'],
    points: points,
    thematicCategory: 'Test',
    explanationPl: '',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ExamHistoryRepository.instance.resetCache();
  });

  group('ReadinessCalculator weighted formula (40% / 35% / 25%, 0%-99%)', () {
    test('returns 0% with empty progress and clamps perfect state to 99%', () {
      final List<QuestionModel> threePt = List<QuestionModel>.generate(
        22,
        (i) => _fakeQuestion(100 + i, points: 3),
      );
      final List<List<QuestionModel>> byCategory = List<List<QuestionModel>>.generate(
        22,
        (i) => <QuestionModel>[threePt[i]],
      );

      final emptyReport = ReadinessCalculator.compute(
        licenseCode: 'B',
        allLicenseQuestions: threePt,
        questionsByThematicCategory: byCategory,
        progressByQuestionId: const <int, QuestionProgress>{},
        examAttempts: const <ExamAttempt>[],
      );
      expect(emptyReport.probabilityPercent, 0);
      expect(emptyReport.breakdown.unseenCount, 22);
      expect(emptyReport.breakdown.totalQuestions, 22);

      final perfectProgress = <int, QuestionProgress>{
        for (final q in threePt)
          q.id: QuestionProgress(
            questionId: q.id,
            status: QuestionStatus.correct,
            repetitions: 3,
            masteryLevel: MasteryLevel.mastered,
          ),
      };
      final List<ExamAttempt> perfectAttempts = List<ExamAttempt>.generate(
        6,
        (i) => ExamAttempt(
          id: 'ex_$i',
          date: DateTime(2026, 11, 10 - i),
          licenseCategory: 'B',
          score: i == 5 ? 0 : 74, // Najstarszy 6. wynik nie wchodzi do okna 5!
          maxPoints: 74,
          passed: i != 5,
          durationSeconds: 600,
        ),
      );

      final maxReport = ReadinessCalculator.compute(
        licenseCode: 'B',
        allLicenseQuestions: threePt,
        questionsByThematicCategory: byCategory,
        progressByQuestionId: perfectProgress,
        examAttempts: perfectAttempts,
      );

      // 100% ze wszystkich 3 filarów musi zostać ograniczone do 99% (skala 0%-99%).
      expect(maxReport.examComponentRatio, closeTo(1.0, 0.001));
      expect(maxReport.threePointMasteryRatio, closeTo(1.0, 0.001));
      expect(maxReport.thematicCoverageRatio, closeTo(1.0, 0.001));
      expect(maxReport.fullExamsConsideredCount, 5);
      expect(maxReport.averageLast5Score, closeTo(74.0, 0.001));
      expect(maxReport.probabilityPercent, 99);
    });

    test(
        'ignores non-full exams (Sprint 25 pkt), applies 40/35/25 weights, partitions 4 buckets and ranks Top 3 weakest categories',
        () {
      // 22 działy po 2 pytania (pierwsze 3 pkt, drugie 1 pkt).
      final List<QuestionModel> allQ = <QuestionModel>[];
      final List<List<QuestionModel>> byCat = <List<QuestionModel>>[];
      for (int c = 0; c < 22; c++) {
        final q3 = _fakeQuestion(1000 + c * 10, points: 3);
        final q1 = _fakeQuestion(1000 + c * 10 + 1, points: 1);
        allQ..add(q3)..add(q1);
        byCat.add(<QuestionModel>[q3, q1]);
      }

      // 11 z 22 pytań 3-pkt = mastered (50%), reszta unseen -> 35% wkład = 17.5%
      // Działy 2, 5, 9 mają błędy -> Top 3 najsłabsze: #5 (6 błędów), #9 (4 błędy), #2 (2 błędy).
      final progress = <int, QuestionProgress>{
        for (int c = 0; c < 11; c++)
          byCat[c][0].id: QuestionProgress(
            questionId: byCat[c][0].id,
            status: QuestionStatus.correct,
            repetitions: 3,
            masteryLevel: MasteryLevel.mastered,
          ),
        // Dział 5 (6 błędów)
        byCat[5][1].id: const QuestionProgress(
          questionId: 1051,
          status: QuestionStatus.wrong,
          mistakeCount: 6,
          masteryLevel: MasteryLevel.hardMistake,
        ),
        // Dział 9 (4 błędy)
        byCat[9][1].id: const QuestionProgress(
          questionId: 1091,
          status: QuestionStatus.wrong,
          mistakeCount: 4,
          masteryLevel: MasteryLevel.hardMistake,
        ),
        // Dział 2 (2 błędy)
        byCat[2][1].id: const QuestionProgress(
          questionId: 1021,
          status: QuestionStatus.wrong,
          mistakeCount: 2,
          masteryLevel: MasteryLevel.hardMistake,
        ),
        // Dział 1 (1 pytanie w trakcie nauki)
        byCat[1][1].id: const QuestionProgress(
          questionId: 1011,
          status: QuestionStatus.correct,
          repetitions: 1,
          masteryLevel: MasteryLevel.learning,
        ),
      };

      final attempts = <ExamAttempt>[
        // Sprint 25/25 NIE może zaburzać średniej z pełnych egzaminów 74 pkt!
        ExamAttempt(
          id: 'sprint_1',
          date: DateTime(2026, 11, 10, 12),
          licenseCategory: 'B',
          score: 25,
          maxPoints: WordExamGenerator.sprintMaxPoints,
          passed: true,
          durationSeconds: 90,
        ),
        // Pełny egzamin 68/74 -> próg 68 = 0.88 wagi egzaminu
        ExamAttempt(
          id: 'full_1',
          date: DateTime(2026, 11, 10, 11),
          licenseCategory: 'B',
          score: 68,
          maxPoints: 74,
          passed: true,
          durationSeconds: 700,
        ),
      ];

      final report = ReadinessCalculator.compute(
        licenseCode: 'B',
        allLicenseQuestions: allQ,
        questionsByThematicCategory: byCat,
        progressByQuestionId: progress,
        examAttempts: attempts,
      );

      expect(report.fullExamsConsideredCount, 1);
      expect(report.averageLast5Score, closeTo(68.0, 0.001));
      expect(report.examComponentRatio, closeTo(0.88, 0.001));
      expect(report.threePointMasteryRatio, closeTo(0.50, 0.001));

      expect(report.breakdown.masteredCount, 11);
      expect(report.breakdown.learningCount, 1);
      expect(report.breakdown.needsReviewCount, 3);
      expect(report.breakdown.unseenCount, 44 - 11 - 1 - 3);
      expect(report.breakdown.totalQuestions, 44);

      expect(report.weakestTop3Categories, hasLength(3));
      expect(report.weakestTop3Categories[0].categoryIndex, 5);
      expect(report.weakestTop3Categories[1].categoryIndex, 9);
      expect(report.weakestTop3Categories[2].categoryIndex, 2);
      expect(report.recommendedTrainingCategory?.categoryIndex, 5);
      expect(report.probabilityPercent, inInclusiveRange(55, 65));
    });
  });

  group('StatisticsScreen charts, navigation & weakest-category training', () {
    testWidgets(
        'navigates from ProfileScreen and Dashboard gauge, renders fl_chart Donut/Bar/Radar, Top 3 weak categories and launches QuestionScreen for weakest category',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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
        await ExamHistoryRepository.instance.ensureInitialized(prefs: prefs);

        // Wprowadzamy błędy w 3 konkretnych działach, w tym najwięcej w dziale 7 („Pierwszeństwo przejazdu”).
        final cat7 =
            QuestionRepository.instance.getQuestionsForThematicCategory(7, 'B');
        final cat1 =
            QuestionRepository.instance.getQuestionsForThematicCategory(1, 'B');
        final cat8 =
            QuestionRepository.instance.getQuestionsForThematicCategory(8, 'B');

        for (int i = 0; i < 3; i++) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: cat7[i].id,
            isCorrect: false,
          );
        }
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: cat1[0].id,
          isCorrect: false,
        );
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: cat1[0].id,
          isCorrect: false,
        );
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: cat8[0].id,
          isCorrect: false,
        );
        // Jedno pytanie opanowane (3 poprawne odpowiedzi w dziale 0)
        final cat0 =
            QuestionRepository.instance.getQuestionsForThematicCategory(0, 'B');
        for (int r = 0; r < 3; r++) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: cat0[0].id,
            isCorrect: true,
          );
        }

        await ExamHistoryRepository.instance.recordAttempt(
          licenseCategory: 'B',
          score: 70,
          maxPoints: 74,
          passed: true,
          durationSeconds: 540,
          prefs: prefs,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Otwarcie przez Dashboard gauge -> /profile/statistics
      final Finder gaugeFinder = find.byKey(
        const Key('dashboard_open_statistics_gauge'),
      );
      await tester.ensureVisible(gaugeFinder);
      await tester.pumpAndSettle();
      await tester.tap(gaugeFinder);
      await tester.pumpAndSettle();

      expect(find.byType(StatisticsScreen), findsOneWidget);
      expect(
        find.text('Prawdopodobieństwo zdania egzaminu w WORD'),
        findsOneWidget,
      );
      expect(find.text('40% • Ostatnie 5 pełnych egzaminów'), findsOneWidget);
      expect(find.text('35% • Opanowane pytania za 3 pkt'), findsOneWidget);
      expect(find.text('25% • Pokrycie 22 działów tematycznych'), findsOneWidget);

      // Wykres kołowy i wszystkie 4 grupy wiedzy
      expect(find.byType(PieChart), findsOneWidget);
      expect(find.text('Opanowane'), findsOneWidget);
      expect(find.text('W trakcie nauki'), findsOneWidget);
      expect(find.text('Wymagają powtórki (Błędy)'), findsOneWidget);
      expect(find.text('Jeszcze nieznane'), findsOneWidget);

      // Wykres słupkowy + przełącznik na Radarowy
      await tester.ensureVisible(
        find.byKey(const Key('stats_strengths_bar_chart')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BarChart), findsOneWidget);

      await tester.tap(find.byKey(const Key('stats_chart_mode_radar')));
      await tester.pumpAndSettle();
      expect(find.byType(RadarChart), findsOneWidget);

      // Top 3 najsłabsze działy i przycisk „Trenuj najsłabszy dział”
      expect(find.byKey(const Key('stats_weakest_card_0')), findsOneWidget);
      expect(find.byKey(const Key('stats_weakest_card_1')), findsOneWidget);
      expect(find.byKey(const Key('stats_weakest_card_2')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('stats_weakest_card_0')),
          matching: find.text('Pierwszeństwo przejazdu'),
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('stats_train_weakest_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('stats_train_weakest_button')));
      await tester.pumpAndSettle();

      final qScreen =
          tester.widget<QuestionScreen>(find.byType(QuestionScreen));
      expect(qScreen.indexKategorii, 7);

      // Powrót do Dashboardu i otwarcie również przez Profil -> Szczegółowe statystyki
      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('stats_back_button')));
      await tester.pumpAndSettle();

      final navBar = find.byType(NavigationBar);
      await tester.tap(find.descendant(of: navBar, matching: find.text('Profil')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);

      final statsTile = find.byKey(const Key('profile_statistics_tile'));
      await tester.scrollUntilVisible(
        statsTile,
        300,
        maxScrolls: 60,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(statsTile);
      await tester.pumpAndSettle();
      expect(find.byType(StatisticsScreen), findsOneWidget);
    });
  });
}
