import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/platform/platform_io.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/data_migration_service.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider udostępniający singleton [BackupService].
final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService.instance,
);

/// Kody błędów walidacji pliku kopii zapasowej JSON.
enum BackupValidationErrorCode {
  invalidJson,
  invalidStructure,
  unsupportedVersion,
  invalidChecksum,
}

/// Wyjątek zgłaszany przy nieudanej walidacji sumy kontrolnej lub struktury kopii.
class BackupValidationException implements Exception {
  final BackupValidationErrorCode code;
  final String message;
  final int? foundVersion;

  const BackupValidationException({
    required this.code,
    required this.message,
    this.foundVersion,
  });

  @override
  String toString() => message;
}

/// Zwięzłe podsumowanie aktualnie zapisanych lokalnych danych użytkownika.
@immutable
class BackupLocalSnapshotSummary {
  final int questionsCount;
  final int examsCount;
  final int lessonsCount;
  final int sm2Count;
  final int favoritesCount;

  const BackupLocalSnapshotSummary({
    required this.questionsCount,
    required this.examsCount,
    required this.lessonsCount,
    required this.sm2Count,
    required this.favoritesCount,
  });
}

/// Wynik eksportu kopii zapasowej (`.json`) i udostępnienia systemowego.
@immutable
class BackupExportResult {
  final String fileName;
  final String? filePath;
  final String jsonContent;
  final String checksum;
  final DateTime exportedAt;
  final ShareResultStatus shareStatus;
  final int questionsCount;
  final int examsCount;
  final int lessonsCount;
  final int sm2Count;
  final int favoritesCount;

  const BackupExportResult({
    required this.fileName,
    required this.filePath,
    required this.jsonContent,
    required this.checksum,
    required this.exportedAt,
    required this.shareStatus,
    required this.questionsCount,
    required this.examsCount,
    required this.lessonsCount,
    required this.sm2Count,
    required this.favoritesCount,
  });
}

/// Podsumowanie bezpiecznie przywróconej kopii zapasowej użytkownika.
@immutable
class BackupRestoreSummary {
  final int backupVersion;
  final DateTime? exportedAt;
  final String checksum;
  final LicenseCategory licenseCategory;
  final AppLanguage language;
  final int restoredQuestionsCount;
  final int restoredAnsweredQuestionsCount;
  final int restoredFavoritesCount;
  final int restoredSm2Count;
  final int restoredExamsCount;
  final int restoredLessonsCount;
  final bool settingsRestored;

  const BackupRestoreSummary({
    required this.backupVersion,
    required this.exportedAt,
    required this.checksum,
    required this.licenseCategory,
    required this.language,
    required this.restoredQuestionsCount,
    required this.restoredAnsweredQuestionsCount,
    required this.restoredFavoritesCount,
    required this.restoredSm2Count,
    required this.restoredExamsCount,
    required this.restoredLessonsCount,
    required this.settingsRestored,
  });
}

/// Abstrakcja operacji systemowych (udostępnianie pliku, wybór pliku, schowek),
/// umożliwiająca w pełni deterministyczne testy jednostkowe i widgetowe.
abstract class BackupPlatformGateway {
  Future<String> writeBackupFile({
    required String fileName,
    required String jsonContent,
  });

  Future<ShareResultStatus> shareBackupFile({
    required String filePath,
    required String fileName,
    required String subject,
    Rect? sharePositionOrigin,
  });

  Future<String?> pickBackupJsonContent();

  Future<void> writeClipboardText(String text);

  Future<String?> readClipboardText();
}

/// Produkcyjna implementacja [BackupPlatformGateway] wykorzystująca `share_plus`,
/// `file_picker`, `path_provider` oraz `Clipboard`.
class PluginBackupPlatformGateway implements BackupPlatformGateway {
  const PluginBackupPlatformGateway();

  static final Map<String, Uint8List> _webMemoryBackups = <String, Uint8List>{};

  @override
  Future<String> writeBackupFile({
    required String fileName,
    required String jsonContent,
  }) async {
    if (PlatformEnv.isWeb) {
      _webMemoryBackups[fileName] = Uint8List.fromList(utf8.encode(jsonContent));
      return 'web-memory://$fileName';
    }
    final Directory tempDir = await getApplicationCacheOrTempDirectory();
    final File outFile = File('${tempDir.path}/$fileName');
    await outFile.writeAsString(jsonContent, flush: true);
    return outFile.path;
  }

  @override
  Future<ShareResultStatus> shareBackupFile({
    required String filePath,
    required String fileName,
    required String subject,
    Rect? sharePositionOrigin,
  }) async {
    final XFile xFile;
    if (PlatformEnv.isWeb || filePath.startsWith('web-memory://')) {
      final Uint8List bytes =
          _webMemoryBackups.remove(fileName) ?? Uint8List(0);
      xFile = XFile.fromData(
        bytes,
        mimeType: 'application/json',
        name: fileName,
      );
    } else {
      xFile = XFile(
        filePath,
        mimeType: 'application/json',
        name: fileName,
      );
    }

    final result = await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[xFile],
        subject: subject,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status;
  }

  @override
  Future<String?> pickBackupJsonContent() async {
    final FilePickerResult? picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) {
      return null;
    }

    final PlatformFile file = picked.files.first;
    final Uint8List? bytes = file.bytes;
    if (bytes != null && bytes.isNotEmpty) {
      try {
        return utf8.decode(bytes);
      } on FormatException {
        throw BackupValidationException(
          code: BackupValidationErrorCode.invalidJson,
          message: T.t('Nieprawidłowy format pliku kopii zapasowej JSON.'),
        );
      }
    }

    final String? path = file.path;
    if (!PlatformEnv.isWeb && path != null && path.isNotEmpty) {
      try {
        return await File(path).readAsString();
      } on FormatException {
        throw BackupValidationException(
          code: BackupValidationErrorCode.invalidJson,
          message: T.t('Nieprawidłowy format pliku kopii zapasowej JSON.'),
        );
      }
    }

    return null;
  }

  @override
  Future<void> writeClipboardText(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Future<String?> readClipboardText() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    return data?.text;
  }
}

Future<Directory> getApplicationCacheOrTempDirectory() =>
    getPlatformTempDirectory();

@immutable
class _ValidatedBackupPayload {
  final int version;
  final DateTime? exportedAt;
  final String checksum;
  final LicenseCategory licenseCategory;
  final AppLanguage language;
  final ThemeMode themeMode;
  final bool hapticsEnabled;
  final bool soundEnabled;
  final DateTime? examDate;
  final DailyStudyGoal dailyGoal;
  final bool onboardingCompleted;
  final bool notificationsEnabled;
  final bool dailyReminderEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final bool streakSaverEnabled;
  final bool wordCountdownEnabled;
  final ExamSimulationMode examSimulationMode;
  final Map<String, Map<int, QuestionProgress>> progressByLicense;
  final Map<String, int> lastIndices;
  final Map<int, int> lastThematicByLicense;
  final List<String> favoriteHints;
  final List<ExamAttempt> examAttempts;
  final Map<int, String> sprintLastResults;
  final Map<int, int> suddenDeathBestStreaks;
  final Map<int, int> suddenDeathLastStreaks;
  final Map<String, String> testResults;
  final double drivingTargetHours;
  final List<DrivingLessonEntry> drivingEntries;
  final Map<String, dynamic>? gamificationRaw;
  final int? roadSignQuizBestScore;
  final int? roadSignQuizBestStreak;
  final List<String>? intersectionsCompletedCards;
  final int restoredQuestionsCount;
  final int restoredAnsweredQuestionsCount;
  final int restoredFavoritesCount;
  final int restoredSm2Count;
  final int restoredExamsCount;

