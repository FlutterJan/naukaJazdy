import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_voucher_print_preview_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_voucher_print_sheet_generator.dart';

void main() {
  const OskAdminSchoolProfile testSchool = OskAdminSchoolProfile(
    schoolCode: 'AUTOSTART',
    schoolName: 'OSK Auto-Start Warszawa',
    registryNumber: '01231465',
    city: 'Warszawa',
    address: 'ul. Marszałkowska 10',
    leadInstructorName: 'Jan Kowalski',
    wordCenterName: 'WORD Warszawa Bemowo',
    accentColorHex: 0xFF2563EB,
  );

  List<OskAdminVoucherRecord> buildSampleRecords(int count) {
    return List<OskAdminVoucherRecord>.generate(
      count,
      (int i) => OskAdminVoucherRecord(
        code: 'OSK-AUTOSTART-B90-7K${i.toString().padLeft(2, '0')}M',
        category: 'B',
        durationDays: 90,
        groupName: 'Grupa Lipiec 2026',
        status: OskAdminVoucherStatus.free,
        createdAt: DateTime(2026, 7, 1),
      ),
    );
  }

  group('OskVoucherPrintSheetGenerator — testy jednostkowe', () {
    test('paginuje karty w układzie 2x4 = 8 kart na stronę A4', () {
      expect(OskVoucherPrintSheetGenerator.paginateCards(const []), isEmpty);

      final List<List<OskAdminVoucherRecord>> exactPage =
          OskVoucherPrintSheetGenerator.paginateCards(buildSampleRecords(8));
      expect(exactPage.length, 1);
      expect(exactPage.first.length, 8);

      final List<List<OskAdminVoucherRecord>> multiPage =
          OskVoucherPrintSheetGenerator.paginateCards(buildSampleRecords(10));
      expect(multiPage.length, 2);
      expect(multiPage[0].length, 8);
      expect(multiPage[1].length, 2);
    });

    test('generuje poprawny wektorowy kod QR SVG z elementami <rect>', () {
      final String svg = OskVoucherPrintSheetGenerator.buildQrSvg(
        'OSK-AUTOSTART-B90-7K4M',
      );
      expect(svg, startsWith('<svg xmlns="http://www.w3.org/2000/svg"'));
      expect(svg, contains('viewBox="0 0 '));
      expect(svg, contains('<rect '));
      expect(svg, endsWith('</svg>'));
    });

    test(
      'buduje kompletny dokument HTML/SVG A4 z Co-Brandingiem, 3 krokami, polami długopisu i @media print',
      () {
        final List<OskAdminVoucherRecord> records = buildSampleRecords(10);
        final String html = OskVoucherPrintSheetGenerator.buildPrintableA4Html(
          school: testSchool,
          records: records,
          schoolPhone: '+48 601 202 303',
        );

        expect(html, contains('<!DOCTYPE html>'));
        expect(html, contains('@page { size: A4; margin: 8mm; }'));
        expect(html, contains('@media print'));
        expect(html, contains('page-break-after: always;'));
        expect(html, contains('grid-template-columns: repeat(2, 1fr);'));
        expect(html, contains('OSK Auto-Start Warszawa'));
        expect(html, contains('+48 601 202 303'));
        expect(
          html,
          contains(
            'TWÓJ PAKIET KURSANTA PRO – E-WYKŁADY, TESTY WORD 2026 &amp; AI INSTRUKTOR',
          ),
        );
        expect(html, contains('OSK-AUTOSTART-B90-7K00M'));
        expect(html, contains('OSK-AUTOSTART-B90-7K09M'));
        expect(html, contains('<svg xmlns="http://www.w3.org/2000/svg"'));
        expect(html, contains('Pobierz aplikację „Nauka Jazdy – Testy i Wiedza”'));
        expect(html, contains('Kliknij „Mam kod ze szkoły jazdy”'));
        expect(html, contains('Ukończ moduły teoretyczne i zdaj Egzamin Wewnętrzny'));
        expect(html, contains('Imię i nazwisko kursanta:'));
        expect(html, contains('Data wydania:'));
        expect(html, contains('✂'));
      },
    );

    test('escapuje znaki specjalne HTML w nazwie szkoły i grupie', () {
      final OskAdminSchoolProfile xssSchool = testSchool.copyWith(
        schoolName: 'OSK <script>alert(1)</script>',
      );
      final String html = OskVoucherPrintSheetGenerator.buildPrintableA4Html(
        school: xssSchool,
        records: buildSampleRecords(1),
      );
      expect(html, isNot(contains('<script>alert(1)</script>')));
      expect(html, contains('&lt;script&gt;alert(1)&lt;/script&gt;'));
    });
  });

  group('OskVoucherPrintPreviewScreen — testy widżetowe', () {
    late String? lastClipboardText;

    setUp(() {
      lastClipboardText = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final Map<Object?, Object?>? args =
                methodCall.arguments as Map<Object?, Object?>?;
            lastClipboardText = args?['text'] as String?;
          }
          return null;
        },
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets(
      'wyświetla arkusz A4 (8 kart na stronę), kody QR CustomPaint, paginację, edycję telefonu i eksport HTML/SVG',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final List<OskAdminVoucherRecord> records = buildSampleRecords(10);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskVoucherPrintPreviewScreen(
              school: testSchool,
              records: records,
              initialSchoolPhone: '+48 500 600 700',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Strona 1 zawiera dokładnie 8 kart startowych z kodami QR
        expect(find.textContaining('Karty A4 z Kodami QR (10 szt.)'), findsOneWidget);
        expect(find.text('Strona A4: 1 / 2'), findsOneWidget);
        expect(find.byType(OskVoucherStarterCardWidget), findsNWidgets(8));
        expect(
          find.byKey(const Key('starter_card_qr_OSK-AUTOSTART-B90-7K00M')),
          findsOneWidget,
        );
        expect(
          find.text(OskVoucherPrintSheetGenerator.cardPackageTitle),
          findsNWidgets(8),
        );
        expect(find.text('Imię i nazwisko kursanta:'), findsNWidgets(8));
        expect(find.text('Data wydania:'), findsNWidgets(8));

        // Zmiana numeru telefonu OSK odświeża podgląd na żywo
        await tester.enterText(
          find.byKey(const Key('voucher_school_phone_field')),
          '+48 777 888 999',
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(OskVoucherStarterCardWidget),
            matching: find.text('+48 777 888 999'),
          ),
          findsNWidgets(8),
        );

        // Przejście na stronę 2 (pozostałe 2 karty)
        await tester.tap(find.byKey(const Key('a4_next_page_button')));
        await tester.pumpAndSettle();
        expect(find.text('Strona A4: 2 / 2'), findsOneWidget);
        expect(find.byType(OskVoucherStarterCardWidget), findsNWidgets(2));
        expect(find.text('OSK-AUTOSTART-B90-7K08M'), findsOneWidget);
        expect(find.text('OSK-AUTOSTART-B90-7K09M'), findsOneWidget);

        // Eksport arkusza A4 HTML/SVG do schowka
        await tester.tap(find.byKey(const Key('voucher_copy_a4_html_button')));
        await tester.pumpAndSettle();

        expect(lastClipboardText, isNotNull);
        expect(lastClipboardText, contains('<!DOCTYPE html>'));
        expect(lastClipboardText, contains('<svg xmlns="http://www.w3.org/2000/svg"'));
        expect(lastClipboardText, contains('+48 777 888 999'));
        expect(find.textContaining('Skopiowano arkusz HTML/SVG A4'), findsOneWidget);
      },
    );
  });
}
