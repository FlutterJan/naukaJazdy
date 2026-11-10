import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider udostępniający singleton [ProgressRepository].
final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository.instance,
);

/// Provider powiadamiający widoki o konieczności odświeżenia statystyk postępu.
final progressRevisionProvider =
    NotifierProvider<ProgressRevisionNotifier, int>(
  ProgressRevisionNotifier.new,
);

class ProgressRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Provider asynchronicznie inicjalizujący [ProgressRepository].
final progressRepositoryInitProvider = FutureProvider<ProgressRepository>(
  (ref) async {
    final repository = ref.watch(progressRepositoryProvider);
    await repository.ensureInitialized();
    return repository;
  },
);

/// Repozytorium zarządzające postępem nauki, ulubionymi pytaniami oraz
/// ostatnią pozycją w działach tematycznych w oparciu o `SharedPreferences`.
class ProgressRepository {
  static const String _selectedLicenseKey = 'kategoriaIndex';
  static const String _selectedLanguageKey = 'jezykIndex';
  static const String _legacySavedIndicesKey = 'saved_question_indices';
  static const String _legacyFavoriteHintsKey = 'ulubione_podpowiedzi';
  static const String _legacyTaskListKey = 'ListaZadan';
  static const String _migrationDoneKey = 'user_progress_v2_migrated';
  static const int _thematicCategoryCount = 22;

  static String _licenseStorageKey(String licenseCode) =>
      'user_progress_v2_${UserProgressModel.normalizeLicenseCode(licenseCode)}';

  static String lastThematicKey(int licenseIndex) =>
      'last_thematic_cat_lic_$licenseIndex';

  /// Singleton repozytorium postępu.
  static final ProgressRepository instance = ProgressRepository._internal();

  factory ProgressRepository() => instance;

  ProgressRepository._internal();

  /// Izolowana instancja na potrzeby testów jednostkowych.
  @visibleForTesting
  ProgressRepository.detached();

  SharedPreferences? _prefs;
  Future<void>? _initFuture;
  bool _isInitialized = false;

  int _selectedLicenseIndex = 1;
  int _selectedLanguageIndex = 0;

  final Map<String, Map<int, QuestionProgress>> _progressByLicense =
      <String, Map<int, QuestionProgress>>{
    for (final code in UserProgressModel.supportedLicenses)
      code: <int, QuestionProgress>{},
  };
  final Map<String, int> _lastIndices = <String, int>{};
  final Map<int, int> _lastThematicByLicense = <int, int>{};

  bool get isInitialized => _isInitialized;
  int get selectedLicenseIndex => _selectedLicenseIndex;
  String get selectedLicenseCode =>
      UserProgressModel.licenseCodeForIndex(_selectedLicenseIndex);
  int get selectedLanguageIndex => _selectedLanguageIndex;

  /// Zwraca niemodyfikowalny snapshot aktualnego postępu.
  UserProgressModel get currentProgress => UserProgressModel(
        progressByLicense: Map<String, Map<int, QuestionProgress>>.unmodifiable({
          for (final entry in _progressByLicense.entries)
            entry.key: Map<int, QuestionProgress>.unmodifiable(entry.value),
        }),
        lastIndices: Map<String, int>.unmodifiable(_lastIndices),
      );

  /// Jednorazowo ładuje zapisany postęp z `SharedPreferences` oraz migruje
  /// starsze klucze z wersji 1.x bez utraty danych użytkownika.
  Future<void> ensureInitialized({SharedPreferences? prefs}) {
    if (_isInitialized) {
      if (prefs != null && !identical(_prefs, prefs)) {
        return syncFromPrefs(prefs);
      }
      return Future<void>.value();
    }
    return _initFuture ??= _initialize(prefs: prefs);
  }

  /// Synchronizuje stan repozytorium z przekazaną instancją [SharedPreferences].
  Future<void> syncFromPrefs(SharedPreferences prefs) {
    final future = _initialize(prefs: prefs);
    _initFuture = future;
    return future;
  }

