import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lekki raport diagnostyczny zwracany przez [DatabaseStartupSelfCheckService].
@immutable
class StartupSelfCheckReport {
  final DateTime checkedAt;
  final int durationMs;
  final int checkedKeysCount;
  final List<String> healedKeys;
  final int recoveredRecordsCount;
  final List<String> warnings;
  final bool normalizedLicenseCategory;
  final bool normalizedLanguage;
  final bool repairedClockOrEntitlements;
  final bool clockAnomalyDetected;

  const StartupSelfCheckReport({
    required this.checkedAt,
    required this.durationMs,
    required this.checkedKeysCount,
    this.healedKeys = const <String>[],
    this.recoveredRecordsCount = 0,
    this.warnings = const <String>[],
    this.normalizedLicenseCategory = false,
    this.normalizedLanguage = false,
    this.repairedClockOrEntitlements = false,
    this.clockAnomalyDetected = false,
  });

  /// Prawda, jeśli pamięć lokalna była w 100% spójna i nie wymagała napraw.
  bool get isClean =>
      healedKeys.isEmpty &&
      warnings.isEmpty &&
      !normalizedLicenseCategory &&
      !normalizedLanguage &&
      !repairedClockOrEntitlements &&
      !clockAnomalyDetected;

  /// Prawda, jeśli serwis wykonał co najmniej jedną naprawę lub normalizację.
  bool get didHeal =>
      healedKeys.isNotEmpty ||
      normalizedLicenseCategory ||
      normalizedLanguage ||
      repairedClockOrEntitlements;

  /// Zwięzłe podsumowanie diagnostyczne (bez danych osobowych) dla [AppLogger].
  String toLogMessage() {
    if (isClean) {
      return 'Startup self-check OK ($checkedKeysCount keys checked in ${durationMs}ms).';
    }
    return 'Startup self-check healed ${healedKeys.length} key(s) '
        '[recovered=$recoveredRecordsCount, '
        'licenseNorm=$normalizedLicenseCategory, '
        'langNorm=$normalizedLanguage, '
        'clockOrEntitlements=$repairedClockOrEntitlements, '
        'clockAnomaly=$clockAnomalyDetected] '
        'in ${durationMs}ms. '
        'Keys: ${healedKeys.join(", ")}';
  }
}

/// Serwis autodiagnostyki i samonaprawy pamięci lokalnej (`SharedPreferences` /
/// `IndexedDB`) uruchamiany przy starcie aplikacji w `main.dart`.
///
/// Chroni przed wyjątkami `FormatException` oraz niespójnością stanu po nagłym
/// zamknięciu przeglądarki, awarii zasilania lub ręcznej modyfikacji pamięci.
class DatabaseStartupSelfCheckService {
  static const String logTag = 'StartupSelfCheck';
  static const String keyLastVerifiedClockMs =
      'startup_last_verified_clock_ms_v1';
  static const int _thematicCategoryCount = 22;

  /// Dopuszczalna tolerancja cofnięcia zegara (np. zmiana strefy / NTP: 1 h).
  static const int _clockRollbackToleranceMs = 60 * 60 * 1000;

  /// Minimalny wiarygodny znacznik czasu (2024-01-01T00:00:00Z).
  static final int _minPlausibleEpochMs =
      DateTime.utc(2024, 1, 1).millisecondsSinceEpoch;

  const DatabaseStartupSelfCheckService._();

