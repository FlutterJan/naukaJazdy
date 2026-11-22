import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_sales_proposal_generator_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskSalesProposalGeneratorService (Unit)', () {
    test('normalizes school names with Polish diacritics to valid schoolId', () {
      final String id1 = OskSalesProposalGeneratorService.normalizeSchoolId(
        'OSK Auto-Szkoła Marek Wiśniewski',
      );
      expect(id1, startsWith('AUTOSZKOLA'));
      expect(id1.length, inInclusiveRange(2, 12));
      expect(RegExp(r'^[A-Z0-9]+$').hasMatch(id1), isTrue);

      final String id2 =
          OskSalesProposalGeneratorService.normalizeSchoolId('Łódź');
      expect(id2, 'LODZ');
    });

    test(
        'generates 10 unique, cryptographically valid B90 PRO codes and savings',
        () {
      final OskSalesProposalBundle bundle =
          OskSalesProposalGeneratorService.generateBundle(
        schoolName: 'OSK Auto-Szkoła Marek Wiśniewski',
        city: 'Wrocław',
        monthlyStudents: 40,
        salt: 123456,
        now: DateTime(2026, 5, 10),
      );

      expect(bundle.starterVouchers.length, 10);
      expect(bundle.codes.toSet().length, 10);

      for (final String code in bundle.codes) {
        expect(code, contains('-B90-'));
        final OskVoucherValidationResult verification =
            OskVoucherService.instance.validateCodeOffline(code);
        expect(
          verification.status,
          OskVoucherValidationStatus.valid,
          reason: 'Kod $code powinien przejść weryfikację kryptograficzną',
        );
        expect(verification.payload?.licenseCategory, LicenseCategory.b);
        expect(verification.payload?.durationDays, 90);
      }

      // 40 * 12 * 25 = 12 000 zł vs 149 * 12 = 1 788 zł => 10 212 zł oszczędności
      expect(bundle.savingsVsTraditional.competitorAnnualCostPln, 12000);
      expect(bundle.savingsVsTraditional.ourAnnualCostPln, 1788);
      expect(bundle.savingsVsTraditional.annualSavingsPln, 10212);
    });

    test('builds 2-page printable A4 HTML with headline and 10 QR SVGs', () {
      final OskSalesProposalBundle bundle =
          OskSalesProposalGeneratorService.generateBundle(
        schoolName: 'OSK Lider',
        city: 'Gdańsk',
        monthlyStudents: 50,
        salt: 999,
      );

      final String html =
          OskSalesProposalGeneratorService.buildPrintable2PageA4Html(bundle);

      expect(html, contains('Dedykowana propozycja wdrożenia'));
      expect(html, contains('OSK Lider (Gdańsk)'));
      expect(html, contains('STRONA 1/2'));
      expect(html, contains('STRONA 2/2'));
      expect(RegExp(r'<svg\b').allMatches(html).length, 10);
      for (final String code in bundle.codes) {
        expect(html, contains(code));
      }
    });
  });

  group('OskSalesProposalGeneratorScreen (Widget)', () {
    Widget buildTestApp() {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OskSalesProposalGeneratorScreen(),
      );
    }

    testWidgets(
        'updates Page 1 proposal and renders 10 starter QR cards on Page 2',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('proposal_school_name_input')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('proposal_city_input')), findsOneWidget);
      expect(find.byKey(const Key('proposal_students_input')), findsOneWidget);
      expect(find.byKey(const Key('proposal_page_1_card')), findsOneWidget);
      expect(
        find.textContaining('OSK Auto-Szkoła Marek Wiśniewski (Wrocław)'),
        findsWidgets,
      );

      // Zmień 3 dane wejściowe i wygeneruj ponownie
      await tester.enterText(
        find.byKey(const Key('proposal_school_name_input')),
        'OSK Turbo Jazda',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_city_input')),
        'Kraków',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_students_input')),
        '60',
      );
      await tester.tap(find.byKey(const Key('proposal_generate_button')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('OSK Turbo Jazda (Kraków)'),
        findsWidgets,
      );
      // 60 * 12 * 25 = 18 000 - 1 788 = 16 212 zł
      expect(find.textContaining('16 212'), findsOneWidget);

      // Przełącz na Stronę 2: Arkusz 10 Kart QR (8+2)
      await tester.tap(find.text('Strona 2: 10 Kart QR (8+2)'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('proposal_page_2_card')), findsOneWidget);
      for (int i = 0; i < 10; i++) {
        expect(
          find.byKey(Key('proposal_starter_card_$i')),
          findsOneWidget,
        );
      }
    });

    testWidgets('copies 10 PRO codes and 2-page HTML to clipboard',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? clipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            final Map<Object?, Object?> args =
                call.arguments as Map<Object?, Object?>;
            clipboardText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('proposal_copy_codes_button')));
      await tester.pumpAndSettle();
      expect(clipboardText, isNotNull);
      expect(clipboardText!.split('\n').length, 10);

      await tester.tap(find.byKey(const Key('proposal_copy_html_button')));
      await tester.pumpAndSettle();
      expect(clipboardText, contains('<!DOCTYPE html>'));
      expect(clipboardText, contains('STRONA 2/2'));
    });
  });
}
