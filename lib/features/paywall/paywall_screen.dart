import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/features/paywall/constants/iap_products.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/profile/legal/legal_screens.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Dostępne plany dostępu do Nauka Jazdy PRO w App Store (StoreKit).
enum PaywallPlan {
  monthly(
    productId: IapProducts.monthlyId,
    titleKey: 'Miesięczny',
    priceKey: '7,99 PLN / mies.',
    subtitleKey: 'Anuluj w dowolnym momencie w App Store',
    isAutoRenewing: true,
    badgeKey: null,
  ),
  quarterly(
    productId: IapProducts.quarterlyId,
    titleKey: 'Kwartalny',
    priceKey: '19,99 PLN / 3 mies.',
    subtitleKey: 'tylko 6,66 PLN/mies. – wystarczy na cały kurs!',
    isAutoRenewing: true,
    badgeKey: 'Najczęściej wybierany – Bestseller',
  ),
  lifetime(
    productId: IapProducts.lifetimeId,
    titleKey: 'Dostęp na rok / Bezterminowy',
    priceKey: '29,99 PLN',
    subtitleKey: 'Jednorazowa płatność bez odnawiania subskrypcji',
    isAutoRenewing: false,
    badgeKey: 'Jednorazowo',
  );

  final String productId;
  final String titleKey;
  final String priceKey;
  final String subtitleKey;
  final bool isAutoRenewing;
  final String? badgeKey;

  const PaywallPlan({
    required this.productId,
    required this.titleKey,
    required this.priceKey,
    required this.subtitleKey,
    required this.isAutoRenewing,
    required this.badgeKey,
  });
}

typedef PaywallPurchaseCallback = Future<void> Function(
  BuildContext context,
  PaywallPlan plan,
);
typedef PaywallRestoreCallback = Future<void> Function(BuildContext context);

class _ComparisonFeatureRow {
  final String titleKey;
  final String? subtitleKey;
  final String freeValueKey;
  final String proValueKey;
  final IconData icon;

  const _ComparisonFeatureRow({
    required this.titleKey,
    this.subtitleKey,
    required this.freeValueKey,
    required this.proValueKey,
    required this.icon,
  });
}

/// Pełnoekranowy ekran subskrypcji Paywall PRO zaprojektowany zgodnie
/// z wytycznymi konwersji App Store oraz Apple App Store Review Guideline 3.1.2.
class PaywallScreen extends ConsumerStatefulWidget {
  final PaywallPlan initialPlan;
  final String? triggerReason;
  final PaywallPurchaseCallback? onPurchaseRequested;
  final PaywallRestoreCallback? onRestoreRequested;

  const PaywallScreen({
    super.key,
    this.initialPlan = PaywallPlan.quarterly,
    this.triggerReason,
    this.onPurchaseRequested,
    this.onRestoreRequested,
  });

