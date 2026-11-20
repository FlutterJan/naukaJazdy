import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/paywall/constants/iap_products.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeIapStoreClient implements IapStoreClient {
  final StreamController<List<PurchaseDetails>> _streamController =
      StreamController<List<PurchaseDetails>>.broadcast();

  bool available = true;
  bool throwOnQuery = false;
  bool returnBuySuccess = true;
  List<ProductDetails> productsToReturn = <ProductDetails>[];
  final List<PurchaseDetails> completedPurchases = <PurchaseDetails>[];
  final List<PurchaseParam> buyCalls = <PurchaseParam>[];
  int restoreCalls = 0;

  void Function(PurchaseParam param)? onBuyNonConsumable;
  void Function()? onRestorePurchases;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _streamController.stream;

  void emitPurchases(List<PurchaseDetails> updates) {
    _streamController.add(updates);
  }

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async {
    if (throwOnQuery) {
      throw const HttpException('Offline storefront');
    }
    final foundIds = productsToReturn.map((p) => p.id).toSet();
    final missing =
        identifiers.where((id) => !foundIds.contains(id)).toList(growable: false);
    return ProductDetailsResponse(
      productDetails: productsToReturn,
      notFoundIDs: missing,
    );
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    buyCalls.add(purchaseParam);
    onBuyNonConsumable?.call(purchaseParam);
    return returnBuySuccess;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    restoreCalls++;
    onRestorePurchases?.call();
  }

  @override
  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  }) async =>
      const SubscriptionEntitlementSnapshot.unverified();

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completedPurchases.add(purchase);
  }

  Future<void> close() => _streamController.close();
}

