import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_bulk_import_service.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Rola użytkownika w Panelu Administracyjnym OSK (RBAC).
enum OskStaffRole {
  owner('Właściciel / Kierownik OSK'),
  instructor('Instruktor OSK');

  final String labelPl;

  const OskStaffRole(this.labelPl);
}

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
  final String? assignedInstructorId;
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
    this.assignedInstructorId,
    required this.enrolledAt,
    this.accessCode,
    this.topTrapsMastered,
    this.internalExamUnlocked = false,
    this.internalExamMode,
    this.practicalDrivesApproved = false,
    this.practicalHoursCompleted = 0.0,
    this.wordStressResistantBadge = false,
  });

  /// Efektywny identyfikator przypisanego instruktora używany w regułach RBAC.
  String get effectiveAssignedInstructorId {
    final String? explicit = assignedInstructorId?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    return OskAdminStateService.normalizeInstructorId(assignedInstructor);
  }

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
    String? assignedInstructorId,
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
      assignedInstructorId: assignedInstructorId ?? this.assignedInstructorId,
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
    return 'OSK-${category.toUpperCase()}30-${numericId}K';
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
  final String nip;
  final String registryNumber;
  final String city;
  final String address;
  final String phone;
  final String googleMapsReviewUrl;
  final String? logoUrl;
  final String leadInstructorName;
  final String wordCenterName;
  final int accentColorHex;
  final int availableVouchersCount;
  final int totalVouchersPool;

  const OskAdminSchoolProfile({
    required this.schoolCode,
    required this.schoolName,
    this.nip = '',
    required this.registryNumber,
    required this.city,
    required this.address,
    this.phone = '',
    this.googleMapsReviewUrl = '',
    this.logoUrl,
    required this.leadInstructorName,
    required this.wordCenterName,
    this.accentColorHex = 0xFF2563EB,
    this.availableVouchersCount = 0,
    this.totalVouchersPool = 0,
  });

  /// Czysty pusty profil nowej szkoły przed konfiguracją w kreatorze OSK.
  const OskAdminSchoolProfile.empty()
      : schoolCode = '',
        schoolName = '',
        nip = '',
        registryNumber = '',
        city = '',
        address = '',
        phone = '',
        googleMapsReviewUrl = '',
        logoUrl = null,
        leadInstructorName = '',
        wordCenterName = '',
        accentColorHex = 0xFF2563EB,
        availableVouchersCount = 0,
        totalVouchersPool = 0;

  OskAdminSchoolProfile copyWith({
    String? schoolCode,
    String? schoolName,
    String? nip,
    String? registryNumber,
    String? city,
    String? address,
    String? phone,
    String? googleMapsReviewUrl,
    String? logoUrl,
    bool clearLogoUrl = false,
    String? leadInstructorName,
    String? wordCenterName,
    int? accentColorHex,
    int? availableVouchersCount,
    int? totalVouchersPool,
  }) {
    return OskAdminSchoolProfile(
      schoolCode: schoolCode ?? this.schoolCode,
      schoolName: schoolName ?? this.schoolName,
      nip: nip ?? this.nip,
      registryNumber: registryNumber ?? this.registryNumber,
      city: city ?? this.city,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      googleMapsReviewUrl: googleMapsReviewUrl ?? this.googleMapsReviewUrl,
      logoUrl: clearLogoUrl ? null : (logoUrl ?? this.logoUrl),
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
        schoolName.trim().isEmpty ? 'Twojej szkoły jazdy OSK' : schoolName.trim();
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
  final String? instructorUid;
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
    this.instructorUid,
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

  String get effectiveInstructorUid =>
      (instructorUid != null && instructorUid!.trim().isNotEmpty)
          ? instructorUid!.trim()
          : instructorId;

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
    String? instructorUid,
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
      instructorUid: instructorUid ?? this.instructorUid,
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

/// Członek kadry szkoły OSK pobrany z Firestore (`instructors` / `members`).
@immutable
class OskAdminStaffMemberOption {
  final String id;
  final String displayName;
  final String role;

  const OskAdminStaffMemberOption({
    required this.id,
    required this.displayName,
    this.role = 'instructor',
  });
}

/// Przypisanie zalogowanego użytkownika Firebase do szkoły OSK (`collectionGroup('members')`).
@immutable
class OskMemberSchoolAssignment {
  final String schoolId;
  final OskStaffRole role;
  final String? assignedInstructorId;
  final String? displayName;
  final OskAdminSchoolProfile profile;
  final List<OskAdminStaffMemberOption> instructors;
  final List<OskDrivingInstructorVehicle> fleetInstructors;

  const OskMemberSchoolAssignment({
    required this.schoolId,
    required this.role,
    this.assignedInstructorId,
    this.displayName,
    required this.profile,
    this.instructors = const <OskAdminStaffMemberOption>[],
    this.fleetInstructors = const <OskDrivingInstructorVehicle>[],
  });
}

/// Wynik logowania lub rejestracji kadry OSK wraz z listą przypisanych szkół.
@immutable
class OskAdminAuthGatewayResult {
  final bool success;
  final String? uid;
  final String? email;
  final String? displayName;
  final List<OskMemberSchoolAssignment> schools;
  final String? errorMessage;

  const OskAdminAuthGatewayResult._({
    required this.success,
    this.uid,
    this.email,
    this.displayName,
    this.schools = const <OskMemberSchoolAssignment>[],
    this.errorMessage,
  });

  factory OskAdminAuthGatewayResult.authenticated({
    required String uid,
    String? email,
    String? displayName,
    List<OskMemberSchoolAssignment> schools = const <OskMemberSchoolAssignment>[],
  }) {
    return OskAdminAuthGatewayResult._(
      success: true,
      uid: uid,
      email: email,
      displayName: displayName,
      schools: List<OskMemberSchoolAssignment>.unmodifiable(schools),
    );
  }

  factory OskAdminAuthGatewayResult.failure(String errorMessage) {
    return OskAdminAuthGatewayResult._(
      success: false,
      errorMessage: errorMessage,
    );
  }
}

/// Pełny stan Panelu Administracyjnego OSK.
@immutable
class OskAdminState {
  final bool isAuthenticated;
  final bool isAuthLoading;
  final bool needsSchoolSetup;
  final bool isDemoMode;
  final bool isDemoSession;
  final bool hasUsedDemoPreviewReturn;
  final String? authenticatedUid;
  final String? authenticatedEmail;
  final OskStaffRole membershipRole;
  final OskStaffRole currentRole;
  final String? currentInstructorId;
  final List<OskAdminStaffMemberOption> availableInstructors;
  final List<OskDrivingInstructorVehicle> instructors;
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
    this.isAuthLoading = false,
    this.needsSchoolSetup = false,
    this.isDemoMode = false,
    this.isDemoSession = false,
    this.hasUsedDemoPreviewReturn = false,
    this.authenticatedUid,
    this.authenticatedEmail,
    this.membershipRole = OskStaffRole.owner,
    this.currentRole = OskStaffRole.owner,
    this.currentInstructorId,
    this.availableInstructors = const <OskAdminStaffMemberOption>[],
    this.instructors = const <OskDrivingInstructorVehicle>[],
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
      isAuthLoading: false,
      needsSchoolSetup: false,
      isDemoMode: false,
      isDemoSession: false,
      hasUsedDemoPreviewReturn: false,
      membershipRole: OskStaffRole.owner,
      currentRole: OskStaffRole.owner,
      currentInstructorId: null,
      availableInstructors: <OskAdminStaffMemberOption>[],
      instructors: <OskDrivingInstructorVehicle>[],
      school: OskAdminSchoolProfile.empty(),
    );
  }

  /// Określa, czy bieżąca rola RBAC ma dostęp do wskazanej zakładki panelu OSK.
  bool canAccessTab(OskAdminTab tab) {
    if (currentRole == OskStaffRole.owner) {
      return true;
    }
    return switch (tab) {
      OskAdminTab.vouchers ||
      OskAdminTab.analytics ||
      OskAdminTab.branding =>
        false,
      OskAdminTab.students ||
      OskAdminTab.groups ||
      OskAdminTab.schedule ||
      OskAdminTab.documents ||
      OskAdminTab.announcements ||
      OskAdminTab.lecturerNotes =>
        true,
    };
  }

  /// Widoczna lista kursantów z uwzględnieniem izolacji RBAC dla instruktora.
  List<OskAdminStudentRecord> get visibleStudents {
    if (currentRole == OskStaffRole.owner) {
      return students;
    }
    final String? instructorId = currentInstructorId?.trim();
    if (instructorId == null || instructorId.isEmpty) {
      return const <OskAdminStudentRecord>[];
    }
    return students
        .where(
          (OskAdminStudentRecord s) =>
              s.effectiveAssignedInstructorId == instructorId,
        )
        .toList(growable: false);
  }

  /// Widoczne sloty grafiku z uwzględnieniem roli RBAC.
  List<OskInstructorScheduleSlot> get visibleScheduleSlots {
    if (currentRole == OskStaffRole.owner) {
      return scheduleSlots;
    }
    final String? instructorId = currentInstructorId?.trim();
    if (instructorId == null || instructorId.isEmpty) {
      return const <OskInstructorScheduleSlot>[];
    }
    return scheduleSlots
        .where((OskInstructorScheduleSlot slot) => slot.instructorId == instructorId)
        .toList(growable: false);
  }

  /// Wyliczane na żywo 6 wskaźników KPI na podstawie widocznej listy kursantów.
  OskAdminKpiSummary get kpi {
    final List<OskAdminStudentRecord> scopedStudents = visibleStudents;
    final int total = scopedStudents.length;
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

    for (final OskAdminStudentRecord student in scopedStudents) {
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

  /// Przefiltrowana lista kursantów według roli RBAC, statusu KPI i frazy.
  List<OskAdminStudentRecord> get filteredStudents {
    final String query = searchQuery.trim().toLowerCase();
    return visibleStudents.where((OskAdminStudentRecord s) {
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
    bool? isAuthLoading,
    bool? needsSchoolSetup,
    bool? isDemoMode,
    bool? isDemoSession,
    bool? hasUsedDemoPreviewReturn,
    String? authenticatedUid,
    bool clearAuthenticatedUid = false,
    String? authenticatedEmail,
    bool clearAuthenticatedEmail = false,
    OskStaffRole? membershipRole,
    OskStaffRole? currentRole,
    String? currentInstructorId,
    bool clearCurrentInstructorId = false,
    List<OskAdminStaffMemberOption>? availableInstructors,
    List<OskDrivingInstructorVehicle>? instructors,
    OskAdminSchoolProfile? school,
    List<OskAdminBranchOption>? availableBranches,
    String? activeBranchId,
    bool clearActiveBranchId = false,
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
      isAuthLoading: isAuthLoading ?? this.isAuthLoading,
      needsSchoolSetup: needsSchoolSetup ?? this.needsSchoolSetup,
      isDemoMode: isDemoMode ?? this.isDemoMode,
      isDemoSession: isDemoSession ?? this.isDemoSession,
      hasUsedDemoPreviewReturn:
          hasUsedDemoPreviewReturn ?? this.hasUsedDemoPreviewReturn,
      authenticatedUid: clearAuthenticatedUid
          ? null
          : (authenticatedUid ?? this.authenticatedUid),
      authenticatedEmail: clearAuthenticatedEmail
          ? null
          : (authenticatedEmail ?? this.authenticatedEmail),
      membershipRole: membershipRole ?? this.membershipRole,
      currentRole: currentRole ?? this.currentRole,
      currentInstructorId: clearCurrentInstructorId
          ? null
          : (currentInstructorId ?? this.currentInstructorId),
      availableInstructors: availableInstructors ?? this.availableInstructors,
      instructors: instructors ?? this.instructors,
      school: school ?? this.school,
      availableBranches: availableBranches ?? this.availableBranches,
      activeBranchId: clearActiveBranchId
          ? null
          : (activeBranchId ?? this.activeBranchId),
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

  static const String prefsKeyIsDemoSession = 'osk_admin_is_demo_session';
  static const String prefsKeyProdAuthenticated = 'osk_admin_prod_authenticated';
  static const String prefsKeyProdSchoolName = 'osk_admin_prod_school_name';
  static const String prefsKeyProdNip = 'osk_admin_prod_nip';
  static const String prefsKeyProdRegistryNumber =
      'osk_admin_prod_registry_number';
  static const String prefsKeyProdSchoolCode = 'osk_admin_prod_school_code';
  static const String prefsKeyHasUsedDemoReturn =
      'osk_admin_has_used_demo_return';

  /// Buduje deterministyczny kod ośrodka dla szkoły produkcyjnej.
  static String buildProductionSchoolCode(
    String schoolName,
    String registryNumber,
  ) {
    final String regClean =
        registryNumber.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (regClean.isNotEmpty) {
      final String suffix =
          regClean.length > 8 ? regClean.substring(0, 8) : regClean;
      return 'OSK-$suffix';
    }
    final String nameClean = schoolName
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final String prefix = nameClean.isEmpty
        ? 'PRO'
        : nameClean.substring(0, nameClean.length.clamp(1, 6));
    return 'OSK-$prefix';
  }

  /// Tworzy czysty stan produkcyjnej szkoły OSK (0 fikcyjnych kursantów, 0 kodów demo).
  static OskAdminState switchToLiveProductionSchool({
    required OskAdminState currentState,
    required String schoolName,
    required String nip,
    required String registryNumber,
  }) {
    final String cleanName = schoolName.trim().isEmpty
        ? currentState.school.schoolName
        : schoolName.trim();
    final String cleanNip = nip.trim();
    final String cleanRegistry = registryNumber.trim().isEmpty
        ? currentState.school.registryNumber
        : registryNumber.trim();
    final String schoolCode =
        buildProductionSchoolCode(cleanName, cleanRegistry);

    return currentState.copyWith(
      isAuthenticated: true,
      needsSchoolSetup: false,
      isDemoMode: false,
      isDemoSession: false,
      membershipRole: OskStaffRole.owner,
      currentRole: OskStaffRole.owner,
      clearCurrentInstructorId: true,
      school: currentState.school.copyWith(
        schoolCode: schoolCode,
        schoolName: cleanName,
        nip: cleanNip,
        registryNumber: cleanRegistry,
        availableVouchersCount: 0,
        totalVouchersPool: 0,
      ),
      students: const <OskAdminStudentRecord>[],
      instructors: const <OskDrivingInstructorVehicle>[],
      availableInstructors: const <OskAdminStaffMemberOption>[],
      generatedVoucherCodes: const <String>[],
      voucherRecords: const <OskAdminVoucherRecord>[],
      scheduleSlots: const <OskInstructorScheduleSlot>[],
      activeTab: OskAdminTab.students,
      clearAuthError: true,
      clearStatusFilter: true,
      searchQuery: '',
      statusFeedback:
          'Uruchomiono czystą bazę produkcyjną szkoły $cleanName.',
    );
  }

  /// Odtwarza zapisany stan produkcyjnej szkoły z `SharedPreferences` po odświeżeniu strony.
  static OskAdminState? restorePersistedProductionState(
    SharedPreferences? prefs,
  ) {
    if (prefs == null) {
      return null;
    }
    final bool? isDemo = prefs.getBool(prefsKeyIsDemoSession);
    final bool prodAuthenticated =
        prefs.getBool(prefsKeyProdAuthenticated) ?? false;
    if (isDemo != false || !prodAuthenticated) {
      return null;
    }

    final OskAdminState base = OskAdminState.initial();
    final String savedName =
        (prefs.getString(prefsKeyProdSchoolName) ?? '').trim();
    final String savedNip = (prefs.getString(prefsKeyProdNip) ?? '').trim();
    final String savedRegistry =
        (prefs.getString(prefsKeyProdRegistryNumber) ?? '').trim();
    final String savedCode =
        (prefs.getString(prefsKeyProdSchoolCode) ?? '').trim();
    final bool hasUsedReturn = prefs.getBool(prefsKeyHasUsedDemoReturn) ?? false;

    final String effectiveCode = savedCode.isNotEmpty
        ? savedCode
        : (savedName.isNotEmpty || savedRegistry.isNotEmpty
            ? buildProductionSchoolCode(savedName, savedRegistry)
            : '');

    return base.copyWith(
      isAuthenticated: true,
      needsSchoolSetup: savedName.isEmpty && savedRegistry.isEmpty,
      isDemoMode: false,
      isDemoSession: false,
      hasUsedDemoPreviewReturn: hasUsedReturn,
      school: base.school.copyWith(
        schoolCode: effectiveCode,
        schoolName: savedName,
        nip: savedNip,
        registryNumber: savedRegistry,
        availableVouchersCount: 0,
        totalVouchersPool: 0,
      ),
      students: const <OskAdminStudentRecord>[],
      instructors: const <OskDrivingInstructorVehicle>[],
      availableInstructors: const <OskAdminStaffMemberOption>[],
      generatedVoucherCodes: const <String>[],
      voucherRecords: const <OskAdminVoucherRecord>[],
      scheduleSlots: const <OskInstructorScheduleSlot>[],
    );
  }

  /// Wyznacza deterministyczny identyfikator instruktora na podstawie imienia i nazwiska.
  static String normalizeInstructorId(String instructorName) {
    final String trimmed = instructorName.trim();
    if (trimmed.isEmpty) {
      return 'inst_unassigned';
    }
    final String firstToken = trimmed
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .first
        .replaceAll('ł', 'l')
        .replaceAll('ą', 'a')
        .replaceAll('ć', 'c')
        .replaceAll('ę', 'e')
        .replaceAll('ń', 'n')
        .replaceAll('ó', 'o')
        .replaceAll('ś', 's')
        .replaceAll('ź', 'z')
        .replaceAll('ż', 'z')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    return firstToken.isEmpty ? 'inst_unassigned' : 'inst_$firstToken';
  }

  /// Waliduje adres e-mail i hasło przed wywołaniem Firebase Auth.
  static String? validateEmailAndPassword({
    required String email,
    required String password,
  }) {
    final String normalizedEmail = email.trim().toLowerCase();
    if (!OskCloudAuthService.emailRegex.hasMatch(normalizedEmail)) {
      return 'Podaj poprawny adres e-mail.';
    }
    if (password.length < 6) {
      return 'Hasło musi mieć co najmniej 6 znaków.';
    }
    return null;
  }

  /// Normalizuje skrót szkoły do 3..6 znaków alfanumerycznych dla kodów OSK.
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
}

/// Abstrakcyjny adapter zdalnej synchronizacji Panelu Administracyjnego OSK.
abstract interface class OskAdminRemoteAdapter {
  Stream<List<OskAdminStudentRecord>> watchSchoolStudents(
    String schoolId, {
    String? instructorId,
  });

  Stream<List<OskDrivingInstructorVehicle>> watchSchoolInstructors(
    String schoolId,
  );

  Stream<List<OskRemoteScheduleSlot>> watchSchoolScheduleSlots(
    String schoolId, {
    String? instructorId,
  });

  Future<void> upsertInstructorRemote({
    required String schoolId,
    required OskDrivingInstructorVehicle instructor,
  });

  Future<void> deleteInstructorRemote({
    required String schoolId,
    required String instructorId,
  });

  Future<void> publishScheduleSlotsRemote({
    required String schoolId,
    required List<OskInstructorScheduleSlot> slots,
  });

  Future<void> deleteScheduleSlotRemote({
    required String schoolId,
    required String slotId,
  });

  Future<void> assignHomeworkRemote({
    required String schoolId,
    required String studentId,
    required String instructorId,
    String? instructorName,
    required String taskDescription,
    String? assignmentId,
    List<int> categoryIndices = const <int>[],
    int targetQuestionCount = 20,
    DateTime? dueAt,
  });

  Future<void> signPracticalLessonRemote({
    required String schoolId,
    required OskInstructorScheduleSlot completedSlot,
    required String studentId,
    required double addedHours,
  });
}

/// Produkcyjna implementacja [OskAdminRemoteAdapter] oparta o Cloud Firestore.
class FirestoreOskAdminRemoteAdapter implements OskAdminRemoteAdapter {
  final FirebaseFirestore? _injectedFirestore;
  final Duration requestTimeout;

  FirestoreOskAdminRemoteAdapter({
    FirebaseFirestore? firestore,
    this.requestTimeout = const Duration(seconds: 12),
  }) : _injectedFirestore = firestore;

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

  static String _normalizeSchoolId(String rawSchoolId) {
    return rawSchoolId.trim().toUpperCase().replaceAll('/', '_');
  }

  @override
  Stream<List<OskAdminStudentRecord>> watchSchoolStudents(
    String schoolId, {
    String? instructorId,
  }) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    if (firestore == null || cleanSchoolId.isEmpty) {
      return const Stream<List<OskAdminStudentRecord>>.empty();
    }

    Query<Map<String, dynamic>> query = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('students');

    final String? cleanInstructor = instructorId?.trim();
    if (cleanInstructor != null && cleanInstructor.isNotEmpty) {
      query = query.where('assignedInstructorId', isEqualTo: cleanInstructor);
    }

    return query.snapshots().map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(_studentFromDocument)
              .toList(growable: false),
        );
  }

  @override
  Stream<List<OskDrivingInstructorVehicle>> watchSchoolInstructors(
    String schoolId,
  ) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    if (firestore == null || cleanSchoolId.isEmpty) {
      return const Stream<List<OskDrivingInstructorVehicle>>.empty();
    }

    return firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('instructors')
        .where('active', isEqualTo: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    OskDrivingInstructorVehicle.fromFirestoreMap(
                  Map<String, Object?>.from(doc.data()),
                  docId: doc.id,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Stream<List<OskRemoteScheduleSlot>> watchSchoolScheduleSlots(
    String schoolId, {
    String? instructorId,
  }) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    if (firestore == null || cleanSchoolId.isEmpty) {
      return const Stream<List<OskRemoteScheduleSlot>>.empty();
    }

    Query<Map<String, dynamic>> query = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('schedule');
    final String? cleanInstructor = instructorId?.trim();
    if (cleanInstructor != null && cleanInstructor.isNotEmpty) {
      query = query.where('instructorUid', isEqualTo: cleanInstructor);
    }

    return query.snapshots().map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    OskRemoteScheduleSlot.fromFirestoreMap(
                  Map<String, Object?>.from(doc.data()),
                  docId: doc.id,
                ),
              )
              .whereType<OskRemoteScheduleSlot>()
              .where((OskRemoteScheduleSlot s) => !s.isCancelled)
              .toList(growable: false),
        );
  }

  @override
  Future<void> upsertInstructorRemote({
    required String schoolId,
    required OskDrivingInstructorVehicle instructor,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    final String cleanId = instructor.id.trim();
    if (firestore == null || cleanSchoolId.isEmpty || cleanId.isEmpty) {
      return;
    }

    final DocumentReference<Map<String, dynamic>> docRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('instructors')
        .doc(cleanId);

    try {
      final DocumentSnapshot<Map<String, dynamic>> existing =
          await docRef.get().timeout(requestTimeout);
      if (!existing.exists) {
        await docRef
            .set(instructor.toFirestoreMap(isNew: true))
            .timeout(requestTimeout);
      } else {
        await docRef
            .update(instructor.toFirestoreMap(isNew: false))
            .timeout(requestTimeout);
      }
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAdminRemote',
        'Błąd zapisu instruktora $cleanId (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'FirestoreOskAdminRemote',
        'Przekroczono czas zapisu instruktora $cleanId.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAdminRemote',
          'Nie udało się zapisać instruktora zdalnie: $error',
        );
      }
    }
  }

  @override
  Future<void> deleteInstructorRemote({
    required String schoolId,
    required String instructorId,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    final String cleanId = instructorId.trim();
    if (firestore == null || cleanSchoolId.isEmpty || cleanId.isEmpty) {
      return;
    }
    try {
      await firestore
          .collection('schools')
          .doc(cleanSchoolId)
          .collection('instructors')
          .doc(cleanId)
          .delete()
          .timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAdminRemote',
        'Błąd usuwania instruktora $cleanId (${error.code}): ${error.message}',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAdminRemote',
          'Nie udało się usunąć instruktora zdalnie: $error',
        );
      }
    }
  }

  @override
  Future<void> publishScheduleSlotsRemote({
    required String schoolId,
    required List<OskInstructorScheduleSlot> slots,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    if (firestore == null || cleanSchoolId.isEmpty || slots.isEmpty) {
      return;
    }

    final CollectionReference<Map<String, dynamic>> scheduleRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('schedule');

    try {
      const int chunkSize = 400;
      for (int offset = 0; offset < slots.length; offset += chunkSize) {
        final List<OskInstructorScheduleSlot> chunk = slots.sublist(
          offset,
          (offset + chunkSize).clamp(0, slots.length),
        );
        final WriteBatch batch = firestore.batch();
        for (final OskInstructorScheduleSlot slot in chunk) {
          batch.set(
            scheduleRef.doc(slot.id),
            <String, Object?>{
              'slotId': slot.id,
              'instructorUid': slot.effectiveInstructorUid,
              'studentId': slot.studentId,
              'startAt': Timestamp.fromDate(slot.startDateTime.toUtc()),
              'endAt': Timestamp.fromDate(slot.endDateTime.toUtc()),
              'status': switch (slot.status) {
                OskInstructorSlotStatus.free => 'open',
                OskInstructorSlotStatus.booked => 'booked',
                OskInstructorSlotStatus.completed => 'completed',
              },
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        }
        await batch.commit().timeout(requestTimeout);
      }
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAdminRemote',
        'Błąd zapisu grafiku jazd (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'FirestoreOskAdminRemote',
        'Przekroczono czas zapisu grafiku jazd w Firestore.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAdminRemote',
          'Nie udało się zapisać grafiku jazd zdalnie: $error',
        );
      }
    }
  }

  @override
  Future<void> deleteScheduleSlotRemote({
    required String schoolId,
    required String slotId,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    final String cleanSlotId = slotId.trim();
    if (firestore == null || cleanSchoolId.isEmpty || cleanSlotId.isEmpty) {
      return;
    }
    try {
      await firestore
          .collection('schools')
          .doc(cleanSchoolId)
          .collection('schedule')
          .doc(cleanSlotId)
          .delete()
          .timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAdminRemote',
        'Błąd usuwania slotu $cleanSlotId (${error.code}): ${error.message}',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAdminRemote',
          'Nie udało się usunąć slotu zdalnie: $error',
        );
      }
    }
  }

  @override
  Future<void> assignHomeworkRemote({
    required String schoolId,
    required String studentId,
    required String instructorId,
    String? instructorName,
    required String taskDescription,
    String? assignmentId,
    List<int> categoryIndices = const <int>[],
    int targetQuestionCount = 20,
    DateTime? dueAt,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    final String cleanStudentId = studentId.trim();
    if (firestore == null || cleanSchoolId.isEmpty || cleanStudentId.isEmpty) {
      return;
    }

    final DateTime now = DateTime.now();
    final String docId = (assignmentId != null && assignmentId.trim().isNotEmpty)
        ? assignmentId.trim()
        : 'hw_${now.millisecondsSinceEpoch}';
    final String resolvedAssignedByUid =
        FirebaseBootstrap.authOrNull?.currentUser?.uid.trim().isNotEmpty == true
            ? FirebaseBootstrap.authOrNull!.currentUser!.uid.trim()
            : (instructorId.trim().isEmpty
                ? 'instructor'
                : instructorId.trim());
    final String resolvedAuthorName =
        (instructorName?.trim().isNotEmpty ?? false)
            ? instructorName!.trim()
            : 'Instruktor OSK';
    final int safeCount = targetQuestionCount.clamp(1, 50);
    final String catsPart =
        categoryIndices.isEmpty ? '8' : categoryIndices.join(',');
    final String targetId = 'cats:$catsPart;n:$safeCount';
    final DateTime effectiveDueAt =
        dueAt ?? DateTime(now.year, now.month, now.day + 1, 18);
    final String cleanTitle = taskDescription.trim().isEmpty
        ? 'Zadanie treningowe OSK'
        : taskDescription.trim();

    final DocumentReference<Map<String, dynamic>> docRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('students')
        .doc(cleanStudentId)
        .collection('assignments')
        .doc(docId);

    try {
      await docRef
          .set(<String, Object?>{
            'assignmentId': docId,
            'studentId': cleanStudentId,
            'assignedByUid': resolvedAssignedByUid,
            'assignedByName': resolvedAuthorName.length > 120
                ? resolvedAuthorName.substring(0, 120)
                : resolvedAuthorName,
            'title': cleanTitle.length > 160
                ? cleanTitle.substring(0, 160)
                : cleanTitle,
            'description': cleanTitle.length > 1000
                ? cleanTitle.substring(0, 1000)
                : cleanTitle,
            'type': categoryIndices.isNotEmpty ? 'thematic_category' : 'custom',
            'targetId':
                targetId.length > 128 ? targetId.substring(0, 128) : targetId,
            'dueAt': Timestamp.fromDate(effectiveDueAt.toUtc()),
            'status': 'pending',
            'scorePercent': null,
            'completedAt': null,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAdminRemote',
        'Błąd zapisu zadania domowego (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'FirestoreOskAdminRemote',
        'Przekroczono czas zapisu zadania domowego dla $cleanStudentId.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAdminRemote',
          'Nie udało się wysłać zadania domowego zdalnie: $error',
        );
      }
    }
  }

  @override
  Future<void> signPracticalLessonRemote({
    required String schoolId,
    required OskInstructorScheduleSlot completedSlot,
    required String studentId,
    required double addedHours,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSchoolId(schoolId);
    final String cleanStudentId = studentId.trim();
    if (firestore == null || cleanSchoolId.isEmpty || cleanStudentId.isEmpty) {
      return;
    }

    final String rawNotes = <String>[
      if (completedSlot.drivenKm != null) 'Przebieg: ${completedSlot.drivenKm} km',
      if (completedSlot.progressRating != null)
        'Ocena: ${completedSlot.progressRating}/5',
      if ((completedSlot.instructorNextDriveNote ?? '').trim().isNotEmpty)
        completedSlot.instructorNextDriveNote!.trim(),
    ].join(' • ');
    final String safeNotes =
        rawNotes.length > 1000 ? rawNotes.substring(0, 1000) : rawNotes;

    final WriteBatch batch = firestore.batch();
    final DocumentReference<Map<String, dynamic>> slotRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('schedule')
        .doc(completedSlot.id);

    batch.set(
      slotRef,
      <String, Object?>{
        'slotId': completedSlot.id,
        'instructorUid': completedSlot.instructorId,
        'studentId': cleanStudentId,
        'startAt': Timestamp.fromDate(completedSlot.startDateTime.toUtc()),
        'endAt': Timestamp.fromDate(completedSlot.endDateTime.toUtc()),
        'status': 'completed',
        'notes': safeNotes,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    final DocumentReference<Map<String, dynamic>> studentRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('students')
        .doc(cleanStudentId);

    batch.set(
      studentRef,
      <String, Object?>{
        'practicalHoursCompleted': FieldValue.increment(addedHours),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    try {
      await batch.commit().timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAdminRemote',
        'Błąd podpisu jazdy praktycznej (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'FirestoreOskAdminRemote',
        'Przekroczono czas podpisu jazdy praktycznej dla $cleanStudentId.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAdminRemote',
          'Nie udało się zapisać podpisu jazdy zdalnie: $error',
        );
      }
    }
  }

  static OskAdminStudentRecord _studentFromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, Object?> data = Map<String, Object?>.from(doc.data());
    final String instructorId =
        (data['assignedInstructorId'] as String?)?.trim() ?? '';
    final String instructorName =
        (data['assignedInstructor'] as String?)?.trim().isNotEmpty == true
            ? (data['assignedInstructor'] as String).trim()
            : (instructorId.isEmpty ? 'Instruktor OSK' : instructorId);

    final Object? enrolledRaw = data['enrolledAt'];
    final DateTime enrolledAt = enrolledRaw is Timestamp
        ? enrolledRaw.toDate()
        : (DateTime.tryParse(enrolledRaw?.toString() ?? '') ?? DateTime.now());

    final Object? updatedRaw = data['updatedAt'];
    final DateTime? updatedAt = updatedRaw is Timestamp
        ? updatedRaw.toDate()
        : DateTime.tryParse(updatedRaw?.toString() ?? '');
    final int computedDaysAgo = updatedAt != null
        ? DateTime.now().difference(updatedAt).inDays.clamp(0, 3650)
        : 0;

    return OskAdminStudentRecord(
      id: (data['studentId'] as String?)?.trim().isNotEmpty == true
          ? (data['studentId'] as String).trim()
          : doc.id,
      fullName: (data['fullName'] as String?) ?? 'Kursant',
      pkkNumber: (data['pkkNumber'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      languageCode: (data['languageCode'] as String?) ?? 'PL',
      category: (data['licenseCategory'] as String?) ??
          (data['category'] as String?) ??
          'B',
      groupName: (data['groupName'] as String?) ?? 'B-2026',
      completedModules: (data['completedModules'] as num?)?.toInt() ?? 0,
      totalModules: (data['totalModules'] as num?)?.toInt() ?? 15,
      studyHoursCompleted:
          (data['studyHoursCompleted'] as num?)?.toDouble() ?? 0.0,
      internalExamScore: (data['internalExamScore'] as num?)?.toInt(),
      internalExamAttempts:
          (data['internalExamAttempts'] as num?)?.toInt() ?? 0,
      lastActivityDaysAgo:
          (data['lastActivityDaysAgo'] as num?)?.toInt() ?? computedDaysAgo,
      firstDriveTomorrow: (data['firstDriveTomorrow'] as bool?) ?? false,
      weakestTopic:
          (data['weakestTopic'] as String?) ?? 'Analiza postępów w toku',
      assignedInstructor: instructorName,
      assignedInstructorId: instructorId.isEmpty ? null : instructorId,
      enrolledAt: enrolledAt,
      accessCode: data['accessCode'] as String?,
      topTrapsMastered: (data['topTrapsMastered'] as num?)?.toInt(),
      internalExamUnlocked: (data['internalExamUnlocked'] as bool?) ?? false,
      internalExamMode: data['internalExamMode'] as String?,
      practicalDrivesApproved:
          (data['practicalDrivesApproved'] as bool?) ?? false,
      practicalHoursCompleted:
          (data['practicalHoursCompleted'] as num?)?.toDouble() ?? 0.0,
      wordStressResistantBadge:
          (data['wordStressResistantBadge'] as bool?) ?? false,
    );
  }
}

/// Provider zdalnego adaptera Firestore dla Panelu Administracyjnego OSK.
final Provider<OskAdminRemoteAdapter?> oskAdminRemoteAdapterProvider =
    Provider<OskAdminRemoteAdapter?>((Ref ref) {
  if (!FirebaseBootstrap.isAvailable) {
    return null;
  }
  return FirestoreOskAdminRemoteAdapter();
});

/// Abstrakcyjna bramka uwierzytelniania kadry OSK (Firebase Auth + `collectionGroup('members')`).
abstract interface class OskAdminAuthGateway {
  Future<OskAdminAuthGatewayResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<OskAdminAuthGatewayResult> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  });

  Future<OskAdminAuthGatewayResult?> restoreAuthenticatedSession();

  Future<void> signOut();
}

/// Produkcyjna implementacja [OskAdminAuthGateway] oparta o Firebase Auth
/// i zapytanie `collectionGroup('members').where('uid', isEqualTo: uid)`.
class FirebaseOskAdminAuthGateway implements OskAdminAuthGateway {
  final OskCloudAuthService _authService;
  final FirebaseAuth? _injectedAuth;
  final FirebaseFirestore? _injectedFirestore;
  final Duration requestTimeout;

  FirebaseOskAdminAuthGateway({
    OskCloudAuthService? authService,
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    this.requestTimeout = const Duration(seconds: 12),
  })  : _authService = authService ?? OskCloudAuthService.instance,
        _injectedAuth = firebaseAuth,
        _injectedFirestore = firestore;

  FirebaseAuth? _resolveAuth() => _injectedAuth ?? FirebaseBootstrap.authOrNull;

  FirebaseFirestore? _resolveFirestore() =>
      _injectedFirestore ?? FirebaseBootstrap.firestoreOrNull;

  @override
  Future<OskAdminAuthGatewayResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final OskAuthResult authResult = await _authService.signInWithEmailAndPassword(
      email: email,
      password: password,
      role: OskUserRole.instructor,
    );
    if (!authResult.success) {
      return OskAdminAuthGatewayResult.failure(
        authResult.errorMessagePl ?? 'Nie udało się zalogować.',
      );
    }

    try {
      final List<OskMemberSchoolAssignment> schools =
          await loadAssignedSchoolsForUid(authResult.session.userId);
      return OskAdminAuthGatewayResult.authenticated(
        uid: authResult.session.userId,
        email: authResult.session.email,
        displayName: authResult.session.displayName,
        schools: schools,
      );
    } on FirebaseException catch (error) {
      return OskAdminAuthGatewayResult.failure(
        'Nie udało się pobrać przypisanych szkół OSK (${error.code}): ${error.message ?? ''}',
      );
    } on TimeoutException {
      return OskAdminAuthGatewayResult.failure(
        'Przekroczono czas odczytu szkół OSK z Firestore.',
      );
    } catch (error) {
      return OskAdminAuthGatewayResult.failure(
        'Błąd odczytu przypisanych szkół OSK: $error',
      );
    }
  }

  @override
  Future<OskAdminAuthGatewayResult> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final OskAuthResult authResult =
        await _authService.registerWithEmailAndPassword(
      email: email,
      password: password,
      displayName: displayName,
      role: OskUserRole.instructor,
      linkIfAnonymous: true,
    );
    if (!authResult.success) {
      return OskAdminAuthGatewayResult.failure(
        authResult.errorMessagePl ?? 'Nie udało się utworzyć konta OSK.',
      );
    }

    try {
      final List<OskMemberSchoolAssignment> schools =
          await loadAssignedSchoolsForUid(authResult.session.userId);
      return OskAdminAuthGatewayResult.authenticated(
        uid: authResult.session.userId,
        email: authResult.session.email,
        displayName: authResult.session.displayName,
        schools: schools,
      );
    } catch (_) {
      return OskAdminAuthGatewayResult.authenticated(
        uid: authResult.session.userId,
        email: authResult.session.email,
        displayName: authResult.session.displayName,
      );
    }
  }

  @override
  Future<OskAdminAuthGatewayResult?> restoreAuthenticatedSession() async {
    final FirebaseAuth? auth = _resolveAuth();
    final User? user = auth?.currentUser;
    if (user == null || user.isAnonymous) {
      return null;
    }

    try {
      final List<OskMemberSchoolAssignment> schools =
          await loadAssignedSchoolsForUid(user.uid);
      return OskAdminAuthGatewayResult.authenticated(
        uid: user.uid,
        email: user.email,
        displayName: user.displayName,
        schools: schools,
      );
    } catch (error) {
      AppLogger.instance.info(
        'FirebaseOskAdminAuthGateway',
        'Nie udało się odtworzyć szkół użytkownika ${user.uid}: $error',
      );
      return null;
    }
  }

  /// Odczytuje wszystkie aktywne role `owner` i `instructor` przypisane do `uid`
  /// z wykorzystaniem `collectionGroup('members').where('uid', isEqualTo: uid)`.
  Future<List<OskMemberSchoolAssignment>> loadAssignedSchoolsForUid(
    String uid,
  ) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanUid = uid.trim();
    if (firestore == null || cleanUid.isEmpty) {
      return const <OskMemberSchoolAssignment>[];
    }

    final QuerySnapshot<Map<String, dynamic>> membersSnap = await firestore
        .collectionGroup('members')
        .where('uid', isEqualTo: cleanUid)
        .get()
        .timeout(requestTimeout);

    final List<OskMemberSchoolAssignment> assignments =
        <OskMemberSchoolAssignment>[];
    final Set<String> seenSchoolIds = <String>{};

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in membersSnap.docs) {
      final Map<String, dynamic> memberData = doc.data();
      final bool isActive = (memberData['active'] as bool?) ?? false;
      if (!isActive) {
        continue;
      }

      final String rawRole =
          (memberData['role'] as String?)?.trim().toLowerCase() ?? '';
      if (rawRole != 'owner' && rawRole != 'instructor') {
        continue;
      }

      final String? schoolId = doc.reference.parent.parent?.id.trim();
      if (schoolId == null ||
          schoolId.isEmpty ||
          !seenSchoolIds.add(schoolId)) {
        continue;
      }

      final OskStaffRole role =
          rawRole == 'owner' ? OskStaffRole.owner : OskStaffRole.instructor;
      final String? memberInstructorId =
          (memberData['assignedInstructorId'] as String?)?.trim();
      final String? memberDisplayName =
          (memberData['displayName'] as String?)?.trim();

      final Map<String, dynamic> brandingData =
          await _safeGetDoc(firestore, 'schools/$schoolId/public/branding');
      final Map<String, dynamic> schoolData = role == OskStaffRole.owner
          ? await _safeGetDoc(firestore, 'schools/$schoolId')
          : const <String, dynamic>{};
      final List<OskDrivingInstructorVehicle> fleetInstructors =
          await _loadSchoolInstructors(firestore, schoolId);
      final List<OskAdminStaffMemberOption> instructors = fleetInstructors
          .map(
            (OskDrivingInstructorVehicle item) => OskAdminStaffMemberOption(
              id: item.effectiveInstructorUid,
              displayName: item.instructorName,
            ),
          )
          .toList(growable: false);

      final String resolvedSchoolCode =
          _firstNonEmptyString(<Object?>[
                schoolData['schoolCode'],
                brandingData['schoolCode'],
                schoolId,
              ]) ??
              schoolId;
      final String resolvedSchoolName =
          _firstNonEmptyString(<Object?>[
                schoolData['schoolName'],
                brandingData['schoolName'],
                resolvedSchoolCode,
              ]) ??
              resolvedSchoolCode;

      final String resolvedCity = _firstNonEmptyString(<Object?>[
            schoolData['city'],
            brandingData['city'],
          ]) ??
          '';
      final String resolvedPhone =
          (brandingData['phone'] as String?)?.trim() ?? '';
      final String resolvedMapsUrl =
          (brandingData['googleMapsReviewUrl'] as String?)?.trim() ?? '';
      final String? resolvedLogoUrl =
          (brandingData['logoUrl'] as String?)?.trim().isNotEmpty == true
              ? (brandingData['logoUrl'] as String).trim()
              : null;
      final String resolvedLeadName = _firstNonEmptyString(<Object?>[
            schoolData['leadInstructorName'],
            memberDisplayName,
          ]) ??
          '';
      final int resolvedAccent =
          (schoolData['accentColorHex'] as num?)?.toInt() ??
              (brandingData['accentColorHex'] as num?)?.toInt() ??
              0xFF2563EB;

      final OskAdminSchoolProfile profile = OskAdminSchoolProfile(
        schoolCode: resolvedSchoolCode,
        schoolName: resolvedSchoolName,
        nip: (schoolData['nip'] as String?)?.trim() ?? '',
        registryNumber:
            (schoolData['registryNumber'] as String?)?.trim() ?? '',
        city: resolvedCity,
        address: (schoolData['address'] as String?)?.trim() ?? '',
        phone: resolvedPhone,
        googleMapsReviewUrl: resolvedMapsUrl,
        logoUrl: resolvedLogoUrl,
        leadInstructorName: resolvedLeadName,
        wordCenterName:
            (schoolData['wordCenterName'] as String?)?.trim() ?? '',
        accentColorHex: resolvedAccent,
        availableVouchersCount:
            (schoolData['availableVouchersCount'] as num?)?.toInt() ?? 0,
        totalVouchersPool:
            (schoolData['totalVouchersPool'] as num?)?.toInt() ?? 0,
      );

      unawaited(
        OskSchoolBrandingRegistry.instance.saveCustomBranding(
          OskSchoolBrandingModel(
            schoolId: schoolId,
            schoolCode: resolvedSchoolCode,
            schoolName: resolvedSchoolName,
            city: resolvedCity,
            oskRegistryNumber: profile.registryNumber,
            phoneNumber: resolvedPhone,
            email: (brandingData['email'] as String?)?.trim() ?? '',
            websiteUrl: (brandingData['websiteUrl'] as String?)?.trim() ?? '',
            address: profile.address,
            leadInstructorName: resolvedLeadName,
            accentColorHex: resolvedAccent,
            logoUrl: resolvedLogoUrl,
            googleMapsReviewUrl: resolvedMapsUrl,
            referralBonusText:
                (brandingData['referralBonusText'] as String?)?.trim() ?? '',
          ),
        ),
      );

      assignments.add(
        OskMemberSchoolAssignment(
          schoolId: schoolId,
          role: role,
          assignedInstructorId: role == OskStaffRole.instructor
              ? ((memberInstructorId != null && memberInstructorId.isNotEmpty)
                  ? memberInstructorId
                  : cleanUid)
              : null,
          displayName: memberDisplayName,
          profile: profile,
          instructors: instructors,
          fleetInstructors: fleetInstructors,
        ),
      );
    }

    return List<OskMemberSchoolAssignment>.unmodifiable(assignments);
  }

  Future<Map<String, dynamic>> _safeGetDoc(
    FirebaseFirestore firestore,
    String path,
  ) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await firestore.doc(path).get().timeout(requestTimeout);
      return snap.data() ?? const <String, dynamic>{};
    } catch (_) {
      return const <String, dynamic>{};
    }
  }

  Future<List<OskDrivingInstructorVehicle>> _loadSchoolInstructors(
    FirebaseFirestore firestore,
    String schoolId,
  ) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await firestore
          .collection('schools')
          .doc(schoolId)
          .collection('instructors')
          .where('active', isEqualTo: true)
          .get()
          .timeout(requestTimeout);
      return snap.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                OskDrivingInstructorVehicle.fromFirestoreMap(
              Map<String, Object?>.from(doc.data()),
              docId: doc.id,
            ),
          )
          .toList(growable: false);
    } catch (_) {
      return const <OskDrivingInstructorVehicle>[];
    }
  }

  static String? _firstNonEmptyString(List<Object?> candidates) {
    for (final Object? item in candidates) {
      if (item is String && item.trim().isNotEmpty) {
        return item.trim();
      }
    }
    return null;
  }

  @override
  Future<void> signOut() async {
    await _authService.signOut();
  }
}

