import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  OskPracticalLessonsChecklistService.detached();

  SharedPreferences? _loadedPrefs;
  String? _lastRawJson;
  bool _isInitialized = false;

  final Map<String, OskPracticalSkillsChecklist> _checklistsByStudent =
      <String, OskPracticalSkillsChecklist>{};

  bool get isInitialized => _isInitialized;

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

  /// Zwraca checklistę dla kursanta OSK; jeśli nie była jeszcze zapisana,
  /// wylicza deterministyczny stan początkowy na podstawie postępu w OSK.
  OskPracticalSkillsChecklist checklistForAdminStudent({
    required String studentId,
    required int completedModules,
    required bool practicalDrivesApproved,
  }) {
    final OskPracticalSkillsChecklist? existing =
        _checklistsByStudent[studentId];
    if (existing != null) {
      return existing;
    }
    return buildSeedChecklist(
      completedModules: completedModules,
      practicalDrivesApproved: practicalDrivesApproved,
    );
  }

  static OskPracticalSkillsChecklist buildSeedChecklist({
    required int completedModules,
    required bool practicalDrivesApproved,
  }) {
    if (!practicalDrivesApproved && completedModules < 15) {
      return OskPracticalSkillsChecklist.empty();
    }
    final Map<String, int> seeded = <String, int>{};
    for (final OskPracticalSkillItem skill
        in OskPracticalSkillsChecklist.mandatorySkills) {
      if (skill.number <= 3) {
        seeded[skill.id] = 3;
      } else if (skill.number <= 10) {
        seeded[skill.id] = practicalDrivesApproved ? 2 : 1;
      } else if (skill.number <= 15) {
        seeded[skill.id] = practicalDrivesApproved ? 1 : 0;
      } else {
        seeded[skill.id] = 0;
      }
    }
    return OskPracticalSkillsChecklist(
      ratings: Map<String, int>.unmodifiable(seeded),
    );
  }

  Future<void> setSkillLevel(
    String skillId,
    int level, {
    String studentId = defaultStudentId,
  }) async {
    final OskPracticalSkillsChecklist current = checklistFor(
      studentId: studentId,
    );
    _checklistsByStudent[studentId] = current.copyWithSkillLevel(
      skillId,
      level,
    );
    notifyListeners();
    await _persist();
  }

  Future<void> setInstructorNote(
    String note, {
    String studentId = defaultStudentId,
  }) async {
    final OskPracticalSkillsChecklist current = checklistFor(
      studentId: studentId,
    );
    _checklistsByStudent[studentId] = current.copyWithNote(note);
    notifyListeners();
    await _persist();
  }

  Future<void> replaceChecklist(
    OskPracticalSkillsChecklist checklist, {
    String studentId = defaultStudentId,
  }) async {
    _checklistsByStudent[studentId] = checklist;
    notifyListeners();
    await _persist();
  }

  Future<void> resetChecklist({String studentId = defaultStudentId}) async {
    _checklistsByStudent.remove(studentId);
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final SharedPreferences prefs =
        _loadedPrefs ?? await SharedPreferences.getInstance();
    _loadedPrefs = prefs;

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

  void resetCache() {
    _loadedPrefs = null;
    _lastRawJson = null;
    _checklistsByStudent.clear();
    _isInitialized = false;
  }
}