  /// Weryfikuje i automatycznie naprawia stan [SharedPreferences] przy starcie.
  static Future<StartupSelfCheckReport> verifyAndHeal(
    SharedPreferences prefs, {
    DateTime? now,
    AppLogger? logger,
  }) async {
    final Stopwatch stopwatch = Stopwatch()..start();
    final DateTime currentNow = now ?? DateTime.now();
    final AppLogger activeLogger = logger ?? AppLogger.instance;

    final List<String> healedKeys = <String>[];
    final List<String> warnings = <String>[];
    int checkedKeysCount = 0;
    int recoveredRecordsCount = 0;
    bool normalizedLicenseCategory = false;
    bool normalizedLanguage = false;
    bool repairedClockOrEntitlements = false;
    bool clockAnomalyDetected = false;

    // 1. Normalizacja indeksów kategorii (0..4) i języka (0..3).
    checkedKeysCount++;
    if (await _normalizeLicenseIndex(prefs)) {
      normalizedLicenseCategory = true;
      healedKeys.add(AppSettingsKeys.licenseIndex);
      warnings.add('Normalized out-of-range license category index.');
    }

    checkedKeysCount++;
    if (await _normalizeLanguageIndex(prefs)) {
      normalizedLanguage = true;
      healedKeys.add(AppSettingsKeys.languageIndex);
      warnings.add('Normalized out-of-range language index.');
    }

    for (int lic = 0; lic < LicenseCategory.values.length; lic++) {
      final String thematicKey = ProgressRepository.lastThematicKey(lic);
      if (prefs.containsKey(thematicKey)) {
        checkedKeysCount++;
        final int? val = _readCoercedInt(prefs, thematicKey);
        if (val == null || val < 0 || val >= _thematicCategoryCount) {
          await prefs.remove(thematicKey);
          healedKeys.add(thematicKey);
        }
      }
    }

    // 2. Integralność JSON: Historia egzaminów WORD.
    checkedKeysCount++;
    final _JsonHealOutcome examOutcome = await _healExamHistory(prefs);
    if (examOutcome.didHeal) {
      healedKeys.add(ExamHistoryRepository.storageKey);
      recoveredRecordsCount += examOutcome.recoveredCount;
      warnings.add(
        'Repaired exam history JSON (recovered ${examOutcome.recoveredCount} record(s)).',
      );
    }

    // 3. Integralność JSON: Postęp pytań dla każdej kategorii (A/B/C/D/T).
    for (final String licenseCode in UserProgressModel.supportedLicenses) {
      final String key = 'user_progress_v2_$licenseCode';
      checkedKeysCount++;
      final _JsonHealOutcome progressOutcome = await _healQuestionProgress(
        prefs,
        key,
      );
      if (progressOutcome.didHeal) {
        healedKeys.add(key);
        recoveredRecordsCount += progressOutcome.recoveredCount;
        warnings.add(
          'Repaired question progress JSON for $licenseCode '
          '(recovered ${progressOutcome.recoveredCount} record(s)).',
        );
      }
    }

    // 4. Integralność JSON: Postęp 30-godzinnego Kursu OSK.
    checkedKeysCount++;
    final _JsonHealOutcome oskCourseOutcome = await _healOskCourseProgress(
      prefs,
    );
    if (oskCourseOutcome.didHeal) {
      healedKeys.add(OskCourseRepository.storageKey);
      recoveredRecordsCount += oskCourseOutcome.recoveredCount;
      warnings.add('Repaired OSK course progress JSON.');
    }

    // 5. Integralność JSON: Kody voucherów OSK.
    checkedKeysCount++;
    final _JsonHealOutcome voucherRecordOutcome =
        await _healActiveVoucherRecord(prefs);
    if (voucherRecordOutcome.didHeal) {
      healedKeys.add(OskVoucherService.keyActiveVoucherJson);
      recoveredRecordsCount += voucherRecordOutcome.recoveredCount;
      warnings.add('Repaired active OSK voucher JSON.');
    }

    checkedKeysCount++;
    if (await _healRedeemedVoucherCodes(prefs)) {
      healedKeys.add(OskVoucherService.keyRedeemedCodes);
      warnings.add('Repaired redeemed OSK voucher codes list.');
    }

    // 6. Integralność JSON: Podgląd zablokowanych działów (5 darmowych pytań).
    checkedKeysCount++;
    final _JsonHealOutcome lockedPreviewsOutcome =
        await _healLockedCategoryPreviews(prefs);
    if (lockedPreviewsOutcome.didHeal) {
      healedKeys.add(SubscriptionService.keyLockedCatPreviews);
      recoveredRecordsCount += lockedPreviewsOutcome.recoveredCount;
      warnings.add(
        'Repaired locked category preview JSON '
        '(recovered ${lockedPreviewsOutcome.recoveredCount} category entries).',
      );
    }

    // 7. Weryfikacja spójności zegara i dat ważności subskrypcji / kodów OSK.
    checkedKeysCount += 5;
    final _ClockAndEntitlementOutcome clockOutcome =
        await _verifyClockAndEntitlements(prefs, currentNow);
    if (clockOutcome.clockAnomalyDetected) {
      clockAnomalyDetected = true;
      warnings.add('System clock rollback or invalid timestamp detected.');
    }
    if (clockOutcome.didRepair) {
      repairedClockOrEntitlements = true;
      for (final String key in clockOutcome.repairedKeys) {
        if (!healedKeys.contains(key)) {
          healedKeys.add(key);
        }
      }
      warnings.add('Synchronized expired or inconsistent PRO/OSK entitlements.');
    }

    stopwatch.stop();
    final StartupSelfCheckReport report = StartupSelfCheckReport(
      checkedAt: currentNow,
      durationMs: stopwatch.elapsedMilliseconds,
      checkedKeysCount: checkedKeysCount,
      healedKeys: List<String>.unmodifiable(healedKeys),
      recoveredRecordsCount: recoveredRecordsCount,
      warnings: List<String>.unmodifiable(warnings),
      normalizedLicenseCategory: normalizedLicenseCategory,
      normalizedLanguage: normalizedLanguage,
      repairedClockOrEntitlements: repairedClockOrEntitlements,
      clockAnomalyDetected: clockAnomalyDetected,
    );

    if (report.isClean) {
      activeLogger.info(logTag, report.toLogMessage());
    } else {
      activeLogger.warning(logTag, report.toLogMessage());
    }

    return report;
  }

