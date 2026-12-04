import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_car_pass_qr_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_exam_protocol_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_internal_exam_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_module_checkpoint_quiz_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_internal_exam_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/compact_osk_status_strip.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_header_banner.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_students_roster_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/shared/layout/desktop_app_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/osk_admin_test_fixtures.dart';

class _E2eWordExamGenerator extends WordExamGenerator {
  @override
  Future<WordExamSheet> generateExam({
    required LicenseCategory category,
    Set<int> excludeQuestionIds = const <int>{},
    bool excludeVideoQuestions = false,
    dynamic random,
  }) async {
    final List<QuestionModel> basic = <QuestionModel>[
      for (int i = 0; i < 10; i++)
        _makeBasic(5000 + i, 3, i.isEven ? 'Tak' : 'Nie'),
      for (int i = 0; i < 6; i++)
        _makeBasic(5100 + i, 2, i.isEven ? 'Tak' : 'Nie'),
      for (int i = 0; i < 4; i++)
        _makeBasic(5200 + i, 1, i.isEven ? 'Tak' : 'Nie'),
    ];
    final List<QuestionModel> specialized = <QuestionModel>[
      for (int i = 0; i < 6; i++)
        _makeSpec(6000 + i, 3, <String>['A', 'B', 'C'][i % 3]),
      for (int i = 0; i < 4; i++)
        _makeSpec(6100 + i, 2, <String>['A', 'B', 'C'][i % 3]),
      for (int i = 0; i < 2; i++)
        _makeSpec(6200 + i, 1, <String>['A', 'B', 'C'][i % 3]),
    ];
    return WordExamSheet(
      category: category,
      basicQuestions: basic,
      specializedQuestions: specialized,
      generatedAt: DateTime(2026, 11, 22, 14, 0),
    );
  }

  static QuestionModel _makeBasic(int id, int points, String correctAnswer) {
    return QuestionModel(
      lp: id,
      id: id,
      questionText: <String, String>{
        'pl': 'Pytanie egzaminacyjne podstawowe #$id ($points pkt)',
      },
      answers: const <String, List<String>>{},
      correctAnswer: correctAnswer,
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: const <String>['B'],
      points: points,
      thematicCategory: 'Przepisy ogólne i znaki drogowe',
      explanationPl: 'Zgodnie z PoRD 2026.',
    );
  }

  static QuestionModel _makeSpec(int id, int points, String correctAnswer) {
    return QuestionModel(
      lp: id,
      id: id,
      questionText: <String, String>{
        'pl': 'Pytanie egzaminacyjne specjalistyczne #$id ($points pkt)',
      },
      answers: const <String, List<String>>{
        'pl': <String>['Wariant A', 'Wariant B', 'Wariant C'],
      },
      correctAnswer: correctAnswer,
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: const <String>['B'],
      points: points,
      thematicCategory: 'Manewry i pierwszeństwo przejazdu',
      explanationPl: 'Zgodnie z PoRD 2026.',
    );
  }
}

