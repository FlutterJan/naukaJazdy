import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/lista_znakow.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:nauka_jazdy/znakiDrogowe.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('RoadSignRepository, Search & WORD Insights', () {
    test('loads all 10 categories offline and resolves signs by code in O(1)',
        () async {
      final repo = RoadSignRepository.instance;
      await repo.ensureInitialized();

      const expectedCategories = <String>[
        'warning',
        'prohibition',
        'mandatory',
        'information',
        'direction',
        'complementary',
        'plates',
        'horizontal',
        'traffic_lights',
        'additional',
      ];

      for (final category in expectedCategories) {
        final signs = repo.getSignsForCategory(category);
        expect(signs, isNotEmpty,
            reason: 'Category $category should not be empty');
        for (final sign in signs) {
          expect(sign.code, isNotEmpty);
          expect(sign.namePl, isNotEmpty);
          expect(sign.nameEn, isNotEmpty);
          expect(sign.nameDe, isNotEmpty);
          expect(sign.nameUk, isNotEmpty);
          expect(sign.descriptionPl, isNotEmpty);
          expect(sign.legalRule, isNotEmpty);
          expect(sign.svgOrIconType, isNotEmpty);
        }
      }

      expect(repo.allSigns.length, 418);
      expect(repo.getSignByCode('b-36')?.namePl, 'Zakaz zatrzymywania się');
      expect(repo.getSignByCode('A-7')?.namePl, 'Ustąp pierwszeństwa');
      expect(repo.getSignByCode('D-1')?.namePl, 'Droga z pierwszeństwem');
      expect(
        RoadSignRepository.resolveCategoryId(
          'https://znaki-drogowe.pl/znaki-ostrzegawcze',
        ),
        'warning',
      );
      expect(
        RoadSignRepository.resolveCategoryId(
          'https://znaki-drogowe.pl/tabliczki-do-znakow',
        ),
        'plates',
      );
    });

    test('global search matches sign codes and Polish names without diacritics',
        () async {
      final repo = RoadSignRepository.instance;
      await repo.ensureInitialized();

      final byCode = searchRoadSigns(
        repo.allSigns,
        query: 'B-36',
        languageIndex: 0,
      );
      expect(byCode, isNotEmpty);
      expect(byCode.first.code, 'B-36');

      final byCompactCode = searchRoadSigns(
        repo.allSigns,
        query: 'b36',
        languageIndex: 0,
      );
      expect(byCompactCode, isNotEmpty);
      expect(byCompactCode.first.code, 'B-36');

      final byNameNoDiacritics = searchRoadSigns(
        repo.allSigns,
        query: 'ustap pierwszenstwa',
        languageIndex: 0,
      );
      expect(byNameNoDiacritics.any((s) => s.code == 'A-7'), isTrue);

      final byStoppingPhrase = searchRoadSigns(
        repo.allSigns,
        query: 'zakaz zatrzymywania',
        languageIndex: 0,
      );
      expect(byStoppingPhrase.first.code, 'B-36');
    });

    test('finds related exam questions with strict code boundary matching',
        () async {
      await RoadSignRepository.instance.ensureInitialized();
      await QuestionRepository.instance.ensureInitialized();
      final allQuestions = QuestionRepository.instance.allQuestions;

      final b36Matches = findRelatedExamQuestions(
        allQuestions,
        signCode: 'B-36',
        preferredLicenseCode: 'B',
      );
      expect(b36Matches, isNotEmpty);
      expect(b36Matches.length, greaterThanOrEqualTo(20));

      final d1Matches = findRelatedExamQuestions(
        allQuestions,
        signCode: 'D-1',
        preferredLicenseCode: 'B',
      );
      expect(d1Matches, isNotEmpty);
      // Upewniamy się, że kod `D-1` nie dopasowuje przypadkowo `D-10` bez `D-1`.
      final d1Regex = RegExp(r'(?<![A-Za-z0-9-])D-1(?![A-Za-z0-9-])',
          caseSensitive: false);
      for (final m in d1Matches) {
        final combined = [
          ...m.question.questionText.values,
          ...m.question.answers.values.expand((e) => e),
          m.question.explanationPl,
        ].join(' ');
        expect(d1Regex.hasMatch(combined), isTrue);
      }

      // Weryfikacja pułapki B-35 vs B-36 na egzamin WORD.
      final b36Sign = RoadSignRepository.instance.getSignByCode('B-36')!;
      final b36Insight = getWordInsightForSign(b36Sign);
      expect(b36Insight.trapHighlight, contains('B-35'));
      expect(b36Insight.contrastSignCodes, contains('B-35'));
    });

    test('generateRoadSignQuiz creates 10 unique 4-option quiz questions',
        () async {
      final repo = RoadSignRepository.instance;
      await repo.ensureInitialized();

      final quiz = generateRoadSignQuiz(
        repo.allSigns,
        count: 10,
        random: math.Random(42),
      );
      expect(quiz, hasLength(10));

      final seenTargetCodes = <String>{};
      for (final q in quiz) {
        expect(seenTargetCodes.add(q.targetSign.code), isTrue);
        expect(q.options, hasLength(4));
        expect(q.correctIndex, inInclusiveRange(0, 3));
        expect(q.options[q.correctIndex].code, q.targetSign.code);
        expect(
          q.options.map((o) => o.namePl.toLowerCase()).toSet(),
          hasLength(4),
        );
      }

      final warningOnly = generateRoadSignQuiz(
        repo.allSigns,
        count: 5,
        categoryFilter: 'warning',
        random: math.Random(7),
      );
      expect(warningOnly, hasLength(5));
      for (final q in warningOnly) {
        expect(q.targetSign.category, 'warning');
      }
    });
  });

  group('Signs UI Integration (Home, Details, Linked Questions, Quiz)', () {
    testWidgets('RoadSignBadge renders vector shields for all sign families',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Wrap(
              children: [
                RoadSignBadge(code: 'A-1', category: 'warning'),
                RoadSignBadge(code: 'A-7', category: 'warning'),
                RoadSignBadge(code: 'B-20', category: 'prohibition'),
                RoadSignBadge(code: 'B-33', category: 'prohibition'),
                RoadSignBadge(code: 'C-5', category: 'mandatory'),
                RoadSignBadge(code: 'D-1', category: 'information'),
                RoadSignBadge(code: 'E-15a', category: 'direction'),
                RoadSignBadge(code: 'F-14a', category: 'complementary'),
                RoadSignBadge(code: 'T-6a', category: 'plates'),
                RoadSignBadge(code: 'P-10', category: 'horizontal'),
                RoadSignBadge(code: 'S-2', category: 'traffic_lights'),
                RoadSignBadge(code: 'G-3', category: 'additional'),
              ],
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(Icon), findsNothing);
      expect(find.byType(Image), findsNWidgets(12));
      expect(find.text('A-1'), findsOneWidget);
      expect(find.text('B-20'), findsOneWidget);
      expect(find.text('T-6a'), findsOneWidget);
      expect(find.text('G-3'), findsOneWidget);
    });

    testWidgets(
        'RoadSignBadge interactiveZoomOnTap opens 1:1 modal with high-contrast toggle',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: RoadSignBadge(
                code: 'B-20',
                category: 'prohibition',
                size: 120,
                showCodeLabel: false,
                interactiveZoomOnTap: true,
                signName: 'STOP',
                legalRule: 'Zatrzymaj pojazd przed linią zatrzymania lub skrzyżowaniem.',
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('road_sign_zoom_trigger_B-20')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('road_sign_zoom_modal')), findsOneWidget);
      expect(find.text('B-20'), findsOneWidget);
      expect(find.text('STOP'), findsOneWidget);
      expect(
        find.text('Zatrzymaj pojazd przed linią zatrzymania lub skrzyżowaniem.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('road_sign_zoom_contrast_toggle')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('road_sign_zoom_close_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('road_sign_zoom_modal')), findsNothing);
    });

    testWidgets(
        'RoadSignBadge renders multiple B-20 badges without Hero duplicate exception, applies press scale 0.96 and supports InteractiveViewer + swipe-to-dismiss',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RoadSignBadge(code: 'B-20', category: 'prohibition'),
                  RoadSignBadge(
                    code: 'B-20',
                    category: 'prohibition',
                    interactiveZoomOnTap: true,
                    signName: 'STOP',
                    legalRule: 'Zakaz wjazdu na skrzyżowanie bez zatrzymania się.',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(Hero), findsNothing);
      expect(find.text('B-20'), findsNWidgets(2));

      // Press feedback: scale(0.96) przy przytrzymaniu, powrót do 1.0 po puszczeniu.
      final Finder triggerFinder =
          find.byKey(const Key('road_sign_zoom_trigger_B-20'));
      final TestGesture pressGesture =
          await tester.startGesture(tester.getCenter(triggerFinder));
      await tester.pump(const Duration(milliseconds: 120));
      final AnimatedScale pressedScale =
          tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(pressedScale.scale, 0.96);

      await pressGesture.up();
      await tester.pumpAndSettle();

      // Puszczenie gestu otwiera _RoadSignZoomDialog z InteractiveViewer.
      expect(find.byKey(const Key('road_sign_zoom_modal')), findsOneWidget);

      final InteractiveViewer viewer =
          tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
      expect(viewer.minScale, 1.0);
      expect(viewer.maxScale, 3.0);
      expect(viewer.transformationController, isNotNull);

      // Przy skali > 1.02 pionowe przeciąganie nie zamyka modalu.
      viewer.transformationController!.value = Matrix4.diagonal3Values(
        2.0,
        2.0,
        1.0,
      );
      await tester.pump();
      await tester.drag(
        find.byKey(const Key('road_sign_zoom_modal')),
        const Offset(0, 160),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('road_sign_zoom_modal')), findsOneWidget);

      // Przy skali 1.0 pionowy swipe > 110 px zamyka modal.
      viewer.transformationController!.value = Matrix4.identity();
      await tester.pump();
      await tester.drag(
        find.text('STOP'),
        const Offset(0, 160),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('road_sign_zoom_modal')), findsNothing);
    });

    testWidgets(
        'RoadSignBadge wraps in Hero only when heroTag != null and disableAnimations is false',
        (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: false),
          child: MaterialApp(
            home: Scaffold(
              body: RoadSignBadge(
                code: 'A-7',
                category: 'warning',
                heroTag: 'unique_a7_hero',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Hero), findsOneWidget);

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: RoadSignBadge(
                code: 'A-7',
                category: 'warning',
                heroTag: 'unique_a7_hero',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Hero), findsNothing);
    });

    testWidgets(
        'ListaZnakow searches signs and opens RoadSignDetailScreen with WORD rules & linked questions',
        (tester) async {
      await QuestionRepository.instance.ensureInitialized();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ListaZnakow(
            categoryId: 'warning',
            name: 'Znaki ostrzegawcze',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('A-1'), findsOneWidget);
      expect(find.text('Niebezpieczny zakręt w prawo'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'A-7');
      await tester.pumpAndSettle();

      expect(find.text('Ustąp pierwszeństwa'), findsOneWidget);
      expect(find.text('A-1'), findsNothing);

      // Kliknięcie znaku otwiera pełny ekran szczegółów znaku.
      await tester.tap(find.text('Ustąp pierwszeństwa'));
      await tester.pumpAndSettle();

      expect(find.byType(RoadSignDetailScreen), findsOneWidget);
      expect(find.text('Co dokładnie oznacza na egzaminie WORD?'), findsOneWidget);
      expect(
        find.textContaining('Powiązane pytania egzaminacyjne ('),
        findsOneWidget,
      );
    });

    testWidgets(
        'ZnakiDrogowe global search finds B-36, navigates to details with B-35 contrast & linked questions',
        (tester) async {
      await RoadSignRepository.instance.ensureInitialized();
      await QuestionRepository.instance.ensureInitialized();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ZnakiDrogowe(),
        ),
      );
      await tester.pumpAndSettle();

      // Widoczny przycisk Quizu oraz wyszukiwarka globalna.
      expect(find.byKey(const Key('signs_global_search_field')), findsOneWidget);
      expect(find.text('Quiz ze znaków drogowych'), findsOneWidget);

      // Wyszukiwanie globalne po kodzie `B-36`.
      await tester.enterText(
        find.byKey(const Key('signs_global_search_field')),
        'B-36',
      );
      await tester.pumpAndSettle();

      expect(find.text('Zakaz zatrzymywania się'), findsOneWidget);
      expect(find.text('Znaki zakazu'), findsWidgets);

      // Przejście do szczegółów znaku B-36.
      await tester.tap(find.text('Zakaz zatrzymywania się'));
      await tester.pumpAndSettle();

      expect(find.byType(RoadSignDetailScreen), findsOneWidget);
      expect(find.text('Co dokładnie oznacza na egzaminie WORD?'), findsOneWidget);
      expect(find.textContaining('B-35'), findsWidgets);

      final relatedFinder =
          find.textContaining('Powiązane pytania egzaminacyjne (');
      expect(relatedFinder, findsOneWidget);
      final relatedHeaderText = tester.widget<Text>(relatedFinder).data ?? '';
      expect(relatedHeaderText, isNot('Powiązane pytania egzaminacyjne (0)'));

      // Kliknięcie kontrastowego znaku B-35 przechodzi do jego ekranu szczegółów.
      await tester.ensureVisible(find.byKey(const Key('sign_contrast_B-35')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sign_contrast_B-35')));
      await tester.pumpAndSettle();
      expect(find.text('Zakaz postoju'), findsOneWidget);

      // Wracamy do B-36 i otwieramy pierwsze powiązane pytanie egzaminacyjne.
      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      final b36Related = findRelatedExamQuestions(
        QuestionRepository.instance.allQuestions,
        signCode: 'B-36',
        preferredLicenseCode: 'B',
      );
      final targetMatch = b36Related.first;
      final firstQuestionFinder = find.byKey(
        Key('sign_related_question_${targetMatch.question.id}'),
      );
      await tester.ensureVisible(firstQuestionFinder);
      await tester.pumpAndSettle();
      await tester.tap(firstQuestionFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(QuestionPreviewScreen), findsOneWidget);
      expect(find.text('Pytanie #${targetMatch.question.id}'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(QuestionPreviewScreen),
          matching: find.byIcon(Icons.arrow_back_ios),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets(
        'Quiz ze znaków drogowych hides sign code until answered, runs timer, handles timeout & shows summary',
        (tester) async {
      await RoadSignRepository.instance.ensureInitialized();
      final deterministicQuiz = generateRoadSignQuiz(
        RoadSignRepository.instance.allSigns,
        count: 2,
        random: math.Random(10),
      );
      final q1 = deterministicQuiz[0];
      final q2 = deterministicQuiz[1];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: RoadSignQuizScreen(
            initialQuestions: deterministicQuiz,
            secondsPerQuestion: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quiz ze znaków drogowych'), findsOneWidget);
      expect(find.text('Pytanie 1 / 2'), findsOneWidget);
      // Kod znaku jest ukryty na tarczy przed udzieleniem odpowiedzi!
      expect(find.text(q1.targetSign.code), findsNothing);

      // Odliczanie czasu działa: 3 s -> 2 s.
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('2 s'), findsOneWidget);

      // Klikamy poprawną odpowiedź.
      final Finder optionFinder = find.byKey(
        Key('sign_quiz_option_${q1.correctIndex}'),
      );
      await tester.ensureVisible(optionFinder);
      await tester.pumpAndSettle();
      await tester.tap(optionFinder);
      await tester.pumpAndSettle();

      expect(find.text(q1.targetSign.code), findsWidgets);
      expect(find.textContaining('Dobrze! Znak ${q1.targetSign.code}'),
          findsOneWidget);
      expect(find.text('Wynik: 1'), findsOneWidget);

      // Przejście do pytania 2/2.
      await tester.ensureVisible(find.byKey(const Key('sign_quiz_next_button')));
      await tester.tap(find.byKey(const Key('sign_quiz_next_button')));
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 2 / 2'), findsOneWidget);

      // Pozwalamy upłynąć czasowi (3 sekundy) w pytaniu 2.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Czas minął — to znak ${q2.targetSign.code}'),
        findsOneWidget,
      );

      // Zakończenie quizu i podsumowanie.
      await tester.ensureVisible(find.byKey(const Key('sign_quiz_next_button')));
      await tester.tap(find.byKey(const Key('sign_quiz_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.byKey(const Key('sign_quiz_restart_button')), findsOneWidget);
    });
  });
}
