import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Główny Panel Administracyjny dla Właściciela i Instruktora Szkoły Jazdy
/// (OSK Admin Portal 16:9) dostępny pod ścieżką `/osk-admin`.
class OskAdminPortalScreen extends ConsumerStatefulWidget {
  const OskAdminPortalScreen({super.key});

  @override
  ConsumerState<OskAdminPortalScreen> createState() =>
      _OskAdminPortalScreenState();
}

class _OskAdminPortalScreenState extends ConsumerState<OskAdminPortalScreen> {
  final TextEditingController _schoolCodeController = TextEditingController(
    text: OskAdminStateService.defaultDemoSchoolCode,
  );
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  bool _obscurePin = true;

  @override
  void dispose() {
    _schoolCodeController.dispose();
    _pinController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _navigateBack() {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/dashboard');
      }
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _pushRoute(String path) {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(path);
    }
  }

  void _handleLogin() {
    ref.read(oskAdminStateProvider.notifier).loginWithCredentials(
          schoolCode: _schoolCodeController.text,
          pinOrPassword: _pinController.text,
        );
  }

  void _showGenerateVouchersDialog(OskAdminState adminState) {
    int selectedCount = 5;
    String selectedCategory = 'B';

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDialogState) {
            final AppColorExtension colors = ctx.appColors;
            return AlertDialog(
              backgroundColor: colors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: colors.border),
              ),
              title: Text(
                'Wygeneruj kody dostępu OSK',
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Kody odblokowują kursantom pełny 30h e-learning i egzaminy wewnętrzne w ramach licencji ${adminState.school.schoolName}.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Liczba kodów w paczce',
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: <int>[5, 10, 25].map((int count) {
                      final bool active = selectedCount == count;
                      return ChoiceChip(
                        label: Text('$count kodów'),
                        selected: active,
                        onSelected: (_) =>
                            setDialogState(() => selectedCount = count),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Kategoria prawa jazdy',
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: <String>['B', 'A', 'C', 'D'].map((String cat) {
                      final bool active = selectedCategory == cat;
                      return ChoiceChip(
                        label: Text('Kat. $cat'),
                        selected: active,
                        onSelected: (_) =>
                            setDialogState(() => selectedCategory = cat),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Anuluj'),
                ),
                FilledButton.icon(
                  key: const Key('osk_admin_confirm_generate_codes'),
                  onPressed: () {
                    final List<String> created = ref
                        .read(oskAdminStateProvider.notifier)
                        .generateStudentVouchers(
                          count: selectedCount,
                          category: selectedCategory,
                        );
                    Navigator.of(dialogContext).pop();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Wygenerowano ${created.length} nowych kodów (${created.first}...).',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: const Text('Generuj paczkę'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _handleStarostwoExport() {
    final String summary =
        ref.read(oskAdminStateProvider.notifier).exportStarostwoReport();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(summary)),
    );
  }

  void _showStudentDetailsDialog(OskAdminStudentRecord student) {
    final AppColorExtension colors = context.appColors;
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.border),
          ),
          title: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  student.fullName,
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              _StudentStatusBadge(status: student.status),
            ],
          ),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _DetailRow(label: 'Numer PKK', value: student.pkkNumber),
                _DetailRow(
                  label: 'Kategoria / Język',
                  value: 'Kat. ${student.category} • ${student.languageCode}',
                ),
                _DetailRow(label: 'Grupa kursowa', value: student.groupName),
                _DetailRow(
                  label: 'Instruktor',
                  value: student.assignedInstructor,
                ),
                _DetailRow(
                  label: 'Moduły e-learningu',
                  value:
                      '${student.completedModules}/${student.totalModules} (${student.studyHoursCompleted.toStringAsFixed(1)} / 30.0 h)',
                ),
                _DetailRow(
                  label: 'Egzamin wewnętrzny',
                  value: student.internalExamScore != null
                      ? '${student.internalExamScore}/74 pkt (podejścia: ${student.internalExamAttempts})'
                      : 'Jeszcze nie przystąpił',
                ),
                _DetailRow(
                  label: 'Ostatnia aktywność',
                  value: student.lastActivityDaysAgo == 0
                      ? 'Dzisiaj'
                      : '${student.lastActivityDaysAgo} dni temu',
                ),
                _DetailRow(label: 'Telefon', value: student.phone),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    'Obszar wymagający uwagi: ${student.weakestTopic}',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
            if (student.isTheoryPassed)
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _pushRoute('/osk/protocol');
                },
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Protokół A4'),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final OskAdminState adminState = ref.watch(oskAdminStateProvider);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: animDuration,
          child: adminState.isAuthenticated
              ? _buildAuthenticatedPortal(
                  context: context,
                  adminState: adminState,
                  animDuration: animDuration,
                )
              : _buildAuthScreen(
                  context: context,
                  adminState: adminState,
                ),
        ),
      ),
    );
  }

  Widget _buildAuthScreen({
    required BuildContext context,
    required OskAdminState adminState,
  }) {
    final AppColorExtension colors = context.appColors;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isDesktop = constraints.maxWidth >= 960;

        final Widget heroCard = Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                colors.primary,
                AppColors.primaryHover,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'B2B OSK ADMIN PORTAL 16:9',
                  style: AppTypography.labelMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Panel Administracyjny Ośrodka Szkolenia Kierowców',
                style: AppTypography.displaySmall.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Monitoruj postępy kursantów w czasie rzeczywistym, wydawaj kody QR, analizuj pułapki egzaminacyjne WORD oraz generuj dokumentację dla Starostwa.',
                style: AppTypography.bodyLarge.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 22),
              const _AuthFeatureBullet(
                icon: Icons.verified_user_outlined,
                text: 'Nadzór 30h teorii (art. 23) i Przepustka do Auta',
              ),
              const SizedBox(height: 10),
              const _AuthFeatureBullet(
                icon: Icons.qr_code_2_rounded,
                text: 'Masowe generowanie kodów dostępu i kart QR',
              ),
              const SizedBox(height: 10),
              const _AuthFeatureBullet(
                icon: Icons.analytics_outlined,
                text: 'Prognoza zdawalności WORD i alerty interwencji',
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: Semantics(
                  button: true,
                  label:
                      'Uruchom Tryb Prezentacji Na Żywo z 25 realistycznymi kursantami',
                  child: ElevatedButton.icon(
                    key: const Key('osk_admin_live_demo_button'),
                    onPressed: () {
                      ref
                          .read(oskAdminStateProvider.notifier)
                          .launchOneClickLiveDemo();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryHover,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.rocket_launch_rounded),
                    label: const Text(
                      '🚀 Tryb Prezentacji Na Żywo (Demo OSK z 25 realistycznymi kursantami)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

        final Widget loginCard = Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Logowanie Instruktora / OSK',
                      style: AppTypography.headlineSmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('osk_admin_back_button'),
                    tooltip: 'Wróć do aplikacji',
                    onPressed: _navigateBack,
                    icon: Icon(Icons.close_rounded, color: colors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Wpisz kod swojego ośrodka oraz PIN instruktora lub uruchom podgląd demonstracyjny.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                key: const Key('osk_admin_school_code_field'),
                controller: _schoolCodeController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Kod ośrodka OSK',
                  hintText: 'np. OSK-EXPERT-WAW',
                  prefixIcon: const Icon(Icons.apartment_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('osk_admin_pin_field'),
                controller: _pinController,
                obscureText: _obscurePin,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleLogin(),
                decoration: InputDecoration(
                  labelText: 'PIN / hasło instruktora',
                  hintText: 'Domyślny PIN testowy: 2026',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscurePin ? 'Pokaż PIN' : 'Ukryj PIN',
                    onPressed: () => setState(() => _obscurePin = !_obscurePin),
                    icon: Icon(
                      _obscurePin
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (adminState.authError != null) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  key: const Key('osk_admin_auth_error'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.errorSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        color: colors.error,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          adminState.authError!,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  key: const Key('osk_admin_login_button'),
                  onPressed: _handleLogin,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text(
                    'Zaloguj się do Panelu OSK',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _navigateBack,
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Wróć do widoku kursanta'),
                ),
              ),
            ],
          ),
        );

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Expanded(flex: 6, child: heroCard),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: loginCard),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        heroCard,
                        const SizedBox(height: 20),
                        loginCard,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuthenticatedPortal({
    required BuildContext context,
    required OskAdminState adminState,
    required Duration animDuration,
  }) {
    final AppColorExtension colors = context.appColors;
    final OskAdminKpiSummary kpi = adminState.kpi;

    return Column(
      key: const Key('osk_admin_authenticated_view'),
      children: <Widget>[
        _OskAdminTopBar(
          school: adminState.school,
          activeStudentsCount: kpi.totalActiveStudents,
          isDemoMode: adminState.isDemoMode,
          onBackPressed: _navigateBack,
          onGenerateCodesPressed: () => _showGenerateVouchersDialog(adminState),
          onExportStarostwoPressed: _handleStarostwoExport,
          onLogoutPressed: () =>
              ref.read(oskAdminStateProvider.notifier).logout(),
        ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: <Widget>[
                  _OskAdminKpiGrid(
                    kpi: kpi,
                    selectedFilter: adminState.statusFilter,
                    animDuration: animDuration,
                    onFilterTap: (OskStudentStatus? status) {
                      ref
                          .read(oskAdminStateProvider.notifier)
                          .toggleStatusFilter(status);
                    },
                  ),
                  const SizedBox(height: 18),
                  _OskAdminTabBar(
                    activeTab: adminState.activeTab,
                    animDuration: animDuration,
                    onTabSelected: (OskAdminTab tab) {
                      ref
                          .read(oskAdminStateProvider.notifier)
                          .selectTab(tab);
                    },
                  ),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: animDuration,
                    child: _buildActiveTabContent(
                      context: context,
                      adminState: adminState,
                      colors: colors,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveTabContent({
    required BuildContext context,
    required OskAdminState adminState,
    required AppColorExtension colors,
  }) {
    switch (adminState.activeTab) {
      case OskAdminTab.students:
        return _StudentsTabView(
          key: const ValueKey<String>('tab_students'),
          adminState: adminState,
          searchController: _searchController,
          onSearchChanged: (String value) {
            ref.read(oskAdminStateProvider.notifier).setSearchQuery(value);
          },
          onFilterSelected: (OskStudentStatus? status) {
            ref.read(oskAdminStateProvider.notifier).toggleStatusFilter(status);
          },
          onStudentTap: _showStudentDetailsDialog,
        );
      case OskAdminTab.vouchers:
        return _VouchersTabView(
          key: const ValueKey<String>('tab_vouchers'),
          adminState: adminState,
          onGeneratePack: (int count, String cat) {
            ref.read(oskAdminStateProvider.notifier).generateStudentVouchers(
                  count: count,
                  category: cat,
                );
          },
        );
      case OskAdminTab.groups:
        return _GroupsTabView(
          key: const ValueKey<String>('tab_groups'),
          students: adminState.students,
          onStudentTap: _showStudentDetailsDialog,
        );
      case OskAdminTab.analytics:
        return _AnalyticsTabView(
          key: const ValueKey<String>('tab_analytics'),
          adminState: adminState,
        );
      case OskAdminTab.documents:
        return _DocumentsTabView(
          key: const ValueKey<String>('tab_documents'),
          adminState: adminState,
          onExportStarostwo: _handleStarostwoExport,
          onOpenProtocol: () => _pushRoute('/osk/protocol'),
          onOpenTrainingCard: () => _pushRoute('/osk/training-card'),
        );
      case OskAdminTab.branding:
        return _BrandingTabView(
          key: const ValueKey<String>('tab_branding'),
          school: adminState.school,
          onSaveBranding: ({
            required String schoolName,
            required String registryNumber,
            required String city,
            required String leadInstructorName,
            required int accentColorHex,
          }) {
            ref.read(oskAdminStateProvider.notifier).updateSchoolBranding(
                  schoolName: schoolName,
                  registryNumber: registryNumber,
                  city: city,
                  leadInstructorName: leadInstructorName,
                  accentColorHex: accentColorHex,
                );
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Zaktualizowano branding White-Label OSK.'),
              ),
            );
          },
        );
    }
  }
}

class _AuthFeatureBullet extends StatelessWidget {
  final IconData icon;
  final String text;

  const _AuthFeatureBullet({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.95),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _OskAdminTopBar extends StatelessWidget {
  final OskAdminSchoolProfile school;
  final int activeStudentsCount;
  final bool isDemoMode;
  final VoidCallback onBackPressed;
  final VoidCallback onGenerateCodesPressed;
  final VoidCallback onExportStarostwoPressed;
  final VoidCallback onLogoutPressed;

  const _OskAdminTopBar({
    required this.school,
    required this.activeStudentsCount,
    required this.isDemoMode,
    required this.onBackPressed,
    required this.onGenerateCodesPressed,
    required this.onExportStarostwoPressed,
    required this.onLogoutPressed,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: 'Powrót',
                    onPressed: onBackPressed,
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color(school.accentColorHex),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.directions_car_filled_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            school.schoolName,
                            key: const Key('osk_admin_school_name'),
                            style: AppTypography.titleLarge.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          if (isDemoMode) ...<Widget>[
                            const SizedBox(width: 8),
                            Container(
                              key: const Key('osk_admin_demo_badge'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.warningSurface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: colors.warning.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                'LIVE DEMO',
                                style: AppTypography.labelSmall.copyWith(
                                  color: colors.warning,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Nr rejestru OSK: ${school.registryNumber} • Kod: ${school.schoolCode}',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _TopMetricPill(
                    icon: CupertinoIcons.person_2_fill,
                    label: 'Kursanci: $activeStudentsCount',
                  ),
                  _TopMetricPill(
                    icon: CupertinoIcons.qrcode,
                    label: 'Wolne kody: ${school.availableVouchersCount}',
                  ),
                  FilledButton.icon(
                    key: const Key('osk_admin_generate_codes_button'),
                    onPressed: onGenerateCodesPressed,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('+ Wygeneruj Kody dla Kursantów'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('osk_admin_export_starostwo_button'),
                    onPressed: onExportStarostwoPressed,
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: const Text('📄 Eksport dla Starostwa'),
                  ),
                  IconButton(
                    key: const Key('osk_admin_logout_button'),
                    tooltip: 'Wyloguj z Panelu OSK',
                    onPressed: onLogoutPressed,
                    icon: Icon(
                      Icons.logout_rounded,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopMetricPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TopMetricPill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: colors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OskAdminKpiGrid extends StatelessWidget {
  final OskAdminKpiSummary kpi;
  final OskStudentStatus? selectedFilter;
  final Duration animDuration;
  final ValueChanged<OskStudentStatus?> onFilterTap;

  const _OskAdminKpiGrid({
    required this.kpi,
    required this.selectedFilter,
    required this.animDuration,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    final List<_KpiCardSpec> cards = <_KpiCardSpec>[
      _KpiCardSpec(
        widgetKey: const Key('osk_kpi_total_students'),
        title: 'Aktywni kursanci ogółem',
        value: '${kpi.totalActiveStudents}',
        subtitle: 'Kliknij, aby pokazać wszystkich',
        accentColor: colors.primary,
        icon: Icons.groups_rounded,
        isSelected: selectedFilter == null,
        onTap: () => onFilterTap(null),
      ),
      _KpiCardSpec(
        widgetKey: const Key('osk_kpi_ready_for_car'),
        title: '🟢 Gotowi do wejścia do auta',
        value: '${kpi.readyForCarCount}',
        subtitle: 'Teoria i egzamin wewn. zdane',
        accentColor: colors.success,
        icon: Icons.check_circle_outline_rounded,
        isSelected: selectedFilter == OskStudentStatus.readyForCar,
        onTap: () => onFilterTap(OskStudentStatus.readyForCar),
      ),
      _KpiCardSpec(
        widgetKey: const Key('osk_kpi_in_progress'),
        title: '🟡 W trakcie e-learningu',
        value: '${kpi.inProgressCount}',
        subtitle: 'Aktywna nauka modułów 1–15',
        accentColor: colors.warning,
        icon: Icons.menu_book_rounded,
        isSelected: selectedFilter == OskStudentStatus.inProgress,
        onTap: () => onFilterTap(OskStudentStatus.inProgress),
      ),
      _KpiCardSpec(
        widgetKey: const Key('osk_kpi_needs_intervention'),
        title: '🔴 Wymagają interwencji',
        value: '${kpi.needsInterventionCount}',
        subtitle: 'Brak aktywności >7 dni lub oblany',
        accentColor: colors.error,
        icon: Icons.warning_amber_rounded,
        isSelected: selectedFilter == OskStudentStatus.needsIntervention,
        onTap: () => onFilterTap(OskStudentStatus.needsIntervention),
      ),
      _KpiCardSpec(
        widgetKey: const Key('osk_kpi_avg_exam_score'),
        title: 'Średni wynik egzaminu wewn.',
        value: '${kpi.averageInternalExamScore.toStringAsFixed(1)} / 74 pkt',
        subtitle: 'Próg państwowy WORD: 68 pkt',
        accentColor: colors.secondary,
        icon: Icons.fact_check_outlined,
        isSelected: false,
        onTap: null,
      ),
      _KpiCardSpec(
        widgetKey: const Key('osk_kpi_predicted_pass_rate'),
        title: 'Prognozowana zdawalność WORD',
        value: '${kpi.predictedWordPassRatePercent}%',
        subtitle: 'Szacunek na podstawie wyników OSK',
        accentColor: colors.proPurple,
        icon: Icons.trending_up_rounded,
        isSelected: false,
        onTap: null,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int columns = width >= 1240
            ? 6
            : width >= 760
                ? 3
                : 2;
        const double spacing = 12;
        final double itemWidth =
            (width - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards.map((_KpiCardSpec spec) {
            return SizedBox(
              width: itemWidth,
              child: _KpiCard(spec: spec, animDuration: animDuration),
            );
          }).toList(),
        );
      },
    );
  }
}

class _KpiCardSpec {
  final Key widgetKey;
  final String title;
  final String value;
  final String subtitle;
  final Color accentColor;
  final IconData icon;
  final bool isSelected;
  final VoidCallback? onTap;

  const _KpiCardSpec({
    required this.widgetKey,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accentColor,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });
}

class _KpiCard extends StatelessWidget {
  final _KpiCardSpec spec;
  final Duration animDuration;

  const _KpiCard({
    required this.spec,
    required this.animDuration,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Semantics(
      button: spec.onTap != null,
      label: '${spec.title}: ${spec.value}',
      child: InkWell(
        key: spec.widgetKey,
        onTap: spec.onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: animDuration,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: spec.isSelected ? spec.accentColor : colors.border,
              width: spec.isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      spec.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(spec.icon, size: 18, color: spec.accentColor),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                spec.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headlineSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                spec.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OskAdminTabBar extends StatelessWidget {
  final OskAdminTab activeTab;
  final Duration animDuration;
  final ValueChanged<OskAdminTab> onTabSelected;

  const _OskAdminTabBar({
    required this.activeTab,
    required this.animDuration,
    required this.onTabSelected,
  });

  Key _keyForTab(OskAdminTab tab) {
    return switch (tab) {
      OskAdminTab.students => const Key('osk_admin_tab_students'),
      OskAdminTab.vouchers => const Key('osk_admin_tab_vouchers'),
      OskAdminTab.groups => const Key('osk_admin_tab_groups'),
      OskAdminTab.analytics => const Key('osk_admin_tab_analytics'),
      OskAdminTab.documents => const Key('osk_admin_tab_documents'),
      OskAdminTab.branding => const Key('osk_admin_tab_branding'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: OskAdminTab.values.map((OskAdminTab tab) {
          final bool selected = tab == activeTab;
          return InkWell(
            key: _keyForTab(tab),
            onTap: () => onTabSelected(tab),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: selected ? colors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                tab.label,
                style: AppTypography.labelLarge.copyWith(
                  color: selected ? Colors.white : colors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StudentsTabView extends StatelessWidget {
  final OskAdminState adminState;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<OskStudentStatus?> onFilterSelected;
  final ValueChanged<OskAdminStudentRecord> onStudentTap;

  const _StudentsTabView({
    super.key,
    required this.adminState,
    required this.searchController,
    required this.onSearchChanged,
    required this.onFilterSelected,
    required this.onStudentTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final List<OskAdminStudentRecord> students = adminState.filteredStudents;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 340,
                child: TextField(
                  key: const Key('osk_admin_students_search_field'),
                  controller: searchController,
                  onChanged: onSearchChanged,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Szukaj kursanta, nr PKK, grupy lub języka...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilterChip(
                    label: Text('Wszyscy (${adminState.students.length})'),
                    selected: adminState.statusFilter == null,
                    onSelected: (_) => onFilterSelected(null),
                  ),
                  FilterChip(
                    label: Text(
                      '🟢 Gotowi (${adminState.kpi.readyForCarCount})',
                    ),
                    selected:
                        adminState.statusFilter == OskStudentStatus.readyForCar,
                    onSelected: (_) =>
                        onFilterSelected(OskStudentStatus.readyForCar),
                  ),
                  FilterChip(
                    label: Text(
                      '🟡 W trakcie (${adminState.kpi.inProgressCount})',
                    ),
                    selected:
                        adminState.statusFilter == OskStudentStatus.inProgress,
                    onSelected: (_) =>
                        onFilterSelected(OskStudentStatus.inProgress),
                  ),
                  FilterChip(
                    label: Text(
                      '🔴 Interwencja (${adminState.kpi.needsInterventionCount})',
                    ),
                    selected: adminState.statusFilter ==
                        OskStudentStatus.needsIntervention,
                    onSelected: (_) =>
                        onFilterSelected(OskStudentStatus.needsIntervention),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (students.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'Brak kursantów spełniających wybrane kryteria wyszukiwania.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: students.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: colors.border,
              ),
              itemBuilder: (BuildContext context, int index) {
                final OskAdminStudentRecord student = students[index];
                return InkWell(
                  key: Key('osk_admin_student_row_${student.id}'),
                  onTap: () => onStudentTap(student),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    child: LayoutBuilder(
                      builder: (
                        BuildContext context,
                        BoxConstraints rowConstraints,
                      ) {
                        final bool wide = rowConstraints.maxWidth >= 780;
                        if (!wide) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      '${student.fullName} (${student.languageCode})',
                                      style: AppTypography.titleSmall.copyWith(
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  _StudentStatusBadge(status: student.status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'PKK: ${student.pkkNumber} • Moduły: ${student.completedModules}/${student.totalModules} • ${student.weakestTopic}',
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          );
                        }

                        return Row(
                          children: <Widget>[
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: <Widget>[
                                      Text(
                                        student.fullName,
                                        style: AppTypography.titleSmall.copyWith(
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      _TinyTag(text: student.languageCode),
                                      _TinyTag(text: 'Kat. ${student.category}'),
                                      if (student.firstDriveTomorrow)
                                        _TinyTag(
                                          text: 'Jutro 1. jazda',
                                          highlightColor: colors.primary,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'PKK: ${student.pkkNumber} • ${student.groupName}',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Moduły ${student.completedModules}/${student.totalModules} (${student.studyHoursCompleted.toStringAsFixed(1)}h)',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: student.progressRatio,
                                      minHeight: 7,
                                      backgroundColor: colors.surfaceElevated,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        student.isTheoryPassed
                                            ? colors.success
                                            : colors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            SizedBox(
                              width: 120,
                              child: Text(
                                student.internalExamScore != null
                                    ? '${student.internalExamScore}/74 pkt'
                                    : 'Brak egz.',
                                style: AppTypography.labelLarge.copyWith(
                                  color: student.internalExamScore == null
                                      ? colors.textSecondary
                                      : student.internalExamScore! >= 68
                                          ? colors.success
                                          : colors.error,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 105,
                              child: Text(
                                student.lastActivityDaysAgo == 0
                                    ? 'Aktywny dziś'
                                    : '${student.lastActivityDaysAgo} dni temu',
                                style: AppTypography.bodySmall.copyWith(
                                  color: student.lastActivityDaysAgo > 7
                                      ? colors.error
                                      : colors.textSecondary,
                                  fontWeight: student.lastActivityDaysAgo > 7
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            _StudentStatusBadge(status: student.status),
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _VouchersTabView extends StatelessWidget {
  final OskAdminState adminState;
  final void Function(int count, String category) onGeneratePack;

  const _VouchersTabView({
    super.key,
    required this.adminState,
    required this.onGeneratePack,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Pula kodów dostępu OSK & Karty QR',
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dostępne kody: ${adminState.school.availableVouchersCount} z ${adminState.school.totalVouchersPool} w pakiecie szkoły.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => onGeneratePack(5, 'B'),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: const Text('Dodaj 5 kodów Kat. B'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: adminState.generatedVoucherCodes.map((String code) {
              return Container(
                width: 280,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.qr_code_2_rounded,
                      color: colors.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            code,
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          Text(
                            'Aktywny • Gotowy do wydania',
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Kopiuj kod',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Skopiowano kod $code')),
                        );
                      },
                      icon: Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _GroupsTabView extends StatelessWidget {
  final List<OskAdminStudentRecord> students;
  final ValueChanged<OskAdminStudentRecord> onStudentTap;

  const _GroupsTabView({
    super.key,
    required this.students,
    required this.onStudentTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Map<String, List<OskAdminStudentRecord>> grouped =
        <String, List<OskAdminStudentRecord>>{};
    for (final OskAdminStudentRecord student in students) {
      grouped.putIfAbsent(student.groupName, () => <OskAdminStudentRecord>[]).add(student);
    }
    final List<OskAdminStudentRecord> tomorrowDrives = students
        .where((OskAdminStudentRecord s) => s.firstDriveTomorrow)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: grouped.entries.map((
            MapEntry<String, List<OskAdminStudentRecord>> entry,
          ) {
            final int readyCount = entry.value
                .where((OskAdminStudentRecord s) => s.isTheoryPassed)
                .length;
            final double avgProgress = entry.value.isEmpty
                ? 0
                : entry.value
                        .map((OskAdminStudentRecord s) => s.progressRatio)
                        .reduce((double a, double b) => a + b) /
                    entry.value.length;

            return Container(
              width: 340,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    entry.key,
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Kursanci: ${entry.value.length} • Gotowi do auta: $readyCount',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: avgProgress,
                      minHeight: 8,
                      backgroundColor: colors.surfaceElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Jutrzejsze pierwsze jazdy praktyczne (${tomorrowDrives.length})',
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (tomorrowDrives.isEmpty)
                Text(
                  'Brak zaplanowanych pierwszych jazd na jutro.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                )
              else
                ...tomorrowDrives.map(
                  (OskAdminStudentRecord s) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.directions_car_rounded, color: colors.success),
                    title: Text('${s.fullName} (Kat. ${s.category})'),
                    subtitle: Text(
                      'Instruktor: ${s.assignedInstructor} • Egzamin wewn.: ${s.internalExamScore}/74 pkt',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => onStudentTap(s),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnalyticsTabView extends StatelessWidget {
  final OskAdminState adminState;

  const _AnalyticsTabView({
    super.key,
    required this.adminState,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final List<OskAdminStudentRecord> students = adminState.students;
    final int stuckModule7 = students
        .where(
          (OskAdminStudentRecord s) =>
              s.completedModules == 7 && !s.isTheoryPassed,
        )
        .length;
    final int foreignStudents = students
        .where((OskAdminStudentRecord s) => s.languageCode != 'PL')
        .length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Analityka zdawalności i najczęstsze pułapki w ${adminState.school.schoolName}',
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _AnalyticsMetricBox(
                title: 'Wąskie gardło: Moduł 7 (Piesi i UTO)',
                value: '$stuckModule7 kursantów',
                color: colors.warning,
              ),
              _AnalyticsMetricBox(
                title: 'Kursanci obcojęzyczni (UA/EN/DE)',
                value: '$foreignStudents kursantów',
                color: colors.secondary,
              ),
              _AnalyticsMetricBox(
                title: 'Prognozowana zdawalność w ${adminState.school.wordCenterName}',
                value: '${adminState.kpi.predictedWordPassRatePercent}%',
                color: colors.success,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Tematy wymagające powtórki na wykładzie stacjonarnym',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...students
              .where((OskAdminStudentRecord s) => s.needsIntervention)
              .take(5)
              .map(
                (OskAdminStudentRecord s) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.flag_rounded, size: 16, color: colors.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${s.fullName}: ${s.weakestTopic}',
                          style: AppTypography.bodyMedium.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _DocumentsTabView extends StatelessWidget {
  final OskAdminState adminState;
  final VoidCallback onExportStarostwo;
  final VoidCallback onOpenProtocol;
  final VoidCallback onOpenTrainingCard;

  const _DocumentsTabView({
    super.key,
    required this.adminState,
    required this.onExportStarostwo,
    required this.onOpenProtocol,
    required this.onOpenTrainingCard,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Dokumentacja i Protokoły dla Starostwa (art. 23 ustawy)',
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ośrodek: ${adminState.school.schoolName} • Nr rejestru: ${adminState.school.registryNumber}',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              FilledButton.icon(
                onPressed: onExportStarostwo,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Generuj zbiorczy raport Starostwa'),
              ),
              OutlinedButton.icon(
                onPressed: onOpenProtocol,
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Otwórz Protokół Egzaminu Wewn. A4'),
              ),
              OutlinedButton.icon(
                onPressed: onOpenTrainingCard,
                icon: const Icon(Icons.assignment_ind_outlined, size: 18),
                label: const Text('Otwórz Kartę Zajęć OSK'),
              ),
            ],
          ),
          if (adminState.statusFeedback != null) ...<Widget>[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.successSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.success.withValues(alpha: 0.4)),
              ),
              child: Text(
                adminState.statusFeedback!,
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BrandingTabView extends StatefulWidget {
  final OskAdminSchoolProfile school;
  final void Function({
    required String schoolName,
    required String registryNumber,
    required String city,
    required String leadInstructorName,
    required int accentColorHex,
  }) onSaveBranding;

  const _BrandingTabView({
    super.key,
    required this.school,
    required this.onSaveBranding,
  });

  @override
  State<_BrandingTabView> createState() => _BrandingTabViewState();
}

class _BrandingTabViewState extends State<_BrandingTabView> {
  late final TextEditingController _nameController;
  late final TextEditingController _registryController;
  late final TextEditingController _cityController;
  late final TextEditingController _instructorController;
  late int _selectedColorHex;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.school.schoolName);
    _registryController =
        TextEditingController(text: widget.school.registryNumber);
    _cityController = TextEditingController(text: widget.school.city);
    _instructorController =
        TextEditingController(text: widget.school.leadInstructorName);
    _selectedColorHex = widget.school.accentColorHex;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _registryController.dispose();
    _cityController.dispose();
    _instructorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    const List<int> palette = <int>[
      0xFF2563EB,
      0xFF0EA5E9,
      0xFF10B981,
      0xFF8B5CF6,
      0xFFF59E0B,
      0xFFEF4444,
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Ustawienia Brandingu Szkoły (White-Label)',
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: <Widget>[
              SizedBox(
                width: 320,
                child: TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nazwa OSK',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _registryController,
                  decoration: const InputDecoration(
                    labelText: 'Numer rejestru OSK',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                width: 220,
                child: TextField(
                  controller: _cityController,
                  decoration: const InputDecoration(
                    labelText: 'Miasto',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  controller: _instructorController,
                  decoration: const InputDecoration(
                    labelText: 'Kierownik / Instruktor prowadzący',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Kolor przewodni aplikacji kursanta',
            style: AppTypography.labelLarge.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: palette.map((int hex) {
              final bool selected = hex == _selectedColorHex;
              return InkWell(
                onTap: () => setState(() => _selectedColorHex = hex),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Color(hex),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? colors.textPrimary : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                  child: selected
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () {
              widget.onSaveBranding(
                schoolName: _nameController.text,
                registryNumber: _registryController.text,
                city: _cityController.text,
                leadInstructorName: _instructorController.text,
                accentColorHex: _selectedColorHex,
              );
            },
            icon: const Icon(Icons.save_rounded, size: 18),
            label: const Text('Zapisz branding White-Label'),
          ),
        ],
      ),
    );
  }
}

class _StudentStatusBadge extends StatelessWidget {
  final OskStudentStatus status;

  const _StudentStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final (Color fg, Color bg, String text) = switch (status) {
      OskStudentStatus.readyForCar => (
          colors.success,
          colors.successSurface,
          '🟢 Gotowy do auta',
        ),
      OskStudentStatus.inProgress => (
          colors.warning,
          colors.warningSurface,
          '🟡 W trakcie',
        ),
      OskStudentStatus.needsIntervention => (
          colors.error,
          colors.errorSurface,
          '🔴 Interwencja',
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TinyTag extends StatelessWidget {
  final String text;
  final Color? highlightColor;

  const _TinyTag({
    required this.text,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color fg = highlightColor ?? colors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: highlightColor != null
            ? highlightColor!.withValues(alpha: 0.12)
            : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AnalyticsMetricBox extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _AnalyticsMetricBox({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Container(
      width: 280,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTypography.titleLarge.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