  const _ValidatedBackupPayload({
    required this.version,
    required this.exportedAt,
    required this.checksum,
    required this.licenseCategory,
    required this.language,
    required this.themeMode,
    required this.hapticsEnabled,
    required this.soundEnabled,
    required this.examDate,
    required this.dailyGoal,
    required this.onboardingCompleted,
    required this.notificationsEnabled,
    required this.dailyReminderEnabled,
    required this.dailyReminderHour,
    required this.dailyReminderMinute,
    required this.streakSaverEnabled,
    required this.wordCountdownEnabled,
    required this.examSimulationMode,
    required this.progressByLicense,
    required this.lastIndices,
    required this.lastThematicByLicense,
    required this.favoriteHints,
    required this.examAttempts,
    required this.sprintLastResults,
    required this.suddenDeathBestStreaks,
    required this.suddenDeathLastStreaks,
    required this.testResults,
    required this.drivingTargetHours,
    required this.drivingEntries,
    required this.gamificationRaw,
    required this.roadSignQuizBestScore,
    required this.roadSignQuizBestStreak,
    required this.intersectionsCompletedCards,
    required this.restoredQuestionsCount,
    required this.restoredAnsweredQuestionsCount,
    required this.restoredFavoritesCount,
    required this.restoredSm2Count,
    required this.restoredExamsCount,
  });
}

/// Serwis pełnej kopii zapasowej i przywracania stanu nauki (`ProgressRepository`,
/// `ExamHistoryRepository`, `SpacedRepetitionService`, `DrivingLessonsRepository`,
/// grywalizacji oraz ustawień) w wersjonowanym formacie `.json` z walidacją SHA-256.
class BackupService {
  static const String backupFormatId = 'prawko_pro_backup';
  static const int currentBackupVersion = 1;
  static const String checksumAlgorithm = 'sha256';
  static const String appVersionLabel = '2.0.0+1';

  static const String _roadSignBestScoreKey = 'road_sign_quiz_best_score_v1';
  static const String _roadSignBestStreakKey = 'road_sign_quiz_best_streak_v1';
  static const String _intersectionsCompletedKey =
      'intersections_completed_cards_v1';
  static const String _legacySavedIndicesKey = 'saved_question_indices';
  static const String _legacyFavoriteHintsKey = 'ulubione_podpowiedzi';
  static const String _legacyTaskListKey = 'ListaZadan';
  static const String _progressMigratedKey = 'user_progress_v2_migrated';
  static const int _thematicCategoryCount = 22;

  static final RegExp _testResultKeyPattern = RegExp(
    r'^test_result_kat_\d+_index_-?\d+$',
  );

  static final BackupService instance = BackupService._internal();

  factory BackupService() => instance;

  BackupService._internal();

  @visibleForTesting
  BackupService.detached({
    BackupPlatformGateway? gateway,
    DateTime Function()? nowProvider,
  })  : _gatewayOverride = gateway,
        _nowProvider = nowProvider;

  BackupPlatformGateway? _gatewayOverride;
  DateTime Function()? _nowProvider;

  BackupPlatformGateway get _gateway =>
      _gatewayOverride ?? const PluginBackupPlatformGateway();

  DateTime _now() => _nowProvider?.call() ?? DateTime.now();

  @visibleForTesting
  void configureForTest({
    BackupPlatformGateway? gateway,
    DateTime Function()? nowProvider,
  }) {
    _gatewayOverride = gateway;
    _nowProvider = nowProvider;
  }

  @visibleForTesting
  void resetForTest() {
    _gatewayOverride = null;
    _nowProvider = null;
  }

  /// Generuje nazwę pliku kopii zgodną ze wzorcem `prawko_pro_backup_YYYYMMDD.json`.
  static String generateFileName([DateTime? date]) {
    final DateTime d = date ?? DateTime.now();
    final String y = d.year.toString().padLeft(4, '0');
    final String m = d.month.toString().padLeft(2, '0');
    final String day = d.day.toString().padLeft(2, '0');
    return 'prawko_pro_backup_$y$m$day.json';
  }

  /// Oblicza deterministyczną sumę kontrolną SHA-256 dla kanonicznie posortowanego JSON-a.
  static String computePayloadChecksum(Map<String, dynamic> payload) {
    final Object? canonical = _canonicalValue(payload);
    final String encoded = jsonEncode(canonical);
    return sha256.convert(utf8.encode(encoded)).toString();
  }

  static Object? _canonicalValue(Object? value) {
    if (value is Map) {
      final List<String> keys =
          value.keys.map((dynamic k) => k.toString()).toList()..sort();
      return <String, Object?>{
        for (final String k in keys) k: _canonicalValue(value[k]),
      };
    }
    if (value is List) {
      return value.map<Object?>(_canonicalValue).toList(growable: false);
    }
    if (value is double && value.isFinite && value == value.truncateToDouble()) {
      return value.toInt();
    }
    return value;
  }

  /// Zwraca szybkie statystyki aktualnych danych użytkownika gotowych do zapisania w kopii.
  Future<BackupLocalSnapshotSummary> getLocalSnapshotSummary({
    SharedPreferences? prefs,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DrivingLessonsRepository? drivingLessonsRepository,
  }) async {
    final SharedPreferences targetPrefs =
        prefs ?? await SharedPreferences.getInstance();
    final ProgressRepository progressRepo =
        progressRepository ?? ProgressRepository.instance;
    final ExamHistoryRepository historyRepo =
        examHistoryRepository ?? ExamHistoryRepository.instance;
    final DrivingLessonsRepository lessonsRepo =
        drivingLessonsRepository ?? DrivingLessonsRepository.instance;

    await Future.wait(<Future<void>>[
      progressRepo.ensureInitialized(prefs: targetPrefs),
      historyRepo.ensureInitialized(prefs: targetPrefs),
      lessonsRepo.ensureInitialized(prefs: targetPrefs),
    ]);

    final counts = _countProgressMetrics(progressRepo.currentProgress.progressByLicense);
    final int examsCount = historyRepo.getAttempts().length;
    final int lessonsCount = lessonsRepo.entries.length;

    return BackupLocalSnapshotSummary(
      questionsCount: counts.questionsCount,
      examsCount: examsCount,
      lessonsCount: lessonsCount,
      sm2Count: counts.sm2Count,
      favoritesCount: counts.favoritesCount,
    );
  }

