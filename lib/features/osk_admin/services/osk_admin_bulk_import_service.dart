import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Pojedynczy wiersz kandydata na kursanta sparsowany z pliku CSV / TSV (Excel).
@immutable
class BulkStudentImportRow {
  final int rowNumber;
  final String fullName;
  final String pkkNumber;
  final String category;
  final String contact;
  final String phone;
  final String email;
  final String languageCode;
  final String groupName;
  final bool isDuplicatePkk;
  final String? errorReason;

  const BulkStudentImportRow({
    required this.rowNumber,
    required this.fullName,
    required this.pkkNumber,
    required this.category,
    required this.contact,
    required this.phone,
    required this.email,
    this.languageCode = 'PL',
    required this.groupName,
    this.isDuplicatePkk = false,
    this.errorReason,
  });

  bool get isValid => errorReason == null && !isDuplicatePkk;
}

/// Raport parsowania i walidacji masowego importu kursantów CSV / TSV.
@immutable
class BulkStudentImportReport {
  final String detectedDelimiter;
  final bool hasHeaderRow;
  final int totalDataRows;
  final List<BulkStudentImportRow> allRows;
  final List<BulkStudentImportRow> validRows;
  final List<BulkStudentImportRow> invalidRows;
  final List<BulkStudentImportRow> duplicatePkkRows;

  const BulkStudentImportReport({
    required this.detectedDelimiter,
    required this.hasHeaderRow,
    required this.totalDataRows,
    required this.allRows,
    required this.validRows,
    required this.invalidRows,
    required this.duplicatePkkRows,
  });

  const BulkStudentImportReport.empty()
      : detectedDelimiter = ';',
        hasHeaderRow = false,
        totalDataRows = 0,
        allRows = const <BulkStudentImportRow>[],
        validRows = const <BulkStudentImportRow>[],
        invalidRows = const <BulkStudentImportRow>[],
        duplicatePkkRows = const <BulkStudentImportRow>[];

  bool get hasErrors => invalidRows.isNotEmpty || duplicatePkkRows.isNotEmpty;

  int get totalRejectedCount => invalidRows.length + duplicatePkkRows.length;
}

/// Serwis parsowania i walidacji masowego importu kursantów z CSV / Excela (TSV).
class OskAdminBulkImportService {
  OskAdminBulkImportService._();

  /// Oficjalny format numeru PKK w Polsce: dokładnie 20 cyfr.
  static final RegExp pkkRegex = RegExp(r'^\d{20}$');

  static const Set<String> supportedCategories = <String>{
    'A',
    'B',
    'C',
    'D',
    'T',
  };

  static const Set<String> supportedLanguages = <String>{
    'PL',
    'UA',
    'EN',
    'DE',
  };

  static const String sampleCsvTemplate =
      'Imię i Nazwisko;PKK;Kategoria;Kontakt;Grupa\n'
      'Anna Nowakowska;02611088899911122233;B;501 222 333;B-2026/11 Dzienna\n'
      'Piotr Wiśniewski;02611088899911122244;B;piotr.w@example.pl;B-2026/11 Dzienna';

  /// Normalizuje numer PKK poprzez usunięcie spacji, twardych spacji i myślników.
  /// Celowo nie usuwa liter ani znaków specjalnych, aby błędny format odpadł w walidacji.
  static String normalizePkk(String raw) {
    return raw.replaceAll(RegExp(r'[\s\-\u00A0]+'), '').trim();
  }

  /// Normalizuje końce linii oraz usuwa ewentualny UTF-8 BOM.
  static String normalizeTabularInput(String rawInput) {
    String cleaned = rawInput;
    if (cleaned.startsWith('\uFEFF')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  }

  /// Automatycznie wykrywa separator kolumn (`\t`, `;` lub `,`) na podstawie pierwszych linii.
  static String detectDelimiter(String rawInput) {
    final String normalized = normalizeTabularInput(rawInput).trim();
    if (normalized.isEmpty) {
      return ';';
    }

    final List<String> sampleLines = normalized
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .take(5)
        .toList(growable: false);

    if (sampleLines.isEmpty) {
      return ';';
    }

    const List<String> candidates = <String>['\t', ';', ','];
    String bestDelimiter = ';';
    int bestScore = 0;

    for (final String delimiter in candidates) {
      int totalHits = 0;
      for (final String line in sampleLines) {
        totalHits += _countUnquotedOccurrences(line, delimiter);
      }
      if (totalHits > bestScore) {
        bestScore = totalHits;
        bestDelimiter = delimiter;
      }
    }

    return bestDelimiter;
  }

  static int _countUnquotedOccurrences(String line, String delimiter) {
    int count = 0;
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final String ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (!inQuotes && ch == delimiter) {
        count++;
      }
    }
    return count;
  }