/// Provider bramki uwierzytelniania kadry OSK w Firebase Auth i Firestore.
final Provider<OskAdminAuthGateway?> oskAdminAuthGatewayProvider =
    Provider<OskAdminAuthGateway?>((Ref ref) {
  if (!FirebaseBootstrap.isAvailable) {
    return null;
  }
  return FirebaseOskAdminAuthGateway(
    authService: ref.watch(oskCloudAuthServiceProvider),
  );
});

/// Kontroler autoryzacji i stanu Panelu Administracyjnego OSK.
class OskInstructorAuthController extends Notifier<OskAdminState> {
  int _voucherSequence = 100;
  StreamSubscription<List<OskAdminStudentRecord>>? _studentsSubscription;
  StreamSubscription<List<OskDrivingInstructorVehicle>>?
      _instructorsSubscription;
  StreamSubscription<List<OskRemoteScheduleSlot>>? _scheduleSubscription;
  List<OskRemoteScheduleSlot> _rawRemoteSlots = <OskRemoteScheduleSlot>[];
  OskAdminRemoteAdapter? _remoteAdapter;
  OskAdminAuthGateway? _authGateway;
  OskSchoolCloudGateway? _schoolCloudGateway;
  SharedPreferences? _prefs;
  final Map<String, OskMemberSchoolAssignment> _assignmentsBySchoolId =
      <String, OskMemberSchoolAssignment>{};
  bool _isDisposed = false;