List<QuestionModel> _buildModuleCheckpointQuestions() {
  return List<QuestionModel>.generate(12, (int i) {
    return QuestionModel(
      lp: 7000 + i,
      id: 7000 + i,
      questionText: <String, String>{
        'pl':
            'Pytanie kontrolne modułu 1 #${i + 1}: Czy znak A-7 oznacza ustąpienie pierwszeństwa?',
      },
      answers: const <String, List<String>>{},
      correctAnswer: 'Tak',
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: const <String>['B'],
      points: 3,
      thematicCategory: 'Znaki drogowe i hierarchia',
      explanationPl: 'Znak A-7 nakazuje ustąpienie pierwszeństwa przejazdu.',
    );
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Pełna ścieżka E2E B2B OSK na desktopie 1440x900: Panel OSK -> Voucher & Co-Branding -> Kurs & Egzamin -> Przepustka & Protokół A4',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'has_completed_onboarding': true,
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      SubscriptionService.instance.loadFromPrefs(prefs);
      OskVoucherService.instance.configure(
        prefs: prefs,
        cloudAdapter: const LocalDemoOskVoucherCloudAdapter(),
      );
      addTearDown(OskVoucherService.instance.resetCloudAdapterForTesting);
      await OskCourseRepository.instance.ensureInitialized(prefs: prefs);
      await OskCourseRepository.instance.resetProgress();

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late OskInternalExamService internalExamService;

      final OskModule module1 = OskCourseCurriculumCatalog.allModules.first;
      final OskStudyTimerService module1Timer = OskStudyTimerService(
        repository: OskCourseRepository.instance,
      );
      addTearDown(module1Timer.dispose);

      OskInternalExamAttemptRecord? lastAttempt;

      final GlobalKey<NavigatorState> rootNavigatorKey =
          GlobalKey<NavigatorState>();

      late final GoRouter router;
      router = GoRouter(
        navigatorKey: rootNavigatorKey,
        initialLocation: '/osk-admin',
        routes: <RouteBase>[
          GoRoute(
            path: '/osk-admin',
            builder: (BuildContext context, GoRouterState state) =>
                const OskAdminPortalScreen(),
          ),
          GoRoute(
            path: '/dashboard',
            builder: (BuildContext context, GoRouterState state) =>
                DesktopAppScaffold(
              activeDestination: DesktopNavDestination.dashboard,
              onDestinationSelected: (_) {},
              body: const DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/learn',
            builder: (BuildContext context, GoRouterState state) =>
                const Scaffold(body: Text('LEARN')),
          ),
          GoRoute(
            path: '/exam',
            builder: (BuildContext context, GoRouterState state) =>
                const Scaffold(body: Text('EXAM')),
          ),
          GoRoute(
            path: '/saved',
            builder: (BuildContext context, GoRouterState state) =>
                const Scaffold(body: Text('SAVED')),
          ),
          GoRoute(
            path: '/profile',
            builder: (BuildContext context, GoRouterState state) =>
                const Scaffold(body: Text('PROFILE')),
          ),
          GoRoute(
            path: '/paywall',
            builder: (BuildContext context, GoRouterState state) =>
                const Scaffold(body: Text('PAYWALL')),
          ),
          GoRoute(
            path: '/osk/lecture-1',
            builder: (BuildContext context, GoRouterState state) =>
                OskLecturePlayerScreen(
              module: module1,
              timerService: module1Timer,
              repository: OskCourseRepository.instance,
              autoStartTimer: false,
            ),
          ),
          GoRoute(
            path: '/osk/quiz-1',
            builder: (BuildContext context, GoRouterState state) =>
                OskModuleCheckpointQuizScreen(
              module: module1,
              oskCourseRepository: OskCourseRepository.instance,
              overrideQuestions: _buildModuleCheckpointQuestions(),
            ),
          ),
          GoRoute(
            path: '/osk/internal-exam',
            builder: (BuildContext context, GoRouterState state) {
              internalExamService = OskInternalExamService(
                courseRepository: OskCourseRepository.instance,
                examGenerator: _E2eWordExamGenerator(),
              );
              addTearDown(internalExamService.dispose);
              return OskInternalExamScreen(
                service: internalExamService,
                enableAutoTimer: false,
                onOpenProtocol: (OskInternalExamAttemptRecord attempt) {
                  lastAttempt = attempt;
                  router.push('/osk/protocol');
                },
                onOpenDiagnosticReport: (
                  OskInternalExamAttemptRecord attempt,
                  List<OskDiagnosticCategorySummary> diagnostics,
                ) {
                  lastAttempt = attempt;
                  router.push('/osk/protocol');
                },
              );
            },
          ),
          GoRoute(
            path: '/osk/car-pass',
            builder: (BuildContext context, GoRouterState state) =>
                OskCarPassQrScreen(
              topTrapsMasteredOverride: 100,
              unresolvedMistakesOverride: 0,
              initialNow: DateTime(2026, 11, 22, 14, 30),
            ),
          ),
          GoRoute(
            path: '/osk/protocol',
            builder: (BuildContext context, GoRouterState state) =>
                OskExamProtocolScreen(
              attempt: lastAttempt,
              progress: OskCourseRepository.instance.progress,
            ),
          ),
        ],
      );

      final FakeOskAdminAuthGateway fakeGateway = FakeOskAdminAuthGateway(
        defaultSchools: <OskMemberSchoolAssignment>[
          const OskMemberSchoolAssignment(
            schoolId: 'AUTOST',
            role: OskStaffRole.owner,
            displayName: 'Marek Kowalski',
            profile: OskAdminSchoolProfile(
              schoolCode: 'OSK-AUTOSTART-WRO',
              schoolName: 'OSK Auto-Start Wrocław',
              registryNumber: '00421464P',
              city: 'Wrocław',
              address: 'ul. Szkoleniowa 1, Wrocław',
              leadInstructorName: 'Marek Kowalski',
              wordCenterName: 'WORD Wrocław',
            ),
          ),
        ],
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          oskAdminAuthGatewayProvider.overrideWithValue(fakeGateway),
        ],
      );
      addTearDown(container.dispose);
      container.read(oskSchoolBrandingRegistryProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // =========================================================================
      // ETAP 1: Strona Szkoły Jazdy (Panel Kierownika OSK)
      // =========================================================================
      expect(find.byKey(const Key('osk_admin_login_button')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('osk_admin_email_field')),
        'owner@osk-test.pl',
      );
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

      // Zakładka 6: Konfiguracja brandingu szkoły „OSK Auto-Start Wrocław”
      await tester.tap(find.byKey(const Key('osk_admin_tab_branding')));
      await tester.pumpAndSettle();

      final Finder nameField = find.widgetWithText(TextField, 'Nazwa OSK');
      final Finder cityField = find.widgetWithText(TextField, 'Miasto');
      await tester.enterText(nameField, 'OSK Auto-Start Wrocław');
      await tester.enterText(cityField, 'Wrocław');
      final Finder saveBrandingBtn = find.text('Zapisz branding White-Label');
      await tester.ensureVisible(saveBrandingBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBrandingBtn);
      await tester.pumpAndSettle();

      expect(
        container.read(oskAdminStateProvider).school.schoolName,
        'OSK Auto-Start Wrocław',
      );

      await OskSchoolBrandingRegistry.instance.saveCustomBranding(
        const OskSchoolBrandingModel(
          schoolId: 'AUTOST',
          schoolName: 'OSK Auto-Start Wrocław',
          city: 'Wrocław',
          oskRegistryNumber: '00421464P',
          leadInstructorName: 'Marek Kowalski',
          accentColorHex: 0xFF2563EB,
        ),
      );

      // Zakładka 2: Wygenerowanie kodu OSK-AUTO... na Kat. B (90 dni)
      final Finder vouchersTab = find.byKey(const Key('osk_admin_tab_vouchers'));
      await Scrollable.ensureVisible(tester.element(vouchersTab), alignment: 0.4);
      await tester.pumpAndSettle();
      await tester.tap(vouchersTab);
      await tester.pumpAndSettle();

      final Finder catChipB = find.byKey(const Key('voucher_category_chip_B'));
      await Scrollable.ensureVisible(tester.element(catChipB), alignment: 0.4);
      await tester.pumpAndSettle();
      await tester.tap(catChipB);
      await tester.pumpAndSettle();
      final Finder durChip90 = find.byKey(const Key('voucher_duration_chip_90'));
      await Scrollable.ensureVisible(tester.element(durChip90), alignment: 0.4);
      await tester.pumpAndSettle();
      await tester.tap(durChip90);
      await tester.pumpAndSettle();
      final Finder genBtn = find.byKey(const Key('voucher_generate_batch_button'));
      await Scrollable.ensureVisible(tester.element(genBtn), alignment: 0.4);
      await tester.pumpAndSettle();
      await tester.tap(genBtn);
      await tester.pumpAndSettle();

      final List<OskAdminVoucherRecord> vouchers =
          container.read(oskAdminStateProvider).voucherRecords;
      final String generatedCode = vouchers.first.code;
      expect(generatedCode, startsWith('OSK-AUTOST-B90-'));

      // =========================================================================
      // ETAP 2: Strona Kursanta (Aktywacja Kodu i Co-Branding)
      // =========================================================================
      router.go('/paywall');
      await tester.pumpAndSettle();

      final BuildContext paywallContext = rootNavigatorKey.currentContext!;
      final Future<OskActiveVoucherRecord?> redeemFuture =
          OskVoucherRedeemSheet.show(paywallContext);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('osk_voucher_code_field')),
        generatedCode,
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_voucher_preview_banner')),
        findsOneWidget,
      );
      expect(find.text('OSK Auto-Start Wrocław'), findsWidgets);

      await tester.enterText(
        find.byKey(const Key('osk_voucher_name_field')),
        'Jan Testowy',
      );
      await tester.enterText(
        find.byKey(const Key('osk_voucher_pkk_field')),
        '12345678901234567890',
      );
      await tester.tap(find.byKey(const Key('osk_voucher_submit_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('osk_voucher_done_button')));
      await tester.pumpAndSettle();

      final OskActiveVoucherRecord? redeemedRecord = await redeemFuture;
      expect(redeemedRecord, isNotNull);
      expect(redeemedRecord!.studentFullName, 'Jan Testowy');

      router.go('/dashboard');
      await tester.pumpAndSettle();

      // Weryfikacja SubscriptionService PRO (EntitlementSource.oskSchoolVoucher)
      expect(SubscriptionService.instance.state.isProUser, isTrue);
      expect(
        SubscriptionService.instance.state.entitlementSource,
        EntitlementSource.oskSchoolVoucher,
      );
      expect(
        container.read(subscriptionProvider).entitlementSource,
        EntitlementSource.oskSchoolVoucher,
      );

      // Weryfikacja banera Co-Brandingu w DesktopSidebar oraz CompactOskStatusStrip na DashboardScreen
      expect(find.byType(DesktopSidebar), findsOneWidget);
      expect(find.byType(CompactOskStatusStrip), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DesktopSidebar),
          matching: find.textContaining('OSK Auto-Start Wrocław'),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: find.byType(DashboardScreen),
          matching: find.textContaining('OSK Auto-Start Wrocław'),
        ),
        findsWidgets,
      );

      // Po rozwinięciu paska na DashboardScreen dostępny jest pełny OskSchoolHeaderBanner
      await tester.tap(find.byKey(const Key('compact_osk_expand_toggle_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(OskSchoolHeaderBanner), findsAtLeastNWidgets(2));

      // =========================================================================
      // ETAP 3: Przejście Ścieżki „Przepustka do Auta”
      // =========================================================================
      // 3a. Slajdy wykładowe z oficjalnymi znakami SVG 1:1
      router.push('/osk/lecture-1');
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_lecture_player_screen')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('osk_lecture_signs_section')), findsOneWidget);

      for (int s = 0; s < module1.slides.length - 1; s++) {
        module1Timer.tick(const Duration(seconds: 15));
        await tester.pump();
        await tester.tap(find.byKey(const Key('osk_lecture_next_slide_button')));
        await tester.pumpAndSettle();
      }

      // 3b. Test kontrolny Modułu 1 (>= 80%)
      router.push('/osk/quiz-1');
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(OskModuleCheckpointQuizScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      for (int q = 0; q < 12; q++) {
        await tester.tap(find.byKey(const Key('checkpoint_option_2')));
        await tester.pumpAndSettle();
        final Finder nextBtn = find.byKey(const Key('checkpoint_next_button'));
        await tester.ensureVisible(nextBtn);
        await tester.pumpAndSettle();
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
      }
      expect(
        find.byKey(const Key('checkpoint_next_module_button')),
        findsOneWidget,
      );
      expect(
        OskCourseRepository.instance.progress.moduleQuizBestScores[1],
        greaterThanOrEqualTo(80),
      );

      // Zaliczenie pozostałych modułów 2..22 dla odblokowania Egzaminu Wewnętrznego
      for (int m = 2; m <= 22; m++) {
        await OskCourseRepository.instance.recordModuleQuizScore(m, 92);
      }

      // 3c. Oficjalny Egzamin Wewnętrzny Teoretyczny OSK (klawiatura fizyczna T/N, A/B/C, Space)
      router.push('/osk/internal-exam');
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('osk_exam_student_name_field')),
        'Jan Testowy',
      );
      await tester.enterText(
        find.byKey(const Key('osk_exam_pkk_field')),
        '12345678901234567890',
      );
      await tester.tap(find.byKey(const Key('osk_exam_start_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_exam_question_counter')),
        findsOneWidget,
      );

      for (int i = 0; i < 32; i++) {
        final QuestionModel q = internalExamService.state.currentQuestion!;
        if (q.isYesNo) {
          if (internalExamService.state.isBasicReadingPhase) {
            await tester.sendKeyEvent(LogicalKeyboardKey.space);
            await tester.pump();
          }
          final LogicalKeyboardKey answerKey = q.correctAnswer == 'Tak'
              ? LogicalKeyboardKey.keyT
              : LogicalKeyboardKey.keyN;
          await tester.sendKeyEvent(answerKey);
        } else {
          final LogicalKeyboardKey answerKey = switch (q.correctAnswer) {
            'A' => LogicalKeyboardKey.keyA,
            'B' => LogicalKeyboardKey.keyB,
            _ => LogicalKeyboardKey.keyC,
          };
          await tester.sendKeyEvent(answerKey);
        }
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // =========================================================================
      // ETAP 4: Weryfikacja Dokumentacji dla Starostwa i Instruktora
      // =========================================================================
      expect(find.byKey(const Key('osk_exam_passed_banner')), findsOneWidget);
      expect(
        find.text(
          '🟢 EGZAMIN WEWNĘTRZNY ZALICZONY – DOPUSZCZONY DO JAZD PRAKTYCZNYCH',
        ),
        findsOneWidget,
      );
      expect(find.text('74 / 74 pkt'), findsOneWidget);
      expect(
        OskCourseRepository.instance.progress.hasPassedInternalExam,
        isTrue,
      );

      // 4a. Cyfrowa Przepustka do Auta (OskCarPassQrScreen)
      router.push('/osk/car-pass');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('car_pass_status_shield')), findsOneWidget);
      expect(
        find.text('🟢 DOPUSZCZONY DO JAZD PRAKTYCZNYCH – TEORIA ZALICZONA'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('car_pass_qr_view')), findsOneWidget);
      expect(find.text('Jan Testowy'), findsOneWidget);

      // 4b. Oficjalny Protokół A4 (32 pytania + Raport Diagnostyczny AI dla Instruktora)
      await tester.ensureVisible(
        find.byKey(const Key('car_pass_open_protocol_button')),
      );
      await tester.tap(find.byKey(const Key('car_pass_open_protocol_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('osk_protocol_a4_sheet')), findsOneWidget);
      expect(
        find.byKey(const Key('osk_protocol_questions_table')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('osk_instructor_diagnostic_card')),
        findsOneWidget,
      );

      // 4c. Panel Kierownika OSK (OskAdminStudentsRosterView) — Jan Testowy gotowy do wejścia do auta
      router.go('/osk-admin');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('osk_admin_tab_students')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('osk_roster_add_student_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('osk_add_student_name_field')),
        'Jan Testowy',
      );
      await tester.enterText(
        find.byKey(const Key('osk_add_student_pkk_field')),
        '12345678901234567890',
      );
      await tester.enterText(
        find.byKey(const Key('osk_add_student_code_field')),
        generatedCode,
      );
      await tester.tap(find.byKey(const Key('osk_add_student_submit_button')));
      await tester.pumpAndSettle();

      final OskAdminStudentRecord janRecord = container
          .read(oskAdminStateProvider)
          .students
          .firstWhere((OskAdminStudentRecord s) => s.fullName == 'Jan Testowy');
      container
          .read(oskAdminStateProvider.notifier)
          .approveStudentForPracticalDrives(student: janRecord);
      await tester.pumpAndSettle();

      final OskAdminStudentRecord approvedJan = container
          .read(oskAdminStateProvider)
          .students
          .firstWhere((OskAdminStudentRecord s) => s.fullName == 'Jan Testowy');
      expect(approvedJan.status, OskStudentStatus.readyForCar);
      expect(approvedJan.effectivePracticalApproved, isTrue);

      await tester.enterText(
        find.byKey(const Key('osk_admin_students_search_field')),
        'Jan Testowy',
      );
      await tester.pumpAndSettle();

      expect(find.byType(OskAdminStudentsRosterView), findsOneWidget);
      expect(
        find.byKey(Key('osk_admin_student_row_${janRecord.id}')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(Key('osk_admin_student_row_${janRecord.id}')),
          matching: find.text('Jan Testowy'),
        ),
        findsOneWidget,
      );
    },
  );
}