  /// Dekoduje bajty pliku UTF-8 (z obsługą BOM) i uruchamia parsowanie oraz walidację.
  static BulkStudentImportReport parseBytes(
    Uint8List bytes, {
    required Iterable<OskAdminStudentRecord> existingStudents,
    String defaultGroup = 'B-2026/11 Dzienna',
    String defaultCategory = 'B',
  }) {
    final String decoded;
    try {
      decoded = utf8.decode(bytes);
    } on FormatException {
      throw const FormatException(
        'Nie udało się odczytać pliku jako UTF-8. Zapisz plik CSV w kodowaniu UTF-8 lub wklej dane bezpośrednio z Excela.',
      );
    }
    return parseAndValidate(
      rawText: decoded,
      existingStudents: existingStudents,
      defaultGroup: defaultGroup,
      defaultCategory: defaultCategory,
    );
  }

  /// Parsuje tekst CSV / TSV (Excel) przy użyciu `package:csv` i waliduje PKK oraz duplikaty.
  static BulkStudentImportReport parseAndValidate({
    required String rawText,
    required Iterable<OskAdminStudentRecord> existingStudents,
    String defaultGroup = 'B-2026/11 Dzienna',
    String defaultCategory = 'B',
  }) {
    final String normalized = normalizeTabularInput(rawText).trim();
    if (normalized.isEmpty) {
      return const BulkStudentImportReport.empty();
    }

    final String delimiter = detectDelimiter(normalized);
    final CsvToListConverter converter = CsvToListConverter(
      fieldDelimiter: delimiter,
      eol: '\n',
      shouldParseNumbers: false,
    );

    final List<List<dynamic>> rawRows = converter.convert(normalized);
    final List<List<String>> rows = rawRows
        .map(
          (List<dynamic> row) =>
              row.map((dynamic cell) => cell.toString().trim()).toList(growable: false),
        )
        .where(
          (List<String> row) =>
              row.any((String cell) => cell.isNotEmpty),
        )
        .toList(growable: false);

    if (rows.isEmpty) {
      return BulkStudentImportReport(
        detectedDelimiter: delimiter,
        hasHeaderRow: false,
        totalDataRows: 0,
        allRows: const <BulkStudentImportRow>[],
        validRows: const <BulkStudentImportRow>[],
        invalidRows: const <BulkStudentImportRow>[],
        duplicatePkkRows: const <BulkStudentImportRow>[],
      );
    }

    final _ColumnMapping? headerMapping = _tryDetectHeaderMapping(rows.first);
    final bool hasHeaderRow = headerMapping != null;
    final _ColumnMapping mapping =
        headerMapping ?? _ColumnMapping.positionalFallback();

    final Map<String, String> existingPkkToStudentName = <String, String>{};
    for (final OskAdminStudentRecord student in existingStudents) {
      final String normalizedPkk = normalizePkk(student.pkkNumber);
      if (normalizedPkk.isNotEmpty) {
        existingPkkToStudentName[normalizedPkk] = student.fullName;
      }
    }

    final Map<String, int> seenPkkInFile = <String, int>{};
    final List<BulkStudentImportRow> allRows = <BulkStudentImportRow>[];
    final List<BulkStudentImportRow> validRows = <BulkStudentImportRow>[];
    final List<BulkStudentImportRow> invalidRows = <BulkStudentImportRow>[];
    final List<BulkStudentImportRow> duplicatePkkRows =
        <BulkStudentImportRow>[];

    final int startIndex = hasHeaderRow ? 1 : 0;
    int dataRowCounter = 0;

    for (int i = startIndex; i < rows.length; i++) {
      dataRowCounter++;
      final List<String> cells = rows[i];
      final BulkStudentImportRow parsedRow = _validateRow(
        rowNumber: dataRowCounter,
        cells: cells,
        mapping: mapping,
        defaultGroup: defaultGroup,
        defaultCategory: defaultCategory,
        existingPkkToStudentName: existingPkkToStudentName,
        seenPkkInFile: seenPkkInFile,
      );

      allRows.add(parsedRow);
      if (parsedRow.isValid) {
        validRows.add(parsedRow);
        seenPkkInFile[parsedRow.pkkNumber] = parsedRow.rowNumber;
      } else if (parsedRow.isDuplicatePkk) {
        duplicatePkkRows.add(parsedRow);
      } else {
        invalidRows.add(parsedRow);
      }
    }

    return BulkStudentImportReport(
      detectedDelimiter: delimiter,
      hasHeaderRow: hasHeaderRow,
      totalDataRows: dataRowCounter,
      allRows: List<BulkStudentImportRow>.unmodifiable(allRows),
      validRows: List<BulkStudentImportRow>.unmodifiable(validRows),
      invalidRows: List<BulkStudentImportRow>.unmodifiable(invalidRows),
      duplicatePkkRows: List<BulkStudentImportRow>.unmodifiable(duplicatePkkRows),
    );
  }

