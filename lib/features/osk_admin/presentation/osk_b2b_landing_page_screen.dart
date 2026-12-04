import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/platform_remote_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_b2b_sales_pitch_demo_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_b2b_order_and_invoicing_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/theme_quick_toggle_pill.dart';

/// Aktywnie podświetlone urządzenie w sekcji Hero na Landing Page B2B.
enum _PreviewDeviceType { laptop, iphone, android }

/// Publiczny, wysokokonwertujący Landing Page B2B dostępny pod `/dla-szkol-jazdy`
/// bez konieczności logowania lub przechodzenia onboardingu kursanta.
class OskB2bLandingPageScreen extends ConsumerStatefulWidget {
  const OskB2bLandingPageScreen({super.key});

  @override
  ConsumerState<OskB2bLandingPageScreen> createState() =>
      _OskB2bLandingPageScreenState();
}

class _OskB2bLandingPageScreenState
    extends ConsumerState<OskB2bLandingPageScreen> {
  static const String _leadStorageKey = 'osk_b2b_free_starter_leads_v1';

  final ScrollController _scrollController = ScrollController();

  final GlobalKey _featuresSectionKey = GlobalKey();
  final GlobalKey _protocolsCardKey = GlobalKey();
  final GlobalKey _calculatorSectionKey = GlobalKey();
  final GlobalKey _pricingSectionKey = GlobalKey();
  final GlobalKey _freeCodesFormKey = GlobalKey();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _schoolNameController = TextEditingController();
  final TextEditingController _ownerNameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();

  _PreviewDeviceType _focusedDevice = _PreviewDeviceType.laptop;
  String _previewSchoolName = 'OSK Mistrzowie Jazdy';

  int _monthlyStudents = 45;
  OskCompetitorTier _competitorTier = OskCompetitorTier.traditionalWithBook;
  OskOurPricingPlan _pricingPlan = OskOurPricingPlan.schoolSubscription;

  LicenseCategory _selectedCategory = LicenseCategory.b;
  bool _isSubmitting = false;
  bool _isOpeningDemo = false;
  List<String> _generatedCodes = const <String>[];
  String? _generatedSchoolId;

  @override
  void dispose() {
    _scrollController.dispose();
    _schoolNameController.dispose();
    _ownerNameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Duration _animDuration(bool reduceMotion) =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

  Future<void> _scrollToSection(GlobalKey key, bool reduceMotion) async {
    final BuildContext? targetContext = key.currentContext;
    if (targetContext == null) return;
    await Scrollable.ensureVisible(
      targetContext,
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      alignment: 0.06,
    );
  }

  Future<void> _openLiveDemo() async {
    if (_isOpeningDemo) return;
    setState(() => _isOpeningDemo = true);
    try {
      if (!mounted) return;
      context.go('/osk-admin');
    } finally {
      if (mounted) {
        setState(() => _isOpeningDemo = false);
      }
    }
  }

  Future<void> _submitFreeCodesForm() async {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate() || _isSubmitting) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final String schoolName = _schoolNameController.text.trim();
      final String ownerName = _ownerNameController.text.trim();
      final String contact = _contactController.text.trim();
      final String schoolId =
          OskB2bOrderAndInvoicingService.deriveSchoolId(schoolName);

      final int baseSalt = DateTime.now().microsecondsSinceEpoch;
      final List<String> codes = List<String>.generate(
        10,
        (int index) => OskVoucherService.generateBatchVoucherCode(
          schoolId: schoolId,
          sequenceIndex: index + 1,
          category: _selectedCategory,
          durationDays: 90,
          salt: baseSalt + index * 31,
        ),
        growable: false,
      );

      final prefs = ref.read(sharedPreferencesProvider);
      if (prefs != null) {
        final List<Map<String, Object?>> existing = <Map<String, Object?>>[];
        final String? raw = prefs.getString(_leadStorageKey);
        if (raw != null && raw.isNotEmpty) {
          try {
            final Object? decoded = jsonDecode(raw);
            if (decoded is List) {
              for (final Object? item in decoded) {
                if (item is Map) {
                  existing.add(Map<String, Object?>.from(item));
                }
              }
            }
          } catch (_) {
            // Ignorujemy uszkodzony wcześniejszy zapis, nadpisując nowym wpisem.
          }
        }
        existing.add(<String, Object?>{
          'schoolName': schoolName,
          'schoolId': schoolId,
          'ownerName': ownerName,
          'contact': contact,
          'category': _selectedCategory.code,
          'codes': codes,
          'createdAt': DateTime.now().toIso8601String(),
        });
        await prefs.setString(_leadStorageKey, jsonEncode(existing));
      }

      if (!mounted) return;
      setState(() {
        _generatedCodes = codes;
        _generatedSchoolId = schoolId;
        _previewSchoolName = schoolName;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _copyAllGeneratedCodes() async {
    if (_generatedCodes.isEmpty) return;
    final String payload = [
      'Nauka Jazdy OSK — 10 Darmowych Kodów Startowych PRO (${_generatedSchoolId ?? 'OSK'})',
      for (int i = 0; i < _generatedCodes.length; i++)
        '${i + 1}. ${_generatedCodes[i]}',
    ].join('\n');

    await Clipboard.setData(ClipboardData(text: payload));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Skopiowano 10 kodów startowych PRO do schowka.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    final OskB2bSavingsQuote savingsQuote = OskB2bSavingsQuote.calculate(
      monthlyStudents: _monthlyStudents,
      competitorTier: _competitorTier,
      pricingPlan: _pricingPlan,
    );

    return Scaffold(
      key: const Key('b2b_landing_page_screen'),
      backgroundColor: colors.background,
      body: FocusTraversalGroup(
        child: SafeArea(
          child: Column(
            children: [
              _TopB2bNavBar(
                isOpeningDemo: _isOpeningDemo,
                onScrollToFeatures: () =>
                    _scrollToSection(_featuresSectionKey, reduceMotion),
                onScrollToCalculator: () =>
                    _scrollToSection(_calculatorSectionKey, reduceMotion),
                onScrollToProtocols: () =>
                    _scrollToSection(_protocolsCardKey, reduceMotion),
                onScrollToPricing: () =>
                    _scrollToSection(_pricingSectionKey, reduceMotion),
                onOpenAdminLogin: () => context.go('/osk-admin'),
                onOpenLiveDemo: _openLiveDemo,
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(bottom: 64),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1240),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _HeroAndThreeScreensSection(
                              key: const Key('b2b_landing_hero_section'),
                              focusedDevice: _focusedDevice,
                              previewSchoolName: _previewSchoolName,
                              animDuration: _animDuration(reduceMotion),
                              onSelectDevice: (_PreviewDeviceType device) {
                                setState(() => _focusedDevice = device);
                              },
                              onGetFreeCodesTap: () => _scrollToSection(
                                _freeCodesFormKey,
                                reduceMotion,
                              ),
                              onOpenLiveDemo: _openLiveDemo,
                            ),
                            const SizedBox(height: 52),
                            _FourProblemsSection(
                              key: _featuresSectionKey,
                              protocolsCardKey: _protocolsCardKey,
                              onOpenCheckout: () =>
                                  context.go('/osk-b2b/checkout'),
                              onScrollToCalculator: () => _scrollToSection(
                                _calculatorSectionKey,
                                reduceMotion,
                              ),
                            ),
                            const SizedBox(height: 52),
                            _CalculatorAndPricingSection(
                              calculatorKey: _calculatorSectionKey,
                              pricingKey: _pricingSectionKey,
                              monthlyStudents: _monthlyStudents,
                              competitorTier: _competitorTier,
                              pricingPlan: _pricingPlan,
                              quote: savingsQuote,
                              onStudentsChanged: (int value) {
                                setState(() => _monthlyStudents = value);
                              },
                              onCompetitorChanged: (OskCompetitorTier tier) {
                                setState(() => _competitorTier = tier);
                              },
                              onPlanChanged: (OskOurPricingPlan plan) {
                                setState(() => _pricingPlan = plan);
                              },
                              onOpenCheckout: () =>
                                  context.go('/osk-b2b/checkout'),
                              onScrollToFreeForm: () => _scrollToSection(
                                _freeCodesFormKey,
                                reduceMotion,
                              ),
                            ),
                            const SizedBox(height: 44),
                            _FreeStarterCodesFormSection(
                              key: _freeCodesFormKey,
                              formKey: _formKey,
                              schoolNameController: _schoolNameController,
                              ownerNameController: _ownerNameController,
                              contactController: _contactController,
                              selectedCategory: _selectedCategory,
                              isSubmitting: _isSubmitting,
                              generatedCodes: _generatedCodes,
                              generatedSchoolId: _generatedSchoolId,
                              onCategoryChanged: (LicenseCategory cat) {
                                setState(() => _selectedCategory = cat);
                              },
                              onSubmit: _submitFreeCodesForm,
                              onCopyAll: _copyAllGeneratedCodes,
                              onOpenAdminPortal: () => context.go('/osk-admin'),
                            ),
                            const SizedBox(height: 40),
                            _B2bFooter(
                              onOpenAdminLogin: () => context.go('/osk-admin'),
                              onOpenStudentApp: () => context.go('/dashboard'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopB2bNavBar extends StatelessWidget {
  final bool isOpeningDemo;
  final VoidCallback onScrollToFeatures;
  final VoidCallback onScrollToCalculator;
  final VoidCallback onScrollToProtocols;
  final VoidCallback onScrollToPricing;
  final VoidCallback onOpenAdminLogin;
  final VoidCallback onOpenLiveDemo;

  const _TopB2bNavBar({
    required this.isOpeningDemo,
    required this.onScrollToFeatures,
    required this.onScrollToCalculator,
    required this.onScrollToProtocols,
    required this.onScrollToPricing,
    required this.onOpenAdminLogin,
    required this.onOpenLiveDemo,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(bottom: BorderSide(color: colors.border)),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 28 : 14,
        vertical: 12,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      key: const Key('b2b_landing_nav_logo'),
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.directions_car_filled_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nauka Jazdy OSK',
                                style: AppTypography.titleSmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Platforma Szkoleniowa dla Ośrodków Szkolenia Kierowców (OSK)',
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isDesktop) ...[
                    const SizedBox(width: 8),
                    const ThemeQuickTogglePill(),
                  ],
                  if (isDesktop)
                    Flexible(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.end,
                          children: [
                            _NavJumpLink(
                              key: const Key('b2b_landing_nav_features'),
                              label: 'Funkcje dla OSK',
                              onPressed: onScrollToFeatures,
                            ),
                            _NavJumpLink(
                              key: const Key('b2b_landing_nav_calculator'),
                              label: 'Kalkulator Oszczędności',
                              onPressed: onScrollToCalculator,
                            ),
                            _NavJumpLink(
                              key: const Key('b2b_landing_nav_protocols'),
                              label: 'Protokoły dla Starostwa',
                              onPressed: onScrollToProtocols,
                            ),
                            _NavJumpLink(
                              key: const Key('b2b_landing_nav_pricing'),
                              label: 'Cennik Hurtowy Kodów',
                              onPressed: onScrollToPricing,
                            ),
                            const ThemeQuickTogglePill(showLabel: true),
                            OutlinedButton(
                              key: const Key('b2b_landing_login_button'),
                              onPressed: onOpenAdminLogin,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 44),
                                foregroundColor: colors.textPrimary,
                                side: BorderSide(color: colors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Zaloguj do Panelu OSK'),
                            ),
                            if (PlatformRemoteConfigService
                                .instance.enableB2bDemoPreview)
                              FilledButton.icon(
                                key: const Key('b2b_landing_live_demo_button'),
                                onPressed: isOpeningDemo ? null : onOpenLiveDemo,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(48, 44),
                                  backgroundColor: colors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: isOpeningDemo
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.play_circle_fill_rounded,
                                        size: 18),
                                label: const Text('Otwórz Żywe Demo'),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (!isDesktop) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      key: const Key('b2b_landing_login_button'),
                      onPressed: onOpenAdminLogin,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 42),
                        foregroundColor: colors.textPrimary,
                        side: BorderSide(color: colors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Zaloguj do Panelu OSK'),
                    ),
                    if (PlatformRemoteConfigService
                        .instance.enableB2bDemoPreview)
                      FilledButton.icon(
                        key: const Key('b2b_landing_live_demo_button'),
                        onPressed: isOpeningDemo ? null : onOpenLiveDemo,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 42),
                          backgroundColor: colors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: isOpeningDemo
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.play_circle_fill_rounded,
                                size: 18),
                        label: const Text('Otwórz Żywe Demo'),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _NavJumpLink(
                        key: const Key('b2b_landing_nav_features'),
                        label: 'Funkcje dla OSK',
                        onPressed: onScrollToFeatures,
                      ),
                      _NavJumpLink(
                        key: const Key('b2b_landing_nav_calculator'),
                        label: 'Kalkulator Oszczędności',
                        onPressed: onScrollToCalculator,
                      ),
                      _NavJumpLink(
                        key: const Key('b2b_landing_nav_protocols'),
                        label: 'Protokoły dla Starostwa',
                        onPressed: onScrollToProtocols,
                      ),
                      _NavJumpLink(
                        key: const Key('b2b_landing_nav_pricing'),
                        label: 'Cennik Hurtowy Kodów',
                        onPressed: onScrollToPricing,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NavJumpLink extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _NavJumpLink({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 40),
        foregroundColor: colors.textSecondary,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      child: Text(
        label,
        style: AppTypography.labelMedium.copyWith(color: colors.textPrimary),
      ),
    );
  }
}

class _HeroAndThreeScreensSection extends StatelessWidget {
  final _PreviewDeviceType focusedDevice;
  final String previewSchoolName;
  final Duration animDuration;
  final ValueChanged<_PreviewDeviceType> onSelectDevice;
  final VoidCallback onGetFreeCodesTap;
  final VoidCallback onOpenLiveDemo;

  const _HeroAndThreeScreensSection({
    super.key,
    required this.focusedDevice,
    required this.previewSchoolName,
    required this.animDuration,
    required this.onSelectDevice,
    required this.onGetFreeCodesTap,
    required this.onOpenLiveDemo,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    final Widget pitchColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.primary.withValues(alpha: 0.25)),
          ),
          child: Text(
            'OFERTA B2B DLA WŁAŚCICIELI I KIEROWNIKÓW OSK • STAN PRAWNY 2026',
            style: AppTypography.labelSmall.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Jeden kod kursanta. Twoja marka OSK na Laptopie 16:9, iPhonie i Androidzie.',
          style: (isDesktop
                  ? AppTypography.displayLarge
                  : AppTypography.headlineLarge)
              .copyWith(
            color: colors.textPrimary,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Zastąp drogie hurtowe kody i papierowe książki kompletną platformą z 30h e-wykładów, oficjalnymi znakami 1:1 SVG, AI Instruktorem i automatycznymi protokołami A4 dla Starostwa.',
          style: AppTypography.bodyLarge.copyWith(
            color: colors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: onGetFreeCodesTap,
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 52),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                backgroundColor: colors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.card_giftcard_rounded),
              label: const Text('Pobierz 10 Darmowych Kodów PRO'),
            ),
            OutlinedButton.icon(
              onPressed: onOpenLiveDemo,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 52),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                foregroundColor: colors.textPrimary,
                side: BorderSide(color: colors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.dashboard_customize_rounded),
              label: Text(
                PlatformRemoteConfigService.instance.enableB2bDemoPreview
                    ? 'Przetestuj Panel OSK na żywo'
                    : 'Zaloguj się lub zarejestruj swój OSK',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            _FeaturePill(icon: Icons.play_lesson_rounded, label: '30h e-wykładów'),
            _FeaturePill(icon: Icons.verified_rounded, label: 'Znaki 1:1 SVG'),
            _FeaturePill(icon: Icons.auto_awesome_rounded, label: 'AI Instruktor 24/7'),
            _FeaturePill(icon: Icons.qr_code_2_rounded, label: '1 kod = 3 urządzenia'),
          ],
        ),
      ],
    );

    final Widget screensPreview = _ThreeDevicesInteractivePreview(
      focusedDevice: focusedDevice,
      previewSchoolName: previewSchoolName,
      animDuration: animDuration,
      onSelectDevice: onSelectDevice,
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(flex: 5, child: pitchColumn),
          const SizedBox(width: 28),
          Expanded(flex: 6, child: screensPreview),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pitchColumn,
        const SizedBox(height: 28),
        screensPreview,
      ],
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _ThreeDevicesInteractivePreview extends StatelessWidget {
  final _PreviewDeviceType focusedDevice;
  final String previewSchoolName;
  final Duration animDuration;
  final ValueChanged<_PreviewDeviceType> onSelectDevice;

  const _ThreeDevicesInteractivePreview({
    required this.focusedDevice,
    required this.previewSchoolName,
    required this.animDuration,
    required this.onSelectDevice,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.devices_rounded, size: 18, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Interaktywny Podgląd 3 Ekranów (1 kod OSK = pełna synchronizacja)',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _DeviceSelectorChip(
                label: 'Laptop 16:9',
                icon: Icons.laptop_mac_rounded,
                selected: focusedDevice == _PreviewDeviceType.laptop,
                onTap: () => onSelectDevice(_PreviewDeviceType.laptop),
              ),
              _DeviceSelectorChip(
                label: 'iPhone',
                icon: Icons.phone_iphone_rounded,
                selected: focusedDevice == _PreviewDeviceType.iphone,
                onTap: () => onSelectDevice(_PreviewDeviceType.iphone),
              ),
              _DeviceSelectorChip(
                label: 'Android',
                icon: Icons.phone_android_rounded,
                selected: focusedDevice == _PreviewDeviceType.android,
                onTap: () => onSelectDevice(_PreviewDeviceType.android),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final bool wide = constraints.maxWidth >= 560;
              final Widget laptopCard = _DeviceMockCard(
                key: const Key('b2b_landing_device_preview_laptop'),
                title: 'Laptop 16:9 (Web / Sala OSK)',
                subtitle: '$previewSchoolName • 30h e-wykładów',
                badgeText: '16:9',
                isFocused: focusedDevice == _PreviewDeviceType.laptop,
                animDuration: animDuration,
                onTap: () => onSelectDevice(_PreviewDeviceType.laptop),
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const RoadSignBadge(
                          code: 'A-7',
                          size: 36,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Moduł 04: Pierwszeństwo na skrzyżowaniach',
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Zegar OSK art. 23: 18/30h • AI Instruktor aktywny',
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: 0.62,
                        minHeight: 7,
                        backgroundColor: colors.surfaceElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                      ),
                    ),
                  ],
                ),
              );

              final Widget iphoneCard = _DeviceMockCard(
                key: const Key('b2b_landing_device_preview_iphone'),
                title: 'iPhone (iOS)',
                subtitle: 'Znaki 1:1 SVG & Nauka Offline',
                badgeText: 'iOS',
                isFocused: focusedDevice == _PreviewDeviceType.iphone,
                animDuration: animDuration,
                onTap: () => onSelectDevice(_PreviewDeviceType.iphone),
                body: Row(
                  children: [
                    const RoadSignBadge(code: 'B-20', size: 32),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'STOP: 100% baza 3549 pytań WORD + 359 znaków 1:1.',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final Widget androidCard = _DeviceMockCard(
                key: const Key('b2b_landing_device_preview_android'),
                title: 'Android',
                subtitle: 'AI Instruktor + Przepustka QR',
                badgeText: 'Android',
                isFocused: focusedDevice == _PreviewDeviceType.android,
                animDuration: animDuration,
                onTap: () => onSelectDevice(_PreviewDeviceType.android),
                body: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 26,
                      color: colors.proPurple,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Bramka Przepustki do Auta: 71/74 pkt — gotowy na jazdy!',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              if (!wide) {
                return Column(
                  children: [
                    laptopCard,
                    const SizedBox(height: 10),
                    iphoneCard,
                    const SizedBox(height: 10),
                    androidCard,
                  ],
                );
              }

              return Column(
                children: [
                  laptopCard,
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: iphoneCard),
                      const SizedBox(width: 10),
                      Expanded(child: androidCard),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DeviceSelectorChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _DeviceSelectorChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? Colors.white : colors.textSecondary,
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: colors.primary,
      backgroundColor: colors.surfaceElevated,
      labelStyle: AppTypography.labelMedium.copyWith(
        color: selected ? Colors.white : colors.textPrimary,
      ),
      side: BorderSide(color: selected ? colors.primary : colors.border),
    );
  }
}

class _DeviceMockCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badgeText;
  final bool isFocused;
  final Duration animDuration;
  final VoidCallback onTap;
  final Widget body;

  const _DeviceMockCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.isFocused,
    required this.animDuration,
    required this.onTap,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isFocused
              ? colors.primary.withValues(alpha: 0.12)
              : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isFocused ? colors.primary : colors.border,
            width: isFocused ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isFocused ? colors.primary : colors.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    badgeText,
                    style: AppTypography.labelSmall.copyWith(
                      color: isFocused ? Colors.white : colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            body,
          ],
        ),
      ),
    );
  }
}

class _FourProblemsSection extends StatelessWidget {
  final GlobalKey protocolsCardKey;
  final VoidCallback onOpenCheckout;
  final VoidCallback onScrollToCalculator;

  const _FourProblemsSection({
    super.key,
    required this.protocolsCardKey,
    required this.onOpenCheckout,
    required this.onScrollToCalculator,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 960;

    final List<Widget> cards = [
      _ProblemSolutionCard(
        number: '01',
        icon: Icons.directions_car_rounded,
        accentColor: colors.primary,
        title:
            'Koniec z tłumaczeniem teorii w aucie podczas pierwszych godzin jazd',
        description:
            'AI Instruktor wyjaśnia każdy przepis przed wyjazdem na miasto, a Bramka Przepustki do Auta (minimum 68/74 pkt) dopuszcza do praktyki tylko przygotowanych kursantów.',
      ),
      _ProblemSolutionCard(
        number: '02',
        icon: Icons.emoji_events_rounded,
        accentColor: colors.success,
        title:
            'Wyższe miejsce szkoły w oficjalnym rankingu zdawalności Starostwa',
        description:
            'Moduł Top 100 Pułapek WORD, Klinika Błędów AI i symulator egzaminu 1:1 podnoszą zdawalność za pierwszym razem, co bezpośrednio buduje reputację Twojego OSK.',
      ),
      _ProblemSolutionCard(
        key: protocolsCardKey,
        number: '03',
        icon: Icons.description_rounded,
        accentColor: colors.proPurple,
        title:
            'Gotowe Protokoły Egzaminu Wewnętrznego A4 i Teczka Kontrolna dla Starostwa w 1 kliknięcie',
        description:
            'System automatycznie generuje podpisane sumą SHA-256 protokoły 32 pytań, rejestr egzaminów wewnętrznych oraz komplet dokumentów gotowych do kontroli Starostwa.',
        actionLabel: 'Przejdź do wdrożenia OSK',
        onActionTap: onOpenCheckout,
      ),
      _ProblemSolutionCard(
        number: '04',
        icon: Icons.savings_rounded,
        accentColor: colors.warning,
        title:
            'O 50–70% niższy koszt kodów dla kursantów niż w tradycyjnych hurtowniach OSK',
        description:
            'Zamiast płacić 18–25 zł za każdego kursanta, płacisz stałe 149 zł/mies. bez limitu lub 9,90 zł za kod PRO — zobacz dokładną oszczędność w kalkulatorze poniżej.',
        actionLabel: 'Policz oszczędności',
        onActionTap: onScrollToCalculator,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '4 największe problemy właściciela OSK — rozwiązane w jednym systemie',
          style: AppTypography.headlineMedium.copyWith(
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Zaprojektowane wspólnie z kierownikami OSK pod polskie realia kontroli Starostwa i egzaminów WORD.',
          style: AppTypography.bodyMedium.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: 20),
        if (isDesktop)
          Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 16),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: 16),
                  Expanded(child: cards[3]),
                ],
              ),
            ],
          )
        else
          Column(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                cards[i],
                if (i < cards.length - 1) const SizedBox(height: 14),
              ],
            ],
          ),
      ],
    );
  }
}

