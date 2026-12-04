import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Zdalny adapter odczytu i zapisu ocen 20 zadań WORD w Cloud Firestore:
/// `schools/{schoolId}/students/{studentId}/practical/skills_checklist`.
abstract interface class OskPracticalChecklistRemoteGateway {
  Future<OskPracticalSkillsChecklist?> fetchChecklist({
    required String schoolId,
    required String studentId,
  });

  Future<void> saveChecklist({
    required String schoolId,
    required String studentId,
    required OskPracticalSkillsChecklist checklist,
    required double totalHoursCompleted,
    required String instructorUid,
  });
}

/// Produkcyjna implementacja [OskPracticalChecklistRemoteGateway] oparta o Cloud Firestore.
class FirestoreOskPracticalChecklistRemoteGateway
    implements OskPracticalChecklistRemoteGateway {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;
  final Duration requestTimeout;

  FirestoreOskPracticalChecklistRemoteGateway({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.requestTimeout = const Duration(seconds: 12),
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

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

  static String _normalizeSegment(String value) =>
      value.trim().replaceAll('/', '_');

  DocumentReference<Map<String, dynamic>> _docRef(
    FirebaseFirestore firestore, {
    required String schoolId,
    required String studentId,
  }) {
    return firestore
        .collection('schools')
        .doc(_normalizeSegment(schoolId))
        .collection('students')
        .doc(_normalizeSegment(studentId))
        .collection('practical')
        .doc('skills_checklist');
  }

  @override
  Future<OskPracticalSkillsChecklist?> fetchChecklist({
    required String schoolId,
    required String studentId,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSegment(schoolId);
    final String cleanStudentId = _normalizeSegment(studentId);
    if (firestore == null || cleanSchoolId.isEmpty || cleanStudentId.isEmpty) {
      return null;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> snap = await _docRef(
        firestore,
        schoolId: cleanSchoolId,
        studentId: cleanStudentId,
      ).get().timeout(requestTimeout);
      if (!snap.exists || snap.data() == null) {
        return null;
      }
      return parseChecklistFromFirestore(snap.data()!);
    } on FirebaseException catch (error) {
      AppLogger.instance.info(
        'OskPracticalChecklist',
        'Błąd odczytu skills_checklist (${error.code}): ${error.message}',
      );
      return null;
    } on TimeoutException {
      return null;
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'OskPracticalChecklist',
          'Nie udało się pobrać skills_checklist: $error',
        );
      }
      return null;
    }
  }

  @override
  Future<void> saveChecklist({
    required String schoolId,
    required String studentId,
    required OskPracticalSkillsChecklist checklist,
    required double totalHoursCompleted,
    required String instructorUid,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSegment(schoolId);
    final String cleanStudentId = _normalizeSegment(studentId);
    if (firestore == null || cleanSchoolId.isEmpty || cleanStudentId.isEmpty) {
      return;
    }

    final String resolvedInstructorUid = instructorUid.trim().isNotEmpty
        ? instructorUid.trim()
        : (_resolveAuth()?.currentUser?.uid.trim().isNotEmpty == true
            ? _resolveAuth()!.currentUser!.uid.trim()
            : 'instructor');

    final Map<String, int> sanitizedRatings = <String, int>{
      for (final OskPracticalSkillItem skill
          in OskPracticalSkillsChecklist.mandatorySkills)
        skill.id: checklist.levelValueFor(skill.id),
    };
    final String trimmedNote = checklist.instructorNote.trim();
    final Map<String, String> notesByTask = trimmedNote.isEmpty
        ? const <String, String>{}
        : <String, String>{
            'general': trimmedNote.length > 500
                ? trimmedNote.substring(0, 500)
                : trimmedNote,
          };

    final Map<String, Object?> payload = <String, Object?>{
      'studentId': cleanStudentId,
      'ratings': sanitizedRatings,
      if (notesByTask.isNotEmpty) 'notesByTask': notesByTask,
      'totalHoursCompleted': totalHoursCompleted.clamp(0.0, 1000.0),
      'readinessPercent': checklist.readinessPercent.clamp(0, 100),
      'lastInstructorUid': resolvedInstructorUid.length > 128
          ? resolvedInstructorUid.substring(0, 128)
          : resolvedInstructorUid,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    try {
      await _docRef(
        firestore,
        schoolId: cleanSchoolId,
        studentId: cleanStudentId,
      ).set(payload, SetOptions(merge: true)).timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'OskPracticalChecklist',
        'Błąd zapisu skills_checklist (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'OskPracticalChecklist',
        'Przekroczono czas zapisu skills_checklist dla $cleanStudentId.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'OskPracticalChecklist',
          'Nie udało się zapisać skills_checklist: $error',
        );
      }
    }
  }

  /// Konwertuje dokument Firestore `practical/skills_checklist` na [OskPracticalSkillsChecklist].
  static OskPracticalSkillsChecklist parseChecklistFromFirestore(
    Map<String, dynamic> data,
  ) {
    final Map<String, int> ratings = <String, int>{
      for (final OskPracticalSkillItem skill
          in OskPracticalSkillsChecklist.mandatorySkills)
        skill.id: 0,
    };

    final Object? rawRatings = data['ratings'];
    if (rawRatings is Map) {
      for (final OskPracticalSkillItem skill
          in OskPracticalSkillsChecklist.mandatorySkills) {
        final Object? val = rawRatings[skill.id];
        if (val is num) {
          ratings[skill.id] =
              val.toInt().clamp(0, OskPracticalSkillsChecklist.maxLevel);
        }
      }
    }

    String note = '';
    final Object? rawNotes = data['notesByTask'];
    if (rawNotes is Map) {
      final Object? general = rawNotes['general'];
      if (general is String && general.trim().isNotEmpty) {
        note = general.trim();
      } else {
        for (final Object? entryVal in rawNotes.values) {
          if (entryVal is String && entryVal.trim().isNotEmpty) {
            note = entryVal.trim();
            break;
          }
        }
      }
    } else if (data['instructorNote'] is String) {
      note = (data['instructorNote'] as String).trim();
    }

    final Object? rawUpdated = data['updatedAt'];
    DateTime? updatedAt;
    if (rawUpdated is Timestamp) {
      updatedAt = rawUpdated.toDate();
    } else if (rawUpdated is String) {
      updatedAt = DateTime.tryParse(rawUpdated);
    }

    return OskPracticalSkillsChecklist(
      ratings: Map<String, int>.unmodifiable(ratings),
      updatedAt: updatedAt,
      instructorNote: note,
    );
  }
}

/// Usługa zarządzania i synchronizacji Karty Opanowania 20 Obowiązkowych
/// Zadań Egzaminacyjnych WORD między Dziennikiem Jazd, Kartą Zajęć OSK
/// i Panelem Instruktora.
class OskPracticalLessonsChecklistService extends ChangeNotifier {
  static const String storageKey = 'osk_practical_skills_checklist_v1';
  static const String defaultStudentId = 'local_student';

  static final OskPracticalLessonsChecklistService instance =
      OskPracticalLessonsChecklistService._internal();

  factory OskPracticalLessonsChecklistService() => instance;

  OskPracticalLessonsChecklistService._internal();

  @visibleForTesting
  OskPracticalLessonsChecklistService.detached({
    OskPracticalChecklistRemoteGateway? remoteGateway,
  }) : _remoteGateway = remoteGateway;

  SharedPreferences? _loadedPrefs;
  String? _lastRawJson;
  bool _isInitialized = false;
  OskPracticalChecklistRemoteGateway? _remoteGateway;

  final Map<String, OskPracticalSkillsChecklist> _checklistsByStudent =
      <String, OskPracticalSkillsChecklist>{};

  bool get isInitialized => _isInitialized;

  @visibleForTesting
  void setRemoteGateway(OskPracticalChecklistRemoteGateway? gateway) {
    _remoteGateway = gateway;
  }

  OskPracticalChecklistRemoteGateway? _resolveRemoteGateway() {
    if (_remoteGateway != null) {
      return _remoteGateway;
    }
    if (!FirebaseBootstrap.isAvailable) {
      return null;
    }
    return FirestoreOskPracticalChecklistRemoteGateway();
  }

  Future<void> ensureInitialized({SharedPreferences? prefs}) async {
    final SharedPreferences resolvedPrefs =
        prefs ?? await SharedPreferences.getInstance();
    syncFromPrefs(resolvedPrefs);
  }

  void syncFromPrefs(SharedPreferences prefs) {
    final String? raw = prefs.getString(storageKey);
    if (_isInitialized &&
        identical(_loadedPrefs, prefs) &&
        _lastRawJson == raw) {
      return;
    }

    _loadedPrefs = prefs;
    _lastRawJson = raw;
    _checklistsByStudent.clear();

    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final dynamic studentsMap = decoded['students'];
          if (studentsMap is Map<String, dynamic>) {
            studentsMap.forEach((String studentId, dynamic value) {
              if (value is Map<String, dynamic>) {
                _checklistsByStudent[studentId] =
                    OskPracticalSkillsChecklist.fromJson(value);
              }
            });
          }
        }
      } catch (_) {
        _checklistsByStudent.clear();
      }
    }

    _isInitialized = true;
    notifyListeners();
  }

  OskPracticalSkillsChecklist checklistFor({
    String studentId = defaultStudentId,
  }) {
    return _checklistsByStudent[studentId] ??
        OskPracticalSkillsChecklist.empty();
  }

  /// Zwraca zapisaną checklistę kursanta lub czysty stan domyślny (`0` = nieocenione).
  OskPracticalSkillsChecklist checklistForAdminStudent({
    required String studentId,
  }) {
    return checklistFor(studentId: studentId);
  }

  /// Pobiera aktualne oceny 20 zadań WORD ze ścieżki Firestore
  /// `schools/{schoolId}/students/{studentId}/practical/skills_checklist`.
  Future<OskPracticalSkillsChecklist> loadFromRemote({
    required String schoolId,
    required String studentId,
  }) async {
    final OskPracticalChecklistRemoteGateway? gateway = _resolveRemoteGateway();
    final String cleanSchoolId = schoolId.trim();
    final String cleanStudentId = studentId.trim();
    if (gateway == null || cleanSchoolId.isEmpty || cleanStudentId.isEmpty) {
      return checklistFor(studentId: studentId);
    }

    final OskPracticalSkillsChecklist? remote = await gateway.fetchChecklist(
      schoolId: cleanSchoolId,
      studentId: cleanStudentId,
    );
    if (remote == null) {
      return checklistFor(studentId: cleanStudentId);
    }

    _checklistsByStudent[cleanStudentId] = remote;
    notifyListeners();
    await _persist();
    return remote;
  }

  Future<void> setSkillLevel(
    String skillId,
    int level, {
    String studentId = defaultStudentId,
    String? schoolId,
    double totalHoursCompleted = 0.0,
    String? instructorUid,
  }) async {
    final OskPracticalSkillsChecklist current = checklistFor(
      studentId: studentId,
    );
    final OskPracticalSkillsChecklist next = current.copyWithSkillLevel(
      skillId,
      level,
    );
    _checklistsByStudent[studentId] = next;
    notifyListeners();
    await _persist();
    await _pushRemoteIfConfigured(
      schoolId: schoolId,
      studentId: studentId,
      checklist: next,
      totalHoursCompleted: totalHoursCompleted,
      instructorUid: instructorUid,
    );
  }

  Future<void> setInstructorNote(
    String note, {
    String studentId = defaultStudentId,
    String? schoolId,
    double totalHoursCompleted = 0.0,
    String? instructorUid,
  }) async {
    final OskPracticalSkillsChecklist current = checklistFor(
      studentId: studentId,
    );
    final OskPracticalSkillsChecklist next = current.copyWithNote(note);
    _checklistsByStudent[studentId] = next;
    notifyListeners();
    await _persist();
    await _pushRemoteIfConfigured(
      schoolId: schoolId,
      studentId: studentId,
      checklist: next,
      totalHoursCompleted: totalHoursCompleted,
      instructorUid: instructorUid,
    );
  }

  Future<void> replaceChecklist(
    OskPracticalSkillsChecklist checklist, {
    String studentId = defaultStudentId,
    String? schoolId,
    double totalHoursCompleted = 0.0,
    String? instructorUid,
  }) async {
    _checklistsByStudent[studentId] = checklist;
    notifyListeners();
    await _persist();
    await _pushRemoteIfConfigured(
      schoolId: schoolId,
      studentId: studentId,
      checklist: checklist,
      totalHoursCompleted: totalHoursCompleted,
      instructorUid: instructorUid,
    );
  }

  Future<void> resetChecklist({String studentId = defaultStudentId}) async {
    _checklistsByStudent.remove(studentId);
    notifyListeners();
    await _persist();
  }

  Future<void> _pushRemoteIfConfigured({
    required String? schoolId,
    required String studentId,
    required OskPracticalSkillsChecklist checklist,
    required double totalHoursCompleted,
    required String? instructorUid,
  }) async {
    final String cleanSchoolId = schoolId?.trim() ?? '';
    final String cleanStudentId = studentId.trim();
    if (cleanSchoolId.isEmpty || cleanStudentId.isEmpty) {
      return;
    }
    final OskPracticalChecklistRemoteGateway? gateway = _resolveRemoteGateway();
    if (gateway == null) {
      return;
    }
    await gateway.saveChecklist(
      schoolId: cleanSchoolId,
      studentId: cleanStudentId,
      checklist: checklist,
      totalHoursCompleted: totalHoursCompleted,
      instructorUid: instructorUid ?? '',
    );
  }

  Future<void> _persist() async {
    final SharedPreferences? prefs = await _resolvePrefsSafely();
    if (prefs == null) {
      return;
    }

    final Map<String, dynamic> studentsPayload = <String, dynamic>{};
    _checklistsByStudent.forEach((
      String studentId,
      OskPracticalSkillsChecklist checklist,
    ) {
      studentsPayload[studentId] = checklist.toJson();
    });

    final String payload = jsonEncode(<String, dynamic>{
      'version': 1,
      'students': studentsPayload,
    });
    _lastRawJson = payload;
    await prefs.setString(storageKey, payload);
  }

  Future<SharedPreferences?> _resolvePrefsSafely() async {
    if (_loadedPrefs != null) {
      return _loadedPrefs;
    }
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _loadedPrefs = prefs;
      return prefs;
    } catch (_) {
      return null;
    }
  }

  void resetCache() {
    _loadedPrefs = null;
    _lastRawJson = null;
    _checklistsByStudent.clear();
    _isInitialized = false;
  }
}
