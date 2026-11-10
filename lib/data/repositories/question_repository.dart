import 'dart:isolate';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  /// Czy baza CSV została już wczytana i sparsowana do pamięci RAM.
  bool get isInitialized => _isInitialized;

  /// Liczba unikalnych pytań w cache'u.
  int get totalQuestionsCount => _questionsById.length;

  /// Niemodyfikowalna mapa wszystkich pytań indeksowana po `id`.
  Map<int, QuestionModel> get questionsById => _questionsById;

  /// Niemodyfikowalna lista pytań w kolejności wierszy z `assets/DANE1.csv`.
  List<QuestionModel> get allQuestions => _questionsByRowOrder;

  /// Jednorazowo ładuje i parsuje `assets/DANE1.csv` oraz `assets/pogrupowaneBazy/1..22.csv`.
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
    required List<String> thematicCsvs,
  }) async {
    final parsed = await Isolate.run(
      () => _parseDatabaseInIsolate(mainCsv, thematicCsvs),
    );
    _applyParsedDatabase(parsed);
  }

  Future<void> _loadAndParseAssets() async {
    try {
      final mainCsvFuture = rootBundle.loadString(mainCsvAssetPath);
      final thematicCsvFutures = List<Future<String>>.generate(
        thematicCategoryCount,
        (index) => rootBundle.loadString(
          'assets/pogrupowaneBazy/${index + 1}.csv',
        ),
      );

      final loaded = await Future.wait<String>([
        mainCsvFuture,
        ...thematicCsvFutures,
      ]);

      final String mainCsv = loaded.first;
      final List<String> thematicCsvs = loaded.sublist(1);

      final parsed = await Isolate.run(
        () => _parseDatabaseInIsolate(mainCsv, thematicCsvs),
      );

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
    _isInitialized = true;
  }

  /// Zwraca pytanie w czasie O(1) na podstawie jego unikalnego numeru [id].
  QuestionModel? getQuestionById(int id) => _questionsById[id];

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
}

@immutable
class _ParsedQuestionDatabase {
  final Map<int, QuestionModel> questionsById;
  final List<QuestionModel> questionsByRowOrder;
  final Map<String, List<QuestionModel>> questionsByLicense;
  final Map<int, List<QuestionModel>> questionsByCategory;
  final Map<int, Map<String, List<QuestionModel>>>
      questionsByCategoryAndLicense;

  const _ParsedQuestionDatabase({
    required this.questionsById,
    required this.questionsByRowOrder,
    required this.questionsByLicense,
    required this.questionsByCategory,
    required this.questionsByCategoryAndLicense,
  });
}

/// Top-level funkcja uruchamiana w osobnym izolacie przez `Isolate.run`.
_ParsedQuestionDatabase _parseDatabaseInIsolate(
  String mainCsv,
  List<String> thematicCsvs,
) {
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

  final Map<String, List<QuestionModel>> licenseBuckets =
      <String, List<QuestionModel>>{};
  final Set<int> indexedIds = <int>{};

  void indexQuestionLicenses(QuestionModel question) {
    if (!indexedIds.add(question.id)) return;
    for (final license in question.licenseCategories) {
      final key = license.trim().toUpperCase();
      if (key.isEmpty) continue;
      (licenseBuckets[key] ??= <QuestionModel>[]).add(question);
    }
  }

  for (final question in byRowOrder) {
    indexQuestionLicenses(question);
  }
  for (final question in byId.values) {
    indexQuestionLicenses(question);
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
  );
}

bool _isValidQuestionRow(List<dynamic> row) {
  if (row.length < 7) return false;
  final rawId = row[1]?.toString().trim() ?? '';
  return int.tryParse(rawId) != null;
}