  Future<void> _initialize({SharedPreferences? prefs}) async {
    try {
      final targetPrefs = prefs ?? await SharedPreferences.getInstance();
      _prefs = targetPrefs;

      _selectedLicenseIndex = _clampLicenseIndex(
        targetPrefs.getInt(_selectedLicenseKey) ?? 1,
      );
      _selectedLanguageIndex = targetPrefs.getInt(_selectedLanguageKey) ?? 0;

      for (final code in UserProgressModel.supportedLicenses) {
        _progressByLicense[code] = _readLicenseProgressMap(targetPrefs, code);
      }

      _readAllLastIndices(targetPrefs);
      await _migrateLegacyProgressIfNeeded(targetPrefs);

      _isInitialized = true;
    } catch (_) {
      _initFuture = null;
      rethrow;
    }
  }

  int _clampLicenseIndex(int index) {
    if (index < 0 || index >= UserProgressModel.supportedLicenses.length) {
      return 1;
    }
    return index;
  }

  Map<int, QuestionProgress> _readLicenseProgressMap(
    SharedPreferences prefs,
    String licenseCode,
  ) {
    final String? rawJson = prefs.getString(_licenseStorageKey(licenseCode));
    if (rawJson == null || rawJson.isEmpty) {
      return <int, QuestionProgress>{};
    }

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return <int, QuestionProgress>{};
      }
      final result = <int, QuestionProgress>{};
      for (final entry in decoded.entries) {
        final int? id = int.tryParse(entry.key);
        if (id != null && entry.value is Map<String, dynamic>) {
          result[id] = QuestionProgress.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
      return result;
    } catch (_) {
      return <int, QuestionProgress>{};
    }
  }

  void _readAllLastIndices(SharedPreferences prefs) {
    _lastIndices.clear();
    _lastThematicByLicense.clear();
    for (int thematic = 0; thematic < _thematicCategoryCount; thematic++) {
      for (int license = 0;
          license < UserProgressModel.supportedLicenses.length;
          license++) {
        final key = UserProgressModel.lastIndexKey(thematic, license);
        final int? value = prefs.getInt(key);
        if (value != null && value >= 0) {
          _lastIndices[key] = value;
        }
      }
    }
    for (int license = 0;
        license < UserProgressModel.supportedLicenses.length;
        license++) {
      final int? thematic = prefs.getInt(lastThematicKey(license));
      if (thematic != null &&
          thematic >= 0 &&
          thematic < _thematicCategoryCount) {
        _lastThematicByLicense[license] = thematic;
      }
    }
  }

  Future<void> _migrateLegacyProgressIfNeeded(SharedPreferences prefs) async {
    if (prefs.getBool(_migrationDoneKey) ?? false) {
      return;
    }

    // 1. Migracja kluczy pozycji ostatniego pytania z formatu progress_category_${cat}_${lic}.
    for (int thematic = 0; thematic < _thematicCategoryCount; thematic++) {
      for (int license = 0;
          license < UserProgressModel.supportedLicenses.length;
          license++) {
        final targetKey = UserProgressModel.lastIndexKey(thematic, license);
        if (_lastIndices.containsKey(targetKey)) continue;

        final int? legacyPerLicense =
            prefs.getInt('progress_category_${thematic}_$license');
        if (legacyPerLicense != null && legacyPerLicense >= 0) {
          _lastIndices[targetKey] = legacyPerLicense;
          await prefs.setInt(targetKey, legacyPerLicense);
        }
      }
    }

    // 2. Migracja zapisanych ulubionych pytań ze starego save.dart i saved_question_indices.
    final Set<int> legacyFavoriteIds = <int>{};
    final List<String> savedStr =
        prefs.getStringList(_legacySavedIndicesKey) ?? const <String>[];
    for (final item in savedStr) {
      final int? id = int.tryParse(item.trim());
      if (id != null) legacyFavoriteIds.add(id);
    }

    final List<String> legacyTaskIds =
        prefs.getStringList(_legacyTaskListKey) ?? const <String>[];
    for (final rawId in legacyTaskIds) {
      final int? id = int.tryParse(rawId.trim());
      if (id == null) continue;
      final List<String>? row = prefs.getStringList(id.toString());
      if (row == null ||
          row.length < 3 ||
          row[2].trim().toLowerCase() == 'true') {
        legacyFavoriteIds.add(id);
      }
    }

    if (legacyFavoriteIds.isNotEmpty) {
      for (final targetLicense in UserProgressModel.supportedLicenses) {
        final map = _progressByLicense.putIfAbsent(
          targetLicense,
          () => <int, QuestionProgress>{},
        );
        for (final id in legacyFavoriteIds) {
          final existing = map[id] ?? QuestionProgress.unseen(id);
          map[id] = existing.copyWith(isFavorite: true);
        }
        await _persistLicenseProgress(targetLicense);
      }
      await _syncLegacySavedIndices(prefs);
    }

    await prefs.setBool(_migrationDoneKey, true);
  }

