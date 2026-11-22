import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';

/// Zakładki robocze Panelu Administracyjnego OSK.
enum OskAdminTab {
  students(
    label: '1. Kursanci (Lista i Postępy)',
    shortLabel: '1. Kursanci',
  ),
  vouchers(
    label: '2. Kody Dostępu & Druk Kart QR',
    shortLabel: '2. Kody & QR',
  ),
  groups(
    label: '3. Grupy Kursowe & Harmonogram',
    shortLabel: '3. Grupy',
  ),
  schedule(
    label: 'Grafik Jazd & Instruktorzy',
    shortLabel: 'Grafik Jazd',
  ),
  analytics(
    label: '4. Analityka Zdawalności & Pułapki Szkoły',
    shortLabel: '4. Analityka',
  ),
  documents(
    label: '5. Dokumentacja i Protokoły dla Starostwa',
    shortLabel: '5. Dokumentacja',
  ),
  branding(
    label: '6. Ustawienia Brandingu Szkoły (White-Label)',
    shortLabel: '6. Branding',
  ),
  announcements(
    label: '7. Ogłoszenia & Komunikaty',
    shortLabel: '7. Ogłoszenia',
  ),
  lecturerNotes(
    label: '8. Wskazówki Wykładowcy OSK',
    shortLabel: '8. Wskazówki',
  );

  final String label;
  final String shortLabel;

  const OskAdminTab({
    required this.label,
    required this.shortLabel,
  });
}

/// Status gotowości kursanta w lejku szkoleniowym OSK.
enum OskStudentStatus {
  readyForCar('Gotowy do auta'),
  inProgress('W trakcie e-learningu'),
  needsIntervention('Wymaga interwencji');

  final String label;

  const OskStudentStatus(this.label);
}

/// Rekord kursanta wyświetlany i zarządzany w Panelu Administracyjnym OSK.
@immutable
class OskAdminStudentRecord {
  final String id;
  final String fullName;
  final String pkkNumber;
  final String phone;
  final String email;
  final String languageCode;
  final String category;
  final String groupName;
  final int completedModules;
  final int totalModules;
  final double studyHoursCompleted;
  final int? internalExamScore;
  final int internalExamAttempts;
  final int lastActivityDaysAgo;
  final bool firstDriveTomorrow;
  final String weakestTopic;
  final String assignedInstructor;
  final DateTime enrolledAt;
  final String? accessCode;
  final int? topTrapsMastered;
  final bool internalExamUnlocked;
  final String? internalExamMode;
  final bool practicalDrivesApproved;
  final double practicalHoursCompleted;
  final bool wordStressResistantBadge;

  const OskAdminStudentRecord({
    required this.id,
    required this.fullName,
    required this.pkkNumber,
    required this.phone,
    required this.email,
    required this.languageCode,
    required this.category,
    required this.groupName,
    required this.completedModules,
    this.totalModules = 15,
    required this.studyHoursCompleted,
    this.internalExamScore,
    this.internalExamAttempts = 0,
    required this.lastActivityDaysAgo,
    this.firstDriveTomorrow = false,
    required this.weakestTopic,
    required this.assignedInstructor,
    required this.enrolledAt,
    this.accessCode,
    this.topTrapsMastered,
    this.internalExamUnlocked = false,
    this.internalExamMode,
    this.practicalDrivesApproved = false,
    this.practicalHoursCompleted = 0.0,
    this.wordStressResistantBadge = false,
  });

  bool get isTheoryPassed =>
      completedModules >= totalModules &&
      internalExamScore != null &&
      internalExamScore! >= 68;

  bool get effectivePracticalApproved =>
      practicalDrivesApproved || isTheoryPassed;

  DateTime get packageExpiresAt => enrolledAt.add(const Duration(days: 180));

  bool get needsIntervention =>
      lastActivityDaysAgo > 7 ||
      (internalExamScore != null && internalExamScore! < 68);

  OskStudentStatus get status {
    if (isTheoryPassed || practicalDrivesApproved) {
      return OskStudentStatus.readyForCar;
    }
    if (needsIntervention) {
      return OskStudentStatus.needsIntervention;
    }
    return OskStudentStatus.inProgress;
  }

  OskAdminStudentRecord copyWith({
    String? id,
    String? fullName,
    String? pkkNumber,
    String? phone,
    String? email,
    String? languageCode,
    String? category,
    String? groupName,
    int? completedModules,
    int? totalModules,
    double? studyHoursCompleted,
    int? internalExamScore,
    int? internalExamAttempts,
    int? lastActivityDaysAgo,
    bool? firstDriveTomorrow,
    String? weakestTopic,
    String? assignedInstructor,
    DateTime? enrolledAt,
    String? accessCode,
    int? topTrapsMastered,
    bool? internalExamUnlocked,
    String? internalExamMode,
    bool? practicalDrivesApproved,
    double? practicalHoursCompleted,
    bool? wordStressResistantBadge,
  }) {
    return OskAdminStudentRecord(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      pkkNumber: pkkNumber ?? this.pkkNumber,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      languageCode: languageCode ?? this.languageCode,
      category: category ?? this.category,
      groupName: groupName ?? this.groupName,
      completedModules: completedModules ?? this.completedModules,
      totalModules: totalModules ?? this.totalModules,
      studyHoursCompleted: studyHoursCompleted ?? this.studyHoursCompleted,
      internalExamScore: internalExamScore ?? this.internalExamScore,
      internalExamAttempts: internalExamAttempts ?? this.internalExamAttempts,
      lastActivityDaysAgo: lastActivityDaysAgo ?? this.lastActivityDaysAgo,
      firstDriveTomorrow: firstDriveTomorrow ?? this.firstDriveTomorrow,
      weakestTopic: weakestTopic ?? this.weakestTopic,
      assignedInstructor: assignedInstructor ?? this.assignedInstructor,
      enrolledAt: enrolledAt ?? this.enrolledAt,
      accessCode: accessCode ?? this.accessCode,
      topTrapsMastered: topTrapsMastered ?? this.topTrapsMastered,
      internalExamUnlocked: internalExamUnlocked ?? this.internalExamUnlocked,
      internalExamMode: internalExamMode ?? this.internalExamMode,
      practicalDrivesApproved:
          practicalDrivesApproved ?? this.practicalDrivesApproved,
      practicalHoursCompleted:
          practicalHoursCompleted ?? this.practicalHoursCompleted,
      wordStressResistantBadge:
          wordStressResistantBadge ?? this.wordStressResistantBadge,
    );
  }

  double get progressRatio {
    if (totalModules <= 0) return 0.0;
    return (completedModules / totalModules).clamp(0.0, 1.0);
  }

  String get effectiveAccessCode {
    if (accessCode != null && accessCode!.trim().isNotEmpty) {
      return accessCode!.trim();
    }
    final String numericId = id.replaceAll(RegExp(r'[^0-9]'), '').padLeft(3, '0');
    return 'OSK-EXP-${category.toUpperCase()}30-${numericId}K';
  }

  int get effectiveTopTrapsMastered {
    if (topTrapsMastered != null) {
      return topTrapsMastered!.clamp(0, 100);
    }
    if (isTheoryPassed) {
      return (86 + (internalExamScore ?? 68) - 68).clamp(0, 100);
    }
    final int moduleBase = ((completedModules / (totalModules <= 0 ? 15 : totalModules)) * 78).round();
    final int examBonus = internalExamScore != null ? ((internalExamScore! - 50) ~/ 2).clamp(0, 16) : 0;
    return (moduleBase + examBonus).clamp(0, 100);
  }

  String get languageFlagLabel {
    switch (languageCode.toUpperCase()) {
      case 'UA':
        return '🇺🇦 UA';
      case 'EN':
        return '🇬🇧 EN';
      case 'DE':
        return '🇩🇪 DE';
      case 'PL':
      default:
        return '🇵🇱 PL';
    }
  }

  String get formattedStudyDuration {
    final int totalMinutes = (studyHoursCompleted * 60).round();
    final int hours = totalMinutes ~/ 60;
    final int minutes = totalMinutes % 60;
    return '${hours.toString().padLeft(2, '0')}h ${minutes.toString().padLeft(2, '0')}m';
  }

  String get internalExamResultLabel {
    if (internalExamScore == null) {
      return 'Brak podejścia';
    }
    final String suffix = internalExamScore! >= 68 ? 'POZYTYWNY' : 'NEGATYWNY';
    return '$internalExamScore/74 pkt – $suffix';
  }
}

/// Profil administracyjny Ośrodka Szkolenia Kierowców.
@immutable
class OskAdminSchoolProfile {
  final String schoolCode;
  final String schoolName;
  final String registryNumber;
  final String city;
  final String address;
  final String leadInstructorName;
  final String wordCenterName;
  final int accentColorHex;
  final int availableVouchersCount;
  final int totalVouchersPool;

