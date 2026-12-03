import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';

/// Kategorie błędów wykrywanych przez skaner integralności bazy pytań WORD.
enum AuditErrorCategory {
  k1LogicalContradiction('K1', 'Sprzeczność logiczna Tak/Nie lub A/B/C'),
  k2ThematicMismatch('K2', 'Przesunięcie / rozjazd tematyczny wyjaśnienia'),
  k3WrongCategory('K3', 'Błędnie przypisana kategoria tematyczna (kol. 26)'),
  k4LegalHallucination('K4', 'Halucynacja lub nieaktualny przepis PoRD'),
  k5TruncatedExplanation('K5', 'Ucięte lub puste wyjaśnienie (< 30 znaków)'),
  k6MissingTranslation('K6', 'Brakujące tłumaczenie (ENG / DE / UA)'),
  k7CsvStructureOrSync('K7', 'Złamana linia CSV lub niespójność DANE1 vs 1..22');

  const AuditErrorCategory(this.code, this.label);

  final String code;
  final String label;
}

/// Pojedyncze znalezisko audytowe dla pytania lub pliku CSV.
class AuditFinding {
  final AuditErrorCategory category;
  final int questionId;
  final int lp;
  final String sourceFile;
  final int rowNumber;
  final String message;
  final String? currentCategory;
  final String? suggestedCategory;
  final List<String> missingLanguages;

  const AuditFinding({
    required this.category,
    required this.questionId,
    required this.lp,
    required this.sourceFile,
    required this.rowNumber,
    required this.message,
    this.currentCategory,
    this.suggestedCategory,
    this.missingLanguages = const <String>[],
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'category': category.code,
        'categoryLabel': category.label,
        'questionId': questionId,
        'lp': lp,
        'sourceFile': sourceFile,
        'rowNumber': rowNumber,
        'message': message,
        if (currentCategory != null) 'currentCategory': currentCategory,
        if (suggestedCategory != null) 'suggestedCategory': suggestedCategory,
        if (missingLanguages.isNotEmpty) 'missingLanguages': missingLanguages,
      };
}

/// Zbiorczy raport z audytu bazy pytań egzaminacyjnych.
class AuditReport {
  final DateTime generatedAt;
  final int totalMainQuestions;
  final int totalGroupedRows;
  final Map<String, int> countsByCategory;
  final Map<String, int> missingTranslationsByLang;
  final Map<String, List<int>> questionIdsByCategory;
  final List<AuditFinding> findings;

  const AuditReport({
    required this.generatedAt,
    required this.totalMainQuestions,
    required this.totalGroupedRows,
    required this.countsByCategory,
    required this.missingTranslationsByLang,
    required this.questionIdsByCategory,
    required this.findings,
  });

  int get totalFindings => findings.length;

  /// Lista unikalnych ID pytań wymagających naprawy merytorycznej (K1–K5, K7).
  List<int> get criticalRepairIds {
    final ids = <int>{};
    for (final f in findings) {
      if (f.questionId > 0 &&
          f.category != AuditErrorCategory.k6MissingTranslation) {
        ids.add(f.questionId);
      }
    }
    final sorted = ids.toList()..sort();
    return sorted;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'generatedAt': generatedAt.toUtc().toIso8601String(),
        'summary': <String, dynamic>{
          'totalMainQuestions': totalMainQuestions,
          'totalGroupedRows': totalGroupedRows,
          'totalFindings': totalFindings,
          'countsByCategory': countsByCategory,
          'missingTranslationsByLang': missingTranslationsByLang,
          'criticalRepairIdsCount': criticalRepairIds.length,
        },
        'questionIdsByCategory': questionIdsByCategory,
        'criticalRepairIds': criticalRepairIds,
        'findings': findings.map((f) => f.toJson()).toList(),
      };

  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln('# Raport Audytu Integralności Merytorycznej Pytań WORD')
      ..writeln()
      ..writeln('- Data wygenerowania: `${generatedAt.toUtc().toIso8601String()}`')
      ..writeln('- Pytania w `DANE1.csv`: **$totalMainQuestions**')
      ..writeln('- Wiersze w `pogrupowaneBazy/1..22.csv`: **$totalGroupedRows**')
      ..writeln('- Łączna liczba znalezisk: **$totalFindings**')
      ..writeln()
      ..writeln('## Podsumowanie kategorii K1–K7')
      ..writeln()
      ..writeln('| Kategoria | Opis | Liczba |')
      ..writeln('|---|---|---:|');
    for (final cat in AuditErrorCategory.values) {
      buf.writeln(
          '| `${cat.code}` | ${cat.label} | ${countsByCategory[cat.code] ?? 0} |');
    }
    buf
      ..writeln()
      ..writeln('## Braki tłumaczeń (K6)')
      ..writeln(
          '- ENG: **${missingTranslationsByLang['ENG'] ?? 0}**')
      ..writeln(
          '- DE: **${missingTranslationsByLang['DE'] ?? 0}**')
      ..writeln(
          '- UA: **${missingTranslationsByLang['UA'] ?? 0}**')
      ..writeln()
      ..writeln('## Lista ID do naprawy wg kategorii (K1–K5, K7)')
      ..writeln();
    for (final cat in AuditErrorCategory.values) {
      if (cat == AuditErrorCategory.k6MissingTranslation) continue;
      final ids = questionIdsByCategory[cat.code] ?? const <int>[];
      buf.writeln('### ${cat.code}: ${cat.label} (${ids.length})');
      buf.writeln(ids.isEmpty ? '_Brak_' : ids.join(', '));
      buf.writeln();
    }
    return buf.toString();
  }
}