  /// Aktualizuje wybrany indeks kategorii prawa jazdy (`0..4`).
  Future<void> setSelectedLicenseIndex(int index) async {
    final clamped = _clampLicenseIndex(index);
    _selectedLicenseIndex = clamped;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setInt(_selectedLicenseKey, clamped);
  }

  /// Aktualizuje wybrany indeks języka (`0..3`).
  Future<void> setSelectedLanguageIndex(int index) async {
    _selectedLanguageIndex = index;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setInt(_selectedLanguageKey, index);
  }

  /// Zwraca niemodyfikowalną mapę postępu dla kategorii [licenseCode].
  Map<int, QuestionProgress> getProgressMapForLicense(String licenseCode) {
    final code = UserProgressModel.normalizeLicenseCode(licenseCode);
    final map = _progressByLicense[code];
    if (map == null || map.isEmpty) {
      return const <int, QuestionProgress>{};
    }
    return Map<int, QuestionProgress>.unmodifiable(map);
  }

  /// Zwraca status konkretnego pytania w danej kategorii prawa jazdy.
  QuestionProgress getQuestionProgress(String licenseCode, int questionId) {
    final code = UserProgressModel.normalizeLicenseCode(licenseCode);
    return _progressByLicense[code]?[questionId] ??
        QuestionProgress.unseen(questionId);
  }

  /// Zapisuje wynik odpowiedzi użytkownika na pytanie dla danej kategorii prawa jazdy
  /// wraz z pełną aktualizacją parametrów SuperMemo SM-2.
  /// Aktualizuje pamięć RAM natychmiast przed asynchronicznym zapisem na dysk.
  Future<void> recordQuestionAnswer({
    required String licenseCode,
    required int questionId,
    required bool isCorrect,
    DateTime? answeredAt,
    int? quality,
  }) async {
    final code = UserProgressModel.normalizeLicenseCode(licenseCode);
    final map =
        _progressByLicense.putIfAbsent(code, () => <int, QuestionProgress>{});
    final existing = map[questionId] ?? QuestionProgress.unseen(questionId);
    final DateTime timestamp = answeredAt ?? DateTime.now();
    final SpacedRepetitionState nextSm2 = existing
        .toSm2State(fallbackNow: timestamp)
        .evaluateAnswer(isCorrect: isCorrect, now: timestamp, quality: quality);

    map[questionId] = existing.copyWith(
      status: isCorrect ? QuestionStatus.correct : QuestionStatus.wrong,
      lastAnsweredAt: timestamp,
      mistakeCount:
          isCorrect ? existing.mistakeCount : existing.mistakeCount + 1,
      repetitions: nextSm2.repetitions,
      easeFactor: nextSm2.easeFactor,
      intervalDays: nextSm2.intervalDays,
      nextReviewDate: nextSm2.nextReviewDate,
      masteryLevel: nextSm2.masteryLevel,
    );

    await _persistLicenseProgress(code);

    final int? points = QuestionRepository.instance.isInitialized
        ? QuestionRepository.instance.getQuestionById(questionId)?.points
        : null;
    await GamificationService.instance.recordQuestionAnswered(
      isCorrect: isCorrect,
      points: points,
      timestamp: timestamp,
      prefs: _prefs,
    );
  }