  /// Serializuje cały stan nauki do czytelnego, wersjonowanego dokumentu `.json` z SHA-256.
  Future<BackupExportResult> buildBackupJson({
    SharedPreferences? prefs,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DrivingLessonsRepository? drivingLessonsRepository,
    GamificationService? gamificationService,
    DateTime? exportedAt,
  }) async {
    final SharedPreferences targetPrefs =
        prefs ?? await SharedPreferences.getInstance();
    final ProgressRepository progressRepo =
        progressRepository ?? ProgressRepository.instance;
    final ExamHistoryRepository historyRepo =
        examHistoryRepository ?? ExamHistoryRepository.instance;
    final DrivingLessonsRepository lessonsRepo =
        drivingLessonsRepository ?? DrivingLessonsRepository.instance;
    final GamificationService gamification =
        gamificationService ?? GamificationService.instance;

    await Future.wait(<Future<void>>[
      progressRepo.ensureInitialized(prefs: targetPrefs),
      historyRepo.ensureInitialized(prefs: targetPrefs),
      lessonsRepo.ensureInitialized(prefs: targetPrefs),
      gamification.ensureInitialized(prefs: targetPrefs),
    ]);

    final DateTime timestamp = exportedAt ?? _now();
    final AppSettingsState settings =
        AppSettingsState.fromSharedPreferences(targetPrefs);
    final String rawSimMode =
        targetPrefs.getString(ExamSimulationModeNotifier.prefsKey) ??
            ExamSimulationMode.officialWord.name;
    final ExamSimulationMode simMode =
        rawSimMode == ExamSimulationMode.training.name
            ? ExamSimulationMode.training
            : ExamSimulationMode.officialWord;

    final UserProgressModel progressModel = progressRepo.currentProgress;
    final Map<String, dynamic> progressByLicenseJson = <String, dynamic>{};
    final Map<String, dynamic> sm2RecordsByLicenseJson = <String, dynamic>{};
    final Map<String, int> sm2SummaryCounts = <String, int>{
      'newQuestion': 0,
      'learning': 0,
      'hardMistake': 0,
      'mastered': 0,
    };

    for (final String code in UserProgressModel.supportedLicenses) {
      final Map<int, QuestionProgress> licenseMap =
          progressModel.progressByLicense[code] ?? const <int, QuestionProgress>{};
      final List<int> sortedIds = licenseMap.keys.toList()..sort();

      progressByLicenseJson[code] = <String, dynamic>{
        for (final int qId in sortedIds) qId.toString(): licenseMap[qId]!.toJson(),
      };

      final Map<String, dynamic> sm2LicenseMap = <String, dynamic>{};
      for (final int qId in sortedIds) {
        final QuestionProgress qp = licenseMap[qId]!;
        sm2SummaryCounts[qp.masteryLevel.name] =
            (sm2SummaryCounts[qp.masteryLevel.name] ?? 0) + 1;

        final bool hasSm2Data = qp.masteryLevel != MasteryLevel.newQuestion ||
            qp.repetitions > 0 ||
            qp.easeFactor != SpacedRepetitionState.initialEaseFactor ||
            qp.intervalDays > 0 ||
            qp.nextReviewDate != null;
        if (hasSm2Data) {
          sm2LicenseMap[qId.toString()] = <String, dynamic>{
            'repetitions': qp.repetitions,
            'easeFactor': qp.easeFactor,
            'intervalDays': qp.intervalDays,
            if (qp.nextReviewDate != null)
              'nextReviewDate': qp.nextReviewDate!.toIso8601String(),
            'masteryLevel': qp.masteryLevel.name,
          };
        }
      }
      sm2RecordsByLicenseJson[code] = sm2LicenseMap;
    }

    final Map<String, int> lastThematicByLicense = <String, int>{};
    for (int i = 0; i < UserProgressModel.supportedLicenses.length; i++) {
      final int? lastCat = progressRepo.getLastThematicCategoryIndex(i);
      if (lastCat != null) {
        lastThematicByLicense[i.toString()] = lastCat;
      }
    }

    final List<String> sortedLastKeys = progressModel.lastIndices.keys.toList()
      ..sort();

    final List<ExamAttempt> chronologicalAttempts = historyRepo.getAttempts(
      newestFirst: false,
    );

    final Map<String, dynamic> sprintLastResults = <String, dynamic>{};
    final Map<String, int> suddenDeathBestStreaks = <String, int>{};
    final Map<String, int> suddenDeathLastStreaks = <String, int>{};
    for (int lic = 0; lic < UserProgressModel.supportedLicenses.length; lic++) {
      final String? sprintRaw =
          targetPrefs.getString(ExamFormatStatsStore.sprintLastResultKey(lic));
      if (sprintRaw != null && sprintRaw.isNotEmpty) {
        try {
          final dynamic decodedSprint = jsonDecode(sprintRaw);
          if (decodedSprint is Map<String, dynamic>) {
            sprintLastResults[lic.toString()] = decodedSprint;
          }
        } catch (_) {}
      }
      final int? sdBest = targetPrefs.getInt(
        ExamFormatStatsStore.suddenDeathBestStreakKey(lic),
      );
      if (sdBest != null && sdBest > 0) {
        suddenDeathBestStreaks[lic.toString()] = sdBest;
      }
      final int? sdLast = targetPrefs.getInt(
        ExamFormatStatsStore.suddenDeathLastStreakKey(lic),
      );
      if (sdLast != null && sdLast >= 0) {
        suddenDeathLastStreaks[lic.toString()] = sdLast;
      }
    }

    final Map<String, String> testResults = <String, String>{};
    final List<String> testKeys = targetPrefs
        .getKeys()
        .where(_testResultKeyPattern.hasMatch)
        .toList()
      ..sort();
    for (final String key in testKeys) {
      final String? value = targetPrefs.getString(key);
      if (value != null && value.isNotEmpty) {
        testResults[key] = value;
      }
    }

    Map<String, dynamic>? gamificationRaw;
    final String? rawGam = targetPrefs.getString(GamificationService.storageKey);
    if (rawGam != null && rawGam.isNotEmpty) {
      try {
        final dynamic decodedGam = jsonDecode(rawGam);
        if (decodedGam is Map<String, dynamic>) {
          gamificationRaw = decodedGam;
        }
      } catch (_) {}
    }

    final Map<String, dynamic> payload = <String, dynamic>{
      'settings': <String, dynamic>{
        'licenseCategory': settings.licenseCategory.code,
        'licenseIndex': settings.licenseCategory.legacyIndex,
        'language': settings.language.code,
        'languageIndex': settings.language.legacyIndex,
        'themeMode': settings.themeMode.name,
        'hapticsEnabled': settings.hapticsEnabled,
        'soundEnabled': settings.soundEnabled,
        if (settings.examDate != null)
          'examDate': settings.examDate!.toIso8601String(),
        'dailyGoalMinutes': settings.dailyGoal.minutes,
        'onboardingCompleted': settings.onboardingCompleted,
        'notificationsEnabled': settings.notificationsEnabled,
        'dailyReminderEnabled': settings.dailyReminderEnabled,
        'dailyReminderHour': settings.dailyReminderHour,
        'dailyReminderMinute': settings.dailyReminderMinute,
        'streakSaverEnabled': settings.streakSaverEnabled,
        'wordCountdownEnabled': settings.wordCountdownEnabled,
        'examSimulationMode': simMode.name,
      },
      'progress': <String, dynamic>{
        'byLicense': progressByLicenseJson,
        'lastIndices': <String, int>{
          for (final String key in sortedLastKeys)
            key: progressModel.lastIndices[key]!,
        },
        'lastThematicByLicense': lastThematicByLicense,
        'favoriteHints': progressRepo.getSavedHints(),
      },
      'spacedRepetition': <String, dynamic>{
        'algorithm': 'SM-2',
        'summary': sm2SummaryCounts,
        'recordsByLicense': sm2RecordsByLicenseJson,
      },
      'examHistory': <String, dynamic>{
        'attempts': chronologicalAttempts
            .map((ExamAttempt attempt) => attempt.toJson())
            .toList(growable: false),
        'sprintLastResults': sprintLastResults,
        'suddenDeathBestStreaks': suddenDeathBestStreaks,
        'suddenDeathLastStreaks': suddenDeathLastStreaks,
        'testResults': testResults,
      },
      'drivingLessons': <String, dynamic>{
        'targetHours': lessonsRepo.targetHours,
        'entries': lessonsRepo.entries
            .map((DrivingLessonEntry entry) => entry.toJson())
            .toList(growable: false),
      },
      'gamification': <String, dynamic>{
        if (gamificationRaw != null) 'state': gamificationRaw,
        if (targetPrefs.getInt(_roadSignBestScoreKey) != null)
          'roadSignQuizBestScore': targetPrefs.getInt(_roadSignBestScoreKey),
        if (targetPrefs.getInt(_roadSignBestStreakKey) != null)
          'roadSignQuizBestStreak': targetPrefs.getInt(_roadSignBestStreakKey),
        if (targetPrefs.getStringList(_intersectionsCompletedKey) != null)
          'intersectionsCompletedCards':
              targetPrefs.getStringList(_intersectionsCompletedKey),
      },
    };

    final String checksum = computePayloadChecksum(payload);
    final Map<String, dynamic> document = <String, dynamic>{
      'format': backupFormatId,
      'version': currentBackupVersion,
      'exportedAt': timestamp.toUtc().toIso8601String(),
      'appVersion': appVersionLabel,
      'checksumAlgorithm': checksumAlgorithm,
      'checksum': checksum,
      'payload': payload,
    };

    final String jsonContent = const JsonEncoder.withIndent('  ').convert(document);
    final counts = _countProgressMetrics(progressModel.progressByLicense);

    return BackupExportResult(
      fileName: generateFileName(timestamp),
      filePath: null,
      jsonContent: jsonContent,
      checksum: checksum,
      exportedAt: timestamp,
      shareStatus: ShareResultStatus.unavailable,
      questionsCount: counts.questionsCount,
      examsCount: chronologicalAttempts.length,
      lessonsCount: lessonsRepo.entries.length,
      sm2Count: counts.sm2Count,
      favoritesCount: counts.favoritesCount,
    );
  }

