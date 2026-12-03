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

      // Karta 2 (skrzyżowanie D-1 + A-7) -> 🟡 Kojarzę – powtórz jutro
      expect(find.text('D-1'), findsOneWidget);
      expect(find.text('A-7'), findsOneWidget);
      await tester.tap(find.byKey(const Key('flashcard_level_remember_partial')));
      await tester.pumpAndSettle();

      // Karta 3 -> skrót klawiaturowy '3' (🟢 Umiem na 100%)
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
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
}
