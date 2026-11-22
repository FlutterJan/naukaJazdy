import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_gzip_codec.dart';
import 'package:nauka_jazdy/features/osk/services/osk_qr_matrix.dart';

/// Wyjątek rzucany podczas walidacji lub dekodowania pakietu `OSK-SYNC-...`.
class OskCrossDevicePairingException implements Exception {
  final String message;

  const OskCrossDevicePairingException(this.message);

  @override
  String toString() => 'OskCrossDevicePairingException: $message';
}

/// Wynik eksportu stanu nauki kursanta do tokenu `OSK-SYNC-...` i kodu QR.
@immutable
class OskCrossDeviceExportResult {
  final String token;
  final OskCloudSyncSnapshot snapshot;
  final int rawJsonBytes;
  final int compressedBytes;
  final String sha256Signature;
  final OskQrMatrix? qrMatrix;

  const OskCrossDeviceExportResult({
    required this.token,
    required this.snapshot,
    required this.rawJsonBytes,
    required this.compressedBytes,
    required this.sha256Signature,
    this.qrMatrix,
  });

  double get compressionRatioPercent => rawJsonBytes > 0
      ? ((1 - (compressedBytes / rawJsonBytes)) * 100).clamp(0, 99)
      : 0;
}

/// Wynik bezstratnego scalenia (CRDT) odebranego pakietu na drugim urządzeniu.
@immutable
class OskCrossDeviceImportResult {
  final OskCloudSyncSnapshot importedSnapshot;
  final OskCloudSyncSnapshot mergedSnapshot;
  final int passedModulesCount;
  final int completedSlidesCount;
  final int totalStudyMinutes;
  final int internalExamAttemptsCount;
  final int answeredQuestionsCount;
  final int masteredQuestionsCount;
  final int mistakesCount;
  final int favoritesCount;

  const OskCrossDeviceImportResult({
    required this.importedSnapshot,
    required this.mergedSnapshot,
    required this.passedModulesCount,
    required this.completedSlidesCount,
    required this.totalStudyMinutes,
    required this.internalExamAttemptsCount,
    required this.answeredQuestionsCount,
    required this.masteredQuestionsCount,
    required this.mistakesCount,
    required this.favoritesCount,
  });
}

/// Podsumowanie lokalnego stanu kursanta gotowego do przeniesienia między urządzeniami.
@immutable
class OskPairingLocalSummary {
  final String oskAccessCode;
  final String oskSchoolName;
  final int passedModulesCount;
  final int totalModulesCount;
  final int totalStudyMinutes;
  final int internalExamAttemptsCount;
  final int answeredQuestionsCount;
  final int masteredQuestionsCount;
  final int mistakesCount;
  final int favoritesCount;

  const OskPairingLocalSummary({
    required this.oskAccessCode,
    required this.oskSchoolName,
    required this.passedModulesCount,
    required this.totalModulesCount,
    required this.totalStudyMinutes,
    required this.internalExamAttemptsCount,
    required this.answeredQuestionsCount,
    required this.masteredQuestionsCount,
    required this.mistakesCount,
    required this.favoritesCount,
  });
}

/// Serwis Błyskawicznego Parowania i Przenoszenia Postępów Telefon ↔ Laptop.
///
/// Pakuje cały stan kursanta (kod szkoły jazdy, zaliczone moduły 1..15, czas nauki,
/// historię egzaminów wewnętrznych, opanowane pytania, błędy i ulubione) w lekki
/// pakiet `OSK-SYNC-...` (`gzip + base64url` z podpisem integralności SHA-256)
/// oraz scala go na drugim urządzeniu bezstratnym algorytmem [OskProgressMerger].
class OskCrossDevicePairingService {
  static const String tokenPrefix = 'OSK-SYNC-';
  static const String _tokenVersion = '1';
  static const String _hmacSalt = 'OSK_PAIRING_INTEGRITY_2026_V1';

  static final OskCrossDevicePairingService instance =
      OskCrossDevicePairingService._internal();

  factory OskCrossDevicePairingService() => instance;

  OskCrossDevicePairingService._internal({
    OskCourseRepository? courseRepository,
    OskCloudSyncService? cloudSyncService,
    ProgressRepository? progressRepository,
  })  : _courseRepository = courseRepository ?? OskCourseRepository.instance,
        _cloudSyncService = cloudSyncService ?? OskCloudSyncService.instance,
        _progressRepository = progressRepository ?? ProgressRepository.instance;

  /// Izolowana instancja do testów jednostkowych (Urządzenie A vs Urządzenie B).
  @visibleForTesting
  OskCrossDevicePairingService.detached({
    required OskCourseRepository courseRepository,
    required OskCloudSyncService cloudSyncService,
    ProgressRepository? progressRepository,
  })  : _courseRepository = courseRepository,
        _cloudSyncService = cloudSyncService,
        _progressRepository = progressRepository;

