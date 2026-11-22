import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
  group('assets/DANE1.csv — zgodność merytoryczna PoRD 2026 (PROMPT 78)', () {
    late Map<String, List<String>> byId;
    late List<List<String>> dataRows;

    setUpAll(() {
      final file = File('assets/DANE1.csv');
      expect(file.existsSync(), isTrue);
      final rows = _parseSemicolonCsv(file.readAsStringSync());
      expect(rows.length - 1, 3549);
      dataRows = rows.sublist(1);
      byId = <String, List<String>>{};
      for (final row in dataRows) {
        expect(row.length, 28);
        byId[row[1].trim()] = row;
      }
    });

    test('brak uciętych podpowiedzi (< 30 znaków) w całym DANE1.csv', () {
      final shortHints = <String>[];
      for (final row in dataRows) {
        final id = row[1].trim();
        final hint = row[27].trim();
        if (hint.length < 30) {
          shortHints.add('ID=$id (${hint.length} zn.): "$hint"');
        }
      }
      expect(shortHints, isEmpty, reason: 'Znaleziono ucięte podpowiedzi: $shortHints');
    });

    test('ID=1523 (znak B-25 a motocykl jednośladowy)', () {
      final row = byId['1523']!;
      expect(row[6].trim(), 'Tak');
      final hint = row[27].toLowerCase();
      expect(hint, contains('b-25'));
      expect(hint, contains('wielośladowych'));
      expect(hint, contains('jednośladowego'));
    });

    test('ID=6852 (prędkość autobusu na autostradzie 80/100 km/h, bez 140 km/h)', () {
      final row = byId['6852']!;
      expect(row[6].trim(), 'C');
      final hint = row[27].toLowerCase();
      expect(hint, contains('art. 20 ust. 2 pkt 2'));
      expect(hint, contains('80 km/h'));
      expect(hint, contains('100 km/h'));
      expect(hint, isNot(contains('140 km/h')));
    });

    test('ID=7065, ID=7067, ID=7060 (prędkość tramwaju i B-33 w 2026)', () {
      final row7065 = byId['7065']!;
      expect(row7065[27].toLowerCase(), contains('50 km/h'));
      expect(row7065[27].toLowerCase(), contains('całą dobę'));

      final row7067 = byId['7067']!;
      final hint7067 = row7067[27].toLowerCase();
      expect(hint7067, contains('50 km/h'));
      expect(hint7067, contains('całą dobę'));
      expect(hint7067, contains('b-33'));
      expect(hint7067, isNot(contains('dotyczy on głównie samochodów')));

      final row7060 = byId['7060']!;
      expect(row7060[27].toLowerCase(), isNot(contains('podnosi limit dla samochodów')));
    });

    test('ID=7241 (wypadek z rannymi — art. 44 ust. 2 pkt 2 PoRD)', () {
      final row = byId['7241']!;
      expect(row[6].trim(), 'Nie');
      final hint = row[27].toLowerCase();
      expect(hint, contains('art. 44 ust. 2 pkt 2'));
      expect(hint, contains('przestawiać pojazdów'));
    });

    test('ID=7383 (zatrzymanie/postój przy lewej krawędzi — art. 46 ust. 4 PoRD)', () {
      final row = byId['7383']!;
      expect(row[6].trim(), 'Tak');
      final hint = row[27].toLowerCase();
      expect(hint, contains('art. 46 ust. 4'));
      expect(hint, contains('jednojezdniowej dwukierunkowej'));
      expect(hint, contains('2,5 t'));
    });

    test('ID=7780 (holowanie — rozwinięte dwuzdaniowe wyjaśnienie)', () {
      final row = byId['7780']!;
      expect(row[6].trim(), 'B');
      final hint = row[27].toLowerCase();
      expect(hint.length, greaterThanOrEqualTo(60));
      expect(hint, contains('60 km/h'));
      expect(hint, contains('30 km/h'));
    });

    test('ID=13036 (minimalny odstęp v / 2 na drodze ekspresowej/autostradzie)', () {
      final row = byId['13036']!;
      expect(row[6].trim(), 'C');
      final hint = row[27].toLowerCase();
      expect(hint, contains('art. 19 ust. 3a'));
      expect(hint, contains('v / 2'));
    });
  });
}
