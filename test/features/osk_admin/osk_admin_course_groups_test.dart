import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

void main() {
  Widget wrapWithApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }

  group('OskCourseGroupScheduleGenerator', () {
    test('generates exactly 15 sessions (modules 01..15) totaling 30h on chosen weekdays', () {
      final DateTime start = DateTime(2026, 11, 2); // Monday
      final Set<int> weekdays = <int>{DateTime.monday, DateTime.wednesday};
      final List<OskGroupScheduleSession> sessions =
          OskCourseGroupScheduleGenerator.generate30hSchedule(
        startDate: start,
        weekdays: weekdays,
      );

      expect(sessions.length, 15);
      expect(
        sessions.fold<int>(0, (int sum, OskGroupScheduleSession s) => sum + s.teachingHours),
        30,
      );
      expect(sessions.first.moduleCode, '01');
      expect(sessions.last.moduleCode, '15');
      for (final OskGroupScheduleSession session in sessions) {
        expect(weekdays.contains(session.date.weekday), isTrue);
      }
    });

    test('builds Starostwo A4 HTML containing group metadata and all 15 modules', () {
      const OskAdminSchoolProfile school = OskAdminTestFixtures.testSchoolProfile;
      final List<OskAdminStudentRecord> students =
          OskAdminTestFixtures.buildDemo25Students().take(4).toList();
      final List<OskCourseGroupModel> groups =
          OskCourseGroupScheduleGenerator.buildDefaultGroupsFromStudents(
        students: students,
        school: school,
      );

      final String html = OskCourseGroupScheduleGenerator.buildStarostwoA4Html(
        group: groups.first,
        school: school,
        groupStudents: students,
      );

      expect(html, contains('HARMONOGRAM ZAJĘĆ TEORETYCZNYCH'));
      expect(html, contains(school.registryNumber));
      expect(html, contains('Moduł 01'));
      expect(html, contains('Moduł 15'));
    });

    test('Zero-Demo: zwraca pustą listę grup bez kursantów i wylicza daty dynamicznie', () {
      const OskAdminSchoolProfile school = OskAdminTestFixtures.testSchoolProfile;
      final List<OskCourseGroupModel> emptyGroups =
          OskCourseGroupScheduleGenerator.buildDefaultGroupsFromStudents(
        students: const <OskAdminStudentRecord>[],
        school: school,
      );
      expect(emptyGroups, isEmpty);

      final DateTime ref = DateTime(2027, 3, 10); // Wednesday
      final DateTime monday =
          OskCourseGroupScheduleGenerator.nextOrCurrentMonday(ref);
      expect(monday, DateTime(2027, 3, 15));
      expect(
        OskCourseGroupScheduleGenerator.defaultGroupName(now: ref),
        'Kurs Kat. B – Marzec 2027',
      );
      expect(
        OskCourseGroupScheduleGenerator.defaultGroupCode(now: ref),
        'B-2027/03 Dzienna',
      );
    });
  });

  group('OskAdminCourseGroupsView', () {
    testWidgets('displays group progress summary, 15 schedule sessions, and toggles completion',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final List<OskAdminStudentRecord> students =
          OskAdminTestFixtures.buildDemo25Students();

      await tester.pumpWidget(
        wrapWithApp(
          OskAdminCourseGroupsView(
            students: students,
            school: OskAdminTestFixtures.testSchoolProfile,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('group_progress_summary_text')), findsOneWidget);
      expect(find.textContaining('Średni postęp grupy:'), findsWidgets);
      expect(find.textContaining('Egzamin wewnętrzny zdało:'), findsWidgets);
      expect(find.text('Moduł 01'), findsOneWidget);
      expect(find.text('Moduł 15'), findsOneWidget);

      final Checkbox firstCheckboxBefore =
          tester.widget<Checkbox>(find.byKey(const Key('session_toggle_1')));
      final bool initialValue = firstCheckboxBefore.value ?? false;

      await tester.ensureVisible(find.byKey(const Key('session_toggle_1')));
      await tester.tap(find.byKey(const Key('session_toggle_1')));
      await tester.pumpAndSettle();

      final Checkbox firstCheckboxAfter =
          tester.widget<Checkbox>(find.byKey(const Key('session_toggle_1')));
      expect(firstCheckboxAfter.value, !initialValue);
    });

    testWidgets('creates a new course group with auto-generated 30h schedule',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapWithApp(
          const OskAdminCourseGroupsView(
            students: <OskAdminStudentRecord>[],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('course_groups_empty_state')), findsOneWidget);

      await tester.tap(find.byKey(const Key('create_course_group_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('create_course_group_dialog')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('group_name_field')),
        'Kurs Kat. A – Grupa Wiosenna (2027)',
      );
      await tester.enterText(
        find.byKey(const Key('group_lecturer_field')),
        'Adam Wykładowca',
      );
      await tester.tap(find.byKey(const Key('confirm_create_group_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('create_course_group_dialog')), findsNothing);
      expect(find.text('Kurs Kat. A – Grupa Wiosenna (2027)'), findsWidgets);
      expect(find.text('Moduł 01'), findsOneWidget);
      expect(find.text('Moduł 15'), findsOneWidget);
    });

    testWidgets('generates group voucher batch in 1 click and opens A4 Starostwo print dialog',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final List<OskAdminStudentRecord> students =
          OskAdminTestFixtures.buildDemo25Students();

      await tester.pumpWidget(
        wrapWithApp(
          OskAdminCourseGroupsView(
            students: students,
            school: OskAdminTestFixtures.testSchoolProfile,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('generate_group_vouchers_button')),
      );
      await tester.tap(find.byKey(const Key('generate_group_vouchers_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('generated_group_vouchers_card')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('print_group_schedule_button')),
      );
      await tester.tap(find.byKey(const Key('print_group_schedule_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('group_schedule_a4_dialog')), findsOneWidget);
      expect(
        find.text('Harmonogram Zajęć Teoretycznych Grupy (A4 dla Starostwa)'),
        findsOneWidget,
      );
    });

    testWidgets('synchronizuje grupy w czasie rzeczywistym przez OskCourseGroupsRemoteGateway',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _FakeCourseGroupsRemoteGateway gateway =
          _FakeCourseGroupsRemoteGateway();

      await tester.pumpWidget(
        wrapWithApp(
          OskAdminCourseGroupsView(
            students: const <OskAdminStudentRecord>[],
            school: OskAdminTestFixtures.testSchoolProfile,
            schoolId: 'SCH_GROUPS_1',
            currentUserUid: 'owner_1',
            remoteGateway: gateway,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final DateTime start =
          OskCourseGroupScheduleGenerator.nextOrCurrentMonday();
      final List<OskGroupScheduleSession> sessions =
          OskCourseGroupScheduleGenerator.generate30hSchedule(
        startDate: start,
        weekdays: const <int>{DateTime.monday, DateTime.wednesday},
      );
      gateway.emit(<OskCourseGroupModel>[
        OskCourseGroupModel(
          groupId: 'grp_firestore_1',
          groupName: 'Grupa Zdalna Firestore',
          licenseCategory: 'B',
          trainingMode: OskCourseTrainingMode.hybrid,
          lecturerName: 'Instruktor OSK',
          startDate: start,
          plannedEndDate: sessions.last.date,
          studentIds: const <String>[],
          scheduleSessions: sessions,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Grupa Zdalna Firestore'), findsWidgets);

      await tester.ensureVisible(find.byKey(const Key('session_toggle_1')));
      await tester.tap(find.byKey(const Key('session_toggle_1')));
      await tester.pumpAndSettle();

      expect(gateway.savedGroupIds, contains('SCH_GROUPS_1/grp_firestore_1'));
    });
  });
}

class _FakeCourseGroupsRemoteGateway implements OskCourseGroupsRemoteGateway {
  final StreamController<List<OskCourseGroupModel>> _controller =
      StreamController<List<OskCourseGroupModel>>.broadcast();
  final List<String> savedGroupIds = <String>[];

  void emit(List<OskCourseGroupModel> groups) {
    _controller.add(groups);
  }

  @override
  Stream<List<OskCourseGroupModel>> watchGroups(String schoolId) =>
      _controller.stream;

  @override
  Future<void> saveGroup({
    required String schoolId,
    required OskCourseGroupModel group,
    required String instructorUid,
    required bool isNew,
  }) async {
    savedGroupIds.add('$schoolId/${group.groupId}');
  }
}