  @visibleForTesting
  bool get hasActiveRemoteSubscription =>
      _studentsSubscription != null ||
      _instructorsSubscription != null ||
      _scheduleSubscription != null;

  @override
  OskAdminState build() {
    _isDisposed = false;
    _remoteAdapter = ref.watch(oskAdminRemoteAdapterProvider);
    _authGateway = ref.watch(oskAdminAuthGatewayProvider);
    _schoolCloudGateway = ref.watch(oskSchoolCloudGatewayProvider);
    _prefs = ref.watch(sharedPreferencesProvider);
    _assignmentsBySchoolId.clear();
    ref.onDispose(dispose);

    if (_authGateway != null) {
      Future.microtask(_restoreAuthenticatedFirebaseSession);
      return OskAdminState.initial();
    }

    final OskAdminState? restored =
        OskAdminStateService.restorePersistedProductionState(_prefs);
    if (restored != null) {
      Future.microtask(() {
        if (!_isDisposed && state.isAuthenticated && _shouldUseRemoteAdapter) {
          _attachRemoteStudentsStream(_activeSchoolId);
        }
      });
      return restored;
    }
    return OskAdminState.initial();
  }

  Future<void> _restoreAuthenticatedFirebaseSession() async {
    final OskAdminAuthGateway? gateway = _authGateway;
    if (gateway == null || _isDisposed || state.isAuthenticated) {
      return;
    }
    final OskAdminAuthGatewayResult? restored =
        await gateway.restoreAuthenticatedSession();
    if (restored != null && restored.success && !_isDisposed) {
      _applyAuthenticatedGatewayResult(restored);
    }
  }

