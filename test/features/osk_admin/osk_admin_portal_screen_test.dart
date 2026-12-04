import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_pdf_document_generator.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_starostwo_audit_export_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

class _FakeOskAdminRemoteAdapter implements OskAdminRemoteAdapter {
  final StreamController<List<OskAdminStudentRecord>> studentsController =
      StreamController<List<OskAdminStudentRecord>>.broadcast(
    onCancel: () {
      cancelCount++;
    },
  );
  static int cancelCount = 0;
  final List<String> watchedSchoolIds = <String>[];
  final List<String?> watchedInstructorIds = <String?>[];
  final List<String> assignedHomeworks = <String>[];
  final List<String> signedLessons = <String>[];

  void resetCounts() {
    cancelCount = 0;
    watchedSchoolIds.clear();
    watchedInstructorIds.clear();
    assignedHomeworks.clear();
    signedLessons.clear();
  }

  @override
  Stream<List<OskAdminStudentRecord>> watchSchoolStudents(
    String schoolId, {
    String? instructorId,
  }) {
    watchedSchoolIds.add(schoolId);
    watchedInstructorIds.add(instructorId);
    return studentsController.stream;
  }

  @override
  Future<void> assignHomeworkRemote({
    required String schoolId,
    required String studentId,
    required String instructorId,
    required String taskDescription,
    String? assignmentId,
    List<int> categoryIndices = const <int>[],
    int targetQuestionCount = 20,
  }) async {
    assignedHomeworks.add('$schoolId/$studentId/$instructorId:$taskDescription');
  }

  @override
  Future<void> signPracticalLessonRemote({
    required String schoolId,
    required OskInstructorScheduleSlot completedSlot,
    required String studentId,
    required double addedHours,
  }) async {
    signedLessons.add('$schoolId/$studentId/${completedSlot.id}:$addedHours');
  }
}

