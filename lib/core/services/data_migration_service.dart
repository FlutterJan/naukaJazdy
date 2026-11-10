import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider udostępniający singleton [DataMigrationService].
final dataMigrationServiceProvider = Provider<DataMigrationService>(
  (ref) => DataMigrationService.instance,
);

/// Podsumowanie jednorazowej migracji danych z wersji 1.0 do schematu 2.0.
@immutable
class DataMigrationResult {
  final bool didMigrate;
  final int? previousSchemaVersion;
  final int currentSchemaVersion;
  final int migratedFavoriteCount;
  final int migratedExamCount;
  final bool markedOnboardingCompleted;
  final LicenseCategory? migratedLicenseCategory;
  final AppLanguage? migratedLanguage;

  const DataMigrationResult({
    required this.didMigrate,
    required this.previousSchemaVersion,
    required this.currentSchemaVersion,
    this.migratedFavoriteCount = 0,
    this.migratedExamCount = 0,
    this.markedOnboardingCompleted = false,
    this.migratedLicenseCategory,
    this.migratedLanguage,
  });
}

/// Serwis odpowiedzialny za jednorazową, bezstratną migrację danych użytkowników
/// z wersji 1.0 (`SharedPreferences`) do architektury 2.0 (`AppSettingsNotifier`,
/// `ProgressRepository`, `ExamHistoryRepository`).
class DataMigrationService {
  static const String schemaVersionKey = 'schema_version';
  static const int currentSchemaVersion = 2;

  static const String legacySavedIndicesKey = 'saved_question_indices';
  static const String legacyTaskListKey = 'ListaZadan';
  static const String legacyFavoriteHintsKey = 'ulubione_podpowiedzi';
  static const String legacyTestResultPrefix = 'test_result_kat_';
  static const String legacyAnsweredCountPrefix = 'answered_count_category_';
  static const String legacyCategoryProgressPrefix = 'progress_category_';

  static final RegExp _testResultKeyPattern = RegExp(
    r'^test_result_kat_(\d+)_index_(-?\d+)$',
  );
  static final RegExp _answeredCountKeyPattern = RegExp(
    r'^answered_count_category_(\d+)(?:_(\d+))?$',
  );
  static final RegExp _categoryProgressKeyPattern = RegExp(
    r'^progress_category_(\d+)_(\d+)$',
  );

  static final DataMigrationService instance = DataMigrationService._internal();

  factory DataMigrationService() => instance;

  DataMigrationService._internal();

  @visibleForTesting
  DataMigrationService.detached();