/// Skaner integralności merytorycznej, prawnej i strukturalnej bazy CSV.
class QuestionsLegalIntegrityScanner {
  static const int expectedColumnCount = 28;
  static const int minExplanationLength = 30;
  static const String shortManeuversCategory = 'Manewry na drodze';
  static const String canonicalManeuversCategory =
      'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)';

  static const Set<String> canonicalCategories = <String>{
    'Sygnały dawane przez osoby uprawnione',
    'Sygnalizacja świetlna',
    'Znaki ostrzegawcze',
    'Znaki zakazu',
    'Znaki nakazu',
    'Znaki informacyjne, kierunku i miejscowości',
    'Znaki poziome',
    'Pierwszeństwo przejazdu',
    'Prędkość i hamowanie',
    canonicalManeuversCategory,
    'Zachowanie wobec pieszych i rowerzystów',
    'Włączanie się do ruchu',
    'Przejazdy kolejowe i tramwajowe',
    'Autostrady i drogi ekspresowe',
    'Używanie świateł i sygnałów dźwiękowych',
    'Przewóz osób i ładunków',
    'Holowanie i awarie',
    'Postępowanie w razie wypadku',
    'Wyposażenie i stan techniczny pojazdu',
    'Trudne warunki atmosferyczne i jazda nocą',
    'Dokumenty, ubezpieczenia i odpowiedzialność prawna',
    'Ekonomiczna jazda (eco-driving) i pierwsza pomoc',
  };

  static final RegExp _startsWithYes =
      RegExp(r'^Tak(?:[.,!\s]|$)', caseSensitive: false);
  static final RegExp _startsWithNo =
      RegExp(r'^Nie(?:[.,!\s]|$)', caseSensitive: false);
  static final RegExp _explicitAnswerChoice = RegExp(
    r'^(?:Poprawna odpowiedź(?: to)?|Odpowiedź(?: to)?)\s+([ABC])(?:[.,!\s]|$)',
    caseSensitive: false,
  );
  static final RegExp _signCodePattern =
      RegExp(r'\b([A-GTPS]-\d{1,2}[a-z]?)\b');

  // Reguły K4: halucynacje / nieaktualne przepisy PoRD 2026
  static final RegExp _k4Bus140 = RegExp(
    r'autobus\w*[^.]{0,160}140\s*km/h|140\s*km/h[^.]{0,160}autobus\w*',
    caseSensitive: false,
  );
  static final RegExp _k4B25Motorcycles = RegExp(
    r'B-25[^.]{0,120}(?:dotyczy\s+wszystkich\s+pojazdów\s+silnikowych|zakaz\w*\s+wyprzedzania\s+(?:wszelkich|również\s+)?motocykli|dotyczy\s+(?:też|również)\s+motocykli\s+jednośladowych|zabrania\s+wyprzedzania\s+motocykli\s+jednośladowych)',
    caseSensitive: false,
  );
  static final RegExp _k4Night60BuiltUp = RegExp(
    r'(?:23:00|23\.00|godzinach\s+nocnych)[^.]{0,80}60\s*km/h|60\s*km/h[^.]{0,80}(?:23:00|23\.00|5:00|5\.00|w\s+nocy)',
    caseSensitive: false,
  );
  static final RegExp _k4B33TramExempt = RegExp(
    r'B-33[^.]{0,120}(?:nie\s+dotyczy\s+tramwaj|dotyczy\s+(?:on\s+)?głównie\s+samochodów)',
    caseSensitive: false,
  );
  static final RegExp _k4FalseBac05 = RegExp(
    r'dopuszczaln\w+\s+(?:stężenie|zawartość)\s+alkoholu[^.]{0,40}0[,.]5\s*promil',
    caseSensitive: false,
  );

  // Klastry tematyczne dla detekcji K2 i K3
  static const List<String> _accidentKeywords = <String>[
    'wypadk',
    'ranny',
    'rannych',
    'poszkodowan',
    'reanimac',
    'krwotok',
    'nieprzytomn',
    'resuscyt',
    'pierwsza pomoc',
    'pierwszej pomocy',
    'pierwszą pomoc',
    'ofiar',
    'śmierteln',
    'wezwać pomoc',
    '112',
    'pogotow',
  ];

