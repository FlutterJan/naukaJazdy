import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/features/paywall/constants/iap_products.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stałe progowe modelu Freemium w aplikacji.
abstract final class SubscriptionLimits {
  /// Liczba w pełni darmowych działów tematycznych (indeksy `0..2`: ostrzegawcze, zakazu, nakazu).
  static const int freeThematicCategoryCount = 3;

  /// Liczba darmowych pytań próbnych w każdym zablokowanym dziale PRO (`4..22`).
  static const int freeLockedCategoryPreviewQuestions = 5;

  /// Liczba darmowych egzaminów państwowych na dobę kalendarzową.
  static const int freeDailyExamsPerDay = 1;

  /// Liczba darmowych użyć próbnych dla wybranych funkcji PRO (`AI Instruktor`, `Top 100`, `Offline`).
  static const int freeFeatureTrialsCount = 3;
}

/// Funkcje PRO posiadające miękki limit 3 darmowych użyć próbnych (Soft Paywall).
enum ProTrialFeature {
  aiInstructor(
    prefsKey: 'sub_trial_ai_instructor_used_v1',
    exhaustedMessageKey:
        'Wykorzystano 3 darmowe próby funkcji „AI Instruktor”. Odblokuj nielimitowany dostęp za 7,99 PLN/mies.!',
  ),
  topTraps(
    prefsKey: 'sub_trial_top_traps_used_v1',
    exhaustedMessageKey:
        'Wykorzystano 3 darmowe próby modułu „Top 100 Pułapek”. Odblokuj pełny dostęp z PRO od 7,99 PLN/mies.!',
  ),
  offlineDownload(
    prefsKey: 'sub_trial_offline_download_used_v1',
    exhaustedMessageKey:
        'Wykorzystano 3 darmowe próby pobierania offline. Odblokuj tryb Offline z PRO od 7,99 PLN/mies.!',
  );

  final String prefsKey;
  final String exhaustedMessageKey;

  const ProTrialFeature({
    required this.prefsKey,
    required this.exhaustedMessageKey,
  });
}

/// Status pojedynczej transakcji zakupu (`in_app_purchase` / `RevenueCat`).
enum SubscriptionPurchaseStatus {
  purchased,
  pending,
  cancelled,
  error,
}

/// Oferta produktu subskrypcyjnego lub jednorazowego gotowa do prezentacji ze sklepu.
@immutable
class SubscriptionProductOffer {
  final PaywallPlan plan;
  final String productId;
  final String localizedPrice;
  final String currencyCode;
  final double rawPrice;
  final bool isSubscription;
  final bool isFallback;

  const SubscriptionProductOffer({
    required this.plan,
    required this.productId,
    required this.localizedPrice,
    this.currencyCode = IapProducts.fallbackCurrencyCode,
    this.rawPrice = 0,
    this.isSubscription = true,
    this.isFallback = true,
  });

  factory SubscriptionProductOffer.fallbackForPlan(PaywallPlan plan) {
    final double fallbackRaw = switch (plan) {
      PaywallPlan.monthly => 7.99,
      PaywallPlan.quarterly => 19.99,
      PaywallPlan.lifetime => 29.99,
    };
    return SubscriptionProductOffer(
      plan: plan,
      productId: plan.productId,
      localizedPrice: T.t(plan.priceKey),
      currencyCode: IapProducts.fallbackCurrencyCode,
      rawPrice: fallbackRaw,
      isSubscription: plan.isAutoRenewing,
      isFallback: true,
    );
  }
}

/// Wynik operacji zakupu z bramki StoreKit / RevenueCat / symulatora dev.
@immutable
class SubscriptionPurchaseResult {
  final SubscriptionPurchaseStatus status;
  final PaywallPlan? activePlan;
  final String? transactionId;
  final DateTime? expiresAt;
  final bool isSimulated;
  final bool isRestoredTransaction;
  final String? errorMessage;

  const SubscriptionPurchaseResult({
    required this.status,
    this.activePlan,
    this.transactionId,
    this.expiresAt,
    this.isSimulated = false,
    this.isRestoredTransaction = false,
    this.errorMessage,
  });

  bool get isSuccess => status == SubscriptionPurchaseStatus.purchased;
}

/// Wynik przywrócenia wcześniejszych zakupów (Restore Purchases).
@immutable
class SubscriptionRestoreResult {
  final bool restored;
  final PaywallPlan? activePlan;
  final DateTime? expiresAt;
  final bool isSimulated;
  final String? errorMessage;

  const SubscriptionRestoreResult({
    required this.restored,
    this.activePlan,
    this.expiresAt,
    this.isSimulated = false,
    this.errorMessage,
  });
}

/// Wynik cichej synchronizacji uprawnień ze sklepu App Store (StoreKit 2)
/// lub Google Play Billing bez wywoływania monitu logowania Apple ID.
@immutable
class SubscriptionEntitlementSnapshot {
  /// Czy sklep zwrócił autorytatywną odpowiedź (`true` = stan ze sklepu jest pewny;
  /// `false` = brak sieci / sklep niedostępny, należy zachować ważny stan offline).
  final bool isAuthoritative;
  final PaywallPlan? activePlan;
  final DateTime? expiresAt;

  const SubscriptionEntitlementSnapshot({
    required this.isAuthoritative,
    this.activePlan,
    this.expiresAt,
  });

  const SubscriptionEntitlementSnapshot.unverified()
      : isAuthoritative = false,
        activePlan = null,
        expiresAt = null;

  bool get hasActiveEntitlement => activePlan != null;
}

/// Czysta abstrakcja bramki płatności gotowa pod `in_app_purchase` (StoreKit / Play Billing).
abstract interface class SubscriptionBillingGateway {
  /// Czy bramka działa aktualnie w deweloperskim trybie symulacji zakupu.
  bool get isSimulationMode;

  /// Strumień asynchronicznych zdarzeń ze sklepu (np. opóźnione Ask to Buy, odnowienia, przywrócenia).
  Stream<SubscriptionPurchaseResult> get purchaseUpdates;

  /// Pobiera listę skonfigurowanych ofert produktów.
  Future<List<SubscriptionProductOffer>> fetchOfferings();

  /// Realizuje zakup wybranego planu [plan].
  Future<SubscriptionPurchaseResult> purchase(PaywallPlan plan);

  /// Przywraca poprzednio opłacone zakupy przypisane do konta Apple ID / Google Play.
  Future<SubscriptionRestoreResult> restorePurchases();

  /// Cicho sprawdza aktywne uprawnienia w StoreKit 2 (`currentEntitlements`) lub
  /// Google Play Billing (`queryPastPurchases`) bez monitu logowania użytkownika.
  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  });
}

/// Abstrakcja klienta sklepu (`InAppPurchase`) ułatwiająca testy jednostkowe bez kanałów natywnych.
abstract interface class IapStoreClient {
  Stream<List<PurchaseDetails>> get purchaseStream;
  Future<bool> isAvailable();
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers);
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam});
  Future<void> restorePurchases({String? applicationUserName});
  Future<void> completePurchase(PurchaseDetails purchase);
  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  });
}

class _FlutterInAppPurchaseClient implements IapStoreClient {
  InAppPurchase? get _safeInstance {
    try {
      return InAppPurchase.instance;
    } on MissingPluginException {
      return null;
    } on UnsupportedError {
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<List<PurchaseDetails>> get purchaseStream {
    final instance = _safeInstance;
    if (instance == null) {
      return const Stream<List<PurchaseDetails>>.empty();
    }
    try {
      return instance.purchaseStream;
    } catch (_) {
      return const Stream<List<PurchaseDetails>>.empty();
    }
  }

  @override
  Future<bool> isAvailable() async {
    final instance = _safeInstance;
    if (instance == null) return false;
    try {
      return await instance.isAvailable();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async {
    final instance = _safeInstance;
    if (instance == null) {
      return ProductDetailsResponse(
        productDetails: const <ProductDetails>[],
        notFoundIDs: identifiers.toList(growable: false),
      );
    }
    return instance.queryProductDetails(identifiers);
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    final instance = _safeInstance;
    if (instance == null) return false;
    return instance.buyNonConsumable(purchaseParam: purchaseParam);
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    final instance = _safeInstance;
    if (instance == null) return;
    await instance.restorePurchases(applicationUserName: applicationUserName);
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    final instance = _safeInstance;
    if (instance == null) return;
    await instance.completePurchase(purchase);
  }

  @override
  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  }) async {
    if (kIsWeb) {
      return const SubscriptionEntitlementSnapshot.unverified();
    }
    final instance = _safeInstance;
    if (instance == null) {
      return const SubscriptionEntitlementSnapshot.unverified();
    }
    final bool available = await isAvailable();
    if (!available) {
      return const SubscriptionEntitlementSnapshot.unverified();
    }

    final DateTime effectiveNow = now ?? DateTime.now();

    if (PlatformEnv.isIOS) {
      try {
        try {
          final List<SK2Transaction> unfinished =
              await SK2Transaction.unfinishedTransactions();
          for (final SK2Transaction tx in unfinished) {
            if (IapProducts.isKnownProductId(tx.productId.trim())) {
              final int? txId = int.tryParse(tx.id);
              if (txId != null) {
                await SK2Transaction.finish(txId);
              }
            }
          }
        } catch (_) {}

        final List<SK2Transaction> transactions =
            await SK2Transaction.currentEntitlements();
        PaywallPlan? bestPlan;
        DateTime? bestExpiry;

        for (final SK2Transaction tx in transactions) {
          final PaywallPlan? plan = _planForProductIdStatic(tx.productId);
          if (plan == null) continue;

          final DateTime? txExpiry =
              _parseStoreKitTimestamp(tx.expirationDate);
          if (plan.isAutoRenewing &&
              txExpiry != null &&
              txExpiry.isBefore(effectiveNow)) {
            continue;
          }

          if (bestPlan == null ||
              _planPriorityStatic(plan) > _planPriorityStatic(bestPlan)) {
            bestPlan = plan;
            bestExpiry = plan == PaywallPlan.lifetime ? null : txExpiry;
          } else if (plan == bestPlan &&
              plan.isAutoRenewing &&
              txExpiry != null &&
              (bestExpiry == null || txExpiry.isAfter(bestExpiry))) {
            bestExpiry = txExpiry;
          }
        }

        return SubscriptionEntitlementSnapshot(
          isAuthoritative: true,
          activePlan: bestPlan,
          expiresAt: bestPlan == PaywallPlan.lifetime ? null : bestExpiry,
        );
      } catch (_) {
        return const SubscriptionEntitlementSnapshot.unverified();
      }
    }

    if (PlatformEnv.isAndroid) {
      try {
        final InAppPurchaseAndroidPlatformAddition addition = instance
            .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        final QueryPurchaseDetailsResponse response =
            await addition.queryPastPurchases();
        if (response.error != null) {
          return const SubscriptionEntitlementSnapshot.unverified();
        }

        PaywallPlan? bestPlan;
        for (final GooglePlayPurchaseDetails purchase
            in response.pastPurchases) {
          final bool isPurchased = purchase.billingClientPurchase.purchaseState ==
                  PurchaseStateWrapper.purchased ||
              purchase.status == PurchaseStatus.purchased ||
              purchase.status == PurchaseStatus.restored;
          if (!isPurchased) continue;

          final PaywallPlan? plan = _planForProductIdStatic(purchase.productID);
          if (plan == null) continue;

          if (!purchase.billingClientPurchase.isAcknowledged ||
              purchase.pendingCompletePurchase) {
            try {
              await instance.completePurchase(purchase);
            } catch (_) {}
          }

          if (bestPlan == null ||
              _planPriorityStatic(plan) > _planPriorityStatic(bestPlan)) {
            bestPlan = plan;
          }
        }

        return SubscriptionEntitlementSnapshot(
          isAuthoritative: true,
          activePlan: bestPlan,
        );
      } catch (_) {
        return const SubscriptionEntitlementSnapshot.unverified();
      }
    }

    return const SubscriptionEntitlementSnapshot.unverified();
  }
}

/// Domyślna deweloperska symulacja StoreKit/RevenueCat do pełnego testowania
/// odblokowywania funkcji PRO bez publikacji w App Store Connect.
class SimulatedSubscriptionBillingGateway implements SubscriptionBillingGateway {
  static const String simulatedPlanKey = 'sub_sim_restorable_plan_v1';

  SharedPreferences? _prefs;
  PaywallPlan? _restorablePlan;
  final bool simulateFailureOnPurchase;
  final Duration simulatedDelay;

  SimulatedSubscriptionBillingGateway({
    SharedPreferences? prefs,
    PaywallPlan? initialRestorablePlan,
    this.simulateFailureOnPurchase = false,
    this.simulatedDelay = Duration.zero,
  })  : _prefs = prefs,
        _restorablePlan = initialRestorablePlan;

  @override
  bool get isSimulationMode => true;

  @override
  Stream<SubscriptionPurchaseResult> get purchaseUpdates =>
      const Stream<SubscriptionPurchaseResult>.empty();

  void attachPrefs(SharedPreferences? prefs) {
    _prefs = prefs;
  }

  @override
  Future<List<SubscriptionProductOffer>> fetchOfferings() async {
    return <SubscriptionProductOffer>[
      for (final plan in PaywallPlan.values)
        SubscriptionProductOffer.fallbackForPlan(plan),
    ];
  }

  @override
  Future<SubscriptionPurchaseResult> purchase(PaywallPlan plan) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
    if (simulateFailureOnPurchase) {
      return SubscriptionPurchaseResult(
        status: SubscriptionPurchaseStatus.error,
        isSimulated: true,
        errorMessage: T.t(
          'Nie udało się zrealizować zakupu w App Store. Spróbuj ponownie.',
        ),
      );
    }

    _restorablePlan = plan;
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setString(simulatedPlanKey, plan.name);
    }

    return SubscriptionPurchaseResult(
      status: SubscriptionPurchaseStatus.purchased,
      activePlan: plan,
      transactionId:
          'sim_tx_${plan.productId}_${DateTime.now().millisecondsSinceEpoch}',
      isSimulated: true,
    );
  }