  const OskAdminSchoolProfile({
    required this.schoolCode,
    required this.schoolName,
    required this.registryNumber,
    required this.city,
    required this.address,
    required this.leadInstructorName,
    required this.wordCenterName,
    this.accentColorHex = 0xFF2563EB,
    this.availableVouchersCount = 18,
    this.totalVouchersPool = 50,
  });

  OskAdminSchoolProfile copyWith({
    String? schoolCode,
    String? schoolName,
    String? registryNumber,
    String? city,
    String? address,
    String? leadInstructorName,
    String? wordCenterName,
    int? accentColorHex,
    int? availableVouchersCount,
    int? totalVouchersPool,
  }) {
    return OskAdminSchoolProfile(
      schoolCode: schoolCode ?? this.schoolCode,
      schoolName: schoolName ?? this.schoolName,
      registryNumber: registryNumber ?? this.registryNumber,
      city: city ?? this.city,
      address: address ?? this.address,
      leadInstructorName: leadInstructorName ?? this.leadInstructorName,
      wordCenterName: wordCenterName ?? this.wordCenterName,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      availableVouchersCount:
          availableVouchersCount ?? this.availableVouchersCount,
      totalVouchersPool: totalVouchersPool ?? this.totalVouchersPool,
    );
  }
}

/// Agregowane wskaźniki KPI wyświetlane na górze Panelu OSK.
@immutable
class OskAdminKpiSummary {
  final int totalActiveStudents;
  final int readyForCarCount;
  final int inProgressCount;
  final int needsInterventionCount;
  final double averageInternalExamScore;
  final int predictedWordPassRatePercent;

  const OskAdminKpiSummary({
    required this.totalActiveStudents,
    required this.readyForCarCount,
    required this.inProgressCount,
    required this.needsInterventionCount,
    required this.averageInternalExamScore,
    required this.predictedWordPassRatePercent,
  });
}

/// Status pojedynczego kodu dostępu OSK w menedżerze pakietów szkoły.
enum OskAdminVoucherStatus {
  free('Wolny (do rozdania kursantom)'),
  active('Aktywny (w użyciu)'),
  expired('Wygasły');

  final String label;

  const OskAdminVoucherStatus(this.label);
}

/// Rekord wygenerowanego kodu dostępu PRO w bazie szkoły jazdy OSK.
@immutable
class OskAdminVoucherRecord {
  final String code;
  final String category;
  final int durationDays;
  final String? groupName;
  final OskAdminVoucherStatus status;
  final DateTime createdAt;
  final DateTime? activatedAt;
  final DateTime? expiresAt;
  final String? assignedStudentName;
  final String? assignedStudentPkk;

  const OskAdminVoucherRecord({
    required this.code,
    required this.category,
    required this.durationDays,
    this.groupName,
    this.status = OskAdminVoucherStatus.free,
    required this.createdAt,
    this.activatedAt,
    this.expiresAt,
    this.assignedStudentName,
    this.assignedStudentPkk,
  });

  String get durationLabel => switch (durationDays) {
        90 => '90 dni – Standard',
        180 => '180 dni – Rozszerzony',
        365 => '365 dni – VIP',
        _ => '$durationDays dni',
      };

  /// Gotowa wiadomość SMS / WhatsApp do wysłania kursantowi jednym kliknięciem.
  String buildSmsWhatsAppMessage(String schoolName) {
    final String cleanSchool =
        schoolName.trim().isEmpty ? 'OSK Auto-Start' : schoolName.trim();
    return 'Witaj w $cleanSchool! Twój kod dostępu do aplikacji Nauka Jazdy PRO '
        '(E-wykłady, Testy WORD 2026 i AI Instruktor) to: $code';
  }

  /// Wiersz CSV reprezentujący rekord kodu dostępu.
  String toCsvRow() {
    String esc(String? value) {
      final String raw = (value ?? '').replaceAll('"', '""');
      return '"$raw"';
    }

    final String createdIso = createdAt.toIso8601String().split('T').first;
    final String expiresIso =
        expiresAt != null ? expiresAt!.toIso8601String().split('T').first : '';

    return <String>[
      esc(code),
      esc(status.label),
      esc('Kat. $category'),
      esc('$durationDays dni'),
      esc(groupName ?? 'Bez grupy'),
      esc(assignedStudentName ?? ''),
      esc(createdIso),
      esc(expiresIso),
    ].join(',');
  }

  OskAdminVoucherRecord copyWith({
    String? code,
    String? category,
    int? durationDays,
    String? groupName,
    OskAdminVoucherStatus? status,
    DateTime? createdAt,
    DateTime? activatedAt,
    DateTime? expiresAt,
    String? assignedStudentName,
    String? assignedStudentPkk,
  }) {
    return OskAdminVoucherRecord(
      code: code ?? this.code,
      category: category ?? this.category,
      durationDays: durationDays ?? this.durationDays,
      groupName: groupName ?? this.groupName,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      activatedAt: activatedAt ?? this.activatedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      assignedStudentName: assignedStudentName ?? this.assignedStudentName,
      assignedStudentPkk: assignedStudentPkk ?? this.assignedStudentPkk,
    );
  }
}

/// Status pojedynczego 2-godzinnego bloku w grafiku instruktora OSK.
enum OskInstructorSlotStatus {
  free('Wolny termin'),
  booked('Zarezerwowana jazda'),
  completed('Odbyta i podpisana');

  final String labelPl;

  const OskInstructorSlotStatus(this.labelPl);
}

/// Pojedynczy blok w Dziennym i Tygodniowym Grafiku Instruktora OSK.
@immutable
class OskInstructorScheduleSlot {
  final String id;
  final String instructorId;
  final String instructorName;
  final String vehicleModel;
  final String plateNumber;
  final DateTime date;
  final OskBookingTimeWindow window;
  final OskInstructorSlotStatus status;
  final String? studentId;
  final String? studentName;
  final String? studentPhone;
  final String? aiDiagnosticNote;
  final int? drivenKm;
  final int? progressRating;
  final List<String> practicedSkillIds;
  final String? instructorNextDriveNote;
  final DateTime? completedAt;