Future<ProviderContainer> _pumpAdminPortal(
  WidgetTester tester, {
  Size surfaceSize = const Size(1440, 900),
  OskAdminAuthGateway? authGateway,
  OskAdminRemoteAdapter? remoteAdapter,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final ProviderContainer container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      if (authGateway != null)
        oskAdminAuthGatewayProvider.overrideWithValue(authGateway),
      if (remoteAdapter != null)
        oskAdminRemoteAdapterProvider.overrideWithValue(remoteAdapter),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OskAdminPortalScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('OskAdminPortalScreen', () {
    testWidgets(
      'wyświetla formularz FirebaseAuth (e-mail + hasło), waliduje błędy i loguje na podstawie członkowstwa w szkole',
      (WidgetTester tester) async {
        final FakeOskAdminAuthGateway fakeGateway = FakeOskAdminAuthGateway();
        fakeGateway.accountsByEmail['instruktor@osk-test.pl'] = (
          password: 'password123',
          result: OskAdminAuthGatewayResult.authenticated(
            uid: 'uid_inst_anna',
            email: 'instruktor@osk-test.pl',
            displayName: 'Anna Nowak',
            schools: const <OskMemberSchoolAssignment>[
              OskMemberSchoolAssignment(
                schoolId: OskAdminTestFixtures.testSchoolCode,
                role: OskStaffRole.instructor,
                assignedInstructorId: 'inst_anna',
                displayName: 'Anna Nowak',
                profile: OskAdminTestFixtures.testSchoolProfile,
                instructors: OskAdminTestFixtures.testInstructors,
              ),
            ],
          ),
        );

        final ProviderContainer container = await _pumpAdminPortal(
          tester,
          authGateway: fakeGateway,
        );

        expect(find.byKey(const Key('osk_admin_login_button')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_email_field')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_admin_password_field')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_admin_pin_field')), findsNothing);
        expect(find.byKey(const Key('osk_admin_live_demo_button')), findsNothing);

        // Niepoprawny e-mail -> błąd walidacji
        await tester.enterText(
          find.byKey(const Key('osk_admin_email_field')),
          'niepoprawny-email',
        );
        await tester.enterText(
          find.byKey(const Key('osk_admin_password_field')),
          '123',
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('osk_admin_auth_error')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_admin_authenticated_view')),
          findsNothing,
        );

        // Błędne hasło -> błąd z bramki Firebase Auth
        await tester.enterText(
          find.byKey(const Key('osk_admin_email_field')),
          'owner@osk-test.pl',
        );
        await tester.enterText(
          find.byKey(const Key('osk_admin_password_field')),
          'zlehaslo',
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('osk_admin_auth_error')), findsOneWidget);

        // Poprawne logowanie właściciela
        await tester.enterText(
          find.byKey(const Key('osk_admin_password_field')),
          'password123',
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_admin_authenticated_view')),
          findsOneWidget,
        );
        expect(
          find.text(OskAdminTestFixtures.testSchoolProfile.schoolName),
          findsOneWidget,
        );
        expect(
          container.read(oskAdminStateProvider).membershipRole,
          OskStaffRole.owner,
        );

        // Wylogowanie i logowanie jako instruktor (zablokowana zmiana roli na owner)
        await tester.tap(find.byKey(const Key('osk_admin_logout_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('osk_admin_email_field')),
          'instruktor@osk-test.pl',
        );
        await tester.enterText(
          find.byKey(const Key('osk_admin_password_field')),
          'password123',
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(
          container.read(oskAdminStateProvider).currentRole,
          OskStaffRole.instructor,
        );
        expect(find.byKey(const Key('osk_admin_role_switcher')), findsNothing);
        expect(find.byKey(const Key('osk_admin_tab_vouchers')), findsNothing);
      },
    );

    testWidgets(
      'rejestracja nowego właściciela bez przypisanej szkoły pokazuje baner konfiguracji OSK',
      (WidgetTester tester) async {
        final FakeOskAdminAuthGateway fakeGateway = FakeOskAdminAuthGateway();
        final ProviderContainer container = await _pumpAdminPortal(
          tester,
          authGateway: fakeGateway,
        );

        await tester.tap(find.byKey(const Key('osk_admin_auth_mode_register')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('osk_admin_display_name_field')),
          'Anna Właścicielka',
        );
        await tester.enterText(
          find.byKey(const Key('osk_admin_email_field')),
          'nowa@szkola-jazdy.pl',
        );
        await tester.enterText(
          find.byKey(const Key('osk_admin_password_field')),
          'bezpieczneHaslo123',
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_admin_authenticated_view')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_admin_needs_setup_banner')),
          findsOneWidget,
        );
        expect(container.read(oskAdminStateProvider).needsSchoolSetup, isTrue);
        expect(container.read(oskAdminStateProvider).students, isEmpty);
      },
    );

    testWidgets(
      'wstrzyknięte dane testowe ładują 25 kursantów, 6 kart KPI i zakładki robocze',
      (WidgetTester tester) async {
        final ProviderContainer container = await _pumpAdminPortal(tester);
        container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
              school: OskAdminTestFixtures.testSchoolProfile,
              students: OskAdminTestFixtures.buildDemo25Students(),
              voucherRecords: OskAdminTestFixtures.buildTestVoucherRecords(
                OskAdminTestFixtures.testSchoolCode,
              ),
              instructors: OskAdminTestFixtures.testInstructors,
            );
        await tester.pumpAndSettle();

        // Górny pasek administracyjny
        expect(find.byKey(const Key('osk_admin_school_name')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_demo_badge')), findsOneWidget);
        expect(find.textContaining('00421464P'), findsOneWidget);
        expect(find.text('Kursanci: 25'), findsOneWidget);
        expect(find.text('Wolne kody: 18'), findsOneWidget);

        // 6 kart KPI
        expect(find.byKey(const Key('osk_kpi_total_students')), findsOneWidget);
        expect(find.byKey(const Key('osk_kpi_ready_for_car')), findsOneWidget);
        expect(find.byKey(const Key('osk_kpi_in_progress')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_kpi_needs_intervention')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_kpi_avg_exam_score')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_kpi_predicted_pass_rate')),
          findsOneWidget,
        );

        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_total_students')),
            matching: find.text('25'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_ready_for_car')),
            matching: find.text('8'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_in_progress')),
            matching: find.text('10'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_needs_intervention')),
            matching: find.text('7'),
          ),
          findsOneWidget,
        );

        // Zakładki robocze
        expect(find.byKey(const Key('osk_admin_tab_students')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_vouchers')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_groups')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_admin_tab_analytics')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_admin_tab_documents')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_admin_tab_branding')), findsOneWidget);

        // Filtrowanie po kliknięciu KPI "Wymagają interwencji"
        await tester.tap(find.byKey(const Key('osk_kpi_needs_intervention')));
        await tester.pumpAndSettle();

        expect(find.text('Mateusz Grabowski'), findsOneWidget);
        expect(find.text('Zuzanna Kowalczyk'), findsNothing);

        // Generowanie paczki kodów
        await tester.tap(
          find.byKey(const Key('osk_admin_generate_codes_button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('osk_admin_confirm_generate_codes')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wolne kody: 23'), findsOneWidget);

        // Przełączenie na zakładkę Analityka i Branding
        await tester.tap(find.byKey(const Key('osk_admin_tab_analytics')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Wąskie gardło: Moduł 7'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('osk_admin_tab_branding')));
        await tester.pumpAndSettle();
        expect(
          find.text('Zapisz branding White-Label'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'górny pasek posiada ThemeQuickTogglePill przełączający motyw Jasny ↔ Ciemny',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final ProviderContainer container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(container.dispose);

        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (BuildContext context, WidgetRef ref, Widget? _) {
                final ThemeMode mode = ref.watch(
                  appSettingsProvider.select((s) => s.themeMode),
                );
                return MaterialApp(
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: mode,
                  home: const OskAdminPortalScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_admin_auth_theme_toggle')),
          findsOneWidget,
        );

        container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
              school: OskAdminTestFixtures.testSchoolProfile,
              students: const <OskAdminStudentRecord>[],
            );
        await tester.pumpAndSettle();

        final Finder togglePill =
            find.byKey(const Key('theme_quick_toggle_pill'));
        expect(togglePill, findsOneWidget);
        expect(
          container.read(appSettingsProvider).themeMode,
          ThemeMode.light,
        );

        await tester.tap(togglePill);
        await tester.pumpAndSettle();
        expect(
          container.read(appSettingsProvider).themeMode,
          ThemeMode.dark,
        );

        await tester.tap(togglePill);
        await tester.pumpAndSettle();
        expect(
          container.read(appSettingsProvider).themeMode,
          ThemeMode.light,
        );
      },
    );

    testWidgets(
      'RBAC: rola instructor ukrywa zakładki właścicielskie i pokazuje tylko przypisanych kursantów',
      (WidgetTester tester) async {
        final ProviderContainer container = await _pumpAdminPortal(tester);
        container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
              school: OskAdminTestFixtures.testSchoolProfile,
              students: OskAdminTestFixtures.buildDemo25Students(),
              instructors: OskAdminTestFixtures.testInstructors,
            );
        await tester.pumpAndSettle();

        expect(find.text('Kursanci: 25'), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_vouchers')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_analytics')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_branding')), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('osk_admin_role_instructor_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('osk_admin_tab_vouchers')), findsNothing);
        expect(find.byKey(const Key('osk_admin_tab_analytics')), findsNothing);
        expect(find.byKey(const Key('osk_admin_tab_branding')), findsNothing);
        expect(
          find.byKey(const Key('osk_admin_generate_codes_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('osk_admin_tab_students')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_schedule')), findsOneWidget);

        expect(find.text('Kursanci: 10'), findsOneWidget);
        expect(find.text('Zuzanna Kowalczyk'), findsOneWidget);
        expect(find.text('Olena Kovalenko'), findsNothing);
        expect(find.text('Michał Wiśniewski'), findsNothing);

        await tester.tap(find.byKey(const Key('osk_admin_instructor_switcher')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Anna Nowak').last);
        await tester.pumpAndSettle();

        expect(find.text('Kursanci: 7'), findsOneWidget);
        expect(find.text('Olena Kovalenko'), findsOneWidget);
        expect(find.text('Zuzanna Kowalczyk'), findsNothing);
      },
    );

    test(
      'OskAdminRemoteAdapter subskrybuje strumień w trybie produkcyjnym i anuluje StreamSubscription w dispose/logout',
      () async {
        FirebaseBootstrap.setAvailabilityOverrideForTesting(true);
        addTearDown(FirebaseBootstrap.resetForTesting);

        final _FakeOskAdminRemoteAdapter fakeAdapter =
            _FakeOskAdminRemoteAdapter()..resetCounts();
        addTearDown(() => fakeAdapter.studentsController.close());

        final FakeOskAdminAuthGateway fakeGateway = FakeOskAdminAuthGateway(
          defaultSchools: <OskMemberSchoolAssignment>[
            const OskMemberSchoolAssignment(
              schoolId: OskAdminTestFixtures.testSchoolCode,
              role: OskStaffRole.instructor,
              assignedInstructorId: 'inst_anna',
              displayName: 'Anna Nowak',
              profile: OskAdminTestFixtures.testSchoolProfile,
              instructors: OskAdminTestFixtures.testInstructors,
            ),
          ],
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            oskAdminRemoteAdapterProvider.overrideWithValue(fakeAdapter),
            oskAdminAuthGatewayProvider.overrideWithValue(fakeGateway),
          ],
        );

        final OskInstructorAuthController controller =
            container.read(oskAdminStateProvider.notifier);

        final bool loggedIn = await controller.signInWithEmailAndPassword(
          email: 'owner@osk-test.pl',
          password: 'password123',
        );
        expect(loggedIn, isTrue);
        expect(controller.hasActiveRemoteSubscription, isTrue);
        expect(
          fakeAdapter.watchedSchoolIds,
          <String>[OskAdminTestFixtures.testSchoolCode],
        );
        expect(fakeAdapter.watchedInstructorIds, <String?>['inst_anna']);

        // Próba przełączenia na zablokowaną zakładkę jest odrzucana przez RBAC.
        controller.selectTab(OskAdminTab.branding);
        expect(
          container.read(oskAdminStateProvider).activeTab,
          OskAdminTab.students,
        );
        expect(
          container.read(oskAdminStateProvider).canAccessTab(OskAdminTab.vouchers),
          isFalse,
        );

        final OskAdminStudentRecord annaStudent = OskAdminStudentRecord(
          id: 'STU-REMOTE-1',
          fullName: 'Remote Anna Student',
          pkkNumber: '0261100000000000001',
          phone: '+48 500 100 100',
          email: 'remote@example.pl',
          languageCode: 'PL',
          category: 'B',
          groupName: 'B-2026',
          completedModules: 10,
          studyHoursCompleted: 20.0,
          lastActivityDaysAgo: 0,
          weakestTopic: 'Ronda',
          assignedInstructor: 'Anna Nowak',
          assignedInstructorId: 'inst_anna',
          enrolledAt: DateTime(2026, 11, 1),
        );
        fakeAdapter.studentsController.add(<OskAdminStudentRecord>[
          annaStudent,
        ]);
        await pumpEventQueue();

        expect(
          container.read(oskAdminStateProvider).visibleStudents.length,
          1,
        );
        expect(
          container.read(oskAdminStateProvider).visibleStudents.first.fullName,
          'Remote Anna Student',
        );

        controller.sendTaskToStudent(
          student: annaStudent,
          taskDescription: 'Powtórz ronda',
        );
        await pumpEventQueue();
        expect(
          fakeAdapter.assignedHomeworks,
          contains(
            '${OskAdminTestFixtures.testSchoolCode}/STU-REMOTE-1/inst_anna:Powtórz ronda',
          ),
        );

        controller.logout();
        expect(controller.hasActiveRemoteSubscription, isFalse);
        expect(_FakeOskAdminRemoteAdapter.cancelCount, 1);

        await controller.signInWithEmailAndPassword(
          email: 'owner@osk-test.pl',
          password: 'password123',
        );
        expect(controller.hasActiveRemoteSubscription, isTrue);
        container.dispose();
        expect(_FakeOskAdminRemoteAdapter.cancelCount, 2);
      },
    );

    testWidgets(
      'przejście z sesji testowej na produkcyjną szkołę czyści bazę, zapisuje SharedPreferences i ukrywa baner podglądu',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ProviderContainer container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const OskAdminPortalScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
              school: OskAdminTestFixtures.testSchoolProfile,
              students: OskAdminTestFixtures.buildDemo25Students(),
              persistDemoFlag: true,
            );
        await tester.pumpAndSettle();

        expect(container.read(oskAdminStateProvider).isDemoSession, isTrue);
        expect(container.read(oskAdminStateProvider).students.length, 25);
        expect(find.byKey(const Key('osk_admin_demo_banner')), findsOneWidget);
        expect(find.text('Kursanci: 25'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('osk_admin_switch_to_production_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_admin_switch_production_dialog')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('osk_admin_prod_school_name_field')),
          'OSK Alfa Kraków',
        );
        await tester.enterText(
          find.byKey(const Key('osk_admin_prod_nip_field')),
          '6762451234',
        );
        await tester.enterText(
          find.byKey(const Key('osk_admin_prod_registry_field')),
          '00511234K',
        );
        await tester.tap(
          find.byKey(const Key('osk_admin_confirm_switch_production_button')),
        );
        await tester.pumpAndSettle();

        final OskAdminState prodState = container.read(oskAdminStateProvider);
        expect(prodState.isDemoSession, isFalse);
        expect(prodState.isDemoMode, isFalse);
        expect(prodState.students, isEmpty);
        expect(prodState.school.schoolName, 'OSK Alfa Kraków');
        expect(prodState.school.nip, '6762451234');
        expect(prodState.school.registryNumber, '00511234K');
        expect(
          prefs.getBool(OskAdminStateService.prefsKeyIsDemoSession),
          isFalse,
        );
        expect(find.byKey(const Key('osk_admin_demo_banner')), findsNothing);
        expect(find.text('Kursanci: 0'), findsOneWidget);

        // Symulacja odświeżenia strony — brak powrotu fikcyjnych kursantów.
        final ProviderContainer refreshedContainer = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(refreshedContainer.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: refreshedContainer,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const OskAdminPortalScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final OskAdminState refreshedState =
            refreshedContainer.read(oskAdminStateProvider);
        expect(refreshedState.isAuthenticated, isTrue);
        expect(refreshedState.isDemoSession, isFalse);
        expect(refreshedState.students, isEmpty);
        expect(refreshedState.school.schoolName, 'OSK Alfa Kraków');
        expect(find.byKey(const Key('osk_admin_demo_banner')), findsNothing);
        expect(find.text('Kursanci: 0'), findsOneWidget);
      },
    );

    testWidgets(
      'eksport Teczki Kontrolnej w isDemoSession zawiera watermark DEMO — NIE DO PRZEDŁOŻENIA W STAROSTWIE',
      (WidgetTester tester) async {
        final ProviderContainer container = await _pumpAdminPortal(tester);
        container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
              school: OskAdminTestFixtures.testSchoolProfile,
              students: OskAdminTestFixtures.buildDemo25Students(),
            );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('osk_admin_tab_documents')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_audit_demo_watermark_notice')),
          findsOneWidget,
        );
        expect(
          find.textContaining(OskStarostwoAuditExportService.demoWatermarkText),
          findsOneWidget,
        );

        final OskStarostwoAuditPackage demoPkg =
            OskStarostwoAuditExportService.buildAuditPackage(
          school: OskAdminTestFixtures.testSchoolProfile,
          students: OskAdminTestFixtures.buildDemo25Students(),
          isDemoSession: true,
        );
        final String demoHtml =
            OskStarostwoAuditExportService.buildAuditPackageHtml(demoPkg);
        final String demoCsv =
            OskStarostwoAuditExportService.buildAuditRegisterCsv(demoPkg);
        expect(
          demoHtml,
          contains(OskStarostwoAuditExportService.demoWatermarkText),
        );
        expect(
          demoCsv,
          contains(OskStarostwoAuditExportService.demoWatermarkText),
        );

        const OskPdfDocumentGenerator pdfGen = OskPdfDocumentGenerator();
        final List<int> pdfBytes =
            await pdfGen.generateStarostwoAuditPackPdf(demoPkg);
        expect(pdfBytes, isNotEmpty);

        final OskStarostwoAuditPackage prodPkg =
            OskStarostwoAuditExportService.buildAuditPackage(
          school: OskAdminTestFixtures.testSchoolProfile,
          students: const <OskAdminStudentRecord>[],
          isDemoSession: false,
        );
        expect(
          OskStarostwoAuditExportService.buildAuditPackageHtml(prodPkg),
          isNot(contains(OskStarostwoAuditExportService.demoWatermarkText)),
        );
        expect(
          OskStarostwoAuditExportService.buildAuditRegisterCsv(prodPkg),
          isNot(contains(OskStarostwoAuditExportService.demoWatermarkText)),
        );
      },
    );
  });
}
