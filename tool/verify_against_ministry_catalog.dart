import 'dart:convert';
import 'dart:io';

/// Rekord wzorcowy pytania z oficjalnego katalogu Ministerstwa Infrastruktury.
class MinistryQuestionRecord {
  final String questionNumber;
  final String questionPl;
  final String answerA;
  final String answerB;
  final String answerC;
  final String correctAnswer;
  final String media;
  final String categories;
  final String? points;

  const MinistryQuestionRecord({
    required this.questionNumber,
    required this.questionPl,
    required this.answerA,
    required this.answerB,
    required this.answerC,
    required this.correctAnswer,
    required this.media,
    required this.categories,
    this.points,
  });
}

/// Pojedyncza rozbieżność wykryta podczas walidacji krzyżowej.
class CrossValidationDiff {
  final String questionNumber;
  final String fieldName;
  final int columnIndex;
  final String csvValue;
  final String officialValue;

  const CrossValidationDiff({
    required this.questionNumber,
    required this.fieldName,
    required this.columnIndex,
    required this.csvValue,
    required this.officialValue,
  });

  @override
  String toString() =>
      '[$questionNumber] $fieldName (kol. $columnIndex): "$csvValue" -> "$officialValue"';
}

/// Weryfikuje (i opcjonalnie koryguje) `assets/DANE1.csv` oraz `assets/pogrupowaneBazy/1..22.csv`
/// względem oficjalnego katalogu Ministerstwa Infrastruktury.
Future<void> main(List<String> args) async {
  final checkOnly = args.contains('--check');
  final dane1File = File('assets/DANE1.csv');
  const officialCatalogPath =
      'tool/reference_data/katalog_pytania_egzminacyjne_kandydat_01072024.xlsx';
  const secondaryCatalogPath = 'tool/reference_data/pytaniaNaukaJazdy.xlsx';

  if (!dane1File.existsSync()) {
    stderr.writeln('Błąd: Nie znaleziono pliku ${dane1File.path}.');
    exitCode = 1;
    return;
  }
  if (!File(officialCatalogPath).existsSync()) {
    stderr.writeln('Błąd: Nie znaleziono pliku $officialCatalogPath.');
    exitCode = 1;
    return;
  }

  final officialRecords = _loadMinistryCatalog(
    officialCatalogPath: officialCatalogPath,
    secondaryCatalogPath:
        File(secondaryCatalogPath).existsSync() ? secondaryCatalogPath : null,
  );

  stdout.writeln(
    'Załadowano ${officialRecords.length} pytań z oficjalnego katalogu Ministerstwa.',
  );

  final rawCsv = dane1File.readAsStringSync();
  final parsedRows = _parseSemicolonCsvWithRawLines(rawCsv);
  if (parsedRows.length < 2) {
    stderr.writeln('Błąd: Plik ${dane1File.path} jest pusty lub uszkodzony.');
    exitCode = 1;
    return;
  }

  final diffs = <CrossValidationDiff>[];
  final updatedRowsById = <String, List<String>>{};
  final seenCsvIds = <String>{};

  for (var i = 1; i < parsedRows.length; i++) {
    final entry = parsedRows[i];
    final row = List<String>.from(entry.cells);
    if (row.length < 28) {
      stderr.writeln(
        'Błąd struktury CSV w wierszu ${i + 1}: oczekiwano >= 28 kolumn, jest ${row.length}.',
      );
      exitCode = 1;
      return;
    }

    final qId = row[1].trim();
    seenCsvIds.add(qId);
    final official = officialRecords[qId];
    if (official == null) {
      stderr.writeln(
        'Ostrzeżenie: Pytanie ID=$qId z DANE1.csv nie istnieje w katalogu Ministerstwa.',
      );
      continue;
    }

    var rowChanged = false;

    void compareAndFix(int colIdx, String fieldName, String officialVal) {
      final currentVal = row[colIdx].trim();
      final targetVal = officialVal.trim();
      if (currentVal != targetVal) {
        diffs.add(
          CrossValidationDiff(
            questionNumber: qId,
            fieldName: fieldName,
            columnIndex: colIdx,
            csvValue: currentVal,
            officialValue: targetVal,
          ),
        );
        row[colIdx] = targetVal;
        rowChanged = true;
      }
    }

    compareAndFix(2, 'Pytanie', official.questionPl);
    compareAndFix(3, 'Odpowiedź A', official.answerA);
    compareAndFix(4, 'Odpowiedź B', official.answerB);
    compareAndFix(5, 'Odpowiedź C', official.answerC);
    compareAndFix(6, 'Poprawna odp', official.correctAnswer);
    compareAndFix(7, 'Media', official.media);
    compareAndFix(8, 'Kategorie', official.categories);

    final officialPts = official.points?.trim() ?? '';
    if (officialPts == '1' || officialPts == '2' || officialPts == '3') {
      compareAndFix(25, 'Pkt', officialPts);
    }

    final currentPts = row[25].trim();
    if (currentPts != '1' && currentPts != '2' && currentPts != '3') {
      diffs.add(
        CrossValidationDiff(
          questionNumber: qId,
          fieldName: 'Pkt (nieprawidłowa wartość)',
          columnIndex: 25,
          csvValue: currentPts,
          officialValue: '2',
        ),
      );
      row[25] = '2';
      rowChanged = true;
    }

    if (rowChanged) {
      entry.cells = row;
      entry.rawLine = _serializeCsvRow(row);
      updatedRowsById[qId] = row;
    }
  }

  final missingInCsv =
      officialRecords.keys.where((id) => !seenCsvIds.contains(id)).toList();
  if (missingInCsv.isNotEmpty) {
    stdout.writeln(
      'Brakujące pytania w DANE1.csv (${missingInCsv.length}): ${missingInCsv.take(10).join(', ')}',
    );
  }

  if (diffs.isEmpty) {
    stdout.writeln(
      'Walidacja krzyżowa zakończona: 100% zgodność (${seenCsvIds.length} pytań) z katalogiem Ministerstwa.',
    );
    return;
  }

  stdout.writeln('Wykryto rozbieżności (${diffs.length}):');
  for (final diff in diffs) {
    stdout.writeln('  - $diff');
  }

  if (checkOnly) {
    exitCode = 2;
    return;
  }

  final usesCrlf = rawCsv.contains('\r\n');
  final eol = usesCrlf ? '\r\n' : '\n';
  final outputBuffer = StringBuffer();
  for (final entry in parsedRows) {
    outputBuffer.write(entry.rawLine);
    outputBuffer.write(eol);
  }
  dane1File.writeAsStringSync(outputBuffer.toString());
  stdout.writeln('Zapisano poprawki w ${dane1File.path}.');

  if (updatedRowsById.isNotEmpty) {
    final syncedFiles = _syncGroupedCsvFiles(updatedRowsById);
    stdout.writeln(
      'Zsynchronizowano skorygowane wiersze w $syncedFiles plikach pogrupowanych.',
    );
  }
}

