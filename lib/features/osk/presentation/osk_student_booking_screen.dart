import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';

/// Ekran rezerwacji 2-godzinnych jazd praktycznych w samochodzie szkoleniowym OSK,
/// połączony z automatyczną bramką zaliczenia teorii („Przepustka do Auta”).
class OskStudentBookingScreen extends ConsumerStatefulWidget {
  final OskDrivingScheduleBookingService? bookingService;
  final OskCourseRepository? courseRepository;
  final String? schoolId;
  final String? studentUid;
  final OskStudentBookingGateway? bookingGateway;
  final OskSchoolPinVerifier? pinVerifier;

  const OskStudentBookingScreen({
    super.key,
    this.bookingService,
    this.courseRepository,
    this.schoolId,
    this.studentUid,
    this.bookingGateway,
    this.pinVerifier,
  });

  @override
  ConsumerState<OskStudentBookingScreen> createState() =>
      _OskStudentBookingScreenState();
}

class _OskStudentBookingScreenState
    extends ConsumerState<OskStudentBookingScreen> {
  late final OskDrivingScheduleBookingService _bookingService;
  late final OskCourseRepository _courseRepository;

  OskDrivingInstructorVehicle? _selectedInstructor;
  OskDrivingLessonGoal _selectedGoal = OskDrivingLessonGoal.yardAndFirstCity;
  int _weekOffset = 0;
  int _selectedMobileDayIndex = 0;
  bool _isBookingActionInProgress = false;

  @override
  void initState() {
    super.initState();
    _bookingService =
        widget.bookingService ?? OskDrivingScheduleBookingService.instance;
    _courseRepository = widget.courseRepository ?? OskCourseRepository.instance;
    _syncSelectedInstructor();

    _bookingService.addListener(_onStateChanged);
    _courseRepository.progressNotifier.addListener(_onStateChanged);

    if (!_bookingService.isInitialized) {
      _bookingService.ensureInitialized();
    }
    if (!_courseRepository.isInitialized) {
      _courseRepository.ensureInitialized();
    }

    final String effectiveSchoolId = _bookingService.resolveActiveSchoolId(
      overrideSchoolId: widget.schoolId,
    );
    if (effectiveSchoolId.isNotEmpty &&
        (widget.bookingGateway != null || FirebaseBootstrap.isAvailable)) {
      _bookingService.bindSchoolContext(
        schoolId: effectiveSchoolId,
        studentUid: widget.studentUid,
        gateway: widget.bookingGateway,
        pinVerifier: widget.pinVerifier,
      );
    }
  }

  @override
  void dispose() {
    _bookingService.removeListener(_onStateChanged);
    _courseRepository.progressNotifier.removeListener(_onStateChanged);
    super.dispose();
  }

  void _syncSelectedInstructor() {
    final List<OskDrivingInstructorVehicle> list = _bookingService.instructors;
    if (list.isEmpty) {
      _selectedInstructor = null;
      return;
    }
    if (_selectedInstructor == null ||
        !list.any(
          (OskDrivingInstructorVehicle i) => i.id == _selectedInstructor!.id,
        )) {
      _selectedInstructor = list.first;
    }
  }

  void _onStateChanged() {
    if (mounted) {
      setState(() {
        _syncSelectedInstructor();
      });
    }
  }

  Future<void> _handleSlotTap(OskScheduleSlot slot) async {
    if (_isBookingActionInProgress) return;

    final OskBookingEligibilityStatus eligibility =
        _bookingService.evaluateEligibility();

    if (!eligibility.isEligible) {
      _showFeedbackSnackBar(
        eligibility.lockMessage,
        isError: true,
      );
      return;
    }

    if (slot.availability == OskScheduleSlotAvailability.bookedByStudent &&
        slot.booking != null) {
      await _handleCancelBooking(slot.booking!);
      return;
    }

    if (slot.availability != OskScheduleSlotAvailability.available) {
      return;
    }

    final OskDrivingInstructorVehicle? instructor = _selectedInstructor;
    if (instructor == null) {
      return;
    }

    setState(() => _isBookingActionInProgress = true);
    try {
      final OskBookingActionResult result = await _bookingService.bookSlot(
        instructor: instructor,
        date: slot.date,
        window: slot.window,
        goal: _selectedGoal,
        slotId: slot.slotId,
      );

      if (!mounted) return;
      _showFeedbackSnackBar(
        result.messagePl,
        isError: !result.success,
      );
    } finally {
      if (mounted) {
        setState(() => _isBookingActionInProgress = false);
      }
    }
  }

  Future<void> _handleCancelBooking(OskDrivingBookingRecord booking) async {
    if (_isBookingActionInProgress) return;
    setState(() => _isBookingActionInProgress = true);
    try {
      final OskBookingActionResult result =
          await _bookingService.cancelBooking(booking.id);
      if (!mounted) return;
      _showFeedbackSnackBar(
        result.messagePl,
        isError: !result.success,
      );
    } finally {
      if (mounted) {
        setState(() => _isBookingActionInProgress = false);
      }
    }
  }

  Future<void> _showInstructorOverrideDialog() async {
    final TextEditingController pinController = TextEditingController();
    final TextEditingController noteController = TextEditingController(
      text: 'Indywidualna zgoda kierownika OSK',
    );
    String? errorText;
    bool isVerifying = false;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              title: const Text('Wyjątek instruktora OSK'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Podaj kod PIN instruktora, aby ręcznie odblokować '
                    'rezerwację jazd praktycznych przed zdaniem egzaminu wewnętrznego.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('osk_override_pin_field'),
                    controller: pinController,
                    enabled: !isVerifying,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    decoration: InputDecoration(
                      labelText: 'PIN instruktora (4 cyfry)',
                      counterText: '',
                      errorText: errorText,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    enabled: !isVerifying,
                    decoration: const InputDecoration(
                      labelText: 'Powód / adnotacja w karcie',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: isVerifying
                      ? null
                      : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Anuluj'),
                ),
                FilledButton(
                  key: const Key('osk_override_confirm_btn'),
                  onPressed: isVerifying
                      ? null
                      : () async {
                          setDialogState(() {
                            isVerifying = true;
                            errorText = null;
                          });
                          final OskSchoolPinVerificationResult verification =
                              await _bookingService
                                  .verifyAndUnlockInstructorOverride(
                            pin: pinController.text.trim(),
                            schoolId: widget.schoolId,
                            note: noteController.text.trim(),
                            pinVerifier: widget.pinVerifier,
                          );
                          if (!dialogContext.mounted) return;
                          if (verification.isValid) {
                            Navigator.of(dialogContext).pop(true);
                            return;
                          }
                          setDialogState(() {
                            isVerifying = false;
                            errorText = verification.errorMessagePl ??
                                'Nieprawidłowy PIN instruktora';
                          });
                        },
                  child: isVerifying
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Odblokuj jazdy'),
                ),
              ],
            );
          },
        );
      },
    );

    pinController.dispose();
    noteController.dispose();

    if (confirmed == true && mounted) {
      _showFeedbackSnackBar(
        'Odblokowano rezerwację jazd wyjątkiem instruktora OSK.',
      );
    }
  }

  void _showFeedbackSnackBar(String message, {bool isError = false}) {
    final AppColorExtension colors = context.appColors;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colors.error : colors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024.0;
    final OskBookingEligibilityStatus eligibility =
        _bookingService.evaluateEligibility();
    final OskDrivingHoursQuota quota = _bookingService.computeHoursQuota();
    final List<DateTime> weekDays = _bookingService.getWeekDays(_weekOffset);
    final List<OskDrivingBookingRecord> upcomingBookings =
        _bookingService.getUpcomingBookings();

    return FocusTraversalGroup(
      child: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.bracketLeft):
              _ChangeWeekIntent(-1),
          SingleActivator(LogicalKeyboardKey.bracketRight):
              _ChangeWeekIntent(1),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _ChangeWeekIntent: CallbackAction<_ChangeWeekIntent>(
              onInvoke: (_ChangeWeekIntent intent) {
                setState(() {
                  _weekOffset = (_weekOffset + intent.delta).clamp(0, 8);
                });
                return null;
              },
            ),
          },
          child: Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(
              title: const Text('Rezerwacja Jazd Praktycznych OSK'),
              backgroundColor: colors.card,
              foregroundColor: colors.textPrimary,
              elevation: 0,
              actions: <Widget>[
                if (!eligibility.isEligible)
                  TextButton.icon(
                    key: const Key('osk_instructor_override_btn'),
                    onPressed: _showInstructorOverrideDialog,
                    icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                    label: const Text('Wyjątek instruktora'),
                  ),
                const SizedBox(width: 8),
              ],
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 28 : 16,
                  vertical: 20,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1360),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _buildGateBanner(
                          colors: colors,
                          eligibility: eligibility,
                          reduceMotion: reduceMotion,
                        ),
                        const SizedBox(height: 16),
                        _buildHoursQuotaCard(
                          colors: colors,
                          quota: quota,
                          reduceMotion: reduceMotion,
                        ),
                        const SizedBox(height: 16),
                        if (isDesktop)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                flex: 4,
                                child: Column(
                                  children: <Widget>[
                                    _buildInstructorSelector(colors),
                                    const SizedBox(height: 16),
                                    _buildGoalSelector(colors),
                                    const SizedBox(height: 16),
                                    _buildUpcomingBookingsCard(
                                      colors: colors,
                                      bookings: upcomingBookings,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 7,
                                child: _buildWeeklyCalendarCard(
                                  colors: colors,
                                  eligibility: eligibility,
                                  weekDays: weekDays,
                                  isDesktop: true,
                                ),
                              ),
                            ],
                          )
                        else ...<Widget>[
                          _buildInstructorSelector(colors),
                          const SizedBox(height: 16),
                          _buildGoalSelector(colors),
                          const SizedBox(height: 16),
                          _buildWeeklyCalendarCard(
                            colors: colors,
                            eligibility: eligibility,
                            weekDays: weekDays,
                            isDesktop: false,
                          ),
                          const SizedBox(height: 16),
                          _buildUpcomingBookingsCard(
                            colors: colors,
                            bookings: upcomingBookings,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGateBanner({
    required AppColorExtension colors,
    required OskBookingEligibilityStatus eligibility,
    required bool reduceMotion,
  }) {
    final bool unlocked = eligibility.isEligible;
    final Color borderColor = unlocked ? colors.success : colors.warning;
    final Color surfaceColor =
        unlocked ? colors.successSurface : colors.warningSurface;

    return Semantics(
      container: true,
      label: eligibility.statusBadgeLabel,
      child: AnimatedContainer(
        key: const Key('osk_booking_gate_banner'),
        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor.withValues(alpha: 0.45), width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: borderColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                unlocked ? Icons.directions_car_filled : Icons.lock_outline,
                color: borderColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    eligibility.statusBadgeLabel,
                    style: AppTypography.titleSmall.copyWith(
                      color: unlocked ? colors.success : colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    unlocked
                        ? 'Masz aktywną Przepustkę do Auta. Wybierz instruktora, cel jazdy i kliknij wolny 2-godzinny blok w kalendarzu, aby zapisać się jednym kliknięciem.'
                        : eligibility.lockMessage,
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  if (!unlocked) ...<Widget>[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: <Widget>[
                        FilledButton.icon(
                          key: const Key('osk_booking_go_to_theory_btn'),
                          onPressed: () {
                            final GoRouter? router =
                                GoRouter.maybeOf(context);
                            if (router != null) {
                              router.go('/osk/course');
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                          icon: const Icon(Icons.school_outlined, size: 18),
                          label: const Text('Wróć do kursu i Egzaminu Wewnętrznego'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHoursQuotaCard({
    required AppColorExtension colors,
    required OskDrivingHoursQuota quota,
    required bool reduceMotion,
  }) {
    final double total = quota.totalCourseHours <= 0 ? 30.0 : quota.totalCourseHours;
    final double completedRatio = (quota.completedHours / total).clamp(0.0, 1.0);
    final double scheduledRatio = (quota.scheduledHours / total).clamp(0.0, 1.0);

    return Container(
      key: const Key('osk_booking_hours_quota_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.schedule_outlined, color: colors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Pula Godzin Kursu Praktycznego',
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            quota.summaryLine,
            key: const Key('osk_booking_hours_summary_text'),
            style: AppTypography.bodyLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 12,
              color: colors.surfaceElevated,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double width = constraints.maxWidth;
                  final double completedWidth = width * completedRatio;
                  final double scheduledWidth =
                      (width * scheduledRatio).clamp(0.0, width - completedWidth);
                  return Row(
                    children: <Widget>[
                      AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        width: completedWidth,
                        height: 12,
                        color: colors.success,
                      ),
                      AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        width: scheduledWidth,
                        height: 12,
                        color: colors.primary,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructorSelector(AppColorExtension colors) {
    final List<OskDrivingInstructorVehicle> instructors =
        _bookingService.instructors;

    return Container(
      key: const Key('osk_booking_instructor_selector'),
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
            '1. Wybierz instruktora i samochód OSK',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 12),
          if (_bookingService.isLoadingRemote && instructors.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (instructors.isEmpty)
            Container(
              key: const Key('osk_booking_no_instructors_empty'),
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.directions_car_outlined,
                        color: colors.textSecondary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Brak instruktorów i pojazdów w grafiku szkoły',
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Szkoła jazdy OSK nie dodała jeszcze instruktorów ani pojazdów szkoleniowych. '
                    'Gdy pojawią się w Panelu OSK, zobaczysz ich tutaj automatycznie.',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            ...instructors.map(
              (OskDrivingInstructorVehicle instructor) {
                final bool selected =
                    instructor.id == _selectedInstructor?.id;
                final String subtitle = instructor.metaSummary;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    key: Key('osk_instructor_${instructor.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      setState(() {
                        _selectedInstructor = instructor;
                      });
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? colors.primary.withValues(alpha: 0.12)
                            : colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? colors.primary : colors.border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.directions_car_outlined,
                            color:
                                selected ? colors.primary : colors.textSecondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  instructor.displayLabel,
                                  style: AppTypography.titleSmall.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                                if (subtitle.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (selected)
                            Icon(Icons.check_circle, color: colors.primary),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildGoalSelector(AppColorExtension colors) {
    return Container(
      key: const Key('osk_booking_goal_selector'),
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
            '2. Wybierz cel jazdy (2h blok)',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: OskDrivingLessonGoal.values.map(
              (OskDrivingLessonGoal goal) {
                final bool selected = goal == _selectedGoal;
                return ChoiceChip(
                  key: Key('osk_goal_${goal.id}'),
                  label: Text(goal.titlePl),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedGoal = goal;
                    });
                  },
                );
              },
            ).toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCalendarCard({
    required AppColorExtension colors,
    required OskBookingEligibilityStatus eligibility,
    required List<DateTime> weekDays,
    required bool isDesktop,
  }) {
    final DateTime firstDay = weekDays.first;
    final DateTime lastDay = weekDays.last;
    final String rangeLabel =
        '${_formatShortDate(firstDay)} – ${_formatShortDate(lastDay)}';
    final OskDrivingInstructorVehicle? instructor = _selectedInstructor;
    final int totalWeekSlots = instructor == null
        ? 0
        : weekDays.fold<int>(
            0,
            (int sum, DateTime day) =>
                sum +
                _bookingService
                    .getDaySlots(instructorId: instructor.id, date: day)
                    .length,
          );

    return Container(
      key: const Key('osk_booking_weekly_calendar'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      eligibility.isEligible
                          ? '3. Kalendarz tygodniowy — kliknij wolny termin'
                          : '3. Kalendarz tygodniowy (Tryb podglądu — zablokowany)',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      instructor == null
                          ? rangeLabel
                          : '${instructor.displayLabel} • $rangeLabel',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('osk_week_prev_btn'),
                tooltip: 'Poprzedni tydzień',
                onPressed: _weekOffset > 0
                    ? () => setState(() => _weekOffset--)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              TextButton(
                onPressed: _weekOffset != 0
                    ? () => setState(() => _weekOffset = 0)
                    : null,
                child: const Text('Dziś'),
              ),
              IconButton(
                key: const Key('osk_week_next_btn'),
                tooltip: 'Następny tydzień',
                onPressed: _weekOffset < 8
                    ? () => setState(() => _weekOffset++)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (instructor == null)
            _buildEmptyScheduleState(
              colors: colors,
              title: 'Brak wybranego instruktora',
              subtitle:
                  'Po dodaniu instruktorów przez szkołę OSK zobaczysz w tym miejscu dostępne bloki jazd.',
            )
          else if (totalWeekSlots == 0)
            _buildEmptyScheduleState(
              colors: colors,
              title: 'Brak wystawionych terminów w tym tygodniu',
              subtitle:
                  'Szkoła jazdy OSK nie opublikowała jeszcze wolnych bloków 2h dla ${instructor.instructorName} w tym zakresie dat.',
            )
          else if (isDesktop)
            _buildDesktopWeekGrid(
              colors: colors,
              instructor: instructor,
              weekDays: weekDays,
              isEligible: eligibility.isEligible,
            )
          else
            _buildMobileDayPickerAndSlots(
              colors: colors,
              instructor: instructor,
              weekDays: weekDays,
              isEligible: eligibility.isEligible,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyScheduleState({
    required AppColorExtension colors,
    required String title,
    required String subtitle,
  }) {
    return Container(
      key: const Key('osk_booking_no_slots_empty'),
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.event_busy_outlined,
            size: 36,
            color: colors.textSecondary,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopWeekGrid({
    required AppColorExtension colors,
    required OskDrivingInstructorVehicle instructor,
    required List<DateTime> weekDays,
    required bool isEligible,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List<Widget>.generate(weekDays.length, (int dayIndex) {
        final DateTime day = weekDays[dayIndex];
        final List<OskScheduleSlot> slots = _bookingService.getDaySlots(
          instructorId: instructor.id,
          date: day,
        );
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: dayIndex < 6 ? 8 : 0),
            child: Column(
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        _weekdayShortPl(day.weekday),
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      Text(
                        _formatShortDate(day),
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (slots.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Brak',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  )
                else
                  ...slots.map(
                    (OskScheduleSlot slot) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildSlotTile(
                        colors: colors,
                        slot: slot,
                        dayIndex: dayIndex,
                        isEligible: isEligible,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildMobileDayPickerAndSlots({
    required AppColorExtension colors,
    required OskDrivingInstructorVehicle instructor,
    required List<DateTime> weekDays,
    required bool isEligible,
  }) {
    final int safeIndex = _selectedMobileDayIndex.clamp(0, weekDays.length - 1);
    final DateTime selectedDay = weekDays[safeIndex];
    final List<OskScheduleSlot> slots = _bookingService.getDaySlots(
      instructorId: instructor.id,
      date: selectedDay,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List<Widget>.generate(weekDays.length, (int idx) {
              final DateTime day = weekDays[idx];
              final bool selected = idx == safeIndex;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${_weekdayShortPl(day.weekday)} ${_formatShortDate(day)}'),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedMobileDayIndex = idx;
                    });
                  },
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),
        if (slots.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Brak wystawionych bloków jazd w tym dniu.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          )
        else
          ...slots.map(
            (OskScheduleSlot slot) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildSlotTile(
                colors: colors,
                slot: slot,
                dayIndex: safeIndex,
                isEligible: isEligible,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSlotTile({
    required AppColorExtension colors,
    required OskScheduleSlot slot,
    required int dayIndex,
    required bool isEligible,
  }) {
    final bool isAvailable =
        slot.availability == OskScheduleSlotAvailability.available;
    final bool isBookedByMe =
        slot.availability == OskScheduleSlotAvailability.bookedByStudent;
    final bool isOccupied =
        slot.availability == OskScheduleSlotAvailability.occupiedByOther;
    final bool isPast = slot.availability == OskScheduleSlotAvailability.past;

    Color bgColor = colors.surfaceElevated;
    Color borderColor = colors.border;
    Color textColor = colors.textSecondary;
    String statusLabel = 'Zajęty';
    IconData? icon;

    if (isBookedByMe) {
      bgColor = colors.successSurface;
      borderColor = colors.success;
      textColor = colors.success;
      statusLabel = 'Twoja jazda';
      icon = Icons.check_circle_outline;
    } else if (isAvailable) {
      if (isEligible) {
        bgColor = colors.primary.withValues(alpha: 0.12);
        borderColor = colors.primary;
        textColor = colors.primary;
        statusLabel = 'Wolny • Rezerwuj';
        icon = Icons.add_circle_outline;
      } else {
        bgColor = colors.surfaceElevated;
        borderColor = colors.border;
        textColor = colors.textSecondary;
        statusLabel = 'Podgląd 🔒';
        icon = Icons.lock_outline;
      }
    } else if (isPast) {
      statusLabel = 'Miniony';
    } else if (isOccupied) {
      statusLabel = 'Zajęty';
    }

    return Semantics(
      button: isAvailable || isBookedByMe,
      enabled: isEligible && (isAvailable || isBookedByMe),
      label: '${slot.window.label} $statusLabel',
      child: InkWell(
        key: Key('osk_slot_${dayIndex}_${slot.window.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: (isAvailable || isBookedByMe) ? () => _handleSlotTap(slot) : null,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                slot.window.label,
                textAlign: TextAlign.center,
                style: AppTypography.labelMedium.copyWith(
                  color: isPast ? colors.textSecondary : colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 13, color: textColor),
                    const SizedBox(width: 3),
                  ],
                  Flexible(
                    child: Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: textColor,
                      ),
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

  Widget _buildUpcomingBookingsCard({
    required AppColorExtension colors,
    required List<OskDrivingBookingRecord> bookings,
  }) {
    final DateTime now = _bookingService.now;

    return Container(
      key: const Key('osk_booking_upcoming_list'),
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
            'Twoje zaplanowane jazdy (${bookings.length})',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 10),
          if (bookings.isEmpty)
            Text(
              'Nie masz jeszcze zaplanowanych jazd. Wybierz wolny 2-godzinny blok w kalendarzu.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            ...bookings.map((OskDrivingBookingRecord booking) {
              final bool canCancel = booking.canCancelAt(now);
              return Container(
                key: Key('osk_booking_item_${booking.id}'),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.event_available, color: colors.success, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${_formatShortDate(booking.date)} • ${booking.window.label} (2 h)',
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.instructorDisplayLabel,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Cel: ${booking.goal.titlePl}',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        if (!canCancel)
                          Expanded(
                            child: Text(
                              'Odwołanie możliwe min. 24h przed jazdą',
                              style: AppTypography.labelSmall.copyWith(
                                color: colors.warning,
                              ),
                            ),
                          ),
                        OutlinedButton.icon(
                          key: Key('osk_cancel_booking_${booking.id}'),
                          onPressed: canCancel
                              ? () => _handleCancelBooking(booking)
                              : null,
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: const Text('Odwołaj jazdę'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  String _weekdayShortPl(int weekday) {
    return switch (weekday) {
      DateTime.monday => 'Pn',
      DateTime.tuesday => 'Wt',
      DateTime.wednesday => 'Śr',
      DateTime.thursday => 'Cz',
      DateTime.friday => 'Pt',
      DateTime.saturday => 'Sb',
      DateTime.sunday => 'Nd',
      _ => '',
    };
  }

  String _formatShortDate(DateTime date) {
    final String d = date.day.toString().padLeft(2, '0');
    final String m = date.month.toString().padLeft(2, '0');
    return '$d.$m';
  }
}

class _ChangeWeekIntent extends Intent {
  final int delta;
  const _ChangeWeekIntent(this.delta);
}