  /// Tworzy plik `prawko_pro_backup_YYYYMMDD.json` i otwiera natywny arkusz udostępniania iOS/Android.
  Future<BackupExportResult> exportAndShareBackup({
    SharedPreferences? prefs,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DrivingLessonsRepository? drivingLessonsRepository,
    GamificationService? gamificationService,
    String? subject,
    Rect? sharePositionOrigin,
  }) async {
    final BackupExportResult built = await buildBackupJson(
      prefs: prefs,
      progressRepository: progressRepository,
      examHistoryRepository: examHistoryRepository,
      drivingLessonsRepository: drivingLessonsRepository,
      gamificationService: gamificationService,
    );

    final String filePath = await _gateway.writeBackupFile(
      fileName: built.fileName,
      jsonContent: built.jsonContent,
    );

    final ShareResultStatus status = await _gateway.shareBackupFile(
      filePath: filePath,
      fileName: built.fileName,
      subject: subject ?? T.t('Kopia zapasowa Nauka Jazdy'),
      sharePositionOrigin: sharePositionOrigin,
    );

    AppLogger.instance.info(
      'Backup',
      'Exported ${built.fileName} (q=${built.questionsCount}, exams=${built.examsCount}, lessons=${built.lessonsCount}, status=${status.name})',
    );

    return BackupExportResult(
      fileName: built.fileName,
      filePath: filePath,
      jsonContent: built.jsonContent,
      checksum: built.checksum,
      exportedAt: built.exportedAt,
      shareStatus: status,
      questionsCount: built.questionsCount,
      examsCount: built.examsCount,
      lessonsCount: built.lessonsCount,
      sm2Count: built.sm2Count,
      favoritesCount: built.favoritesCount,
    );
  }

  /// Eksportuje kopię zapasową JSON bezpośrednio do schowka systemowego.
  Future<BackupExportResult> exportBackupToClipboard({
    SharedPreferences? prefs,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DrivingLessonsRepository? drivingLessonsRepository,
    GamificationService? gamificationService,
  }) async {
    final BackupExportResult built = await buildBackupJson(
      prefs: prefs,
      progressRepository: progressRepository,
      examHistoryRepository: examHistoryRepository,
      drivingLessonsRepository: drivingLessonsRepository,
      gamificationService: gamificationService,
    );
    await _gateway.writeClipboardText(built.jsonContent);
    return built;
  }

  /// Otwiera systemowy selektor pliku `.json`, waliduje kopię i odtwarza postępy.
  /// Zwraca `null`, gdy użytkownik anulował wybór pliku.
  Future<BackupRestoreSummary?> pickAndRestoreBackup({
    SharedPreferences? prefs,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DrivingLessonsRepository? drivingLessonsRepository,
    GamificationService? gamificationService,
    AppSettingsNotifier? settingsNotifier,
    ExamSimulationModeNotifier? simulationModeNotifier,
  }) async {
    final String? rawJson = await _gateway.pickBackupJsonContent();
    if (rawJson == null || rawJson.trim().isEmpty) {
      return null;
    }

    return restoreFromJsonString(
      rawJson,
      prefs: prefs,
      progressRepository: progressRepository,
      examHistoryRepository: examHistoryRepository,
      drivingLessonsRepository: drivingLessonsRepository,
      gamificationService: gamificationService,
      settingsNotifier: settingsNotifier,
      simulationModeNotifier: simulationModeNotifier,
    );
  }

  /// Odczytuje kopię JSON ze schowka systemowego, waliduje ją i odtwarza postępy.
  /// Zwraca `null`, gdy schowek jest pusty.
  Future<BackupRestoreSummary?> restoreFromClipboard({
    SharedPreferences? prefs,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DrivingLessonsRepository? drivingLessonsRepository,
    GamificationService? gamificationService,
    AppSettingsNotifier? settingsNotifier,
    ExamSimulationModeNotifier? simulationModeNotifier,
  }) async {
    final String? raw = await _gateway.readClipboardText();
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }

