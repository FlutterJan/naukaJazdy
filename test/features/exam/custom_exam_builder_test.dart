import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/screens/custom_exam_builder_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    await QuestionRepository.instance.ensureInitialized();
    await RoadSignRepository.instance.ensureInitialized();
  });

  Widget wrapWithApp(Widget child) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: child,
      ),
    );
  }

  group('CustomExamGenerator - 4 Presety 1-Click', () {
    test('Preset 1: Zabójcy Egzaminu WORD generuje 25 pytań wyłącznie za 3 pkt',
        () {
      final generator = CustomExamGenerator(random: math.Random(42));
      final preset = kCustomExamPresets.firstWhere(
        (p) => p.id == CustomExamPresetId.threePointKillers,
      );
      final config = CustomExamGenerator.configFromPreset(
        preset,
        licenseCategory: LicenseCategory.b,
      );
      final sheet = generator.generateSheetSync(config);

      expect(sheet.questions.length, 25);
      expect(sheet.timerEnabled, isTrue);
      expect(sheet.globalTimeLimit, isNull);
      for (final q in sheet.questions) {
        expect(q.points, 3);
      }
    });

    test(
        'Preset 2: Tylko Skrzyżowania, Ronda i Sygnalizacja Świetlna generuje 30 pytań z działów 5, 6, 7, 12',
        () {
      final generator = CustomExamGenerator(random: math.Random(7));
      final preset = kCustomExamPresets.firstWhere(
        (p) => p.id == CustomExamPresetId.intersectionsAndSignals,
      );
      final config = CustomExamGenerator.configFromPreset(
        preset,
        licenseCategory: LicenseCategory.b,
      );
      final sheet = generator.generateSheetSync(config);

      expect(sheet.questions.length, 30);
      expect(sheet.timerEnabled, isTrue);

      final allowedIds = <int>{};
      for (final idx in const <int>[5, 6, 7, 12]) {
        allowedIds.addAll(
          QuestionRepository.instance
              .getQuestionsForThematicCategory(idx, 'B')
              .map((q) => q.id),
        );
      }
      for (final q in sheet.questions) {
        expect(allowedIds.contains(q.id), isTrue);
      }
    });

    test(
        'Preset 3: Wielki Sprawdzian ze Znaków Pionowych i Poziomych generuje 30 pytań z działów 0..4',
        () {
      final generator = CustomExamGenerator(random: math.Random(99));
      final preset = kCustomExamPresets.firstWhere(
        (p) => p.id == CustomExamPresetId.signsMastery,
      );
      final config = CustomExamGenerator.configFromPreset(
        preset,
        licenseCategory: LicenseCategory.b,
      );
      final sheet = generator.generateSheetSync(config);

      expect(sheet.questions.length, 30);
      final allowedIds = <int>{};
      for (final idx in const <int>[0, 1, 2, 3, 4]) {
        allowedIds.addAll(
          QuestionRepository.instance
              .getQuestionsForThematicCategory(idx, 'B')
              .map((q) => q.id),
        );
      }
      for (final q in sheet.questions) {
        expect(allowedIds.contains(q.id), isTrue);
      }
    });

    test(
        'Preset 4: Szybki Sprint Egzaminacyjny generuje 15 pytań z limitem 8 minut',
        () {
      final generator = CustomExamGenerator(random: math.Random(123));
      final preset = kCustomExamPresets.firstWhere(
        (p) => p.id == CustomExamPresetId.fastSprint8Min,
      );
      final config = CustomExamGenerator.configFromPreset(
        preset,
        licenseCategory: LicenseCategory.b,
      );
      final sheet = generator.generateSheetSync(config);

      expect(sheet.questions.length, 15);
      expect(sheet.timerEnabled, isFalse);
      expect(sheet.globalTimeLimit, const Duration(minutes: 8));
    });
  });

  group('CustomExamBuilderScreen - UI i przepływ egzaminu', () {
    testWidgets('wyświetla 4 presety, opcje 10/20/32/50, switch timera i 22 działy',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrapWithApp(const CustomExamBuilderScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Kreator Egzaminu Celowanego'), findsOneWidget);
      for (final preset in kCustomExamPresets) {
        expect(
          find.byKey(Key('custom_exam_preset_${preset.id.name}')),
          findsOneWidget,
        );
      }

      for (final count in const <int>[10, 20, 32, 50]) {
        expect(find.byKey(Key('custom_exam_count_$count')), findsOneWidget);
      }

      expect(find.byKey(const Key('custom_exam_timer_switch')), findsOneWidget);
      expect(find.text('Tryb Własny (2/22)'), findsOneWidget);

      // Zaznaczenie wszystkich 22 działów (powyżej opcji liczby pytań)
      await tester.scrollUntilVisible(
        find.byKey(const Key('custom_exam_select_all_button')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('custom_exam_select_all_button')));
      await tester.pump();
      expect(find.text('Tryb Własny (22/22)'), findsOneWidget);

      // Przełączenie liczby pytań na 10 i wyłączenie timera
      await tester.scrollUntilVisible(
        find.byKey(const Key('custom_exam_count_10')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('custom_exam_count_10')));
      await tester.pump();

      await tester.scrollUntilVisible(
        find.byKey(const Key('custom_exam_timer_switch')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('custom_exam_timer_switch')));
      await tester.pump();

      expect(
        find.text('Wyłączony — spokojna analiza pytań bez odliczania sekund.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'wejście z ExamHubScreen otwiera CustomExamBuilderScreen i uruchamia sesję z wyłączonym timerem',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrapWithApp(const ExamHubScreen()));
      await tester.pumpAndSettle();

      final entryButton =
          find.byKey(const Key('exam_hub_custom_builder_button'));
      await tester.scrollUntilVisible(
        entryButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(entryButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(CustomExamBuilderScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('custom_exam_count_10')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('custom_exam_count_10')));
      await tester.pump();

      await tester.scrollUntilVisible(
        find.byKey(const Key('custom_exam_timer_switch')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('custom_exam_timer_switch')));
      await tester.pump();

      final startButton = find.byKey(const Key('custom_exam_start_button'));
      await tester.scrollUntilVisible(
        startButton,
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(startButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ExamQuestionScreen), findsOneWidget);
      expect(find.text('Tryb bez limitu czasu'), findsWidgets);
    });

    testWidgets(
        'zakończenie egzaminu celowanego prezentuje wynik na ExamResultsScreen z analizą błędów',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final signQuestions = QuestionRepository.instance
          .getQuestionsForThematicCategory(0, 'B')
          .where((q) => q.mediaType != MediaType.video)
          .take(2)
          .toList();
      expect(signQuestions.length, 2);

      await tester.pumpWidget(
        wrapWithApp(
          ExamQuestionScreen(
            kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
            index: signQuestions.map((q) => q.lp).toList(),
            akutlanyIndexPyt: 0,
            indexTestu: -4,
            currentScore: 0,
            examFormat: ExamFormat.custom,
            timerEnabled: false,
            customExamTitle: 'Testowy egzamin celowany',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Odpowiadamy na 1. pytanie i przechodzimy dalej
      final yesBtn1 = find.byKey(const ValueKey('yes_no_option_2'));
      final abcBtn1 = find.byKey(const ValueKey('abc_option_1'));
      await tester.tap(
        (yesBtn1.evaluate().isNotEmpty ? yesBtn1 : abcBtn1).last,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('exam_next_button')).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Odpowiadamy na 2. (ostatnie) pytanie i przechodzimy do wyników
      final yesBtn2 = find.byKey(const ValueKey('yes_no_option_2'));
      final abcBtn2 = find.byKey(const ValueKey('abc_option_1'));
      await tester.tap(
        (yesBtn2.evaluate().isNotEmpty ? yesBtn2 : abcBtn2).last,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('exam_next_button')).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ExamResultsScreen), findsOneWidget);
      expect(find.text('Raport z egzaminu celowanego'), findsOneWidget);
    });
  });
}