  @override
  Future<SubscriptionRestoreResult> restorePurchases() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
    PaywallPlan? found = _restorablePlan;
    final prefs = _prefs;
    if (found == null && prefs != null) {
      final raw = prefs.getString(simulatedPlanKey);
      found = _parsePaywallPlan(raw);
    }

    if (found != null) {
      return SubscriptionRestoreResult(
        restored: true,
        activePlan: found,
        isSimulated: true,
      );
    }

    return SubscriptionRestoreResult(
      restored: false,
      isSimulated: true,
      errorMessage: T.t(
        'Brak aktywnej subskrypcji lub wcześniejszych zakupów na tym koncie.',
      ),
    );
  }

  Future<void> clearSimulatedHistory() async {
    _restorablePlan = null;
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.remove(simulatedPlanKey);
    }
  }

  @override
  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  }) async =>
      const SubscriptionEntitlementSnapshot.unverified();
}

PaywallPlan? _planForProductIdStatic(String productId) {
  final String normalized = productId.trim();
  for (final PaywallPlan plan in PaywallPlan.values) {
    if (plan.productId == normalized) return plan;
  }
  return null;
}

int _planPriorityStatic(PaywallPlan plan) => switch (plan) {
      PaywallPlan.lifetime => 3,
      PaywallPlan.quarterly => 2,
      PaywallPlan.monthly => 1,
    };

DateTime? _parseStoreKitTimestamp(String? raw) {
  final String trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  final int? numeric = int.tryParse(trimmed);
  if (numeric != null && numeric > 0) {
    return DateTime.fromMillisecondsSinceEpoch(
      numeric < 100000000000 ? numeric * 1000 : numeric,
    );
  }
  return DateTime.tryParse(trimmed);
}

/// Koordynator cyklu życia `InAppPurchase` (`queryProductDetails`, `purchaseStream`,
/// `completePurchase` i `restorePurchases`) dla StoreKit / Google Play Billing.
class StoreKitBillingRuntime {
  static final StoreKitBillingRuntime shared = StoreKitBillingRuntime(
    storeClient: _FlutterInAppPurchaseClient(),
  );

  final IapStoreClient _storeClient;
  final Duration _restoreSettleTimeout;
  final Duration _purchaseStreamTimeout;

  final StreamController<SubscriptionPurchaseResult> _updatesController =
      StreamController<SubscriptionPurchaseResult>.broadcast();
  final Map<String, ProductDetails> _cachedProducts = <String, ProductDetails>{};
  final Map<String, Completer<SubscriptionPurchaseResult>> _pendingPurchases =
      <String, Completer<SubscriptionPurchaseResult>>{};
  final Set<String> _pendingApprovalProductIds = <String>{};
  final List<PaywallPlan> _restoredPlansThisSession = <PaywallPlan>[];

  StreamSubscription<List<PurchaseDetails>>? _purchaseStreamSubscription;
  Completer<SubscriptionRestoreResult>? _restoreCompleter;
  Timer? _restoreTimer;

  StoreKitBillingRuntime({
    required IapStoreClient storeClient,
    Duration restoreSettleTimeout = const Duration(milliseconds: 900),
    Duration purchaseStreamTimeout = const Duration(seconds: 60),
  })  : _storeClient = storeClient,
        _restoreSettleTimeout = restoreSettleTimeout,
        _purchaseStreamTimeout = purchaseStreamTimeout;

  Stream<SubscriptionPurchaseResult> get purchaseUpdates =>
      _updatesController.stream;

  void ensureListening() {
    if (_purchaseStreamSubscription != null) return;
    _purchaseStreamSubscription = _storeClient.purchaseStream.listen(
      _onPurchaseUpdates,
      onError: (Object error) {
        final String message = error.toString();
        _updatesController.add(
          SubscriptionPurchaseResult(
            status: SubscriptionPurchaseStatus.error,
            isSimulated: false,
            errorMessage: message,
          ),
        );
        for (final entry in _pendingPurchases.entries.toList(growable: false)) {
          if (!entry.value.isCompleted) {
            entry.value.complete(
              SubscriptionPurchaseResult(
                status: SubscriptionPurchaseStatus.error,
                isSimulated: false,
                errorMessage: message,
              ),
            );
          }
          _pendingPurchases.remove(entry.key);
        }
        _failPendingRestore(message);
      },
    );
  }

  Future<List<SubscriptionProductOffer>> fetchOfferings() async {
    ensureListening();
    try {
      final bool available = await _storeClient.isAvailable();
      if (!available) {
        return _fallbackOffers();
      }

      final ProductDetailsResponse response =
          await _storeClient.queryProductDetails(IapProducts.allProductIds);
      for (final ProductDetails details in response.productDetails) {
        final ProductDetails? existing = _cachedProducts[details.id];
        // Android: jeden produkt może mieć kilka ofert – wybieramy najtańszą.
        if (existing == null ||
            (details.rawPrice > 0 && details.rawPrice < existing.rawPrice)) {
          _cachedProducts[details.id] = details;
        }
      }

      if (response.error != null && _cachedProducts.isEmpty) {
        return _fallbackOffers();
      }

      return <SubscriptionProductOffer>[
        for (final PaywallPlan plan in PaywallPlan.values)
          _offerForPlan(plan),
      ];
    } catch (_) {
      return _fallbackOffers();
    }
  }

  SubscriptionProductOffer _offerForPlan(PaywallPlan plan) {
    final ProductDetails? live = _cachedProducts[plan.productId];
    if (live == null) {
      return SubscriptionProductOffer.fallbackForPlan(plan);
    }
    return SubscriptionProductOffer(
      plan: plan,
      productId: live.id,
      localizedPrice: live.price,
      currencyCode: live.currencyCode,
      rawPrice: live.rawPrice,
      isSubscription: plan.isAutoRenewing,
      isFallback: false,
    );
  }

  List<SubscriptionProductOffer> _fallbackOffers() => <SubscriptionProductOffer>[
        for (final PaywallPlan plan in PaywallPlan.values)
          SubscriptionProductOffer.fallbackForPlan(plan),
      ];

  Future<SubscriptionPurchaseResult> purchase(PaywallPlan plan) async {
    ensureListening();
    try {
      final bool available = await _storeClient.isAvailable();
      if (!available) {
        return SubscriptionPurchaseResult(
          status: SubscriptionPurchaseStatus.error,
          isSimulated: false,
          errorMessage: T.t(
            'Sklep App Store / Google Play jest obecnie niedostępny na tym urządzeniu.',
          ),
        );
      }

      ProductDetails? details = _cachedProducts[plan.productId];
      if (details == null) {
        await fetchOfferings();
        details = _cachedProducts[plan.productId];
      }

      if (details == null) {
        return SubscriptionPurchaseResult(
          status: SubscriptionPurchaseStatus.error,
          isSimulated: false,
          errorMessage: T.t(
            'Produkt nie został jeszcze skonfigurowany w sklepie App Store.',
          ),
        );
      }

      final previous = _pendingPurchases.remove(plan.productId);
      if (previous != null && !previous.isCompleted) {
        previous.complete(
          SubscriptionPurchaseResult(
            status: SubscriptionPurchaseStatus.cancelled,
            activePlan: plan,
            isSimulated: false,
            errorMessage: T.t('Zakup został anulowany.'),
          ),
        );
      }

      _pendingApprovalProductIds.remove(plan.productId);
      final Completer<SubscriptionPurchaseResult> completer =
          Completer<SubscriptionPurchaseResult>();
      _pendingPurchases[plan.productId] = completer;

      final bool started = await _storeClient.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: details),
      );
      if (!started) {
        _pendingPurchases.remove(plan.productId);
        return SubscriptionPurchaseResult(
          status: SubscriptionPurchaseStatus.error,
          isSimulated: false,
          errorMessage: T.t(
            'Zakup nie został rozpoczęty w sklepie App Store.',
          ),
        );
      }