  /// Ustawia status ulubionego pytania oraz synchronizuje wstecznie
  /// listy `saved_question_indices` i `ulubione_podpowiedzi`.
  Future<void> setFavorite({
    required String licenseCode,
    required int questionId,
    required bool isFavorite,
    String? explanationHint,
    bool updateAllLicensesOnRemove = false,
  }) async {
    final code = UserProgressModel.normalizeLicenseCode(licenseCode);

    if (isFavorite) {
      final map =
          _progressByLicense.putIfAbsent(code, () => <int, QuestionProgress>{});
      final existing = map[questionId] ?? QuestionProgress.unseen(questionId);
      map[questionId] = existing.copyWith(isFavorite: true);
      await _persistLicenseProgress(code);
    } else {
      final targetLicenses = updateAllLicensesOnRemove
          ? _progressByLicense.keys.toList()
          : <String>[code];
      for (final target in targetLicenses) {
        final map = _progressByLicense[target];
        final existing = map?[questionId];
        if (existing != null && existing.isFavorite) {
          map![questionId] = existing.copyWith(isFavorite: false);
          await _persistLicenseProgress(target);
        }
      }
    }

    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await _syncLegacySavedIndices(prefs);

    if (explanationHint != null && explanationHint.isNotEmpty) {
      final hints = List<String>.from(
        prefs.getStringList(_legacyFavoriteHintsKey) ?? const <String>[],
      );
      if (isFavorite) {
        if (!hints.contains(explanationHint)) {
          hints.add(explanationHint);
        }
      } else {
        hints.remove(explanationHint);
      }
      await prefs.setStringList(_legacyFavoriteHintsKey, hints);
    }
  }

  /// Zwraca listę zapisanych podpowiedzi i pigułek wiedzy (`ulubione_podpowiedzi`).
  List<String> getSavedHints() {
    final prefs = _prefs;
    if (prefs == null) return const <String>[];
    return List<String>.unmodifiable(
      (prefs.getStringList(_legacyFavoriteHintsKey) ?? const <String>[])
          .where((item) => item.trim().isNotEmpty),
    );
  }