  final OskCourseRepository _courseRepository;
  final OskCloudSyncService _cloudSyncService;
  final ProgressRepository? _progressRepository;

  /// Buduje kompletny snapshot z postępów kursu OSK, pytań, błędów i ulubionych.
  OskCloudSyncSnapshot buildCurrentSnapshot({DateTime? now}) {
    final OskStudentCourseProgress courseProgress = _courseRepository.progress;
    final Map<int, OskSyncedQuestionRecord> combinedQuestions =
        Map<int, OskSyncedQuestionRecord>.from(
      _cloudSyncService.syncedQuestionRecords,
    );

    final ProgressRepository? progressRepo = _progressRepository;
    if (progressRepo != null && progressRepo.isInitialized) {
      final UserProgressModel userProgress = progressRepo.currentProgress;
      final String licenseCode = progressRepo.selectedLicenseCode;
      final Map<int, QuestionProgress> licenseQuestions =
          userProgress.progressByLicense[licenseCode] ??
              const <int, QuestionProgress>{};
      for (final QuestionProgress qp in licenseQuestions.values) {
        if (!qp.isAnswered && !qp.isFavorite && qp.mistakeCount == 0) {
          continue;
        }
        final int qpUpdatedMs = qp.lastAnsweredAt?.millisecondsSinceEpoch ??
            courseProgress.updatedAt?.millisecondsSinceEpoch ??
            1;
        final OskSyncedQuestionRecord candidate = OskSyncedQuestionRecord(
          questionId: qp.questionId,
          status: qp.status,
          isMastered: qp.masteryLevel == MasteryLevel.mastered,
          isFavorite: qp.isFavorite,
          mistakeCount: qp.mistakeCount,
          updatedAtMs: qpUpdatedMs,
        );
        final OskSyncedQuestionRecord? existing =
            combinedQuestions[qp.questionId];
        if (existing == null || candidate.updatedAtMs > existing.updatedAtMs) {
          combinedQuestions[qp.questionId] = candidate;
        } else {
          combinedQuestions[qp.questionId] = OskSyncedQuestionRecord(
            questionId: qp.questionId,
            status: existing.status,
            isMastered: existing.isMastered || candidate.isMastered,
            isFavorite: existing.isFavorite || candidate.isFavorite,
            mistakeCount: existing.mistakeCount > candidate.mistakeCount
                ? existing.mistakeCount
                : candidate.mistakeCount,
            updatedAtMs: existing.updatedAtMs,
          );
        }
      }
    }

    final int effectiveTimestamp =
        (now ?? courseProgress.updatedAt ?? DateTime.now())
            .millisecondsSinceEpoch;

    return OskCloudSyncSnapshot.fromCourseProgress(
      courseProgress,
      answeredQuestions: combinedQuestions,
      updatedAtMs: effectiveTimestamp,
    );
  }

  /// Zwraca czytelne podsumowanie aktualnego stanu kursanta na tym urządzeniu.
  OskPairingLocalSummary getLocalSummary() {
    final OskCloudSyncSnapshot snapshot = buildCurrentSnapshot();
    final OskStudentCourseProgress course = snapshot.toCourseProgress(
      curriculum: _courseRepository.curriculum,
    );
    final int mistakesCount = snapshot.answeredQuestions.values
        .where(
          (OskSyncedQuestionRecord r) =>
              r.status == QuestionStatus.wrong || r.mistakeCount > 0,
        )
        .length;

    return OskPairingLocalSummary(
      oskAccessCode: snapshot.oskAccessCode,
      oskSchoolName: snapshot.oskSchoolName,
      passedModulesCount: _countPassedModules(course),
      totalModulesCount: OskCourseCurriculumModel.totalModulesCount,
      totalStudyMinutes: (course.totalActiveStudySeconds / 60).floor(),
      internalExamAttemptsCount: snapshot.internalExamAttempts.length,
      answeredQuestionsCount: snapshot.answeredQuestions.length,
      masteredQuestionsCount: snapshot.masteredQuestions.length,
      mistakesCount: mistakesCount,
      favoritesCount: snapshot.favorites.length,
    );
  }