      return await completer.future.timeout(
        _purchaseStreamTimeout,
        onTimeout: () {
          _pendingPurchases.remove(plan.productId);
          final bool sawPending =
              _pendingApprovalProductIds.contains(plan.productId);
          return SubscriptionPurchaseResult(
            status: sawPending
                ? SubscriptionPurchaseStatus.pending
                : SubscriptionPurchaseStatus.error,
            activePlan: sawPending ? plan : null,
            isSimulated: false,
            errorMessage: sawPending
                ? T.t(
                    'Zakup oczekuje na zatwierdzenie w App Store (np. zgoda rodzica).',
                  )
                : T.t(
                    'Nie udało się zrealizować zakupu w App Store. Spróbuj ponownie.',
                  ),
          );
        },
      );
    } catch (error) {
      _pendingPurchases.remove(plan.productId);
      return SubscriptionPurchaseResult(
        status: SubscriptionPurchaseStatus.error,
        isSimulated: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<SubscriptionRestoreResult> restorePurchases() async {
    ensureListening();
    try {
      final bool available = await _storeClient.isAvailable();
      if (!available) {
        return SubscriptionRestoreResult(
          restored: false,
          isSimulated: false,
          errorMessage: T.t(
            'Sklep App Store / Google Play jest obecnie niedostępny na tym urządzeniu.',
          ),
        );
      }

      _failPendingRestore(null);
      _restoredPlansThisSession.clear();
      final Completer<SubscriptionRestoreResult> completer =
          Completer<SubscriptionRestoreResult>();
      _restoreCompleter = completer;

      _restoreTimer = Timer(_restoreSettleTimeout, _finalizeRestoreIfPending);
      await _storeClient.restorePurchases();

      return await completer.future;
    } catch (error) {
      _restoreTimer?.cancel();
      _restoreTimer = null;
      _restoreCompleter = null;
      return SubscriptionRestoreResult(
        restored: false,
        isSimulated: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final PurchaseDetails details in purchases) {
      switch (details.status) {
        case PurchaseStatus.pending:
          _pendingApprovalProductIds.add(details.productID);
          _emitUpdate(
            SubscriptionPurchaseResult(
              status: SubscriptionPurchaseStatus.pending,
              activePlan: _planForProductId(details.productID),
              transactionId: details.purchaseID,
              isSimulated: false,
            ),
          );

        case PurchaseStatus.purchased:
          _pendingApprovalProductIds.remove(details.productID);
          final PaywallPlan? verifiedPlan = _verifyPurchaseDetails(details);
          if (details.pendingCompletePurchase) {
            await _safeCompletePurchase(details);
          }
          final SubscriptionPurchaseResult result = verifiedPlan != null
              ? SubscriptionPurchaseResult(
                  status: SubscriptionPurchaseStatus.purchased,
                  activePlan: verifiedPlan,
                  transactionId: details.purchaseID,
                  isSimulated: false,
                )
              : SubscriptionPurchaseResult(
                  status: SubscriptionPurchaseStatus.error,
                  transactionId: details.purchaseID,
                  isSimulated: false,
                  errorMessage: T.t(
                    'Nie udało się zweryfikować produktu zakupu w App Store.',
                  ),
                );
          _resolvePendingPurchase(details.productID, result);
          _emitUpdate(result);

        case PurchaseStatus.restored:
          _pendingApprovalProductIds.remove(details.productID);
          final PaywallPlan? verifiedPlan = _verifyPurchaseDetails(details);
          if (details.pendingCompletePurchase) {
            await _safeCompletePurchase(details);
          }
          if (verifiedPlan != null) {
            _restoredPlansThisSession.add(verifiedPlan);
            final SubscriptionPurchaseResult result = SubscriptionPurchaseResult(
              status: SubscriptionPurchaseStatus.purchased,
              activePlan: verifiedPlan,
              transactionId: details.purchaseID,
              isSimulated: false,
              isRestoredTransaction: true,
            );
            _resolvePendingPurchase(details.productID, result);
            _emitUpdate(result);
            _rescheduleRestoreSettle();
          }

        case PurchaseStatus.error:
          _pendingApprovalProductIds.remove(details.productID);
          if (details.pendingCompletePurchase) {
            await _safeCompletePurchase(details);
          }
          final String msg = _friendlyStoreError(details.error);
          final SubscriptionPurchaseResult result = SubscriptionPurchaseResult(
            status: SubscriptionPurchaseStatus.error,
            activePlan: _planForProductId(details.productID),
            transactionId: details.purchaseID,
            isSimulated: false,
            errorMessage: msg,
          );
          _resolvePendingPurchase(details.productID, result);
          _failPendingRestore(msg);
          _emitUpdate(result);

        case PurchaseStatus.canceled:
          _pendingApprovalProductIds.remove(details.productID);
          if (details.pendingCompletePurchase) {
            await _safeCompletePurchase(details);
          }
          final SubscriptionPurchaseResult result = SubscriptionPurchaseResult(
            status: SubscriptionPurchaseStatus.cancelled,
            activePlan: _planForProductId(details.productID),
            transactionId: details.purchaseID,
            isSimulated: false,
            errorMessage: T.t('Zakup został anulowany.'),
          );
          _resolvePendingPurchase(details.productID, result);
          _emitUpdate(result);
      }
    }
  }

  PaywallPlan? _verifyPurchaseDetails(PurchaseDetails details) {
    final String id = details.productID.trim();
    if (!IapProducts.isKnownProductId(id)) {
      return null;
    }
    return _planForProductId(id);
  }

  PaywallPlan? _planForProductId(String productId) {
    final String normalized = productId.trim();
    for (final PaywallPlan plan in PaywallPlan.values) {
      if (plan.productId == normalized) {
        return plan;
      }
    }
    return null;
  }

  Future<void> _safeCompletePurchase(PurchaseDetails details) async {
    try {
      await _storeClient.completePurchase(details);
    } catch (_) {}
  }

  void _resolvePendingPurchase(
    String productId,
    SubscriptionPurchaseResult result,
  ) {
    final completer = _pendingPurchases.remove(productId);
    if (completer != null && !completer.isCompleted) {
      completer.complete(result);
    }
  }

  void _emitUpdate(SubscriptionPurchaseResult result) {
    if (!_updatesController.isClosed) {
      _updatesController.add(result);
    }
  }

  void _rescheduleRestoreSettle() {
    if (_restoreCompleter == null || _restoreCompleter!.isCompleted) return;
    _restoreTimer?.cancel();
    _restoreTimer = Timer(
      const Duration(milliseconds: 80),
      _finalizeRestoreIfPending,
    );
  }

  void _finalizeRestoreIfPending() {
    _restoreTimer?.cancel();
    _restoreTimer = null;
    final completer = _restoreCompleter;
    _restoreCompleter = null;
    if (completer == null || completer.isCompleted) return;

    if (_restoredPlansThisSession.isEmpty) {
      completer.complete(
        SubscriptionRestoreResult(
          restored: false,
          isSimulated: false,
          errorMessage: T.t(
            'Brak aktywnej subskrypcji lub wcześniejszych zakupów na tym koncie.',
          ),
        ),
      );
      return;
    }

    PaywallPlan best = _restoredPlansThisSession.first;
    for (final candidate in _restoredPlansThisSession.skip(1)) {
      if (_planPriority(candidate) > _planPriority(best)) {
        best = candidate;
      }
    }
    completer.complete(
      SubscriptionRestoreResult(
        restored: true,
        activePlan: best,
        isSimulated: false,
      ),
    );
  }

  void _failPendingRestore(String? errorMessage) {
    _restoreTimer?.cancel();
    _restoreTimer = null;
    final completer = _restoreCompleter;
    _restoreCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(
        SubscriptionRestoreResult(
          restored: false,
          isSimulated: false,
          errorMessage: errorMessage ??
              T.t(
                'Brak aktywnej subskrypcji lub wcześniejszych zakupów na tym koncie.',
              ),
        ),
      );
    }
  }

  int _planPriority(PaywallPlan plan) => switch (plan) {
        PaywallPlan.lifetime => 3,
        PaywallPlan.quarterly => 2,
        PaywallPlan.monthly => 1,
      };

  String _friendlyStoreError(IAPError? error) {
    final String raw = error?.message.trim() ?? '';
    if (raw.isNotEmpty) return raw;
    return T.t(
      'Nie udało się zrealizować zakupu w App Store. Spróbuj ponownie.',
    );
  }

  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  }) {
    ensureListening();
    return _storeClient.queryActiveEntitlement(now: now);
  }

  Future<void> dispose() async {
    _restoreTimer?.cancel();
    await _purchaseStreamSubscription?.cancel();
    _purchaseStreamSubscription = null;
    if (!_updatesController.isClosed) {
      await _updatesController.close();
    }
  }
}

/// Model dokumentu uprawnień B2C PRO z Firestore `users/{uid}/entitlements/pro`
/// synchronizującego zakupy App Store / Google Play / RevenueCat między urządzeniami.
@immutable
class CloudProEntitlementDocument {
  final String uid;
  final bool isPro;
  final String source;
  final String? productId;
  final List<String> licenseCategories;
  final String? schoolId;
  final DateTime? expiresAt;
  final DateTime? updatedAt;

  const CloudProEntitlementDocument({
    required this.uid,
    required this.isPro,
    required this.source,
    this.productId,
    this.licenseCategories = const <String>[],
    this.schoolId,
    this.expiresAt,
    this.updatedAt,
  });

  factory CloudProEntitlementDocument.fromMap(
    Map<String, dynamic> map, {
    String? fallbackUid,
  }) {
    final List<String> categories = <String>[];
    final Object? rawCats = map['licenseCategories'];
    if (rawCats is List) {
      for (final Object? item in rawCats) {
        if (item is String && item.trim().isNotEmpty) {
          categories.add(item.trim());
        }
      }
    }
    return CloudProEntitlementDocument(
      uid: (map['uid'] as String?)?.trim().isNotEmpty == true
          ? (map['uid'] as String).trim()
          : (fallbackUid ?? ''),
      isPro: map['isPro'] == true,
      source: (map['source'] as String? ?? 'none').trim(),
      productId: (map['productId'] as String?)?.trim(),
      licenseCategories: List<String>.unmodifiable(categories),
      schoolId: (map['schoolId'] as String?)?.trim(),
      expiresAt: _parseFirestoreTimestamp(map['expiresAt']),
      updatedAt: _parseFirestoreTimestamp(map['updatedAt']),
    );
  }

  static DateTime? _parseFirestoreTimestamp(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is num) {
      return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim());
    }
    return null;
  }

  bool get isLifetime => productId?.trim() == IapProducts.lifetimeId;

  bool isActiveAt(DateTime now) {
    if (!isPro) return false;
    if (isLifetime || expiresAt == null) return true;
    return now.isBefore(expiresAt!);
  }

  PaywallPlan resolvePlan() {
    final String normalized = productId?.trim() ?? '';
    for (final PaywallPlan plan in PaywallPlan.values) {
      if (plan.productId == normalized) return plan;
    }
    return PaywallPlan.quarterly;
  }

  EntitlementSource resolveEntitlementSource() {
    return switch (source) {
      'osk_voucher' => EntitlementSource.oskSchoolVoucher,
      'storekit' ||
      'google_play' ||
      'revenuecat' =>
        EntitlementSource.storeIap,
      _ => isPro ? EntitlementSource.storeIap : EntitlementSource.none,
    };
  }
}

/// Kontrakt odczytu i nasłuchu `users/{uid}/entitlements/pro` dla synchronizacji B2C PRO.
abstract interface class UserEntitlementCloudGateway {
  String? get currentUid;
  Stream<String?> watchAuthenticatedUid();
  Stream<CloudProEntitlementDocument?> watchProEntitlement(String uid);
  Future<CloudProEntitlementDocument?> fetchProEntitlement(String uid);
}

/// Produkcyjny adapter Cloud Firestore + FirebaseAuth dla `users/{uid}/entitlements/pro`.
class FirestoreUserEntitlementGateway implements UserEntitlementCloudGateway {
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;

  const FirestoreUserEntitlementGateway({
    FirebaseAuth? authOverride,
    FirebaseFirestore? firestoreOverride,
  })  : _authOverride = authOverride,
        _firestoreOverride = firestoreOverride;

  FirebaseAuth? get _auth => _authOverride ?? FirebaseBootstrap.authOrNull;
  FirebaseFirestore? get _db =>
      _firestoreOverride ?? FirebaseBootstrap.firestoreOrNull;

  @override
  String? get currentUid => _auth?.currentUser?.uid;

  @override
  Stream<String?> watchAuthenticatedUid() {
    final FirebaseAuth? auth = _auth;
    if (auth == null) {
      return const Stream<String?>.empty();
    }
    return auth.authStateChanges().map((User? user) => user?.uid);
  }

