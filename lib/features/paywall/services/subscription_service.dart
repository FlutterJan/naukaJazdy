import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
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
  final bool isSubscription;

  const SubscriptionProductOffer({
    required this.plan,
    required this.productId,
    required this.localizedPrice,
    this.currencyCode = 'PLN',
    this.isSubscription = true,
  });
}

/// Wynik operacji zakupu z bramki StoreKit / RevenueCat / symulatora dev.
@immutable
class SubscriptionPurchaseResult {
  final SubscriptionPurchaseStatus status;
  final PaywallPlan? activePlan;
  final String? transactionId;
  final bool isSimulated;
  final String? errorMessage;

  const SubscriptionPurchaseResult({
    required this.status,
    this.activePlan,
    this.transactionId,
    this.isSimulated = false,
    this.errorMessage,
  });

  bool get isSuccess => status == SubscriptionPurchaseStatus.purchased;
}

/// Wynik przywrócenia wcześniejszych zakupów (Restore Purchases).
@immutable
class SubscriptionRestoreResult {
  final bool restored;
  final PaywallPlan? activePlan;
  final bool isSimulated;
  final String? errorMessage;

  const SubscriptionRestoreResult({
    required this.restored,
    this.activePlan,
    this.isSimulated = false,
    this.errorMessage,
  });
}

/// Czysta abstrakcja bramki płatności gotowa pod podpięcie `in_app_purchase` lub `RevenueCat`.
abstract interface class SubscriptionBillingGateway {
  /// Czy bramka działa aktualnie w deweloperskim trybie symulacji zakupu.
  bool get isSimulationMode;

  /// Pobiera listę skonfigurowanych ofert produktów.
  Future<List<SubscriptionProductOffer>> fetchOfferings();

  /// Realizuje zakup wybranego planu [plan].
  Future<SubscriptionPurchaseResult> purchase(PaywallPlan plan);

  /// Przywraca poprzednio opłacone zakupy przypisane do konta Apple ID / Google Play.
  Future<SubscriptionRestoreResult> restorePurchases();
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

  void attachPrefs(SharedPreferences? prefs) {
    _prefs = prefs;
  }

  @override
  Future<List<SubscriptionProductOffer>> fetchOfferings() async {
    return <SubscriptionProductOffer>[
      for (final plan in PaywallPlan.values)
        SubscriptionProductOffer(
          plan: plan,
          productId: plan.productId,
          localizedPrice: plan.priceKey,
          isSubscription: plan.isAutoRenewing,
        ),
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
          'Zakupy w aplikacji (StoreKit) zostaną podłączone przed publikacją w App Store.',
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

    return const SubscriptionRestoreResult(
      restored: false,
      isSimulated: true,
    );
  }

  Future<void> clearSimulatedHistory() async {
    _restorablePlan = null;
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.remove(simulatedPlanKey);
    }
  }
}

/// Szablon produkcyjnego adaptera dla `in_app_purchase` / `RevenueCat` (`purchases_flutter`),
/// gotowy do podpięcia kluczy SDK bez zmian w warstwie UI.
class StoreKitRevenueCatGatewayAdapter implements SubscriptionBillingGateway {
  final String? revenueCatApiKey;

  const StoreKitRevenueCatGatewayAdapter({this.revenueCatApiKey});

  @override
  bool get isSimulationMode => false;

  @override
  Future<List<SubscriptionProductOffer>> fetchOfferings() async {
    return <SubscriptionProductOffer>[
      for (final plan in PaywallPlan.values)
        SubscriptionProductOffer(
          plan: plan,
          productId: plan.productId,
          localizedPrice: plan.priceKey,
          isSubscription: plan.isAutoRenewing,
        ),
    ];
  }

  @override
  Future<SubscriptionPurchaseResult> purchase(PaywallPlan plan) async {
    return SubscriptionPurchaseResult(
      status: SubscriptionPurchaseStatus.error,
      isSimulated: false,
      errorMessage: T.t(
        'Zakupy w aplikacji (StoreKit) zostaną podłączone przed publikacją w App Store.',
      ),
    );
  }

  @override
  Future<SubscriptionRestoreResult> restorePurchases() async {
    return SubscriptionRestoreResult(
      restored: false,
      isSimulated: false,
      errorMessage: T.t(
        'Sprawdzanie historii zakupów StoreKit zakończone — podłącz docelowe ID produktów App Store przed wysyłką.',
      ),
    );
  }
}

/// Niemodyfikowalny stan subskrypcji i limitów Freemium użytkownika.
@immutable
class SubscriptionState {
  final bool isProUser;
  final PaywallPlan? activePlan;
  final int dailyFreeExamsUsedToday;
  final String lastExamDateKey;
  final Map<ProTrialFeature, int> featureTrialsUsed;
  final Map<int, Set<int>> lockedCategoryPreviewQuestionIds;
  final bool isDeveloperSimulationEnabled;
  final bool isProcessingBilling;

  const SubscriptionState({
    this.isProUser = false,
    this.activePlan,
    this.dailyFreeExamsUsedToday = 0,
    this.lastExamDateKey = '',
    this.featureTrialsUsed = const <ProTrialFeature, int>{},
    this.lockedCategoryPreviewQuestionIds = const <int, Set<int>>{},
    this.isDeveloperSimulationEnabled = kDebugMode,
    this.isProcessingBilling = false,
  });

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

