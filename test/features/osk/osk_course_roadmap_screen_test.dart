import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late OskCourseRepository oskRepository;
  late ProgressRepository progressRepository;
  late QuestionRepository questionRepository;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    oskRepository = OskCourseRepository.detached(
      curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
    );
    await oskRepository.ensureInitialized(prefs: prefs);
    progressRepository = ProgressRepository.detached();
    await progressRepository.ensureInitialized(prefs: prefs);
    questionRepository = QuestionRepository.detached();
  });

  Widget buildTestApp({
    int topTrapsMastered = 0,
    int unresolvedMistakes = 0,
    ValueChanged<OskModule>? onOpenModule,
    VoidCallback? onOpenTraps,
    VoidCallback? onOpenReviewMistakes,
    VoidCallback? onStartInternalExam,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: OskCourseRoadmapScreen(
          repository: oskRepository,
          progressRepository: progressRepository,
          questionRepository: questionRepository,
          curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
          topTrapsMasteredOverride: topTrapsMastered,
          unresolvedMistakesOverride: unresolvedMistakes,
          onOpenModule: onOpenModule,
          onOpenTraps: onOpenTraps,
          onOpenReviewMistakes: onOpenReviewMistakes,
          onStartInternalExam: onStartInternalExam,
        ),
      ),
    );
  }

  group('OskCourseRoadmapScreen', () {
    testWidgets(
      'wyświetla kartę nagłówkową w trakcie szkolenia, 22 moduły w 4 blokach i 4 etapy lejka',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildTestApp(
            topTrapsMastered: 24,
            unresolvedMistakes: 5,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_course_roadmap_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_roadmap_header_card')),
          findsOneWidget,
        );
        expect(
          find.textContaining('W TRAKCIE SZKOLENIA TEORETYCZNEGO'),
          findsOneWidget,
        );
        expect(
          find.textContaining('0 h 00 min / 30 h lekcyjnych'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Wpisz / Zmień dane kursanta i kod OSK'),
          findsOneWidget,
        );

        expect(find.byKey(const Key('osk_stage_1_card')), findsOneWidget);
        expect(find.byKey(const Key('osk_stage_2_card')), findsOneWidget);
        expect(find.byKey(const Key('osk_stage_3_card')), findsOneWidget);
        expect(find.byKey(const Key('osk_stage_4_card')), findsOneWidget);

        expect(
          find.text('ETAP 1: 22 Modułów E-Wykładów (30 godzin lekcyjnych)'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_module_block_1')), findsOneWidget);
        expect(find.byKey(const Key('osk_module_block_2')), findsOneWidget);
        expect(find.byKey(const Key('osk_module_block_3')), findsOneWidget);
        expect(find.byKey(const Key('osk_module_block_4')), findsOneWidget);

        // Aktywny Blok I otwiera się automatycznie: Moduł 1 odblokowany, Moduł 2 zablokowany.
        expect(find.byKey(const Key('osk_module_tile_1')), findsOneWidget);
        expect(find.byKey(const Key('osk_module_tile_2')), findsOneWidget);
        expect(find.byKey(const Key('osk_module_tile_9')), findsNothing);
        expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
        expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);

        // Kliknięcie nagłówka Bloku II rozwija Moduły 09-14.
        await tester.ensureVisible(
          find.byKey(const Key('osk_module_block_header_2')),
        );
        await tester.tap(find.byKey(const Key('osk_module_block_header_2')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('osk_module_tile_9')), findsOneWidget);

        expect(find.text('24 / 100 (wymagane min. 80)'), findsOneWidget);
        expect(
          find.textContaining('Masz 5 zaległych błędnych pytań'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'umożliwia edycję danych kursanta i kodu OSK oraz zapisuje zmiany',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('osk_edit_student_profile_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_edit_profile_dialog')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('osk_input_full_name')),
          'Anna Nowak',
        );
        await tester.enterText(
          find.byKey(const Key('osk_input_pkk')),
          '12345678901234567890',
        );
        await tester.enterText(
          find.byKey(const Key('osk_input_school_name')),
          'OSK Alfa Kraków',
        );
        await tester.enterText(
          find.byKey(const Key('osk_input_access_code')),
          'osk-krk-2026',
        );

        await tester.tap(find.byKey(const Key('osk_save_profile_button')));
        await tester.pumpAndSettle();

        expect(find.text('Anna Nowak'), findsOneWidget);
        expect(
          find.text('OSK Alfa Kraków • Kod OSK: OSK-KRK-2026'),
          findsOneWidget,
        );
        expect(oskRepository.progress.studentFullName, 'Anna Nowak');
        expect(oskRepository.progress.oskAccessCode, 'OSK-KRK-2026');
      },
    );

    testWidgets(
      'wyświetla zielony status Przepustki do Auta, przycisk protokołu i historię egzaminu po zaliczeniu wszystkich etapów',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final Set<String> allSlides = OskCourseCurriculumCatalog
            .fullCategoryBCurriculum.modules
            .expand((OskModule m) => m.slides.map((OskLessonSlide s) => s.id))
            .toSet();
        final Map<int, int> allScores = <int, int>{
          for (int i = 1; i <= 22; i++) i: 90,
        };

        await oskRepository.replaceProgress(
          OskStudentCourseProgress(
            studentFullName: 'Jan Kowalski',
            pkkNumber: '98765432109876543210',
            oskSchoolName: 'OSK Wzorcowa',
            oskAccessCode: 'OSK-WAW-1',
            completedSlideIds: allSlides,
            moduleQuizBestScores: allScores,
            activeStudySecondsPerModule: const <int, int>{1: 5400},
            internalExamAttempts: <OskInternalExamAttemptRecord>[
              OskInternalExamAttemptRecord(
                attemptId: 'att_1',
                attemptedAt: DateTime(2026, 11, 20, 14, 30),
                score: 71,
                durationSeconds: 980,
                questions: const <OskInternalExamQuestionRecord>[],
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            topTrapsMastered: 85,
            unresolvedMistakes: 0,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('TEORIA ZALICZONA (EGZAMIN WEWNĘTRZNY ZDANY)'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_download_protocol_button')),
          findsOneWidget,
        );
        expect(find.text('22 / 22'), findsOneWidget);
        expect(find.text('Zaliczony • Quiz: 90% • 2h'), findsWidgets);
        expect(find.text('1 h 30 min / 30 h lekcyjnych'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('osk_internal_exam_attempt_0')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Wynik: 71/74 pkt'), findsOneWidget);
        expect(find.text('ZDANY'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('osk_download_protocol_button')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('osk_download_protocol_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_protocol_preview_dialog')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'wywołuje callbacki etapów 1-4 po kliknięciu przycisków',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        OskModule? openedModule;
        bool trapsOpened = false;
        bool mistakesOpened = false;
        bool examStarted = false;

        final Set<String> allSlides = OskCourseCurriculumCatalog
            .fullCategoryBCurriculum.modules
            .expand((OskModule m) => m.slides.map((OskLessonSlide s) => s.id))
            .toSet();
        final Map<int, int> allScores = <int, int>{
          for (int i = 1; i <= 22; i++) i: 85,
        };

        await oskRepository.replaceProgress(
          OskStudentCourseProgress(
            completedSlideIds: allSlides,
            moduleQuizBestScores: allScores,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            topTrapsMastered: 82,
            unresolvedMistakes: 0,
            onOpenModule: (OskModule m) => openedModule = m,
            onOpenTraps: () => trapsOpened = true,
            onOpenReviewMistakes: () => mistakesOpened = true,
            onStartInternalExam: () => examStarted = true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('osk_module_tile_1')));
        await tester.pump();
        expect(openedModule?.moduleNumber, 1);

        await tester.scrollUntilVisible(
          find.byKey(const Key('osk_open_traps_button')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('osk_open_traps_button')));
        await tester.pump();
        expect(trapsOpened, isTrue);

        await tester.scrollUntilVisible(
          find.byKey(const Key('osk_clear_mistakes_button')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('osk_clear_mistakes_button')));
        await tester.pump();
        expect(mistakesOpened, isTrue);

        await tester.scrollUntilVisible(
          find.byKey(const Key('osk_start_internal_exam_button')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(
          find.byKey(const Key('osk_start_internal_exam_button')),
        );
        await tester.pump();
        expect(examStarted, isTrue);
      },
    );

    testWidgets(
      'automatycznie otwiera aktywny blok (np. Blok II po zaliczeniu Modułów 01-08)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await oskRepository.replaceProgress(
          OskStudentCourseProgress(
            moduleQuizBestScores: <int, int>{
              for (int i = 1; i <= 8; i++) i: 85,
            },
          ),
        );

        await tester.pumpWidget(buildTestApp());
        await tester.pumpAndSettle();

        // Blok I jest zwinięty, a Blok II (Moduł 9) otwiera się automatycznie.
        expect(find.byKey(const Key('osk_module_tile_1')), findsNothing);
        expect(find.byKey(const Key('osk_module_tile_9')), findsOneWidget);
        expect(find.text('8/8'), findsOneWidget);
        expect(find.text('8 / 22'), findsOneWidget);
      },
    );

    testWidgets(
      'stosuje tokeny Jasnego Motywu Daylight Precision dla 4 bloków i modułów oraz grupuje Narzędzia Kursu i Dokumenty OSK na dole',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestApp());
        await tester.pumpAndSettle();

        expect(find.text('PRZEPUSTKA DO AUTA'), findsOneWidget);
        expect(find.text('Moduły: 0 z 22 (0%)'), findsOneWidget);

        // Brak zbędnych boksów promocyjnych na ekranie ścieżki OSK.
        expect(find.byKey(const Key('osk_daily_study_plan_card')), findsNothing);
        expect(
          find.byKey(const Key('osk_school_review_booster_card')),
          findsNothing,
        );

        // Karty 4 bloków wykładowych używają AppColors.lightCard, lightBorder i lightCardShadows.
        final Container block1Container = tester.widget<Container>(
          find.byKey(const Key('osk_module_block_1')),
        );
        final BoxDecoration block1Decoration =
            block1Container.decoration! as BoxDecoration;
        expect(block1Decoration.color, AppColors.lightCard);
        expect(block1Decoration.boxShadow, AppColors.lightCardShadows);

        final Container block2Container = tester.widget<Container>(
          find.byKey(const Key('osk_module_block_2')),
        );
        final BoxDecoration block2Decoration =
            block2Container.decoration! as BoxDecoration;
        expect(block2Decoration.color, AppColors.lightCard);
        expect(block2Decoration.boxShadow, AppColors.lightCardShadows);
        expect(
          (block2Decoration.border! as Border).top.color,
          AppColors.lightBorder,
        );

        // Poszczególne kafelki modułów również używają AppColors.lightCard i lightCardShadows.
        final Container module1Container = tester.widget<Container>(
          find
              .ancestor(
                of: find.byKey(const Key('osk_module_tile_1')),
                matching: find.byType(Container),
              )
              .first,
        );
        final BoxDecoration module1Decoration =
            module1Container.decoration! as BoxDecoration;
        expect(module1Decoration.color, AppColors.lightCard);
        expect(module1Decoration.boxShadow, AppColors.lightCardShadows);
        expect(
          (module1Decoration.border! as Border).top.color,
          AppColors.lightBorder,
        );

        // Sekcja narzędzi i dokumentów OSK na dole ekranu.
        await tester.scrollUntilVisible(
          find.byKey(const Key('osk_tools_and_documents_section')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('Narzędzia Kursu i Dokumenty OSK'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_open_car_pass_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_open_training_card_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_open_booking_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_open_pkk_guide_button')),
          findsOneWidget,
        );

        // Zwijanie sekcji narzędzi ukrywa przyciski drugorzędne.
        await tester.tap(find.byKey(const Key('osk_tools_section_toggle')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('osk_open_car_pass_button')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'renderuje się poprawnie bez overflow na mobile 375x812 w motywie jasnym i ciemnym',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(375, 812);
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
              darkTheme: AppTheme.darkTheme,
              themeMode: ThemeMode.dark,
              home: OskCourseRoadmapScreen(
                repository: oskRepository,
                progressRepository: progressRepository,
                questionRepository: questionRepository,
                curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
                topTrapsMasteredOverride: 10,
                unresolvedMistakesOverride: 2,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_tools_and_documents_section')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'blokuje Oficjalny Egzamin Wewnętrzny do ukończenia Etapów 1-3 i udostępnia osobny tryb próbny',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildTestApp(
            topTrapsMastered: 10,
            unresolvedMistakes: 3,
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('osk_stage_4_card')),
          300,
          scrollable: find.byType(Scrollable).first,
        );

        expect(
          find.byKey(const Key('osk_stage_4_locked_badge')),
          findsOneWidget,
        );
        final ButtonStyleButton officialBtn = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('osk_start_internal_exam_button')),
        );
        expect(officialBtn.onPressed, isNull);

        final ButtonStyleButton trialBtn = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('osk_start_trial_exam_button')),
        );
        expect(trialBtn.onPressed, isNotNull);
      },
    );
  });
}