  @override
  Stream<CloudProEntitlementDocument?> watchProEntitlement(String uid) {
    final FirebaseFirestore? db = _db;
    final String cleanUid = uid.trim();
    if (db == null || cleanUid.isEmpty) {
      return const Stream<CloudProEntitlementDocument?>.empty();
    }
    return db
        .collection('users')
        .doc(cleanUid)
        .collection('entitlements')
        .doc('pro')
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snap) {
      if (!snap.exists || snap.data() == null) return null;
      return CloudProEntitlementDocument.fromMap(
        snap.data()!,
        fallbackUid: cleanUid,
      );
    });
  }

  @override
  Future<CloudProEntitlementDocument?> fetchProEntitlement(String uid) async {
    final FirebaseFirestore? db = _db;
    final String cleanUid = uid.trim();
    if (db == null || cleanUid.isEmpty) return null;
    final DocumentSnapshot<Map<String, dynamic>> snap = await db
        .collection('users')
        .doc(cleanUid)
        .collection('entitlements')
        .doc('pro')
        .get();
    if (!snap.exists || snap.data() == null) return null;
    return CloudProEntitlementDocument.fromMap(
      snap.data()!,
      fallbackUid: cleanUid,
    );
  }
}

/// Produkcyjna bramka StoreKit / Google Play oparta o pakiet `in_app_purchase`.
class StoreKitRevenueCatGatewayAdapter implements SubscriptionBillingGateway {
  final String? revenueCatApiKey;
  final StoreKitBillingRuntime? _customRuntime;

  const StoreKitRevenueCatGatewayAdapter({this.revenueCatApiKey})
      : _customRuntime = null;

  const StoreKitRevenueCatGatewayAdapter._withRuntime({
    this.revenueCatApiKey,
    StoreKitBillingRuntime? customRuntime,
  }) : _customRuntime = customRuntime;

  StoreKitRevenueCatGatewayAdapter copyWithRevenueCatApiKey(String? apiKey) {
    return StoreKitRevenueCatGatewayAdapter._withRuntime(
      revenueCatApiKey: apiKey,
      customRuntime: _customRuntime,
    );
  }

  bool get hasConfiguredApiKey => (revenueCatApiKey?.trim().isNotEmpty ?? false);

  StoreKitRevenueCatGatewayAdapter.withClient(
    IapStoreClient storeClient, {
    this.revenueCatApiKey,
    Duration restoreSettleTimeout = const Duration(milliseconds: 900),
    Duration purchaseStreamTimeout = const Duration(seconds: 60),
  }) : _customRuntime = StoreKitBillingRuntime(
          storeClient: storeClient,
          restoreSettleTimeout: restoreSettleTimeout,
          purchaseStreamTimeout: purchaseStreamTimeout,
        );

  StoreKitBillingRuntime get _runtime =>
      _customRuntime ?? StoreKitBillingRuntime.shared;

  @override
  bool get isSimulationMode => false;

  @override
  Stream<SubscriptionPurchaseResult> get purchaseUpdates {
    _runtime.ensureListening();
    return _runtime.purchaseUpdates;
  }

  @override
  Future<List<SubscriptionProductOffer>> fetchOfferings() =>
      _runtime.fetchOfferings();

  @override
  Future<SubscriptionPurchaseResult> purchase(PaywallPlan plan) =>
      _runtime.purchase(plan);

  @override
  Future<SubscriptionRestoreResult> restorePurchases() =>
      _runtime.restorePurchases();

  @override
  Future<SubscriptionEntitlementSnapshot> queryActiveEntitlement({
    DateTime? now,
  }) =>
      _runtime.queryActiveEntitlement(now: now);

  Future<void> dispose() async {
    if (_customRuntime != null) {
      await _customRuntime.dispose();
    }
  }
}

/// Źródło aktywnych uprawnień PRO użytkownika (IAP ze sklepu vs Voucher B2B OSK).
enum EntitlementSource {
  none,
  storeIap,
  oskSchoolVoucher,
  developerSimulation,
}

/// Niemodyfikowalny stan subskrypcji i limitów Freemium użytkownika.
@immutable
class SubscriptionState {
  final bool isProUser;
  final PaywallPlan? activePlan;
  final EntitlementSource entitlementSource;
  final String? activeOskSchoolName;
  final DateTime? oskVoucherExpiresAt;
  final int dailyFreeExamsUsedToday;
  final String lastExamDateKey;
  final Map<ProTrialFeature, int> featureTrialsUsed;
  final Map<int, Set<int>> lockedCategoryPreviewQuestionIds;
  final Map<PaywallPlan, SubscriptionProductOffer> offerings;
  final bool hasPendingPurchase;
  final bool isDeveloperSimulationEnabled;
  final bool isProcessingBilling;

  const SubscriptionState({
    this.isProUser = false,
    this.activePlan,
    this.entitlementSource = EntitlementSource.none,
    this.activeOskSchoolName,
    this.oskVoucherExpiresAt,
    this.dailyFreeExamsUsedToday = 0,
    this.lastExamDateKey = '',
    this.featureTrialsUsed = const <ProTrialFeature, int>{},
    this.lockedCategoryPreviewQuestionIds = const <int, Set<int>>{},
    this.offerings = const <PaywallPlan, SubscriptionProductOffer>{},
    this.hasPendingPurchase = false,
    this.isDeveloperSimulationEnabled = false,
    this.isProcessingBilling = false,
  });

  /// Etykieta ceny z App Store (`queryProductDetails`) lub bezpieczny fallback PL.
  String displayPriceFor(PaywallPlan plan) {
    final offer = offerings[plan];
    if (offer != null && !offer.isFallback && offer.localizedPrice.isNotEmpty) {
      return offer.localizedPrice;
    }
    return T.t(plan.priceKey);
  }

  /// Czy dział o indeksie [categoryIndex] (0-based) należy do darmowej puli (działy 1–3).
  static bool isFreeCategoryIndex(int categoryIndex) =>
      categoryIndex >= 0 &&
      categoryIndex < SubscriptionLimits.freeThematicCategoryCount;

  /// Czy dany dział tematyczny posiada ikonę kłódki PRO dla aktualnego użytkownika.
  bool isCategoryLocked(int categoryIndex) =>
      !isProUser && categoryIndex >= SubscriptionLimits.freeThematicCategoryCount;

  /// Pozostała liczba darmowych egzaminów państwowych na dziś (`0` lub `1`, dla PRO bez limitu).
  int get remainingFreeExamsToday => isProUser
      ? 999
      : math.max(
          0,
          SubscriptionLimits.freeDailyExamsPerDay - dailyFreeExamsUsedToday,
        );

  /// Pozostała liczba darmowych użyć próbnych wybranej funkcji PRO (startowo `3`).
  int remainingTrialsFor(ProTrialFeature feature) => isProUser
      ? 999
      : math.max(
          0,
          SubscriptionLimits.freeFeatureTrialsCount -
              (featureTrialsUsed[feature] ?? 0),
        );

  /// Liczba unikalnych pytań próbnych rozwiązanych dotąd w dziale PRO o indeksie [categoryIndex].
  int previewQuestionsUsedInCategory(int categoryIndex) =>
      lockedCategoryPreviewQuestionIds[categoryIndex]?.length ?? 0;

  /// Pozostała liczba darmowych pytań próbnych (`0..5`) w zablokowanym dziale `4–22`.
  int remainingPreviewQuestionsForCategory(int categoryIndex) {
    if (isProUser || !isCategoryLocked(categoryIndex)) {
      return 999;
    }
    return math.max(
      0,
      SubscriptionLimits.freeLockedCategoryPreviewQuestions -
          previewQuestionsUsedInCategory(categoryIndex),
    );
  }

  /// Czy użytkownik może jeszcze rozpocząć / kontynuować darmowy podgląd działu [categoryIndex].
  bool canOpenCategory(int categoryIndex) =>
      isProUser ||
      !isCategoryLocked(categoryIndex) ||
      remainingPreviewQuestionsForCategory(categoryIndex) > 0;

  /// Czy użytkownik posiada aktywny voucher ze szkoły jazdy (OSK).
  bool get hasOskVoucher =>
      entitlementSource == EntitlementSource.oskSchoolVoucher ||
      (oskVoucherExpiresAt != null &&
          DateTime.now().isBefore(oskVoucherExpiresAt!));

  SubscriptionState copyWith({
    bool? isProUser,
    PaywallPlan? activePlan,
    bool clearActivePlan = false,
    EntitlementSource? entitlementSource,
    String? activeOskSchoolName,
    bool clearActiveOskSchoolName = false,
    DateTime? oskVoucherExpiresAt,
    bool clearOskVoucherExpiresAt = false,
    int? dailyFreeExamsUsedToday,
    String? lastExamDateKey,
    Map<ProTrialFeature, int>? featureTrialsUsed,
    Map<int, Set<int>>? lockedCategoryPreviewQuestionIds,
    Map<PaywallPlan, SubscriptionProductOffer>? offerings,
    bool? hasPendingPurchase,
    bool? isDeveloperSimulationEnabled,
    bool? isProcessingBilling,
  }) {
    return SubscriptionState(
      isProUser: isProUser ?? this.isProUser,
      activePlan: clearActivePlan ? null : (activePlan ?? this.activePlan),
      entitlementSource: entitlementSource ?? this.entitlementSource,
      activeOskSchoolName: clearActiveOskSchoolName
          ? null
          : (activeOskSchoolName ?? this.activeOskSchoolName),
      oskVoucherExpiresAt: clearOskVoucherExpiresAt
          ? null
          : (oskVoucherExpiresAt ?? this.oskVoucherExpiresAt),
      dailyFreeExamsUsedToday:
          dailyFreeExamsUsedToday ?? this.dailyFreeExamsUsedToday,
      lastExamDateKey: lastExamDateKey ?? this.lastExamDateKey,
      featureTrialsUsed: featureTrialsUsed ?? this.featureTrialsUsed,
      lockedCategoryPreviewQuestionIds: lockedCategoryPreviewQuestionIds ??
          this.lockedCategoryPreviewQuestionIds,
      offerings: offerings ?? this.offerings,
      hasPendingPurchase: hasPendingPurchase ?? this.hasPendingPurchase,
      isDeveloperSimulationEnabled:
          isDeveloperSimulationEnabled ?? this.isDeveloperSimulationEnabled,
      isProcessingBilling: isProcessingBilling ?? this.isProcessingBilling,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SubscriptionState) return false;
    if (other.isProUser != isProUser ||
        other.activePlan != activePlan ||
        other.entitlementSource != entitlementSource ||
        other.activeOskSchoolName != activeOskSchoolName ||
        other.oskVoucherExpiresAt != oskVoucherExpiresAt ||
        other.dailyFreeExamsUsedToday != dailyFreeExamsUsedToday ||
        other.lastExamDateKey != lastExamDateKey ||
        other.hasPendingPurchase != hasPendingPurchase ||
        other.isDeveloperSimulationEnabled != isDeveloperSimulationEnabled ||
        other.isProcessingBilling != isProcessingBilling ||
        other.offerings.length != offerings.length) {
      return false;
    }
    for (final entry in offerings.entries) {
      final otherOffer = other.offerings[entry.key];
      if (otherOffer == null ||
          otherOffer.localizedPrice != entry.value.localizedPrice ||
          otherOffer.isFallback != entry.value.isFallback) {
        return false;
      }
    }
    for (final feature in ProTrialFeature.values) {
      if ((other.featureTrialsUsed[feature] ?? 0) !=
          (featureTrialsUsed[feature] ?? 0)) {
        return false;
      }
    }
    if (other.lockedCategoryPreviewQuestionIds.length !=
        lockedCategoryPreviewQuestionIds.length) {
      return false;
    }
    for (final entry in lockedCategoryPreviewQuestionIds.entries) {
      final otherSet = other.lockedCategoryPreviewQuestionIds[entry.key];
      if (otherSet == null ||
          otherSet.length != entry.value.length ||
          !otherSet.containsAll(entry.value)) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        isProUser,
        activePlan,
        entitlementSource,
        activeOskSchoolName,
        oskVoucherExpiresAt,
        dailyFreeExamsUsedToday,
        lastExamDateKey,
        hasPendingPurchase,
        offerings.length,
        isDeveloperSimulationEnabled,
        isProcessingBilling,
        Object.hashAll(
          ProTrialFeature.values
              .map((f) => Object.hash(f, featureTrialsUsed[f] ?? 0)),
        ),
        lockedCategoryPreviewQuestionIds.length,
      );
}

PaywallPlan? _parsePaywallPlan(String? name) {
  if (name == null || name.isEmpty) return null;
  for (final plan in PaywallPlan.values) {
    if (plan.name == name) return plan;
  }
  return null;
}

EntitlementSource? _parseEntitlementSource(String? name) {
  if (name == null || name.isEmpty) return null;
  for (final source in EntitlementSource.values) {
    if (source.name == name) return source;
  }
  return null;
}

typedef SubscriptionClock = DateTime Function();

/// Provider aktualnego czasu (możliwy do podmiany w testach resetu dobowego).
final subscriptionClockProvider = Provider<SubscriptionClock>(
  (ref) => DateTime.now,
);

/// Tworzy domyślną bramkę płatności: produkcyjny StoreKit w buildach Release/Profile
/// (lub `--dart-define=USE_STOREKIT=true`) oraz symulator dev w trybie debug/testów.
SubscriptionBillingGateway createDefaultSubscriptionBillingGateway({
  SharedPreferences? prefs,
  String? remoteConfigRevenueCatKey,
}) {
  // Produkcja: zawsze prawdziwy StoreKit / Google Play Billing (także Debug).
  // Symulator tylko w `flutter test` lub jawnie: --dart-define=USE_SIMULATED_BILLING=true.
  const bool forceSimulated = bool.fromEnvironment('USE_SIMULATED_BILLING');
  if (forceSimulated || PlatformEnv.isFlutterTest) {
    return SimulatedSubscriptionBillingGateway(prefs: prefs);
  }
  final String? resolvedRevenueCatKey = SubscriptionService.resolveRevenueCatApiKey(
    prefs: prefs,
    remoteConfigKey: remoteConfigRevenueCatKey,
  );
  return StoreKitRevenueCatGatewayAdapter(
    revenueCatApiKey: resolvedRevenueCatKey,
  );
}

/// Provider bramki płatności (domyślnie StoreKit w Release lub symulacja dev w Debug).
final subscriptionBillingGatewayProvider =
    Provider<SubscriptionBillingGateway>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return createDefaultSubscriptionBillingGateway(prefs: prefs);
});