  static Future<bool> _normalizeLicenseIndex(SharedPreferences prefs) async {
    if (!prefs.containsKey(AppSettingsKeys.licenseIndex)) {
      return false;
    }
    final Object? raw = prefs.get(AppSettingsKeys.licenseIndex);
    final int? parsed = _coerceIntValue(raw);
    if (raw is int && parsed != null && parsed >= 0 && parsed <= 4) {
      return false;
    }
    final int safeIndex = (parsed != null && parsed >= 0 && parsed <= 4)
        ? parsed
        : LicenseCategory.b.legacyIndex;
    await prefs.setInt(AppSettingsKeys.licenseIndex, safeIndex);
    return true;
  }

  static Future<bool> _normalizeLanguageIndex(SharedPreferences prefs) async {
    if (!prefs.containsKey(AppSettingsKeys.languageIndex)) {
      return false;
    }
    final Object? raw = prefs.get(AppSettingsKeys.languageIndex);
    final int? parsed = _coerceIntValue(raw);
    if (raw is int && parsed != null && parsed >= 0 && parsed <= 3) {
      return false;
    }
    final int safeIndex = (parsed != null && parsed >= 0 && parsed <= 3)
        ? parsed
        : AppLanguage.pl.legacyIndex;
    await prefs.setInt(AppSettingsKeys.languageIndex, safeIndex);
    return true;
  }

  static int? _readCoercedInt(SharedPreferences prefs, String key) {
    return _coerceIntValue(prefs.get(key));
  }

  static int? _coerceIntValue(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  static Future<_JsonHealOutcome> _healExamHistory(
    SharedPreferences prefs,
  ) async {
    const String key = ExamHistoryRepository.storageKey;
    if (!prefs.containsKey(key)) {
      return const _JsonHealOutcome.clean();
    }

    final Object? rawValue = prefs.get(key);
    if (rawValue is! String) {
      await prefs.remove(key);
      return const _JsonHealOutcome(didHeal: true, recoveredCount: 0);
    }

    final String trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      return const _JsonHealOutcome.clean();
    }

    final List<ExamAttempt> recovered = <ExamAttempt>[];
    bool needsRewrite = false;

    try {
      final Object? decoded = jsonDecode(trimmed);
      if (decoded is List<Object?>) {
        for (final Object? item in decoded) {
          if (item is Map) {
            try {
              final Map<String, dynamic> map = item.cast<String, dynamic>();
              if (_isValidExamAttemptMap(map)) {
                recovered.add(ExamAttempt.fromJson(map));
              } else {
                needsRewrite = true;
              }
            } catch (_) {
              needsRewrite = true;
            }
          } else {
            needsRewrite = true;
          }
        }
      } else {
        needsRewrite = true;
      }
    } on FormatException {
      needsRewrite = true;
      for (final String objectJson in _extractBalancedJsonObjects(trimmed)) {
        try {
          final Object? item = jsonDecode(objectJson);
          if (item is Map) {
            final Map<String, dynamic> map = item.cast<String, dynamic>();
            if (_isValidExamAttemptMap(map)) {
              recovered.add(ExamAttempt.fromJson(map));
            }
          }
        } catch (_) {
          // Odrzucamy uszkodzony fragment obiektu.
        }
      }
    } catch (_) {
      needsRewrite = true;
    }

    if (!needsRewrite) {
      return const _JsonHealOutcome.clean();
    }

    if (recovered.isEmpty) {
      await prefs.setString(key, '[]');
    } else {
      await prefs.setString(
        key,
        jsonEncode(
          recovered.map((ExamAttempt e) => e.toJson()).toList(growable: false),
        ),
      );
    }
    return _JsonHealOutcome(didHeal: true, recoveredCount: recovered.length);
  }

  static bool _isValidExamAttemptMap(Map<String, dynamic> map) {
    final Object? id = map['id'];
    final Object? score = map['score'];
    final Object? totalPoints = map['totalPoints'];
    if (id is! String || id.isEmpty) return false;
    if (score is! num || totalPoints is! num || totalPoints.toInt() <= 0) {
      return false;
    }
    return true;
  }

