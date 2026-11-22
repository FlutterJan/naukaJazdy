import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/knowledge/services/legal_article_citation_resolver.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';

void main() {
  const resolver = LegalArticleCitationResolver.instance;

  group('LegalArticleCitationResolver — PoRD 2026', () {
    test('rozpoznaje hierarchię ważności sygnałów i znaków (Art. 5 PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Kierujący ruchem policjant podaje sygnał ręką sprzeczny ze wskazaniem sygnalizacji świetlnej.',
      );
      expect(res.shortRef, contains('Art. 5'));
      expect(res.formattedPill, startsWith('⚖️ Podstawa prawna:'));
    });

    test('rozpoznaje zakaz wyprzedzania na skrzyżowaniu (Art. 24 ust. 7 pkt 3)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Czy kierującemu pojazdem wolno wyprzedzać na skrzyżowaniu o ruchu niekierowanym?',
        explanationPl:
            'Zabrania się wyprzedzania pojazdu silnikowego na skrzyżowaniu.',
      );
      expect(res.shortRef, 'Art. 24 ust. 7 pkt 3 PoRD');
      expect(res.articleRef, contains('Art. 24 ust. 7 pkt 3'));
    });

    test('rozpoznaje jazdę na suwak (Art. 22 ust. 4a PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Na jezdni z dwoma pasami w jednym kierunku kończy się pas prawy. Czy obowiązuje jazda na suwak?',
      );
      expect(res.shortRef, 'Art. 22 ust. 4a PoRD');
    });

    test('rozpoznaje ułatwianie wjazdu autobusowi z przystanku (Art. 18 PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Czy masz obowiązek ułatwić wjazd autobusowi sygnalizującemu wyjazd z przystanku w obszarze zabudowanym?',
      );
      expect(res.shortRef, 'Art. 18 PoRD');
    });

    test('rozpoznaje włączanie się do ruchu (Art. 17 PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Wyjeżdżając z drogi gruntowej na drogę twardą, włączasz się do ruchu.',
      );
      expect(res.shortRef, 'Art. 17 PoRD');
    });

    test('rozpoznaje bezpieczny odstęp v/2 i prędkość bezpieczną (Art. 19 PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Jaki bezpieczny odstęp wyrażony jako połowa prędkości obowiązuje na autostradzie?',
      );
      expect(res.shortRef, 'Art. 19 PoRD');
    });

    test('rozpoznaje limity prędkości (Art. 20 PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Jaka jest dopuszczalna prędkość samochodu osobowego w obszarze zabudowanym?',
      );
      expect(res.shortRef, 'Art. 20 PoRD');
    });

    test('rozpoznaje wymijanie, omijanie i cofanie (Art. 23 PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Czy podczas cofania w tunelu kierujący może kontynuować manewr?',
      );
      expect(res.shortRef, 'Art. 23 PoRD');
    });

    test('rozpoznaje pierwszeństwo na skrzyżowaniu i tramwaj (Art. 25 PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Na skrzyżowaniu równorzędnym obowiązuje zasada prawej ręki, chyba że nadjeżdża tramwaj.',
      );
      expect(res.shortRef, 'Art. 25 PoRD');
    });

    test('rozpoznaje obowiązki wobec pieszych i rowerzystów (Art. 26 i 27 PoRD)', () {
      final p = resolver.resolve(
        questionTextPl:
            'Czy kierujący musi ustąpić pierwszeństwa pieszemu wchodzącemu na przejście dla pieszych?',
      );
      expect(p.shortRef, 'Art. 26 PoRD');

      final r = resolver.resolve(
        questionTextPl:
            'Skręcając w drogę poprzeczną, czy musisz ustąpić rowerzyście jadącemu po drodze dla rowerów?',
      );
      expect(r.shortRef, 'Art. 27 PoRD');
    });

    test('rozpoznaje przejazd kolejowy (Art. 28 PoRD)', () {
      final res = resolver.resolve(
        questionTextPl:
            'Zbliżasz się do przejazdu kolejowego, gdy zapory zaczynają się opuszczać.',
      );
      expect(res.shortRef, 'Art. 28 PoRD');
    });

    test('rozpoznaje sygnały dźwiękowe, mgłę, holowanie, wypadek, postój i światła', () {
      expect(
        resolver
            .resolve(questionTextPl: 'Kiedy wolno używać sygnału dźwiękowego we mgle?')
            .shortRef,
        'Art. 29 i Art. 30 PoRD',
      );
      expect(
        resolver
            .resolve(questionTextPl: 'Jaka jest długość linki podczas holowania pojazdu?')
            .shortRef,
        'Art. 31 PoRD',
      );
      expect(
        resolver
            .resolve(questionTextPl: 'Jakie są obowiązki uczestnika wypadku drogowego?')
            .shortRef,
        'Art. 44 PoRD',
      );
      expect(
        resolver
            .resolve(questionTextPl: 'W jakiej odległości od przejścia zabroniony jest postój?')
            .shortRef,
        'Art. 46–49 PoRD',
      );
      expect(
        resolver
            .resolve(questionTextPl: 'Kiedy należy włączyć światła mijania od zmierzchu do świtu?')
            .shortRef,
        'Art. 51–52 PoRD',
      );
    });

    test('rozpoznaje ruch prawostronny i zasadę ostrożności (Art. 16, Art. 3 i 4)', () {
      expect(
        resolver
            .resolve(questionTextPl: 'W Polsce obowiązuje ruch prawostronny przy prawej krawędzi jezdni.')
            .shortRef,
        'Art. 16 PoRD',
      );
      expect(
        resolver
            .resolve(questionTextPl: 'Kierujący powinien zachować szczególną ostrożność.')
            .shortRef,
        'Art. 3 i Art. 4 PoRD',
      );
    });
  });

  group('LegalArticleCitationResolver — Rozporządzenie ZSD & QuestionModel', () {
    test('mapuje kody znaków na konkretne paragrafy Rozporządzenia ZSD', () {
      final stop = resolver.resolve(
        questionTextPl: 'Co oznacza znak B-20?',
      );
      expect(stop.shortRef, contains('§ 21'));

      final doubleSolid = resolver.resolve(
        questionTextPl: 'Czy wolno przekraczać linię P-4?',
      );
      expect(doubleSolid.shortRef, contains('§ 86'));

      final greenArrow = resolver.resolve(
        questionTextPl: 'Co nakazuje sygnalizator S-2 przed skrętem?',
      );
      expect(greenArrow.shortRef, contains('§ 96'));
    });

    test('resolveForQuestion działa dla QuestionModel i lokalizuje etykiety', () {
      const q = QuestionModel(
        lp: 1,
        id: 1001,
        questionText: {'pl': 'Czy znak A-7 nakazuje ustąpić pierwszeństwa?'},
        answers: {'pl': []},
        correctAnswer: 'Tak',
        mediaFileName: '',
        mediaType: MediaType.none,
        licenseCategories: ['B'],
        thematicCategory: 'Znaki ostrzegawcze',
        explanationPl: 'Znak A-7 ostrzega o drodze z pierwszeństwem.',
      );

      final citation = resolver.resolveForQuestion(q);
      expect(citation.shortRef, contains('§ 5 ust. 5'));
      expect(citation.localizedPill('pl'), startsWith('⚖️ Podstawa prawna:'));
      expect(citation.localizedPill('en'), startsWith('⚖️ Legal basis:'));
      expect(citation.localizedPill('de'), startsWith('⚖️ Rechtsgrundlage:'));
      expect(citation.localizedPill('uk'), startsWith('⚖️ Правова підстава:'));
    });
  });

  group('UI — pigułka podstawy prawnej w ExamExplanationCard i AiInstructorSheet', () {
    testWidgets('ExamExplanationCard wyświetla pigułkę podstawy prawnej',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ExamExplanationCard(
              isVisible: true,
              isCorrect: true,
              points: 3,
              correctAnswerLabel: 'Tak',
              explanationPl:
                  'Zabrania się wyprzedzania pojazdu silnikowego na skrzyżowaniu.',
              languageCode: 'pl',
              legalCitation:
                  '⚖️ Podstawa prawna: Art. 24 ust. 7 pkt 3 Ustawy – Prawo o ruchu drogowym',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('exam_legal_basis_pill')), findsOneWidget);
      expect(
        find.textContaining('Art. 24 ust. 7 pkt 3'),
        findsOneWidget,
      );
    });

    testWidgets('AiInstructorSheet wyświetla pigułkę podstawy prawnej w karcie kontekstu',
        (tester) async {
      const aiContext = AiQuestionContext(
        questionId: 42,
        questionText:
            'Czy kierującemu wolno wyprzedzać na skrzyżowaniu o ruchu niekierowanym?',
        questionTextPl:
            'Czy kierującemu wolno wyprzedzać na skrzyżowaniu o ruchu niekierowanym?',
        isYesNo: true,
        answerOptions: ['Tak', 'Nie'],
        correctAnswer: 'Nie',
        thematicCategory: 'Manewry na drodze',
        explanationPl:
            'Zabrania się wyprzedzania pojazdu silnikowego na skrzyżowaniu.',
        points: 3,
        languageCode: 'pl',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: AiInstructorSheet(
              questionContext: aiContext,
              service: OfflineRuleBasedAiInstructorService(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('ai_instructor_legal_basis_pill')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Art. 24 ust. 7 pkt 3'),
        findsOneWidget,
      );
    });
  });
}
