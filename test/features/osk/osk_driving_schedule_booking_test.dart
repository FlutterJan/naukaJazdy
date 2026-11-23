import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_booking_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime fixedNow = DateTime(2026, 11, 23, 9, 0); // Poniedziałek 09:00

  group('OskDrivingScheduleBookingService', () {
    late SharedPreferences prefs;
    late OskCourseRepository courseRepo;
    late DrivingLessonsRepository lessonsRepo;
    late OskDrivingScheduleBookingService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      courseRepo = OskCourseRepository.detached();
      await courseRepo.ensureInitialized(prefs: prefs);
      lessonsRepo = DrivingLessonsRepository.detached();
      await lessonsRepo.ensureInitialized(prefs: prefs);
      service = OskDrivingScheduleBookingService.detached(
        courseRepository: courseRepo,
        lessonsRepository: lessonsRepo,
        clock: () => fixedNow,
      );
      await service.ensureInitialized(prefs: prefs);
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
      );

      expect(result.success, isFalse);
      expect(service.bookings, isEmpty);
    });

    test('odblokowuje rezerwację po zdaniu 22 modułów i egzaminu wewnętrznego oraz obsługuje rezerwację i odwołanie >= 24h',
        () async {
      await _passAllTheoryAndInternalExam(courseRepo);

      final OskBookingEligibilityStatus eligibility =
          service.evaluateEligibility();
      expect(eligibility.isEligible, isTrue);
      expect(eligibility.statusBadgeLabel, '🟢 DOPUSZCZONY DO JAZD PRAKTYCZNYCH');

      final DateTime targetDate = DateTime(2026, 11, 25); // Środa (> 48h od fixedNow)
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
      );

      expect(bookResult.success, isTrue);
      expect(bookResult.booking, isNotNull);
      expect(service.bookings.length, 1);

      final OskDrivingHoursQuota quotaAfterBook = service.computeHoursQuota();
      expect(quotaAfterBook.completedHours, 0.0);
      expect(quotaAfterBook.scheduledHours, 2.0);
      expect(quotaAfterBook.remainingHours, 28.0);
      expect(
        quotaAfterBook.summaryLine,
        'Zrealizowano: 0 h • Zaplanowano: 2 h • Pozostało do umówienia: 28 h z 30 h',
      );

      // Odwołanie z wyprzedzeniem > 24h powinno się udać.
      final OskBookingActionResult cancelResult =
          await service.cancelBooking(bookResult.booking!.id);
      expect(cancelResult.success, isTrue);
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
      );
      expect(bookResult.success, isTrue);
      expect(bookResult.booking!.canCancelAt(fixedNow), isFalse);

      final OskBookingActionResult cancelResult =
          await service.cancelBooking(bookResult.booking!.id);
      expect(cancelResult.success, isFalse);
      expect(service.bookings.length, 1);
    });
  });

  group('OskStudentBookingScreen Widget Tests', () {
    late SharedPreferences prefs;
    late OskCourseRepository courseRepo;
    late DrivingLessonsRepository lessonsRepo;
    late OskDrivingScheduleBookingService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      courseRepo = OskCourseRepository.detached();
      await courseRepo.ensureInitialized(prefs: prefs);
      lessonsRepo = DrivingLessonsRepository.detached();
      await lessonsRepo.ensureInitialized(prefs: prefs);
      service = OskDrivingScheduleBookingService.detached(
        courseRepository: courseRepo,
        lessonsRepository: lessonsRepo,
        clock: () => fixedNow,
      );
      await service.ensureInitialized(prefs: prefs);
    });

    Widget buildApp() {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: OskStudentBookingScreen(
            bookingService: service,
            courseRepository: courseRepo,
          ),
        ),
      );
    }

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

      // Próba kliknięcia wolnego slotu w środę (dayIndex = 2) nie rezerwuje jazdy.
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
    });

    testWidgets('umożliwia pełną rezerwację jednym kliknięciem i odwołanie po zdaniu teorii',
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
        find.text('Zrealizowano: 0 h • Zaplanowano: 0 h • Pozostało do umówienia: 30 h z 30 h'),
        findsOneWidget,
      );

      // Wybierz Annę Kowalską – Toyota Yaris IV (DW 9102Y).
      await tester.ensureVisible(find.byKey(const Key('osk_instructor_inst_anna')));
      await tester.tap(find.byKey(const Key('osk_instructor_inst_anna')));
      await tester.pumpAndSettle();

      // Wybierz cel: Trasa egzaminacyjna WORD.
      await tester.ensureVisible(find.byKey(const Key('osk_goal_word_exam_route')));
      await tester.tap(find.byKey(const Key('osk_goal_word_exam_route')));
      await tester.pumpAndSettle();

      // Kliknij pierwszy wolny slot w środę (dayIndex = 2).
      final DateTime wednesday = service.getWeekDays(0)[2];
      final OskScheduleSlot firstAvailable = service
          .getDaySlots(instructorId: 'inst_anna', date: wednesday)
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
      expect(service.bookings.first.instructorId, 'inst_anna');
      expect(service.bookings.first.goal, OskDrivingLessonGoal.wordExamRoute);
      expect(
        find.text('Zrealizowano: 0 h • Zaplanowano: 2 h • Pozostało do umówienia: 28 h z 30 h'),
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
      expect(
        find.text('Zrealizowano: 0 h • Zaplanowano: 0 h • Pozostało do umówienia: 30 h z 30 h'),
        findsOneWidget,
      );
    });
  });
}
