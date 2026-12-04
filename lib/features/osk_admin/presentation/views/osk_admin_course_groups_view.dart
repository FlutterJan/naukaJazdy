import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Tryb realizacji szkolenia teoretycznego w grupie kursowej OSK.
enum OskCourseTrainingMode {
  hybrid('Stacjonarno-Hybrydowy'),
  eLearning('E-Learning pod nadzorem OSK'),
  externalWord('Eksternistyczny – po teorii w WORD');

  final String label;

  const OskCourseTrainingMode(this.label);
}

/// Pojedyncze spotkanie (blok 2 godzin lekcyjnych) w harmonogramie grupy OSK.
@immutable
class OskGroupScheduleSession {
  final int sessionNumber;
  final int moduleNumber;
  final String moduleTitle;
  final DateTime date;
  final String startTime;
  final String endTime;
  final int teachingHours;
  final String roomOrLink;
  final bool isCompleted;

  const OskGroupScheduleSession({
    required this.sessionNumber,
    required this.moduleNumber,
    required this.moduleTitle,
    required this.date,
    this.startTime = '17:00',
    this.endTime = '18:30',
    this.teachingHours = 2,
    this.roomOrLink = 'Sala Wykładowa A / E-Wykład',
    this.isCompleted = false,
  });

  String get moduleCode => moduleNumber.toString().padLeft(2, '0');

