import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_voucher_print_preview_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_b2b_order_and_invoicing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Samoobsługowy ekran zamówień B2B dla właścicieli Szkół Jazdy (OSK):
/// walidacja NIP, wybór pakietu kodów lub abonamentu, podgląd umowy RODO art. 28,
/// natychmiastowa konfiguracja brandingu, generacja kodów OSK oraz dokumentów A4.
class OskB2bOrderCheckoutScreen extends ConsumerStatefulWidget {
  final OskB2bPlanType initialPlan;
  final OskSchoolBrandingRegistry? brandingRegistry;
  final SharedPreferences? prefsOverride;
  final OskB2bOrderCloudGateway? cloudGateway;
  final PlatformLegalEntityConfig? legalConfigOverride;

  const OskB2bOrderCheckoutScreen({
    super.key,
    this.initialPlan = OskB2bPlanType.starterTrial10,
    this.brandingRegistry,
    this.prefsOverride,
    this.cloudGateway,
    this.legalConfigOverride,
  });

  @override
  ConsumerState<OskB2bOrderCheckoutScreen> createState() =>
      _OskB2bOrderCheckoutScreenState();
}

class _OskB2bOrderCheckoutScreenState
    extends ConsumerState<OskB2bOrderCheckoutScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _schoolNameController;
  late final TextEditingController _nipController;
  late final TextEditingController _addressController;
  late final TextEditingController _registryController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  late OskB2bPlanType _selectedPlan;
  OskB2bPaymentMethod _selectedPaymentMethod = OskB2bPaymentMethod.bankTransfer;
  bool _acceptedB2bTerms = false;
  bool _acceptedRodoDpa = false;
  bool _showConsentErrors = false;
  bool _isSubmitting = false;
  OskB2bOrderResult? _orderResult;
  int _resultTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedPlan = widget.initialPlan;
    _schoolNameController = TextEditingController();
    _nipController = TextEditingController();
    _addressController = TextEditingController();
    _registryController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    unawaited(PlatformLegalConfigService.instance.load());
  }

  @override
  void dispose() {
    _schoolNameController.dispose();
    _nipController.dispose();
    _addressController.dispose();
    _registryController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    setState(() {
      _showConsentErrors = true;
    });
    final bool formOk = _formKey.currentState?.validate() ?? false;
    if (!formOk || !_acceptedB2bTerms || !_acceptedRodoDpa) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final SharedPreferences? prefs =
          widget.prefsOverride ?? ref.read(sharedPreferencesProvider);
      final OskB2bOrderRequest request = OskB2bOrderRequest(
        schoolName: _schoolNameController.text,
        nip: _nipController.text,
        address: _addressController.text,
        oskRegistryNumber: _registryController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        planType: _selectedPlan,
        acceptedB2bTerms: _acceptedB2bTerms,
        acceptedRodoDpa: _acceptedRodoDpa,
        paymentMethod: _selectedPlan == OskB2bPlanType.starterTrial10
            ? OskB2bPaymentMethod.freeTrial
            : _selectedPaymentMethod,
      );

      final OskB2bOrderResult result =
          await OskB2bOrderAndInvoicingService.submitOrder(
        request,
        brandingRegistry: widget.brandingRegistry,
        prefs: prefs,
        cloudGateway: widget.cloudGateway,
        legalConfig: widget.legalConfigOverride,
      );

      if (!mounted) return;
      setState(() {
        _orderResult = result;
        _isSubmitting = false;
        _resultTabIndex = result.generatedVouchers.isNotEmpty ? 0 : 1;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nie udało się przetworzyć zamówienia: $e'),
          backgroundColor: context.appColors.error,
        ),
      );
    }
  }

  void _openRodoPreviewDialog() {
    final String previewText =
        OskB2bOrderAndInvoicingService.buildOfflineRodoPreviewText(
      schoolName: _schoolNameController.text,
      nip: _nipController.text,
      address: _addressController.text,
      oskRegistryNumber: _registryController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      legalConfig: widget.legalConfigOverride,
    );

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return AlertDialog(
          key: const Key('b2b_rodo_preview_dialog'),
          backgroundColor: colors.card,
          title: Text(
            'Umowa Powierzenia Danych Osobowych (RODO art. 28)',
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          content: SizedBox(
            width: 680,
            height: 420,
            child: SingleChildScrollView(
              child: SelectableText(
                previewText,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                  height: 1.5,
                ),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _acceptedRodoDpa = true;
                });
                Navigator.of(dialogContext).pop();
              },
              icon: const Icon(Icons.verified_user_rounded, size: 18),
              label: const Text('Akceptuję umowę RODO'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _copyToClipboard(String text, String toastMessage) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(toastMessage)),
    );
  }

  void _openA4VoucherSheet(OskB2bOrderResult result) {
    final OskAdminSchoolProfile school = OskAdminSchoolProfile(
      schoolCode: result.schoolBranding.schoolId,
      schoolName: result.schoolBranding.schoolName,
      registryNumber: result.schoolBranding.oskRegistryNumber,
      city: result.schoolBranding.city,
      address: result.schoolBranding.address,
      leadInstructorName: 'Biuro OSK',
      wordCenterName: 'WORD ${result.schoolBranding.city}',
      accentColorHex: result.schoolBranding.accentColorHex,
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => OskVoucherPrintPreviewScreen(
          school: school,
          records: result.generatedVouchers,
          initialSchoolPhone: result.schoolBranding.phoneNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.card,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        title: Text(
          _orderResult == null
              ? 'Zamówienie Pakietu OSK (B2B & RODO)'
              : 'Zamówienie Zrealizowane – Dokumenty & Kody',
          style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
        ),
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: animDuration,
          child: _orderResult == null
              ? _buildCheckoutForm(context, colors)
              : _buildConfirmationView(context, colors, _orderResult!),
        ),
      ),
    );
  }

  Widget _buildCheckoutForm(
    BuildContext context,
    AppColorExtension colors,
  ) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool isDesktop = width >= 1024;
    final OskB2bPlanSpec selectedSpec =
        OskB2bOrderAndInvoicingService.specForPlan(_selectedPlan);

    final Widget leftColumn = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildSectionCard(
            colors: colors,
            title: '1. Wybierz Plan dla Twojej Szkoły Jazdy (OSK)',
            icon: Icons.workspace_premium_rounded,
            child: Column(
              children: OskB2bOrderAndInvoicingService.availablePlans
                  .map((OskB2bPlanSpec plan) => _buildPlanOption(colors, plan))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            colors: colors,
            title: '2. Dane Ośrodka Szkolenia Kierowców (do Faktury i RODO)',
            icon: Icons.business_rounded,
            child: Column(
              children: <Widget>[
                _buildField(
                  fieldKey: const Key('b2b_checkout_school_name'),
                  controller: _schoolNameController,
                  label: 'Nazwa firmy / OSK',
                  hint: 'np. OSK Auto-Start Jan Kowalski',
                  icon: Icons.school_rounded,
                  validator: (String? v) {
                    if (v == null || v.trim().length < 3) {
                      return 'Podaj pełną nazwę firmy / OSK (min. 3 znaki).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: _buildField(
                        fieldKey: const Key('b2b_checkout_nip'),
                        controller: _nipController,
                        label: 'NIP (10 cyfr)',
                        hint: 'np. 526-104-08-28',
                        icon: Icons.badge_rounded,
                        keyboardType: TextInputType.number,
                        validator: (String? v) {
                          if (!OskB2bOrderAndInvoicingService.isValidPolishNip(
                            v ?? '',
                          )) {
                            return 'Nieprawidłowy NIP (10 cyfr + suma kontrolna).';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildField(
                        fieldKey: const Key('b2b_checkout_registry_number'),
                        controller: _registryController,
                        label: 'Nr w rejestrze OSK',
                        hint: 'np. 00421464P',
                        icon: Icons.verified_rounded,
                        validator: (String? v) {
                          if (v == null || v.trim().length < 4) {
                            return 'Podaj numer z rejestru OSK.';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildField(
                  fieldKey: const Key('b2b_checkout_address'),
                  controller: _addressController,
                  label: 'Adres siedziby OSK',
                  hint: 'np. ul. Piłsudskiego 74, 50-020 Wrocław',
                  icon: Icons.location_on_rounded,
                  validator: (String? v) {
                    if (v == null || v.trim().length < 6) {
                      return 'Podaj pełny adres siedziby OSK.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: _buildField(
                        fieldKey: const Key('b2b_checkout_email'),
                        controller: _emailController,
                        label: 'E-mail biura OSK',
                        hint: 'biuro@twoj-osk.pl',
                        icon: Icons.email_rounded,
                        keyboardType: TextInputType.emailAddress,
                        validator: (String? v) {
                          final String trimmed = (v ?? '').trim();
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(trimmed)) {
                            return 'Podaj poprawny e-mail.';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildField(
                        fieldKey: const Key('b2b_checkout_phone'),
                        controller: _phoneController,
                        label: 'Telefon kontaktowy',
                        hint: '+48 500 600 700',
                        icon: Icons.phone_rounded,
                        keyboardType: TextInputType.phone,
                        validator: (String? v) {
                          final String digits =
                              (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                          if (digits.length < 9) {
                            return 'Min. 9 cyfr telefonu.';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            colors: colors,
            title: '3. Obowiązkowe Zgody B2B i Umowa Powierzenia RODO (art. 28)',
            icon: Icons.gavel_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CheckboxListTile(
                  key: const Key('b2b_consent_terms'),
                  contentPadding: EdgeInsets.zero,
                  value: _acceptedB2bTerms,
                  onChanged: (bool? val) {
                    setState(() => _acceptedB2bTerms = val ?? false);
                  },
                  title: Text(
                    'Akceptuję Regulamin Współpracy B2B dla Ośrodków Szkolenia Kierowców',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (_showConsentErrors && !_acceptedB2bTerms)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      'Wymagana akceptacja Regulaminu B2B.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ),
                CheckboxListTile(
                  key: const Key('b2b_consent_rodo'),
                  contentPadding: EdgeInsets.zero,
                  value: _acceptedRodoDpa,
                  onChanged: (bool? val) {
                    setState(() => _acceptedRodoDpa = val ?? false);
                  },
                  title: Text(
                    'Akceptuję Umowę Powierzenia Przetwarzania Danych Osobowych (RODO art. 28)',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Administrator: OSK • Przetwarzający: Wydawca platformy • Zakres: imię, nazwisko, opcjonalny nr PKK i wyniki teorii.',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (_showConsentErrors && !_acceptedRodoDpa)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      'Wymagana akceptacja Umowy Powierzenia RODO.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('b2b_preview_rodo_button'),
                  onPressed: _openRodoPreviewDialog,
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text(
                    'Przeczytaj pełną treść Umowy Powierzenia RODO (offline)',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final Widget summaryCard = _buildOrderSummaryCard(colors, selectedSpec);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(flex: 7, child: leftColumn),
                    const SizedBox(width: 24),
                    Expanded(flex: 4, child: summaryCard),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    leftColumn,
                    const SizedBox(height: 16),
                    summaryCard,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildPlanOption(AppColorExtension colors, OskB2bPlanSpec plan) {
    final bool selected = _selectedPlan == plan.type;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: selected,
        label: plan.title,
        child: InkWell(
          key: Key('b2b_plan_${plan.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _selectedPlan = plan.type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? colors.primary.withValues(alpha: 0.10)
                  : colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? colors.primary : colors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? colors.primary : colors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              plan.title,
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          if (plan.badgeLabel != null) ...<Widget>[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: plan.isFreeTrial
                                    ? colors.success
                                    : colors.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                plan.badgeLabel!,
                                style: AppTypography.labelSmall.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        plan.subtitle,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      plan.priceLabel,
                      style: AppTypography.titleMedium.copyWith(
                        color: plan.isFreeTrial
                            ? colors.success
                            : colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      plan.perStudentLabel,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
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

  Widget _buildOrderSummaryCard(
    AppColorExtension colors,
    OskB2bPlanSpec plan,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Podsumowanie Zamówienia B2B',
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  plan.title,
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ...plan.highlights.map(
                  (String item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: colors.success,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item,
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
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
          const SizedBox(height: 16),
          if (plan.grossPriceGrosze > 0) ...<Widget>[
            Text(
              'Metoda rozliczenia B2B:',
              style: AppTypography.labelLarge.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<OskB2bPaymentMethod>(
              key: const Key('b2b_payment_method_selector'),
              segments: const <ButtonSegment<OskB2bPaymentMethod>>[
                ButtonSegment<OskB2bPaymentMethod>(
                  value: OskB2bPaymentMethod.bankTransfer,
                  icon: Icon(Icons.account_balance_rounded, size: 16),
                  label: Text('Przelew IBAN'),
                ),
                ButtonSegment<OskB2bPaymentMethod>(
                  value: OskB2bPaymentMethod.blikPhone,
                  icon: Icon(Icons.phone_android_rounded, size: 16),
                  label: Text('BLIK na telefon'),
                ),
              ],
              selected: <OskB2bPaymentMethod>{_selectedPaymentMethod},
              onSelectionChanged: (Set<OskB2bPaymentMethod> next) {
                if (next.isNotEmpty) {
                  setState(() => _selectedPaymentMethod = next.first);
                }
              },
            ),
            const SizedBox(height: 16),
          ],
          _summaryRow(colors, 'Wartość netto:', plan.formattedNetPln),
          const SizedBox(height: 6),
          _summaryRow(
            colors,
            'Podatek VAT (${plan.vatRatePercent}%):',
            plan.formattedVatPln,
          ),
          const Divider(height: 20),
          _summaryRow(
            colors,
            'Razem brutto:',
            plan.priceLabel,
            isTotal: true,
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              key: const Key('b2b_checkout_submit_button'),
              onPressed: _isSubmitting ? null : _submitOrder,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.bolt_rounded),
              label: Text(
                plan.isFreeTrial
                    ? 'Aktywuj 10 kodów i wygeneruj dokumenty'
                    : 'Złóż zamówienie i wygeneruj Proformę + RODO',
                style: AppTypography.labelLarge.copyWith(color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Po zatwierdzeniu natychmiast otrzymasz: pakiet kodów OSK-..., arkusz A4 do druku, dokument rozliczeniowy oraz podpisaną umowę RODO art. 28.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationView(
    BuildContext context,
    AppColorExtension colors,
    OskB2bOrderResult result,
  ) {
    return SingleChildScrollView(
      key: const Key('b2b_order_confirmation_view'),
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.successSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colors.success),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.check_circle_rounded,
                          color: colors.success,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                      child: Text(
                        result.isPendingTransfer
                            ? 'Zamówienie ${result.orderId} zarejestrowane (oczekuje na wpłatę)'
                            : 'Zamówienie ${result.orderId} zrealizowane!',
                        style: AppTypography.headlineSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  result.isPendingTransfer
                      ? 'Zarejestrowano zamówienie dla ${result.schoolBranding.schoolName}. '
                          'Po zaksięgowaniu przelewu lub BLIKa (${result.invoiceDocument.formattedGross}) '
                          'pula ${result.plan.voucherCount} kodów OSK zostanie aktywowana w Panelu OSK.'
                      : 'Skonfigurowano Co-Branding dla ${result.schoolBranding.schoolName} '
                          '(ID: ${result.schoolBranding.schoolId}) oraz wygenerowano '
                          '${result.generatedVouchers.length} aktywnych kodów OSK.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                if (result.generatedVouchers.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      FilledButton.icon(
                        key: const Key('b2b_open_a4_print_sheet_button'),
                        onPressed: () => _openA4VoucherSheet(result),
                        icon: const Icon(Icons.print_rounded, size: 18),
                        label: const Text(
                          'Otwórz Arkusz A4 z kodami QR do druku',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _copyToClipboard(
                          result.generatedVouchers
                              .map((OskAdminVoucherRecord v) => v.code)
                              .join('\n'),
                          'Skopiowano wszystkie kody OSK do schowka.',
                        ),
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: const Text('Kopiuj wszystkie kody'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!result.invoiceDocument.isPaidZeroOrder) ...<Widget>[
            const SizedBox(height: 16),
            _buildManualPaymentInstructionsCard(colors, result),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              if (result.generatedVouchers.isNotEmpty)
                ChoiceChip(
                  key: const Key('b2b_result_tab_vouchers'),
                  label: Text(
                    'Kody OSK (${result.generatedVouchers.length})',
                  ),
                  selected: _resultTabIndex == 0,
                  onSelected: (_) => setState(() => _resultTabIndex = 0),
                ),
              ChoiceChip(
                key: const Key('b2b_result_tab_invoice'),
                label: Text(
                  result.invoiceDocument.isPaidZeroOrder
                      ? 'Rachunek / Potwierdzenie 0 zł'
                      : 'Faktura Proforma B2B',
                ),
                selected: _resultTabIndex == 1,
                onSelected: (_) => setState(() => _resultTabIndex = 1),
              ),
              ChoiceChip(
                key: const Key('b2b_result_tab_rodo'),
                label: const Text('Umowa Powierzenia RODO (A4)'),
                selected: _resultTabIndex == 2,
                onSelected: (_) => setState(() => _resultTabIndex = 2),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_resultTabIndex == 0 && result.generatedVouchers.isNotEmpty)
            _buildVouchersListCard(colors, result)
          else if (_resultTabIndex == 2)
            _buildRodoPreviewCard(colors, result.rodoDpaDocument)
          else
            _buildInvoicePreviewCard(colors, result.invoiceDocument),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManualPaymentInstructionsCard(
    AppColorExtension colors,
    OskB2bOrderResult result,
  ) {
    final String iban = result.iban.isNotEmpty
        ? result.iban
        : result.invoiceDocument.iban;
    final String blikPhone = result.blikPhone.isNotEmpty
        ? result.blikPhone
        : result.invoiceDocument.blikPhone;
    final String titleRef = result.paymentReference.isNotEmpty
        ? result.paymentReference
        : result.orderId;

    return _buildSectionCard(
      colors: colors,
      title: 'Instrukcja Opłacenia Proformy (Przelew IBAN / BLIK na telefon)',
      icon: Icons.account_balance_rounded,
      child: Column(
        key: const Key('b2b_manual_payment_instructions_card'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Wybrana forma płatności: ${result.paymentMethod.labelPl}. '
            'Wpłać kwotę ${result.invoiceDocument.formattedGross}, podając obowiązkowy tytuł przelewu z numerem zamówienia:',
            style: AppTypography.bodyMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 12),
          _copyablePaymentDetailRow(
            colors: colors,
            label: 'Tytuł przelewu / nr referencyjny:',
            value: '$titleRef (${result.orderId})',
            copyValue: titleRef,
            toast: 'Skopiowano tytuł przelewu do schowka.',
          ),
          if (iban.isNotEmpty)
            _copyablePaymentDetailRow(
              colors: colors,
              label: 'Numer rachunku (IBAN):',
              value: iban,
              copyValue: iban,
              toast: 'Skopiowano numer IBAN do schowka.',
            ),
          if (blikPhone.isNotEmpty)
            _copyablePaymentDetailRow(
              colors: colors,
              label: 'BLIK na telefon:',
              value: blikPhone,
              copyValue: blikPhone,
              toast: 'Skopiowano numer BLIK do schowka.',
            ),
          if (iban.isEmpty && blikPhone.isEmpty)
            Text(
              'Dane konta IBAN oraz telefonu BLIK zostaną pobrane po uzupełnieniu dokumentu platform_config/legal_entity.',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _copyablePaymentDetailRow({
    required AppColorExtension colors,
    required String label,
    required String value,
    required String copyValue,
    required String toast,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SelectableText(
                    value,
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Kopiuj',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: () => _copyToClipboard(copyValue, toast),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVouchersListCard(
    AppColorExtension colors,
    OskB2bOrderResult result,
  ) {
    return _buildSectionCard(
      colors: colors,
      title: 'Wygenerowana Pula Kodów OSK (${result.generatedVouchers.length} szt.)',
      icon: Icons.confirmation_number_rounded,
      child: Column(
        children: result.generatedVouchers
            .asMap()
            .entries
            .map((MapEntry<int, OskAdminVoucherRecord> entry) {
          final OskAdminVoucherRecord v = entry.value;
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 14,
              backgroundColor: colors.primary.withValues(alpha: 0.12),
              child: Text(
                '${entry.key + 1}',
                style: AppTypography.labelSmall.copyWith(
                  color: colors.primary,
                ),
              ),
            ),
            title: SelectableText(
              v.code,
              style: AppTypography.titleSmall.copyWith(
                color: colors.textPrimary,
                fontFamily: 'monospace',
              ),
            ),
            subtitle: Text(
              'Kat. ${v.category} • ${v.durationDays} dni PRO + E-Wykłady OSK',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            trailing: IconButton(
              tooltip: 'Kopiuj kod',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: () => _copyToClipboard(
                v.code,
                'Skopiowano kod ${v.code}',
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInvoicePreviewCard(
    AppColorExtension colors,
    OskB2bInvoiceDocument doc,
  ) {
    return _buildSectionCard(
      colors: colors,
      title: '${doc.documentTitle} (${doc.documentNumber})',
      icon: Icons.receipt_long_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Sprzedawca: ${doc.sellerName} (NIP: ${doc.sellerNip})',
            style: AppTypography.bodyMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            'Nabywca: ${doc.buyerName} | NIP: ${doc.buyerNip} | Nr OSK: ${doc.buyerOskRegistryNumber}',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Adres: ${doc.buyerAddress} | E-mail: ${doc.buyerEmail}',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const Divider(height: 20),
          Text(
            doc.itemDescription,
            style: AppTypography.bodyMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 10),
          _summaryRow(colors, 'Netto:', doc.formattedNet),
          _summaryRow(
            colors,
            'VAT (${doc.vatRatePercent}%):',
            doc.formattedVat,
          ),
          _summaryRow(colors, 'Brutto:', doc.formattedGross, isTotal: true),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _copyToClipboard(
              doc.printableHtml,
              'Skopiowano dokument HTML A4 do schowka (gotowy do druku).',
            ),
            icon: const Icon(Icons.code_rounded, size: 18),
            label: const Text('Kopiuj dokument A4 (HTML do druku / PDF)'),
          ),
        ],
      ),
    );
  }

  Widget _buildRodoPreviewCard(
    AppColorExtension colors,
    OskRodoDpaDocument doc,
  ) {
    return _buildSectionCard(
      colors: colors,
      title: 'Podpisana Umowa RODO art. 28 (${doc.agreementNumber})',
      icon: Icons.verified_user_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.successSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Podpis elektroniczny SHA-256: ${doc.signatureSha256}',
              style: AppTypography.labelSmall.copyWith(
                color: colors.success,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            doc.plainText,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _copyToClipboard(
              doc.printableHtml,
              'Skopiowano Umowę RODO A4 (HTML) do schowka.',
            ),
            icon: const Icon(Icons.print_rounded, size: 18),
            label: const Text('Kopiuj Umowę RODO A4 (HTML do druku / PDF)'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required AppColorExtension colors,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, color: colors.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required Key fieldKey,
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Widget _summaryRow(
    AppColorExtension colors,
    String label,
    String value, {
    bool isTotal = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: (isTotal ? AppTypography.titleMedium : AppTypography.bodyMedium)
              .copyWith(
            color: isTotal ? colors.textPrimary : colors.textSecondary,
          ),
        ),
        Text(
          value,
          style: (isTotal ? AppTypography.titleLarge : AppTypography.bodyMedium)
              .copyWith(
            color: colors.textPrimary,
            fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
