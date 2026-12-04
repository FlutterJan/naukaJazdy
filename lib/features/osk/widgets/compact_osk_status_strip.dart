import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_homework_practice_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_announcements_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_assigned_homework_card.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_announcement_banner.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_header_banner.dart';

/// Inteligentny, rozwijany pasek statusu OSK na górze ekranu głównego.
///
/// Łączy w jednej kompaktowej linii branding partnerskiej szkoły jazdy,
/// licznik nieprzeczytanych komunikatów oraz aktywnych zadań domowych
/// od instruktora. Po kliknięciu `Rozwiń` renderuje pełne widżety
/// [OskSchoolHeaderBanner], [OskSchoolAnnouncementBanner] i [OskAssignedHomeworkCard].
class CompactOskStatusStrip extends StatefulWidget {
  final OskSchoolBrandingModel? brandingOverride;
  final String? partnerCodeOverride;
  final int? remainingProDaysOverride;
  final int? carProgressPercentOverride;
  final OskSchoolAnnouncementsService? announcementsService;
  final OskInstructorAssignmentsService? assignmentsService;
  final OskInstructorAssignment? assignmentOverride;
  final String? studentIdOverride;
  final String? groupNameOverride;
  final bool initiallyExpanded;
  final VoidCallback? onProgressTap;
  final VoidCallback? onProtocolTap;
  final ValueChanged<OskSchoolAnnouncement>? onAcknowledgeAnnouncement;
  final ValueChanged<OskSchoolAnnouncement>? onAnnouncementActionTap;
  final ValueChanged<OskInstructorAssignment>? onSolveHomeworkTap;
  final EdgeInsetsGeometry margin;
  final DateTime? nowOverride;

  const CompactOskStatusStrip({
    super.key,
    this.brandingOverride,
    this.partnerCodeOverride,
    this.remainingProDaysOverride,
    this.carProgressPercentOverride,
    this.announcementsService,
    this.assignmentsService,
    this.assignmentOverride,
    this.studentIdOverride,
    this.groupNameOverride,
    this.initiallyExpanded = false,
    this.onProgressTap,
    this.onProtocolTap,
    this.onAcknowledgeAnnouncement,
    this.onAnnouncementActionTap,
    this.onSolveHomeworkTap,
    this.margin = EdgeInsets.zero,
    this.nowOverride,
  });

  @override
  State<CompactOskStatusStrip> createState() => _CompactOskStatusStripState();
}

