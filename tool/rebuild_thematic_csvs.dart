import 'dart:io';

/// Kanoniczna lista 22 działów tematycznych odpowiadająca plikom `1.csv`..`22.csv`
/// (zgodna z `dashboardThematicCategories` w `lib/features/dashboard/dashboard_screen.dart`).
const List<String> canonicalThematicCategories = <String>[
  'Znaki ostrzegawcze',
  'Znaki zakazu',
  'Znaki nakazu',
  'Znaki informacyjne',
  'Znaki poziome',
  'Sygnalizacja świetlna',
  'Sygnały dawane przez osoby uprawnione',
  'Pierwszeństwo przejazdu',
  'Prędkość i hamowanie',
  'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)',
  'Zatrzymanie i postój',
  'Zachowanie wobec pieszych i rowerzystów',
  'Włączanie się do ruchu',
  'Używanie świateł i sygnałów dźwiękowych',
  'Ruch na drogach specjalnych (autostrady, ekspresowe, strefy ruchu)',
  'Technika kierowania i obsługa pojazdu',
  'Obowiązki kierowcy i dokumenty',
  'Bezpieczeństwo i wyposażenie pojazdu',
  'Wpływ stanu psychofizycznego na jazdę',
  'Postępowanie w razie wypadku',
  'Pierwsza pomoc',
  'Holowanie i awarie',
];

const String _shortManeuversCategory = 'Manewry na drodze';
const String _canonicalManeuversCategory =
    'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)';

String _normalizeCategory(String raw) {
  final trimmed = raw.trim();
  if (trimmed == _shortManeuversCategory) {
    return _canonicalManeuversCategory;
  }
  return trimmed;
}

/// Parsuje plik CSV z separatorem `;`, obsługując pola wieloliniowe w cudzysłowach.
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

/// Usuwa znaki nowej linii wewnątrz pojedynczego pola tekstowego,
/// aby każdy wiersz CSV mieścił się w jednej linii fizycznej.
String _sanitizeField(String value) {
  if (!value.contains('\n') && !value.contains('\r')) {
    return value;
  }
  return value.replaceAll(RegExp(r'\s*[\r\n]+\s*'), ' ').trim();
}

String _encodeCsvCell(String value) {
  final needsQuotes = value.contains(';') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuotes) {
    return value;
  }
  final escaped = value.replaceAll('"', '""');
  return '"$escaped"';
}

String _encodeCsvRow(List<String> row) {
  return row.map(_encodeCsvCell).join(';');
}

void main() {
  final mainFile = File('assets/DANE1.csv');
  if (!mainFile.existsSync()) {
    stderr.writeln('Błąd: nie znaleziono pliku assets/DANE1.csv');
    exitCode = 1;
    return;
  }

  var rawContent = mainFile.readAsStringSync();
  if (rawContent.startsWith('\uFEFF')) {
    rawContent = rawContent.substring(1);
  }

  final rows = _parseSemicolonCsv(rawContent);
  if (rows.length < 2) {
    stderr.writeln('Błąd: plik assets/DANE1.csv jest pusty.');
    exitCode = 1;
    return;
  }

  final header = rows.first.map(_sanitizeField).toList(growable: false);
  final dataRows = rows.sublist(1);

  final Map<String, int> categoryToIndex = <String, int>{
    for (var i = 0; i < canonicalThematicCategories.length; i++)
      canonicalThematicCategories[i]: i,
  };

  final List<List<List<String>>> buckets = List<List<List<String>>>.generate(
    canonicalThematicCategories.length,
    (_) => <List<String>>[],
  );

  final Set<int> seenIds = <int>{};
  final List<String> errors = <String>[];

  for (var i = 0; i < dataRows.length; i++) {
    final rawRow = dataRows[i];
    if (rawRow.length != 28) {
      errors.add('Wiersz ${i + 2}: nieprawidłowa liczba kolumn (${rawRow.length})');
      continue;
    }

    final id = int.tryParse(rawRow[1].trim());
    if (id == null) {
      errors.add('Wiersz ${i + 2}: nieprawidłowe ID pytania "${rawRow[1]}"');
      continue;
    }

    if (!seenIds.add(id)) {
      errors.add('Wiersz ${i + 2}: duplikat ID=$id');
      continue;
    }

    final sanitizedRow = rawRow.map(_sanitizeField).toList(growable: true);
    final normalizedCategory = _normalizeCategory(sanitizedRow[26]);
    final categoryIndex = categoryToIndex[normalizedCategory];

    if (categoryIndex == null) {
      errors.add(
        'ID=$id: nieznana kategoria "$normalizedCategory" (surowa: "${sanitizedRow[26]}")',
      );
      continue;
    }

    // Zapisujemy znormalizowaną kanoniczną nazwę kategorii w kolumnie 26.
    sanitizedRow[26] = normalizedCategory;

    if (sanitizedRow[27].trim().isEmpty) {
      errors.add('ID=$id: puste wyjaśnienie (Podpowiedz)');
      continue;
    }

    buckets[categoryIndex].add(sanitizedRow);
  }

  if (errors.isNotEmpty) {
    stderr.writeln('Wykryto błędy podczas przetwarzania DANE1.csv:');
    for (final err in errors) {
      stderr.writeln(' - $err');
    }
    exitCode = 1;
    return;
  }

  final outDir = Directory('assets/pogrupowaneBazy');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  var totalWritten = 0;
  for (var i = 0; i < canonicalThematicCategories.length; i++) {
    final file = File('assets/pogrupowaneBazy/${i + 1}.csv');
    final buffer = StringBuffer();
    buffer.writeln(_encodeCsvRow(header));
    for (final row in buckets[i]) {
      buffer.writeln(_encodeCsvRow(row));
    }
    file.writeAsStringSync(buffer.toString());
    totalWritten += buckets[i].length;
    stdout.writeln(
      '${(i + 1).toString().padLeft(2)}.csv (${canonicalThematicCategories[i]}): ${buckets[i].length} pytań',
    );
  }

  stdout.writeln(
    'Zakończono pomyślnie: zapisano $totalWritten pytań do 22 plików w assets/pogrupowaneBazy/.',
  );
}
