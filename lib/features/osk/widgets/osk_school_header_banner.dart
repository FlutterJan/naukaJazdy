import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Wariant prezentacji banera Co-Brandingu OSK.
enum OskSchoolHeaderBannerVariant {
  /// Pełna karta partnerska na górze `DashboardScreen` i `OskCourseRoadmapScreen`.
  full,

  /// Kompaktowa karta partnerska w lewym `DesktopSidebar`.
  sidebar,
}

/// Elegancka karta partnerska White-Label / Co-Brandingu Szkoły Jazdy (OSK).
///
/// Wyświetla się automatycznie, gdy kursant ma aktywny kod szkoły jazdy
/// (z vouchera OSK, profilu kursu lub `overridePartnerCode`).
class OskSchoolHeaderBanner extends StatelessWidget {
  final OskSchoolHeaderBannerVariant variant;
  final OskSchoolBrandingModel? brandingOverride;
  final String? partnerCodeOverride;
  final int? remainingProDaysOverride;
  final int? carProgressPercentOverride;
  final VoidCallback? onProgressTap;
  final VoidCallback? onProtocolTap;
  final VoidCallback? onEditCodeTap;

  const OskSchoolHeaderBanner({
    super.key,
    this.variant = OskSchoolHeaderBannerVariant.full,
    this.brandingOverride,
    this.partnerCodeOverride,
    this.remainingProDaysOverride,
    this.carProgressPercentOverride,
    this.onProgressTap,
    this.onProtocolTap,
    this.onEditCodeTap,
  });

  const OskSchoolHeaderBanner.sidebar({
    super.key,
    this.brandingOverride,
    this.partnerCodeOverride,
    this.remainingProDaysOverride,
    this.carProgressPercentOverride,
    this.onProgressTap,
    this.onProtocolTap,
    this.onEditCodeTap,
  }) : variant = OskSchoolHeaderBannerVariant.sidebar;

  static int computeCarProgressPercent(OskStudentCourseProgress progress) {
    int passedModules = 0;
    for (int m = 1; m <= OskCourseCurriculumModel.totalModulesCount; m++) {
      final int bestScore = progress.moduleQuizBestScores[m] ?? 0;
      if (bestScore >= OskCourseCurriculumModel.defaultPassingQuizPercent) {
        passedModules++;
      }
    }
    final double moduleFraction =
        (passedModules / OskCourseCurriculumModel.totalModulesCount)
            .clamp(0.0, 1.0);
    final double timeFraction = (progress.totalActiveStudySeconds /
            (OskCourseCurriculumModel.requiredTotalLegalMinutes * 60))
        .clamp(0.0, 1.0);
    final double examBonus = progress.hasPassedInternalExam ? 0.15 : 0.0;
    final double combined =
        (moduleFraction * 0.55 + timeFraction * 0.30 + examBonus)
            .clamp(0.0, 1.0);
    return (combined * 100).round().clamp(0, 100);
  }

