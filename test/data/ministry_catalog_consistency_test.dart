import 'dart:convert';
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

Map<String, Map<String, String>> _readOfficialMinistryCatalog() {
  const pythonScript = r'''
import json, re, sys, zipfile
import xml.etree.ElementTree as ET

def read_xlsx(path):
    with zipfile.ZipFile(path) as z:
        shared = []
        if "xl/sharedStrings.xml" in z.namelist():
            root = ET.fromstring(z.read("xl/sharedStrings.xml"))
            ns = {"s": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
            for si in root.findall("s:si", ns):
                texts = [t.text or "" for t in si.iter("{http://schemas.openxmlformats.org/spreadsheetml/2006/main}t")]
                shared.append("".join(texts))
        sheets = sorted(n for n in z.namelist() if n.startswith("xl/worksheets/sheet") and n.endswith(".xml"))
        root = ET.fromstring(z.read(sheets[0]))
        ns_uri = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
        rows = []
        for row_el in root.iter(f"{{{ns_uri}}}row"):
            row = []
            for c in row_el.findall(f"{{{ns_uri}}}c"):
                ref = c.attrib.get("r", "")
                m = re.match(r"[A-Z]+", ref)
                if m:
                    col_idx = 0
                    for ch in m.group(0):
                        col_idx = col_idx * 26 + (ord(ch) - ord("A") + 1)
                    col_idx -= 1
                    while len(row) < col_idx:
                        row.append("")
                t = c.attrib.get("t", "")
                v_el = c.find(f"{{{ns_uri}}}v")
                is_el = c.find(f"{{{ns_uri}}}is")
                val = ""
                if t == "s" and v_el is not None and v_el.text is not None:
                    val = shared[int(v_el.text)]
                elif t == "inlineStr" and is_el is not None:
                    val = "".join(x.text or "" for x in is_el.iter(f"{{{ns_uri}}}t"))
                elif v_el is not None and v_el.text is not None:
                    val = v_el.text
                row.append(val)
            rows.append(row)
        return rows

official_rows = read_xlsx(sys.argv[1])
points_by_id = {}
if len(sys.argv) > 2 and sys.argv[2]:
    sec_rows = read_xlsx(sys.argv[2])
    for r in sec_rows[1:]:
        if len(r) > 25 and r[1].strip() and r[25].strip():
            points_by_id[r[1].strip()] = r[25].strip()

out = {}
for r in official_rows[1:]:
    if len(r) < 9:
        continue
    qid = r[1].strip()
    if not qid:
        continue
    out[qid] = {
        "q": r[2].strip() if len(r) > 2 else "",
        "a": r[3].strip() if len(r) > 3 else "",
        "b": r[4].strip() if len(r) > 4 else "",
        "c": r[5].strip() if len(r) > 5 else "",
        "ans": r[6].strip() if len(r) > 6 else "",
        "media": r[7].strip() if len(r) > 7 else "",
        "cats": r[8].strip() if len(r) > 8 else "",
        "pts": points_by_id.get(qid, "")
    }
print(json.dumps(out, ensure_ascii=False))
''';

  final result = Process.runSync(
    'python3',
    [
      '-c',
      pythonScript,
      'tool/reference_data/katalog_pytania_egzminacyjne_kandydat_01072024.xlsx',
      'tool/reference_data/pytaniaNaukaJazdy.xlsx',
    ],
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  expect(
    result.exitCode,
    0,
    reason: 'Błąd odczytu XLSX Ministerstwa: ${result.stderr}',
  );

  final decoded = jsonDecode(result.stdout as String) as Map<String, dynamic>;
  return decoded.map(
    (key, value) => MapEntry(
      key,
      (value as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as String?) ?? ''),
      ),
    ),
  );
}