  /// Anuluje aktywną subskrypcję strumienia kursantów Firestore.
  void dispose() {
    _isDisposed = true;
    _cancelRemoteSubscription();
  }

  void _cancelRemoteSubscription() {
    final StreamSubscription<List<OskAdminStudentRecord>>? sub =
        _studentsSubscription;
    _studentsSubscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    final StreamSubscription<List<OskDrivingInstructorVehicle>>? instSub =
        _instructorsSubscription;
    _instructorsSubscription = null;
    if (instSub != null) {
      unawaited(instSub.cancel());
    }
    final StreamSubscription<List<OskRemoteScheduleSlot>>? schedSub =
        _scheduleSubscription;
    _scheduleSubscription = null;
    if (schedSub != null) {
      unawaited(schedSub.cancel());
    }
    _rawRemoteSlots = <OskRemoteScheduleSlot>[];
  }

  bool get _shouldUseRemoteAdapter =>
      _remoteAdapter != null &&
      !state.isDemoMode &&
      !state.isDemoSession &&
      FirebaseBootstrap.isAvailable;

  String get _activeSchoolId =>
      (state.activeBranchId != null && state.activeBranchId!.trim().isNotEmpty)
          ? state.activeBranchId!.trim()
          : state.school.schoolCode.trim();