  static BulkStudentImportRow _validateRow({
    required int rowNumber,
    required List<String> cells,
    required _ColumnMapping mapping,
    required String defaultGroup,
    required String defaultCategory,
    required Map<String, String> existingPkkToStudentName,
    required Map<String, int> seenPkkInFile,
  }) {
    String cellAt(int? index) {
      if (index == null || index < 0 || index >= cells.length) {
        return '';
      }
      return cells[index].trim();
    }

    final String fullName;
    if (mapping.fullNameIndex != null) {
      fullName = cellAt(mapping.fullNameIndex);
    } else {
      final String first = cellAt(mapping.firstNameIndex);
      final String last = cellAt(mapping.lastNameIndex);
      fullName = <String>[first, last]
          .where((String part) => part.isNotEmpty)
          .join(' ')
          .trim();
    }

    final String rawPkk = cellAt(mapping.pkkIndex);
    final String normalizedPkk = normalizePkk(rawPkk);

    final String rawCategory = cellAt(mapping.categoryIndex);
    final String normalizedCategory = _normalizeCategory(
      rawCategory,
      fallback: defaultCategory,
    );

    final String contact = cellAt(mapping.contactIndex);
    final String rawPhone = cellAt(mapping.phoneIndex);
    final String rawEmail = cellAt(mapping.emailIndex);
    final _ParsedContact parsedContact = _parseContact(
      contact: contact,
      explicitPhone: rawPhone,
      explicitEmail: rawEmail,
    );

    final String rawLanguage = cellAt(mapping.languageIndex).toUpperCase();
    final String languageCode =
        supportedLanguages.contains(rawLanguage) ? rawLanguage : 'PL';

    final String rawGroup = cellAt(mapping.groupIndex);
    final String resolvedGroup =
        rawGroup.isNotEmpty ? rawGroup : defaultGroup.trim();

    String? errorReason;
    bool isDuplicatePkk = false;

    if (fullName.length < 3) {
      errorReason = 'Brak imienia i nazwiska (min. 3 znaki).';
    } else if (normalizedPkk.isEmpty) {
      errorReason = 'Brak numeru PKK (wymagane dokładnie 20 cyfr).';
    } else if (existingPkkToStudentName.containsKey(normalizedPkk)) {
      isDuplicatePkk = true;
      final String ownerName = existingPkkToStudentName[normalizedPkk]!;
      errorReason =
          'Duplikat numeru PKK — przypisany już do kursanta: $ownerName.';
    } else if (!pkkRegex.hasMatch(normalizedPkk)) {
      errorReason =
          'Nieprawidłowy numer PKK (wymagane dokładnie 20 cyfr, podano: ${normalizedPkk.length}).';
    } else if (rawCategory.isNotEmpty &&
        !supportedCategories.contains(normalizedCategory)) {
      errorReason =
          'Nieobsługiwana kategoria "$rawCategory" (dozwolone: A, B, C, D, T).';
    } else if (seenPkkInFile.containsKey(normalizedPkk)) {
      isDuplicatePkk = true;
      final int firstRow = seenPkkInFile[normalizedPkk]!;
      errorReason =
          'Duplikat numeru PKK wewnątrz pliku (wcześniej w wierszu #$firstRow).';
    }

    return BulkStudentImportRow(
      rowNumber: rowNumber,
      fullName: fullName.isEmpty ? '(Brak nazwy)' : fullName,
      pkkNumber: normalizedPkk.isEmpty ? rawPkk : normalizedPkk,
      category: supportedCategories.contains(normalizedCategory)
          ? normalizedCategory
          : defaultCategory.toUpperCase(),
      contact: parsedContact.summary,
      phone: parsedContact.phone,
      email: parsedContact.email,
      languageCode: languageCode,
      groupName: resolvedGroup,
      isDuplicatePkk: isDuplicatePkk,
      errorReason: errorReason,
    );
  }

  static String _normalizeCategory(String raw, {required String fallback}) {
    final String cleaned = raw
        .trim()
        .toUpperCase()
        .replaceAll('KAT.', '')
        .replaceAll('KAT', '')
        .trim();
    if (cleaned.isEmpty) {
      return fallback.trim().toUpperCase();
    }
    return cleaned;
  }

