import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/services/firebase_osk_cloud_backend_adapter.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk_admin/repositories/osk_cloud_multi_tenant_repository.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String schoolAId = 'osk_autostart_wroclaw';
  const String schoolAKey = 'KEY-WRO-2026-ALPHA';

  const String schoolBId = 'osk_elita_warszawa';
  const String schoolBKey = 'KEY-WAW-2026-BETA';

  const OskAdminSchoolProfile schoolAProfile = OskAdminSchoolProfile(
    schoolCode: 'OSK-AUTOSTART-WRO',
    schoolName: 'OSK Auto-Start Wrocław',
    registryNumber: '00112233P',
    city: 'Wrocław',
    address: 'ul. Świdnicka 10, Wrocław',
    leadInstructorName: 'Tomasz Zieliński',
    wordCenterName: 'WORD Wrocław',
  );

  const OskAdminSchoolProfile schoolBProfile = OskAdminSchoolProfile(
    schoolCode: 'OSK-ELITA-WAW',
    schoolName: 'OSK Elita Warszawa',
    registryNumber: '00998877P',
    city: 'Warszawa',
    address: 'ul. Puławska 44, Warszawa',
    leadInstructorName: 'Anna Nowak',
    wordCenterName: 'WORD Warszawa Bemowo',
  );

  OskAdminStudentRecord buildStudent({
    required String id,
    required String name,
    required String accessCode,
  }) {
    return OskAdminStudentRecord(
      id: id,
      fullName: name,
      pkkNumber: '0261104892103456712',
      phone: '+48 500 100 200',
      email: '$id@example.pl',
      languageCode: 'PL',
      category: 'B',
      groupName: 'B-2026/11',
      completedModules: 15,
      studyHoursCompleted: 30.0,
      internalExamScore: 71,
      internalExamAttempts: 1,
      lastActivityDaysAgo: 0,
      weakestTopic: 'Skrzyżowania równorzędne',
      assignedInstructor: 'Jan Kowalski',
      enrolledAt: DateTime(2026, 11, 1),
      accessCode: accessCode,
    );
  }

  group('OskCloudMultiTenantRepository — izolacja i Cloud + Local', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test(
      'utworzenie kursantów, kodów, protokołów i grafiku w Szkole A i Szkole B zachowuje 100% izolacji',
      () async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final LocalSharedStorageOskCloudAdapter cloudAdapter =
            LocalSharedStorageOskCloudAdapter(prefs: prefs);
        final OskCloudMultiTenantRepository repo = OskCloudMultiTenantRepository(
          prefs: prefs,
          cloudAdapter: cloudAdapter,
        );

        await repo.registerSchoolTenant(
          schoolId: schoolAId,
          managerAccessKey: schoolAKey,
          profile: schoolAProfile,
          ownerAccountId: 'owner_a',
          setAsActive: true,
        );
        await repo.registerSchoolTenant(
          schoolId: schoolBId,
          managerAccessKey: schoolBKey,
          profile: schoolBProfile,
          ownerAccountId: 'owner_b',
        );

        // Kursanci dla Szkoły A i Szkoły B
        await repo.upsertStudent(
          schoolId: schoolAId,
          accessKey: schoolAKey,
          student: buildStudent(
            id: 'stu_a_1',
            name: 'Kacper Wrocławski',
            accessCode: 'OSK-WRO-001',
          ),
        );
        await repo.upsertStudent(
          schoolId: schoolBId,
          accessKey: schoolBKey,
          student: buildStudent(
            id: 'stu_b_1',
            name: 'Zofia Warszawska',
            accessCode: 'OSK-WAW-001',
          ),
        );

        // Kody voucherów dla Szkoły A i Szkoły B
        await repo.upsertVoucher(
          schoolId: schoolAId,
          accessKey: schoolAKey,
          voucher: OskAdminVoucherRecord(
            code: 'VOUCHER-WRO-101',
            category: 'B',
            durationDays: 180,
            createdAt: DateTime(2026, 11, 10),
          ),
        );
        await repo.upsertVoucher(
          schoolId: schoolBId,
          accessKey: schoolBKey,
          voucher: OskAdminVoucherRecord(
            code: 'VOUCHER-WAW-202',
            category: 'B',
            durationDays: 365,
            createdAt: DateTime(2026, 11, 10),
          ),
        );

        // Protokoły egzaminów wewnętrznych
        await repo.addExamProtocol(
          schoolId: schoolAId,
          accessKey: schoolAKey,
          protocol: KioskExamRecord(
            id: 'prot_a_1',
            studentName: 'Kacper Wrocławski',
            studentPkkOrCode: '0261104892103456712',
            licenseCategoryCode: 'B',
            score: 72,
            maxPoints: 74,
            passed: true,
            durationSeconds: 980,
            completedAt: DateTime(2026, 11, 15, 10, 30),
            protocolNumber: 'WRO/2026/001',
            oskName: schoolAProfile.schoolName,
          ),
        );
        await repo.addExamProtocol(
          schoolId: schoolBId,
          accessKey: schoolBKey,
          protocol: KioskExamRecord(
            id: 'prot_b_1',
            studentName: 'Zofia Warszawska',
            studentPkkOrCode: '0261104892109999999',
            licenseCategoryCode: 'B',
            score: 70,
            maxPoints: 74,
            passed: true,
            durationSeconds: 1020,
            completedAt: DateTime(2026, 11, 15, 11, 0),
            protocolNumber: 'WAW/2026/001',
            oskName: schoolBProfile.schoolName,
          ),
        );

        // Grafik jazd
        await repo.upsertScheduleSlot(
          schoolId: schoolAId,
          accessKey: schoolAKey,
          slot: OskInstructorScheduleSlot(
            id: 'slot_a_1',
            instructorId: 'inst_wro',
            instructorName: 'Tomasz Zieliński',
            vehicleModel: 'Hyundai i20',
            plateNumber: 'DW 1234A',
            date: DateTime(2026, 11, 23),
            window: OskBookingTimeWindow.slot08_10,
            status: OskInstructorSlotStatus.booked,
            studentId: 'stu_a_1',
            studentName: 'Kacper Wrocławski',
          ),
        );

        // Weryfikacja izolacji Szkoły A
        final List<OskAdminStudentRecord> studentsA =
            repo.getStudents(schoolId: schoolAId, accessKey: schoolAKey);
        final List<OskAdminVoucherRecord> vouchersA =
            repo.getVouchers(schoolId: schoolAId, accessKey: schoolAKey);
        final List<KioskExamRecord> protocolsA =
            repo.getExamProtocols(schoolId: schoolAId, accessKey: schoolAKey);
        final List<OskInstructorScheduleSlot> slotsA =
            repo.getScheduleSlots(schoolId: schoolAId, accessKey: schoolAKey);

        expect(studentsA.map((OskAdminStudentRecord s) => s.id),
            <String>['stu_a_1']);
        expect(vouchersA.map((OskAdminVoucherRecord v) => v.code),
            <String>['VOUCHER-WRO-101']);
        expect(protocolsA.map((KioskExamRecord p) => p.id),
            <String>['prot_a_1']);
        expect(slotsA.map((OskInstructorScheduleSlot s) => s.id),
            <String>['slot_a_1']);

        // Weryfikacja izolacji Szkoły B
        final List<OskAdminStudentRecord> studentsB =
            repo.getStudents(schoolId: schoolBId, accessKey: schoolBKey);
        final List<OskAdminVoucherRecord> vouchersB =
            repo.getVouchers(schoolId: schoolBId, accessKey: schoolBKey);
        final List<KioskExamRecord> protocolsB =
            repo.getExamProtocols(schoolId: schoolBId, accessKey: schoolBKey);
        final List<OskInstructorScheduleSlot> slotsB =
            repo.getScheduleSlots(schoolId: schoolBId, accessKey: schoolBKey);

        expect(studentsB.map((OskAdminStudentRecord s) => s.id),
            <String>['stu_b_1']);
        expect(vouchersB.map((OskAdminVoucherRecord v) => v.code),
            <String>['VOUCHER-WAW-202']);
        expect(protocolsB.map((KioskExamRecord p) => p.id),
            <String>['prot_b_1']);
        expect(slotsB, isEmpty);
      },
    );

    test(
      'odrzuca próby nieautoryzowanego dostępu krzyżowego między Szkołą A i Szkołą B',
      () async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCloudMultiTenantRepository repo =
            OskCloudMultiTenantRepository(prefs: prefs);

        await repo.registerSchoolTenant(
          schoolId: schoolAId,
          managerAccessKey: schoolAKey,
          profile: schoolAProfile,
        );
        await repo.registerSchoolTenant(
          schoolId: schoolBId,
          managerAccessKey: schoolBKey,
          profile: schoolBProfile,
        );

        // Klucz Szkoły B nie może otworzyć danych Szkoły A
        expect(
          () => repo.getStudents(schoolId: schoolAId, accessKey: schoolBKey),
          throwsA(isA<OskTenantAccessDeniedException>()),
        );

        // Klucz Szkoły A nie może zapisać vouchera w Szkole B
        expect(
          () => repo.upsertVoucher(
            schoolId: schoolBId,
            accessKey: schoolAKey,
            voucher: OskAdminVoucherRecord(
              code: 'HACK-001',
              category: 'B',
              durationDays: 90,
              createdAt: DateTime(2026, 11, 20),
            ),
          ),
          throwsA(isA<OskTenantAccessDeniedException>()),
        );

        // Deserializacja pakietu Szkoły B pod oczekiwanym schoolId Szkoły A jest odrzucana
        final OskTenantDataBundle bundleB =
            repo.getTenantSnapshot(schoolId: schoolBId, accessKey: schoolBKey);
        expect(
          () => OskTenantDataBundle.fromJson(
            bundleB.toJson(),
            expectedSchoolId: schoolAId,
          ),
          throwsA(isA<OskTenantAccessDeniedException>()),
        );
      },
    );

    test(
      'obsługuje przełączanie wielu oddziałów właściciela oraz trwałość Cloud + Local',
      () async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final LocalSharedStorageOskCloudAdapter cloudAdapter =
            LocalSharedStorageOskCloudAdapter(prefs: prefs);
        final OskCloudMultiTenantRepository repo = OskCloudMultiTenantRepository(
          prefs: prefs,
          cloudAdapter: cloudAdapter,
        );

        const String ownerId = 'owner_jan_kowalski';
        const String sharedOwnerKey = 'MASTER-KEY-2026';

        await repo.registerSchoolTenant(
          schoolId: 'osk_kowalski_gdansk',
          managerAccessKey: sharedOwnerKey,
          ownerAccountId: ownerId,
          branchName: 'Oddział Gdańsk Wrzeszcz',
          city: 'Gdańsk',
          profile: schoolAProfile.copyWith(
            schoolCode: 'OSK-KOW-GDA',
            schoolName: 'OSK Kowalski Gdańsk',
            city: 'Gdańsk',
          ),
          setAsActive: true,
        );
        await repo.registerSchoolTenant(
          schoolId: 'osk_kowalski_gdynia',
          managerAccessKey: sharedOwnerKey,
          ownerAccountId: ownerId,
          branchName: 'Oddział Gdynia Centrum',
          city: 'Gdynia',
          profile: schoolBProfile.copyWith(
            schoolCode: 'OSK-KOW-GDY',
            schoolName: 'OSK Kowalski Gdynia',
            city: 'Gdynia',
          ),
        );

        final OskTenantSyncResult syncGda = await repo.upsertStudent(
          schoolId: 'osk_kowalski_gdansk',
          accessKey: sharedOwnerKey,
          student: buildStudent(
            id: 'gda_1',
            name: 'Piotr Gdański',
            accessCode: 'GDA-100',
          ),
        );
        final OskTenantSyncResult syncGdy = await repo.upsertStudent(
          schoolId: 'osk_kowalski_gdynia',
          accessKey: sharedOwnerKey,
          student: buildStudent(
            id: 'gdy_1',
            name: 'Maja Gdyńska',
            accessCode: 'GDY-200',
          ),
        );

        expect(syncGda.savedLocally, isTrue);
        expect(syncGda.isSyncedWithCloud, isTrue);
        expect(syncGdy.savedLocally, isTrue);
        expect(syncGdy.isSyncedWithCloud, isTrue);

        // Lista oddziałów właściciela i przełączenie aktywnego oddziału
        final List<OskTenantSchoolRecord> branches = repo.listBranchesForOwner(
          ownerAccountId: ownerId,
          accessKey: sharedOwnerKey,
        );
        expect(branches.length, 2);
        expect(repo.activeSchoolId, 'osk_kowalski_gdansk');

        final OskTenantDataBundle switched = await repo.switchActiveBranch(
          schoolId: 'osk_kowalski_gdynia',
          accessKey: sharedOwnerKey,
        );
        expect(repo.activeSchoolId, 'osk_kowalski_gdynia');
        expect(switched.students.map((OskAdminStudentRecord s) => s.id),
            <String>['gdy_1']);

        // Symulacja ponownego uruchomienia aplikacji z tego samego SharedPreferences (Local)
        final OskCloudMultiTenantRepository reloadedRepo =
            OskCloudMultiTenantRepository(
          prefs: prefs,
          cloudAdapter: cloudAdapter,
        );
        expect(reloadedRepo.activeSchoolId, 'osk_kowalski_gdynia');
        expect(
          reloadedRepo
              .getStudents(
                schoolId: 'osk_kowalski_gdansk',
                accessKey: sharedOwnerKey,
              )
              .map((OskAdminStudentRecord s) => s.id),
          <String>['gda_1'],
        );
        expect(
          reloadedRepo
              .getStudents(
                schoolId: 'osk_kowalski_gdynia',
                accessKey: sharedOwnerKey,
              )
              .map((OskAdminStudentRecord s) => s.id),
          <String>['gdy_1'],
        );

        // Weryfikacja izolacji slotu w chmurze (OskCloudBackendAdapter)
        final OskCloudSyncSnapshot? remoteGda =
            await cloudAdapter.fetchRemoteSnapshot(
          session: const OskAuthSession(
            mode: OskAuthMode.b2b2cAuthenticated,
            role: OskUserRole.instructor,
            method: OskAuthMethod.emailAndPin,
            userId: 'tenant_osk_kowalski_gdansk',
            displayName: 'Jan Kowalski',
            schoolCode: 'OSK-KOW-GDA',
            deviceId: 'test',
          ),
        );
        expect(remoteGda, isNotNull);
        expect(remoteGda!.oskAccessCode, 'OSK-KOW-GDA');
      },
    );

    test(
      'nie używa fallbacków default_owner ani OSK-EXPERT-WAW i wybiera FirebaseOskCloudBackendAdapter gdy FirebaseBootstrap.isAvailable',
      () async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCloudMultiTenantRepository offlineRepo =
            OskCloudMultiTenantRepository(prefs: prefs);
        expect(
          offlineRepo.cloudAdapter,
          isA<LocalSharedStorageOskCloudAdapter>(),
        );

        final OskTenantSchoolRecord school =
            await offlineRepo.registerSchoolTenant(
          schoolId: 'osk_zero_demo',
          managerAccessKey: 'KEY-ZERO-1234',
          profile: const OskAdminSchoolProfile.empty(),
        );
        expect(school.ownerAccountId, isNot('default_owner'));
        expect(school.profile.schoolCode, isNot('OSK-EXPERT-WAW'));

        FirebaseBootstrap.setAvailabilityOverrideForTesting(true);
        addTearDown(FirebaseBootstrap.resetForTesting);
        final OskCloudMultiTenantRepository firebaseRepo =
            OskCloudMultiTenantRepository(prefs: prefs);
        expect(
          firebaseRepo.cloudAdapter,
          isA<FirebaseOskCloudBackendAdapter>(),
        );
      },
    );
  });
}
