import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

class _FakeScheduleAdminRemoteAdapter implements OskAdminRemoteAdapter {
  final List<OskDrivingInstructorVehicle> upsertedInstructors =
      <OskDrivingInstructorVehicle>[];
  final List<String> deletedInstructors = <String>[];
  final List<OskInstructorScheduleSlot> publishedSlots =
      <OskInstructorScheduleSlot>[];
  final List<String> deletedSlots = <String>[];
  final List<String> signedLessons = <String>[];

  @override
  Stream<List<OskAdminStudentRecord>> watchSchoolStudents(
    String schoolId, {
    String? instructorId,
  }) =>
      const Stream<List<OskAdminStudentRecord>>.empty();

  @override
  Stream<List<OskDrivingInstructorVehicle>> watchSchoolInstructors(
    String schoolId,
  ) =>
      const Stream<List<OskDrivingInstructorVehicle>>.empty();

  @override
  Stream<List<OskRemoteScheduleSlot>> watchSchoolScheduleSlots(
    String schoolId, {
    String? instructorId,
  }) =>
      const Stream<List<OskRemoteScheduleSlot>>.empty();

  @override
  Future<void> upsertInstructorRemote({
    required String schoolId,
    required OskDrivingInstructorVehicle instructor,
  }) async {
    upsertedInstructors.add(instructor);
  }

  @override
  Future<void> deleteInstructorRemote({
    required String schoolId,
    required String instructorId,
  }) async {
    deletedInstructors.add(instructorId);
  }

  @override
  Future<void> publishScheduleSlotsRemote({
    required String schoolId,
    required List<OskInstructorScheduleSlot> slots,
  }) async {
    publishedSlots.addAll(slots);
  }

  @override
  Future<void> deleteScheduleSlotRemote({
    required String schoolId,
    required String slotId,
  }) async {
    deletedSlots.add(slotId);
  }

  @override
  Future<void> assignHomeworkRemote({
    required String schoolId,
    required String studentId,
    required String instructorId,
    String? instructorName,
    required String taskDescription,
    String? assignmentId,
    List<int> categoryIndices = const <int>[],
    int targetQuestionCount = 20,
    DateTime? dueAt,
  }) async {}

  @override
  Future<void> signPracticalLessonRemote({
    required String schoolId,
    required OskInstructorScheduleSlot completedSlot,
    required String studentId,
    required double addedHours,
  }) async {
    signedLessons.add('${completedSlot.id}:$studentId:$addedHours');
  }
}