/// Główny provider Riverpod zarządzający statusem PRO i bramkami Freemium.
final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(
  SubscriptionNotifier.new,
);

/// Współdzielony serwis subskrypcji i miękkich bramek Freemium
/// (synchronizowany z [SubscriptionNotifier] oraz dostępny z ekranów bez `ProviderScope`).
class SubscriptionService extends ChangeNotifier {
  static const String envRevenueCatApiKey =
      String.fromEnvironment('REVENUECAT_API_KEY');
  static const String envRevenueCatIosApiKey =
      String.fromEnvironment('REVENUECAT_IOS_API_KEY');
  static const String envRevenueCatAndroidApiKey =
      String.fromEnvironment('REVENUECAT_ANDROID_API_KEY');

  static const String keyRemoteConfigRevenueCatIos =
      'sub_rc_api_key_ios_v1';
  static const String keyRemoteConfigRevenueCatAndroid =
      'sub_rc_api_key_android_v1';
  static const String keyRemoteConfigRevenueCatFallback =
      'sub_rc_api_key_fallback_v1';
  static const String keyCloudProActive = 'sub_cloud_pro_active_v1';
  static const String keyCloudProExpiresAtMs = 'sub_cloud_pro_expires_at_ms_v1';

  static const String keyIsProUser = 'sub_is_pro_user_v1';
  static const String keyActivePlan = 'sub_active_plan_v1';
  static const String keyEntitlementSource = 'sub_entitlement_source_v1';
  static const String keyActiveOskSchoolName = 'sub_active_osk_school_name_v1';
  static const String keyDailyExamDate = 'sub_daily_exam_date_v1';
  static const String keyDailyExamsUsed = 'sub_daily_exams_used_v1';
  static const String keyLockedCatPreviews = 'sub_locked_cat_preview_v1';
  static const String keyDevSimEnabled = 'sub_dev_sim_enabled_v1';
  static const String keyProExpiresAtMs = 'sub_pro_expires_at_ms_v1';
  static const String keyOskVoucherExpiresAtMs = 'sub_osk_voucher_expires_at_ms_v1';

  static final SubscriptionService instance = SubscriptionService._internal();

  SubscriptionService._internal();

  /// Rozwiązuje klucz StoreKit 2 / Google Play / RevenueCat z `--dart-define`
  /// (`REVENUECAT_API_KEY`, `REVENUECAT_IOS_API_KEY`, `REVENUECAT_ANDROID_API_KEY`)
  /// lub z wartości dostarczonych przez Firebase Remote Config.
  static String? resolveRevenueCatApiKey({
    SharedPreferences? prefs,
    String? remoteConfigKey,
  }) {
    final String? override = remoteConfigKey?.trim();
    if (override != null && override.isNotEmpty) {
      return override;
    }
    if (PlatformEnv.isIOS) {
      final String? rcIos =
          prefs?.getString(keyRemoteConfigRevenueCatIos)?.trim();
      if (rcIos != null && rcIos.isNotEmpty) return rcIos;
      if (envRevenueCatIosApiKey.trim().isNotEmpty) {
        return envRevenueCatIosApiKey.trim();
      }
    } else if (PlatformEnv.isAndroid) {
      final String? rcAndroid =
          prefs?.getString(keyRemoteConfigRevenueCatAndroid)?.trim();
      if (rcAndroid != null && rcAndroid.isNotEmpty) return rcAndroid;
      if (envRevenueCatAndroidApiKey.trim().isNotEmpty) {
        return envRevenueCatAndroidApiKey.trim();
      }
    }
    final String? rcFallback =
        prefs?.getString(keyRemoteConfigRevenueCatFallback)?.trim();
    if (rcFallback != null && rcFallback.isNotEmpty) {
      return rcFallback;
    }
    if (envRevenueCatApiKey.trim().isNotEmpty) {
      return envRevenueCatApiKey.trim();
    }
    return null;
  }

  SharedPreferences? _prefs;
  SubscriptionBillingGateway _gateway = createDefaultSubscriptionBillingGateway();
  StreamSubscription<SubscriptionPurchaseResult>? _gatewayPurchaseSub;
  UserEntitlementCloudGateway? _cloudEntitlementGateway;
  StreamSubscription<String?>? _authUidSub;
  StreamSubscription<CloudProEntitlementDocument?>? _cloudEntitlementSub;
  String? _listeningUid;
  CloudProEntitlementDocument? _lastCloudEntitlement;
  SubscriptionClock _clock = DateTime.now;
  SubscriptionState _state = const SubscriptionState();

  /// Bieżący niemodyfikowalny stan subskrypcji i limitów.
  SubscriptionState get state => _state;

  /// Aktualna bramka płatności (`in_app_purchase` / `RevenueCat` / symulator).
  SubscriptionBillingGateway get billingGateway => _gateway;

  /// Skonfigurowany klucz RevenueCat (z `--dart-define` lub Remote Config).
  String? get configuredRevenueCatApiKey {
    if (_gateway case final StoreKitRevenueCatGatewayAdapter adapter) {
      if (adapter.hasConfiguredApiKey) {
        return adapter.revenueCatApiKey?.trim();
      }
    }
    return resolveRevenueCatApiKey(prefs: _prefs);
  }