class _ProblemSolutionCard extends StatelessWidget {
  final String number;
  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const _ProblemSolutionCard({
    super.key,
    required this.number,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const Spacer(),
              Text(
                number,
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textSecondary.withValues(alpha: 0.45),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
              height: 1.45,
            ),
          ),
          if (actionLabel != null && onActionTap != null) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onActionTap,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 36),
                foregroundColor: accentColor,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _CalculatorAndPricingSection extends StatelessWidget {
  final GlobalKey calculatorKey;
  final GlobalKey pricingKey;
  final int monthlyStudents;
  final OskCompetitorTier competitorTier;
  final OskOurPricingPlan pricingPlan;
  final OskB2bSavingsQuote quote;
  final ValueChanged<int> onStudentsChanged;
  final ValueChanged<OskCompetitorTier> onCompetitorChanged;
  final ValueChanged<OskOurPricingPlan> onPlanChanged;
  final VoidCallback onOpenCheckout;
  final VoidCallback onScrollToFreeForm;

  const _CalculatorAndPricingSection({
    required this.calculatorKey,
    required this.pricingKey,
    required this.monthlyStudents,
    required this.competitorTier,
    required this.pricingPlan,
    required this.quote,
    required this.onStudentsChanged,
    required this.onCompetitorChanged,
    required this.onPlanChanged,
    required this.onOpenCheckout,
    required this.onScrollToFreeForm,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    final Widget calculatorCard = Container(
      key: calculatorKey,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kalkulator Oszczędności Rocznych Szkoły Jazdy',
            style: AppTypography.headlineSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ustaw miesięczną liczbę nowych kursantów i zobacz ile zostaje w budżecie Twojego OSK.',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Kursanci miesięcznie:',
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$monthlyStudents os. / mies.',
                style: AppTypography.titleMedium.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('b2b_landing_students_slider'),
            value: monthlyStudents.toDouble(),
            min: 10,
            max: 200,
            divisions: 38,
            label: '$monthlyStudents',
            onChanged: (double v) => onStudentsChanged(v.round()),
          ),
          const SizedBox(height: 10),
          Text(
            'Obecny koszt w hurtowni OSK:',
            style: AppTypography.labelMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final OskCompetitorTier tier in OskCompetitorTier.values)
                ChoiceChip(
                  label: Text(tier.shortLabel),
                  selected: competitorTier == tier,
                  onSelected: (_) => onCompetitorChanged(tier),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Wariant rozliczenia Nauka Jazdy OSK:',
            style: AppTypography.labelMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final OskOurPricingPlan plan in OskOurPricingPlan.values)
                ChoiceChip(
                  label: Text(plan.shortLabel),
                  selected: pricingPlan == plan,
                  onSelected: (_) => onPlanChanged(plan),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.successSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.success.withValues(alpha: 0.35)),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Szacowana czysta oszczędność roczna:',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '+${OskB2bSavingsQuote.formatPlnNumber(quote.annualSavingsPln)} zł / rok',
                      key: const Key('b2b_landing_annual_savings_value'),
                      style: AppTypography.headlineLarge.copyWith(
                        color: isLight
                            ? const Color(0xFF047857)
                            : colors.success,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hurtownia: ${quote.formattedCompetitorAnnual}',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    Text(
                      'U nas: ${quote.formattedOurAnnual}',
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final Widget pricingCard = Container(
      key: pricingKey,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cennik Hurtowy Kodów & Plany B2B',
            style: AppTypography.headlineSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Przejrzyste stawki bez umów lojalnościowych i ukrytych opłat.',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          _PricingTierTile(
            title: 'Pakiet Startowy (10 kodów PRO)',
            price: '0 zł',
            subtitle: 'Natychmiastowe kody testowe z brandingiem OSK',
            highlight: true,
            onTap: onScrollToFreeForm,
          ),
          const SizedBox(height: 10),
          _PricingTierTile(
            title: 'Pakiet Hurtowy Kodów PRO',
            price: '9,90 zł / os.',
            subtitle: 'Pakiety 10 / 25 / 50 / 100 kodów z wydrukiem QR A4',
            onTap: onOpenCheckout,
          ),
          const SizedBox(height: 10),
          _PricingTierTile(
            title: 'Abonament Szkoły Jazdy (Bez limitu)',
            price: '149 zł / mies.',
            subtitle:
                'Nielimitowani kursanci, Panel OSK, Protokoły A4 i Teczka Starostwa',
            onTap: onOpenCheckout,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onOpenCheckout,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.receipt_long_rounded),
              label: const Text('Zamów pakiet z fakturą i umową RODO'),
            ),
          ),
        ],
      ),
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 6, child: calculatorCard),
          const SizedBox(width: 20),
          Expanded(flex: 5, child: pricingCard),
        ],
      );
    }

    return Column(
      children: [
        calculatorCard,
        const SizedBox(height: 16),
        pricingCard,
      ],
    );
  }
}

