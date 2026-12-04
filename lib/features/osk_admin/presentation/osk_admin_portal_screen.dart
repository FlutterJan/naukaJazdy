import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_referral_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_header_banner.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_announcements_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_audit_docs_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_lecturer_notes_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_pass_rate_analytics_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_students_roster_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_voucher_generator_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_instructor_schedule_view.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_admin_student_detail_drawer.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_school_onboarding_wizard_dialog.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_bulk_import_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_school_database_backup_service.dart';
import 'package:nauka_jazdy/shared/widgets/theme_quick_toggle_pill.dart';

/// Główny Panel Administracyjny dla Właściciela i Instruktora Szkoły Jazdy
/// (OSK Admin Portal 16:9) dostępny pod ścieżką `/osk-admin`.
class OskAdminPortalScreen extends ConsumerStatefulWidget {
  const OskAdminPortalScreen({super.key});

  @override
  ConsumerState<OskAdminPortalScreen> createState() =>
      _OskAdminPortalScreenState();
}

class _OskAdminPortalScreenState extends ConsumerState<OskAdminPortalScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  bool _obscurePassword = true;
  bool _isRegisterMode = false;
  bool _isOnboardingWizardOpen = false;
  String? _autoWizardShownForSession;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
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

  Future<void> _handleAuthSubmit() async {
    final OskInstructorAuthController notifier =
        ref.read(oskAdminStateProvider.notifier);
    if (_isRegisterMode) {
      await notifier.registerWithEmailAndPassword(
        email: _emailController.text,
        password: _passwordController.text,
        displayName: _displayNameController.text,
      );
      return;
    }
    await notifier.signInWithEmailAndPassword(
      email: _emailController.text,
      password: _passwordController.text,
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
                  onPressed: () async {
                    final ScaffoldMessengerState messenger =
                        ScaffoldMessenger.of(context);
                    final NavigatorState navigator =
                        Navigator.of(dialogContext);
                    try {
                      final List<OskAdminVoucherRecord> created = await ref
                          .read(oskAdminStateProvider.notifier)
                          .issueStudentVoucherBatch(
                            count: selectedCount,
                            category: selectedCategory,
                          );
                      navigator.pop();
                      if (mounted && created.isNotEmpty) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Wygenerowano ${created.length} nowych kodów (${created.first.code}...).',
                            ),
                          ),
                        );
                      }
                    } on OskVoucherCloudException catch (error) {
                      navigator.pop();
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(content: Text(error.messagePl)),
                        );
                      }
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

  Future<void> _openSchoolOnboardingWizard(OskAdminState adminState) async {
    if (_isOnboardingWizardOpen || !mounted) return;
    _isOnboardingWizardOpen = true;
    try {
      final OskSchoolOnboardingResult? result =
          await OskSchoolOnboardingWizardDialog.show(
        context,
        initialEmail: adminState.authenticatedEmail ?? '',
        initialLeadInstructorName: _displayNameController.text.trim(),
        onSubmit: (OskSchoolOnboardingRequest request) {
          return ref
              .read(oskAdminStateProvider.notifier)
              .completeSchoolOnboarding(request);
        },
      );
      if (result != null && result.success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Szkoła ${result.schoolName ?? ''} została skonfigurowana (kod: ${result.schoolCode ?? ''}).',
            ),
          ),
        );
      }
    } finally {
      _isOnboardingWizardOpen = false;
    }
  }

  void _maybeAutoOpenOnboardingWizard(OskAdminState adminState) {
    if (!adminState.isAuthenticated || !adminState.needsSchoolSetup) {
      if (!adminState.isAuthenticated) {
        _autoWizardShownForSession = null;
      }
      return;
    }
    final String sessionKey =
        adminState.authenticatedUid ?? adminState.authenticatedEmail ?? 'owner';
    if (_autoWizardShownForSession == sessionKey || _isOnboardingWizardOpen) {
      return;
    }
    _autoWizardShownForSession = sessionKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final OskAdminState latest = ref.read(oskAdminStateProvider);
      if (latest.isAuthenticated && latest.needsSchoolSetup) {
        unawaited(_openSchoolOnboardingWizard(latest));
      }
    });
  }

  Future<void> _showSwitchToProductionDialog(OskAdminState adminState) async {
    final String initialName = adminState.school.schoolName.trim();
    final String initialRegistry = adminState.school.registryNumber.trim();

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _SwitchToProductionDialog(
          initialName: initialName,
          initialNip: adminState.school.nip,
          initialRegistry: initialRegistry,
          onConfirm: ({
            required String schoolName,
            required String nip,
            required String registryNumber,
          }) async {
            await ref
                .read(oskAdminStateProvider.notifier)
                .switchToLiveProductionSchool(
                  schoolName: schoolName,
                  nip: nip,
                  registryNumber: registryNumber,
                );
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Przełączono na czystą bazę produkcyjną: $schoolName.',
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }

  void _showStudentDetailsDialog(OskAdminStudentRecord student) {
    final OskAdminState adminState = ref.read(oskAdminStateProvider);
    final OskInstructorAuthController notifier =
        ref.read(oskAdminStateProvider.notifier);
    final String resolvedSchoolId =
        (adminState.activeBranchId?.trim().isNotEmpty == true)
            ? adminState.activeBranchId!.trim()
            : adminState.school.schoolCode.trim();

    showOskAdminStudentDetailDrawer(
      context: context,
      student: student,
      school: adminState.school,
      schoolId: resolvedSchoolId,
      instructorUid: adminState.authenticatedUid,
      onUnlockInternalExam: (OskAdminStudentRecord s, String mode) {
        notifier.unlockInternalExamForStudent(student: s, mode: mode);
      },
      onApproveForPracticalDrives: (OskAdminStudentRecord s) {
        notifier.approveStudentForPracticalDrives(student: s);
      },
      onAssignHomework: (OskAdminStudentRecord s, String taskDescription) {
        notifier.sendTaskToStudent(
          student: s,
          taskDescription: taskDescription,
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

    _maybeAutoOpenOnboardingWizard(adminState);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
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
                  label: 'Załóż konto właściciela szkoły OSK',
                  child: ElevatedButton.icon(
                    key: const Key('osk_admin_switch_to_register_cta'),
                    onPressed: () {
                      setState(() {
                        _isRegisterMode = !_isRegisterMode;
                      });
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
                    icon: Icon(
                      _isRegisterMode
                          ? Icons.login_rounded
                          : Icons.domain_add_rounded,
                    ),
                    label: Text(
                      _isRegisterMode
                          ? 'Masz już konto OSK? Przejdź do logowania'
                          : 'Załóż bezpłatne konto właściciela OSK',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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

        final bool isLight = Theme.of(context).brightness == Brightness.light;
        final Widget loginCard = Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
            boxShadow: isLight ? AppColors.lightCardShadows : null,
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
                      _isRegisterMode
                          ? 'Rejestracja właściciela OSK'
                          : 'Logowanie kadry OSK',
                      style: AppTypography.headlineSmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const ThemeQuickTogglePill(
                    key: Key('osk_admin_auth_theme_toggle'),
                  ),
                  const SizedBox(width: 4),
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
                _isRegisterMode
                    ? 'Utwórz konto Firebase Auth dla swojego ośrodka, aby zarządzać kursantami, instruktorami i kodami QR.'
                    : 'Zaloguj się adresem e-mail i hasłem przypisanym do Twojego ośrodka OSK w Firebase.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                key: const Key('osk_admin_auth_mode_selector'),
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    key: const Key('osk_admin_auth_mode_login'),
                    label: const Text('Logowanie'),
                    selected: !_isRegisterMode,
                    onSelected: adminState.isAuthLoading
                        ? null
                        : (_) => setState(() => _isRegisterMode = false),
                  ),
                  ChoiceChip(
                    key: const Key('osk_admin_auth_mode_register'),
                    label: const Text('Rejestracja OSK'),
                    selected: _isRegisterMode,
                    onSelected: adminState.isAuthLoading
                        ? null
                        : (_) => setState(() => _isRegisterMode = true),
                  ),
                ],
              ),
              if (_isRegisterMode) ...<Widget>[
                const SizedBox(height: 16),
                TextField(
                  key: const Key('osk_admin_display_name_field'),
                  controller: _displayNameController,
                  enabled: !adminState.isAuthLoading,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Imię i nazwisko właściciela / kierownika',
                    hintText: 'np. Jan Kowalski',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                key: const Key('osk_admin_email_field'),
                controller: _emailController,
                enabled: !adminState.isAuthLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'Adres e-mail',
                  hintText: 'biuro@twoja-szkola.pl',
                  prefixIcon: const Icon(Icons.alternate_email_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('osk_admin_password_field'),
                controller: _passwordController,
                enabled: !adminState.isAuthLoading,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleAuthSubmit(),
                decoration: InputDecoration(
                  labelText: 'Hasło',
                  hintText: 'Minimum 6 znaków',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? 'Pokaż hasło' : 'Ukryj hasło',
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(
                      _obscurePassword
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
                  onPressed:
                      adminState.isAuthLoading ? null : _handleAuthSubmit,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: adminState.isAuthLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _isRegisterMode
                              ? Icons.person_add_alt_1_rounded
                              : Icons.login_rounded,
                        ),
                  label: Text(
                    adminState.isAuthLoading
                        ? 'Uwierzytelnianie...'
                        : (_isRegisterMode
                            ? 'Utwórz konto właściciela OSK'
                            : 'Zaloguj się do Panelu OSK'),
                    style: const TextStyle(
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
          availableBranches: adminState.availableBranches,
          activeBranchId: adminState.activeBranchId,
          activeStudentsCount: kpi.totalActiveStudents,
          isDemoMode: adminState.isDemoSession || adminState.isDemoMode,
          currentRole: adminState.currentRole,
          canSwitchRoleView: adminState.membershipRole == OskStaffRole.owner,
          currentInstructorId: adminState.currentInstructorId,
          availableInstructors: adminState.availableInstructors,
          canAccessVouchers: adminState.canAccessTab(OskAdminTab.vouchers),
          onRoleChanged: (OskStaffRole nextRole) {
            final String? fallbackInstructorId = adminState.currentInstructorId ??
                (adminState.availableInstructors.isNotEmpty
                    ? adminState.availableInstructors.first.id
                    : adminState.authenticatedUid);
            ref.read(oskAdminStateProvider.notifier).setStaffRole(
                  role: nextRole,
                  instructorId: nextRole == OskStaffRole.instructor
                      ? fallbackInstructorId
                      : null,
                );
          },
          onInstructorChanged: (String instructorId) {
            ref.read(oskAdminStateProvider.notifier).setStaffRole(
                  role: OskStaffRole.instructor,
                  instructorId: instructorId,
                );
          },
          onBackPressed: _navigateBack,
          onBranchSelected: (String branchId) {
            ref
                .read(oskAdminStateProvider.notifier)
                .selectAssignedBranch(branchId);
          },
          onGenerateCodesPressed: () => _showGenerateVouchersDialog(adminState),
          onExportStarostwoPressed: _handleStarostwoExport,
          onLogoutPressed: () =>
              ref.read(oskAdminStateProvider.notifier).logout(),
        ),
        if (adminState.needsSchoolSetup)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _OskAdminNeedsSetupBanner(
                  email: adminState.authenticatedEmail,
                  onConfigurePressed: () =>
                      _openSchoolOnboardingWizard(adminState),
                ),
              ),
            ),
          ),
        if (adminState.isDemoSession)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _OskAdminDemoSessionBanner(
                  onSwitchToProductionPressed: () =>
                      _showSwitchToProductionDialog(adminState),
                ),
              ),
            ),
          ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  if (adminState.canAccessTab(OskAdminTab.branding)) ...<Widget>[
                    const SizedBox(height: 12),
                    _OskAdminMarketingStatsStrip(
                      schoolCode: adminState.school.schoolCode,
                      schoolName: adminState.school.schoolName,
                      referralService:
                          ref.watch(oskSchoolReferralServiceProvider),
                      onConfigurePressed: () async {
                        final String resolvedId =
                            (adminState.activeBranchId?.trim().isNotEmpty == true)
                                ? adminState.activeBranchId!.trim()
                                : adminState.school.schoolCode;
                        final OskSchoolBrandingModel initial =
                            OskSchoolBrandingRegistry.instance.resolveBranding(
                                  schoolId: resolvedId,
                                  schoolName: adminState.school.schoolName,
                                ) ??
                                OskSchoolBrandingModel(
                                  schoolId: resolvedId,
                                  schoolCode: adminState.school.schoolCode,
                                  schoolName: adminState.school.schoolName,
                                  city: adminState.school.city,
                                  oskRegistryNumber:
                                      adminState.school.registryNumber,
                                  phoneNumber: adminState.school.phone,
                                  address: adminState.school.address,
                                  leadInstructorName:
                                      adminState.school.leadInstructorName,
                                  accentColorHex:
                                      adminState.school.accentColorHex,
                                  logoUrl: adminState.school.logoUrl,
                                  googleMapsReviewUrl:
                                      adminState.school.googleMapsReviewUrl,
                                );
                        final OskSchoolBrandingModel? updated =
                            await OskSchoolBrandingEditorDialog.show(
                          context,
                          initialBranding: initial,
                        );
                        if (updated != null &&
                            FirebaseBootstrap.isAvailable &&
                            !adminState.isDemoMode &&
                            !adminState.isDemoSession &&
                            resolvedId.isNotEmpty) {
                          final FirebaseFirestore? firestore =
                              FirebaseBootstrap.firestoreOrNull;
                          if (firestore != null) {
                            unawaited(
                              firestore
                                  .collection('schools')
                                  .doc(resolvedId)
                                  .collection('public')
                                  .doc('branding')
                                  .set(
                                <String, Object?>{
                                  'schoolId': resolvedId,
                                  'schoolCode': adminState.school.schoolCode,
                                  'schoolName': updated.schoolName,
                                  'city': updated.city,
                                  'phone': updated.phoneNumber,
                                  'email': updated.email,
                                  'websiteUrl': updated.websiteUrl,
                                  if (updated.logoUrl != null)
                                    'logoUrl': updated.logoUrl,
                                  'accentColorHex': updated.accentColorHex,
                                  'googleMapsReviewUrl':
                                      updated.googleMapsReviewUrl,
                                  'referralBonusText':
                                      updated.referralBonusText,
                                  'updatedAt': FieldValue.serverTimestamp(),
                                },
                                SetOptions(merge: true),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 18),
                  _OskAdminTabBar(
                    activeTab: adminState.activeTab,
                    canAccessTab: adminState.canAccessTab,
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
        ),
      ],
    );
  }

  Widget _buildActiveTabContent({
    required BuildContext context,
    required OskAdminState adminState,
    required AppColorExtension colors,
  }) {
    final OskAdminTab effectiveTab = adminState.canAccessTab(adminState.activeTab)
        ? adminState.activeTab
        : OskAdminTab.students;
    switch (effectiveTab) {
      case OskAdminTab.students:
        return OskAdminStudentsRosterView(
          key: const ValueKey<String>('tab_students'),
          adminState: adminState,
          searchController: _searchController,
          onSearchChanged: (String value) {
            ref.read(oskAdminStateProvider.notifier).setSearchQuery(value);
          },
          onStatusFilterChanged: (OskStudentStatus? status) {
            ref.read(oskAdminStateProvider.notifier).toggleStatusFilter(status);
          },
          onStudentTap: _showStudentDetailsDialog,
          onOpenProtocol: () => _pushRoute('/osk/protocol'),
          onSendTask: (OskAdminStudentRecord student, String taskDescription) {
            ref.read(oskAdminStateProvider.notifier).sendTaskToStudent(
                  student: student,
                  taskDescription: taskDescription,
                );
          },
          onAddStudent: (OskAdminNewStudentInput input) {
            ref.read(oskAdminStateProvider.notifier).addStudent(
                  fullName: input.fullName,
                  pkkNumber: input.pkkNumber,
                  category: input.category,
                  languageCode: input.languageCode,
                  groupName: input.groupName,
                  phone: input.phone,
                  email: input.email,
                  customAccessCode: input.customAccessCode,
                );
          },
          onBulkImportStudents: (
            List<BulkStudentImportRow> rows, {
            String? targetGroupName,
            required bool generateVouchers,
          }) {
            ref.read(oskAdminStateProvider.notifier).addStudentsBulk(
                  rows: rows,
                  overrideGroupName: targetGroupName,
                  generateVouchers: generateVouchers,
                );
          },
        );
      case OskAdminTab.vouchers:
        return OskAdminVoucherGeneratorView(
          key: const ValueKey<String>('tab_vouchers'),
          adminState: adminState,
          onGenerateBatch: ({
            required int count,
            required String category,
            required int durationDays,
            String? groupName,
          }) async {
            await ref
                .read(oskAdminStateProvider.notifier)
                .issueStudentVoucherBatch(
                  count: count,
                  category: category,
                  durationDays: durationDays,
                  groupName: groupName,
                );
          },
        );
      case OskAdminTab.groups:
        return OskAdminCourseGroupsView(
          key: const ValueKey<String>('tab_groups'),
          students: adminState.visibleStudents,
          school: adminState.school,
          schoolId: (adminState.activeBranchId?.trim().isNotEmpty == true)
              ? adminState.activeBranchId!.trim()
              : adminState.school.schoolCode.trim(),
          currentUserUid: adminState.authenticatedUid,
          isDemoSession: adminState.isDemoSession || adminState.isDemoMode,
          onStudentTap: _showStudentDetailsDialog,
          onGenerateGroupVouchers: (OskCourseGroupModel group) {
            final int count =
                group.studentIds.isEmpty ? 1 : group.studentIds.length;
            final OskInstructorAuthController notifier =
                ref.read(oskAdminStateProvider.notifier);
            final List<OskAdminVoucherRecord> created =
                notifier.generateStudentVouchers(
              count: count,
              category: group.licenseCategory,
              durationDays: 90,
              groupName: group.groupName,
            );
            notifier.selectTab(OskAdminTab.groups);
            return created
                .map((OskAdminVoucherRecord v) => v.code)
                .toList(growable: false);
          },
        );
      case OskAdminTab.schedule:
        return OskInstructorScheduleView(
          key: const ValueKey<String>('tab_schedule'),
          adminState: adminState,
          onPublishWeeklyFreeSlots: ({
            String? instructorId,
            DateTime? weekStart,
          }) {
            return ref
                .read(oskAdminStateProvider.notifier)
                .publishWeeklyFreeSlots(
                  instructorId: instructorId,
                  weekStart: weekStart,
                );
          },
          onSaveInstructor: (OskDrivingInstructorVehicle instructor) {
            return ref
                .read(oskAdminStateProvider.notifier)
                .saveInstructor(instructor);
          },
          onDeleteInstructor: (String instructorId) {
            return ref
                .read(oskAdminStateProvider.notifier)
                .removeInstructor(instructorId);
          },
          onPublishSingleSlot: ({
            required String instructorId,
            required DateTime date,
            required OskBookingTimeWindow window,
          }) {
            return ref
                .read(oskAdminStateProvider.notifier)
                .publishSingleFreeSlot(
                  instructorId: instructorId,
                  date: date,
                  window: window,
                );
          },
          onDeleteOpenSlot: (String slotId) {
            return ref
                .read(oskAdminStateProvider.notifier)
                .deleteOpenScheduleSlot(slotId);
          },
          onConfirmCompletedDrive: ({
            required String slotId,
            required int drivenKm,
            required int progressRating,
            required List<String> practicedSkillIds,
            required String instructorNote,
          }) {
            return ref
                .read(oskAdminStateProvider.notifier)
                .confirmCompletedDrive(
                  slotId: slotId,
                  drivenKm: drivenKm,
                  progressRating: progressRating,
                  practicedSkillIds: practicedSkillIds,
                  instructorNote: instructorNote,
                );
          },
          onOpenTrainingCard: () => _pushRoute('/osk/training-card'),
        );
      case OskAdminTab.analytics:
        return OskAdminPassRateAnalyticsView(
          key: const ValueKey<String>('tab_analytics'),
          adminState: adminState,
        );
      case OskAdminTab.documents:
        return OskAdminAuditDocsView(
          key: const ValueKey<String>('tab_documents'),
          adminState: adminState,
          onOpenProtocol: () => _pushRoute('/osk/protocol'),
          onOpenTrainingCard: () => _pushRoute('/osk/training-card'),
        );
      case OskAdminTab.branding:
        return _BrandingTabView(
          key: const ValueKey<String>('tab_branding'),
          adminState: adminState,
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
      case OskAdminTab.announcements:
        return OskAdminAnnouncementsView(
          key: const ValueKey<String>('tab_announcements'),
          adminState: adminState,
        );
      case OskAdminTab.lecturerNotes:
        return OskAdminLecturerNotesView(
          key: const ValueKey<String>('tab_lecturer_notes'),
          adminState: adminState,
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
  final List<OskAdminBranchOption> availableBranches;
  final String? activeBranchId;
  final int activeStudentsCount;
  final bool isDemoMode;
  final OskStaffRole currentRole;
  final bool canSwitchRoleView;
  final String? currentInstructorId;
  final List<OskAdminStaffMemberOption> availableInstructors;
  final bool canAccessVouchers;
  final ValueChanged<OskStaffRole> onRoleChanged;
  final ValueChanged<String> onInstructorChanged;
  final VoidCallback onBackPressed;
  final ValueChanged<String>? onBranchSelected;
  final VoidCallback onGenerateCodesPressed;
  final VoidCallback onExportStarostwoPressed;
  final VoidCallback onLogoutPressed;

  const _OskAdminTopBar({
    required this.school,
    this.availableBranches = const <OskAdminBranchOption>[],
    this.activeBranchId,
    required this.activeStudentsCount,
    required this.isDemoMode,
    required this.currentRole,
    required this.canSwitchRoleView,
    required this.currentInstructorId,
    this.availableInstructors = const <OskAdminStaffMemberOption>[],
    required this.canAccessVouchers,
    required this.onRoleChanged,
    required this.onInstructorChanged,
    required this.onBackPressed,
    this.onBranchSelected,
    required this.onGenerateCodesPressed,
    required this.onExportStarostwoPressed,
    required this.onLogoutPressed,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(bottom: BorderSide(color: colors.border)),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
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
                            school.schoolName.trim().isEmpty
                                ? 'Nowy Ośrodek Szkolenia Kierowców'
                                : school.schoolName,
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
                                'PODGLĄD TESTOWY',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isLight
                                      ? const Color(0xFFB45309)
                                      : colors.warning,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        school.registryNumber.trim().isEmpty &&
                                school.schoolCode.trim().isEmpty
                            ? 'Skonfiguruj dane swojego ośrodka OSK'
                            : 'Nr rejestru OSK: ${school.registryNumber} • Kod: ${school.schoolCode}',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      if (availableBranches.length > 1 &&
                          onBranchSelected != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              key: const Key('osk_admin_branch_switcher'),
                              isDense: true,
                              value: availableBranches.any(
                                (OskAdminBranchOption b) =>
                                    b.schoolId == activeBranchId,
                              )
                                  ? activeBranchId
                                  : availableBranches.first.schoolId,
                              items: availableBranches
                                  .map(
                                    (OskAdminBranchOption branch) =>
                                        DropdownMenuItem<String>(
                                      value: branch.schoolId,
                                      child: Text(
                                        'Oddział: ${branch.city} (${branch.branchName})',
                                        style: AppTypography.labelMedium.copyWith(
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: (String? value) {
                                if (value != null) {
                                  onBranchSelected!(value);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (canSwitchRoleView)
                    Container(
                      key: const Key('osk_admin_role_switcher'),
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ChoiceChip(
                            key: const Key('osk_admin_role_owner_button'),
                            label: const Text('Właściciel'),
                            selected: currentRole == OskStaffRole.owner,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) =>
                                onRoleChanged(OskStaffRole.owner),
                          ),
                          const SizedBox(width: 4),
                          ChoiceChip(
                            key: const Key('osk_admin_role_instructor_button'),
                            label: const Text('Instruktor'),
                            selected: currentRole == OskStaffRole.instructor,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) =>
                                onRoleChanged(OskStaffRole.instructor),
                          ),
                        ],
                      ),
                    ),
                  if (currentRole == OskStaffRole.instructor &&
                      availableInstructors.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          key: const Key('osk_admin_instructor_switcher'),
                          isDense: true,
                          value: availableInstructors.any(
                            (OskAdminStaffMemberOption i) =>
                                i.id == currentInstructorId,
                          )
                              ? currentInstructorId
                              : availableInstructors.first.id,
                          items: availableInstructors
                              .map(
                                (OskAdminStaffMemberOption instructor) =>
                                    DropdownMenuItem<String>(
                                  value: instructor.id,
                                  child: Text(
                                    instructor.displayName,
                                    style: AppTypography.labelMedium.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (String? value) {
                            if (value != null) {
                              onInstructorChanged(value);
                            }
                          },
                        ),
                      ),
                    ),
                  _TopMetricPill(
                    icon: CupertinoIcons.person_2_fill,
                    label: 'Kursanci: $activeStudentsCount',
                  ),
                  if (canAccessVouchers) ...<Widget>[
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
                  ],
                  OutlinedButton.icon(
                    key: const Key('osk_admin_export_starostwo_button'),
                    onPressed: onExportStarostwoPressed,
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: const Text('📄 Eksport dla Starostwa'),
                  ),
                  const ThemeQuickTogglePill(showLabel: true),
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
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final Color secondaryTextColor =
        isLight ? AppColors.lightTextCaption : colors.textSecondary;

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
              color: spec.isSelected
                  ? spec.accentColor
                  : (isLight ? AppColors.lightBorderStrong : colors.border),
              width: spec.isSelected ? 1.8 : 1.0,
            ),
            boxShadow: isLight ? AppColors.lightCardShadows : null,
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
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w600,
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
                  color: secondaryTextColor,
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
  final bool Function(OskAdminTab tab) canAccessTab;
  final Duration animDuration;
  final ValueChanged<OskAdminTab> onTabSelected;

  const _OskAdminTabBar({
    required this.activeTab,
    required this.canAccessTab,
    required this.animDuration,
    required this.onTabSelected,
  });

  Key _keyForTab(OskAdminTab tab) {
    return switch (tab) {
      OskAdminTab.students => const Key('osk_admin_tab_students'),
      OskAdminTab.vouchers => const Key('osk_admin_tab_vouchers'),
      OskAdminTab.groups => const Key('osk_admin_tab_groups'),
      OskAdminTab.schedule => const Key('osk_admin_tab_schedule'),
      OskAdminTab.analytics => const Key('osk_admin_tab_analytics'),
      OskAdminTab.documents => const Key('osk_admin_tab_documents'),
      OskAdminTab.branding => const Key('osk_admin_tab_branding'),
      OskAdminTab.announcements => const Key('osk_admin_tab_announcements'),
      OskAdminTab.lecturerNotes => const Key('osk_admin_tab_lecturer_notes'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: OskAdminTab.values
            .where(canAccessTab)
            .map((OskAdminTab tab) {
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
                  color: selected
                      ? Colors.white
                      : (isLight
                          ? AppColors.lightTextCaption
                          : colors.textSecondary),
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

class _BrandingTabView extends ConsumerStatefulWidget {
  final OskAdminState adminState;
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
    required this.adminState,
    required this.school,
    required this.onSaveBranding,
  });

  @override
  ConsumerState<_BrandingTabView> createState() => _BrandingTabViewState();
}

class _BrandingTabViewState extends ConsumerState<_BrandingTabView> {
  late final TextEditingController _nameController;
  late final TextEditingController _registryController;
  late final TextEditingController _cityController;
  late final TextEditingController _instructorController;
  late int _selectedColorHex;
  bool _isBackupBusy = false;
  String? _lastBackupChecksum;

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
  void didUpdateWidget(covariant _BrandingTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.school.schoolCode != widget.school.schoolCode ||
        oldWidget.school.schoolName != widget.school.schoolName) {
      _nameController.text = widget.school.schoolName;
      _registryController.text = widget.school.registryNumber;
      _cityController.text = widget.school.city;
      _instructorController.text = widget.school.leadInstructorName;
      _selectedColorHex = widget.school.accentColorHex;
    }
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
          const SizedBox(height: 24),
          Divider(color: colors.border),
          const SizedBox(height: 20),
          _buildSchoolBackupSection(context, colors),
        ],
      ),
    );
  }

  Widget _buildSchoolBackupSection(
    BuildContext context,
    AppColorExtension colors,
  ) {
    return Container(
      key: const Key('osk_admin_backup_section'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.verified_user_rounded, color: colors.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Kopia Zapasowa i Przenoszenie Bazy Szkoły (.oskbackup)',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Eksportuje branding szkoły, wszystkich kursantów (22 moduły, czas nauki, wyniki), '
            'kody dostępowe, grupy kursowe, ogłoszenia, grafik jazd i protokoły dla Starostwa '
            'z weryfikacją integralności SHA-256.',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          if (_lastBackupChecksum != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Ostatnia suma kontrolna SHA-256: ${_lastBackupChecksum!.substring(0, 16)}…',
              style: AppTypography.labelMedium.copyWith(
                color: colors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              FilledButton.icon(
                key: const Key('osk_admin_export_backup_button'),
                onPressed: _isBackupBusy ? null : _handleExportBackup,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text(
                  '💾 Pobierz Pełną Kopię Zapasową Bazy Szkoły (Plik JSON / Schowek)',
                ),
              ),
              OutlinedButton.icon(
                key: const Key('osk_admin_restore_backup_button'),
                onPressed: _isBackupBusy ? null : _handleOpenRestoreDialog,
                icon: const Icon(Icons.restore_page_rounded, size: 18),
                label: const Text(
                  '📂 Przywróć / Scal Bazę Szkoły z Kopii Zapasowej',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleExportBackup() async {
    setState(() => _isBackupBusy = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final OskSchoolDatabaseBackupService service =
          ref.read(oskSchoolDatabaseBackupServiceProvider);
      final OskSchoolDatabaseBackupExportResult result =
          await service.exportAndShareSchoolBackup(
        adminState: widget.adminState,
      );
      if (!mounted) return;
      setState(() => _lastBackupChecksum = result.checksumSha256);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Zapisano i skopiowano do schowka: ${result.fileName} '
            '(${result.studentsCount} kursantów, ${result.vouchersCount} kodów, '
            '${result.protocolsCount} protokołów, SHA-256: ${result.checksumSha256.substring(0, 10)}…).',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Błąd eksportu kopii zapasowej: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isBackupBusy = false);
      }
    }
  }

  Future<void> _handleOpenRestoreDialog() async {
    final TextEditingController jsonController = TextEditingController();
    OskBackupRestoreMode selectedMode = OskBackupRestoreMode.merge;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDialogState) {
            return AlertDialog(
              title: const Text('Przywróć / Scal Bazę Szkoły (.oskbackup)'),
              content: SizedBox(
                width: 560,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Wybierz tryb odtwarzania danych (weryfikacja SHA-256 wykonywana automatycznie):',
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<OskBackupRestoreMode>(
                      segments: const <ButtonSegment<OskBackupRestoreMode>>[
                        ButtonSegment<OskBackupRestoreMode>(
                          value: OskBackupRestoreMode.merge,
                          label: Text('Scal bezstratnie'),
                          icon: Icon(Icons.merge_rounded, size: 16),
                        ),
                        ButtonSegment<OskBackupRestoreMode>(
                          value: OskBackupRestoreMode.replace,
                          label: Text('Zastąp bazę'),
                          icon: Icon(Icons.swap_horiz_rounded, size: 16),
                        ),
                      ],
                      selected: <OskBackupRestoreMode>{selectedMode},
                      onSelectionChanged: (Set<OskBackupRestoreMode> next) {
                        setDialogState(() => selectedMode = next.first);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: jsonController,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText:
                            'Wklej zawartość pliku .oskbackup / JSON (opcjonalnie)',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Anuluj'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    await _runRestoreFromPicker(selectedMode);
                  },
                  icon: const Icon(Icons.folder_open_rounded, size: 18),
                  label: const Text('Wybierz plik .oskbackup'),
                ),
                FilledButton.icon(
                  onPressed: () async {
                    final String raw = jsonController.text.trim();
                    Navigator.of(dialogContext).pop();
                    if (raw.isEmpty) {
                      await _runRestoreFromClipboard(selectedMode);
                    } else {
                      await _runRestoreFromRawJson(raw, selectedMode);
                    }
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Przywróć ze schowka / tekstu'),
                ),
              ],
            );
          },
        );
      },
    );
    jsonController.dispose();
  }

  Future<void> _runRestoreFromPicker(OskBackupRestoreMode mode) async {
    await _executeRestore(() async {
      return ref.read(oskSchoolDatabaseBackupServiceProvider).importFromPickedFile(
            currentAdminState: widget.adminState,
            mode: mode,
            adminController: ref.read(oskAdminStateProvider.notifier),
          );
    });
  }

  Future<void> _runRestoreFromClipboard(OskBackupRestoreMode mode) async {
    await _executeRestore(() async {
      return ref.read(oskSchoolDatabaseBackupServiceProvider).importFromClipboard(
            currentAdminState: widget.adminState,
            mode: mode,
            adminController: ref.read(oskAdminStateProvider.notifier),
          );
    });
  }

  Future<void> _runRestoreFromRawJson(
    String rawJson,
    OskBackupRestoreMode mode,
  ) async {
    await _executeRestore(() async {
      return ref.read(oskSchoolDatabaseBackupServiceProvider).importFromJsonString(
            rawJson: rawJson,
            currentAdminState: widget.adminState,
            mode: mode,
            adminController: ref.read(oskAdminStateProvider.notifier),
          );
    });
  }

  Future<void> _executeRestore(
    Future<OskSchoolDatabaseBackupRestoreResult?> Function() action,
  ) async {
    setState(() => _isBackupBusy = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final OskSchoolDatabaseBackupRestoreResult? result = await action();
      if (!mounted || result == null) return;
      setState(() => _lastBackupChecksum = result.checksumSha256);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Zweryfikowano SHA-256 i odtworzono bazę ${result.schoolName}: '
            '${result.studentsCount} kursantów, ${result.vouchersCount} kodów, '
            '${result.protocolsCount} protokołów.',
          ),
        ),
      );
    } on OskSchoolBackupValidationException catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Błąd odtwarzania bazy OSK: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isBackupBusy = false);
      }
    }
  }
}

class _OskAdminMarketingStatsStrip extends StatelessWidget {
  final String schoolCode;
  final String schoolName;
  final OskSchoolReferralService referralService;
  final VoidCallback onConfigurePressed;

  const _OskAdminMarketingStatsStrip({
    required this.schoolCode,
    required this.schoolName,
    required this.referralService,
    required this.onConfigurePressed,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    return ListenableBuilder(
      listenable: referralService,
      builder: (BuildContext context, Widget? _) {
        final OskSchoolMarketingStats stats =
            referralService.statsForSchool(schoolCode);
        return Container(
          key: const Key('osk_admin_marketing_stats_card'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.border),
            boxShadow: isLight ? AppColors.lightCardShadows : null,
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.warningSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.star_rounded,
                      color: colors.warning,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Opinie 5★ Google Maps ($schoolName)',
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      Text(
                        '${stats.reviewClicksCount} kliknięć w wizytówkę',
                        key: const Key('osk_admin_review_clicks_count'),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.group_add_rounded,
                      color: colors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Wygenerowane polecenia szkoły',
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      Text(
                        '${stats.referralsGeneratedCount} zaproszeń kursantów',
                        key: const Key('osk_admin_referrals_count'),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              OutlinedButton.icon(
                key: const Key('osk_admin_configure_marketing_button'),
                onPressed: onConfigurePressed,
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('Link Google Maps i bonus'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OskAdminNeedsSetupBanner extends StatelessWidget {
  final String? email;
  final VoidCallback onConfigurePressed;

  const _OskAdminNeedsSetupBanner({
    this.email,
    required this.onConfigurePressed,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Container(
      key: const Key('osk_admin_needs_setup_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.domain_add_rounded,
                    color: colors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Konto gotowe do konfiguracji szkoły OSK',
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email != null && email!.isNotEmpty
                            ? 'Zalogowano jako $email. Nie znaleziono jeszcze przypisanego ośrodka w kolekcji członków — skonfiguruj dane swojego OSK.'
                            : 'Nie znaleziono jeszcze przypisanego ośrodka OSK — uzupełnij dane szkoły, aby rozpocząć pracę.',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            key: const Key('osk_admin_configure_school_button'),
            onPressed: onConfigurePressed,
            icon: const Icon(Icons.settings_suggest_rounded, size: 18),
            label: const Text('Skonfiguruj swoją szkołę OSK'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 44),
            ),
          ),
        ],
      ),
    );
  }
}

class _OskAdminDemoSessionBanner extends StatelessWidget {
  final VoidCallback onSwitchToProductionPressed;

  const _OskAdminDemoSessionBanner({
    required this.onSwitchToProductionPressed,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final Color accentColor =
        isLight ? const Color(0xFFB45309) : colors.warning;

    return Container(
      key: const Key('osk_admin_demo_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.warning.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: accentColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'TRYB PODGLĄDU TESTOWEGO',
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dane kursantów, kody dostępu oraz dokumenty Starostwa w tej sesji mają charakter testowy.',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            key: const Key('osk_admin_switch_to_production_button'),
            onPressed: onSwitchToProductionPressed,
            icon: const Icon(Icons.rocket_launch_rounded, size: 18),
            label: const Text('Przejdź na czystą bazę mojej szkoły'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 44),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchToProductionDialog extends StatefulWidget {
  final String initialName;
  final String initialNip;
  final String initialRegistry;
  final Future<void> Function({
    required String schoolName,
    required String nip,
    required String registryNumber,
  }) onConfirm;

  const _SwitchToProductionDialog({
    required this.initialName,
    required this.initialNip,
    required this.initialRegistry,
    required this.onConfirm,
  });

  @override
  State<_SwitchToProductionDialog> createState() =>
      _SwitchToProductionDialogState();
}

class _SwitchToProductionDialogState extends State<_SwitchToProductionDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _nipController;
  late final TextEditingController _registryController;
  String? _errorText;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _nipController = TextEditingController(text: widget.initialNip);
    _registryController = TextEditingController(text: widget.initialRegistry);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nipController.dispose();
    _registryController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final String schoolName = _nameController.text.trim();
    final String nip = _nipController.text.trim();
    final String registryNumber = _registryController.text.trim();
    if (schoolName.length < 3) {
      setState(() {
        _errorText = 'Podaj pełną nazwę szkoły jazdy (min. 3 znaki).';
      });
      return;
    }
    if (nip.length < 10) {
      setState(() {
        _errorText = 'Podaj poprawny NIP (min. 10 cyfr).';
      });
      return;
    }
    if (registryNumber.length < 4) {
      setState(() {
        _errorText = 'Podaj numer rejestru OSK (min. 4 znaki).';
      });
      return;
    }
    setState(() => _isSubmitting = true);
    await widget.onConfirm(
      schoolName: schoolName,
      nip: nip,
      registryNumber: registryNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return AlertDialog(
      key: const Key('osk_admin_switch_production_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      title: Text(
        'Przejdź na czystą bazę mojej szkoły',
        style: AppTypography.titleLarge.copyWith(
          color: colors.textPrimary,
        ),
      ),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Zapisze dane Twojej szkoły jazdy i uruchomi czystą produkcyjną bazę OSK gotową na prawdziwych kursantów.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('osk_admin_prod_school_name_field'),
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Nazwa szkoły jazdy (OSK)',
                hintText: 'np. OSK Alfa Kraków',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('osk_admin_prod_nip_field'),
              controller: _nipController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'NIP',
                hintText: 'np. 1234567890',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('osk_admin_prod_registry_field'),
              controller: _registryController,
              decoration: InputDecoration(
                labelText: 'Numer rejestru OSK',
                hintText: 'np. 00511234K',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _errorText!,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton.icon(
          key: const Key('osk_admin_confirm_switch_production_button'),
          onPressed: _isSubmitting ? null : _submit,
          icon: const Icon(Icons.verified_rounded, size: 18),
          label: const Text('Uruchom czystą bazę szkoły'),
        ),
      ],
    );
  }
}