  String _todayKey() {
    final now = _clock();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Konfiguruje zależności, uruchamia nasłuch `purchaseStream` oraz nasłuch
  /// Firestore `users/{uid}/entitlements/pro` i synchronizuje stan z [prefs].
  void configure({
    SharedPreferences? prefs,
    SubscriptionBillingGateway? gateway,
    SubscriptionClock? clock,
    UserEntitlementCloudGateway? cloudEntitlementGateway,
  }) {
    if (clock != null) {
      _clock = clock;
    }
    if (gateway != null && !identical(gateway, _gateway)) {
      _gateway = gateway;
      _attachGatewayStreamListener();
    } else if (_gatewayPurchaseSub == null) {
      _attachGatewayStreamListener();
    }
    if (_gateway case final SimulatedSubscriptionBillingGateway sim) {
      sim.attachPrefs(prefs ?? _prefs);
    }
    if (prefs != null) {
      loadFromPrefs(prefs);
    }
    if (cloudEntitlementGateway != null || FirebaseBootstrap.isAvailable) {
      startCloudEntitlementSync(cloudGateway: cloudEntitlementGateway);
    }
  }

  /// Aktualizuje klucz RevenueCat z Firebase Remote Config i odświeża bramkę StoreKit/Play.
  Future<void> configureRevenueCatFromRemoteConfig({
    String? iosApiKey,
    String? androidApiKey,
    String? fallbackApiKey,
  }) async {
    await _resolvePrefs();
    final SharedPreferences? prefs = _prefs;
    if (prefs != null) {
      if (iosApiKey != null && iosApiKey.trim().isNotEmpty) {
        await prefs.setString(keyRemoteConfigRevenueCatIos, iosApiKey.trim());
      }
      if (androidApiKey != null && androidApiKey.trim().isNotEmpty) {
        await prefs.setString(
          keyRemoteConfigRevenueCatAndroid,
          androidApiKey.trim(),
        );
      }
      if (fallbackApiKey != null && fallbackApiKey.trim().isNotEmpty) {
        await prefs.setString(
          keyRemoteConfigRevenueCatFallback,
          fallbackApiKey.trim(),
        );
      }
    }

    final String? resolvedKey = resolveRevenueCatApiKey(prefs: prefs);
    if (_gateway case final StoreKitRevenueCatGatewayAdapter adapter) {
      if (adapter.revenueCatApiKey != resolvedKey) {
        _gateway = adapter.copyWithRevenueCatApiKey(resolvedKey);
        _attachGatewayStreamListener();
      }
    }
  }

  /// Uruchamia nasłuch zmian konta Firebase Auth oraz dokumentu
  /// `users/{uid}/entitlements/pro` w celu synchronizacji B2C PRO między urządzeniami.
  void startCloudEntitlementSync({
    UserEntitlementCloudGateway? cloudGateway,
  }) {
    final UserEntitlementCloudGateway? nextGateway = cloudGateway ??
        _cloudEntitlementGateway ??
        (FirebaseBootstrap.isAvailable
            ? const FirestoreUserEntitlementGateway()
            : null);
    if (nextGateway == null) return;

    final bool gatewayChanged = !identical(nextGateway, _cloudEntitlementGateway);
    _cloudEntitlementGateway = nextGateway;

    if (gatewayChanged || _authUidSub == null) {
      unawaited(_authUidSub?.cancel());
      _authUidSub = nextGateway.watchAuthenticatedUid().listen(
        _bindCloudEntitlementListenerForUid,
        onError: (_) {},
      );
      _bindCloudEntitlementListenerForUid(nextGateway.currentUid);
    }
  }

  void _bindCloudEntitlementListenerForUid(String? rawUid) {
    final String? cleanUid =
        rawUid != null && rawUid.trim().isNotEmpty ? rawUid.trim() : null;
    if (_listeningUid == cleanUid && _cloudEntitlementSub != null) {
      return;
    }
    unawaited(_cloudEntitlementSub?.cancel());
    _cloudEntitlementSub = null;
    _listeningUid = cleanUid;
    if (cleanUid == null) {
      _lastCloudEntitlement = null;
      return;
    }
    final UserEntitlementCloudGateway? gateway = _cloudEntitlementGateway;
    if (gateway == null) return;
    _cloudEntitlementSub = gateway.watchProEntitlement(cleanUid).listen(
      (CloudProEntitlementDocument? doc) {
        unawaited(applyCloudEntitlementDocument(doc));
      },
      onError: (_) {},
    );
  }

  /// Ręcznie pobiera dokument `users/{uid}/entitlements/pro` i aktualizuje lokalny stan PRO.
  Future<void> syncEntitlementsFromCloud() async {
    await _resolvePrefs();
    final UserEntitlementCloudGateway? gateway = _cloudEntitlementGateway ??
        (FirebaseBootstrap.isAvailable
            ? const FirestoreUserEntitlementGateway()
            : null);
    if (gateway == null) return;
    final String? uid = gateway.currentUid ?? _listeningUid;
    if (uid == null || uid.isEmpty) return;
    try {
      final CloudProEntitlementDocument? doc =
          await gateway.fetchProEntitlement(uid);
      await applyCloudEntitlementDocument(doc);
    } catch (_) {}
  }

  /// Aplikuje stan dokumentu `users/{uid}/entitlements/pro` z Firestore.
  Future<void> applyCloudEntitlementDocument(
    CloudProEntitlementDocument? doc,
  ) async {
    await _resolvePrefs();
    _lastCloudEntitlement = doc;
    final SharedPreferences? prefs = _prefs;
    if (doc == null) {
      return;
    }

    final DateTime now = _clock();
    if (doc.isActiveAt(now)) {
      final EntitlementSource source = doc.resolveEntitlementSource();
      final PaywallPlan plan = doc.resolvePlan();
      if (source == EntitlementSource.oskSchoolVoucher) {
        final bool keepStoreIap = _state.isProUser &&
            _state.entitlementSource == EntitlementSource.storeIap;
        if (!keepStoreIap) {
          await _activateProEntitlement(
            plan,
            source: EntitlementSource.oskSchoolVoucher,
            oskVoucherExpiresAt: doc.expiresAt,
          );
          if (prefs != null && doc.expiresAt != null) {
            final int expMs = doc.expiresAt!.millisecondsSinceEpoch;
            await prefs.setInt(keyOskVoucherExpiresAtMs, expMs);
            await prefs.setInt(keyProExpiresAtMs, expMs);
          }
        }
        return;
      }

      if (source == EntitlementSource.storeIap) {
        await _activateProEntitlement(plan, source: EntitlementSource.storeIap);
        if (prefs != null) {
          await prefs.setBool(keyCloudProActive, true);
          if (doc.isLifetime || doc.expiresAt == null) {
            await prefs.remove(keyProExpiresAtMs);
            await prefs.remove(keyCloudProExpiresAtMs);
          } else {
            final int expMs = doc.expiresAt!.millisecondsSinceEpoch;
            await prefs.setInt(keyProExpiresAtMs, expMs);
            await prefs.setInt(keyCloudProExpiresAtMs, expMs);
          }
        }
      }
      return;
    }

    // Dokument istnieje, ale jest nieaktywny/wygasły.
    if (prefs != null) {
      await prefs.setBool(keyCloudProActive, false);
      await prefs.remove(keyCloudProExpiresAtMs);
    }

    final int? voucherExpMs = prefs?.getInt(keyOskVoucherExpiresAtMs);
    final DateTime? voucherExp = _state.oskVoucherExpiresAt ??
        (voucherExpMs != null
            ? DateTime.fromMillisecondsSinceEpoch(voucherExpMs)
            : null);
    final bool hasValidVoucher = voucherExp != null && now.isBefore(voucherExp);

    if (doc.source == 'osk_voucher') {
      if (!hasValidVoucher &&
          _state.isProUser &&
          _state.entitlementSource == EntitlementSource.oskSchoolVoucher) {
        await _revokeProToFree();
      }
      return;
    }

    if (_state.isProUser &&
        _state.entitlementSource == EntitlementSource.storeIap) {
      if (hasValidVoucher) {
        await _activateProEntitlement(
          _state.activePlan ?? PaywallPlan.quarterly,
          source: EntitlementSource.oskSchoolVoucher,
          oskVoucherExpiresAt: voucherExp,
        );
      } else if (!doc.isPro) {
        await _revokeProToFree();
      }
    }
  }

  bool _hasActiveCloudB2cPro(DateTime now) {
    final CloudProEntitlementDocument? cached = _lastCloudEntitlement;
    if (cached != null &&
        cached.resolveEntitlementSource() == EntitlementSource.storeIap &&
        cached.isActiveAt(now)) {
      return true;
    }
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return false;
    final bool cloudFlag = prefs.getBool(keyCloudProActive) ?? false;
    if (!cloudFlag) return false;
    final int? expMs = prefs.getInt(keyCloudProExpiresAtMs);
    if (expMs == null) return true;
    return now.millisecondsSinceEpoch < expMs;
  }

  Future<void> _revokeProToFree() async {
    _setState(
      _state.copyWith(
        isProUser: false,
        clearActivePlan: true,
        entitlementSource: EntitlementSource.none,
      ),
    );
    final SharedPreferences? prefs = _prefs;
    if (prefs != null) {
      await prefs.setBool(keyIsProUser, false);
      await prefs.remove(keyActivePlan);
      await prefs.remove(keyProExpiresAtMs);
      await prefs.setString(
        keyEntitlementSource,
        EntitlementSource.none.name,
      );
    }
  }

  /// Zatrzymuje nasłuchy chmurowe (do izolacji testów jednostkowych).
  @visibleForTesting
  Future<void> stopCloudEntitlementSync() async {
    await _cloudEntitlementSub?.cancel();
    _cloudEntitlementSub = null;
    await _authUidSub?.cancel();
    _authUidSub = null;
    _listeningUid = null;
    _lastCloudEntitlement = null;
    _cloudEntitlementGateway = null;
  }

  void _attachGatewayStreamListener() {
    unawaited(_gatewayPurchaseSub?.cancel());
    _gatewayPurchaseSub = _gateway.purchaseUpdates.listen(
      _handleGatewayPurchaseUpdate,
    );
  }

  Future<void> _handleGatewayPurchaseUpdate(
    SubscriptionPurchaseResult event,
  ) async {
    switch (event.status) {
      case SubscriptionPurchaseStatus.pending:
        _setState(
          _state.copyWith(
            hasPendingPurchase: true,
            isProcessingBilling: false,
          ),
        );
      case SubscriptionPurchaseStatus.purchased:
        final PaywallPlan unlockedPlan = event.activePlan ?? PaywallPlan.quarterly;
        await _activateProEntitlement(unlockedPlan);
      case SubscriptionPurchaseStatus.cancelled:
      case SubscriptionPurchaseStatus.error:
        _setState(
          _state.copyWith(
            hasPendingPurchase: false,
            isProcessingBilling: false,
          ),
        );
    }
  }

  /// Cicho synchronizuje uprawnienia PRO ze sklepem (start aplikacji / wznowienie).
  /// Gdy sklep jest nieosiągalny, zachowuje ważny stan offline.
  /// Jeśli sklep zwraca brak zakupu IAP (`activePlan: null`), nie odbiera PRO
  /// użytkownikowi z ważnym pakietem B2B `EntitlementSource.oskSchoolVoucher`.
  Future<void> syncEntitlementsFromStore() async {
    await _resolvePrefs();
    try {
      final SubscriptionEntitlementSnapshot snap =
          await _gateway.queryActiveEntitlement(now: _clock());
      if (!snap.isAuthoritative) return;
      final prefs = _prefs;
      final PaywallPlan? plan = snap.activePlan;
      if (plan != null) {
        await _activateProEntitlement(
          plan,
          source: EntitlementSource.storeIap,
        );
        if (prefs != null) {
          final DateTime? exp = snap.expiresAt;
          if (exp == null) {
            await prefs.remove(keyProExpiresAtMs);
          } else {
            await prefs.setInt(keyProExpiresAtMs, exp.millisecondsSinceEpoch);
          }
        }
      } else {
        await syncEntitlementsFromCloud();
        if (_hasActiveCloudB2cPro(_clock())) {
          return;
        }
        final int? voucherExpMs = prefs?.getInt(keyOskVoucherExpiresAtMs);
        final DateTime? voucherExp = _state.oskVoucherExpiresAt ??
            (voucherExpMs != null
                ? DateTime.fromMillisecondsSinceEpoch(voucherExpMs)
                : null);
        final bool hasActiveVoucher =
            voucherExp != null && _clock().isBefore(voucherExp);

        if (hasActiveVoucher) {
          if (!_state.isProUser ||
              _state.entitlementSource != EntitlementSource.oskSchoolVoucher) {
            final PaywallPlan fallbackVoucherPlan =
                _state.activePlan ?? PaywallPlan.quarterly;
            _setState(
              _state.copyWith(
                isProUser: true,
                activePlan: fallbackVoucherPlan,
                entitlementSource: EntitlementSource.oskSchoolVoucher,
                oskVoucherExpiresAt: voucherExp,
              ),
            );
            if (prefs != null) {
              await prefs.setBool(keyIsProUser, true);
              await prefs.setString(keyActivePlan, fallbackVoucherPlan.name);
              await prefs.setString(
                keyEntitlementSource,
                EntitlementSource.oskSchoolVoucher.name,
              );
            }
          }
        } else if (_state.isProUser &&
            (_state.entitlementSource == EntitlementSource.oskSchoolVoucher ||
                !_gateway.isSimulationMode)) {
          await _revokeProToFree();
        }
      }
    } catch (_) {}
  }

  Future<void> _activateProEntitlement(
    PaywallPlan plan, {
    EntitlementSource source = EntitlementSource.storeIap,
    String? activeOskSchoolName,
    DateTime? oskVoucherExpiresAt,
  }) async {
    _setState(
      _state.copyWith(
        isProUser: true,
        activePlan: plan,
        entitlementSource: source,
        activeOskSchoolName: activeOskSchoolName,
        oskVoucherExpiresAt: oskVoucherExpiresAt,
        hasPendingPurchase: false,
        isProcessingBilling: false,
      ),
    );
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setBool(keyIsProUser, true);
      await prefs.setString(keyActivePlan, plan.name);
      await prefs.setString(keyEntitlementSource, source.name);
      if (activeOskSchoolName != null && activeOskSchoolName.trim().isNotEmpty) {
        await prefs.setString(keyActiveOskSchoolName, activeOskSchoolName.trim());
      }
    }
  }

  /// Odblokowuje pełny dostęp PRO na określoną liczbę dni z tytułu aktywacji Vouchera OSK.
  Future<DateTime> activateOskVoucherEntitlement({
    required int durationDays,
    String? schoolName,
    DateTime? now,
  }) async {
    await _resolvePrefs();
    final DateTime referenceNow = now ?? _clock();
    final DateTime expiresAt =
        referenceNow.add(Duration(days: durationDays.clamp(1, 3650)));
    final PaywallPlan plan = durationDays <= 31
        ? PaywallPlan.monthly
        : PaywallPlan.quarterly;
    final String? normalizedSchoolName =
        schoolName != null && schoolName.trim().isNotEmpty
            ? schoolName.trim()
            : _state.activeOskSchoolName;

    final bool keepStoreIap =
        _state.isProUser && _state.entitlementSource == EntitlementSource.storeIap;

    if (keepStoreIap) {
      _setState(
        _state.copyWith(
          activeOskSchoolName: normalizedSchoolName,
          oskVoucherExpiresAt: expiresAt,
        ),
      );
    } else {
      await _activateProEntitlement(
        plan,
        source: EntitlementSource.oskSchoolVoucher,
        activeOskSchoolName: normalizedSchoolName,
        oskVoucherExpiresAt: expiresAt,
      );
    }

    final prefs = _prefs;
    if (prefs != null) {
      final int expMs = expiresAt.millisecondsSinceEpoch;
      if (!keepStoreIap) {
        await prefs.setInt(keyProExpiresAtMs, expMs);
      }
      await prefs.setInt(keyOskVoucherExpiresAtMs, expMs);
      if (normalizedSchoolName != null) {
        await prefs.setString(keyActiveOskSchoolName, normalizedSchoolName);
      }
    }
    return expiresAt;
  }