  static Future<_JsonHealOutcome> _healQuestionProgress(
    SharedPreferences prefs,
    String key,
  ) async {
    if (!prefs.containsKey(key)) {
      return const _JsonHealOutcome.clean();
    }

    final Object? rawValue = prefs.get(key);
    if (rawValue is! String) {
      await prefs.remove(key);
      return const _JsonHealOutcome(didHeal: true, recoveredCount: 0);
    }

    final String trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      return const _JsonHealOutcome.clean();
    }

    final Map<String, Map<String, dynamic>> recovered =
        <String, Map<String, dynamic>>{};
    bool needsRewrite = false;

    try {
      final Object? decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        for (final MapEntry<Object?, Object?> entry in decoded.entries) {
          final String? entryKey = entry.key is String ? entry.key as String : null;
          final int? questionId =
              entryKey != null ? int.tryParse(entryKey) : null;
          if (questionId != null && entry.value is Map) {
            try {
              final Map<String, dynamic> valueMap =
                  (entry.value as Map).cast<String, dynamic>();
              final QuestionProgress parsed =
                  QuestionProgress.fromJson(valueMap);
              recovered[questionId.toString()] = parsed.toJson();
            } catch (_) {
              needsRewrite = true;
            }
          } else {
            needsRewrite = true;
          }
        }
      } else {
        needsRewrite = true;
      }
    } on FormatException {
      needsRewrite = true;
      for (final _RecoveredMapEntry entry in _extractMapEntriesWithObjects(trimmed)) {
        final int? questionId = int.tryParse(entry.key);
        if (questionId == null) continue;
        try {
          final Object? decodedValue = jsonDecode(entry.valueJson);
          if (decodedValue is Map) {
            final QuestionProgress parsed = QuestionProgress.fromJson(
              decodedValue.cast<String, dynamic>(),
            );
            recovered[questionId.toString()] = parsed.toJson();
          }
        } catch (_) {
          // Odrzucamy uszkodzony rekord pytania.
        }
      }
    } catch (_) {
      needsRewrite = true;
    }

    if (!needsRewrite) {
      return const _JsonHealOutcome.clean();
    }

    await prefs.setString(key, jsonEncode(recovered));
    return _JsonHealOutcome(didHeal: true, recoveredCount: recovered.length);
  }

  static Future<_JsonHealOutcome> _healOskCourseProgress(
    SharedPreferences prefs,
  ) async {
    const String key = OskCourseRepository.storageKey;
    if (!prefs.containsKey(key)) {
      return const _JsonHealOutcome.clean();
    }

    final Object? rawValue = prefs.get(key);
    if (rawValue is! String) {
      await prefs.remove(key);
      return const _JsonHealOutcome(didHeal: true, recoveredCount: 0);
    }

    final String trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      return const _JsonHealOutcome.clean();
    }

    final OskCourseCurriculumModel curriculum =
        OskCourseCurriculumModel.standardCategoryB();

    try {
      final Object? decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        // Weryfikacja, czy model ładuje się bez wyjątku.
        OskStudentCourseProgress.fromJson(decoded, curriculum: curriculum);
        return const _JsonHealOutcome.clean();
      }
      if (decoded is Map) {
        final OskStudentCourseProgress parsed =
            OskStudentCourseProgress.fromJson(
          decoded.cast<String, dynamic>(),
          curriculum: curriculum,
        );
        await prefs.setString(key, jsonEncode(parsed.toJson()));
        return const _JsonHealOutcome(didHeal: true, recoveredCount: 1);
      }
    } on FormatException {
      // Spróbujemy odzyskać kompletne pola najwyższego poziomu.
      final Map<String, dynamic> salvaged =
          _salvageTopLevelJsonFields(trimmed);
      if (salvaged.isNotEmpty) {
        try {
          final OskStudentCourseProgress parsed =
              OskStudentCourseProgress.fromJson(
            salvaged,
            curriculum: curriculum,
          );
          await prefs.setString(key, jsonEncode(parsed.toJson()));
          return _JsonHealOutcome(
            didHeal: true,
            recoveredCount: salvaged.length,
          );
        } catch (_) {
          // Spadamy do bezpiecznego resetu poniżej.
        }
      }
    } catch (_) {
      // Niekompatybilna struktura — reset poniżej.
    }

    await prefs.remove(key);
    return const _JsonHealOutcome(didHeal: true, recoveredCount: 0);
  }

  static Future<_JsonHealOutcome> _healActiveVoucherRecord(
    SharedPreferences prefs,
  ) async {
    const String key = OskVoucherService.keyActiveVoucherJson;
    if (!prefs.containsKey(key)) {
      return const _JsonHealOutcome.clean();
    }

    final Object? rawValue = prefs.get(key);
    if (rawValue is! String) {
      await prefs.remove(key);
      return const _JsonHealOutcome(didHeal: true, recoveredCount: 0);
    }

    final String trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      await prefs.remove(key);
      return const _JsonHealOutcome(didHeal: true, recoveredCount: 0);
    }

    try {
      final Object? decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        final Map<String, dynamic> map = decoded.cast<String, dynamic>();
        final OskActiveVoucherRecord record =
            OskActiveVoucherRecord.fromJson(map);
        if (record.payload.normalizedCode.isNotEmpty &&
            record.proExpiresAt.millisecondsSinceEpoch > 0) {
          return const _JsonHealOutcome.clean();
        }
      }
    } catch (_) {
      // Uszkodzony lub niekompletny JSON vouchera.
    }

    await prefs.remove(key);
    return const _JsonHealOutcome(didHeal: true, recoveredCount: 0);
  }

  static Future<bool> _healRedeemedVoucherCodes(
    SharedPreferences prefs,
  ) async {
    const String key = OskVoucherService.keyRedeemedCodes;
    if (!prefs.containsKey(key)) {
      return false;
    }

    final Object? rawValue = prefs.get(key);
    if (rawValue is List<String>) {
      final List<String> cleaned = rawValue
          .map((String e) => e.trim())
          .where((String e) => e.isNotEmpty)
          .toSet()
          .toList(growable: false);
      if (cleaned.length != rawValue.length) {
        await prefs.setStringList(key, cleaned);
        return true;
      }
      return false;
    }

    if (rawValue is List<Object?>) {
      final List<String> cleaned = rawValue
          .whereType<String>()
          .map((String e) => e.trim())
          .where((String e) => e.isNotEmpty)
          .toSet()
          .toList(growable: false);
      await prefs.setStringList(key, cleaned);
      return true;
    }

    if (rawValue is String) {
      try {
        final Object? decoded = jsonDecode(rawValue);
        if (decoded is List<Object?>) {
          final List<String> cleaned = decoded
              .whereType<String>()
              .map((String e) => e.trim())
              .where((String e) => e.isNotEmpty)
              .toSet()
              .toList(growable: false);
          await prefs.setStringList(key, cleaned);
          return true;
        }
      } catch (_) {
        // Uszkodzony string — usuwamy klucz.
      }
    }

    await prefs.remove(key);
    return true;
  }

  static Future<_JsonHealOutcome> _healLockedCategoryPreviews(
    SharedPreferences prefs,
  ) async {
    const String key = SubscriptionService.keyLockedCatPreviews;
    if (!prefs.containsKey(key)) {
      return const _JsonHealOutcome.clean();
    }

    final Object? rawValue = prefs.get(key);
    if (rawValue is! String) {
      await prefs.remove(key);
      return const _JsonHealOutcome(didHeal: true, recoveredCount: 0);
    }

    final String trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      return const _JsonHealOutcome.clean();
    }

    final Map<String, List<int>> recovered = <String, List<int>>{};
    bool needsRewrite = false;

    try {
      final Object? decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        for (final MapEntry<Object?, Object?> entry in decoded.entries) {
          final int? catIdx =
              entry.key is String ? int.tryParse(entry.key as String) : null;
          if (catIdx == null ||
              catIdx < 0 ||
              catIdx >= _thematicCategoryCount ||
              entry.value is! List) {
            needsRewrite = true;
            continue;
          }
          final List<int> ids = <int>[];
          for (final Object? item in entry.value as List<Object?>) {
            if (item is num && item.toInt() > 0) {
              ids.add(item.toInt());
            } else {
              needsRewrite = true;
            }
          }
          if (ids.isNotEmpty) {
            recovered[catIdx.toString()] = ids.toSet().toList(growable: false);
          } else {
            needsRewrite = true;
          }
        }
      } else {
        needsRewrite = true;
      }
    } on FormatException {
      needsRewrite = true;
      for (final _RecoveredMapEntry entry in _extractMapEntriesWithArrays(trimmed)) {
        final int? catIdx = int.tryParse(entry.key);
        if (catIdx == null ||
            catIdx < 0 ||
            catIdx >= _thematicCategoryCount) {
          continue;
        }
        try {
          final Object? listDecoded = jsonDecode(entry.valueJson);
          if (listDecoded is List<Object?>) {
            final List<int> ids = listDecoded
                .whereType<num>()
                .map((num n) => n.toInt())
                .where((int id) => id > 0)
                .toSet()
                .toList(growable: false);
            if (ids.isNotEmpty) {
              recovered[catIdx.toString()] = ids;
            }
          }
        } catch (_) {
          // Odrzucamy uszkodzoną tablicę działu.
        }
      }
    } catch (_) {
      needsRewrite = true;
    }

    if (!needsRewrite) {
      return const _JsonHealOutcome.clean();
    }

    await prefs.setString(key, jsonEncode(recovered));
    return _JsonHealOutcome(didHeal: true, recoveredCount: recovered.length);
  }

  static Future<_ClockAndEntitlementOutcome> _verifyClockAndEntitlements(
    SharedPreferences prefs,
    DateTime now,
  ) async {
    final List<String> repairedKeys = <String>[];
    bool clockAnomalyDetected = false;

    final int nowMs = now.millisecondsSinceEpoch;
    final int? lastClockMs = _readCoercedInt(prefs, keyLastVerifiedClockMs);

    int effectiveNowMs = nowMs;
    if (nowMs < _minPlausibleEpochMs) {
      clockAnomalyDetected = true;
    }
    if (lastClockMs != null && nowMs < lastClockMs - _clockRollbackToleranceMs) {
      clockAnomalyDetected = true;
      effectiveNowMs = lastClockMs;
    }

    // Zapisujemy najwyższy zweryfikowany zegar, aby cofnięcie czasu nie przedłużało kodów.
    if (lastClockMs == null || nowMs > lastClockMs) {
      await prefs.setInt(keyLastVerifiedClockMs, nowMs);
    }

    // Weryfikacja znaczników daty wygaśnięcia subskrypcji i vouchera OSK.
    final int? proExpiresMs =
        _readCoercedInt(prefs, SubscriptionService.keyProExpiresAtMs);
    final int? oskExpiresMs =
        _readCoercedInt(prefs, SubscriptionService.keyOskVoucherExpiresAtMs);

    if (prefs.containsKey(SubscriptionService.keyProExpiresAtMs) &&
        (proExpiresMs == null || proExpiresMs <= 0)) {
      await prefs.remove(SubscriptionService.keyProExpiresAtMs);
      repairedKeys.add(SubscriptionService.keyProExpiresAtMs);
    }
    if (prefs.containsKey(SubscriptionService.keyOskVoucherExpiresAtMs) &&
        (oskExpiresMs == null || oskExpiresMs <= 0)) {
      await prefs.remove(SubscriptionService.keyOskVoucherExpiresAtMs);
      repairedKeys.add(SubscriptionService.keyOskVoucherExpiresAtMs);
    }

    // Sprawdzenie spójności aktywnego rekordu vouchera OSK.
    OskActiveVoucherRecord? activeVoucher;
    final String? rawVoucher =
        prefs.getString(OskVoucherService.keyActiveVoucherJson);
    if (rawVoucher != null && rawVoucher.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(rawVoucher);
        if (decoded is Map) {
          activeVoucher = OskActiveVoucherRecord.fromJson(
            decoded.cast<String, dynamic>(),
          );
          if (activeVoucher.redeemedAt.isAfter(activeVoucher.proExpiresAt)) {
            await prefs.remove(OskVoucherService.keyActiveVoucherJson);
            repairedKeys.add(OskVoucherService.keyActiveVoucherJson);
            activeVoucher = null;
          }
        }
      } catch (_) {
        activeVoucher = null;
      }
    }

    // Sprawdzenie czy PRO / Voucher wygasł względem effectiveNowMs.
    final bool isPro = prefs.getBool(SubscriptionService.keyIsProUser) ?? false;
    final String? activePlan =
        prefs.getString(SubscriptionService.keyActivePlan);
    final String? entitlementSource =
        prefs.getString(SubscriptionService.keyEntitlementSource);
    final bool isLifetime = activePlan == 'lifetime';

    final int? effectiveVoucherExpiryMs =
        oskExpiresMs ?? activeVoucher?.proExpiresAt.millisecondsSinceEpoch;
    final bool hasValidVoucher =
        effectiveVoucherExpiryMs != null && effectiveNowMs < effectiveVoucherExpiryMs;

    if (!hasValidVoucher && oskExpiresMs != null && effectiveNowMs >= oskExpiresMs) {
      // Voucher wygasł.
      if (entitlementSource == EntitlementSource.oskSchoolVoucher.name ||
          (isPro && !isLifetime && (proExpiresMs == null || effectiveNowMs >= proExpiresMs))) {
        await prefs.setBool(SubscriptionService.keyIsProUser, false);
        await prefs.remove(SubscriptionService.keyActivePlan);
        await prefs.setString(
          SubscriptionService.keyEntitlementSource,
          EntitlementSource.none.name,
        );
        repairedKeys.add(SubscriptionService.keyIsProUser);
      }
    } else if (isPro &&
        !isLifetime &&
        proExpiresMs != null &&
        effectiveNowMs >= proExpiresMs &&
        !hasValidVoucher) {
      await prefs.setBool(SubscriptionService.keyIsProUser, false);
      await prefs.remove(SubscriptionService.keyActivePlan);
      await prefs.setString(
        SubscriptionService.keyEntitlementSource,
        EntitlementSource.none.name,
      );
      repairedKeys.add(SubscriptionService.keyIsProUser);
    } else if (isPro &&
        entitlementSource == EntitlementSource.oskSchoolVoucher.name &&
        !hasValidVoucher) {
      await prefs.setBool(SubscriptionService.keyIsProUser, false);
      await prefs.remove(SubscriptionService.keyActivePlan);
      await prefs.setString(
        SubscriptionService.keyEntitlementSource,
        EntitlementSource.none.name,
      );
      repairedKeys.add(SubscriptionService.keyIsProUser);
    }

    // Sprawdzenie daty dziennego limitu egzaminów (format YYYY-MM-DD).
    final String? dailyExamDate =
        prefs.getString(SubscriptionService.keyDailyExamDate);
    if (dailyExamDate != null && dailyExamDate.isNotEmpty) {
      final DateTime? parsedDate = DateTime.tryParse(dailyExamDate);
      final DateTime todayMidnight = DateTime(now.year, now.month, now.day);
      if (parsedDate == null || parsedDate.isAfter(todayMidnight)) {
        await prefs.remove(SubscriptionService.keyDailyExamDate);
        await prefs.setInt(SubscriptionService.keyDailyExamsUsed, 0);
        repairedKeys.add(SubscriptionService.keyDailyExamDate);
      }
    }

    return _ClockAndEntitlementOutcome(
      didRepair: repairedKeys.isNotEmpty,
      clockAnomalyDetected: clockAnomalyDetected,
      repairedKeys: repairedKeys,
    );
  }

  /// Wyciąga kompletne obiekty JSON `{...}` ze strumienia (np. uciętej tablicy `[...]`).
  static List<String> _extractBalancedJsonObjects(String input) {
    final List<String> results = <String>[];
    int depth = 0;
    int start = -1;
    bool inString = false;
    bool escaped = false;

    for (int i = 0; i < input.length; i++) {
      final String ch = input[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }

      if (ch == '"') {
        inString = true;
        continue;
      }

      if (ch == '{') {
        if (depth == 0) {
          start = i;
        }
        depth++;
      } else if (ch == '}') {
        if (depth > 0) {
          depth--;
          if (depth == 0 && start != -1) {
            results.add(input.substring(start, i + 1));
            start = -1;
          }
        }
      }
    }
    return results;
  }

  /// Wyciąga z uciętego obiektu JSON kompletne pary `"klucz": { ... }`.
  static List<_RecoveredMapEntry> _extractMapEntriesWithObjects(String input) {
    return _extractMapEntriesWithDelimiter(input, openChar: '{', closeChar: '}');
  }

  /// Wyciąga z uciętego obiektu JSON kompletne pary `"klucz": [ ... ]`.
  static List<_RecoveredMapEntry> _extractMapEntriesWithArrays(String input) {
    return _extractMapEntriesWithDelimiter(input, openChar: '[', closeChar: ']');
  }

  static List<_RecoveredMapEntry> _extractMapEntriesWithDelimiter(
    String input, {
    required String openChar,
    required String closeChar,
  }) {
    final List<_RecoveredMapEntry> results = <_RecoveredMapEntry>[];
    final RegExp keyPattern = RegExp(r'"([^"\\]+)"\s*:\s*');
    int searchFrom = 0;

    while (searchFrom < input.length) {
      final RegExpMatch? match = keyPattern.firstMatch(input.substring(searchFrom));
      if (match == null) break;

      final String key = match.group(1)!;
      final int valueStart = searchFrom + match.end;
      if (valueStart >= input.length) break;

      if (input[valueStart] != openChar) {
        searchFrom = valueStart + 1;
        continue;
      }

      final int? valueEnd = _findBalancedEnd(
        input,
        valueStart,
        openChar: openChar,
        closeChar: closeChar,
      );
      if (valueEnd == null) {
        // Wartość została ucięta przed końcem.
        break;
      }

      results.add(
        _RecoveredMapEntry(
          key: key,
          valueJson: input.substring(valueStart, valueEnd + 1),
        ),
      );
      searchFrom = valueEnd + 1;
    }

    return results;
  }

  static int? _findBalancedEnd(
    String input,
    int start, {
    required String openChar,
    required String closeChar,
  }) {
    int depth = 0;
    bool inString = false;
    bool escaped = false;

    for (int i = start; i < input.length; i++) {
      final String ch = input[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }

      if (ch == '"') {
        inString = true;
        continue;
      }

      if (ch == openChar) {
        depth++;
      } else if (ch == closeChar) {
        depth--;
        if (depth == 0) {
          return i;
        }
      }
    }
    return null;
  }

  /// Próbuje odzyskać kompletne pola najwyższego poziomu z uciętego obiektu JSON
  /// (np. dla `OskStudentCourseProgress`).
  static Map<String, dynamic> _salvageTopLevelJsonFields(String input) {
    final Map<String, dynamic> salvaged = <String, dynamic>{};
    final int firstBrace = input.indexOf('{');
    if (firstBrace == -1) return salvaged;

    int i = firstBrace + 1;
    while (i < input.length) {
      // Szukamy klucza `"..."` na głębokości 1.
      while (i < input.length && (input[i] == ' ' || input[i] == '\n' || input[i] == '\r' || input[i] == '\t' || input[i] == ',')) {
        i++;
      }
      if (i >= input.length || input[i] != '"') break;

      final int? keyEnd = _findStringEnd(input, i);
      if (keyEnd == null) break;
      final String? key = _decodeJsonString(input.substring(i, keyEnd + 1));
      if (key == null) break;

      i = keyEnd + 1;
      while (i < input.length && (input[i] == ' ' || input[i] == '\n' || input[i] == '\r' || input[i] == '\t')) {
        i++;
      }
      if (i >= input.length || input[i] != ':') break;
      i++;
      while (i < input.length && (input[i] == ' ' || input[i] == '\n' || input[i] == '\r' || input[i] == '\t')) {
        i++;
      }
      if (i >= input.length) break;

      final int valueStart = i;
      int? valueEnd;
      final String firstCh = input[valueStart];
      if (firstCh == '{') {
        valueEnd = _findBalancedEnd(input, valueStart, openChar: '{', closeChar: '}');
      } else if (firstCh == '[') {
        valueEnd = _findBalancedEnd(input, valueStart, openChar: '[', closeChar: ']');
      } else if (firstCh == '"') {
        valueEnd = _findStringEnd(input, valueStart);
      } else {
        int j = valueStart;
        while (j < input.length &&
            input[j] != ',' &&
            input[j] != '}' &&
            input[j] != '\n' &&
            input[j] != '\r') {
          j++;
        }
        if (j > valueStart && j < input.length) {
          valueEnd = j - 1;
        }
      }

      if (valueEnd == null) {
        // Wartość urwana w trakcie zapisu — kończymy odzysk.
        break;
      }

      final String rawVal = input.substring(valueStart, valueEnd + 1);
      try {
        salvaged[key] = jsonDecode(rawVal);
      } catch (_) {
        // Pomijamy niepoprawną wartość.
      }
      i = valueEnd + 1;
    }

    return salvaged;
  }

  static int? _findStringEnd(String input, int startQuote) {
    bool escaped = false;
    for (int i = startQuote + 1; i < input.length; i++) {
      final String ch = input[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == r'\') {
        escaped = true;
        continue;
      }
      if (ch == '"') {
        return i;
      }
    }
    return null;
  }

  static String? _decodeJsonString(String literal) {
    try {
      final Object? decoded = jsonDecode(literal);
      return decoded is String ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}

class _JsonHealOutcome {
  final bool didHeal;
  final int recoveredCount;

  const _JsonHealOutcome({
    required this.didHeal,
    required this.recoveredCount,
  });

  const _JsonHealOutcome.clean()
      : didHeal = false,
        recoveredCount = 0;
}

class _RecoveredMapEntry {
  final String key;
  final String valueJson;

  const _RecoveredMapEntry({
    required this.key,
    required this.valueJson,
  });
}

class _ClockAndEntitlementOutcome {
  final bool didRepair;
  final bool clockAnomalyDetected;
  final List<String> repairedKeys;

  const _ClockAndEntitlementOutcome({
    required this.didRepair,
    required this.clockAnomalyDetected,
    required this.repairedKeys,
  });
}
