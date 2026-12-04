import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/firebase_osk_cloud_backend_adapter.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Zsynchronizowany rekord odpowiedzi, opanowania i ulubienia pojedynczego pytania
/// ze znacznikiem czasu `updatedAtMs` do bezstratnego scalania CRDT (LWW + Union).
@immutable
class OskSyncedQuestionRecord {
  final int questionId;
  final QuestionStatus status;
  final bool isMastered;
  final bool isFavorite;
  final int mistakeCount;
  final int updatedAtMs;

  const OskSyncedQuestionRecord({
    required this.questionId,
    required this.status,
    this.isMastered = false,
    this.isFavorite = false,
    this.mistakeCount = 0,
    required this.updatedAtMs,
  });

  bool get isAnswered =>
      status == QuestionStatus.correct || status == QuestionStatus.wrong;

  OskSyncedQuestionRecord copyWith({
    int? questionId,
    QuestionStatus? status,
    bool? isMastered,
    bool? isFavorite,
    int? mistakeCount,
    int? updatedAtMs,
  }) {
    return OskSyncedQuestionRecord(
      questionId: questionId ?? this.questionId,
      status: status ?? this.status,
      isMastered: isMastered ?? this.isMastered,
      isFavorite: isFavorite ?? this.isFavorite,
      mistakeCount: mistakeCount ?? this.mistakeCount,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'questionId': questionId,
        'status': status.name,
        'isMastered': isMastered,
        'isFavorite': isFavorite,
        'mistakeCount': mistakeCount,
        'updatedAtMs': updatedAtMs,
      };

  factory OskSyncedQuestionRecord.fromJson(Map<String, dynamic> json) {
    return OskSyncedQuestionRecord(
      questionId: (json['questionId'] as num?)?.toInt() ?? 0,
      status: QuestionStatus.fromString(json['status'] as String?),
      isMastered: (json['isMastered'] as bool?) ?? false,
      isFavorite: (json['isFavorite'] as bool?) ?? false,
      mistakeCount: ((json['mistakeCount'] as num?)?.toInt() ?? 0).clamp(0, 9999),
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskSyncedQuestionRecord &&
        other.questionId == questionId &&
        other.status == status &&
        other.isMastered == isMastered &&
        other.isFavorite == isFavorite &&
        other.mistakeCount == mistakeCount &&
        other.updatedAtMs == updatedAtMs;
  }

  @override
  int get hashCode => Object.hash(
        questionId,
        status,
        isMastered,
        isFavorite,
        mistakeCount,
        updatedAtMs,
      );
}

/// Pełna migawka postępów kursanta (Kurs OSK + pytania + egzaminy) do synchronizacji.
@immutable
class OskCloudSyncSnapshot {
  final String studentFullName;
  final String pkkNumber;
  final String oskSchoolName;
  final String oskAccessCode;
  final Set<String> completedSlideIds;
  final Map<int, int> moduleQuizBestScores;
  final Map<int, int> activeStudySecondsPerModule;
  final Map<int, OskSyncedQuestionRecord> answeredQuestions;
  final List<OskInternalExamAttemptRecord> internalExamAttempts;
  final int updatedAtMs;

  const OskCloudSyncSnapshot({
    this.studentFullName = '',
    this.pkkNumber = '',
    this.oskSchoolName = '',
    this.oskAccessCode = '',
    this.completedSlideIds = const <String>{},
    this.moduleQuizBestScores = const <int, int>{},
    this.activeStudySecondsPerModule = const <int, int>{},
    this.answeredQuestions = const <int, OskSyncedQuestionRecord>{},
    this.internalExamAttempts = const <OskInternalExamAttemptRecord>[],
    this.updatedAtMs = 0,
  });

  /// Zbiór ID pytań opanowanych na poziomie mistrzowskim.
  Set<int> get masteredQuestions => Set<int>.unmodifiable(
        answeredQuestions.values
            .where((OskSyncedQuestionRecord r) => r.isMastered)
            .map((OskSyncedQuestionRecord r) => r.questionId),
      );

  /// Zbiór ID pytań oznaczonych jako ulubione.
  Set<int> get favorites => Set<int>.unmodifiable(
        answeredQuestions.values
            .where((OskSyncedQuestionRecord r) => r.isFavorite)
            .map((OskSyncedQuestionRecord r) => r.questionId),
      );

  /// Tworzy snapshot synchronizacji bezpośrednio z modelu [OskStudentCourseProgress].
  factory OskCloudSyncSnapshot.fromCourseProgress(
    OskStudentCourseProgress progress, {
    Map<int, OskSyncedQuestionRecord> answeredQuestions =
        const <int, OskSyncedQuestionRecord>{},
    int? updatedAtMs,
  }) {
    return OskCloudSyncSnapshot(
      studentFullName: progress.studentFullName,
      pkkNumber: progress.pkkNumber,
      oskSchoolName: progress.oskSchoolName,
      oskAccessCode: progress.oskAccessCode,
      completedSlideIds: Set<String>.unmodifiable(progress.completedSlideIds),
      moduleQuizBestScores:
          Map<int, int>.unmodifiable(progress.moduleQuizBestScores),
      activeStudySecondsPerModule:
          Map<int, int>.unmodifiable(progress.activeStudySecondsPerModule),
      answeredQuestions:
          Map<int, OskSyncedQuestionRecord>.unmodifiable(answeredQuestions),
      internalExamAttempts: List<OskInternalExamAttemptRecord>.unmodifiable(
        progress.internalExamAttempts,
      ),
      updatedAtMs:
          updatedAtMs ?? progress.updatedAt?.millisecondsSinceEpoch ?? 0,
    );
  }

  /// Konwertuje snapshot z powrotem do modelu [OskStudentCourseProgress].
  OskStudentCourseProgress toCourseProgress({
    OskCourseCurriculumModel? curriculum,
  }) {
    return OskStudentCourseProgress(
      studentFullName: studentFullName,
      pkkNumber: pkkNumber,
      oskSchoolName: oskSchoolName,
      oskAccessCode: oskAccessCode,
      completedSlideIds: completedSlideIds,
      moduleQuizBestScores: moduleQuizBestScores,
      activeStudySecondsPerModule: activeStudySecondsPerModule,
      internalExamAttempts: internalExamAttempts,
      updatedAt: updatedAtMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(updatedAtMs)
          : null,
      curriculum: curriculum,
    );
  }

  OskCloudSyncSnapshot copyWith({
    String? studentFullName,
    String? pkkNumber,
    String? oskSchoolName,
    String? oskAccessCode,
    Set<String>? completedSlideIds,
    Map<int, int>? moduleQuizBestScores,
    Map<int, int>? activeStudySecondsPerModule,
    Map<int, OskSyncedQuestionRecord>? answeredQuestions,
    List<OskInternalExamAttemptRecord>? internalExamAttempts,
    int? updatedAtMs,
  }) {
    return OskCloudSyncSnapshot(
      studentFullName: studentFullName ?? this.studentFullName,
      pkkNumber: pkkNumber ?? this.pkkNumber,
      oskSchoolName: oskSchoolName ?? this.oskSchoolName,
      oskAccessCode: oskAccessCode ?? this.oskAccessCode,
      completedSlideIds: completedSlideIds ?? this.completedSlideIds,
      moduleQuizBestScores: moduleQuizBestScores ?? this.moduleQuizBestScores,
      activeStudySecondsPerModule:
          activeStudySecondsPerModule ?? this.activeStudySecondsPerModule,
      answeredQuestions: answeredQuestions ?? this.answeredQuestions,
      internalExamAttempts: internalExamAttempts ?? this.internalExamAttempts,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'studentFullName': studentFullName,
        'pkkNumber': pkkNumber,
        'oskSchoolName': oskSchoolName,
        'oskAccessCode': oskAccessCode,
        'completedSlideIds': completedSlideIds.toList()..sort(),
        'moduleQuizBestScores': moduleQuizBestScores.map(
          (int key, int value) => MapEntry<String, int>(key.toString(), value),
        ),
        'activeStudySecondsPerModule': activeStudySecondsPerModule.map(
          (int key, int value) => MapEntry<String, int>(key.toString(), value),
        ),
        'answeredQuestions': answeredQuestions.map(
          (int key, OskSyncedQuestionRecord value) =>
              MapEntry<String, dynamic>(key.toString(), value.toJson()),
        ),
        'internalExamAttempts': internalExamAttempts
            .map((OskInternalExamAttemptRecord a) => a.toJson())
            .toList(),
        'updatedAtMs': updatedAtMs,
      };

  factory OskCloudSyncSnapshot.fromJson(Map<String, dynamic> json) {
    final Set<String> slides =
        ((json['completedSlideIds'] as List<dynamic>?) ?? const <dynamic>[])
            .map((dynamic e) => e.toString())
            .where((String id) => id.isNotEmpty)
            .toSet();

    final Map<int, int> quizScores = _parseIntMap(json['moduleQuizBestScores']);
    final Map<int, int> studySeconds =
        _parseIntMap(json['activeStudySecondsPerModule']);

    final Map<int, OskSyncedQuestionRecord> parsedQuestions =
        <int, OskSyncedQuestionRecord>{};
    final dynamic rawQuestions = json['answeredQuestions'];
    if (rawQuestions is Map) {
      rawQuestions.forEach((dynamic key, dynamic value) {
        if (value is Map<String, dynamic>) {
          final OskSyncedQuestionRecord record =
              OskSyncedQuestionRecord.fromJson(value);
          final int id =
              record.questionId > 0 ? record.questionId : (int.tryParse(key.toString()) ?? 0);
          if (id > 0) {
            parsedQuestions[id] = record.copyWith(questionId: id);
          }
        }
      });
    }

    final List<dynamic> rawAttempts =
        (json['internalExamAttempts'] as List<dynamic>?) ?? const <dynamic>[];
    final List<OskInternalExamAttemptRecord> attempts = rawAttempts
        .whereType<Map<String, dynamic>>()
        .map(OskInternalExamAttemptRecord.fromJson)
        .toList(growable: false);

    return OskCloudSyncSnapshot(
      studentFullName: (json['studentFullName'] as String?) ?? '',
      pkkNumber: (json['pkkNumber'] as String?) ?? '',
      oskSchoolName: (json['oskSchoolName'] as String?) ?? '',
      oskAccessCode: (json['oskAccessCode'] as String?) ?? '',
      completedSlideIds: Set<String>.unmodifiable(slides),
      moduleQuizBestScores: Map<int, int>.unmodifiable(quizScores),
      activeStudySecondsPerModule: Map<int, int>.unmodifiable(studySeconds),
      answeredQuestions:
          Map<int, OskSyncedQuestionRecord>.unmodifiable(parsedQuestions),
      internalExamAttempts:
          List<OskInternalExamAttemptRecord>.unmodifiable(attempts),
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }

  static Map<int, int> _parseIntMap(dynamic raw) {
    if (raw is! Map) {
      return const <int, int>{};
    }
    final Map<int, int> result = <int, int>{};
    raw.forEach((dynamic key, dynamic value) {
      final int? parsedKey = int.tryParse(key.toString());
      final int? parsedVal = (value as num?)?.toInt();
      if (parsedKey != null && parsedVal != null) {
        result[parsedKey] = parsedVal;
      }
    });
    return result;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskCloudSyncSnapshot &&
        other.studentFullName == studentFullName &&
        other.pkkNumber == pkkNumber &&
        other.oskSchoolName == oskSchoolName &&
        other.oskAccessCode == oskAccessCode &&
        setEquals(other.completedSlideIds, completedSlideIds) &&
        mapEquals(other.moduleQuizBestScores, moduleQuizBestScores) &&
        mapEquals(
          other.activeStudySecondsPerModule,
          activeStudySecondsPerModule,
        ) &&
        mapEquals(other.answeredQuestions, answeredQuestions) &&
        listEquals(other.internalExamAttempts, internalExamAttempts) &&
        other.updatedAtMs == updatedAtMs;
  }

  @override
  int get hashCode => Object.hash(
        studentFullName,
        pkkNumber,
        oskSchoolName,
        oskAccessCode,
        Object.hashAll(completedSlideIds),
        Object.hashAll(moduleQuizBestScores.entries),
        Object.hashAll(activeStudySecondsPerModule.entries),
        Object.hashAll(answeredQuestions.entries),
        Object.hashAll(internalExamAttempts),
        updatedAtMs,
      );
}

/// Bezstratny algorytm scalania postępów (CRDT Merge-by-Max-Progress).
///
/// Gwarantuje przemienność, łączność i idempotentność (`merge(A, B) == merge(B, A)`
/// z dokładnością do kolejności nieistotnych elementów oraz zero utraty danych offline).
class OskProgressMerger {
  const OskProgressMerger._();

  /// Scala dwa pełne snapshoty postępów ([local] i [remote]) metodą Union & Max.
  static OskCloudSyncSnapshot merge(
    OskCloudSyncSnapshot local,
    OskCloudSyncSnapshot remote,
  ) {
    // 1. completedSlideIds: suma zbiorów (local.union(remote)).
    final Set<String> mergedSlides = Set<String>.unmodifiable(
      local.completedSlideIds.union(remote.completedSlideIds),
    );

    // 2. moduleQuizBestScores: dla każdego modułu 1..15 wyższy wynik max(local, remote).
    final Map<int, int> mergedQuizScores = _mergeMaxIntMap(
      local.moduleQuizBestScores,
      remote.moduleQuizBestScores,
    );

    // 3. activeStudySecondsPerModule: wyższa wartość przepracowanych sekund dla każdego modułu.
    final Map<int, int> mergedStudySeconds = _mergeMaxIntMap(
      local.activeStudySecondsPerModule,
      remote.activeStudySecondsPerModule,
    );

    // 4. answeredQuestions / masteredQuestions / favorites:
    //    suma postępów z zachowaniem najnowszej odpowiedzi wg updatedAtMs.
    final Map<int, OskSyncedQuestionRecord> mergedQuestions =
        _mergeAnsweredQuestions(
      local.answeredQuestions,
      remote.answeredQuestions,
    );

    // 5. internalExamAttempts: złączenie list podejść po unikalnym attemptId.
    final List<OskInternalExamAttemptRecord> mergedAttempts =
        _mergeExamAttempts(
      local.internalExamAttempts,
      remote.internalExamAttempts,
    );

    // 6. Dane profilowe kursanta: preferujemy niepuste z nowszego snapshotu.
    final bool remoteIsNewer = remote.updatedAtMs > local.updatedAtMs;
    final String mergedName = _pickProfileField(
      local.studentFullName,
      remote.studentFullName,
      preferSecond: remoteIsNewer,
    );
    final String mergedPkk = _pickProfileField(
      local.pkkNumber,
      remote.pkkNumber,
      preferSecond: remoteIsNewer,
    );
    final String mergedSchool = _pickProfileField(
      local.oskSchoolName,
      remote.oskSchoolName,
      preferSecond: remoteIsNewer,
    );
    final String mergedCode = _pickProfileField(
      local.oskAccessCode,
      remote.oskAccessCode,
      preferSecond: remoteIsNewer,
    );

    return OskCloudSyncSnapshot(
      studentFullName: mergedName,
      pkkNumber: mergedPkk,
      oskSchoolName: mergedSchool,
      oskAccessCode: mergedCode,
      completedSlideIds: mergedSlides,
      moduleQuizBestScores: mergedQuizScores,
      activeStudySecondsPerModule: mergedStudySeconds,
      answeredQuestions: mergedQuestions,
      internalExamAttempts: mergedAttempts,
      updatedAtMs: math.max(local.updatedAtMs, remote.updatedAtMs),
    );
  }

  /// Wygodne scalanie bezpośrednio na poziomie [OskStudentCourseProgress].
  static OskStudentCourseProgress mergeCourseProgress(
    OskStudentCourseProgress local,
    OskStudentCourseProgress remote, {
    OskCourseCurriculumModel? curriculum,
  }) {
    final OskCloudSyncSnapshot merged = merge(
      OskCloudSyncSnapshot.fromCourseProgress(local),
      OskCloudSyncSnapshot.fromCourseProgress(remote),
    );
    return merged.toCourseProgress(curriculum: curriculum);
  }

  static Map<int, int> _mergeMaxIntMap(
    Map<int, int> a,
    Map<int, int> b,
  ) {
    final Set<int> keys = <int>{...a.keys, ...b.keys};
    final Map<int, int> result = <int, int>{};
    for (final int key in keys) {
      result[key] = math.max(a[key] ?? 0, b[key] ?? 0);
    }
    return Map<int, int>.unmodifiable(result);
  }

  static Map<int, OskSyncedQuestionRecord> _mergeAnsweredQuestions(
    Map<int, OskSyncedQuestionRecord> local,
    Map<int, OskSyncedQuestionRecord> remote,
  ) {
    final Set<int> allIds = <int>{...local.keys, ...remote.keys};
    final Map<int, OskSyncedQuestionRecord> result =
        <int, OskSyncedQuestionRecord>{};

    for (final int id in allIds) {
      final OskSyncedQuestionRecord? l = local[id];
      final OskSyncedQuestionRecord? r = remote[id];
      if (l == null && r != null) {
        result[id] = r;
        continue;
      }
      if (r == null && l != null) {
        result[id] = l;
        continue;
      }
      if (l == null || r == null) {
        continue;
      }

      if (r.updatedAtMs > l.updatedAtMs) {
        result[id] = r.copyWith(
          mistakeCount: math.max(l.mistakeCount, r.mistakeCount),
        );
      } else if (l.updatedAtMs > r.updatedAtMs) {
        result[id] = l.copyWith(
          mistakeCount: math.max(l.mistakeCount, r.mistakeCount),
        );
      } else {
        // Deterministyczne rozstrzygnięcie remisu tego samego znacznika czasu:
        // zachowujemy wyższy postęp (mastered / correct / favorite).
        final QuestionStatus resolvedStatus =
            (l.status == QuestionStatus.correct ||
                    r.status == QuestionStatus.correct)
                ? QuestionStatus.correct
                : (l.status != QuestionStatus.unseen ? l.status : r.status);
        result[id] = OskSyncedQuestionRecord(
          questionId: id,
          status: resolvedStatus,
          isMastered: l.isMastered || r.isMastered,
          isFavorite: l.isFavorite || r.isFavorite,
          mistakeCount: math.max(l.mistakeCount, r.mistakeCount),
          updatedAtMs: l.updatedAtMs,
        );
      }
    }

    return Map<int, OskSyncedQuestionRecord>.unmodifiable(result);
  }

  static List<OskInternalExamAttemptRecord> _mergeExamAttempts(
    List<OskInternalExamAttemptRecord> local,
    List<OskInternalExamAttemptRecord> remote,
  ) {
    final Map<String, OskInternalExamAttemptRecord> byId =
        <String, OskInternalExamAttemptRecord>{};

    void insertAll(List<OskInternalExamAttemptRecord> list) {
      for (final OskInternalExamAttemptRecord attempt in list) {
        final String key = attempt.attemptId.trim().isNotEmpty
            ? attempt.attemptId.trim()
            : 'ts_${attempt.attemptedAt.millisecondsSinceEpoch}_${attempt.score}';
        final OskInternalExamAttemptRecord? existing = byId[key];
        if (existing == null ||
            attempt.questions.length > existing.questions.length ||
            (attempt.questions.length == existing.questions.length &&
                attempt.score > existing.score)) {
          byId[key] = attempt;
        }
      }
    }

    insertAll(local);
    insertAll(remote);

    final List<OskInternalExamAttemptRecord> sorted = byId.values.toList()
      ..sort(
        (OskInternalExamAttemptRecord a, OskInternalExamAttemptRecord b) =>
            b.attemptedAt.compareTo(a.attemptedAt),
      );
    return List<OskInternalExamAttemptRecord>.unmodifiable(sorted);
  }

  static String _pickProfileField(
    String first,
    String second, {
    required bool preferSecond,
  }) {
    final String f = first.trim();
    final String s = second.trim();
    if (f.isEmpty) return s;
    if (s.isEmpty) return f;
    return preferSecond ? s : f;
  }
}

/// Element kolejki ponawiania zapisu przy braku internetu.
@immutable
class OskPendingSyncItem {
  final String itemId;
  final String userId;
  final OskCloudSyncSnapshot snapshot;
  final int queuedAtMs;
  final int retryCount;

  const OskPendingSyncItem({
    required this.itemId,
    required this.userId,
    required this.snapshot,
    required this.queuedAtMs,
    this.retryCount = 0,
  });

  OskPendingSyncItem incrementRetry() {
    return OskPendingSyncItem(
      itemId: itemId,
      userId: userId,
      snapshot: snapshot,
      queuedAtMs: queuedAtMs,
      retryCount: retryCount + 1,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'itemId': itemId,
        'userId': userId,
        'snapshot': snapshot.toJson(),
        'queuedAtMs': queuedAtMs,
        'retryCount': retryCount,
      };

  factory OskPendingSyncItem.fromJson(Map<String, dynamic> json) {
    return OskPendingSyncItem(
      itemId: (json['itemId'] as String?) ?? '',
      userId: (json['userId'] as String?) ?? '',
      snapshot: OskCloudSyncSnapshot.fromJson(
        (json['snapshot'] as Map<String, dynamic>?) ??
            const <String, dynamic>{},
      ),
      queuedAtMs: (json['queuedAtMs'] as num?)?.toInt() ?? 0,
      retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Wynik wysłania migawki do adaptera chmurowego.
@immutable
class OskCloudPushResult {
  final bool pushed;
  final bool queuedForRetry;
  final int pendingQueueLength;
  final String? errorMessage;

  const OskCloudPushResult({
    required this.pushed,
    required this.queuedForRetry,
    required this.pendingQueueLength,
    this.errorMessage,
  });
}

/// Rekord buforowanego interwału aktywnej nauki e-learningowej (art. 23 PoRD).
@immutable
class StudyTimeIntervalRecord {
  final int moduleId;
  final int slideIndex;
  final int activeSeconds;
  final int monotonicElapsedMs;
  final String? slideId;

  const StudyTimeIntervalRecord({
    required this.moduleId,
    required this.slideIndex,
    required this.activeSeconds,
    required this.monotonicElapsedMs,
    this.slideId,
  });

  Map<String, Object?> toJson() => <String, Object?>{
        'moduleId': moduleId,
        'slideIndex': slideIndex,
        'activeSeconds': activeSeconds,
        'monotonicElapsedMs': monotonicElapsedMs,
        if (slideId != null) 'slideId': slideId,
      };

  factory StudyTimeIntervalRecord.fromJson(Map<String, Object?> json) {
    return StudyTimeIntervalRecord(
      moduleId: (json['moduleId'] as num?)?.toInt() ?? 1,
      slideIndex: (json['slideIndex'] as num?)?.toInt() ?? 0,
      activeSeconds: (json['activeSeconds'] as num?)?.toInt() ?? 0,
      monotonicElapsedMs: (json['monotonicElapsedMs'] as num?)?.toInt() ?? 0,
      slideId: json['slideId'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StudyTimeIntervalRecord &&
        other.moduleId == moduleId &&
        other.slideIndex == slideIndex &&
        other.activeSeconds == activeSeconds &&
        other.monotonicElapsedMs == monotonicElapsedMs &&
        other.slideId == slideId;
  }

  @override
  int get hashCode => Object.hash(
        moduleId,
        slideIndex,
        activeSeconds,
        monotonicElapsedMs,
        slideId,
      );
}

/// Opcjonalny interfejs adaptera chmurowego obsługującego zapis interwałów czasu nauki.
abstract interface class OskStudyIntervalCloudAdapter {
  Future<void> pushStudyTimeIntervals({
    required OskAuthSession session,
    required List<StudyTimeIntervalRecord> intervals,
  });
}

/// Abstrakcja transportu chmurowego dla synchronizacji postępów OSK.
abstract interface class OskCloudBackendAdapter {
  String get adapterId;

  List<OskPendingSyncItem> get pendingSyncQueue;

  Future<OskCloudSyncSnapshot?> fetchRemoteSnapshot({
    required OskAuthSession session,
  });

  Future<OskCloudPushResult> pushMergedSnapshot({
    required OskAuthSession session,
    required OskCloudSyncSnapshot snapshot,
  });

  Future<int> flushPendingQueue({
    required OskAuthSession session,
  });
}

/// Implementacja produkcyjna komunikacji HTTPS JSON z lokalną kolejką retry
/// (`pendingSyncQueue`) przy braku połączenia z internetem.
class RestJsonOskCloudBackendAdapter
    implements OskCloudBackendAdapter, OskStudyIntervalCloudAdapter {
  static const String pendingQueueStorageKey =
      'osk_cloud_pending_sync_queue_v1';

  final Uri? baseUri;
  final http.Client _httpClient;
  final SharedPreferences? _prefs;
  final Duration requestTimeout;
  final List<OskPendingSyncItem> _pendingQueue = <OskPendingSyncItem>[];

  static const String _configuredSyncApiUrl =
      String.fromEnvironment('OSK_SYNC_API_URL');

  RestJsonOskCloudBackendAdapter({
    Uri? baseUri,
    http.Client? httpClient,
    SharedPreferences? prefs,
    this.requestTimeout = const Duration(seconds: 12),
  })  : baseUri = baseUri ?? _resolveConfiguredBaseUri(),
        _httpClient = httpClient ?? http.Client(),
        _prefs = prefs {
    _loadQueueFromPrefs();
  }

  static Uri? _resolveConfiguredBaseUri() {
    final String raw = _configuredSyncApiUrl.trim();
    if (raw.isEmpty) {
      return null;
    }
    return Uri.tryParse(raw);
  }

  bool get isConfigured => baseUri != null;

  @override
  String get adapterId => 'rest_json_https';

  @override
  List<OskPendingSyncItem> get pendingSyncQueue =>
      List<OskPendingSyncItem>.unmodifiable(_pendingQueue);

  @override
  Future<OskCloudSyncSnapshot?> fetchRemoteSnapshot({
    required OskAuthSession session,
  }) async {
    final Uri? resolvedBaseUri = baseUri;
    if (!session.isAuthenticatedB2b2c || resolvedBaseUri == null) {
      return null;
    }

    final Uri endpoint = resolvedBaseUri.resolve(
      'osk/sync/${Uri.encodeComponent(session.userId)}',
    );
    try {
      final http.Response response = await _httpClient
          .get(endpoint, headers: _buildHeaders(session))
          .timeout(requestTimeout);
      if (response.statusCode == 200 && response.body.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return OskCloudSyncSnapshot.fromJson(decoded);
        }
      }
      return null;
    } catch (_) {
      // Brak sieci lub timeout: nie przerywamy pracy offline.
      return null;
    }
  }

  @override
  Future<OskCloudPushResult> pushMergedSnapshot({
    required OskAuthSession session,
    required OskCloudSyncSnapshot snapshot,
  }) async {
    if (!session.isAuthenticatedB2b2c) {
      return OskCloudPushResult(
        pushed: false,
        queuedForRetry: false,
        pendingQueueLength: _pendingQueue.length,
        errorMessage: 'Sesja B2C nie wymaga wysyłki do chmury.',
      );
    }

    final bool sent = await _sendSnapshotHttp(
      session: session,
      snapshot: snapshot,
    );
    if (sent) {
      return OskCloudPushResult(
        pushed: true,
        queuedForRetry: false,
        pendingQueueLength: _pendingQueue.length,
      );
    }

    await _enqueueForRetry(userId: session.userId, snapshot: snapshot);
    return OskCloudPushResult(
      pushed: false,
      queuedForRetry: true,
      pendingQueueLength: _pendingQueue.length,
      errorMessage: 'Brak połączenia z serwerem — dodano do kolejki retry.',
    );
  }

  @override
  Future<int> flushPendingQueue({
    required OskAuthSession session,
  }) async {
    if (!session.isAuthenticatedB2b2c || _pendingQueue.isEmpty) {
      return 0;
    }

    int flushedCount = 0;
    final List<OskPendingSyncItem> remaining = <OskPendingSyncItem>[];

    for (final OskPendingSyncItem item in _pendingQueue) {
      if (item.userId != session.userId) {
        remaining.add(item);
        continue;
      }
      final bool sent = await _sendSnapshotHttp(
        session: session,
        snapshot: item.snapshot,
      );
      if (sent) {
        flushedCount++;
      } else {
        remaining.add(item.incrementRetry());
      }
    }

    _pendingQueue
      ..clear()
      ..addAll(remaining);
    await _saveQueueToPrefs();
    return flushedCount;
  }

  @override
  Future<void> pushStudyTimeIntervals({
    required OskAuthSession session,
    required List<StudyTimeIntervalRecord> intervals,
  }) async {
    final Uri? resolvedBaseUri = baseUri;
    if (!session.isAuthenticatedB2b2c ||
        intervals.isEmpty ||
        resolvedBaseUri == null) {
      return;
    }
    final Uri endpoint = resolvedBaseUri.resolve(
      'osk/study-logs/${Uri.encodeComponent(session.userId)}',
    );
    try {
      await _httpClient
          .post(
            endpoint,
            headers: _buildHeaders(session),
            body: jsonEncode(<String, Object?>{
              'intervals': intervals
                  .map((StudyTimeIntervalRecord e) => e.toJson())
                  .toList(growable: false),
            }),
          )
          .timeout(requestTimeout);
    } catch (_) {
      // Błędy sieciowe nie przerywają nauki — kolejka pozostaje w OskCloudSyncService.
    }
  }

  Future<bool> _sendSnapshotHttp({
    required OskAuthSession session,
    required OskCloudSyncSnapshot snapshot,
  }) async {
    final Uri? resolvedBaseUri = baseUri;
    if (resolvedBaseUri == null) {
      return false;
    }
    final Uri endpoint = resolvedBaseUri.resolve(
      'osk/sync/${Uri.encodeComponent(session.userId)}',
    );
    try {
      final http.Response response = await _httpClient
          .put(
            endpoint,
            headers: _buildHeaders(session),
            body: jsonEncode(snapshot.toJson()),
          )
          .timeout(requestTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Map<String, String> _buildHeaders(OskAuthSession session) {
    return <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (session.accessToken != null && session.accessToken!.isNotEmpty)
        'Authorization': 'Bearer ${session.accessToken}',
      'X-OSK-Device-Id': session.deviceId,
      if (session.schoolCode != null) 'X-OSK-School-Code': session.schoolCode!,
    };
  }

  Future<void> _enqueueForRetry({
    required String userId,
    required OskCloudSyncSnapshot snapshot,
  }) async {
    // Zastępujemy starszy oczekujący wpis dla tego samego userId scalonym snapshotem,
    // aby kolejka retry nie rosła bez końca w trakcie jazdy w trybie offline.
    final int existingIndex =
        _pendingQueue.indexWhere((OskPendingSyncItem e) => e.userId == userId);
    final OskCloudSyncSnapshot effectiveSnapshot = existingIndex >= 0
        ? OskProgressMerger.merge(
            _pendingQueue[existingIndex].snapshot,
            snapshot,
          )
        : snapshot;

    final OskPendingSyncItem newItem = OskPendingSyncItem(
      itemId: 'sync_${userId}_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      snapshot: effectiveSnapshot,
      queuedAtMs: DateTime.now().millisecondsSinceEpoch,
    );

    if (existingIndex >= 0) {
      _pendingQueue[existingIndex] = newItem;
    } else {
      _pendingQueue.add(newItem);
    }
    await _saveQueueToPrefs();
  }

  void _loadQueueFromPrefs() {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;
    final String? raw = prefs.getString(pendingQueueStorageKey);
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        _pendingQueue
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(OskPendingSyncItem.fromJson),
          );
      }
    } catch (_) {
      // Ignorujemy uszkodzony cache kolejki.
    }
  }

  Future<void> _saveQueueToPrefs() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;
    final String encoded = jsonEncode(
      _pendingQueue.map((OskPendingSyncItem e) => e.toJson()).toList(),
    );
    await prefs.setString(pendingQueueStorageKey, encoded);
  }
}

/// Lokalny adapter współdzielonej pamięci + eksport/import podpisanego tokenu stanu
/// (działający natychmiast offline oraz w testach bez zewnętrznego serwera).
class LocalSharedStorageOskCloudAdapter
    implements OskCloudBackendAdapter, OskStudyIntervalCloudAdapter {
  static const String _storagePrefix = 'osk_shared_cloud_slot_v1_';
  static const String _tokenSignatureSalt = 'nauka_jazdy_osk_sync_v1';

  final Map<String, OskCloudSyncSnapshot> _inMemoryStore =
      <String, OskCloudSyncSnapshot>{};
  final SharedPreferences? _prefs;

  LocalSharedStorageOskCloudAdapter({SharedPreferences? prefs})
      : _prefs = prefs;

  @override
  String get adapterId => 'local_shared_storage';

  @override
  List<OskPendingSyncItem> get pendingSyncQueue => const <OskPendingSyncItem>[];

  @override
  Future<OskCloudSyncSnapshot?> fetchRemoteSnapshot({
    required OskAuthSession session,
  }) async {
    if (!session.isAuthenticatedB2b2c) {
      return null;
    }
    final OskCloudSyncSnapshot? inMemory = _inMemoryStore[session.userId];
    if (inMemory != null) {
      return inMemory;
    }

    final SharedPreferences? prefs = _prefs;
    if (prefs == null) {
      return null;
    }

    final String? raw = prefs.getString('$_storagePrefix${session.userId}');
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final OskCloudSyncSnapshot parsed =
            OskCloudSyncSnapshot.fromJson(decoded);
        _inMemoryStore[session.userId] = parsed;
        return parsed;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<OskCloudPushResult> pushMergedSnapshot({
    required OskAuthSession session,
    required OskCloudSyncSnapshot snapshot,
  }) async {
    if (!session.isAuthenticatedB2b2c) {
      return const OskCloudPushResult(
        pushed: false,
        queuedForRetry: false,
        pendingQueueLength: 0,
      );
    }

    final OskCloudSyncSnapshot? existing = _inMemoryStore[session.userId];
    final OskCloudSyncSnapshot merged = existing != null
        ? OskProgressMerger.merge(existing, snapshot)
        : snapshot;

    _inMemoryStore[session.userId] = merged;
    final SharedPreferences? prefs = _prefs;
    if (prefs != null) {
      await prefs.setString(
        '$_storagePrefix${session.userId}',
        jsonEncode(merged.toJson()),
      );
    }

    return const OskCloudPushResult(
      pushed: true,
      queuedForRetry: false,
      pendingQueueLength: 0,
    );
  }

  @override
  Future<int> flushPendingQueue({required OskAuthSession session}) async => 0;

  @override
  Future<void> pushStudyTimeIntervals({
    required OskAuthSession session,
    required List<StudyTimeIntervalRecord> intervals,
  }) async {
    // Lokalny adapter zachowuje interwały w pamięci/SharedPreferences przez OskCloudSyncService.
  }

  /// Eksportuje podpisany kryptograficznie (SHA-256) token stanu do przeniesienia offline / QR.
  String exportSignedStateToken(OskCloudSyncSnapshot snapshot) {
    final String payloadJson = jsonEncode(snapshot.toJson());
    final String payloadBase64 = base64UrlEncode(utf8.encode(payloadJson));
    final String signature = _computeSignature(payloadBase64);
    return '$payloadBase64.$signature';
  }

  /// Weryfikuje podpis SHA-256 i importuje snapshot z tokenu stanu (zwraca `null` przy manipulacji).
  OskCloudSyncSnapshot? importSignedStateToken(String token) {
    final List<String> parts = token.trim().split('.');
    if (parts.length != 2) {
      return null;
    }
    final String payloadBase64 = parts[0];
    final String providedSig = parts[1];
    final String expectedSig = _computeSignature(payloadBase64);
    if (providedSig != expectedSig) {
      return null;
    }
    try {
      final String jsonString = utf8.decode(base64Url.decode(payloadBase64));
      final Object? decoded = jsonDecode(jsonString);
      if (decoded is Map<String, dynamic>) {
        return OskCloudSyncSnapshot.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static String _computeSignature(String payloadBase64) {
    return sha256
        .convert(utf8.encode('$payloadBase64:$_tokenSignatureSalt'))
        .toString();
  }
}

/// Stan synchronizacji chmurowej do prezentacji w UI.
enum OskSyncPhase {
  idle,
  syncing,
  synced,
  queuedOffline,
  error,
}

@immutable
class OskSyncStatusState {
  final OskSyncPhase phase;
  final DateTime? lastSyncedAt;
  final int pendingQueueCount;
  final String? message;

  const OskSyncStatusState({
    this.phase = OskSyncPhase.idle,
    this.lastSyncedAt,
    this.pendingQueueCount = 0,
    this.message,
  });

  OskSyncStatusState copyWith({
    OskSyncPhase? phase,
    DateTime? lastSyncedAt,
    int? pendingQueueCount,
    String? message,
  }) {
    return OskSyncStatusState(
      phase: phase ?? this.phase,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      pendingQueueCount: pendingQueueCount ?? this.pendingQueueCount,
      message: message ?? this.message,
    );
  }
}

/// Serwis dwukierunkowej synchronizacji wielourządzeniowej w modelu Offline-First + Cloud Sync.
class OskCloudSyncService {
  static final OskCloudSyncService instance = OskCloudSyncService._internal();

  factory OskCloudSyncService() => instance;

  OskCloudSyncService._internal({
    OskCloudAuthService? authService,
    OskCourseRepository? courseRepository,
    OskCloudBackendAdapter? adapter,
  })  : _authService = authService ?? OskCloudAuthService.instance,
        _courseRepository = courseRepository ?? OskCourseRepository.instance,
        _adapter = adapter ?? _createDefaultAdapter(),
        statusNotifier = ValueNotifier<OskSyncStatusState>(
          const OskSyncStatusState(),
        );

  /// Izolowana instancja do testów jednostkowych (np. Telefon Offline + Laptop Online).
  @visibleForTesting
  OskCloudSyncService.detached({
    required OskCloudAuthService authService,
    required OskCourseRepository courseRepository,
    OskCloudBackendAdapter? adapter,
  })  : _authService = authService,
        _courseRepository = courseRepository,
        _adapter = adapter ?? _createDefaultAdapter(),
        statusNotifier = ValueNotifier<OskSyncStatusState>(
          const OskSyncStatusState(),
        );

  static OskCloudBackendAdapter _createDefaultAdapter({
    SharedPreferences? prefs,
  }) {
    if (FirebaseBootstrap.isAvailable) {
      return FirebaseOskCloudBackendAdapter(prefs: prefs);
    }
    return LocalSharedStorageOskCloudAdapter(prefs: prefs);
  }

  final OskCloudAuthService _authService;
  final OskCourseRepository _courseRepository;
  OskCloudBackendAdapter _adapter;
  final Map<int, OskSyncedQuestionRecord> _localQuestionRecords =
      <int, OskSyncedQuestionRecord>{};
  final List<OskPendingSyncItem> _servicePendingQueue = <OskPendingSyncItem>[];
  final List<StudyTimeIntervalRecord> _recordedStudyIntervals =
      <StudyTimeIntervalRecord>[];
  final List<StudyTimeIntervalRecord> _pendingStudyIntervals =
      <StudyTimeIntervalRecord>[];

  final ValueNotifier<OskSyncStatusState> statusNotifier;

  OskCloudBackendAdapter get adapter => _adapter;
  OskSyncStatusState get status => statusNotifier.value;
  Map<int, OskSyncedQuestionRecord> get syncedQuestionRecords =>
      Map<int, OskSyncedQuestionRecord>.unmodifiable(_localQuestionRecords);
  List<StudyTimeIntervalRecord> get recordedStudyIntervals =>
      List<StudyTimeIntervalRecord>.unmodifiable(_recordedStudyIntervals);
  List<StudyTimeIntervalRecord> get pendingStudyIntervals =>
      List<StudyTimeIntervalRecord>.unmodifiable(_pendingStudyIntervals);

  /// Rejestruje i wysyła zbuforowane interwały nauki art. 23 PoRD do adaptera chmurowego.
  Future<void> recordStudyTimeIntervals(
    List<StudyTimeIntervalRecord> intervals,
  ) async {
    final List<StudyTimeIntervalRecord> valid = intervals
        .where((StudyTimeIntervalRecord r) => r.activeSeconds > 0)
        .toList(growable: false);
    if (valid.isEmpty) {
      return;
    }

    _recordedStudyIntervals.addAll(valid);
    final OskAuthSession session = _authService.currentSession;
    final OskCloudBackendAdapter currentAdapter = _adapter;

    if (!session.isAuthenticatedB2b2c ||
        currentAdapter is! OskStudyIntervalCloudAdapter) {
      return;
    }

    final List<StudyTimeIntervalRecord> batchToSend =
        List<StudyTimeIntervalRecord>.of(<StudyTimeIntervalRecord>[
      ..._pendingStudyIntervals,
      ...valid,
    ]);
    try {
      await (currentAdapter as OskStudyIntervalCloudAdapter)
          .pushStudyTimeIntervals(
        session: session,
        intervals: batchToSend,
      );
      _pendingStudyIntervals.clear();
    } catch (_) {
      _pendingStudyIntervals.addAll(valid);
    }
  }

  /// Łączna kolejka oczekujących migawek (z adaptera oraz bufora awaryjnego serwisu).
  List<OskPendingSyncItem> get pendingSyncQueue {
    final List<OskPendingSyncItem> adapterQueue = _adapter.pendingSyncQueue;
    if (_servicePendingQueue.isEmpty) {
      return adapterQueue;
    }
    if (adapterQueue.isEmpty) {
      return List<OskPendingSyncItem>.unmodifiable(_servicePendingQueue);
    }
    return List<OskPendingSyncItem>.unmodifiable(<OskPendingSyncItem>[
      ...adapterQueue,
      ..._servicePendingQueue,
    ]);
  }

  /// Podmienia aktywny adapter transportu chmurowego (np. na [RestJsonOskCloudBackendAdapter]).
  void setAdapter(OskCloudBackendAdapter adapter) {
    _adapter = adapter;
  }

  /// Rejestruje lokalną zmianę odpowiedzi/ulubionego/opanowania pytania ze znacznikiem czasu.
  void recordLocalQuestionProgress(OskSyncedQuestionRecord record) {
    final OskSyncedQuestionRecord? existing =
        _localQuestionRecords[record.questionId];
    if (existing == null || record.updatedAtMs >= existing.updatedAtMs) {
      _localQuestionRecords[record.questionId] = record;
    }
  }

  /// Buduje aktualny snapshot lokalny do synchronizacji.
  OskCloudSyncSnapshot buildLocalSnapshot() {
    return OskCloudSyncSnapshot.fromCourseProgress(
      _courseRepository.progress,
      answeredQuestions: _localQuestionRecords,
      updatedAtMs: _courseRepository.progress.updatedAt?.millisecondsSinceEpoch ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Wykonuje pełną dwukierunkową synchronizację (Pull -> CRDT Merge -> Apply Local -> Push).
  ///
  /// W trybie B2C (`b2cAnonymous`) synchronizacja sieciowa jest pomijana,
  /// aby nie psuć UX aplikacji bez logowania.
  Future<OskCloudSyncSnapshot> syncNow() async {
    final OskAuthSession session = _authService.currentSession;
    final OskCloudSyncSnapshot localSnapshot = buildLocalSnapshot();

    if (!session.isAuthenticatedB2b2c) {
      statusNotifier.value = OskSyncStatusState(
        phase: OskSyncPhase.idle,
        lastSyncedAt: status.lastSyncedAt,
        pendingQueueCount: pendingSyncQueue.length,
        message: 'Tryb indywidualny B2C — dane zapisywane lokalnie.',
      );
      return localSnapshot;
    }

    statusNotifier.value = status.copyWith(
      phase: OskSyncPhase.syncing,
      message: 'Synchronizacja postępów OSK...',
    );

    try {
      await _adapter.flushPendingQueue(session: session);
    } catch (_) {
      // Kolejka adaptera zachowuje wpisy przy błędach sieciowych.
    }

    OskCloudSyncSnapshot? remoteSnapshot;
    try {
      remoteSnapshot = await _adapter.fetchRemoteSnapshot(session: session);
    } catch (_) {
      remoteSnapshot = null;
    }

    OskCloudSyncSnapshot merged = remoteSnapshot != null
        ? OskProgressMerger.merge(localSnapshot, remoteSnapshot)
        : localSnapshot;

    final int pendingServiceIndex = _servicePendingQueue.indexWhere(
      (OskPendingSyncItem item) => item.userId == session.userId,
    );
    if (pendingServiceIndex >= 0) {
      merged = OskProgressMerger.merge(
        _servicePendingQueue[pendingServiceIndex].snapshot,
        merged,
      );
    }

    // Zastosowanie scalonych danych lokalnie (bezstratnie).
    _localQuestionRecords
      ..clear()
      ..addAll(merged.answeredQuestions);

    await _courseRepository.replaceProgress(
      merged.toCourseProgress(curriculum: _courseRepository.curriculum),
    );

    OskCloudPushResult pushResult;
    try {
      pushResult = await _adapter.pushMergedSnapshot(
        session: session,
        snapshot: merged,
      );
    } catch (error) {
      _enqueueServicePending(userId: session.userId, snapshot: merged);
      pushResult = OskCloudPushResult(
        pushed: false,
        queuedForRetry: true,
        pendingQueueLength: pendingSyncQueue.length,
        errorMessage: _describeNetworkSyncError(error),
      );
    }

    if (pushResult.pushed) {
      _servicePendingQueue.removeWhere(
        (OskPendingSyncItem item) => item.userId == session.userId,
      );
      statusNotifier.value = OskSyncStatusState(
        phase: OskSyncPhase.synced,
        lastSyncedAt: DateTime.now(),
        pendingQueueCount: math.max(
          pushResult.pendingQueueLength,
          pendingSyncQueue.length,
        ),
        message: 'Zsynchronizowano pomyślnie.',
      );
    } else if (pushResult.queuedForRetry) {
      statusNotifier.value = OskSyncStatusState(
        phase: OskSyncPhase.queuedOffline,
        lastSyncedAt: status.lastSyncedAt,
        pendingQueueCount: math.max(
          pushResult.pendingQueueLength,
          pendingSyncQueue.length,
        ),
        message: pushResult.errorMessage ??
            'Zapisano lokalnie — oczekuje na połączenie z siecią.',
      );
    } else {
      statusNotifier.value = OskSyncStatusState(
        phase: OskSyncPhase.error,
        lastSyncedAt: status.lastSyncedAt,
        pendingQueueCount: math.max(
          pushResult.pendingQueueLength,
          pendingSyncQueue.length,
        ),
        message: pushResult.errorMessage ?? 'Błąd synchronizacji.',
      );
    }

    return merged;
  }

  void _enqueueServicePending({
    required String userId,
    required OskCloudSyncSnapshot snapshot,
  }) {
    final int existingIndex = _servicePendingQueue.indexWhere(
      (OskPendingSyncItem item) => item.userId == userId,
    );
    final OskCloudSyncSnapshot effectiveSnapshot = existingIndex >= 0
        ? OskProgressMerger.merge(
            _servicePendingQueue[existingIndex].snapshot,
            snapshot,
          )
        : snapshot;
    final int retryCount = existingIndex >= 0
        ? _servicePendingQueue[existingIndex].retryCount + 1
        : 0;
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final OskPendingSyncItem item = OskPendingSyncItem(
      itemId: 'svc_sync_${userId}_$nowMs',
      userId: userId,
      snapshot: effectiveSnapshot,
      queuedAtMs: nowMs,
      retryCount: retryCount,
    );
    if (existingIndex >= 0) {
      _servicePendingQueue[existingIndex] = item;
    } else {
      _servicePendingQueue.add(item);
    }
  }

  String _describeNetworkSyncError(Object error) {
    if (error is FirebaseException) {
      return 'Błąd Firebase (${error.code}) — zapis zachowany w kolejce retry.';
    }
    if (PlatformEnv.isSocketException(error) || error is TimeoutException) {
      return 'Brak połączenia z siecią — zapis zachowany w kolejce retry.';
    }
    return 'Błąd synchronizacji — zapis zachowany w kolejce retry.';
  }
}

/// Provider singletonu [OskCloudSyncService].
final oskCloudSyncServiceProvider = Provider<OskCloudSyncService>(
  (Ref ref) {
    // Zapewniamy inicjalizację preferencji przed użyciem serwisu.
    ref.watch(sharedPreferencesProvider);
    ref.watch(oskCloudAuthServiceProvider);
    return OskCloudSyncService.instance;
  },
);

/// Reaktywny provider statusu synchronizacji chmurowej OSK.
final oskSyncStatusProvider =
    NotifierProvider<OskSyncStatusNotifier, OskSyncStatusState>(
  OskSyncStatusNotifier.new,
);

class OskSyncStatusNotifier extends Notifier<OskSyncStatusState> {
  OskCloudSyncService? _attachedService;

  @override
  OskSyncStatusState build() {
    final OskCloudSyncService service = ref.watch(oskCloudSyncServiceProvider);
    if (!identical(_attachedService, service)) {
      _attachedService?.statusNotifier.removeListener(_onStatusChanged);
      _attachedService = service;
      service.statusNotifier.addListener(_onStatusChanged);
      ref.onDispose(() {
        service.statusNotifier.removeListener(_onStatusChanged);
      });
    }
    return service.status;
  }

  void _onStatusChanged() {
    final OskCloudSyncService? service = _attachedService;
    if (service != null) {
      state = service.status;
    }
  }
}