  OskGroupScheduleSession copyWith({
    int? sessionNumber,
    int? moduleNumber,
    String? moduleTitle,
    DateTime? date,
    String? startTime,
    String? endTime,
    int? teachingHours,
    String? roomOrLink,
    bool? isCompleted,
  }) {
    return OskGroupScheduleSession(
      sessionNumber: sessionNumber ?? this.sessionNumber,
      moduleNumber: moduleNumber ?? this.moduleNumber,
      moduleTitle: moduleTitle ?? this.moduleTitle,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      teachingHours: teachingHours ?? this.teachingHours,
      roomOrLink: roomOrLink ?? this.roomOrLink,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Model grupy kursowej OSK wraz z 30-godzinnym harmonogramem zajęć teoretycznych.
@immutable
class OskCourseGroupModel {
  final String groupId;
  final String groupName;
  final String licenseCategory;
  final OskCourseTrainingMode trainingMode;
  final String lecturerName;
  final DateTime startDate;
  final DateTime plannedEndDate;
  final List<String> studentIds;
  final List<OskGroupScheduleSession> scheduleSessions;
  final Set<int> weekdays;

  const OskCourseGroupModel({
    required this.groupId,
    required this.groupName,
    required this.licenseCategory,
    required this.trainingMode,
    required this.lecturerName,
    required this.startDate,
    required this.plannedEndDate,
    required this.studentIds,
    required this.scheduleSessions,
    this.weekdays = const <int>{
      DateTime.monday,
      DateTime.wednesday,
      DateTime.friday,
    },
  });

  int get totalTeachingHours => scheduleSessions.fold<int>(
        0,
        (int sum, OskGroupScheduleSession s) => sum + s.teachingHours,
      );

  int get completedSessionsCount =>
      scheduleSessions.where((OskGroupScheduleSession s) => s.isCompleted).length;

  OskCourseGroupModel copyWith({
    String? groupId,
    String? groupName,
    String? licenseCategory,
    OskCourseTrainingMode? trainingMode,
    String? lecturerName,
    DateTime? startDate,
    DateTime? plannedEndDate,
    List<String>? studentIds,
    List<OskGroupScheduleSession>? scheduleSessions,
    Set<int>? weekdays,
  }) {
    return OskCourseGroupModel(
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      licenseCategory: licenseCategory ?? this.licenseCategory,
      trainingMode: trainingMode ?? this.trainingMode,
      lecturerName: lecturerName ?? this.lecturerName,
      startDate: startDate ?? this.startDate,
      plannedEndDate: plannedEndDate ?? this.plannedEndDate,
      studentIds: studentIds ?? this.studentIds,
      scheduleSessions: scheduleSessions ?? this.scheduleSessions,
      weekdays: weekdays ?? this.weekdays,
    );
  }

  /// Konwertuje grupę do mapy zgodnej z regułami Firestore `schools/{schoolId}/groups/{groupId}`.
  Map<String, Object?> toFirestoreMap({
    required String instructorUid,
    required bool isNew,
  }) {
    final String cleanCat = licenseCategory.trim().toUpperCase();
    const Set<String> allowedCats = <String>{
      'A',
      'A1',
      'A2',
      'AM',
      'B',
      'B+E',
      'C',
      'C+E',
      'D',
      'T',
    };
    final String safeCategory =
        allowedCats.contains(cleanCat) ? cleanCat : 'B';
    final DateTime safeEndDate = plannedEndDate.isBefore(startDate)
        ? startDate
        : plannedEndDate;
    final String safeName = groupName.trim().isEmpty
        ? OskCourseGroupScheduleGenerator.defaultGroupName(
            category: safeCategory,
            now: startDate,
          )
        : (groupName.trim().length > 160
            ? groupName.trim().substring(0, 160)
            : groupName.trim());
    final String safeLecturer = lecturerName.trim().isEmpty
        ? 'Wykładowca OSK'
        : (lecturerName.trim().length > 120
            ? lecturerName.trim().substring(0, 120)
            : lecturerName.trim());
    final String safeInstructorUid = instructorUid.trim().isEmpty
        ? 'owner'
        : (instructorUid.trim().length > 128
            ? instructorUid.trim().substring(0, 128)
            : instructorUid.trim());

    final List<Map<String, Object?>> serializedSessions = scheduleSessions
        .take(30)
        .map(
          (OskGroupScheduleSession s) => <String, Object?>{
            'sessionNumber': s.sessionNumber,
            'moduleNumber': s.moduleNumber,
            'moduleTitle': s.moduleTitle,
            'dateIso': s.date.toIso8601String(),
            'startTime': s.startTime,
            'endTime': s.endTime,
            'teachingHours': s.teachingHours,
            'roomOrLink': s.roomOrLink,
            'isCompleted': s.isCompleted,
          },
        )
        .toList(growable: false);

    return <String, Object?>{
      if (isNew) 'groupId': groupId,
      'name': safeName,
      'licenseCategory': safeCategory,
      'instructorUid': safeInstructorUid,
      'instructorName': safeLecturer,
      'startDate': Timestamp.fromDate(startDate.toUtc()),
      'endDate': Timestamp.fromDate(safeEndDate.toUtc()),
      'sessions': serializedSessions,
      'studentIds': studentIds.take(500).toList(growable: false),
      'active': true,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static OskCourseGroupModel fromFirestoreMap(
    Map<String, Object?> data, {
    required String docId,
  }) {
    final DateTime fallbackStart =
        OskCourseGroupScheduleGenerator.nextOrCurrentMonday();
    final Object? rawStart = data['startDate'];
    final DateTime startDate = rawStart is Timestamp
        ? rawStart.toDate()
        : (DateTime.tryParse(rawStart?.toString() ?? '') ?? fallbackStart);
    final Object? rawEnd = data['endDate'];
    final DateTime endDate = rawEnd is Timestamp
        ? rawEnd.toDate()
        : (DateTime.tryParse(rawEnd?.toString() ?? '') ?? startDate);

    final List<Object?> rawSessions =
        (data['sessions'] as List<Object?>?) ?? const <Object?>[];
    final List<OskGroupScheduleSession> parsedSessions =
        <OskGroupScheduleSession>[];
    for (int i = 0; i < rawSessions.length; i++) {
      final Object? item = rawSessions[i];
      if (item is Map) {
        final Map<String, Object?> map = Map<String, Object?>.from(item);
        final int sessionNum =
            (map['sessionNumber'] as num?)?.toInt() ?? (i + 1);
        final int moduleNum =
            (map['moduleNumber'] as num?)?.toInt() ?? sessionNum;
        final Object? rawDate = map['dateIso'] ?? map['date'];
        final DateTime sessionDate = rawDate is Timestamp
            ? rawDate.toDate()
            : (DateTime.tryParse(rawDate?.toString() ?? '') ?? startDate);
        parsedSessions.add(
          OskGroupScheduleSession(
            sessionNumber: sessionNum,
            moduleNumber: moduleNum,
            moduleTitle: (map['moduleTitle'] as String?) ?? 'Moduł $moduleNum',
            date: sessionDate,
            startTime: (map['startTime'] as String?) ?? '17:00',
            endTime: (map['endTime'] as String?) ?? '18:30',
            teachingHours: (map['teachingHours'] as num?)?.toInt() ?? 2,
            roomOrLink: (map['roomOrLink'] as String?) ??
                'Sala Wykładowa A / E-Wykład',
            isCompleted: (map['isCompleted'] as bool?) ?? false,
          ),
        );
      }
    }

    final Set<int> weekdays = parsedSessions
        .map((OskGroupScheduleSession s) => s.date.weekday)
        .toSet();
    final List<OskGroupScheduleSession> effectiveSessions =
        parsedSessions.isNotEmpty
            ? parsedSessions
            : OskCourseGroupScheduleGenerator.generate30hSchedule(
                startDate: startDate,
                weekdays: weekdays,
              );

    final List<String> studentIds =
        ((data['studentIds'] as List<Object?>?) ?? const <Object?>[])
            .map((Object? e) => e?.toString().trim() ?? '')
            .where((String s) => s.isNotEmpty)
            .toList(growable: false);

    final String groupId =
        (data['groupId'] as String?)?.trim().isNotEmpty == true
            ? (data['groupId'] as String).trim()
            : docId;
    final String category =
        (data['licenseCategory'] as String?)?.trim().isNotEmpty == true
            ? (data['licenseCategory'] as String).trim()
            : 'B';
    final String groupName =
        (data['name'] as String?)?.trim().isNotEmpty == true
            ? (data['name'] as String).trim()
            : OskCourseGroupScheduleGenerator.defaultGroupName(
                category: category,
                now: startDate,
              );
    final String lecturer =
        (data['instructorName'] as String?)?.trim().isNotEmpty == true
            ? (data['instructorName'] as String).trim()
            : 'Wykładowca OSK';

    return OskCourseGroupModel(
      groupId: groupId,
      groupName: groupName,
      licenseCategory: category,
      trainingMode: OskCourseTrainingMode.hybrid,
      lecturerName: lecturer,
      startDate: startDate,
      plannedEndDate:
          effectiveSessions.isNotEmpty ? effectiveSessions.last.date : endDate,
      studentIds: studentIds,
      scheduleSessions: effectiveSessions,
      weekdays: weekdays.isEmpty
          ? const <int>{DateTime.monday, DateTime.wednesday, DateTime.friday}
          : weekdays,
    );
  }
}

/// Generator harmonogramu 30h (15 bloków × 2h) oraz wydruku A4 dla Starostwa.
abstract final class OskCourseGroupScheduleGenerator {
  static const List<String> _fallbackModuleTitles = <String>[
    'Przepisy ogólne, definicje i hierarchia sygnałów',
    'Znaki ostrzegawcze i zakazu (grupa A i B)',
    'Znaki nakazu, informacyjne oraz poziome',
    'Przecięcia dróg i pierwszeństwo przejazdu',
    'Prędkość bezpieczna, odstęp i hamowanie',
    'Manewry: wyprzedzanie, wymijanie, omijanie',
    'Włączanie się do ruchu, zmiana pasa i zawracanie',
    'Przejazdy kolejowe, tramwajowe i piesi',
    'Zatrzymanie, postój i holowanie pojazdów',
    'Autostrady, drogi ekspresowe i tunele',
    'Światła zewnętrzne, widoczność i warunki atmosferyczne',
    'Warunki techniczne pojazdu i obowiązkowe wyposażenie',
    'Ekonomiczna jazda (eco-driving) i systemy ADAS',
    'Czynnik ludzki, alkohol, zmęczenie i odpowiedzialność',
    'Pierwsza pomoc przedmedyczna (RKO 30:2) i wypadek',
  ];

  /// Generuje dokładnie 15 spotkań po 2 godziny lekcyjne (= 30h) dla modułów 01..15.
  static List<OskGroupScheduleSession> generate30hSchedule({
    required DateTime startDate,
    required Set<int> weekdays,
    String startTime = '17:00',
    String endTime = '18:30',
    String roomOrLink = 'Sala Wykładowa A / E-Wykład',
    int completedSessionsCount = 0,
  }) {
    final Set<int> safeWeekdays = weekdays.isEmpty
        ? const <int>{DateTime.monday, DateTime.wednesday, DateTime.friday}
        : weekdays;

    const List<OskModule> catalogModules = OskCourseCurriculumCatalog.allModules;
    final List<OskGroupScheduleSession> sessions = <OskGroupScheduleSession>[];
    DateTime cursor = DateTime(startDate.year, startDate.month, startDate.day);

    for (int i = 0; i < 15; i++) {
      while (!safeWeekdays.contains(cursor.weekday)) {
        cursor = cursor.add(const Duration(days: 1));
      }
      final int moduleNum = i + 1;
      final String moduleTitle = i < catalogModules.length
          ? catalogModules[i].titlePl
          : _fallbackModuleTitles[i];

      sessions.add(
        OskGroupScheduleSession(
          sessionNumber: moduleNum,
          moduleNumber: moduleNum,
          moduleTitle: moduleTitle,
          date: cursor,
          startTime: startTime,
          endTime: endTime,
          teachingHours: 2,
          roomOrLink: roomOrLink,
          isCompleted: i < completedSessionsCount,
        ),
      );
      cursor = cursor.add(const Duration(days: 1));
    }

    return sessions;
  }

  static const List<String> _polishMonths = <String>[
    'Styczeń',
    'Luty',
    'Marzec',
    'Kwiecień',
    'Maj',
    'Czerwiec',
    'Lipiec',
    'Sierpień',
    'Wrzesień',
    'Październik',
    'Listopad',
    'Grudzień',
  ];

  /// Zwraca najbliższy poniedziałek (lub bieżący dzień, jeśli to poniedziałek).
  static DateTime nextOrCurrentMonday([DateTime? reference]) {
    final DateTime base = reference ?? DateTime.now();
    final DateTime dayOnly = DateTime(base.year, base.month, base.day);
    final int delta = (DateTime.monday - dayOnly.weekday + 7) % 7;
    return dayOnly.add(Duration(days: delta));
  }

  static String polishMonthName(int month) {
    final int idx = (month - 1).clamp(0, _polishMonths.length - 1);
    return _polishMonths[idx];
  }

  static String defaultGroupName({String category = 'B', DateTime? now}) {
    final DateTime ref = now ?? DateTime.now();
    final String cleanCat =
        category.trim().isEmpty ? 'B' : category.trim().toUpperCase();
    return 'Kurs Kat. $cleanCat – ${polishMonthName(ref.month)} ${ref.year}';
  }

  static String defaultGroupCode({String category = 'B', DateTime? now}) {
    final DateTime ref = now ?? DateTime.now();
    final String cleanCat =
        category.trim().isEmpty ? 'B' : category.trim().toUpperCase();
    final String month = ref.month.toString().padLeft(2, '0');
    return '$cleanCat-${ref.year}/$month Dzienna';
  }

  /// Buduje domyślne grupy kursowe na podstawie listy kursantów szkoły.
  static List<OskCourseGroupModel> buildDefaultGroupsFromStudents({
    required List<OskAdminStudentRecord> students,
    required OskAdminSchoolProfile school,
    DateTime? now,
  }) {
    if (students.isEmpty) {
      return const <OskCourseGroupModel>[];
    }

    final DateTime baseMonday = nextOrCurrentMonday(now);
    final Map<String, List<OskAdminStudentRecord>> grouped =
        <String, List<OskAdminStudentRecord>>{};
    for (final OskAdminStudentRecord student in students) {
      grouped
          .putIfAbsent(student.groupName, () => <OskAdminStudentRecord>[])
          .add(student);
    }

    int index = 0;
    final List<OskCourseGroupModel> groups = <OskCourseGroupModel>[];
    for (final MapEntry<String, List<OskAdminStudentRecord>> entry
        in grouped.entries) {
      index++;
      final List<OskAdminStudentRecord> members = entry.value;
      final String category = members.first.category;
      final bool isWeekend = entry.key.toLowerCase().contains('weekend');
      final bool isForeign = entry.key.toLowerCase().contains('ua/en');
      final Set<int> weekdays = isWeekend
          ? const <int>{DateTime.saturday, DateTime.sunday}
          : const <int>{
              DateTime.monday,
              DateTime.wednesday,
              DateTime.friday,
            };
      final DateTime start = baseMonday.add(Duration(days: index - 1));
      final int avgCompleted = members.isEmpty
          ? 0
          : (members
                      .map((OskAdminStudentRecord s) => s.completedModules)
                      .reduce((int a, int b) => a + b) /
                  members.length)
              .round()
              .clamp(0, 15);
      final List<OskGroupScheduleSession> sessions = generate30hSchedule(
        startDate: start,
        weekdays: weekdays,
        startTime: isWeekend ? '09:00' : '17:00',
        endTime: isWeekend ? '10:30' : '18:30',
        roomOrLink: isForeign
            ? 'Sala B (PL/UA/EN) / E-Wykład'
            : 'Sala Wykładowa A / E-Wykład',
        completedSessionsCount: avgCompleted,
      );

      groups.add(
        OskCourseGroupModel(
          groupId: 'grp_${index}_${entry.key.hashCode.abs()}',
          groupName: entry.key,
          licenseCategory: category,
          trainingMode: isForeign
              ? OskCourseTrainingMode.eLearning
              : OskCourseTrainingMode.hybrid,
          lecturerName: members.first.assignedInstructor,
          startDate: start,
          plannedEndDate: sessions.last.date,
          studentIds: members
              .map((OskAdminStudentRecord s) => s.id)
              .toList(growable: false),
          scheduleSessions: sessions,
          weekdays: weekdays,
        ),
      );
    }

    return groups;
  }

  static String formatDate(DateTime date) {
    final String d = date.day.toString().padLeft(2, '0');
    final String m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  /// Buduje dokument HTML w formacie A4 dla kontroli ze Starostwa.
  static String buildStarostwoA4Html({
    required OskCourseGroupModel group,
    required OskAdminSchoolProfile school,
    required List<OskAdminStudentRecord> groupStudents,
  }) {
    final StringBuffer rows = StringBuffer();
    for (final OskGroupScheduleSession session in group.scheduleSessions) {
      rows.writeln('''
<tr>
  <td>${session.sessionNumber}</td>
  <td>${formatDate(session.date)} (${session.startTime}–${session.endTime})</td>
  <td>Moduł ${session.moduleCode}</td>
  <td>${_escapeHtml(session.moduleTitle)}</td>
  <td>${session.teachingHours}h</td>
  <td>${_escapeHtml(group.lecturerName)}</td>
</tr>''');
    }

    return '''<!DOCTYPE html>
<html lang="pl">
<head>
<meta charset="utf-8" />
<title>Harmonogram Zajęć Teoretycznych – ${_escapeHtml(group.groupName)}</title>
<style>
  @page { size: A4; margin: 14mm; }
  body { font-family: Inter, Arial, sans-serif; color: #0F172A; font-size: 11px; line-height: 1.4; }
  h1 { font-size: 16px; margin: 0 0 4px 0; }
  .meta { border: 1px solid #CBD5E1; border-radius: 6px; padding: 10px; margin-bottom: 12px; }
  table { width: 100%; border-collapse: collapse; margin-top: 8px; }
  th, td { border: 1px solid #CBD5E1; padding: 5px 6px; text-align: left; }
  th { background: #F1F5F9; font-weight: 700; }
  .signatures { display: flex; justify-content: space-between; margin-top: 28px; }
  .sig-box { width: 42%; border-top: 1px solid #334155; padding-top: 6px; text-align: center; }
</style>
</head>
<body>
  <h1>HARMONOGRAM ZAJĘĆ TEORETYCZNYCH GRUPY KURSOWEJ (A4 DLA STAROSTWA)</h1>
  <div class="meta">
    <strong>Ośrodek Szkolenia Kierowców:</strong> ${_escapeHtml(school.schoolName)} (Nr ewid. ${school.registryNumber})<br/>
    <strong>Adres:</strong> ${_escapeHtml(school.address)} • <strong>Miasto:</strong> ${_escapeHtml(school.city)}<br/>
    <strong>Grupa kursowa:</strong> ${_escapeHtml(group.groupName)} • <strong>Kategoria:</strong> Kat. ${_escapeHtml(group.licenseCategory)}<br/>
    <strong>Tryb szkolenia:</strong> ${_escapeHtml(group.trainingMode.label)} • <strong>Wykładowca:</strong> ${_escapeHtml(group.lecturerName)}<br/>
    <strong>Termin:</strong> ${formatDate(group.startDate)} – ${formatDate(group.plannedEndDate)} • <strong>Liczba kursantów:</strong> ${groupStudents.length} • <strong>Wymiar:</strong> ${group.totalTeachingHours} godz. lekcyjnych
  </div>
  <table>
    <thead>
      <tr>
        <th>Lp.</th>
        <th>Data i godzina</th>
        <th>Moduł</th>
        <th>Blok tematyczny (Program OSK)</th>
        <th>Wymiar</th>
        <th>Wykładowca</th>
      </tr>
    </thead>
    <tbody>
      ${rows.toString()}
    </tbody>
  </table>
  <div class="signatures">
    <div class="sig-box">Podpis wykładowcy prowadzącego</div>
    <div class="sig-box">Pieczęć i podpis Kierownika OSK</div>
  </div>
</body>
</html>''';
  }

  static String _escapeHtml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }
}

/// Abstrakcyjna bramka chmurowa dla grup kursowych `schools/{schoolId}/groups/{groupId}`.
abstract interface class OskCourseGroupsRemoteGateway {
  Stream<List<OskCourseGroupModel>> watchGroups(String schoolId);

  Future<void> saveGroup({
    required String schoolId,
    required OskCourseGroupModel group,
    required String instructorUid,
    required bool isNew,
  });
}

/// Produkcyjna implementacja [OskCourseGroupsRemoteGateway] oparta o Cloud Firestore.
class FirestoreOskCourseGroupsGateway implements OskCourseGroupsRemoteGateway {
  final FirebaseFirestore? _injectedFirestore;
  final Duration requestTimeout;

  FirestoreOskCourseGroupsGateway({
    FirebaseFirestore? firestore,
    this.requestTimeout = const Duration(seconds: 12),
  }) : _injectedFirestore = firestore;

  FirebaseFirestore? _resolveFirestore() {
    if (_injectedFirestore != null) return _injectedFirestore;
    return FirebaseBootstrap.firestoreOrNull;
  }

  @override
  Stream<List<OskCourseGroupModel>> watchGroups(String schoolId) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    if (firestore == null || cleanSchoolId.isEmpty) {
      return const Stream<List<OskCourseGroupModel>>.empty();
    }

    return firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('groups')
        .orderBy('startDate', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .where(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    (doc.data()['active'] as bool?) ?? true,
              )
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    OskCourseGroupModel.fromFirestoreMap(
                  Map<String, Object?>.from(doc.data()),
                  docId: doc.id,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<void> saveGroup({
    required String schoolId,
    required OskCourseGroupModel group,
    required String instructorUid,
    required bool isNew,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    if (firestore == null || cleanSchoolId.isEmpty || group.groupId.isEmpty) {
      return;
    }

    final DocumentReference<Map<String, dynamic>> docRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('groups')
        .doc(group.groupId);

    try {
      if (isNew) {
        await docRef
            .set(group.toFirestoreMap(instructorUid: instructorUid, isNew: true))
            .timeout(requestTimeout);
      } else {
        await docRef
            .update(
              group.toFirestoreMap(instructorUid: instructorUid, isNew: false),
            )
            .timeout(requestTimeout);
      }
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskCourseGroups',
        'Błąd zapisu grupy ${group.groupId} (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'FirestoreOskCourseGroups',
        'Przekroczono czas zapisu grupy ${group.groupId}.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskCourseGroups',
          'Nie udało się zapisać grupy zdalnie: $error',
        );
      }
    }
  }
}

/// Widok zarządzania grupami kursowymi i harmonogramem 30h wykładów OSK.
class OskAdminCourseGroupsView extends StatefulWidget {
  final List<OskAdminStudentRecord> students;
  final OskAdminSchoolProfile? school;
  final String? schoolId;
  final String? currentUserUid;
  final bool isDemoSession;
  final OskCourseGroupsRemoteGateway? remoteGateway;
  final List<OskCourseGroupModel>? initialGroups;
  final ValueChanged<OskAdminStudentRecord>? onStudentTap;
  final List<String> Function(OskCourseGroupModel group)? onGenerateGroupVouchers;

  const OskAdminCourseGroupsView({
    super.key,
    required this.students,
    this.school,
    this.schoolId,
    this.currentUserUid,
    this.isDemoSession = false,
    this.remoteGateway,
    this.initialGroups,
    this.onStudentTap,
    this.onGenerateGroupVouchers,
  });

  @override
  State<OskAdminCourseGroupsView> createState() =>
      _OskAdminCourseGroupsViewState();
}

class _OskAdminCourseGroupsViewState extends State<OskAdminCourseGroupsView> {
  late List<OskCourseGroupModel> _groups;
  String? _selectedGroupId;
  List<String> _lastGeneratedCodes = const <String>[];
  String? _lastGeneratedForGroupName;
  int _localVoucherSeq = 400;
  StreamSubscription<List<OskCourseGroupModel>>? _groupsSubscription;
  String? _subscribedSchoolId;
  final Set<String> _remoteGroupIds = <String>{};

  OskAdminSchoolProfile get _effectiveSchool =>
      widget.school ?? const OskAdminSchoolProfile.empty();

  String get _effectiveSchoolId {
    final String? explicit = widget.schoolId?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return _effectiveSchool.schoolCode.trim();
  }

  OskCourseGroupsRemoteGateway? get _effectiveRemoteGateway {
    if (widget.remoteGateway != null) return widget.remoteGateway;
    if (!FirebaseBootstrap.isAvailable) return null;
    return FirestoreOskCourseGroupsGateway();
  }

  @override
  void initState() {
    super.initState();
    _groups = widget.initialGroups != null && widget.initialGroups!.isNotEmpty
        ? List<OskCourseGroupModel>.of(widget.initialGroups!)
        : OskCourseGroupScheduleGenerator.buildDefaultGroupsFromStudents(
            students: widget.students,
            school: _effectiveSchool,
          );
    _selectedGroupId = _groups.isEmpty ? null : _groups.first.groupId;
    _syncRemoteGroupsSubscription();
  }

  @override
  void dispose() {
    _cancelRemoteGroupsSubscription();
    super.dispose();
  }

  void _cancelRemoteGroupsSubscription() {
    final StreamSubscription<List<OskCourseGroupModel>>? sub =
        _groupsSubscription;
    _groupsSubscription = null;
    _subscribedSchoolId = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
  }

  void _syncRemoteGroupsSubscription() {
    if (widget.isDemoSession || widget.initialGroups != null) {
      _cancelRemoteGroupsSubscription();
      return;
    }
    final String schoolId = _effectiveSchoolId;
    final OskCourseGroupsRemoteGateway? gateway = _effectiveRemoteGateway;
    if (schoolId.isEmpty || gateway == null) {
      _cancelRemoteGroupsSubscription();
      return;
    }
    if (_subscribedSchoolId == schoolId && _groupsSubscription != null) {
      return;
    }

    _cancelRemoteGroupsSubscription();
    _subscribedSchoolId = schoolId;
    _groupsSubscription = gateway.watchGroups(schoolId).listen(
      (List<OskCourseGroupModel> remoteGroups) {
        if (!mounted) return;
        _remoteGroupIds
          ..clear()
          ..addAll(remoteGroups.map((OskCourseGroupModel g) => g.groupId));
        final List<OskCourseGroupModel> fallbackFromStudents =
            OskCourseGroupScheduleGenerator.buildDefaultGroupsFromStudents(
          students: widget.students,
          school: _effectiveSchool,
        );
        final Set<String> remoteNames =
            remoteGroups.map((OskCourseGroupModel g) => g.groupName).toSet();
        final List<OskCourseGroupModel> merged = <OskCourseGroupModel>[
          ...remoteGroups,
          ...fallbackFromStudents.where(
            (OskCourseGroupModel g) => !remoteNames.contains(g.groupName),
          ),
        ];
        setState(() {
          _groups = merged;
          if (_groups.isEmpty) {
            _selectedGroupId = null;
          } else if (_selectedGroupId == null ||
              !_groups.any((OskCourseGroupModel g) => g.groupId == _selectedGroupId)) {
            _selectedGroupId = _groups.first.groupId;
          }
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.error(
          'OskAdminCourseGroupsView',
          'Błąd strumienia grup kursowych ($schoolId): $error',
        );
      },
    );
  }

  @override
  void didUpdateWidget(covariant OskAdminCourseGroupsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.schoolId != widget.schoolId ||
        oldWidget.isDemoSession != widget.isDemoSession ||
        oldWidget.school?.schoolCode != widget.school?.schoolCode) {
      _syncRemoteGroupsSubscription();
    }
    if (widget.initialGroups == null &&
        oldWidget.students.length != widget.students.length) {
      final List<OskCourseGroupModel> rebuilt =
          OskCourseGroupScheduleGenerator.buildDefaultGroupsFromStudents(
        students: widget.students,
        school: _effectiveSchool,
      );
      final Set<String> existingNames =
          _groups.map((OskCourseGroupModel g) => g.groupName).toSet();
      final List<OskCourseGroupModel> customGroups = _groups
          .where(
            (OskCourseGroupModel g) => !rebuilt
                .any((OskCourseGroupModel r) => r.groupName == g.groupName),
          )
          .toList();
      _groups = <OskCourseGroupModel>[
        ...customGroups,
        ...rebuilt.map((OskCourseGroupModel r) {
          if (!existingNames.contains(r.groupName)) return r;
          final OskCourseGroupModel prev = _groups.firstWhere(
            (OskCourseGroupModel g) => g.groupName == r.groupName,
          );
          return prev.copyWith(studentIds: r.studentIds);
        }),
      ];
      if (_groups.isEmpty) {
        _selectedGroupId = null;
      } else if (_selectedGroupId == null ||
          !_groups.any((OskCourseGroupModel g) => g.groupId == _selectedGroupId)) {
        _selectedGroupId = _groups.first.groupId;
      }
    }
  }

  OskCourseGroupModel? get _selectedGroup {
    if (_groups.isEmpty) return null;
    final String? targetId = _selectedGroupId;
    if (targetId == null) return _groups.first;
    return _groups.firstWhere(
      (OskCourseGroupModel g) => g.groupId == targetId,
      orElse: () => _groups.first,
    );
  }

  List<OskAdminStudentRecord> _studentsForGroup(OskCourseGroupModel group) {
    final Set<String> idSet = group.studentIds.toSet();
    return widget.students
        .where(
          (OskAdminStudentRecord s) =>
              idSet.contains(s.id) || s.groupName == group.groupName,
        )
        .toList(growable: false);
  }

  _GroupProgressStats _computeGroupStats(
    OskCourseGroupModel group,
    List<OskAdminStudentRecord> groupStudents,
  ) {
    if (groupStudents.isEmpty) {
      final int avgPercent = ((group.completedSessionsCount / 15.0) * 100)
          .round()
          .clamp(0, 100);
      return _GroupProgressStats(
        averageProgressPercent: avgPercent,
        passedInternalCount: 0,
        totalStudentsCount: 0,
      );
    }

    final double avgRatio = groupStudents
            .map((OskAdminStudentRecord s) => s.progressRatio)
            .reduce((double a, double b) => a + b) /
        groupStudents.length;
    final int passedCount = groupStudents
        .where(
          (OskAdminStudentRecord s) =>
              s.internalExamScore != null && s.internalExamScore! >= 68,
        )
        .length;

    return _GroupProgressStats(
      averageProgressPercent: (avgRatio * 100).round().clamp(0, 100),
      passedInternalCount: passedCount,
      totalStudentsCount: groupStudents.length,
    );
  }

  void _toggleSessionCompletion(int sessionNumber) {
    final OskCourseGroupModel? currentGroup = _selectedGroup;
    if (currentGroup == null) return;
    OskCourseGroupModel? updatedGroup;

    setState(() {
      _groups = _groups.map((OskCourseGroupModel g) {
        if (g.groupId != currentGroup.groupId) return g;
        final List<OskGroupScheduleSession> updatedSessions =
            g.scheduleSessions.map((OskGroupScheduleSession s) {
          if (s.sessionNumber != sessionNumber) return s;
          return s.copyWith(isCompleted: !s.isCompleted);
        }).toList(growable: false);
        updatedGroup = g.copyWith(scheduleSessions: updatedSessions);
        return updatedGroup!;
      }).toList(growable: false);
    });

    if (updatedGroup != null && !widget.isDemoSession) {
      final OskCourseGroupsRemoteGateway? gateway = _effectiveRemoteGateway;
      final String schoolId = _effectiveSchoolId;
      if (gateway != null && schoolId.isNotEmpty) {
        final bool isNew = !_remoteGroupIds.contains(updatedGroup!.groupId);
        if (isNew) {
          _remoteGroupIds.add(updatedGroup!.groupId);
        }
        unawaited(
          gateway.saveGroup(
            schoolId: schoolId,
            group: updatedGroup!,
            instructorUid: widget.currentUserUid ?? 'owner',
            isNew: isNew,
          ),
        );
      }
    }
  }

  void _handleGenerateGroupVouchers(OskCourseGroupModel group) {
    List<String> codes;
    if (widget.onGenerateGroupVouchers != null) {
      codes = widget.onGenerateGroupVouchers!(group);
    } else {
      final int count = math.max(1, _studentsForGroup(group).length);
      final String schoolShort = OskAdminStateService.normalizeSchoolShortCode(
        _effectiveSchool.schoolCode,
      );
      final LicenseCategory cat = LicenseCategory.values.firstWhere(
        (LicenseCategory c) => c.code == group.licenseCategory.toUpperCase(),
        orElse: () => LicenseCategory.b,
      );
      codes = List<String>.generate(count, (_) {
        _localVoucherSeq++;
        return OskVoucherService.generateBatchVoucherCode(
          schoolId: schoolShort,
          sequenceIndex: _localVoucherSeq,
          category: cat,
          durationDays: 90,
        );
      });
    }

    setState(() {
      _lastGeneratedCodes = codes;
      _lastGeneratedForGroupName = group.groupName;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Wygenerowano paczkę ${codes.length} kodów dostępu dla grupy ${group.groupName}.',
          ),
        ),
      );
    }
  }

  Future<void> _openCreateGroupDialog() async {
    final OskCourseGroupModel? created = await showDialog<OskCourseGroupModel>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _CreateCourseGroupDialog(
          defaultLecturer: _effectiveSchool.leadInstructorName,
        );
      },
    );
    if (created != null && mounted) {
      setState(() {
        _groups = <OskCourseGroupModel>[created, ..._groups];
        _selectedGroupId = created.groupId;
      });
      if (!widget.isDemoSession) {
        final OskCourseGroupsRemoteGateway? gateway = _effectiveRemoteGateway;
        final String schoolId = _effectiveSchoolId;
        if (gateway != null && schoolId.isNotEmpty) {
          _remoteGroupIds.add(created.groupId);
          unawaited(
            gateway.saveGroup(
              schoolId: schoolId,
              group: created,
              instructorUid: widget.currentUserUid ?? 'owner',
              isNew: true,
            ),
          );
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Utworzono grupę "${created.groupName}" z harmonogramem 30h (15 bloków × 2h).',
          ),
        ),
      );
    }
  }

  Future<void> _openPrintScheduleDialog(
    OskCourseGroupModel group,
    List<OskAdminStudentRecord> groupStudents,
  ) async {
    final String htmlContent =
        OskCourseGroupScheduleGenerator.buildStarostwoA4Html(
      group: group,
      school: _effectiveSchool,
      groupStudents: groupStudents,
    );

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return Dialog(
          key: const Key('group_schedule_a4_dialog'),
          insetPadding: const EdgeInsets.all(24),
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860, maxHeight: 740),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.print_rounded,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Harmonogram Zajęć Teoretycznych Grupy (A4 dla Starostwa)',
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Zamknij podgląd',
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${_effectiveSchool.schoolName} • Nr ewid. ${_effectiveSchool.registryNumber}',
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Grupa: ${group.groupName} • Kat. ${group.licenseCategory} • ${group.trainingMode.label}',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        Text(
                          'Wykładowca: ${group.lecturerName} • Okres: ${OskCourseGroupScheduleGenerator.formatDate(group.startDate)} – ${OskCourseGroupScheduleGenerator.formatDate(group.plannedEndDate)} • Łącznie: ${group.totalTeachingHours}h lekcyjnych',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Table(
                        border: TableBorder.all(color: colors.border),
                        columnWidths: const <int, TableColumnWidth>{
                          0: FixedColumnWidth(44),
                          1: FixedColumnWidth(156),
                          2: FixedColumnWidth(82),
                          3: FlexColumnWidth(),
                          4: FixedColumnWidth(54),
                        },
                        children: <TableRow>[
                          TableRow(
                            decoration: BoxDecoration(
                              color: colors.surfaceElevated,
                            ),
                            children: const <Widget>[
                              _A4TableCell('Lp.', isHeader: true),
                              _A4TableCell('Data i godz.', isHeader: true),
                              _A4TableCell('Moduł', isHeader: true),
                              _A4TableCell('Temat bloku', isHeader: true),
                              _A4TableCell('Godz.', isHeader: true),
                            ],
                          ),
                          ...group.scheduleSessions.map(
                            (OskGroupScheduleSession s) => TableRow(
                              children: <Widget>[
                                _A4TableCell('${s.sessionNumber}'),
                                _A4TableCell(
                                  '${OskCourseGroupScheduleGenerator.formatDate(s.date)} ${s.startTime}',
                                ),
                                _A4TableCell('Moduł ${s.moduleCode}'),
                                _A4TableCell(s.moduleTitle),
                                _A4TableCell('${s.teachingHours}h'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: htmlContent));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Skopiowano kod HTML A4 harmonogramu do schowka.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.code_rounded, size: 18),
                        label: const Text('Kopiuj HTML A4'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: htmlContent));
                          Navigator.of(dialogContext).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Przygotowano wydruk A4 dla Starostwa (${group.groupName}).',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.print_rounded, size: 18),
                        label: const Text('Drukuj / Zapisz A4'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final OskCourseGroupModel? selectedGroup = _selectedGroup;
    final List<OskAdminStudentRecord> tomorrowDrives = widget.students
        .where((OskAdminStudentRecord s) => s.firstDriveTomorrow)
        .toList(growable: false);

    if (selectedGroup == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeaderBar(colors),
          const SizedBox(height: 16),
          Container(
            key: const Key('course_groups_empty_state'),
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Brak aktywnych grup kursowych',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Utwórz pierwszą grupę kursową (np. Kat. B Dzienna lub Weekendowa), aby automatycznie wygenerować 15 bloków wykładów po 2h (30h) oraz wydruk A4 dla Starostwa.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _openCreateGroupDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Utwórz pierwszą grupę'),
                ),
              ],
            ),
          ),
          if (tomorrowDrives.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            _buildTomorrowDrivesCard(colors, tomorrowDrives),
          ],
        ],
      );
    }