Future<ProviderContainer> _pumpAdminPortalOnScheduleTab(
  WidgetTester tester, {
  Size surfaceSize = const Size(1440, 900),
  List<OskDrivingInstructorVehicle> initialInstructors =
      const <OskDrivingInstructorVehicle>[],
  List<OskInstructorScheduleSlot> initialSlots =
      const <OskInstructorScheduleSlot>[],
  List<OskAdminStudentRecord> initialStudents = const <OskAdminStudentRecord>[],
  _FakeScheduleAdminRemoteAdapter? remoteAdapter,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  DrivingLessonsRepository.instance.syncFromPrefs(prefs);
  OskPracticalLessonsChecklistService.instance.resetCache();
  OskPracticalLessonsChecklistService.instance.syncFromPrefs(prefs);

  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final FakeOskAdminAuthGateway authGateway = FakeOskAdminAuthGateway();
  final ProviderContainer container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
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

  container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
        school: OskAdminTestFixtures.testSchoolProfile,
        students: initialStudents,
        fleetInstructors: initialInstructors,
        scheduleSlots: initialSlots,
        isDemoSession: false,
      );
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('osk_admin_tab_schedule')));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('OskInstructorScheduleView (Flota + Grafik Zero-Demo)', () {
    testWidgets(
      'wyświetla pusty stan floty bez danych demo oraz pozwala dodać instruktora i wystawić wolne terminy na tydzień',
      (WidgetTester tester) async {
        final _FakeScheduleAdminRemoteAdapter remoteAdapter =
            _FakeScheduleAdminRemoteAdapter();
        final ProviderContainer container =
            await _pumpAdminPortalOnScheduleTab(
          tester,
          remoteAdapter: remoteAdapter,
        );

        expect(
          find.text('Grafik Jazd & Instruktorzy Szkoły'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_schedule_empty_instructors')),
          findsOneWidget,
        );

        // Dodanie instruktora i pojazdu szkoleniowego
        final Finder addInstBtn = find.byKey(
          const Key('osk_schedule_add_instructor_button'),
        );
        await tester.ensureVisible(addInstBtn);
        await tester.pumpAndSettle();
        await tester.tap(addInstBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('osk_instructor_editor_dialog')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('osk_instructor_name_field')),
          'Krzysztof Bąk',
        );
        await tester.enterText(
          find.byKey(const Key('osk_instructor_car_field')),
          'Toyota Yaris IV',
        );
        await tester.enterText(
          find.byKey(const Key('osk_instructor_plate_field')),
          'WA 9988Z',
        );
        await tester.enterText(
          find.byKey(const Key('osk_instructor_phone_field')),
          '+48 600 100 200',
        );
        await tester.tap(
          find.byKey(const Key('osk_instructor_save_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_schedule_empty_instructors')),
          findsNothing,
        );
        expect(find.text('Krzysztof Bąk'), findsOneWidget);
        expect(find.text('Toyota Yaris IV (WA 9988Z)'), findsOneWidget);
        expect(
          container.read(oskAdminStateProvider).instructors.length,
          1,
        );

        // Wystawienie wolnych terminów na ten tydzień
        final Finder publishBtn = find.byKey(
          const Key('osk_schedule_publish_week_button'),
        );
        await tester.ensureVisible(publishBtn);
        await tester.pumpAndSettle();
        await tester.tap(publishBtn);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Wystawiono 25 wolnych terminów jazd'),
          findsWidgets,
        );
        expect(find.text('Wolne bloki 2h: 25'), findsOneWidget);
        expect(
          container.read(oskAdminStateProvider).scheduleSlots.length,
          25,
        );

        // Przełączenie na kalendarz tygodniowy
        final Finder weekMode = find.byKey(const Key('osk_schedule_mode_week'));
        await tester.ensureVisible(weekMode);
        await tester.pumpAndSettle();
        await tester.tap(weekMode);
        await tester.pumpAndSettle();

        expect(find.textContaining('bloków)'), findsWidgets);
      },
    );

    testWidgets(
      'potwierdza odbycie 2h jazdy, aktualizuje licznik X/30h oraz dopisuje jazdę do Elektronicznej Karty Zajęć i listy 20 zadań WORD',
      (WidgetTester tester) async {
        final DateTime today = DateTime.now();
        final DateTime normalizedToday =
            DateTime(today.year, today.month, today.day);
        final List<OskAdminStudentRecord> students =
            OskAdminTestFixtures.buildDemo25Students().take(2).toList();
        const List<OskDrivingInstructorVehicle> instructors =
            <OskDrivingInstructorVehicle>[
          OskDrivingInstructorVehicle(
            id: 'inst_marek',
            instructorName: 'Marek Kowalczyk',
            carModel: 'Hyundai i20',
            plateNumber: 'WA 5021K',
            categories: <String>['B'],
          ),
        ];
        final List<OskInstructorScheduleSlot> slots =
            <OskInstructorScheduleSlot>[
          OskInstructorScheduleSlot(
            id: 'slot_1',
            instructorId: 'inst_marek',
            instructorName: 'Marek Kowalczyk',
            vehicleModel: 'Hyundai i20',
            plateNumber: 'WA 5021K',
            date: normalizedToday,
            window: OskBookingTimeWindow.slot10_12,
            status: OskInstructorSlotStatus.booked,
            studentId: students.first.id,
            studentName: students.first.fullName,
            studentPhone: students.first.phone,
            aiDiagnosticNote:
                'Uwaga na tej jeździe: kursant miał błędy na rondach i strzałce S-2',
          ),
        ];

        await _pumpAdminPortalOnScheduleTab(
          tester,
          initialInstructors: instructors,
          initialSlots: slots,
          initialStudents: students,
        );

        expect(
          find.textContaining(
            'Uwaga na tej jeździe: kursant miał błędy na rondach i strzałce S-2',
          ),
          findsOneWidget,
        );

        // Kliknięcie przycisku potwierdzenia pierwszej zarezerwowanej jazdy (slot_1)
        final Finder confirmBtn = find.byKey(
          const Key('osk_schedule_confirm_drive_slot_1'),
        );
        expect(confirmBtn, findsOneWidget);
        await tester.ensureVisible(confirmBtn);
        await tester.pumpAndSettle();
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_confirm_drive_dialog')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('osk_confirm_drive_km_field')),
          '42',
        );
        await tester.tap(find.byKey(const Key('osk_confirm_drive_star_5')));
        await tester.tap(
          find.byKey(
            const Key('osk_confirm_drive_skill_skill_06_parallel_parking'),
          ),
        );
        await tester.enterText(
          find.byKey(const Key('osk_confirm_drive_note_field')),
          'Świetny postęp na rondach, na kolejnej jeździe trasa WORD.',
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('osk_confirm_drive_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_confirm_drive_dialog')),
          findsNothing,
        );
        expect(
          find.textContaining('Podpisano w Karcie Zajęć • 42 km • Ocena: 5/5 ★'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('osk_schedule_student_hours_slot_1')),
              )
              .data,
          '2 / 30 h',
        );

        final DrivingLessonsRepository lessonsRepo =
            DrivingLessonsRepository.instance;
        expect(lessonsRepo.entries.length, 1);
        expect(lessonsRepo.entries.first.durationHours, 2.0);
        expect(lessonsRepo.entries.first.rating, 5);
        expect(lessonsRepo.entries.first.note, contains('42 km'));
        expect(
          lessonsRepo.entries.first.note,
          contains('Świetny postęp na rondach'),
        );
      },
    );
  });
}