  static const List<String> _lightsKeywords = <String>[
    'światł',
    'światła mijania',
    'świateł mijania',
    'światłami mijania',
    'drogow',
    'przeciwmgłow',
    'pozycyjn',
    'awaryjn',
    'kierunkowskaz',
    'dzienny',
    'oświetleni',
    'reflektor',
    'sygnał dźwiękow',
    'klakson',
  ];

  static const List<String> _towingBreakdownKeywords = <String>[
    'holowan',
    'awari',
    'unieruchomion',
    'trójkąt ostrzegawcz',
    'linka holownicz',
    'zepsu',
  ];

  static const List<String> _tractorKeywords = <String>[
    'ciągnik',
    'rolnicz',
    'kopark',
    'maszyn',
    'kombajn',
  ];

  static const List<String> _motorcycleKeywords = <String>[
    'motocykl',
    'motorower',
    'jednoślad',
    'kask',
  ];

  static const List<String> _roundaboutForeignMarkers = <String>[
    'rondo',
    'rondzie',
    'ruchu okrężnym',
    'c-12',
  ];

  static const List<String> _tramForeignMarkers = <String>[
    'tramwaj',
    'motornicz',
    'pętli',
    'torowisk',
    'szynow',
  ];

  static const List<String> _busForeignMarkers = <String>[
    'autobus',
    'zatoki autobusowej',
    'd-15',
  ];

  static const List<String> _d47ForeignMarkers = <String>[
    'd-47',
    'drogi wewnętrznej',
    'droga wewnętrzna',
  ];

  /// Skanuje pliki z dysku (`assets/DANE1.csv` oraz `assets/pogrupowaneBazy/1..22.csv`).
  AuditReport scanFiles({
    String mainCsvPath = 'assets/DANE1.csv',
    String groupedDir = 'assets/pogrupowaneBazy',
  }) {
    final mainFile = File(mainCsvPath);
    if (!mainFile.existsSync()) {
      throw FileSystemException('Nie znaleziono pliku głównego CSV', mainCsvPath);
    }
    final mainCsvRaw = mainFile.readAsStringSync();

    String resolvedGroupedDir = groupedDir;
    if (groupedDir == 'assets/pogrupowaneBazy' &&
        !Directory(groupedDir).existsSync() &&
        Directory('tool/archive_pogrupowaneBazy').existsSync()) {
      resolvedGroupedDir = 'tool/archive_pogrupowaneBazy';
    }

    final groupedCsvsRaw = <int, String>{};
    for (int i = 1; i <= 22; i++) {
      final f = File('$resolvedGroupedDir/$i.csv');
      if (f.existsSync()) {
        groupedCsvsRaw[i] = f.readAsStringSync();
      }
    }

    return scanContents(
      mainCsvRaw: mainCsvRaw,
      groupedCsvsRaw: groupedCsvsRaw,
    );
  }

