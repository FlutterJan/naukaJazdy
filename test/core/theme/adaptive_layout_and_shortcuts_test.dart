import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/adaptive_layout.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
      'kategoriaIndex': 1,
      'jezykIndex': 0,
    });
  });

  group('Adaptive orientation & NavigationRail on tablets', () {
    test('allows all 4 orientations on tablets (>=600) and locks portrait on phones',
        () {
      expect(
        AdaptiveLayout.preferredOrientationsForDisplaySize(
          const Size(1024, 768),
        ),
        unorderedEquals(DeviceOrientation.values),
      );
      expect(
        AdaptiveLayout.preferredOrientationsForDisplaySize(
          const Size(768, 1024),
        ),
        unorderedEquals(DeviceOrientation.values),
      );
      expect(
        AdaptiveLayout.preferredOrientationsForDisplaySize(
          const Size(390, 844),
        ),
        equals(const <DeviceOrientation>[
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]),
      );
    });

    testWidgets(
        'configurePreferredOrientations sends all 4 orientations for iPad display size',
        (tester) async {
      List<String>? capturedOrientations;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            capturedOrientations =
                List<String>.from(call.arguments as List<dynamic>);
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await configurePreferredOrientations(
        logicalDisplaySize: const Size(1180, 820),
      );

      expect(capturedOrientations, hasLength(4));
      expect(
        capturedOrientations,
        containsAll(<String>[
          'DeviceOrientation.portraitUp',
          'DeviceOrientation.portraitDown',
          'DeviceOrientation.landscapeLeft',
          'DeviceOrientation.landscapeRight',
        ]),
      );
    });

    testWidgets(
        'MyApp adapts between NavigationRail (iPad landscape) and NavigationBar (iPad Split View)',
        (tester) async {
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
      });

      await tester.binding.setSurfaceSize(const Size(1180, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app_navigation_rail')), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);

      final rail = find.byKey(const Key('app_navigation_rail'));
      for (final tab in const <String>['Nauka', 'Testy', 'Wiedza', 'Profil', 'Start']) {
        await tester.tap(find.descendant(of: rail, matching: find.text(tab)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // Symulacja zwężenia okna do iPad Split View (480x820).
      await tester.binding.setSurfaceSize(const Size(480, 820));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app_navigation_rail')), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('QuestionScreen tablet 2-column WORD layout & keyboard shortcuts', () {
    testWidgets(
        'uses 2-column layout on iPad landscape, adapts in Split View and handles T/N, 1/2/3, H, Enter/Space shortcuts',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final allNoMedia = QuestionRepository.instance.allQuestions
          .where((q) => q.mediaType == MediaType.none)
          .toList();
      final yesNoQ = allNoMedia.firstWhere((q) => q.isYesNo);
      final abcQ = allNoMedia.firstWhere((q) => !q.isYesNo);
      final thirdQ = allNoMedia.firstWhere(
        (q) => q.id != yesNoQ.id && q.id != abcQ.id,
      );

      await tester.binding.setSurfaceSize(const Size(1024, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[],
            questionIds: <int>[yesNoQ.id, abcQ.id, thirdQ.id],
            akutlanyIndexPyt: 0,
            indexKategorii: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Układ dwukolumnowy na iPadzie w poziomie: media po lewej, opcje po prawej.
      expect(
        find.byKey(const Key('question_two_column_layout')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('keyboard_shortcuts_strip')), findsOneWidget);
      final mediaLeft = tester.getCenter(find.byKey(ValueKey('media_${yesNoQ.id}'))).dx;
      final answerRight = tester.getCenter(find.byKey(const Key('yes_no_option_2'))).dx;
      expect(mediaLeft, lessThan(answerRight));
      expect(tester.takeException(), isNull);

      // Skrót T (Tak = 2) oraz N (Nie = 1) na pytaniu Tak/Nie.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.pumpAndSettle();
      expect(
        ProgressRepository.instance
            .getQuestionProgress('B', yesNoQ.id)
            .isAnswered,
        isTrue,
      );

      // Skrót H otwiera dolny arkusz podpowiedzi/wyjaśnienia.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      expect(find.text('Zamknij'), findsOneWidget);

      // Zamknięcie podpowiedzi, następnie Enter przechodzi do pytania 2 (ABC).
      await tester.tap(find.text('Zamknij'));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 2 / 3'), findsOneWidget);

      // Skróty 1/2/3 na pytaniu A/B/C -> klawisz 2 wybiera odpowiedź B.
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.pumpAndSettle();
      expect(
        ProgressRepository.instance.getQuestionProgress('B', abcQ.id).isAnswered,
        isTrue,
      );

      // Spacja przechodzi do pytania 3 / 3.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 3 / 3'), findsOneWidget);

      // W trybie Split View (500x768) wraca czysto do jednej kolumny bez błędów układu.
      await tester.binding.setSurfaceSize(const Size(500, 768));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('question_two_column_layout')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('ExamQuestionScreen tablet 2-column WORD layout & keyboard shortcuts',
      () {
    testWidgets(
        'renders 2-column WORD workstation on iPad landscape and supports T/N, 1/2/3, Enter/Space and Training H shortcut',
        (tester) async {
      late int yesNoRowIndex;
      late int abcRowIndex;
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        final String csvText = await rootBundle.loadString('assets/DANE1.csv');
        final List<List<dynamic>> rows = QuestionRepository.parseCsvRows(csvText);
        yesNoRowIndex = -1;
        abcRowIndex = -1;
        for (int i = 1; i < rows.length; i++) {
          final model = QuestionRepository.buildNormalizedQuestion(rows[i]);
          if (model.mediaType != MediaType.none) continue;
          if (model.isYesNo && yesNoRowIndex < 0) {
            yesNoRowIndex = i;
          } else if (!model.isYesNo && abcRowIndex < 0) {
            abcRowIndex = i;
          }
          if (yesNoRowIndex >= 0 && abcRowIndex >= 0) break;
        }
      });

      expect(yesNoRowIndex, greaterThan(0));
      expect(abcRowIndex, greaterThan(0));

      await tester.binding.setSurfaceSize(const Size(1180, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Future<void> pumpExamLoaded() async {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 220)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      // 1. Tryb Państwowy WORD: pytanie podstawowe Tak/Nie -> T/N, brak H, Enter dalej do pyt. 2 (ABC).
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: ExamQuestionScreen(
              kategoriaPrawaJazdy: 1,
              index: <int>[yesNoRowIndex, abcRowIndex],
              akutlanyIndexPyt: 0,
              indexTestu: -1,
              currentScore: 0,
              examMode: ExamSimulationMode.officialWord,
              tickDuration: const Duration(seconds: 30),
            ),
          ),
        ),
      );
      await pumpExamLoaded();

      expect(find.byKey(const Key('exam_two_column_layout')), findsOneWidget);
      expect(find.byKey(const Key('keyboard_shortcuts_strip')), findsOneWidget);
      expect(find.textContaining('Pytanie 1 / 2'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final FilledButton nextBefore = tester.widget(
        find.byKey(const Key('exam_next_button')),
      );
      expect(nextBefore.onPressed, isNull);

      // Klawisz H nie może pokazać podpowiedzi na państwowym egzaminie WORD.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(find.text('Zamknij'), findsNothing);

      // Klawisz T wybiera odpowiedź (Tak) i odblokowuje przycisk Następne pytanie.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.pump();

      final FilledButton nextAfter = tester.widget(
        find.byKey(const Key('exam_next_button')),
      );
      expect(nextAfter.onPressed, isNotNull);

      // Enter przechodzi do pytania 2 / 2 (ABC).
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await pumpExamLoaded();
      expect(find.textContaining('Pytanie 2 / 2'), findsOneWidget);
      expect(find.byKey(const Key('abc_option_1')), findsOneWidget);

      // 2. Tryb Treningowy (ABC): 1/2/3 wybiera opcję, H otwiera podpowiedź, Enter zatwierdza, Spacja dalej.
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: ExamQuestionScreen(
              kategoriaPrawaJazdy: 1,
              index: <int>[abcRowIndex, yesNoRowIndex],
              akutlanyIndexPyt: 0,
              indexTestu: -1,
              currentScore: 0,
              examMode: ExamSimulationMode.training,
              tickDuration: const Duration(seconds: 30),
            ),
          ),
        ),
      );
      await pumpExamLoaded();

      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.pump();
      final FilledButton confirmBtn = tester.widget(
        find.byKey(const Key('exam_confirm_answer_button')),
      );
      expect(confirmBtn.onPressed, isNotNull);

      // Pierwszy Enter zatwierdza odpowiedź w Trybie Treningowym.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('exam_next_button')), findsOneWidget);

      // H w Trybie Treningowym otwiera arkusz podpowiedzi.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      expect(find.text('Zamknij'), findsOneWidget);
      await tester.tap(find.text('Zamknij'));
      await tester.pumpAndSettle();

      // Druga Spacja po zatwierdzeniu przechodzi do pytania 2 / 2.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await pumpExamLoaded();
      expect(find.textContaining('Pytanie 2 / 2'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
