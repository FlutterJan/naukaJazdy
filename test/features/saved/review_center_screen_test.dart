import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/saved/review_center_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('ReviewCenterScreen (Centrum Powtórek)', () {
    testWidgets(
        'renders 4 review mode tabs, sorts mistakes descending, searches favorites by #ID, flips flashcards, and constrains tablet width to 600px',
        (tester) async {
      final today = DateTime(2026, 11, 10, 12, 0);
      late SharedPreferences prefs;
      late QuestionModel q1;
      late QuestionModel q2;
      late QuestionModel q3;

      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
        'ulubione_podpowiedzi': <String>[
          'Zawsze ustąp pierwszeństwa pojazdowi szynowemu z prawej strony.',
        ],
      });

      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();

        final noMediaB = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .where((q) => q.mediaType == MediaType.none)
            .toList();
        q1 = noMediaB[0];
        q2 = noMediaB[1];
        q3 = noMediaB[2];

        await ProgressRepository.instance.setFavorite(
          licenseCode: 'B',
          questionId: q3.id,
          isFavorite: true,
          explanationHint:
              'Zawsze ustąp pierwszeństwa pojazdowi szynowemu z prawej strony.',
        );
        // q1: 1 błąd, q2: 3 błędy (powinno być wyżej w Moje Błędy i SM-2 Dziś!)
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: q1.id,
          isCorrect: false,
          answeredAt: today,
        );
        for (int i = 0; i < 3; i++) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: q2.id,
            isCorrect: false,
            answeredAt: today,
          );
        }
      });

      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            reviewClockProvider.overrideWithValue(today),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ReviewCenterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Zamiast komunikatu "Brak zapisanych pytań" wyświetlane są 4 zakładki trybów.
      expect(find.text('Brak zapisanych pytań.'), findsNothing);
      expect(find.byKey(const Key('review_tab_sm2')), findsOneWidget);
      expect(find.byKey(const Key('review_tab_mistakes')), findsOneWidget);
      expect(find.byKey(const Key('review_tab_favorites')), findsOneWidget);
      expect(find.byKey(const Key('review_tab_hints')), findsOneWidget);

      // Tab 0 (SM-2 Dziś) zawiera oba błędne pytania.
      expect(find.text('Do powtórki na dziś (Smart SM-2)'), findsOneWidget);
      expect(find.byKey(Key('sm2_question_card_${q2.id}')), findsOneWidget);

      Future<void> tapTab(Key tabKey) async {
        final inkWell = find
            .ancestor(
              of: find.byKey(tabKey),
              matching: find.byType(InkWell),
            )
            .first;
        await tester.tap(inkWell);
        await tester.pumpAndSettle();
      }

      // 2. Zakładka Moje Błędy: q2 (3 błędy) wyżej niż q1 (1 błąd).
      await tapTab(const Key('review_tab_mistakes'));

      final double q2Y = tester
          .getTopLeft(find.byKey(Key('mistake_question_card_${q2.id}')))
          .dy;
      final double q1Y = tester
          .getTopLeft(find.byKey(Key('mistake_question_card_${q1.id}')))
          .dy;
      expect(q2Y, lessThan(q1Y));
      expect(find.text('Pomyłek: 3'), findsOneWidget);

      // 3. Zakładka Ulubione: #ID i wyszukiwarka.
      await tapTab(const Key('review_tab_favorites'));

      expect(find.text('#${q3.id}'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('review_favorites_search')),
        '#${q3.id}',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(Key('favorite_question_card_${q3.id}')), findsOneWidget);

      // Uruchomienie sesji ulubionych na tablecie (1024px) -> uiWidth <= 600px!
      await tester.tap(find.byKey(const Key('review_start_favorites_button')));
      await tester.pumpAndSettle();

      final RenderBox solverBodyBox = tester.renderObject(
        find.byKey(Key('saved_solver_constrained_body_${q3.id}')),
      );
      expect(solverBodyBox.size.width, 600.0);

      // Powrót do Centrum Powtórek.
      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();

      // 4. Zakładka Zapisane podpowiedzi i zasady (Fiszki).
      await tapTab(const Key('review_tab_hints'));

      expect(find.text('Zapisane podpowiedzi i zasady'), findsOneWidget);
      expect(
        find.byKey(const Key('flashcards_toggle_all_button')),
        findsOneWidget,
      );
      expect(find.text('Dotknij, aby odkryć'), findsWidgets);

      await tester.tap(find.byKey(const Key('flashcards_toggle_all_button')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Zawsze ustąp pierwszeństwa pojazdowi szynowemu z prawej strony.',
        ),
        findsOneWidget,
      );
    });
  });
}