  /// Sprawdza `schema_version` i w razie potrzeby jednorazowo migruje dane 1.0 -> 2.0.
  Future<DataMigrationResult> migrateIfNeeded({
    SharedPreferences? prefs,
    AppSettingsNotifier? settingsNotifier,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DateTime Function()? nowProvider,
  }) async {
    final SharedPreferences targetPrefs =
        prefs ?? await SharedPreferences.getInstance();
    final int? previousVersion = targetPrefs.getInt(schemaVersionKey);

    if (previousVersion != null && previousVersion >= currentSchemaVersion) {
      return DataMigrationResult(
        didMigrate: false,
        previousSchemaVersion: previousVersion,
        currentSchemaVersion: previousVersion,
      );
    }

    final bool hasLegacyKeys = _hasLegacyV1Keys(targetPrefs);
    if (previousVersion == null && !hasLegacyKeys) {
      // Świeża instalacja wersji 2.0 — zapisujemy wersję schematu bez omijania onboardingu.
      await targetPrefs.setInt(schemaVersionKey, currentSchemaVersion);
      return const DataMigrationResult(
        didMigrate: false,
        previousSchemaVersion: null,
        currentSchemaVersion: currentSchemaVersion,
      );
    }

    final ProgressRepository progressRepo =
        progressRepository ?? ProgressRepository.instance;
    final ExamHistoryRepository historyRepo =
        examHistoryRepository ?? ExamHistoryRepository.instance;
    final DateTime baseTimestamp = nowProvider?.call() ?? DateTime.now();

    // 1. Migracja kategorii prawa jazdy i języka interfejsu do AppSettingsNotifier / SharedPreferences.
    LicenseCategory? migratedLicense;
    final int? rawLicenseIndex = _readIntValue(
      targetPrefs,
      AppSettingsNotifier.keyLicenseIndex,
    );
    if (rawLicenseIndex != null) {
      migratedLicense = LicenseCategory.fromIndex(rawLicenseIndex);
      await targetPrefs.setInt(
        AppSettingsNotifier.keyLicenseIndex,
        migratedLicense.legacyIndex,
      );
    }

    AppLanguage? migratedLanguage;
    final int? rawLanguageIndex = _readIntValue(
      targetPrefs,
      AppSettingsNotifier.keyLanguageIndex,
    );
    if (rawLanguageIndex != null) {
      migratedLanguage = AppLanguage.fromIndex(rawLanguageIndex);
      await targetPrefs.setInt(
        AppSettingsNotifier.keyLanguageIndex,
        migratedLanguage.legacyIndex,
      );
      T.syncFromLanguage(migratedLanguage);
    }

    // 2. Migracja ulubionych pytań, podpowiedzi oraz pozycji nauki do ProgressRepository.
    await progressRepo.syncFromPrefs(targetPrefs);

    if (migratedLicense != null) {
      await progressRepo.setSelectedLicenseIndex(migratedLicense.legacyIndex);
    }
    if (migratedLanguage != null) {
      await progressRepo.setSelectedLanguageIndex(migratedLanguage.legacyIndex);
    }

    final _LegacyFavoritesParseResult parsedFavorites =
        _extractLegacyFavorites(targetPrefs);

    final int activeLicenseIndex =
        migratedLicense?.legacyIndex ?? progressRepo.selectedLicenseIndex;
    final String activeLicenseCode =
        UserProgressModel.licenseCodeForIndex(activeLicenseIndex);

    int migratedFavoriteCount = 0;
    for (final int questionId in parsedFavorites.favoriteIds) {
      final bool wasAlreadyFavorite = progressRepo.isQuestionFavorite(
        questionId,
        licenseCode: activeLicenseCode,
      );
      for (final String code in UserProgressModel.supportedLicenses) {
        if (!progressRepo.isQuestionFavorite(questionId, licenseCode: code)) {
          await progressRepo.setFavorite(
            licenseCode: code,
            questionId: questionId,
            isFavorite: true,
          );
        }
      }
      if (!wasAlreadyFavorite) {
        migratedFavoriteCount++;
      }
    }

    await _normalizeLegacyHints(targetPrefs);

    // Migracja postępów w działach (answered_count_category_* oraz progress_category_*).
    bool hasSolvedAtLeastOneQuestion =
        parsedFavorites.hasAnsweredQuestionsInTaskRows ||
            progressRepo.currentProgress.progressByLicense.values.any(
              (map) => map.values.any((entry) => entry.isAnswered),
            );

    if (await _migrateCategoryCountersAndPositions(
      targetPrefs,
      progressRepo: progressRepo,
      defaultLicenseIndex: activeLicenseIndex,
    )) {
      hasSolvedAtLeastOneQuestion = true;
    }

    // 3. Migracja wyników testów `test_result_kat_{k}_index_{i}` do ExamHistoryRepository.
    historyRepo.syncFromPrefs(targetPrefs);
    final int migratedExamCount = await _migrateLegacyExamResults(
      targetPrefs,
      historyRepo: historyRepo,
      baseTimestamp: baseTimestamp,
    );
    if (migratedExamCount > 0 || historyRepo.getAttempts().isNotEmpty) {
      hasSolvedAtLeastOneQuestion = true;
    }

    // 4. Zachowanie płynnego przejścia bez ponownego onboardingu dla aktywnych użytkowników 1.0.
    bool markedOnboarding = false;
    final bool alreadyOnboarded =
        targetPrefs.getBool(AppSettingsNotifier.keyOnboardingCompleted) ??
            false;
    if (!alreadyOnboarded && hasSolvedAtLeastOneQuestion) {
      await targetPrefs.setBool(
        AppSettingsNotifier.keyOnboardingCompleted,
        true,
      );
      markedOnboarding = true;
    }

    if (settingsNotifier != null) {
      await settingsNotifier.reloadFromPrefs(targetPrefs);
    }

    await targetPrefs.setInt(schemaVersionKey, currentSchemaVersion);

    return DataMigrationResult(
      didMigrate: true,
      previousSchemaVersion: previousVersion,
      currentSchemaVersion: currentSchemaVersion,
      migratedFavoriteCount: migratedFavoriteCount,
      migratedExamCount: migratedExamCount,
      markedOnboardingCompleted: markedOnboarding,
      migratedLicenseCategory: migratedLicense,
      migratedLanguage: migratedLanguage,
    );
  }