  /// Eksportuje cały stan kursanta do skompresowanego tokenu `OSK-SYNC-...` + kodu QR.
  OskCrossDeviceExportResult exportSyncPackage({
    DateTime? now,
    bool includeQrMatrix = true,
  }) {
    final OskCloudSyncSnapshot snapshot = buildCurrentSnapshot(now: now);
    final String jsonString = jsonEncode(snapshot.toJson());
    final List<int> rawBytes = utf8.encode(jsonString);
    final Uint8List gzipBytes = OskGzipCodec.encode(rawBytes);
    final String encodedPayload =
        base64Url.encode(gzipBytes).replaceAll('=', '');
    final String signature = _computeIntegritySignature(encodedPayload);
    final String token = '$tokenPrefix$_tokenVersion.$encodedPayload.$signature';

    OskQrMatrix? qrMatrix;
    if (includeQrMatrix) {
      try {
        qrMatrix = OskQrMatrix.fromText(token);
      } on ArgumentError {
        qrMatrix = null;
      }
    }

    return OskCrossDeviceExportResult(
      token: token,
      snapshot: snapshot,
      rawJsonBytes: rawBytes.length,
      compressedBytes: gzipBytes.length,
      sha256Signature: signature,
      qrMatrix: qrMatrix,
    );
  }

  /// Generuje czytelny plik JSON z podpisem integralności SHA-256 do zapisu/udostępnienia.
  String buildExportJsonFileContent({DateTime? now}) {
    final OskCrossDeviceExportResult exportResult = exportSyncPackage(
      now: now,
      includeQrMatrix: false,
    );
    final Map<String, dynamic> filePayload = <String, dynamic>{
      'format': 'OSK-SYNC-FILE-V1',
      'exportedAt': DateTime.now().toIso8601String(),
      'sha256Signature': exportResult.sha256Signature,
      'syncToken': exportResult.token,
      'snapshot': exportResult.snapshot.toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(filePayload);
  }

  /// Dekoduje, weryfikuje podpis SHA-256 i rozpakowuje token `OSK-SYNC-...`
  /// (lub zawartość pliku JSON z polem `syncToken`).
  OskCloudSyncSnapshot parseAndVerifyToken(String rawInput) {
    final String trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      throw const OskCrossDevicePairingException(
        'Wklej kod synchronizacji OSK-SYNC-... z drugiego urządzenia.',
      );
    }

    String token = trimmed;
    if (trimmed.startsWith('{')) {
      try {
        final dynamic decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          if (decoded['syncToken'] is String) {
            token = (decoded['syncToken'] as String).trim();
          } else if (decoded['snapshot'] is Map<String, dynamic>) {
            return OskCloudSyncSnapshot.fromJson(
              decoded['snapshot'] as Map<String, dynamic>,
            );
          }
        }
      } on FormatException {
        throw const OskCrossDevicePairingException(
          'Nieprawidłowy format pliku stanu OSK.',
        );
      }
    }

    if (!token.startsWith(tokenPrefix)) {
      throw const OskCrossDevicePairingException(
        'Kod synchronizacji musi zaczynać się od prefiksu OSK-SYNC-.',
      );
    }

    final String body = token.substring(tokenPrefix.length);
    final List<String> parts = body.split('.');
    if (parts.length != 3) {
      throw const OskCrossDevicePairingException(
        'Niekompletny lub uszkodzony kod synchronizacji OSK-SYNC-.',
      );
    }

    final String version = parts[0];
    final String encodedPayload = parts[1];
    final String providedSignature = parts[2];

    if (version != _tokenVersion || encodedPayload.isEmpty) {
      throw const OskCrossDevicePairingException(
        'Nieobsługiwana wersja pakietu synchronizacji OSK.',
      );
    }

    final String expectedSignature = _computeIntegritySignature(encodedPayload);
    if (providedSignature != expectedSignature) {
      throw const OskCrossDevicePairingException(
        'Błąd weryfikacji podpisu SHA-256 — kod jest niekompletny lub został zmodyfikowany.',
      );
    }

