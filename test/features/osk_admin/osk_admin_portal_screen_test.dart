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

Future<void> _pumpAdminPortal(
  WidgetTester tester, {
  Size surfaceSize = const Size(1440, 900),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OskAdminPortalScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('OskAdminPortalScreen', () {
    testWidgets(
      'wyświetla ekran logowania, waliduje błędny PIN i loguje poprawnym PIN-em',
      (WidgetTester tester) async {
        await _pumpAdminPortal(tester);

        expect(find.byKey(const Key('osk_admin_login_button')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_admin_live_demo_button')),
          findsOneWidget,
        );

        // Błędny PIN (za krótki) -> komunikat walidacji
        await tester.enterText(
          find.byKey(const Key('osk_admin_pin_field')),
          '12',
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('osk_admin_auth_error')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_admin_authenticated_view')),
          findsNothing,
        );

        // Poprawny PIN dla OSK-EXPERT-WAW
        await tester.enterText(
          find.byKey(const Key('osk_admin_pin_field')),
          OskAdminStateService.defaultDemoPin,
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_admin_authenticated_view')),
          findsOneWidget,
        );
        expect(find.text('OSK Expert Warszawa Centrum'), findsOneWidget);
      },
    );

    testWidgets(
      'tryb 1-Click Live Demo ładuje 25 kursantów, 6 kart KPI i 6 zakładek',
      (WidgetTester tester) async {
        await _pumpAdminPortal(tester);

        await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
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
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_avg_exam_score')),
            matching: find.textContaining('/ 74 pkt'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_predicted_pass_rate')),
            matching: find.textContaining('%'),
          ),
          findsOneWidget,
        );

        // 6 zakładek roboczych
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

        // Przełączenie na zakładkę Kody Dostępu i generowanie paczki kodów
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

        await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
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
        await _pumpAdminPortal(tester);

        await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
        await tester.pumpAndSettle();

        // Domyślnie Właściciel widzi wszystkich 25 kursantów i zakładki właścicielskie.
        expect(find.text('Kursanci: 25'), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_vouchers')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_analytics')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_branding')), findsOneWidget);

        // Przełączenie roli na Instruktor (domyślnie inst_marek: Marek Kowalczyk).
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

        // Widzi kursantów Marka Kowalczyka (10 z 25), ale nie Anny Nowak ani Tomasza Mazura.
        expect(find.text('Kursanci: 10'), findsOneWidget);
        expect(find.text('Zuzanna Kowalczyk'), findsOneWidget);
        expect(find.text('Olena Kovalenko'), findsNothing);
        expect(find.text('Michał Wiśniewski'), findsNothing);

        // Przełączenie na innego instruktora (Anna Nowak -> inst_anna).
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

        final ProviderContainer container = ProviderContainer(
          overrides: [
            oskAdminRemoteAdapterProvider.overrideWithValue(fakeAdapter),
          ],
        );

        final OskInstructorAuthController controller =
            container.read(oskAdminStateProvider.notifier);

        // Logowanie w trybie produkcyjnym (!isDemoMode) z rolą instruktora.
        final bool loggedIn = controller.loginWithCredentials(
          schoolCode: OskAdminStateService.defaultDemoSchoolCode,
          pinOrPassword: OskAdminStateService.defaultDemoPin,
          role: OskStaffRole.instructor,
          instructorId: 'inst_anna',
        );
        expect(loggedIn, isTrue);
        expect(controller.hasActiveRemoteSubscription, isTrue);
        expect(fakeAdapter.watchedSchoolIds, <String>['OSK-EXPERT-WAW']);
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

        // Zdalny strumień aktualizuje listę kursantów w czasie rzeczywistym.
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

        // Wysłanie zadania domowego wywołuje assignHomeworkRemote.
        controller.sendTaskToStudent(
          student: annaStudent,
          taskDescription: 'Powtórz ronda',
        );
        await pumpEventQueue();
        expect(
          fakeAdapter.assignedHomeworks,
          contains('OSK-EXPERT-WAW/STU-REMOTE-1/inst_anna:Powtórz ronda'),
        );

        // Wylogowanie i dispose kontenera muszą anulować StreamSubscription.
        controller.logout();
        expect(controller.hasActiveRemoteSubscription, isFalse);
        expect(_FakeOskAdminRemoteAdapter.cancelCount, 1);

        // Ponowne zalogowanie i dispose kontenera.
        controller.loginWithCredentials(
          schoolCode: OskAdminStateService.defaultDemoSchoolCode,
          pinOrPassword: OskAdminStateService.defaultDemoPin,
        );
        expect(controller.hasActiveRemoteSubscription, isTrue);
        container.dispose();
        expect(_FakeOskAdminRemoteAdapter.cancelCount, 2);
      },
    );

    testWidgets(
      'przejście z trybu Live Demo (25 kursantów) na produkcyjną szkołę czyści bazę, zapisuje SharedPreferences i ukrywa baner demo',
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

        // 1. Start w Live Demo (isDemoSession == true, 25 kursantów, widoczny baner).
        await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
        await tester.pumpAndSettle();

        expect(container.read(oskAdminStateProvider).isDemoSession, isTrue);
        expect(container.read(oskAdminStateProvider).students.length, 25);
        expect(find.byKey(const Key('osk_admin_demo_banner')), findsOneWidget);
        expect(
          find.text('TRYB PREZENTACYJNY (25 fikcyjnych kursantów)'),
          findsOneWidget,
        );
        expect(find.text('Kursanci: 25'), findsOneWidget);

        // 2. Przejście na czystą bazę szkoły przez formularz w banerze.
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

        // 3. Symulacja odświeżenia strony — nowy ProviderContainer z tym samym SharedPreferences
        // nie może przywrócić 25 fikcyjnych kursantów.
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

        // 4. Jednorazowy powrót do podglądu demo w ustawieniach (zakładka Branding).
        await tester.tap(find.byKey(const Key('osk_admin_tab_branding')));
        await tester.pumpAndSettle();

        final Finder restoreDemoBtn = find.byKey(
          const Key('osk_admin_restore_demo_preview_button'),
        );
        await tester.ensureVisible(restoreDemoBtn);
        await tester.pumpAndSettle();
        await tester.tap(restoreDemoBtn);
        await tester.pumpAndSettle();

        expect(
          refreshedContainer.read(oskAdminStateProvider).isDemoSession,
          isTrue,
        );
        expect(
          refreshedContainer.read(oskAdminStateProvider).students.length,
          25,
        );
        expect(find.byKey(const Key('osk_admin_demo_banner')), findsOneWidget);
      },
    );

    testWidgets(
      'eksport Teczki Kontrolnej w isDemoSession zawiera watermark DEMO — NIE DO PRZEDŁOŻENIA W STAROSTWIE',
      (WidgetTester tester) async {
        await _pumpAdminPortal(tester);

        await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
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
          school: OskAdminState.initial().school,
          students: OskAdminStateService.buildLiveDemo25Students(),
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
          school: OskAdminState.initial().school,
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
