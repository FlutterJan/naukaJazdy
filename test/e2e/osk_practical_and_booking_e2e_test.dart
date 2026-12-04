import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_interactive_intersection_lab_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_booking_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_training_card_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_motorcycle_specialist_module_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_professional_truck_bus_module_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_tractor_trailer_module_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_sales_proposal_generator_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_dashboard_warning_lights_simulator_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_word_exam_cars_guide_screen.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/osk_admin_test_fixtures.dart';

Widget _wrapDesktopApp({
  required SharedPreferences prefs,
  required Widget child,
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
    child: MediaQuery(
      data: const MediaQueryData(size: Size(1440, 900)),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: child,
      ),
    ),
  );
}

Future<void> _passTheoryModulesAndInternalExam(OskCourseRepository repo) async {
  for (int m = 1; m <= OskCourseCurriculumModel.totalModulesCount; m++) {
    await repo.recordModuleQuizScore(m, 92);
  }
  await repo.recordInternalExamAttempt(
    OskInternalExamAttemptRecord(
      attemptId: 'e2e_internal_pass_1',
      attemptedAt: DateTime(2026, 11, 22, 15, 0),
      score: 70,
      maxScore: 74,
      durationSeconds: 840,
      questions: const <OskInternalExamQuestionRecord>[],
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'E2E Paczka 3 (1440x900): Skrzyżowania 2D -> Kontrolki -> Moduły A/C+D/T & Atlas WORD -> Rezerwacja, Grafik i Karta Zajęć -> Oferta B2B',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'has_completed_onboarding': true,
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      await OskCourseRepository.instance.ensureInitialized(prefs: prefs);
      await OskCourseRepository.instance.resetProgress();
      await OskCourseRepository.instance.updateStudentProfile(
        studentFullName: 'Jan Kowalski',
        pkkNumber: '12345678901234567890',
        oskSchoolName: 'OSK Feniks Premium',
        oskAccessCode: 'OSK-POZ-01',
      );
      DrivingLessonsRepository.instance.syncFromPrefs(prefs);
      OskPracticalLessonsChecklistService.instance.resetCache();
      OskPracticalLessonsChecklistService.instance.syncFromPrefs(prefs);

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // =======================================================================
      // ETAP 1A: Laboratorium Skrzyżowań 2D — łamane pierwszeństwo D-1 + T-6a
      // =======================================================================
      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: const OskInteractiveIntersectionLabScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Laboratorium 30 Skrzyżowań WORD'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lab_level_3')));
      await tester.pumpAndSettle();
      expect(find.text('Scenariusz 13 z 30'), findsOneWidget);
      expect(
        find.textContaining('Łamane pierwszeństwo (D-1 + T-6a)'),
        findsWidgets,
      );

      // Prawidłowa kolejność przejazdu 1 -> 2 -> 3 to: B -> A -> C
      await tester.tap(find.byKey(const Key('lab_vehicle_B')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('lab_vehicle_A')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('lab_vehicle_C')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('lab_run_simulation_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lab_outcome_passed')), findsOneWidget);
      expect(find.byKey(const Key('lab_passed_badge')), findsOneWidget);

      // =======================================================================
      // ETAP 1B: Wirtualny Kokpit WORD — ciśnienie oleju + szybki quiz
      // =======================================================================
      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: const OskDashboardWarningLightsSimulatorScreen(quizSeed: 42),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Wirtualny Kokpit WORD — 32 Kontrolki'), findsOneWidget);

      final Finder oilLightFinder =
          find.byKey(const Key('dashboard_light_oil_pressure')).first;
      await tester.ensureVisible(oilLightFinder);
      await tester.tap(oilLightFinder);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Niskie ciśnienie oleju silnikowego'),
        findsWidgets,
      );

      await tester.tap(find.byKey(const Key('cockpit_mode_quiz_button')));
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 1 / 10'), findsOneWidget);

      await tester.tap(find.byKey(const Key('cockpit_quiz_option_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cockpit_quiz_next_button')));
      await tester.pumpAndSettle();

      for (int q = 2; q <= 10; q++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('cockpit_quiz_summary_card')), findsOneWidget);
      expect(
        find.text('Wynik Szybkiego Egzaminu z Kontrolek'),
        findsOneWidget,
      );

      // =======================================================================
      // ETAP 2: Moduły Specjalistyczne (Kat. A, C/D z Tachografem, T) & Atlas WORD
      // =======================================================================
      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: const OskMotorcycleSpecialistModuleScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('35 kW'), findsWidgets);
      await tester.tap(find.byKey(const Key('motorcycle_tab_inspection')));
      await tester.pumpAndSettle();
      expect(find.textContaining('20–30 mm'), findsWidgets);

      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: const OskProfessionalTruckBusModuleScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Zgodne z Rozporządzeniem (WE) nr 561/2006'),
        findsOneWidget,
      );
      expect(find.textContaining('4,5 h'), findsWidgets);
      expect(find.textContaining('45 min'), findsWidgets);

      // Kliknięcie niedozwolonego podziału 30 + 15 min wykrywa naruszenie
      await tester.tap(find.byKey(const Key('tachograph_break_split_30_15')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Wykryto naruszenie czasu pracy kierowcy!'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: const OskTractorTrailerModuleScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('30 km/h'), findsWidgets);
      expect(find.textContaining('22 m'), findsWidgets);

      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: const OskWordExamCarsGuideScreen(
            initialCar: ExamCarModel.toyotaYaris,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('selected_word_car_title'))).data,
        'Toyota Yaris IV',
      );
      await tester.tap(find.byKey(const Key('word_car_tab_hyundai_i20')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('selected_word_car_title'))).data,
        'Hyundai i20 III',
      );

      // =======================================================================
      // ETAP 3A: Bramka Rezerwacji Jazd Praktycznych (zablokowana -> odblokowana)
      // =======================================================================
      final DateTime fixedNow = DateTime(2026, 11, 23, 9, 0);
      final DateTime wednesdayDate = DateTime(2026, 11, 25);
      const List<OskDrivingInstructorVehicle> e2eInstructors =
          <OskDrivingInstructorVehicle>[
        OskDrivingInstructorVehicle(
          id: 'inst_marek',
          uid: 'uid_inst_marek',
          instructorName: 'Marek Kowalczyk',
          carModel: 'Hyundai i20',
          plateNumber: 'WA 5021K',
          categories: <String>['B'],
          gearboxLabel: 'Manual 6-bieg.',
          specializationPl: 'Plac manewrowy i strefy egzaminacyjne',
        ),
        OskDrivingInstructorVehicle(
          id: 'inst_anna',
          uid: 'uid_inst_anna',
          instructorName: 'Anna Nowak',
          carModel: 'Toyota Yaris IV',
          plateNumber: 'WA 6140M',
          categories: <String>['B'],
          gearboxLabel: 'Manual 6-bieg.',
          specializationPl: 'Trasy egzaminacyjne WORD i ronda',
        ),
      ];
      final List<OskRemoteScheduleSlot> e2eSlots = <OskRemoteScheduleSlot>[
        OskRemoteScheduleSlot(
          slotId: 'slot_marek_wed_10',
          instructorUid: 'uid_inst_marek',
          startAt: DateTime(wednesdayDate.year, wednesdayDate.month, wednesdayDate.day, 10),
          endAt: DateTime(wednesdayDate.year, wednesdayDate.month, wednesdayDate.day, 12),
          status: 'open',
        ),
        OskRemoteScheduleSlot(
          slotId: 'slot_anna_wed_10',
          instructorUid: 'uid_inst_anna',
          startAt: DateTime(wednesdayDate.year, wednesdayDate.month, wednesdayDate.day, 10),
          endAt: DateTime(wednesdayDate.year, wednesdayDate.month, wednesdayDate.day, 12),
          status: 'open',
        ),
      ];
      final OskDrivingScheduleBookingService bookingService =
          OskDrivingScheduleBookingService.detached(
        courseRepository: OskCourseRepository.instance,
        lessonsRepository: DrivingLessonsRepository.instance,
        clock: () => fixedNow,
        initialInstructors: e2eInstructors,
        initialSlots: e2eSlots,
      );
      await bookingService.ensureInitialized(prefs: prefs);

      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: OskStudentBookingScreen(
            bookingService: bookingService,
            courseRepository: OskCourseRepository.instance,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Przed zdaniem egzaminu wewnętrznego rezerwacja jest zablokowana
      expect(find.byKey(const Key('osk_booking_gate_banner')), findsOneWidget);
      expect(
        find.textContaining('🔒 Rezerwacja jazd w samochodzie zostanie odblokowana'),
        findsOneWidget,
      );

      final DateTime wednesday = bookingService.getWeekDays(0)[2];
      final OskScheduleSlot wednesdayFirstAvailable = bookingService
          .getDaySlots(
            instructorId: bookingService.instructors.first.id,
            date: wednesday,
          )
          .firstWhere(
            (OskScheduleSlot s) =>
                s.availability == OskScheduleSlotAvailability.available,
          );
      await tester.ensureVisible(
        find.byKey(Key('osk_slot_2_${wednesdayFirstAvailable.window.id}')),
      );
      await tester.tap(
        find.byKey(Key('osk_slot_2_${wednesdayFirstAvailable.window.id}')),
      );
      await tester.pumpAndSettle();
      expect(bookingService.bookings, isEmpty);

      // Kursant zdaje 15 modułów i egzamin wewnętrzny (70/74 pkt >= 68/74 pkt)
      await _passTheoryModulesAndInternalExam(OskCourseRepository.instance);

      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: OskStudentBookingScreen(
            bookingService: bookingService,
            courseRepository: OskCourseRepository.instance,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('🟢 DOPUSZCZONY DO JAZD PRAKTYCZNYCH'),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('osk_instructor_inst_anna')),
      );
      await tester.tap(find.byKey(const Key('osk_instructor_inst_anna')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('osk_goal_word_exam_route')),
      );
      await tester.tap(find.byKey(const Key('osk_goal_word_exam_route')));
      await tester.pumpAndSettle();

      final OskScheduleSlot annaAvailable = bookingService
          .getDaySlots(instructorId: 'inst_anna', date: wednesday)
          .firstWhere(
            (OskScheduleSlot s) =>
                s.availability == OskScheduleSlotAvailability.available,
          );
      final Finder annaSlotFinder = find.byKey(
        Key('osk_slot_2_${annaAvailable.window.id}'),
      );
      await tester.ensureVisible(annaSlotFinder);
      await tester.tap(annaSlotFinder);
      await tester.pumpAndSettle();

      expect(bookingService.bookings.length, 1);
      expect(bookingService.bookings.first.instructorId, 'inst_anna');
      expect(
        find.text(
          'Zrealizowano: 0 h • Zaplanowano: 2 h • Pozostało do umówienia: 28 h z 30 h',
        ),
        findsOneWidget,
      );

      // =======================================================================
      // ETAP 3B: Zatwierdzenie odbytej jazdy przez instruktora i Karta Zajęć
      // =======================================================================
      final List<OskAdminStudentRecord> e2eStudents =
          OskAdminTestFixtures.buildDemo25Students().take(2).toList();
      final DateTime nowToday = DateTime.now();
      final DateTime normalizedToday =
          DateTime(nowToday.year, nowToday.month, nowToday.day);
      final List<OskInstructorScheduleSlot> adminSlots =
          <OskInstructorScheduleSlot>[
        OskInstructorScheduleSlot(
          id: 'slot_1',
          instructorId: 'inst_anna',
          instructorName: 'Anna Nowak',
          vehicleModel: 'Toyota Yaris IV',
          plateNumber: 'WA 6140M',
          date: normalizedToday,
          window: OskBookingTimeWindow.slot10_12,
          status: OskInstructorSlotStatus.booked,
          studentId: e2eStudents.first.id,
          studentName: e2eStudents.first.fullName,
          studentPhone: e2eStudents.first.phone,
          aiDiagnosticNote: 'Trasa WORD i parkowanie równoległe',
        ),
      ];
      final ProviderContainer adminContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          oskAdminAuthGatewayProvider.overrideWithValue(
            FakeOskAdminAuthGateway(),
          ),
        ],
      );
      addTearDown(adminContainer.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: adminContainer,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(1440, 900)),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              home: const OskAdminPortalScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      adminContainer.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
            school: OskAdminTestFixtures.testSchoolProfile,
            students: e2eStudents,
            fleetInstructors: e2eInstructors,
            scheduleSlots: adminSlots,
            isDemoSession: false,
          );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('osk_admin_tab_schedule')));
      await tester.pumpAndSettle();

      final Finder confirmBtn = find.byKey(
        const Key('osk_schedule_confirm_drive_slot_1'),
      );
      await tester.ensureVisible(confirmBtn);
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_confirm_drive_dialog')), findsOneWidget);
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
        'Jazda E2E po trasie WORD zaliczona wzorowo.',
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('osk_confirm_drive_submit_button')),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('osk_schedule_student_hours_slot_1')),
            )
            .data,
        '2 / 30 h',
      );
      expect(DrivingLessonsRepository.instance.entries.length, 1);
      expect(DrivingLessonsRepository.instance.entries.first.durationHours, 2.0);

      // Weryfikacja wpisu w Elektronicznej Karcie Przeprowadzonych Zajęć
      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: OskStudentTrainingCardScreen(
            oskRepository: OskCourseRepository.instance,
            drivingRepository: DrivingLessonsRepository.instance,
            curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
            category: LicenseCategory.b,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Jan Kowalski'), findsOneWidget);
      expect(find.textContaining('70 / 74 pkt'), findsWidgets);
      expect(
        find.byKey(const Key('osk_training_card_part3_practical')),
        findsOneWidget,
      );
      expect(find.text('2 / 30 h'), findsOneWidget);
      expect(find.text('2 h'), findsWidgets);

      // =======================================================================
      // ETAP 4: Generator Spersonalizowanej Oferty Handlowej A4 + 10 kodów PRO
      // =======================================================================
      await tester.pumpWidget(
        _wrapDesktopApp(
          prefs: prefs,
          child: const OskSalesProposalGeneratorScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('proposal_school_name_input')),
        'OSK Feniks Premium',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_city_input')),
        'Poznań',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_students_input')),
        '50',
      );
      await tester.tap(find.byKey(const Key('proposal_generate_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('proposal_page_1_card')), findsOneWidget);
      expect(
        find.textContaining('OSK Feniks Premium (Poznań)'),
        findsWidgets,
      );

      await tester.tap(find.text('Strona 2: 10 Kart QR (8+2)'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('proposal_page_2_card')), findsOneWidget);
      for (int i = 0; i < 10; i++) {
        expect(
          find.byKey(Key('proposal_starter_card_$i')),
          findsOneWidget,
        );
      }

      // Weryfikacja kryptograficzna 10 wygenerowanych kodów testowych dla OSK
      final OskSalesProposalBundle generatedBundle =
          OskSalesProposalGeneratorService.generateBundle(
        schoolName: 'OSK Feniks Premium',
        city: 'Poznań',
        monthlyStudents: 50,
      );
      expect(generatedBundle.codes.toSet().length, 10);
      for (final String code in generatedBundle.codes) {
        final OskVoucherValidationResult res =
            OskVoucherService.instance.validateCodeOffline(code);
        expect(res.status, OskVoucherValidationStatus.valid);
      }
    },
  );
}