    try {
      final String normalizedBase64 = base64Url.normalize(encodedPayload);
      final Uint8List compressedBytes = base64Url.decode(normalizedBase64);
      final Uint8List decompressedBytes = OskGzipCodec.decode(compressedBytes);
      final String jsonString = utf8.decode(decompressedBytes);
      final dynamic decodedJson = jsonDecode(jsonString);
      if (decodedJson is! Map<String, dynamic>) {
        throw const OskCrossDevicePairingException(
          'Pakiet synchronizacji nie zawiera poprawnego obiektu stanu kursanta.',
        );
      }
      return OskCloudSyncSnapshot.fromJson(decodedJson);
    } on OskCrossDevicePairingException {
      rethrow;
    } on FormatException catch (e) {
      throw OskCrossDevicePairingException(
        'Nie udało się rozpakować pakietu GZIP/JSON: ${e.message}',
      );
    }
  }

  /// Odbiera token z drugiego urządzenia, scala dane przez [OskProgressMerger] (CRDT)
  /// i zapisuje połączony postęp bez utraty żadnych danych z obu urządzeń.
  Future<OskCrossDeviceImportResult> importSyncPackage(String rawInput) async {
    final OskCloudSyncSnapshot importedSnapshot = parseAndVerifyToken(rawInput);
    final OskCloudSyncSnapshot localSnapshot = buildCurrentSnapshot();

    final OskCloudSyncSnapshot merged = OskProgressMerger.merge(
      localSnapshot,
      importedSnapshot,
    );

    // 1. Zastosuj scalone rekordy pytań w serwisie synchronizacji chmurowej.
    for (final OskSyncedQuestionRecord record
        in merged.answeredQuestions.values) {
      _cloudSyncService.recordLocalQuestionProgress(record);
    }

    // 2. Zastosuj scalony stan kursu OSK (moduły 1..15, czas nauki, egzaminy, kod szkoły).
    final OskStudentCourseProgress mergedCourse = merged.toCourseProgress(
      curriculum: _courseRepository.curriculum,
    );
    await _courseRepository.replaceProgress(mergedCourse);

    // 3. Zastosuj pytania/ulubione do ProgressRepository (jeśli zainicjalizowane).
    await _applyQuestionsToProgressRepository(merged.answeredQuestions);

    final int mistakesCount = merged.answeredQuestions.values
        .where(
          (OskSyncedQuestionRecord r) =>
              r.status == QuestionStatus.wrong || r.mistakeCount > 0,
        )
        .length;

    return OskCrossDeviceImportResult(
      importedSnapshot: importedSnapshot,
      mergedSnapshot: merged,
      passedModulesCount: _countPassedModules(mergedCourse),
      completedSlidesCount: merged.completedSlideIds.length,
      totalStudyMinutes: (mergedCourse.totalActiveStudySeconds / 60).floor(),
      internalExamAttemptsCount: merged.internalExamAttempts.length,
      answeredQuestionsCount: merged.answeredQuestions.length,
      masteredQuestionsCount: merged.masteredQuestions.length,
      mistakesCount: mistakesCount,
      favoritesCount: merged.favorites.length,
    );
  }

  Future<void> _applyQuestionsToProgressRepository(
    Map<int, OskSyncedQuestionRecord> records,
  ) async {
    final ProgressRepository? repo = _progressRepository;
    if (repo == null || !repo.isInitialized || records.isEmpty) {
      return;
    }
    final String licenseCode = repo.selectedLicenseCode;
    final Map<int, QuestionProgress> existingMap =
        repo.currentProgress.progressByLicense[licenseCode] ??
            const <int, QuestionProgress>{};

    for (final OskSyncedQuestionRecord rec in records.values) {
      final QuestionProgress? existing = existingMap[rec.questionId];
      if (rec.isAnswered) {
        final int existingMs =
            existing?.lastAnsweredAt?.millisecondsSinceEpoch ?? 0;
        if (existing == null || rec.updatedAtMs > existingMs) {
          await repo.recordQuestionAnswer(
            licenseCode: licenseCode,
            questionId: rec.questionId,
            isCorrect: rec.status == QuestionStatus.correct,
            answeredAt: rec.updatedAtMs > 0
                ? DateTime.fromMillisecondsSinceEpoch(rec.updatedAtMs)
                : null,
          );
        }
      }
      if (rec.isFavorite && !(existing?.isFavorite ?? false)) {
        await repo.setFavorite(
          licenseCode: licenseCode,
          questionId: rec.questionId,
          isFavorite: true,
        );
      }
    }
  }

  int _countPassedModules(OskStudentCourseProgress course) {
    int count = 0;
    for (int m = 1; m <= OskCourseCurriculumModel.totalModulesCount; m++) {
      final int score = course.moduleQuizBestScores[m] ?? 0;
      if (score >= OskCourseCurriculumModel.defaultPassingQuizPercent) {
        count++;
      }
    }
    return count;
  }

  String _computeIntegritySignature(String encodedPayload) {
    final List<int> digestBytes = sha256
        .convert(utf8.encode('$_hmacSalt:$_tokenVersion:$encodedPayload'))
        .bytes;
    final StringBuffer hex = StringBuffer();
    for (int i = 0; i < 8; i++) {
      hex.write(digestBytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return hex.toString();
  }
}

/// Provider singletonu [OskCrossDevicePairingService].
final oskCrossDevicePairingServiceProvider =
    Provider<OskCrossDevicePairingService>((Ref ref) {
  ref.watch(sharedPreferencesProvider);
  ref.watch(oskCloudSyncServiceProvider);
  return OskCrossDevicePairingService.instance;
});
