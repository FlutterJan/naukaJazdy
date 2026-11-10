import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/data/models/exam_attempt_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:nauka_jazdy/data/models/exam_attempt_model.dart';

/// Provider udostępniający singleton [ExamHistoryRepository].
final examHistoryRepositoryProvider = Provider<ExamHistoryRepository>(
  (ref) => ExamHistoryRepository.instance,
);

/// Provider sygnału odświeżenia widoków korzystających z historii egzaminów.
final examHistoryRevisionProvider =
    NotifierProvider<ExamHistoryRevisionNotifier, int>(
  ExamHistoryRevisionNotifier.new,
);

class ExamHistoryRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Repozytorium zapisujące i agregujące historię podejść do egzaminów WORD
/// w `SharedPreferences` bez nadpisywania wcześniejszych wyników.
class ExamHistoryRepository {
  static const String storageKey = 'exam_history_attempts_v1';
  static const int maxStoredAttempts = 500;
  static const int minChartWindow = 10;
  static const int maxChartWindow = 20;

  static final ExamHistoryRepository instance =
      ExamHistoryRepository._internal();

  factory ExamHistoryRepository() => instance;

  ExamHistoryRepository._internal() : _injectedPrefs = null;

  /// Izolowana instancja na potrzeby testów jednostkowych.
  @visibleForTesting
  ExamHistoryRepository.detached({SharedPreferences? prefs})
      : _injectedPrefs = prefs;

  static int _idSequence = 0;

  /// Generuje unikalny identyfikator podejścia nawet przy zapisach w tej samej mikrosekundzie.
  static String generateAttemptId([DateTime? timestamp]) {
    _idSequence++;
    final DateTime ts = timestamp ?? DateTime.now();
    return '${ts.microsecondsSinceEpoch}_$_idSequence';
  }

  final SharedPreferences? _injectedPrefs;
  SharedPreferences? _loadedPrefs;
  String? _lastRawJson;
  bool _isInitialized = false;
  final List<ExamAttempt> _chronologicalAttempts = <ExamAttempt>[];

  bool get isInitialized => _isInitialized;

  @visibleForTesting
  void resetCache() {
    _loadedPrefs = null;
    _lastRawJson = null;
    _isInitialized = false;
    _chronologicalAttempts.clear();
  }

  /// Synchronizuje stan pamięci RAM z przekazanym obiektem [SharedPreferences].
  void syncFromPrefs(SharedPreferences prefs) {
    final String? rawJson = prefs.getString(storageKey);
    if (_isInitialized &&
        identical(_loadedPrefs, prefs) &&
        _lastRawJson == rawJson) {
      return;
    }

    _loadedPrefs = prefs;
    _lastRawJson = rawJson;
    _chronologicalAttempts
      ..clear()
      ..addAll(_decodeAttempts(rawJson));
    _isInitialized = true;
  }

  /// Zapewnia wczytanie historii egzaminów z `SharedPreferences`.
  Future<void> ensureInitialized({SharedPreferences? prefs}) async {
    final SharedPreferences targetPrefs =
        prefs ?? _injectedPrefs ?? await SharedPreferences.getInstance();
    syncFromPrefs(targetPrefs);
  }

  /// Zwraca listę podejść (domyślnie od najnowszego) opcjonalnie przefiltrowaną po kategorii.
  List<ExamAttempt> getAttempts({
    String? licenseCategory,
    bool newestFirst = true,
  }) {
    final String? normalizedCode = licenseCategory != null
        ? UserProgressModel.normalizeLicenseCode(licenseCategory)
        : null;

    final Iterable<ExamAttempt> source = newestFirst
        ? _chronologicalAttempts.reversed
        : _chronologicalAttempts;

    if (normalizedCode == null) {
      return List<ExamAttempt>.unmodifiable(source);
    }

    return List<ExamAttempt>.unmodifiable(
      source.where((item) => item.licenseCategory == normalizedCode),
    );
  }

  /// Wczytuje z `SharedPreferences` i zwraca listę podejść.
  Future<List<ExamAttempt>> loadAttempts({
    SharedPreferences? prefs,
    String? licenseCategory,
    bool newestFirst = true,
  }) async {
    await ensureInitialized(prefs: prefs);
    return getAttempts(
      licenseCategory: licenseCategory,
      newestFirst: newestFirst,
    );
  }

