import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_announcements_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_school_database_backup_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOskBackupPlatformGateway implements OskBackupPlatformGateway {
  String? lastWrittenFileName;
  String? lastWrittenJson;
  String? clipboardText;
  String? pickedContent;

  @override
  Future<String> writeBackupFile({
    required String fileName,
    required String jsonContent,
  }) async {
    lastWrittenFileName = fileName;
    lastWrittenJson = jsonContent;
    return '/tmp/$fileName';
  }

  @override
  Future<ShareResultStatus> shareBackupFile({
    required String filePath,
    required String fileName,
    required String subject,
    Rect? sharePositionOrigin,
  }) async {
    return ShareResultStatus.success;
  }

  @override
  Future<String?> pickBackupFileContent() async => pickedContent;

  @override
  Future<void> writeClipboardText(String text) async {
    clipboardText = text;
  }

  @override
  Future<String?> readClipboardText() async => clipboardText;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskSchoolDatabaseBackupService', () {
    late SharedPreferences prefs;
    late _FakeOskBackupPlatformGateway fakeGateway;
    late OskSchoolDatabaseBackupService backupService;
    late OskSchoolAnnouncementsService announcementsService;
    late OskSchoolBrandingRegistry brandingRegistry;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      fakeGateway = _FakeOskBackupPlatformGateway();
      backupService = OskSchoolDatabaseBackupService.forTesting(
        platformGateway: fakeGateway,
      );
      announcementsService = OskSchoolAnnouncementsService.forTesting(
        prefs: prefs,
      );
      brandingRegistry = OskSchoolBrandingRegistry.detached();
    });

    test(
      'eksportuje pełną bazę szkoły, weryfikuje SHA-256 i w 100% odtwarza po wyczyszczeniu',
      () async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        final OskInstructorAuthController adminController =
            container.read(oskAdminStateProvider.notifier);

        // 1. Przygotuj pełną bazę szkoły jazdy: branding, kursanci, kody, grupy, grafik, ogłoszenia, protokoły
        const OskAdminSchoolProfile schoolProfile = OskAdminSchoolProfile(
          schoolCode: 'OSK-EXPERT-WAW',
          schoolName: 'OSK Expert Warszawa',
          registryNumber: '00421464P',
          city: 'Warszawa',
          address: 'ul. Marszałkowska 84/12, Warszawa',
          leadInstructorName: 'Marek Kowalczyk',
          wordCenterName: 'WORD Warszawa Odlewnicza',
          accentColorHex: 0xFF10B981,
          availableVouchersCount: 15,
          totalVouchersPool: 30,
        );

        const OskSchoolBrandingModel schoolBranding = OskSchoolBrandingModel(
          schoolId: 'OSK-EXPERT-WAW',
          schoolName: 'OSK Expert Warszawa',
          city: 'Warszawa',
          oskRegistryNumber: '00421464P',
          phoneNumber: '+48 22 100 20 30',
          email: 'biuro@oskexpert.pl',
          websiteUrl: 'https://oskexpert.pl',
          address: 'ul. Marszałkowska 84/12, Warszawa',
          leadInstructorName: 'Marek Kowalczyk',
          accentColorHex: 0xFF10B981,
          logoInitials: 'EW',
        );

        final List<OskAdminStudentRecord> students = <OskAdminStudentRecord>[
          OskAdminStudentRecord(
            id: 'STU-101',
            fullName: 'Anna Nowakowska',
            pkkNumber: '0261104892103456701',
            phone: '+48 500 111 222',
            email: 'anna@example.pl',
            languageCode: 'PL',
            category: 'B',
            groupName: 'Grupa B-11/2026',
            completedModules: 15,
            totalModules: 15,
            studyHoursCompleted: 26.5,
            internalExamScore: 72,
            internalExamAttempts: 1,
            lastActivityDaysAgo: 0,
            weakestTopic: 'Skrzyżowania z ruchem okrężnym',
            assignedInstructor: 'Marek Kowalczyk',
            enrolledAt: DateTime(2026, 10, 1),
            accessCode: 'OSK-EXPERT-B180-001A',
            topTrapsMastered: 92,
            internalExamUnlocked: true,
            practicalDrivesApproved: true,
            practicalHoursCompleted: 12.0,
          ),
          OskAdminStudentRecord(
            id: 'STU-102',
            fullName: 'Oleh Kovalenko',
            pkkNumber: '0261104892103456702',
            phone: '+48 500 333 444',
            email: 'oleh@example.pl',
            languageCode: 'UA',
            category: 'B',
            groupName: 'Grupa B-11/2026',
            completedModules: 9,
            totalModules: 15,
            studyHoursCompleted: 14.0,
            internalExamScore: null,
            internalExamAttempts: 0,
            lastActivityDaysAgo: 2,
            weakestTopic: 'Znaki zakazu i nakazu',
            assignedInstructor: 'Tomasz Zieliński',
            enrolledAt: DateTime(2026, 10, 15),
            accessCode: 'OSK-EXPERT-B180-002B',
          ),
        ];

        final List<OskAdminVoucherRecord> vouchers = <OskAdminVoucherRecord>[
          OskAdminVoucherRecord(
            code: 'OSK-EXPERT-B180-001A',
            category: 'B',
            durationDays: 180,
            groupName: 'Grupa B-11/2026',
            status: OskAdminVoucherStatus.active,
            createdAt: DateTime(2026, 10, 1),
            activatedAt: DateTime(2026, 10, 2),
            expiresAt: DateTime(2027, 3, 31),
            assignedStudentName: 'Anna Nowakowska',
            assignedStudentPkk: '0261104892103456701',
          ),
          OskAdminVoucherRecord(
            code: 'OSK-EXPERT-B180-003C',
            category: 'B',
            durationDays: 180,
            groupName: 'Grupa B-11/2026',
            status: OskAdminVoucherStatus.free,
            createdAt: DateTime(2026, 10, 5),
          ),
        ];

        final List<OskCourseGroupModel> groups = <OskCourseGroupModel>[
          OskCourseGroupModel(
            groupId: 'GRP-2026-11',
            groupName: 'Grupa B-11/2026',
            licenseCategory: 'B',
            trainingMode: OskCourseTrainingMode.hybrid,
            lecturerName: 'Marek Kowalczyk',
            startDate: DateTime(2026, 10, 1),
            plannedEndDate: DateTime(2026, 10, 31),
            studentIds: const <String>['STU-101', 'STU-102'],
            scheduleSessions: <OskGroupScheduleSession>[
              OskGroupScheduleSession(
                sessionNumber: 1,
                moduleNumber: 1,
                moduleTitle: 'Zasady ogólne i definicje PoRD',
                date: DateTime(2026, 10, 1),
                isCompleted: true,
              ),
            ],
          ),
        ];

        final List<OskInstructorScheduleSlot> scheduleSlots =
            <OskInstructorScheduleSlot>[
          OskInstructorScheduleSlot(
            id: 'slot_1',
            instructorId: 'inst_marek',
            instructorName: 'Marek Kowalczyk',
            vehicleModel: 'Toyota Yaris',
            plateNumber: 'WX 4512A',
            date: DateTime(2026, 11, 23),
            window: OskBookingTimeWindow.slot10_12,
            status: OskInstructorSlotStatus.booked,
            studentId: 'STU-101',
            studentName: 'Anna Nowakowska',
            studentPhone: '+48 500 111 222',
          ),
        ];

        await announcementsService.publishAnnouncement(
          type: OskAnnouncementType.firstAid,
          title: 'Zajęcia z Pierwszej Pomocy RKO',
          body: 'Obowiązkowe ćwiczenia w sali A o 17:00.',
          targetGroupName: 'Grupa B-11/2026',
          schoolName: schoolProfile.schoolName,
        );

        final KioskExamRecord protocol1 = KioskExamRecord(
          id: 'PROT-2026-001',
          studentName: 'Anna Nowakowska',
          studentPkkOrCode: '0261104892103456701',
          licenseCategoryCode: 'B',
          score: 72,
          maxPoints: 74,
          passed: true,
          durationSeconds: 1120,
          completedAt: DateTime(2026, 11, 10, 14, 30),
          protocolNumber: 'OSK/2026/1110/001',
          oskName: schoolProfile.schoolName,
        );
        await KioskExamRegistryStore.saveRecords(
          <KioskExamRecord>[protocol1],
          prefs: prefs,
        );

        adminController.applyRestoredBackupState(
          school: schoolProfile,
          students: students,
          generatedVoucherCodes: vouchers.map((v) => v.code).toList(),
          voucherRecords: vouchers,
          scheduleSlots: scheduleSlots,
        );

        // 2. Eksport pełnej bazy szkoły (.oskbackup)
        final OskSchoolDatabaseBackupExportResult exportResult =
            await backupService.exportAndShareSchoolBackup(
          adminState: container.read(oskAdminStateProvider),
          courseGroups: groups,
          announcements: announcementsService.announcements,
          internalExamProtocols: <KioskExamRecord>[protocol1],
          schoolBranding: schoolBranding,
          prefs: prefs,
        );

        expect(exportResult.fileName, endsWith('.oskbackup'));
        expect(exportResult.checksumSha256, hasLength(64));
        expect(exportResult.studentsCount, 2);
        expect(exportResult.vouchersCount, 2);
        expect(exportResult.groupsCount, 1);
        expect(exportResult.scheduleSlotsCount, 1);
        expect(exportResult.announcementsCount, 1);
        expect(exportResult.protocolsCount, 1);
        expect(fakeGateway.clipboardText, exportResult.jsonContent);
        expect(fakeGateway.lastWrittenJson, exportResult.jsonContent);

        // 3. Weryfikacja sumy kontrolnej SHA-256 i odrzucenie zmodyfikowanego pliku
        final OskSchoolDatabaseBackupPackage verified =
            backupService.parseAndVerifyBackupJson(exportResult.jsonContent);
        expect(verified.checksumSha256, exportResult.checksumSha256);

        final Map<String, Object?> tamperedMap =
            jsonDecode(exportResult.jsonContent) as Map<String, Object?>;
        final Map<String, Object?> tamperedPayload =
            Map<String, Object?>.from(
          tamperedMap['payload']! as Map<String, Object?>,
        );
        final List<Object?> tamperedStudents =
            List<Object?>.from(tamperedPayload['students']! as List<Object?>);
        final Map<String, Object?> firstStudent = Map<String, Object?>.from(
          tamperedStudents.first! as Map<String, Object?>,
        );
        firstStudent['internalExamScore'] = 74; // manipulacja wyniku egzaminu!
        tamperedStudents[0] = firstStudent;
        tamperedPayload['students'] = tamperedStudents;
        tamperedMap['payload'] = tamperedPayload;

        expect(
          () => backupService.parseAndVerifyBackupJson(jsonEncode(tamperedMap)),
          throwsA(
            isA<OskSchoolBackupValidationException>().having(
              (OskSchoolBackupValidationException e) => e.code,
              'code',
              OskSchoolBackupValidationErrorCode.invalidChecksum,
            ),
          ),
        );

        // 4. Wyczyść całą bazę (symulacja nowego laptopa lub resetu)
        adminController.applyRestoredBackupState(
          school: OskAdminState.initial().school.copyWith(
                schoolCode: 'EMPTY',
                schoolName: 'Pusta Baza',
              ),
          students: const <OskAdminStudentRecord>[],
          generatedVoucherCodes: const <String>[],
          voucherRecords: const <OskAdminVoucherRecord>[],
          scheduleSlots: const <OskInstructorScheduleSlot>[],
        );
        await announcementsService.replaceAnnouncements(
          const <OskSchoolAnnouncement>[],
        );
        await KioskExamRegistryStore.clearRecords(prefs: prefs);
        await prefs.remove(OskSchoolDatabaseBackupService.prefsGroupsKey);

        expect(container.read(oskAdminStateProvider).students, isEmpty);
        expect(container.read(oskAdminStateProvider).voucherRecords, isEmpty);
        expect(announcementsService.announcements, isEmpty);
        expect(await KioskExamRegistryStore.loadRecords(prefs: prefs), isEmpty);

        // 5. Odtwórz 100% bazy z kopii zapasowej (.oskbackup)
        final OskSchoolDatabaseBackupRestoreResult restoreResult =
            await backupService.importFromJsonString(
          rawJson: exportResult.jsonContent,
          currentAdminState: container.read(oskAdminStateProvider),
          mode: OskBackupRestoreMode.replace,
          adminController: adminController,
          announcementsService: announcementsService,
          brandingRegistry: brandingRegistry,
          prefs: prefs,
        );

        expect(restoreResult.studentsCount, 2);
        expect(restoreResult.vouchersCount, 2);
        expect(restoreResult.groupsCount, 1);
        expect(restoreResult.scheduleSlotsCount, 1);
        expect(restoreResult.announcementsCount, 1);
        expect(restoreResult.protocolsCount, 1);

        final OskAdminState restoredState =
            container.read(oskAdminStateProvider);
        expect(restoredState.school.schoolName, 'OSK Expert Warszawa');
        expect(restoredState.school.registryNumber, '00421464P');
        expect(restoredState.students, hasLength(2));
        expect(restoredState.students.first.completedModules, 15);
        expect(restoredState.students.first.studyHoursCompleted, 26.5);
        expect(restoredState.students.first.internalExamScore, 72);
        expect(restoredState.voucherRecords, hasLength(2));
        expect(
          restoredState.voucherRecords.first.code,
          'OSK-EXPERT-B180-001A',
        );
        expect(restoredState.scheduleSlots, hasLength(1));

        expect(announcementsService.announcements, hasLength(1));
        expect(
          announcementsService.announcements.first.title,
          'Zajęcia z Pierwszej Pomocy RKO',
        );

        final List<KioskExamRecord> restoredProtocols =
            await KioskExamRegistryStore.loadRecords(prefs: prefs);
        expect(restoredProtocols, hasLength(1));
        expect(restoredProtocols.first.protocolNumber, 'OSK/2026/1110/001');
        expect(restoredProtocols.first.score, 72);

        final OskSchoolBrandingModel? restoredBranding =
            brandingRegistry.resolveBranding(
          schoolId: 'OSK-EXPERT-WAW',
        );
        expect(restoredBranding, isNotNull);
        expect(restoredBranding!.email, 'biuro@oskexpert.pl');
      },
    );

    test(
      'bezstratnie scala bazę z drugiego laptopa OSK (zachowuje wyższe postępy i dodaje nowe rekordy)',
      () async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);
        final OskInstructorAuthController adminController =
            container.read(oskAdminStateProvider.notifier);

        // Laptop A ma kursanta STU-101 z 6 modułami
        final OskAdminStudentRecord studentLaptopA = OskAdminStudentRecord(
          id: 'STU-101',
          fullName: 'Jan Kowalski',
          pkkNumber: '0261104892103456799',
          phone: '+48 500 000 001',
          email: 'jan@example.pl',
          languageCode: 'PL',
          category: 'B',
          groupName: 'Grupa A',
          completedModules: 6,
          studyHoursCompleted: 10.0,
          lastActivityDaysAgo: 1,
          weakestTopic: 'Prędkość',
          assignedInstructor: 'Marek Kowalczyk',
          enrolledAt: DateTime(2026, 10, 1),
        );

        adminController.applyRestoredBackupState(
          school: OskAdminState.initial().school,
          students: <OskAdminStudentRecord>[studentLaptopA],
          generatedVoucherCodes: const <String>['OSK-EXP-B180-0001'],
          voucherRecords: <OskAdminVoucherRecord>[
            OskAdminVoucherRecord(
              code: 'OSK-EXP-B180-0001',
              category: 'B',
              durationDays: 180,
              createdAt: DateTime(2026, 10, 1),
            ),
          ],
          scheduleSlots: const <OskInstructorScheduleSlot>[],
        );

        // Laptop B ma tego samego kursanta z 14 modułami i 70 pkt oraz nowego kursanta STU-202
        final OskAdminState stateLaptopB = OskAdminState.initial().copyWith(
          students: <OskAdminStudentRecord>[
            studentLaptopA.copyWith(
              completedModules: 14,
              studyHoursCompleted: 25.0,
              internalExamScore: 70,
            ),
            OskAdminStudentRecord(
              id: 'STU-202',
              fullName: 'Maria Zielińska',
              pkkNumber: '0261104892103456788',
              phone: '+48 500 000 002',
              email: 'maria@example.pl',
              languageCode: 'PL',
              category: 'B',
              groupName: 'Grupa B',
              completedModules: 3,
              studyHoursCompleted: 4.5,
              lastActivityDaysAgo: 0,
              weakestTopic: 'Znaki ostrzegawcze',
              assignedInstructor: 'Marek Kowalczyk',
              enrolledAt: DateTime(2026, 11, 1),
            ),
          ],
          generatedVoucherCodes: const <String>['OSK-EXP-B180-0002'],
          voucherRecords: <OskAdminVoucherRecord>[
            OskAdminVoucherRecord(
              code: 'OSK-EXP-B180-0002',
              category: 'B',
              durationDays: 180,
              createdAt: DateTime(2026, 11, 1),
            ),
          ],
        );

        final OskSchoolDatabaseBackupPackage pkgB =
            await backupService.buildBackupPackage(
          adminState: stateLaptopB,
          courseGroups: const <OskCourseGroupModel>[],
          announcements: const <OskSchoolAnnouncement>[],
          internalExamProtocols: const <KioskExamRecord>[],
          prefs: prefs,
        );
        final String jsonB = backupService.encodeBackupPackage(pkgB);

        final OskSchoolDatabaseBackupRestoreResult mergeResult =
            await backupService.importFromJsonString(
          rawJson: jsonB,
          currentAdminState: container.read(oskAdminStateProvider),
          mode: OskBackupRestoreMode.merge,
          adminController: adminController,
          announcementsService: announcementsService,
          brandingRegistry: brandingRegistry,
          prefs: prefs,
        );

        expect(mergeResult.studentsCount, 2);
        expect(mergeResult.vouchersCount, 2);

        final List<OskAdminStudentRecord> mergedStudents =
            container.read(oskAdminStateProvider).students;
        final OskAdminStudentRecord mergedJan = mergedStudents.firstWhere(
          (OskAdminStudentRecord s) => s.pkkNumber == '0261104892103456799',
        );
        expect(mergedJan.completedModules, 14);
        expect(mergedJan.studyHoursCompleted, 25.0);
        expect(mergedJan.internalExamScore, 70);
      },
    );
  });
}