  /// Skanuje przekazane w pamięci łańcuchy CSV (idealne również do testów jednostkowych).
  AuditReport scanContents({
    required String mainCsvRaw,
    required Map<int, String> groupedCsvsRaw,
  }) {
    final findings = <AuditFinding>[];
    final missingByLang = <String, int>{'ENG': 0, 'DE': 0, 'UA': 0};

    final mainRows = _parseCsv(mainCsvRaw);
    final mainById = <int, _ParsedRow>{};
    int totalMainQuestions = 0;

    for (int i = 0; i < mainRows.length; i++) {
      final row = mainRows[i];
      if (i == 0 && _isHeaderRow(row)) continue;
      if (row.every((c) => c.toString().trim().isEmpty)) continue;

      totalMainQuestions++;
      final parsed = _ParsedRow.fromRaw(row, rowNumber: i + 1);

      // K7: struktura wiersza w DANE1.csv
      if (row.length != expectedColumnCount) {
        findings.add(AuditFinding(
          category: AuditErrorCategory.k7CsvStructureOrSync,
          questionId: parsed.id,
          lp: parsed.lp,
          sourceFile: 'assets/DANE1.csv',
          rowNumber: i + 1,
          message:
              'Nieprawidłowa liczba kolumn: ${row.length} (oczekiwano $expectedColumnCount).',
        ));
      }
      if (_hasEmbeddedNewline(row)) {
        findings.add(AuditFinding(
          category: AuditErrorCategory.k7CsvStructureOrSync,
          questionId: parsed.id,
          lp: parsed.lp,
          sourceFile: 'assets/DANE1.csv',
          rowNumber: i + 1,
          message: 'Złamana linia CSV: znak nowej linii wewnątrz pola tekstowego.',
        ));
      }
      if (parsed.id > 0) {
        if (mainById.containsKey(parsed.id)) {
          findings.add(AuditFinding(
            category: AuditErrorCategory.k7CsvStructureOrSync,
            questionId: parsed.id,
            lp: parsed.lp,
            sourceFile: 'assets/DANE1.csv',
            rowNumber: i + 1,
            message: 'Zduplikowane ID pytania (${parsed.id}) w DANE1.csv.',
          ));
        } else {
          mainById[parsed.id] = parsed;
        }
      }

      _auditQuestionRow(
        parsed: parsed,
        sourceFile: 'assets/DANE1.csv',
        findings: findings,
        missingByLang: missingByLang,
      );
    }

    // Skanowanie 1..22.csv oraz K7 synchronizacja z DANE1.csv
    int totalGroupedRows = 0;
    final seenInGrouped = <int>{};
    for (int fileIdx = 1; fileIdx <= 22; fileIdx++) {
      final raw = groupedCsvsRaw[fileIdx];
      if (raw == null) {
        findings.add(AuditFinding(
          category: AuditErrorCategory.k7CsvStructureOrSync,
          questionId: 0,
          lp: 0,
          sourceFile: 'assets/pogrupowaneBazy/$fileIdx.csv',
          rowNumber: 0,
          message: 'Brak pliku działu tematycznego $fileIdx.csv.',
        ));
        continue;
      }

      final rows = _parseCsv(raw);
      for (int i = 0; i < rows.length; i++) {
        final row = rows[i];
        if (i == 0 && _isHeaderRow(row)) continue;
        if (row.every((c) => c.toString().trim().isEmpty)) continue;

        totalGroupedRows++;
        final parsed = _ParsedRow.fromRaw(row, rowNumber: i + 1);
        final filePath = 'assets/pogrupowaneBazy/$fileIdx.csv';

        if (row.length != expectedColumnCount) {
          findings.add(AuditFinding(
            category: AuditErrorCategory.k7CsvStructureOrSync,
            questionId: parsed.id,
            lp: parsed.lp,
            sourceFile: filePath,
            rowNumber: i + 1,
            message:
                'Nieprawidłowa liczba kolumn w $fileIdx.csv: ${row.length} (oczekiwano $expectedColumnCount).',
          ));
        }
        if (_hasEmbeddedNewline(row)) {
          findings.add(AuditFinding(
            category: AuditErrorCategory.k7CsvStructureOrSync,
            questionId: parsed.id,
            lp: parsed.lp,
            sourceFile: filePath,
            rowNumber: i + 1,
            message: 'Złamana linia CSV w $fileIdx.csv (znak nowej linii w polu).',
          ));
        }

        if (parsed.id > 0) {
          seenInGrouped.add(parsed.id);
          final mainMatch = mainById[parsed.id];
          if (mainMatch == null) {
            findings.add(AuditFinding(
              category: AuditErrorCategory.k7CsvStructureOrSync,
              questionId: parsed.id,
              lp: parsed.lp,
              sourceFile: filePath,
              rowNumber: i + 1,
              message: 'Pytanie ID=${parsed.id} występuje w $fileIdx.csv, ale brak go w DANE1.csv.',
            ));
          } else {
            final diffs = mainMatch.diffAgainst(parsed);
            if (diffs.isNotEmpty) {
              findings.add(AuditFinding(
                category: AuditErrorCategory.k7CsvStructureOrSync,
                questionId: parsed.id,
                lp: parsed.lp,
                sourceFile: filePath,
                rowNumber: i + 1,
                message:
                    'Niespójność DANE1.csv vs $fileIdx.csv dla ID=${parsed.id}: ${diffs.join(', ')}.',
              ));
            }
          }
        }
      }
    }

    for (final entry in mainById.entries) {
      if (!seenInGrouped.contains(entry.key)) {
        findings.add(AuditFinding(
          category: AuditErrorCategory.k7CsvStructureOrSync,
          questionId: entry.key,
          lp: entry.value.lp,
          sourceFile: 'assets/DANE1.csv',
          rowNumber: entry.value.rowNumber,
          message:
              'Pytanie ID=${entry.key} z DANE1.csv nie zostało przypisane do żadnego pliku 1..22.csv.',
        ));
      }
    }

    final countsByCategory = <String, int>{};
    final idsByCategory = <String, Set<int>>{};
    for (final cat in AuditErrorCategory.values) {
      countsByCategory[cat.code] = 0;
      idsByCategory[cat.code] = <int>{};
    }
    for (final f in findings) {
      countsByCategory[f.category.code] =
          (countsByCategory[f.category.code] ?? 0) + 1;
      if (f.questionId > 0) {
        idsByCategory[f.category.code]!.add(f.questionId);
      }
    }

    final sortedIdsByCategory = <String, List<int>>{
      for (final e in idsByCategory.entries)
        e.key: (e.value.toList()..sort()),
    };

    return AuditReport(
      generatedAt: DateTime.now(),
      totalMainQuestions: totalMainQuestions,
      totalGroupedRows: totalGroupedRows,
      countsByCategory: countsByCategory,
      missingTranslationsByLang: missingByLang,
      questionIdsByCategory: sortedIdsByCategory,
      findings: findings,
    );
  }