  /// Zapisuje gotowy obiekt [ExamAttempt], zachowując pełną historię podejść.
  Future<void> saveAttempt(
    ExamAttempt attempt, {
    SharedPreferences? prefs,
  }) async {
    await ensureInitialized(prefs: prefs);

    final int existingIndex =
        _chronologicalAttempts.indexWhere((item) => item.id == attempt.id);
    if (existingIndex >= 0) {
      _chronologicalAttempts[existingIndex] = attempt;
      _sortChronological(_chronologicalAttempts);
    } else if (_chronologicalAttempts.isEmpty ||
        !attempt.date.isBefore(_chronologicalAttempts.last.date)) {
      _chronologicalAttempts.add(attempt);
    } else {
      _chronologicalAttempts.add(attempt);
      _sortChronological(_chronologicalAttempts);
    }

    if (_chronologicalAttempts.length > maxStoredAttempts) {
      final int excess = _chronologicalAttempts.length - maxStoredAttempts;
      _chronologicalAttempts.removeRange(0, excess);
    }

    await _persist();
  }

  /// Tworzy i zapisuje nowe podejście do egzaminu WORD.
  Future<ExamAttempt> recordAttempt({
    String? id,
    DateTime? date,
    required String licenseCategory,
    required int score,
    int maxPoints = WordExamGenerator.maxPoints,
    bool? passed,
    required int durationSeconds,
    List<int> wrongQuestionIds = const <int>[],
    int? testIndex,
    ExamSimulationMode? examMode,
    SharedPreferences? prefs,
  }) async {
    final DateTime resolvedDate = date ?? DateTime.now();
    final attempt = ExamAttempt(
      id: (id != null && id.trim().isNotEmpty)
          ? id.trim()
          : generateAttemptId(resolvedDate),
      date: resolvedDate,
      licenseCategory: licenseCategory,
      score: score,
      maxPoints: maxPoints,
      passed: passed,
      durationSeconds: durationSeconds,
      wrongQuestionIds: wrongQuestionIds,
      testIndex: testIndex,
      examMode: examMode,
    );
    await saveAttempt(attempt, prefs: prefs);
    return attempt;
  }

  /// Usuwa pojedyncze podejście po jego [attemptId].
  Future<bool> deleteAttempt(
    String attemptId, {
    SharedPreferences? prefs,
  }) async {
    await ensureInitialized(prefs: prefs);
    final int before = _chronologicalAttempts.length;
    _chronologicalAttempts.removeWhere((item) => item.id == attemptId);
    if (_chronologicalAttempts.length == before) {
      return false;
    }
    await _persist();
    return true;
  }

  /// Czyści historię egzaminów (całą lub dla wskazanej kategorii prawa jazdy).
  Future<void> clearHistory({
    String? licenseCategory,
    SharedPreferences? prefs,
  }) async {
    await ensureInitialized(prefs: prefs);
    if (licenseCategory == null) {
      _chronologicalAttempts.clear();
    } else {
      final code = UserProgressModel.normalizeLicenseCode(licenseCategory);
      _chronologicalAttempts.removeWhere((item) => item.licenseCategory == code);
    }
    await _persist();
  }

  /// Oblicza kluczowe metryki (średnia z ost. 5, Pass Rate %, rekord punktowy i czasowy)
  /// oraz serię ostatnich `10–20` wyników do wykresu liniowego.
  ExamHistoryMetrics computeMetrics({
    String? licenseCategory,
    int chartLimit = maxChartWindow,
  }) {
    final chronological = getAttempts(
      licenseCategory: licenseCategory,
      newestFirst: false,
    );
    return ExamHistoryMetrics.fromChronologicalAttempts(
      chronological,
      chartLimit: chartLimit,
    );
  }

  Future<void> _persist() async {
    final SharedPreferences targetPrefs =
        _loadedPrefs ?? _injectedPrefs ?? await SharedPreferences.getInstance();
    _loadedPrefs = targetPrefs;
    final String encoded = jsonEncode(
      _chronologicalAttempts.map((item) => item.toJson()).toList(growable: false),
    );
    _lastRawJson = encoded;
    await targetPrefs.setString(storageKey, encoded);
  }

