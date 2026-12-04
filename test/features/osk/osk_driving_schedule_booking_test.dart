import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_booking_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _passAllTheoryAndInternalExam(OskCourseRepository repo) async {
  for (int m = 1; m <= OskCourseCurriculumModel.totalModulesCount; m++) {
    await repo.recordModuleQuizScore(m, 90);
  }
  await repo.recordInternalExamAttempt(
    OskInternalExamAttemptRecord(
      attemptId: 'exam_pass_1',
      attemptedAt: DateTime(2026, 11, 20, 12, 0),
      score: 70,
      maxScore: 74,
      durationSeconds: 900,
      questions: const <OskInternalExamQuestionRecord>[],
    ),
  );
}

class _FakeStudentBookingGateway implements OskStudentBookingGateway {
  final StreamController<List<OskDrivingInstructorVehicle>>
      instructorsController =
      StreamController<List<OskDrivingInstructorVehicle>>.broadcast();
  final StreamController<List<OskRemoteScheduleSlot>> scheduleController =
      StreamController<List<OskRemoteScheduleSlot>>.broadcast();

  List<OskDrivingInstructorVehicle> currentInstructors;
  List<OskRemoteScheduleSlot> currentSlots;
  final String studentUid;

  final List<({String schoolId, String slotId, String? notes})> bookCalls =
      <({String schoolId, String slotId, String? notes})>[];
  final List<({String schoolId, String slotId, String? notes})> cancelCalls =
      <({String schoolId, String slotId, String? notes})>[];

  _FakeStudentBookingGateway({
    List<OskDrivingInstructorVehicle> initialInstructors =
        const <OskDrivingInstructorVehicle>[],
    List<OskRemoteScheduleSlot> initialSlots = const <OskRemoteScheduleSlot>[],
  })  : studentUid = 'student_uid_1',
        currentInstructors = List<OskDrivingInstructorVehicle>.from(
          initialInstructors,
        ),
        currentSlots = List<OskRemoteScheduleSlot>.from(initialSlots);

  @override
  Stream<List<OskDrivingInstructorVehicle>> watchInstructors(String schoolId) {
    return Stream<List<OskDrivingInstructorVehicle>>.multi(
      (MultiStreamController<List<OskDrivingInstructorVehicle>> controller) {
        controller.add(currentInstructors);
        final StreamSubscription<List<OskDrivingInstructorVehicle>> sub =
            instructorsController.stream.listen(
          controller.add,
          onError: controller.addError,
        );
        controller.onCancel = sub.cancel;
      },
    );
  }

  @override
  Stream<List<OskRemoteScheduleSlot>> watchScheduleSlots({
    required String schoolId,
    required String studentUid,
  }) {
    return Stream<List<OskRemoteScheduleSlot>>.multi(
      (MultiStreamController<List<OskRemoteScheduleSlot>> controller) {
        controller.add(currentSlots);
        final StreamSubscription<List<OskRemoteScheduleSlot>> sub =
            scheduleController.stream.listen(
          controller.add,
          onError: controller.addError,
        );
        controller.onCancel = sub.cancel;
      },
    );
  }

  @override
  Future<OskBookingActionResult> bookDrivingSlot({
    required String schoolId,
    required String slotId,
    String? notes,
  }) async {
    bookCalls.add((schoolId: schoolId, slotId: slotId, notes: notes));
    final int idx = currentSlots.indexWhere(
      (OskRemoteScheduleSlot s) => s.slotId == slotId,
    );
    if (idx < 0 || !currentSlots[idx].isOpen) {
      return const OskBookingActionResult(
        success: false,
        messagePl: 'Wybrany termin został już zarezerwowany.',
      );
    }
    currentSlots[idx] = currentSlots[idx].copyWith(
      status: 'booked',
      studentId: studentUid,
      notes: notes,
    );
    scheduleController.add(List<OskRemoteScheduleSlot>.from(currentSlots));
    return const OskBookingActionResult(
      success: true,
      messagePl: 'Zarezerwowano termin jazdy praktycznej.',
    );
  }

