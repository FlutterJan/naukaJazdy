import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_b2b_order_checkout_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_b2b_order_and_invoicing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('OskB2bOrderAndInvoicingService – walidacja NIP', () {
    test('akceptuje poprawne polskie numery NIP z myślnikami i prefiksem PL', () {
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('5261040828'),
        isTrue,
      );
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('526-104-08-28'),
        isTrue,
      );
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('PL 526 104 08 28'),
        isTrue,
      );
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('1234563218'),
        isTrue,
      );
    });

    test('odrzuca błędną sumę kontrolną, zera, złą długość oraz sum%11==10', () {
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('5261040829'),
        isFalse,
      );
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('0000000000'),
        isFalse,
      );
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('123456789'),
        isFalse,
      );
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('526104082A'),
        isFalse,
      );
      // 1*6+2*5+3*7+4*2+5*3+6*4+7*5+8*6+9*7 = 230, 230 % 11 == 10 (niedozwolone)
      expect(
        OskB2bOrderAndInvoicingService.isValidPolishNip('1234567890'),
        isFalse,
      );
    });
  });

  group('OskB2bOrderAndInvoicingService – zamówienia, dokumenty i 10 kodów', () {
    test(
      'Pakiet Startowy generuje 10 prawdziwych kodów OSK, branding, rachunek 0 zł i umowę RODO',
      () async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskSchoolBrandingRegistry registry =
            OskSchoolBrandingRegistry.detached();

        const OskB2bOrderRequest request = OskB2bOrderRequest(
          schoolName: 'OSK Szybka Jazda',
          nip: '526-104-08-28',
          address: 'ul. Piłsudskiego 74, 50-020 Wrocław',
          oskRegistryNumber: '00421464P',
          email: 'biuro@szybkajazda.pl',
          phone: '+48 500 600 700',
          planType: OskB2bPlanType.starterTrial10,
          acceptedB2bTerms: true,
          acceptedRodoDpa: true,
        );

        final OskB2bOrderResult result =
            await OskB2bOrderAndInvoicingService.submitOrder(
          request,
          now: DateTime(2026, 11, 22, 14, 30),
          brandingRegistry: registry,
          prefs: prefs,
        );

        // 1. Konfiguracja brandingu
        expect(result.schoolBranding.schoolName, 'OSK Szybka Jazda');
        expect(result.schoolBranding.oskRegistryNumber, '00421464P');
        expect(
          registry.resolveBranding(schoolId: result.schoolBranding.schoolId),
          isNotNull,
        );

        // 2. 10 prawdziwych kodów OSK-... przechodzących walidację HMAC
        expect(result.generatedVouchers.length, 10);
        final Set<String> uniqueCodes =
            result.generatedVouchers.map((OskAdminVoucherRecord r) => r.code).toSet();
        expect(uniqueCodes.length, 10);
        for (final OskAdminVoucherRecord v in result.generatedVouchers) {
          expect(v.code, startsWith('OSK-'));
          expect(v.durationDays, 90);
          final OskVoucherValidationResult validation =
              OskVoucherService.instance.validateCodeOffline(v.code);
          expect(validation.isValid, isTrue);
        }

        // 3. Arkusz A4 do wydruku w biurze (10 kart = 2 strony A4)
        expect(result.voucherPrintSheetHtml, contains('<svg'));
        expect(result.voucherPrintSheetHtml, contains('Strona 2 / 2'));

        // 4. Dokument rozliczeniowy 0,00 zł
        expect(result.invoiceDocument.isPaidZeroOrder, isTrue);
        expect(result.invoiceDocument.formattedGross, '0,00 zł');
        expect(result.invoiceDocument.buyerNip, '526-104-08-28');
        expect(result.invoiceDocument.printableHtml, contains('00421464P'));

        // 5. Umowa RODO art. 28 z podpisem SHA-256
        expect(result.rodoDpaDocument.signatureSha256.length, 64);
        expect(result.rodoDpaDocument.plainText, contains('RODO ART. 28'));
        expect(
          result.rodoDpaDocument.plainText,
          contains('OSK Szybka Jazda'),
        );
        expect(result.rodoDpaDocument.plainText, contains('numer PKK'));
      },
    );

    test('Pakiet 30 Kodów generuje Fakturę Proforma 297,00 zł brutto i 30 kodów', () async {
      final OskSchoolBrandingRegistry registry =
          OskSchoolBrandingRegistry.detached();
      const OskB2bOrderRequest request = OskB2bOrderRequest(
        schoolName: 'OSK Progres Kraków',
        nip: '1234563218',
        address: 'al. Pokoju 12, 31-548 Kraków',
        oskRegistryNumber: '00181261P',
        email: 'kontakt@oskprogres.pl',
        phone: '123456789',
        planType: OskB2bPlanType.pack30,
        acceptedB2bTerms: true,
        acceptedRodoDpa: true,
      );

      final OskB2bOrderResult result =
          await OskB2bOrderAndInvoicingService.submitOrder(
        request,
        now: DateTime(2026, 11, 22, 15, 0),
        brandingRegistry: registry,
      );

      expect(result.generatedVouchers.length, 30);
      expect(result.invoiceDocument.isPaidZeroOrder, isFalse);
      expect(result.invoiceDocument.documentNumber, startsWith('PRO-OSK/'));
      expect(result.invoiceDocument.formattedGross, '297,00 zł');
      expect(
        result.invoiceDocument.netAmountGrosze +
            result.invoiceDocument.vatAmountGrosze,
        29700,
      );
    });
  });

  group('OskB2bOrderCheckoutScreen – test widżetowy', () {
    testWidgets(
      'waliduje NIP, pokazuje podgląd umowy RODO i po zatwierdzeniu wydaje 10 kodów startowych',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskSchoolBrandingRegistry registry =
            OskSchoolBrandingRegistry.detached();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: OskB2bOrderCheckoutScreen(
                brandingRegistry: registry,
                prefsOverride: prefs,
              ),
            ),
          ),
        );

        // Wpisanie błędnego NIP-u i próba wysłania
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_school_name')),
          'OSK Feniks Warszawa',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_nip')),
          '5261040829',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_registry_number')),
          '00541465P',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_address')),
          'ul. Puławska 145, 02-715 Warszawa',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_email')),
          'biuro@oskfeniks.pl',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_phone')),
          '+48 600 700 800',
        );

        await tester.ensureVisible(
          find.byKey(const Key('b2b_checkout_submit_button')),
        );
        await tester.tap(find.byKey(const Key('b2b_checkout_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Nieprawidłowy NIP (10 cyfr + suma kontrolna).'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('b2b_order_confirmation_view')), findsNothing);

        // Otwarcie podglądu RODO offline i akceptacja w dialogu
        await tester.ensureVisible(
          find.byKey(const Key('b2b_preview_rodo_button')),
        );
        await tester.tap(find.byKey(const Key('b2b_preview_rodo_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('b2b_rodo_preview_dialog')),
          findsOneWidget,
        );
        await tester.tap(find.text('Akceptuję umowę RODO'));
        await tester.pumpAndSettle();

        // Zaznaczenie regulaminu B2B i wpisanie poprawnego NIP-u
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_nip')),
          '526-104-08-28',
        );
        await tester.ensureVisible(find.byKey(const Key('b2b_consent_terms')));
        await tester.tap(find.byKey(const Key('b2b_consent_terms')));
        await tester.pumpAndSettle();

        // Wysłanie zamówienia (Pakiet Startowy 10 kodów)
        await tester.ensureVisible(
          find.byKey(const Key('b2b_checkout_submit_button')),
        );
        await tester.ensureVisible(
          find.byKey(const Key('b2b_checkout_submit_button')),
        );
        await tester.tap(find.byKey(const Key('b2b_checkout_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('b2b_order_confirmation_view')),
          findsOneWidget,
        );
        expect(find.text('Kody OSK (10)'), findsOneWidget);
        expect(
          find.byKey(const Key('b2b_open_a4_print_sheet_button')),
          findsOneWidget,
        );

        // Przełączenie na zakładkę Rachunek i RODO
        await tester.tap(find.byKey(const Key('b2b_result_tab_invoice')));
        await tester.pumpAndSettle();
        expect(find.textContaining('526-104-08-28'), findsWidgets);

        await tester.tap(find.byKey(const Key('b2b_result_tab_rodo')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Podpis elektroniczny SHA-256:'), findsOneWidget);
      },
    );
  });
}