  /// Pobiera aktualne oferty cenowe z App Store (`queryProductDetails`)
  /// z automatycznym fallbackiem do lokalnych cen PL w razie braku sieci.
  Future<List<SubscriptionProductOffer>> refreshOfferings() async {
    try {
      final List<SubscriptionProductOffer> fetched =
          await _gateway.fetchOfferings();
      final Map<PaywallPlan, SubscriptionProductOffer> mapped =
          <PaywallPlan, SubscriptionProductOffer>{
        for (final SubscriptionProductOffer offer in fetched) offer.plan: offer,
      };
      _setState(
        _state.copyWith(
          offerings: Map<PaywallPlan, SubscriptionProductOffer>.unmodifiable(
            mapped,
          ),
        ),
      );
      return fetched;
    } catch (_) {
      final List<SubscriptionProductOffer> fallback = <SubscriptionProductOffer>[
        for (final PaywallPlan plan in PaywallPlan.values)
          SubscriptionProductOffer.fallbackForPlan(plan),
      ];
      _setState(
        _state.copyWith(
          offerings: Map<PaywallPlan, SubscriptionProductOffer>.unmodifiable({
            for (final offer in fallback) offer.plan: offer,
          }),
        ),
      );
      return fallback;
    }
  }

  /// Zapewnia wczytanie [SharedPreferences], jeśli nie wstrzyknięto go wcześniej.
  Future<void> ensureLoaded() async {
    _prefs ??= await SharedPreferences.getInstance();
    if (_gateway case final SimulatedSubscriptionBillingGateway sim) {
      sim.attachPrefs(_prefs);
    }
    loadFromPrefs(_prefs!);
  }

  /// Wczytuje aktualny stan subskrypcji z [prefs], resetując dzienny licznik egzaminów przy zmianie daty.
  void loadFromPrefs(SharedPreferences prefs) {
    _prefs = prefs;
    if (_gateway case final SimulatedSubscriptionBillingGateway sim) {
      sim.attachPrefs(prefs);
    }

    bool isPro = prefs.getBool(keyIsProUser) ?? false;
    PaywallPlan? activePlan = _parsePaywallPlan(prefs.getString(keyActivePlan));
    final bool devSim = prefs.getBool(keyDevSimEnabled) ?? false;
    final int? expiresAtMs = prefs.getInt(keyProExpiresAtMs);
    final int? oskVoucherExpiresAtMs = prefs.getInt(keyOskVoucherExpiresAtMs);
    final DateTime? oskVoucherExpiresAt = oskVoucherExpiresAtMs != null
        ? DateTime.fromMillisecondsSinceEpoch(oskVoucherExpiresAtMs)
        : null;
    final String? activeOskSchoolName = prefs.getString(keyActiveOskSchoolName);
    final DateTime now = _clock();
    final bool hasValidOskVoucher =
        oskVoucherExpiresAt != null && now.isBefore(oskVoucherExpiresAt);

    EntitlementSource entitlementSource =
        _parseEntitlementSource(prefs.getString(keyEntitlementSource)) ??
            (isPro
                ? (devSim
                    ? EntitlementSource.developerSimulation
                    : (oskVoucherExpiresAt != null
                        ? EntitlementSource.oskSchoolVoucher
                        : EntitlementSource.storeIap))
                : EntitlementSource.none);

    if (entitlementSource == EntitlementSource.oskSchoolVoucher) {
      if (hasValidOskVoucher) {
        isPro = true;
      } else {
        isPro = false;
        activePlan = null;
        entitlementSource = EntitlementSource.none;
        unawaited(prefs.setBool(keyIsProUser, false));
        unawaited(prefs.remove(keyActivePlan));
        unawaited(
          prefs.setString(keyEntitlementSource, EntitlementSource.none.name),
        );
      }
    } else if (isPro &&
        activePlan != PaywallPlan.lifetime &&
        expiresAtMs != null &&
        now.millisecondsSinceEpoch > expiresAtMs) {
      if (hasValidOskVoucher) {
        isPro = true;
        entitlementSource = EntitlementSource.oskSchoolVoucher;
        unawaited(
          prefs.setString(
            keyEntitlementSource,
            EntitlementSource.oskSchoolVoucher.name,
          ),
        );
      } else {
        // Lokalnie zapisana subskrypcja wygasła – cofnij PRO.
        isPro = false;
        activePlan = null;
        entitlementSource = EntitlementSource.none;
        unawaited(prefs.setBool(keyIsProUser, false));
        unawaited(
          prefs.setString(keyEntitlementSource, EntitlementSource.none.name),
        );
      }
    } else if (!isPro) {
      entitlementSource = EntitlementSource.none;
    }

    final String today = _todayKey();
    final String storedDate = prefs.getString(keyDailyExamDate) ?? '';
    final int examsUsed = storedDate == today
        ? math.max(0, prefs.getInt(keyDailyExamsUsed) ?? 0)
        : 0;

    final Map<ProTrialFeature, int> trials = <ProTrialFeature, int>{
      for (final f in ProTrialFeature.values)
        f: math.max(0, prefs.getInt(f.prefsKey) ?? 0),
    };

    final Map<int, Set<int>> lockedPreviews = <int, Set<int>>{};
    final String? rawPreviews = prefs.getString(keyLockedCatPreviews);
    if (rawPreviews != null && rawPreviews.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPreviews);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            final int? catIdx = int.tryParse(entry.key);
            if (catIdx == null || entry.value is! List) continue;
            final Set<int> ids = <int>{};
            for (final item in entry.value as List) {
              if (item is num) ids.add(item.toInt());
            }
            if (ids.isNotEmpty) {
              lockedPreviews[catIdx] = ids;
            }
          }
        }
      } catch (_) {}
    }

    _setState(
      SubscriptionState(
        isProUser: isPro,
        activePlan: activePlan,
        entitlementSource: entitlementSource,
        activeOskSchoolName: activeOskSchoolName,
        oskVoucherExpiresAt: oskVoucherExpiresAt,
        dailyFreeExamsUsedToday: examsUsed,
        lastExamDateKey: storedDate == today ? storedDate : today,
        featureTrialsUsed: Map<ProTrialFeature, int>.unmodifiable(trials),
        lockedCategoryPreviewQuestionIds:
            Map<int, Set<int>>.unmodifiable(lockedPreviews),
        offerings: _state.offerings,
        hasPendingPurchase: _state.hasPendingPurchase,
        isDeveloperSimulationEnabled: devSim,
        isProcessingBilling: _state.isProcessingBilling,
      ),
    );
  }

  Future<SharedPreferences?> _resolvePrefs() async {
    if (_prefs != null) return _prefs;
    try {
      _prefs = await SharedPreferences.getInstance();
      loadFromPrefs(_prefs!);
      return _prefs;
    } catch (_) {
      return null;
    }
  }

  void _setState(SubscriptionState next) {
    _state = next;
    notifyListeners();
  }

  /// Sprawdza (i zeruje w razie nowego dnia) limit 1 darmowego egzaminu państwowego na dzień.
  Future<bool> tryConsumeDailyExam() async {
    await _resolvePrefs();
    final String today = _todayKey();
    int currentUsed = _state.lastExamDateKey == today
        ? _state.dailyFreeExamsUsedToday
        : 0;

    if (_state.lastExamDateKey != today) {
      _setState(
        _state.copyWith(
          dailyFreeExamsUsedToday: 0,
          lastExamDateKey: today,
        ),
      );
      final prefs = _prefs;
      if (prefs != null) {
        await prefs.setString(keyDailyExamDate, today);
        await prefs.setInt(keyDailyExamsUsed, 0);
      }
    }

    if (_state.isProUser) {
      return true;
    }

    if (currentUsed >= SubscriptionLimits.freeDailyExamsPerDay) {
      return false;
    }

    currentUsed++;
    _setState(
      _state.copyWith(
        dailyFreeExamsUsedToday: currentUsed,
        lastExamDateKey: today,
      ),
    );

    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setString(keyDailyExamDate, today);
      await prefs.setInt(keyDailyExamsUsed, currentUsed);
    }
    return true;
  }

  /// Zwraca niewykorzystany darmowy egzamin dzienny, jeśli użytkownik przerwał go przed udzieleniem min. 5 odpowiedzi.
  Future<bool> refundUnusedDailyExam({
    int answeredCount = 0,
    int minimumAnsweredThreshold = 5,
  }) async {
    await _resolvePrefs();
    if (_state.isProUser || answeredCount >= minimumAnsweredThreshold) {
      return false;
    }

    final String today = _todayKey();
    if (_state.lastExamDateKey != today || _state.dailyFreeExamsUsedToday <= 0) {
      return false;
    }

    final int nextUsed = (_state.dailyFreeExamsUsedToday - 1).clamp(
      0,
      SubscriptionLimits.freeDailyExamsPerDay,
    );
    _setState(
      _state.copyWith(
        dailyFreeExamsUsedToday: nextUsed,
        lastExamDateKey: today,
      ),
    );

    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setString(keyDailyExamDate, today);
      await prefs.setInt(keyDailyExamsUsed, nextUsed);
    }
    return true;
  }

  /// Próbuje zużyć 1 z 3 darmowych prób funkcji PRO (`AI Instruktor`, `Top 100`, `Offline`).
  /// Zwraca `true`, jeśli dostęp został przyznany; `false`, jeśli limit został wyczerpany.
  Future<bool> tryConsumeFeatureTrial(ProTrialFeature feature) async {
    await _resolvePrefs();
    if (_state.isProUser) {
      return true;
    }

    final int used = _state.featureTrialsUsed[feature] ?? 0;
    if (used >= SubscriptionLimits.freeFeatureTrialsCount) {
      return false;
    }

    final int nextUsed = used + 1;
    final Map<ProTrialFeature, int> updated =
        Map<ProTrialFeature, int>.from(_state.featureTrialsUsed)
          ..[feature] = nextUsed;

    _setState(
      _state.copyWith(
        featureTrialsUsed: Map<ProTrialFeature, int>.unmodifiable(updated),
      ),
    );

    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setInt(feature.prefsKey, nextUsed);
    }
    return true;
  }

  /// Rejestruje rozwiązanie pytania w dziale `4–22` (pierwsze 5 pytań gratis).
  /// Zwraca `true`, jeśli użytkownik nadal mieści się poniżej limitu 5 pytań lub ma PRO.
  Future<bool> recordLockedCategoryQuestionAnswered({
    required int categoryIndex,
    required int questionId,
  }) async {
    await _resolvePrefs();
    if (_state.isProUser || SubscriptionState.isFreeCategoryIndex(categoryIndex)) {
      return true;
    }

    final Map<int, Set<int>> updated = <int, Set<int>>{
      for (final entry in _state.lockedCategoryPreviewQuestionIds.entries)
        entry.key: Set<int>.from(entry.value),
    };
    final Set<int> categoryIds =
        updated.putIfAbsent(categoryIndex, () => <int>{});
    final bool added = categoryIds.add(questionId);

    if (added) {
      _setState(
        _state.copyWith(
          lockedCategoryPreviewQuestionIds:
              Map<int, Set<int>>.unmodifiable(updated),
        ),
      );
      final prefs = _prefs;
      if (prefs != null) {
        final Map<String, List<int>> encoded = <String, List<int>>{
          for (final entry in updated.entries)
            '${entry.key}': entry.value.toList(growable: false),
        };
        await prefs.setString(keyLockedCatPreviews, jsonEncode(encoded));
      }
    }

    return _state.remainingPreviewQuestionsForCategory(categoryIndex) > 0;
  }

  /// Realizuje zakup wybranego planu [plan] przez skonfigurowaną bramkę płatności.
  Future<SubscriptionPurchaseResult> purchasePlan(PaywallPlan plan) async {
    await _resolvePrefs();
    _setState(_state.copyWith(isProcessingBilling: true));

    try {
      final result = await _gateway.purchase(plan);
      if (result.isSuccess) {
        final PaywallPlan unlockedPlan = result.activePlan ?? plan;
        await _activateProEntitlement(unlockedPlan);
      } else if (result.status == SubscriptionPurchaseStatus.pending) {
        _setState(
          _state.copyWith(
            hasPendingPurchase: true,
            isProcessingBilling: false,
          ),
        );
      } else {
        _setState(_state.copyWith(isProcessingBilling: false));
      }
      return result;
    } catch (error) {
      _setState(_state.copyWith(isProcessingBilling: false));
      return SubscriptionPurchaseResult(
        status: SubscriptionPurchaseStatus.error,
        isSimulated: _gateway.isSimulationMode,
        errorMessage: error.toString(),
      );
    }
  }

  /// Przywraca zakupy z bramki StoreKit / RevenueCat / historii symulowanej.
  Future<SubscriptionRestoreResult> restorePurchases() async {
    await _resolvePrefs();
    _setState(_state.copyWith(isProcessingBilling: true));

    try {
      final result = await _gateway.restorePurchases();
      if (result.restored && result.activePlan != null) {
        await _activateProEntitlement(result.activePlan!);
      } else {
        _setState(_state.copyWith(isProcessingBilling: false));
      }
      return result;
    } catch (error) {
      _setState(_state.copyWith(isProcessingBilling: false));
      return SubscriptionRestoreResult(
        restored: false,
        isSimulated: _gateway.isSimulationMode,
        errorMessage: error.toString(),
      );
    }
  }

  /// Deweloperskie przełączenie statusu PRO do szybkiego testowania przepływów UI.
  Future<void> setSimulatedProUser(
    bool enabled, {
    PaywallPlan plan = PaywallPlan.quarterly,
  }) async {
    await _resolvePrefs();
    final EntitlementSource nextSource = enabled
        ? EntitlementSource.developerSimulation
        : EntitlementSource.none;
    _setState(
      _state.copyWith(
        isProUser: enabled,
        activePlan: enabled ? plan : null,
        clearActivePlan: !enabled,
        entitlementSource: nextSource,
        isDeveloperSimulationEnabled: true,
      ),
    );
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setBool(keyIsProUser, enabled);
      await prefs.setBool(keyDevSimEnabled, true);
      await prefs.setString(keyEntitlementSource, nextSource.name);
      if (enabled) {
        await prefs.setString(keyActivePlan, plan.name);
      } else {
        await prefs.remove(keyActivePlan);
      }
    }
  }

  /// Resetuje wszystkie darmowe limity i wyłącza status PRO (do testów QA / dev).
  Future<void> resetFreeTierLimitsForDebug() async {
    await _resolvePrefs();
    final String today = _todayKey();
    _setState(
      SubscriptionState(
        isProUser: false,
        activePlan: null,
        entitlementSource: EntitlementSource.none,
        activeOskSchoolName: null,
        oskVoucherExpiresAt: null,
        dailyFreeExamsUsedToday: 0,
        lastExamDateKey: today,
        featureTrialsUsed: const <ProTrialFeature, int>{},
        lockedCategoryPreviewQuestionIds: const <int, Set<int>>{},
        isDeveloperSimulationEnabled: _state.isDeveloperSimulationEnabled,
      ),
    );

    if (_gateway case final SimulatedSubscriptionBillingGateway sim) {
      await sim.clearSimulatedHistory();
    }

    final prefs = _prefs;
    _lastCloudEntitlement = null;
    if (prefs != null) {
      await prefs.remove(keyIsProUser);
      await prefs.remove(keyActivePlan);
      await prefs.remove(keyEntitlementSource);
      await prefs.remove(keyActiveOskSchoolName);
      await prefs.remove(keyProExpiresAtMs);
      await prefs.remove(keyCloudProActive);
      await prefs.remove(keyCloudProExpiresAtMs);
      await prefs.remove(keyOskVoucherExpiresAtMs);
      await prefs.remove(keyDailyExamDate);
      await prefs.remove(keyDailyExamsUsed);
      await prefs.remove(keyLockedCatPreviews);
      for (final f in ProTrialFeature.values) {
        await prefs.remove(f.prefsKey);
      }
    }
  }
}