  const OskInstructorScheduleSlot({
    required this.id,
    required this.instructorId,
    required this.instructorName,
    required this.vehicleModel,
    required this.plateNumber,
    required this.date,
    required this.window,
    required this.status,
    this.studentId,
    this.studentName,
    this.studentPhone,
    this.aiDiagnosticNote,
    this.drivenKm,
    this.progressRating,
    this.practicedSkillIds = const <String>[],
    this.instructorNextDriveNote,
    this.completedAt,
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

  String get vehicleDisplay => '$vehicleModel ($plateNumber)';

  String get dateKey {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String get uniqueSlotKey => '${instructorId}_${dateKey}_${window.id}';

  OskInstructorScheduleSlot copyWith({
    String? id,
    String? instructorId,
    String? instructorName,
    String? vehicleModel,
    String? plateNumber,
    DateTime? date,
    OskBookingTimeWindow? window,
    OskInstructorSlotStatus? status,
    String? studentId,
    String? studentName,
    String? studentPhone,
    String? aiDiagnosticNote,
    int? drivenKm,
    int? progressRating,
    List<String>? practicedSkillIds,
    String? instructorNextDriveNote,
    DateTime? completedAt,
  }) {
    return OskInstructorScheduleSlot(
      id: id ?? this.id,
      instructorId: instructorId ?? this.instructorId,
      instructorName: instructorName ?? this.instructorName,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      plateNumber: plateNumber ?? this.plateNumber,
      date: date ?? this.date,
      window: window ?? this.window,
      status: status ?? this.status,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentPhone: studentPhone ?? this.studentPhone,
      aiDiagnosticNote: aiDiagnosticNote ?? this.aiDiagnosticNote,
      drivenKm: drivenKm ?? this.drivenKm,
      progressRating: progressRating ?? this.progressRating,
      practicedSkillIds: practicedSkillIds ?? this.practicedSkillIds,
      instructorNextDriveNote:
          instructorNextDriveNote ?? this.instructorNextDriveNote,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

/// Pełny stan Panelu Administracyjnego OSK.
@immutable
/// Opcja oddziału szkoły jazdy dostępna do przełączania w Panelu OSK.
@immutable
class OskAdminBranchOption {
  final String schoolId;
  final String branchName;
  final String city;
  final OskAdminSchoolProfile profile;

  const OskAdminBranchOption({
    required this.schoolId,
    required this.branchName,
    required this.city,
    required this.profile,
  });
}

/// Pełny stan Panelu Administracyjnego OSK.
@immutable
class OskAdminState {
  final bool isAuthenticated;
  final bool isDemoMode;
  final OskAdminSchoolProfile school;
  final List<OskAdminBranchOption> availableBranches;
  final String? activeBranchId;
  final List<OskAdminStudentRecord> students;
  final OskAdminTab activeTab;
  final OskStudentStatus? statusFilter;
  final String searchQuery;
  final String? authError;
  final List<String> generatedVoucherCodes;
  final List<OskAdminVoucherRecord> voucherRecords;
  final List<OskInstructorScheduleSlot> scheduleSlots;
  final String? statusFeedback;

  const OskAdminState({
    this.isAuthenticated = false,
    this.isDemoMode = false,
    required this.school,
    this.availableBranches = const <OskAdminBranchOption>[],
    this.activeBranchId,
    this.students = const <OskAdminStudentRecord>[],
    this.activeTab = OskAdminTab.students,
    this.statusFilter,
    this.searchQuery = '',
    this.authError,
    this.generatedVoucherCodes = const <String>[],
    this.voucherRecords = const <OskAdminVoucherRecord>[],
    this.scheduleSlots = const <OskInstructorScheduleSlot>[],
    this.statusFeedback,
  });

  factory OskAdminState.initial() {
    return const OskAdminState(
      isAuthenticated: false,
      isDemoMode: false,
      school: OskAdminSchoolProfile(
        schoolCode: 'OSK-EXPERT-WAW',
        schoolName: 'OSK Expert Warszawa Centrum',
        registryNumber: '00421464P',
        city: 'Warszawa',
        address: 'ul. Marszałkowska 84/12, 00-514 Warszawa',
        leadInstructorName: 'Marek Kowalczyk',
        wordCenterName: 'WORD Warszawa Odlewnicza',
        accentColorHex: 0xFF2563EB,
        availableVouchersCount: 18,
        totalVouchersPool: 50,
      ),
    );
  }

  /// Wyliczane na żywo 6 wskaźników KPI na podstawie aktualnej listy kursantów.
  OskAdminKpiSummary get kpi {
    final int total = students.length;
    if (total == 0) {
      return const OskAdminKpiSummary(
        totalActiveStudents: 0,
        readyForCarCount: 0,
        inProgressCount: 0,
        needsInterventionCount: 0,
        averageInternalExamScore: 0.0,
        predictedWordPassRatePercent: 0,
      );
    }

    int ready = 0;
    int inProgress = 0;
    int intervention = 0;
    int examSum = 0;
    int examCount = 0;
    int passedExamCount = 0;

    for (final OskAdminStudentRecord student in students) {
      switch (student.status) {
        case OskStudentStatus.readyForCar:
          ready++;
          break;
        case OskStudentStatus.inProgress:
          inProgress++;
          break;
        case OskStudentStatus.needsIntervention:
          intervention++;
          break;
      }
      if (student.internalExamScore != null) {
        examSum += student.internalExamScore!;
        examCount++;
        if (student.internalExamScore! >= 68) {
          passedExamCount++;
        }
      }
    }

    final double avgScore = examCount > 0 ? examSum / examCount : 0.0;
    final double basePassRate = examCount > 0
        ? (passedExamCount / examCount) * 100.0
        : (ready / total) * 100.0;
    final double activityBonus = ((ready + (inProgress * 0.6)) / total) * 12.0;
    final int predictedRate =
        ((basePassRate * 0.88) + activityBonus).round().clamp(0, 99);

    return OskAdminKpiSummary(
      totalActiveStudents: total,
      readyForCarCount: ready,
      inProgressCount: inProgress,
      needsInterventionCount: intervention,
      averageInternalExamScore: avgScore,
      predictedWordPassRatePercent: predictedRate,
    );
  }

  /// Przefiltrowana lista kursantów według wybranego statusu KPI i frazy.
  List<OskAdminStudentRecord> get filteredStudents {
    final String query = searchQuery.trim().toLowerCase();
    return students.where((OskAdminStudentRecord s) {
      if (statusFilter != null && s.status != statusFilter) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }
      return s.fullName.toLowerCase().contains(query) ||
          s.pkkNumber.toLowerCase().contains(query) ||
          s.effectiveAccessCode.toLowerCase().contains(query) ||
          s.groupName.toLowerCase().contains(query) ||
          s.languageCode.toLowerCase().contains(query) ||
          s.weakestTopic.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  OskAdminState copyWith({
    bool? isAuthenticated,
    bool? isDemoMode,
    OskAdminSchoolProfile? school,
    List<OskAdminBranchOption>? availableBranches,
    String? activeBranchId,
    List<OskAdminStudentRecord>? students,
    OskAdminTab? activeTab,
    OskStudentStatus? statusFilter,
    bool clearStatusFilter = false,
    String? searchQuery,
    String? authError,
    bool clearAuthError = false,
    List<String>? generatedVoucherCodes,
    List<OskAdminVoucherRecord>? voucherRecords,
    List<OskInstructorScheduleSlot>? scheduleSlots,
    String? statusFeedback,
    bool clearStatusFeedback = false,
  }) {
    return OskAdminState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isDemoMode: isDemoMode ?? this.isDemoMode,
      school: school ?? this.school,
      availableBranches: availableBranches ?? this.availableBranches,
      activeBranchId: activeBranchId ?? this.activeBranchId,
      students: students ?? this.students,
      activeTab: activeTab ?? this.activeTab,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      searchQuery: searchQuery ?? this.searchQuery,
      authError: clearAuthError ? null : (authError ?? this.authError),
      generatedVoucherCodes:
          generatedVoucherCodes ?? this.generatedVoucherCodes,
      voucherRecords: voucherRecords ?? this.voucherRecords,
      scheduleSlots: scheduleSlots ?? this.scheduleSlots,
      statusFeedback: clearStatusFeedback
          ? null
          : (statusFeedback ?? this.statusFeedback),
    );
  }
}

/// Serwis danych i logiki biznesowej dla Panelu Administracyjnego OSK.
class OskAdminStateService {
  const OskAdminStateService._();

  static const String defaultDemoSchoolCode = 'OSK-EXPERT-WAW';
  static const String defaultDemoPin = '2026';

  /// Waliduje dane logowania instruktora/właściciela OSK.
  static String? validateLogin({
    required String schoolCode,
    required String pinOrPassword,
  }) {
    final String code = schoolCode.trim().toUpperCase();
    final String pin = pinOrPassword.trim();

    if (code.length < 4) {
      return 'Podaj prawidłowy kod ośrodka OSK (min. 4 znaki, np. OSK-EXPERT-WAW).';
    }
    if (pin.length < 4) {
      return 'PIN lub hasło instruktora musi mieć co najmniej 4 znaki.';
    }
    if (code == defaultDemoSchoolCode &&
        pin != defaultDemoPin &&
        pin.length < 6) {
      return 'Nieprawidłowy PIN instruktora dla $defaultDemoSchoolCode (wskazówka: $defaultDemoPin).';
    }
    return null;
  }

  /// Tworzy profil szkoły na podstawie kodu ośrodka przy logowaniu.
  static OskAdminSchoolProfile buildSchoolProfileForCode(String rawCode) {
    final String code = rawCode.trim().toUpperCase();
    if (code == defaultDemoSchoolCode) {
      return OskAdminState.initial().school;
    }
    return OskAdminSchoolProfile(
      schoolCode: code,
      schoolName: 'Ośrodek Szkolenia Kierowców ($code)',
      registryNumber: '0048${code.hashCode.abs() % 90000 + 10000}P',
      city: 'Polska',
      address: 'ul. Szkoleniowa 12, Centrum OSK',
      leadInstructorName: 'Instruktor Prowadzący',
      wordCenterName: 'WORD Regionalny',
      accentColorHex: 0xFF2563EB,
      availableVouchersCount: 14,
      totalVouchersPool: 30,
    );
  }

  /// Generuje komplet 25 realistycznych polskich i zagranicznych kursantów
  /// do trybu „1-Click Live Demo (25 Kursantów)” na spotkania sprzedażowe B2B.
  static List<OskAdminStudentRecord> buildLiveDemo25Students() {
    final DateTime now = DateTime(2026, 11, 22);
    return <OskAdminStudentRecord>[
      // 1-8: Gotowi do wejścia do auta (Teoria zdana >= 68/74)
      OskAdminStudentRecord(
        id: 'STU-001',
        fullName: 'Zuzanna Kowalczyk',
        pkkNumber: '0261104892103456712',
        phone: '+48 501 240 811',
        email: 'zuzanna.kowalczyk@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 72,
        internalExamAttempts: 1,
        lastActivityDaysAgo: 0,
        firstDriveTomorrow: true,
        weakestTopic: 'Brak krytycznych luk (97%)',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 24)),
      ),
      OskAdminStudentRecord(
        id: 'STU-002',
        fullName: 'Jakub Zieliński',
        pkkNumber: '0261105112398451204',
        phone: '+48 602 391 120',
        email: 'jakub.zielinski@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 74,
        internalExamAttempts: 1,
        lastActivityDaysAgo: 1,
        firstDriveTomorrow: true,
        weakestTopic: 'Brak krytycznych luk (100%)',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 28)),
      ),
      OskAdminStudentRecord(
        id: 'STU-003',
        fullName: 'Olena Kovalenko',
        pkkNumber: '0261107823401192834',
        phone: '+48 730 412 904',
        email: 'olena.kovalenko@example.com',
        languageCode: 'UA',
        category: 'B',
        groupName: 'B-2026/11 UA/EN',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 70,
        internalExamAttempts: 2,
        lastActivityDaysAgo: 1,
        firstDriveTomorrow: true,
        weakestTopic: 'Skrzyżowania z tramwajem (A-21)',
        assignedInstructor: 'Anna Nowak',
        enrolledAt: now.subtract(const Duration(days: 31)),
      ),
      OskAdminStudentRecord(
        id: 'STU-004',
        fullName: 'Michał Wiśniewski',
        pkkNumber: '0261106234918273645',
        phone: '+48 512 889 441',
        email: 'michal.wisniewski@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Weekendowa',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 71,
        internalExamAttempts: 1,
        lastActivityDaysAgo: 2,
        firstDriveTomorrow: false,
        weakestTopic: 'Znak B-36 vs B-35 (zakaz zatrzymywania)',
        assignedInstructor: 'Tomasz Mazur',
        enrolledAt: now.subtract(const Duration(days: 26)),
      ),
      OskAdminStudentRecord(
        id: 'STU-005',
        fullName: 'Karolina Szymańska',
        pkkNumber: '0261103948571239401',
        phone: '+48 698 114 233',
        email: 'karolina.szymanska@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 69,
        internalExamAttempts: 1,
        lastActivityDaysAgo: 1,
        firstDriveTomorrow: true,
        weakestTopic: 'Pierwsza pomoc RKO 30:2',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 29)),
      ),
      OskAdminStudentRecord(
        id: 'STU-006',
        fullName: 'Liam O\'Connor',
        pkkNumber: '0261109912348765120',
        phone: '+48 534 700 912',
        email: 'liam.oconnor@example.com',
        languageCode: 'EN',
        category: 'B',
        groupName: 'B-2026/11 UA/EN',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 72,
        internalExamAttempts: 1,
        lastActivityDaysAgo: 0,
        firstDriveTomorrow: false,
        weakestTopic: 'Łamane pierwszeństwo T-6a / T-6c',
        assignedInstructor: 'Anna Nowak',
        enrolledAt: now.subtract(const Duration(days: 22)),
      ),
      OskAdminStudentRecord(
        id: 'STU-007',
        fullName: 'Natalia Kamińska',
        pkkNumber: '0261104455667788991',
        phone: '+48 609 321 776',
        email: 'natalia.kaminska@example.pl',
        languageCode: 'PL',
        category: 'A',
        groupName: 'A/B-2026/11 Weekendowa',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 73,
        internalExamAttempts: 1,
        lastActivityDaysAgo: 2,
        firstDriveTomorrow: false,
        weakestTopic: 'Prędkość na drodze ekspresowej 2-jezdniowej',
        assignedInstructor: 'Tomasz Mazur',
        enrolledAt: now.subtract(const Duration(days: 25)),
      ),
      OskAdminStudentRecord(
        id: 'STU-008',
        fullName: 'Piotr Lewandowski',
        pkkNumber: '0261101122334455667',
        phone: '+48 505 883 210',
        email: 'piotr.lewandowski@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Weekendowa',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 68,
        internalExamAttempts: 2,
        lastActivityDaysAgo: 1,
        firstDriveTomorrow: true,
        weakestTopic: 'Wyprzedzanie na przejściu dla pieszych',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 33)),
      ),

      // 9-18: W trakcie modułów e-learningu (aktywni <= 7 dni)
      OskAdminStudentRecord(
        id: 'STU-009',
        fullName: 'Wiktoria Dąbrowska',
        pkkNumber: '0261108765432109876',
        phone: '+48 504 219 034',
        email: 'wiktoria.dabrowska@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 7,
        studyHoursCompleted: 14.5,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 1,
        weakestTopic: 'Moduł 7: Piesi, rowerzyści i UTO',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 14)),
      ),
      OskAdminStudentRecord(
        id: 'STU-010',
        fullName: 'Dmytro Shevchenko',
        pkkNumber: '0261105544332211009',
        phone: '+48 791 334 822',
        email: 'dmytro.shevchenko@example.com',
        languageCode: 'UA',
        category: 'B',
        groupName: 'B-2026/11 UA/EN',
        completedModules: 7,
        studyHoursCompleted: 15.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 2,
        weakestTopic: 'Moduł 7: Strefa zamieszkania D-40 (20 km/h)',
        assignedInstructor: 'Anna Nowak',
        enrolledAt: now.subtract(const Duration(days: 16)),
      ),
      OskAdminStudentRecord(
        id: 'STU-011',
        fullName: 'Aleksander Wójcik',
        pkkNumber: '0261102233445566778',
        phone: '+48 661 908 112',
        email: 'aleksander.wojcik@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Weekendowa',
        completedModules: 11,
        studyHoursCompleted: 22.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 0,
        weakestTopic: 'Moduł 11: Trudne warunki i aquaplaning',
        assignedInstructor: 'Tomasz Mazur',
        enrolledAt: now.subtract(const Duration(days: 18)),
      ),
      OskAdminStudentRecord(
        id: 'STU-012',
        fullName: 'Maja Kozłowska',
        pkkNumber: '0261103344556677889',
        phone: '+48 509 772 341',
        email: 'maja.kozlowska@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 13,
        studyHoursCompleted: 26.5,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 1,
        weakestTopic: 'Moduł 13: Pierwsza pomoc i RKO',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 19)),
      ),
      OskAdminStudentRecord(
        id: 'STU-013',
        fullName: 'Lukas Weber',
        pkkNumber: '0261106677889900112',
        phone: '+48 722 501 669',
        email: 'lukas.weber@example.de',
        languageCode: 'DE',
        category: 'B',
        groupName: 'B-2026/11 UA/EN',
        completedModules: 9,
        studyHoursCompleted: 18.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 3,
        weakestTopic: 'Moduł 9: Przejazdy kolejowe G-1a..G-4',
        assignedInstructor: 'Anna Nowak',
        enrolledAt: now.subtract(const Duration(days: 15)),
      ),
      OskAdminStudentRecord(
        id: 'STU-014',
        fullName: 'Szymon Jankowski',
        pkkNumber: '0261107788990011223',
        phone: '+48 600 412 885',
        email: 'szymon.jankowski@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Weekendowa',
        completedModules: 5,
        studyHoursCompleted: 10.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 2,
        weakestTopic: 'Moduł 5: Limity prędkości i hamowanie',
        assignedInstructor: 'Tomasz Mazur',
        enrolledAt: now.subtract(const Duration(days: 10)),
      ),
      OskAdminStudentRecord(
        id: 'STU-015',
        fullName: 'Iryna Bondarenko',
        pkkNumber: '0261108899001122334',
        phone: '+48 531 992 401',
        email: 'iryna.bondarenko@example.com',
        languageCode: 'UA',
        category: 'B',
        groupName: 'B-2026/11 UA/EN',
        completedModules: 12,
        studyHoursCompleted: 24.5,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 1,
        weakestTopic: 'Moduł 12: Pod maską i światła kontrolne',
        assignedInstructor: 'Anna Nowak',
        enrolledAt: now.subtract(const Duration(days: 20)),
      ),
      OskAdminStudentRecord(
        id: 'STU-016',
        fullName: 'Bartosz Mazurek',
        pkkNumber: '0261109900112233445',
        phone: '+48 518 654 320',
        email: 'bartosz.mazurek@example.pl',
        languageCode: 'PL',
        category: 'C',
        groupName: 'C-2026/11 Zawodowa',
        completedModules: 8,
        studyHoursCompleted: 16.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 4,
        weakestTopic: 'Znaki tonażowe B-18 i B-5',
        assignedInstructor: 'Tomasz Mazur',
        enrolledAt: now.subtract(const Duration(days: 17)),
      ),
      OskAdminStudentRecord(
        id: 'STU-017',
        fullName: 'Alicja Pawlak',
        pkkNumber: '0261101029384756102',
        phone: '+48 692 140 558',
        email: 'alicja.pawlak@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 4,
        studyHoursCompleted: 8.5,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 1,
        weakestTopic: 'Moduł 4: Sygnalizacja S-1 vs S-2 strzałka',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 8)),
      ),
      OskAdminStudentRecord(
        id: 'STU-018',
        fullName: 'Kacper Michalski',
        pkkNumber: '0261105647382910456',
        phone: '+48 507 331 990',
        email: 'kacper.michalski@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Weekendowa',
        completedModules: 14,
        studyHoursCompleted: 28.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 2,
        weakestTopic: 'Moduł 14: Eco-Driving i systemy ADAS',
        assignedInstructor: 'Tomasz Mazur',
        enrolledAt: now.subtract(const Duration(days: 21)),
      ),

      // 19-25: Wymagają interwencji (brak aktywności >7 dni lub oblany egzamin wewnętrzny < 68)
      OskAdminStudentRecord(
        id: 'STU-019',
        fullName: 'Mateusz Grabowski',
        pkkNumber: '0261107483920192837',
        phone: '+48 503 811 249',
        email: 'mateusz.grabowski@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 6,
        studyHoursCompleted: 12.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 9,
        weakestTopic: 'Brak aktywności od 9 dni (Moduł 6)',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 23)),
      ),
      OskAdminStudentRecord(
        id: 'STU-020',
        fullName: 'Julia Król',
        pkkNumber: '0261108392019283746',
        phone: '+48 665 440 128',
        email: 'julia.krol@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Weekendowa',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 63,
        internalExamAttempts: 2,
        lastActivityDaysAgo: 3,
        weakestTopic: 'Oblany egzamin wewn. (63/74) – pierwszeństwo',
        assignedInstructor: 'Tomasz Mazur',
        enrolledAt: now.subtract(const Duration(days: 35)),
      ),
      OskAdminStudentRecord(
        id: 'STU-021',
        fullName: 'Taras Melnyk',
        pkkNumber: '0261109201928374655',
        phone: '+48 789 223 114',
        email: 'taras.melnyk@example.com',
        languageCode: 'UA',
        category: 'B',
        groupName: 'B-2026/11 UA/EN',
        completedModules: 7,
        studyHoursCompleted: 13.5,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 11,
        weakestTopic: 'Brak aktywności od 11 dni (Moduł 7)',
        assignedInstructor: 'Anna Nowak',
        enrolledAt: now.subtract(const Duration(days: 27)),
      ),
      OskAdminStudentRecord(
        id: 'STU-022',
        fullName: 'Patryk Wieczorek',
        pkkNumber: '0261101928374655443',
        phone: '+48 511 904 332',
        email: 'patryk.wieczorek@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 65,
        internalExamAttempts: 1,
        lastActivityDaysAgo: 4,
        weakestTopic: 'Oblany egzamin wewn. (65/74) – znaki B-36/T-25',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 30)),
      ),
      OskAdminStudentRecord(
        id: 'STU-023',
        fullName: 'Emilia Piotrowska',
        pkkNumber: '0261102837465544332',
        phone: '+48 604 517 899',
        email: 'emilia.piotrowska@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Weekendowa',
        completedModules: 3,
        studyHoursCompleted: 6.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 14,
        weakestTopic: 'Brak aktywności od 14 dni (Moduł 3)',
        assignedInstructor: 'Tomasz Mazur',
        enrolledAt: now.subtract(const Duration(days: 29)),
      ),
      OskAdminStudentRecord(
        id: 'STU-024',
        fullName: 'Elena Popescu',
        pkkNumber: '0261103746554433221',
        phone: '+48 733 610 205',
        email: 'elena.popescu@example.com',
        languageCode: 'EN',
        category: 'B',
        groupName: 'B-2026/11 UA/EN',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 61,
        internalExamAttempts: 2,
        lastActivityDaysAgo: 8,
        weakestTopic: 'Oblany egzamin wewn. (61/74) + 8 dni przerwy',
        assignedInstructor: 'Anna Nowak',
        enrolledAt: now.subtract(const Duration(days: 38)),
      ),
      OskAdminStudentRecord(
        id: 'STU-025',
        fullName: 'Dawid Krawczyk',
        pkkNumber: '0261104655443322110',
        phone: '+48 515 778 640',
        email: 'dawid.krawczyk@example.pl',
        languageCode: 'PL',
        category: 'B',
        groupName: 'B-2026/11 Dzienna',
        completedModules: 7,
        studyHoursCompleted: 14.0,
        internalExamScore: null,
        internalExamAttempts: 0,
        lastActivityDaysAgo: 10,
        weakestTopic: 'Utknął na Module 7 (10 dni bez logowania)',
        assignedInstructor: 'Marek Kowalczyk',
        enrolledAt: now.subtract(const Duration(days: 26)),
      ),
    ];
  }

  /// Normalizuje skrót szkoły do 2..8 znaków alfanumerycznych dla kodów OSK.
  static String normalizeSchoolShortCode(String schoolCode) {
    final String clean = schoolCode
        .toUpperCase()
        .replaceAll(RegExp(r'^OSK-'), '')
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (clean.length >= 3) {
      return clean.substring(0, clean.length > 6 ? 6 : clean.length);
    }
    return clean.padRight(3, 'X');
  }

  /// Tworzy początkowy zestaw przykładowych kodów dla nowo zalogowanej szkoły.
  static List<String> buildDefaultVoucherCodes(String schoolCode) {
    return buildDefaultVoucherRecords(schoolCode)
        .map((OskAdminVoucherRecord e) => e.code)
        .toList(growable: false);
  }

  /// Tworzy początkową bazę rekordów kodów (wolne, aktywne, wygasłe) szkoły OSK.
  static List<OskAdminVoucherRecord> buildDefaultVoucherRecords(
    String schoolCode, {
    List<OskAdminStudentRecord> students = const <OskAdminStudentRecord>[],
  }) {
    final String schoolShort = normalizeSchoolShortCode(schoolCode);
    final DateTime now = DateTime(2026, 11, 22, 10, 0);
    final List<OskAdminVoucherRecord> records = <OskAdminVoucherRecord>[
      OskAdminVoucherRecord(
        code: OskVoucherService.generateBatchVoucherCode(
          schoolId: schoolShort,
          sequenceIndex: 1,
          category: LicenseCategory.b,
          durationDays: 90,
          salt: 202601,
        ),
        category: 'B',
        durationDays: 90,
        groupName: 'B-2026/11 Dzienna',
        status: OskAdminVoucherStatus.free,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      OskAdminVoucherRecord(
        code: OskVoucherService.generateBatchVoucherCode(
          schoolId: schoolShort,
          sequenceIndex: 2,
          category: LicenseCategory.b,
          durationDays: 180,
          salt: 202602,
        ),
        category: 'B',
        durationDays: 180,
        groupName: 'B-2026/11 Weekendowa',
        status: OskAdminVoucherStatus.free,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      OskAdminVoucherRecord(
        code: OskVoucherService.generateBatchVoucherCode(
          schoolId: schoolShort,
          sequenceIndex: 3,
          category: LicenseCategory.a,
          durationDays: 365,
          salt: 202603,
        ),
        category: 'A',
        durationDays: 365,
        groupName: 'A/B-2026/11 Weekendowa',
        status: OskAdminVoucherStatus.free,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];

    // Aktywne kody przypisane do kursantów
    for (int i = 0; i < students.length && i < 4; i++) {
      final OskAdminStudentRecord s = students[i];
      final LicenseCategory cat = LicenseCategory.values.firstWhere(
        (LicenseCategory c) => c.code == s.category.toUpperCase(),
        orElse: () => LicenseCategory.b,
      );
      records.add(
        OskAdminVoucherRecord(
          code: OskVoucherService.generateBatchVoucherCode(
            schoolId: schoolShort,
            sequenceIndex: 10 + i,
            category: cat,
            durationDays: 180,
            salt: 202610 + i,
          ),
          category: cat.code,
          durationDays: 180,
          groupName: s.groupName,
          status: OskAdminVoucherStatus.active,
          createdAt: s.enrolledAt.subtract(const Duration(days: 1)),
          activatedAt: s.enrolledAt,
          expiresAt: s.enrolledAt.add(const Duration(days: 180)),
          assignedStudentName: s.fullName,
          assignedStudentPkk: s.pkkNumber,
        ),
      );
    }

    // Wygasły kod archiwalny
    records.add(
      OskAdminVoucherRecord(
        code: OskVoucherService.generateBatchVoucherCode(
          schoolId: schoolShort,
          sequenceIndex: 99,
          category: LicenseCategory.b,
          durationDays: 90,
          salt: 202599,
        ),
        category: 'B',
        durationDays: 90,
        groupName: 'B-2026/05 Wiosenna',
        status: OskAdminVoucherStatus.expired,
        createdAt: now.subtract(const Duration(days: 140)),
        activatedAt: now.subtract(const Duration(days: 138)),
        expiresAt: now.subtract(const Duration(days: 48)),
        assignedStudentName: 'Kamil Mazurek (Archiwum)',
      ),
    );

    return records;
  }

  /// Tworzy domyślny dzienny i tygodniowy grafik instruktorów OSK z przypisanymi jazdami i uwagami AI.
  static List<OskInstructorScheduleSlot> buildDefaultScheduleSlots(
    List<OskAdminStudentRecord> students, {
    DateTime? referenceDate,
  }) {
    final DateTime base = referenceDate ?? DateTime.now();
    final DateTime today = DateTime(base.year, base.month, base.day);
    const List<OskDrivingInstructorVehicle> instructors =
        OskDrivingScheduleBookingService.defaultInstructors;
    final List<OskInstructorScheduleSlot> slots = <OskInstructorScheduleSlot>[];

    final List<OskAdminStudentRecord> pool = students.isNotEmpty
        ? students
        : buildLiveDemo25Students().take(8).toList(growable: false);

    const List<String> aiNotes = <String>[
      'Uwaga na tej jeździe: kursant miał błędy na rondach i strzałce S-2',
      'Uwaga AI: zwróć uwagę na pierwszeństwo pieszych na przejściu D-6 oraz hamowanie silnikiem',
      'Uwaga AI: powtórzyć parkowanie równoległe tyłem oraz zmianę pasa ruchu na skrzyżowaniu',
      'Uwaga AI: kursant ma 69/74 pkt z egzaminu wewnętrznego — warto przećwiczyć trasę WORD',
    ];

    int slotCounter = 1;
    // Dzisiejszy dzień: dla każdego z 4 instruktorów generujemy po 3 bloki (część zarezerwowana, część wolna)
    for (int i = 0; i < instructors.length; i++) {
      final OskDrivingInstructorVehicle inst = instructors[i];
      final List<OskBookingTimeWindow> dayWindows = <OskBookingTimeWindow>[
        OskBookingTimeWindow.slot08_10,
        OskBookingTimeWindow.slot10_12,
        OskBookingTimeWindow.slot14_16,
      ];
      for (int w = 0; w < dayWindows.length; w++) {
        final OskBookingTimeWindow window = dayWindows[w];
        final bool isBooked = w < 2;
        final OskAdminStudentRecord? student = isBooked
            ? pool[(i * 2 + w) % pool.length]
            : null;
        final String note = isBooked
            ? (w == 0 && i == 0
                ? aiNotes.first
                : 'Uwaga na tej jeździe: ${student!.weakestTopic} — ${aiNotes[(i + w) % aiNotes.length]}')
            : '';

        slots.add(
          OskInstructorScheduleSlot(
            id: 'slot_${slotCounter++}',
            instructorId: inst.id,
            instructorName: inst.instructorName,
            vehicleModel: inst.carModel,
            plateNumber: inst.plateNumber,
            date: today,
            window: window,
            status: isBooked
                ? OskInstructorSlotStatus.booked
                : OskInstructorSlotStatus.free,
            studentId: student?.id,
            studentName: student?.fullName,
            studentPhone: student?.phone,
            aiDiagnosticNote: isBooked ? note : null,
          ),
        );
      }
    }

    // Jutro i pojutrze: po 2 bloki dla pierwszych 2 instruktorów
    for (int dayOffset = 1; dayOffset <= 2; dayOffset++) {
      final DateTime date = today.add(Duration(days: dayOffset));
      for (int i = 0; i < 2 && i < instructors.length; i++) {
        final OskDrivingInstructorVehicle inst = instructors[i];
        final OskAdminStudentRecord student =
            pool[(dayOffset * 3 + i) % pool.length];
        slots.add(
          OskInstructorScheduleSlot(
            id: 'slot_${slotCounter++}',
            instructorId: inst.id,
            instructorName: inst.instructorName,
            vehicleModel: inst.carModel,
            plateNumber: inst.plateNumber,
            date: date,
            window: OskBookingTimeWindow.slot10_12,
            status: OskInstructorSlotStatus.booked,
            studentId: student.id,
            studentName: student.fullName,
            studentPhone: student.phone,
            aiDiagnosticNote:
                'Uwaga na tej jeździe: ${student.weakestTopic} (${student.internalExamResultLabel})',
          ),
        );
        slots.add(
          OskInstructorScheduleSlot(
            id: 'slot_${slotCounter++}',
            instructorId: inst.id,
            instructorName: inst.instructorName,
            vehicleModel: inst.carModel,
            plateNumber: inst.plateNumber,
            date: date,
            window: OskBookingTimeWindow.slot16_18,
            status: OskInstructorSlotStatus.free,
          ),
        );
      }
    }

    return slots;
  }
}

/// Kontroler autoryzacji i stanu Panelu Administracyjnego OSK.
class OskInstructorAuthController extends Notifier<OskAdminState> {
  int _voucherSequence = 100;

  @override
  OskAdminState build() => OskAdminState.initial();

  /// Loguje właściciela lub instruktora za pomocą kodu ośrodka i PIN-u/hasła.
  bool loginWithCredentials({
    required String schoolCode,
    required String pinOrPassword,
  }) {
    final String? validationError = OskAdminStateService.validateLogin(
      schoolCode: schoolCode,
      pinOrPassword: pinOrPassword,
    );
    if (validationError != null) {
      state = state.copyWith(
        authError: validationError,
        isAuthenticated: false,
      );
      return false;
    }

    final OskAdminSchoolProfile school =
        OskAdminStateService.buildSchoolProfileForCode(schoolCode);
    final List<OskAdminStudentRecord> demoRoster =
        OskAdminStateService.buildLiveDemo25Students()
            .take(8)
            .toList(growable: false);

    final List<OskAdminVoucherRecord> defaultVouchers =
        OskAdminStateService.buildDefaultVoucherRecords(
      school.schoolCode,
      students: demoRoster,
    );
    final List<OskInstructorScheduleSlot> defaultSchedule =
        OskAdminStateService.buildDefaultScheduleSlots(demoRoster);

    state = state.copyWith(
      isAuthenticated: true,
      isDemoMode: false,
      school: school,
      students: demoRoster,
      generatedVoucherCodes: defaultVouchers
          .map((OskAdminVoucherRecord v) => v.code)
          .toList(growable: false),
      voucherRecords: defaultVouchers,
      scheduleSlots: defaultSchedule,
      activeTab: OskAdminTab.students,
      clearAuthError: true,
      clearStatusFilter: true,
      statusFeedback: 'Zalogowano do panelu ${school.schoolName}.',
    );
    return true;
  }

  /// Jednym kliknięciem uruchamia tryb Live Demo z 25 realistycznymi kursantami.
  void launchOneClickLiveDemo() {
    final OskAdminSchoolProfile demoSchool = OskAdminState.initial().school;
    final List<OskAdminStudentRecord> demoStudents =
        OskAdminStateService.buildLiveDemo25Students();
    final List<OskAdminVoucherRecord> demoVouchers =
        OskAdminStateService.buildDefaultVoucherRecords(
      demoSchool.schoolCode,
      students: demoStudents,
    );
    final List<OskInstructorScheduleSlot> demoSchedule =
        OskAdminStateService.buildDefaultScheduleSlots(demoStudents);
    state = state.copyWith(
      isAuthenticated: true,
      isDemoMode: true,
      school: demoSchool,
      students: demoStudents,
      generatedVoucherCodes: demoVouchers
          .map((OskAdminVoucherRecord v) => v.code)
          .toList(growable: false),
      voucherRecords: demoVouchers,
      scheduleSlots: demoSchedule,
      activeTab: OskAdminTab.students,
      clearAuthError: true,
      clearStatusFilter: true,
      searchQuery: '',
      statusFeedback:
          'Uruchomiono Tryb Prezentacji Na Żywo: załadowano 25 kursantów.',
    );
  }

  /// Wylogowuje instruktora z Panelu OSK.
  void logout() {
    state = OskAdminState.initial();
  }

  /// Podpina listę oddziałów właściciela OSK do Panelu Administracyjnego.
  void bindMultiTenantBranches({
    required List<OskAdminBranchOption> branches,
    required String activeBranchId,
  }) {
    state = state.copyWith(
      availableBranches: List<OskAdminBranchOption>.unmodifiable(branches),
      activeBranchId: activeBranchId,
    );
  }

  /// Natychmiastowo ładuje dane wyizolowanego oddziału po przełączeniu w Panelu OSK.
  void applyTenantBranchData({
    required String branchId,
    required OskAdminSchoolProfile school,
    required List<OskAdminStudentRecord> students,
    required List<OskAdminVoucherRecord> voucherRecords,
    required List<OskInstructorScheduleSlot> scheduleSlots,
  }) {
    state = state.copyWith(
      isAuthenticated: true,
      activeBranchId: branchId,
      school: school,
      students: List<OskAdminStudentRecord>.unmodifiable(students),
      voucherRecords: List<OskAdminVoucherRecord>.unmodifiable(voucherRecords),
      generatedVoucherCodes: voucherRecords
          .map((OskAdminVoucherRecord v) => v.code)
          .toList(growable: false),
      scheduleSlots: List<OskInstructorScheduleSlot>.unmodifiable(scheduleSlots),
      clearStatusFilter: true,
      searchQuery: '',
      statusFeedback: 'Przełączono oddział na: ${school.schoolName} (${school.city}).',
    );
  }

  /// Zmienia aktywną zakładkę roboczą Panelu OSK.
  void selectTab(OskAdminTab tab) {
    state = state.copyWith(activeTab: tab);
  }

  /// Filtruje listę kursantów po statusie (np. po kliknięciu w kartę KPI).
  void toggleStatusFilter(OskStudentStatus? filter) {
    if (filter == null) {
      state = state.copyWith(
        clearStatusFilter: true,
        activeTab: OskAdminTab.students,
      );
      return;
    }
    final bool sameFilter = state.statusFilter == filter;
    state = state.copyWith(
      statusFilter: sameFilter ? null : filter,
      clearStatusFilter: sameFilter,
      activeTab: OskAdminTab.students,
    );
  }

  /// Aktualizuje frazę wyszukiwania na liście kursantów.
  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  /// Ręcznie dodaje nowego kursanta z biura OSK i przypisuje mu kod dostępu.
  OskAdminStudentRecord addStudent({
    required String fullName,
    required String pkkNumber,
    String category = 'B',
    String languageCode = 'PL',
    String groupName = 'B-2026/11 Dzienna',
    String phone = '',
    String email = '',
    String? assignedInstructor,
    String? customAccessCode,
  }) {
    final String cleanName = fullName.trim();
    final String cleanPkk = pkkNumber.trim();
    final String cleanCat = category.trim().toUpperCase();
    final String cleanLang = languageCode.trim().toUpperCase();
    final String cleanGroup = groupName.trim().isEmpty
        ? '$cleanCat-2026/11 Dzienna'
        : groupName.trim();

    _voucherSequence++;
    final String prefix = state.school.schoolCode
        .replaceAll(RegExp(r'[^A-Z0-9]'), '')
        .padRight(3, 'X')
        .substring(0, 3);
    final String suffix =
        (_voucherSequence * 7919).toRadixString(36).toUpperCase().padLeft(4, '0');
    final String assignedCode =
        (customAccessCode != null && customAccessCode.trim().isNotEmpty)
            ? customAccessCode.trim().toUpperCase()
            : 'OSK-$prefix-${cleanCat}30-${suffix.substring(0, 4)}';

    final int nextSeq = state.students.length + 1;
    final OskAdminStudentRecord created = OskAdminStudentRecord(
      id: 'STU-${nextSeq.toString().padLeft(3, '0')}-$_voucherSequence',
      fullName: cleanName,
      pkkNumber: cleanPkk,
      phone: phone.trim().isEmpty ? '+48 500 000 000' : phone.trim(),
      email: email.trim().isEmpty
          ? '${cleanName.toLowerCase().replaceAll(' ', '.')}@kursant.osk.pl'
          : email.trim(),
      languageCode: cleanLang,
      category: cleanCat,
      groupName: cleanGroup,
      completedModules: 0,
      studyHoursCompleted: 0.0,
      internalExamScore: null,
      internalExamAttempts: 0,
      lastActivityDaysAgo: 0,
      weakestTopic: 'Nowy kursant – Moduł 1 (Start)',
      assignedInstructor: (assignedInstructor != null &&
              assignedInstructor.trim().isNotEmpty)
          ? assignedInstructor.trim()
          : state.school.leadInstructorName,
      enrolledAt: DateTime.now(),
      accessCode: assignedCode,
      topTrapsMastered: 0,
    );

    final int updatedAvailable = state.school.availableVouchersCount > 0
        ? state.school.availableVouchersCount - 1
        : 0;

    state = state.copyWith(
      students: <OskAdminStudentRecord>[created, ...state.students],
      generatedVoucherCodes: <String>[
        assignedCode,
        ...state.generatedVoucherCodes,
      ],
      school: state.school.copyWith(
        availableVouchersCount: updatedAvailable,
      ),
      statusFeedback:
          'Dodano kursanta $cleanName (PKK: $cleanPkk) i przypisano kod $assignedCode.',
    );
    return created;
  }

  /// Wysyła zadanie powtórkowe do wskazanego kursanta.
  void sendTaskToStudent({
    required OskAdminStudentRecord student,
    required String taskDescription,
  }) {
    final String cleanTask = taskDescription.trim();
    state = state.copyWith(
      statusFeedback: 'Wysłano zadanie do ${student.fullName}: $cleanTask',
    );
  }

  /// Odblokowuje egzamin wewnętrzny dla kursanta w trybie stacjonarnym lub eksternistycznym.
  void unlockInternalExamForStudent({
    required OskAdminStudentRecord student,
    required String mode,
  }) {
    final String cleanMode = mode.trim().isEmpty ? 'stacjonarny' : mode.trim();
    final List<OskAdminStudentRecord> updated = state.students
        .map(
          (OskAdminStudentRecord item) => item.id == student.id
              ? item.copyWith(
                  internalExamUnlocked: true,
                  internalExamMode: cleanMode,
                )
              : item,
        )
        .toList(growable: false);
    state = state.copyWith(
      students: updated,
      statusFeedback:
          'Odblokowano Egzamin Wewnętrzny dla ${student.fullName} (tryb: $cleanMode).',
    );
  }

  /// Zatwierdza dopuszczenie kursanta do jazd praktycznych przez instruktora OSK.
  void approveStudentForPracticalDrives({
    required OskAdminStudentRecord student,
  }) {
    final List<OskAdminStudentRecord> updated = state.students
        .map(
          (OskAdminStudentRecord item) => item.id == student.id
              ? item.copyWith(
                  practicalDrivesApproved: true,
                  firstDriveTomorrow: true,
                )
              : item,
        )
        .toList(growable: false);
    state = state.copyWith(
      students: updated,
      statusFeedback:
          'Zatwierdzono dopuszczenie do jazd praktycznych dla ${student.fullName}.',
    );
  }

  /// Generuje paczkę nowych, unikalnych i podpisanych kryptograficznie kodów dostępu OSK.
  List<OskAdminVoucherRecord> generateStudentVouchers({
    int count = 5,
    String category = 'B',
    int durationDays = 90,
    String? groupName,
  }) {
    final int safeCount = count.clamp(1, 100);
    final String schoolShort =
        OskAdminStateService.normalizeSchoolShortCode(state.school.schoolCode);
    final LicenseCategory licenseCategory = LicenseCategory.values.firstWhere(
      (LicenseCategory c) => c.code == category.trim().toUpperCase(),
      orElse: () => LicenseCategory.b,
    );
    final int safeDuration =
        OskVoucherService.supportedDurations.contains(durationDays)
            ? durationDays
            : 90;
    final String? cleanGroup =
        (groupName == null || groupName.trim().isEmpty) ? null : groupName.trim();
    final DateTime now = DateTime.now();

    final List<OskAdminVoucherRecord> createdRecords = <OskAdminVoucherRecord>[];
    final Set<String> existingCodes = state.voucherRecords
        .map((OskAdminVoucherRecord r) => r.code)
        .toSet()
      ..addAll(state.generatedVoucherCodes);

    for (int i = 0; i < safeCount; i++) {
      String code;
      do {
        _voucherSequence++;
        code = OskVoucherService.generateBatchVoucherCode(
          schoolId: schoolShort,
          sequenceIndex: _voucherSequence,
          category: licenseCategory,
          durationDays: safeDuration,
        );
      } while (existingCodes.contains(code));
      existingCodes.add(code);

      createdRecords.add(
        OskAdminVoucherRecord(
          code: code,
          category: licenseCategory.code,
          durationDays: safeDuration,
          groupName: cleanGroup,
          status: OskAdminVoucherStatus.free,
          createdAt: now,
        ),
      );
    }

    final List<String> createdCodes = createdRecords
        .map((OskAdminVoucherRecord r) => r.code)
        .toList(growable: false);

    state = state.copyWith(
      generatedVoucherCodes: <String>[
        ...createdCodes,
        ...state.generatedVoucherCodes,
      ],
      voucherRecords: <OskAdminVoucherRecord>[
        ...createdRecords,
        ...state.voucherRecords,
      ],
      school: state.school.copyWith(
        availableVouchersCount: state.school.availableVouchersCount + safeCount,
        totalVouchersPool: state.school.totalVouchersPool + safeCount,
      ),
      activeTab: OskAdminTab.vouchers,
      statusFeedback:
          'Wygenerowano $safeCount nowych kodów PRO (Kat. ${licenseCategory.code}, $safeDuration dni${cleanGroup != null ? ', grupa: $cleanGroup' : ''}).',
    );
    return createdRecords;
  }

  /// Przygotowuje zbiorczy raport ewidencji zajęć dla Starostwa.
  String exportStarostwoReport() {
    final OskAdminKpiSummary kpi = state.kpi;
    final String summary =
        'Raport Starostwa (${state.school.registryNumber}): '
        '${kpi.totalActiveStudents} kursantów, '
        '${kpi.readyForCarCount} dopuszczonych do jazd (egzamin wewn. zaliczony).';
    state = state.copyWith(
      activeTab: OskAdminTab.documents,
      statusFeedback: summary,
    );
    return summary;
  }

  /// Aktualizuje ustawienia brandingu White-Label szkoły w stanie panelu.
  void updateSchoolBranding({
    required String schoolName,
    required String registryNumber,
    required String city,
    required String leadInstructorName,
    required int accentColorHex,
  }) {
    state = state.copyWith(
      school: state.school.copyWith(
        schoolName: schoolName.trim().isEmpty
            ? state.school.schoolName
            : schoolName.trim(),
        registryNumber: registryNumber.trim().isEmpty
            ? state.school.registryNumber
            : registryNumber.trim(),
        city: city.trim().isEmpty ? state.school.city : city.trim(),
        leadInstructorName: leadInstructorName.trim().isEmpty
            ? state.school.leadInstructorName
            : leadInstructorName.trim(),
        accentColorHex: accentColorHex,
      ),
      statusFeedback: 'Zapisano ustawienia brandingu White-Label szkoły.',
    );
  }

  /// Jednym kliknięciem wystawia wolne 2-godzinne terminy jazd na cały bieżący tydzień
  /// (Pon–Pt lub kolejne 5 dni roboczych) dla wybranego instruktora lub wszystkich instruktorów.
  int publishWeeklyFreeSlots({
    String? instructorId,
    DateTime? weekStart,
  }) {
    final DateTime now = DateTime.now();
    final DateTime baseDay = weekStart != null
        ? DateTime(weekStart.year, weekStart.month, weekStart.day)
        : DateTime(now.year, now.month, now.day);

    final List<OskDrivingInstructorVehicle> targets = instructorId == null
        ? OskDrivingScheduleBookingService.defaultInstructors
        : OskDrivingScheduleBookingService.defaultInstructors
            .where((OskDrivingInstructorVehicle i) => i.id == instructorId)
            .toList(growable: false);

    final Set<String> existingKeys = state.scheduleSlots
        .map((OskInstructorScheduleSlot s) => s.uniqueSlotKey)
        .toSet();
    final List<OskInstructorScheduleSlot> created =
        <OskInstructorScheduleSlot>[];

    int seq = state.scheduleSlots.length + 1;
    for (int dayOffset = 0; dayOffset < 5; dayOffset++) {
      final DateTime date = baseDay.add(Duration(days: dayOffset));
      for (final OskDrivingInstructorVehicle inst in targets) {
        for (final OskBookingTimeWindow window in OskBookingTimeWindow.values) {
          final String dateKey =
              '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          final String uniqueKey = '${inst.id}_${dateKey}_${window.id}';
          if (existingKeys.contains(uniqueKey)) {
            continue;
          }
          existingKeys.add(uniqueKey);
          created.add(
            OskInstructorScheduleSlot(
              id: 'slot_pub_${seq++}_${inst.id}',
              instructorId: inst.id,
              instructorName: inst.instructorName,
              vehicleModel: inst.carModel,
              plateNumber: inst.plateNumber,
              date: date,
              window: window,
              status: OskInstructorSlotStatus.free,
            ),
          );
        }
      }
    }

    if (created.isEmpty) {
      state = state.copyWith(
        statusFeedback:
            'Wszystkie bloki na wybrany tydzień są już wystawione w grafiku.',
      );
      return 0;
    }

    final List<OskInstructorScheduleSlot> merged = <OskInstructorScheduleSlot>[
      ...state.scheduleSlots,
      ...created,
    ]..sort(
        (OskInstructorScheduleSlot a, OskInstructorScheduleSlot b) =>
            a.startDateTime.compareTo(b.startDateTime),
      );

    state = state.copyWith(
      scheduleSlots: merged,
      statusFeedback:
          'Wystawiono ${created.length} wolnych bloków 2h na ten tydzień.',
    );
    return created.length;
  }

  /// Zatwierdza odbycie 2-godzinnej jazdy praktycznej („Zamknij i Podpisz Jazdę w Karcie Zajęć”),
  /// zwiększa licznik godzin kursanta (`X / 30 h`), aktualizuje 20 zadań WORD
  /// oraz dopisuje wpis do Elektronicznej Karty Przeprowadzonych Zajęć (`DrivingLessonsRepository`).
  Future<void> confirmCompletedDrive({
    required String slotId,
    required int drivenKm,
    required int progressRating,
    required List<String> practicedSkillIds,
    required String instructorNote,
  }) async {
    final int idx = state.scheduleSlots.indexWhere(
      (OskInstructorScheduleSlot s) => s.id == slotId,
    );
    if (idx < 0) {
      return;
    }

    final OskInstructorScheduleSlot target = state.scheduleSlots[idx];
    if (target.status == OskInstructorSlotStatus.completed) {
      return;
    }

    final int safeRating = progressRating.clamp(1, 5);
    final int safeKm = drivenKm.clamp(1, 500);
    final String cleanNote = instructorNote.trim();
    final DateTime now = DateTime.now();

    final OskInstructorScheduleSlot updatedSlot = target.copyWith(
      status: OskInstructorSlotStatus.completed,
      drivenKm: safeKm,
      progressRating: safeRating,
      practicedSkillIds: List<String>.unmodifiable(practicedSkillIds),
      instructorNextDriveNote: cleanNote,
      completedAt: now,
    );

    final List<OskInstructorScheduleSlot> nextSlots =
        List<OskInstructorScheduleSlot>.from(state.scheduleSlots);
    nextSlots[idx] = updatedSlot;

    final double addedHours = target.window.durationHours.toDouble();
    final List<OskAdminStudentRecord> nextStudents = state.students
        .map((OskAdminStudentRecord s) {
          if (s.id == target.studentId) {
            return s.copyWith(
              practicalHoursCompleted: s.practicalHoursCompleted + addedHours,
            );
          }
          return s;
        })
        .toList(growable: false);

    state = state.copyWith(
      scheduleSlots: nextSlots,
      students: nextStudents,
      statusFeedback:
          'Zatwierdzono jazdę (${addedHours.toStringAsFixed(0)}h, $safeKm km) dla ${target.studentName ?? 'kursanta'} i dopisano do Karty Zajęć.',
    );

    // 1. Dopisz wpis do Elektronicznej Karty Przeprowadzonych Zajęć (`DrivingLessonsRepository`)
    final Map<String, OskPracticalSkillItem> skillById =
        <String, OskPracticalSkillItem>{
      for (final OskPracticalSkillItem item
          in OskPracticalSkillsChecklist.mandatorySkills)
        item.id: item,
    };
    final List<String> practicedTags = practicedSkillIds
        .map((String id) => skillById[id]?.titlePl ?? id)
        .toList(growable: false);

    final String entryNote = <String>[
      '${target.studentName ?? 'Kursant'} • ${target.vehicleDisplay}',
      'Przebieg: $safeKm km',
      if (cleanNote.isNotEmpty) cleanNote,
    ].join(' • ');

    final DrivingLessonsRepository lessonsRepo =
        DrivingLessonsRepository.instance;
    if (!lessonsRepo.isInitialized) {
      await lessonsRepo.ensureInitialized();
    }
    await lessonsRepo.addOrUpdateEntry(
      DrivingLessonEntry(
        id: 'osk_drive_${target.id}',
        date: target.startDateTime,
        durationHours: addedHours,
        instructorName: target.instructorName,
        practicedTags: practicedTags,
        note: entryNote,
        rating: safeRating,
      ),
    );

    // 2. Zaktualizuj Kartę Opanowania 20 Zadań WORD dla kursanta
    final String studentKey =
        target.studentId ?? OskPracticalLessonsChecklistService.defaultStudentId;
    final OskPracticalLessonsChecklistService checklistService =
        OskPracticalLessonsChecklistService.instance;
    if (!checklistService.isInitialized) {
      await checklistService.ensureInitialized();
    }
    final int targetLevel = safeRating >= 5
        ? 3
        : safeRating >= 3
            ? 2
            : 1;
    final OskPracticalSkillsChecklist currentChecklist =
        checklistService.checklistFor(studentId: studentKey);
    OskPracticalSkillsChecklist nextChecklist = currentChecklist;
    for (final String skillId in practicedSkillIds) {
      final int currentLevel = nextChecklist.levelFor(skillId).value;
      if (targetLevel > currentLevel) {
        nextChecklist = nextChecklist.copyWithSkillLevel(skillId, targetLevel);
      }
    }
    if (cleanNote.isNotEmpty) {
      nextChecklist = nextChecklist.copyWithNote(cleanNote);
    }
    await checklistService.replaceChecklist(
      nextChecklist,
      studentId: studentKey,
    );
  }

  /// Zastępuje stan Panelu OSK danymi odtworzonymi lub scalonymi z kopii zapasowej.
  void applyRestoredBackupState({
    required OskAdminSchoolProfile school,
    required List<OskAdminStudentRecord> students,
    required List<String> generatedVoucherCodes,
    required List<OskAdminVoucherRecord> voucherRecords,
    required List<OskInstructorScheduleSlot> scheduleSlots,
    String? statusFeedback,
  }) {
    state = state.copyWith(
      school: school,
      students: List<OskAdminStudentRecord>.unmodifiable(students),
      generatedVoucherCodes: List<String>.unmodifiable(generatedVoucherCodes),
      voucherRecords: List<OskAdminVoucherRecord>.unmodifiable(voucherRecords),
      scheduleSlots: List<OskInstructorScheduleSlot>.unmodifiable(scheduleSlots),
      clearStatusFilter: true,
      searchQuery: '',
      statusFeedback: statusFeedback ??
          'Przywrócono bazę szkoły ${school.schoolName} (${students.length} kursantów).',
    );
  }
}

/// Główny provider Riverpod dla Panelu Administracyjnego OSK.
final oskAdminStateProvider =
    NotifierProvider<OskInstructorAuthController, OskAdminState>(
      OskInstructorAuthController.new,
    );
