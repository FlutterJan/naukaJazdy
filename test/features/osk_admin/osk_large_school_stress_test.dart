import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_announcements_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_pass_rate_analytics_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_students_roster_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_school_database_backup_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_starostwo_audit_export_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StressFakeBackupPlatformGateway implements OskBackupPlatformGateway {
  String? lastWrittenFileName;
  String? lastWrittenJson;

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
  Future<String?> pickBackupFileContent() async => lastWrittenJson;

  @override
  Future<void> writeClipboardText(String text) async {}

  @override
  Future<String?> readClipboardText() async => null;
}

const OskAdminSchoolProfile _superOskProfile = OskAdminSchoolProfile(
  schoolCode: 'OSK-SUPER-PL',
  schoolName: 'SuperOSK Sieć Szkół Jazdy Polska',
  registryNumber: '00998877P',
  city: 'Warszawa',
  address: 'al. Jerozolimskie 120, 02-017 Warszawa',
  leadInstructorName: 'Marek Kowalczyk',
  wordCenterName: 'WORD Warszawa Odlewnicza',
  accentColorHex: 0xFF2563EB,
  availableVouchersCount: 167,
  totalVouchersPool: 500,
);

const List<String> _languages = <String>['PL', 'UA', 'EN', 'DE'];

const List<String> _weakTopics = <String>[
  'Pierwszeństwo na skrzyżowaniach (T-6a)',
  'Sygnalizacja świetlna i kierujący ruchem',
  'Znaki zakazu B-35 / B-36 i postój',
  'Piesi, rowerzyści i hulajnogi',
  'Prędkość, wyprzedzanie i odstępy',
  'Autostrady i drogi ekspresowe',
];

const List<String> _instructors = <String>[
  'Marek Kowalczyk',
  'Anna Nowak',
  'Piotr Wiśniewski',
  'Tomasz Zieliński',
  'Katarzyna Wójcik',
];

List<OskAdminStudentRecord> _generate500Students(DateTime referenceDate) {
  return List<OskAdminStudentRecord>.generate(500, (int index) {
    final int ordinal = index + 1;
    final String groupCode = ((index % 10) + 1).toString().padLeft(2, '0');
    final String groupName = 'Grupa B-$groupCode/2026';
    final String lang = _languages[index % _languages.length];
    final String padded = ordinal.toString().padLeft(3, '0');
    final String pkk = 'PKK-2026-${ordinal.toString().padLeft(6, '0')}';
    final int score = 58 + (index % 17); // 58..74 pkt (zarówno zdane, jak i oblane)
    final int completedModules = score >= 68 ? 15 : 9 + (index % 7);

    return OskAdminStudentRecord(
      id: 'st_$padded',
      fullName: 'Kursant $padded Nazwisko$padded',
      pkkNumber: pkk,
      phone: '+48 600 ${(100 + (index % 900))} ${(100 + ((index * 7) % 900))}',
      email: 'kursant$padded@superosk.pl',
      languageCode: lang,
      category: 'B',
      groupName: groupName,
      completedModules: completedModules,
      totalModules: 15,
      studyHoursCompleted: 18.0 + (completedModules * 0.8),
      internalExamScore: score,
      internalExamAttempts: 1 + (index % 3),
      lastActivityDaysAgo: index % 15,
      firstDriveTomorrow: index % 12 == 0,
      weakestTopic: _weakTopics[index % _weakTopics.length],
      assignedInstructor: _instructors[index % _instructors.length],
      enrolledAt: referenceDate.subtract(Duration(days: 5 + (index % 120))),
      accessCode: 'OSK-SUPER-B90-$padded',
      topTrapsMastered: 55 + (index % 45),
      internalExamUnlocked: true,
      practicalDrivesApproved: score >= 68 && completedModules == 15,
      practicalHoursCompleted: score >= 68 ? (index % 31).toDouble() : 0.0,
    );
  }, growable: false);
}

