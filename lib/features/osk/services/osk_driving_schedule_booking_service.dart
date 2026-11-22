import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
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
}

/// Instruktor prowadzący wraz z przypisanym pojazdem szkoleniowym OSK.
@immutable
class OskDrivingInstructorVehicle {
  final String id;
  final String instructorName;
  final String carModel;
  final String plateNumber;
  final String gearboxLabel;
  final String specializationPl;

  const OskDrivingInstructorVehicle({
    required this.id,
    required this.instructorName,
    required this.carModel,
    required this.plateNumber,
    required this.gearboxLabel,
    required this.specializationPl,
  });

  String get displayLabel => '$instructorName – $carModel ($plateNumber)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskDrivingInstructorVehicle && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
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
  final String instructorId;
  final DateTime date;
  final OskBookingTimeWindow window;
  final OskScheduleSlotAvailability availability;
  final OskDrivingBookingRecord? booking;

  const OskScheduleSlot({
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
  final String instructorId;
  final String instructorDisplayLabel;
  final DateTime date;
  final OskBookingTimeWindow window;
  final OskDrivingLessonGoal goal;
  final DateTime createdAt;

  const OskDrivingBookingRecord({
    required this.id,
    required this.instructorId,
    required this.instructorDisplayLabel,
    required this.date,
    required this.window,
    required this.goal,
    required this.createdAt,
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
          : 'Wszystkie wymogi teoretyczne spełnione';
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

/// Serwis grafikowania i rezerwacji 2-godzinnych jazd praktycznych OSK
/// z automatyczną bramką dopuszczenia po Egzaminie Wewnętrznym („Przepustka do Auta”).
class OskDrivingScheduleBookingService extends ChangeNotifier {
  static const String storageKey = 'osk_driving_schedule_bookings_v1';
  static const String defaultInstructorPin = '2026';

  static final OskDrivingScheduleBookingService instance =
      OskDrivingScheduleBookingService._internal();

  factory OskDrivingScheduleBookingService() => instance;

  OskDrivingScheduleBookingService._internal({
    OskCourseRepository? courseRepository,
    DrivingLessonsRepository? lessonsRepository,
    DateTime Function()? clock,
  })  : _courseRepository = courseRepository ?? OskCourseRepository.instance,
        _lessonsRepository =
            lessonsRepository ?? DrivingLessonsRepository.instance,
        _clock = clock ?? DateTime.now;

  /// Konstruktor izolowany do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskDrivingScheduleBookingService.detached({
    required OskCourseRepository courseRepository,
    required DrivingLessonsRepository lessonsRepository,
    DateTime Function()? clock,
  })  : _courseRepository = courseRepository,
        _lessonsRepository = lessonsRepository,
        _clock = clock ?? DateTime.now;

  static const List<OskDrivingInstructorVehicle> defaultInstructors =
      <OskDrivingInstructorVehicle>[
    OskDrivingInstructorVehicle(
      id: 'inst_piotr',
      instructorName: 'Piotr Nowak',
      carModel: 'Hyundai i20',
      plateNumber: 'DW 4829X',
      gearboxLabel: 'Manual 6-bieg.',
      specializationPl: 'WORD Wrocław • Trasy egzaminacyjne i plac',
    ),
    OskDrivingInstructorVehicle(
      id: 'inst_anna',
      instructorName: 'Anna Kowalska',
      carModel: 'Toyota Yaris IV',
      plateNumber: 'DW 9102Y',
      gearboxLabel: 'Manual 6-bieg.',
      specializationPl: 'Centrum • Skrzyżowania i ronda wielopasmowe',
    ),
    OskDrivingInstructorVehicle(
      id: 'inst_marek',
      instructorName: 'Marek Zieliński',
      carModel: 'Suzuki Swift',
      plateNumber: 'DW 7315K',
      gearboxLabel: 'Manual 5-bieg.',
      specializationPl: 'Pierwsze jazdy, łuk na placu i parkowanie',
    ),
    OskDrivingInstructorVehicle(
      id: 'inst_karolina',
      instructorName: 'Karolina Wiśniewska',
      carModel: 'Toyota Yaris Hybrid',
      plateNumber: 'DW 5504M',
      gearboxLabel: 'Automat (B-78)',
      specializationPl: 'Jazda defensywna i eco-driving',
    ),
  ];

  final OskCourseRepository _courseRepository;
  final DrivingLessonsRepository _lessonsRepository;
  final DateTime Function() _clock;

  SharedPreferences? _loadedPrefs;
  String? _lastRawJson;
  bool _isInitialized = false;

  List<OskDrivingBookingRecord> _bookings = <OskDrivingBookingRecord>[];
  bool _manualInstructorOverride = false;
  String? _manualOverrideNote;

  bool get isInitialized => _isInitialized;
  List<OskDrivingInstructorVehicle> get instructors => defaultInstructors;
  List<OskDrivingBookingRecord> get bookings =>
      List<OskDrivingBookingRecord>.unmodifiable(_bookings);
  bool get hasManualInstructorOverride => _manualInstructorOverride;
  String? get manualOverrideNote => _manualOverrideNote;
  DateTime get now => _clock();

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

  /// Nadaje lub cofa ręczny wyjątek instruktora pozwalający na rezerwację jazd.
  Future<void> setManualInstructorOverride({
    required bool enabled,
    String? note,
  }) async {
    _manualInstructorOverride = enabled;
    _manualOverrideNote =
        enabled ? (note?.trim().isNotEmpty == true ? note!.trim() : 'Zgoda kierownika OSK') : null;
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

  /// Buduje grafik wszystkich 5 okienek godzinowych dla instruktora i dnia.
  List<OskScheduleSlot> getDaySlots({
    required String instructorId,
    required DateTime date,
  }) {
    final DateTime normalizedDate = DateTime(date.year, date.month, date.day);
    final DateTime currentNow = _clock();

    return OskBookingTimeWindow.values.map((OskBookingTimeWindow window) {
      final DateTime slotStart = DateTime(
        normalizedDate.year,
        normalizedDate.month,
        normalizedDate.day,
        window.startHour,
      );
      final String key = OskDrivingBookingRecord.buildSlotKey(
        instructorId,
        normalizedDate,
        window,
      );

      OskDrivingBookingRecord? studentBooking;
      for (final OskDrivingBookingRecord record in _bookings) {
        if (record.slotKey == key) {
          studentBooking = record;
          break;
        }
      }

      if (studentBooking != null) {
        return OskScheduleSlot(
          instructorId: instructorId,
          date: normalizedDate,
          window: window,
          availability: OskScheduleSlotAvailability.bookedByStudent,
          booking: studentBooking,
        );
      }

      if (!slotStart.isAfter(currentNow)) {
        return OskScheduleSlot(
          instructorId: instructorId,
          date: normalizedDate,
          window: window,
          availability: OskScheduleSlotAvailability.past,
        );
      }

      if (_isOccupiedByOtherStudent(instructorId, normalizedDate, window)) {
        return OskScheduleSlot(
          instructorId: instructorId,
          date: normalizedDate,
          window: window,
          availability: OskScheduleSlotAvailability.occupiedByOther,
        );
      }

      return OskScheduleSlot(
        instructorId: instructorId,
        date: normalizedDate,
        window: window,
        availability: OskScheduleSlotAvailability.available,
      );
    }).toList(growable: false);
  }

  /// Zwraca nadchodzące rezerwacje kursanta posortowane chronologicznie.
  List<OskDrivingBookingRecord> getUpcomingBookings() {
    final DateTime currentNow = _clock();
    return _bookings
        .where((OskDrivingBookingRecord b) => !b.endDateTime.isBefore(currentNow))
        .toList(growable: false);
  }

  /// Rezerwuje 2-godzinny blok jazdy praktycznej dla wybranego instruktora i celu.
  Future<OskBookingActionResult> bookSlot({
    required OskDrivingInstructorVehicle instructor,
    required DateTime date,
    required OskBookingTimeWindow window,
    required OskDrivingLessonGoal goal,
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

    // Sprawdź kolizję z inną jazdą kursanta o tej samej porze u innego instruktora.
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
        messagePl: 'Masz już zaplanowaną inną jazdę w tym samym oknie godzinowym.',
      );
    }

    if (_isOccupiedByOtherStudent(instructor.id, normalizedDate, window)) {
      return const OskBookingActionResult(
        success: false,
        messagePl: 'Ten termin został już zajęty przez innego kursanta.',
      );
    }

    final OskDrivingBookingRecord record = OskDrivingBookingRecord(
      id: 'bk_${slotKey}_${_clock().millisecondsSinceEpoch}',
      instructorId: instructor.id,
      instructorDisplayLabel: instructor.displayLabel,
      date: normalizedDate,
      window: window,
      goal: goal,
      createdAt: _clock(),
    );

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

  /// Odwołuje zaplanowaną jazdę, jeśli do jej rozpoczęcia pozostało min. 24 godziny.
  Future<OskBookingActionResult> cancelBooking(String bookingId) async {
    final int index = _bookings.indexWhere(
      (OskDrivingBookingRecord b) => b.id == bookingId,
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

  /// Deterministyczny wzorzec zajętości terminów przez innych kursantów OSK.
  /// Poniedziałek–sobota mają większość wolnych okienek, niedziela ma ograniczoną dostępność.
  bool _isOccupiedByOtherStudent(
    String instructorId,
    DateTime date,
    OskBookingTimeWindow window,
  ) {
    if (date.weekday == DateTime.sunday &&
        (window == OskBookingTimeWindow.slot16_18 ||
            window == OskBookingTimeWindow.slot18_20)) {
      return true;
    }
    final int seed =
        (instructorId.hashCode.abs() + date.day * 7 + date.weekday * 3 + window.index * 5) %
            11;
    // ~27% slotów jest zajętych przez innych kursantów, zawsze pozostawiając wolne bloki.
    return seed == 1 || seed == 5 || seed == 9;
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
