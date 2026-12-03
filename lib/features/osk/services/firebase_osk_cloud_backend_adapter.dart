import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Adapter synchronizacji postępów OSK oparty o Cloud Firestore i Firebase Auth.
///
/// Przechowuje migawki pod ścieżką:
/// `schools/{schoolId}/students/{studentUid}/progress/snapshot`
/// i przed każdym zapisem wykonuje bezstratne scalanie [OskProgressMerger.merge]
/// z aktualnym stanem zdalnym. Przy błędach sieciowych kolejkuje zapisy w
/// [pendingSyncQueue] bez utraty danych.
class FirebaseOskCloudBackendAdapter
    implements OskCloudBackendAdapter, OskStudyIntervalCloudAdapter {
  static const String pendingQueueStorageKey =
      'osk_firebase_pending_sync_queue_v1';

  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;
  final SharedPreferences? _prefs;
  final Duration requestTimeout;
  final Future<Map<String, dynamic>?> Function(String documentPath)?
      _readDocumentOverride;
  final Future<void> Function(
    String documentPath,
    Map<String, dynamic> payload,
  )? _writeDocumentOverride;

  final List<OskPendingSyncItem> _pendingQueue = <OskPendingSyncItem>[];

  FirebaseOskCloudBackendAdapter({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    SharedPreferences? prefs,
    this.requestTimeout = const Duration(seconds: 12),
    @visibleForTesting
    Future<Map<String, dynamic>?> Function(String documentPath)?
        readDocumentOverride,
    @visibleForTesting
    Future<void> Function(String documentPath, Map<String, dynamic> payload)?
        writeDocumentOverride,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth,
        _prefs = prefs,
        _readDocumentOverride = readDocumentOverride,
        _writeDocumentOverride = writeDocumentOverride {
    _loadQueueFromPrefs();
  }

  @override
  String get adapterId => 'firebase_firestore';

  @override
  List<OskPendingSyncItem> get pendingSyncQueue =>
      List<OskPendingSyncItem>.unmodifiable(_pendingQueue);

  @override
  Future<OskCloudSyncSnapshot?> fetchRemoteSnapshot({
    required OskAuthSession session,
  }) async {
    if (!session.isAuthenticatedB2b2c) {
      return null;
    }

    try {
      final String docPath = await _resolveDocumentPath(session: session);
      final Map<String, dynamic>? raw = await _readRawDocument(docPath);
      if (raw == null) {
        return null;
      }
      return _parseSnapshotFromDocument(raw);
    } on FirebaseException catch (error) {
      AppLogger.instance.info(
        'FirebaseOskSync',
        'Błąd odczytu zdalnego snapshotu (${error.code}): ${error.message}',
      );
      return null;
    } on TimeoutException {
      return null;
    } catch (error) {
      if (PlatformEnv.isSocketException(error)) {
        return null;
      }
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

    try {
      final bool pushed = await _mergeAndWriteSnapshot(
        session: session,
        snapshot: snapshot,
      );
      if (pushed) {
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
        errorMessage:
            'Firebase niedostępny — zapis dodano do kolejki oczekującej.',
      );
    } on FirebaseException catch (error) {
      await _enqueueForRetry(userId: session.userId, snapshot: snapshot);
      return OskCloudPushResult(
        pushed: false,
        queuedForRetry: true,
        pendingQueueLength: _pendingQueue.length,
        errorMessage:
            'Błąd Firebase (${error.code}) — zapis zachowany w kolejce retry.',
      );
    } on TimeoutException {
      await _enqueueForRetry(userId: session.userId, snapshot: snapshot);
      return OskCloudPushResult(
        pushed: false,
        queuedForRetry: true,
        pendingQueueLength: _pendingQueue.length,
        errorMessage: 'Przekroczono czas połączenia — zapis w kolejce retry.',
      );
    } catch (error) {
      await _enqueueForRetry(userId: session.userId, snapshot: snapshot);
      final String reason = PlatformEnv.isSocketException(error)
          ? 'Brak połączenia z siecią — zapis zachowany w kolejce retry.'
          : 'Błąd synchronizacji chmurowej — zapis zachowany w kolejce retry.';
      return OskCloudPushResult(
        pushed: false,
        queuedForRetry: true,
        pendingQueueLength: _pendingQueue.length,
        errorMessage: reason,
      );
    }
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

      try {
        final bool sent = await _mergeAndWriteSnapshot(
          session: session,
          snapshot: item.snapshot,
        );
        if (sent) {
          flushedCount++;
        } else {
          remaining.add(item.incrementRetry());
        }
      } catch (_) {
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
    if (!session.isAuthenticatedB2b2c || intervals.isEmpty) {
      return;
    }
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (_writeDocumentOverride == null && firestore == null) {
      return;
    }

    final _ResolvedDocTarget target = await _resolveDocTarget(session: session);
    int seq = 0;

    for (final StudyTimeIntervalRecord interval in intervals) {
      int remainingSeconds = interval.activeSeconds;
      while (remainingSeconds > 0) {
        final int chunkSeconds =
            remainingSeconds > 120 ? 120 : remainingSeconds;
        remainingSeconds -= chunkSeconds;
        seq++;

        final String logId =
            'log_${DateTime.now().microsecondsSinceEpoch}_m${interval.moduleId}_s${interval.slideIndex}_$seq';
        final String docPath =
            'schools/${target.schoolId}/study_logs/$logId';
        final Map<String, dynamic> payload = <String, dynamic>{
          'studentUid': target.studentUid,
          'moduleId': interval.moduleId.clamp(1, 50),
          'activeSeconds': chunkSeconds,
          'recordedAt': FieldValue.serverTimestamp(),
        };

        if (_writeDocumentOverride != null) {
          await _writeDocumentOverride(docPath, payload);
        } else {
          await firestore!
              .doc(docPath)
              .set(payload)
              .timeout(requestTimeout);
        }
      }
    }
  }

  Future<bool> _mergeAndWriteSnapshot({
    required OskAuthSession session,
    required OskCloudSyncSnapshot snapshot,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (_writeDocumentOverride == null && firestore == null) {
      return false;
    }

    final _ResolvedDocTarget target = await _resolveDocTarget(
      session: session,
      snapshot: snapshot,
    );

    final Map<String, dynamic>? existingRaw =
        await _readRawDocument(target.documentPath, firestore: firestore);
    final OskCloudSyncSnapshot? remoteSnapshot =
        existingRaw != null ? _parseSnapshotFromDocument(existingRaw) : null;

    final OskCloudSyncSnapshot merged = remoteSnapshot != null
        ? OskProgressMerger.merge(remoteSnapshot, snapshot)
        : snapshot;

    final Map<String, dynamic> payload = <String, dynamic>{
      ...merged.toJson(),
      'schoolId': target.schoolId,
      'studentUid': target.studentUid,
      'sessionUserId': session.userId,
      'deviceId': session.deviceId,
      'serverUpdatedAt': FieldValue.serverTimestamp(),
    };

    if (_writeDocumentOverride != null) {
      await _writeDocumentOverride(target.documentPath, payload);
      return true;
    }

    final DocumentReference<Map<String, dynamic>> docRef =
        _documentReferenceFor(firestore!, target);
    await docRef
        .set(payload, SetOptions(merge: true))
        .timeout(requestTimeout);
    return true;
  }

  Future<Map<String, dynamic>?> _readRawDocument(
    String documentPath, {
    FirebaseFirestore? firestore,
  }) async {
    if (_readDocumentOverride != null) {
      return _readDocumentOverride(documentPath);
    }

    final FirebaseFirestore? resolvedFirestore =
        firestore ?? _resolveFirestore();
    if (resolvedFirestore == null) {
      return null;
    }

    final DocumentSnapshot<Map<String, dynamic>> docSnap =
        await resolvedFirestore
            .doc(documentPath)
            .get()
            .timeout(requestTimeout);
    if (!docSnap.exists) {
      return null;
    }
    return docSnap.data();
  }

  FirebaseFirestore? _resolveFirestore() {
    if (_injectedFirestore != null) {
      return _injectedFirestore;
    }
    if (!FirebaseBootstrap.isAvailable) {
      return null;
    }
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  FirebaseAuth? _resolveAuth() {
    if (_injectedAuth != null) {
      return _injectedAuth;
    }
    if (!FirebaseBootstrap.isAvailable) {
      return null;
    }
    try {
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  Future<User?> _ensureSignedInUser(FirebaseAuth auth) async {
    final User? current = auth.currentUser;
    if (current != null) {
      return current;
    }
    try {
      final UserCredential credential =
          await auth.signInAnonymously().timeout(requestTimeout);
      return credential.user;
    } catch (_) {
      return null;
    }
  }

  Future<String> _resolveDocumentPath({
    required OskAuthSession session,
    OskCloudSyncSnapshot? snapshot,
  }) async {
    final _ResolvedDocTarget target = await _resolveDocTarget(
      session: session,
      snapshot: snapshot,
    );
    return target.documentPath;
  }

  Future<_ResolvedDocTarget> _resolveDocTarget({
    required OskAuthSession session,
    OskCloudSyncSnapshot? snapshot,
  }) async {
    final String schoolId = _resolveSchoolId(session, snapshot: snapshot);
    final FirebaseAuth? auth = _resolveAuth();
    final User? firebaseUser =
        auth != null ? await _ensureSignedInUser(auth) : null;
    final String rawUid = (firebaseUser?.uid.trim().isNotEmpty ?? false)
        ? firebaseUser!.uid.trim()
        : session.userId.trim();
    final String studentUid = rawUid.isNotEmpty
        ? rawUid.replaceAll('/', '_')
        : 'anonymous_student';

    return _ResolvedDocTarget(
      schoolId: schoolId,
      studentUid: studentUid,
    );
  }

  DocumentReference<Map<String, dynamic>> _documentReferenceFor(
    FirebaseFirestore firestore,
    _ResolvedDocTarget target,
  ) {
    return firestore
        .collection('schools')
        .doc(target.schoolId)
        .collection('students')
        .doc(target.studentUid)
        .collection('progress')
        .doc('snapshot');
  }

  static String _resolveSchoolId(
    OskAuthSession session, {
    OskCloudSyncSnapshot? snapshot,
  }) {
    final String? sessionCode = session.schoolCode?.trim();
    if (sessionCode != null && sessionCode.isNotEmpty) {
      return sessionCode.toUpperCase().replaceAll('/', '_');
    }
    final String snapshotCode = snapshot?.oskAccessCode.trim() ?? '';
    if (snapshotCode.isNotEmpty) {
      return snapshotCode.toUpperCase().replaceAll('/', '_');
    }
    return 'default_school';
  }

  static OskCloudSyncSnapshot _parseSnapshotFromDocument(
    Map<String, dynamic> raw,
  ) {
    final Map<String, dynamic> normalized = _normalizeFirestoreMap(raw);
    final Object? updatedRaw = normalized['updatedAtMs'];
    final Object? serverUpdatedRaw = raw['serverUpdatedAt'];
    if ((updatedRaw == null || (updatedRaw is num && updatedRaw == 0)) &&
        serverUpdatedRaw is Timestamp) {
      normalized['updatedAtMs'] = serverUpdatedRaw.millisecondsSinceEpoch;
    }
    return OskCloudSyncSnapshot.fromJson(normalized);
  }

  static Map<String, dynamic> _normalizeFirestoreMap(
    Map<Object?, Object?> source,
  ) {
    final Map<String, dynamic> result = <String, dynamic>{};
    source.forEach((Object? key, Object? value) {
      if (key == null) return;
      result[key.toString()] = _normalizeFirestoreValue(value);
    });
    return result;
  }

  static Object? _normalizeFirestoreValue(Object? value) {
    if (value is Timestamp) {
      return value.toDate().toUtc().toIso8601String();
    }
    if (value is Map<Object?, Object?>) {
      return _normalizeFirestoreMap(value);
    }
    if (value is List<Object?>) {
      return value.map(_normalizeFirestoreValue).toList(growable: false);
    }
    return value;
  }

  Future<void> _enqueueForRetry({
    required String userId,
    required OskCloudSyncSnapshot snapshot,
  }) async {
    final int existingIndex =
        _pendingQueue.indexWhere((OskPendingSyncItem e) => e.userId == userId);
    final OskCloudSyncSnapshot effectiveSnapshot = existingIndex >= 0
        ? OskProgressMerger.merge(
            _pendingQueue[existingIndex].snapshot,
            snapshot,
          )
        : snapshot;

    final int nextRetryCount =
        existingIndex >= 0 ? _pendingQueue[existingIndex].retryCount + 1 : 0;
    final int nowMs = DateTime.now().millisecondsSinceEpoch;

    final OskPendingSyncItem newItem = OskPendingSyncItem(
      itemId: 'fb_sync_${userId}_$nowMs',
      userId: userId,
      snapshot: effectiveSnapshot,
      queuedAtMs: nowMs,
      retryCount: nextRetryCount,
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
      if (decoded is List<Object?>) {
        _pendingQueue
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<Object?, Object?>>()
                .map(_normalizeFirestoreMap)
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

class _ResolvedDocTarget {
  final String schoolId;
  final String studentUid;

  const _ResolvedDocTarget({
    required this.schoolId,
    required this.studentUid,
  });

  String get documentPath =>
      'schools/$schoolId/students/$studentUid/progress/snapshot';
}
