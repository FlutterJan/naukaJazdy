import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_b2b_order_checkout_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_b2b_order_and_invoicing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeB2bCloudGateway implements OskB2bOrderCloudGateway {
  Map<String, dynamic>? lastOrderParams;
  OskB2bCloudOrderResponse nextOrderResponse;
  List<OskAdminVoucherRecord> nextStarterVouchers;

  _FakeB2bCloudGateway({
    required this.nextOrderResponse,
    this.nextStarterVouchers = const <OskAdminVoucherRecord>[],
  });

  @override
  Future<OskB2bCloudOrderResponse> createB2bOrder(
    Map<String, dynamic> params,
  ) async {
    lastOrderParams = params;
    return nextOrderResponse;
  }

  @override
  Future<List<OskAdminVoucherRecord>> issueStarterVouchers({
    required String schoolId,
    required int count,
    required LicenseCategory category,
    required int durationDays,
    required String groupName,
  }) async =>
      nextStarterVouchers;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PlatformLegalConfigService.instance.resetForTesting();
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

    testWidgets(
      'dla płatnego planu z BLIK na telefon wywołuje createB2bOrder i pokazuje instrukcję IBAN/BLIK + tytuł przelewu',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskSchoolBrandingRegistry registry =
            OskSchoolBrandingRegistry.detached();
        const PlatformLegalEntityConfig legal = PlatformLegalEntityConfig(
          publisherName: 'Jan Kowalski – Edukacja Drogowa',
          legalForm: 'Działalność nierejestrowana',
          nip: 'brak (działalność nierejestrowana)',
          address: 'ul. Długa 10, 80-831 Gdańsk',
          iban: 'PL61109010140000071219812874',
          blikPhone: '+48 700 800 900',
          supportEmail: 'pomoc@edukacja-test.pl',
          rodoEmail: 'rodo@edukacja-test.pl',
        );
        final _FakeB2bCloudGateway gateway = _FakeB2bCloudGateway(
          nextOrderResponse: const OskB2bCloudOrderResponse(
            orderId: 'ORD-B2B-991',
            status: 'pending_transfer',
            schoolId: null,
            planId: 'starter',
            vouchersQuantity: 30,
            amountNetGrosze: 29700,
            amountGrossGrosze: 29700,
            paymentMethod: 'blik_phone',
            paymentReference: 'OSK-202612-ORDB2B-0828',
            iban: 'PL61109010140000071219812874',
            blikPhone: '+48 700 800 900',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: OskB2bOrderCheckoutScreen(
                initialPlan: OskB2bPlanType.pack30,
                brandingRegistry: registry,
                prefsOverride: prefs,
                cloudGateway: gateway,
                legalConfigOverride: legal,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('b2b_checkout_school_name')),
          'OSK Fala Gdańsk',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_nip')),
          '526-104-08-28',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_registry_number')),
          '00881234P',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_address')),
          'al. Grunwaldzka 50, 80-241 Gdańsk',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_email')),
          'biuro@oskfala.pl',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_checkout_phone')),
          '+48 601 202 303',
        );

        await tester.ensureVisible(find.byKey(const Key('b2b_consent_terms')));
        await tester.tap(find.byKey(const Key('b2b_consent_terms')));
        await tester.tap(find.byKey(const Key('b2b_consent_rodo')));

        await tester.ensureVisible(
          find.byKey(const Key('b2b_payment_method_selector')),
        );
        await tester.tap(find.text('BLIK na telefon'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('b2b_checkout_submit_button')),
        );
        await tester.tap(find.byKey(const Key('b2b_checkout_submit_button')));
        await tester.pumpAndSettle();

        expect(gateway.lastOrderParams?['paymentMethod'], 'blik_phone');
        expect(gateway.lastOrderParams?['planId'], 'starter');
        expect(
          find.byKey(const Key('b2b_manual_payment_instructions_card')),
          findsOneWidget,
        );
        expect(
          find.textContaining('PL61109010140000071219812874'),
          findsOneWidget,
        );
        expect(find.textContaining('+48 700 800 900'), findsOneWidget);
        expect(
          find.textContaining('OSK-202612-ORDB2B-0828'),
          findsOneWidget,
        );
      },
    );
  });

  group('PlatformLegalConfigService & Cloud createB2bOrder – Zero-Demo', () {
    test('ładuje dane z fetchOverride i zapisuje cache offline w SharedPreferences',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final PlatformLegalConfigService service =
          PlatformLegalConfigService.instance;

      final PlatformLegalEntityConfig loaded = await service.load(
        prefs: prefs,
        fetchOverride: () async => <String, dynamic>{
          'publisherName': 'Prawdziwy Wydawca Testowy',
          'legalForm': 'Działalność nierejestrowana',
          'nip': 'brak (działalność nierejestrowana)',
          'address': 'ul. Polna 12, 00-001 Warszawa',
          'iban': 'PL11222233334444555566667777',
          'blikPhone': '+48 512 345 678',
          'supportEmail': 'kontakt@wydawca-test.pl',
          'rodoEmail': 'rodo@wydawca-test.pl',
          'vatExemptionNote': 'Zwolnienie z VAT art. 113 ust. 1',
        },
      );

      expect(loaded.isConfigured, isTrue);
      expect(loaded.publisherName, 'Prawdziwy Wydawca Testowy');
      expect(loaded.iban, 'PL11222233334444555566667777');
      expect(loaded.blikPhone, '+48 512 345 678');

      service.resetForTesting();
      await service.load(prefs: prefs);
      expect(service.current.publisherName, 'Prawdziwy Wydawca Testowy');
      expect(service.current.iban, 'PL11222233334444555566667777');
    });

    test('createB2bOrder dla planu płatnego nie używa fikcyjnej Sp. z o.o. i dodaje instrukcję IBAN/BLIK',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskSchoolBrandingRegistry registry =
          OskSchoolBrandingRegistry.detached();
      const PlatformLegalEntityConfig legal = PlatformLegalEntityConfig(
        publisherName: 'Jan Nowak Edukacja',
        nip: 'brak',
        address: 'ul. Kwiatowa 5, 30-001 Kraków',
        iban: 'PL00111122223333444455556666',
        blikPhone: '+48 600 100 200',
        supportEmail: 'support@nowak-edu.pl',
        rodoEmail: 'rodo@nowak-edu.pl',
      );
      final _FakeB2bCloudGateway gateway = _FakeB2bCloudGateway(
        nextOrderResponse: const OskB2bCloudOrderResponse(
          orderId: 'CLOUD-ORDER-123',
          status: 'pending_transfer',
          planId: 'starter',
          vouchersQuantity: 30,
          amountNetGrosze: 29700,
          amountGrossGrosze: 29700,
          paymentMethod: 'bank_transfer',
          paymentReference: 'OSK-202612-CLOUD1-3218',
          iban: 'PL00111122223333444455556666',
          blikPhone: '+48 600 100 200',
        ),
      );

      const OskB2bOrderRequest request = OskB2bOrderRequest(
        schoolName: 'OSK Test Kraków',
        nip: '1234563218',
        address: 'ul. Karmelicka 1, 31-128 Kraków',
        oskRegistryNumber: '00991122P',
        email: 'biuro@osktest.pl',
        phone: '+48 501 502 503',
        planType: OskB2bPlanType.pack30,
        acceptedB2bTerms: true,
        acceptedRodoDpa: true,
        paymentMethod: OskB2bPaymentMethod.bankTransfer,
      );

      final OskB2bOrderResult result =
          await OskB2bOrderAndInvoicingService.submitOrder(
        request,
        now: DateTime(2026, 12, 4, 18, 0),
        brandingRegistry: registry,
        prefs: prefs,
        legalConfig: legal,
        cloudGateway: gateway,
      );

      expect(result.orderId, 'CLOUD-ORDER-123');
      expect(result.isPendingTransfer, isTrue);
      expect(result.generatedVouchers, isEmpty);
      expect(result.invoiceDocument.sellerName, 'Jan Nowak Edukacja');
      expect(
        result.invoiceDocument.printableHtml,
        contains('PL00111122223333444455556666'),
      );
      expect(result.invoiceDocument.printableHtml, contains('+48 600 100 200'));
      expect(
        result.invoiceDocument.printableHtml,
        contains('OSK-202612-CLOUD1-3218'),
      );
      expect(result.invoiceDocument.printableHtml, isNot(contains('525-299-10-42')));
      expect(
        result.invoiceDocument.printableHtml,
        isNot(contains('Marszałkowska 84/92')),
      );
      expect(
        result.rodoDpaDocument.plainText,
        contains('Jan Nowak Edukacja'),
      );
    });

    test('createB2bOrder dla starterTrial10 (status paid) pobiera realne vouchery z serwera',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskSchoolBrandingRegistry registry =
          OskSchoolBrandingRegistry.detached();
      final _FakeB2bCloudGateway gateway = _FakeB2bCloudGateway(
        nextOrderResponse: const OskB2bCloudOrderResponse(
          orderId: 'CLOUD-TRIAL-1',
          status: 'paid',
          schoolId: 'school_abc_1',
          planId: 'starter_trial_10',
          vouchersQuantity: 1,
          amountNetGrosze: 0,
          amountGrossGrosze: 0,
          paymentMethod: 'free_trial',
          paymentReference: 'OSK-202612-CLOUDT-3218',
        ),
        nextStarterVouchers: <OskAdminVoucherRecord>[
          OskAdminVoucherRecord(
            code: 'OSK-SRV1-B90-ABCD',
            category: 'B',
            durationDays: 90,
            groupName: 'Pakiet Startowy (10 kodów)',
            status: OskAdminVoucherStatus.free,
            createdAt: DateTime(2026, 12, 4),
          ),
        ],
      );

      const OskB2bOrderRequest request = OskB2bOrderRequest(
        schoolName: 'OSK Start Kraków',
        nip: '1234563218',
        address: 'ul. Karmelicka 1, 31-128 Kraków',
        oskRegistryNumber: '00991122P',
        email: 'biuro@oskstart.pl',
        phone: '+48 501 502 503',
        planType: OskB2bPlanType.starterTrial10,
        acceptedB2bTerms: true,
        acceptedRodoDpa: true,
      );

      final OskB2bOrderResult result =
          await OskB2bOrderAndInvoicingService.submitOrder(
        request,
        now: DateTime(2026, 12, 4, 18, 0),
        brandingRegistry: registry,
        prefs: prefs,
        cloudGateway: gateway,
      );

      expect(result.isPaid, isTrue);
      expect(result.schoolBranding.schoolId, 'school_abc_1');
      expect(result.generatedVouchers.single.code, 'OSK-SRV1-B90-ABCD');
    });
  });
}
