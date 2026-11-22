import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/audit_questions_legal_integrity.dart';

const String _csvHeader =
    'Lp.;Numer pytania;Pytanie;Odpowiedź A;Odpowiedź B;Odpowiedź C;'
    'Poprawna odp;Media;Kategorie;Nazwa media tłumaczenie migowe (PJM) treść pyt;'
    'Nazwa media tłumaczenie migowe (PJM) treść odp A;'
    'Nazwa media tłumaczenie migowe (PJM) treść odp B;'
    'Nazwa media tłumaczenie migowe (PJM) treść odp C;'
    'Pytanie [ENG];Odpowiedź A [ENG];Odpowiedź B [ENG];Odpowiedź C [ENG];'
    'Pytanie [DE];Odpowiedź A [DE];Odpowiedź B [DE];Odpowiedź C [DE];'
    'Pytanie [UA];Odpowiedź A [UA];Odpowiedź B [UA];Odpowiedź C [UA];'
    'Pkt;Kategoria;Podpowiedz';

String _buildRow({
  required int lp,
  required int id,
  required String questionPl,
  String ansAPl = '',
  String ansBPl = '',
  String ansCPl = '',
  required String correctAnswer,
  String questionEn = 'Question EN',
  String ansAEn = '',
  String ansBEn = '',
  String ansCEn = '',
  String questionDe = 'Frage DE',
  String ansADe = '',
  String ansBDe = '',
  String ansCDe = '',
  String questionUk = 'Питання UA',
  String ansAUk = '',
  String ansBUk = '',
  String ansCUk = '',
  String points = '2',
  required String category,
  required String explanation,
}) {
  return [
    '$lp',
    '$id',
    questionPl,
    ansAPl,
    ansBPl,
    ansCPl,
    correctAnswer,
    'img.jpg',
    'B',
    '',
    '',
    '',
    '',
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
    category,
    explanation,
  ].join(';');
}