  static List<ExamAttempt> _decodeAttempts(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) {
      return const <ExamAttempt>[];
    }
    try {
      final dynamic decoded = jsonDecode(rawJson);
      if (decoded is! List) return const <ExamAttempt>[];
      final List<ExamAttempt> parsed = <ExamAttempt>[];
      for (final item in decoded) {
        final attempt = ExamAttempt.tryFromJson(item);
        if (attempt != null) {
          parsed.add(attempt);
        }
      }
      _sortChronological(parsed);
      return parsed;
    } catch (_) {
      return const <ExamAttempt>[];
    }
  }

  static void _sortChronological(List<ExamAttempt> items) {
    if (items.length <= 1) return;
    final indexed = items.asMap().entries.toList(growable: false);
    indexed.sort((a, b) {
      final int dateCmp = a.value.date.compareTo(b.value.date);
      if (dateCmp != 0) return dateCmp;
      return a.key.compareTo(b.key);
    });
    for (int i = 0; i < indexed.length; i++) {
      items[i] = indexed[i].value;
    }
  }
}

/// Wspólny zapis i odczyt statystyk dodatkowych formatów egzaminacyjnych
/// (Szybki Sprint 10/25 oraz Nagła Śmierć) w `SharedPreferences`.
abstract final class ExamFormatStatsStore {
  static String sprintLastResultKey(int licenseIndex) =>
      'sprint_last_result_kat_$licenseIndex';

  static String suddenDeathBestStreakKey(int licenseIndex) =>
      'sudden_death_best_streak_kat_$licenseIndex';

  static String suddenDeathLastStreakKey(int licenseIndex) =>
      'sudden_death_last_streak_kat_$licenseIndex';

  static ({int score, int maxPoints, bool passed})? readSprintLastResult(
    SharedPreferences prefs,
    int licenseIndex,
  ) {
    final String? raw = prefs.getString(sprintLastResultKey(licenseIndex));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final int score = (decoded['score'] as num?)?.toInt() ?? 0;
      final int maxPoints = (decoded['maxPoints'] as num?)?.toInt() ??
          WordExamGenerator.sprintMaxPoints;
      final bool passed = decoded['passed'] is bool
          ? decoded['passed'] as bool
          : WordExamGenerator.isSprintPassingScore(score);
      return (score: score, maxPoints: maxPoints, passed: passed);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveSprintLastResult(
    SharedPreferences prefs, {
    required int licenseIndex,
    required int score,
    int maxPoints = WordExamGenerator.sprintMaxPoints,
  }) async {
    final bool passed = WordExamGenerator.isPercentagePassing(
      score: score,
      maxPoints: maxPoints,
    );
    await prefs.setString(
      sprintLastResultKey(licenseIndex),
      jsonEncode(<String, dynamic>{
        'score': score,
        'maxPoints': maxPoints,
        'passed': passed,
      }),
    );
  }

  static int readSuddenDeathBestStreak(
    SharedPreferences prefs,
    int licenseIndex,
  ) {
    final int val = prefs.getInt(suddenDeathBestStreakKey(licenseIndex)) ?? 0;
    return val < 0 ? 0 : val;
  }

  static int? readSuddenDeathLastStreak(
    SharedPreferences prefs,
    int licenseIndex,
  ) {
    return prefs.getInt(suddenDeathLastStreakKey(licenseIndex));
  }

  static Future<({int bestStreak, bool isNewRecord})> saveSuddenDeathStreak(
    SharedPreferences prefs, {
    required int licenseIndex,
    required int streak,
    int? initialBestBaseline,
  }) async {
    final int safeStreak = streak < 0 ? 0 : streak;
    final int prevBest = readSuddenDeathBestStreak(prefs, licenseIndex);
    final int baseline = initialBestBaseline ?? prevBest;
    final int nextBest = safeStreak > prevBest ? safeStreak : prevBest;
    final bool isNewRecord = safeStreak > baseline && safeStreak > 0;

    await Future.wait([
      prefs.setInt(suddenDeathBestStreakKey(licenseIndex), nextBest),
      prefs.setInt(suddenDeathLastStreakKey(licenseIndex), safeStreak),
    ]);

    return (bestStreak: nextBest, isNewRecord: isNewRecord);
  }
}
