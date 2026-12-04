import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_pdf_document_generator.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_audit_docs_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_b2b_legal_templates_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_starostwo_audit_export_service.dart';
import 'package:nauka_jazdy/features/profile/legal/privacy_policy_screen.dart';
import 'package:nauka_jazdy/features/profile/legal/terms_of_use_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const OskAdminSchoolProfile testSchool = OskAdminSchoolProfile(
    schoolCode: 'OSK-EXPERT-WAW',
    schoolName: 'OSK Expert Warszawa Centrum',
    registryNumber: '00421464P',
    city: 'Warszawa',
    address: 'ul. Marszałkowska 84/12, 00-514 Warszawa',
    leadInstructorName: 'Marek Kowalczyk',
    wordCenterName: 'WORD Warszawa Odlewnicza',
    accentColorHex: 0xFF2563EB,
    availableVouchersCount: 18,
    totalVouchersPool: 50,
  );

  final DateTime refDate = DateTime(2026, 11, 22);

  final List<OskAdminStudentRecord> testStudents = <OskAdminStudentRecord>[
    OskAdminStudentRecord(
      id: 'st_1',
      fullName: 'Zuzanna Kowalczyk',
      pkkNumber: 'PKK-2026-000123456',
      phone: '+48 601 111 222',
      email: 'zuzanna@example.pl',
      languageCode: 'PL',
      category: 'B',
      groupName: 'Grupa B-11/2026',
      completedModules: 15,
      studyHoursCompleted: 30.0,
      internalExamScore: 72,
      internalExamAttempts: 1,
      lastActivityDaysAgo: 1,
      weakestTopic: 'Brak',
      assignedInstructor: 'Marek Kowalczyk',
      enrolledAt: DateTime(2026, 10, 20),
    ),
    OskAdminStudentRecord(
      id: 'st_2',
      fullName: 'Mateusz Grabowski',
      pkkNumber: 'PKK-2026-000654321',
      phone: '+48 602 333 444',
      email: 'mateusz@example.pl',
      languageCode: 'PL',
      category: 'B',
      groupName: 'Grupa B-11/2026',
      completedModules: 15,
      studyHoursCompleted: 28.5,
      internalExamScore: 63,
      internalExamAttempts: 2,
      lastActivityDaysAgo: 9,
      weakestTopic: 'Skrzyżowania równorzędne',
      assignedInstructor: 'Marek Kowalczyk',
      enrolledAt: DateTime(2026, 11, 2),
    ),
    OskAdminStudentRecord(
      id: 'st_3',
      fullName: 'Olena Kovalenko',
      pkkNumber: 'PKK-2026-000998877',
      phone: '+48 603 555 666',
      email: 'olena@example.pl',
      languageCode: 'UA',
      category: 'B',
      groupName: 'Grupa B-08/2026',
      completedModules: 10,
      studyHoursCompleted: 19.0,
      internalExamScore: null,
      internalExamAttempts: 0,
      lastActivityDaysAgo: 2,
      weakestTopic: 'Znaki zakazu',
      assignedInstructor: 'Anna Nowak',
      enrolledAt: DateTime(2026, 8, 12),
    ),
  ];

  group('OskStarostwoAuditExportService — testy jednostkowe', () {
    test('filtruje poprawnie po zakresie dat i grupie kursowej', () {
      final List<OskAdminStudentRecord> currentMonth =
          OskStarostwoAuditExportService.filterStudents(
        students: testStudents,
        dateRangePreset: OskAuditDateRangePreset.currentMonth,
        referenceDate: refDate,
      );
      expect(currentMonth.map((OskAdminStudentRecord s) => s.id),
          <String>['st_1', 'st_2']);

      final List<OskAdminStudentRecord> group08 =
          OskStarostwoAuditExportService.filterStudents(
        students: testStudents,
        dateRangePreset: OskAuditDateRangePreset.year2026,
        groupName: 'Grupa B-08/2026',
        referenceDate: refDate,
      );
      expect(group08.length, 1);
      expect(group08.first.fullName, 'Olena Kovalenko');

      final List<OskAdminStudentRecord> onlyExam =
          OskStarostwoAuditExportService.filterStudents(
        students: testStudents,
        dateRangePreset: OskAuditDateRangePreset.year2026,
        onlyWithInternalExam: true,
        referenceDate: refDate,
      );
      expect(onlyExam.length, 2);
    });

    test('buduje paczkę z 32 pytaniami na protokół i dokładną sumą punktów', () {
      final OskStarostwoAuditPackage pkg =
          OskStarostwoAuditExportService.buildAuditPackage(
        school: testSchool,
        students: testStudents,
        dateRangePreset: OskAuditDateRangePreset.year2026,
        referenceDate: refDate,
      );

      expect(pkg.rows.length, 3);
      expect(pkg.protocols.length, 2);
      expect(pkg.totalELearningHours, closeTo(77.5, 0.01));
      expect(pkg.passedCount, 1);
      expect(pkg.averageExamScore, closeTo(67.5, 0.01));

      for (final OskAuditStudentProtocol protocol in pkg.protocols) {
        expect(protocol.questions.length, 32);
        final int computedScore = protocol.questions
            .where((OskAuditProtocolQuestionEntry q) => q.isCorrect)
            .fold<int>(
              0,
              (int sum, OskAuditProtocolQuestionEntry q) => sum + q.points,
            );
        expect(computedScore, protocol.score);
      }
    });

    test('generuje kompletny HTML/A4 i CSV dla Starostwa', () {
      final OskStarostwoAuditPackage pkg =
          OskStarostwoAuditExportService.buildAuditPackage(
        school: testSchool,
        students: testStudents,
        dateRangePreset: OskAuditDateRangePreset.year2026,
        referenceDate: refDate,
      );

      final String html =
          OskStarostwoAuditExportService.buildAuditPackageHtml(pkg);
      expect(
        html,
        contains(
          'KARTA TYTUŁOWA EWIDENCJI SZKOLENIA TEORETYCZNEGO I EGZAMINÓW WEWNĘTRZNYCH OSK',
        ),
      );
      expect(html, contains('2. ZBIORCZY REJESTR OSÓB SZKOLONYCH'));
      expect(html, contains('INDYWIDUALNY PROTOKÓŁ EGZAMINU WEWNĘTRZNEGO OSK'));
      expect(html, contains('00421464P'));
      expect(html, contains('72/74 pkt'));
      expect(html, contains('63/74 pkt'));
      expect(html, contains('PKK-2026-000123456'));

      final String csv =
          OskStarostwoAuditExportService.buildAuditRegisterCsv(pkg);
      expect(csv.startsWith('\uFEFFLp.,Imię i Nazwisko,Nr PKK'), isTrue);
      expect(csv, contains('"Zuzanna Kowalczyk"'));
      expect(csv, contains('"72/74 pkt"'));
      expect(csv, contains('"POZYTYWNY"'));
      expect(csv, contains('"NEGATYWNY"'));
    });

    test('generuje wielostronicową Teczkę Kontrolną Starostwa PDF A4 (%PDF-)', () async {
      final OskStarostwoAuditPackage pkg =
          OskStarostwoAuditExportService.buildAuditPackage(
        school: testSchool,
        students: testStudents,
        dateRangePreset: OskAuditDateRangePreset.year2026,
        referenceDate: refDate,
      );

      const OskPdfDocumentGenerator pdfGenerator = OskPdfDocumentGenerator();
      final Uint8List pdfBytes =
          await pdfGenerator.generateStarostwoAuditPackPdf(pkg);
      expect(pdfBytes.length, greaterThan(1024));
      expect(
        pdfBytes.sublist(0, 5),
        orderedEquals(const <int>[0x25, 0x50, 0x44, 0x46, 0x2D]),
      );
    });

    test('OskB2bLegalTemplatesService podstawia nazwę szkoły, NIP i art. 28 RODO',
        () {
      final String rodoHtml = OskB2bLegalTemplatesService.buildRodoDpaHtml(
        schoolName: testSchool.schoolName,
        nip: '525-000-11-22',
        address: testSchool.address,
      );
      expect(rodoHtml, contains(testSchool.schoolName));
      expect(rodoHtml, contains('525-000-11-22'));
      expect(rodoHtml, contains('art. 28'));
      expect(rodoHtml, contains('RODO'));
      expect(rodoHtml, contains('numer PKK'));
      expect(rodoHtml, contains('art. 23'));

      final String rodoMissingFieldsHtml =
          OskB2bLegalTemplatesService.buildRodoDpaHtml(
        schoolName: testSchool.schoolName,
        nip: '',
        address: '   ',
      );
      expect(rodoMissingFieldsHtml, contains('........................'));

      final String regulationsHtml =
          OskB2bLegalTemplatesService.buildOskElearningRegulationsHtml(
        schoolName: testSchool.schoolName,
        address: testSchool.address,
      );
      expect(regulationsHtml, contains(testSchool.schoolName));
      expect(regulationsHtml, contains('30 godzin lekcyjnych'));
      expect(regulationsHtml, contains('egzaminu wewnętrznego'));
    });

    test(
        'OskB2bLegalTemplatesService podstawia prawdziwe dane Procesora z platform_config/legal_entity bez wykropkowań',
        () {
      const PlatformLegalEntityConfig processorConfig =
          PlatformLegalEntityConfig(
        publisherName: 'Jan Zamojski – Platforma Edu',
        legalForm: 'Działalność nierejestrowana',
        nip: 'brak (działalność nierejestrowana)',
        address: 'ul. Szkolna 7, 00-100 Warszawa',
        rodoEmail: 'rodo@platforma-test.pl',
      );
      final String rodoHtml = OskB2bLegalTemplatesService.buildRodoDpaHtml(
        schoolName: testSchool.schoolName,
        nip: '525-000-11-22',
        address: testSchool.address,
        processorConfig: processorConfig,
      );

      expect(rodoHtml, contains('Jan Zamojski – Platforma Edu'));
      expect(rodoHtml, contains('Działalność nierejestrowana'));
      expect(rodoHtml, contains('ul. Szkolna 7, 00-100 Warszawa'));
      expect(rodoHtml, contains('rodo@platforma-test.pl'));

      final int processorStart = rodoHtml.indexOf('2. Podmiotem Przetwarzającym');
      final int section1Start = rodoHtml.indexOf('§ 1.');
      final String processorBlock =
          rodoHtml.substring(processorStart, section1Start);
      expect(processorBlock, isNot(contains('........................')));
    });

    testWidgets(
        'PrivacyPolicyScreen i TermsOfUseScreen wyświetlają prawdziwe dane Administratora z PlatformLegalConfigService',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      PlatformLegalConfigService.instance.resetForTesting();
      PlatformLegalConfigService.instance.setConfigForTesting(
        const PlatformLegalEntityConfig(
          publisherName: 'Prawdziwy Administrator Platformy',
          legalForm: 'Działalność nierejestrowana',
          nip: 'brak (działalność nierejestrowana)',
          address: 'ul. Akademicka 3, 20-033 Lublin',
          supportEmail: 'kontakt@platforma-test.pl',
          rodoEmail: 'rodo@platforma-test.pl',
          vatExemptionNote: 'Zwolnienie z VAT art. 113 ust. 1 ustawy o VAT',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PrivacyPolicyScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('privacy_policy_administrator_card')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Prawdziwy Administrator Platformy'),
        findsOneWidget,
      );
      expect(find.textContaining('rodo@platforma-test.pl'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const TermsOfUseScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('terms_of_use_administrator_card')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Prawdziwy Administrator Platformy'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Zwolnienie z VAT art. 113 ust. 1 ustawy o VAT'),
        findsOneWidget,
      );
    });
  });

  group('OskAdminAuditDocsView — testy widżetowe', () {
    Widget buildTestApp(Widget child, {ThemeData? theme}) {
      return MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      );
    }

    testWidgets('renderuje rejestr, filtry, eksport CSV oraz podgląd HTML A4',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      String? feedbackMessage;
      Uint8List? exportedPdf;
      final OskAdminState adminState = OskAdminState(
        isAuthenticated: true,
        school: testSchool,
        students: testStudents,
        activeTab: OskAdminTab.documents,
      );

      await tester.pumpWidget(
        buildTestApp(
          OskAdminAuditDocsView(
            adminState: adminState,
            onOpenProtocol: () {},
            onOpenTrainingCard: () {},
            onExportFeedback: (String msg) => feedbackMessage = msg,
            onExportPdf: (Uint8List pdfBytes, String fileName) async {
              exportedPdf = pdfBytes;
            },
            referenceDate: refDate,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Zbiorczy Rejestr Osób Szkolonych (3)'),
        findsOneWidget,
      );
      expect(find.text('Zuzanna Kowalczyk'), findsOneWidget);
      expect(find.text('Olena Kovalenko'), findsOneWidget);

      // Filtr "Bieżący miesiąc" powinien ukryć Olenę (sierpień 2026)
      await tester.tap(find.byKey(const Key('osk_audit_preset_currentMonth')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Zbiorczy Rejestr Osób Szkolonych (2)'),
        findsOneWidget,
      );
      expect(find.text('Olena Kovalenko'), findsNothing);

      // Eksport CSV
      await tester.tap(find.byKey(const Key('osk_audit_export_csv_button')));
      await tester.pumpAndSettle();
      expect(feedbackMessage, contains('Skopiowano rejestr CSV dla Starostwa'));
      expect(
        find.byKey(const Key('osk_audit_feedback_banner')),
        findsOneWidget,
      );

      // Podgląd HTML/A4
      await tester.tap(find.byKey(const Key('osk_audit_export_html_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Teczka Kontrolna Starostwa (HTML / A4)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Zamknij'));
      await tester.pumpAndSettle();

      // Eksport PDF A4
      await tester.tap(find.byKey(const Key('osk_audit_export_pdf_button')));
      await tester.pumpAndSettle();
      expect(exportedPdf, isNotNull);
      expect(exportedPdf!.length, greaterThan(1024));
      expect(
        exportedPdf!.sublist(0, 5),
        orderedEquals(const <int>[0x25, 0x50, 0x44, 0x46, 0x2D]),
      );

      // Podgląd pojedynczego protokołu 32 pytań
      final Finder protocolItemFinder =
          find.byKey(const Key('osk_audit_protocol_item_st_1'));
      await tester.ensureVisible(protocolItemFinder);
      await tester.pumpAndSettle();
      await tester.tap(protocolItemFinder);
      await tester.pumpAndSettle();
      expect(find.textContaining('WORD-B-'), findsWidgets);
      await tester.tap(find.text('Zamknij'));
      await tester.pumpAndSettle();

      // Karta Dokumenty RODO i Umowy OSK
      ScaffoldMessenger.of(
        tester.element(find.byType(OskAdminAuditDocsView)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      final Finder b2bCardFinder =
          find.byKey(const Key('osk_admin_b2b_legal_card'));
      await tester.ensureVisible(b2bCardFinder);
      await tester.pumpAndSettle();
      expect(b2bCardFinder, findsOneWidget);

      final Finder rodoBtnFinder =
          find.byKey(const Key('osk_admin_rodo_preview_btn'));
      await tester.ensureVisible(rodoBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(rodoBtnFinder);
      await tester.pumpAndSettle();
      expect(find.text('Umowa Powierzenia RODO (art. 28)'), findsOneWidget);
      await tester.tap(find.text('Zamknij'));
      await tester.pumpAndSettle();

      final Finder regBtnFinder =
          find.byKey(const Key('osk_admin_regulations_preview_btn'));
      await tester.ensureVisible(regBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(regBtnFinder);
      await tester.pumpAndSettle();
      expect(
        find.text('Regulamin Szkolenia E-learningowego OSK'),
        findsOneWidget,
      );
      await tester.tap(find.text('Zamknij'));
      await tester.pumpAndSettle();
    });
  });
}
