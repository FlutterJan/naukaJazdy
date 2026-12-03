import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/learning/flashcards_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('PROMPT 87: Audyt merytoryczny fiszek PoRD 2026 + SVG 1:1 + SM-2', () {
    test(
        '100% selected flashcards pass PoRD 2026 audit, have legal basis, WORD trap, and SVG road signs for signs/intersections',
        () async {
      await QuestionRepository.instance.ensureInitialized();
      await RoadSignRepository.instance.ensureInitialized();

      final List<QuestionModel> bQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense('B');
      final List<QuickFlashcardItem> deck = selectQuickFlashcards(
        bQuestions,
        limit: 40,
      );

      expect(deck.length, 40);
      expect(
        deck.map((e) => e.topic).toSet(),
        containsAll(FlashcardTopic.values),
      );

      for (final QuickFlashcardItem item in deck) {
        expect(isFlashcardLegallyValid2026(item.question), isTrue);
        expect(item.effectiveLegalCitation.articleRef.trim(), isNotEmpty);
        expect(item.effectiveLegalCitation.formattedPill,
            startsWith('⚖️ Podstawa prawna:'));
        expect(item.effectiveWordTrapPl.trim(), isNotEmpty);

        if (item.topic == FlashcardTopic.roadSigns) {
          expect(item.relatedSigns, isNotEmpty,
              reason:
                  'Fiszka znakowa #${item.question.id} musi mieć powiązany znak SVG');
          for (final RoadSignModel sign in item.relatedSigns) {
            expect(sign.officialAssetPath, startsWith('assets/signs_png/'));
          }
        }
      }

      // Weryfikacja odrzucenia przestarzałego zapisu nocnego limitu 60 km/h.
      const QuestionModel outdatedQuestion = QuestionModel(
        lp: 1,
        id: 999001,
        questionText: <String, String>{
          'pl':
              'Czy w obszarze zabudowanym w godzinach 23:00-5:00 dopuszczalna prędkość wynosi 60 km/h?',
        },
        answers: <String, List<String>>{'pl': <String>['TAK', 'NIE']},
        correctAnswer: 'TAK',
        mediaFileName: '',
        mediaType: MediaType.none,
        points: 3,
        licenseCategories: <String>['B'],
        thematicCategory: 'Prędkość',
        explanationPl: 'W godzinach nocnych limit wynosi 60 km/h.',
      );
      expect(isFlashcardLegallyValid2026(outdatedQuestion), isFalse);
    });

    testWidgets(
        'renders RoadSignBadge on front & back, legal basis & WORD trap pills on back, and persists 3 mastery levels to SharedPreferences & OskCloudSyncService',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      late List<QuickFlashcardItem> customDeck;

      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();

        final RoadSignModel? stopSign =
            RoadSignRepository.instance.getSignByCode('B-20');
        final RoadSignModel? yieldSign =
            RoadSignRepository.instance.getSignByCode('A-7');
        final RoadSignModel? prioritySign =
            RoadSignRepository.instance.getSignByCode('D-1');

        expect(stopSign, isNotNull);
        expect(yieldSign, isNotNull);
        expect(prioritySign, isNotNull);

        const QuestionModel qSign = QuestionModel(
          lp: 1,
          id: 87001,
          questionText: <String, String>{
            'pl': 'Czy przed znakiem B-20 STOP należy zawsze zatrzymać pojazd?',
          },
          answers: <String, List<String>>{'pl': <String>['TAK', 'NIE']},
          correctAnswer: 'TAK',
          mediaFileName: '',
          mediaType: MediaType.none,
          points: 3,
          licenseCategories: <String>['B'],
          thematicCategory: 'Znaki drogowe',
          explanationPl:
              'Znak B-20 nakazuje bezwzględne zatrzymanie pojazdu przed wjazdem na skrzyżowanie.',
        );

        const QuestionModel qIntersection = QuestionModel(
          lp: 2,
          id: 87002,
          questionText: <String, String>{
            'pl':
                'Kto ma pierwszeństwo na skrzyżowaniu ze znakami D-1 i A-7?',
          },
          answers: <String, List<String>>{'pl': <String>['TAK', 'NIE']},
          correctAnswer: 'TAK',
          mediaFileName: '',
          mediaType: MediaType.none,
          points: 3,
          licenseCategories: <String>['B'],
          thematicCategory: 'Skrzyżowania',
          explanationPl:
              'Kierujący na drodze z pierwszeństwem (D-1) jedzie przed pojazdem podporządkowanym (A-7).',
        );

        const QuestionModel qSpeed = QuestionModel(
          lp: 3,
          id: 87003,
          questionText: <String, String>{
            'pl':
                'Jaka prędkość obowiązuje w strefie zamieszkania (znak D-40)?',
          },
          answers: <String, List<String>>{
            'pl': <String>['20 km/h', '30 km/h', '50 km/h'],
          },
          correctAnswer: 'A',
          mediaFileName: '',
          mediaType: MediaType.none,
          points: 3,
          licenseCategories: <String>['B'],
          thematicCategory: 'Prędkość',
          explanationPl:
              'W strefie zamieszkania dopuszczalna prędkość wynosi 20 km/h.',
        );

        customDeck = <QuickFlashcardItem>[
          QuickFlashcardItem(
            question: qSign,
            topic: FlashcardTopic.roadSigns,
            relevanceScore: 95,
            relatedSigns: <RoadSignModel>[stopSign!],
          ),
          QuickFlashcardItem(
            question: qIntersection,
            topic: FlashcardTopic.intersections,
            relevanceScore: 90,
            relatedSigns: <RoadSignModel>[prioritySign!, yieldSign!],
          ),
          QuickFlashcardItem(
            question: qSpeed,
            topic: FlashcardTopic.speedLimits,
            relevanceScore: 85,
            relatedSigns: <RoadSignModel>[
              RoadSignRepository.instance.getSignByCode('D-40')!,
            ],
          ),
        ];
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: FlashcardsScreen(overrideDeck: customDeck),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Awers fiszki ze znakiem B-20 pokazuje RoadSignBadge z kodem B-20.
      expect(find.byKey(const Key('flashcard_front_face')), findsOneWidget);
      expect(find.byKey(const Key('flashcard_front_signs_strip')),
          findsOneWidget);
      expect(find.byType(RoadSignBadge), findsOneWidget);
      expect(find.text('B-20'), findsOneWidget);

      // 2. Odwrócenie karty pokazuje na rewersie RoadSignBadge oraz pigułki Prawne + Pułapkę WORD.
      await tester.tap(find.byKey(const Key('flashcard_flip_surface')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('flashcard_back_face')), findsOneWidget);
      expect(
          find.byKey(const Key('flashcard_back_signs_strip')), findsOneWidget);
      expect(
          find.byKey(const Key('flashcard_legal_basis_pill')), findsOneWidget);
      expect(find.byKey(const Key('flashcard_word_trap_pill')), findsOneWidget);
      expect(find.textContaining('⚖️ Podstawa prawna'), findsOneWidget);
      expect(find.textContaining('⚠️ Pułapka WORD'), findsOneWidget);

      // 3. Widoczne 3 poziomy opanowania fiszki.
      expect(find.byKey(const Key('flashcard_level_dont_remember')),
          findsOneWidget);
      expect(find.byKey(const Key('flashcard_level_remember_partial')),
          findsOneWidget);
      expect(find.byKey(const Key('flashcard_level_mastered')), findsOneWidget);

      // Karta 1 -> 🔴 Nie pamiętam – powtórz za chwilę
      await tester.tap(find.byKey(const Key('flashcard_level_dont_remember')));
      await tester.pumpAndSettle();

      // Karta 2 (skrzyżowanie D-1 + A-7) -> najpierw przycisk odwrócenia, po flipie 🟡 Kojarzę – powtórz jutro
      expect(find.text('D-1'), findsOneWidget);
      expect(find.text('A-7'), findsOneWidget);
      expect(find.byKey(const Key('flashcard_reveal_answer_button')),
          findsOneWidget);
      expect(find.byKey(const Key('flashcard_level_remember_partial')),
          findsNothing);
      await tester.tap(find.byKey(const Key('flashcard_reveal_answer_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('flashcard_level_remember_partial')));
      await tester.pumpAndSettle();

      // Karta 3 -> flip, a potem skrót klawiaturowy '3' (🟢 Umiem na 100%)
      await tester.tap(find.byKey(const Key('flashcard_flip_surface')));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();

      // Karta 1 (87001) została wsunięta ponownie w tej samej sesji na koniec krótkiej talii.
      expect(find.text('B-20'), findsOneWidget);
      await tester.tap(find.byKey(const Key('flashcard_reveal_answer_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('flashcard_level_dont_remember')));
      await tester.pumpAndSettle();

      // Podsumowanie sesji
      expect(find.text('Talia fiszek ukończona!'), findsOneWidget);
      expect(find.text('Umiem ✓: 1'), findsOneWidget);
      expect(find.text('Kojarzę 🟡: 1'), findsOneWidget);
      expect(find.text('Powtórz ✗: 1'), findsOneWidget);

      // Weryfikacja trwałego zapisu w SharedPreferences
      final Map<int, FlashcardProgressEntry> persisted =
          FlashcardProgressStore.loadAll(prefs: prefs, licenseCode: 'B');
      expect(persisted[87001]?.level, FlashcardMasteryLevel.dontRemember);
      expect(persisted[87001]?.leitnerBox, 1);
      expect(persisted[87002]?.level, FlashcardMasteryLevel.rememberPartial);
      expect(persisted[87002]?.leitnerBox, 2);
      expect(persisted[87003]?.level, FlashcardMasteryLevel.mastered);
      expect(persisted[87003]?.leitnerBox, 3);

      // Weryfikacja SM-2 oraz synchronizacji z OskCloudSyncService
      expect(
        SpacedRepetitionService.getStateForQuestion(
          licenseCode: 'B',
          questionId: 87003,
        ).repetitions,
        1,
      );
      final synced = OskCloudSyncService.instance.syncedQuestionRecords;
      expect(synced[87001]?.mistakeCount, 1);
      expect(synced[87003]?.isMastered, isTrue);
    });
  });

  group('PROMPT 21: Fizyka 1:1 SpringSimulation swipe, łapanie w locie i obrót 3D 250ms', () {
    Future<(SharedPreferences, List<QuickFlashcardItem>)> prepareDeck(
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });
      late SharedPreferences prefs;
      late List<QuickFlashcardItem> deck;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();

        final RoadSignModel stopSign =
            RoadSignRepository.instance.getSignByCode('B-20')!;
        final RoadSignModel prioritySign =
            RoadSignRepository.instance.getSignByCode('D-1')!;

        deck = <QuickFlashcardItem>[
          QuickFlashcardItem(
            question: const QuestionModel(
              lp: 1,
              id: 21001,
              questionText: <String, String>{
                'pl': 'Czy przed znakiem B-20 należy zatrzymać pojazd?',
              },
              answers: <String, List<String>>{'pl': <String>['TAK', 'NIE']},
              correctAnswer: 'TAK',
              mediaFileName: '',
              mediaType: MediaType.none,
              points: 3,
              licenseCategories: <String>['B'],
              thematicCategory: 'Znaki drogowe',
              explanationPl: 'Znak B-20 nakazuje bezwzględny stop.',
            ),
            topic: FlashcardTopic.roadSigns,
            relevanceScore: 95,
            relatedSigns: <RoadSignModel>[stopSign],
          ),
          QuickFlashcardItem(
            question: const QuestionModel(
              lp: 2,
              id: 21002,
              questionText: <String, String>{
                'pl': 'Czy znak D-1 oznacza drogę z pierwszeństwem?',
              },
              answers: <String, List<String>>{'pl': <String>['TAK', 'NIE']},
              correctAnswer: 'TAK',
              mediaFileName: '',
              mediaType: MediaType.none,
              points: 3,
              licenseCategories: <String>['B'],
              thematicCategory: 'Znaki drogowe',
              explanationPl: 'Znak D-1 oznacza drogę z pierwszeństwem.',
            ),
            topic: FlashcardTopic.roadSigns,
            relevanceScore: 90,
            relatedSigns: <RoadSignModel>[prioritySign],
          ),
        ];
      });
      return (prefs, deck);
    }

    testWidgets(
        'tracks 1:1 drag, scales preview card 0.95->1.0, catches mid-flight spring, and commits velocity fling',
        (tester) async {
      final (prefs, deck) = await prepareDeck(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: FlashcardsScreen(overrideDeck: deck),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Karta podglądu jest widoczna pod spodem w skali 0.95 (bez dublowania RoadSignBadge).
      expect(find.byKey(const Key('flashcard_next_preview_card')), findsOneWidget);
      expect(find.byType(RoadSignBadge), findsOneWidget);
      final Transform initialPreviewTransform = tester.widget<Transform>(
        find.byKey(const Key('flashcard_next_preview_scale')),
      );
      expect(initialPreviewTransform.transform.storage[0],
          closeTo(0.95, 0.001));

      // 1. Przeciągnięcie 1:1 poniżej progu -> pojawia się stempel i podgląd rośnie > 0.95, a po puszczeniu wraca na Kartę 1.
      final Offset center =
          tester.getCenter(find.byKey(const Key('flashcard_swipe_area')));
      final TestGesture drag1 = await tester.startGesture(center);
      await drag1.moveBy(const Offset(25, 0));
      await drag1.moveBy(const Offset(55, 0));
      await tester.pump();

      expect(find.text('🟢 Umiem na 100%'), findsOneWidget);
      final Transform draggedPreviewTransform = tester.widget<Transform>(
        find.byKey(const Key('flashcard_next_preview_scale')),
      );
      expect(draggedPreviewTransform.transform.storage[0],
          greaterThan(0.95));

      await drag1.up();
      await tester.pumpAndSettle();
      expect(find.text('B-20'), findsOneWidget);
      expect(find.text('Karta 1 / 2 • Kat. B'), findsOneWidget);

      // 2. Łapanie karty w locie po szybkim rzucie (SpringSimulation -> stop -> powrót).
      await tester.fling(
        find.byKey(const Key('flashcard_swipe_area')),
        const Offset(140, 0),
        900.0,
      );
      await tester.pump(const Duration(milliseconds: 50));

      final TestGesture catchGesture = await tester.startGesture(center);
      await catchGesture.moveBy(const Offset(-25, 0));
      await catchGesture.moveBy(const Offset(-160, 0));
      await tester.pump();
      await catchGesture.up();
      await tester.pumpAndSettle();

      // Karta została złapana w locie i nie została przedwcześnie zaliczona.
      expect(find.text('B-20'), findsOneWidget);
      expect(find.text('Karta 1 / 2 • Kat. B'), findsOneWidget);

      // 3. Rzut z prędkością rzutu (velocity handoff) -> zalicza Kartę 1 i przechodzi na Kartę 2 (D-1).
      await tester.fling(
        find.byKey(const Key('flashcard_swipe_area')),
        const Offset(110, 0),
        950.0,
      );
      await tester.pumpAndSettle();

      expect(find.text('D-1'), findsOneWidget);
      expect(find.text('Karta 2 / 2 • Kat. B'), findsOneWidget);
      final persisted =
          FlashcardProgressStore.loadAll(prefs: prefs, licenseCode: 'B');
      expect(persisted[21001]?.level, FlashcardMasteryLevel.mastered);
    });

    testWidgets(
        'supports interruptible 250ms 3D flip and respects MediaQuery.disableAnimations',
        (tester) async {
      final (prefs, deck) = await prepareDeck(tester);

      // A. Przerywalny obrót 3D (250 ms): drugi tap w połowie obrotu odwraca kierunek na awers.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: FlashcardsScreen(overrideDeck: deck),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('flashcard_flip_surface')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('flashcard_flip_surface')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('flashcard_front_face')), findsOneWidget);
      expect(find.byKey(const Key('flashcard_back_face')), findsNothing);

      // B. Tryb reduceMotion (disableAnimations: true): natychmiastowy obrót i swipe bez wycieków tickerów.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: FlashcardsScreen(overrideDeck: deck),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('flashcard_flip_surface')));
      await tester.pump();
      expect(find.byKey(const Key('flashcard_back_face')), findsOneWidget);

      await tester.fling(
        find.byKey(const Key('flashcard_swipe_area')),
        const Offset(110, 0),
        950.0,
      );
      await tester.pump();
      expect(find.text('D-1'), findsOneWidget);
    });
  });

  group('PROMPT 22: Blokada przedwczesnej oceny, SM-2 i progresywny rewers', () {
    List<QuickFlashcardItem> buildDeck(int count) {
      return List<QuickFlashcardItem>.generate(count, (index) {
        final int id = 22001 + index;
        return QuickFlashcardItem(
          question: QuestionModel(
            lp: index + 1,
            id: id,
            questionText: <String, String>{
              'pl': 'Pytanie fiszkowe numer ${index + 1}?',
            },
            answers: const <String, List<String>>{'pl': <String>['TAK', 'NIE']},
            correctAnswer: 'TAK',
            mediaFileName: '',
            mediaType: MediaType.none,
            points: 3,
            licenseCategories: const <String>['B'],
            thematicCategory: 'Prędkość',
            explanationPl: 'Krótkie uzasadnienie zasady numer ${index + 1}.',
          ),
          topic: FlashcardTopic.speedLimits,
          relevanceScore: 90 - index,
        );
      });
    }

    testWidgets(
        'shows primary reveal button before flip, blocks 1/2/3 keys before flip, and progressively discloses legal/WORD pills on back',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized(prefs: prefs);
        await RoadSignRepository.instance.ensureInitialized();
      });

      final List<QuickFlashcardItem> deck = buildDeck(2);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: FlashcardsScreen(overrideDeck: deck),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Przed flipem widoczny wyłącznie główny przycisk odwrócenia, brak przycisków samooceny.
      expect(find.byKey(const Key('flashcard_reveal_answer_button')),
          findsOneWidget);
      expect(find.text('Odwróć kartę i sprawdź odpowiedź'), findsOneWidget);
      expect(find.byKey(const Key('flashcard_level_dont_remember')),
          findsNothing);
      expect(find.byKey(const Key('flashcard_level_remember_partial')),
          findsNothing);
      expect(find.byKey(const Key('flashcard_level_mastered')), findsNothing);

      // 2. Klawisze 1/2/3 przed odwróceniem nie oceniają ani nie zmieniają karty.
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();
      expect(find.text('Karta 1 / 2 • Kat. B'), findsOneWidget);
      expect(find.byKey(const Key('flashcard_front_face')), findsOneWidget);

      // 3. Kliknięcie przycisku odwrócenia ujawnia rewers, 3 przyciski oceny i zwinięty panel szczegółów.
      await tester.tap(find.byKey(const Key('flashcard_reveal_answer_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('flashcard_back_face')), findsOneWidget);
      expect(find.byKey(const Key('flashcard_level_dont_remember')),
          findsOneWidget);
      expect(find.byKey(const Key('flashcard_level_remember_partial')),
          findsOneWidget);
      expect(find.byKey(const Key('flashcard_level_mastered')), findsOneWidget);
      expect(find.byKey(const Key('flashcard_details_toggle')), findsOneWidget);
      expect(
          find.byKey(const Key('flashcard_legal_basis_pill')), findsOneWidget);
      expect(find.byKey(const Key('flashcard_word_trap_pill')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('flashcard_details_collapsible'))).height,
        0.0,
      );

      // 4. Rozwinięcie panelu szczegółów pokazuje pigułki bez odwracania karty na awers.
      await tester.tap(find.byKey(const Key('flashcard_details_toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('flashcard_back_face')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('flashcard_details_collapsible'))).height,
        greaterThan(0.0),
      );
    });

    testWidgets(
        'reinserts dontRemember card in the same session with 3..5 positions delay',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized(prefs: prefs);
        await RoadSignRepository.instance.ensureInitialized();
      });

      final List<QuickFlashcardItem> deck = buildDeck(6);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: FlashcardsScreen(overrideDeck: deck),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Karta 1 -> "Nie pamiętam" (zostanie wsunięta o 4 pozycje dalej, po kartach 2..5).
      await tester.tap(find.byKey(const Key('flashcard_reveal_answer_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('flashcard_level_dont_remember')));
      await tester.pumpAndSettle();

      // Przechodzimy karty 2, 3, 4, 5 jako opanowane.
      for (int i = 2; i <= 5; i++) {
        expect(find.text('Pytanie fiszkowe numer $i?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('flashcard_reveal_answer_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('flashcard_level_mastered')));
        await tester.pumpAndSettle();
      }

      // Zaraz po karcie 5 w tej samej sesji pojawia się ponownie Karta 1 z etykietą "🔴 Za chwilę".
      expect(find.text('Pytanie fiszkowe numer 1?'), findsOneWidget);
      expect(find.text('🔴 Za chwilę'), findsOneWidget);

      await tester.tap(find.byKey(const Key('flashcard_reveal_answer_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('flashcard_level_mastered')));
      await tester.pumpAndSettle();

      // Na końcu pojawia się Karta 6 i po jej ocenie talia kończy się bez zaległych powtórek.
      expect(find.text('Pytanie fiszkowe numer 6?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('flashcard_reveal_answer_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('flashcard_level_mastered')));
      await tester.pumpAndSettle();

      expect(find.text('Talia fiszek ukończona!'), findsOneWidget);
      expect(find.text('Powtórz ✗: 0'), findsOneWidget);
    });

    test(
        'FlashcardProgressStore.saveDecision delegates to SpacedRepetitionService.instance.recordAnswer and persists SM-2 nextReviewAt in SharedPreferences',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final ProgressRepository detachedRepo = ProgressRepository.detached();
      final DateTime day1 = DateTime(2026, 6, 1, 12, 30);

      final FlashcardProgressEntry firstSave =
          await FlashcardProgressStore.saveDecision(
        prefs: prefs,
        licenseCode: 'B',
        questionId: 22999,
        level: FlashcardMasteryLevel.mastered,
        now: day1,
        progressRepo: detachedRepo,
      );
      expect(firstSave.nextReviewAt, DateTime(2026, 6, 2));

      final FlashcardProgressEntry secondSave =
          await FlashcardProgressStore.saveDecision(
        prefs: prefs,
        licenseCode: 'B',
        questionId: 22999,
        level: FlashcardMasteryLevel.mastered,
        now: day1,
        progressRepo: detachedRepo,
      );
      expect(secondSave.nextReviewAt, DateTime(2026, 6, 4));

      final Map<int, FlashcardProgressEntry> loaded =
          FlashcardProgressStore.loadAll(prefs: prefs, licenseCode: 'B');
      expect(loaded[22999]?.nextReviewAt, DateTime(2026, 6, 4));

      final SpacedRepetitionState sm2State =
          SpacedRepetitionService.getStateForQuestion(
        licenseCode: 'B',
        questionId: 22999,
        progressRepo: detachedRepo,
      );
      expect(sm2State.repetitions, 2);
      expect(sm2State.intervalDays, 3);
      expect(sm2State.nextReviewDate, DateTime(2026, 6, 4));
    });
  });
}
