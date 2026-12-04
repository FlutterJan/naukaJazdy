import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_sales_proposal_generator_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskSalesProposalGeneratorService (Unit)', () {
    test('normalizes school names with Polish diacritics to valid schoolId', () {
      final String id1 = OskSalesProposalGeneratorService.normalizeSchoolId(
        'OSK Auto-Szkoła Przykładowa',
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
        schoolName: 'OSK Kierowca Pro',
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

    test(
        'issueStarterProposalOnline calls createB2bOrder and issueOskVoucherBatch',
        () async {
      final List<String> calledFunctions = <String>[];
      final OskSalesProposalBundle bundle =
          await OskSalesProposalGeneratorService.issueStarterProposalOnline(
        schoolName: 'OSK Start Kraków',
        city: 'Kraków',
        monthlyStudents: 35,
        nip: '1234563218',
        registryNumber: '01231261',
        billingEmail: 'biuro@oskstart.pl',
        callOverride: (String fn, Map<String, dynamic> params) async {
          calledFunctions.add(fn);
          if (fn == 'createB2bOrder') {
            expect(params['planId'], 'starter_trial_10');
            expect(params['nip'], '1234563218');
            return <String, dynamic>{
              'orderId': 'ord_1',
              'status': 'paid',
              'schoolId': 'school_start_krk',
              'vouchersQuantity': 10,
            };
          }
          expect(fn, 'issueOskVoucherBatch');
          expect(params['schoolId'], 'school_start_krk');
          expect(params['count'], 10);
          return <String, dynamic>{
            'schoolId': 'school_start_krk',
            'batchId': 'batch_start_1',
            'count': 10,
            'remainingAvailableVouchers': 0,
            'codes': List<Map<String, dynamic>>.generate(
              10,
              (int i) => <String, dynamic>{
                'voucherId': 'v_$i',
                'code': 'START-AAA$i-BBB$i-CCC$i',
                'licenseCategory': 'B',
                'durationDays': 90,
              },
            ),
          };
        },
      );

      expect(calledFunctions, <String>['createB2bOrder', 'issueOskVoucherBatch']);
      expect(bundle.branding.schoolId, 'school_start_krk');
      expect(bundle.codes.length, 10);
      expect(bundle.codes.first, 'START-AAA0-BBB0-CCC0');
    });
  });

  group('OskSalesProposalGeneratorScreen (Widget)', () {
    Widget buildTestApp({
      Future<Map<String, dynamic>> Function(
        String functionName,
        Map<String, dynamic> parameters,
      )? callOverride,
    }) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: OskSalesProposalGeneratorScreen(callOverride: callOverride),
      );
    }

    testWidgets(
        'starts with empty fields, updates Page 1 proposal and renders 10 starter QR cards on Page 2',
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
      expect(
        find.byKey(const Key('proposal_empty_state_card')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Marek Wiśniewski'),
        findsNothing,
      );

      // Wpisz 3 dane wejściowe i wygeneruj ofertę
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
      await tester.ensureVisible(
        find.byKey(const Key('proposal_generate_button')),
      );
      await tester.tap(find.byKey(const Key('proposal_generate_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('proposal_page_1_card')), findsOneWidget);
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

      await tester.enterText(
        find.byKey(const Key('proposal_school_name_input')),
        'OSK Lider',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_city_input')),
        'Gdańsk',
      );
      await tester.ensureVisible(
        find.byKey(const Key('proposal_generate_button')),
      );
      await tester.tap(find.byKey(const Key('proposal_generate_button')));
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

    testWidgets(
        'issues real starter codes via createB2bOrder and issueOskVoucherBatch when online',
        (WidgetTester tester) async {
      FirebaseBootstrap.setAvailabilityOverrideForTesting(true);
      addTearDown(FirebaseBootstrap.resetForTesting);

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildTestApp(
          callOverride: (String fn, Map<String, dynamic> params) async {
            if (fn == 'createB2bOrder') {
              return <String, dynamic>{
                'orderId': 'ord_ui',
                'status': 'paid',
                'schoolId': 'school_ui_1',
              };
            }
            return <String, dynamic>{
              'schoolId': 'school_ui_1',
              'batchId': 'batch_ui_1',
              'count': 10,
              'remainingAvailableVouchers': 0,
              'codes': List<Map<String, dynamic>>.generate(
                10,
                (int i) => <String, dynamic>{
                  'voucherId': 'vu_$i',
                  'code': 'SRVUI-AA$i-BB$i-CC$i',
                  'licenseCategory': 'B',
                  'durationDays': 90,
                },
              ),
            };
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('proposal_school_name_input')),
        'OSK Chmura',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_city_input')),
        'Poznań',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_nip_input')),
        '1234563218',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_registry_input')),
        '09991234',
      );
      await tester.enterText(
        find.byKey(const Key('proposal_email_input')),
        'biuro@oskchmura.pl',
      );
      await tester.ensureVisible(
        find.byKey(const Key('proposal_generate_button')),
      );
      await tester.tap(find.byKey(const Key('proposal_generate_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('proposal_page_1_card')), findsOneWidget);
      await tester.tap(find.text('Strona 2: 10 Kart QR (8+2)'));
      await tester.pumpAndSettle();
      expect(find.text('SRVUI-AA0-BB0-CC0'), findsOneWidget);
    });
  });
}