  bool _hasLegacyV1Keys(SharedPreferences prefs) {
    for (final String key in prefs.getKeys()) {
      if (key == AppSettingsNotifier.keyLicenseIndex ||
          key == AppSettingsNotifier.keyLanguageIndex ||
          key == legacySavedIndicesKey ||
          key == legacyTaskListKey ||
          key == legacyFavoriteHintsKey ||
          key.startsWith(legacyTestResultPrefix) ||
          key.startsWith(legacyAnsweredCountPrefix) ||
          key.startsWith(legacyCategoryProgressPrefix)) {
        return true;
      }
    }
    return false;
  }

  int? _readIntValue(SharedPreferences prefs, String key) {
    final Object? raw = prefs.get(key);
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  _LegacyFavoritesParseResult _extractLegacyFavorites(SharedPreferences prefs) {
    final Set<int> favoriteIds = <int>{};
    bool hasAnsweredQuestionsInTaskRows = false;

    void addIdsFromRaw(Object? raw) {
      if (raw is List) {
        for (final item in raw) {
          final int? id = int.tryParse(item?.toString().trim() ?? '');
          if (id != null && id > 0) {
            favoriteIds.add(id);
          }
        }
      } else if (raw is String && raw.trim().isNotEmpty) {
        for (final token in raw.split(',')) {
          final int? id = int.tryParse(token.trim());
          if (id != null && id > 0) {
            favoriteIds.add(id);
          }
        }
      }
    }

    addIdsFromRaw(prefs.get(legacySavedIndicesKey));

    final Object? rawTasks = prefs.get(legacyTaskListKey);
    if (rawTasks is List) {
      for (final item in rawTasks) {
        final int? id = int.tryParse(item?.toString().trim() ?? '');
        if (id == null || id <= 0) continue;

        final List<String>? row = prefs.getStringList(id.toString());
        if (row != null && row.length >= 2 && row[1].trim().toLowerCase() == 'true') {
          hasAnsweredQuestionsInTaskRows = true;
        }
        if (row == null ||
            row.length < 3 ||
            row[2].trim().toLowerCase() == 'true') {
          favoriteIds.add(id);
        }
      }
    } else {
      addIdsFromRaw(rawTasks);
    }

    return _LegacyFavoritesParseResult(
      favoriteIds: favoriteIds,
      hasAnsweredQuestionsInTaskRows: hasAnsweredQuestionsInTaskRows,
    );
  }

  Future<void> _normalizeLegacyHints(SharedPreferences prefs) async {
    final Object? rawHints = prefs.get(legacyFavoriteHintsKey);
    if (rawHints is! List) return;

    final List<String> cleaned = <String>[];
    final Set<String> seen = <String>{};
    for (final item in rawHints) {
      final String hint = item?.toString().trim() ?? '';
      if (hint.isNotEmpty && seen.add(hint)) {
        cleaned.add(hint);
      }
    }
    await prefs.setStringList(legacyFavoriteHintsKey, cleaned);
  }

  Future<bool> _migrateCategoryCountersAndPositions(
    SharedPreferences prefs, {
    required ProgressRepository progressRepo,
    required int defaultLicenseIndex,
  }) async {
    bool hasAnyProgress = false;

    Future<void> preserveHigherIndex(
      int? catIndex,
      int licIndex,
      int value,
    ) async {
      if (catIndex == null ||
          catIndex < 0 ||
          catIndex >= QuestionRepository.thematicCategoryCount) {
        return;
      }
      final int existing = progressRepo.getLastQuestionIndex(catIndex, licIndex);
      if (value > existing) {
        await progressRepo.saveLastQuestionIndex(catIndex, licIndex, value);
      }
    }

    for (final String key in prefs.getKeys().toList(growable: false)) {
      final RegExpMatch? answeredMatch = _answeredCountKeyPattern.firstMatch(key);
      if (answeredMatch != null) {
        final int count = _readAnsweredCount(prefs.get(key));
        if (count > 0) {
          hasAnyProgress = true;
          final int? catIndex = int.tryParse(answeredMatch.group(1)!);
          final int licIndex = answeredMatch.group(2) != null
              ? (int.tryParse(answeredMatch.group(2)!) ?? defaultLicenseIndex)
              : defaultLicenseIndex;
          await preserveHigherIndex(catIndex, licIndex, count);
        }
        continue;
      }

      final RegExpMatch? progressMatch =
          _categoryProgressKeyPattern.firstMatch(key);
      if (progressMatch != null) {
        final int value = _readIntValue(prefs, key) ?? 0;
        if (value > 0) {
          hasAnyProgress = true;
          final int? catIndex = int.tryParse(progressMatch.group(1)!);
          final int? licIndex = int.tryParse(progressMatch.group(2)!);
          if (licIndex != null) {
            await preserveHigherIndex(catIndex, licIndex, value);
          }
        }
        continue;
      }

      if (key.startsWith('last_index_cat_')) {
        final int value = _readIntValue(prefs, key) ?? 0;
        if (value > 0) {
          hasAnyProgress = true;
        }
      }
    }

    return hasAnyProgress;
  }

  int _readAnsweredCount(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim()) ?? 0;
    if (raw is List) return raw.length;
    return 0;
  }

