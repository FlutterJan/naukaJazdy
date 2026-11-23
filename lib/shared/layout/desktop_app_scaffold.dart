import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_header_banner.dart';
import 'package:nauka_jazdy/shared/widgets/theme_quick_toggle_pill.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Główne pozycje nawigacyjne w panelu bocznym wersji desktopowej (`>= 1024 px`).
enum DesktopNavDestination {
  dashboard,
  oskCourse,
  learn,
  exam,
  signs,
  review,
  profile,
}

/// Wspólna definicja etykiety i ikon dla głównych zakładek w `NavigationBar`,
/// `NavigationRail` oraz `DesktopSidebar` (Single Source of Truth).
@immutable
class AppShellNavDestinationSpec {
  final DesktopNavDestination destination;
  final Key desktopKey;
  final IconData icon;
  final IconData selectedIcon;
  final String labelKey;

  const AppShellNavDestinationSpec({
    required this.destination,
    required this.desktopKey,
    required this.icon,
    required this.selectedIcon,
    required this.labelKey,
  });
}

/// 5 głównych zakładek aplikacji współdzielonych między układem mobilnym (`NavigationBar`),
/// tabletowym (`NavigationRail`) oraz panelem bocznym na laptopie (`DesktopSidebar`).
const List<AppShellNavDestinationSpec> kAppPrimaryShellNavSpecs =
    <AppShellNavDestinationSpec>[
  AppShellNavDestinationSpec(
    destination: DesktopNavDestination.dashboard,
    desktopKey: Key('desktop_nav_dashboard'),
    icon: CupertinoIcons.house,
    selectedIcon: CupertinoIcons.house_fill,
    labelKey: 'Start',
  ),
  AppShellNavDestinationSpec(
    destination: DesktopNavDestination.learn,
    desktopKey: Key('desktop_nav_learn'),
    icon: CupertinoIcons.book,
    selectedIcon: CupertinoIcons.book_fill,
    labelKey: 'Nauka',
  ),
  AppShellNavDestinationSpec(
    destination: DesktopNavDestination.exam,
    desktopKey: Key('desktop_nav_exam'),
    icon: CupertinoIcons.doc_checkmark,
    selectedIcon: CupertinoIcons.doc_checkmark_fill,
    labelKey: 'Testy',
  ),
  AppShellNavDestinationSpec(
    destination: DesktopNavDestination.signs,
    desktopKey: Key('desktop_nav_signs'),
    icon: CupertinoIcons.compass,
    selectedIcon: CupertinoIcons.compass_fill,
    labelKey: 'Wiedza',
  ),
  AppShellNavDestinationSpec(
    destination: DesktopNavDestination.profile,
    desktopKey: Key('desktop_nav_profile'),
    icon: CupertinoIcons.person,
    selectedIcon: CupertinoIcons.person_fill,
    labelKey: 'Profil',
  ),
];

/// Szkielet nawigacyjny klasy Enterprise dla laptopów i monitorów (`>= 1024 px`)
/// z zachowaniem dotychczasowego układu mobilnego (`NavigationBar`) i tabletowego
/// (`NavigationRail`) poniżej `1024 px`.
class DesktopAppScaffold extends ConsumerWidget {
  static const double desktopBreakpoint = 1024.0;
  static const double sidebarWidth = 272.0;
  static const double maxContentWidth = 1440.0;

  final Widget body;
  final DesktopNavDestination activeDestination;
  final ValueChanged<DesktopNavDestination> onDestinationSelected;
  final Widget? mobileBottomNavigationBar;
  final Widget? mobileNavigationRail;
  final double? theoryProgressOverride;
  final VoidCallback? onOskCodePressed;