  void _attachRemoteStudentsStream(String schoolId) {
    _cancelRemoteSubscription();
    if (!_shouldUseRemoteAdapter || _isDisposed || schoolId.trim().isEmpty) {
      return;
    }
    final String? instructorFilter = state.currentRole == OskStaffRole.instructor
        ? state.currentInstructorId
        : null;
    _studentsSubscription = _remoteAdapter!
        .watchSchoolStudents(schoolId, instructorId: instructorFilter)
        .listen(
      (List<OskAdminStudentRecord> remoteStudents) {
        if (_isDisposed ||
            state.isDemoMode ||
            state.isDemoSession ||
            !state.isAuthenticated) {
          return;
        }
        state = state.copyWith(
          students: List<OskAdminStudentRecord>.unmodifiable(remoteStudents),
        );
        if (_rawRemoteSlots.isNotEmpty) {
          _syncScheduleSlotsFromRemote();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.error(
          'OskInstructorAuthController',
          'Błąd strumienia kursantów OSK: $error',
        );
      },
    );

    _instructorsSubscription =
        _remoteAdapter!.watchSchoolInstructors(schoolId).listen(
      (List<OskDrivingInstructorVehicle> remoteInstructors) {
        if (_isDisposed ||
            state.isDemoMode ||
            state.isDemoSession ||
            !state.isAuthenticated) {
          return;
        }
        final List<OskAdminStaffMemberOption> staffOptions = remoteInstructors
            .map(
              (OskDrivingInstructorVehicle inst) => OskAdminStaffMemberOption(
                id: inst.effectiveInstructorUid,
                displayName: inst.instructorName,
              ),
            )
            .toList(growable: false);
        state = state.copyWith(
          instructors:
              List<OskDrivingInstructorVehicle>.unmodifiable(remoteInstructors),
          availableInstructors:
              List<OskAdminStaffMemberOption>.unmodifiable(staffOptions),
        );
        if (_rawRemoteSlots.isNotEmpty) {
          _syncScheduleSlotsFromRemote();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.error(
          'OskInstructorAuthController',
          'Błąd strumienia instruktorów OSK: $error',
        );
      },
    );

    _scheduleSubscription = _remoteAdapter!
        .watchSchoolScheduleSlots(schoolId, instructorId: instructorFilter)
        .listen(
      (List<OskRemoteScheduleSlot> remoteSlots) {
        if (_isDisposed ||
            state.isDemoMode ||
            state.isDemoSession ||
            !state.isAuthenticated) {
          return;
        }
        _rawRemoteSlots = List<OskRemoteScheduleSlot>.from(remoteSlots);
        _syncScheduleSlotsFromRemote();
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.error(
          'OskInstructorAuthController',
          'Błąd strumienia grafiku OSK: $error',
        );
      },
    );
  }

  void _syncScheduleSlotsFromRemote() {
    final Map<String, OskDrivingInstructorVehicle> instByUid =
        <String, OskDrivingInstructorVehicle>{};
    for (final OskDrivingInstructorVehicle inst in state.instructors) {
      instByUid[inst.id] = inst;
      instByUid[inst.effectiveInstructorUid] = inst;
    }
    final Map<String, OskAdminStudentRecord> studentById =
        <String, OskAdminStudentRecord>{
      for (final OskAdminStudentRecord s in state.students) s.id: s,
    };

    final List<OskInstructorScheduleSlot> mapped = _rawRemoteSlots
        .map((OskRemoteScheduleSlot remote) {
          final OskDrivingInstructorVehicle? inst =
              instByUid[remote.instructorUid];
          final OskAdminStudentRecord? student =
              remote.studentId != null ? studentById[remote.studentId!] : null;
          final OskInstructorSlotStatus status = switch (remote.status) {
            'booked' => OskInstructorSlotStatus.booked,
            'completed' => OskInstructorSlotStatus.completed,
            _ => OskInstructorSlotStatus.free,
          };
          return OskInstructorScheduleSlot(
            id: remote.slotId,
            instructorId: inst?.id ?? remote.instructorUid,
            instructorUid: remote.instructorUid,
            instructorName: inst?.instructorName ?? 'Instruktor OSK',
            vehicleModel: inst?.carModel ?? 'Pojazd szkoleniowy',
            plateNumber: inst?.plateNumber ?? '',
            date: remote.date,
            window: remote.window,
            status: status,
            studentId: remote.studentId,
            studentName: student?.fullName,
            studentPhone: student?.phone,
            aiDiagnosticNote:
                (remote.notes != null && remote.notes!.isNotEmpty)
                    ? remote.notes
                    : null,
          );
        })
        .toList(growable: false)
      ..sort(
        (OskInstructorScheduleSlot a, OskInstructorScheduleSlot b) =>
            a.startDateTime.compareTo(b.startDateTime),
      );

    state = state.copyWith(
      scheduleSlots: List<OskInstructorScheduleSlot>.unmodifiable(mapped),
    );
  }

  /// Loguje właściciela lub instruktora OSK przez Firebase Auth (e-mail + hasło)
  /// oraz odczytuje przypisane szkoły użytkownika z `collectionGroup('members')`.
  Future<bool> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final String? validationError = OskAdminStateService.validateEmailAndPassword(
      email: email,
      password: password,
    );
    if (validationError != null) {
      state = state.copyWith(
        authError: validationError,
        isAuthenticated: false,
        isAuthLoading: false,
      );
      return false;
    }

    final OskAdminAuthGateway? gateway = _authGateway;
    if (gateway == null) {
      state = state.copyWith(
        authError:
            'Logowanie wymaga skonfigurowanego połączenia z Firebase Auth.',
        isAuthenticated: false,
        isAuthLoading: false,
      );
      return false;
    }

    state = state.copyWith(
      isAuthLoading: true,
      clearAuthError: true,
    );

    final OskAdminAuthGatewayResult result =
        await gateway.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    if (_isDisposed) {
      return false;
    }
    if (!result.success) {
      state = state.copyWith(
        isAuthLoading: false,
        isAuthenticated: false,
        authError: result.errorMessage ?? 'Nie udało się zalogować.',
      );
      return false;
    }

    _applyAuthenticatedGatewayResult(result);
    return true;
  }

  /// Rejestruje nowe konto właściciela OSK przez Firebase Auth (`createUserWithEmailAndPassword`
  /// lub `linkWithCredential`) i otwiera konfigurację pierwszej szkoły.
  Future<bool> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final String? validationError = OskAdminStateService.validateEmailAndPassword(
      email: email,
      password: password,
    );
    if (validationError != null) {
      state = state.copyWith(
        authError: validationError,
        isAuthenticated: false,
        isAuthLoading: false,
      );
      return false;
    }

    final OskAdminAuthGateway? gateway = _authGateway;
    if (gateway == null) {
      state = state.copyWith(
        authError:
            'Rejestracja wymaga skonfigurowanego połączenia z Firebase Auth.',
        isAuthenticated: false,
        isAuthLoading: false,
      );
      return false;
    }

    state = state.copyWith(
      isAuthLoading: true,
      clearAuthError: true,
    );

    final OskAdminAuthGatewayResult result =
        await gateway.registerWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
      displayName: displayName,
    );
    if (_isDisposed) {
      return false;
    }
    if (!result.success) {
      state = state.copyWith(
        isAuthLoading: false,
        isAuthenticated: false,
        authError: result.errorMessage ?? 'Nie udało się utworzyć konta OSK.',
      );
      return false;
    }

