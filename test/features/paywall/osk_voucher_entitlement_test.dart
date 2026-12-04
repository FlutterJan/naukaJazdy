import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockStoreBillingGateway implements SubscriptionBillingGateway {
  SubscriptionEntitlementSnapshot nextSnapshot =
      const SubscriptionEntitlementSnapshot(
    isAuthoritative: true,
    activePlan: null,
  );
  final StreamController<SubscriptionPurchaseResult> _controller =
      StreamController<SubscriptionPurchaseResult>.broadcast();

  @override
  bool get isSimulationMode => false;

  @override
  Stream<SubscriptionPurchaseResult> get purchaseUpdates => _controller.stream;

  @override
  Future<List<SubscriptionProductOffer>> fetchOfferings() async =>
      <SubscriptionProductOffer>[
        for (final PaywallPlan plan in PaywallPlan.values)
          SubscriptionProductOffer.fallbackForPlan(plan),
      ];

  @override
  Future<SubscriptionPurchaseResult> purchase(PaywallPlan plan) async =>
      SubscriptionPurchaseResult(
        status: SubscriptionPurchaseStatus.purchased,
        activePlan: plan,
      );

  @override
  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  }) async =>
      nextSnapshot;

  @override
  Future<SubscriptionRestoreResult> restorePurchases() async =>
      const SubscriptionRestoreResult(restored: false);

  Future<void> dispose() => _controller.close();
}

class _FakeUserEntitlementCloudGateway
    implements UserEntitlementCloudGateway {
  final StreamController<String?> _uidController =
      StreamController<String?>.broadcast();
  final StreamController<CloudProEntitlementDocument?> _entitlementController =
      StreamController<CloudProEntitlementDocument?>.broadcast();

  String? _uid;
  CloudProEntitlementDocument? nextFetchResult;

  _FakeUserEntitlementCloudGateway({String? initialUid}) : _uid = initialUid;

  @override
  String? get currentUid => _uid;

  @override
  Stream<String?> watchAuthenticatedUid() => _uidController.stream;

  @override
  Stream<CloudProEntitlementDocument?> watchProEntitlement(String uid) =>
      _entitlementController.stream;

  @override
  Future<CloudProEntitlementDocument?> fetchProEntitlement(String uid) async =>
      nextFetchResult;

  void emitUid(String? uid) {
    _uid = uid;
    _uidController.add(uid);
  }

  void emitEntitlement(CloudProEntitlementDocument? doc) {
    nextFetchResult = doc;
    _entitlementController.add(doc);
  }

  Future<void> dispose() async {
    await _entitlementController.close();
    await _uidController.close();
  }
}