  const DesktopAppScaffold({
    super.key,
    required this.body,
    required this.activeDestination,
    required this.onDestinationSelected,
    this.mobileBottomNavigationBar,
    this.mobileNavigationRail,
    this.theoryProgressOverride,
    this.onOskCodePressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth >= desktopBreakpoint;
        if (!isDesktop) {
          if (mobileNavigationRail != null) {
            return Scaffold(
              key: const Key('mobile_rail_scaffold'),
              body: Row(
                children: [
                  SafeArea(
                    right: false,
                    child: mobileNavigationRail!,
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: colors.border,
                  ),
                  Expanded(child: body),
                ],
              ),
            );
          }

          return Scaffold(
            key: const Key('mobile_bottom_nav_scaffold'),
            body: body,
            bottomNavigationBar: mobileBottomNavigationBar,
          );
        }

        final double horizontalMargin =
            constraints.maxWidth >= 1280.0 ? 24.0 : 16.0;

        return CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
                unawaited(GlobalCommandPaletteDialog.show(context)),
            const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
                unawaited(GlobalCommandPaletteDialog.show(context)),
          },
          child: FocusScope(
            autofocus: true,
            child: Scaffold(
              key: const Key('desktop_app_scaffold'),
              backgroundColor: colors.background,
              body: FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FocusTraversalGroup(
                      policy: OrderedTraversalPolicy(),
                      child: DesktopSidebar(
                        activeDestination: activeDestination,
                        onDestinationSelected: onDestinationSelected,
                        theoryProgressOverride: theoryProgressOverride,
                        onOskCodePressed: onOskCodePressed,
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: colors.border,
                    ),
                    Expanded(
                      child: FocusTraversalGroup(
                        policy: OrderedTraversalPolicy(),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            key: const Key('desktop_content_container'),
                            constraints: const BoxConstraints(
                              maxWidth: maxContentWidth,
                            ),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontalMargin,
                                vertical: 12.0,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: body,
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
          ),
        );
      },
    );
  }
}

/// Stały panel boczny (szerokość `272 px`) dla ekranów desktopowych (`>= 1024 px`).
class DesktopSidebar extends ConsumerStatefulWidget {
  final DesktopNavDestination activeDestination;
  final ValueChanged<DesktopNavDestination> onDestinationSelected;
  final double? theoryProgressOverride;
  final VoidCallback? onOskCodePressed;

  const DesktopSidebar({
    super.key,
    required this.activeDestination,
    required this.onDestinationSelected,
    this.theoryProgressOverride,
    this.onOskCodePressed,
  });

  @override
  ConsumerState<DesktopSidebar> createState() => _DesktopSidebarState();
}

class _DesktopSidebarState extends ConsumerState<DesktopSidebar> {
  static const String _oskCodePrefsKey = 'osk_partner_code';
  String? _oskPartnerCode;

  @override
  void initState() {
    super.initState();
    _loadOskCode();
  }

  Future<void> _loadOskCode() async {
    final prefs = ref.read(sharedPreferencesProvider) ??
        await SharedPreferences.getInstance();
    final String? savedCode = prefs.getString(_oskCodePrefsKey);
    if (!mounted) return;
    if (savedCode != null && savedCode.trim().isNotEmpty) {
      setState(() => _oskPartnerCode = savedCode.trim());
    }
  }

  Future<void> _openOskCodeDialog() async {
    if (widget.onOskCodePressed != null) {
      widget.onOskCodePressed!();
      return;
    }

    final String? result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _OskCodeDialog(
        initialCode: _oskPartnerCode,
      ),
    );

    if (result == null || !mounted) return;
    final prefs = ref.read(sharedPreferencesProvider) ??
        await SharedPreferences.getInstance();
    if (result.isEmpty) {
      await prefs.remove(_oskCodePrefsKey);
      if (mounted) setState(() => _oskPartnerCode = null);
    } else {
      await prefs.setString(_oskCodePrefsKey, result);
      if (mounted) setState(() => _oskPartnerCode = result);
    }
  }