  @override
  Future<OskBookingActionResult> cancelDrivingSlot({
    required String schoolId,
    required String slotId,
    String? notes,
  }) async {
    cancelCalls.add((schoolId: schoolId, slotId: slotId, notes: notes));
    final int idx = currentSlots.indexWhere(
      (OskRemoteScheduleSlot s) => s.slotId == slotId,
    );
    if (idx < 0 || !currentSlots[idx].isBooked) {
      return const OskBookingActionResult(
        success: false,
        messagePl: 'Nie znaleziono wskazanej rezerwacji.',
      );
    }
    currentSlots[idx] = currentSlots[idx].copyWith(
      status: 'open',
      clearStudentId: true,
    );
    scheduleController.add(List<OskRemoteScheduleSlot>.from(currentSlots));
    return const OskBookingActionResult(
      success: true,
      messagePl: 'Odwołano jazdę.',
    );
  }

  Future<void> dispose() async {
    await instructorsController.close();
    await scheduleController.close();
  }
}

List<OskDrivingInstructorVehicle> _testInstructors() =>
    const <OskDrivingInstructorVehicle>[
      OskDrivingInstructorVehicle(
        id: 'inst_test_1',
        uid: 'uid_inst_1',
        instructorName: 'Tomasz Kowalczyk',
        carModel: 'Hyundai i20',
        plateNumber: 'WX 1100A',
        categories: <String>['B'],
        gearboxLabel: 'Manual 6-bieg.',
        specializationPl: 'Trasy egzaminacyjne i plac',
      ),
      OskDrivingInstructorVehicle(
        id: 'inst_test_2',
        uid: 'uid_inst_2',
        instructorName: 'Magdalena Zielińska',
        carModel: 'Toyota Yaris IV',
        plateNumber: 'WX 2200B',
        categories: <String>['B'],
        gearboxLabel: 'Manual 6-bieg.',
        specializationPl: 'Ronda i skrzyżowania wielopasmowe',
      ),
    ];

