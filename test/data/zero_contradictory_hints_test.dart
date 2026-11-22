import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/audit_questions_legal_integrity.dart';

List<List<String>> _parseSemicolonCsv(String content) {
  final rows = <List<String>>[];
  final currentRow = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < content.length; i++) {
    final ch = content[i];
    if (ch == '"') {
      if (inQuotes && i + 1 < content.length && content[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        inQuotes = !inQuotes;
      }
      continue;
    }

    if (ch == ';' && !inQuotes) {
      currentRow.add(field.toString());
      field.clear();
      continue;
    }

    if ((ch == '\n' || ch == '\r') && !inQuotes) {
      if (ch == '\r' && i + 1 < content.length && content[i + 1] == '\n') {
        i++;
      }
      currentRow.add(field.toString());
      field.clear();
      if (currentRow.any((cell) => cell.isNotEmpty)) {
        rows.add(List<String>.from(currentRow));
      }
      currentRow.clear();
      continue;
    }

    field.write(ch);
  }

  if (field.isNotEmpty || currentRow.isNotEmpty) {
    currentRow.add(field.toString());
    if (currentRow.any((cell) => cell.isNotEmpty)) {
      rows.add(currentRow);
    }
  }

  return rows;
}

void main() {
  group('assets/DANE1.csv — spójność Podpowiedzi i Kategorii (PROMPT 77)', () {
    test('wszystkie 3549 pytań mają spójne Tak/Nie między Poprawna odp a Podpowiedz', () {
      final file = File('assets/DANE1.csv');
      expect(file.existsSync(), isTrue);

      final rows = _parseSemicolonCsv(file.readAsStringSync());
      expect(rows.length - 1, 3549);

      final startsWithYes = RegExp(r'^\s*tak\b', caseSensitive: false);
      final startsWithNo = RegExp(r'^\s*nie\b', caseSensitive: false);

      final contradictions = <String>[];

      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        expect(row.length, 28, reason: 'Wiersz ${i + 1} ma nieprawidłową liczbę kolumn');

        final id = row[1].trim();
        final correctAnswer = row[6].trim();
        final explanation = row[27].trim();

        if (correctAnswer == 'Tak' && startsWithNo.hasMatch(explanation)) {
          contradictions.add('ID=$id (wiersz ${i + 1}): odp=Tak, podpowiedź zaczyna się od Nie');
        } else if (correctAnswer == 'Nie' && startsWithYes.hasMatch(explanation)) {
          contradictions.add('ID=$id (wiersz ${i + 1}): odp=Nie, podpowiedź zaczyna się od Tak');
        }
      }

      expect(
        contradictions,
        isEmpty,
        reason: 'Znaleziono sprzeczne podpowiedzi:\n${contradictions.join('\n')}',
      );
    });

    test('naprawione pytania z bloku 120–139 i listy krytycznej mają właściwe kategorie', () {
      final rows = _parseSemicolonCsv(File('assets/DANE1.csv').readAsStringSync());
      final byId = <String, List<String>>{
        for (final r in rows.skip(1)) r[1].trim(): r,
      };

      const expectedCategories = <String, String>{
        '1181': 'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)',
        '1202': 'Znaki ostrzegawcze',
        '1203': 'Znaki ostrzegawcze',
        '1252': 'Postępowanie w razie wypadku',
        '1258': 'Holowanie i awarie',
        '1259': 'Holowanie i awarie',
        '1262': 'Holowanie i awarie',
        '1264': 'Holowanie i awarie',
        '1278': 'Holowanie i awarie',
        '1292': 'Sygnalizacja świetlna',
        '1319': 'Używanie świateł i sygnałów dźwiękowych',
        '1323': 'Używanie świateł i sygnałów dźwiękowych',
        '1366': 'Znaki zakazu',
      };

      for (final entry in expectedCategories.entries) {
        final row = byId[entry.key];
        expect(row, isNotNull, reason: 'Brak pytania ID=${entry.key}');
        expect(row![26].trim(), entry.value, reason: 'Błędna kategoria dla ID=${entry.key}');
        expect(row[27].trim().length, greaterThanOrEqualTo(30),
            reason: 'Zbyt krótkie wyjaśnienie dla ID=${entry.key}');
      }
    });

    test('skaner integralności raportuje 0 błędów K1 i 0 błędów K2', () {
      final scanner = QuestionsLegalIntegrityScanner();
      final report = scanner.scanFiles();

      final k1Count = report.countsByCategory[AuditErrorCategory.k1LogicalContradiction.code] ?? 0;
      final k2Count = report.countsByCategory[AuditErrorCategory.k2ThematicMismatch.code] ?? 0;

      expect(k1Count, 0, reason: 'K1 powinno wynosić 0');
      expect(k2Count, 0, reason: 'K2 powinno wynosić 0');
    });
  });
}