class _FakeIapStoreClient implements IapStoreClient {
  final StreamController<List<PurchaseDetails>> _streamController =
      StreamController<List<PurchaseDetails>>.broadcast();

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _streamController.stream;

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async =>
      true;

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {}

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  }) async =>
      const SubscriptionEntitlementSnapshot.unverified();

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async =>
      ProductDetailsResponse(
        productDetails: const <ProductDetails>[],
        notFoundIDs: identifiers.toList(growable: false),
      );

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {}

  Future<void> dispose() => _streamController.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime fakeNow;
  late _MockStoreBillingGateway gateway;
  late _FakeUserEntitlementCloudGateway cloudEntitlementGateway;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    fakeNow = DateTime(2026, 3, 1, 10, 0);
    gateway = _MockStoreBillingGateway();
    cloudEntitlementGateway = _FakeUserEntitlementCloudGateway();
    await SubscriptionService.instance.stopCloudEntitlementSync();
    SubscriptionService.instance.configure(
      prefs: prefs,
      gateway: gateway,
      clock: () => fakeNow,
      cloudEntitlementGateway: cloudEntitlementGateway,
    );
    await SubscriptionService.instance.resetFreeTierLimitsForDebug();
  });

  tearDown(() async {
    await SubscriptionService.instance.stopCloudEntitlementSync();
    await cloudEntitlementGateway.dispose();
    await gateway.dispose();
  });

  group('SubscriptionService B2B OSK Voucher Entitlements', () {
    test(
      'ważny kod OSK odblokowuje PRO i utrzymuje status mimo braku zakupu IAP w syncEntitlementsFromStore()',
      () async {
        final DateTime expiresAt = await SubscriptionService.instance
            .activateOskVoucherEntitlement(
          durationDays: 90,
          schoolName: 'OSK Turbo Warszawa',
          now: fakeNow,
        );

        final SubscriptionState activeState =
            SubscriptionService.instance.state;
        expect(activeState.isProUser, isTrue);
        expect(
          activeState.entitlementSource,
          EntitlementSource.oskSchoolVoucher,
        );
        expect(activeState.activeOskSchoolName, 'OSK Turbo Warszawa');
        expect(activeState.oskVoucherExpiresAt, expiresAt);
        expect(activeState.isCategoryLocked(5), isFalse);
        expect(activeState.remainingFreeExamsToday, 999);
        expect(
          activeState.remainingTrialsFor(ProTrialFeature.aiInstructor),
          999,
        );
        expect(
          activeState.remainingTrialsFor(ProTrialFeature.topTraps),
          999,
        );
        expect(
          activeState.remainingTrialsFor(ProTrialFeature.offlineDownload),
          999,
        );

        // Po 45 dniach sklep IAP zwraca autorytatywny brak zakupu (activePlan: null).
        fakeNow = fakeNow.add(const Duration(days: 45));
        gateway.nextSnapshot = const SubscriptionEntitlementSnapshot(
          isAuthoritative: true,
          activePlan: null,
        );

        await SubscriptionService.instance.syncEntitlementsFromStore();

        final SubscriptionState syncedState =
            SubscriptionService.instance.state;
        expect(syncedState.isProUser, isTrue);
        expect(
          syncedState.entitlementSource,
          EntitlementSource.oskSchoolVoucher,
        );
        expect(syncedState.activeOskSchoolName, 'OSK Turbo Warszawa');
      },
    );

    test(
      'po upływie 90 dni ważności kodu OSK status PRO poprawnie wygasa (sync i reload z prefs)',
      () async {
        await SubscriptionService.instance.activateOskVoucherEntitlement(
          durationDays: 90,
          schoolName: 'OSK Ekspert Kraków',
          now: fakeNow,
        );
        expect(SubscriptionService.instance.state.isProUser, isTrue);

        // Upływa dokładnie 90 dni -> _clock().isBefore(oskVoucherExpiresAt) jest false.
        fakeNow = fakeNow.add(const Duration(days: 90));
        gateway.nextSnapshot = const SubscriptionEntitlementSnapshot(
          isAuthoritative: true,
          activePlan: null,
        );

        await SubscriptionService.instance.syncEntitlementsFromStore();

        final SubscriptionState expiredState =
            SubscriptionService.instance.state;
        expect(expiredState.isProUser, isFalse);
        expect(expiredState.entitlementSource, EntitlementSource.none);
        expect(expiredState.activePlan, isNull);
        expect(expiredState.isCategoryLocked(5), isTrue);

        // Symulacja ponownego uruchomienia aplikacji z zapisanych SharedPreferences.
        SubscriptionService.instance.loadFromPrefs(prefs);
        expect(SubscriptionService.instance.state.isProUser, isFalse);
        expect(
          SubscriptionService.instance.state.entitlementSource,
          EntitlementSource.none,
        );
      },
    );

    test(
      'zakup IAP ze sklepu ustawia EntitlementSource.storeIap, a po jego wygaśnięciu ważny voucher OSK nadal chroni PRO',
      () async {
        await SubscriptionService.instance.activateOskVoucherEntitlement(
          durationDays: 180,
          schoolName: 'OSK Lider Poznań',
          now: fakeNow,
        );

        // Użytkownik dokupuje subskrypcję w sklepie -> priorytet storeIap.
        gateway.nextSnapshot = SubscriptionEntitlementSnapshot(
          isAuthoritative: true,
          activePlan: PaywallPlan.monthly,
          expiresAt: fakeNow.add(const Duration(days: 30)),
        );
        await SubscriptionService.instance.syncEntitlementsFromStore();
        expect(
          SubscriptionService.instance.state.entitlementSource,
          EntitlementSource.storeIap,
        );
        expect(SubscriptionService.instance.state.isProUser, isTrue);

        // Po 35 dniach IAP wygasa, ale voucher OSK (180 dni) jest nadal ważny.
        fakeNow = fakeNow.add(const Duration(days: 35));
        gateway.nextSnapshot = const SubscriptionEntitlementSnapshot(
          isAuthoritative: true,
          activePlan: null,
        );
        await SubscriptionService.instance.syncEntitlementsFromStore();

        expect(SubscriptionService.instance.state.isProUser, isTrue);
        expect(
          SubscriptionService.instance.state.entitlementSource,
          EntitlementSource.oskSchoolVoucher,
        );
      },
    );

    test(
      'OskVoucherService.redeemVoucher przekazuje nazwę szkoły do SubscriptionService',
      () async {
        final String code = OskVoucherService.generateVoucherCode(
          schoolId: 'AUTOSTART',
          category: LicenseCategory.b,
          durationDays: 90,
        );
        final OskVoucherService voucherService = OskVoucherService.instance;
        voucherService.configure(
          prefs: prefs,
          clock: () => fakeNow,
        );

        final OskVoucherRedemptionResult result =
            await voucherService.redeemVoucher(
          rawCode: code,
          studentFullName: 'Jan Kowalski',
          subscriptionService: SubscriptionService.instance,
          tryCloud: false,
        );

        expect(result.success, isTrue);
        expect(SubscriptionService.instance.state.isProUser, isTrue);
        expect(
          SubscriptionService.instance.state.entitlementSource,
          EntitlementSource.oskSchoolVoucher,
        );
        expect(
          SubscriptionService.instance.state.activeOskSchoolName,
          isNotNull,
        );
      },
    );
  });

  group('PaywallScreen OSK Voucher Integration', () {
    testWidgets(
      'kliknięcie linku w stopce otwiera OskVoucherRedeemSheet',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              subscriptionBillingGatewayProvider.overrideWithValue(gateway),
              subscriptionClockProvider.overrideWithValue(() => fakeNow),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const PaywallScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder voucherButton =
            find.byKey(const Key('paywall_osk_voucher_button'));
        expect(voucherButton, findsOneWidget);
        expect(
          find.text('Masz kod dostępu ze swojej szkoły jazdy OSK?'),
          findsOneWidget,
        );

        await tester.ensureVisible(voucherButton);
        await tester.tap(voucherButton);
        await tester.pumpAndSettle();

        expect(find.byType(OskVoucherRedeemSheet), findsOneWidget);
      },
    );
  });

  group('SubscriptionService Remote Config RevenueCat & users/{uid}/entitlements/pro', () {
    test(
      'configureRevenueCatFromRemoteConfig przekazuje klucz do StoreKitRevenueCatGatewayAdapter',
      () async {
        final _FakeIapStoreClient fakeClient = _FakeIapStoreClient();
        addTearDown(fakeClient.dispose);
        final StoreKitRevenueCatGatewayAdapter storeAdapter =
            StoreKitRevenueCatGatewayAdapter.withClient(fakeClient);
        SubscriptionService.instance.configure(
          prefs: prefs,
          gateway: storeAdapter,
          clock: () => fakeNow,
        );

        await SubscriptionService.instance.configureRevenueCatFromRemoteConfig(
          iosApiKey: 'appl_rc_test_ios_key',
          androidApiKey: 'goog_rc_test_android_key',
          fallbackApiKey: 'rc_fallback_key',
        );

        expect(
          SubscriptionService.instance.configuredRevenueCatApiKey,
          isNotNull,
        );
        expect(
          SubscriptionService.instance.billingGateway,
          isA<StoreKitRevenueCatGatewayAdapter>(),
        );
        final StoreKitRevenueCatGatewayAdapter updatedAdapter =
            SubscriptionService.instance.billingGateway
                as StoreKitRevenueCatGatewayAdapter;
        expect(updatedAdapter.hasConfiguredApiKey, isTrue);
      },
    );

    test(
      'nasłuch users/{uid}/entitlements/pro synchronizuje PRO między urządzeniami mimo pustego sklepu lokalnego',
      () async {
        cloudEntitlementGateway.emitUid('user_b2c_123');
        await Future<void>.delayed(Duration.zero);

        cloudEntitlementGateway.emitEntitlement(
          CloudProEntitlementDocument(
            uid: 'user_b2c_123',
            isPro: true,
            source: 'storekit',
            productId: 'prawko_pro_quarterly',
            expiresAt: fakeNow.add(const Duration(days: 90)),
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(SubscriptionService.instance.state.isProUser, isTrue);
        expect(
          SubscriptionService.instance.state.activePlan,
          PaywallPlan.quarterly,
        );
        expect(
          SubscriptionService.instance.state.entitlementSource,
          EntitlementSource.storeIap,
        );

        // Drugie urządzenie (np. Android / Web) ma pusty lokalny sklep IAP,
        // ale aktywny dokument users/{uid}/entitlements/pro chroni PRO.
        gateway.nextSnapshot = const SubscriptionEntitlementSnapshot(
          isAuthoritative: true,
          activePlan: null,
        );
        await SubscriptionService.instance.syncEntitlementsFromStore();
        expect(SubscriptionService.instance.state.isProUser, isTrue);

        // Po wygaśnięciu / cofnięciu uprawnień w chmurze stan PRO zostaje wyłączony.
        cloudEntitlementGateway.emitEntitlement(
          const CloudProEntitlementDocument(
            uid: 'user_b2c_123',
            isPro: false,
            source: 'none',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(SubscriptionService.instance.state.isProUser, isFalse);
      },
    );
  });
}