PurchaseDetails _buildPurchaseDetails({
  required String productId,
  required PurchaseStatus status,
  String purchaseId = 'tx_100',
  bool pendingComplete = true,
  IAPError? error,
}) {
  final details = PurchaseDetails(
    purchaseID: purchaseId,
    productID: productId,
    verificationData: PurchaseVerificationData(
      localVerificationData: 'local_receipt_$purchaseId',
      serverVerificationData: 'server_receipt_$purchaseId',
      source: 'app_store',
    ),
    transactionDate: '1762812000000',
    status: status,
  );
  details.pendingCompletePurchase = pendingComplete;
  details.error = error;
  return details;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('IapProducts & Products.storekit configuration', () {
    test('exposes canonical App Store product IDs matching PaywallPlan and Products.storekit', () {
      expect(IapProducts.monthlyId, 'prawko_pro_monthly');
      expect(IapProducts.quarterlyId, 'prawko_pro_quarterly');
      expect(IapProducts.lifetimeId, 'prawko_pro_lifetime');
      expect(PaywallPlan.monthly.productId, IapProducts.monthlyId);
      expect(PaywallPlan.quarterly.productId, IapProducts.quarterlyId);
      expect(PaywallPlan.lifetime.productId, IapProducts.lifetimeId);

      final storekitFile = File('ios/Runner/Products.storekit');
      expect(storekitFile.existsSync(), isTrue);

      final decoded =
          jsonDecode(storekitFile.readAsStringSync()) as Map<String, dynamic>;
      final settings = decoded['settings'] as Map<String, dynamic>;
      expect(settings['_storefront'], 'POL');
      expect(settings['_locale'], 'pl_PL');

      final products = decoded['products'] as List<dynamic>;
      final lifetime = products.single as Map<String, dynamic>;
      expect(lifetime['productID'], IapProducts.lifetimeId);
      expect(lifetime['displayPrice'], '29.99');
      expect(lifetime['type'], 'NonConsumable');

      final groups = decoded['subscriptionGroups'] as List<dynamic>;
      final subs =
          (groups.single as Map<String, dynamic>)['subscriptions'] as List<dynamic>;
      final byId = <String, Map<String, dynamic>>{
        for (final item in subs.cast<Map<String, dynamic>>())
          item['productID'] as String: item,
      };
      expect(byId[IapProducts.monthlyId]?['displayPrice'], '7.99');
      expect(byId[IapProducts.monthlyId]?['recurringSubscriptionPeriod'], 'P1M');
      expect(byId[IapProducts.quarterlyId]?['displayPrice'], '19.99');
      expect(byId[IapProducts.quarterlyId]?['recurringSubscriptionPeriod'], 'P3M');
    });
  });

  group('StoreKit in_app_purchase gateway & purchaseStream lifecycle', () {
    test('queries dynamic App Store prices and falls back safely to PL prices when offline', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeIapStoreClient()
        ..productsToReturn = <ProductDetails>[
          ProductDetails(
            id: IapProducts.monthlyId,
            title: 'Miesięczny',
            description: 'Subskrypcja 1M',
            price: '8,99 zł',
            rawPrice: 8.99,
            currencyCode: 'PLN',
          ),
          ProductDetails(
            id: IapProducts.quarterlyId,
            title: 'Kwartalny',
            description: 'Subskrypcja 3M',
            price: '21,99 zł',
            rawPrice: 21.99,
            currencyCode: 'PLN',
          ),
          ProductDetails(
            id: IapProducts.lifetimeId,
            title: 'Bezterminowy',
            description: 'Jednorazowo',
            price: '31,99 zł',
            rawPrice: 31.99,
            currencyCode: 'PLN',
          ),
        ];

      final gateway = StoreKitRevenueCatGatewayAdapter.withClient(
        client,
        restoreSettleTimeout: const Duration(milliseconds: 20),
      );
      addTearDown(() async {
        await gateway.dispose();
        await client.close();
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          subscriptionBillingGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);
      await notifier.refreshOfferings();

      final liveState = container.read(subscriptionProvider);
      expect(liveState.displayPriceFor(PaywallPlan.monthly), '8,99 zł');
      expect(liveState.displayPriceFor(PaywallPlan.quarterly), '21,99 zł');
      expect(liveState.displayPriceFor(PaywallPlan.lifetime), '31,99 zł');

      // Tryb offline / błąd queryProductDetails -> bezpieczny fallback PL.
      final offlineClient = _FakeIapStoreClient()..throwOnQuery = true;
      final offlineGateway = StoreKitRevenueCatGatewayAdapter.withClient(
        offlineClient,
        restoreSettleTimeout: const Duration(milliseconds: 20),
      );
      addTearDown(() async {
        await offlineGateway.dispose();
        await offlineClient.close();
      });

      final offlineOffers = await offlineGateway.fetchOfferings();
      expect(offlineOffers, hasLength(3));
      expect(offlineOffers.every((o) => o.isFallback), isTrue);
      expect(offlineOffers[0].localizedPrice, '7,99 PLN / mies.');
      expect(offlineOffers[1].localizedPrice, '19,99 PLN / 3 mies.');
      expect(offlineOffers[2].localizedPrice, '29,99 PLN');
    });

    test('handles PurchaseStatus.pending -> purchased and calls completePurchase mandatorily', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeIapStoreClient()
        ..productsToReturn = <ProductDetails>[
          ProductDetails(
            id: IapProducts.monthlyId,
            title: 'Nauka Jazdy PRO Miesięczny',
            description: 'Miesięczny',
            price: '7,99 PLN',
            rawPrice: 7.99,
            currencyCode: 'PLN',
          ),
        ];

      client.onBuyNonConsumable = (param) {
        scheduleMicrotask(() {
          client.emitPurchases(<PurchaseDetails>[
            _buildPurchaseDetails(
              productId: param.productDetails.id,
              status: PurchaseStatus.pending,
              purchaseId: 'tx_pending_1',
              pendingComplete: false,
            ),
          ]);
        });
        Future<void>.delayed(const Duration(milliseconds: 15), () {
          client.emitPurchases(<PurchaseDetails>[
            _buildPurchaseDetails(
              productId: param.productDetails.id,
              status: PurchaseStatus.purchased,
              purchaseId: 'tx_paid_1',
              pendingComplete: true,
            ),
          ]);
        });
      };

      final gateway = StoreKitRevenueCatGatewayAdapter.withClient(
        client,
        restoreSettleTimeout: const Duration(milliseconds: 20),
      );
      addTearDown(() async {
        await gateway.dispose();
        await client.close();
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          subscriptionBillingGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);
      final result = await notifier.purchasePlan(PaywallPlan.monthly);

      expect(result.isSuccess, isTrue);
      expect(result.isSimulated, isFalse);
      expect(result.activePlan, PaywallPlan.monthly);
      expect(client.buyCalls, hasLength(1));
      // completePurchase wywołane wyłącznie dla finalnej transakcji, nigdy dla pending!
      expect(client.completedPurchases, hasLength(1));
      expect(client.completedPurchases.single.purchaseID, 'tx_paid_1');

      final state = container.read(subscriptionProvider);
      expect(state.isProUser, isTrue);
      expect(state.activePlan, PaywallPlan.monthly);
      expect(prefs.getBool(SubscriptionService.keyIsProUser), isTrue);
      expect(
        prefs.getString(SubscriptionService.keyActivePlan),
        PaywallPlan.monthly.name,
      );
    });

    test('handles PurchaseStatus.canceled and PurchaseStatus.error cleanly with completePurchase', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeIapStoreClient()
        ..productsToReturn = <ProductDetails>[
          ProductDetails(
            id: IapProducts.quarterlyId,
            title: 'Kwartalny',
            description: 'Kwartalny',
            price: '19,99 PLN',
            rawPrice: 19.99,
            currencyCode: 'PLN',
          ),
        ];

      final gateway = StoreKitRevenueCatGatewayAdapter.withClient(
        client,
        restoreSettleTimeout: const Duration(milliseconds: 20),
      );
      addTearDown(() async {
        await gateway.dispose();
        await client.close();
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          subscriptionBillingGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);

      // 1. Anulowanie przez użytkownika (PurchaseStatus.canceled)
      client.onBuyNonConsumable = (param) {
        scheduleMicrotask(() {
          client.emitPurchases(<PurchaseDetails>[
            _buildPurchaseDetails(
              productId: param.productDetails.id,
              status: PurchaseStatus.canceled,
              purchaseId: 'tx_cancel_1',
              pendingComplete: true,
            ),
          ]);
        });
      };

      final cancelRes = await notifier.purchasePlan(PaywallPlan.quarterly);
      expect(cancelRes.status, SubscriptionPurchaseStatus.cancelled);
      expect(cancelRes.isSuccess, isFalse);
      expect(container.read(subscriptionProvider).isProUser, isFalse);
      expect(client.completedPurchases.last.purchaseID, 'tx_cancel_1');

      // 2. Błąd płatności StoreKit (PurchaseStatus.error)
      client.onBuyNonConsumable = (param) {
        scheduleMicrotask(() {
          client.emitPurchases(<PurchaseDetails>[
            _buildPurchaseDetails(
              productId: param.productDetails.id,
              status: PurchaseStatus.error,
              purchaseId: 'tx_err_1',
              pendingComplete: true,
              error: IAPError(
                source: 'app_store',
                code: 'storekit_failed',
                message: 'Płatność odrzucona przez bank',
              ),
            ),
          ]);
        });
      };

      final errorRes = await notifier.purchasePlan(PaywallPlan.quarterly);
      expect(errorRes.status, SubscriptionPurchaseStatus.error);
      expect(errorRes.errorMessage, 'Płatność odrzucona przez bank');
      expect(container.read(subscriptionProvider).isProUser, isFalse);
      expect(client.completedPurchases.last.purchaseID, 'tx_err_1');
    });

    test('handles PurchaseStatus.restored (prioritizing lifetime) and empty restorePurchases in PaywallScreen', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
      });
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeIapStoreClient();
      final gateway = StoreKitRevenueCatGatewayAdapter.withClient(
        client,
        restoreSettleTimeout: const Duration(milliseconds: 25),
      );
      addTearDown(() async {
        await gateway.dispose();
        await client.close();
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          subscriptionBillingGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);

      // 1. Brak wcześniejszych zakupów -> restored == false + komunikat
      final emptyRestore = await notifier.restorePurchases();
      expect(client.restoreCalls, 1);
      expect(emptyRestore.restored, isFalse);
      expect(
        emptyRestore.errorMessage,
        'Brak aktywnej subskrypcji lub wcześniejszych zakupów na tym koncie.',
      );
      expect(container.read(subscriptionProvider).isProUser, isFalse);

      // 2. Przywrócenie wielu pozycji -> priorytet dla lifetime (29,99 PLN) + completePurchase
      client.onRestorePurchases = () {
        scheduleMicrotask(() {
          client.emitPurchases(<PurchaseDetails>[
            _buildPurchaseDetails(
              productId: IapProducts.monthlyId,
              status: PurchaseStatus.restored,
              purchaseId: 'tx_rest_m',
              pendingComplete: true,
            ),
            _buildPurchaseDetails(
              productId: IapProducts.lifetimeId,
              status: PurchaseStatus.restored,
              purchaseId: 'tx_rest_life',
              pendingComplete: true,
            ),
          ]);
        });
      };

      final restoredRes = await notifier.restorePurchases();
      expect(restoredRes.restored, isTrue);
      expect(restoredRes.activePlan, PaywallPlan.lifetime);
      expect(container.read(subscriptionProvider).isProUser, isTrue);
      expect(
        container.read(subscriptionProvider).activePlan,
        PaywallPlan.lifetime,
      );
      expect(
        client.completedPurchases.map((e) => e.purchaseID),
        containsAll(<String>['tx_rest_m', 'tx_rest_life']),
      );
    });

    testWidgets('PaywallScreen Restore button displays empty feedback then restores PRO via StoreKit', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
      });
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeIapStoreClient();
      final gateway = StoreKitRevenueCatGatewayAdapter.withClient(
        client,
        restoreSettleTimeout: const Duration(milliseconds: 20),
      );
      addTearDown(() async {
        await gateway.dispose();
        await client.close();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            subscriptionBillingGatewayProvider.overrideWithValue(gateway),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const PaywallScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final restoreBtn = find.byKey(const Key('paywall_restore_button'));
      await tester.scrollUntilVisible(restoreBtn, 250);

      // Najpierw klikamy "Przywróć zakupy" przy pustej historii -> komunikat braku subskrypcji.
      await tester.tap(restoreBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Brak aktywnej subskrypcji lub wcześniejszych zakupów na tym koncie.',
        ),
        findsOneWidget,
      );

      // Teraz symulujemy przywrócenie planu kwartalnego z StoreKit.
      client.onRestorePurchases = () {
        scheduleMicrotask(() {
          client.emitPurchases(<PurchaseDetails>[
            _buildPurchaseDetails(
              productId: IapProducts.quarterlyId,
              status: PurchaseStatus.restored,
              purchaseId: 'tx_ui_restore',
              pendingComplete: true,
            ),
          ]);
        });
      };

      await tester.tap(restoreBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(
        find.text('Przywrócono aktywną subskrypcję Nauka Jazdy PRO!'),
        findsOneWidget,
      );
    });
  });
}