  Future<int> _migrateLegacyExamResults(
    SharedPreferences prefs, {
    required ExamHistoryRepository historyRepo,
    required DateTime baseTimestamp,
  }) async {
    final List<({String key, int licenseIndex, int testIndex})> matchedKeys =
        [];
    for (final String key in prefs.getKeys()) {
      final RegExpMatch? match = _testResultKeyPattern.firstMatch(key);
      if (match == null) continue;
      final int? licIndex = int.tryParse(match.group(1)!);
      final int? testIndex = int.tryParse(match.group(2)!);
      if (licIndex != null && testIndex != null) {
        matchedKeys.add((
          key: key,
          licenseIndex: licIndex,
          testIndex: testIndex,
        ));
      }
    }

    matchedKeys.sort((a, b) {
      final int licCmp = a.licenseIndex.compareTo(b.licenseIndex);
      return licCmp != 0 ? licCmp : a.testIndex.compareTo(b.testIndex);
    });

    final Set<String> existingIds =
        historyRepo.getAttempts().map((item) => item.id).toSet();

    int migratedCount = 0;
    for (int offset = 0; offset < matchedKeys.length; offset++) {
      final entry = matchedKeys[offset];
      final String attemptId =
          'legacy_v1_kat_${entry.licenseIndex}_index_${entry.testIndex}';
      if (existingIds.contains(attemptId)) continue;

      final _ParsedLegacyExamResult? parsed = _parseLegacyExamResult(
        prefs.get(entry.key),
        fallbackDate: baseTimestamp.add(Duration(seconds: offset)),
      );
      if (parsed == null) continue;

      final attempt = ExamAttempt(
        id: attemptId,
        date: parsed.date,
        licenseCategory: UserProgressModel.licenseCodeForIndex(
          entry.licenseIndex,
        ),
        score: parsed.score,
        maxPoints: parsed.maxPoints,
        passed: parsed.passed,
        durationSeconds: parsed.durationSeconds,
        wrongQuestionIds: parsed.wrongQuestionIds,
        testIndex: entry.testIndex,
      );
      await historyRepo.saveAttempt(attempt, prefs: prefs);
      existingIds.add(attemptId);
      migratedCount++;
    }

    return migratedCount;
  }

