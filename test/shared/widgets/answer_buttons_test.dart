import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> platformCalls;

  setUp(() {
    T.aktualnyJezyk = 0;
    platformCalls = <MethodCall>[];
    HapticService.syncEnabled(true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Container cardContainerOf(WidgetTester tester, Key optionKey) {
    return tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(optionKey),
            matching: find.byType(Container),
          )
          .first,
    );
  }

  group('YesNoAnswerBar', () {
    testWidgets(
        'renders two 64px height buttons with 16px spacing, 18px radius and reacts in Study mode',
        (tester) async {
      int? selected;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return YesNoAnswerBar(
                    selectedValue: selected,
                    correctAnswer: 'Tak',
                    mode: AnswerMode.study,
                    onSelected: (value) => setState(() => selected = value),
                  );
                },
              ),
            ),
          ),
        ),
      );

      final noBox = tester.getRect(find.byKey(const Key('yes_no_option_1')));
      final yesBox = tester.getRect(find.byKey(const Key('yes_no_option_2')));
      expect(noBox.height, 64);
      expect(yesBox.height, 64);
      expect(yesBox.left - noBox.right, closeTo(16, 0.1));

      final noCard = tester.widget<AppCard>(
        find.byKey(const Key('yes_no_option_1')),
      );
      expect(noCard.borderRadius, 18);

      // 1. Kliknięcie błędnej opcji ("Nie" gdy poprawna to "Tak")
      await tester.tap(find.byKey(const Key('yes_no_option_1')));
      await tester.pumpAndSettle();

      final wrongDec =
          cardContainerOf(tester, const Key('yes_no_option_1')).decoration!
              as BoxDecoration;
      expect(wrongDec.color, AppColors.error);

      final revealedFg = cardContainerOf(tester, const Key('yes_no_option_2'))
          .foregroundDecoration! as BoxDecoration;
      expect(revealedFg.border, Border.all(color: AppColors.success, width: 2));
      expect(
        platformCalls.last.arguments,
        'HapticFeedbackType.heavyImpact',
      );

      // 2. Kliknięcie poprawnej opcji ("Tak")
      await tester.tap(find.byKey(const Key('yes_no_option_2')));
      await tester.pumpAndSettle();

      final rightDec =
          cardContainerOf(tester, const Key('yes_no_option_2')).decoration!
              as BoxDecoration;
      expect(rightDec.color, AppColors.success);
      expect(
        find.descendant(
          of: find.byKey(const Key('yes_no_option_2')),
          matching: find.byIcon(CupertinoIcons.checkmark_circle_fill),
        ),
        findsOneWidget,
      );
      expect(
        platformCalls.last.arguments,
        'HapticFeedbackType.mediumImpact',
      );
    });

    testWidgets(
        'highlights selected choice in brand blue (#2563EB) in Exam mode without revealing answer',
        (tester) async {
      int? selected;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return YesNoAnswerBar(
                    selectedValue: selected,
                    correctAnswer: 'Tak',
                    mode: AnswerMode.exam,
                    onSelected: (value) => setState(() => selected = value),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('yes_no_option_1')));
      await tester.pumpAndSettle();

      final selectedDec =
          cardContainerOf(tester, const Key('yes_no_option_1')).decoration!
              as BoxDecoration;
      expect(selectedDec.color, AppColors.primary);

      final otherDec =
          cardContainerOf(tester, const Key('yes_no_option_2')).decoration!
              as BoxDecoration;
      expect(otherDec.color, AppColors.lightCard);
      expect(
        platformCalls.last.arguments,
        'HapticFeedbackType.lightImpact',
      );
    });
  });

  group('AbcAnswerList', () {
    testWidgets(
        'renders 3 AppCards with A/B/C badges, handles Study mistakes/success and Exam highlight',
        (tester) async {
      int? selected;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return AbcAnswerList(
                    options: const [
                      'Pierwsza odpowiedź',
                      'Druga odpowiedź',
                      'Trzecia odpowiedź',
                    ],
                    selectedValue: selected,
                    correctAnswer: 'B',
                    mode: AnswerMode.study,
                    onSelected: (value) => setState(() => selected = value),
                  );
                },
              ),
            ),
          ),
        ),
      );

      expect(find.byType(RadioListTile<int>), findsNothing);
      expect(find.byType(AppCard), findsNWidgets(3));
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(find.text('C'), findsOneWidget);

      // Kliknięcie błędnej opcji A (poprawna: B)
      await tester.tap(find.byKey(const Key('abc_option_1')));
      await tester.pumpAndSettle();

      final wrongFg = cardContainerOf(tester, const Key('abc_option_1'))
          .foregroundDecoration! as BoxDecoration;
      expect(wrongFg.border, Border.all(color: AppColors.error, width: 2));

      final correctRevealedFg =
          cardContainerOf(tester, const Key('abc_option_2'))
              .foregroundDecoration! as BoxDecoration;
      expect(
        correctRevealedFg.border,
        Border.all(color: AppColors.success, width: 2),
      );
      expect(
        platformCalls.last.arguments,
        'HapticFeedbackType.heavyImpact',
      );

      // Kliknięcie poprawnej opcji B
      await tester.tap(find.byKey(const Key('abc_option_2')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('abc_option_2')),
          matching: find.byIcon(CupertinoIcons.checkmark_circle_fill),
        ),
        findsOneWidget,
      );
      expect(
        platformCalls.last.arguments,
        'HapticFeedbackType.mediumImpact',
      );

      // Tryb egzaminu: niebieski obrys (#2563EB)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: AbcAnswerList(
                options: const ['A1', 'B1', 'C1'],
                selectedValue: 3,
                correctAnswer: 'B',
                mode: AnswerMode.exam,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final examFg = cardContainerOf(tester, const Key('abc_option_3'))
          .foregroundDecoration! as BoxDecoration;
      expect(examFg.border, Border.all(color: AppColors.primary, width: 2));
      final examOtherFg = cardContainerOf(tester, const Key('abc_option_2'))
          .foregroundDecoration! as BoxDecoration;
      expect(
        examOtherFg.border,
        Border.all(color: AppColors.lightBorderStrong, width: 1.5),
      );
    });
  });
}
