import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stałe 2-godzinne okienka czasowe w grafiku jazd praktycznych OSK.
enum OskBookingTimeWindow {
  slot08_10(
    id: '08_10',
    label: '08:00–10:00',
    startHour: 8,
    endHour: 10,
  ),
  slot10_12(
    id: '10_12',
    label: '10:00–12:00',
    startHour: 10,
    endHour: 12,
  ),
  slot14_16(
    id: '14_16',
    label: '14:00–16:00',
    startHour: 14,
    endHour: 16,
  ),
  slot16_18(
    id: '16_18',
    label: '16:00–18:00',
    startHour: 16,
    endHour: 18,
  ),
  slot18_20(
    id: '18_20',
    label: '18:00–20:00',
    startHour: 18,
    endHour: 20,
  );

  final String id;
  final String label;
  final int startHour;
  final int endHour;

  const OskBookingTimeWindow({
    required this.id,
    required this.label,
    required this.startHour,
    required this.endHour,
  });

  int get durationHours => endHour - startHour;

  static OskBookingTimeWindow fromId(String id) {
    for (final OskBookingTimeWindow window in OskBookingTimeWindow.values) {
      if (window.id == id) {
        return window;
      }
    }
    return OskBookingTimeWindow.slot08_10;
  }

  static OskBookingTimeWindow fromStartHour(int startHour) {
    for (final OskBookingTimeWindow window in OskBookingTimeWindow.values) {
      if (window.startHour == startHour) {
        return window;
      }
    }
    OskBookingTimeWindow closest = OskBookingTimeWindow.slot08_10;
    int bestDiff = (startHour - closest.startHour).abs();
    for (final OskBookingTimeWindow window in OskBookingTimeWindow.values) {
      final int diff = (startHour - window.startHour).abs();
      if (diff < bestDiff) {
        closest = window;
        bestDiff = diff;
      }
    }
    return closest;
  }
}

/// Cel / temat zaplanowanej 2-godzinnej jazdy praktycznej.
enum OskDrivingLessonGoal {
  yardAndFirstCity(
    id: 'yard_and_first_city',
    titlePl: 'Plac manewrowy + pierwsze jazdy w mieście',
    shortLabelPl: 'Plac + miasto',
  ),
  cityIntersections(
    id: 'city_intersections',
    titlePl: 'Skrzyżowania i ronda w centrum',
    shortLabelPl: 'Skrzyżowania i ronda',
  ),
  wordExamRoute(
    id: 'word_exam_route',
    titlePl: 'Trasa egzaminacyjna WORD',
    shortLabelPl: 'Trasa WORD',
  ),
  internalPracticalExam(
    id: 'internal_practical_exam',
    titlePl: 'Egzamin Wewnętrzny Praktyczny',
    shortLabelPl: 'Egzamin praktyczny',
  );

  final String id;
  final String titlePl;
  final String shortLabelPl;

  const OskDrivingLessonGoal({
    required this.id,
    required this.titlePl,
    required this.shortLabelPl,
  });

  static OskDrivingLessonGoal fromId(String id) {
    for (final OskDrivingLessonGoal goal in OskDrivingLessonGoal.values) {
      if (goal.id == id) {
        return goal;
      }
    }
    return OskDrivingLessonGoal.yardAndFirstCity;
  }

  static OskDrivingLessonGoal fromNotes(String? notes) {
    final String clean = (notes ?? '').trim().toLowerCase();
    if (clean.isEmpty) {
      return OskDrivingLessonGoal.yardAndFirstCity;
    }
    for (final OskDrivingLessonGoal goal in OskDrivingLessonGoal.values) {
      if (clean == goal.id.toLowerCase() ||
          clean.contains(goal.titlePl.toLowerCase()) ||
          clean.contains(goal.shortLabelPl.toLowerCase())) {
        return goal;
      }
    }
    return OskDrivingLessonGoal.yardAndFirstCity;
  }
}

/// Instruktor prowadzący wraz z przypisanym pojazdem szkoleniowym OSK
/// z kolekcji `schools/{schoolId}/instructors/{instructorId}`.
@immutable
class OskDrivingInstructorVehicle {
  final String id;
  final String? uid;
  final String instructorName;
  final String phone;
  final String email;
  final String carModel;
  final String plateNumber;
  final List<String> categories;
  final bool active;
  final String gearboxLabel;
  final String specializationPl;

  const OskDrivingInstructorVehicle({
    required this.id,
    this.uid,
    required this.instructorName,
    this.phone = '',
    this.email = '',
    required this.carModel,
    required this.plateNumber,
    this.categories = const <String>['B'],
    this.active = true,
    this.gearboxLabel = '',
    this.specializationPl = '',
  });

  String get effectiveInstructorUid =>
      (uid != null && uid!.trim().isNotEmpty) ? uid!.trim() : id;

  String get displayLabel => '$instructorName – $carModel ($plateNumber)';

  String get categoriesLabel =>
      categories.isEmpty ? 'Kat. B' : 'Kat. ${categories.join(', ')}';

  String get metaSummary {
    final List<String> parts = <String>[
      categoriesLabel,
      if (gearboxLabel.trim().isNotEmpty) gearboxLabel.trim(),
      if (specializationPl.trim().isNotEmpty) specializationPl.trim(),
    ];
    return parts.join(' • ');
  }