  void _auditQuestionRow({
    required _ParsedRow parsed,
    required String sourceFile,
    required List<AuditFinding> findings,
    required Map<String, int> missingByLang,
  }) {
    final ans = parsed.correctAnswer;
    final exp = _stripSurroundingQuotes(parsed.explanationPl);
    final qPl = parsed.questionPl;
    final fullQuestionScope =
        '$qPl ${parsed.answerAPl} ${parsed.answerBPl} ${parsed.answerCPl}'
            .toLowerCase();
    final expLower = exp.toLowerCase();

    // K1: Sprzeczność logiczna Tak/Nie oraz A/B/C
    if (ans == 'Tak' && _startsWithNo.hasMatch(exp)) {
      findings.add(AuditFinding(
        category: AuditErrorCategory.k1LogicalContradiction,
        questionId: parsed.id,
        lp: parsed.lp,
        sourceFile: sourceFile,
        rowNumber: parsed.rowNumber,
        message: 'Poprawna odpowiedź to "Tak", ale Podpowiedz zaczyna się od "Nie".',
      ));
    } else if (ans == 'Nie' && _startsWithYes.hasMatch(exp)) {
      findings.add(AuditFinding(
        category: AuditErrorCategory.k1LogicalContradiction,
        questionId: parsed.id,
        lp: parsed.lp,
        sourceFile: sourceFile,
        rowNumber: parsed.rowNumber,
        message: 'Poprawna odpowiedź to "Nie", ale Podpowiedz zaczyna się od "Tak".',
      ));
    } else if (ans == 'A' || ans == 'B' || ans == 'C') {
      final match = _explicitAnswerChoice.firstMatch(exp);
      if (match != null) {
        final mentionedChoice = match.group(1)!.toUpperCase();
        if (mentionedChoice != ans) {
          findings.add(AuditFinding(
            category: AuditErrorCategory.k1LogicalContradiction,
            questionId: parsed.id,
            lp: parsed.lp,
            sourceFile: sourceFile,
            rowNumber: parsed.rowNumber,
            message:
                'Poprawna odpowiedź to "$ans", ale Podpowiedz wskazuje "$mentionedChoice".',
          ));
        }
      }
    }

    // K2: Rozjazd tematyczny wyjaśnienia względem pytania
    final k2Reason = _detectThematicMismatch(
      questionScopeLower: fullQuestionScope,
      explanationLower: expLower,
      questionRaw: '$qPl ${parsed.answerAPl} ${parsed.answerBPl} ${parsed.answerCPl}',
      explanationRaw: exp,
    );
    if (k2Reason != null) {
      findings.add(AuditFinding(
        category: AuditErrorCategory.k2ThematicMismatch,
        questionId: parsed.id,
        lp: parsed.lp,
        sourceFile: sourceFile,
        rowNumber: parsed.rowNumber,
        message: k2Reason,
        currentCategory: parsed.thematicCategory,
      ));
    }

    // K3: Błędnie przypisana kategoria tematyczna (kol. 26)
    final normalizedCat = parsed.thematicCategory == shortManeuversCategory
        ? canonicalManeuversCategory
        : parsed.thematicCategory;
    if (!canonicalCategories.contains(normalizedCat)) {
      findings.add(AuditFinding(
        category: AuditErrorCategory.k3WrongCategory,
        questionId: parsed.id,
        lp: parsed.lp,
        sourceFile: sourceFile,
        rowNumber: parsed.rowNumber,
        message: 'Niekanoniczna nazwa kategorii: "${parsed.thematicCategory}".',
        currentCategory: parsed.thematicCategory,
      ));
    } else {
      final k3Mismatch = _detectWrongCategory(
        questionScopeLower: fullQuestionScope,
        explanationLower: expLower,
        currentCategory: normalizedCat,
      );
      if (k3Mismatch != null) {
        findings.add(AuditFinding(
          category: AuditErrorCategory.k3WrongCategory,
          questionId: parsed.id,
          lp: parsed.lp,
          sourceFile: sourceFile,
          rowNumber: parsed.rowNumber,
          message: k3Mismatch.reason,
          currentCategory: parsed.thematicCategory,
          suggestedCategory: k3Mismatch.suggestedCategory,
        ));
      }
    }

    // K4: Halucynacje i nieaktualne przepisy PoRD
    final k4Reasons = _detectLegalHallucinations(exp);
    for (final reason in k4Reasons) {
      findings.add(AuditFinding(
        category: AuditErrorCategory.k4LegalHallucination,
        questionId: parsed.id,
        lp: parsed.lp,
        sourceFile: sourceFile,
        rowNumber: parsed.rowNumber,
        message: reason,
      ));
    }

    // K5: Ucięte lub puste wyjaśnienia (< 30 znaków)
    if (exp.length < minExplanationLength) {
      findings.add(AuditFinding(
        category: AuditErrorCategory.k5TruncatedExplanation,
        questionId: parsed.id,
        lp: parsed.lp,
        sourceFile: sourceFile,
        rowNumber: parsed.rowNumber,
        message:
            'Podpowiedz jest pusta lub ucięta (${exp.length} znaków < $minExplanationLength): "$exp".',
      ));
    }

    // K6: Brakujące tłumaczenia wielojęzyczne (ENG 13-16, DE 17-20, UA 21-24)
    final isAbc = ans != 'Tak' && ans != 'Nie';
    final hasPlOptions = isAbc &&
        (parsed.answerAPl.isNotEmpty ||
            parsed.answerBPl.isNotEmpty ||
            parsed.answerCPl.isNotEmpty);

    final missingLangs = <String>[];
    if (parsed.questionEn.isEmpty ||
        (hasPlOptions &&
            (parsed.answerAEn.isEmpty ||
                parsed.answerBEn.isEmpty ||
                parsed.answerCEn.isEmpty))) {
      missingLangs.add('ENG');
      missingByLang['ENG'] = (missingByLang['ENG'] ?? 0) + 1;
    }
    if (parsed.questionDe.isEmpty ||
        (hasPlOptions &&
            (parsed.answerADe.isEmpty ||
                parsed.answerBDe.isEmpty ||
                parsed.answerCDe.isEmpty))) {
      missingLangs.add('DE');
      missingByLang['DE'] = (missingByLang['DE'] ?? 0) + 1;
    }
    if (parsed.questionUk.isEmpty ||
        (hasPlOptions &&
            (parsed.answerAUk.isEmpty ||
                parsed.answerBUk.isEmpty ||
                parsed.answerCUk.isEmpty))) {
      missingLangs.add('UA');
      missingByLang['UA'] = (missingByLang['UA'] ?? 0) + 1;
    }
    if (missingLangs.isNotEmpty) {
      findings.add(AuditFinding(
        category: AuditErrorCategory.k6MissingTranslation,
        questionId: parsed.id,
        lp: parsed.lp,
        sourceFile: sourceFile,
        rowNumber: parsed.rowNumber,
        message: 'Brak tłumaczeń dla języków: ${missingLangs.join(', ')}.',
        missingLanguages: missingLangs,
      ));
    }
  }