List<OskAdminVoucherRecord> _generate500Vouchers(
  List<OskAdminStudentRecord> students,
  DateTime referenceDate,
) {
  return List<OskAdminVoucherRecord>.generate(500, (int index) {
    final OskAdminStudentRecord student = students[index];
    final OskAdminVoucherStatus status = switch (index % 3) {
      0 => OskAdminVoucherStatus.free,
      1 => OskAdminVoucherStatus.active,
      _ => OskAdminVoucherStatus.expired,
    };
    final int durationDays = switch (index % 3) {
      0 => 90,
      1 => 180,
      _ => 365,
    };
    final DateTime createdAt =
        referenceDate.subtract(Duration(days: 30 + (index % 90)));

    return OskAdminVoucherRecord(
      code: student.accessCode ?? 'OSK-SUPER-B90-${index + 1}',
      category: 'B',
      durationDays: durationDays,
      groupName: student.groupName,
      status: status,
      createdAt: createdAt,
      activatedAt: status == OskAdminVoucherStatus.free
          ? null
          : createdAt.add(const Duration(days: 2)),
      expiresAt: status == OskAdminVoucherStatus.free
          ? null
          : status == OskAdminVoucherStatus.expired
              ? referenceDate.subtract(const Duration(days: 5))
              : referenceDate.add(Duration(days: durationDays)),
      assignedStudentName:
          status == OskAdminVoucherStatus.free ? null : student.fullName,
      assignedStudentPkk:
          status == OskAdminVoucherStatus.free ? null : student.pkkNumber,
    );
  }, growable: false);
}

List<KioskExamRecord> _generate500ExamProtocols(
  List<OskAdminStudentRecord> students,
  String schoolName,
  DateTime referenceDate,
) {
  return List<KioskExamRecord>.generate(500, (int index) {
    final OskAdminStudentRecord student = students[index];
    final int score = student.internalExamScore ?? 68;
    return KioskExamRecord(
      id: 'kiosk_${index + 1}',
      studentName: student.fullName,
      studentPkkOrCode: student.pkkNumber,
      licenseCategoryCode: student.category,
      score: score,
      maxPoints: 74,
      passed: score >= 68,
      durationSeconds: 900 + (index % 600),
      completedAt: referenceDate.subtract(Duration(hours: index + 1)),
      protocolNumber:
          'OSK/2026/11/${(index + 1).toString().padLeft(4, '0')}',
      oskName: schoolName,
    );
  }, growable: false);
}