  _ParsedLegacyExamResult? _parseLegacyExamResult(
    Object? raw, {
    required DateTime fallbackDate,
  }) {
    if (raw is int) {
      return _ParsedLegacyExamResult(
        score: raw,
        maxPoints: WordExamGenerator.maxPoints,
        date: fallbackDate,
      );
    }

    if (raw is num) {
      return _ParsedLegacyExamResult(
        score: raw.toInt(),
        maxPoints: WordExamGenerator.maxPoints,
        date: fallbackDate,
      );
    }

    if (raw is! String) return null;
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('{')) {
      try {
        final dynamic decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final int? score = (decoded['score'] as num?)?.toInt();
          if (score == null) return null;
          final int maxPoints = (decoded['maxPoints'] as num?)?.toInt() ??
              WordExamGenerator.maxPoints;
          final DateTime date =
              DateTime.tryParse(decoded['date']?.toString() ?? '') ??
                  fallbackDate;
          final int duration =
              (decoded['durationSeconds'] as num?)?.toInt() ?? 0;
          final bool? passed =
              decoded['passed'] is bool ? decoded['passed'] as bool : null;

          final List<int> wrongIds = <int>[];
          final dynamic rawWrong = decoded['wrongQuestionIds'];
          if (rawWrong is List) {
            for (final item in rawWrong) {
              final int? id = item is num
                  ? item.toInt()
                  : int.tryParse(item?.toString().trim() ?? '');
              if (id != null) wrongIds.add(id);
            }
          }

          return _ParsedLegacyExamResult(
            score: score,
            maxPoints: maxPoints,
            date: date,
            passed: passed,
            durationSeconds: duration,
            wrongQuestionIds: wrongIds,
          );
        }
      } catch (_) {
        return null;
      }
    }

    if (trimmed.contains('/')) {
      final List<String> parts = trimmed.split('/');
      final int? score = int.tryParse(parts.first.trim());
      final int? maxPoints =
          parts.length > 1 ? int.tryParse(parts[1].trim()) : null;
      if (score != null) {
        return _ParsedLegacyExamResult(
          score: score,
          maxPoints: (maxPoints != null && maxPoints > 0)
              ? maxPoints
              : WordExamGenerator.maxPoints,
          date: fallbackDate,
        );
      }
    }

    final int? numericScore = int.tryParse(trimmed);
    if (numericScore != null) {
      return _ParsedLegacyExamResult(
        score: numericScore,
        maxPoints: WordExamGenerator.maxPoints,
        date: fallbackDate,
      );
    }

    return null;
  }
}

class _LegacyFavoritesParseResult {
  final Set<int> favoriteIds;
  final bool hasAnsweredQuestionsInTaskRows;

  const _LegacyFavoritesParseResult({
    required this.favoriteIds,
    required this.hasAnsweredQuestionsInTaskRows,
  });
}

class _ParsedLegacyExamResult {
  final int score;
  final int maxPoints;
  final DateTime date;
  final bool? passed;
  final int durationSeconds;
  final List<int> wrongQuestionIds;

  const _ParsedLegacyExamResult({
    required this.score,
    required this.maxPoints,
    required this.date,
    this.passed,
    this.durationSeconds = 0,
    this.wrongQuestionIds = const <int>[],
  });
}