  String? _detectThematicMismatch({
    required String questionScopeLower,
    required String explanationLower,
    required String questionRaw,
    required String explanationRaw,
  }) {
    if (explanationLower.isEmpty) return null;

    final qAccident = _containsAny(questionScopeLower, _accidentKeywords);
    final qLights = _containsAny(questionScopeLower, _lightsKeywords);
    final qTowing = _containsAny(questionScopeLower, _towingBreakdownKeywords);
    final qTractor = _containsAny(questionScopeLower, _tractorKeywords);
    final qMotorcycle = _containsAny(questionScopeLower, _motorcycleKeywords);

    final qHasSpecificTopic =
        qAccident || qLights || qTowing || qTractor || qMotorcycle;

    final eRoundabout = _containsAny(explanationLower, _roundaboutForeignMarkers);
    final eTram = _containsAny(explanationLower, _tramForeignMarkers);
    final eBus = _containsAny(explanationLower, _busForeignMarkers);
    final eD47 = _containsAny(explanationLower, _d47ForeignMarkers);

    final qMentionsRoundabout =
        _containsAny(questionScopeLower, _roundaboutForeignMarkers);
    final qMentionsTram = _containsAny(questionScopeLower, _tramForeignMarkers);
    final qMentionsBus = _containsAny(questionScopeLower, _busForeignMarkers);
    final qMentionsD47 = _containsAny(questionScopeLower, _d47ForeignMarkers);

    if (qHasSpecificTopic) {
      if (eRoundabout && !qMentionsRoundabout && (qAccident || qTowing || qTractor)) {
        return 'Rozjazd tematyczny: pytanie dotyczy innego zagadnienia, a Podpowiedz mówi o rondzie / C-12.';
      }
      if (eTram && !qMentionsTram && (qAccident || qLights || qTractor || qMotorcycle)) {
        return 'Rozjazd tematyczny: pytanie dotyczy innego zagadnienia, a Podpowiedz mówi o tramwaju / pętli.';
      }
      if (eBus && !qMentionsBus && (qAccident || qLights || qTractor)) {
        return 'Rozjazd tematyczny: pytanie dotyczy innego zagadnienia, a Podpowiedz mówi o autobusie / D-15.';
      }
      if (eD47 && !qMentionsD47 && (qAccident || qLights || qTowing || qTractor || qMotorcycle)) {
        return 'Rozjazd tematyczny: pytanie nie dotyczy D-47, a Podpowiedz mówi o końcu drogi wewnętrznej D-47.';
      }
    }

    // Konflikt kodów znaków: pytanie podaje konkretny kod znaku (np. A-3), a wyjaśnienie zupełnie inny niepowiązany kod
    final qSigns = _signCodePattern
        .allMatches(questionRaw)
        .map((m) => m.group(1)!.toUpperCase())
        .toSet();
    final eSigns = _signCodePattern
        .allMatches(explanationRaw)
        .map((m) => m.group(1)!.toUpperCase())
        .toSet();
    if (qSigns.isNotEmpty && eSigns.isNotEmpty) {
      final overlap = qSigns.intersection(eSigns);
      if (overlap.isEmpty &&
          !_areRelatedSigns(qSigns, eSigns) &&
          (eRoundabout || eD47 || qAccident || qLights)) {
        return 'Rozjazd kodów znaków: pytanie wskazuje ${qSigns.join(', ')}, a Podpowiedz ${eSigns.join(', ')}.';
      }
    }

    return null;
  }