    return restoreFromJsonString(
      raw,
      prefs: prefs,
      progressRepository: progressRepository,
      examHistoryRepository: examHistoryRepository,
      drivingLessonsRepository: drivingLessonsRepository,
      gamificationService: gamificationService,
      settingsNotifier: settingsNotifier,
      simulationModeNotifier: simulationModeNotifier,
    );
  }

  /// Waliduje strukturę wersji oraz sumę kontrolną SHA-256 i bezpiecznie odtwarza
  /// cały stan użytkownika bez częściowego nadpisywania w razie błędu walidacji.
  Future<BackupRestoreSummary> restoreFromJsonString(
    String rawJson, {
    SharedPreferences? prefs,
    ProgressRepository? progressRepository,
    ExamHistoryRepository? examHistoryRepository,
    DrivingLessonsRepository? drivingLessonsRepository,
    GamificationService? gamificationService,
    AppSettingsNotifier? settingsNotifier,
    ExamSimulationModeNotifier? simulationModeNotifier,
  }) async {
    final _ValidatedBackupPayload validated = _parseAndValidateBackup(rawJson);

    final SharedPreferences targetPrefs =
        prefs ?? await SharedPreferences.getInstance();
    final ProgressRepository progressRepo =
        progressRepository ?? ProgressRepository.instance;
    final ExamHistoryRepository historyRepo =
        examHistoryRepository ?? ExamHistoryRepository.instance;
    final DrivingLessonsRepository lessonsRepo =
        drivingLessonsRepository ?? DrivingLessonsRepository.instance;
    final GamificationService gamification =
        gamificationService ?? GamificationService.instance;

    // 1. Odtworzenie ustawień aplikacji przed synchronizacją repozytoriów.
    await _applySettingsToPrefs(targetPrefs, validated);
    T.syncFromLanguage(validated.language);
    HapticService.syncEnabled(validated.hapticsEnabled);

    // 2. Wyczyszczenie i zapis postępów pytań + SM-2 + indeksów działów.
    await progressRepo.clearAllProgress(prefs: targetPrefs);
    await _applyProgressToPrefs(targetPrefs, validated);
    await targetPrefs.setBool(_progressMigratedKey, true);
    await targetPrefs.setInt(
      DataMigrationService.schemaVersionKey,
      DataMigrationService.currentSchemaVersion,
    );

    // 3. Zapis historii egzaminów oraz statystyk dodatkowych trybów.
    await historyRepo.clearHistory(prefs: targetPrefs);
    await _applyExamHistoryToPrefs(targetPrefs, validated);

    // 4. Zapis Dziennika Moich Jazd.
    await targetPrefs.remove(DrivingLessonsRepository.storageKey);
    await _applyDrivingLessonsToPrefs(targetPrefs, validated);
    lessonsRepo.resetCache();

    // 5. Zapis stanu grywalizacji, quizu ze znaków i skrzyżowań.
    await _applyGamificationToPrefs(targetPrefs, validated);
    gamification.resetCache();

    // 6. Pełna resynchronizacja pamięci podręcznej wszystkich repozytoriów i notifierów.
    await progressRepo.syncFromPrefs(targetPrefs);
    historyRepo.syncFromPrefs(targetPrefs);
    lessonsRepo.syncFromPrefs(
      targetPrefs,
      defaultCategory: validated.licenseCategory,
    );
    gamification.syncFromPrefs(targetPrefs);

    if (settingsNotifier != null) {
      await settingsNotifier.reloadFromPrefs(targetPrefs);
    }
    if (simulationModeNotifier != null) {
      await simulationModeNotifier.reloadFromPrefs(targetPrefs);
    }

    AppLogger.instance.info(
      'Backup',
      'Restored backup v${validated.version} (q=${validated.restoredQuestionsCount}, exams=${validated.restoredExamsCount}, lessons=${validated.drivingEntries.length})',
    );

    return BackupRestoreSummary(
      backupVersion: validated.version,
      exportedAt: validated.exportedAt,
      checksum: validated.checksum,
      licenseCategory: validated.licenseCategory,
      language: validated.language,
      restoredQuestionsCount: validated.restoredQuestionsCount,
      restoredAnsweredQuestionsCount: validated.restoredAnsweredQuestionsCount,
      restoredFavoritesCount: validated.restoredFavoritesCount,
      restoredSm2Count: validated.restoredSm2Count,
      restoredExamsCount: validated.restoredExamsCount,
      restoredLessonsCount: validated.drivingEntries.length,
      settingsRestored: true,
    );
  }

  _ValidatedBackupPayload _parseAndValidateBackup(String rawJson) {
    final String normalizedJson = rawJson.trim().replaceFirst('\uFEFF', '');
    if (normalizedJson.isEmpty) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidJson,
        message: T.t('Nieprawidłowy format pliku kopii zapasowej JSON.'),
      );
    }

    final dynamic decodedRoot;
    try {
      decodedRoot = jsonDecode(normalizedJson);
    } catch (_) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidJson,
        message: T.t('Nieprawidłowy format pliku kopii zapasowej JSON.'),
      );
    }

    if (decodedRoot is! Map<String, dynamic>) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidStructure,
        message: T.t(
          'Nieprawidłowa struktura lub brak numeru wersji pliku kopii zapasowej.',
        ),
      );
    }

    if (decodedRoot['format'] != backupFormatId) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidStructure,
        message: T.t(
          'Nieprawidłowa struktura lub brak numeru wersji pliku kopii zapasowej.',
        ),
      );
    }

    final dynamic rawVersion = decodedRoot['version'];
    if (rawVersion is! int || rawVersion < 1) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidStructure,
        message: T.t(
          'Nieprawidłowa struktura lub brak numeru wersji pliku kopii zapasowej.',
        ),
      );
    }
    if (rawVersion > currentBackupVersion) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.unsupportedVersion,
        foundVersion: rawVersion,
        message: T.tf(
          'Nowsza wersja kopii zapasowej (v{version}) wymaga aktualizacji aplikacji.',
          <String, Object?>{'version': rawVersion},
        ),
      );
    }

    final dynamic rawPayload = decodedRoot['payload'];
    if (rawPayload is! Map) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidStructure,
        message: T.t(
          'Nieprawidłowa struktura lub brak numeru wersji pliku kopii zapasowej.',
        ),
      );
    }
    final Map<String, dynamic> payload = Map<String, dynamic>.from(rawPayload);

    final String? rawAlgo = decodedRoot['checksumAlgorithm']?.toString().trim();
    if (rawAlgo != null && rawAlgo.isNotEmpty && rawAlgo != checksumAlgorithm) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidChecksum,
        message: T.t(
          'Nieprawidłowa suma kontrolna pliku kopii zapasowej. Plik mógł zostać uszkodzony lub zmodyfikowany.',
        ),
      );
    }

    final String rawChecksum =
        decodedRoot['checksum']?.toString().trim().toLowerCase() ?? '';
    if (rawChecksum.isEmpty ||
        rawChecksum != computePayloadChecksum(payload).toLowerCase()) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidChecksum,
        message: T.t(
          'Nieprawidłowa suma kontrolna pliku kopii zapasowej. Plik mógł zostać uszkodzony lub zmodyfikowany.',
        ),
      );
    }

    // Walidacja sekcji głównych pod kątem spójności typów.
    const List<String> sectionNames = <String>[
      'settings',
      'progress',
      'spacedRepetition',
      'examHistory',
      'drivingLessons',
      'gamification',
    ];
    bool hasAnyKnownSection = false;
    for (final String section in sectionNames) {
      if (payload.containsKey(section)) {
        if (payload[section] is! Map) {
          throw BackupValidationException(
            code: BackupValidationErrorCode.invalidStructure,
            message: T.t(
              'Nieprawidłowa struktura lub brak numeru wersji pliku kopii zapasowej.',
            ),
          );
        }
        hasAnyKnownSection = true;
      }
    }
    if (!hasAnyKnownSection) {
      throw BackupValidationException(
        code: BackupValidationErrorCode.invalidStructure,
        message: T.t(
          'Nieprawidłowa struktura lub brak numeru wersji pliku kopii zapasowej.',
        ),
      );
    }

    final DateTime? exportedAt = decodedRoot['exportedAt'] != null
        ? DateTime.tryParse(decodedRoot['exportedAt'].toString())
        : null;

    final Map<String, dynamic> settingsMap = _asStringMap(payload['settings']);
    final Map<String, dynamic> progressMap = _asStringMap(payload['progress']);
    final Map<String, dynamic> sm2Map =
        _asStringMap(payload['spacedRepetition']);
    final Map<String, dynamic> examMap = _asStringMap(payload['examHistory']);
    final Map<String, dynamic> drivingMap =
        _asStringMap(payload['drivingLessons']);
    final Map<String, dynamic> gamificationMap =
        _asStringMap(payload['gamification']);

    // Parsowanie postępów + nakładki SM-2.
    final Map<String, Map<int, QuestionProgress>> progressByLicense =
        _parseProgressByLicense(progressMap, sm2Map);

    final Map<String, int> lastIndices = <String, int>{};
    final Map<String, dynamic> rawLastIndices =
        _asStringMap(progressMap['lastIndices']);
    for (final entry in rawLastIndices.entries) {
      final int? idx = (entry.value as num?)?.toInt();
      if (idx != null && idx >= 0) {
        lastIndices[entry.key] = idx;
      }
    }

    final Map<int, int> lastThematicByLicense = <int, int>{};
    final Map<String, dynamic> rawLastThematic =
        _asStringMap(progressMap['lastThematicByLicense']);
    for (final entry in rawLastThematic.entries) {
      final int? lic = int.tryParse(entry.key);
      final int? thematic = (entry.value as num?)?.toInt();
      if (lic != null &&
          lic >= 0 &&
          lic < UserProgressModel.supportedLicenses.length &&
          thematic != null &&
          thematic >= 0 &&
          thematic < _thematicCategoryCount) {
        lastThematicByLicense[lic] = thematic;
      }
    }

    final List<String> favoriteHints = <String>[];
    final dynamic rawHints = progressMap['favoriteHints'];
    if (rawHints is List) {
      for (final dynamic item in rawHints) {
        final String hint = item?.toString().trim() ?? '';
        if (hint.isNotEmpty && !favoriteHints.contains(hint)) {
          favoriteHints.add(hint);
        }
      }
    }

    // Parsowanie historii egzaminów i statystyk dodatkowych formatów.
    final List<ExamAttempt> attempts = <ExamAttempt>[];
    final dynamic rawAttempts = examMap['attempts'];
    if (rawAttempts is List) {
      for (final dynamic item in rawAttempts) {
        final ExamAttempt? attempt = ExamAttempt.tryFromJson(item);
        if (attempt != null) {
          attempts.add(attempt);
        }
      }
    }

    final Map<int, String> sprintLastResults = <int, String>{};
    final Map<String, dynamic> rawSprint =
        _asStringMap(examMap['sprintLastResults']);
    for (final entry in rawSprint.entries) {
      final int? lic = int.tryParse(entry.key);
      if (lic != null && entry.value is Map) {
        sprintLastResults[lic] = jsonEncode(entry.value);
      }
    }

    final Map<int, int> sdBestStreaks =
        _parseIntMap(examMap['suddenDeathBestStreaks']);
    final Map<int, int> sdLastStreaks =
        _parseIntMap(examMap['suddenDeathLastStreaks']);

    final Map<String, String> testResults = <String, String>{};
    final Map<String, dynamic> rawTestResults =
        _asStringMap(examMap['testResults']);
    for (final entry in rawTestResults.entries) {
      if (_testResultKeyPattern.hasMatch(entry.key) &&
          entry.value != null &&
          entry.value.toString().isNotEmpty) {
        testResults[entry.key] = entry.value.toString();
      }
    }

    // Parsowanie Dziennika Moich Jazd.
    final double rawTargetHours =
        (drivingMap['targetHours'] as num?)?.toDouble() ??
            DrivingLessonsRepository.defaultTargetHours;
    final double drivingTargetHours = rawTargetHours.clamp(1.0, 200.0);
    final List<DrivingLessonEntry> drivingEntries = <DrivingLessonEntry>[];
    final dynamic rawLessons = drivingMap['entries'];
    if (rawLessons is List) {
      for (final dynamic item in rawLessons) {
        if (item is Map) {
          final parsed = DrivingLessonEntry.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.id.isNotEmpty) {
            drivingEntries.add(parsed);
          }
        }
      }
    }

    // Parsowanie ustawień.
    final LicenseCategory licenseCategory = settingsMap['licenseCategory'] != null
        ? LicenseCategory.fromCode(settingsMap['licenseCategory']?.toString())
        : LicenseCategory.fromIndex((settingsMap['licenseIndex'] as num?)?.toInt());
    final AppLanguage language = settingsMap['language'] != null
        ? AppLanguage.fromCode(settingsMap['language']?.toString())
        : AppLanguage.fromIndex((settingsMap['languageIndex'] as num?)?.toInt());
    final ThemeMode themeMode = AppSettingsState.parseThemeMode(
      settingsMap['themeMode']?.toString(),
    );
    final bool hapticsEnabled =
        settingsMap['hapticsEnabled'] is bool ? settingsMap['hapticsEnabled'] as bool : true;
    final bool soundEnabled =
        settingsMap['soundEnabled'] is bool ? settingsMap['soundEnabled'] as bool : true;
    final DateTime? examDate = settingsMap['examDate'] != null
        ? DateTime.tryParse(settingsMap['examDate'].toString())
        : null;
    final DailyStudyGoal dailyGoal = DailyStudyGoal.fromMinutes(
      (settingsMap['dailyGoalMinutes'] as num?)?.toInt(),
    );

    final counts = _countProgressMetrics(progressByLicense);
    final int restoredExamsCount =
        attempts.isNotEmpty ? attempts.length : testResults.length;

    final bool hasAnyUserProgress = counts.questionsCount > 0 ||
        restoredExamsCount > 0 ||
        drivingEntries.isNotEmpty;
    final bool onboardingCompleted =
        (settingsMap['onboardingCompleted'] as bool? ?? false) ||
            hasAnyUserProgress;

    final bool notificationsEnabled =
        settingsMap['notificationsEnabled'] as bool? ?? false;
    final bool dailyReminderEnabled =
        settingsMap['dailyReminderEnabled'] as bool? ?? true;
    final int dailyReminderHour =
        ((settingsMap['dailyReminderHour'] as num?)?.toInt() ??
                AppSettingsState.defaultDailyReminderHour)
            .clamp(0, 23);
    final int dailyReminderMinute =
        ((settingsMap['dailyReminderMinute'] as num?)?.toInt() ??
                AppSettingsState.defaultDailyReminderMinute)
            .clamp(0, 59);
    final bool streakSaverEnabled =
        settingsMap['streakSaverEnabled'] as bool? ?? true;
    final bool wordCountdownEnabled =
        settingsMap['wordCountdownEnabled'] as bool? ?? true;
    final ExamSimulationMode examSimulationMode =
        settingsMap['examSimulationMode'] == ExamSimulationMode.training.name
            ? ExamSimulationMode.training
            : ExamSimulationMode.officialWord;

    final Map<String, dynamic>? gamificationRaw =
        gamificationMap['state'] is Map
            ? Map<String, dynamic>.from(gamificationMap['state'] as Map)
            : null;
    final int? signBestScore =
        (gamificationMap['roadSignQuizBestScore'] as num?)?.toInt();
    final int? signBestStreak =
        (gamificationMap['roadSignQuizBestStreak'] as num?)?.toInt();
    List<String>? intersectionsCompletedCards;
    if (gamificationMap['intersectionsCompletedCards'] is List) {
      intersectionsCompletedCards =
          (gamificationMap['intersectionsCompletedCards'] as List)
              .map((dynamic e) => e.toString())
              .where((String e) => e.isNotEmpty)
              .toList(growable: false);
    }

    return _ValidatedBackupPayload(
      version: rawVersion,
      exportedAt: exportedAt,
      checksum: rawChecksum,
      licenseCategory: licenseCategory,
      language: language,
      themeMode: themeMode,
      hapticsEnabled: hapticsEnabled,
      soundEnabled: soundEnabled,
      examDate: examDate,
      dailyGoal: dailyGoal,
      onboardingCompleted: onboardingCompleted,
      notificationsEnabled: notificationsEnabled,
      dailyReminderEnabled: dailyReminderEnabled,
      dailyReminderHour: dailyReminderHour,
      dailyReminderMinute: dailyReminderMinute,
      streakSaverEnabled: streakSaverEnabled,
      wordCountdownEnabled: wordCountdownEnabled,
      examSimulationMode: examSimulationMode,
      progressByLicense: progressByLicense,
      lastIndices: lastIndices,
      lastThematicByLicense: lastThematicByLicense,
      favoriteHints: favoriteHints,
      examAttempts: attempts,
      sprintLastResults: sprintLastResults,
      suddenDeathBestStreaks: sdBestStreaks,
      suddenDeathLastStreaks: sdLastStreaks,
      testResults: testResults,
      drivingTargetHours: drivingTargetHours,
      drivingEntries: drivingEntries,
      gamificationRaw: gamificationRaw,
      roadSignQuizBestScore: signBestScore,
      roadSignQuizBestStreak: signBestStreak,
      intersectionsCompletedCards: intersectionsCompletedCards,
      restoredQuestionsCount: counts.questionsCount,
      restoredAnsweredQuestionsCount: counts.answeredQuestionsCount,
      restoredFavoritesCount: counts.favoritesCount,
      restoredSm2Count: counts.sm2Count,
      restoredExamsCount: restoredExamsCount,
    );
  }

  Map<String, Map<int, QuestionProgress>> _parseProgressByLicense(
    Map<String, dynamic> progressMap,
    Map<String, dynamic> sm2Map,
  ) {
    final Map<String, Map<int, QuestionProgress>> result =
        <String, Map<int, QuestionProgress>>{
      for (final String code in UserProgressModel.supportedLicenses)
        code: <int, QuestionProgress>{},
    };

    final Map<String, dynamic> rawByLicense =
        _asStringMap(progressMap['byLicense']);
    for (final String code in UserProgressModel.supportedLicenses) {
      final Map<String, dynamic> rawLic = _asStringMap(rawByLicense[code]);
      for (final entry in rawLic.entries) {
        final int? id = int.tryParse(entry.key);
        if (id == null || entry.value is! Map) continue;
        final Map<String, dynamic> jsonMap =
            Map<String, dynamic>.from(entry.value as Map);
        jsonMap['questionId'] ??= id;
        result[code]![id] = QuestionProgress.fromJson(jsonMap);
      }
    }

    // Nakładka z jawnej sekcji spacedRepetition (gdy np. starszy lub ręczny rekord SM-2).
    final Map<String, dynamic> sm2ByLic =
        _asStringMap(sm2Map['recordsByLicense']);
    for (final String code in UserProgressModel.supportedLicenses) {
      final Map<String, dynamic> rawSm2Lic = _asStringMap(sm2ByLic[code]);
      for (final entry in rawSm2Lic.entries) {
        final int? id = int.tryParse(entry.key);
        if (id == null || entry.value is! Map) continue;
        final Map<String, dynamic> sm2Item =
            Map<String, dynamic>.from(entry.value as Map);
        final QuestionProgress existing =
            result[code]![id] ?? QuestionProgress.unseen(id);
        final bool existingHasExplicitSm2 = existing.repetitions > 0 ||
            existing.masteryLevel != MasteryLevel.newQuestion ||
            existing.nextReviewDate != null;
        if (!existingHasExplicitSm2) {
          final DateTime? nextDate = sm2Item['nextReviewDate'] != null
              ? DateTime.tryParse(sm2Item['nextReviewDate'].toString())
              : null;
          result[code]![id] = existing.copyWith(
            repetitions:
                ((sm2Item['repetitions'] as num?)?.toInt() ?? 0).clamp(0, 9999),
            easeFactor: ((sm2Item['easeFactor'] as num?)?.toDouble() ??
                    SpacedRepetitionState.initialEaseFactor)
                .clamp(SpacedRepetitionState.minEaseFactor, 10.0),
            intervalDays:
                ((sm2Item['intervalDays'] as num?)?.toInt() ?? 0).clamp(0, 3650),
            nextReviewDate: nextDate,
            masteryLevel:
                MasteryLevel.fromString(sm2Item['masteryLevel']?.toString()),
          );
        }
      }
    }

    return result;
  }

  Future<void> _applySettingsToPrefs(
    SharedPreferences prefs,
    _ValidatedBackupPayload v,
  ) async {
    await prefs.setInt(
      AppSettingsNotifier.keyLicenseIndex,
      v.licenseCategory.legacyIndex,
    );
    await prefs.setInt(
      AppSettingsNotifier.keyLanguageIndex,
      v.language.legacyIndex,
    );
    await prefs.setString(AppSettingsNotifier.keyThemeMode, v.themeMode.name);
    await prefs.setBool(AppSettingsNotifier.keyHapticsEnabled, v.hapticsEnabled);
    await prefs.setBool(AppSettingsNotifier.keySoundEnabled, v.soundEnabled);
    if (v.examDate != null) {
      await prefs.setString(
        AppSettingsNotifier.keyExamDate,
        v.examDate!.toIso8601String(),
      );
    } else {
      await prefs.remove(AppSettingsNotifier.keyExamDate);
    }
    await prefs.setInt(
      AppSettingsNotifier.keyDailyGoalMinutes,
      v.dailyGoal.minutes,
    );
    await prefs.setBool(
      AppSettingsNotifier.keyOnboardingCompleted,
      v.onboardingCompleted,
    );
    await prefs.setBool(
      AppSettingsNotifier.keyNotificationsEnabled,
      v.notificationsEnabled,
    );
    await prefs.setBool(
      AppSettingsNotifier.keyDailyReminderEnabled,
      v.dailyReminderEnabled,
    );
    await prefs.setInt(
      AppSettingsNotifier.keyDailyReminderHour,
      v.dailyReminderHour,
    );
    await prefs.setInt(
      AppSettingsNotifier.keyDailyReminderMinute,
      v.dailyReminderMinute,
    );
    await prefs.setBool(
      AppSettingsNotifier.keyStreakSaverEnabled,
      v.streakSaverEnabled,
    );
    await prefs.setBool(
      AppSettingsNotifier.keyWordCountdownEnabled,
      v.wordCountdownEnabled,
    );
    await prefs.setString(
      ExamSimulationModeNotifier.prefsKey,
      v.examSimulationMode.name,
    );
  }

  Future<void> _applyProgressToPrefs(
    SharedPreferences prefs,
    _ValidatedBackupPayload v,
  ) async {
    final Set<int> allFavoriteIds = <int>{};
    for (final String code in UserProgressModel.supportedLicenses) {
      final Map<int, QuestionProgress> map =
          v.progressByLicense[code] ?? const <int, QuestionProgress>{};
      for (final entry in map.entries) {
        if (entry.value.isFavorite) {
          allFavoriteIds.add(entry.key);
        }
      }
      final String encoded = jsonEncode(<String, dynamic>{
        for (final entry in map.entries)
          entry.key.toString(): entry.value.toJson(),
      });
      await prefs.setString('user_progress_v2_$code', encoded);
    }

    for (final entry in v.lastIndices.entries) {
      await prefs.setInt(entry.key, entry.value);
    }
    for (final entry in v.lastThematicByLicense.entries) {
      await prefs.setInt(
        ProgressRepository.lastThematicKey(entry.key),
        entry.value,
      );
    }

    final List<int> sortedFavs = allFavoriteIds.toList()..sort();
    await prefs.setStringList(
      _legacySavedIndicesKey,
      sortedFavs.map((int id) => id.toString()).toList(growable: false),
    );
    await prefs.setStringList(_legacyTaskListKey, const <String>[]);
    if (v.favoriteHints.isNotEmpty) {
      await prefs.setStringList(_legacyFavoriteHintsKey, v.favoriteHints);
    }
  }

  Future<void> _applyExamHistoryToPrefs(
    SharedPreferences prefs,
    _ValidatedBackupPayload v,
  ) async {
    for (int lic = 0; lic < UserProgressModel.supportedLicenses.length; lic++) {
      await prefs.remove(ExamFormatStatsStore.sprintLastResultKey(lic));
      await prefs.remove(ExamFormatStatsStore.suddenDeathBestStreakKey(lic));
      await prefs.remove(ExamFormatStatsStore.suddenDeathLastStreakKey(lic));
    }

    final String attemptsJson = jsonEncode(
      v.examAttempts.map((ExamAttempt e) => e.toJson()).toList(growable: false),
    );
    await prefs.setString(ExamHistoryRepository.storageKey, attemptsJson);

    for (final entry in v.sprintLastResults.entries) {
      await prefs.setString(
        ExamFormatStatsStore.sprintLastResultKey(entry.key),
        entry.value,
      );
    }
    for (final entry in v.suddenDeathBestStreaks.entries) {
      await prefs.setInt(
        ExamFormatStatsStore.suddenDeathBestStreakKey(entry.key),
        entry.value,
      );
    }
    for (final entry in v.suddenDeathLastStreaks.entries) {
      await prefs.setInt(
        ExamFormatStatsStore.suddenDeathLastStreakKey(entry.key),
        entry.value,
      );
    }
    for (final entry in v.testResults.entries) {
      await prefs.setString(entry.key, entry.value);
    }
  }

  Future<void> _applyDrivingLessonsToPrefs(
    SharedPreferences prefs,
    _ValidatedBackupPayload v,
  ) async {
    final String payload = jsonEncode(<String, dynamic>{
      'version': 1,
      'targetHours': v.drivingTargetHours,
      'entries': v.drivingEntries
          .map((DrivingLessonEntry e) => e.toJson())
          .toList(growable: false),
    });
    await prefs.setString(DrivingLessonsRepository.storageKey, payload);
  }

  Future<void> _applyGamificationToPrefs(
    SharedPreferences prefs,
    _ValidatedBackupPayload v,
  ) async {
    if (v.gamificationRaw != null) {
      await prefs.setString(
        GamificationService.storageKey,
        jsonEncode(v.gamificationRaw),
      );
    } else {
      await prefs.remove(GamificationService.storageKey);
    }

    if (v.roadSignQuizBestScore != null) {
      await prefs.setInt(_roadSignBestScoreKey, v.roadSignQuizBestScore!);
    } else {
      await prefs.remove(_roadSignBestScoreKey);
    }

    if (v.roadSignQuizBestStreak != null) {
      await prefs.setInt(_roadSignBestStreakKey, v.roadSignQuizBestStreak!);
    } else {
      await prefs.remove(_roadSignBestStreakKey);
    }

    if (v.intersectionsCompletedCards != null) {
      await prefs.setStringList(
        _intersectionsCompletedKey,
        v.intersectionsCompletedCards!,
      );
    } else {
      await prefs.remove(_intersectionsCompletedKey);
    }
  }

  static ({
    int questionsCount,
    int answeredQuestionsCount,
    int favoritesCount,
    int sm2Count,
  }) _countProgressMetrics(
    Map<String, Map<int, QuestionProgress>> progressByLicense,
  ) {
    final Set<int> uniqueQuestions = <int>{};
    final Set<int> uniqueAnswered = <int>{};
    final Set<int> uniqueFavorites = <int>{};
    final Set<int> uniqueSm2 = <int>{};

    for (final Map<int, QuestionProgress> map in progressByLicense.values) {
      for (final QuestionProgress qp in map.values) {
        final bool hasSm2 =
            qp.masteryLevel != MasteryLevel.newQuestion || qp.repetitions > 0;
        if (qp.isAnswered || qp.isFavorite || hasSm2) {
          uniqueQuestions.add(qp.questionId);
        }
        if (qp.isAnswered) {
          uniqueAnswered.add(qp.questionId);
        }
        if (qp.isFavorite) {
          uniqueFavorites.add(qp.questionId);
        }
        if (hasSm2) {
          uniqueSm2.add(qp.questionId);
        }
      }
    }

    return (
      questionsCount: uniqueQuestions.length,
      answeredQuestionsCount: uniqueAnswered.length,
      favoritesCount: uniqueFavorites.length,
      sm2Count: uniqueSm2.length,
    );
  }

  static Map<String, dynamic> _asStringMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return const <String, dynamic>{};
  }

  static Map<int, int> _parseIntMap(dynamic raw) {
    final Map<int, int> out = <int, int>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final int? key = int.tryParse(entry.key.toString());
        final int? value = (entry.value as num?)?.toInt();
        if (key != null && value != null && value >= 0) {
          out[key] = value;
        }
      }
    }
    return out;
  }
}