class _PricingTierTile extends StatelessWidget {
  final String title;
  final String price;
  final String subtitle;
  final bool highlight;
  final VoidCallback onTap;

  const _PricingTierTile({
    required this.title,
    required this.price,
    required this.subtitle,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlight
              ? colors.primary.withValues(alpha: 0.12)
              : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: highlight ? colors.primary : colors.border,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              price,
              style: AppTypography.titleSmall.copyWith(
                color: highlight ? colors.primary : colors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FreeStarterCodesFormSection extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController schoolNameController;
  final TextEditingController ownerNameController;
  final TextEditingController contactController;
  final LicenseCategory selectedCategory;
  final bool isSubmitting;
  final List<String> generatedCodes;
  final String? generatedSchoolId;
  final ValueChanged<LicenseCategory> onCategoryChanged;
  final VoidCallback onSubmit;
  final VoidCallback onCopyAll;
  final VoidCallback onOpenAdminPortal;

  const _FreeStarterCodesFormSection({
    super.key,
    required this.formKey,
    required this.schoolNameController,
    required this.ownerNameController,
    required this.contactController,
    required this.selectedCategory,
    required this.isSubmitting,
    required this.generatedCodes,
    required this.generatedSchoolId,
    required this.onCategoryChanged,
    required this.onSubmit,
    required this.onCopyAll,
    required this.onOpenAdminPortal,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.primary.withValues(alpha: 0.45)),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.successSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.card_giftcard_rounded,
                  color: colors.success,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pobierz 10 Darmowych Kodów Startowych PRO dla Swojego OSK w 30 sekund (bez zobowiązań)',
                      style: AppTypography.headlineSmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Wpisz dane ośrodka, a system natychmiast wygeneruje 10 aktywnych voucherów PRO (90 dni) z identyfikatorem Twojej szkoły.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final bool twoColumns = constraints.maxWidth >= 760;
                    final Widget schoolField = TextFormField(
                      key: const Key('b2b_landing_school_name_input'),
                      controller: schoolNameController,
                      decoration: const InputDecoration(
                        labelText: 'Nazwa Szkoły Jazdy (OSK) *',
                        hintText: 'np. OSK Rondo Kraków',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().length < 3) {
                          return 'Podaj nazwę szkoły jazdy (min. 3 znaki).';
                        }
                        return null;
                      },
                    );
                    final Widget ownerField = TextFormField(
                      key: const Key('b2b_landing_owner_name_input'),
                      controller: ownerNameController,
                      decoration: const InputDecoration(
                        labelText: 'Imię i nazwisko Kierownika / Instruktora *',
                        hintText: 'np. Marek Kowalski',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().length < 3) {
                          return 'Podaj imię i nazwisko.';
                        }
                        return null;
                      },
                    );
                    final Widget contactField = TextFormField(
                      key: const Key('b2b_landing_contact_input'),
                      controller: contactController,
                      decoration: const InputDecoration(
                        labelText: 'Telefon lub E-mail służbowy *',
                        hintText: 'np. biuro@oskrondo.pl lub 600 123 456',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().length < 5) {
                          return 'Podaj telefon lub adres e-mail.';
                        }
                        return null;
                      },
                    );

                    if (twoColumns) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: schoolField),
                          const SizedBox(width: 14),
                          Expanded(child: ownerField),
                          const SizedBox(width: 14),
                          Expanded(child: contactField),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        schoolField,
                        const SizedBox(height: 12),
                        ownerField,
                        const SizedBox(height: 12),
                        contactField,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Domyślna kategoria kursantów:',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    for (final LicenseCategory cat in LicenseCategory.values)
                      ChoiceChip(
                        label: Text('Kat. ${cat.code}'),
                        selected: selectedCategory == cat,
                        onSelected: (_) => onCategoryChanged(cat),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    key: const Key('b2b_landing_submit_free_codes_button'),
                    onPressed: isSubmitting ? null : onSubmit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.bolt_rounded),
                    label: const Text('Generuj 10 Darmowych Kodów PRO'),
                  ),
                ),
              ],
            ),
          ),
          if (generatedCodes.isNotEmpty) ...[
            const SizedBox(height: 22),
            Container(
              key: const Key('b2b_landing_generated_codes_card'),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.successSurface,
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: colors.success.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: colors.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Gotowe! Wygenerowano 10 kodów startowych PRO dla ${generatedSchoolId ?? 'OSK'}',
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (int i = 0; i < generatedCodes.length; i++)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colors.border),
                          ),
                          child: SelectableText(
                            '${i + 1}. ${generatedCodes[i]}',
                            style: AppTypography.labelMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        key: const Key('b2b_landing_copy_all_codes_button'),
                        onPressed: onCopyAll,
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.success,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: const Text('Kopiuj wszystkie 10 kodów'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onOpenAdminPortal,
                        icon: const Icon(Icons.admin_panel_settings_rounded),
                        label: const Text('Zaloguj do Panelu OSK'),
                      ),
                    ],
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

class _B2bFooter extends StatelessWidget {
  final VoidCallback onOpenAdminLogin;
  final VoidCallback onOpenStudentApp;

  const _B2bFooter({
    required this.onOpenAdminLogin,
    required this.onOpenStudentApp,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Nauka Jazdy OSK • Bezpośredni link B2B: /#/dla-szkol-jazdy',
            style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
          ),
          Wrap(
            spacing: 12,
            children: [
              TextButton(
                onPressed: onOpenAdminLogin,
                child: const Text('Panel OSK'),
              ),
              TextButton(
                onPressed: onOpenStudentApp,
                child: const Text('Aplikacja Kursanta'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
