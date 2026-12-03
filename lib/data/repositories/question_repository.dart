import 'dart:isolate';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';

/// Provider udostępniający singleton [QuestionRepository].
final questionRepositoryProvider = Provider<QuestionRepository>(
  (ref) => QuestionRepository.instance,
);

/// Provider asynchronicznie inicjalizujący bazę pytań w pamięci RAM.
final questionRepositoryInitProvider = FutureProvider<QuestionRepository>(
  (ref) async {
    final repository = ref.watch(questionRepositoryProvider);
    await repository.ensureInitialized();
    return repository;
  },
);

/// Repozytorium pytań egzaminacyjnych z jednorazowym parsowaniem CSV w tle
/// (`Isolate.run`) oraz cache'em O(1) w pamięci RAM.
class QuestionRepository {
  static const String mainCsvAssetPath = 'assets/DANE1.csv';
  static const int thematicCategoryCount = 22;
  static const String shortManeuversCategory = 'Manewry na drodze';
  static const String canonicalManeuversCategory =
      'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)';

  /// Kanoniczna lista 22 działów tematycznych (`0..21`) z `assets/DANE1.csv`.
  static const List<String> canonicalThematicCategories = <String>[
    'Znaki ostrzegawcze',
    'Znaki zakazu',
    'Znaki nakazu',
    'Znaki informacyjne',
    'Znaki poziome',
    'Sygnalizacja świetlna',
    'Sygnały dawane przez osoby uprawnione',
    'Pierwszeństwo przejazdu',
    'Prędkość i hamowanie',
    canonicalManeuversCategory,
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

  /// Normalizuje znaki końca linii (`\r\n`, `\r` -> `\n`) przed parsowaniem CSV.
  static String normalizeCsvLineEndings(String input) =>
      input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

  /// Normalizuje wariantową nazwę działu tematycznego z kolumny 26 pliku CSV.
  static String normalizeThematicCategory(String category) {
    final trimmed = category.trim();
    if (trimmed == shortManeuversCategory) {
      return canonicalManeuversCategory;
    }
    return trimmed;
  }

  /// Parsuje zawartość CSV po normalizacji końców linii z użyciem `;` oraz `eol: '\n'`.
  static List<List<dynamic>> parseCsvRows(String input) {
    final normalized = normalizeCsvLineEndings(input);
    const converter = CsvToListConverter(
      fieldDelimiter: ';',
      eol: '\n',
      shouldParseNumbers: false,
    );
    return converter.convert(normalized);
  }

  /// Buduje [QuestionModel] z wiersza CSV wraz z normalizacją nazwy działu tematycznego.
  static QuestionModel buildNormalizedQuestion(List<dynamic> row) {
    final raw = QuestionModel.fromCsvRow(row);
    final normalizedCategory = normalizeThematicCategory(raw.thematicCategory);
    if (normalizedCategory == raw.thematicCategory) {
      return raw;
    }
    return raw.copyWith(thematicCategory: normalizedCategory);
  }

  /// Singleton instancji repozytorium.
  static final QuestionRepository instance = QuestionRepository._internal();

  factory QuestionRepository() => instance;

  QuestionRepository._internal();

  /// Dodatkowy konstruktor do izolowanych testów jednostkowych.
  @visibleForTesting
  QuestionRepository.detached();

  Future<void>? _initFuture;
  bool _isInitialized = false;

  Map<int, QuestionModel> _questionsById = const <int, QuestionModel>{};
  List<QuestionModel> _questionsByRowOrder = const <QuestionModel>[];
  Map<String, List<QuestionModel>> _questionsByLicense =
      const <String, List<QuestionModel>>{};
  Map<int, List<QuestionModel>> _questionsByCategory =
      const <int, List<QuestionModel>>{};
  Map<int, Map<String, List<QuestionModel>>> _questionsByCategoryAndLicense =
      const <int, Map<String, List<QuestionModel>>>{};
  Map<int, String> _searchBlobsById = const <int, String>{};
  Map<String, List<QuestionModel>> _questionsBySignCode =
      const <String, List<QuestionModel>>{};
  Map<String, List<QuestionModel>> _invertedTokenIndex =
      const <String, List<QuestionModel>>{};

  /// Czy baza CSV została już wczytana i sparsowana do pamięci RAM.
  bool get isInitialized => _isInitialized;

  /// Liczba unikalnych pytań w cache'u.
  int get totalQuestionsCount => _questionsById.length;

  /// Niemodyfikowalna mapa wszystkich pytań indeksowana po `id`.
  Map<int, QuestionModel> get questionsById => _questionsById;

  /// Niemodyfikowalna lista pytań w kolejności wierszy z `assets/DANE1.csv`.
  List<QuestionModel> get allQuestions => _questionsByRowOrder;

  /// Jednorazowo ładuje i parsuje `assets/DANE1.csv` wraz z grupowaniem 22 działów.
  /// Wielokrotne równoległe wywołania współdzielą to samo `Future`.
  Future<void> ensureInitialized() {
    if (_isInitialized) {
      return Future<void>.value();
    }
    return _initFuture ??= _loadAndParseAssets();
  }

  /// Wersja inicjalizacji przyjmująca surowe stringi CSV (przydatna w testach).
  @visibleForTesting
  Future<void> initializeFromCsvStrings({
    required String mainCsv,
    List<String>? thematicCsvs,
    @visibleForTesting bool? simulateWeb,
  }) async {
    final parsed = await _runParseDatabase(
      mainCsv,
      thematicCsvs: thematicCsvs,
      simulateWeb: simulateWeb,
    );
    _applyParsedDatabase(parsed);
  }

  Future<_ParsedQuestionDatabase> _runParseDatabase(
    String mainCsv, {
    List<String>? thematicCsvs,
    bool? simulateWeb,
  }) async {
    final bool runOnMainThread = simulateWeb ?? kIsWeb;
    if (runOnMainThread) {
      // Na Flutter Web Isolate.run rzuca UnsupportedError; oddanie sterowania
      // pętli zdarzeń utrzymuje płynność animacji loadera CSS przed parsowaniem.
      await Future<void>.delayed(Duration.zero);
      return _parseDatabaseInIsolate(mainCsv, thematicCsvs);
    }
    return Isolate.run(() => _parseDatabaseInIsolate(mainCsv, thematicCsvs));
  }

  Future<void> _loadAndParseAssets() async {
    try {
      final String mainCsv = await rootBundle.loadString(mainCsvAssetPath);
      final parsed = await _runParseDatabase(mainCsv);
      _applyParsedDatabase(parsed);
    } catch (_) {
      _initFuture = null;
      rethrow;
    }
  }

  void _applyParsedDatabase(_ParsedQuestionDatabase parsed) {
    _questionsById = parsed.questionsById;
    _questionsByRowOrder = parsed.questionsByRowOrder;
    _questionsByLicense = parsed.questionsByLicense;
    _questionsByCategory = parsed.questionsByCategory;
    _questionsByCategoryAndLicense = parsed.questionsByCategoryAndLicense;
    _searchBlobsById = parsed.searchBlobsById;
    _questionsBySignCode = parsed.questionsBySignCode;
    _invertedTokenIndex = parsed.invertedTokenIndex;
    _isInitialized = true;
  }

  /// Zwraca pytanie w czasie O(1) na podstawie jego unikalnego numeru [id].
  QuestionModel? getQuestionById(int id) => _questionsById[id];

  /// Zwraca pytanie w czasie O(1) na podstawie oficjalnego numeru pytania
  /// Ministerstwa z kolumny 1 (`Numer pytania`, np. `891`, `6852`).
  QuestionModel? getByOfficialQuestionNumber(int officialNumber) =>
      _questionsById[officialNumber];

  /// Zwraca pytanie w czasie O(1) na podstawie 1-indeksowanego numeru wiersza z `DANE1.csv`.
  QuestionModel? getQuestionByCsvRow(int oneBasedRowIndex) {
    final zeroBasedIndex = oneBasedRowIndex - 1;
    if (zeroBasedIndex < 0 || zeroBasedIndex >= _questionsByRowOrder.length) {
      return null;
    }
    return _questionsByRowOrder[zeroBasedIndex];
  }

  /// Zwraca w czasie O(1) listę pytań dla danej kategorii tematycznej
  /// ([categoryIndex] z zakresu `0..21`, odpowiadającego plikom `1..22.csv`)
  /// oraz kategorii prawa jazdy [licenseCategory] (np. `'B'`).
  List<QuestionModel> getQuestionsForThematicCategory(
    int categoryIndex,
    String licenseCategory,
  ) {
    final normalizedLicense = licenseCategory.trim().toUpperCase();
    return _questionsByCategoryAndLicense[categoryIndex]?[normalizedLicense] ??
        const <QuestionModel>[];
  }

  /// Zwraca w czasie O(1) wszystkie pytania z kategorii tematycznej [categoryIndex] (`0..21`).
  List<QuestionModel> getAllQuestionsForThematicCategory(int categoryIndex) {
    return _questionsByCategory[categoryIndex] ?? const <QuestionModel>[];
  }

  /// Zwraca w czasie O(1) wszystkie pytania przypisane do kategorii prawa jazdy [licenseCategory].
  List<QuestionModel> getAllQuestionsForLicense(String licenseCategory) {
    final normalizedLicense = licenseCategory.trim().toUpperCase();
    return _questionsByLicense[normalizedLicense] ?? const <QuestionModel>[];
  }

  /// Zwraca w czasie O(1) pytania powiązane z kodem znaku drogowego [signCode] (np. `'B-20'`).
  List<QuestionModel> getQuestionsForSignCode(String signCode) {
    final normalized = signCode.trim().toUpperCase();
    if (normalized.isEmpty) return const <QuestionModel>[];
    return _questionsBySignCode[normalized] ?? const <QuestionModel>[];
  }

  /// Błyskawicznie wyszukuje pytania w pamięci RAM (< 5 ms dla 3549 pytań)
  /// po treści w 4 językach (`PL`, `EN`, `DE`, `UK`), odpowiedziach, wyjaśnieniu,
  /// numerze pytania Ministerstwa oraz kodzie znaku drogowego.
  List<QuestionModel> searchQuestions({
    String query = '',
    LicenseCategory? category,
    int? pointsWeight,
    bool? isBasicPart,
    String? signCode,
  }) {
    final String normalizedSign = signCode?.trim().toUpperCase() ?? '';
    final String trimmedQuery = query.trim().toLowerCase();
    final List<String> queryTokens = trimmedQuery.isEmpty
        ? const <String>[]
        : trimmedQuery
            .split(RegExp(r'\s+'))
            .where((t) => t.isNotEmpty)
            .toList(growable: false);

    List<QuestionModel> candidates;
    if (normalizedSign.isNotEmpty) {
      candidates =
          _questionsBySignCode[normalizedSign] ?? const <QuestionModel>[];
      if (candidates.isEmpty) return const <QuestionModel>[];
    } else if (category != null) {
      candidates =
          _questionsByLicense[category.code] ?? const <QuestionModel>[];
      if (candidates.isEmpty) return const <QuestionModel>[];
    } else if (queryTokens.isNotEmpty) {
      List<QuestionModel>? narrowestBucket;
      for (final token in queryTokens) {
        final bucket = _invertedTokenIndex[token];
        if (bucket != null &&
            (narrowestBucket == null ||
                bucket.length < narrowestBucket.length)) {
          narrowestBucket = bucket;
        }
      }
      candidates = narrowestBucket ?? _questionsByRowOrder;
    } else {
      candidates = _questionsByRowOrder;
    }

    final bool hasCategoryFilterToVerify =
        category != null && normalizedSign.isNotEmpty;
    if (!hasCategoryFilterToVerify &&
        pointsWeight == null &&
        isBasicPart == null &&
        queryTokens.isEmpty) {
      return candidates;
    }

    final String? requiredCategoryCode =
        hasCategoryFilterToVerify ? category.code : null;
    final List<QuestionModel> results = <QuestionModel>[];

    for (final question in candidates) {
      if (requiredCategoryCode != null &&
          !question.licenseCategories
              .any((c) => c.trim().toUpperCase() == requiredCategoryCode)) {
        continue;
      }
      if (pointsWeight != null && question.points != pointsWeight) {
        continue;
      }
      if (isBasicPart != null && question.isYesNo != isBasicPart) {
        continue;
      }
      if (queryTokens.isNotEmpty) {
        final String blob = _searchBlobsById[question.id] ?? '';
        bool matchesAllTokens = true;
        for (final token in queryTokens) {
          if (!blob.contains(token)) {
            matchesAllTokens = false;
            break;
          }
        }
        if (!matchesAllTokens) continue;
      }
      results.add(question);
    }

    return List<QuestionModel>.unmodifiable(results);
  }
}

@immutable
class _ParsedQuestionDatabase {
  final Map<int, QuestionModel> questionsById;
  final List<QuestionModel> questionsByRowOrder;
  final Map<String, List<QuestionModel>> questionsByLicense;
  final Map<int, List<QuestionModel>> questionsByCategory;
  final Map<int, Map<String, List<QuestionModel>>>
      questionsByCategoryAndLicense;
  final Map<int, String> searchBlobsById;
  final Map<String, List<QuestionModel>> questionsBySignCode;
  final Map<String, List<QuestionModel>> invertedTokenIndex;