  ({double fraction, int correctCount, int totalCount}) _computeTheoryProgress(
    LicenseCategory category,
  ) {
    if (widget.theoryProgressOverride != null) {
      final double clamped = widget.theoryProgressOverride!.clamp(0.0, 1.0);
      return (fraction: clamped, correctCount: 0, totalCount: 0);
    }

    final questionRepo = QuestionRepository.instance;
    final progressRepo = ProgressRepository.instance;
    if (!questionRepo.isInitialized || !progressRepo.isInitialized) {
      return (fraction: 0.0, correctCount: 0, totalCount: 0);
    }

    final questions = questionRepo.getAllQuestionsForLicense(category.code);
    if (questions.isEmpty) {
      return (fraction: 0.0, correctCount: 0, totalCount: 0);
    }

    final progressMap = progressRepo.getProgressMapForLicense(category.code);
    int correct = 0;
    for (final q in questions) {
      if (progressMap[q.id]?.status == QuestionStatus.correct) {
        correct++;
      }
    }
    return (
      fraction: (correct / questions.length).clamp(0.0, 1.0),
      correctCount: correct,
      totalCount: questions.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    ref.watch(progressRevisionProvider);
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final progressStats = _computeTheoryProgress(settings.licenseCategory);

    return Container(
      key: const Key('desktop_sidebar'),
      width: DesktopAppScaffold.sidebarWidth,
      color: colors.card,
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SidebarHeader(
              oskPartnerCode: _oskPartnerCode,
              onOskCodePressed: _openOskCodeDialog,
              animDuration: animDuration,
            ),
            Divider(height: 1, thickness: 1, color: colors.border),
            _SidebarQuickSwitchers(
              selectedCategory: settings.licenseCategory,
              selectedLanguage: settings.language,
              animDuration: animDuration,
              onCategorySelected: (cat) => ref
                  .read(appSettingsProvider.notifier)
                  .setLicenseCategory(cat),
              onLanguageSelected: (lang) =>
                  ref.read(appSettingsProvider.notifier).setLanguage(lang),
            ),
            Divider(height: 1, thickness: 1, color: colors.border),
            if (_oskPartnerCode != null && _oskPartnerCode!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: OskSchoolHeaderBanner.sidebar(
                  partnerCodeOverride: _oskPartnerCode,
                  onEditCodeTap: _openOskCodeDialog,
                  onProgressTap: () => widget.onDestinationSelected(
                    DesktopNavDestination.oskCourse,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
              child: KeyedSubtree(
                key: const Key('desktop_sidebar_command_palette_button'),
                child: GlobalCommandPaletteTriggerButton(
                  key: const Key('desktop_sidebar_search_cmd_k_btn'),
                  expanded: true,
                  placeholderText: T.t('Szukaj znaku, pytania, funkcji...'),
                  onPressed: () {
                    unawaited(GlobalCommandPaletteDialog.show(context));
                  },
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildNavItems(animDuration),
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: colors.border),
            _PassToCarMiniWidget(
              fraction: progressStats.fraction,
              correctCount: progressStats.correctCount,
              totalCount: progressStats.totalCount,
              animDuration: animDuration,
              onTap: () => widget.onDestinationSelected(
                DesktopNavDestination.oskCourse,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildNavItems(Duration animDuration) {
    final AppShellNavDestinationSpec startSpec = kAppPrimaryShellNavSpecs[0];
    final AppShellNavDestinationSpec learnSpec = kAppPrimaryShellNavSpecs[1];
    final AppShellNavDestinationSpec examSpec = kAppPrimaryShellNavSpecs[2];
    final AppShellNavDestinationSpec knowledgeSpec = kAppPrimaryShellNavSpecs[3];
    final AppShellNavDestinationSpec profileSpec = kAppPrimaryShellNavSpecs[4];

    final List<_NavItemSpec> items = <_NavItemSpec>[
      _NavItemSpec(
        destination: startSpec.destination,
        key: startSpec.desktopKey,
        icon: startSpec.icon,
        selectedIcon: startSpec.selectedIcon,
        label: T.t(startSpec.labelKey),
      ),
      _NavItemSpec(
        destination: DesktopNavDestination.oskCourse,
        key: const Key('desktop_nav_osk_course'),
        icon: CupertinoIcons.rosette,
        selectedIcon: CupertinoIcons.rosette,
        label: T.t('Twój Kurs OSK'),
        badgeText: 'E-KURS',
      ),
      _NavItemSpec(
        destination: learnSpec.destination,
        key: learnSpec.desktopKey,
        icon: learnSpec.icon,
        selectedIcon: learnSpec.selectedIcon,
        label: T.t(learnSpec.labelKey),
      ),
      _NavItemSpec(
        destination: examSpec.destination,
        key: examSpec.desktopKey,
        icon: examSpec.icon,
        selectedIcon: examSpec.selectedIcon,
        label: T.t(examSpec.labelKey),
      ),
      _NavItemSpec(
        destination: knowledgeSpec.destination,
        key: knowledgeSpec.desktopKey,
        icon: knowledgeSpec.icon,
        selectedIcon: knowledgeSpec.selectedIcon,
        label: T.t(knowledgeSpec.labelKey),
      ),
      _NavItemSpec(
        destination: DesktopNavDestination.review,
        key: const Key('desktop_nav_review'),
        icon: CupertinoIcons.arrow_2_circlepath,
        selectedIcon: CupertinoIcons.arrow_2_circlepath_circle_fill,
        label: T.t('Powtórki & Pułapki'),
      ),
      _NavItemSpec(
        destination: profileSpec.destination,
        key: profileSpec.desktopKey,
        icon: profileSpec.icon,
        selectedIcon: profileSpec.selectedIcon,
        label: T.t(profileSpec.labelKey),
      ),
    ];

    return items
        .map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _SidebarNavTile(
              key: item.key,
              icon: item.icon,
              selectedIcon: item.selectedIcon,
              label: item.label,
              badgeText: item.badgeText,
              isSelected: widget.activeDestination == item.destination,
              animDuration: animDuration,
              onTap: () => widget.onDestinationSelected(item.destination),
            ),
          ),
        )
        .toList(growable: false);
  }
}

class _NavItemSpec {
  final DesktopNavDestination destination;
  final Key key;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String? badgeText;

  const _NavItemSpec({
    required this.destination,
    required this.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeText,
  });
}

class _SidebarHeader extends StatelessWidget {
  final String? oskPartnerCode;
  final VoidCallback onOskCodePressed;
  final Duration animDuration;

  const _SidebarHeader({
    required this.oskPartnerCode,
    required this.onOskCodePressed,
    required this.animDuration,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool hasPartner = oskPartnerCode != null && oskPartnerCode!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  CupertinoIcons.car_detailed,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nauka Jazdy',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'System WORD & OSK 2026',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const ThemeQuickTogglePill(
                key: Key('desktop_theme_quick_toggle_pill'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: hasPartner
                  ? colors.successSurface
                  : colors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: hasPartner
                    ? colors.success.withValues(alpha: 0.35)
                    : colors.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasPartner
                      ? CupertinoIcons.checkmark_seal_fill
                      : CupertinoIcons.building_2_fill,
                  size: 13,
                  color: hasPartner ? colors.success : colors.primary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    hasPartner
                        ? 'OSK Partner: $oskPartnerCode'
                        : 'Tryb Kursanta OSK',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: hasPartner ? colors.success : colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            label: 'Wpisz kod ze szkoły jazdy',
            child: InkWell(
              key: const Key('desktop_osk_code_button'),
              onTap: onOskCodePressed,
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: animDuration,
                curve: Curves.easeOutCubic,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.qrcode,
                      size: 15,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasPartner
                            ? 'Zmień kod szkoły jazdy'
                            : 'Wpisz kod ze szkoły jazdy',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 13,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            button: true,
            label: 'Aktywuj Voucher OSK (PRO)',
            child: InkWell(
              key: const Key('desktop_osk_voucher_button'),
              onTap: () => OskVoucherRedeemSheet.show(context),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 14,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Aktywuj Voucher OSK',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            button: true,
            label: 'Panel Administracyjny OSK',
            child: InkWell(
              key: const Key('desktop_osk_admin_button'),
              onTap: () => GoRouter.maybeOf(context)?.push('/osk-admin'),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.admin_panel_settings_outlined,
                      size: 14,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Panel OSK (Instruktor)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarQuickSwitchers extends StatelessWidget {
  final LicenseCategory selectedCategory;
  final AppLanguage selectedLanguage;
  final Duration animDuration;
  final ValueChanged<LicenseCategory> onCategorySelected;
  final ValueChanged<AppLanguage> onLanguageSelected;

  const _SidebarQuickSwitchers({
    required this.selectedCategory,
    required this.selectedLanguage,
    required this.animDuration,
    required this.onCategorySelected,
    required this.onLanguageSelected,
  });

  static String _flagForLanguage(AppLanguage language) {
    return switch (language) {
      AppLanguage.pl => '🇵🇱',
      AppLanguage.en => '🇬🇧',
      AppLanguage.de => '🇩🇪',
      AppLanguage.uk => '🇺🇦',
    };
  }

  static String _codeLabelForLanguage(AppLanguage language) {
    return switch (language) {
      AppLanguage.pl => 'PL',
      AppLanguage.en => 'EN',
      AppLanguage.de => 'DE',
      AppLanguage.uk => 'UA',
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kategoria Prawa Jazdy',
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: LicenseCategory.values.map((category) {
              final bool isSelected = category == selectedCategory;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: 'Kat. ${category.code}',
                    child: InkWell(
                      key: Key('desktop_license_${category.code}'),
                      onTap: () => onCategorySelected(category),
                      borderRadius: BorderRadius.circular(8),
                      child: AnimatedContainer(
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.primary
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? colors.primary : colors.border,
                          ),
                        ),
                        child: Text(
                          category.code,
                          style: AppTypography.labelMedium.copyWith(
                            color: isSelected
                                ? Colors.white
                                : colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 10),
          Row(
            children: AppLanguage.values.map((language) {
              final bool isSelected = language == selectedLanguage;
              final String shortCode = _codeLabelForLanguage(language);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: 'Język $shortCode',
                    child: InkWell(
                      key: Key('desktop_lang_$shortCode'),
                      onTap: () => onLanguageSelected(language),
                      borderRadius: BorderRadius.circular(8),
                      child: AnimatedContainer(
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.primary.withValues(alpha: 0.12)
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? colors.primary : colors.border,
                          ),
                        ),
                        child: Text(
                          '${_flagForLanguage(language)} $shortCode',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: isSelected
                                ? colors.primary
                                : colors.textPrimary,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavTile extends StatefulWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String? badgeText;
  final bool isSelected;
  final Duration animDuration;
  final VoidCallback onTap;

  const _SidebarNavTile({
    super.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeText,
    required this.isSelected,
    required this.animDuration,
    required this.onTap,
  });

  @override
  State<_SidebarNavTile> createState() => _SidebarNavTileState();
}

class _SidebarNavTileState extends State<_SidebarNavTile> {
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color bgColor = widget.isSelected
        ? colors.primary.withValues(alpha: 0.12)
        : (_isHovered || _isFocused)
            ? colors.surfaceElevated
            : Colors.transparent;
    final Color borderColor = _isFocused
        ? colors.primary
        : widget.isSelected
            ? colors.primary.withValues(alpha: 0.28)
            : Colors.transparent;
    final Color fgColor =
        widget.isSelected ? colors.primary : colors.textPrimary;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (focused) => setState(() => _isFocused = focused),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: widget.animDuration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Icon(
                  widget.isSelected ? widget.selectedIcon : widget.icon,
                  size: 19,
                  color: widget.isSelected ? colors.primary : colors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      color: fgColor,
                      fontWeight:
                          widget.isSelected ? FontWeight.w700 : FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ),
                if (widget.badgeText != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.proPurple.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      widget.badgeText!,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.proPurple,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PassToCarMiniWidget extends StatelessWidget {
  final double fraction;
  final int correctCount;
  final int totalCount;
  final Duration animDuration;
  final VoidCallback onTap;

  const _PassToCarMiniWidget({
    required this.fraction,
    required this.correctCount,
    required this.totalCount,
    required this.animDuration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int percent = (fraction * 100).round();
    final bool isReady = percent >= 80;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Semantics(
        button: true,
        label: 'Status Przepustki do Auta: $percent% zaliczonej teorii',
        child: InkWell(
          key: const Key('desktop_pass_to_car_widget'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isReady
                          ? CupertinoIcons.checkmark_shield_fill
                          : CupertinoIcons.gauge,
                      size: 16,
                      color: isReady ? colors.success : colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Status Przepustki do Auta',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: AppTypography.labelMedium.copyWith(
                        color: isReady ? colors.success : colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: fraction),
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 7,
                        backgroundColor: colors.border,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isReady ? colors.success : colors.primary,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  totalCount > 0
                      ? 'Zaliczonej teorii: $correctCount / $totalCount pytań'
                      : '$percent% zaliczonej teorii',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.keyboard,
                        size: 13,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Skróty: T/N • A/B/C • Enter • I',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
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

class _OskCodeDialog extends StatefulWidget {
  final String? initialCode;

  const _OskCodeDialog({this.initialCode});

  @override
  State<_OskCodeDialog> createState() => _OskCodeDialogState();
}

class _OskCodeDialogState extends State<_OskCodeDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialCode ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim().toUpperCase();
    if (trimmed.length < 4) {
      setState(() {
        _errorText = 'Kod musi mieć co najmniej 4 znaki.';
      });
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      title: Text(
        'Co-Branding Szkoły Jazdy (OSK)',
        style: AppTypography.titleLarge.copyWith(
          color: colors.textPrimary,
        ),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wpisz kod otrzymany od Twojej szkoły jazdy, aby połączyć kurs z wykładowcą i odblokować ewidencję Przepustki do Auta.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('osk_code_text_field'),
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Kod szkoły jazdy (np. OSK-WAW-2026)',
                errorText: _errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.initialCode != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            child: Text(
              'Odłącz szkołę',
              style: TextStyle(color: colors.error),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          key: const Key('osk_code_save_button'),
          onPressed: _submit,
          child: const Text('Zapisz kod OSK'),
        ),
      ],
    );
  }
}
