import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/paywall/presentation/paywall_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/progresBar.dart';
import 'package:nauka_jazdy/question.dart';
import 'package:nauka_jazdy/testQuestion.dart';
import 'package:nauka_jazdy/testy.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:nauka_jazdy/znakiDrogowe.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('Dashboard math & generators', () {
    test('calculateExamPassChance handles zero, partial study, and combined exam metrics',
        () {
      expect(
        calculateExamPassChance(
          answeredQuestions: 0,
          correctQuestions: 0,
          totalQuestions: 2000,
          completedTestsCount: 0,
          averageTestRatio: 0,
        ),
        0,
      );

      final studyOnly = calculateExamPassChance(
        answeredQuestions: 1000,
        correctQuestions: 900,
        totalQuestions: 2000,
        completedTestsCount: 0,
        averageTestRatio: 0,
      );
      expect(studyOnly, inInclusiveRange(20, 65));

      final highCombined = calculateExamPassChance(
        answeredQuestions: 1900,
        correctQuestions: 1850,
        totalQuestions: 2000,
        completedTestsCount: 5,
        averageTestRatio: 72 / 74,
      );
      expect(highCombined, greaterThanOrEqualTo(90));
    });

    test('generateRandomWordExamRowIndices builds 32 authentic WORD questions (74 pts)',
        () async {
      await QuestionRepository.instance.ensureInitialized();
      final licenseBQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense('B');

      final rowIndices = generateRandomWordExamRowIndices(
        licenseBQuestions,
        random: math.Random(42),
      );
      expect(rowIndices, hasLength(32));
      expect(rowIndices.toSet(), hasLength(32));

      int basicCount = 0;
      int specializedCount = 0;
      int totalPoints = 0;
      for (final row in rowIndices) {
        final q = QuestionRepository.instance.getQuestionByCsvRow(row);
        expect(q, isNotNull);
        expect(q!.licenseCategories, contains('B'));
        if (q.isYesNo) {
          basicCount++;
        } else {
          specializedCount++;
        }
        totalPoints += q.points;
      }

      expect(basicCount, 20);
      expect(specializedCount, 12);
      expect(totalPoints, 74);
    });

    test('ProgressRepository calculateStudyStreakDays counts consecutive active days',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = ProgressRepository.detached();
      await repo.ensureInitialized();

      final today = DateTime(2026, 11, 10, 14, 0);
      expect(repo.calculateStudyStreakDays(now: today), 0);

      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 101,
        isCorrect: true,
        answeredAt: today.subtract(const Duration(days: 2)),
      );
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 102,
        isCorrect: true,
        answeredAt: today.subtract(const Duration(days: 1)),
      );
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 103,
        isCorrect: false,
        answeredAt: today,
      );

      expect(repo.calculateStudyStreakDays(now: today), 3);

      // Brak nauki dziś, ale wczoraj była — passa z wczoraj jest utrzymana.
      expect(
        repo.calculateStudyStreakDays(now: today.add(const Duration(days: 1))),
        3,
      );
      // Po 2 dniach przerwy passa wygasa do 0.
      expect(
        repo.calculateStudyStreakDays(now: today.add(const Duration(days: 2))),
        0,
      );
    });
  });

  group('DashboardScreen Bento Grid UI', () {
    Future<SharedPreferences> pumpDashboardApp(
      WidgetTester tester, {
      Map<String, Object> initialPrefs = const <String, Object>{},
    }) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
        ...initialPrefs,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        // Reset singleton cache to pick up fresh mock prefs if needed.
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
      return prefs;
    }

    testWidgets(
        'renders Top Bar, Hero Readiness Card with animated ProgressBar and all Bento Grid tiles',
        (tester) async {
      final prefs = await pumpDashboardApp(
        tester,
        initialPrefs: <String, Object>{
          'test_result_kat_1_index_0': jsonEncode({'score': 70, 'maxPoints': 74}),
          'last_test_score_kat_1': 70,
        },
      );

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text('Cześć, Kierowco!'), findsOneWidget);
      expect(find.text('Kat. B'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);
      expect(find.text('Szansa na zdanie egzaminu'), findsOneWidget);
      expect(find.byType(ProgressBar), findsOneWidget);
      expect(find.byType(AnimatedPositioned), findsOneWidget);

      // Wszystkie 4 kafelki Bento 2x2 + brak zdublowanej karty losowego egzaminu
      expect(find.text('Nauka działami'), findsOneWidget);
      expect(find.text('Symulacja Egzaminu'), findsOneWidget);
      expect(find.text('Zdanych: 1/40'), findsOneWidget);
      expect(find.text('Ostatni: 70 / 74 pkt'), findsOneWidget);
      expect(find.text('Powtórka Błędów i Zapisane'), findsOneWidget);
      expect(find.text('Znaki Drogowe i Przepisy'), findsOneWidget);
      expect(find.text('418 znaków 1:1'), findsOneWidget);
      expect(
        find.text('Losowy Egzamin Państwowy WORD (32 pytania)'),
        findsNothing,
      );

      // Przełączenie kategorii i języka z pigułki Top Bar
      await tester.tap(find.text('Kat. B'));
      await tester.pumpAndSettle();
      expect(find.text('Kat. C'), findsOneWidget);
      await tester.tap(find.text('Kat. C'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ENG'));
      await tester.pumpAndSettle();
      expect(prefs.getInt('jezykIndex'), AppLanguage.en.legacyIndex);

      // Zamknięcie modalu i weryfikacja natychmiastowego odświeżenia Top Baru (ENG -> Cat. C)
      Navigator.of(tester.element(find.byType(DashboardScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Cat. C'), findsOneWidget);

      // Wróć do Kat. B i PL dla porządku
      await tester.tap(find.text('Cat. C'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cat. B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PL'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(DashboardScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Kat. B'), findsOneWidget);
    });

    testWidgets(
        'Hero CTA resumes last thematic category and question index, and Bento tiles navigate properly',
        (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'kategoriaIndex': LicenseCategory.b.legacyIndex,
          'jezykIndex': AppLanguage.pl.legacyIndex,
        });
        await ProgressRepository.instance.ensureInitialized();
        await ProgressRepository.instance.saveLastQuestionIndex(7, 1, 5);
      });

      await pumpDashboardApp(
        tester,
        initialPrefs: <String, Object>{
          'last_index_cat_7_lic_1': 5,
          'last_thematic_cat_lic_1': 7,
        },
      );

      final ctaFinder =
          find.text('Kontynuuj naukę (Dział: Pierwszeństwo przejazdu)');
      expect(ctaFinder, findsOneWidget);

      await tester.ensureVisible(ctaFinder);
      await tester.pumpAndSettle();
      await tester.tap(ctaFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final questionWidget = tester.widget<Question>(find.byType(Question));
      expect(questionWidget.indexKategorii, 7);
      expect(questionWidget.akutlanyIndexPyt, 5);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);

      // Przejście do Paywall przez odznakę PRO
      await tester.ensureVisible(find.text('PRO'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PRO'));
      await tester.pumpAndSettle();
      expect(find.byType(PaywallScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(PaywallScreen))).pop();
      await tester.pumpAndSettle();

      // Przejście do działów (Nauka działami)
      await tester.ensureVisible(find.text('Nauka działami'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nauka działami'));
      await tester.pumpAndSettle();
      expect(find.byType(Kategorie), findsOneWidget);

      // Powrót do Dashboard przez dolny pasek (Start)
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      // Przejście do Testów
      await tester.ensureVisible(find.text('Symulacja Egzaminu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Symulacja Egzaminu'));
      await tester.pumpAndSettle();
      expect(find.byType(Testy), findsOneWidget);

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      // Przejście do Znaków
      await tester.ensureVisible(find.text('Znaki Drogowe i Przepisy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Znaki Drogowe i Przepisy'));
      await tester.pumpAndSettle();
      expect(find.byType(ZnakiDrogowe), findsOneWidget);

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      // Start losowego egzaminu WORD (32 pytania) z centrum egzaminacyjnego (/exam)
      await tester.ensureVisible(find.text('Symulacja Egzaminu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Symulacja Egzaminu'));
      await tester.pumpAndSettle();
      expect(find.byType(Testy), findsOneWidget);

      final Finder startWordExamBtn =
          find.text('Rozpocznij pełny egzamin WORD');
      await tester.ensureVisible(startWordExamBtn);
      await tester.pumpAndSettle();
      await tester.tap(startWordExamBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final testQuestion =
          tester.widget<TestQuestion>(find.byType(TestQuestion));
      expect(testQuestion.index, hasLength(32));
      expect(testQuestion.indexTestu, -1);

      Navigator.of(tester.element(find.byType(TestQuestion))).pop();
      await tester.pumpAndSettle();
    });
  });
}