  static const List<_ComparisonFeatureRow> _comparisonRows =
      <_ComparisonFeatureRow>[
    _ComparisonFeatureRow(
      titleKey: 'Wszystkie 22 działy tematyczne i 3700+ oficjalnych pytań',
      freeValueKey: '3 działy',
      proValueKey: '22 działy',
      icon: CupertinoIcons.book_fill,
    ),
    _ComparisonFeatureRow(
      titleKey: 'Nielimitowane symulacje egzaminu WORD',
      freeValueKey: '1 dziennie',
      proValueKey: 'Bez limitu',
      icon: CupertinoIcons.doc_checkmark_fill,
    ),
    _ComparisonFeatureRow(
      titleKey: 'AI Instruktor 24/7',
      subtitleKey: 'Natychmiastowe wyjaśnienia każdego pytania',
      freeValueKey: '—',
      proValueKey: '24/7',
      icon: CupertinoIcons.sparkles,
    ),
    _ComparisonFeatureRow(
      titleKey: 'Algorytm Gwarancji Zdania (SM-2) + Top 100 Pułapek WORD',
      freeValueKey: '—',
      proValueKey: 'SM-2 + Top 100',
      icon: CupertinoIcons.bolt_fill,
    ),
    _ComparisonFeatureRow(
      titleKey: 'Tryb Offline',
      subtitleKey: 'Pobieranie filmów bez zużycia pakietu danych',
      freeValueKey: '—',
      proValueKey: 'Zdjęcia + MP4',
      icon: CupertinoIcons.arrow_down_circle_fill,
    ),
    _ComparisonFeatureRow(
      titleKey: 'Pakiet Praktyczny WORD',
      subtitleKey: 'Pod maską aut egzaminacyjnych + licznik 30h',
      freeValueKey: '—',
      proValueKey: 'Pełny dostęp',
      icon: CupertinoIcons.car_detailed,
    ),
  ];

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  late PaywallPlan _selectedPlan = widget.initialPlan;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (mounted) {
        ref.read(subscriptionProvider.notifier).refreshOfferings();
      }
    });
    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!ref.read(subscriptionProvider).isProUser) {
          OskVoucherRedeemSheet.show(context);
        }
      });
    }
  }

  void _dismiss() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/profile');
      }
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _showFeedbackSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _popIfPossible() {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (router == null && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handlePurchase() async {
    if (_isBusy) return;
    HapticService.mediumImpact();
    setState(() => _isBusy = true);
    try {
      if (widget.onPurchaseRequested != null) {
        await widget.onPurchaseRequested!(context, _selectedPlan);
      } else {
        final result = await ref
            .read(subscriptionProvider.notifier)
            .purchasePlan(_selectedPlan);
        if (!mounted) return;
        if (result.isSuccess) {
          _showFeedbackSnackBar(
            T.t(
              'Aktywowano Nauka Jazdy PRO! Wszystkie funkcje są już odblokowane.',
            ),
          );
          _popIfPossible();
        } else {
          final String feedbackMessage = switch (result.status) {
            SubscriptionPurchaseStatus.pending => T.t(
                'Zakup oczekuje na zatwierdzenie w App Store (np. zgoda rodzica).',
              ),
            SubscriptionPurchaseStatus.cancelled =>
              result.errorMessage ?? T.t('Zakup został anulowany.'),
            SubscriptionPurchaseStatus.error ||
            SubscriptionPurchaseStatus.purchased =>
              result.errorMessage ??
                  T.t(
                    'Nie udało się zrealizować zakupu w App Store. Spróbuj ponownie.',
                  ),
          };
          _showFeedbackSnackBar(feedbackMessage);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleRestore() async {
    if (_isBusy) return;
    HapticService.lightImpact();
    setState(() => _isBusy = true);
    try {
      if (widget.onRestoreRequested != null) {
        await widget.onRestoreRequested!(context);
      } else {
        final result =
            await ref.read(subscriptionProvider.notifier).restorePurchases();
        if (!mounted) return;
        if (result.restored) {
          _showFeedbackSnackBar(
            T.t('Przywrócono aktywną subskrypcję Nauka Jazdy PRO!'),
          );
          _popIfPossible();
        } else {
          _showFeedbackSnackBar(
            result.errorMessage ??
                T.t(
                  'Brak aktywnej subskrypcji lub wcześniejszych zakupów na tym koncie.',
                ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  void _openTermsScreen() {
    openLegalScreen(
      context,
      routePath: '/profile/legal/terms',
      fallbackBuilder: (_) => const TermsOfUseScreen(),
    );
  }

  void _openPrivacyScreen() {
    openLegalScreen(
      context,
      routePath: '/profile/legal/privacy',
      fallbackBuilder: (_) => const PrivacyPolicyScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final subscription = ref.watch(subscriptionProvider);
    T.syncFromLanguage(settings.language);

    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final rawWidth = MediaQuery.of(context).size.width;
    final uiWidth = rawWidth > 600 ? 600.0 : rawWidth;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: uiWidth,
            child: Column(
              children: [
                // Górny pasek z przyciskiem zamknięcia oraz odznaką PRO
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        key: const Key('paywall_close_button'),
                        tooltip: T.t('Zamknij'),
                        icon: const Icon(CupertinoIcons.xmark),
                        onPressed: _dismiss,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppColors.proGradient,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                CupertinoIcons.rosette,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  T.t('Nauka Jazdy PRO'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (subscription.isProUser) ...[
                          _ActiveProStatusBanner(
                            activePlan: subscription.activePlan,
                            entitlementSource: subscription.entitlementSource,
                            activeOskSchoolName:
                                subscription.activeOskSchoolName,
                            oskVoucherExpiresAt:
                                subscription.oskVoucherExpiresAt,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 14),
                        ] else if (subscription.oskVoucherExpiresAt != null) ...[
                          _ExpiredOskVoucherBanner(
                            schoolName: subscription.activeOskSchoolName,
                            expiredAt: subscription.oskVoucherExpiresAt!,
                            isDark: isDark,
                            onRedeemNewCode: () =>
                                OskVoucherRedeemSheet.show(context),
                          ),
                          const SizedBox(height: 14),
                        ] else if (widget.triggerReason != null &&
                            widget.triggerReason!.trim().isNotEmpty) ...[
                          Container(
                            key: const Key('paywall_trigger_reason_banner'),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.warningSurfaceDark
                                  : AppColors.warningSurfaceLight,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.warning.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  CupertinoIcons.lock_open_fill,
                                  size: 20,
                                  color: AppColors.warning,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.triggerReason!,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // 1. Nagłówek Hero + Social Proof
                        _PaywallHeroCard(isDark: isDark),
                        const SizedBox(height: 20),

                        // 2. Wybór planu cenowego (3 karty z wyróżnieniem kwartalnej)
                        Text(
                          T.t('Wybierz swój plan'),
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final plan in PaywallPlan.values) ...[
                          _PlanOptionCard(
                            plan: plan,
                            priceLabel: subscription.displayPriceFor(plan),
                            selected: _selectedPlan == plan,
                            isDark: isDark,
                            onTap: () {
                              HapticService.selectionClick();
                              setState(() => _selectedPlan = plan);
                            },
                          ),
                          const SizedBox(height: 10),
                        ],

                        const SizedBox(height: 8),

                        // Główny przycisk CTA
                        _PrimaryPurchaseButton(
                          priceLabel: subscription.displayPriceFor(_selectedPlan),
                          isBusy: _isBusy || subscription.isProcessingBilling,
                          onPressed: _handlePurchase,
                        ),
                        const SizedBox(height: 10),

                        // Obowiązkowe linki i informacje Apple App Store 3.1.2 / 5.1.1 bezpośrednio przy przycisku zakupu
                        _AppStoreComplianceFooter(
                          selectedPlan: _selectedPlan,
                          priceLabel: subscription.displayPriceFor(_selectedPlan),
                          isBusy: _isBusy,
                          onRestore: _handleRestore,
                          onOpenTerms: _openTermsScreen,
                          onOpenPrivacy: _openPrivacyScreen,
                        ),
                        const SizedBox(height: 20),

                        // 3. Tabela korzyści: Free vs PRO
                        Text(
                          T.t('Porównanie Free vs PRO'),
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _FreeVsProComparisonTable(
                          rows: PaywallScreen._comparisonRows,
                          isDark: isDark,
                        ),
                        const SizedBox(height: 16),
                        if (subscription.isDeveloperSimulationEnabled) ...[
                          const SizedBox(height: 18),
                          _DevSimulationControlCard(
                            subscription: subscription,
                            onTogglePro: (enabled) async {
                              await ref
                                  .read(subscriptionProvider.notifier)
                                  .setSimulatedProUser(
                                    enabled,
                                    plan: _selectedPlan,
                                  );
                            },
                            onResetLimits: () async {
                              await ref
                                  .read(subscriptionProvider.notifier)
                                  .resetFreeTierLimitsForDebug();
                              if (!mounted) return;
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    T.t(
                                      'Zresetowano limity darmowe i wyłączono tryb PRO.',
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaywallHeroCard extends StatelessWidget {
  final bool isDark;

  const _PaywallHeroCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const <Color>[Color(0xFF1E1B4B), Color(0xFF172554)]
              : const <Color>[Color(0xFFF5F3FF), Color(0xFFEFF6FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.proPurple.withValues(alpha: isDark ? 0.45 : 0.28),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: const BoxDecoration(
              gradient: AppColors.proGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              CupertinoIcons.sparkles,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            T.t('Zdaj teorię w WORD za pierwszym razem'),
            textAlign: TextAlign.center,
            style: AppTypography.headlineMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            T.t(
              'Pełna oficjalna baza Ministerstwa Infrastruktury 2026 + Twój osobisty AI Instruktor w cenie połowy kawy',
            ),
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _SocialProofPill(
                icon: CupertinoIcons.star_fill,
                iconColor: AppColors.proGold,
                label: T.t('4.9 ★ w App Store'),
              ),
              _SocialProofPill(
                icon: CupertinoIcons.person_2_fill,
                iconColor: colors.primary,
                label: T.t('+12 400 kursantów'),
              ),
              _SocialProofPill(
                icon: CupertinoIcons.checkmark_seal_fill,
                iconColor: AppColors.success,
                label: T.t('96% zdaje za 1. razem'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SocialProofPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;

  const _SocialProofPill({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.card.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: AppTypography.labelSmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  final PaywallPlan plan;
  final String priceLabel;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _PlanOptionCard({
    required this.plan,
    required this.priceLabel,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final bool isBestseller = plan == PaywallPlan.quarterly;

    final Color borderColor = selected
        ? (isBestseller ? AppColors.proPurple : colors.primary)
        : (isBestseller
            ? AppColors.proGold.withValues(alpha: 0.55)
            : colors.border);

    final Color fillColor = selected
        ? (isBestseller
            ? (isDark
                ? AppColors.proContainerDark.withValues(alpha: 0.55)
                : AppColors.proContainerLight.withValues(alpha: 0.55))
            : (isDark
                ? AppColors.primaryContainerDark.withValues(alpha: 0.45)
                : AppColors.primaryContainerLight.withValues(alpha: 0.45)))
        : colors.card;

    final String optionSemanticLabel =
        '${T.t(plan.titleKey)}, $priceLabel';
    final String? optionSemanticValue =
        plan.badgeKey != null ? T.t(plan.badgeKey!) : null;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: optionSemanticLabel,
      value: optionSemanticValue,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('paywall_plan_${plan.name}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: borderColor,
                width: selected ? 2.0 : 1.1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (plan.badgeKey != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: isBestseller ? AppColors.proGradient : null,
                      color: isBestseller
                          ? null
                          : colors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      T.t(plan.badgeKey!),
                      style: AppTypography.labelSmall.copyWith(
                        color: isBestseller ? Colors.white : colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: _RadioIndicator(selected: selected),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                T.t(plan.titleKey),
                                style: AppTypography.titleMedium.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                priceLabel,
                                style: AppTypography.titleMedium.copyWith(
                                  color: isBestseller
                                      ? (isDark
                                          ? AppColors.onProContainerDark
                                          : AppColors.proPurple)
                                      : colors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            T.t(plan.subtitleKey),
                            style: AppTypography.bodySmall.copyWith(
                              color: isBestseller
                                  ? (isDark
                                      ? AppColors.onProContainerDark
                                      : AppColors.onProContainerLight)
                                  : colors.textSecondary,
                              fontWeight: isBestseller
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioIndicator extends StatelessWidget {
  final bool selected;

  const _RadioIndicator({required this.selected});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: selected ? AppColors.proGradient : null,
        border: Border.all(
          color: selected ? Colors.transparent : colors.border,
          width: 2,
        ),
      ),
      child: selected
          ? const Icon(
              Icons.check_rounded,
              size: 14,
              color: Colors.white,
            )
          : null,
    );
  }
}

class _PrimaryPurchaseButton extends StatelessWidget {
  final String priceLabel;
  final bool isBusy;
  final VoidCallback onPressed;

  const _PrimaryPurchaseButton({
    required this.priceLabel,
    required this.isBusy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppColors.proGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.proPurple.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FilledButton(
        key: const Key('paywall_purchase_cta'),
        onPressed: isBusy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: isBusy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Text(
                T.tf('Aktywuj PRO • {price}', <String, Object?>{
                  'price': priceLabel,
                }),
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
      ),
    );
  }
}

class _FreeVsProComparisonTable extends StatelessWidget {
  final List<_ComparisonFeatureRow> rows;
  final bool isDark;

  const _FreeVsProComparisonTable({
    required this.rows,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final Color proColumnBg = isDark
        ? AppColors.proContainerDark.withValues(alpha: 0.4)
        : AppColors.proContainerLight.withValues(alpha: 0.55);

    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final bool useStackedLayout = textScale >= 1.45;

    return Container(
      key: const Key('paywall_comparison_table'),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (!useStackedLayout)
            // Nagłówek tabeli
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              color: colors.surfaceElevated,
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      T.t('Funkcja'),
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 68,
                    child: Text(
                      T.t('Free'),
                      textAlign: TextAlign.center,
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 96,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.proGradient,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        T.t('PRO'),
                        textAlign: TextAlign.center,
                        style: AppTypography.labelMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0 || !useStackedLayout)
              Divider(height: 1, color: colors.border),
            if (useStackedLayout)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            rows[i].icon,
                            size: 16,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                T.t(rows[i].titleKey),
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (rows[i].subtitleKey != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  T.t(rows[i].subtitleKey!),
                                  style: AppTypography.labelSmall.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${T.t('Free')}: ${T.t(rows[i].freeValueKey)}',
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: proColumnBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${T.t('PRO')}: ${T.t(rows[i].proValueKey)}',
                            style: AppTypography.labelSmall.copyWith(
                              color: isDark
                                  ? AppColors.onProContainerDark
                                  : AppColors.onProContainerLight,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                rows[i].icon,
                                size: 16,
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    T.t(rows[i].titleKey),
                                    style: AppTypography.bodySmall.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (rows[i].subtitleKey != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      T.t(rows[i].subtitleKey!),
                                      style: AppTypography.labelSmall.copyWith(
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 68,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            T.t(rows[i].freeValueKey),
                            textAlign: TextAlign.center,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 102,
                      color: proColumnBg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                T.t(rows[i].proValueKey),
                                textAlign: TextAlign.center,
                                style: AppTypography.labelSmall.copyWith(
                                  color: isDark
                                      ? AppColors.onProContainerDark
                                      : AppColors.onProContainerLight,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _AppStoreComplianceFooter extends StatelessWidget {
  final PaywallPlan selectedPlan;
  final String priceLabel;
  final bool isBusy;
  final VoidCallback onRestore;
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenPrivacy;

  const _AppStoreComplianceFooter({
    required this.selectedPlan,
    required this.priceLabel,
    required this.isBusy,
    required this.onRestore,
    required this.onOpenTerms,
    required this.onOpenPrivacy,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          selectedPlan.isAutoRenewing
              ? T.tf(
                  '{price} • Subskrypcja odnawialna automatycznie',
                  {'price': priceLabel},
                )
              : T.tf(
                  '{price} • Jednorazowy zakup bez subskrypcji',
                  {'price': priceLabel},
                ),
          key: const Key('paywall_cta_price_disclosure'),
          textAlign: TextAlign.center,
          style: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            TextButton(
              key: const Key('paywall_terms_link'),
              onPressed: onOpenTerms,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                T.t('Regulamin (Terms of Use / EULA)'),
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            TextButton(
              key: const Key('paywall_privacy_link'),
              onPressed: onOpenPrivacy,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                T.t('Polityka Prywatności'),
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
        Center(
          child: TextButton.icon(
            key: const Key('paywall_osk_voucher_button'),
            onPressed: isBusy ? null : () => OskVoucherRedeemSheet.show(context),
            icon: Icon(
              Icons.qr_code_2_rounded,
              size: 18,
              color: colors.primary,
            ),
            label: Text(
              T.t('Masz kod dostępu ze swojej szkoły jazdy OSK?'),
              textAlign: TextAlign.center,
              style: AppTypography.labelLarge.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        Center(
          child: TextButton(
            key: const Key('paywall_restore_button'),
            onPressed: isBusy ? null : onRestore,
            child: Text(
              T.t('Przywróć zakupy (Restore Purchases)'),
              textAlign: TextAlign.center,
              style: AppTypography.labelLarge.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          selectedPlan.isAutoRenewing
              ? T.t(
                  'Subskrypcja odnawia się automatycznie, chyba że zostanie anulowana min. 24 godziny przed końcem bieżącego okresu. Płatność zostanie pobrana z konta Apple ID po potwierdzeniu zakupu. Zarządzanie i anulowanie w Ustawieniach konta App Store.',
                )
              : T.t(
                  'Jednorazowy zakup odblokowujący pełny dostęp bez cyklicznego odnawiania. Płatność zostanie pobrana z konta Apple ID po potwierdzeniu zakupu.',
                ),
          key: const Key('paywall_renewal_disclosure'),
          textAlign: TextAlign.center,
          style: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _ActiveProStatusBanner extends StatelessWidget {
  final PaywallPlan? activePlan;
  final EntitlementSource entitlementSource;
  final String? activeOskSchoolName;
  final DateTime? oskVoucherExpiresAt;
  final bool isDark;

  const _ActiveProStatusBanner({
    required this.activePlan,
    required this.entitlementSource,
    required this.activeOskSchoolName,
    required this.oskVoucherExpiresAt,
    required this.isDark,
  });

  String _formatDate(DateTime date) {
    final String d = date.day.toString().padLeft(2, '0');
    final String m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final bool isOskVoucher =
        entitlementSource == EntitlementSource.oskSchoolVoucher;
    final String planTitle =
        T.t((activePlan ?? PaywallPlan.quarterly).titleKey);
    final String subtitle = isOskVoucher
        ? (activeOskSchoolName != null && activeOskSchoolName!.isNotEmpty
            ? 'Pakiet OSK: $activeOskSchoolName${oskVoucherExpiresAt != null ? ' • ważny do ${_formatDate(oskVoucherExpiresAt!)}' : ''}'
            : 'Pakiet szkoleniowy OSK${oskVoucherExpiresAt != null ? ' • ważny do ${_formatDate(oskVoucherExpiresAt!)}' : ''}')
        : T.tf('Aktywny plan: {plan}', <String, Object?>{
            'plan': planTitle,
          });

    return Container(
      key: const Key('paywall_active_pro_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.successSurfaceDark
            : AppColors.successSurfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.checkmark_seal_fill,
            color: AppColors.success,
            size: 24,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOskVoucher ? T.t('Aktywne PRO (Kurs OSK)') : T.t('Aktywne PRO'),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpiredOskVoucherBanner extends StatelessWidget {
  final String? schoolName;
  final DateTime expiredAt;
  final bool isDark;
  final VoidCallback onRedeemNewCode;

  const _ExpiredOskVoucherBanner({
    required this.schoolName,
    required this.expiredAt,
    required this.isDark,
    required this.onRedeemNewCode,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final String d = expiredAt.day.toString().padLeft(2, '0');
    final String m = expiredAt.month.toString().padLeft(2, '0');
    final String dateText = '$d.$m.${expiredAt.year}';

    return Container(
      key: const Key('paywall_expired_osk_voucher_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.warningSurfaceDark
            : AppColors.warningSurfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.clock_fill,
                size: 20,
                color: AppColors.warning,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  T.t('Twój pakiet OSK wygasł'),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Dostęp z ${schoolName != null && schoolName!.isNotEmpty ? schoolName! : 'szkoły jazdy OSK'} wygasł $dateText. Przedłuż dostęp nowym kodem OSK lub wybierz plan PRO poniżej.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: onRedeemNewCode,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(48, 36),
            ),
            icon: Icon(Icons.qr_code_2_rounded, size: 16, color: colors.primary),
            label: Text(
              T.t('Wpisz nowy kod OSK'),
              style: AppTypography.labelMedium.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DevSimulationControlCard extends StatelessWidget {
  final SubscriptionState subscription;
  final ValueChanged<bool> onTogglePro;
  final VoidCallback onResetLimits;

  const _DevSimulationControlCard({
    required this.subscription,
    required this.onTogglePro,
    required this.onResetLimits,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Material(
      key: const Key('paywall_dev_simulation_card'),
      color: colors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              T.t('Tryb symulacji zakupu (Dev / Tester)'),
              style: AppTypography.labelMedium.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            SwitchListTile.adaptive(
              key: const Key('paywall_dev_pro_switch'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                T.t('Symuluj status PRO'),
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              value: subscription.isProUser,
              onChanged: onTogglePro,
            ),
            OutlinedButton.icon(
              key: const Key('paywall_dev_reset_button'),
              onPressed: onResetLimits,
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: Text(T.t('Resetuj limity Free')),
            ),
          ],
        ),
      ),
    );
  }
}
