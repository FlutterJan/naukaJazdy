import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';

/// Tryb wyświetlania kalendarza instruktorów OSK.
enum OskScheduleCalendarMode {
  daily('Dzienny'),
  weekly('Tygodniowy');

  final String labelPl;

  const OskScheduleCalendarMode(this.labelPl);
}

/// Widok Grafiku Jazd Instruktorów i Elektronicznego Potwierdzenia Odbytej Jazdy
/// w Panelu Administracyjnym OSK (`/osk-admin`).
class OskInstructorScheduleView extends StatefulWidget {
  final OskAdminState adminState;
  final int Function({String? instructorId, DateTime? weekStart})
      onPublishWeeklyFreeSlots;
  final Future<void> Function({
    required String slotId,
    required int drivenKm,
    required int progressRating,
    required List<String> practicedSkillIds,
    required String instructorNote,
  }) onConfirmCompletedDrive;
  final VoidCallback? onOpenTrainingCard;

  const OskInstructorScheduleView({
    super.key,
    required this.adminState,
    required this.onPublishWeeklyFreeSlots,
    required this.onConfirmCompletedDrive,
    this.onOpenTrainingCard,
  });

  @override
  State<OskInstructorScheduleView> createState() =>
      _OskInstructorScheduleViewState();
}

class _OskInstructorScheduleViewState extends State<OskInstructorScheduleView> {
  OskScheduleCalendarMode _calendarMode = OskScheduleCalendarMode.daily;
  String? _selectedInstructorId;
  late DateTime _selectedDay;
  OskInstructorSlotStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  List<DateTime> _buildWeekDays() {
    final DateTime now = DateTime.now();
    final DateTime start = DateTime(now.year, now.month, now.day);
    return List<DateTime>.generate(
      5,
      (int idx) => start.add(Duration(days: idx)),
      growable: false,
    );
  }

  String _formatDateLabel(DateTime date) {
    const List<String> weekdays = <String>[
      'Pon',
      'Wt',
      'Śr',
      'Czw',
      'Pt',
      'Sob',
      'Nd',
    ];
    final String wd = weekdays[(date.weekday - 1).clamp(0, 6)];
    final String d = date.day.toString().padLeft(2, '0');
    final String m = date.month.toString().padLeft(2, '0');
    return '$wd $d.$m';
  }

  double _studentPracticalHours(String? studentId) {
    if (studentId == null) return 0.0;
    for (final OskAdminStudentRecord s in widget.adminState.visibleStudents) {
      if (s.id == studentId) {
        return s.practicalHoursCompleted;
      }
    }
    return 0.0;
  }

  String _formatHours(double hours) {
    if ((hours - hours.roundToDouble()).abs() < 0.05) {
      return hours.round().toString();
    }
    return hours.toStringAsFixed(1);
  }

  List<OskInstructorScheduleSlot> _filteredSlots() {
    return widget.adminState.visibleScheduleSlots
        .where((OskInstructorScheduleSlot s) {
      if (_selectedInstructorId != null &&
          s.instructorId != _selectedInstructorId) {
        return false;
      }
      if (_statusFilter != null && s.status != _statusFilter) {
        return false;
      }
      if (_calendarMode == OskScheduleCalendarMode.daily) {
        final bool sameDay = s.date.year == _selectedDay.year &&
            s.date.month == _selectedDay.month &&
            s.date.day == _selectedDay.day;
        if (!sameDay) {
          return false;
        }
      }
      return true;
    }).toList(growable: false);
  }

