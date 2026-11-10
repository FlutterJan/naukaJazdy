import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/learning/flashcards_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('Szybkie Fiszki (Swipe Mode)', () {
    test(
        'selectQuickFlashcards covers speed, distance, dimensions, alcohol, inspections, and exterior lights',
        () async {
      await QuestionRepository.instance.ensureInitialized();
      final bQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense('B');

      final deck = selectQuickFlashcards(bQuestions, limit: 36);
      expect(deck, hasLength(36));

      final topics = deck.map((e) => e.topic).toSet();
      expect(topics, containsAll(FlashcardTopic.values));
    });

    testWidgets(
        'tapping card executes 3D rotationY flip in AnimatedSwitcher and swiping right/left updates SpacedRepetitionService',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      late List<QuickFlashcardItem> noMediaDeck;

      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();

        final noMediaB = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .where((q) => q.mediaType == MediaType.none)
            .toList();
        noMediaDeck = <QuickFlashcardItem>[
          QuickFlashcardItem(
            question: noMediaB[0],
            topic: FlashcardTopic.speedLimits,
            relevanceScore: 50,
          ),
          QuickFlashcardItem(
            question: noMediaB[1],
            topic: FlashcardTopic.alcoholLimits,
            relevanceScore: 50,
          ),
        ];
      });

      final q1 = noMediaDeck[0].question;
      final q2 = noMediaDeck[1].question;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: FlashcardsScreen(overrideDeck: noMediaDeck),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Awers jest widoczny, rewers ukryty.
      expect(find.byKey(const Key('flashcard_front_face')), findsOneWidget);
      expect(find.byKey(const Key('flashcard_back_face')), findsNothing);
      expect(find.text('Karta 1 / 2 • Kat. B'), findsOneWidget);

      // 2. Dotknięcie karty obraca ją w 3D (AnimatedSwitcher + Matrix4.rotationY) pokazując Rewers.
      await tester.tap(find.byKey(const Key('flashcard_flip_surface')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(Transform), findsWidgets);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('flashcard_back_face')), findsOneWidget);
      expect(find.text('POPRAWNA ODPOWIEDŹ'), findsOneWidget);

      // 3. Przesunięcie w prawo ("Umiem ✓") -> aktualizuje SM-2 jako learning (reps: 1).
      await tester.drag(
        find.byKey(const Key('flashcard_swipe_area')),
        const Offset(250, 0),
      );
      await tester.pumpAndSettle();

      final sm2AfterRight = SpacedRepetitionService.getStateForQuestion(
        licenseCode: 'B',
        questionId: q1.id,
      );
      expect(sm2AfterRight.repetitions, 1);
      expect(sm2AfterRight.masteryLevel, MasteryLevel.learning);

      // 4. Przesunięcie drugiej karty w lewo ("Powtórz ✗") -> oznacza hardMistake.
      expect(find.text('Karta 2 / 2 • Kat. B'), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('flashcard_swipe_area')),
        const Offset(-250, 0),
      );
      await tester.pumpAndSettle();

      final sm2AfterLeft = SpacedRepetitionService.getStateForQuestion(
        licenseCode: 'B',
        questionId: q2.id,
      );
      expect(sm2AfterLeft.repetitions, 0);
      expect(sm2AfterLeft.masteryLevel, MasteryLevel.hardMistake);

      // Podsumowanie sesji fiszek z opcjami powtórki:
      expect(find.text('Talia fiszek ukończona!'), findsOneWidget);
      expect(find.text('Umiem ✓: 1'), findsOneWidget);
      expect(find.text('Powtórz ✗: 1'), findsOneWidget);
    });

    testWidgets('opens FlashcardsScreen smoothly from DashboardScreen',
        (tester) async {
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
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('dashboard_flashcards_card')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_flashcards_card')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(FlashcardsScreen), findsOneWidget);
      expect(find.text('Szybkie Fiszki'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);
    });
  });
}

