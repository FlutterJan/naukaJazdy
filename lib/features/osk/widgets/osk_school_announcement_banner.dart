import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_announcements_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Widoczny baner nieprzeczytanych ogłoszeń z Biura OSK, wyświetlany pod
/// nagłówkiem Co-Brandingu szkoły na `DashboardScreen` oraz `OskCourseRoadmapScreen`.
class OskSchoolAnnouncementBanner extends StatelessWidget {
  final OskSchoolAnnouncementsService? service;
  final String? studentIdOverride;
  final String? groupNameOverride;
  final ValueChanged<OskSchoolAnnouncement>? onAcknowledge;
  final ValueChanged<OskSchoolAnnouncement>? onActionTap;
  final EdgeInsetsGeometry margin;

  const OskSchoolAnnouncementBanner({
    super.key,
    this.service,
    this.studentIdOverride,
    this.groupNameOverride,
    this.onAcknowledge,
    this.onActionTap,
    this.margin = EdgeInsets.zero,
  });

  String _resolveStudentId(OskStudentCourseProgress progress) {
    final String? override = studentIdOverride?.trim();
    if (override != null && override.isNotEmpty) return override;
    final String? authUid = FirebaseBootstrap.authOrNull?.currentUser?.uid.trim();
    if (authUid != null && authUid.isNotEmpty) {
      return authUid;
    }
    if (progress.pkkNumber.trim().isNotEmpty) {
      return progress.pkkNumber.trim();
    }
    if (progress.studentFullName.trim().isNotEmpty) {
      return progress.studentFullName.trim();
    }
    return 'local_student';
  }

  void _ensureCloudBinding(
    OskSchoolAnnouncementsService resolvedService,
    String studentId,
  ) {
    if (service != null || !FirebaseBootstrap.isAvailable) return;
    final String? voucherSchoolId =
        OskVoucherService.instance.activeVoucher?.payload.schoolId.trim();
    final String? sessionSchoolId =
        OskCloudAuthService.instance.currentSession.schoolCode?.trim();
    final String schoolId = (voucherSchoolId != null && voucherSchoolId.isNotEmpty)
        ? voucherSchoolId
        : (sessionSchoolId ?? '');
    if (schoolId.isEmpty) return;
    resolvedService.bindSchool(
      schoolId: schoolId,
      userUid: FirebaseBootstrap.authOrNull?.currentUser?.uid ?? studentId,
      isStaff: false,
    );
  }

  String _formatDateTime(DateTime date) {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String hour = date.hour.toString().padLeft(2, '0');
    final String minute = date.minute.toString().padLeft(2, '0');
    return '$day.$month.${date.year}, $hour:$minute';
  }

  Color _accentForType(
    AppColorExtension colors,
    OskAnnouncementType type,
  ) {
    return switch (type) {
      OskAnnouncementType.firstAid => colors.error,
      OskAnnouncementType.lectureSchedule => colors.primary,
      OskAnnouncementType.extraDrives => colors.success,
      OskAnnouncementType.organizational => colors.warning,
    };
  }

  Future<void> _handleActionTap(
    BuildContext context,
    OskSchoolAnnouncement announcement,
  ) async {
    if (onActionTap != null) {
      onActionTap!(announcement);
      return;
    }
    final String? rawUrl = announcement.actionUrl?.trim();
    if (rawUrl == null || rawUrl.isEmpty) return;

    final Uri? uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _handleAcknowledge(
    BuildContext context,
    OskSchoolAnnouncementsService resolvedService,
    OskSchoolAnnouncement announcement,
    String studentId,
  ) async {
    await resolvedService.acknowledgeAnnouncement(
      announcementId: announcement.id,
      studentId: studentId,
    );
    onAcknowledge?.call(announcement);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Potwierdzono zapoznanie się z komunikatem: ${announcement.title}',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final OskSchoolAnnouncementsService resolvedService =
        service ?? OskSchoolAnnouncementsService.instance;
    final Listenable mergedListenable = Listenable.merge(<Listenable>[
      resolvedService,
      OskCourseRepository.instance.progressNotifier,
    ]);

    return ListenableBuilder(
      listenable: mergedListenable,
      builder: (BuildContext context, Widget? _) {
        final OskStudentCourseProgress progress =
            OskCourseRepository.instance.progress;
        final String studentId = _resolveStudentId(progress);
        _ensureCloudBinding(resolvedService, studentId);
        final List<OskSchoolAnnouncement> unreadList =
            resolvedService.unreadForStudent(
          studentId: studentId,
          groupName: groupNameOverride,
        );

        if (unreadList.isEmpty) {
          return const SizedBox.shrink();
        }

        final OskSchoolAnnouncement announcement = unreadList.first;
        final int remainingCount = unreadList.length - 1;
        final AppColorExtension colors = context.appColors;
        final Color accent = _accentForType(colors, announcement.type);
        final Duration animDuration = MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200);

        return Padding(
          padding: margin,
          child: Semantics(
            container: true,
            label:
                'Ogłoszenie szkoły jazdy: ${announcement.title}. ${announcement.body}',
            child: AnimatedContainer(
              key: Key('osk_school_announcement_banner_${announcement.id}'),
              duration: animDuration,
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: accent.withValues(alpha: 0.45),
                  width: 1.5,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: accent.withValues(alpha: 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${announcement.type.emoji} ${announcement.type.shortLabel}',
                          style: AppTypography.labelMedium.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          announcement.targetAudienceLabel,
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (remainingCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '+$remainingCount kolejne',
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    announcement.title,
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    announcement.body,
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if (announcement.eventDate != null ||
                      announcement.schoolName.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: <Widget>[
                        if (announcement.eventDate != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.event_rounded,
                                size: 16,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Termin: ${_formatDateTime(announcement.eventDate!)}',
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.campaign_rounded,
                              size: 16,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              announcement.schoolName.isNotEmpty
                                  ? '${announcement.authorName} • ${announcement.schoolName}'
                                  : announcement.authorName,
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      FilledButton.icon(
                        key: const Key('osk_announcement_acknowledge_button'),
                        onPressed: () => _handleAcknowledge(
                          context,
                          resolvedService,
                          announcement,
                          studentId,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: const Text('Potwierdzam zapoznanie się'),
                      ),
                      if (announcement.hasActionLink)
                        OutlinedButton.icon(
                          key: const Key('osk_announcement_action_button'),
                          onPressed: () =>
                              _handleActionTap(context, announcement),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.primary,
                            side: BorderSide(color: colors.border),
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            announcement.actionUrl!.startsWith('tel:')
                                ? Icons.phone_rounded
                                : Icons.open_in_new_rounded,
                            size: 18,
                          ),
                          label: Text(announcement.effectiveActionLabel),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
