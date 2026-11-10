import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/learning/session_summary_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SessionSummaryScreen (Koniec)', () {
    testWidgets(
        'renders animated trophy, accuracy percentage, XP, streak, and launches mistake drill, next category & back to categories',
        (tester) async {
      late List<QuestionModel> noMediaB;
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        noMediaB = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .where((q) => q.mediaType == MediaType.none)
            .toList();
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: noMediaB[0].id,
          isCorrect: true,
        );
      });

      final wrongIds = <int>[noMediaB[1].id, noMediaB[2].id];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SessionSummaryScreen(
            categoryIndex: 0,
            licenseIndex: 1,
            correctCount: 8,
            totalCount: 10,
            wrongQuestionIds: wrongIds,
            xpEarned: 150,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Animowane trofeum z assets/trophy.png
      expect(
        find.byKey(const Key('summary_trophy_animation')),
        findsOneWidget,
      );
      final trophyImg = tester.widget<Image>(
        find.descendant(
          of: find.byKey(const Key('summary_trophy_animation')),
          matching: find.byType(Image),
        ),
      );
      expect(trophyImg.image, isA<AssetImage>());
      expect((trophyImg.image as AssetImage).assetName, 'assets/trophy.png');

      // 2. Statystyki działu: 80% poprawnych odpowiedzi, Opanowane vs Błędy, +150 XP i Streak
      expect(find.text('80% poprawnych odpowiedzi'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('+150 XP'), findsOneWidget);
      expect(find.byKey(const Key('summary_streak_pill')), findsOneWidget);

      // 3. Wszystkie 3 przyciski akcji
      expect(
        find.text('Popraw błędne pytania z tego działu (2)'),
        findsOneWidget,
      );
      expect(find.text('Kolejny dział tematyczny →'), findsOneWidget);
      expect(find.text('Wróć do listy działów'), findsOneWidget);

      // Akcja 1: Popraw błędne pytania z tego działu (2) -> uruchamia sesję z samymi błędnymi pytaniami!
      await tester.ensureVisible(
        find.byKey(const Key('summary_fix_mistakes_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('summary_fix_mistakes_button')));
      await tester.pumpAndSettle();

      final drillScreen =
          tester.widget<QuestionScreen>(find.byType(QuestionScreen));
      expect(drillScreen.questionIds, wrongIds);
      expect(find.text('Pytanie 1 / 2'), findsOneWidget);
    });

    testWidgets(
        'Kolejny dział tematyczny and Wróć do listy działów navigate properly',
        (tester) async {
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      // Przejście do kolejnego działu tematycznego:
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SessionSummaryScreen(
              categoryIndex: 0,
              licenseIndex: 1,
              correctCount: 10,
              totalCount: 10,
              wrongQuestionIds: <int>[],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Popraw błędne pytania z tego działu (0)'),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const Key('summary_next_category_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('summary_next_category_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final nextQuestion =
          tester.widget<QuestionScreen>(find.byType(QuestionScreen));
      expect(nextQuestion.indexKategorii, 1);

      // Powrót do listy działów (Kategorie):
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('summary_second_scope'),
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            key: const ValueKey('summary_second_app'),
            theme: AppTheme.lightTheme,
            home: const SessionSummaryScreen(
              categoryIndex: 0,
              licenseIndex: 1,
              correctCount: 5,
              totalCount: 5,
              wrongQuestionIds: <int>[],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('summary_back_to_categories_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('summary_back_to_categories_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Kategorie), findsOneWidget);
    });
  });
}