  void _handlePublishWeek() {
    final int created = widget.onPublishWeeklyFreeSlots(
      instructorId: _selectedInstructorId,
      weekStart: _selectedDay,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created > 0
              ? 'Wystawiono $created wolnych terminów jazd (bloki 2h) na ten tydzień.'
              : 'Wszystkie terminy na ten tydzień są już wystawione w grafiku.',
        ),
      ),
    );
  }

  Future<void> _openConfirmDriveDialog(OskInstructorScheduleSlot slot) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _ConfirmDriveDialog(
          slot: slot,
          onConfirmCompletedDrive: widget.onConfirmCompletedDrive,
        );
      },
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Zatwierdzono jazdę (${slot.window.durationHours}h) i dopisano do Elektronicznej Karty Zajęć.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final List<OskInstructorScheduleSlot> slots = _filteredSlots();
    final List<DateTime> weekDays = _buildWeekDays();

    final int totalBooked = widget.adminState.scheduleSlots
        .where(
          (OskInstructorScheduleSlot s) =>
              s.status == OskInstructorSlotStatus.booked,
        )
        .length;
    final int totalFree = widget.adminState.scheduleSlots
        .where(
          (OskInstructorScheduleSlot s) =>
              s.status == OskInstructorSlotStatus.free,
        )
        .length;
    final int totalCompleted = widget.adminState.scheduleSlots
        .where(
          (OskInstructorScheduleSlot s) =>
              s.status == OskInstructorSlotStatus.completed,
        )
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Pasek nagłówka i akcji
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Grafik Jazd & Instruktorzy Szkoły',
                        style: AppTypography.headlineSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Zarządzaj wolnymi blokami 2h, przeglądaj wskazówki AI przed jazdą i podpisuj odbyte godziny w Karcie Zajęć.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      if (widget.onOpenTrainingCard != null)
                        OutlinedButton.icon(
                          key: const Key('osk_schedule_open_training_card'),
                          onPressed: widget.onOpenTrainingCard,
                          icon: const Icon(
                            Icons.assignment_turned_in_outlined,
                            size: 18,
                          ),
                          label: const Text('Karta Przeprowadzonych Zajęć'),
                        ),
                      FilledButton.icon(
                        key: const Key('osk_schedule_publish_week_button'),
                        onPressed: _handlePublishWeek,
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        label: const Text(
                          '+ Wystaw wolne terminy jazd na ten tydzień',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _ScheduleSummaryBadge(
                    icon: CupertinoIcons.calendar_today,
                    label: 'Zarezerwowane: $totalBooked',
                    color: colors.primary,
                    surfaceColor: colors.primary.withValues(alpha: 0.12),
                  ),
                  _ScheduleSummaryBadge(
                    icon: CupertinoIcons.clock,
                    label: 'Wolne bloki 2h: $totalFree',
                    color: colors.secondary,
                    surfaceColor: colors.surfaceElevated,
                  ),
                  _ScheduleSummaryBadge(
                    icon: CupertinoIcons.checkmark_seal_fill,
                    label: 'Zatwierdzone w Karcie: $totalCompleted',
                    color: colors.success,
                    surfaceColor: colors.successSurface,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Filtry widoku: Dzienny/Tygodniowy + Instruktor + Status
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SegmentedButton<OskScheduleCalendarMode>(
                    segments: const <ButtonSegment<OskScheduleCalendarMode>>[
                      ButtonSegment<OskScheduleCalendarMode>(
                        value: OskScheduleCalendarMode.daily,
                        label: Text(
                          'Kalendarz Dzienny',
                          key: Key('osk_schedule_mode_day'),
                        ),
                        icon: Icon(Icons.view_day_outlined, size: 18),
                      ),
                      ButtonSegment<OskScheduleCalendarMode>(
                        value: OskScheduleCalendarMode.weekly,
                        label: Text(
                          'Kalendarz Tygodniowy',
                          key: Key('osk_schedule_mode_week'),
                        ),
                        icon: Icon(Icons.calendar_view_week_outlined, size: 18),
                      ),
                    ],
                    selected: <OskScheduleCalendarMode>{_calendarMode},
                    onSelectionChanged: (Set<OskScheduleCalendarMode> next) {
                      setState(() => _calendarMode = next.first);
                    },
                  ),
                  DropdownButtonHideUnderline(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.border),
                      ),
                      child: DropdownButton<String?>(
                        key: const Key('osk_schedule_instructor_filter'),
                        value: _selectedInstructorId,
                        hint: const Text('Wszyscy instruktorzy'),
                        items: <DropdownMenuItem<String?>>[
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Wszyscy instruktorzy'),
                          ),
                          ...OskDrivingScheduleBookingService.defaultInstructors
                              .map(
                            (OskDrivingInstructorVehicle inst) =>
                                DropdownMenuItem<String?>(
                              value: inst.id,
                              child: Text(inst.displayLabel),
                            ),
                          ),
                        ],
                        onChanged: (String? value) {
                          setState(() => _selectedInstructorId = value);
                        },
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    children: <Widget>[
                      ChoiceChip(
                        label: const Text('Wszystkie'),
                        selected: _statusFilter == null,
                        onSelected: (_) => setState(() => _statusFilter = null),
                      ),
                      ChoiceChip(
                        label: const Text('Zarezerwowane'),
                        selected: _statusFilter == OskInstructorSlotStatus.booked,
                        onSelected: (_) => setState(
                          () => _statusFilter = OskInstructorSlotStatus.booked,
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Wolne'),
                        selected: _statusFilter == OskInstructorSlotStatus.free,
                        onSelected: (_) => setState(
                          () => _statusFilter = OskInstructorSlotStatus.free,
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Zatwierdzone'),
                        selected:
                            _statusFilter == OskInstructorSlotStatus.completed,
                        onSelected: (_) => setState(
                          () =>
                              _statusFilter = OskInstructorSlotStatus.completed,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (_calendarMode == OskScheduleCalendarMode.daily) ...<Widget>[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: weekDays.map((DateTime day) {
                    final bool isSelected = day.year == _selectedDay.year &&
                        day.month == _selectedDay.month &&
                        day.day == _selectedDay.day;
                    return ChoiceChip(
                      key: Key(
                        'osk_schedule_day_${day.year}_${day.month}_${day.day}',
                      ),
                      label: Text(_formatDateLabel(day)),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _selectedDay = day),
                    );
                  }).toList(growable: false),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (slots.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: <Widget>[
                Icon(
                  Icons.event_available_rounded,
                  size: 40,
                  color: colors.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  'Brak zaplanowanych bloków dla wybranych filtrów.',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kliknij „+ Wystaw wolne terminy jazd na ten tydzień”, aby uzupełnić grafik instruktorów.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else if (_calendarMode == OskScheduleCalendarMode.daily)
          _buildSlotsList(slots, colors)
        else
          _buildWeeklyGroupedView(slots, weekDays, colors),
      ],
    );
  }

  Widget _buildWeeklyGroupedView(
    List<OskInstructorScheduleSlot> slots,
    List<DateTime> weekDays,
    AppColorExtension colors,
  ) {
    final Map<String, List<OskInstructorScheduleSlot>> byDate =
        <String, List<OskInstructorScheduleSlot>>{};
    for (final OskInstructorScheduleSlot slot in slots) {
      byDate.putIfAbsent(slot.dateKey, () => <OskInstructorScheduleSlot>[]).add(
            slot,
          );
    }

    final List<String> sortedKeys = byDate.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: sortedKeys.map((String dateKey) {
        final List<OskInstructorScheduleSlot> daySlots = byDate[dateKey]!;
        final DateTime dayDate = daySlots.first.date;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${_formatDateLabel(dayDate)} (${daySlots.length} bloków)',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              _buildSlotsList(daySlots, colors),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _buildSlotsList(
    List<OskInstructorScheduleSlot> slots,
    AppColorExtension colors,
  ) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool twoColumns = constraints.maxWidth >= 980;
        if (!twoColumns) {
          return Column(
            children: slots
                .map(
                  (OskInstructorScheduleSlot slot) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildSlotCard(slot, colors),
                  ),
                )
                .toList(growable: false),
          );
        }

        final double cardWidth = (constraints.maxWidth - 16) / 2;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: slots
              .map(
                (OskInstructorScheduleSlot slot) => SizedBox(
                  width: cardWidth,
                  child: _buildSlotCard(slot, colors),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }

  Widget _buildSlotCard(
    OskInstructorScheduleSlot slot,
    AppColorExtension colors,
  ) {
    final bool isBooked = slot.status == OskInstructorSlotStatus.booked;
    final bool isCompleted = slot.status == OskInstructorSlotStatus.completed;
    final double hoursCompleted = _studentPracticalHours(slot.studentId);

    final Color statusColor = isCompleted
        ? colors.success
        : isBooked
            ? colors.primary
            : colors.textSecondary;
    final Color statusSurface = isCompleted
        ? colors.successSurface
        : isBooked
            ? colors.primary.withValues(alpha: 0.12)
            : colors.surfaceElevated;

    return Container(
      key: Key('osk_schedule_slot_${slot.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isBooked
              ? colors.primary.withValues(alpha: 0.45)
              : isCompleted
                  ? colors.success.withValues(alpha: 0.45)
                  : colors.border,
          width: isBooked || isCompleted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${slot.window.label} • ${slot.window.durationHours}h',
                  style: AppTypography.labelMedium.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  slot.status.labelPl,
                  style: AppTypography.labelSmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                _formatDateLabel(slot.date),
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Icon(
                CupertinoIcons.car_detailed,
                size: 16,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Instruktor: ${slot.instructorName} • ${slot.vehicleDisplay}',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (isBooked || isCompleted) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Icon(
                  CupertinoIcons.person_fill,
                  size: 16,
                  color: colors.textPrimary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    slot.studentName ?? 'Kursant OSK',
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_formatHours(hoursCompleted)} / 30 h',
                    key: Key('osk_schedule_student_hours_${slot.id}'),
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (slot.studentPhone != null &&
                slot.studentPhone!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Row(
                children: <Widget>[
                  Icon(
                    CupertinoIcons.phone_fill,
                    size: 14,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    slot.studentPhone!,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
            if (slot.aiDiagnosticNote != null &&
                slot.aiDiagnosticNote!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.warningSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: colors.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        slot.aiDiagnosticNote!,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ] else ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Wolne okienko w grafiku — widoczne dla kursantów z aktywną Przepustką do Auta.',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
          if (isBooked) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: Key('osk_schedule_confirm_drive_${slot.id}'),
                onPressed: () => _openConfirmDriveDialog(slot),
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: const Text('✅ Potwierdź odbycie jazdy (2h)'),
              ),
            ),
          ],
          if (isCompleted) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.successSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colors.success.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Podpisano w Karcie Zajęć • ${slot.drivenKm ?? 0} km • Ocena: ${slot.progressRating ?? 5}/5 ★ • ${slot.practicedSkillIds.length} manewrów WORD',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (slot.instructorNextDriveNote != null &&
                      slot.instructorNextDriveNote!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      'Notatka dla kursanta: ${slot.instructorNextDriveNote}',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleSummaryBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color surfaceColor;

  const _ScheduleSummaryBadge({
    required this.icon,
    required this.label,
    required this.color,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmDriveDialog extends StatefulWidget {
  final OskInstructorScheduleSlot slot;
  final Future<void> Function({
    required String slotId,
    required int drivenKm,
    required int progressRating,
    required List<String> practicedSkillIds,
    required String instructorNote,
  }) onConfirmCompletedDrive;

  const _ConfirmDriveDialog({
    required this.slot,
    required this.onConfirmCompletedDrive,
  });

  @override
  State<_ConfirmDriveDialog> createState() => _ConfirmDriveDialogState();
}

class _ConfirmDriveDialogState extends State<_ConfirmDriveDialog> {
  final TextEditingController _kmController = TextEditingController(text: '42');
  final TextEditingController _noteController = TextEditingController();
  int _rating = 4;
  final Set<String> _selectedSkills = <String>{
    'skill_09_roundabouts',
    'skill_10_traffic_lights_signs',
  };
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _kmController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final OskInstructorScheduleSlot slot = widget.slot;

    return AlertDialog(
      key: const Key('osk_confirm_drive_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      title: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.successSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.verified_rounded,
              color: colors.success,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Zamknij i Podpisz Jazdę w Karcie Zajęć',
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${slot.studentName ?? 'Kursant'} • ${slot.window.label} (${slot.window.durationHours}h) • ${slot.vehicleDisplay}',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (slot.aiDiagnosticNote != null &&
                  slot.aiDiagnosticNote!.isNotEmpty) ...<Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    slot.aiDiagnosticNote!,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: const Key('osk_confirm_drive_km_field'),
                      controller: _kmController,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'Przejechane kilometry (km)',
                        hintText: 'np. 42',
                        suffixText: 'km',
                        errorText: _errorText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Ocena postępu kursanta ($_rating / 5 ★)',
                          style: AppTypography.labelLarge.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: List<Widget>.generate(5, (int i) {
                            final int starValue = i + 1;
                            final bool active = starValue <= _rating;
                            return IconButton(
                              key: Key('osk_confirm_drive_star_$starValue'),
                              tooltip: 'Ocena $starValue/5',
                              onPressed: () =>
                                  setState(() => _rating = starValue),
                              icon: Icon(
                                active
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                color: active
                                    ? colors.warning
                                    : colors.textSecondary,
                                size: 28,
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Przećwiczone manewry z listy 20 zadań WORD (${_selectedSkills.length}/20)',
                style: AppTypography.labelLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: OskPracticalSkillsChecklist.mandatorySkills
                    .map((OskPracticalSkillItem skill) {
                  final bool selected = _selectedSkills.contains(skill.id);
                  return FilterChip(
                    key: Key('osk_confirm_drive_skill_${skill.id}'),
                    label: Text('${skill.number}. ${skill.titlePl}'),
                    selected: selected,
                    onSelected: (bool value) {
                      setState(() {
                        if (value) {
                          _selectedSkills.add(skill.id);
                        } else {
                          _selectedSkills.remove(skill.id);
                        }
                      });
                    },
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('osk_confirm_drive_note_field'),
                controller: _noteController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Notatka dla kursanta na kolejną jazdę',
                  hintText:
                      'Np. Na kolejnej jeździe skupimy się na parkowaniu równoległym oraz płynnym włączaniu się do ruchu.',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Anuluj'),
        ),
        FilledButton.icon(
          key: const Key('osk_confirm_drive_submit_button'),
          onPressed: _isSaving
              ? null
              : () async {
                  final int? parsedKm =
                      int.tryParse(_kmController.text.trim());
                  if (parsedKm == null || parsedKm <= 0 || parsedKm > 500) {
                    setState(() {
                      _errorText = 'Podaj dystans 1–500 km';
                    });
                    return;
                  }
                  setState(() {
                    _isSaving = true;
                    _errorText = null;
                  });
                  await widget.onConfirmCompletedDrive(
                    slotId: slot.id,
                    drivenKm: parsedKm,
                    progressRating: _rating,
                    practicedSkillIds: _selectedSkills.toList(growable: false),
                    instructorNote: _noteController.text,
                  );
                  if (context.mounted) {
                    Navigator.of(context).pop(true);
                  }
                },
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('Zamknij i Podpisz Jazdę w Karcie Zajęć'),
        ),
      ],
    );
  }
}