  const _ParsedQuestionDatabase({
    required this.questionsById,
    required this.questionsByRowOrder,
    required this.questionsByLicense,
    required this.questionsByCategory,
    required this.questionsByCategoryAndLicense,
    required this.searchBlobsById,
    required this.questionsBySignCode,
    required this.invertedTokenIndex,
  });
}

final RegExp _signCodeRegex = RegExp(
  r'(?<![A-Za-z0-9])([A-GTPS]|AT|BT)-(\d{1,2}[a-zA-Z]?(?:/\d{1,2}[a-zA-Z]?)?)(?![A-Za-z0-9])',
  caseSensitive: false,
);

final RegExp _tokenSplitRegex = RegExp(r'[^\p{L}\p{N}-]+', unicode: true);

final Map<String, int> _canonicalCategoryIndexByName = <String, int>{
  for (int i = 0; i < QuestionRepository.canonicalThematicCategories.length; i++)
    QuestionRepository.canonicalThematicCategories[i]: i,
};

/// Top-level funkcja uruchamiana w osobnym izolacie przez `Isolate.run`.
_ParsedQuestionDatabase _parseDatabaseInIsolate(
  String mainCsv, [
  List<String>? thematicCsvs,
]) {
  final Map<int, QuestionModel> byId = <int, QuestionModel>{};
  final List<QuestionModel> byRowOrder = <QuestionModel>[];

  final List<List<dynamic>> mainRows = QuestionRepository.parseCsvRows(mainCsv);
  for (int i = 1; i < mainRows.length; i++) {
    final row = mainRows[i];
    if (!_isValidQuestionRow(row)) continue;

    final question = QuestionRepository.buildNormalizedQuestion(row);
    byId[question.id] = question;
    byRowOrder.add(question);
  }

  final Map<int, List<QuestionModel>> byCategory = <int, List<QuestionModel>>{};
  final Map<int, Map<String, List<QuestionModel>>> byCategoryAndLicense =
      <int, Map<String, List<QuestionModel>>>{};

  if (thematicCsvs != null && thematicCsvs.isNotEmpty) {
    for (int categoryIndex = 0;
        categoryIndex < thematicCsvs.length;
        categoryIndex++) {
      final List<List<dynamic>> rows =
          QuestionRepository.parseCsvRows(thematicCsvs[categoryIndex]);

      final List<QuestionModel> categoryQuestions = <QuestionModel>[];
      final Map<String, List<QuestionModel>> licenseBuckets =
          <String, List<QuestionModel>>{};
      final Set<int> seenIdsInCategory = <int>{};

      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];
        if (!_isValidQuestionRow(row)) continue;

        final int id = int.parse(row[1].toString().trim());
        if (!seenIdsInCategory.add(id)) continue;

        final question =
            byId[id] ?? QuestionRepository.buildNormalizedQuestion(row);
        byId.putIfAbsent(id, () => question);
        categoryQuestions.add(question);

        for (final license in question.licenseCategories) {
          final key = license.trim().toUpperCase();
          if (key.isEmpty) continue;
          (licenseBuckets[key] ??= <QuestionModel>[]).add(question);
        }
      }

      byCategory[categoryIndex] =
          List<QuestionModel>.unmodifiable(categoryQuestions);
      byCategoryAndLicense[categoryIndex] =
          Map<String, List<QuestionModel>>.unmodifiable({
        for (final entry in licenseBuckets.entries)
          entry.key: List<QuestionModel>.unmodifiable(entry.value),
      });
    }
  } else {
    final List<List<QuestionModel>> categoryBuckets =
        List<List<QuestionModel>>.generate(
      QuestionRepository.thematicCategoryCount,
      (_) => <QuestionModel>[],
    );
    final List<Map<String, List<QuestionModel>>> categoryLicenseBuckets =
        List<Map<String, List<QuestionModel>>>.generate(
      QuestionRepository.thematicCategoryCount,
      (_) => <String, List<QuestionModel>>{},
    );
    final List<Set<int>> seenIdsPerCategory = List<Set<int>>.generate(
      QuestionRepository.thematicCategoryCount,
      (_) => <int>{},
    );

    for (final QuestionModel question in byRowOrder) {
      final String normalizedCategory =
          QuestionRepository.normalizeThematicCategory(
        question.thematicCategory,
      );
      final int? categoryIndex = _canonicalCategoryIndexByName[normalizedCategory];
      if (categoryIndex == null) continue;
      if (!seenIdsPerCategory[categoryIndex].add(question.id)) continue;

      categoryBuckets[categoryIndex].add(question);
      for (final license in question.licenseCategories) {
        final key = license.trim().toUpperCase();
        if (key.isEmpty) continue;
        (categoryLicenseBuckets[categoryIndex][key] ??= <QuestionModel>[])
            .add(question);
      }
    }

    for (int categoryIndex = 0;
        categoryIndex < QuestionRepository.thematicCategoryCount;
        categoryIndex++) {
      byCategory[categoryIndex] =
          List<QuestionModel>.unmodifiable(categoryBuckets[categoryIndex]);
      byCategoryAndLicense[categoryIndex] =
          Map<String, List<QuestionModel>>.unmodifiable({
        for (final entry in categoryLicenseBuckets[categoryIndex].entries)
          entry.key: List<QuestionModel>.unmodifiable(entry.value),
      });
    }
  }

  final Map<String, List<QuestionModel>> licenseBuckets =
      <String, List<QuestionModel>>{};
  final Map<int, String> searchBlobsById = <int, String>{};
  final Map<String, List<QuestionModel>> signBuckets =
      <String, List<QuestionModel>>{};
  final Map<String, List<QuestionModel>> tokenBuckets =
      <String, List<QuestionModel>>{};
  final Set<int> indexedIds = <int>{};

  void indexQuestion(QuestionModel question) {
    if (!indexedIds.add(question.id)) return;
    for (final license in question.licenseCategories) {
      final key = license.trim().toUpperCase();
      if (key.isEmpty) continue;
      (licenseBuckets[key] ??= <QuestionModel>[]).add(question);
    }

    final String blob = _buildQuestionSearchBlob(question);
    searchBlobsById[question.id] = blob;

    final Set<String> seenTokens = <String>{};
    for (final token in blob.split(_tokenSplitRegex)) {
      if (token.length < 2) continue;
      if (seenTokens.add(token)) {
        (tokenBuckets[token] ??= <QuestionModel>[]).add(question);
      }
    }

    for (final code in _extractSignCodesFromQuestion(question)) {
      (signBuckets[code] ??= <QuestionModel>[]).add(question);
    }
  }

  for (final question in byRowOrder) {
    indexQuestion(question);
  }
  for (final question in byId.values) {
    indexQuestion(question);
  }

  return _ParsedQuestionDatabase(
    questionsById: Map<int, QuestionModel>.unmodifiable(byId),
    questionsByRowOrder: List<QuestionModel>.unmodifiable(byRowOrder),
    questionsByLicense: Map<String, List<QuestionModel>>.unmodifiable({
      for (final entry in licenseBuckets.entries)
        entry.key: List<QuestionModel>.unmodifiable(entry.value),
    }),
    questionsByCategory:
        Map<int, List<QuestionModel>>.unmodifiable(byCategory),
    questionsByCategoryAndLicense:
        Map<int, Map<String, List<QuestionModel>>>.unmodifiable(
      byCategoryAndLicense,
    ),
    searchBlobsById: Map<int, String>.unmodifiable(searchBlobsById),
    questionsBySignCode: Map<String, List<QuestionModel>>.unmodifiable({
      for (final entry in signBuckets.entries)
        entry.key: List<QuestionModel>.unmodifiable(entry.value),
    }),
    invertedTokenIndex: Map<String, List<QuestionModel>>.unmodifiable({
      for (final entry in tokenBuckets.entries)
        entry.key: List<QuestionModel>.unmodifiable(entry.value),
    }),
  );
}

