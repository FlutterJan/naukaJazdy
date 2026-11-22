import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/localization/multilingual_question_explanation_service.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';

void main() {
  late RoadSignRepository signRepository;
  late MultilingualQuestionExplanationService service;

  setUpAll(() {
    signRepository = RoadSignRepository.detached();
    final String rawJson = File('assets/road_signs_pl.json').readAsStringSync();
    signRepository.parseFromJsonString(rawJson);
    service = MultilingualQuestionExplanationService.withRepository(
      signRepository,
    );
  });

  QuestionModel buildQuestion({
    int id = 1001,
    String questionPl = 'Czy za tym znakiem musisz ustąpić pierwszeństwa?',
    String explanationPl =
        'Tak. Znak A-7 oznacza ustąpienie pierwszeństwa na skrzyżowaniu. W obszar zabudowany prędkość dopuszczalna wynosi 50 km/h.',
    String correctAnswer = 'Tak',
    String thematicCategory = 'Znaki ostrzegawcze',
  }) {
    return QuestionModel(
      lp: 1,
      id: id,
      questionText: <String, String>{
        'pl': questionPl,
        'en': 'Must you give way after this sign?',
        'de': 'Müssen Sie nach diesem Zeichen Vorfahrt gewähren?',
        'uk': 'Чи повинні ви дати дорогу після цього знака?',
      },
      answers: const <String, List<String>>{
        'pl': <String>[],
        'en': <String>[],
        'de': <String>[],
        'uk': <String>[],
      },
      correctAnswer: correctAnswer,
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: const <String>['B'],
      thematicCategory: thematicCategory,
      explanationPl: explanationPl,
    );
  }

  group('MultilingualQuestionExplanationService (PL / EN / DE / UA)', () {
    test('PL: zwraca polskie wyjaśnienie wraz z podstawą prawną PoRD 2026', () {
      final q = buildQuestion(
        explanationPl:
            'Nie. W strefie zamieszkania prędkość dopuszczalna wynosi 20 km/h, a pieszy ma bezwzględne pierwszeństwo.',
        correctAnswer: 'Nie',
        thematicCategory: 'Prędkość',
      );

      final result = service.localizedExplanationFor(q, AppLanguage.pl);

      expect(result, contains('Nie.'));
      expect(result, contains('20 km/h'));
      expect(result, contains('Podstawa prawna:'));
      expect(result, contains('PoRD 2026'));
    });

    test('EN: tłumaczy strukturę Tak/Nie, znaki drogowe z JSON i zwroty PoRD',
        () {
      final q = buildQuestion(
        explanationPl:
            'Tak. Znak A-7 nakazuje ustąpić pierwszeństwa przed przejściem dla pieszych. W obszar zabudowany prędkość dopuszczalna wynosi 50 km/h.',
      );

      final result = service.localizedExplanationFor(q, AppLanguage.en);

      expect(result, startsWith('Yes.'));
      expect(result, contains('A-7'));
      expect(result, contains('Give way'));
      expect(result, contains('PL: Ustąp pierwszeństwa'));
      expect(result, contains('built-up area'));
      expect(result, contains('50 km/h'));
      expect(result, contains('Legal basis:'));
    });

    test('DE: tłumaczy strukturę Nie, znaki drogowe i zwroty kodeksowe', () {
      final q = buildQuestion(
        explanationPl:
            'Nie. Znak B-20 oznacza obowiązek zatrzymania pojazdu, a linia podwójna ciągła P-4 zabrania wyprzedzania.',
        correctAnswer: 'Nie',
      );

      final result = service.localizedExplanationFor(q, AppLanguage.de);

      expect(result, startsWith('Nein.'));
      expect(result, contains('B-20'));
      expect(result, contains('Halt'));
      expect(result, contains('P-4'));
      expect(result, contains('doppelte durchgezogene Linie'));
      expect(result, contains('Rechtsgrundlage:'));
    });

    test('UA: tłumaczy strukturę Tak/Nie, znaki drogowe i limity prędkości',
        () {
      final q = buildQuestion(
        explanationPl:
            'Tak. W strefie zamieszkania obowiązuje znak D-40, a prędkość dopuszczalna wynosi 20 km/h.',
      );

      final result = service.localizedExplanationFor(q, AppLanguage.uk);

      expect(result, startsWith('Так.'));
      expect(result, contains('D-40'));
      expect(result, contains('Житлова зона'));
      expect(result, contains('житловій зоні'));
      expect(result, contains('20 km/h'));
      expect(result, contains('Правова підстава:'));
    });

    test('opcjonalne wyłączenie polskiej nazwy w nawiasie działa poprawnie',
        () {
      final q = buildQuestion(
        explanationPl: 'Tak. Znak A-7 oznacza ustąpić pierwszeństwa.',
      );

      final withPolish = service.localizedExplanationFor(
        q,
        AppLanguage.en,
        includePolishTermInParentheses: true,
      );
      final withoutPolish = service.localizedExplanationFor(
        q,
        AppLanguage.en,
        includePolishTermInParentheses: false,
      );

      expect(withPolish, contains('PL: Ustąp pierwszeństwa'));
      expect(withoutPolish, isNot(contains('PL: Ustąp pierwszeństwa')));
      expect(withoutPolish, contains('Give way'));
    });

    test('obsługuje puste explanationPl z fallbackiem dla wszystkich 4 języków',
        () {
      final q = buildQuestion(
        questionPl: 'Czy znak D-1 oznacza drogę z pierwszeństwem?',
        explanationPl: '',
        correctAnswer: 'Tak',
      );

      for (final lang in AppLanguage.values) {
        final result = service.localizedExplanationFor(q, lang);
        expect(result.trim(), isNotEmpty);
        expect(result, contains('D-1'));
      }
    });
  });
}
