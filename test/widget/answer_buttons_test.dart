import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

void main() {
  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('Widget tests: YesNoAnswerBar & AbcAnswerList', () {
    testWidgets(
        'YesNoAnswerBar in Study mode highlights wrong/correct immediately and expands explanation card',
        (tester) async {
      int? selected;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      YesNoAnswerBar(
                        selectedValue: selected,
                        correctAnswer: 'Tak',
                        mode: AnswerMode.study,
                        enableHaptics: false,
                        onSelected: (val) => setState(() => selected = val),
                      ),
                      const SizedBox(height: 12),
                      ExamExplanationCard(
                        isVisible: selected != null,
                        isCorrect: selected == 2,
                        points: 3,
                        correctAnswerLabel: 'Tak',
                        explanationPl: 'Należy ustąpić pierwszeństwa pieszemu.',
                        languageCode: 'pl',
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      // Przed wyborem wyjaśnienie nie jest rozwinięte.
      final sizeBefore = tester.getSize(find.byType(ExamExplanationCard));
      expect(sizeBefore.height, 0);

      // Wybór błędnej odpowiedzi ("Nie" -> 1): błędna czerwona, poprawna zielona, wyjaśnienie widoczne.
      await tester.tap(find.byKey(const ValueKey('yes_no_option_1')));
      await tester.pumpAndSettle();

      final wrongCard = tester.widget<AppCard>(
        find.byKey(const ValueKey('yes_no_option_1')),
      );
      final revealedCorrectCard = tester.widget<AppCard>(
        find.byKey(const ValueKey('yes_no_option_2')),
      );
      expect(wrongCard.backgroundColor, AppColors.error);
      expect(revealedCorrectCard.backgroundColor, AppColors.successSurfaceLight);
      expect(revealedCorrectCard.borderColor, AppColors.success);

      final sizeAfter = tester.getSize(find.byType(ExamExplanationCard));
      expect(sizeAfter.height, greaterThan(0));
      expect(
        find.text('Należy ustąpić pierwszeństwa pieszemu.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'AbcAnswerList highlights right/wrong in Study mode and hides correctness in Exam mode',
        (tester) async {
      int? studySelected;
      int? examSelected;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      AbcAnswerList(
                        options: const <String>['Opcja A', 'Opcja B', 'Opcja C'],
                        selectedValue: studySelected,
                        correctAnswer: 'B',
                        mode: AnswerMode.study,
                        enableHaptics: false,
                        onSelected: (v) => setState(() => studySelected = v),
                      ),
                      const Divider(),
                      AbcAnswerList(
                        options: const <String>['Exam A', 'Exam B', 'Exam C'],
                        selectedValue: examSelected,
                        correctAnswer: 'C',
                        mode: AnswerMode.exam,
                        enableHaptics: false,
                        onSelected: (v) => setState(() => examSelected = v),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      // Tryb Nauki: klikamy błędne 'A' -> 'A' czerwone (error), 'B' zielone (success).
      await tester.tap(find.text('Opcja A'));
      await tester.pumpAndSettle();

      final appCardsStudy = tester.widgetList<AppCard>(
        find.descendant(
          of: find.byType(AbcAnswerList).first,
          matching: find.byType(AppCard),
        ),
      ).toList();
      expect(appCardsStudy[0].borderColor, AppColors.error);
      expect(appCardsStudy[1].borderColor, AppColors.success);

      // Tryb Egzaminu: klikamy 'Exam A' -> zaznaczenie kolorem marki (primary), brak zdradzania 'C'.
      await tester.tap(find.text('Exam A'));
      await tester.pumpAndSettle();

      final appCardsExam = tester.widgetList<AppCard>(
        find.descendant(
          of: find.byType(AbcAnswerList).last,
          matching: find.byType(AppCard),
        ),
      ).toList();
      expect(appCardsExam[0].borderColor, AppColors.primary);
      expect(appCardsExam[2].borderColor, AppColors.lightBorderStrong);
      expect(
        find.descendant(
          of: find.byType(AbcAnswerList).last,
          matching: find.byIcon(CupertinoIcons.xmark_circle_fill),
        ),
        findsNothing,
      );
    });
  });
}