/// Riverpod [Notifier] zarządzający subskrypcją PRO i miękkimi bramkami Freemium.
class SubscriptionNotifier extends Notifier<SubscriptionState> {
  SubscriptionService get _service => SubscriptionService.instance;

  void _onServiceChanged() {
    if (!ref.mounted) return;
    if (state != _service.state) {
      state = _service.state;
    }
  }

  @override
  SubscriptionState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final gateway = ref.watch(subscriptionBillingGatewayProvider);
    final clock = ref.watch(subscriptionClockProvider);

    _service.configure(prefs: prefs, gateway: gateway, clock: clock);
    _service.addListener(_onServiceChanged);
    ref.onDispose(() {
      _service.removeListener(_onServiceChanged);
    });

    if (prefs == null) {
      Future<void>.microtask(_service.ensureLoaded);
    }
    return _service.state;
  }

  Future<bool> tryConsumeDailyExam() => _service.tryConsumeDailyExam();

  Future<bool> refundUnusedDailyExam({
    int answeredCount = 0,
    int minimumAnsweredThreshold = 5,
  }) =>
      _service.refundUnusedDailyExam(
        answeredCount: answeredCount,
        minimumAnsweredThreshold: minimumAnsweredThreshold,
      );

  Future<bool> tryConsumeFeatureTrial(ProTrialFeature feature) =>
      _service.tryConsumeFeatureTrial(feature);

  Future<bool> recordLockedCategoryQuestionAnswered({
    required int categoryIndex,
    required int questionId,
  }) =>
      _service.recordLockedCategoryQuestionAnswered(
        categoryIndex: categoryIndex,
        questionId: questionId,
      );

  Future<List<SubscriptionProductOffer>> refreshOfferings() =>
      _service.refreshOfferings();

  Future<void> syncEntitlementsFromStore() =>
      _service.syncEntitlementsFromStore();

  Future<SubscriptionPurchaseResult> purchasePlan(PaywallPlan plan) =>
      _service.purchasePlan(plan);

  Future<SubscriptionRestoreResult> restorePurchases() =>
      _service.restorePurchases();

  Future<void> setSimulatedProUser(
    bool enabled, {
    PaywallPlan plan = PaywallPlan.quarterly,
  }) =>
      _service.setSimulatedProUser(enabled, plan: plan);

  Future<void> resetFreeTierLimitsForDebug() =>
      _service.resetFreeTierLimitsForDebug();

  Future<DateTime> activateOskVoucherEntitlement({
    required int durationDays,
    String? schoolName,
    DateTime? now,
  }) =>
      _service.activateOskVoucherEntitlement(
        durationDays: durationDays,
        schoolName: schoolName,
        now: now,
      );
}

/// Wspólny pomocnik wyzwalania miękkich bramek Freemium (Soft Paywall Triggers).
abstract final class SubscriptionPaywallTriggers {
  /// Otwiera ekran [PaywallScreen] przez `GoRouter` (lub `Navigator` w izolowanych widokach).
  static Future<void> openPaywall(
    BuildContext context, {
    PaywallPlan initialPlan = PaywallPlan.quarterly,
    String? triggerReason,
  }) async {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      final Uri uri = Uri(
        path: '/paywall',
        queryParameters: <String, String>{
          'plan': initialPlan.name,
          if (triggerReason != null && triggerReason.isNotEmpty)
            'reason': triggerReason,
        },
      );
      await router.push(uri.toString());
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaywallScreen(
          initialPlan: initialPlan,
          triggerReason: triggerReason,
        ),
      ),
    );
  }

  /// Weryfikuje limit 1 darmowego egzaminu państwowego dziennie; w razie braku otwiera Paywall.
  static Future<bool> guardDailyExam(
    BuildContext context, {
    WidgetRef? ref,
  }) async {
    final bool allowed = ref != null
        ? await ref.read(subscriptionProvider.notifier).tryConsumeDailyExam()
        : await SubscriptionService.instance.tryConsumeDailyExam();
    if (allowed) return true;
    if (!context.mounted) return false;

    await openPaywall(
      context,
      initialPlan: PaywallPlan.monthly,
      triggerReason: T.t(
        'Dzisiejszy darmowy egzamin został wykorzystany. Odblokuj PRO dla nielimitowanych symulacji!',
      ),
    );
    return false;
  }

  /// Weryfikuje limit 3 próbnych użyć funkcji PRO; po wyczerpaniu otwiera Paywall (7,99 PLN/mies.).
  static Future<bool> guardFeatureTrial(
    BuildContext context,
    ProTrialFeature feature, {
    WidgetRef? ref,
  }) async {
    final bool allowed = ref != null
        ? await ref
            .read(subscriptionProvider.notifier)
            .tryConsumeFeatureTrial(feature)
        : await SubscriptionService.instance.tryConsumeFeatureTrial(feature);
    if (allowed) return true;
    if (!context.mounted) return false;

    await openPaywall(
      context,
      initialPlan: PaywallPlan.monthly,
      triggerReason: T.t(feature.exhaustedMessageKey),
    );
    return false;
  }

  /// Weryfikuje wejście do działu tematycznego (1–3 darmowe, 4–22 do 5 pytań próbnych).
  static Future<bool> guardCategoryEntry(
    BuildContext context,
    int categoryIndex, {
    WidgetRef? ref,
  }) async {
    final SubscriptionState subState = ref != null
        ? ref.read(subscriptionProvider)
        : SubscriptionService.instance.state;
    if (subState.canOpenCategory(categoryIndex)) {
      return true;
    }

    await openPaywall(
      context,
      initialPlan: PaywallPlan.monthly,
      triggerReason: T.t(
        'Wykorzystano 5 darmowych pytań w tym dziale PRO. Odblokuj wszystkie 22 działy z PRO!',
      ),
    );
    return false;
  }

  /// Weryfikuje przejście do kolejnego pytania w dziale `4–22` po wyczerpaniu 5 darmowych pytań.
  static Future<bool> guardLockedCategoryAdvance(
    BuildContext context,
    int categoryIndex, {
    WidgetRef? ref,
  }) async {
    final SubscriptionState subState = ref != null
        ? ref.read(subscriptionProvider)
        : SubscriptionService.instance.state;
    if (subState.canOpenCategory(categoryIndex)) {
      return true;
    }

    await openPaywall(
      context,
      initialPlan: PaywallPlan.monthly,
      triggerReason: T.t(
        'Wykorzystano 5 darmowych pytań w tym dziale PRO. Odblokuj wszystkie 22 działy z PRO!',
      ),
    );
    return false;
  }
}