void main() {
  group('QuestionsLegalIntegrityScanner', () {
    test('wykrywa wszystkie 7 kategorii błędów K1–K7 na danych syntetycznych', () {
      final rows = <String>[
        _csvHeader,
        // K1: Tak vs "Nie."
        _buildRow(
          lp: 1,
          id: 101,
          questionPl: 'Czy w tej sytuacji musisz ustąpić pierwszeństwa?',
          correctAnswer: 'Tak',
          category: 'Pierwszeństwo przejazdu',
          explanation:
              'Nie. W tej sytuacji masz pierwszeństwo przed pojazdem z lewej strony.',
        ),
        // K2 + K3: wypadek z wyjaśnieniem o rondzie i kategorią Pierwszeństwo przejazdu
        _buildRow(
          lp: 2,
          id: 102,
          questionPl:
              'Czy w razie wypadku drogowego z rannym masz obowiązek udzielić pomocy?',
          correctAnswer: 'Tak',
          category: 'Pierwszeństwo przejazdu',
          explanation:
              'Tak. Na rondzie oznaczonym znakiem C-12 ruch odbywa się okrężnie.',
        ),
        // K4: halucynacja 140 km/h dla autobusu + B-25
        _buildRow(
          lp: 3,
          id: 103,
          questionPl: 'Z jaką prędkością może jechać autobus na autostradzie?',
          ansAPl: '80 km/h',
          ansBPl: '100 km/h',
          ansCPl: '120 km/h',
          correctAnswer: 'A',
          ansAEn: '80 km/h',
          ansBEn: '100 km/h',
          ansCEn: '120 km/h',
          ansADe: '80 km/h',
          ansBDe: '100 km/h',
          ansCDe: '120 km/h',
          ansAUk: '80 км/год',
          ansBUk: '100 км/год',
          ansCUk: '120 км/год',
          category: 'Prędkość i hamowanie',
          explanation:
              'Autobus do 15 miejsc traktowany jest jak osobowy i ma limit 140 km/h.',
        ),
        // K5: ucięte wyjaśnienie (< 30 znaków)
        _buildRow(
          lp: 4,
          id: 104,
          questionPl: 'Jaka jest dopuszczalna prędkość w obszarze zabudowanym?',
          correctAnswer: 'Tak',
          category: 'Prędkość i hamowanie',
          explanation: '50 km/h.',
        ),
        // K6: brak tłumaczenia UA
        _buildRow(
          lp: 5,
          id: 105,
          questionPl: 'Czy wolno Ci zawrócić na drodze jednokierunkowej?',
          correctAnswer: 'Nie',
          questionUk: '',
          category:
              'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)',
          explanation:
              'Nie. Na drodze jednokierunkowej oznaczonej D-3 zawracanie jest zabronione.',
        ),
      ];

      final mainCsv = rows.join('\n');
      final groupedCsvs = <int, String>{
        for (int i = 1; i <= 22; i++)
          i: i == 1
              ? [
                  _csvHeader,
                  // K7: różnica między DANE1.csv a 1.csv dla ID=101
                  _buildRow(
                    lp: 1,
                    id: 101,
                    questionPl: 'Zmieniona treść pytania w 1.csv',
                    correctAnswer: 'Tak',
                    category: 'Pierwszeństwo przejazdu',
                    explanation:
                        'Nie. W tej sytuacji masz pierwszeństwo przed pojazdem z lewej strony.',
                  ),
                ].join('\n')
              : _csvHeader,
      };

      final scanner = QuestionsLegalIntegrityScanner();
      final report = scanner.scanContents(
        mainCsvRaw: mainCsv,
        groupedCsvsRaw: groupedCsvs,
      );

      expect(report.totalMainQuestions, 5);
      expect(report.countsByCategory['K1'], greaterThanOrEqualTo(1));
      expect(report.countsByCategory['K2'], greaterThanOrEqualTo(1));
      expect(report.countsByCategory['K3'], greaterThanOrEqualTo(1));
      expect(report.countsByCategory['K4'], greaterThanOrEqualTo(1));
      expect(report.countsByCategory['K5'], greaterThanOrEqualTo(1));
      expect(report.countsByCategory['K6'], greaterThanOrEqualTo(1));
      expect(report.countsByCategory['K7'], greaterThanOrEqualTo(1));
      expect(report.missingTranslationsByLang['UA'], 1);

      expect(report.questionIdsByCategory['K1'], contains(101));
      expect(report.questionIdsByCategory['K2'], contains(102));
      expect(report.questionIdsByCategory['K3'], contains(102));
      expect(report.questionIdsByCategory['K4'], contains(103));
      expect(report.questionIdsByCategory['K5'], contains(104));
      expect(report.questionIdsByCategory['K6'], contains(105));
      expect(report.questionIdsByCategory['K7'], contains(101));

      final jsonEncoded = jsonEncode(report.toJson());
      expect(jsonEncoded, contains('"criticalRepairIds"'));
      expect(report.toMarkdown(), contains('Raport Audytu Integralności'));
    });

    test('skanuje rzeczywistą bazę 3549 pytań i wykrywa znane anomalie', () {
      final daneFile = File('assets/DANE1.csv');
      if (!daneFile.existsSync()) {
        fail('Brak pliku assets/DANE1.csv w katalogu roboczym testu.');
      }

      final scanner = QuestionsLegalIntegrityScanner();
      final report = scanner.scanFiles();

      expect(report.totalMainQuestions, 3549);
      expect(report.totalGroupedRows, 3549);
      expect(report.countsByCategory['K1'], greaterThan(0));
      expect(report.countsByCategory['K2'], greaterThan(0));
      expect(report.countsByCategory['K3'], greaterThan(0));
      expect(report.countsByCategory['K4'], greaterThanOrEqualTo(3));
      expect(report.countsByCategory['K5'], greaterThan(0));
      expect(report.missingTranslationsByLang['UA'], 1497);
      expect(report.countsByCategory['K7'], greaterThan(0));

      // Weryfikacja konkretnych ID wskazanych w specyfikacji Promptu 76
      expect(report.questionIdsByCategory['K1'], contains(893));
      expect(report.questionIdsByCategory['K4'], containsAll([1523, 6852, 7067]));
      expect(report.questionIdsByCategory['K5'], contains(7780));
    });
  });
}
