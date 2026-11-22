import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime fakeNow;
  late _MockStoreBillingGateway gateway;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    fakeNow = DateTime(2026, 3, 1, 10, 0);
    gateway = _MockStoreBillingGateway();
    SubscriptionService.instance.configure(
      prefs: prefs,
      gateway: gateway,
      clock: () => fakeNow,
    );
    await SubscriptionService.instance.resetFreeTierLimitsForDebug();
  });

  tearDown(() async {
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
}