  bool _areRelatedSigns(Set<String> qSigns, Set<String> eSigns) {
    // Dopuszczamy powiązania np. D-1 <-> A-7, B-20, T-6a, D-46 <-> D-47
    const relatedGroups = <Set<String>>[
      {'D-1', 'D-2', 'A-7', 'B-20', 'T-6A', 'T-6C'},
      {'D-46', 'D-47'},
      {'D-40', 'D-41'},
      {'D-42', 'D-43'},
      {'D-52', 'D-53'},
      {'A-1', 'A-2', 'A-3', 'A-4'},
      {'B-35', 'B-36'},
      {'B-25', 'B-26'},
    ];
    for (final g in relatedGroups) {
      if (qSigns.any(g.contains) && eSigns.any(g.contains)) {
        return true;
      }
    }
    return false;
  }

  ({String reason, String suggestedCategory})? _detectWrongCategory({
    required String questionScopeLower,
    required String explanationLower,
    required String currentCategory,
  }) {
    final isPriorityOrJoining = currentCategory == 'Pierwszeństwo przejazdu' ||
        currentCategory == 'Włączanie się do ruchu' ||
        currentCategory == canonicalManeuversCategory;

    if (!isPriorityOrJoining) return null;

    if (_containsAny(questionScopeLower, _accidentKeywords) &&
        !_containsAny(questionScopeLower, const ['pierwszeństw', 'włączając'])) {
      return (
        reason:
            'Pytanie dotyczy wypadku / pierwszej pomocy, ale ma kategorię "$currentCategory".',
        suggestedCategory: 'Postępowanie w razie wypadku',
      );
    }

    if (_containsAny(questionScopeLower, _lightsKeywords) &&
        !_containsAny(questionScopeLower, const ['kierunkowskaz', 'pierwszeństw'])) {
      return (
        reason:
            'Pytanie dotyczy świateł zewnętrznych / sygnałów, ale ma kategorię "$currentCategory".',
        suggestedCategory: 'Używanie świateł i sygnałów dźwiękowych',
      );
    }

    if (_containsAny(questionScopeLower, _towingBreakdownKeywords)) {
      return (
        reason:
            'Pytanie dotyczy awarii / holowania, ale ma kategorię "$currentCategory".',
        suggestedCategory: 'Holowanie i awarie',
      );
    }

    if (questionScopeLower.contains('ostrzega') &&
        explanationLower.contains('znak a-')) {
      return (
        reason:
            'Pytanie dotyczy znaku ostrzegawczego, ale ma kategorię "$currentCategory".',
        suggestedCategory: 'Znaki ostrzegawcze',
      );
    }

    if ((questionScopeLower.contains('zabrania') ||
            questionScopeLower.contains('zakazuje')) &&
        explanationLower.contains('znak b-')) {
      return (
        reason:
            'Pytanie dotyczy znaku zakazu, ale ma kategorię "$currentCategory".',
        suggestedCategory: 'Znaki zakazu',
      );
    }

    return null;
  }

  List<String> _detectLegalHallucinations(String explanation) {
    final reasons = <String>[];
    if (_k4Bus140.hasMatch(explanation)) {
      reasons.add('Błędny limit prędkości: wzmianka o 140 km/h dla autobusu.');
    }
    if (_k4B25Motorcycles.hasMatch(explanation)) {
      reasons.add(
          'Błędna interpretacja B-25: znak B-25 nie zakazuje wyprzedzania motocykli jednośladowych.');
    }
    if (_k4Night60BuiltUp.hasMatch(explanation)) {
      reasons.add(
          'Nieaktualny przepis (sprzed 01.06.2021): limit 60 km/h w nocy (23:00–5:00) w obszarze zabudowanym.');
    }
    if (_k4B33TramExempt.hasMatch(explanation)) {
      reasons.add(
          'Błędna interpretacja B-33: ograniczenie prędkości dotyczy również kierujących tramwajami.');
    }
    if (_k4FalseBac05.hasMatch(explanation)) {
      reasons.add(
          'Błędny limit alkoholu: w Polsce dopuszczalne stężenie wynosi poniżej 0,2 promila, a nie 0,5.');
    }
    return reasons;
  }

  static bool _containsAny(String haystack, List<String> needles) {
    for (final needle in needles) {
      if (haystack.contains(needle)) return true;
    }
    return false;
  }

  static List<List<dynamic>> _parseCsv(String input) {
    final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    const converter = CsvToListConverter(
      fieldDelimiter: ';',
      eol: '\n',
      shouldParseNumbers: false,
    );
    return converter.convert(normalized);
  }

  static bool _isHeaderRow(List<dynamic> row) {
    if (row.isEmpty) return false;
    final first = row[0].toString().trim().toLowerCase();
    return first == 'lp.' || first == 'lp';
  }

