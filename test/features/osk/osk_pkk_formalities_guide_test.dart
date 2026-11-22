import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_pkk_formalities_guide_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp({
    required SharedPreferences prefs,
    required OskCourseRepository courseRepo,
    required DrivingLessonsRepository lessonsRepo,
    Size viewportSize = const Size(1440, 900),
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(size: viewportSize),
          child: OskPkkFormalitiesGuideScreen(
            prefsOverride: prefs,
            courseRepository: courseRepo,
            drivingLessonsRepository: lessonsRepo,
          ),
        ),
      ),
    );
  }

  group('OskPkkFormalitiesGuideScreen', () {
    testWidgets(
      'renderuje 7 kroków formalnych PKK 2026 oraz FAQ i opłaty na desktopie 1440x900',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCourseRepository courseRepo = OskCourseRepository.detached(
          curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
        );
        await courseRepo.ensureInitialized(prefs: prefs);
        await courseRepo.updateStudentProfile(
          studentFullName: 'Jan Kowalski',
          pkkNumber: '12345678901234567890',
        );

        final DrivingLessonsRepository lessonsRepo =
            DrivingLessonsRepository.detached();
        await lessonsRepo.ensureInitialized(prefs: prefs);

        await tester.pumpWidget(
          buildTestApp(
            prefs: prefs,
            courseRepo: courseRepo,
            lessonsRepo: lessonsRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Od Zera do Odbioru Prawa Jazdy w mObywatelu – Przewodnik PKK 2026',
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('pkk_progress_counter')), findsOneWidget);
        expect(find.text('0 / 7 kroków'), findsOneWidget);
        expect(
          find.byKey(const Key('pkk_assigned_number_badge')),
          findsOneWidget,
        );
        expect(find.text('Twój PKK: 12345678901234567890'), findsOneWidget);

        for (int i = 1; i <= 7; i++) {
          expect(find.byKey(Key('pkk_step_card_$i')), findsOneWidget);
        }

        // Krok 1 domyślnie rozwinięty — zawiera ustawową cenę 200 zł i zakres badań.
        expect(find.textContaining('200 zł'), findsWidgets);
        expect(find.textContaining('poziom cukru'), findsOneWidget);

        // Karta kosztów i FAQ są widoczne.
        expect(find.byKey(const Key('pkk_costs_summary_card')), findsOneWidget);
        expect(find.text('100,50 zł'), findsOneWidget);
        expect(find.byKey(const Key('pkk_faq_card')), findsOneWidget);
      },
    );

    testWidgets(
      'zapisuje odhaczone kroki w SharedPreferences i odtwarza je po ponownym otwarciu',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCourseRepository courseRepo = OskCourseRepository.detached(
          curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
        );
        await courseRepo.ensureInitialized(prefs: prefs);
        final DrivingLessonsRepository lessonsRepo =
            DrivingLessonsRepository.detached();
        await lessonsRepo.ensureInitialized(prefs: prefs);

        await tester.pumpWidget(
          buildTestApp(
            prefs: prefs,
            courseRepo: courseRepo,
            lessonsRepo: lessonsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Odhacz Krok 1 i Krok 3
        await tester.tap(find.byKey(const Key('pkk_step_checkbox_1')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('pkk_step_checkbox_3')),
        );
        await tester.tap(find.byKey(const Key('pkk_step_checkbox_3')));
        await tester.pumpAndSettle();

        expect(find.text('2 / 7 kroków'), findsOneWidget);
        expect(
          prefs.getString(OskPkkFormalitiesCatalog.storageKey),
          contains('step_1_medical'),
        );
        expect(
          prefs.getString(OskPkkFormalitiesCatalog.storageKey),
          contains('step_3_pkk_number'),
        );

        // Po ponownym uruchomieniu ekranu stan jest zachowany.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          buildTestApp(
            prefs: prefs,
            courseRepo: courseRepo,
            lessonsRepo: lessonsRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('2 / 7 kroków'), findsOneWidget);
      },
    );

    testWidgets(
      'renderuje się poprawnie na mobile 390x844 i rozwija Krok 4 ze statusem kursu oraz Krok 7 z mObywatelem',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCourseRepository courseRepo = OskCourseRepository.detached(
          curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
        );
        await courseRepo.ensureInitialized(prefs: prefs);
        final DrivingLessonsRepository lessonsRepo =
            DrivingLessonsRepository.detached();
        await lessonsRepo.ensureInitialized(prefs: prefs);

        await tester.pumpWidget(
          buildTestApp(
            prefs: prefs,
            courseRepo: courseRepo,
            lessonsRepo: lessonsRepo,
            viewportSize: const Size(390, 844),
          ),
        );
        await tester.pumpAndSettle();

        // Rozwiń Krok 4 (połączenie z OskCourseRoadmapScreen)
        await tester.ensureVisible(
          find.byKey(const Key('pkk_step_header_4')),
        );
        await tester.tap(find.byKey(const Key('pkk_step_header_4')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('pkk_step4_roadmap_status')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('pkk_open_roadmap_button')),
          findsOneWidget,
        );

        // Rozwiń Krok 7 (mObywatel + 100,50 zł)
        await tester.ensureVisible(
          find.byKey(const Key('pkk_step_header_7')),
        );
        await tester.tap(find.byKey(const Key('pkk_step_header_7')));
        await tester.pumpAndSettle();

        expect(find.textContaining('mObywatelu'), findsWidgets);
        expect(find.textContaining('100,50 zł'), findsWidgets);
      },
    );
  });
}