String _buildQuestionSearchBlob(QuestionModel question) {
  final buffer = StringBuffer()
    ..write(question.id)
    ..write(' ')
    ..write(question.lp)
    ..write(' ');

  for (final text in question.questionText.values) {
    if (text.isNotEmpty) {
      buffer
        ..write(text)
        ..write(' ');
    }
  }
  for (final answerList in question.answers.values) {
    for (final answer in answerList) {
      if (answer.isNotEmpty) {
        buffer
          ..write(answer)
          ..write(' ');
      }
    }
  }
  if (question.explanationPl.isNotEmpty) {
    buffer
      ..write(question.explanationPl)
      ..write(' ');
  }
  if (question.thematicCategory.isNotEmpty) {
    buffer.write(question.thematicCategory);
  }

  return buffer.toString().toLowerCase();
}

Set<String> _extractSignCodesFromQuestion(QuestionModel question) {
  final Set<String> codes = <String>{};

  void scan(String text) {
    if (text.isEmpty) return;
    for (final match in _signCodeRegex.allMatches(text)) {
      final raw = match.group(0);
      if (raw != null && raw.isNotEmpty) {
        codes.add(raw.toUpperCase());
      }
    }
  }

  for (final text in question.questionText.values) {
    scan(text);
  }
  for (final answerList in question.answers.values) {
    for (final answer in answerList) {
      scan(answer);
    }
  }
  scan(question.explanationPl);

  return codes;
}

bool _isValidQuestionRow(List<dynamic> row) {
  if (row.length < 7) return false;
  final rawId = row[1]?.toString().trim() ?? '';
  return int.tryParse(rawId) != null;
}