  static _ParsedContact _parseContact({
    required String contact,
    required String explicitPhone,
    required String explicitEmail,
  }) {
    String phone = explicitPhone;
    String email = explicitEmail;

    if (contact.isNotEmpty) {
      final List<String> parts = contact
          .split(RegExp(r'[/|]'))
          .map((String p) => p.trim())
          .where((String p) => p.isNotEmpty)
          .toList(growable: false);

      for (final String part in parts) {
        if (part.contains('@') && email.isEmpty) {
          email = part;
        } else if (phone.isEmpty) {
          phone = part;
        }
      }
    }

    final String summary = <String>[
      if (phone.isNotEmpty) phone,
      if (email.isNotEmpty) email,
    ].join(' • ');

    return _ParsedContact(
      phone: phone,
      email: email,
      summary: summary.isNotEmpty ? summary : contact,
    );
  }

  static _ColumnMapping? _tryDetectHeaderMapping(List<String> firstRow) {
    int? fullNameIndex;
    int? firstNameIndex;
    int? lastNameIndex;
    int? pkkIndex;
    int? categoryIndex;
    int? contactIndex;
    int? phoneIndex;
    int? emailIndex;
    int? groupIndex;
    int? languageIndex;

    for (int i = 0; i < firstRow.length; i++) {
      final String header = _normalizeHeaderToken(firstRow[i]);
      if (header.isEmpty) continue;

      if (header == 'imie i nazwisko' ||
          header == 'imię i nazwisko' ||
          header == 'kursant' ||
          header == 'nazwa' ||
          header == 'full name' ||
          header == 'fullname' ||
          header == 'name') {
        fullNameIndex ??= i;
      } else if (header == 'imie' || header == 'imię' || header == 'first name') {
        firstNameIndex ??= i;
      } else if (header == 'nazwisko' || header == 'last name') {
        lastNameIndex ??= i;
      } else if (header == 'pkk' ||
          header == 'nr pkk' ||
          header == 'numer pkk' ||
          header.contains('pkk')) {
        pkkIndex ??= i;
      } else if (header == 'kategoria' ||
          header == 'kat' ||
          header == 'category') {
        categoryIndex ??= i;
      } else if (header == 'kontakt' || header == 'contact') {
        contactIndex ??= i;
      } else if (header == 'telefon' ||
          header == 'tel' ||
          header == 'nr telefonu' ||
          header == 'phone') {
        phoneIndex ??= i;
      } else if (header == 'email' || header == 'e-mail' || header == 'mail') {
        emailIndex ??= i;
      } else if (header == 'grupa' ||
          header == 'grupa kursowa' ||
          header == 'group') {
        groupIndex ??= i;
      } else if (header == 'jezyk' ||
          header == 'język' ||
          header == 'lang' ||
          header == 'language') {
        languageIndex ??= i;
      }
    }

    final bool hasName =
        fullNameIndex != null || (firstNameIndex != null && lastNameIndex != null);
    if (!hasName && pkkIndex == null) {
      return null;
    }

    return _ColumnMapping(
      fullNameIndex: fullNameIndex,
      firstNameIndex: firstNameIndex,
      lastNameIndex: lastNameIndex,
      pkkIndex: pkkIndex ?? 1,
      categoryIndex: categoryIndex,
      contactIndex: contactIndex ?? phoneIndex ?? emailIndex,
      phoneIndex: phoneIndex,
      emailIndex: emailIndex,
      groupIndex: groupIndex,
      languageIndex: languageIndex,
    );
  }

  static String _normalizeHeaderToken(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll('ł', 'l')
        .replaceAll('ą', 'a')
        .replaceAll('ć', 'c')
        .replaceAll('ę', 'e')
        .replaceAll('ń', 'n')
        .replaceAll('ó', 'o')
        .replaceAll('ś', 's')
        .replaceAll('ź', 'z')
        .replaceAll('ż', 'z')
        .replaceAll(RegExp(r'\s+'), ' ');
  }
}

@immutable
class _ColumnMapping {
  final int? fullNameIndex;
  final int? firstNameIndex;
  final int? lastNameIndex;
  final int pkkIndex;
  final int? categoryIndex;
  final int? contactIndex;
  final int? phoneIndex;
  final int? emailIndex;
  final int? groupIndex;
  final int? languageIndex;

  const _ColumnMapping({
    this.fullNameIndex,
    this.firstNameIndex,
    this.lastNameIndex,
    required this.pkkIndex,
    this.categoryIndex,
    this.contactIndex,
    this.phoneIndex,
    this.emailIndex,
    this.groupIndex,
    this.languageIndex,
  });

  factory _ColumnMapping.positionalFallback() {
    return const _ColumnMapping(
      fullNameIndex: 0,
      pkkIndex: 1,
      categoryIndex: 2,
      contactIndex: 3,
      groupIndex: 4,
    );
  }
}

@immutable
class _ParsedContact {
  final String phone;
  final String email;
  final String summary;

  const _ParsedContact({
    required this.phone,
    required this.email,
    required this.summary,
  });
}