  @override
  Widget build(BuildContext context) {
    final Listenable mergedListenable = Listenable.merge(<Listenable>[
      OskCourseRepository.instance.progressNotifier,
      OskVoucherService.instance,
      OskSchoolBrandingRegistry.instance,
    ]);

    return ListenableBuilder(
      listenable: mergedListenable,
      builder: (BuildContext context, Widget? _) {
        final OskStudentCourseProgress progress =
            OskCourseRepository.instance.progress;
        final OskActiveVoucherRecord? activeVoucher =
            OskVoucherService.instance.activeVoucher;

        final String? effectiveCode = (partnerCodeOverride?.trim().isNotEmpty ??
                false)
            ? partnerCodeOverride!.trim()
            : (activeVoucher?.payload.normalizedCode.trim().isNotEmpty ?? false)
                ? activeVoucher!.payload.normalizedCode.trim()
                : (progress.oskAccessCode.trim().isNotEmpty
                    ? progress.oskAccessCode.trim()
                    : null);

        final String? effectiveSchoolName =
            progress.oskSchoolName.trim().isNotEmpty
                ? progress.oskSchoolName.trim()
                : activeVoucher?.payload.schoolName;

        final String? remoteSchoolId = activeVoucher?.payload.schoolId;
        if (brandingOverride == null &&
            remoteSchoolId != null &&
            remoteSchoolId.trim().isNotEmpty) {
          OskSchoolBrandingRegistry.instance.ensurePublicBrandingFetched(
            remoteSchoolId,
          );
        }

        final OskSchoolBrandingModel? branding = brandingOverride ??
            ((effectiveCode != null ||
                    (effectiveSchoolName != null &&
                        effectiveSchoolName.isNotEmpty))
                ? OskSchoolBrandingRegistry.instance.resolveBranding(
                    schoolId: activeVoucher?.payload.schoolId,
                    schoolName: effectiveSchoolName,
                    accessCode: effectiveCode,
                    voucherBranding: activeVoucher?.payload.schoolBranding,
                  )
                : null);

        if (branding == null) {
          return const SizedBox.shrink();
        }

        final int remainingDays = remainingProDaysOverride ??
            (activeVoucher != null
                ? math.max(
                    0,
                    activeVoucher.proExpiresAt.difference(DateTime.now()).inDays,
                  )
                : 90);

        final int carProgressPercent =
            carProgressPercentOverride ?? computeCarProgressPercent(progress);

        final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
        final Duration animDuration =
            reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

        if (variant == OskSchoolHeaderBannerVariant.sidebar) {
          return _SidebarSchoolBannerCard(
            branding: branding,
            remainingDays: remainingDays,
            carProgressPercent: carProgressPercent,
            animDuration: animDuration,
            onContactTap: () => _showContactDialog(context, branding),
            onProgressTap: () => _handleProgressTap(context),
            onProtocolTap: () => _handleProtocolTap(context),
            onEditCodeTap: onEditCodeTap,
          );
        }

        return _FullSchoolBannerCard(
          branding: branding,
          remainingDays: remainingDays,
          carProgressPercent: carProgressPercent,
          activeCode: effectiveCode,
          animDuration: animDuration,
          onContactTap: () => _showContactDialog(context, branding),
          onProgressTap: () => _handleProgressTap(context),
          onProtocolTap: () => _handleProtocolTap(context),
        );
      },
    );
  }

  void _handleProgressTap(BuildContext context) {
    if (onProgressTap != null) {
      onProgressTap!();
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    router?.go('/osk/course');
  }

  void _handleProtocolTap(BuildContext context) {
    if (onProtocolTap != null) {
      onProtocolTap!();
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    router?.push('/osk/protocol');
  }

  Future<void> _showContactDialog(
    BuildContext context,
    OskSchoolBrandingModel branding,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) =>
          OskSchoolContactDialog(branding: branding),
    );
  }
}

class _FullSchoolBannerCard extends StatelessWidget {
  final OskSchoolBrandingModel branding;
  final int remainingDays;
  final int carProgressPercent;
  final String? activeCode;
  final Duration animDuration;
  final VoidCallback onContactTap;
  final VoidCallback onProgressTap;
  final VoidCallback onProtocolTap;