  /// Usuwa wskazaną podpowiedź z listy `ulubione_podpowiedzi`.
  Future<void> removeSavedHint(String hint) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    final hints = List<String>.from(
      prefs.getStringList(_legacyFavoriteHintsKey) ?? const <String>[],
    );
    if (hints.remove(hint)) {
      await prefs.setStringList(_legacyFavoriteHintsKey, hints);
    }
  }

  /// Sprawdza, czy pytanie jest oznaczone jako ulubione w danej kategorii prawa jazdy.
  bool isQuestionFavorite(int questionId, {required String licenseCode}) {
    final code = UserProgressModel.normalizeLicenseCode(licenseCode);
    return _progressByLicense[code]?[questionId]?.isFavorite ?? false;
  }

  /// Zwraca posortowaną listę ID ulubionych pytań (dla danej kategorii lub globalnie).
  List<int> getFavoriteQuestionIds({String? licenseCode}) {
    final Set<int> ids = <int>{};
    if (licenseCode != null) {
      final code = UserProgressModel.normalizeLicenseCode(licenseCode);
      final map = _progressByLicense[code];
      if (map != null) {
        for (final entry in map.entries) {
          if (entry.value.isFavorite) {
            ids.add(entry.key);
          }
        }
      }
    } else {
      for (final map in _progressByLicense.values) {
        for (final entry in map.entries) {
          if (entry.value.isFavorite) {
            ids.add(entry.key);
          }
        }
      }
    }
    final sorted = ids.toList()..sort();
    return sorted;
  }

  /// Odczytuje zapisany indeks ostatnio przeglądanego pytania w dziale [thematicIndex]
  /// dla kategorii [licenseIndex] pod kluczem `last_index_cat_${thematicIndex}_lic_${licenseIndex}`.
  int getLastQuestionIndex(int thematicIndex, int licenseIndex) {
    final key = UserProgressModel.lastIndexKey(thematicIndex, licenseIndex);
    final cached = _lastIndices[key];
    if (cached != null) return cached;

    final prefs = _prefs;
    if (prefs != null) {
      final fromPrefs = prefs.getInt(key) ??
          prefs.getInt('progress_category_${thematicIndex}_$licenseIndex');
      if (fromPrefs != null && fromPrefs >= 0) {
        _lastIndices[key] = fromPrefs;
        return fromPrefs;
      }
    }
    return 0;
  }

  /// Odczytuje indeks ostatnio otwartego działu tematycznego (`0..21`)
  /// dla danej kategorii prawa jazdy [licenseIndex], lub `null`, jeśli brak zapisu.
  int? getLastThematicCategoryIndex(int licenseIndex) {
    final cached = _lastThematicByLicense[licenseIndex];
    if (cached != null) return cached;

    final fromPrefs = _prefs?.getInt(lastThematicKey(licenseIndex));
    if (fromPrefs != null &&
        fromPrefs >= 0 &&
        fromPrefs < _thematicCategoryCount) {
      _lastThematicByLicense[licenseIndex] = fromPrefs;
      return fromPrefs;
    }
    return null;
  }

  /// Zapisuje indeks ostatnio przeglądanego pytania w dziale [thematicIndex]
  /// dla kategorii [licenseIndex] pod kluczem `last_index_cat_${thematicIndex}_lic_${licenseIndex}`.
  Future<void> saveLastQuestionIndex(
    int thematicIndex,
    int licenseIndex,
    int questionIndex,
  ) async {
    final safeIndex = questionIndex < 0 ? 0 : questionIndex;
    final key = UserProgressModel.lastIndexKey(thematicIndex, licenseIndex);
    _lastIndices[key] = safeIndex;
    final safeThematic =
        thematicIndex.clamp(0, _thematicCategoryCount - 1).toInt();
    _lastThematicByLicense[licenseIndex] = safeThematic;

    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await Future.wait([
      prefs.setInt(key, safeIndex),
      prefs.setInt(lastThematicKey(licenseIndex), safeThematic),
    ]);
  }

  /// Wylicza aktualną passę kolejnych dni nauki (`🔥 X dni`) na podstawie dat
  /// `lastAnsweredAt` ze wszystkich kategorii prawa jazdy.
  int calculateStudyStreakDays({DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final DateTime today =
        DateTime(reference.year, reference.month, reference.day);

    final Set<DateTime> activeDays = <DateTime>{};
    for (final map in _progressByLicense.values) {
      for (final item in map.values) {
        final answeredAt = item.lastAnsweredAt;
        if (answeredAt != null) {
          activeDays.add(
            DateTime(answeredAt.year, answeredAt.month, answeredAt.day),
          );
        }
      }
    }

    if (activeDays.isEmpty) return 0;

    DateTime cursor;
    if (activeDays.contains(today)) {
      cursor = today;
    } else {
      final yesterday = today.subtract(const Duration(days: 1));
      if (activeDays.contains(yesterday)) {
        cursor = yesterday;
      } else {
        return 0;
      }
    }

    int streak = 0;
    while (activeDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Oblicza postęp działu na podstawie faktycznej liczby unikalnych pytań
  /// posiadających status [QuestionStatus.correct] lub [QuestionStatus.wrong].
  int getAnsweredCountForQuestions(
    String licenseCode,
    Iterable<int> questionIds,
  ) {
    final code = UserProgressModel.normalizeLicenseCode(licenseCode);
    final map = _progressByLicense[code];
    if (map == null || map.isEmpty) return 0;

    final Set<int> uniqueAnswered = <int>{};
    for (final id in questionIds) {
      final progress = map[id];
      if (progress != null && progress.isAnswered) {
        uniqueAnswered.add(id);
      }
    }
    return uniqueAnswered.length;
  }

  /// Oblicza liczbę unikalnych pytań z poprawną odpowiedzią w podanym zbiorze ID.
  int getCorrectCountForQuestions(
    String licenseCode,
    Iterable<int> questionIds,
  ) =>
      _countStatusForQuestions(licenseCode, questionIds, QuestionStatus.correct);

  /// Oblicza liczbę unikalnych pytań z błędną odpowiedzią w podanym zbiorze ID.
  int getWrongCountForQuestions(
    String licenseCode,
    Iterable<int> questionIds,
  ) =>
      _countStatusForQuestions(licenseCode, questionIds, QuestionStatus.wrong);

  int _countStatusForQuestions(
    String licenseCode,
    Iterable<int> questionIds,
    QuestionStatus target,
  ) {
    final code = UserProgressModel.normalizeLicenseCode(licenseCode);
    final map = _progressByLicense[code];
    if (map == null || map.isEmpty) return 0;

    final Set<int> uniqueMatching = <int>{};
    for (final id in questionIds) {
      if (map[id]?.status == target) {
        uniqueMatching.add(id);
      }
    }
    return uniqueMatching.length;
  }

  /// Resetuje postęp w dziale tematycznym [thematicIndex] dla kategorii prawa jazdy
  /// [licenseIndex]: zeruje zapisaną pozycję `last_index_cat_...` oraz status odpowiedzi
  /// pytań w tym dziale (zachowując flagę `isFavorite`).
  Future<void> resetCategoryProgress({
    required int thematicIndex,
    required int licenseIndex,
    required Iterable<int> questionIds,
  }) async {
    final code = UserProgressModel.licenseCodeForIndex(licenseIndex);
    final map = _progressByLicense[code];
    bool changedProgressMap = false;

    if (map != null && map.isNotEmpty) {
      for (final id in questionIds) {
        final existing = map[id];
        if (existing == null) continue;
        if (existing.isFavorite) {
          map[id] = existing.copyWith(
            status: QuestionStatus.unseen,
            mistakeCount: 0,
            clearLastAnsweredAt: true,
            repetitions: 0,
            easeFactor: SpacedRepetitionState.initialEaseFactor,
            intervalDays: 0,
            clearNextReviewDate: true,
            masteryLevel: MasteryLevel.newQuestion,
          );
        } else {
          map.remove(id);
        }
        changedProgressMap = true;
      }
    }

    final indexKey = UserProgressModel.lastIndexKey(thematicIndex, licenseIndex);
    _lastIndices[indexKey] = 0;

    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setInt(indexKey, 0);
    if (changedProgressMap) {
      await _persistLicenseProgress(code);
    }
  }

  /// Trwale usuwa wszystkie postępy nauki, ulubione pytania, pozycje działów
  /// oraz zapisane wyniki testów z pamięci RAM i `SharedPreferences`.
  Future<void> clearAllProgress({SharedPreferences? prefs}) async {
    for (final code in UserProgressModel.supportedLicenses) {
      _progressByLicense[code] = <int, QuestionProgress>{};
    }
    _lastIndices.clear();
    _lastThematicByLicense.clear();

    final targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;

    for (final code in UserProgressModel.supportedLicenses) {
      await targetPrefs.remove(_licenseStorageKey(code));
    }
    await targetPrefs.remove(_legacySavedIndicesKey);
    await targetPrefs.remove(_legacyFavoriteHintsKey);
    await targetPrefs.remove(_legacyTaskListKey);
    await targetPrefs.remove(_migrationDoneKey);

    final keysToRemove = targetPrefs.getKeys().where((k) =>
        k.startsWith('last_index_cat_') ||
        k.startsWith('progress_category_') ||
        k.startsWith('last_thematic_cat_lic_') ||
        k.startsWith('test_result_kat_') ||
        k.startsWith('sudden_death_best_streak_kat_')).toList(growable: false);
    for (final key in keysToRemove) {
      await targetPrefs.remove(key);
    }
  }

  Future<void> _persistLicenseProgress(String licenseCode) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;

    final map =
        _progressByLicense[licenseCode] ?? const <int, QuestionProgress>{};
    final encoded = jsonEncode(<String, dynamic>{
      for (final entry in map.entries)
        entry.key.toString(): entry.value.toJson(),
    });
    await prefs.setString(_licenseStorageKey(licenseCode), encoded);
  }

  Future<void> _syncLegacySavedIndices(SharedPreferences prefs) async {
    final allFavs = getFavoriteQuestionIds();
    await prefs.setStringList(
      _legacySavedIndicesKey,
      allFavs.map((id) => id.toString()).toList(),
    );
  }
}
