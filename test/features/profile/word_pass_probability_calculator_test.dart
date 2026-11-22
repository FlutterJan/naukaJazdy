import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/exam_attempt_model.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/profile/services/word_pass_probability_calculator.dart';
import 'package:nauka_jazdy/features/profile/widgets/word_pass_probability_gauge_card.dart';

List<WordCategoryProgressInput> _buildCategories({
  required int coveredCount,
  double coverageRatio = 1.0,
}) {
  return List<WordCategoryProgressInput>.generate(22, (int index) {
    final bool covered = index < coveredCount;
    const int total = 40;
    return WordCategoryProgressInput(
      categoryIndex: index + 1,
      categoryName: 'Dział ${index + 1}',
      totalQuestions: total,
      answeredQuestions: covered ? (total * coverageRatio).round() : 0,
    );
  });
}

List<ExamAttempt> _buildRecentExams(List<int> scores) {
  final DateTime base = DateTime(2026, 5, 10, 12);
  return List<ExamAttempt>.generate(scores.length, (int i) {
    return ExamAttempt(
      id: 'exam_$i',
      date: base.subtract(Duration(days: i)),
      licenseCategory: 'B',
      score: scores[i],
      maxPoints: 74,
      durationSeconds: 1020,
    );
  });
}

void main() {
  const WordPassProbabilityCalculator calculator =
      WordPassProbabilityCalculator();

  group('WordPassProbabilityCalculator — model 4 wag', () {
    test('brak aktywności zwraca 0%, niski poziom i 3 kroki naprawcze', () {
      final WordPassPredictionReport report = calculator.calculate(
        const WordPassPredictionInput(licenseCode: 'B'),
      );

      expect(report.probabilityPercent, 0);
      expect(report.readinessTier, WordReadinessTier.low);
      expect(
        report.readinessLevel,
        WordPassProbabilityCalculator.levelLowLabel,
      );
      expect(report.top3ActionsToBoostScore, hasLength(3));
    });

    test('ekspert z 5 zdanymi WORD, 3-pkt, 22 działami i 100 pułapkami ma <= 99% i poziom Ekspercka', () {
      final WordPassPredictionReport report = calculator.calculate(
        WordPassPredictionInput(
          licenseCode: 'B',
          recentWordExams: _buildRecentExams(<int>[74, 73, 72, 74, 71, 40]),
          threePointTotalCount: 300,
          threePointAnsweredCount: 300,
          threePointWrongCount: 0,
          categoriesProgress: _buildCategories(coveredCount: 22),
          completedOskModulesCount: 15,
          totalOskModulesCount: 15,
          activeWrongQuestionsCount: 0,
          totalAnsweredQuestionsCount: 1200,
          masteredTop100TrapsCount: 100,
          totalTop100TrapsCount: 100,
        ),
      );

      expect(report.recentExamsCount, 5);
      expect(report.recentExamsPassedCount, 5);
      expect(report.averageLast5Score, closeTo(72.8, 0.01));
      expect(report.probabilityPercent, inInclusiveRange(93, 99));
      expect(report.readinessTier, WordReadinessTier.expert);
      expect(
        report.readinessLevel,
        WordPassProbabilityCalculator.levelExpertLabel,
      );
      expect(report.top3ActionsToBoostScore, hasLength(3));
    });

    test('białe plamy w 22 działach i błędy 3-pkt obniżają wynik oraz generują konkretne akcje', () {
      final WordPassPredictionReport report = calculator.calculate(
        WordPassPredictionInput(
          licenseCode: 'B',
          recentWordExams: _buildRecentExams(<int>[68, 66, 67, 69, 65]),
          threePointTotalCount: 200,
          threePointAnsweredCount: 120,
          threePointWrongCount: 36,
          weakestThreePointCategoryName: 'Pierwszeństwo przejazdu',
          weakestThreePointCategoryWrongCount: 12,
          categoriesProgress: _buildCategories(
            coveredCount: 14,
            coverageRatio: 0.6,
          ),
          completedOskModulesCount: 9,
          totalOskModulesCount: 15,
          activeWrongQuestionsCount: 36,
          totalAnsweredQuestionsCount: 400,
          masteredTop100TrapsCount: 35,
          totalTop100TrapsCount: 100,
        ),
      );

      expect(report.blindSpotCategoriesCount, 8);
      expect(report.probabilityPercent, inInclusiveRange(45, 74));
      expect(
        report.top3ActionsToBoostScore.any(
          (String s) =>
              s.contains('12 błędnych pytań za 3 punkty') &&
              s.contains('Pierwszeństwo przejazdu'),
        ),
        isTrue,
      );
    });

    test('calculateForOskStudent wylicza spójny raport dla kursanta z Panelu OSK', () {
      final OskAdminStudentRecord student = OskAdminStudentRecord(
        id: 'stu_1',
        fullName: 'Jan Kowalski',
        pkkNumber: '12345678901234567890',
        phone: '+48 600 000 000',
        email: 'jan@example.com',
        languageCode: 'PL',
        category: 'B',
        groupName: 'Grupa A',
        completedModules: 15,
        totalModules: 15,
        studyHoursCompleted: 30,
        internalExamScore: 72,
        internalExamAttempts: 3,
        lastActivityDaysAgo: 0,
        firstDriveTomorrow: true,
        weakestTopic: 'Pierwszeństwo przejazdu',
        assignedInstructor: 'Marek Nowak',
        enrolledAt: DateTime(2026, 4, 1),
        topTrapsMastered: 92,
      );

      final WordPassPredictionReport report =
          calculator.calculateForOskStudent(student);

      expect(report.probabilityPercent, greaterThanOrEqualTo(75));
      expect(report.completedOskModulesCount, 15);
      expect(report.top3ActionsToBoostScore, hasLength(3));
    });
  });

  group('WordPassProbabilityGaugeCard — widżet', () {
    testWidgets('renderuje procent, ocenę gotowości i 3 klikalne rekomendacje',
        (WidgetTester tester) async {
      final WordPassPredictionReport report = calculator.calculate(
        WordPassPredictionInput(
          licenseCode: 'B',
          recentWordExams: _buildRecentExams(<int>[70, 71, 69, 72, 68]),
          threePointTotalCount: 250,
          threePointAnsweredCount: 220,
          threePointWrongCount: 15,
          weakestThreePointCategoryName: 'Pierwszeństwo przejazdu',
          weakestThreePointCategoryWrongCount: 7,
          categoriesProgress: _buildCategories(
            coveredCount: 20,
            coverageRatio: 0.85,
          ),
          completedOskModulesCount: 13,
          totalOskModulesCount: 15,
          activeWrongQuestionsCount: 15,
          totalAnsweredQuestionsCount: 750,
          masteredTop100TrapsCount: 78,
          totalTop100TrapsCount: 100,
        ),
      );

      String? tappedRoute;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: WordPassProbabilityGaugeCard(
                report: report,
                onBoostActionTap: (String route) => tappedRoute = route,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('word_pass_probability_gauge_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('word_pass_probability_percent_text')),
        findsOneWidget,
      );
      expect(
        find.text('${report.probabilityPercent}%'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('word_pass_readiness_level_badge')),
        findsOneWidget,
      );
      expect(find.text(report.readinessLevel), findsOneWidget);

      await tester.tap(find.byKey(const Key('word_pass_boost_action_0')));
      await tester.pump();
      expect(tappedRoute, isNotNull);
    });
  });
}