  const _FullSchoolBannerCard({
    required this.branding,
    required this.remainingDays,
    required this.carProgressPercent,
    required this.activeCode,
    required this.animDuration,
    required this.onContactTap,
    required this.onProgressTap,
    required this.onProtocolTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color accent = branding.accentColor;

    return AnimatedContainer(
      key: const Key('osk_school_header_banner'),
      duration: animDuration,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: 0.35),
          width: 1.5,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accent.withValues(alpha: 0.08),
            colors.card,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SchoolCrestAvatar(
                branding: branding,
                size: 48,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            branding.schoolName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (branding.city.trim().isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                branding.city,
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        if (branding.oskRegistryNumber.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceElevated,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: colors.border),
                            ),
                            child: Text(
                              'Nr ew. OSK: ${branding.oskRegistryNumber}',
                              style: AppTypography.labelSmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.successSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colors.success.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: colors.success,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Aktywny Pakiet Kursanta PRO (ważny jeszcze $remainingDays dni)',
                              style: AppTypography.labelSmall.copyWith(
                                color: colors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _BannerActionChip(
                buttonKey: const Key('osk_banner_contact_btn'),
                label: '📞 Kontakt z biurem / instruktorem OSK',
                accentColor: accent,
                onTap: onContactTap,
              ),
              _BannerActionChip(
                buttonKey: const Key('osk_banner_progress_btn'),
                label: '🚗 Twój postęp do wejścia do auta: $carProgressPercent%',
                accentColor: colors.primary,
                onTap: onProgressTap,
              ),
              _BannerActionChip(
                buttonKey: const Key('osk_banner_protocol_btn'),
                label: '📄 Pokaż Przepustkę do Auta / Protokół',
                accentColor: colors.secondary,
                onTap: onProtocolTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SidebarSchoolBannerCard extends StatelessWidget {
  final OskSchoolBrandingModel branding;
  final int remainingDays;
  final int carProgressPercent;
  final Duration animDuration;
  final VoidCallback onContactTap;
  final VoidCallback onProgressTap;
  final VoidCallback onProtocolTap;
  final VoidCallback? onEditCodeTap;

  const _SidebarSchoolBannerCard({
    required this.branding,
    required this.remainingDays,
    required this.carProgressPercent,
    required this.animDuration,
    required this.onContactTap,
    required this.onProgressTap,
    required this.onProtocolTap,
    this.onEditCodeTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color accent = branding.accentColor;

    return AnimatedContainer(
      key: const Key('osk_sidebar_branding_banner'),
      duration: animDuration,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accent.withValues(alpha: 0.30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SchoolCrestAvatar(branding: branding, size: 32),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      branding.schoolName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      <String>[
                        branding.city,
                        if (branding.oskRegistryNumber.isNotEmpty)
                          'OSK ${branding.oskRegistryNumber}',
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onEditCodeTap != null)
                IconButton(
                  key: const Key('osk_sidebar_edit_code_btn'),
                  tooltip: 'Zmień kod szkoły jazdy',
                  onPressed: onEditCodeTap,
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: colors.textSecondary,
                  ),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Aktywny Pakiet Kursanta PRO (ważny jeszcze $remainingDays dni)',
            style: AppTypography.labelSmall.copyWith(
              color: colors.success,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _SidebarMiniAction(
                  buttonKey: const Key('osk_sidebar_contact_btn'),
                  label: '📞 Kontakt OSK',
                  onTap: onContactTap,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _SidebarMiniAction(
                  buttonKey: const Key('osk_sidebar_protocol_btn'),
                  label: '📄 Protokół ($carProgressPercent%)',
                  onTap: onProtocolTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SidebarMiniAction extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final VoidCallback onTap;

  const _SidebarMiniAction({
    required this.buttonKey,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerActionChip extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  const _BannerActionChip({
    required this.buttonKey,
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.28),
            ),
          ),
          child: Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _SchoolCrestAvatar extends StatelessWidget {
  final OskSchoolBrandingModel branding;
  final double size;

  const _SchoolCrestAvatar({
    required this.branding,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = branding.accentColor;
    final String? logoUrl = branding.logoUrl?.trim();

    Widget fallbackCrest() => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                accent,
                accent.withValues(alpha: 0.78),
              ],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: accent.withValues(alpha: 0.24),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            branding.effectiveInitials,
            style: AppTypography.titleMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: size * 0.36,
            ),
          ),
        );

    if (logoUrl != null && logoUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: Image.network(
          logoUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (BuildContext _, Object __, StackTrace? ___) =>
              fallbackCrest(),
        ),
      );
    }

    return fallbackCrest();
  }
}

/// Okno kontaktowe partnerskiej Szkoły Jazdy (OSK).
class OskSchoolContactDialog extends StatelessWidget {
  final OskSchoolBrandingModel branding;

  const OskSchoolContactDialog({
    super.key,
    required this.branding,
  });

  Future<void> _launchUri(BuildContext context, Uri uri) async {
    try {
      final bool launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się otworzyć aplikacji zewnętrznej.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się uruchomić akcji kontaktowej.'),
          ),
        );
      }
    }
  }

  Future<void> _copyValue(BuildContext context, String label, String val) async {
    await Clipboard.setData(ClipboardData(text: val));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Skopiowano $label: $val')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return AlertDialog(
      key: const Key('osk_school_contact_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          _SchoolCrestAvatar(branding: branding, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  branding.schoolName,
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (branding.oskRegistryNumber.isNotEmpty)
                  Text(
                    'Nr w rejestrze OSK: ${branding.oskRegistryNumber}',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (branding.leadInstructorName.isNotEmpty)
                _ContactInfoRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Instruktor / Kierownik OSK',
                  value: branding.leadInstructorName,
                ),
              if (branding.address.isNotEmpty || branding.city.isNotEmpty)
                _ContactInfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Adres ośrodka',
                  value: branding.address.isNotEmpty
                      ? branding.address
                      : branding.city,
                ),
              if (branding.phoneNumber.isNotEmpty)
                _ContactInfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Telefon do biura / instruktora',
                  value: branding.phoneNumber,
                  onCopy: () =>
                      _copyValue(context, 'numer telefonu', branding.phoneNumber),
                ),
              if (branding.email.isNotEmpty)
                _ContactInfoRow(
                  icon: Icons.email_outlined,
                  label: 'E-mail OSK',
                  value: branding.email,
                  onCopy: () => _copyValue(context, 'e-mail', branding.email),
                ),
              if (branding.websiteUrl.isNotEmpty)
                _ContactInfoRow(
                  icon: Icons.language_rounded,
                  label: 'Strona WWW',
                  value: branding.websiteUrl,
                ),
              if (!branding.hasContactDetails)
                Text(
                  'Szkoła jazdy nie uzupełniła jeszcze danych kontaktowych.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (branding.phoneNumber.isNotEmpty)
          FilledButton.icon(
            onPressed: () => _launchUri(
              context,
              Uri(
                scheme: 'tel',
                path: branding.phoneNumber.replaceAll(RegExp(r'\s+'), ''),
              ),
            ),
            icon: const Icon(Icons.call_rounded, size: 16),
            label: const Text('Zadzwoń'),
          ),
        if (branding.email.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => _launchUri(
              context,
              Uri(scheme: 'mailto', path: branding.email),
            ),
            icon: const Icon(Icons.mail_outline_rounded, size: 16),
            label: const Text('Napisz e-mail'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Zamknij'),
        ),
      ],
    );
  }
}

class _ContactInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onCopy;

  const _ContactInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Text(
                  value,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Kopiuj',
              onPressed: onCopy,
              icon: Icon(
                Icons.copy_rounded,
                size: 16,
                color: colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

/// Dialog konfiguracji własnego brandingu dowolnej szkoły jazdy (Panel OSK)
/// z możliwością wygenerowania kodu vouchera zawierającego branding.
class OskSchoolBrandingEditorDialog extends StatefulWidget {
  final OskSchoolBrandingModel? initialBranding;

  const OskSchoolBrandingEditorDialog({
    super.key,
    this.initialBranding,
  });

  static Future<OskSchoolBrandingModel?> show(
    BuildContext context, {
    OskSchoolBrandingModel? initialBranding,
  }) {
    return showDialog<OskSchoolBrandingModel>(
      context: context,
      builder: (BuildContext _) => OskSchoolBrandingEditorDialog(
        initialBranding: initialBranding,
      ),
    );
  }

  @override
  State<OskSchoolBrandingEditorDialog> createState() =>
      _OskSchoolBrandingEditorDialogState();
}

class _OskSchoolBrandingEditorDialogState
    extends State<OskSchoolBrandingEditorDialog> {
  static const List<int> _paletteHex = <int>[
    0xFF2563EB,
    0xFF0EA5E9,
    0xFF10B981,
    0xFF8B5CF6,
    0xFFF59E0B,
    0xFFEF4444,
  ];

  late final TextEditingController _schoolIdCtrl;
  late final TextEditingController _schoolNameCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _registryCtrl;
  late final TextEditingController _instructorCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _initialsCtrl;
  late final TextEditingController _googleMapsReviewCtrl;
  late final TextEditingController _referralBonusCtrl;
  late int _selectedAccentHex;
  String? _generatedVoucherCode;

  @override
  void initState() {
    super.initState();
    final OskSchoolBrandingModel base = widget.initialBranding ??
        const OskSchoolBrandingModel(
          schoolId: '',
          schoolName: '',
          city: '',
        );
    _schoolIdCtrl = TextEditingController(text: base.schoolId);
    _schoolNameCtrl = TextEditingController(text: base.schoolName);
    _cityCtrl = TextEditingController(text: base.city);
    _registryCtrl = TextEditingController(text: base.oskRegistryNumber);
    _instructorCtrl = TextEditingController(text: base.leadInstructorName);
    _phoneCtrl = TextEditingController(text: base.phoneNumber);
    _emailCtrl = TextEditingController(text: base.email);
    _addressCtrl = TextEditingController(text: base.address);
    _websiteCtrl = TextEditingController(text: base.websiteUrl);
    _initialsCtrl = TextEditingController(text: base.logoInitials);
    _googleMapsReviewCtrl =
        TextEditingController(text: base.googleMapsReviewUrl);
    _referralBonusCtrl = TextEditingController(text: base.referralBonusText);
    _selectedAccentHex = base.accentColorHex;
  }

  @override
  void dispose() {
    _schoolIdCtrl.dispose();
    _schoolNameCtrl.dispose();
    _cityCtrl.dispose();
    _registryCtrl.dispose();
    _instructorCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _websiteCtrl.dispose();
    _initialsCtrl.dispose();
    _googleMapsReviewCtrl.dispose();
    _referralBonusCtrl.dispose();
    super.dispose();
  }

  OskSchoolBrandingModel _buildModel() {
    final String normalizedId = OskSchoolBrandingRegistry.normalizeSchoolId(
      _schoolIdCtrl.text.trim().isEmpty
          ? _schoolNameCtrl.text
          : _schoolIdCtrl.text,
    );
    return OskSchoolBrandingModel(
      schoolId: normalizedId.length < 2 ? 'OSKPL' : normalizedId,
      schoolName: _schoolNameCtrl.text.trim().isEmpty
          ? 'Szkoła Jazdy OSK'
          : _schoolNameCtrl.text.trim(),
      city: _cityCtrl.text.trim().isEmpty ? 'Polska' : _cityCtrl.text.trim(),
      oskRegistryNumber: _registryCtrl.text.trim(),
      leadInstructorName: _instructorCtrl.text.trim(),
      phoneNumber: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      websiteUrl: _websiteCtrl.text.trim(),
      logoInitials: _initialsCtrl.text.trim(),
      accentColorHex: _selectedAccentHex,
      googleMapsReviewUrl: _googleMapsReviewCtrl.text.trim(),
      referralBonusText: _referralBonusCtrl.text.trim(),
    );
  }

  Future<void> _generateVoucher() async {
    final OskSchoolBrandingModel model = _buildModel();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await OskSchoolBrandingRegistry.instance.saveCustomBranding(
      model,
      prefs: prefs,
    );
    final String code = OskVoucherService.generateBrandedVoucherCode(
      branding: model,
      category: LicenseCategory.b,
      durationDays: 90,
    );
    if (!mounted) return;
    setState(() => _generatedVoucherCode = code);
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wygenerowano i skopiowano voucher z brandingiem OSK.'),
        ),
      );
    }
  }

  Future<void> _saveAndClose() async {
    final OskSchoolBrandingModel model = _buildModel();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await OskSchoolBrandingRegistry.instance.saveCustomBranding(
      model,
      prefs: prefs,
    );
    if (mounted) {
      Navigator.of(context).pop(model);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return AlertDialog(
      key: const Key('osk_branding_editor_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Konfiguracja Co-Brandingu OSK (White-Label)',
        style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _schoolIdCtrl,
                decoration: const InputDecoration(
                  labelText: 'Identyfikator szkoły w kodach (np. AUTOSTART)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _schoolNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Pełna nazwa OSK',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cityCtrl,
                      decoration: const InputDecoration(labelText: 'Miasto'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _registryCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nr rejestru OSK',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _instructorCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Instruktor prowadzący',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _initialsCtrl,
                      decoration: const InputDecoration(labelText: 'Inicjały'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _phoneCtrl,
                      decoration: const InputDecoration(labelText: 'Telefon'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _emailCtrl,
                      decoration: const InputDecoration(labelText: 'E-mail'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _addressCtrl,
                decoration: const InputDecoration(labelText: 'Adres ośrodka'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _websiteCtrl,
                decoration: const InputDecoration(labelText: 'Strona WWW'),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('osk_branding_google_maps_url_field'),
                controller: _googleMapsReviewCtrl,
                decoration: const InputDecoration(
                  labelText: 'Link do wizytówki Google Maps (opinie 5★)',
                  hintText: 'https://g.page/r/.../review',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('osk_branding_referral_bonus_field'),
                controller: _referralBonusCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Bonus za polecenie znajomego',
                  hintText:
                      'Np. Poleć nasz OSK znajomemu – 1h jazdy przed WORD gratis!',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Kolor przewodni szkoły:',
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _paletteHex.map((int hex) {
                  final bool selected = _selectedAccentHex == hex;
                  return InkWell(
                    onTap: () => setState(() => _selectedAccentHex = hex),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(hex),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? colors.textPrimary
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              if (_generatedVoucherCode != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border),
                  ),
                  child: SelectableText(
                    _generatedVoucherCode!,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton.icon(
          key: const Key('osk_branding_generate_voucher_btn'),
          onPressed: _generateVoucher,
          icon: const Icon(Icons.qr_code_2_rounded, size: 16),
          label: const Text('Generuj voucher z brandingiem'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          key: const Key('osk_branding_save_btn'),
          onPressed: _saveAndClose,
          child: const Text('Zapisz branding'),
        ),
      ],
    );
  }
}
