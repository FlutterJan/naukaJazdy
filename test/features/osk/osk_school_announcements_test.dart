import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_announcements_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_announcement_banner.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_announcements_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: SingleChildScrollView(child: child),
    ),
  );
}

OskAdminStudentRecord _buildDemoStudent({
  required String id,
  required String fullName,
  required String groupName,
}) {
  return OskAdminStudentRecord(
    id: id,
    fullName: fullName,
    pkkNumber: 'PKK-$id',
    phone: '+48 600 000 000',
    email: '$id@example.com',
    languageCode: 'PL',
    category: 'B',
    groupName: groupName,
    completedModules: 5,
    studyHoursCompleted: 10.0,
    internalExamAttempts: 0,
    lastActivityDaysAgo: 1,
    firstDriveTomorrow: false,
    weakestTopic: 'Skrzyżowania',
    assignedInstructor: 'Marek Kowalczyk',
    enrolledAt: DateTime(2026, 10, 1),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('OskSchoolAnnouncementsService (Unit)', () {
    test('publikuje 4 typy ogłoszeń, filtruje po grupie i zapisuje w SharedPreferences', () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskSchoolAnnouncementsService service =
          OskSchoolAnnouncementsService.forTesting(prefs: prefs);

      final OskSchoolAnnouncement firstAid = await service.publishAnnouncement(
        type: OskAnnouncementType.firstAid,
        title: 'Zajęcia z Pierwszej Pomocy',
        body: 'Obowiązkowe RKO z ratownikiem medycznym w sali nr 1.',
        eventDate: DateTime(2026, 11, 25, 17, 0),
        actionUrl: 'tel:+48221002030',
        actionLabel: 'Zadzwoń do biura',
        targetGroupName: null,
        authorName: 'Kierownik OSK',
        schoolName: 'OSK Expert',
        targetStudentCount: 20,
      );

      final OskSchoolAnnouncement groupLecture =
          await service.publishAnnouncement(
        type: OskAnnouncementType.lectureSchedule,
        title: 'Dyżur egzaminów wewnętrznych',
        body: 'Dodatkowy dyżur w piątek 16:00-19:00.',
        targetGroupName: 'Grupa B-04/2026',
        targetStudentCount: 8,
      );

      await service.publishAnnouncement(
        type: OskAnnouncementType.extraDrives,
        title: 'Wolne jazdy przed WORD',
        body: 'Dostępne 2 okna 2h jutro rano.',
      );

      await service.publishAnnouncement(
        type: OskAnnouncementType.organizational,
        title: 'Zmiana godzin biura',
        body: 'W sobotę biuro czynne 9:00-13:00.',
      );

      expect(service.announcements.length, 4);
      expect(firstAid.type.emoji, '🚑');
      expect(groupLecture.isForAllStudents, isFalse);

      // Kursant z Grupy B-04/2026 widzi wszystkie 4 komunikaty.
      expect(
        service
            .unreadForStudent(
              studentId: 's1',
              groupName: 'Grupa B-04/2026',
            )
            .length,
        4,
      );

      // Kursant z innej grupy widzi 3 komunikaty ogólne (bez komunikatu Grupy B-04/2026).
      expect(
        service
            .unreadForStudent(
              studentId: 's2',
              groupName: 'Grupa B-05/2026',
            )
            .length,
        3,
      );

      // Weryfikacja trwałości w nowej instancji po odczycie z SharedPreferences.
      final OskSchoolAnnouncementsService reloaded =
          OskSchoolAnnouncementsService.forTesting(prefs: prefs);
      expect(reloaded.announcements.length, 4);
      expect(
        reloaded.announcements.any((OskSchoolAnnouncement a) => a.id == firstAid.id),
        isTrue,
      );
    });

    test('potwierdzanie odczytu zwiększa licznik i usuwa komunikat z nieprzeczytanych', () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskSchoolAnnouncementsService service =
          OskSchoolAnnouncementsService.forTesting(prefs: prefs);

      final OskSchoolAnnouncement ann = await service.publishAnnouncement(
        type: OskAnnouncementType.firstAid,
        title: 'Pierwsza pomoc',
        body: 'Obecność obowiązkowa.',
        targetStudentCount: 10,
      );

      expect(ann.acknowledgedCount, 0);
      expect(ann.confirmationCounterLabel, '0 / 10 kursantów potwierdziło');

      final bool ack1 = await service.acknowledgeAnnouncement(
        announcementId: ann.id,
        studentId: 'student_1',
      );
      final bool ackDuplicate = await service.acknowledgeAnnouncement(
        announcementId: ann.id,
        studentId: 'student_1',
      );
      final bool ack2 = await service.acknowledgeAnnouncement(
        announcementId: ann.id,
        studentId: 'student_2',
      );

      expect(ack1, isTrue);
      expect(ackDuplicate, isFalse);
      expect(ack2, isTrue);

      final OskSchoolAnnouncement updated = service.announcements.first;
      expect(updated.acknowledgedCount, 2);
      expect(updated.isAcknowledgedBy('student_1'), isTrue);
      expect(updated.isAcknowledgedBy('student_2'), isTrue);
      expect(updated.confirmationCounterLabel, '2 / 10 kursantów potwierdziło');

      expect(service.unreadForStudent(studentId: 'student_1'), isEmpty);
      expect(service.unreadForStudent(studentId: 'student_3').length, 1);

      final bool deleted = await service.deleteAnnouncement(ann.id);
      expect(deleted, isTrue);
      expect(service.announcements, isEmpty);
    });

    test('synchronizuje ogłoszenia i potwierdzenia odczytu w czasie rzeczywistym przez gateway', () async {
      final _FakeAnnouncementsRemoteGateway gateway =
          _FakeAnnouncementsRemoteGateway();
      final OskSchoolAnnouncementsService service =
          OskSchoolAnnouncementsService.forTesting(remoteGateway: gateway);

      service.bindSchool(
        schoolId: 'SCH_1',
        userUid: 'student_uid_1',
        isStaff: false,
      );

      final OskSchoolAnnouncement remoteAnn = OskSchoolAnnouncement(
        id: 'ann_remote_1',
        type: OskAnnouncementType.organizational,
        title: 'Zdalny komunikat biura',
        body: 'Nowy harmonogram zajęć.',
        createdAt: DateTime.now(),
      );
      gateway.emit(<OskSchoolAnnouncement>[remoteAnn]);
      await Future<void>.delayed(Duration.zero);

      expect(service.announcements.length, 1);
      expect(service.announcements.first.id, 'ann_remote_1');

      await service.acknowledgeAnnouncement(
        announcementId: 'ann_remote_1',
        studentId: 'student_uid_1',
      );
      expect(gateway.acknowledgedCalls, <String>['SCH_1/ann_remote_1/student_uid_1']);

      service.dispose();
    });
  });

  group('OskSchoolAnnouncementBanner & OskAdminAnnouncementsView (Widget)', () {
    testWidgets('baner wyświetla ogłoszenie i znika po kliknięciu „Potwierdzam zapoznanie się”', (WidgetTester tester) async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskSchoolAnnouncementsService service =
          OskSchoolAnnouncementsService.forTesting(prefs: prefs);

      final OskSchoolAnnouncement ann = await service.publishAnnouncement(
        type: OskAnnouncementType.firstAid,
        title: 'Szkolenie z ratownikiem medycznym',
        body: 'Spotkanie w czwartek o 17:30 w głównej sali OSK.',
        eventDate: DateTime(2026, 11, 26, 17, 30),
        actionUrl: 'tel:+48221002030',
        actionLabel: 'Kontakt z biurem',
        schoolName: 'OSK Expert',
        targetStudentCount: 5,
      );

      bool actionClicked = false;

      await tester.pumpWidget(
        _wrapWithTheme(
          OskSchoolAnnouncementBanner(
            service: service,
            studentIdOverride: 'kursant_jan',
            onActionTap: (_) => actionClicked = true,
          ),
        ),
      );

      expect(
        find.byKey(Key('osk_school_announcement_banner_${ann.id}')),
        findsOneWidget,
      );
      expect(find.text('Szkolenie z ratownikiem medycznym'), findsOneWidget);
      expect(find.textContaining('Termin: 26.11.2026, 17:30'), findsOneWidget);
      expect(find.text('Kontakt z biurem'), findsOneWidget);
      expect(find.text('Potwierdzam zapoznanie się'), findsOneWidget);

      await tester.tap(find.byKey(const Key('osk_announcement_action_button')));
      await tester.pump();
      expect(actionClicked, isTrue);

      await tester.tap(
        find.byKey(const Key('osk_announcement_acknowledge_button')),
      );
      await tester.pumpAndSettle();

      expect(service.announcements.first.acknowledgedCount, 1);
      expect(
        find.byKey(Key('osk_school_announcement_banner_${ann.id}')),
        findsNothing,
      );
    });

    testWidgets('Panel Kierownika OSK publikuje ogłoszenie i pokazuje licznik potwierdzeń', (WidgetTester tester) async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskSchoolAnnouncementsService service =
          OskSchoolAnnouncementsService.forTesting(prefs: prefs);

      final OskAdminState adminState = OskAdminState.initial().copyWith(
        isAuthenticated: true,
        students: <OskAdminStudentRecord>[
          _buildDemoStudent(
            id: 's1',
            fullName: 'Anna Nowak',
            groupName: 'Grupa B-04/2026',
          ),
          _buildDemoStudent(
            id: 's2',
            fullName: 'Piotr Kowalski',
            groupName: 'Grupa B-04/2026',
          ),
        ],
      );

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _wrapWithTheme(
          OskAdminAnnouncementsView(
            adminState: adminState,
            service: service,
          ),
        ),
      );

      await tester.tap(
        find.byKey(const Key('osk_admin_announcement_type_extraDrives')),
      );
      await tester.pump();

      await tester.enterText(
        find.byKey(const Key('osk_admin_announcement_title_field')),
        'Wolne jazdy przed egzaminem WORD',
      );
      await tester.enterText(
        find.byKey(const Key('osk_admin_announcement_body_field')),
        'Mamy 3 wolne terminy w piątek na placu manewrowym.',
      );

      await tester.tap(
        find.byKey(const Key('osk_admin_announcement_publish_button')),
      );
      await tester.pumpAndSettle();

      expect(service.announcements.length, 1);
      final String annId = service.announcements.first.id;
      expect(
        find.byKey(Key('osk_admin_announcement_ack_counter_$annId')),
        findsOneWidget,
      );
      expect(find.text('0 / 2 kursantów potwierdziło'), findsOneWidget);

      await service.acknowledgeAnnouncement(
        announcementId: annId,
        studentId: 's1',
      );
      await tester.pump();

      expect(find.text('1 / 2 kursantów potwierdziło'), findsOneWidget);
    });
  });
}

class _FakeAnnouncementsRemoteGateway implements OskAnnouncementsRemoteGateway {
  final StreamController<List<OskSchoolAnnouncement>> _controller =
      StreamController<List<OskSchoolAnnouncement>>.broadcast();
  final List<String> acknowledgedCalls = <String>[];

  void emit(List<OskSchoolAnnouncement> items) {
    _controller.add(items);
  }

  @override
  Stream<List<OskSchoolAnnouncement>> watchAnnouncements({
    required String schoolId,
    required bool isStaff,
    String? userUid,
  }) =>
      _controller.stream;

  @override
  Future<void> publishAnnouncement({
    required String schoolId,
    required OskSchoolAnnouncement announcement,
    String? authorUid,
  }) async {}

  @override
  Future<void> acknowledgeAnnouncement({
    required String schoolId,
    required String announcementId,
    required String studentUid,
  }) async {
    acknowledgedCalls.add('$schoolId/$announcementId/$studentUid');
  }

  @override
  Future<void> deleteAnnouncement({
    required String schoolId,
    required String announcementId,
  }) async {}
}