List<OskRemoteScheduleSlot> _testPublishedSlots() => <OskRemoteScheduleSlot>[
      OskRemoteScheduleSlot(
        slotId: 'slot_inst_test_1_2026-11-23_18_20',
        instructorUid: 'uid_inst_1',
        startAt: DateTime(2026, 11, 23, 18, 0),
        endAt: DateTime(2026, 11, 23, 20, 0),
        status: 'open',
      ),
      OskRemoteScheduleSlot(
        slotId: 'slot_inst_test_1_2026-11-25_08_10',
        instructorUid: 'uid_inst_1',
        startAt: DateTime(2026, 11, 25, 8, 0),
        endAt: DateTime(2026, 11, 25, 10, 0),
        status: 'open',
      ),
      OskRemoteScheduleSlot(
        slotId: 'slot_inst_test_2_2026-11-25_10_12',
        instructorUid: 'uid_inst_2',
        startAt: DateTime(2026, 11, 25, 10, 0),
        endAt: DateTime(2026, 11, 25, 12, 0),
        status: 'open',
      ),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime fixedNow = DateTime(2026, 11, 23, 9, 0); // Poniedziałek 09:00

  group('OskDrivingScheduleBookingService (Zero-Demo + Cloud Function)', () {
    late SharedPreferences prefs;
    late OskCourseRepository courseRepo;
    late DrivingLessonsRepository lessonsRepo;
    late _FakeStudentBookingGateway gateway;
    late OskDrivingScheduleBookingService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      courseRepo = OskCourseRepository.detached();
      await courseRepo.ensureInitialized(prefs: prefs);
      lessonsRepo = DrivingLessonsRepository.detached();
      await lessonsRepo.ensureInitialized(prefs: prefs);
      gateway = _FakeStudentBookingGateway(
        initialInstructors: _testInstructors(),
        initialSlots: _testPublishedSlots(),
      );
      service = OskDrivingScheduleBookingService.detached(
        courseRepository: courseRepo,
        lessonsRepository: lessonsRepo,
        clock: () => fixedNow,
        bookingGateway: gateway,
        schoolId: 'school_test_1',
        studentUid: 'student_uid_1',
      );
      await service.ensureInitialized(prefs: prefs);
      service.bindSchoolContext(
        schoolId: 'school_test_1',
        studentUid: 'student_uid_1',
        gateway: gateway,
      );
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() async {
      service.dispose();
      await gateway.dispose();
    });

    test('startuje w czystym stanie pustym bez zahardkodowanych instruktorów i terminów',
        () async {
      final OskDrivingScheduleBookingService fresh =
          OskDrivingScheduleBookingService.detached(
        courseRepository: courseRepo,
        lessonsRepository: lessonsRepo,
        clock: () => fixedNow,
      );
      await fresh.ensureInitialized(prefs: prefs);

      expect(fresh.instructors, isEmpty);
      expect(fresh.publishedSlots, isEmpty);
      expect(
        fresh.getDaySlots(
          instructorId: 'any_inst',
          date: DateTime(2026, 11, 25),
        ),
        isEmpty,
      );
      fresh.dispose();
    });

    test('blokuje rezerwację przed ukończeniem modułów i egzaminu wewnętrznego',
        () async {
      final OskBookingEligibilityStatus eligibility =
          service.evaluateEligibility();

      expect(eligibility.isEligible, isFalse);
      expect(eligibility.missingModulesCount, 22);
      expect(eligibility.hasPassedInternalExam, isFalse);
      expect(
        eligibility.lockMessage,
        contains(
          '🔒 Rezerwacja jazd w samochodzie zostanie odblokowana automatycznie '
          'natychmiast po zdaniu Egzaminu Wewnętrznego Teoretycznego (68/74 pkt).',
        ),
      );
      expect(
        eligibility.lockMessage,
        contains('Brakuje Ci: 22 modułów / Egzaminu Wewnętrznego'),
      );

      final DateTime targetDate = DateTime(2026, 11, 25); // Środa (> 24h)
      final OskScheduleSlot availableSlot = service
          .getDaySlots(
            instructorId: service.instructors.first.id,
            date: targetDate,
          )
          .firstWhere(
            (OskScheduleSlot s) =>
                s.availability == OskScheduleSlotAvailability.available,
          );

      final OskBookingActionResult result = await service.bookSlot(
        instructor: service.instructors.first,
        date: targetDate,
        window: availableSlot.window,
        goal: OskDrivingLessonGoal.yardAndFirstCity,
        slotId: availableSlot.slotId,
      );

      expect(result.success, isFalse);
      expect(service.bookings, isEmpty);
      expect(gateway.bookCalls, isEmpty);
    });

    test('odblokowuje rezerwację po zdaniu 22 modułów i egzaminu wewnętrznego oraz wywołuje bookDrivingSlot (book i cancel >= 24h)',
        () async {
      await _passAllTheoryAndInternalExam(courseRepo);

      final OskBookingEligibilityStatus eligibility =
          service.evaluateEligibility();
      expect(eligibility.isEligible, isTrue);
      expect(
        eligibility.statusBadgeLabel,
        '🟢 DOPUSZCZONY DO JAZD PRAKTYCZNYCH',
      );

      final DateTime targetDate = DateTime(2026, 11, 25); // Środa (> 48h)
      final OskDrivingInstructorVehicle instructor = service.instructors[1];
      final OskScheduleSlot availableSlot = service
          .getDaySlots(instructorId: instructor.id, date: targetDate)
          .firstWhere(
            (OskScheduleSlot s) =>
                s.availability == OskScheduleSlotAvailability.available,
          );

      final OskBookingActionResult bookResult = await service.bookSlot(
        instructor: instructor,
        date: targetDate,
        window: availableSlot.window,
        goal: OskDrivingLessonGoal.wordExamRoute,
        slotId: availableSlot.slotId,
      );

      expect(bookResult.success, isTrue);
      expect(bookResult.booking, isNotNull);
      expect(gateway.bookCalls.length, 1);
      expect(
        gateway.bookCalls.first.slotId,
        'slot_inst_test_2_2026-11-25_10_12',
      );
      expect(service.bookings.length, 1);

      final OskDrivingHoursQuota quotaAfterBook = service.computeHoursQuota();
      expect(quotaAfterBook.completedHours, 0.0);
      expect(quotaAfterBook.scheduledHours, 2.0);
      expect(quotaAfterBook.remainingHours, 28.0);
      expect(
        quotaAfterBook.summaryLine,
        'Zrealizowano: 0 h • Zaplanowano: 2 h • Pozostało do umówienia: 28 h z 30 h',
      );

      // Odwołanie z wyprzedzeniem > 24h wywołuje bookDrivingSlot(action: cancel).
      final OskBookingActionResult cancelResult =
          await service.cancelBooking(bookResult.booking!.id);
      expect(cancelResult.success, isTrue);
      expect(gateway.cancelCalls.length, 1);
      expect(service.bookings, isEmpty);
      expect(service.computeHoursQuota().remainingHours, 30.0);
    });

    test('blokuje odwołanie jazdy na mniej niż 24h przed rozpoczęciem',
        () async {
      await _passAllTheoryAndInternalExam(courseRepo);

      // fixedNow to 2026-11-23 09:00, więc 2026-11-23 18:00 jest za 9 godzin (< 24h).
      final DateTime today = DateTime(2026, 11, 23);
      final OskDrivingInstructorVehicle instructor = service.instructors.first;
      final OskScheduleSlot todayEveningSlot = service
          .getDaySlots(instructorId: instructor.id, date: today)
          .firstWhere(
            (OskScheduleSlot s) =>
                s.availability == OskScheduleSlotAvailability.available,
          );

      final OskBookingActionResult bookResult = await service.bookSlot(
        instructor: instructor,
        date: today,
        window: todayEveningSlot.window,
        goal: OskDrivingLessonGoal.cityIntersections,
        slotId: todayEveningSlot.slotId,
      );
      expect(bookResult.success, isTrue);
      expect(bookResult.booking!.canCancelAt(fixedNow), isFalse);

      final OskBookingActionResult cancelResult =
          await service.cancelBooking(bookResult.booking!.id);
      expect(cancelResult.success, isFalse);
      expect(gateway.cancelCalls, isEmpty);
      expect(service.bookings.length, 1);
    });

    test('odblokowanie wyjątkiem instruktora weryfikuje PIN przez serwerową bramkę bez stałego PIN-u 2026',
        () async {
      final OskSchoolPinVerificationResult wrongResult =
          await service.verifyAndUnlockInstructorOverride(
        pin: '2026',
        schoolId: 'school_test_1',
        pinVerifier: ({required String schoolId, required String pin}) async {
          if (pin == '7391') {
            return const OskSchoolPinVerificationResult(isValid: true);
          }
          return const OskSchoolPinVerificationResult(
            isValid: false,
            remainingAttempts: 4,
            errorMessagePl: 'Nieprawidłowy PIN instruktora.',
          );
        },
      );
      expect(wrongResult.isValid, isFalse);
      expect(service.hasManualInstructorOverride, isFalse);

      final OskSchoolPinVerificationResult validResult =
          await service.verifyAndUnlockInstructorOverride(
        pin: '7391',
        schoolId: 'school_test_1',
        pinVerifier: ({required String schoolId, required String pin}) async {
          return OskSchoolPinVerificationResult(isValid: pin == '7391');
        },
      );
      expect(validResult.isValid, isTrue);
      expect(service.hasManualInstructorOverride, isTrue);
    });
  });

  group('OskStudentBookingScreen Widget Tests', () {
    late SharedPreferences prefs;
    late OskCourseRepository courseRepo;
    late DrivingLessonsRepository lessonsRepo;
    late _FakeStudentBookingGateway gateway;
    late OskDrivingScheduleBookingService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      courseRepo = OskCourseRepository.detached();
      await courseRepo.ensureInitialized(prefs: prefs);
      lessonsRepo = DrivingLessonsRepository.detached();
      await lessonsRepo.ensureInitialized(prefs: prefs);
      gateway = _FakeStudentBookingGateway(
        initialInstructors: _testInstructors(),
        initialSlots: _testPublishedSlots(),
      );
      service = OskDrivingScheduleBookingService.detached(
        courseRepository: courseRepo,
        lessonsRepository: lessonsRepo,
        clock: () => fixedNow,
        bookingGateway: gateway,
        schoolId: 'school_test_1',
        studentUid: 'student_uid_1',
      );
      await service.ensureInitialized(prefs: prefs);
    });

    tearDown(() async {
      service.dispose();
      await gateway.dispose();
    });

    Widget buildApp({
      OskStudentBookingGateway? customGateway,
      OskSchoolPinVerifier? pinVerifier,
    }) {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: OskStudentBookingScreen(
            bookingService: service,
            courseRepository: courseRepo,
            schoolId: 'school_test_1',
            studentUid: 'student_uid_1',
            bookingGateway: customGateway ?? gateway,
            pinVerifier: pinVerifier,
          ),
        ),
      );
    }

    testWidgets('wyświetla czysty stan pusty, gdy szkoła nie dodała jeszcze instruktorów i terminów',
        (WidgetTester tester) async {
      final _FakeStudentBookingGateway emptyGateway =
          _FakeStudentBookingGateway();
      addTearDown(emptyGateway.dispose);

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp(customGateway: emptyGateway));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_booking_no_instructors_empty')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('osk_booking_no_slots_empty')),
        findsOneWidget,
      );
    });

    testWidgets('wyświetla blokadę przed egzaminem wewnętrznym i kalendarz w trybie podglądu',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_booking_gate_banner')), findsOneWidget);
      expect(
        find.textContaining('🔒 Rezerwacja jazd w samochodzie zostanie odblokowana'),
        findsOneWidget,
      );
      expect(
        find.textContaining('3. Kalendarz tygodniowy (Tryb podglądu — zablokowany)'),
        findsOneWidget,
      );

      final DateTime wednesday = service.getWeekDays(0)[2];
      final OskScheduleSlot firstAvailable = service
          .getDaySlots(
            instructorId: service.instructors.first.id,
            date: wednesday,
          )
          .firstWhere(
            (OskScheduleSlot s) =>
                s.availability == OskScheduleSlotAvailability.available,
          );

      await tester.ensureVisible(
        find.byKey(Key('osk_slot_2_${firstAvailable.window.id}')),
      );
      await tester.tap(
        find.byKey(Key('osk_slot_2_${firstAvailable.window.id}')),
      );
      await tester.pumpAndSettle();

      expect(service.bookings, isEmpty);
      expect(gateway.bookCalls, isEmpty);
    });

    testWidgets('umożliwia pełną rezerwację jednym kliknięciem i odwołanie przez Cloud Function po zdaniu teorii',
        (WidgetTester tester) async {
      await _passAllTheoryAndInternalExam(courseRepo);

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(
        find.text('🟢 DOPUSZCZONY DO JAZD PRAKTYCZNYCH'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Zrealizowano: 0 h • Zaplanowano: 0 h • Pozostało do umówienia: 30 h z 30 h',
        ),
        findsOneWidget,
      );

      // Wybierz drugiego instruktora z Firestore.
      await tester.ensureVisible(
        find.byKey(const Key('osk_instructor_inst_test_2')),
      );
      await tester.tap(find.byKey(const Key('osk_instructor_inst_test_2')));
      await tester.pumpAndSettle();

      // Wybierz cel: Trasa egzaminacyjna WORD.
      await tester.ensureVisible(
        find.byKey(const Key('osk_goal_word_exam_route')),
      );
      await tester.tap(find.byKey(const Key('osk_goal_word_exam_route')));
      await tester.pumpAndSettle();

      // Kliknij wolny slot w środę (dayIndex = 2).
      final DateTime wednesday = service.getWeekDays(0)[2];
      final OskScheduleSlot firstAvailable = service
          .getDaySlots(instructorId: 'inst_test_2', date: wednesday)
          .firstWhere(
            (OskScheduleSlot s) =>
                s.availability == OskScheduleSlotAvailability.available,
          );

      final Finder slotFinder =
          find.byKey(Key('osk_slot_2_${firstAvailable.window.id}'));
      await tester.ensureVisible(slotFinder);
      await tester.tap(slotFinder);
      await tester.pumpAndSettle();

      expect(service.bookings.length, 1);
      expect(gateway.bookCalls.length, 1);
      expect(service.bookings.first.instructorId, 'inst_test_2');
      expect(service.bookings.first.goal, OskDrivingLessonGoal.wordExamRoute);
      expect(
        find.text(
          'Zrealizowano: 0 h • Zaplanowano: 2 h • Pozostało do umówienia: 28 h z 30 h',
        ),
        findsOneWidget,
      );

      // Odwołaj zaplanowaną jazdę z listy rezerwacji.
      final String bookingId = service.bookings.first.id;
      final Finder cancelFinder =
          find.byKey(Key('osk_cancel_booking_$bookingId'));
      await tester.ensureVisible(cancelFinder);
      await tester.tap(cancelFinder);
      await tester.pumpAndSettle();

      expect(service.bookings, isEmpty);
      expect(gateway.cancelCalls.length, 1);
      expect(
        find.text(
          'Zrealizowano: 0 h • Zaplanowano: 0 h • Pozostało do umówienia: 30 h z 30 h',
        ),
        findsOneWidget,
      );
    });
  });
}
