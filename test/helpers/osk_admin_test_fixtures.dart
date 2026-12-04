import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Izolowane dane testowe dla Panelu OSK przeniesione do `test/` (Zero-Demo w `lib/`).
abstract final class OskAdminTestFixtures {
  static const String testSchoolCode = 'OSK-TEST-WAW';

  static const OskAdminSchoolProfile testSchoolProfile = OskAdminSchoolProfile(
    schoolCode: testSchoolCode,
    schoolName: 'OSK Testowa Warszawa Centrum',
    nip: '5250001122',
    registryNumber: '00421464P',
    city: 'Warszawa',
    address: 'ul. Szkoleniowa 12, Warszawa',
    leadInstructorName: 'Marek Kowalczyk',
    wordCenterName: 'WORD Warszawa',
    accentColorHex: 0xFF2563EB,
    availableVouchersCount: 18,
    totalVouchersPool: 50,
  );

  static const List<OskAdminStaffMemberOption> testInstructors =
      <OskAdminStaffMemberOption>[
    OskAdminStaffMemberOption(
      id: 'inst_marek',
      displayName: 'Marek Kowalczyk',
    ),
    OskAdminStaffMemberOption(
      id: 'inst_anna',
      displayName: 'Anna Nowak',
    ),
    OskAdminStaffMemberOption(
      id: 'inst_tomasz',
      displayName: 'Tomasz Mazur',
    ),
  ];

  static List<OskAdminStudentRecord> buildDemo25Students() {
    final DateTime now = DateTime(2026, 11, 22);
    return <OskAdminStudentRecord>[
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

  static List<OskAdminVoucherRecord> buildTestVoucherRecords(
    String schoolCode, {
    List<OskAdminStudentRecord> students = const <OskAdminStudentRecord>[],
  }) {
    final String shortCode =
        OskAdminStateService.normalizeSchoolShortCode(schoolCode);
    final DateTime now = DateTime(2026, 11, 22, 10, 0);
    final List<OskAdminVoucherRecord> records = <OskAdminVoucherRecord>[
      OskAdminVoucherRecord(
        code: OskVoucherService.generateBatchVoucherCode(
          schoolId: shortCode,
          sequenceIndex: 1,
          category: LicenseCategory.b,
          durationDays: 90,
          salt: 202601,
        ),
        category: 'B',
        durationDays: 90,
        status: OskAdminVoucherStatus.free,
        createdAt: now,
      ),
      OskAdminVoucherRecord(
        code: OskVoucherService.generateBatchVoucherCode(
          schoolId: shortCode,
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
    ];
    for (int i = 0; i < students.length && i < 2; i++) {
      final OskAdminStudentRecord s = students[i];
      records.add(
        OskAdminVoucherRecord(
          code: OskVoucherService.generateBatchVoucherCode(
            schoolId: shortCode,
            sequenceIndex: 10 + i,
            category: LicenseCategory.b,
            durationDays: 180,
            salt: 202610 + i,
          ),
          category: 'B',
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
    return records;
  }
}

/// Fałszywa bramka FirebaseAuth + `collectionGroup('members')` do testów Panelu OSK.
class FakeOskAdminAuthGateway implements OskAdminAuthGateway {
  final Map<String, ({String password, OskAdminAuthGatewayResult result})>
      accountsByEmail =
      <String, ({String password, OskAdminAuthGatewayResult result})>{};
  OskAdminAuthGatewayResult? restoredSession;
  int signOutCalls = 0;

  FakeOskAdminAuthGateway({
    String defaultEmail = 'owner@osk-test.pl',
    String defaultPassword = 'password123',
    List<OskMemberSchoolAssignment>? defaultSchools,
    this.restoredSession,
  }) {
    accountsByEmail[defaultEmail] = (
      password: defaultPassword,
      result: OskAdminAuthGatewayResult.authenticated(
        uid: 'uid_owner_test',
        email: defaultEmail,
        displayName: 'Marek Kowalczyk',
        schools: defaultSchools ??
            <OskMemberSchoolAssignment>[
              const OskMemberSchoolAssignment(
                schoolId: OskAdminTestFixtures.testSchoolCode,
                role: OskStaffRole.owner,
                displayName: 'Marek Kowalczyk',
                profile: OskAdminTestFixtures.testSchoolProfile,
                instructors: OskAdminTestFixtures.testInstructors,
              ),
            ],
      ),
    );
  }

  @override
  Future<OskAdminAuthGatewayResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final String normalized = email.trim().toLowerCase();
    final ({String password, OskAdminAuthGatewayResult result})? account =
        accountsByEmail[normalized];
    if (account == null || account.password != password) {
      return OskAdminAuthGatewayResult.failure(
        'Nieprawidłowy adres e-mail lub hasło.',
      );
    }
    return account.result;
  }

  @override
  Future<OskAdminAuthGatewayResult> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final String normalized = email.trim().toLowerCase();
    if (accountsByEmail.containsKey(normalized)) {
      return OskAdminAuthGatewayResult.failure(
        'Ten adres e-mail jest już przypisany do innego konta.',
      );
    }
    final OskAdminAuthGatewayResult created =
        OskAdminAuthGatewayResult.authenticated(
      uid: 'uid_new_${normalized.hashCode.abs()}',
      email: normalized,
      displayName: displayName?.trim().isNotEmpty == true
          ? displayName!.trim()
          : normalized.split('@').first,
      schools: const <OskMemberSchoolAssignment>[],
    );
    accountsByEmail[normalized] = (password: password, result: created);
    return created;
  }

  @override
  Future<OskAdminAuthGatewayResult?> restoreAuthenticatedSession() async {
    return restoredSession;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}
