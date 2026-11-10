import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';

void main() {
  List<dynamic> buildCsvRow({
    int lp = 1,
    int id = 100,
    String questionPl = 'Czy wolno wyprzedzać na przejściu dla pieszych?',
    String ansAPl = '',
    String ansBPl = '',
    String ansCPl = '',
    String correctAnswer = 'Nie',
    String media = '',
    String categories = 'A,B',
    String pjmQ = '',
    String pjmA = '',
    String pjmB = '',
    String pjmC = '',
    String questionEn = 'Is it permitted to overtake on a pedestrian crossing?',
    String ansAEn = '',
    String ansBEn = '',
    String ansCEn = '',
    String questionDe = 'Darf man auf einem Fußgängerüberweg überholen?',
    String ansADe = '',
    String ansBDe = '',
    String ansCDe = '',
    String questionUk = 'Чи дозволено обганяти на пішохідному переході?',
    String ansAUk = '',
    String ansBUk = '',
    String ansCUk = '',
    int points = 3,
    String thematicCategory = 'Manewry na drodze',
    String explanationPl = 'Zabrania się wyprzedzania bezpośrednio przed przejściem.',
  }) {
    return <dynamic>[
      lp,
      id,
      questionPl,
      ansAPl,
      ansBPl,
      ansCPl,
      correctAnswer,
      media,
      categories,
      pjmQ,
      pjmA,
      pjmB,
      pjmC,
      questionEn,
      ansAEn,
      ansBEn,
      ansCEn,
      questionDe,
      ansADe,
      ansBDe,
      ansCDe,
      questionUk,
      ansAUk,
      ansBUk,
      ansCUk,
      points,
      thematicCategory,
      explanationPl,
    ];
  }

  group('QuestionModel CSV parsing', () {
    test('parses Yes/No (Tak/Nie) CSV row accurately with empty answers lists', () {
      final row = buildCsvRow(
        lp: 12,
        id: 502,
        correctAnswer: 'Tak',
        media: 'clip_intro.wmv',
        categories: 'A, B, T',
        pjmQ: 'pjm100.wmv',
        points: 3,
      );

      final model = QuestionModel.fromCsvRow(row);

      expect(model.lp, 12);
      expect(model.id, 502);
      expect(model.isYesNo, isTrue);
      expect(model.correctAnswer, 'Tak');
      expect(model.getAnswers('pl'), isEmpty);
      expect(model.getAnswers('en'), isEmpty);
      expect(model.getAnswers('de'), isEmpty);
      expect(model.getAnswers('uk'), isEmpty);
      expect(model.licenseCategories, <String>['A', 'B', 'T']);
      expect(model.points, 3);
      expect(model.hasPjmVideo, isTrue);
      expect(model.pjmQuestionVideo, 'pjm100.wmv');
    });

    test('parses A/B/C CSV row accurately with localized answers across 4 languages', () {
      final row = buildCsvRow(
        lp: 45,
        id: 910,
        questionPl: 'Który znak ostrzega o zakręcie?',
        ansAPl: 'A-1',
        ansBPl: 'B-20',
        ansCPl: 'C-5',
        correctAnswer: 'A',
        media: 'znak_a1.jpg',
        categories: 'B,C,D',
        questionEn: 'Which sign warns about a bend?',
        ansAEn: 'A-1 EN',
        ansBEn: 'B-20 EN',
        ansCEn: 'C-5 EN',
        questionDe: 'Welches Zeichen warnt vor einer Kurve?',
        ansADe: 'A-1 DE',
        ansBDe: 'B-20 DE',
        ansCDe: 'C-5 DE',
        questionUk: 'Який знак попереджає про поворот?',
        ansAUk: 'A-1 UK',
        ansBUk: 'B-20 UK',
        ansCUk: 'C-5 UK',
        points: 2,
      );

      final model = QuestionModel.fromCsvRow(row);

      expect(model.isYesNo, isFalse);
      expect(model.correctAnswer, 'A');
      expect(model.points, 2);
      expect(model.getAnswers('pl'), <String>['A-1', 'B-20', 'C-5']);
      expect(model.getAnswers('en'), <String>['A-1 EN', 'B-20 EN', 'C-5 EN']);
      expect(model.getAnswers('de'), <String>['A-1 DE', 'B-20 DE', 'C-5 DE']);
      expect(model.getAnswers('uk'), <String>['A-1 UK', 'B-20 UK', 'C-5 UK']);
    });
  });

  group('QuestionModel media detection', () {
    test('detects .wmv -> MediaType.video, .jpg -> MediaType.image, empty -> MediaType.none', () {
      final videoModel = QuestionModel.fromCsvRow(
        buildCsvRow(media: 'AK_D05_06_org.wmv'),
      );
      expect(videoModel.mediaType, MediaType.video);
      expect(videoModel.mediaFileName, 'AK_D05_06_org');

      final imageModel = QuestionModel.fromCsvRow(
        buildCsvRow(media: 'znak_stop.jpg'),
      );
      expect(imageModel.mediaType, MediaType.image);
      expect(imageModel.mediaFileName, 'znak_stop.jpg');

      final emptyMediaModel = QuestionModel.fromCsvRow(
        buildCsvRow(media: '   '),
      );
      expect(emptyMediaModel.mediaType, MediaType.none);
      expect(emptyMediaModel.mediaFileName, isEmpty);
    });
  });

  group('QuestionModel multilingual support & Polish fallback', () {
    test('returns EN, DE, UK translations when present (including aliases)', () {
      final model = QuestionModel.fromCsvRow(
        buildCsvRow(
          questionPl: 'Pytanie PL',
          questionEn: 'Question EN',
          questionDe: 'Frage DE',
          questionUk: 'Питання UK',
        ),
      );

      expect(model.getQuestion('pl'), 'Pytanie PL');
      expect(model.getQuestion('en'), 'Question EN');
      expect(model.getQuestion('eng'), 'Question EN');
      expect(model.getQuestion('de'), 'Frage DE');
      expect(model.getQuestion('ger'), 'Frage DE');
      expect(model.getQuestion('uk'), 'Питання UK');
      expect(model.getQuestion('ukr'), 'Питання UK');
    });

    test('falls back to Polish when EN/DE/UK question or answer translation is empty', () {
      final model = QuestionModel.fromCsvRow(
        buildCsvRow(
          questionPl: 'Treść po polsku',
          ansAPl: 'Odp A',
          ansBPl: 'Odp B',
          ansCPl: 'Odp C',
          correctAnswer: 'B',
          questionEn: '',
          ansAEn: '',
          ansBEn: '',
          ansCEn: '',
          questionDe: '   ',
          ansADe: '',
          ansBDe: '',
          ansCDe: '',
          questionUk: '',
          ansAUk: '',
          ansBUk: '',
          ansCUk: '',
        ),
      );

      expect(model.getQuestion('en'), 'Treść po polsku');
      expect(model.getQuestion('de'), 'Treść po polsku');
      expect(model.getQuestion('uk'), 'Treść po polsku');
      expect(model.getAnswers('en'), <String>['Odp A', 'Odp B', 'Odp C']);
      expect(model.getAnswers('de'), <String>['Odp A', 'Odp B', 'Odp C']);
      expect(model.getAnswers('uk'), <String>['Odp A', 'Odp B', 'Odp C']);
    });
  });
}
