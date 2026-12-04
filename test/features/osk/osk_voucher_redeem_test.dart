import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCloudAdapter implements OskVoucherCloudAdapter {
  bool shouldThrow = false;
  bool shouldRejectAlreadyUsedOnVerify = false;
  bool shouldRejectOnRegister = false;
  bool wasRedemptionRegistered = false;
  String? registeredStudentName;

  @override
  Future<OskVoucherValidationResult?> verifyVoucherOnline(
    String normalizedCode,
  ) async {
    if (shouldThrow) {
      throw Exception('Brak połączenia z internetem');
    }
    if (shouldRejectAlreadyUsedOnVerify) {
      return const OskVoucherValidationResult(
        status: OskVoucherValidationStatus.alreadyRedeemed,
        errorMessagePl: 'already-used: Ten kod został już użyty w chmurze.',
        verifiedOnline: true,
      );
    }
    return null;
  }

  @override
  Future<bool> registerRedemption({
    required OskVoucherPayload payload,
    required String studentFullName,
    String? pkkNumber,
    required DateTime redeemedAt,
  }) async {
    if (shouldThrow) {
      throw Exception('Offline');
    }
    if (shouldRejectOnRegister) {
      return false;
    }
    wasRedemptionRegistered = true;
    registeredStudentName = studentFullName;
    return true;
  }

  @override
  Future<OskIssueVoucherBatchResult> issueVoucherBatch({
    required String schoolId,
    required int count,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
    int expiresInDays = 365,
    String? batchLabel,
  }) async {
    return const LocalOfflineOskVoucherCloudAdapter().issueVoucherBatch(
      schoolId: schoolId,
      count: count,
      category: category,
      durationDays: durationDays,
      expiresInDays: expiresInDays,
      batchLabel: batchLabel,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    OskVoucherService.instance.configure(
      prefs: prefs,
      cloudAdapter: const LocalOfflineOskVoucherCloudAdapter(),
      clock: () => DateTime(2026, 6, 15, 12, 0),
    );
    SubscriptionService.instance.configure(
      prefs: prefs,
      clock: () => DateTime(2026, 6, 15, 12, 0),
    );
    await OskCourseRepository.instance.ensureInitialized(prefs: prefs);
    await OskCourseRepository.instance.resetProgress();
  });

  group('OskVoucherService — generowanie, walidacja i aktywacja', () {
    test('generuje i dekoduje pełny kod OSK z poprawną sumą kontrolną HMAC', () {
      final String code = OskVoucherService.generateVoucherCode(
        schoolId: 'AUTOSTART',
        category: LicenseCategory.c,
        durationDays: 180,
      );

      expect(code, startsWith('OSK-AUTOSTART-C180-'));

      final OskVoucherValidationResult result =
          OskVoucherService.instance.validateCodeOffline(code.toLowerCase());
      expect(result.isValid, isTrue);
      expect(result.status, OskVoucherValidationStatus.valid);
      expect(result.payload?.schoolId, 'AUTOSTART');
      expect(result.payload?.schoolName, 'OSK Auto-Start');
      expect(result.payload?.licenseCategory, LicenseCategory.c);
      expect(result.payload?.durationDays, 180);
      expect(
        result.payload?.unlockedFeatures,
        containsAll(OskVoucherFeature.values),
      );
    });

    test('generuje i waliduje krótki kod OSK-2026-XXXX oraz odrzuca wygasłe lata', () {
      final String valid2026 = OskVoucherService.generateShortVoucherCode(
        year: 2026,
        category: LicenseCategory.a,
        durationDays: 90,
      );
      expect(valid2026, startsWith('OSK-2026-'));

      final OskVoucherValidationResult validRes =
          OskVoucherService.instance.validateCodeOffline(valid2026);
      expect(validRes.isValid, isTrue);
      expect(validRes.payload?.licenseCategory, LicenseCategory.a);
      expect(validRes.payload?.durationDays, 90);

      final String expired2024 = OskVoucherService.generateShortVoucherCode(
        year: 2024,
        category: LicenseCategory.b,
        durationDays: 90,
      );
      final OskVoucherValidationResult expiredRes =
          OskVoucherService.instance.validateCodeOffline(expired2024);
      expect(expiredRes.isValid, isFalse);
      expect(expiredRes.status, OskVoucherValidationStatus.expired);
    });

    test('odrzuca błędny format i zmodyfikowaną sumę kontrolną', () {
      final OskVoucherValidationResult badFormat =
          OskVoucherService.instance.validateCodeOffline('LOSOWY-KOD-123');
      expect(badFormat.isValid, isFalse);
      expect(badFormat.status, OskVoucherValidationStatus.invalidFormat);

      final String valid = OskVoucherService.generateVoucherCode(
        schoolId: 'EXPERT',
        category: LicenseCategory.b,
        durationDays: 90,
      );
      final String lastChar = valid[valid.length - 1];
      final String replacement = lastChar == 'Z' ? 'A' : 'Z';
      final String tampered = '${valid.substring(0, valid.length - 1)}$replacement';

      final OskVoucherValidationResult badChecksum =
          OskVoucherService.instance.validateCodeOffline(tampered);
      expect(badChecksum.isValid, isFalse);
      expect(badChecksum.status, OskVoucherValidationStatus.invalidChecksum);
    });

    test('aktywacja kodu odblokowuje PRO, przełącza kategorię i blokuje duplikat', () async {
      final _FakeCloudAdapter cloud = _FakeCloudAdapter();
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      OskVoucherService.instance.configure(
        prefs: prefs,
        cloudAdapter: cloud,
        clock: () => DateTime(2026, 6, 15, 12, 0),
      );

      final String code = OskVoucherService.generateVoucherCode(
        schoolId: 'MOTOPL',
        category: LicenseCategory.a,
        durationDays: 365,
      );

      final OskVoucherRedemptionResult invalidPkk =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: code,
        studentFullName: 'Jan Kowalski',
        pkkNumber: '12345',
      );
      expect(invalidPkk.success, isFalse);

      final OskVoucherRedemptionResult redeemed =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: code,
        studentFullName: 'Jan Kowalski',
        pkkNumber: '12345678901234567890',
        subscriptionService: SubscriptionService.instance,
        courseRepository: OskCourseRepository.instance,
      );

      expect(redeemed.success, isTrue);
      expect(SubscriptionService.instance.state.isProUser, isTrue);
      expect(cloud.wasRedemptionRegistered, isTrue);
      expect(cloud.registeredStudentName, 'Jan Kowalski');
      expect(
        OskCourseRepository.instance.progress.studentFullName,
        'Jan Kowalski',
      );
      expect(
        OskCourseRepository.instance.progress.pkkNumber,
        '12345678901234567890',
      );
      expect(
        OskCourseRepository.instance.progress.oskSchoolName,
        'OSK Moto-PL',
      );
      expect(prefs.getInt('license_category'), LicenseCategory.a.index);

      // Ponowna próba użycia tego samego kodu zostaje odrzucona.
      final OskVoucherRedemptionResult duplicate =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: code,
        studentFullName: 'Jan Kowalski',
      );
      expect(duplicate.success, isFalse);
      expect(
        duplicate.validation.status,
        OskVoucherValidationStatus.alreadyRedeemed,
      );
    });
  });

  group('OskVoucherRedeemSheet — testy widżetowe', () {
    testWidgets(
      'formatuje kod, wyświetla podgląd szkoły i odblokowuje PRO po aktywacji',
      (WidgetTester tester) async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final String code = OskVoucherService.generateVoucherCode(
          schoolId: 'AUTOSTART',
          category: LicenseCategory.d,
          durationDays: 180,
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: Center(
                  child: SingleChildScrollView(
                    child: OskVoucherRedeemSheet(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_voucher_redeem_sheet')),
          findsOneWidget,
        );

        // Wpisujemy kod małymi literami — formatter zamienia na wielkie.
        await tester.enterText(
          find.byKey(const Key('osk_voucher_code_field')),
          code.toLowerCase(),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_voucher_preview_banner')),
          findsOneWidget,
        );
        expect(find.text('OSK Auto-Start'), findsOneWidget);
        expect(find.textContaining('Kat. D • 180 dni PRO'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('osk_voucher_name_field')),
          'Anna Nowak',
        );
        await tester.enterText(
          find.byKey(const Key('osk_voucher_pkk_field')),
          '09876543210987654321',
        );

        await tester.ensureVisible(
          find.byKey(const Key('osk_voucher_submit_button')),
        );
        await tester.tap(find.byKey(const Key('osk_voucher_submit_button')));
        await tester.pumpAndSettle();

        // Ekran powitalny z logotypem szkoły, odblokowanym PRO i kategorią D.
        expect(
          find.byKey(const Key('osk_voucher_school_logo')),
          findsOneWidget,
        );
        expect(find.text('Witaj w OSK Auto-Start!'), findsOneWidget);
        expect(SubscriptionService.instance.state.isProUser, isTrue);
        expect(
          container.read(appSettingsProvider).licenseCategory,
          LicenseCategory.d,
        );
      },
    );
  });

  group('OskVoucherCloudAdapter — mock already-used, sukces i Cloud Functions', () {
    tearDown(FirebaseBootstrap.resetForTesting);

    test('wstrzyknięty mock OskVoucherCloudAdapter zwraca already-used i blokuje PRO', () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final _FakeCloudAdapter mockCloud = _FakeCloudAdapter()
        ..shouldRejectAlreadyUsedOnVerify = true;
      OskVoucherService.instance.configure(
        prefs: prefs,
        cloudAdapter: mockCloud,
        clock: () => DateTime(2026, 6, 15, 12, 0),
      );

      final String code = OskVoucherService.generateVoucherCode(
        schoolId: 'AUTOSTART',
        category: LicenseCategory.b,
        durationDays: 90,
      );

      final OskVoucherRedemptionResult verifyRejected =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: code,
        studentFullName: 'Jan Kowalski',
        subscriptionService: SubscriptionService.instance,
        courseRepository: OskCourseRepository.instance,
      );

      expect(verifyRejected.success, isFalse);
      expect(
        verifyRejected.validation.status,
        OskVoucherValidationStatus.alreadyRedeemed,
      );
      expect(verifyRejected.errorMessagePl, contains('already-used'));
      expect(SubscriptionService.instance.state.isProUser, isFalse);

      // Przypadek odrzucenia na etapie registerRedemption również blokuje PRO.
      mockCloud
        ..shouldRejectAlreadyUsedOnVerify = false
        ..shouldRejectOnRegister = true;

      final OskVoucherRedemptionResult registerRejected =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: code,
        studentFullName: 'Jan Kowalski',
        subscriptionService: SubscriptionService.instance,
        courseRepository: OskCourseRepository.instance,
      );
      expect(registerRejected.success, isFalse);
      expect(
        registerRejected.validation.status,
        OskVoucherValidationStatus.alreadyRedeemed,
      );
      expect(SubscriptionService.instance.state.isProUser, isFalse);

      // Sukces po stronie adaptera odblokowuje PRO i zapisuje aktywację.
      mockCloud.shouldRejectOnRegister = false;
      final OskVoucherRedemptionResult accepted =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: code,
        studentFullName: 'Jan Kowalski',
        subscriptionService: SubscriptionService.instance,
        courseRepository: OskCourseRepository.instance,
      );
      expect(accepted.success, isTrue);
      expect(mockCloud.wasRedemptionRegistered, isTrue);
      expect(SubscriptionService.instance.state.isProUser, isTrue);
    });

    test('FirebaseFunctionsOskVoucherCloudAdapter obsługuje sukces i mapowanie błędów', () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      FirebaseBootstrap.setAvailabilityOverrideForTesting(true);

      final FirebaseFunctionsOskVoucherCloudAdapter adapter =
          FirebaseFunctionsOskVoucherCloudAdapter(
        callOverride: (String fn, Map<String, dynamic> params) async {
          expect(fn, 'redeemOskVoucher');
          expect(params['code'], 'OSK-EXPERT-A180-SRV99');
          return <String, dynamic>{
            'schoolId': 'EXPERT',
            'schoolName': 'OSK Expert Kraków',
            'licenseCategory': 'A',
            'durationDays': 180,
            'expiresAtIso': '2026-12-12T12:00:00.000Z',
          };
        },
      );

      OskVoucherService.instance.configure(
        prefs: prefs,
        cloudAdapter: adapter,
        clock: () => DateTime(2026, 6, 15, 12, 0),
      );

      final OskVoucherRedemptionResult result =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: 'OSK-EXPERT-A180-SRV99',
        studentFullName: 'Anna Nowak',
        subscriptionService: SubscriptionService.instance,
        courseRepository: OskCourseRepository.instance,
      );

      expect(result.success, isTrue);
      expect(result.record?.payload.schoolName, 'OSK Expert Kraków');
      expect(result.record?.payload.licenseCategory, LicenseCategory.a);
      expect(SubscriptionService.instance.state.isProUser, isTrue);

      // Weryfikacja mapowania błędów Cloud Functions
      expect(
        FirebaseFunctionsOskVoucherCloudAdapter.mapFirebaseFunctionsError(
          'already-exists',
        ).status,
        OskVoucherValidationStatus.alreadyRedeemed,
      );
      expect(
        FirebaseFunctionsOskVoucherCloudAdapter.mapFirebaseFunctionsError(
          'not-found',
        ).status,
        OskVoucherValidationStatus.notFound,
      );
      expect(
        FirebaseFunctionsOskVoucherCloudAdapter.mapFirebaseFunctionsError(
          'failed-precondition',
        ).status,
        OskVoucherValidationStatus.expired,
      );
      expect(
        FirebaseFunctionsOskVoucherCloudAdapter.mapFirebaseFunctionsError(
          'unauthenticated',
        ).status,
        OskVoucherValidationStatus.unauthenticated,
      );

      // Brak Firebase zwraca kontrolowany wynik błędu bez nieobsłużonego wyjątku.
      FirebaseBootstrap.setAvailabilityOverrideForTesting(false);
      final FirebaseFunctionsOskVoucherCloudAdapter offlineAdapter =
          FirebaseFunctionsOskVoucherCloudAdapter();
      OskVoucherService.instance.configure(
        prefs: prefs,
        cloudAdapter: offlineAdapter,
      );
      final OskVoucherRedemptionResult offlineRes =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: 'OSK-EXPERT-B90-OFFLINE1',
        studentFullName: 'Anna Nowak',
      );
      expect(offlineRes.success, isFalse);
      expect(
        offlineRes.validation.status,
        OskVoucherValidationStatus.networkError,
      );
    });

    test(
        'domyślna ścieżka produkcyjna bez adaptera testowego NIE używa LocalDemo i wymaga Firebase, a issueVoucherBatch woła Cloud Function',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      FirebaseBootstrap.setAvailabilityOverrideForTesting(false);
      OskVoucherService.instance.configure(prefs: prefs);
      OskVoucherService.instance.resetCloudAdapterForTesting();

      final String code = OskVoucherService.generateVoucherCode(
        schoolId: 'AUTOSTART',
        category: LicenseCategory.b,
        durationDays: 90,
      );

      final OskVoucherRedemptionResult noFirebaseResult =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: code,
        studentFullName: 'Jan Kowalski',
        subscriptionService: SubscriptionService.instance,
        courseRepository: OskCourseRepository.instance,
      );
      expect(noFirebaseResult.success, isFalse);
      expect(
        noFirebaseResult.validation.status,
        OskVoucherValidationStatus.networkError,
      );
      expect(
        OskVoucherService.resolveSchoolMetadata('2026').schoolName,
        isNot('OSK Partner 2026'),
      );

      // Sprawdź issueVoucherBatch przez FirebaseFunctionsOskVoucherCloudAdapter
      FirebaseBootstrap.setAvailabilityOverrideForTesting(true);
      final FirebaseFunctionsOskVoucherCloudAdapter batchAdapter =
          FirebaseFunctionsOskVoucherCloudAdapter(
        callOverride: (String fn, Map<String, dynamic> params) async {
          expect(fn, 'issueOskVoucherBatch');
          expect(params['schoolId'], 'school_abc');
          expect(params['count'], 2);
          expect(params['licenseCategory'], 'B');
          expect(params['durationDays'], 90);
          return <String, dynamic>{
            'schoolId': 'school_abc',
            'batchId': 'batch_1',
            'count': 2,
            'remainingAvailableVouchers': 8,
            'codes': <Map<String, dynamic>>[
              <String, dynamic>{
                'voucherId': 'v1',
                'code': 'DEMO-AAAA-BBBB-CCCC',
                'licenseCategory': 'B',
                'durationDays': 90,
                'expiresAtIso': '2027-06-15T12:00:00.000Z',
              },
              <String, dynamic>{
                'voucherId': 'v2',
                'code': 'DEMO-DDDD-EEEE-FFFF',
                'licenseCategory': 'B',
                'durationDays': 90,
                'expiresAtIso': '2027-06-15T12:00:00.000Z',
              },
            ],
          };
        },
      );
      OskVoucherService.instance.configure(
        prefs: prefs,
        cloudAdapter: batchAdapter,
      );
      final OskIssueVoucherBatchResult issued =
          await OskVoucherService.instance.issueVoucherBatch(
        schoolId: 'school_abc',
        count: 2,
      );
      expect(issued.batchId, 'batch_1');
      expect(issued.remainingAvailableVouchers, 8);
      expect(issued.codes.length, 2);
      expect(issued.codes.first.code, 'DEMO-AAAA-BBBB-CCCC');
    });
  });
}
