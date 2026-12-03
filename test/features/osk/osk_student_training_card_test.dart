import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_training_card_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_pdf_document_generator.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<({OskCourseRepository oskRepo, DrivingLessonsRepository drivingRepo})>
      createSampleRepositories() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final OskCourseRepository oskRepo = OskCourseRepository.detached(
      curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
    );
    await oskRepo.ensureInitialized(prefs: prefs);
    await oskRepo.updateStudentProfile(
      studentFullName: 'Jan Kowalski',
      pkkNumber: '12345678901234567890',
      oskSchoolName: 'OSK Wzorcowy',
      oskAccessCode: 'OSK-WAW-01',
    );
    await oskRepo.addActiveStudySeconds(1, 5400); // 1h 30m
    await oskRepo.recordModuleQuizScore(1, 90);
    await oskRepo.addActiveStudySeconds(21, 3600);
    await oskRepo.recordModuleQuizScore(21, 100);
    await oskRepo.recordInternalExamAttempt(
      OskInternalExamAttemptRecord(
        attemptId: 'att-1',
        attemptedAt: DateTime(2026, 5, 10, 14, 30),
        score: 71,
        maxScore: 74,
        durationSeconds: 900,
        questions: const <OskInternalExamQuestionRecord>[],
      ),
    );

    final DrivingLessonsRepository drivingRepo =
        DrivingLessonsRepository.detached();
    await drivingRepo.ensureInitialized(
      prefs: prefs,
      defaultCategory: LicenseCategory.b,
    );
    await drivingRepo.addOrUpdateEntry(
      DrivingLessonEntry(
        id: 'l-1',
        date: DateTime(2026, 5, 1, 9, 0),
        durationHours: 4.0,
        instructorName: 'Marek Nowak',
        practicedTags: const <String>['Łuk', 'Górka'],
        note: 'Plac manewrowy',
      ),
    );
    await drivingRepo.addOrUpdateEntry(
      DrivingLessonEntry(
        id: 'l-2',
        date: DateTime(2026, 5, 3, 11, 0),
        durationHours: 6.0,
        instructorName: 'Marek Nowak',
        practicedTags: const <String>['Ronda', 'Trasa egzaminacyjna'],
        note: 'Ruch miejski',
      ),
    );
    await drivingRepo.addOrUpdateEntry(
      DrivingLessonEntry(
        id: 'l-3',
        date: DateTime(2026, 5, 6, 15, 0),
        durationHours: 4.0,
        instructorName: 'Marek Nowak',
        practicedTags: const <String>[],
        note: 'Jazda poza obszarem zabudowanym i droga ekspresowa',
      ),
    );

    return (oskRepo: oskRepo, drivingRepo: drivingRepo);
  }

  Widget wrapWithApp(Widget child, SharedPreferences prefs) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: child,
      ),
    );
  }

  testWidgets(
    'renderuje wszystkie 4 części karty zajęć OSK i eksportuje HTML A4 na desktopie',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final repos = await createSampleRepositories();

      String? exportedHtml;
      String? exportedFileName;
      Uint8List? exportedPdf;
      String? exportedPdfName;

      await tester.pumpWidget(
        wrapWithApp(
          OskStudentTrainingCardScreen(
            oskRepository: repos.oskRepo,
            drivingRepository: repos.drivingRepo,
            curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
            category: LicenseCategory.b,
            onExportHtml: (String html, String fileName) async {
              exportedHtml = html;
              exportedFileName = fileName;
            },
            onExportPdf: (Uint8List pdfBytes, String fileName) async {
              exportedPdf = pdfBytes;
              exportedPdfName = fileName;
            },
          ),
          prefs,
        ),
      );
      await tester.pumpAndSettle();

      // Nagłówek karty
      expect(find.text('Jan Kowalski'), findsOneWidget);
      expect(find.text('12345678901234567890'), findsOneWidget);
      expect(find.text('Kat. B'), findsOneWidget);
      expect(find.text('OSK Wzorcowy'), findsOneWidget);
      expect(find.text('01.05.2026'), findsOneWidget);

      // Część I: 22 moduły teorii (30h)
      expect(find.byKey(const Key('osk_training_card_part1_theory')), findsOneWidget);
      expect(find.textContaining('22 modułów • 30 godzin lekcyjnych'), findsOneWidget);
      expect(find.text('22'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('1h 30m'), findsOneWidget);
      expect(find.text('ZALICZONO'), findsWidgets);
      expect(find.text('W TRAKCIE'), findsWidgets);

      // Część II: Pierwsza pomoc 4h + RKO 30:2
      expect(find.byKey(const Key('osk_training_card_part2_first_aid')), findsOneWidget);
      expect(find.textContaining('RKO 30:2'), findsWidgets);

      // Część III: Zajęcia praktyczne z DrivingLessonsRepository (4 + 6 + 4 = 14 / 30 h)
      expect(find.byKey(const Key('osk_training_card_part3_practical')), findsOneWidget);
      expect(find.text('14 / 30 h'), findsOneWidget);
      expect(find.text('4 h'), findsNWidgets(2)); // Plac manewrowy + Poza obszarem zabudowanym
      expect(find.text('6 h'), findsOneWidget); // Ruch miejski

      // Część IV: Egzamin wewnętrzny i eksport A4
      expect(find.byKey(const Key('osk_training_card_part4_internal_exam')), findsOneWidget);
      expect(find.text('71 / 74 pkt'), findsOneWidget);

      await tester.tap(find.byKey(const Key('osk_training_card_export_a4_button')));
      await tester.pumpAndSettle();

      expect(exportedFileName, contains('karta_zajec_OSK_12345678901234567890.html'));
      expect(exportedHtml, contains('Jan Kowalski'));
      expect(exportedHtml, contains('71 / 74 pkt'));
      expect(exportedHtml, contains('14 / 30 h'));

      await tester.tap(find.byKey(const Key('osk_training_card_print_pdf_button')));
      await tester.pumpAndSettle();
      expect(exportedPdfName, contains('karta_zajec_OSK_12345678901234567890.pdf'));
      expect(exportedPdf, isNotNull);
      expect(exportedPdf!.length, greaterThan(1024));
      expect(
        exportedPdf!.sublist(0, 5),
        orderedEquals(const <int>[0x25, 0x50, 0x44, 0x46, 0x2D]),
      );
    },
  );

  test('generateTrainingCardPdf generuje binarny PDF A4 (%PDF-) z polskimi znakami', () async {
    const OskPdfDocumentGenerator pdfGenerator = OskPdfDocumentGenerator();
    final Uint8List pdfBytes = await pdfGenerator.generateTrainingCardPdf(
      OskTrainingCardPdfData(
        studentFullName: 'Łukasz Żółć-Gęślą',
        pkkNumber: '12345678901234567890',
        categoryCode: 'B',
        oskSchoolName: 'OSK Świetlisty Kraków',
        oskRegistryNumber: '00991122K',
        oskAddress: 'ul. Królewska 10, Kraków',
        startedAt: DateTime(2026, 5, 1),
        moduleRows: <OskTrainingCardModuleEntry>[
          OskTrainingCardModuleEntry(
            moduleNumber: 1,
            title: 'Zasady ogólne i hierarchia znaków',
            legalHours: 2,
            activeStudySeconds: 3600,
            quizScorePercent: 95,
            isPassed: true,
            completionDate: DateTime(2026, 5, 2),
          ),
        ],
        completedTheoryHours: 30,
        totalTheoryHours: 30,
        totalActiveStudySeconds: 54000,
        firstAidTheoryPassed: true,
        firstAidPracticalRkoPassed: true,
        firstAidQuizScore: 100,
        practicalCourseHours: 30,
        practicalExtraHours: 2,
        practicalTargetHours: 30,
        yardHours: 4,
        cityHours: 22,
        extraUrbanHours: 4,
        practicalLessonsCount: 15,
        internalExamScore: 72,
        internalExamDate: DateTime(2026, 5, 20),
        internalExamPassed: true,
        practicalInternalExamPassed: true,
      ),
    );
    expect(pdfBytes.length, greaterThan(1024));
    expect(
      pdfBytes.sublist(0, 5),
      orderedEquals(const <int>[0x25, 0x50, 0x44, 0x46, 0x2D]),
    );
  });

  testWidgets(
    'renderuje poprawnie na telefonie (390x844) bez błędów układu',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final repos = await createSampleRepositories();

      await tester.pumpWidget(
        wrapWithApp(
          OskStudentTrainingCardScreen(
            oskRepository: repos.oskRepo,
            drivingRepository: repos.drivingRepo,
            curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
            category: LicenseCategory.b,
          ),
          prefs,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_training_card_header')), findsOneWidget);
      expect(find.byKey(const Key('osk_training_card_part1_theory')), findsOneWidget);
      expect(find.byKey(const Key('osk_training_card_part3_practical')), findsOneWidget);
    },
  );

  testWidgets(
    'otwiera się z OskCourseRoadmapScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final repos = await createSampleRepositories();

      await tester.pumpWidget(
        wrapWithApp(
          OskCourseRoadmapScreen(
            repository: repos.oskRepo,
            curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
          ),
          prefs,
        ),
      );
      await tester.pumpAndSettle();

      final Finder openCardButton =
          find.byKey(const Key('osk_open_training_card_button'));
      expect(openCardButton, findsOneWidget);

      await tester.ensureVisible(openCardButton);
      await tester.tap(openCardButton);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_training_card_header')), findsOneWidget);
      expect(find.byKey(const Key('osk_training_card_part1_theory')), findsOneWidget);
    },
  );
}