  static bool _hasEmbeddedNewline(List<dynamic> row) {
    for (final cell in row) {
      if (cell != null && cell.toString().contains('\n')) {
        return true;
      }
    }
    return false;
  }

  static String _stripSurroundingQuotes(String input) {
    final trimmed = input.trim();
    if (trimmed.length >= 2 &&
        trimmed.startsWith('"') &&
        trimmed.endsWith('"')) {
      return trimmed.substring(1, trimmed.length - 1).trim();
    }
    return trimmed;
  }
}

class _ParsedRow {
  final int rowNumber;
  final int lp;
  final int id;
  final String questionPl;
  final String answerAPl;
  final String answerBPl;
  final String answerCPl;
  final String correctAnswer;
  final String questionEn;
  final String answerAEn;
  final String answerBEn;
  final String answerCEn;
  final String questionDe;
  final String answerADe;
  final String answerBDe;
  final String answerCDe;
  final String questionUk;
  final String answerAUk;
  final String answerBUk;
  final String answerCUk;
  final String thematicCategory;
  final String explanationPl;

  const _ParsedRow({
    required this.rowNumber,
    required this.lp,
    required this.id,
    required this.questionPl,
    required this.answerAPl,
    required this.answerBPl,
    required this.answerCPl,
    required this.correctAnswer,
    required this.questionEn,
    required this.answerAEn,
    required this.answerBEn,
    required this.answerCEn,
    required this.questionDe,
    required this.answerADe,
    required this.answerBDe,
    required this.answerCDe,
    required this.questionUk,
    required this.answerAUk,
    required this.answerBUk,
    required this.answerCUk,
    required this.thematicCategory,
    required this.explanationPl,
  });

  factory _ParsedRow.fromRaw(List<dynamic> row, {required int rowNumber}) {
    String cell(int idx) =>
        idx < row.length && row[idx] != null ? row[idx].toString().trim() : '';

    return _ParsedRow(
      rowNumber: rowNumber,
      lp: int.tryParse(cell(0)) ?? 0,
      id: int.tryParse(cell(1)) ?? 0,
      questionPl: cell(2),
      answerAPl: cell(3),
      answerBPl: cell(4),
      answerCPl: cell(5),
      correctAnswer: cell(6),
      questionEn: cell(13),
      answerAEn: cell(14),
      answerBEn: cell(15),
      answerCEn: cell(16),
      questionDe: cell(17),
      answerADe: cell(18),
      answerBDe: cell(19),
      answerCDe: cell(20),
      questionUk: cell(21),
      answerAUk: cell(22),
      answerBUk: cell(23),
      answerCUk: cell(24),
      thematicCategory: cell(26),
      explanationPl: cell(27),
    );
  }

  List<String> diffAgainst(_ParsedRow other) {
    final diffs = <String>[];
    if (questionPl != other.questionPl) diffs.add('Pytanie');
    if (correctAnswer != other.correctAnswer) diffs.add('Poprawna odp');
    if (thematicCategory != other.thematicCategory) diffs.add('Kategoria');
    if (explanationPl != other.explanationPl) diffs.add('Podpowiedz');
    return diffs;
  }
}

void main(List<String> args) {
  final outputJsonPath = args.isNotEmpty
      ? args.first
      : 'build/audit_reports/questions_integrity_report.json';
  final outputMdPath = outputJsonPath.endsWith('.json')
      ? '${outputJsonPath.substring(0, outputJsonPath.length - 5)}.md'
      : '$outputJsonPath.md';

  final scanner = QuestionsLegalIntegrityScanner();
  final report = scanner.scanFiles();

  final outDir = File(outputJsonPath).parent;
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  const encoder = JsonEncoder.withIndent('  ');
  File(outputJsonPath).writeAsStringSync(encoder.convert(report.toJson()));
  File(outputMdPath).writeAsStringSync(report.toMarkdown());

  stdout.writeln('=== AUDYT INTEGRALNOŚCI BAZY PYTAŃ WORD ===');
  stdout.writeln('Pytania DANE1.csv: ${report.totalMainQuestions}');
  stdout.writeln('Wiersze 1..22.csv: ${report.totalGroupedRows}');
  stdout.writeln('Łącznie znalezisk: ${report.totalFindings}');
  for (final cat in AuditErrorCategory.values) {
    stdout.writeln(
        '  ${cat.code} (${cat.label}): ${report.countsByCategory[cat.code] ?? 0}');
  }
  stdout.writeln(
      '  K6 braki wg języka -> ENG: ${report.missingTranslationsByLang['ENG']}, '
      'DE: ${report.missingTranslationsByLang['DE']}, '
      'UA: ${report.missingTranslationsByLang['UA']}');
  stdout.writeln('Raport JSON zapisany: $outputJsonPath');
  stdout.writeln('Raport MD zapisany:   $outputMdPath');
  stdout.writeln(
      'Krytyczne ID do naprawy (K1-K5, K7) [${report.criticalRepairIds.length}]: '
      '${report.criticalRepairIds.join(', ')}');
}