    _applyAuthenticatedGatewayResult(result);
    return true;
  }

  void _applyAuthenticatedGatewayResult(OskAdminAuthGatewayResult result) {
    _cancelRemoteSubscription();
    _assignmentsBySchoolId.clear();
    for (final OskMemberSchoolAssignment assignment in result.schools) {
      _assignmentsBySchoolId[assignment.schoolId] = assignment;
    }

    if (result.schools.isEmpty) {
      state = state.copyWith(
        isAuthenticated: true,
        isAuthLoading: false,
        needsSchoolSetup: true,
        isDemoMode: false,
        isDemoSession: false,
        authenticatedUid: result.uid,
        authenticatedEmail: result.email,
        membershipRole: OskStaffRole.owner,
        currentRole: OskStaffRole.owner,
        clearCurrentInstructorId: true,
        availableInstructors: const <OskAdminStaffMemberOption>[],
        school: const OskAdminSchoolProfile.empty(),
        availableBranches: const <OskAdminBranchOption>[],
        clearActiveBranchId: true,
        students: const <OskAdminStudentRecord>[],
        generatedVoucherCodes: const <String>[],
        voucherRecords: const <OskAdminVoucherRecord>[],
        scheduleSlots: const <OskInstructorScheduleSlot>[],
        activeTab: OskAdminTab.students,
        clearAuthError: true,
        clearStatusFilter: true,
        statusFeedback:
            'Konto ${result.email ?? ''} zostało zalogowane. Skonfiguruj swoją szkołę OSK.',
      );
      return;
    }

    final OskMemberSchoolAssignment primary = result.schools.first;
    final List<OskAdminBranchOption> branches = result.schools
        .map(
          (OskMemberSchoolAssignment a) => OskAdminBranchOption(
            schoolId: a.schoolId,
            branchName: a.profile.schoolName,
            city: a.profile.city,
            profile: a.profile,
          ),
        )
        .toList(growable: false);

    final String? resolvedInstructorId = primary.role == OskStaffRole.instructor
        ? (primary.assignedInstructorId?.trim().isNotEmpty == true
            ? primary.assignedInstructorId!.trim()
            : result.uid)
        : null;

    state = state.copyWith(
      isAuthenticated: true,
      isAuthLoading: false,
      needsSchoolSetup: false,
      isDemoMode: false,
      isDemoSession: false,
      authenticatedUid: result.uid,
      authenticatedEmail: result.email,
      membershipRole: primary.role,
      currentRole: primary.role,
      currentInstructorId: resolvedInstructorId,
      clearCurrentInstructorId: primary.role == OskStaffRole.owner,
      availableInstructors: primary.instructors,
      instructors: primary.fleetInstructors,
      school: primary.profile,
      availableBranches: branches,
      activeBranchId: primary.schoolId,
      students: const <OskAdminStudentRecord>[],
      generatedVoucherCodes: const <String>[],
      voucherRecords: const <OskAdminVoucherRecord>[],
      scheduleSlots: const <OskInstructorScheduleSlot>[],
      activeTab: OskAdminTab.students,
      clearAuthError: true,
      clearStatusFilter: true,
      statusFeedback: 'Zalogowano do panelu ${primary.profile.schoolName}.',
    );

    if (_prefs != null) {
      unawaited(
        _prefs!.setBool(OskAdminStateService.prefsKeyIsDemoSession, false),
      );
      unawaited(
        _prefs!.setBool(OskAdminStateService.prefsKeyProdAuthenticated, true),
      );
    }
    _attachRemoteStudentsStream(primary.schoolId);
  }

  /// Ładuje wstrzyknięte dane testowe w testach jednostkowych/widżetowych (bez danych demo w `lib/`).
  @visibleForTesting
  void seedDemoStateForTesting({
    required OskAdminSchoolProfile school,
    List<OskAdminStudentRecord> students = const <OskAdminStudentRecord>[],
    List<OskAdminVoucherRecord> voucherRecords =
        const <OskAdminVoucherRecord>[],
    List<OskInstructorScheduleSlot> scheduleSlots =
        const <OskInstructorScheduleSlot>[],
    List<OskAdminStaffMemberOption> instructors =
        const <OskAdminStaffMemberOption>[],
    List<OskDrivingInstructorVehicle> fleetInstructors =
        const <OskDrivingInstructorVehicle>[],
    bool isDemoSession = true,
    bool persistDemoFlag = false,
    OskStaffRole role = OskStaffRole.owner,
  }) {
    _cancelRemoteSubscription();
    final List<OskAdminStaffMemberOption> resolvedStaff = instructors.isNotEmpty
        ? instructors
        : fleetInstructors
            .map(
              (OskDrivingInstructorVehicle i) => OskAdminStaffMemberOption(
                id: i.effectiveInstructorUid,
                displayName: i.instructorName,
              ),
            )
            .toList(growable: false);
    state = state.copyWith(
      isAuthenticated: true,
      isAuthLoading: false,
      needsSchoolSetup: false,
      isDemoMode: isDemoSession,
      isDemoSession: isDemoSession,
      membershipRole: role,
      currentRole: role,
      clearCurrentInstructorId: role == OskStaffRole.owner,
      availableInstructors: List<OskAdminStaffMemberOption>.unmodifiable(
        resolvedStaff,
      ),
      instructors: List<OskDrivingInstructorVehicle>.unmodifiable(
        fleetInstructors,
      ),
      school: school,
      students: List<OskAdminStudentRecord>.unmodifiable(students),
      generatedVoucherCodes: voucherRecords
          .map((OskAdminVoucherRecord v) => v.code)
          .toList(growable: false),
      voucherRecords: List<OskAdminVoucherRecord>.unmodifiable(voucherRecords),
      scheduleSlots:
          List<OskInstructorScheduleSlot>.unmodifiable(scheduleSlots),
      activeTab: OskAdminTab.students,
      clearAuthError: true,
      clearStatusFilter: true,
      searchQuery: '',
    );
    if (persistDemoFlag && _prefs != null) {
      unawaited(
        _prefs!.setBool(OskAdminStateService.prefsKeyIsDemoSession, true),
      );
    }
  }

  /// Wywołuje Cloud Function `registerOskSchoolOwner`, opcjonalnie wysyła logo
  /// do Firebase Storage (`schools/{schoolId}/branding/logo.png`) oraz aktywuje
  /// nową szkołę OSK w stanie panelu.
  Future<OskSchoolOnboardingResult> completeSchoolOnboarding(
    OskSchoolOnboardingRequest request,
  ) async {
    final OskSchoolCloudGateway gateway =
        _schoolCloudGateway ?? OskSchoolCloudService.instance;
    final OskSchoolOnboardingResult result =
        await gateway.registerOskSchoolOwner(request);
    if (_isDisposed || !result.success) {
      return result;
    }

    final String schoolId = result.schoolId ?? '';
    final String schoolCode = result.schoolCode ?? schoolId;
    final String schoolName = result.schoolName ?? request.schoolName.trim();

    final OskAdminSchoolProfile profile = OskAdminSchoolProfile(
      schoolCode: schoolCode,
      schoolName: schoolName,
      nip: request.nip.trim(),
      registryNumber: request.registryNumber.trim(),
      city: request.city.trim(),
      address: request.address.trim(),
      phone: request.phone.trim(),
      googleMapsReviewUrl: request.googleMapsReviewUrl.trim(),
      logoUrl: result.logoUrl,
      leadInstructorName: request.leadInstructorName.trim().isNotEmpty
          ? request.leadInstructorName.trim()
          : (state.authenticatedEmail ?? 'Właściciel OSK'),
      wordCenterName: '',
      accentColorHex: request.accentColorHex,
    );

    final OskAdminBranchOption branch = OskAdminBranchOption(
      schoolId: schoolId,
      branchName: profile.schoolName,
      city: profile.city,
      profile: profile,
    );

    _assignmentsBySchoolId[schoolId] = OskMemberSchoolAssignment(
      schoolId: schoolId,
      role: OskStaffRole.owner,
      displayName: profile.leadInstructorName,
      profile: profile,
    );

    _cancelRemoteSubscription();
    state = state.copyWith(
      isAuthenticated: true,
      needsSchoolSetup: false,
      isDemoMode: false,
      isDemoSession: false,
      membershipRole: OskStaffRole.owner,
      currentRole: OskStaffRole.owner,
      clearCurrentInstructorId: true,
      school: profile,
      availableBranches: <OskAdminBranchOption>[branch],
      activeBranchId: schoolId,
      students: const <OskAdminStudentRecord>[],
      instructors: const <OskDrivingInstructorVehicle>[],
      availableInstructors: const <OskAdminStaffMemberOption>[],
      generatedVoucherCodes: const <String>[],
      voucherRecords: const <OskAdminVoucherRecord>[],
      scheduleSlots: const <OskInstructorScheduleSlot>[],
      activeTab: OskAdminTab.students,
      clearAuthError: true,
      clearStatusFilter: true,
      searchQuery: '',
      statusFeedback: 'Skonfigurowano szkołę OSK $schoolName (kod: $schoolCode).',
    );

    if (schoolId.isNotEmpty) {
      unawaited(
        KioskExamRegistryStore.saveConfig(
          KioskStationConfig(
            schoolId: schoolId,
            oskName: schoolName,
          ),
          prefs: _prefs,
        ),
      );
      _attachRemoteStudentsStream(schoolId);
    }

    final SharedPreferences? prefs = _prefs;
    if (prefs != null) {
      await prefs.setBool(OskAdminStateService.prefsKeyIsDemoSession, false);
      await prefs.setBool(OskAdminStateService.prefsKeyProdAuthenticated, true);
      await prefs.setString(
        OskAdminStateService.prefsKeyProdSchoolName,
        profile.schoolName,
      );
      await prefs.setString(
        OskAdminStateService.prefsKeyProdNip,
        profile.nip,
      );
      await prefs.setString(
        OskAdminStateService.prefsKeyProdRegistryNumber,
        profile.registryNumber,
      );
      await prefs.setString(
        OskAdminStateService.prefsKeyProdSchoolCode,
        profile.schoolCode,
      );
    }

    return result;
  }

  /// Przełącza panel na czystą produkcyjną bazę szkoły (Firestore / pusta baza)
  /// oraz zapisuje flagę `isDemoSession = false` w `SharedPreferences`.
  Future<void> switchToLiveProductionSchool({
    required String schoolName,
    required String nip,
    required String registryNumber,
  }) async {
    _cancelRemoteSubscription();
    final OskAdminState nextState =
        OskAdminStateService.switchToLiveProductionSchool(
      currentState: state,
      schoolName: schoolName,
      nip: nip,
      registryNumber: registryNumber,
    );
    state = nextState;
    _attachRemoteStudentsStream(_activeSchoolId);

    final SharedPreferences? prefs = _prefs;
    if (prefs != null) {
      await prefs.setBool(OskAdminStateService.prefsKeyIsDemoSession, false);
      await prefs.setBool(OskAdminStateService.prefsKeyProdAuthenticated, true);
      await prefs.setString(
        OskAdminStateService.prefsKeyProdSchoolName,
        nextState.school.schoolName,
      );
      await prefs.setString(
        OskAdminStateService.prefsKeyProdNip,
        nextState.school.nip,
      );
      await prefs.setString(
        OskAdminStateService.prefsKeyProdRegistryNumber,
        nextState.school.registryNumber,
      );
      await prefs.setString(
        OskAdminStateService.prefsKeyProdSchoolCode,
        nextState.school.schoolCode,
      );
    }
  }

  /// Wylogowuje instruktora lub właściciela z Panelu OSK.
  void logout() {
    _cancelRemoteSubscription();
    _assignmentsBySchoolId.clear();
    if (_prefs != null) {
      unawaited(
        _prefs!.setBool(OskAdminStateService.prefsKeyProdAuthenticated, false),
      );
    }
    if (_authGateway != null) {
      unawaited(_authGateway!.signOut());
    }
    state = OskAdminState.initial();
  }

  /// Zmienia aktywną rolę RBAC (`owner` ↔ `instructor`) oraz przypisanego instruktora.
  void setStaffRole({
    required OskStaffRole role,
    String? instructorId,
  }) {
    if (state.membershipRole == OskStaffRole.instructor &&
        role == OskStaffRole.owner) {
      state = state.copyWith(
        statusFeedback:
            'Konto instruktora nie posiada uprawnień właściciela OSK.',
      );
      return;
    }

    final String? fallbackInstructorId = state.currentInstructorId ??
        (state.availableInstructors.isNotEmpty
            ? state.availableInstructors.first.id
            : state.authenticatedUid);
    final String? resolvedInstructorId = role == OskStaffRole.instructor
        ? ((instructorId != null && instructorId.trim().isNotEmpty)
            ? instructorId.trim()
            : fallbackInstructorId)
        : null;

    final OskAdminState candidate = state.copyWith(
      currentRole: role,
      currentInstructorId: resolvedInstructorId,
      clearCurrentInstructorId: role == OskStaffRole.owner,
    );

    final OskAdminTab nextTab = candidate.canAccessTab(state.activeTab)
        ? state.activeTab
        : OskAdminTab.students;

    state = candidate.copyWith(
      activeTab: nextTab,
      clearStatusFilter: true,
      statusFeedback: role == OskStaffRole.instructor
          ? 'Przełączono widok na rolę: Instruktor (${resolvedInstructorId ?? ''}).'
          : 'Przełączono widok na rolę: Właściciel OSK.',
    );

    if (state.isAuthenticated && _shouldUseRemoteAdapter) {
      _attachRemoteStudentsStream(_activeSchoolId);
    }
  }

  /// Przełącza aktywny oddział OSK na podstawie przypisań z Firestore (`collectionGroup('members')`).
  void selectAssignedBranch(String schoolId) {
    final OskMemberSchoolAssignment? assignment =
        _assignmentsBySchoolId[schoolId];
    if (assignment == null) {
      final OskAdminBranchOption? option = state.availableBranches
          .cast<OskAdminBranchOption?>()
          .firstWhere(
            (OskAdminBranchOption? b) => b?.schoolId == schoolId,
            orElse: () => null,
          );
      if (option == null) return;
      applyTenantBranchData(
        branchId: option.schoolId,
        school: option.profile,
        students: const <OskAdminStudentRecord>[],
        voucherRecords: const <OskAdminVoucherRecord>[],
        scheduleSlots: const <OskInstructorScheduleSlot>[],
      );
      return;
    }

    final String? resolvedInstructorId = assignment.role == OskStaffRole.instructor
        ? (assignment.assignedInstructorId?.trim().isNotEmpty == true
            ? assignment.assignedInstructorId!.trim()
            : state.authenticatedUid)
        : null;

    state = state.copyWith(
      isAuthenticated: true,
      needsSchoolSetup: false,
      activeBranchId: assignment.schoolId,
      membershipRole: assignment.role,
      currentRole: assignment.role,
      currentInstructorId: resolvedInstructorId,
      clearCurrentInstructorId: assignment.role == OskStaffRole.owner,
      availableInstructors: assignment.instructors,
      school: assignment.profile,
      students: const <OskAdminStudentRecord>[],
      voucherRecords: const <OskAdminVoucherRecord>[],
      generatedVoucherCodes: const <String>[],
      scheduleSlots: const <OskInstructorScheduleSlot>[],
      activeTab: OskAdminTab.students,
      clearStatusFilter: true,
      searchQuery: '',
      statusFeedback:
          'Przełączono oddział na: ${assignment.profile.schoolName} (${assignment.profile.city}).',
    );
    if (_shouldUseRemoteAdapter) {
      _attachRemoteStudentsStream(assignment.schoolId);
    }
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
      needsSchoolSetup: false,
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
    if (_shouldUseRemoteAdapter) {
      _attachRemoteStudentsStream(branchId);
    }
  }

  /// Zmienia aktywną zakładkę roboczą Panelu OSK zgodnie z uprawnieniami RBAC.
  void selectTab(OskAdminTab tab) {
    if (!state.canAccessTab(tab)) {
      state = state.copyWith(
        statusFeedback:
            'Brak uprawnień dla roli ${state.currentRole.labelPl} do zakładki ${tab.shortLabel}.',
      );
      return;
    }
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

  String _resolveInstructorNameById(String? instructorId) {
    if (instructorId != null && instructorId.trim().isNotEmpty) {
      for (final OskAdminStaffMemberOption item in state.availableInstructors) {
        if (item.id == instructorId.trim()) {
          return item.displayName;
        }
      }
    }
    return state.school.leadInstructorName.trim().isNotEmpty
        ? state.school.leadInstructorName.trim()
        : 'Instruktor OSK';
  }

  /// Ręcznie dodaje nowego kursanta z biura OSK i przypisuje mu kod dostępu.
  OskAdminStudentRecord addStudent({
    required String fullName,
    required String pkkNumber,
    String category = 'B',
    String languageCode = 'PL',
    String groupName = '',
    String phone = '',
    String email = '',
    String? assignedInstructor,
    String? assignedInstructorId,
    String? customAccessCode,
  }) {
    final String cleanName = fullName.trim();
    final String cleanPkk = pkkNumber.trim();
    final String cleanCat = category.trim().toUpperCase();
    final String cleanLang = languageCode.trim().toUpperCase();
    final String cleanGroup =
        groupName.trim().isEmpty ? 'Kat. $cleanCat' : groupName.trim();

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

    final String resolvedInstructorName = (assignedInstructor != null &&
            assignedInstructor.trim().isNotEmpty)
        ? assignedInstructor.trim()
        : (state.currentRole == OskStaffRole.instructor
            ? _resolveInstructorNameById(state.currentInstructorId)
            : _resolveInstructorNameById(null));
    final String resolvedInstructorId =
        (assignedInstructorId != null && assignedInstructorId.trim().isNotEmpty)
            ? assignedInstructorId.trim()
            : (state.currentRole == OskStaffRole.instructor &&
                    (state.currentInstructorId?.trim().isNotEmpty ?? false)
                ? state.currentInstructorId!.trim()
                : OskAdminStateService.normalizeInstructorId(
                    resolvedInstructorName,
                  ));

    final int nextSeq = state.students.length + 1;
    final OskAdminStudentRecord created = OskAdminStudentRecord(
      id: 'STU-${nextSeq.toString().padLeft(3, '0')}-$_voucherSequence',
      fullName: cleanName,
      pkkNumber: cleanPkk,
      phone: phone.trim(),
      email: email.trim(),
      languageCode: cleanLang,
      category: cleanCat,
      groupName: cleanGroup,
      completedModules: 0,
      studyHoursCompleted: 0.0,
      internalExamScore: null,
      internalExamAttempts: 0,
      lastActivityDaysAgo: 0,
      weakestTopic: 'Nowy kursant – Moduł 1 (Start)',
      assignedInstructor: resolvedInstructorName,
      assignedInstructorId: resolvedInstructorId,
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

  /// Masowo importuje zwalidowanych kursantów z CSV / TSV z opcjonalnym generowaniem voucherów.
  List<OskAdminStudentRecord> addStudentsBulk({
    required List<BulkStudentImportRow> rows,
    String? overrideGroupName,
    bool generateVouchers = true,
  }) {
    if (rows.isEmpty) {
      return const <OskAdminStudentRecord>[];
    }

    final Set<String> existingPkks = state.students
        .map(
          (OskAdminStudentRecord s) =>
              OskAdminBulkImportService.normalizePkk(s.pkkNumber),
        )
        .where((String pkk) => pkk.isNotEmpty)
        .toSet();

    final Set<String> existingCodes = state.voucherRecords
        .map((OskAdminVoucherRecord r) => r.code)
        .toSet()
      ..addAll(state.generatedVoucherCodes);

    final String schoolShort =
        OskAdminStateService.normalizeSchoolShortCode(state.school.schoolCode);
    final String resolvedInstructorName =
        state.currentRole == OskStaffRole.instructor
            ? _resolveInstructorNameById(state.currentInstructorId)
            : _resolveInstructorNameById(null);
    final String resolvedInstructorId =
        (state.currentRole == OskStaffRole.instructor &&
                (state.currentInstructorId?.trim().isNotEmpty ?? false))
            ? state.currentInstructorId!.trim()
            : OskAdminStateService.normalizeInstructorId(
                resolvedInstructorName,
              );

    final DateTime now = DateTime.now();
    final List<OskAdminStudentRecord> createdStudents =
        <OskAdminStudentRecord>[];
    final List<OskAdminVoucherRecord> createdVouchers =
        <OskAdminVoucherRecord>[];
    final List<String> createdCodes = <String>[];

    int nextSeq = state.students.length;
    final String? cleanOverrideGroup =
        (overrideGroupName != null && overrideGroupName.trim().isNotEmpty)
            ? overrideGroupName.trim()
            : null;

    for (final BulkStudentImportRow row in rows) {
      final String cleanPkk =
          OskAdminBulkImportService.normalizePkk(row.pkkNumber);
      if (!row.isValid ||
          !OskAdminBulkImportService.pkkRegex.hasMatch(cleanPkk) ||
          existingPkks.contains(cleanPkk)) {
        continue;
      }
      existingPkks.add(cleanPkk);

      final String cleanName = row.fullName.trim();
      if (cleanName.length < 3) {
        continue;
      }

      final String cleanCat = OskAdminBulkImportService.supportedCategories
              .contains(row.category.trim().toUpperCase())
          ? row.category.trim().toUpperCase()
          : 'B';
      final String cleanLang = OskAdminBulkImportService.supportedLanguages
              .contains(row.languageCode.trim().toUpperCase())
          ? row.languageCode.trim().toUpperCase()
          : 'PL';
      final String cleanGroup = cleanOverrideGroup ??
          (row.groupName.trim().isEmpty
              ? 'Kat. $cleanCat'
              : row.groupName.trim());

      String? assignedCode;
      if (generateVouchers) {
        final LicenseCategory licenseCategory = LicenseCategory.values.firstWhere(
          (LicenseCategory c) => c.code == cleanCat,
          orElse: () => LicenseCategory.b,
        );
        String code;
        do {
          _voucherSequence++;
          code = OskVoucherService.generateBatchVoucherCode(
            schoolId: schoolShort,
            sequenceIndex: _voucherSequence,
            category: licenseCategory,
            durationDays: 180,
          );
        } while (existingCodes.contains(code));
        existingCodes.add(code);
        assignedCode = code;
        createdCodes.add(code);
        createdVouchers.add(
          OskAdminVoucherRecord(
            code: code,
            category: cleanCat,
            durationDays: 180,
            groupName: cleanGroup,
            status: OskAdminVoucherStatus.active,
            createdAt: now,
            activatedAt: now,
            expiresAt: now.add(const Duration(days: 180)),
            assignedStudentName: cleanName,
            assignedStudentPkk: cleanPkk,
          ),
        );
      } else {
        _voucherSequence++;
      }

      nextSeq++;
      createdStudents.add(
        OskAdminStudentRecord(
          id: 'STU-${nextSeq.toString().padLeft(3, '0')}-$_voucherSequence',
          fullName: cleanName,
          pkkNumber: cleanPkk,
          phone: row.phone.trim(),
          email: row.email.trim(),
          languageCode: cleanLang,
          category: cleanCat,
          groupName: cleanGroup,
          completedModules: 0,
          studyHoursCompleted: 0.0,
          internalExamScore: null,
          internalExamAttempts: 0,
          lastActivityDaysAgo: 0,
          weakestTopic: 'Nowy kursant – Moduł 1 (Start)',
          assignedInstructor: resolvedInstructorName,
          assignedInstructorId: resolvedInstructorId,
          enrolledAt: now,
          accessCode: assignedCode,
          topTrapsMastered: 0,
        ),
      );
    }

    if (createdStudents.isEmpty) {
      state = state.copyWith(
        statusFeedback:
            'Nie zaimportowano żadnego kursanta (brak poprawnych lub unikalnych numerów PKK).',
      );
      return const <OskAdminStudentRecord>[];
    }

    final int updatedAvailable = generateVouchers
        ? (state.school.availableVouchersCount - createdStudents.length)
            .clamp(0, state.school.totalVouchersPool + createdStudents.length)
        : state.school.availableVouchersCount;

    state = state.copyWith(
      students: <OskAdminStudentRecord>[
        ...createdStudents,
        ...state.students,
      ],
      generatedVoucherCodes: generateVouchers
          ? <String>[...createdCodes, ...state.generatedVoucherCodes]
          : state.generatedVoucherCodes,
      voucherRecords: generateVouchers
          ? <OskAdminVoucherRecord>[...createdVouchers, ...state.voucherRecords]
          : state.voucherRecords,
      school: state.school.copyWith(
        availableVouchersCount: updatedAvailable,
      ),
      statusFeedback: generateVouchers
          ? 'Zaimportowano ${createdStudents.length} kursantów i wygenerowano ${createdCodes.length} kodów voucherów OSK.'
          : 'Zaimportowano ${createdStudents.length} kursantów z CSV / PKK.',
    );

    return List<OskAdminStudentRecord>.unmodifiable(createdStudents);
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
    if (_shouldUseRemoteAdapter) {
      unawaited(
        _remoteAdapter!.assignHomeworkRemote(
          schoolId: _activeSchoolId,
          studentId: student.id,
          instructorId:
              state.currentInstructorId ?? student.effectiveAssignedInstructorId,
          instructorName: _resolveInstructorNameById(state.currentInstructorId),
          taskDescription: cleanTask,
        ),
      );
    }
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

  /// Generuje paczkę jednorazowych kodów dostępu OSK po stronie serwera
  /// przez Cloud Function `issueOskVoucherBatch` i aktualizuje stan panelu.
  Future<List<OskAdminVoucherRecord>> issueStudentVoucherBatch({
    int count = 5,
    String category = 'B',
    int durationDays = 90,
    String? groupName,
    OskVoucherService? voucherService,
  }) async {
    if (state.isDemoSession || state.isDemoMode) {
      return generateStudentVouchers(
        count: count,
        category: category,
        durationDays: durationDays,
        groupName: groupName,
      );
    }

    final String targetSchoolId = _activeSchoolId;
    if (targetSchoolId.isEmpty) {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.invalidFormat,
        messagePl:
            'Brak aktywnego identyfikatora szkoły OSK. Skonfiguruj profil szkoły.',
      );
    }

    final int safeCount = count.clamp(1, 100);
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

    final OskIssueVoucherBatchResult batchResult =
        await (voucherService ?? OskVoucherService.instance).issueVoucherBatch(
      schoolId: targetSchoolId,
      count: safeCount,
      category: licenseCategory,
      durationDays: safeDuration,
      batchLabel: cleanGroup,
    );

    final DateTime now = DateTime.now();
    final List<OskAdminVoucherRecord> createdRecords = batchResult.codes
        .map(
          (OskIssuedVoucherItem item) => OskAdminVoucherRecord(
            code: item.code,
            category: item.licenseCategory.code,
            durationDays: item.durationDays,
            groupName: cleanGroup,
            status: OskAdminVoucherStatus.free,
            createdAt: now,
            expiresAt: item.expiresAt,
          ),
        )
        .toList(growable: false);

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
        availableVouchersCount: batchResult.remainingAvailableVouchers,
      ),
      activeTab: OskAdminTab.vouchers,
      statusFeedback:
          'Wygenerowano na serwerze ${createdRecords.length} nowych kodów PRO (Kat. ${licenseCategory.code}, $safeDuration dni${cleanGroup != null ? ', grupa: $cleanGroup' : ''}).',
    );
    return createdRecords;
  }

  /// Generuje paczkę nowych kodów dostępu OSK lokalnie (do testów jednostkowych i podglądu).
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
    final bool isDemo = state.isDemoSession || state.isDemoMode;
    final String prefix =
        isDemo ? '[DEMO — NIE DO PRZEDŁOŻENIA W STAROSTWIE] ' : '';
    final String summary =
        '${prefix}Raport Starostwa (${state.school.registryNumber}): '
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

  /// Dodaje lub aktualizuje instruktora i przypisany pojazd szkoleniowy
  /// w stanie panelu oraz w kolekcji `schools/{schoolId}/instructors/{id}`.
  Future<void> saveInstructor(OskDrivingInstructorVehicle instructor) async {
    final String cleanName = instructor.instructorName.trim();
    final String cleanCar = instructor.carModel.trim();
    final String cleanPlate = instructor.plateNumber.trim().toUpperCase();
    if (cleanName.isEmpty || cleanCar.isEmpty || cleanPlate.isEmpty) {
      return;
    }

    final String resolvedId = instructor.id.trim().isNotEmpty
        ? instructor.id.trim()
        : 'inst_${DateTime.now().millisecondsSinceEpoch}';
    final OskDrivingInstructorVehicle normalized = instructor.copyWith(
      id: resolvedId,
      instructorName: cleanName,
      carModel: cleanCar,
      plateNumber: cleanPlate,
    );

    final List<OskDrivingInstructorVehicle> nextList =
        List<OskDrivingInstructorVehicle>.from(state.instructors);
    final int existingIdx = nextList.indexWhere(
      (OskDrivingInstructorVehicle item) => item.id == resolvedId,
    );
    if (existingIdx >= 0) {
      nextList[existingIdx] = normalized;
    } else {
      nextList.add(normalized);
    }

    final List<OskAdminStaffMemberOption> nextStaff = nextList
        .map(
          (OskDrivingInstructorVehicle item) => OskAdminStaffMemberOption(
            id: item.effectiveInstructorUid,
            displayName: item.instructorName,
          ),
        )
        .toList(growable: false);

    state = state.copyWith(
      instructors: List<OskDrivingInstructorVehicle>.unmodifiable(nextList),
      availableInstructors:
          List<OskAdminStaffMemberOption>.unmodifiable(nextStaff),
      statusFeedback: existingIdx >= 0
          ? 'Zaktualizowano instruktora $cleanName ($cleanCar • $cleanPlate).'
          : 'Dodano instruktora $cleanName ($cleanCar • $cleanPlate) do floty OSK.',
    );

    if (_shouldUseRemoteAdapter) {
      await _remoteAdapter!.upsertInstructorRemote(
        schoolId: _activeSchoolId,
        instructor: normalized,
      );
    }
  }

  /// Usuwa instruktora i pojazd z floty szkoły oraz z `schools/{schoolId}/instructors/{id}`.
  Future<void> removeInstructor(String instructorId) async {
    final String cleanId = instructorId.trim();
    if (cleanId.isEmpty) return;

    final List<OskDrivingInstructorVehicle> nextList = state.instructors
        .where((OskDrivingInstructorVehicle item) => item.id != cleanId)
        .toList(growable: false);
    final List<OskAdminStaffMemberOption> nextStaff = nextList
        .map(
          (OskDrivingInstructorVehicle item) => OskAdminStaffMemberOption(
            id: item.effectiveInstructorUid,
            displayName: item.instructorName,
          ),
        )
        .toList(growable: false);

    state = state.copyWith(
      instructors: List<OskDrivingInstructorVehicle>.unmodifiable(nextList),
      availableInstructors:
          List<OskAdminStaffMemberOption>.unmodifiable(nextStaff),
      statusFeedback: 'Usunięto instruktora z floty OSK.',
    );

    if (_shouldUseRemoteAdapter) {
      await _remoteAdapter!.deleteInstructorRemote(
        schoolId: _activeSchoolId,
        instructorId: cleanId,
      );
    }
  }

  /// Wystawia pojedynczy wolny 2-godzinny termin jazdy w `schools/{schoolId}/schedule/{slotId}`.
  int publishSingleFreeSlot({
    required String instructorId,
    required DateTime date,
    required OskBookingTimeWindow window,
  }) {
    final OskDrivingInstructorVehicle? inst = state.instructors
        .cast<OskDrivingInstructorVehicle?>()
        .firstWhere(
          (OskDrivingInstructorVehicle? i) => i?.id == instructorId,
          orElse: () => null,
        );
    if (inst == null) {
      state = state.copyWith(
        statusFeedback: 'Wybierz instruktora przed wystawieniem terminu.',
      );
      return 0;
    }

    final DateTime normalizedDate = DateTime(date.year, date.month, date.day);
    final String dateKey =
        '${normalizedDate.year.toString().padLeft(4, '0')}-${normalizedDate.month.toString().padLeft(2, '0')}-${normalizedDate.day.toString().padLeft(2, '0')}';
    final String uniqueKey = '${inst.id}_${dateKey}_${window.id}';

    final bool exists = state.scheduleSlots.any(
      (OskInstructorScheduleSlot s) => s.uniqueSlotKey == uniqueKey,
    );
    if (exists) {
      state = state.copyWith(
        statusFeedback: 'Wybrane okienko ${window.label} ($dateKey) jest już w grafiku.',
      );
      return 0;
    }

    final OskInstructorScheduleSlot created = OskInstructorScheduleSlot(
      id: 'slot_$uniqueKey',
      instructorId: inst.id,
      instructorUid: inst.effectiveInstructorUid,
      instructorName: inst.instructorName,
      vehicleModel: inst.carModel,
      plateNumber: inst.plateNumber,
      date: normalizedDate,
      window: window,
      status: OskInstructorSlotStatus.free,
    );

    final List<OskInstructorScheduleSlot> merged = <OskInstructorScheduleSlot>[
      ...state.scheduleSlots,
      created,
    ]..sort(
        (OskInstructorScheduleSlot a, OskInstructorScheduleSlot b) =>
            a.startDateTime.compareTo(b.startDateTime),
      );

    state = state.copyWith(
      scheduleSlots: merged,
      statusFeedback:
          'Wystawiono termin ${window.label} ($dateKey) dla ${inst.instructorName}.',
    );

    if (_shouldUseRemoteAdapter) {
      unawaited(
        _remoteAdapter!.publishScheduleSlotsRemote(
          schoolId: _activeSchoolId,
          slots: <OskInstructorScheduleSlot>[created],
        ),
      );
    }
    return 1;
  }

  /// Usuwa wolne (niezarezerwowane) okienko z grafiku oraz z `schools/{schoolId}/schedule/{slotId}`.
  Future<void> deleteOpenScheduleSlot(String slotId) async {
    final String cleanId = slotId.trim();
    if (cleanId.isEmpty) return;

    final int idx = state.scheduleSlots.indexWhere(
      (OskInstructorScheduleSlot s) => s.id == cleanId,
    );
    if (idx < 0 || state.scheduleSlots[idx].status != OskInstructorSlotStatus.free) {
      return;
    }

    final List<OskInstructorScheduleSlot> nextSlots =
        List<OskInstructorScheduleSlot>.from(state.scheduleSlots)..removeAt(idx);
    state = state.copyWith(
      scheduleSlots: List<OskInstructorScheduleSlot>.unmodifiable(nextSlots),
      statusFeedback: 'Usunięto wolny termin z grafiku jazd.',
    );

    if (_shouldUseRemoteAdapter) {
      await _remoteAdapter!.deleteScheduleSlotRemote(
        schoolId: _activeSchoolId,
        slotId: cleanId,
      );
    }
  }

  /// Jednym kliknięciem wystawia wolne 2-godzinne terminy jazd na cały bieżący tydzień
  /// (Pon–Pt lub kolejne 5 dni roboczych) dla wybranego instruktora lub wszystkich instruktorów.
  int publishWeeklyFreeSlots({
    String? instructorId,
    DateTime? weekStart,
  }) {
    if (state.instructors.isEmpty) {
      state = state.copyWith(
        statusFeedback:
            'Dodaj najpierw instruktora i samochód szkoleniowy, aby wystawić terminy.',
      );
      return 0;
    }

    final DateTime now = DateTime.now();
    final DateTime baseDay = weekStart != null
        ? DateTime(weekStart.year, weekStart.month, weekStart.day)
        : DateTime(now.year, now.month, now.day);

    final List<OskDrivingInstructorVehicle> targets = instructorId == null
        ? state.instructors.where((OskDrivingInstructorVehicle i) => i.active).toList(growable: false)
        : state.instructors
            .where((OskDrivingInstructorVehicle i) => i.id == instructorId && i.active)
            .toList(growable: false);

    if (targets.isEmpty) {
      state = state.copyWith(
        statusFeedback: 'Brak aktywnych instruktorów dla wybranego filtra.',
      );
      return 0;
    }

    final Set<String> existingKeys = state.scheduleSlots
        .map((OskInstructorScheduleSlot s) => s.uniqueSlotKey)
        .toSet();
    final List<OskInstructorScheduleSlot> created =
        <OskInstructorScheduleSlot>[];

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
              id: 'slot_$uniqueKey',
              instructorId: inst.id,
              instructorUid: inst.effectiveInstructorUid,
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

    if (_shouldUseRemoteAdapter) {
      unawaited(
        _remoteAdapter!.publishScheduleSlotsRemote(
          schoolId: _activeSchoolId,
          slots: created,
        ),
      );
    }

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

    if (_shouldUseRemoteAdapter) {
      await _remoteAdapter!.signPracticalLessonRemote(
        schoolId: _activeSchoolId,
        completedSlot: updatedSlot,
        studentId: studentKey,
        addedHours: addedHours,
      );
    }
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
