import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('Modern Kategorie screen', () {
    testWidgets(
        'renders full category titles without 22-char truncation, search, filters, segmented bar & long-press reset',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();

        // Wyczyść ewentualny stan singletona i zapisz dane testowe.
        final cat0Questions = QuestionRepository.instance
            .getQuestionsForThematicCategory(0, 'B');
        final cat2Questions = QuestionRepository.instance
            .getQuestionsForThematicCategory(2, 'B');

        await ProgressRepository.instance.resetCategoryProgress(
          thematicIndex: 0,
          licenseIndex: LicenseCategory.b.legacyIndex,
          questionIds: cat0Questions.map((q) => q.id),
        );
        await ProgressRepository.instance.resetCategoryProgress(
          thematicIndex: 2,
          licenseIndex: LicenseCategory.b.legacyIndex,
          questionIds: cat2Questions.map((q) => q.id),
        );

        // Dział 0 ("Znaki ostrzegawcze"): W trakcie -> 10 poprawnych + 5 błędnych
        for (int i = 0; i < 10; i++) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: cat0Questions[i].id,
            isCorrect: true,
          );
        }
        for (int i = 10; i < 15; i++) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: cat0Questions[i].id,
            isCorrect: false,
          );
        }
        await ProgressRepository.instance.saveLastQuestionIndex(
          0,
          LicenseCategory.b.legacyIndex,
          7,
        );

        // Dział 2 ("Znaki nakazu"): Opanowane 100%
        for (final q in cat2Questions) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: q.id,
            isCorrect: true,
          );
        }
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Kategorie(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Pasek wyszukiwania i 4 filtry u góry ekranu.
      expect(find.byKey(const Key('category_search_field')), findsOneWidget);
      expect(find.text('Wszystkie (22)'), findsOneWidget);
      expect(find.text('W trakcie'), findsOneWidget);
      expect(find.text('Nieukończone'), findsOneWidget);
      expect(find.text('Opanowane (100%)'), findsOneWidget);

      // 2. Pełna nazwa działu 6 bez ucięcia "Sygnały dawane przez o..." oraz liczba pytań.
      await tester.scrollUntilVisible(
        find.text('Sygnały dawane przez osoby uprawnione'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        find.text('Sygnały dawane przez osoby uprawnione'),
        findsOneWidget,
      );
      expect(find.text('Sygnały dawane przez o...'), findsNothing);
      expect(find.text('50 pytań'), findsOneWidget);

      // Przewiń z powrotem na górę.
      await tester.scrollUntilVisible(
        find.text('Znaki ostrzegawcze'),
        -250,
        scrollable: find.byType(Scrollable).last,
      );

      // 3. Segmentowy pasek dla Działu 0 zawiera zarówno kolor sukcesu, jak i błędu.
      final cat0CardFinder = find.byKey(const ValueKey('category_card_0'));
      final coloredBoxes = tester
          .widgetList<ColoredBox>(
            find.descendant(
              of: cat0CardFinder,
              matching: find.byType(ColoredBox),
            ),
          )
          .map((box) => box.color)
          .toList();
      expect(coloredBoxes, contains(AppColors.success));
      expect(coloredBoxes, contains(AppColors.error));
      expect(find.text('124 pytania'), findsOneWidget);

      // 4. Filtrowanie: Opanowane (100%) -> widoczne Znaki nakazu, brak Znaków ostrzegawczych.
      await tester.tap(find.text('Opanowane (100%)'));
      await tester.pumpAndSettle();
      expect(find.text('Znaki nakazu'), findsOneWidget);
      expect(find.text('Znaki ostrzegawcze'), findsNothing);

      // Filtrowanie: W trakcie -> widoczne Znaki ostrzegawcze, brak Znaków nakazu.
      await tester.tap(find.text('W trakcie'));
      await tester.pumpAndSettle();
      expect(find.text('Znaki ostrzegawcze'), findsOneWidget);
      expect(find.text('Znaki nakazu'), findsNothing);

      // Powrót do Wszystkie (22) i test wyszukiwania.
      await tester.tap(find.text('Wszystkie (22)'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('category_search_field')),
        'Pierwsza pomoc',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('category_card_20')),
          matching: find.text('Pierwsza pomoc'),
        ),
        findsOneWidget,
      );
      expect(find.text('Znaki ostrzegawcze'), findsNothing);

      // Puste wyniki wyszukiwania i przycisk resetu filtrów.
      await tester.enterText(
        find.byKey(const Key('category_search_field')),
        'nieistniejacy_dzial_xyz',
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Brak działów spełniających kryteria'),
        findsOneWidget,
      );
      await tester.tap(find.text('Wyczyść filtry'));
      await tester.pumpAndSettle();
      expect(find.text('Znaki ostrzegawcze'), findsOneWidget);

      // 5. Długie przytrzymanie na karcie Działu 0 otwiera dialog resetu i zeruje postęp.
      await tester.longPress(find.byKey(const ValueKey('category_card_0')));
      await tester.pumpAndSettle();
      expect(find.text('Resetuj postęp działu'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_reset_category_0')));
      await tester.pumpAndSettle();

      final cat0Ids = QuestionRepository.instance
          .getQuestionsForThematicCategory(0, 'B')
          .map((q) => q.id);
      expect(
        ProgressRepository.instance.getAnsweredCountForQuestions('B', cat0Ids),
        0,
      );
      expect(
        ProgressRepository.instance.getLastQuestionIndex(
          0,
          LicenseCategory.b.legacyIndex,
        ),
        0,
      );
    });
  });
}