int _syncGroupedCsvFiles(Map<String, List<String>> updatedRowsById) {
  var modifiedFiles = 0;
  for (var i = 1; i <= 22; i++) {
    final file = File('assets/pogrupowaneBazy/$i.csv');
    if (!file.existsSync()) continue;
    final content = file.readAsStringSync();
    final rows = _parseSemicolonCsvWithRawLines(content);
    var fileChanged = false;
    for (var r = 1; r < rows.length; r++) {
      final entry = rows[r];
      if (entry.cells.length <= 1) continue;
      final qId = entry.cells[1].trim();
      final updated = updatedRowsById[qId];
      if (updated != null) {
        entry.cells = List<String>.from(updated);
        entry.rawLine = _serializeCsvRow(entry.cells);
        fileChanged = true;
      }
    }
    if (fileChanged) {
      final eol = content.contains('\r\n') ? '\r\n' : '\n';
      final buf = StringBuffer();
      for (final entry in rows) {
        buf.write(entry.rawLine);
        buf.write(eol);
      }
      file.writeAsStringSync(buf.toString());
      modifiedFiles++;
    }
  }
  return modifiedFiles;
}

Map<String, MinistryQuestionRecord> _loadMinistryCatalog({
  required String officialCatalogPath,
  String? secondaryCatalogPath,
}) {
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
      officialCatalogPath,
      secondaryCatalogPath ?? '',
    ],
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );

  if (result.exitCode != 0) {
    throw ProcessException(
      'python3',
      ['-c', '<xlsx_reader>'],
      result.stderr.toString(),
      result.exitCode,
    );
  }

  final decoded = jsonDecode(result.stdout as String) as Map<String, dynamic>;
  final records = <String, MinistryQuestionRecord>{};
  decoded.forEach((qid, rawValue) {
    final map = rawValue as Map<String, dynamic>;
    final pts = (map['pts'] as String?) ?? '';
    records[qid] = MinistryQuestionRecord(
      questionNumber: qid,
      questionPl: (map['q'] as String?) ?? '',
      answerA: (map['a'] as String?) ?? '',
      answerB: (map['b'] as String?) ?? '',
      answerC: (map['c'] as String?) ?? '',
      correctAnswer: (map['ans'] as String?) ?? '',
      media: (map['media'] as String?) ?? '',
      categories: (map['cats'] as String?) ?? '',
      points: pts.isEmpty ? null : pts,
    );
  });
  return records;
}

class _CsvRowEntry {
  List<String> cells;
  String rawLine;

  _CsvRowEntry({required this.cells, required this.rawLine});
}

List<_CsvRowEntry> _parseSemicolonCsvWithRawLines(String content) {
  final rows = <_CsvRowEntry>[];
  final currentRow = <String>[];
  final field = StringBuffer();
  final rawLine = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < content.length; i++) {
    final ch = content[i];
    if (ch == '"') {
      rawLine.write(ch);
      if (inQuotes && i + 1 < content.length && content[i + 1] == '"') {
        field.write('"');
        rawLine.write('"');
        i++;
      } else {
        inQuotes = !inQuotes;
      }
      continue;
    }

    if (ch == ';' && !inQuotes) {
      rawLine.write(ch);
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
        rows.add(
          _CsvRowEntry(
            cells: List<String>.from(currentRow),
            rawLine: rawLine.toString(),
          ),
        );
      }
      currentRow.clear();
      rawLine.clear();
      continue;
    }

    rawLine.write(ch);
    field.write(ch);
  }

  if (field.isNotEmpty || currentRow.isNotEmpty) {
    currentRow.add(field.toString());
    if (currentRow.any((cell) => cell.isNotEmpty)) {
      rows.add(
        _CsvRowEntry(
          cells: List<String>.from(currentRow),
          rawLine: rawLine.toString(),
        ),
      );
    }
  }

  return rows;
}

String _serializeCsvRow(List<String> cells) {
  return cells.map((cell) {
    final needsQuotes = cell.contains(';') ||
        cell.contains('"') ||
        cell.contains('\n') ||
        cell.contains('\r');
    if (!needsQuotes) return cell;
    final escaped = cell.replaceAll('"', '""');
    return '"$escaped"';
  }).join(';');
}