class _CompactOskStatusStripState extends State<CompactOskStatusStrip>
    with SingleTickerProviderStateMixin {
  late bool _isExpanded;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _pulseAnimation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _syncPulseAnimation({
    required bool isUrgent,
    required bool reduceMotion,
  }) {
    if (isUrgent && !reduceMotion) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else if (_pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 1.0;
    }
  }

  String _resolveStudentId(OskStudentCourseProgress progress) {
    final String? override = widget.studentIdOverride?.trim();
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

  void _ensureCloudBindings({
    required OskSchoolAnnouncementsService announcementsService,
    required OskInstructorAssignmentsService assignmentsService,
    required String studentId,
  }) {
    if (!FirebaseBootstrap.isAvailable) return;
    final String? voucherSchoolId =
        OskVoucherService.instance.activeVoucher?.payload.schoolId.trim();
    final String? sessionSchoolId =
        OskCloudAuthService.instance.currentSession.schoolCode?.trim();
    final String schoolId = (voucherSchoolId != null && voucherSchoolId.isNotEmpty)
        ? voucherSchoolId
        : (sessionSchoolId ?? '');
    if (schoolId.isEmpty) return;

    final String? uid = FirebaseBootstrap.authOrNull?.currentUser?.uid.trim();
    final String effectiveStudentId =
        (uid != null && uid.isNotEmpty) ? uid : studentId;

    if (widget.announcementsService == null) {
      announcementsService.bindSchool(
        schoolId: schoolId,
        userUid: effectiveStudentId,
        isStaff: false,
      );
    }
    if (widget.assignmentsService == null && effectiveStudentId != 'local_student') {
      assignmentsService.bindStudentAssignments(
        schoolId: schoolId,
        studentId: effectiveStudentId,
      );
    }
  }

  OskSchoolBrandingModel? _resolveBranding(
    OskStudentCourseProgress progress,
    OskActiveVoucherRecord? activeVoucher,
  ) {
    if (widget.brandingOverride != null) {
      return widget.brandingOverride;
    }

    final String? effectiveCode =
        (widget.partnerCodeOverride?.trim().isNotEmpty ?? false)
            ? widget.partnerCodeOverride!.trim()
            : (activeVoucher?.payload.normalizedCode.trim().isNotEmpty ?? false)
                ? activeVoucher!.payload.normalizedCode.trim()
                : (progress.oskAccessCode.trim().isNotEmpty
                    ? progress.oskAccessCode.trim()
                    : null);

    final String? effectiveSchoolName =
        progress.oskSchoolName.trim().isNotEmpty
            ? progress.oskSchoolName.trim()
            : activeVoucher?.payload.schoolName;

    if (effectiveCode == null &&
        (effectiveSchoolName == null || effectiveSchoolName.isEmpty)) {
      return null;
    }

    return OskSchoolBrandingRegistry.instance.resolveBranding(
      schoolId: activeVoucher?.payload.schoolId,
      schoolName: effectiveSchoolName,
      accessCode: effectiveCode,
      voucherBranding: activeVoucher?.payload.schoolBranding,
    );
  }

  String _resolveDisplaySchoolName(
    OskSchoolBrandingModel? branding,
    OskStudentCourseProgress progress,
    List<OskSchoolAnnouncement> unreadAnnouncements,
  ) {
    if (branding != null && branding.schoolName.trim().isNotEmpty) {
      return branding.schoolName.trim();
    }
    for (final OskSchoolAnnouncement announcement in unreadAnnouncements) {
      if (announcement.schoolName.trim().isNotEmpty) {
        return announcement.schoolName.trim();
      }
    }
    if (progress.oskSchoolName.trim().isNotEmpty) {
      return progress.oskSchoolName.trim();
    }
    return 'Szkoła Jazdy OSK';
  }

  static String _formatHomeworkCount(int count) {
    final int mod100 = count % 100;
    final int mod10 = count % 10;
    if (count == 1) return '1 zadanie';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$count zadania';
    }
    return '$count zadań';
  }

  static String _formatAnnouncementCount(int count) {
    final int mod100 = count % 100;
    final int mod10 = count % 10;
    if (count == 1) return '1 komunikat';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$count komunikaty';
    }
    return '$count komunikatów';
  }

  static bool _containsUrgentKeyword(String text) {
    final String lower = text.toLowerCase();
    return lower.contains('piln') ||
        lower.contains('alarm') ||
        lower.contains('obowiązk') ||
        lower.contains('natychmiast');
  }

  bool _isUrgentHomework(OskInstructorAssignment assignment, DateTime now) {
    if (assignment.isCompleted) return false;
    return assignment.dueAt.difference(now) <= const Duration(hours: 48);
  }

  bool _isAlarmAnnouncement(
    OskSchoolAnnouncement announcement,
    DateTime now,
  ) {
    if (announcement.type == OskAnnouncementType.firstAid) {
      return true;
    }
    if (announcement.eventDate != null &&
        announcement.eventDate!.difference(now) <= const Duration(hours: 48)) {
      return true;
    }
    return _containsUrgentKeyword(announcement.title) ||
        _containsUrgentKeyword(announcement.body);
  }

  void _toggleExpanded() {
    HapticService.selectionClick();
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  void _startHomework(
    BuildContext context,
    OskInstructorAssignment assignment,
    OskInstructorAssignmentsService resolvedService,
  ) {
    HapticService.lightImpact();
    if (widget.onSolveHomeworkTap != null) {
      widget.onSolveHomeworkTap!(assignment);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OskHomeworkPracticeScreen(
          assignment: assignment,
          assignmentsService: resolvedService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final OskSchoolAnnouncementsService resolvedAnnouncementsService =
        widget.announcementsService ?? OskSchoolAnnouncementsService.instance;
    final OskInstructorAssignmentsService resolvedAssignmentsService =
        widget.assignmentsService ?? OskInstructorAssignmentsService.instance;

    final Listenable mergedListenable = Listenable.merge(<Listenable>[
      OskCourseRepository.instance.progressNotifier,
      OskVoucherService.instance,
      OskSchoolBrandingRegistry.instance,
      resolvedAnnouncementsService,
      resolvedAssignmentsService,
    ]);

    return ListenableBuilder(
      listenable: mergedListenable,
      builder: (BuildContext context, Widget? _) {
        final OskStudentCourseProgress progress =
            OskCourseRepository.instance.progress;
        final OskActiveVoucherRecord? activeVoucher =
            OskVoucherService.instance.activeVoucher;
        final OskSchoolBrandingModel? branding =
            _resolveBranding(progress, activeVoucher);

        final String resolvedStudentId = _resolveStudentId(progress);
        _ensureCloudBindings(
          announcementsService: resolvedAnnouncementsService,
          assignmentsService: resolvedAssignmentsService,
          studentId: resolvedStudentId,
        );
        final List<OskSchoolAnnouncement> unreadAnnouncements =
            resolvedAnnouncementsService.unreadForStudent(
          studentId: resolvedStudentId,
          groupName: widget.groupNameOverride,
        );

        final OskInstructorAssignment? visibleAssignment =
            widget.assignmentOverride ??
                resolvedAssignmentsService.getVisibleAssignmentForStudent(
                  studentId: widget.studentIdOverride,
                );

        final List<OskInstructorAssignment> activeHomeworks =
            widget.assignmentOverride != null
                ? (widget.assignmentOverride!.isCompleted
                    ? const <OskInstructorAssignment>[]
                    : <OskInstructorAssignment>[widget.assignmentOverride!])
                : (widget.studentIdOverride != null
                        ? resolvedAssignmentsService.getAssignmentsForStudent(
                            widget.studentIdOverride!,
                          )
                        : resolvedAssignmentsService.assignments)
                    .where((OskInstructorAssignment a) => !a.isCompleted)
                    .toList(growable: false);

        if (branding == null &&
            unreadAnnouncements.isEmpty &&
            visibleAssignment == null) {
          _syncPulseAnimation(isUrgent: false, reduceMotion: true);
          return const SizedBox.shrink();
        }

        final DateTime now = widget.nowOverride ?? DateTime.now();
        final bool hasAlarmAnnouncement = unreadAnnouncements.any(
          (OskSchoolAnnouncement a) => _isAlarmAnnouncement(a, now),
        );
        final bool hasUrgentHomework = activeHomeworks.any(
          (OskInstructorAssignment a) => _isUrgentHomework(a, now),
        );
        final bool isUrgent = hasAlarmAnnouncement || hasUrgentHomework;

        final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
        _syncPulseAnimation(isUrgent: isUrgent, reduceMotion: reduceMotion);

        final AppColorExtension colors = context.appColors;
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final Duration animDuration =
            reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

        final OskInstructorAssignment? quickStartAssignment =
            activeHomeworks.isNotEmpty
                ? activeHomeworks.first
                : (visibleAssignment != null && !visibleAssignment.isCompleted
                    ? visibleAssignment
                    : null);

        final Color schoolAccent = branding?.accentColor ?? colors.primary;
        final Color urgentAccent =
            hasAlarmAnnouncement ? colors.error : colors.warning;
        final Color activeAccent = isUrgent ? urgentAccent : schoolAccent;

        final int carProgressPercent = widget.carProgressPercentOverride ??
            OskSchoolHeaderBanner.computeCarProgressPercent(progress);

        final String badgeText = _buildBadgeText(
          homeworkCount: activeHomeworks.length,
          announcementCount: unreadAnnouncements.length,
          visibleAssignment: visibleAssignment,
          carProgressPercent: carProgressPercent,
        );

        final String displaySchoolName = _resolveDisplaySchoolName(
          branding,
          progress,
          unreadAnnouncements,
        );

        final Color stripBackground = isUrgent
            ? Color.alphaBlend(
                urgentAccent.withValues(alpha: isDark ? 0.14 : 0.07),
                colors.card,
              )
            : colors.card;

        return Padding(
          padding: widget.margin,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                container: true,
                label:
                    'Pasek statusu szkoły $displaySchoolName. $badgeText.${isUrgent ? ' Pilne powiadomienie.' : ''}',
                child: AnimatedContainer(
                  key: const Key('compact_osk_status_strip'),
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: stripBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isUrgent
                          ? urgentAccent.withValues(alpha: 0.6)
                          : (branding != null
                              ? schoolAccent.withValues(alpha: 0.35)
                              : colors.border),
                      width: isUrgent ? 1.5 : 1.0,
                    ),
                    boxShadow: isDark ? null : AppColors.lightCardShadows,
                  ),
                  child: LayoutBuilder(
                    builder: (
                      BuildContext context,
                      BoxConstraints constraints,
                    ) {
                      final bool isCompactWidth = constraints.maxWidth < 460;

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: <Widget>[
                            _CompactSchoolCrest(
                              branding: branding,
                              fallbackColor: activeAccent,
                              isUrgent: isUrgent,
                              urgentColor: urgentAccent,
                              pulseAnimation: _pulseAnimation,
                              reduceMotion: reduceMotion,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: _toggleExpanded,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: <Widget>[
                                      Flexible(
                                        child: Text(
                                          displaySchoolName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              AppTypography.titleSmall.copyWith(
                                            color: colors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: isCompactWidth ? 132 : 240,
                                        ),
                                        child: _CompactCountBadge(
                                          text: badgeText,
                                          accentColor: activeAccent,
                                          isUrgent: isUrgent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (quickStartAssignment != null) ...<Widget>[
                              const SizedBox(width: 8),
                              _CompactQuickStartButton(
                                compactOnlyIcon: isCompactWidth,
                                accentColor:
                                    isUrgent ? urgentAccent : colors.primary,
                                assignmentTitle: quickStartAssignment.title,
                                onTap: () => _startHomework(
                                  context,
                                  quickStartAssignment,
                                  resolvedAssignmentsService,
                                ),
                              ),
                            ],
                            const SizedBox(width: 6),
                            _ExpandCollapseButton(
                              isExpanded: _isExpanded,
                              compactLabel: !isCompactWidth ||
                                  quickStartAssignment == null,
                              accentColor: colors.textSecondary,
                              onTap: _toggleExpanded,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (reduceMotion)
                _buildExpandedContent(
                  branding: branding,
                  resolvedAnnouncementsService: resolvedAnnouncementsService,
                  resolvedAssignmentsService: resolvedAssignmentsService,
                  resolvedStudentId: resolvedStudentId,
                  hasUnreadAnnouncements: unreadAnnouncements.isNotEmpty,
                )
              else
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _buildExpandedContent(
                    branding: branding,
                    resolvedAnnouncementsService: resolvedAnnouncementsService,
                    resolvedAssignmentsService: resolvedAssignmentsService,
                    resolvedStudentId: resolvedStudentId,
                    hasUnreadAnnouncements: unreadAnnouncements.isNotEmpty,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildExpandedContent({
    required OskSchoolBrandingModel? branding,
    required OskSchoolAnnouncementsService resolvedAnnouncementsService,
    required OskInstructorAssignmentsService resolvedAssignmentsService,
    required String resolvedStudentId,
    required bool hasUnreadAnnouncements,
  }) {
    if (!_isExpanded) {
      return const SizedBox.shrink();
    }
    return Padding(
      key: const Key('compact_osk_expanded_content'),
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (branding != null)
            OskSchoolHeaderBanner(
              brandingOverride: widget.brandingOverride,
              partnerCodeOverride: widget.partnerCodeOverride,
              remainingProDaysOverride: widget.remainingProDaysOverride,
              carProgressPercentOverride: widget.carProgressPercentOverride,
              onProgressTap: widget.onProgressTap,
              onProtocolTap: widget.onProtocolTap,
            ),
          OskSchoolAnnouncementBanner(
            service: resolvedAnnouncementsService,
            studentIdOverride: resolvedStudentId,
            groupNameOverride: widget.groupNameOverride,
            onAcknowledge: widget.onAcknowledgeAnnouncement,
            onActionTap: widget.onAnnouncementActionTap,
            margin: EdgeInsets.only(
              top: branding != null ? 10 : 0,
            ),
          ),
          OskAssignedHomeworkCard(
            service: resolvedAssignmentsService,
            assignmentOverride: widget.assignmentOverride,
            studentId: widget.studentIdOverride,
            onSolveTap: widget.onSolveHomeworkTap,
            margin: EdgeInsets.only(
              top: (branding != null || hasUnreadAnnouncements) ? 10 : 0,
            ),
          ),
        ],
      ),
    );
  }

  String _buildBadgeText({
    required int homeworkCount,
    required int announcementCount,
    required OskInstructorAssignment? visibleAssignment,
    required int carProgressPercent,
  }) {
    if (homeworkCount > 0 && announcementCount > 0) {
      return '${_formatHomeworkCount(homeworkCount)} • '
          '${_formatAnnouncementCount(announcementCount)}';
    }
    if (homeworkCount > 0) {
      return _formatHomeworkCount(homeworkCount);
    }
    if (announcementCount > 0) {
      return _formatAnnouncementCount(announcementCount);
    }
    if (visibleAssignment != null && visibleAssignment.isCompleted) {
      return 'Zadanie ukończone (${visibleAssignment.scorePercent}%)';
    }
    return 'PRO • $carProgressPercent%';
  }
}

class _CompactSchoolCrest extends StatelessWidget {
  final OskSchoolBrandingModel? branding;
  final Color fallbackColor;
  final bool isUrgent;
  final Color urgentColor;
  final Animation<double> pulseAnimation;
  final bool reduceMotion;

  const _CompactSchoolCrest({
    required this.branding,
    required this.fallbackColor,
    required this.isUrgent,
    required this.urgentColor,
    required this.pulseAnimation,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = branding?.accentColor ?? fallbackColor;
    final String? logoUrl = branding?.logoUrl?.trim();
    final String initials = branding?.effectiveInitials ?? 'OSK';

    Widget buildFallback() => Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                accent,
                accent.withValues(alpha: 0.78),
              ],
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            initials,
            style: AppTypography.labelSmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 10.5,
            ),
          ),
        );

    final Widget crest = (logoUrl != null && logoUrl.isNotEmpty)
        ? ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.network(
              logoUrl,
              width: 30,
              height: 30,
              fit: BoxFit.cover,
              errorBuilder: (BuildContext _, Object __, StackTrace? ___) =>
                  buildFallback(),
            ),
          )
        : buildFallback();

    if (!isUrgent) return crest;

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        crest,
        Positioned(
          top: -3,
          right: -3,
          child: _UrgentPulseDot(
            key: const Key('compact_osk_urgent_pulse'),
            color: urgentColor,
            pulseAnimation: pulseAnimation,
            reduceMotion: reduceMotion,
          ),
        ),
      ],
    );
  }
}

class _UrgentPulseDot extends StatelessWidget {
  final Color color;
  final Animation<double> pulseAnimation;
  final bool reduceMotion;

  const _UrgentPulseDot({
    super.key,
    required this.color,
    required this.pulseAnimation,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    Widget buildDot(double opacity) => Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: opacity),
            border: Border.all(color: colors.card, width: 1.5),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: color.withValues(alpha: opacity * 0.65),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
        );

    if (reduceMotion) {
      return buildDot(1.0);
    }

    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (BuildContext context, Widget? _) {
        return buildDot(pulseAnimation.value);
      },
    );
  }
}

class _CompactCountBadge extends StatelessWidget {
  final String text;
  final Color accentColor;
  final bool isUrgent;

  const _CompactCountBadge({
    required this.text,
    required this.accentColor,
    required this.isUrgent,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const Key('compact_osk_status_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accentColor.withValues(
          alpha: isUrgent ? (isDark ? 0.24 : 0.14) : 0.10,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accentColor.withValues(alpha: isUrgent ? 0.55 : 0.28),
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.labelSmall.copyWith(
          color: isUrgent ? accentColor : colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CompactQuickStartButton extends StatelessWidget {
  final bool compactOnlyIcon;
  final Color accentColor;
  final String assignmentTitle;
  final VoidCallback onTap;

  const _CompactQuickStartButton({
    required this.compactOnlyIcon,
    required this.accentColor,
    required this.assignmentTitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Rozpocznij zadanie: $assignmentTitle',
      child: Semantics(
        button: true,
        label: 'Rozpocznij zadanie: $assignmentTitle',
        child: Material(
          color: accentColor,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            key: const Key('compact_osk_quick_start_homework_btn'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compactOnlyIcon ? 8 : 10,
                vertical: 6,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.play_arrow_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  if (!compactOnlyIcon) ...<Widget>[
                    const SizedBox(width: 4),
                    Text(
                      'Rozpocznij',
                      style: AppTypography.labelSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandCollapseButton extends StatelessWidget {
  final bool isExpanded;
  final bool compactLabel;
  final Color accentColor;
  final VoidCallback onTap;

  const _ExpandCollapseButton({
    required this.isExpanded,
    required this.compactLabel,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final String label = isExpanded ? 'Zwiń' : 'Rozwiń';

    return Tooltip(
      message: isExpanded
          ? 'Zwiń szczegóły szkoły jazdy OSK'
          : 'Rozwiń szczegóły szkoły jazdy OSK',
      child: Semantics(
        button: true,
        expanded: isExpanded,
        label: label,
        child: Material(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            key: const Key('compact_osk_expand_toggle_btn'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (compactLabel) ...<Widget>[
                    Text(
                      label,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                  ],
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: accentColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