  OskDrivingInstructorVehicle copyWith({
    String? id,
    String? uid,
    bool clearUid = false,
    String? instructorName,
    String? phone,
    String? email,
    String? carModel,
    String? plateNumber,
    List<String>? categories,
    bool? active,
    String? gearboxLabel,
    String? specializationPl,
  }) {
    return OskDrivingInstructorVehicle(
      id: id ?? this.id,
      uid: clearUid ? null : (uid ?? this.uid),
      instructorName: instructorName ?? this.instructorName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      carModel: carModel ?? this.carModel,
      plateNumber: plateNumber ?? this.plateNumber,
      categories: categories ?? this.categories,
      active: active ?? this.active,
      gearboxLabel: gearboxLabel ?? this.gearboxLabel,
      specializationPl: specializationPl ?? this.specializationPl,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'instructorId': id,
        if (uid != null && uid!.trim().isNotEmpty) 'uid': uid!.trim(),
        'displayName': instructorName,
        'phone': phone,
        if (email.trim().isNotEmpty) 'email': email.trim(),
        'carModel': carModel,
        'plateNumber': plateNumber,
        'categories': categories,
        'active': active,
      };

  /// Serializacja zgodna ze schematem `firestore.rules` dla `schools/{schoolId}/instructors/{id}`.
  Map<String, Object?> toFirestoreMap({required bool isNew}) {
    final String cleanPhone = phone.trim();
    final String cleanEmail = email.trim();
    final List<String> safeCategories =
        categories.isEmpty ? const <String>['B'] : categories;
    return <String, Object?>{
      'instructorId': id,
      if (uid != null && uid!.trim().isNotEmpty) 'uid': uid!.trim(),
      'displayName': instructorName.trim(),
      'phone': cleanPhone.length > 32 ? cleanPhone.substring(0, 32) : cleanPhone,
      if (cleanEmail.isNotEmpty) 'email': cleanEmail,
      'carModel': carModel.trim(),
      'plateNumber': plateNumber.trim().toUpperCase(),
      'categories': safeCategories,
      'active': active,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory OskDrivingInstructorVehicle.fromFirestoreMap(
    Map<String, Object?> data, {
    required String docId,
  }) {
    final String rawId = (data['instructorId'] as String?)?.trim() ?? '';
    final String rawUid = (data['uid'] as String?)?.trim() ?? '';
    final List<dynamic>? rawCats = data['categories'] as List<dynamic>?;
    final List<String> parsedCats = rawCats == null
        ? const <String>['B']
        : rawCats
            .map((dynamic e) => e.toString().trim())
            .where((String e) => e.isNotEmpty)
            .toList(growable: false);

    return OskDrivingInstructorVehicle(
      id: rawId.isNotEmpty ? rawId : docId,
      uid: rawUid.isEmpty ? null : rawUid,
      instructorName:
          (data['displayName'] as String?)?.trim().isNotEmpty == true
              ? (data['displayName'] as String).trim()
              : 'Instruktor OSK',
      phone: (data['phone'] as String?)?.trim() ?? '',
      email: (data['email'] as String?)?.trim() ?? '',
      carModel: (data['carModel'] as String?)?.trim().isNotEmpty == true
          ? (data['carModel'] as String).trim()
          : 'Pojazd szkoleniowy',
      plateNumber: (data['plateNumber'] as String?)?.trim().isNotEmpty == true
          ? (data['plateNumber'] as String).trim()
          : 'BRAK NR',
      categories: parsedCats.isEmpty ? const <String>['B'] : parsedCats,
      active: (data['active'] as bool?) ?? true,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskDrivingInstructorVehicle && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Surowy termin z kolekcji `schools/{schoolId}/schedule/{slotId}` w Firestore.
@immutable
class OskRemoteScheduleSlot {
  final String slotId;
  final String instructorUid;
  final String? studentId;
  final DateTime startAt;
  final DateTime endAt;
  final String status;
  final String? notes;

  const OskRemoteScheduleSlot({
    required this.slotId,
    required this.instructorUid,
    this.studentId,
    required this.startAt,
    required this.endAt,
    required this.status,
    this.notes,
  });

  DateTime get date => DateTime(startAt.year, startAt.month, startAt.day);

  OskBookingTimeWindow get window =>
      OskBookingTimeWindow.fromStartHour(startAt.hour);

  bool get isOpen => status == 'open';
  bool get isBooked => status == 'booked';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  OskRemoteScheduleSlot copyWith({
    String? slotId,
    String? instructorUid,
    String? studentId,
    bool clearStudentId = false,
    DateTime? startAt,
    DateTime? endAt,
    String? status,
    String? notes,
  }) {
    return OskRemoteScheduleSlot(
      slotId: slotId ?? this.slotId,
      instructorUid: instructorUid ?? this.instructorUid,
      studentId: clearStudentId ? null : (studentId ?? this.studentId),
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }

  static OskRemoteScheduleSlot? fromFirestoreMap(
    Map<String, Object?> data, {
    required String docId,
  }) {
    final DateTime? parsedStart = _parseTimestampOrDate(data['startAt']);
    final DateTime? parsedEnd = _parseTimestampOrDate(data['endAt']);
    if (parsedStart == null || parsedEnd == null) {
      return null;
    }
    final String rawSlotId = (data['slotId'] as String?)?.trim() ?? '';
    final String rawInstructor =
        (data['instructorUid'] as String?)?.trim() ?? '';
    if (rawInstructor.isEmpty) {
      return null;
    }
    final String rawStudent = (data['studentId'] as String?)?.trim() ?? '';
    final String rawStatus =
        (data['status'] as String?)?.trim().toLowerCase() ?? 'open';
    return OskRemoteScheduleSlot(
      slotId: rawSlotId.isNotEmpty ? rawSlotId : docId,
      instructorUid: rawInstructor,
      studentId: rawStudent.isEmpty ? null : rawStudent,
      startAt: parsedStart.toLocal(),
      endAt: parsedEnd.toLocal(),
      status: rawStatus,
      notes: (data['notes'] as String?)?.trim(),
    );
  }

  static DateTime? _parseTimestampOrDate(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// Status pojedynczego 2-godzinnego okienka w kalendarzu tygodniowym.
enum OskScheduleSlotAvailability {
  available,
  bookedByStudent,
  occupiedByOther,
  past,
}

/// Pojedynczy slot w tygodniowym grafiku instruktora.
@immutable
class OskScheduleSlot {
  final String? slotId;
  final String instructorId;
  final DateTime date;
  final OskBookingTimeWindow window;
  final OskScheduleSlotAvailability availability;
  final OskDrivingBookingRecord? booking;

  const OskScheduleSlot({
    this.slotId,
    required this.instructorId,
    required this.date,
    required this.window,
    required this.availability,
    this.booking,
  });

  DateTime get startDateTime => DateTime(
        date.year,
        date.month,
        date.day,
        window.startHour,
      );

  DateTime get endDateTime => DateTime(
        date.year,
        date.month,
        date.day,
        window.endHour,
      );

  String get slotKey =>
      OskDrivingBookingRecord.buildSlotKey(instructorId, date, window);
}

/// Zapisana rezerwacja 2-godzinnej jazdy praktycznej kursanta.
@immutable
class OskDrivingBookingRecord {
  final String id;
  final String? slotId;
  final String instructorId;
  final String instructorDisplayLabel;
  final DateTime date;
  final OskBookingTimeWindow window;
  final OskDrivingLessonGoal goal;
  final DateTime createdAt;

  const OskDrivingBookingRecord({
    required this.id,
    this.slotId,
    required this.instructorId,
    required this.instructorDisplayLabel,
    required this.date,
    required this.window,
    required this.goal,
    required this.createdAt,
  });

  String get effectiveSlotId =>
      (slotId != null && slotId!.trim().isNotEmpty) ? slotId!.trim() : id;

  DateTime get startDateTime => DateTime(
        date.year,
        date.month,
        date.day,
        window.startHour,
      );

  DateTime get endDateTime => DateTime(
        date.year,
        date.month,
        date.day,
        window.endHour,
      );

  int get durationHours => window.durationHours;

  String get slotKey => buildSlotKey(instructorId, date, window);

  /// Czy jazdę można bezkosztowo odwołać (min. 24 godziny przed rozpoczęciem).
  bool canCancelAt(DateTime now) {
    return startDateTime.difference(now) >= const Duration(hours: 24);
  }

  static String buildSlotKey(
    String instructorId,
    DateTime date,
    OskBookingTimeWindow window,
  ) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '${instructorId}_$y-$m-${d}_${window.id}';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        if (slotId != null && slotId!.isNotEmpty) 'slotId': slotId,
        'instructorId': instructorId,
        'instructorDisplayLabel': instructorDisplayLabel,
        'date': DateTime(date.year, date.month, date.day).toIso8601String(),
        'windowId': window.id,
        'goalId': goal.id,
        'createdAt': createdAt.toIso8601String(),
      };

  factory OskDrivingBookingRecord.fromJson(Map<String, dynamic> json) {
    final DateTime parsedDate =
        DateTime.tryParse((json['date'] as String?) ?? '') ?? DateTime.now();
    return OskDrivingBookingRecord(
      id: (json['id'] as String?) ?? '',
      slotId: (json['slotId'] as String?)?.trim(),
      instructorId: (json['instructorId'] as String?) ?? '',
      instructorDisplayLabel:
          (json['instructorDisplayLabel'] as String?) ?? '',
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      window: OskBookingTimeWindow.fromId((json['windowId'] as String?) ?? ''),
      goal: OskDrivingLessonGoal.fromId((json['goalId'] as String?) ?? ''),
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
              DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskDrivingBookingRecord &&
        other.id == id &&
        other.slotKey == slotKey &&
        other.goal == goal;
  }

  @override
  int get hashCode => Object.hash(id, slotKey, goal);
}

/// Status bramki dopuszczenia kursanta do rezerwacji jazd praktycznych.
@immutable
class OskBookingEligibilityStatus {
  final bool areAllModulesCompleted;
  final int completedModulesCount;
  final int totalModulesCount;
  final bool hasPassedInternalExam;
  final bool hasManualInstructorOverride;
  final String? manualOverrideNote;

  const OskBookingEligibilityStatus({
    required this.areAllModulesCompleted,
    required this.completedModulesCount,
    required this.totalModulesCount,
    required this.hasPassedInternalExam,
    required this.hasManualInstructorOverride,
    this.manualOverrideNote,
  });

  int get missingModulesCount =>
      (totalModulesCount - completedModulesCount).clamp(0, totalModulesCount);

  /// Kursant jest dopuszczony po zdaniu 15 modułów i Egzaminu Wewnętrznego
  /// lub na podstawie ręcznego wyjątku nadanego przez instruktora OSK.
  bool get isEligible =>
      (areAllModulesCompleted && hasPassedInternalExam) ||
      hasManualInstructorOverride;

  String get statusBadgeLabel => isEligible
      ? '🟢 DOPUSZCZONY DO JAZD PRAKTYCZNYCH'
      : '🔒 OCZEKUJE NA ZALICZENIE TEORII';

  String get missingRequirementsSummary {
    if (isEligible) {
      return hasManualInstructorOverride &&
              !(areAllModulesCompleted && hasPassedInternalExam)
          ? 'Odblokowano wyjątkiem instruktora OSK'
          : 'Wszystkie wymogi teoreczne spełnione';
    }
    final List<String> missing = <String>[];
    if (missingModulesCount > 0) {
      missing.add(
        missingModulesCount == 1
            ? '1 modułu'
            : '$missingModulesCount modułów',
      );
    }
    if (!hasPassedInternalExam) {
      missing.add('Egzaminu Wewnętrznego');
    }
    return missing.join(' / ');
  }

  String get lockMessage =>
      '🔒 Rezerwacja jazd w samochodzie zostanie odblokowana automatycznie '
      'natychmiast po zdaniu Egzaminu Wewnętrznego Teoretycznego (68/74 pkt). '
      'Brakuje Ci: $missingRequirementsSummary';
}

/// Podsumowanie puli godzin kursu praktycznego (domyślnie 30 h).
@immutable
class OskDrivingHoursQuota {
  final double totalCourseHours;
  final double completedHours;
  final double scheduledHours;

  const OskDrivingHoursQuota({
    required this.totalCourseHours,
    required this.completedHours,
    required this.scheduledHours,
  });

  double get remainingHours =>
      (totalCourseHours - completedHours - scheduledHours)
          .clamp(0.0, totalCourseHours);

  bool get canBookTwoHourBlock => remainingHours >= 2.0;

  static String formatHours(double value) {
    final double rounded = (value * 10).roundToDouble() / 10;
    if ((rounded - rounded.roundToDouble()).abs() < 0.05) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(1);
  }

  String get summaryLine =>
      'Zrealizowano: ${formatHours(completedHours)} h • '
      'Zaplanowano: ${formatHours(scheduledHours)} h • '
      'Pozostało do umówienia: ${formatHours(remainingHours)} h z '
      '${formatHours(totalCourseHours)} h';
}

/// Wynik operacji rezerwacji lub odwołania jazdy.
@immutable
class OskBookingActionResult {
  final bool success;
  final String messagePl;
  final OskDrivingBookingRecord? booking;

  const OskBookingActionResult({
    required this.success,
    required this.messagePl,
    this.booking,
  });
}

/// Abstrakcyjna bramka chmurowa do strumieniowania floty/grafiku oraz
/// transakcyjnej rezerwacji/odwołania przez Cloud Function `bookDrivingSlot`.
abstract interface class OskStudentBookingGateway {
  Stream<List<OskDrivingInstructorVehicle>> watchInstructors(String schoolId);

  Stream<List<OskRemoteScheduleSlot>> watchScheduleSlots({
    required String schoolId,
    required String studentUid,
  });

  Future<OskBookingActionResult> bookDrivingSlot({
    required String schoolId,
    required String slotId,
    String? notes,
  });

  Future<OskBookingActionResult> cancelDrivingSlot({
    required String schoolId,
    required String slotId,
    String? notes,
  });
}

/// Produkcyjna implementacja [OskStudentBookingGateway] oparta na Firestore i `bookDrivingSlot`.
class FirebaseOskStudentBookingGateway implements OskStudentBookingGateway {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseFunctions? _injectedFunctions;
  final FirebaseAuth? _injectedAuth;
  final Duration timeout;

  @visibleForTesting
  final Future<Map<String, dynamic>> Function(
    String functionName,
    Map<String, dynamic> parameters,
  )? callOverride;

  FirebaseOskStudentBookingGateway({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    FirebaseAuth? auth,
    this.timeout = const Duration(seconds: 15),
    @visibleForTesting this.callOverride,
  })  : _injectedFirestore = firestore,
        _injectedFunctions = functions,
        _injectedAuth = auth;

  FirebaseFirestore? _resolveFirestore() =>
      _injectedFirestore ?? FirebaseBootstrap.firestoreOrNull;

  FirebaseFunctions? _resolveFunctions() {
    if (_injectedFunctions != null) {
      return _injectedFunctions;
    }
    if (!FirebaseBootstrap.isAvailable) {
      return null;
    }
    try {
      return FirebaseFunctions.instance;
    } catch (_) {
      return null;
    }
  }

  String? _resolveCurrentUid() {
    final FirebaseAuth? auth = _injectedAuth ?? FirebaseBootstrap.authOrNull;
    return auth?.currentUser?.uid;
  }

  @override
  Stream<List<OskDrivingInstructorVehicle>> watchInstructors(String schoolId) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim();
    if (firestore == null || cleanSchoolId.isEmpty) {
      return const Stream<List<OskDrivingInstructorVehicle>>.empty();
    }

    return firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('instructors')
        .where('active', isEqualTo: true)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<OskDrivingInstructorVehicle> items = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                OskDrivingInstructorVehicle.fromFirestoreMap(
              Map<String, Object?>.from(doc.data()),
              docId: doc.id,
            ),
          )
          .toList(growable: false);
      return items;
    });
  }

  @override
  Stream<List<OskRemoteScheduleSlot>> watchScheduleSlots({
    required String schoolId,
    required String studentUid,
  }) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim();
    final String effectiveUid =
        studentUid.trim().isNotEmpty ? studentUid.trim() : (_resolveCurrentUid() ?? '');
    if (firestore == null || cleanSchoolId.isEmpty) {
      return const Stream<List<OskRemoteScheduleSlot>>.empty();
    }

    final CollectionReference<Map<String, dynamic>> scheduleRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('schedule');

    // Reguły Firestore pozwalają kursantowi odczytać wyłącznie status == 'open'
    // lub własne dokumenty (studentId == request.auth.uid).
    return Stream<List<OskRemoteScheduleSlot>>.multi(
      (MultiStreamController<List<OskRemoteScheduleSlot>> controller) {
        final Map<String, OskRemoteScheduleSlot> openSlots =
            <String, OskRemoteScheduleSlot>{};
        final Map<String, OskRemoteScheduleSlot> studentSlots =
            <String, OskRemoteScheduleSlot>{};

        void emitMerged() {
          if (controller.isClosed) return;
          final Map<String, OskRemoteScheduleSlot> merged =
              <String, OskRemoteScheduleSlot>{
            ...openSlots,
            ...studentSlots,
          };
          final List<OskRemoteScheduleSlot> sorted = merged.values
              .where((OskRemoteScheduleSlot s) => !s.isCancelled)
              .toList(growable: false)
            ..sort(
              (OskRemoteScheduleSlot a, OskRemoteScheduleSlot b) =>
                  a.startAt.compareTo(b.startAt),
            );
          controller.add(sorted);
        }

        final StreamSubscription<QuerySnapshot<Map<String, dynamic>>> openSub =
            scheduleRef.where('status', isEqualTo: 'open').snapshots().listen(
          (QuerySnapshot<Map<String, dynamic>> snapshot) {
            openSlots.clear();
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                in snapshot.docs) {
              final OskRemoteScheduleSlot? slot =
                  OskRemoteScheduleSlot.fromFirestoreMap(
                Map<String, Object?>.from(doc.data()),
                docId: doc.id,
              );
              if (slot != null) {
                openSlots[slot.slotId] = slot;
              }
            }
            emitMerged();
          },
          onError: (Object error, StackTrace stackTrace) {
            AppLogger.instance.error(
              'OskStudentBookingGateway',
              'Błąd strumienia wolnych terminów OSK: $error',
            );
            if (!controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
        );

        StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? mineSub;
        if (effectiveUid.isNotEmpty) {
          mineSub = scheduleRef
              .where('studentId', isEqualTo: effectiveUid)
              .snapshots()
              .listen(
            (QuerySnapshot<Map<String, dynamic>> snapshot) {
              studentSlots.clear();
              for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                  in snapshot.docs) {
                final OskRemoteScheduleSlot? slot =
                    OskRemoteScheduleSlot.fromFirestoreMap(
                  Map<String, Object?>.from(doc.data()),
                  docId: doc.id,
                );
                if (slot != null) {
                  studentSlots[slot.slotId] = slot;
                }
              }
              emitMerged();
            },
            onError: (Object error, StackTrace stackTrace) {
              AppLogger.instance.error(
                'OskStudentBookingGateway',
                'Błąd strumienia rezerwacji kursanta OSK: $error',
              );
            },
          );
        }

        controller.onCancel = () async {
          await openSub.cancel();
          if (mineSub != null) {
            await mineSub.cancel();
          }
        };
      },
    );
  }

  Future<Map<String, dynamic>> _callBookDrivingSlot(
    Map<String, dynamic> payload,
  ) async {
    if (callOverride != null) {
      return callOverride!('bookDrivingSlot', payload).timeout(timeout);
    }
    final FirebaseFunctions? functions = _resolveFunctions();
    if (functions == null) {
      throw FirebaseFunctionsException(
        code: 'unavailable',
        message: 'Połączenie z Firebase Functions jest niedostępne.',
      );
    }
    final HttpsCallable callable = functions.httpsCallable('bookDrivingSlot');
    final HttpsCallableResult<dynamic> result =
        await callable.call<dynamic>(payload).timeout(timeout);
    final Object? raw = result.data;
    if (raw is Map) {
      return raw.map<String, dynamic>(
        (Object? key, Object? value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      );
    }
    return const <String, dynamic>{};
  }

  @override
  Future<OskBookingActionResult> bookDrivingSlot({
    required String schoolId,
    required String slotId,
    String? notes,
  }) async {
    try {
      final Map<String, dynamic> response = await _callBookDrivingSlot(
        <String, dynamic>{
          'schoolId': schoolId.trim(),
          'slotId': slotId.trim(),
          'action': 'book',
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      final String status = (response['status'] as String?) ?? 'booked';
      if (status != 'booked') {
        return const OskBookingActionResult(
          success: false,
          messagePl: 'Nie udało się potwierdzić rezerwacji terminu.',
        );
      }
      return const OskBookingActionResult(
        success: true,
        messagePl: 'Zarezerwowano termin jazdy praktycznej.',
      );
    } on FirebaseFunctionsException catch (error) {
      return OskBookingActionResult(
        success: false,
        messagePl: _mapBookFunctionError(error),
      );
    } on TimeoutException {
      return const OskBookingActionResult(
        success: false,
        messagePl:
            'Przekroczono czas połączenia podczas rezerwacji jazdy. Spróbuj ponownie.',
      );
    } catch (error) {
      return OskBookingActionResult(
        success: false,
        messagePl: 'Nie udało się zarezerwować terminu: $error',
      );
    }
  }

  @override
  Future<OskBookingActionResult> cancelDrivingSlot({
    required String schoolId,
    required String slotId,
    String? notes,
  }) async {
    try {
      final Map<String, dynamic> response = await _callBookDrivingSlot(
        <String, dynamic>{
          'schoolId': schoolId.trim(),
          'slotId': slotId.trim(),
          'action': 'cancel',
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      final String status = (response['status'] as String?) ?? 'open';
      if (status != 'open') {
        return const OskBookingActionResult(
          success: false,
          messagePl: 'Nie udało się odwołać wskazanej rezerwacji.',
        );
      }
      return const OskBookingActionResult(
        success: true,
        messagePl: 'Odwołano jazdę. Zwolnione godziny wróciły do Twojej puli.',
      );
    } on FirebaseFunctionsException catch (error) {
      return OskBookingActionResult(
        success: false,
        messagePl: _mapBookFunctionError(error),
      );
    } on TimeoutException {
      return const OskBookingActionResult(
        success: false,
        messagePl:
            'Przekroczono czas połączenia podczas odwoływania jazdy. Spróbuj ponownie.',
      );
    } catch (error) {
      return OskBookingActionResult(
        success: false,
        messagePl: 'Nie udało się odwołać jazdy: $error',
      );
    }
  }

  static String _mapBookFunctionError(FirebaseFunctionsException error) {
    final String msg = error.message?.trim() ?? '';
    if (msg.isNotEmpty) {
      return msg;
    }
    return switch (error.code.trim().toLowerCase()) {
      'unauthenticated' =>
        'Zaloguj się lub aktywuj kod OSK przed rezerwacją jazd.',
      'permission-denied' =>
        'Brak aktywnego członkostwa w tej szkole OSK.',
      'not-found' => 'Wybrany termin w grafiku jazd już nie istnieje.',
      'already-exists' =>
        'Masz już zaplanowaną inną jazdę w tym samym przedziale czasowym.',
      'failed-precondition' =>
        'Termin nie spełnia wymagań rezerwacji lub limitu 30h.',
      'unavailable' || 'deadline-exceeded' =>
        'Brak połączenia z serwerem Firebase. Sprawdź internet.',
      _ => 'Błąd operacji grafiku (${error.code}).',
    };
  }
}

/// Serwis grafikowania i rezerwacji 2-godzinnych jazd praktycznych OSK
/// oparty o realne kolekcje `schools/{schoolId}/instructors` i `schedule`
/// oraz transakcyjną funkcję Cloud Function `bookDrivingSlot`.
class OskDrivingScheduleBookingService extends ChangeNotifier {
  static const String storageKey = 'osk_driving_schedule_bookings_v1';

  static final OskDrivingScheduleBookingService instance =
      OskDrivingScheduleBookingService._internal();

  factory OskDrivingScheduleBookingService() => instance;

  OskDrivingScheduleBookingService._internal({
    OskCourseRepository? courseRepository,
    DrivingLessonsRepository? lessonsRepository,
    DateTime Function()? clock,
    OskStudentBookingGateway? bookingGateway,
    OskSchoolPinVerifier? pinVerifier,
  })  : _courseRepository = courseRepository ?? OskCourseRepository.instance,
        _lessonsRepository =
            lessonsRepository ?? DrivingLessonsRepository.instance,
        _clock = clock ?? DateTime.now,
        _gateway = bookingGateway,
        _pinVerifier = pinVerifier;

  /// Konstruktor izolowany do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskDrivingScheduleBookingService.detached({
    required OskCourseRepository courseRepository,
    required DrivingLessonsRepository lessonsRepository,
    DateTime Function()? clock,
    OskStudentBookingGateway? bookingGateway,
    OskSchoolPinVerifier? pinVerifier,
    String? schoolId,
    String? studentUid,
    List<OskDrivingInstructorVehicle> initialInstructors =
        const <OskDrivingInstructorVehicle>[],
    List<OskRemoteScheduleSlot> initialSlots = const <OskRemoteScheduleSlot>[],
  })  : _courseRepository = courseRepository,
        _lessonsRepository = lessonsRepository,
        _clock = clock ?? DateTime.now,
        _gateway = bookingGateway,
        _pinVerifier = pinVerifier,
        _schoolId = schoolId?.trim().isEmpty == true ? null : schoolId?.trim(),
        _studentUid =
            studentUid?.trim().isEmpty == true ? null : studentUid?.trim(),
        _instructors = List<OskDrivingInstructorVehicle>.from(initialInstructors),
        _publishedSlots = List<OskRemoteScheduleSlot>.from(initialSlots);

  final OskCourseRepository _courseRepository;
  final DrivingLessonsRepository _lessonsRepository;
  final DateTime Function() _clock;
  OskStudentBookingGateway? _gateway;
  OskSchoolPinVerifier? _pinVerifier;

  SharedPreferences? _loadedPrefs;
  String? _lastRawJson;
  bool _isInitialized = false;

  String? _schoolId;
  String? _studentUid;
  bool _isLoadingRemote = false;
  String? _remoteError;

  StreamSubscription<List<OskDrivingInstructorVehicle>>? _instructorsSub;
  StreamSubscription<List<OskRemoteScheduleSlot>>? _scheduleSub;

  List<OskDrivingInstructorVehicle> _instructors =
      <OskDrivingInstructorVehicle>[];
  List<OskRemoteScheduleSlot> _publishedSlots = <OskRemoteScheduleSlot>[];
  List<OskDrivingBookingRecord> _bookings = <OskDrivingBookingRecord>[];
  bool _manualInstructorOverride = false;
  String? _manualOverrideNote;

  bool get isInitialized => _isInitialized;
  bool get isLoadingRemote => _isLoadingRemote;
  String? get remoteError => _remoteError;
  String? get boundSchoolId => _schoolId;
  bool get hasBoundSchool => _schoolId != null && _schoolId!.isNotEmpty;

  List<OskDrivingInstructorVehicle> get instructors =>
      List<OskDrivingInstructorVehicle>.unmodifiable(_instructors);
  List<OskRemoteScheduleSlot> get publishedSlots =>
      List<OskRemoteScheduleSlot>.unmodifiable(_publishedSlots);
  List<OskDrivingBookingRecord> get bookings =>
      List<OskDrivingBookingRecord>.unmodifiable(_bookings);
  bool get hasManualInstructorOverride => _manualInstructorOverride;
  String? get manualOverrideNote => _manualOverrideNote;
  DateTime get now => _clock();

  /// Rozwiązuje aktywne `schoolId` kursanta (z vouchera lub kodu dostępu).
  String resolveActiveSchoolId({String? overrideSchoolId}) {
    if (overrideSchoolId != null && overrideSchoolId.trim().isNotEmpty) {
      return overrideSchoolId.trim();
    }
    if (_schoolId != null && _schoolId!.trim().isNotEmpty) {
      return _schoolId!.trim();
    }
    final String? voucherSchoolId =
        OskVoucherService.instance.activeVoucher?.payload.schoolId;
    if (voucherSchoolId != null && voucherSchoolId.trim().isNotEmpty) {
      return voucherSchoolId.trim();
    }
    final String? fromProgress = OskSchoolBrandingRegistry.extractSchoolIdFromCode(
      _courseRepository.progress.oskAccessCode,
    );
    return (fromProgress ?? '').trim();
  }

  /// Podpina real-time strumień Firestore (`instructors` + `schedule`) dla szkoły OSK.
  void bindSchoolContext({
    required String schoolId,
    String? studentUid,
    OskStudentBookingGateway? gateway,
    OskSchoolPinVerifier? pinVerifier,
  }) {
    final String cleanSchoolId = schoolId.trim();
    final String? cleanStudentUid =
        (studentUid != null && studentUid.trim().isNotEmpty)
            ? studentUid.trim()
            : FirebaseBootstrap.authOrNull?.currentUser?.uid;

    if (gateway != null) {
      _gateway = gateway;
    } else if (_gateway == null && FirebaseBootstrap.isAvailable) {
      _gateway = FirebaseOskStudentBookingGateway();
    }
    if (pinVerifier != null) {
      _pinVerifier = pinVerifier;
    }

    if (cleanSchoolId.isEmpty) {
      unbindSchoolContext();
      return;
    }

    if (_schoolId == cleanSchoolId &&
        _studentUid == cleanStudentUid &&
        _instructorsSub != null &&
        _scheduleSub != null) {
      return;
    }

    _cancelStreams();
    _schoolId = cleanSchoolId;
    _studentUid = cleanStudentUid;
    _remoteError = null;

    final OskStudentBookingGateway? activeGateway = _gateway;
    if (activeGateway == null) {
      notifyListeners();
      return;
    }

    _isLoadingRemote = true;
    notifyListeners();

    _instructorsSub = activeGateway.watchInstructors(cleanSchoolId).listen(
      (List<OskDrivingInstructorVehicle> remoteInstructors) {
        _instructors = List<OskDrivingInstructorVehicle>.from(remoteInstructors);
        _isLoadingRemote = false;
        _remoteError = null;
        _rebuildBookingsFromRemoteSlots();
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingRemote = false;
        _remoteError = 'Nie udało się pobrać listy instruktorów OSK.';
        notifyListeners();
      },
    );

    _scheduleSub = activeGateway
        .watchScheduleSlots(
          schoolId: cleanSchoolId,
          studentUid: cleanStudentUid ?? '',
        )
        .listen(
      (List<OskRemoteScheduleSlot> remoteSlots) {
        _publishedSlots = List<OskRemoteScheduleSlot>.from(remoteSlots);
        _isLoadingRemote = false;
        _remoteError = null;
        _rebuildBookingsFromRemoteSlots();
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingRemote = false;
        _remoteError = 'Nie udało się pobrać grafiku jazd z Firestore.';
        notifyListeners();
      },
    );
  }

  /// Odłącza aktywne strumienie Firestore bez niszczenia lokalnego stanu testowego.
  void unbindSchoolContext() {
    _cancelStreams();
    _schoolId = null;
    _isLoadingRemote = false;
    _remoteError = null;
    notifyListeners();
  }

  void _cancelStreams() {
    final StreamSubscription<List<OskDrivingInstructorVehicle>>? instSub =
        _instructorsSub;
    _instructorsSub = null;
    if (instSub != null) {
      unawaited(instSub.cancel());
    }
    final StreamSubscription<List<OskRemoteScheduleSlot>>? schedSub =
        _scheduleSub;
    _scheduleSub = null;
    if (schedSub != null) {
      unawaited(schedSub.cancel());
    }
  }

  @override
  void dispose() {
    _cancelStreams();
    super.dispose();
  }

  /// Zasilenie listy instruktorów wyłącznie na potrzeby testów bez połączenia z Firestore.
  @visibleForTesting
  void setInstructorsForTesting(List<OskDrivingInstructorVehicle> instructors) {
    _instructors = List<OskDrivingInstructorVehicle>.from(instructors);
    notifyListeners();
  }

  /// Zasilenie opublikowanych terminów wyłącznie na potrzeby testów bez połączenia z Firestore.
  @visibleForTesting
  void setPublishedSlotsForTesting(List<OskRemoteScheduleSlot> slots) {
    _publishedSlots = List<OskRemoteScheduleSlot>.from(slots);
    _rebuildBookingsFromRemoteSlots();
    notifyListeners();
  }

  /// Resetuje stan serwisu na potrzeby testów jednostkowych.
  @visibleForTesting
  void resetForTesting() {
    _cancelStreams();
    _instructors = <OskDrivingInstructorVehicle>[];
    _publishedSlots = <OskRemoteScheduleSlot>[];
    _bookings = <OskDrivingBookingRecord>[];
    _manualInstructorOverride = false;
    _manualOverrideNote = null;
    _schoolId = null;
    _studentUid = null;
    _isLoadingRemote = false;
    _remoteError = null;
    _isInitialized = false;
    _loadedPrefs = null;
    _lastRawJson = null;
  }

  void _rebuildBookingsFromRemoteSlots() {
    if (_gateway == null && _studentUid == null) {
      return;
    }
    final String? uid = _studentUid;
    final Map<String, OskDrivingInstructorVehicle> byInstKey =
        <String, OskDrivingInstructorVehicle>{};
    for (final OskDrivingInstructorVehicle inst in _instructors) {
      byInstKey[inst.id] = inst;
      byInstKey[inst.effectiveInstructorUid] = inst;
    }

    final List<OskDrivingBookingRecord> synced = <OskDrivingBookingRecord>[];
    for (final OskRemoteScheduleSlot slot in _publishedSlots) {
      if (!slot.isBooked) continue;
      if (uid != null && uid.isNotEmpty && slot.studentId != uid) continue;
      final OskDrivingInstructorVehicle? inst = byInstKey[slot.instructorUid];
      final String resolvedInstId = inst?.id ?? slot.instructorUid;
      final String displayLabel =
          inst?.displayLabel ?? 'Instruktor OSK (${slot.instructorUid})';
      synced.add(
        OskDrivingBookingRecord(
          id: slot.slotId,
          slotId: slot.slotId,
          instructorId: resolvedInstId,
          instructorDisplayLabel: displayLabel,
          date: slot.date,
          window: slot.window,
          goal: OskDrivingLessonGoal.fromNotes(slot.notes),
          createdAt: slot.startAt,
        ),
      );
    }
    synced.sort(
      (OskDrivingBookingRecord a, OskDrivingBookingRecord b) =>
          a.startDateTime.compareTo(b.startDateTime),
    );
    _bookings = synced;
  }

  /// Wczytuje zapisane rezerwacje i status wyjątku instruktora z `SharedPreferences`.
  Future<void> ensureInitialized({SharedPreferences? prefs}) async {
    final SharedPreferences resolvedPrefs =
        prefs ?? await SharedPreferences.getInstance();
    syncFromPrefs(resolvedPrefs);
  }

  /// Synchronizuje stan w pamięci z przekazaną instancją `SharedPreferences`.
  void syncFromPrefs(SharedPreferences prefs) {
    final String? raw = prefs.getString(storageKey);
    if (_isInitialized &&
        identical(_loadedPrefs, prefs) &&
        _lastRawJson == raw) {
      return;
    }

    _loadedPrefs = prefs;
    _lastRawJson = raw;

    if (raw == null || raw.trim().isEmpty) {
      _bookings = <OskDrivingBookingRecord>[];
      _manualInstructorOverride = false;
      _manualOverrideNote = null;
      _isInitialized = true;
      notifyListeners();
      return;
    }

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _manualInstructorOverride =
            decoded['manualInstructorOverride'] as bool? ?? false;
        _manualOverrideNote = decoded['manualOverrideNote'] as String?;
        final List<dynamic> rawBookings =
            decoded['bookings'] as List<dynamic>? ?? const <dynamic>[];
        final List<OskDrivingBookingRecord> parsed =
            <OskDrivingBookingRecord>[];
        for (final dynamic item in rawBookings) {
          if (item is Map<String, dynamic>) {
            final OskDrivingBookingRecord record =
                OskDrivingBookingRecord.fromJson(item);
            if (record.id.isNotEmpty && record.instructorId.isNotEmpty) {
              parsed.add(record);
            }
          }
        }
        parsed.sort(
          (OskDrivingBookingRecord a, OskDrivingBookingRecord b) =>
              a.startDateTime.compareTo(b.startDateTime),
        );
        _bookings = parsed;
      }
    } catch (_) {
      _bookings = <OskDrivingBookingRecord>[];
      _manualInstructorOverride = false;
      _manualOverrideNote = null;
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Oblicza aktualny status bramki dopuszczenia kursanta do rezerwacji jazd.
  OskBookingEligibilityStatus evaluateEligibility([
    OskStudentCourseProgress? overrideProgress,
  ]) {
    final OskStudentCourseProgress progress =
        overrideProgress ?? _courseRepository.progress;
    final OskCourseCurriculumModel curriculum = _courseRepository.curriculum;

    int completedModules = 0;
    for (int moduleNumber = 1;
        moduleNumber <= OskCourseCurriculumModel.totalModulesCount;
        moduleNumber++) {
      final OskModule? module = curriculum.moduleByNumber(moduleNumber);
      final int requiredScore = module?.passingQuizScorePercent ??
          OskCourseCurriculumModel.defaultPassingQuizPercent;
      final int bestScore = progress.moduleQuizBestScores[moduleNumber] ?? 0;
      if (bestScore >= requiredScore) {
        completedModules++;
      }
    }

    return OskBookingEligibilityStatus(
      areAllModulesCompleted: progress.areAllModulesCompleted,
      completedModulesCount: completedModules,
      totalModulesCount: OskCourseCurriculumModel.totalModulesCount,
      hasPassedInternalExam: progress.hasPassedInternalExam,
      hasManualInstructorOverride: _manualInstructorOverride,
      manualOverrideNote: _manualOverrideNote,
    );
  }

  /// Oblicza wykorzystaną, zaplanowaną oraz pozostałą pulę godzin z 30h kursu.
  OskDrivingHoursQuota computeHoursQuota() {
    final double targetHours = _lessonsRepository.targetHours > 0
        ? _lessonsRepository.targetHours
        : DrivingLessonsRepository.defaultTargetHours;
    final double completedFromJournal =
        _lessonsRepository.computeSummary().totalHours;

    final DateTime currentNow = _clock();
    double pastBookingsHours = 0.0;
    double upcomingBookingsHours = 0.0;

    for (final OskDrivingBookingRecord booking in _bookings) {
      if (booking.endDateTime.isBefore(currentNow)) {
        pastBookingsHours += booking.durationHours;
      } else {
        upcomingBookingsHours += booking.durationHours;
      }
    }

    return OskDrivingHoursQuota(
      totalCourseHours: targetHours,
      completedHours: completedFromJournal + pastBookingsHours,
      scheduledHours: upcomingBookingsHours,
    );
  }

  /// Weryfikuje PIN szkoły po stronie serwera (`verifySchoolPin`) i przy poprawności
  /// odblokowuje ręczny wyjątek instruktora na koncie kursanta.
  Future<OskSchoolPinVerificationResult> verifyAndUnlockInstructorOverride({
    required String pin,
    String? schoolId,
    String? note,
    OskSchoolPinVerifier? pinVerifier,
  }) async {
    final String resolvedSchoolId = resolveActiveSchoolId(
      overrideSchoolId: schoolId,
    );
    final OskSchoolPinVerifier verifier = pinVerifier ??
        _pinVerifier ??
        OskSchoolCloudService.instance.verifySchoolPin;

    final OskSchoolPinVerificationResult result = await verifier(
      schoolId: resolvedSchoolId,
      pin: pin,
    );
    if (result.isValid) {
      await setManualInstructorOverride(
        enabled: true,
        note: note,
      );
    }
    return result;
  }

  /// Nadaje lub cofa ręczny wyjątek instruktora pozwalający na rezerwację jazd.
  Future<void> setManualInstructorOverride({
    required bool enabled,
    String? note,
  }) async {
    _manualInstructorOverride = enabled;
    _manualOverrideNote = enabled
        ? (note?.trim().isNotEmpty == true
            ? note!.trim()
            : 'Zgoda kierownika OSK')
        : null;
    await _persist();
    notifyListeners();
  }

  /// Zwraca listę 7 dni tygodnia (poniedziałek–niedziela) dla przesunięcia `weekOffset`.
  List<DateTime> getWeekDays(int weekOffset) {
    final DateTime current = _clock();
    final DateTime today = DateTime(current.year, current.month, current.day);
    final DateTime monday =
        today.subtract(Duration(days: today.weekday - DateTime.monday));
    final DateTime targetMonday = monday.add(Duration(days: weekOffset * 7));
    return List<DateTime>.generate(
      7,
      (int index) => targetMonday.add(Duration(days: index)),
      growable: false,
    );
  }

  bool _matchesInstructor(
    OskRemoteScheduleSlot slot,
    String instructorId,
  ) {
    if (slot.instructorUid == instructorId) {
      return true;
    }
    for (final OskDrivingInstructorVehicle inst in _instructors) {
      if (inst.id == instructorId &&
          inst.effectiveInstructorUid == slot.instructorUid) {
        return true;
      }
    }
    return false;
  }

  /// Buduje grafik wyłącznie na podstawie realnych okienek wystawionych przez szkołę OSK
  /// w `schools/{schoolId}/schedule/{slotId}`. Gdy szkoła nie wystawiła terminów, zwraca pustą listę.
  List<OskScheduleSlot> getDaySlots({
    required String instructorId,
    required DateTime date,
  }) {
    final DateTime normalizedDate = DateTime(date.year, date.month, date.day);
    final DateTime currentNow = _clock();

    final Map<OskBookingTimeWindow, OskRemoteScheduleSlot> slotsByWindow =
        <OskBookingTimeWindow, OskRemoteScheduleSlot>{};
    for (final OskRemoteScheduleSlot remote in _publishedSlots) {
      if (remote.isCancelled) continue;
      if (!_matchesInstructor(remote, instructorId)) continue;
      if (remote.date.year != normalizedDate.year ||
          remote.date.month != normalizedDate.month ||
          remote.date.day != normalizedDate.day) {
        continue;
      }
      slotsByWindow[remote.window] = remote;
    }

    if (slotsByWindow.isEmpty && _bookings.isEmpty) {
      return const <OskScheduleSlot>[];
    }

    final List<OskScheduleSlot> result = <OskScheduleSlot>[];
    for (final OskBookingTimeWindow window in OskBookingTimeWindow.values) {
      final OskRemoteScheduleSlot? published = slotsByWindow[window];
      final String key = OskDrivingBookingRecord.buildSlotKey(
        instructorId,
        normalizedDate,
        window,
      );

      OskDrivingBookingRecord? studentBooking;
      for (final OskDrivingBookingRecord record in _bookings) {
        if (record.slotKey == key ||
            (published != null && record.effectiveSlotId == published.slotId)) {
          studentBooking = record;
          break;
        }
      }

      if (studentBooking != null) {
        result.add(
          OskScheduleSlot(
            slotId: published?.slotId ?? studentBooking.effectiveSlotId,
            instructorId: instructorId,
            date: normalizedDate,
            window: window,
            availability: OskScheduleSlotAvailability.bookedByStudent,
            booking: studentBooking,
          ),
        );
        continue;
      }

      if (published == null) {
        continue;
      }

      final DateTime slotStart = published.startAt;
      if (published.isBooked || published.isCompleted) {
        final bool isMine = _studentUid != null &&
            _studentUid!.isNotEmpty &&
            published.studentId == _studentUid;
        if (isMine && published.isBooked) {
          final OskDrivingInstructorVehicle? inst = _instructors
              .cast<OskDrivingInstructorVehicle?>()
              .firstWhere(
                (OskDrivingInstructorVehicle? i) => i?.id == instructorId,
                orElse: () => null,
              );
          final OskDrivingBookingRecord syntheticRecord = OskDrivingBookingRecord(
            id: published.slotId,
            slotId: published.slotId,
            instructorId: instructorId,
            instructorDisplayLabel:
                inst?.displayLabel ?? 'Instruktor OSK ($instructorId)',
            date: normalizedDate,
            window: window,
            goal: OskDrivingLessonGoal.fromNotes(published.notes),
            createdAt: published.startAt,
          );
          result.add(
            OskScheduleSlot(
              slotId: published.slotId,
              instructorId: instructorId,
              date: normalizedDate,
              window: window,
              availability: OskScheduleSlotAvailability.bookedByStudent,
              booking: syntheticRecord,
            ),
          );
        } else {
          result.add(
            OskScheduleSlot(
              slotId: published.slotId,
              instructorId: instructorId,
              date: normalizedDate,
              window: window,
              availability: published.isCompleted && !slotStart.isAfter(currentNow)
                  ? OskScheduleSlotAvailability.past
                  : OskScheduleSlotAvailability.occupiedByOther,
            ),
          );
        }
        continue;
      }

      if (!slotStart.isAfter(currentNow)) {
        result.add(
          OskScheduleSlot(
            slotId: published.slotId,
            instructorId: instructorId,
            date: normalizedDate,
            window: window,
            availability: OskScheduleSlotAvailability.past,
          ),
        );
        continue;
      }

      result.add(
        OskScheduleSlot(
          slotId: published.slotId,
          instructorId: instructorId,
          date: normalizedDate,
          window: window,
          availability: OskScheduleSlotAvailability.available,
        ),
      );
    }

    return List<OskScheduleSlot>.unmodifiable(result);
  }

  /// Zwraca nadchodzące rezerwacje kursanta posortowane chronologicznie.
  List<OskDrivingBookingRecord> getUpcomingBookings() {
    final DateTime currentNow = _clock();
    return _bookings
        .where((OskDrivingBookingRecord b) => !b.endDateTime.isBefore(currentNow))
        .toList(growable: false);
  }

  OskRemoteScheduleSlot? _findMatchingPublishedSlot({
    String? slotId,
    required String instructorId,
    required DateTime date,
    required OskBookingTimeWindow window,
  }) {
    if (slotId != null && slotId.trim().isNotEmpty) {
      for (final OskRemoteScheduleSlot slot in _publishedSlots) {
        if (slot.slotId == slotId.trim()) {
          return slot;
        }
      }
    }
    for (final OskRemoteScheduleSlot slot in _publishedSlots) {
      if (_matchesInstructor(slot, instructorId) &&
          slot.date.year == date.year &&
          slot.date.month == date.month &&
          slot.date.day == date.day &&
          slot.window == window) {
        return slot;
      }
    }
    return null;
  }

  /// Rezerwuje 2-godzinny blok jazdy praktycznej dla wybranego instruktora i celu
  /// (przez Cloud Function `bookDrivingSlot`, gdy szkoła jest podpięta do Firebase).
  Future<OskBookingActionResult> bookSlot({
    required OskDrivingInstructorVehicle instructor,
    required DateTime date,
    required OskBookingTimeWindow window,
    required OskDrivingLessonGoal goal,
    String? slotId,
  }) async {
    final OskBookingEligibilityStatus eligibility = evaluateEligibility();
    if (!eligibility.isEligible) {
      return OskBookingActionResult(
        success: false,
        messagePl: eligibility.lockMessage,
      );
    }

    final OskDrivingHoursQuota quota = computeHoursQuota();
    if (!quota.canBookTwoHourBlock) {
      return const OskBookingActionResult(
        success: false,
        messagePl:
            'Wykorzystano już pełną pulę godzin kursu praktycznego (30 h).',
      );
    }

    final DateTime normalizedDate = DateTime(date.year, date.month, date.day);
    final DateTime slotStart = DateTime(
      normalizedDate.year,
      normalizedDate.month,
      normalizedDate.day,
      window.startHour,
    );
    if (!slotStart.isAfter(_clock())) {
      return const OskBookingActionResult(
        success: false,
        messagePl: 'Nie można zarezerwować terminu, który już się rozpoczął.',
      );
    }

    final String slotKey = OskDrivingBookingRecord.buildSlotKey(
      instructor.id,
      normalizedDate,
      window,
    );
    if (_bookings.any((OskDrivingBookingRecord b) => b.slotKey == slotKey)) {
      return const OskBookingActionResult(
        success: false,
        messagePl: 'Ten termin jest już przez Ciebie zarezerwowany.',
      );
    }

    final bool hasTimeConflict = _bookings.any(
      (OskDrivingBookingRecord b) =>
          b.date.year == normalizedDate.year &&
          b.date.month == normalizedDate.month &&
          b.date.day == normalizedDate.day &&
          b.window == window,
    );
    if (hasTimeConflict) {
      return const OskBookingActionResult(
        success: false,
        messagePl:
            'Masz już zaplanowaną inną jazdę w tym samym oknie godzinowym.',
      );
    }

    final OskRemoteScheduleSlot? targetSlot = _findMatchingPublishedSlot(
      slotId: slotId,
      instructorId: instructor.id,
      date: normalizedDate,
      window: window,
    );
    if (targetSlot == null) {
      return const OskBookingActionResult(
        success: false,
        messagePl:
            'Ten termin nie został jeszcze wystawiony w grafiku szkoły OSK.',
      );
    }
    if (!targetSlot.isOpen ||
        (targetSlot.studentId != null && targetSlot.studentId!.isNotEmpty)) {
      return const OskBookingActionResult(
        success: false,
        messagePl: 'Ten termin został już zajęty przez innego kursanta.',
      );
    }

    final String resolvedSchoolId = resolveActiveSchoolId();
    if (_gateway != null && resolvedSchoolId.isNotEmpty) {
      final OskBookingActionResult remoteResult =
          await _gateway!.bookDrivingSlot(
        schoolId: resolvedSchoolId,
        slotId: targetSlot.slotId,
        notes: goal.titlePl,
      );
      if (!remoteResult.success) {
        return remoteResult;
      }
    }

    final OskDrivingBookingRecord record = OskDrivingBookingRecord(
      id: targetSlot.slotId,
      slotId: targetSlot.slotId,
      instructorId: instructor.id,
      instructorDisplayLabel: instructor.displayLabel,
      date: normalizedDate,
      window: window,
      goal: goal,
      createdAt: _clock(),
    );

    _publishedSlots = _publishedSlots
        .map(
          (OskRemoteScheduleSlot s) => s.slotId == targetSlot.slotId
              ? s.copyWith(
                  status: 'booked',
                  studentId: _studentUid ?? 'local_student',
                  notes: goal.titlePl,
                )
              : s,
        )
        .toList(growable: false);

    _bookings = <OskDrivingBookingRecord>[..._bookings, record]
      ..sort(
        (OskDrivingBookingRecord a, OskDrivingBookingRecord b) =>
            a.startDateTime.compareTo(b.startDateTime),
      );
    await _persist();
    notifyListeners();

    return OskBookingActionResult(
      success: true,
      messagePl:
          'Zarezerwowano jazdę ${window.label} (${goal.shortLabelPl}) z ${instructor.instructorName}.',
      booking: record,
    );
  }

  /// Odwołuje zaplanowaną jazdę, jeśli do jej rozpoczęcia pozostało min. 24 godziny
  /// (przez Cloud Function `bookDrivingSlot` z `action: 'cancel'`, gdy podpięte do Firebase).
  Future<OskBookingActionResult> cancelBooking(String bookingId) async {
    final int index = _bookings.indexWhere(
      (OskDrivingBookingRecord b) =>
          b.id == bookingId || b.effectiveSlotId == bookingId,
    );
    if (index == -1) {
      return const OskBookingActionResult(
        success: false,
        messagePl: 'Nie znaleziono wskazanej rezerwacji.',
      );
    }

    final OskDrivingBookingRecord record = _bookings[index];
    if (!record.canCancelAt(_clock())) {
      return const OskBookingActionResult(
        success: false,
        messagePl:
            'Odwołanie jazdy jest możliwe najpóźniej 24 godziny przed jej rozpoczęciem.',
      );
    }

    final String resolvedSchoolId = resolveActiveSchoolId();
    if (_gateway != null && resolvedSchoolId.isNotEmpty) {
      final OskBookingActionResult remoteResult =
          await _gateway!.cancelDrivingSlot(
        schoolId: resolvedSchoolId,
        slotId: record.effectiveSlotId,
      );
      if (!remoteResult.success) {
        return remoteResult;
      }
    }

    _publishedSlots = _publishedSlots
        .map(
          (OskRemoteScheduleSlot s) => s.slotId == record.effectiveSlotId
              ? s.copyWith(status: 'open', clearStudentId: true)
              : s,
        )
        .toList(growable: false);

    final List<OskDrivingBookingRecord> next =
        List<OskDrivingBookingRecord>.from(_bookings)..removeAt(index);
    _bookings = next;
    await _persist();
    notifyListeners();

    return OskBookingActionResult(
      success: true,
      messagePl:
          'Odwołano jazdę ${record.window.label}. Zwolnione 2 h wróciły do Twojej puli.',
      booking: record,
    );
  }

  Future<void> _persist() async {
    final SharedPreferences prefs =
        _loadedPrefs ?? await SharedPreferences.getInstance();
    _loadedPrefs = prefs;
    final String encoded = jsonEncode(<String, dynamic>{
      'manualInstructorOverride': _manualInstructorOverride,
      'manualOverrideNote': _manualOverrideNote,
      'bookings': _bookings
          .map((OskDrivingBookingRecord b) => b.toJson())
          .toList(growable: false),
    });
    _lastRawJson = encoded;
    await prefs.setString(storageKey, encoded);
  }
}