  SubscriptionState copyWith({
    bool? isProUser,
    PaywallPlan? activePlan,
    bool clearActivePlan = false,
    int? dailyFreeExamsUsedToday,
    String? lastExamDateKey,
    Map<ProTrialFeature, int>? featureTrialsUsed,
    Map<int, Set<int>>? lockedCategoryPreviewQuestionIds,
    bool? isDeveloperSimulationEnabled,
    bool? isProcessingBilling,
  }) {
    return SubscriptionState(
      isProUser: isProUser ?? this.isProUser,
      activePlan: clearActivePlan ? null : (activePlan ?? this.activePlan),
      dailyFreeExamsUsedToday:
          dailyFreeExamsUsedToday ?? this.dailyFreeExamsUsedToday,
      lastExamDateKey: lastExamDateKey ?? this.lastExamDateKey,
      featureTrialsUsed: featureTrialsUsed ?? this.featureTrialsUsed,
      lockedCategoryPreviewQuestionIds: lockedCategoryPreviewQuestionIds ??
          this.lockedCategoryPreviewQuestionIds,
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
        other.dailyFreeExamsUsedToday != dailyFreeExamsUsedToday ||
        other.lastExamDateKey != lastExamDateKey ||
        other.isDeveloperSimulationEnabled != isDeveloperSimulationEnabled ||
        other.isProcessingBilling != isProcessingBilling) {
      return false;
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
        dailyFreeExamsUsedToday,
        lastExamDateKey,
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

typedef SubscriptionClock = DateTime Function();

/// Provider aktualnego czasu (możliwy do podmiany w testach resetu dobowego).
final subscriptionClockProvider = Provider<SubscriptionClock>(
  (ref) => DateTime.now,
);

/// Provider bramki płatności (domyślnie symulacja dev w trybie debug lub StoreKit/RC adapter).
final subscriptionBillingGatewayProvider =
    Provider<SubscriptionBillingGateway>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SimulatedSubscriptionBillingGateway(prefs: prefs);
});

/// Główny provider Riverpod zarządzający statusem PRO i bramkami Freemium.
final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(
  SubscriptionNotifier.new,
);

/// Współdzielony serwis subskrypcji i miękkich bramek Freemium
/// (synchronizowany z [SubscriptionNotifier] oraz dostępny z ekranów bez `ProviderScope`).
class SubscriptionService extends ChangeNotifier {
  static const String keyIsProUser = 'sub_is_pro_user_v1';
  static const String keyActivePlan = 'sub_active_plan_v1';
  static const String keyDailyExamDate = 'sub_daily_exam_date_v1';
  static const String keyDailyExamsUsed = 'sub_daily_exams_used_v1';
  static const String keyLockedCatPreviews = 'sub_locked_cat_preview_v1';
  static const String keyDevSimEnabled = 'sub_dev_sim_enabled_v1';

  static final SubscriptionService instance = SubscriptionService._internal();

  SubscriptionService._internal();

  SharedPreferences? _prefs;
  SubscriptionBillingGateway _gateway = SimulatedSubscriptionBillingGateway();
  SubscriptionClock _clock = DateTime.now;
  SubscriptionState _state = const SubscriptionState();

  /// Bieżący niemodyfikowalny stan subskrypcji i limitów.
  SubscriptionState get state => _state;

  /// Aktualna bramka płatności (`in_app_purchase` / `RevenueCat` / symulator).
  SubscriptionBillingGateway get billingGateway => _gateway;

  String _todayKey() {
    final now = _clock();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Konfiguruje zależności i synchronizuje stan z [prefs].
  void configure({
    SharedPreferences? prefs,
    SubscriptionBillingGateway? gateway,
    SubscriptionClock? clock,
  }) {
    if (clock != null) {
      _clock = clock;
    }
    if (gateway != null) {
      _gateway = gateway;
    }
    if (_gateway case final SimulatedSubscriptionBillingGateway sim) {
      sim.attachPrefs(prefs ?? _prefs);
    }
    if (prefs != null) {
      loadFromPrefs(prefs);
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

    final bool isPro = prefs.getBool(keyIsProUser) ?? false;
    final PaywallPlan? activePlan =
        _parsePaywallPlan(prefs.getString(keyActivePlan));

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

    final bool devSim = prefs.getBool(keyDevSimEnabled) ??
        (_gateway.isSimulationMode || kDebugMode);

    _setState(
      SubscriptionState(
        isProUser: isPro,
        activePlan: activePlan,
        dailyFreeExamsUsedToday: examsUsed,
        lastExamDateKey: storedDate == today ? storedDate : today,
        featureTrialsUsed: Map<ProTrialFeature, int>.unmodifiable(trials),
        lockedCategoryPreviewQuestionIds:
            Map<int, Set<int>>.unmodifiable(lockedPreviews),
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
        _setState(
          _state.copyWith(
            isProUser: true,
            activePlan: unlockedPlan,
            isProcessingBilling: false,
          ),
        );
        final prefs = _prefs;
        if (prefs != null) {
          await prefs.setBool(keyIsProUser, true);
          await prefs.setString(keyActivePlan, unlockedPlan.name);
        }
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
        _setState(
          _state.copyWith(
            isProUser: true,
            activePlan: result.activePlan,
            isProcessingBilling: false,
          ),
        );
        final prefs = _prefs;
        if (prefs != null) {
          await prefs.setBool(keyIsProUser, true);
          await prefs.setString(keyActivePlan, result.activePlan!.name);
        }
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
    _setState(
      _state.copyWith(
        isProUser: enabled,
        activePlan: enabled ? plan : null,
        clearActivePlan: !enabled,
        isDeveloperSimulationEnabled: true,
      ),
    );
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setBool(keyIsProUser, enabled);
      await prefs.setBool(keyDevSimEnabled, true);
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
    if (prefs != null) {
      await prefs.remove(keyIsProUser);
      await prefs.remove(keyActivePlan);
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
