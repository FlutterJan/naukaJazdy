import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/exam/widgets/exam_keyboard_shortcuts_controller.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';

void main() {
  Widget wrapWithApp(Widget child, {Size surfaceSize = const Size(1280, 800)}) {
    return MediaQuery(
      data: MediaQueryData(size: surfaceSize),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: child),
      ),
    );
  }

  group('ExamKeyboardListener & ExamKeyboardShortcutsController', () {
    testWidgets('TAK/NIE: T, 1, ArrowLeft -> TAK (2); N, 2, ArrowRight -> NIE (1)',
        (WidgetTester tester) async {
      final List<int> selected = <int>[];

      await tester.pumpWidget(
        wrapWithApp(
          ExamKeyboardListener(
            isYesNo: true,
            onSelectOption: selected.add,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyT);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyT);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyN);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyN);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);

      expect(selected, <int>[2, 2, 2, 1, 1, 1]);
    });

    testWidgets('A/B/C: A/1 -> 1, B/2 -> 2, C/3 -> 3',
        (WidgetTester tester) async {
      final List<int> selected = <int>[];

      await tester.pumpWidget(
        wrapWithApp(
          ExamKeyboardListener(
            isYesNo: false,
            onSelectOption: selected.add,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit1);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit2);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit3);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit3);

      expect(selected, <int>[1, 1, 2, 2, 3, 3]);
    });

    testWidgets('Space i Enter przechodzą dalej z debounce 350 ms',
        (WidgetTester tester) async {
      int advanceCount = 0;

      await tester.pumpWidget(
        wrapWithApp(
          ExamKeyboardListener(
            isYesNo: true,
            onSelectOption: (_) {},
            onAdvanceOrSubmit: () => advanceCount++,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      expect(advanceCount, 1);

      // Ponowna Spacja po 100 ms powinna być zablokowana przez debounce 350 ms.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      expect(advanceCount, 1);

      // Po upływie >= 350 ms od pierwszego wciśnięcia Spacja znów działa.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      expect(advanceCount, 2);

      // Enter po wygaśnięciu debounce także przechodzi dalej.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      expect(advanceCount, 3);
    });

    testWidgets('I (AI Instruktor) i R (Powtórz wideo) działają tylko w trybie nauki',
        (WidgetTester tester) async {
      int aiToggles = 0;
      int videoReplays = 0;

      // Tryb egzaminacyjny (isStudyMode: false) ignoruje I oraz R.
      await tester.pumpWidget(
        wrapWithApp(
          ExamKeyboardListener(
            isYesNo: true,
            isStudyMode: false,
            onSelectOption: (_) {},
            onToggleAiInstructor: () => aiToggles++,
            onReplayVideo: () => videoReplays++,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyI);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyI);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
      expect(aiToggles, 0);
      expect(videoReplays, 0);

      // Tryb nauki (isStudyMode: true) obsługuje I oraz R.
      await tester.pumpWidget(
        wrapWithApp(
          ExamKeyboardListener(
            isYesNo: true,
            isStudyMode: true,
            onSelectOption: (_) {},
            onToggleAiInstructor: () => aiToggles++,
            onReplayVideo: () => videoReplays++,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyI);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyI);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
      expect(aiToggles, 1);
      expect(videoReplays, 1);
    });
  });

  group('Dyskretne badge klawiszy na szerokich ekranach (>= 1024 px)', () {
    testWidgets('YesNoAnswerBar i AbcAnswerList pokazują [T]/[N]/[A]/[B]/[C] >= 1024 px',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        wrapWithApp(
          Column(
            children: [
              YesNoAnswerBar(
                selectedValue: null,
                onSelected: (_) {},
              ),
              const SizedBox(height: 16),
              AbcAnswerList(
                options: const ['Opcja A', 'Opcja B', 'Opcja C'],
                selectedValue: null,
                onSelected: (_) {},
              ),
            ],
          ),
          surfaceSize: const Size(1280, 800),
        ),
      );

      expect(find.text('[T]'), findsOneWidget);
      expect(find.text('[N]'), findsOneWidget);
      expect(find.text('[A]'), findsOneWidget);
      expect(find.text('[B]'), findsOneWidget);
      expect(find.text('[C]'), findsOneWidget);
    });

    testWidgets('Na wąskich ekranach (< 1024 px) badge klawiszy są ukryte',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        wrapWithApp(
          Column(
            children: [
              YesNoAnswerBar(
                selectedValue: null,
                onSelected: (_) {},
              ),
              const SizedBox(height: 16),
              AbcAnswerList(
                options: const ['Opcja A', 'Opcja B', 'Opcja C'],
                selectedValue: null,
                onSelected: (_) {},
              ),
            ],
          ),
          surfaceSize: const Size(390, 844),
        ),
      );

      expect(find.text('[T]'), findsNothing);
      expect(find.text('[N]'), findsNothing);
      expect(find.text('[A]'), findsNothing);
      expect(find.text('[B]'), findsNothing);
      expect(find.text('[C]'), findsNothing);
    });
  });
}