    final List<OskAdminStudentRecord> groupStudents =
        _studentsForGroup(selectedGroup);
    final _GroupProgressStats selectedStats =
        _computeGroupStats(selectedGroup, groupStudents);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildHeaderBar(colors),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _groups.map((OskCourseGroupModel group) {
            final List<OskAdminStudentRecord> members = _studentsForGroup(group);
            final _GroupProgressStats stats = _computeGroupStats(group, members);
            final bool isSelected = group.groupId == selectedGroup.groupId;

            return _GroupSummaryCard(
              group: group,
              stats: stats,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  _selectedGroupId = group.groupId;
                });
              },
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: 18),
        _buildSelectedGroupPanel(
          colors: colors,
          group: selectedGroup,
          stats: selectedStats,
          groupStudents: groupStudents,
        ),
        if (_lastGeneratedCodes.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          _buildGeneratedBatchCard(colors),
        ],
        const SizedBox(height: 16),
        _buildTomorrowDrivesCard(colors, tomorrowDrives),
      ],
    );
  }

  Widget _buildHeaderBar(AppColorExtension colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Grupy Kursowe i Harmonogram Wykładów (30h)',
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ewidencja grup szkoleniowych (15 bloków × 2h) i wydruk harmonogramu A4 dla Starostwa.',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          Semantics(
            button: true,
            label: 'Utwórz nową grupę kursową',
            child: FilledButton.icon(
              key: const Key('create_course_group_button'),
              onPressed: _openCreateGroupDialog,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Nowa grupa kursowa'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedGroupPanel({
    required AppColorExtension colors,
    required OskCourseGroupModel group,
    required _GroupProgressStats stats,
    required List<OskAdminStudentRecord> groupStudents,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _PillBadge(
                        label: 'Kat. ${group.licenseCategory}',
                        color: colors.primary,
                      ),
                      const SizedBox(width: 8),
                      _PillBadge(
                        label: group.trainingMode.label,
                        color: colors.secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    group.groupName,
                    style: AppTypography.headlineSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Wykładowca: ${group.lecturerName} • '
                    '${OskCourseGroupScheduleGenerator.formatDate(group.startDate)} – '
                    '${OskCourseGroupScheduleGenerator.formatDate(group.plannedEndDate)} • '
                    '${group.totalTeachingHours}h lekcyjnych (${group.completedSessionsCount}/15 bloków)',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  OutlinedButton.icon(
                    key: const Key('generate_group_vouchers_button'),
                    onPressed: () => _handleGenerateGroupVouchers(group),
                    icon: const Icon(Icons.confirmation_number_rounded, size: 18),
                    label: const Text('Generuj kody dla grupy'),
                  ),
                  FilledButton.icon(
                    key: const Key('print_group_schedule_button'),
                    onPressed: () =>
                        _openPrintScheduleDialog(group, groupStudents),
                    icon: const Icon(Icons.print_rounded, size: 18),
                    label: const Text('Harmonogram A4 (Starostwo)'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Średni postęp grupy: ${stats.averageProgressPercent}% • '
                  'Egzamin wewnętrzny zdało: ${stats.passedInternalCount} z ${stats.totalStudentsCount} osób',
                  key: const Key('group_progress_summary_text'),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: stats.averageProgressPercent / 100.0,
                    minHeight: 8,
                    backgroundColor: colors.card,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Harmonogram 30 godzin lekcyjnych (15 bloków tematycznych × 2h)',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: group.scheduleSessions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final OskGroupScheduleSession session =
                  group.scheduleSessions[index];
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: session.isCompleted
                      ? colors.successSurface.withValues(alpha: 0.45)
                      : colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: session.isCompleted ? colors.success : colors.border,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Checkbox(
                      key: Key('session_toggle_${session.sessionNumber}'),
                      value: session.isCompleted,
                      onChanged: (_) =>
                          _toggleSessionCompletion(session.sessionNumber),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 84,
                      child: Text(
                        'Moduł ${session.moduleCode}',
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            session.moduleTitle,
                            style: AppTypography.bodyMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${OskCourseGroupScheduleGenerator.formatDate(session.date)} • '
                            '${session.startTime}–${session.endTime} • ${session.roomOrLink}',
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _PillBadge(
                      label: '${session.teachingHours}h',
                      color: session.isCompleted
                          ? colors.success
                          : colors.textSecondary,
                    ),
                  ],
                ),
              );
            },
          ),
          if (groupStudents.isNotEmpty) ...<Widget>[
            const SizedBox(height: 18),
            Text(
              'Kursanci przypisani do grupy (${groupStudents.length})',
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: groupStudents.map((OskAdminStudentRecord student) {
                return ActionChip(
                  avatar: Icon(
                    student.isTheoryPassed
                        ? Icons.verified_rounded
                        : Icons.person_rounded,
                    size: 16,
                    color: student.isTheoryPassed
                        ? colors.success
                        : colors.primary,
                  ),
                  label: Text(
                    '${student.fullName} (${student.completedModules}/${student.totalModules})',
                  ),
                  onPressed: widget.onStudentTap != null
                      ? () => widget.onStudentTap!(student)
                      : null,
                );
              }).toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGeneratedBatchCard(AppColorExtension colors) {
    return Container(
      key: const Key('generated_group_vouchers_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.primary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Wygenerowana paczka kodów (${_lastGeneratedCodes.length} szt.) — $_lastGeneratedForGroupName',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: _lastGeneratedCodes.join('\n')),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Skopiowano wszystkie kody grupy do schowka.'),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Kopiuj wszystkie'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _lastGeneratedCodes
                .map(
                  (String code) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colors.border),
                    ),
                    child: SelectableText(
                      code,
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildTomorrowDrivesCard(
    AppColorExtension colors,
    List<OskAdminStudentRecord> tomorrowDrives,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Jutrzejsze pierwsze jazdy praktyczne (${tomorrowDrives.length})',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (tomorrowDrives.isEmpty)
            Text(
              'Brak zaplanowanych pierwszych jazd na jutro.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            ...tomorrowDrives.map(
              (OskAdminStudentRecord s) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    Icon(Icons.directions_car_rounded, color: colors.success),
                title: Text('${s.fullName} (Kat. ${s.category})'),
                subtitle: Text(
                  'Instruktor: ${s.assignedInstructor} • Egzamin wewn.: ${s.internalExamScore}/74 pkt',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: widget.onStudentTap != null
                    ? () => widget.onStudentTap!(s)
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupSummaryCard extends StatelessWidget {
  final OskCourseGroupModel group;
  final _GroupProgressStats stats;
  final bool isSelected;
  final VoidCallback onTap;

  const _GroupSummaryCard({
    required this.group,
    required this.stats,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('course_group_card_${group.groupId}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 356,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? colors.primary : colors.border,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  _PillBadge(
                    label: 'Kat. ${group.licenseCategory}',
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      group.trainingMode.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                group.groupName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Średni postęp grupy: ${stats.averageProgressPercent}% • '
                'Egzamin wewnętrzny zdało: ${stats.passedInternalCount} z ${stats.totalStudentsCount} osób',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: stats.averageProgressPercent / 100.0,
                  minHeight: 8,
                  backgroundColor: colors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateCourseGroupDialog extends StatefulWidget {
  final String defaultLecturer;

  const _CreateCourseGroupDialog({
    required this.defaultLecturer,
  });

  @override
  State<_CreateCourseGroupDialog> createState() =>
      _CreateCourseGroupDialogState();
}

class _CreateCourseGroupDialogState extends State<_CreateCourseGroupDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _lecturerController;
  String _category = 'B';
  OskCourseTrainingMode _trainingMode = OskCourseTrainingMode.hybrid;
  late DateTime _startDate;
  final Set<int> _selectedWeekdays = <int>{
    DateTime.monday,
    DateTime.wednesday,
    DateTime.friday,
  };

  static const List<({int weekday, String label})> _weekdayOptions =
      <({int weekday, String label})>[
    (weekday: DateTime.monday, label: 'Pn'),
    (weekday: DateTime.tuesday, label: 'Wt'),
    (weekday: DateTime.wednesday, label: 'Śr'),
    (weekday: DateTime.thursday, label: 'Cz'),
    (weekday: DateTime.friday, label: 'Pt'),
    (weekday: DateTime.saturday, label: 'Sb'),
    (weekday: DateTime.sunday, label: 'Nd'),
  ];

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _startDate = OskCourseGroupScheduleGenerator.nextOrCurrentMonday(now);
    _nameController = TextEditingController(
      text: OskCourseGroupScheduleGenerator.defaultGroupName(
        category: _category,
        now: now,
      ),
    );
    _lecturerController = TextEditingController(text: widget.defaultLecturer);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lecturerController.dispose();
    super.dispose();
  }

  List<OskGroupScheduleSession> get _previewSessions =>
      OskCourseGroupScheduleGenerator.generate30hSchedule(
        startDate: _startDate,
        weekdays: _selectedWeekdays,
      );

  Future<void> _pickStartDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year - 1, 1, 1),
      lastDate: DateTime(now.year + 4, 12, 31),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedWeekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wybierz co najmniej jeden dzień tygodnia zajęć.'),
        ),
      );
      return;
    }

    final List<OskGroupScheduleSession> sessions = _previewSessions;
    final OskCourseGroupModel group = OskCourseGroupModel(
      groupId: 'grp_${DateTime.now().microsecondsSinceEpoch}',
      groupName: _nameController.text.trim(),
      licenseCategory: _category,
      trainingMode: _trainingMode,
      lecturerName: _lecturerController.text.trim(),
      startDate: _startDate,
      plannedEndDate: sessions.last.date,
      studentIds: const <String>[],
      scheduleSessions: sessions,
      weekdays: Set<int>.of(_selectedWeekdays),
    );
    Navigator.of(context).pop(group);
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final List<OskGroupScheduleSession> preview = _previewSessions;

    return AlertDialog(
      key: const Key('create_course_group_dialog'),
      title: const Text('Nowa grupa kursowa (30h wykładów)'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextFormField(
                  key: const Key('group_name_field'),
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nazwa grupy kursowej',
                    border: OutlineInputBorder(),
                  ),
                  validator: (String? value) {
                    if (value == null || value.trim().length < 3) {
                      return 'Podaj nazwę grupy (min. 3 znaki).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        key: const Key('group_category_selector'),
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Kategoria',
                          border: OutlineInputBorder(),
                        ),
                        items: const <String>['A', 'B', 'C', 'D', 'T']
                            .map(
                              (String c) => DropdownMenuItem<String>(
                                value: c,
                                child: Text('Kat. $c'),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (String? val) {
                          if (val != null) {
                            setState(() => _category = val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<OskCourseTrainingMode>(
                        key: const Key('group_mode_selector'),
                        initialValue: _trainingMode,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Tryb szkolenia',
                          border: OutlineInputBorder(),
                        ),
                        items: OskCourseTrainingMode.values
                            .map(
                              (OskCourseTrainingMode m) =>
                                  DropdownMenuItem<OskCourseTrainingMode>(
                                value: m,
                                child: Text(
                                  m.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (OskCourseTrainingMode? val) {
                          if (val != null) {
                            setState(() => _trainingMode = val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('group_lecturer_field'),
                  controller: _lecturerController,
                  decoration: const InputDecoration(
                    labelText: 'Wykładowca prowadzący',
                    border: OutlineInputBorder(),
                  ),
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Podaj imię i nazwisko wykładowcy.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('group_start_date_button'),
                        onPressed: _pickStartDate,
                        icon: const Icon(Icons.calendar_today_rounded, size: 18),
                        label: Text(
                          'Start: ${OskCourseGroupScheduleGenerator.formatDate(_startDate)}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Dni tygodnia zajęć (wygeneruje 15 bloków × 2h = 30h):',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _weekdayOptions.map((({int weekday, String label}) opt) {
                    final bool selected = _selectedWeekdays.contains(opt.weekday);
                    return FilterChip(
                      key: Key('weekday_chip_${opt.weekday}'),
                      label: Text(opt.label),
                      selected: selected,
                      onSelected: (bool value) {
                        setState(() {
                          if (value) {
                            _selectedWeekdays.add(opt.weekday);
                          } else if (_selectedWeekdays.length > 1) {
                            _selectedWeekdays.remove(opt.weekday);
                          }
                        });
                      },
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    'Planowany koniec: ${OskCourseGroupScheduleGenerator.formatDate(preview.last.date)} • '
                    '${preview.length} spotkań × 2h = 30h lekcyjnych (Moduły 01–15)',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          key: const Key('confirm_create_group_button'),
          onPressed: _submit,
          child: const Text('Utwórz grupę i harmonogram'),
        ),
      ],
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _PillBadge({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _A4TableCell extends StatelessWidget {
  final String text;
  final bool isHeader;

  const _A4TableCell(
    this.text, {
    this.isHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Text(
        text,
        style: (isHeader ? AppTypography.labelMedium : AppTypography.bodySmall)
            .copyWith(
          color: colors.textPrimary,
          fontWeight: isHeader ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
    );
  }
}

class _GroupProgressStats {
  final int averageProgressPercent;
  final int passedInternalCount;
  final int totalStudentsCount;

  const _GroupProgressStats({
    required this.averageProgressPercent,
    required this.passedInternalCount,
    required this.totalStudentsCount,
  });
}
