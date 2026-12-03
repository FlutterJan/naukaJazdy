import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_exam_protocol_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_protocol_generator.dart';
import 'package:nauka_jazdy/features/osk/services/osk_pdf_document_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  OskStudentCourseProgress buildSampleProgress() {
    final Map<int, int> quizScores = <int, int>{
      for (int i = 1; i <= 22; i++) i: i == 3 ? 82 : 95,
    };
    return OskStudentCourseProgress(
      studentFullName: 'Jan Kowalski',
      pkkNumber: '12345678901234567890',
      oskSchoolName: 'OSK Ekspert Warszawa',
      oskAccessCode: 'WAW-2026-01',
      moduleQuizBestScores: quizScores,
      activeStudySecondsPerModule: const <int, int>{1: 3600, 2: 5400},
    );
  }

  ({
    OskInternalExamAttemptRecord attempt,
    Map<int, QuestionModel> questionsById,
  }) buildSampleExam({required bool passed}) {
    final List<OskInternalExamQuestionRecord> records =
        <OskInternalExamQuestionRecord>[];
    final Map<int, QuestionModel> questionsById = <int, QuestionModel>{};

    for (int i = 1; i <= 32; i++) {
      final bool isBasic = i <= 20;
      final int points = i <= 10
          ? 3
          : i <= 16
              ? 2
              : i <= 20
                  ? 1
                  : i <= 26
                      ? 3
                      : i <= 30
                          ? 2
                          : 1;
      // W trybie zdanym: 1 błąd na pytaniu nr 5 (T-6a) i 1 błąd na pytaniu nr 22 (S-2) -> 74 - 6 = 68 pkt.
      // W trybie niezdanych: błędy na 1..6 -> < 68 pkt.
      final bool isCorrect = passed ? (i != 5 && i != 22) : (i > 6);
      final String correctAns = isBasic ? 'TAK' : 'A';
      final String selectedAns = isCorrect ? correctAns : (isBasic ? 'NIE' : 'B');

      records.add(
        OskInternalExamQuestionRecord(
          questionId: 1000 + i,
          officialNumber: i,
          officialQuestionCode: 'Q-${1000 + i}',
          pointsValue: points,
          selectedAnswer: selectedAns,
          correctAnswer: correctAns,
          isCorrect: isCorrect,
          timeSpentSeconds: 12,
        ),
      );

      final String category = i == 5
          ? 'Skrzyżowania i pierwszeństwo przejazdu'
          : i == 22
              ? 'Sygnalizacja świetlna'
              : 'Znaki drogowe i przepisy ogólne';
      final String questionPl = i == 5
          ? 'Czy na skrzyżowaniu z tabliczką T-6a kierujący ma pierwszeństwo?'
          : i == 22
              ? 'Jak zachować się przy sygnalizatorze S-2 (warunkowy skręt w prawo)?'
              : 'Przykładowe pytanie egzaminacyjne WORD nr $i.';

      questionsById[1000 + i] = QuestionModel(
        id: 1000 + i,
        lp: i,
        questionText: <String, String>{'pl': questionPl},
        answers: <String, List<String>>{
          'pl': isBasic
              ? const <String>['TAK', 'NIE']
              : const <String>['Odpowiedź A', 'Odpowiedź B', 'Odpowiedź C'],
        },
        correctAnswer: correctAns,
        mediaFileName: '',
        mediaType: MediaType.none,
        points: points,
        licenseCategories: const <String>['B'],
        thematicCategory: category,
        explanationPl: 'Wyjaśnienie pytania $i',
      );
    }

    final int score = records.fold<int>(
      0,
      (int sum, OskInternalExamQuestionRecord r) =>
          sum + (r.isCorrect ? r.pointsValue : 0),
    );

    return (
      attempt: OskInternalExamAttemptRecord(
        attemptId: 'osk_exam_test_1',
        attemptedAt: DateTime(2026, 5, 14, 11, 30),
        score: score,
        maxScore: 74,
        durationSeconds: 780,
        questions: records,
      ),
      questionsById: questionsById,
    );
  }

  group('OskExamProtocolGenerator', () {
    const OskExamProtocolGenerator generator = OskExamProtocolGenerator();

    test('generuje kompletny protokół z wszystkimi 5 sekcjami i 32 pytaniami', () {
      final OskStudentCourseProgress progress = buildSampleProgress();
      final sample = buildSampleExam(passed: true);

      final OskExamProtocolDocument doc = generator.generate(
        progress: progress,
        attempt: sample.attempt,
        category: LicenseCategory.b,
        questionsById: sample.questionsById,
      );

      // Nagłówek i Sekcja I
      expect(
        OskExamProtocolDocument.officialLegalHeader,
        contains('art. 23 ust. 2 pkt 4 oraz ust. 4a'),
      );
      expect(doc.protocolId, startsWith('OSK-2026-'));
      expect(doc.checksum.length, 8);
      expect(doc.oskSchoolName, 'OSK Ekspert Warszawa');
      expect(doc.studentFullName, 'Jan Kowalski');
      expect(doc.pkkNumber, '12345678901234567890');
      expect(doc.licenseCategoryCode, 'B');

      // Sekcja II
      expect(doc.completedModulesCount, 22);
      expect(doc.totalModulesCount, 22);
      expect(doc.completedLegalHours, 30);
      expect(doc.requiredLegalHours, 30);
      expect(doc.averageQuizScorePercent, greaterThan(80));

      // Sekcja III
      expect(doc.score, 68);
      expect(doc.maxScore, 74);
      expect(doc.passed, isTrue);
      expect(doc.basicCorrectCount, 19);
      expect(doc.basicTotalCount, 20);
      expect(doc.specializedCorrectCount, 11);
      expect(doc.specializedTotalCount, 12);
      expect(
        doc.resultStatement,
        OskExamProtocolDocument.positiveResultText,
      );

      // Sekcja IV
      expect(doc.questionRows.length, 32);
      expect(doc.questionRows.first.partCode, 'P');
      expect(doc.questionRows[19].partCode, 'P');
      expect(doc.questionRows[20].partCode, 'S');
      expect(doc.questionRows[4].statusSymbol, '✗');
      expect(doc.questionRows[0].statusSymbol, '✓');

      // Sekcja V
      expect(doc.studentSignatureLabel, contains('Podpis Osoby Szkolonej'));
      expect(doc.instructorSignatureLabel, contains('Instruktora'));

      // Raport AI dla instruktora
      expect(doc.instructorReport.strengths, isNotEmpty);
      expect(
        doc.instructorReport.urbanFocusAreas.join(' '),
        allOf(contains('T-6a'), contains('S-2')),
      );
    });

    test('eksportuje protokół do tekstu oraz arkusza HTML A4 do druku', () {
      final OskStudentCourseProgress progress = buildSampleProgress();
      final sample = buildSampleExam(passed: false);

      final OskExamProtocolDocument doc = generator.generate(
        progress: progress,
        attempt: sample.attempt,
        category: LicenseCategory.b,
        questionsById: sample.questionsById,
      );

      expect(doc.passed, isFalse);
      expect(
        doc.resultStatement,
        OskExamProtocolDocument.negativeResultText,
      );

      final String plain = generator.formatPlainText(doc);
      expect(plain, contains('SEKCJA I'));
      expect(plain, contains('SEKCJA II'));
      expect(plain, contains('SEKCJA III'));
      expect(plain, contains('SEKCJA IV'));
      expect(plain, contains('SEKCJA V'));
      expect(plain, contains('RAPORT DIAGNOSTYCZNY AI DLA INSTRUKTORA'));

      final String html = generator.generatePrintableHtml(doc);
      expect(html, contains('@page { size: A4;'));
      expect(html, contains(doc.protocolId));
      expect(html, contains('Q-1032'));
      expect(html, contains('Raport Diagnostyczny AI dla Instruktora'));
    });

    test('generuje prawdziwy binarny dokument PDF A4 (%PDF-) z czcionką Inter.ttf i polskimi znakami', () async {
      const OskPdfDocumentGenerator pdfGenerator = OskPdfDocumentGenerator();
      final OskPdfFontBundle fonts = await pdfGenerator.loadInterFonts();
      expect(fonts.usesEmbeddedInter, isTrue);

      final OskStudentCourseProgress progress = OskStudentCourseProgress(
        studentFullName: 'Żółć ĄĆĘŁŃÓŚŹŻ Jan Kowalski',
        pkkNumber: '12345678901234567890',
        oskSchoolName: 'OSK Światło Łódź',
        oskAccessCode: 'LDZ-2026-01',
        moduleQuizBestScores: buildSampleProgress().moduleQuizBestScores,
        activeStudySecondsPerModule:
            buildSampleProgress().activeStudySecondsPerModule,
      );
      final sample = buildSampleExam(passed: true);
      final OskExamProtocolDocument doc = generator.generate(
        progress: progress,
        attempt: sample.attempt,
        category: LicenseCategory.b,
        questionsById: sample.questionsById,
      );

      final Uint8List pdfBytes = await pdfGenerator.generateExamProtocolPdf(
        doc,
        schoolRegistryNumber: '00421464P',
        schoolAddress: 'ul. Piotrkowska 100, 90-001 Łódź',
      );

      expect(pdfBytes.length, greaterThan(1024));
      expect(
        pdfBytes.sublist(0, 5),
        orderedEquals(const <int>[0x25, 0x50, 0x44, 0x46, 0x2D]), // %PDF-
      );
    });
  });

  group('OskExamProtocolScreen', () {
    Future<void> pumpProtocolScreen(
      WidgetTester tester, {
      OskExamProtocolDocument? document,
      Future<void> Function(String text, String subject)? onShareText,
      Future<void> Function(String html, String fileName)? onExportHtml,
      Future<void> Function(Uint8List pdfBytes, String fileName)? onExportPdf,
      Future<void> Function(Uint8List pdfBytes, String fileName)? onSharePdf,
    }) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskExamProtocolScreen(
              document: document,
              onShareText: onShareText,
              onExportHtml: onExportHtml,
              onExportPdf: onExportPdf,
              onSharePdf: onSharePdf,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('wyświetla wszystkie 5 sekcji, tabelę 32 pytań, raport AI i akcje eksportu',
        (WidgetTester tester) async {
      const OskExamProtocolGenerator generator = OskExamProtocolGenerator();
      final sample = buildSampleExam(passed: true);
      final OskExamProtocolDocument doc = generator.generate(
        progress: buildSampleProgress(),
        attempt: sample.attempt,
        category: LicenseCategory.b,
        questionsById: sample.questionsById,
      );

      String? sharedSubject;
      String? exportedHtml;
      Uint8List? exportedPdf;
      Uint8List? sharedPdf;

      await pumpProtocolScreen(
        tester,
        document: doc,
        onShareText: (String text, String subject) async {
          sharedSubject = subject;
        },
        onExportHtml: (String html, String fileName) async {
          exportedHtml = html;
        },
        onExportPdf: (Uint8List pdfBytes, String fileName) async {
          exportedPdf = pdfBytes;
        },
        onSharePdf: (Uint8List pdfBytes, String fileName) async {
          sharedPdf = pdfBytes;
        },
      );

      expect(find.byKey(const Key('osk_protocol_a4_sheet')), findsOneWidget);
      expect(find.byKey(const Key('osk_protocol_questions_table')), findsOneWidget);
      expect(
        find.byKey(const Key('osk_instructor_diagnostic_card')),
        findsOneWidget,
      );

      expect(find.textContaining('Sekcja I —'), findsOneWidget);
      expect(find.textContaining('Sekcja II —'), findsOneWidget);
      expect(find.textContaining('Sekcja III —'), findsOneWidget);
      expect(find.textContaining('Sekcja IV —'), findsOneWidget);
      expect(find.textContaining('Sekcja V —'), findsOneWidget);
      expect(find.text('Q-1001'), findsOneWidget);
      expect(find.text('Q-1032'), findsOneWidget);

      await tester.tap(find.byKey(const Key('protocol_share_button')));
      await tester.pump();
      expect(sharedSubject, contains(doc.protocolId));

      await tester.tap(find.byKey(const Key('protocol_export_html_button')));
      await tester.pumpAndSettle();
      expect(exportedHtml, contains('@page { size: A4;'));

      await tester.tap(find.byKey(const Key('protocol_print_pdf_button')));
      await tester.pumpAndSettle();
      expect(exportedPdf, isNotNull);
      expect(exportedPdf!.length, greaterThan(1024));
      expect(
        exportedPdf!.sublist(0, 5),
        orderedEquals(const <int>[0x25, 0x50, 0x44, 0x46, 0x2D]),
      );

      final Finder sharePdfBtn = find.byKey(const Key('protocol_share_pdf_button'));
      await tester.ensureVisible(sharePdfBtn);
      await tester.tap(sharePdfBtn);
      await tester.pumpAndSettle();
      expect(sharedPdf, isNotNull);
      expect(sharedPdf!.length, greaterThan(1024));
    });

    testWidgets('wyświetla stan pusty gdy brak egzaminu wewnętrznego',
        (WidgetTester tester) async {
      await pumpProtocolScreen(tester, document: null);
      expect(
        find.text('Brak zapisanego egzaminu wewnętrznego'),
        findsOneWidget,
      );
    });
  });
}
