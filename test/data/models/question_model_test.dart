import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';

void main() {
  group('QuestionModel', () {
    test('parses Yes/No video CSV row and cleans .wmv extension', () {
      final row = <dynamic>[
        '2',
        '100',
        'Czy w tej sytuacji masz obowiązek zatrzymać pojazd?',
        '',
        '',
        '',
        'Tak',
        'AK_D10_30_org.wmv',
        'A,B,C,D,T,AM',
        'pjm100.wmv',
        '',
        '',
        '',
        'Are you obliged to stop the vehicle in the presented situation?',
        '',
        '',
        '',
        'Sind Sie in der dargestellten Situation dazu verpflichtet, das Fahrzeug anzuhalten?',
        '',
        '',
        '',
        'Чи зобов\'язані Ви зупинити свій транспортний засіб у цій ситуації?',
        '',
        '',
        '',
        '3',
        'Zachowanie wobec pieszych i rowerzystów',
        'Tak. Zbliżasz się do przystanku tramwajowego.',
      ];

      final model = QuestionModel.fromCsvRow(row);

      expect(model.lp, 2);
      expect(model.id, 100);
      expect(model.isYesNo, isTrue);
      expect(model.correctAnswer, 'Tak');
      expect(model.mediaType, MediaType.video);
      expect(model.mediaFileName, 'AK_D10_30_org');
      expect(model.licenseCategories, ['A', 'B', 'C', 'D', 'T', 'AM']);
      expect(model.pjmQuestionVideo, 'pjm100.wmv');
      expect(model.points, 3);
      expect(model.thematicCategory, 'Zachowanie wobec pieszych i rowerzystów');
      expect(model.explanationPl, 'Tak. Zbliżasz się do przystanku tramwajowego.');
      expect(model.getAnswers('pl'), isEmpty);
      expect(model.getAnswers('en'), isEmpty);
      expect(
        model.getQuestion('en'),
        'Are you obliged to stop the vehicle in the presented situation?',
      );
    });

    test('parses ABC row, handles empty media, and falls back to pl when uk is empty', () {
      final row = <dynamic>[
        '5',
        '290',
        'Jaką odległość należy zachować?',
        '800 m',
        '500 m',
        '200 m',
        'B',
        '',
        'C',
        '',
        '',
        '',
        '',
        'What distance should be kept?',
        '800 m EN',
        '500 m EN',
        '200 m EN',
        'Welchen Abstand?',
        '800 m DE',
        '500 m DE',
        '200 m DE',
        '',
        '',
        '',
        '',
        '',
        'Prędkość i hamowanie',
        'Odpowiedź to 500 metrów.',
      ];

      final model = QuestionModel.fromCsvRow(row);

      expect(model.isYesNo, isFalse);
      expect(model.mediaType, MediaType.none);
      expect(model.mediaFileName, '');
      expect(model.pjmQuestionVideo, isNull);
      expect(model.points, 2); // domyślnie 2 gdy kolumna 25 pusta
      expect(model.getQuestion('uk'), 'Jaką odległość należy zachować?');
      expect(model.getAnswers('uk'), ['800 m', '500 m', '200 m']);
      expect(model.getAnswers('en'), ['800 m EN', '500 m EN', '200 m EN']);
    });

    test('parses image media type and preserves .jpg filename', () {
      final row = <dynamic>[
        '46',
        '891',
        'Pytanie PL',
        '',
        '',
        '',
        'Nie',
        'IMG_0345d8org.jpg',
        'B',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '1',
        'Znaki ostrzegawcze',
        'Podpowiedź PL',
      ];

      final model = QuestionModel.fromCsvRow(row);

      expect(model.isYesNo, isTrue);
      expect(model.mediaType, MediaType.image);
      expect(model.mediaFileName, 'IMG_0345d8org.jpg');
      expect(model.points, 1);
      expect(() => model.licenseCategories.add('C'), throwsUnsupportedError);
      expect(() => model.questionText['fr'] = 'x', throwsUnsupportedError);
    });

    test('parses all PJM video columns 9..12 (question + options A, B, C)', () {
      final row = <dynamic>[
        '10',
        '290',
        'Który sygnał nakazuje zatrzymanie?',
        'Czerwone',
        'Zielone',
        'Żółte',
        'A',
        'photo.jpg',
        'B',
        'pjm290.wmv',
        'pjm290a.wmv',
        'pjm290b.wmv',
        'pjm290c.wmv',
        'Which signal requires stopping?',
        'Red',
        'Green',
        'Yellow',
      ];

      final model = QuestionModel.fromCsvRow(row);

      expect(model.hasPjmVideo, isTrue);
      expect(model.pjmQuestionVideo, 'pjm290.wmv');
      expect(model.pjmAnswerAVideo, 'pjm290a.wmv');
      expect(model.pjmAnswerBVideo, 'pjm290b.wmv');
      expect(model.pjmAnswerCVideo, 'pjm290c.wmv');
      expect(
        model.availablePjmClips.map((c) => c.fileName).toList(),
        ['pjm290.wmv', 'pjm290a.wmv', 'pjm290b.wmv', 'pjm290c.wmv'],
      );
      expect(
        model.availablePjmClips.map((c) => c.target).toList(),
        [
          PjmClipTarget.question,
          PjmClipTarget.answerA,
          PjmClipTarget.answerB,
          PjmClipTarget.answerC,
        ],
      );
    });
  });
}

