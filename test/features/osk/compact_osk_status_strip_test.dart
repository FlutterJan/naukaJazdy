import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_announcements_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/compact_osk_status_strip.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_assigned_homework_card.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_announcement_banner.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_header_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapWithTheme(
  Widget child, {
  ThemeData? theme,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: theme ?? AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    OskSchoolBrandingRegistry.instance.loadFromPrefs(prefs);
    OskVoucherService.instance.configure(prefs: prefs);
    OskInstructorAssignmentsService.instance.resetForTesting();
    await OskInstructorAssignmentsService.instance.init(prefs);
    OskSchoolAnnouncementsService.instance.resetForTesting(prefs: prefs);
    await OskCourseRepository.instance.ensureInitialized(prefs: prefs);
    await OskCourseRepository.instance.updateStudentProfile(
      studentFullName: '',
      pkkNumber: '',
      oskSchoolName: '',
      oskAccessCode: '',
    );
  });

  group('CompactOskStatusStrip', () {
    testWidgets(
      'ukrywa się całkowicie, gdy brak aktywnego brandingu, ogłoszeń i zadań',
      (WidgetTester tester) async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskSchoolAnnouncementsService announcementsService =
            OskSchoolAnnouncementsService.forTesting(prefs: prefs);
        final OskInstructorAssignmentsService assignmentsService =
            OskInstructorAssignmentsService.instance;

        await tester.pumpWidget(
          _wrapWithTheme(
            CompactOskStatusStrip(
              announcementsService: announcementsService,
              assignmentsService: assignmentsService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('compact_osk_status_strip')), findsNothing);
      },
    );

    testWidgets(
      'w stanie domyślnym pokazuje 1-liniowy pasek z nazwą szkoły i pigułką liczników, a po rozwinięciu renderuje pełne 3 banery',
      (WidgetTester tester) async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskSchoolAnnouncementsService announcementsService =
            OskSchoolAnnouncementsService.forTesting(prefs: prefs);
        final OskInstructorAssignmentsService assignmentsService =
            OskInstructorAssignmentsService.instance;

        const OskSchoolBrandingModel branding = OskSchoolBrandingModel(
          schoolId: 'TESTWRO',
          schoolName: 'OSK Testowa Wrocław',
          city: 'Wrocław',
          oskRegistryNumber: '00421464P',
          phoneNumber: '+48 71 780 42 10',
          accentColorHex: 0xFF2563EB,
          logoInitials: 'TW',
        );

        final OskSchoolAnnouncement announcement =
            await announcementsService.publishAnnouncement(
          type: OskAnnouncementType.organizational,
          title: 'Zmiana godzin biura w piątek',
          body: 'Biuro OSK czynne od 10:00 do 18:00.',
          schoolName: branding.schoolName,
          targetStudentCount: 15,
        );

        final OskInstructorAssignment assignment =
            assignmentsService.assignFromTemplate(
          studentId: 'local_student',
          studentName: 'Jan Kursant',
          instructorName: 'Piotr Nowak',
          template: OskInstructorAssignmentsService.templates.first,
          dueAt: DateTime(2026, 12, 10, 18, 0),
          now: DateTime(2026, 12, 1, 10, 0),
        );

        bool progressTapped = false;
        OskInstructorAssignment? solvedAssignment;

        await tester.pumpWidget(
          _wrapWithTheme(
            CompactOskStatusStrip(
              brandingOverride: branding,
              remainingProDaysOverride: 60,
              carProgressPercentOverride: 45,
              announcementsService: announcementsService,
              assignmentsService: assignmentsService,
              studentIdOverride: 'local_student',
              nowOverride: DateTime(2026, 12, 1, 12, 0),
              onProgressTap: () => progressTapped = true,
              onSolveHomeworkTap: (OskInstructorAssignment a) {
                solvedAssignment = a;
              },
            ),
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('compact_osk_status_strip')),
          findsOneWidget,
        );
        expect(find.text(branding.schoolName), findsOneWidget);
        expect(find.text('1 zadanie • 1 komunikat'), findsOneWidget);
        expect(find.text('Rozwiń'), findsOneWidget);

        // Brak pilnego terminu/alarmu -> brak pulsu pilności.
        expect(
          find.byKey(const Key('compact_osk_urgent_pulse')),
          findsNothing,
        );

        // Pełne banery są schowane do czasu rozwinięcia.
        expect(find.byType(OskSchoolHeaderBanner), findsNothing);
        expect(find.byType(OskSchoolAnnouncementBanner), findsNothing);
        expect(find.byType(OskAssignedHomeworkCard), findsNothing);

        // Rozwinięcie paska odsłania wszystkie 3 pełne widżety wraz z ich kluczami.
        await tester.tap(
          find.byKey(const Key('compact_osk_expand_toggle_btn')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Zwiń'), findsOneWidget);
        expect(find.byKey(const Key('osk_school_header_banner')), findsOneWidget);
        expect(
          find.byKey(Key('osk_school_announcement_banner_${announcement.id}')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_assigned_homework_card')),
          findsOneWidget,
        );

        // Akcje wewnątrz rozwiniętych kart działają bez utraty funkcjonalności.
        await tester.tap(find.byKey(const Key('osk_banner_progress_btn')));
        await tester.pump();
        expect(progressTapped, isTrue);

        final Finder solveBtn =
            find.byKey(const Key('osk_homework_solve_button'));
        await tester.ensureVisible(solveBtn);
        await tester.pump();
        await tester.tap(solveBtn);
        await tester.pump();
        expect(solvedAssignment?.id, assignment.id);

        // Ponowne zwinięcie ukrywa pełne banery.
        final Finder toggleBtn =
            find.byKey(const Key('compact_osk_expand_toggle_btn'));
        await tester.ensureVisible(toggleBtn);
        await tester.pump();
        await tester.tap(toggleBtn);
        await tester.pumpAndSettle();
        expect(find.byType(OskSchoolHeaderBanner), findsNothing);
      },
    );

    testWidgets(
      'dla pilnego zadania lub komunikatu alarmowego pokazuje puls/akcent i pozwala 1 kliknięciem rozpocząć zadanie',
      (WidgetTester tester) async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskSchoolAnnouncementsService announcementsService =
            OskSchoolAnnouncementsService.forTesting(prefs: prefs);
        final OskInstructorAssignmentsService assignmentsService =
            OskInstructorAssignmentsService.instance;

        const OskSchoolBrandingModel branding = OskSchoolBrandingModel(
          schoolId: 'KRKTEST',
          schoolName: 'OSK Testowa Kraków',
          city: 'Kraków',
          accentColorHex: 0xFF0EA5E9,
          logoInitials: 'KT',
        );

        await announcementsService.publishAnnouncement(
          type: OskAnnouncementType.firstAid,
          title: 'Pilne: zajęcia z Pierwszej Pomocy jutro o 17:00',
          body: 'Obecność obowiązkowa z ratownikiem medycznym.',
          schoolName: branding.schoolName,
        );

        final DateTime now = DateTime(2026, 11, 23, 12, 0);
        final OskInstructorAssignment urgentHomework =
            assignmentsService.assignFromTemplate(
          studentId: 'stu_urgent',
          studentName: 'Anna Nowak',
          instructorName: 'Piotr Nowak',
          template: OskInstructorAssignmentsService.templates.first,
          dueAt: now.add(const Duration(hours: 6)),
          now: now,
        );

        OskInstructorAssignment? quickStarted;

        await tester.pumpWidget(
          _wrapWithTheme(
            CompactOskStatusStrip(
              brandingOverride: branding,
              announcementsService: announcementsService,
              assignmentsService: assignmentsService,
              studentIdOverride: 'stu_urgent',
              nowOverride: now,
              onSolveHomeworkTap: (OskInstructorAssignment a) {
                quickStarted = a;
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const Key('compact_osk_urgent_pulse')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('compact_osk_quick_start_homework_btn')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('compact_osk_quick_start_homework_btn')),
        );
        await tester.pump();
        expect(quickStarted?.id, urgentHomework.id);
      },
    );

    testWidgets(
      'renderuje się bez przepełnienia na wąskim mobile 375px w Light i Dark Mode oraz na DashboardScreen',
      (WidgetTester tester) async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        const OskSchoolBrandingModel branding = OskSchoolBrandingModel(
          schoolId: 'TESTWRO',
          schoolName: 'OSK Testowa Wrocław',
          city: 'Wrocław',
          oskRegistryNumber: '00421464P',
          phoneNumber: '+48 71 780 42 10',
          accentColorHex: 0xFF2563EB,
          logoInitials: 'TW',
        );

        final OskSchoolAnnouncementsService announcementsService =
            OskSchoolAnnouncementsService.forTesting(prefs: prefs);
        await announcementsService.publishAnnouncement(
          type: OskAnnouncementType.firstAid,
          title: 'Obowiązkowe zajęcia RKO',
          body: 'Sala nr 1, czwartek 17:00.',
          schoolName: branding.schoolName,
        );
        final OskInstructorAssignmentsService assignmentsService =
            OskInstructorAssignmentsService.instance;
        assignmentsService.assignFromTemplate(
          studentId: 'stu_mobile',
          studentName: 'Kacper',
          instructorName: 'Piotr Nowak',
          template: OskInstructorAssignmentsService.templates.first,
        );

        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final ThemeData theme in <ThemeData>[
          AppTheme.lightTheme,
          AppTheme.darkTheme,
        ]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              CompactOskStatusStrip(
                brandingOverride: branding,
                announcementsService: announcementsService,
                assignmentsService: assignmentsService,
                studentIdOverride: 'stu_mobile',
              ),
              theme: theme,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('compact_osk_status_strip')),
            findsOneWidget,
          );
        }

        // Weryfikacja integracji z DashboardScreen po aktywacji kodu szkoły.
        await prefs.setString(
          AppSettingsKeys.userJourneyMode,
          AppUserJourneyMode.oskSchoolStudent.name,
        );
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
        });
        await OskCourseRepository.instance.updateStudentProfile(
          studentFullName: 'Jan Testowy',
          pkkNumber: 'PKK-123',
          oskSchoolName: branding.schoolName,
          oskAccessCode: 'OSK-AUTOSTART-B90-ABCD',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const DashboardScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const Key('compact_osk_status_strip')),
          findsOneWidget,
        );
        expect(find.byType(OskSchoolHeaderBanner), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