void main() {
  group('Spójność bazy pytań DANE1.csv z katalogiem Ministerstwa', () {
    late List<List<String>> dataRows;
    late Map<String, List<String>> csvById;

    setUpAll(() {
      final file = File('assets/DANE1.csv');
      expect(file.existsSync(), isTrue);
      final rows = _parseSemicolonCsv(file.readAsStringSync());
      expect(rows.length - 1, 3549);
      dataRows = rows.sublist(1);
      csvById = <String, List<String>>{};
      for (final row in dataRows) {
        expect(row.length, 28);
        csvById[row[1].trim()] = row;
      }
      expect(csvById.length, 3549);
    });

    test(
      'każde z 3549 pytań ma poprawną wagę punktową (1, 2 lub 3), niepustą kategorię i poprawny format odpowiedzi',
      () {
        const validCategories = {
          'A',
          'B',
          'C',
          'D',
          'T',
          'AM',
          'A1',
          'A2',
          'B1',
          'C1',
          'D1',
          'PT',
        };
        final errors = <String>[];

        for (final row in dataRows) {
          final id = row[1].trim();
          final question = row[2].trim();
          final ansA = row[3].trim();
          final ansB = row[4].trim();
          final ansC = row[5].trim();
          final correct = row[6].trim();
          final media = row[7].trim();
          final categoriesRaw = row[8].trim();
          final points = row[25].trim();

          if (question.isEmpty) {
            errors.add('ID=$id: pusta treść pytania');
          }

          if (points != '1' && points != '2' && points != '3') {
            errors.add('ID=$id: nieprawidłowa waga punktowa "$points"');
          }

          if (categoriesRaw.isEmpty) {
            errors.add('ID=$id: puste kategorie prawa jazdy');
          } else {
            final tokens = categoriesRaw
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
            if (tokens.isEmpty ||
                tokens.any((t) => !validCategories.contains(t))) {
              errors.add('ID=$id: nieznane kategorie "$categoriesRaw"');
            }
          }

          final isSpecialist =
              ansA.isNotEmpty || ansB.isNotEmpty || ansC.isNotEmpty;
          if (isSpecialist) {
            if (ansA.isEmpty || ansB.isEmpty || ansC.isEmpty) {
              errors.add('ID=$id: niekompletne warianty A/B/C');
            }
            if (correct != 'A' && correct != 'B' && correct != 'C') {
              errors.add(
                'ID=$id: nieprawidłowa odpowiedź "$correct" dla pytania specjalistycznego',
              );
            }
          } else {
            if (correct != 'Tak' && correct != 'Nie') {
              errors.add(
                'ID=$id: nieprawidłowa odpowiedź "$correct" dla pytania podstawowego',
              );
            }
          }

          if (media.isNotEmpty) {
            final lower = media.toLowerCase();
            final validExt = lower.endsWith('.jpg') ||
                lower.endsWith('.mp4') ||
                lower.endsWith('.wmv');
            if (!validExt) {
              errors.add('ID=$id: nieprawidłowe rozszerzenie media "$media"');
            }
          }
        }

        expect(errors, isEmpty, reason: errors.join('\n'));
      },
    );

    test(
      '100% zgodność krzyżowa DANE1.csv z oficjalnym katalogiem Ministerstwa (01.07.2024)',
      () {
        final official = _readOfficialMinistryCatalog();
        expect(official.length, 3549);

        final mismatches = <String>[];
        for (final entry in official.entries) {
          final qid = entry.key;
          final ref = entry.value;
          final row = csvById[qid];
          if (row == null) {
            mismatches.add('Brak pytania ID=$qid w DANE1.csv');
            continue;
          }
          final normCsvQ = row[2].trim().replaceAll(RegExp(r'\s+'), ' ');
          final normRefQ = (ref['q'] ?? '').replaceAll(RegExp(r'\s+'), ' ');
          if (normCsvQ != normRefQ) {
            mismatches.add('ID=$qid: różnica w Pytanie');
          }
          if (row[3].trim() != ref['a'] ||
              row[4].trim() != ref['b'] ||
              row[5].trim() != ref['c']) {
            mismatches.add('ID=$qid: różnica w Odpowiedź A/B/C');
          }
          if (row[6].trim() != ref['ans']) {
            mismatches.add('ID=$qid: różnica w Poprawna odp');
          }
          if (row[7].trim() != ref['media']) {
            mismatches.add('ID=$qid: różnica w Media');
          }
          if (row[8].trim() != ref['cats']) {
            mismatches.add('ID=$qid: różnica w Kategorie');
          }
          final refPts = ref['pts'] ?? '';
          if (refPts.isNotEmpty && row[25].trim() != refPts) {
            mismatches.add('ID=$qid: różnica w Pkt');
          }
        }

        expect(mismatches, isEmpty, reason: mismatches.join('\n'));
      },
    );
  });
}
