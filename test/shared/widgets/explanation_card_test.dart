import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/question.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/shared/widgets/primary_button.dart';
import 'package:nauka_jazdy/shared/widgets/progress_bar.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:nauka_jazdy/zapisanePyt.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    ExplanationTranslatorService.setTestTranslator(null);
    ExplanationTranslatorService.clearMemoryCache();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() {
    ExplanationTranslatorService.setTestTranslator(null);
    ExplanationTranslatorService.clearMemoryCache();
  });

  group('ExplanationTranslatorService', () {
    test('returns Polish untouched, translates via API with cache, and falls back offline',
        () async {
      final pl = await ExplanationTranslatorService.translate(
        'Należy ustąpić pierwszeństwa.',
        'pl',
      );
      expect(pl, 'Należy ustąpić pierwszeństwa.');

      var networkCalls = 0;
      final okClient = MockClient((request) async {
        networkCalls++;
        expect(request.url.queryParameters['langpair'], 'pl|en');
        return http.Response(
          '{"responseStatus": 200, "responseData": {"translatedText": "You must yield the right of way."}}',
          200,
        );
      });

      final en1 = await ExplanationTranslatorService.translate(
        'Należy ustąpić pierwszeństwa.',
        'en',
        httpClient: okClient,
      );
      expect(en1, 'You must yield the right of way.');
      expect(networkCalls, 1);

      // Ponowne wywołanie trafia do cache bez wywołania sieci.
      final en2 = await ExplanationTranslatorService.translate(
        'Należy ustąpić pierwszeństwa.',
        'en',
        httpClient: okClient,
      );
      expect(en2, 'You must yield the right of way.');
      expect(networkCalls, 1);

      // Błąd sieci -> bezpieczny fallback do wersji polskiej.
      final failingClient = MockClient(
        (_) async => throw Exception('No network'),
      );
      final deOffline = await ExplanationTranslatorService.translate(
        'Zakaz wjazdu.',
        'de',
        httpClient: failingClient,
      );
      expect(deOffline, 'Zakaz wjazdu.');
    });
  });

  group('ExamExplanationCard', () {
    testWidgets(
        'expands with AnimatedSize & AnimatedOpacity and renders localized/correct/wrong headers & points',
        (tester) async {
      bool visible = false;
      bool correct = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => setState(() {
                        visible = true;
                        correct = true;
                      }),
                      child: const Text('Show Correct'),
                    ),
                    ElevatedButton(
                      onPressed: () => setState(() {
                        visible = true;
                        correct = false;
                      }),
                      child: const Text('Show Wrong'),
                    ),
                    ExamExplanationCard(
                      isVisible: visible,
                      isCorrect: correct,
                      points: 3,
                      correctAnswerLabel: 'Tak',
                      explanationPl: 'Kierujący ruchem zakazuje wjazdu.',
                      languageCode: 'pl',
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      expect(find.byType(AnimatedSize), findsOneWidget);
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        0.0,
      );
      expect(find.byKey(const Key('exam_explanation_card')), findsNothing);

      await tester.tap(find.text('Show Correct'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1.0,
      );
      expect(find.text('✓ Dobrze! (+3 pkt)'), findsOneWidget);
      expect(find.text('3 pkt'), findsOneWidget);
      expect(find.text('Kierujący ruchem zakazuje wjazdu.'), findsOneWidget);

      await tester.tap(find.text('Show Wrong'));
      await tester.pumpAndSettle();
      expect(
        find.text('✗ Błędna odpowiedź (Poprawna: Tak)'),
        findsOneWidget,
      );
    });

    testWidgets(
        'displays translated explanation when app language is EN/DE/UK',
        (tester) async {
      ExplanationTranslatorService.setTestTranslator((text, lang) async {
        return switch (lang) {
          'en' => 'A traffic officer prohibits entry.',
          'de' => 'Ein Verkehrspolizist verbietet die Einfahrt.',
          'uk' => 'Регулювальник забороняє вʼїзд.',
          _ => text,
        };
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: ExamExplanationCard(
              isVisible: true,
              isCorrect: true,
              points: 2,
              correctAnswerLabel: 'A',
              explanationPl: 'Kierujący ruchem zakazuje wjazdu.',
              languageCode: 'en',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('✓ Correct! (+2 pts)'), findsOneWidget);
      expect(find.text('A traffic officer prohibits entry.'), findsOneWidget);
    });
  });

  group('Question & ZapisanePyt inline explanation + toolbar hint UX', () {
    testWidgets(
        'Question shows hint before answering and expands explanation card automatically after answer tap',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      // Pytanie 99: pkt = 3, poprawna odpowiedź = "Tak"
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Question(
            kategoriaPrawaJazdy: 1,
            index: <int>[],
            questionIds: <int>[99],
            akutlanyIndexPyt: 0,
            indexKategorii: 6,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Przed wyborem odpowiedzi karta wyjaśnienia jest zwinięta.
      expect(find.byKey(const Key('exam_explanation_card')), findsNothing);

      // Przycisk wyjaśnienia na dolnym pasku otwiera podpowiedź przed odpowiedzią.
      expect(find.byKey(const Key('question_explain_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('question_explain_button')));
      await tester.pumpAndSettle();
      expect(find.text('Podpowiedź'), findsOneWidget);
      expect(
        find.textContaining('Osoba kierująca ruchem'),
        findsOneWidget,
      );
      await tester.tap(find.text('Zamknij'));
      await tester.pumpAndSettle();

      // Po wybraniu odpowiedzi wyjaśnienie rozwija się automatycznie pod przyciskami.
      await tester.tap(find.byKey(const Key('yes_no_option_1'))); // Nie (błąd)
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('exam_explanation_card')), findsOneWidget);
      expect(
        find.text('✗ Błędna odpowiedź (Poprawna: Tak)'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('exam_explanation_card')),
          matching: find.text('3 pkt'),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Osoba kierująca ruchem'),
        findsOneWidget,
      );
    });

    testWidgets(
        'ZapisanePyt shows toolbar hint before answering and expands explanation card on tap',
        (tester) async {
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await ProgressRepository.instance.setFavorite(
          licenseCode: 'B',
          questionId: 99,
          isFavorite: true,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(
            themeMode: ThemeMode.light,
            home: ZapisanePyt(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find
            .ancestor(
              of: find.byKey(const Key('review_tab_favorites')),
              matching: find.byType(InkWell),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('favorite_question_card_99')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('exam_explanation_card')), findsNothing);
      expect(find.byKey(const Key('hint_toolbar_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('yes_no_option_2'))); // Tak (dobrze)
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('exam_explanation_card')), findsOneWidget);
      expect(find.text('✓ Dobrze! (+3 pkt)'), findsOneWidget);
      expect(
        find.textContaining('Osoba kierująca ruchem'),
        findsOneWidget,
      );
    });
  });

  group('Daylight Precision Surface Hierarchy (PROMPT 05)', () {
    testWidgets(
        'ExamExplanationCard renders #FFFFFF background, accent bar, lightCardShadows and #EFF6FF/#1D4ED8 legal pill in Light Mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Column(
              children: [
                ExamExplanationCard(
                  isVisible: true,
                  isCorrect: true,
                  points: 3,
                  correctAnswerLabel: 'Tak',
                  explanationPl:
                      'Art. 5 ust. 1 ustawy Prawo o ruchu drogowym nakazuje stosować się do poleceń osoby kierującej ruchem.',
                  languageCode: 'pl',
                  legalCitation: 'Art. 5 ust. 1 PoRD',
                ),
                ExamExplanationCard(
                  isVisible: true,
                  isCorrect: false,
                  points: 2,
                  correctAnswerLabel: 'Nie',
                  explanationPl: 'Znak B-20 nakazuje bezwzględne zatrzymanie.',
                  languageCode: 'pl',
                  legalCitation: '§ 21 Rozp. ZSD',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cards = tester
          .widgetList<AppCard>(find.byKey(const Key('exam_explanation_card')))
          .toList();
      expect(cards, hasLength(2));
      expect(cards[0].backgroundColor, AppColors.lightCard);
      expect(cards[0].showShadow, isTrue);
      expect(cards[1].backgroundColor, AppColors.lightCard);
      expect(cards[1].showShadow, isTrue);

      final accentBars = tester
          .widgetList<ColoredBox>(
            find.byKey(const Key('exam_explanation_accent_bar')),
          )
          .toList();
      expect(accentBars, hasLength(2));
      expect(accentBars[0].color, AppColors.success);
      expect(accentBars[1].color, AppColors.error);

      final pillContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(const Key('exam_legal_basis_pill')).first,
              matching: find.byType(Container),
            )
            .first,
      );
      final pillDecoration = pillContainer.decoration! as BoxDecoration;
      expect(pillDecoration.color, const Color(0xFFEFF6FF));

      final pillText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('exam_legal_basis_pill')).first,
          matching: find.byType(Text),
        ),
      );
      expect(pillText.style?.color, const Color(0xFF1D4ED8));
    });

    testWidgets(
        'ProgressBar uses #E2E8F0 (AppColors.lightBorder) unfilled track in Light Mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: ProgressBar(progress: 0.42),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final track = tester.widget<Container>(
        find.byKey(const Key('progress_bar_track')),
      );
      final trackDecoration = track.decoration! as BoxDecoration;
      expect(trackDecoration.color, AppColors.lightBorder);
      expect(trackDecoration.color, const Color(0xFFE2E8F0));
      expect(find.text('42%'), findsOneWidget);
    });

    testWidgets(
        'PrimaryButton renders Daylight variants, handles tap, disabled & loading states',
        (tester) async {
      int tapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                PrimaryButton(
                  key: const Key('primary_btn_main'),
                  label: 'Rozpocznij test',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => tapped++,
                ),
                const PrimaryButton(
                  key: Key('primary_btn_secondary'),
                  label: 'Szczegóły',
                  variant: PrimaryButtonVariant.secondary,
                  onPressed: null,
                ),
                PrimaryButton(
                  key: const Key('primary_btn_tonal'),
                  label: 'Podstawa prawna',
                  variant: PrimaryButtonVariant.tonal,
                  onPressed: () {},
                ),
                PrimaryButton(
                  key: const Key('primary_btn_loading'),
                  label: 'Zapisywanie',
                  isLoading: true,
                  onPressed: () => tapped++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('primary_btn_main')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tapped, 1);

      // Disabled secondary button & loading button do not fire onPressed.
      await tester.tap(find.byKey(const Key('primary_btn_secondary')));
      await tester.tap(find.byKey(const Key('primary_btn_loading')));
      await tester.pump();
      expect(tapped, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}