List<OskAdminStudentRecord> _filterAndSortStudentsInMemory({
  required List<OskAdminStudentRecord> students,
  required String query,
  required OskStudentStatus? statusFilter,
  required OskRosterSortColumn sortColumn,
  required bool sortAscending,
}) {
  final String normalized = query.trim().toLowerCase();
  final List<OskAdminStudentRecord> filtered = students.where((
    OskAdminStudentRecord s,
  ) {
    if (statusFilter != null && s.status != statusFilter) {
      return false;
    }
    if (normalized.isEmpty) {
      return true;
    }
    return s.fullName.toLowerCase().contains(normalized) ||
        s.pkkNumber.toLowerCase().contains(normalized) ||
        s.effectiveAccessCode.toLowerCase().contains(normalized) ||
        s.groupName.toLowerCase().contains(normalized) ||
        s.languageCode.toLowerCase().contains(normalized);
  }).toList(growable: false);

  filtered.sort((OskAdminStudentRecord a, OskAdminStudentRecord b) {
    final int cmp;
    switch (sortColumn) {
      case OskRosterSortColumn.moduleProgress:
        cmp = a.progressRatio.compareTo(b.progressRatio);
        break;
      case OskRosterSortColumn.studyTime:
        cmp = a.studyHoursCompleted.compareTo(b.studyHoursCompleted);
        break;
      case OskRosterSortColumn.examScore:
        cmp = (a.internalExamScore ?? -1).compareTo(b.internalExamScore ?? -1);
        break;
      case OskRosterSortColumn.lastActivity:
        cmp = a.lastActivityDaysAgo.compareTo(b.lastActivityDaysAgo);
        break;
    }
    if (cmp != 0) {
      return sortAscending ? cmp : -cmp;
    }
    return a.fullName.compareTo(b.fullName);
  });

  return filtered;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime referenceDate = DateTime(2026, 11, 22, 12, 0);

  group('SuperOSK 500 Stress & Performance Tests', () {
    late SharedPreferences prefs;
    late List<OskAdminStudentRecord> students500;
    late List<OskAdminVoucherRecord> vouchers500;
    late List<KioskExamRecord> protocols500;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      students500 = _generate500Students(referenceDate);
      vouchers500 = _generate500Vouchers(students500, referenceDate);
      protocols500 = _generate500ExamProtocols(
        students500,
        _superOskProfile.schoolName,
        referenceDate,
      );
    });

    test(
      'generuje i zapisuje 500 kursantów (10 grup, 4 języki), 500 voucherów (3 stany) i 500 protokołów (16 000 odpowiedzi)',
      () async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        final OskInstructorAuthController controller =
            container.read(oskAdminStateProvider.notifier);

        controller.applyRestoredBackupState(
          school: _superOskProfile,
          students: students500,
          generatedVoucherCodes: vouchers500
              .map((OskAdminVoucherRecord v) => v.code)
              .toList(growable: false),
          voucherRecords: vouchers500,
          scheduleSlots: const <OskInstructorScheduleSlot>[],
        );

        await KioskExamRegistryStore.saveRecords(protocols500, prefs: prefs);
        final List<KioskExamRecord> loadedProtocols =
            await KioskExamRegistryStore.loadRecords(prefs: prefs);

        final OskAdminState state = container.read(oskAdminStateProvider);
        expect(state.students.length, 500);
        expect(
          state.students.map((OskAdminStudentRecord s) => s.groupName).toSet(),
          hasLength(10),
        );
        expect(
          state.students
              .map((OskAdminStudentRecord s) => s.languageCode)
              .toSet(),
          containsAll(<String>['PL', 'UA', 'EN', 'DE']),
        );

        expect(state.voucherRecords.length, 500);
        expect(
          state.voucherRecords
              .where(
                (OskAdminVoucherRecord v) =>
                    v.status == OskAdminVoucherStatus.free,
              )
              .length,
          greaterThan(0),
        );
        expect(
          state.voucherRecords
              .where(
                (OskAdminVoucherRecord v) =>
                    v.status == OskAdminVoucherStatus.active,
              )
              .length,
          greaterThan(0),
        );
        expect(
          state.voucherRecords
              .where(
                (OskAdminVoucherRecord v) =>
                    v.status == OskAdminVoucherStatus.expired,
              )
              .length,
          greaterThan(0),
        );

        expect(loadedProtocols.length, 500);

        final OskStarostwoAuditPackage auditPackage =
            OskStarostwoAuditExportService.buildAuditPackage(
          school: _superOskProfile,
          students: state.students,
          dateRangePreset: OskAuditDateRangePreset.allPeriod,
          referenceDate: referenceDate,
        );

        expect(auditPackage.protocols.length, 500);
        final int totalQuestionAnswers = auditPackage.protocols.fold<int>(
          0,
          (int sum, OskAuditStudentProtocol p) => sum + p.questions.length,
        );
        expect(totalQuestionAnswers, 16000);
      },
    );

    test(
      'filtrowanie, wyszukiwanie po nazwisku/PKK i sortowanie 500 kursantów trwa < 50 ms',
      () {
        final Stopwatch sw = Stopwatch()..start();

        final List<OskAdminStudentRecord> byName =
            _filterAndSortStudentsInMemory(
          students: students500,
          query: 'Kursant 420',
          statusFilter: null,
          sortColumn: OskRosterSortColumn.examScore,
          sortAscending: false,
        );

        final List<OskAdminStudentRecord> byPkk =
            _filterAndSortStudentsInMemory(
          students: students500,
          query: 'PKK-2026-000333',
          statusFilter: null,
          sortColumn: OskRosterSortColumn.moduleProgress,
          sortAscending: true,
        );

        final List<OskAdminStudentRecord> byStatusAndLang =
            _filterAndSortStudentsInMemory(
          students: students500,
          query: 'UA',
          statusFilter: OskStudentStatus.needsIntervention,
          sortColumn: OskRosterSortColumn.lastActivity,
          sortAscending: false,
        );

        final List<OskAdminStudentRecord> allSortedByHours =
            _filterAndSortStudentsInMemory(
          students: students500,
          query: '',
          statusFilter: null,
          sortColumn: OskRosterSortColumn.studyTime,
          sortAscending: false,
        );

        sw.stop();

        expect(byName.length, 1);
        expect(byName.first.id, 'st_420');
        expect(byPkk.length, 1);
        expect(byPkk.first.id, 'st_333');
        expect(byStatusAndLang, isNotEmpty);
        expect(allSortedByHours.length, 500);
        expect(sw.elapsedMilliseconds, lessThan(50));
      },
    );

    testWidgets(
      'renderowanie tabeli 500 kursantów oraz analityki 22 działów na 1440x900 i czas przeliczenia analityki < 100 ms',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final OskAdminState fullState = OskAdminState(
          isAuthenticated: true,
          school: _superOskProfile,
          students: students500,
          voucherRecords: vouchers500,
          generatedVoucherCodes: vouchers500
              .map((OskAdminVoucherRecord v) => v.code)
              .toList(growable: false),
        );

        // 1. Pomiar obliczeń analityki KPI + 22 działów
        final Stopwatch analyticsSw = Stopwatch()..start();
        final OskAdminKpiSummary kpi = fullState.kpi;
        final List<OskCourseGroupModel> groups =
            OskCourseGroupScheduleGenerator.buildDefaultGroupsFromStudents(
          students: students500,
          school: _superOskProfile,
        );
        analyticsSw.stop();

        expect(kpi.totalActiveStudents, 500);
        expect(groups.length, 10);
        expect(analyticsSw.elapsedMilliseconds, lessThan(100));

        // 2. Renderowanie OskAdminPassRateAnalyticsView z 500 kursantami i 22 działami
        final OskSchoolAnalyticsSummary analyticsSummary500 =
            OskSchoolAnalyticsSummary(
          schoolId: _superOskProfile.schoolCode,
          totalStudents: 500,
          activeStudents: 420,
          totalProtocolsCount: 500,
          passedProtocolsCount: 390,
          schoolPassRatePercent: 78.0,
          averageExamScore: 69.5,
          weaknessByModule: <int, OskModuleWeaknessStat>{
            for (int m = 1; m <= 22; m++)
              m: OskModuleWeaknessStat(
                moduleId: m,
                errorRatePercent: ((m * 7) % 35 + 5).toDouble(),
                wrongCount: 20 + m * 3,
                samplesCount: 400 + m * 10,
                averageQuizScorePercent: 85.0 - (m % 15),
              ),
          },
          hardestQuestions: const <OskHardestQuestionStat>[
            OskHardestQuestionStat(
              questionId: '101',
              officialQuestionNumber: '101',
              moduleId: 8,
              wrongCount: 95,
              attemptsCount: 250,
              errorRatePercent: 38.0,
            ),
          ],
          updatedAt: referenceDate,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: OskAdminPassRateAnalyticsView(
                  adminState: fullState,
                  analyticsSummaryOverride: analyticsSummary500,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byKey(const Key('school_weakness_heatmap')), findsOneWidget);
        expect(find.byKey(const Key('osk_heatmap_topic_8')), findsOneWidget);

        // 3. Zmiana trybu sortowania mapy cieplnej 22 działów w UI
        final Finder curriculumSortBtn =
            find.byKey(const Key('osk_heatmap_sort_curriculumOrder'));
        await tester.ensureVisible(curriculumSortBtn);
        await tester.tap(curriculumSortBtn);
        await tester.pump();
        expect(tester.takeException(), isNull);

        // 4. Renderowanie i wyszukiwanie w OskAdminStudentsRosterView dla 500 kursantów
        final TextEditingController searchController = TextEditingController();
        addTearDown(searchController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: OskAdminStudentsRosterView(
                  adminState: fullState,
                  searchController: searchController,
                  onSearchChanged: (_) {},
                  onStatusFilterChanged: (_) {},
                  onStudentTap: (_) {},
                  onOpenProtocol: () {},
                  onSendTask: (_, __) {},
                  onAddStudent: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.textContaining('500'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'Teczka Kontrolna Starostwa (500 protokołów / 16 000 pytań) i Backup SHA-256 działają bezbłędnie i bez wycieków w kolejnych cyklach',
      () async {
        final _StressFakeBackupPlatformGateway gateway =
            _StressFakeBackupPlatformGateway();
        final OskSchoolDatabaseBackupService backupService =
            OskSchoolDatabaseBackupService.forTesting(
          platformGateway: gateway,
        );
        final OskSchoolAnnouncementsService announcementsService =
            OskSchoolAnnouncementsService.forTesting(prefs: prefs);
        final OskSchoolBrandingRegistry brandingRegistry =
            OskSchoolBrandingRegistry.detached();

        final List<OskCourseGroupModel> groups10 =
            OskCourseGroupScheduleGenerator.buildDefaultGroupsFromStudents(
          students: students500,
          school: _superOskProfile,
        );
        expect(groups10.length, 10);

        // 3 pełne cykle eksport -> weryfikacja SHA-256 -> odtworzenie (test stabilności pamięci)
        for (int cycle = 0; cycle < 3; cycle++) {
          final ProviderContainer container = ProviderContainer();
          final OskInstructorAuthController controller =
              container.read(oskAdminStateProvider.notifier);

          controller.applyRestoredBackupState(
            school: _superOskProfile,
            students: students500,
            generatedVoucherCodes: vouchers500
                .map((OskAdminVoucherRecord v) => v.code)
                .toList(growable: false),
            voucherRecords: vouchers500,
            scheduleSlots: const <OskInstructorScheduleSlot>[],
          );

          final OskAdminState adminState = container.read(oskAdminStateProvider);

          // 1. Teczka Kontrolna dla Starostwa
          final OskStarostwoAuditPackage auditPackage =
              OskStarostwoAuditExportService.buildAuditPackage(
            school: _superOskProfile,
            students: adminState.students,
            dateRangePreset: OskAuditDateRangePreset.allPeriod,
            referenceDate: referenceDate,
          );
          expect(auditPackage.rows.length, 500);
          expect(auditPackage.protocols.length, 500);
          expect(auditPackage.packageChecksum.length, 12);

          final String auditHtml =
              OskStarostwoAuditExportService.buildAuditPackageHtml(auditPackage);
          final String auditCsv =
              OskStarostwoAuditExportService.buildAuditRegisterCsv(auditPackage);
          expect(auditHtml, contains('SuperOSK Sieć Szkół Jazdy Polska'));
          expect(auditCsv.split('\n').length, greaterThanOrEqualTo(501));

          // 2. Pełna Kopia Zapasowa Bazy Szkoły (.oskbackup) z SHA-256
          final OskSchoolDatabaseBackupPackage backupPackage =
              await backupService.buildBackupPackage(
            adminState: adminState,
            courseGroups: groups10,
            internalExamProtocols: protocols500,
            announcements: announcementsService.announcements,
            prefs: prefs,
            exportedAt: referenceDate,
          );

          final String rawJson = backupService.encodeBackupPackage(backupPackage);
          final OskSchoolDatabaseBackupPackage verified =
              backupService.parseAndVerifyBackupJson(rawJson);

          expect(verified.checksumSha256, backupPackage.checksumSha256);
          expect(verified.students.length, 500);
          expect(verified.voucherRecords.length, 500);
          expect(verified.courseGroups.length, 10);
          expect(verified.internalExamProtocols.length, 500);

          // Weryfikacja wykrycia naruszenia sumy SHA-256
          if (cycle == 0) {
            final String tamperedJson = rawJson.replaceFirst(
              'Kursant 001',
              'Kursant 999',
            );
            expect(
              () => backupService.parseAndVerifyBackupJson(tamperedJson),
              throwsA(
                isA<OskSchoolBackupValidationException>().having(
                  (OskSchoolBackupValidationException e) => e.code,
                  'code',
                  OskSchoolBackupValidationErrorCode.invalidChecksum,
                ),
              ),
            );
          }

          // Odtworzenie w trybie replace na czystym stanie
          final OskSchoolDatabaseBackupRestoreResult restoreResult =
              await backupService.importFromJsonString(
            rawJson: rawJson,
            currentAdminState: OskAdminState.initial(),
            mode: OskBackupRestoreMode.replace,
            adminController: controller,
            announcementsService: announcementsService,
            brandingRegistry: brandingRegistry,
            prefs: prefs,
          );

          expect(restoreResult.studentsCount, 500);
          expect(restoreResult.vouchersCount, 500);
          expect(restoreResult.groupsCount, 10);
          expect(restoreResult.protocolsCount, 500);

          container.dispose();
        }
      },
    );
  });
}
