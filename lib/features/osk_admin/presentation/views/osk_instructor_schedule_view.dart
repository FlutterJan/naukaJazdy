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
  final Future<void> Function(OskDrivingInstructorVehicle instructor)?
      onSaveInstructor;
  final Future<void> Function(String instructorId)? onDeleteInstructor;
  final int Function({
    required String instructorId,
    required DateTime date,
    required OskBookingTimeWindow window,
  })? onPublishSingleSlot;
  final Future<void> Function(String slotId)? onDeleteOpenSlot;

  const OskInstructorScheduleView({
    super.key,
    required this.adminState,
    required this.onPublishWeeklyFreeSlots,
    required this.onConfirmCompletedDrive,
    this.onOpenTrainingCard,
    this.onSaveInstructor,
    this.onDeleteInstructor,
    this.onPublishSingleSlot,
    this.onDeleteOpenSlot,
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
    if (widget.adminState.instructors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Dodaj najpierw co najmniej jednego instruktora i samochód szkoły OSK.',
          ),
        ),
      );
      return;
    }
    final int created = widget.onPublishWeeklyFreeSlots(
      instructorId: _effectiveSelectedInstructorId(),
      weekStart: _selectedDay,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            created > 0
                ? 'Wystawiono $created wolnych terminów jazd (bloki 2h) na ten tydzień.'
                : 'Wszystkie terminy na ten tydzień są już wystawione w grafiku.',
          ),
        ),
      );
  }

  String? _effectiveSelectedInstructorId() {
    if (_selectedInstructorId == null) return null;
    final bool exists = widget.adminState.instructors.any(
      (OskDrivingInstructorVehicle inst) => inst.id == _selectedInstructorId,
    );
    return exists ? _selectedInstructorId : null;
  }

  Future<void> _openInstructorEditorDialog([
    OskDrivingInstructorVehicle? initial,
  ]) async {
    final Future<void> Function(OskDrivingInstructorVehicle)? saveCallback =
        widget.onSaveInstructor;
    if (saveCallback == null) return;

    final OskDrivingInstructorVehicle? saved =
        await showDialog<OskDrivingInstructorVehicle>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _InstructorVehicleEditorDialog(initial: initial);
      },
    );

    if (saved != null && mounted) {
      await saveCallback(saved);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                initial == null
                    ? 'Dodano instruktora ${saved.instructorName} (${saved.carModel} • ${saved.plateNumber}).'
                    : 'Zaktualizowano dane instruktora ${saved.instructorName}.',
              ),
            ),
          );
      }
    }
  }

  Future<void> _openPublishSingleSlotDialog() async {
    final int Function({
      required String instructorId,
      required DateTime date,
      required OskBookingTimeWindow window,
    })? callback = widget.onPublishSingleSlot;
    final List<OskDrivingInstructorVehicle> instructors =
        widget.adminState.instructors;
    if (callback == null || instructors.isEmpty) return;

    final ({
      String instructorId,
      DateTime date,
      OskBookingTimeWindow window,
    })? selection = await showDialog<
        ({
          String instructorId,
          DateTime date,
          OskBookingTimeWindow window,
        })>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _PublishSingleSlotDialog(
          instructors: instructors,
          initialInstructorId:
              _effectiveSelectedInstructorId() ?? instructors.first.id,
          initialDate: _selectedDay,
        );
      },
    );

    if (selection != null && mounted) {
      final int created = callback(
        instructorId: selection.instructorId,
        date: selection.date,
        window: selection.window,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                created > 0
                    ? 'Wystawiono termin ${selection.window.label} (${_formatDateLabel(selection.date)}).'
                    : 'Wybrane okienko jest już wystawione w grafiku.',
              ),
            ),
          );
      }
    }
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
    final List<OskDrivingInstructorVehicle> instructors =
        widget.adminState.instructors;
    final String? effectiveInstructorId = _effectiveSelectedInstructorId();
    final bool canManageFleet =
        widget.adminState.currentRole == OskStaffRole.owner &&
            widget.onSaveInstructor != null;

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
                      if (widget.onPublishSingleSlot != null &&
                          instructors.isNotEmpty)
                        OutlinedButton.icon(
                          key: const Key('osk_schedule_add_single_slot_button'),
                          onPressed: _openPublishSingleSlotDialog,
                          icon: const Icon(Icons.event_note_outlined, size: 18),
                          label: const Text('+ Pojedynczy termin'),
                        ),
                      FilledButton.icon(
                        key: const Key('osk_schedule_publish_week_button'),
                        onPressed:
                            instructors.isEmpty ? null : _handlePublishWeek,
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
                        value: effectiveInstructorId,
                        hint: const Text('Wszyscy instruktorzy'),
                        items: <DropdownMenuItem<String?>>[
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Wszyscy instruktorzy'),
                          ),
                          ...instructors.map(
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

        // Karta zarządzania kadrą instruktorską i flotą pojazdów OSK (`instructors`)
        _buildInstructorsFleetCard(
          colors: colors,
          instructors: instructors,
          canManageFleet: canManageFleet,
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
                  instructors.isEmpty
                      ? 'Dodaj najpierw instruktora i samochód powyżej, a następnie wystaw wolne terminy w grafiku.'
                      : 'Kliknij „+ Wystaw wolne terminy jazd na ten tydzień” lub „+ Pojedynczy termin”, aby uzupełnić grafik instruktorów.',
                  textAlign: TextAlign.center,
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
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Wolne okienko w grafiku — widoczne dla kursantów z aktywną Przepustką do Auta.',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                if (widget.onDeleteOpenSlot != null)
                  IconButton(
                    key: Key('osk_schedule_delete_slot_${slot.id}'),
                    tooltip: 'Usuń wolny termin',
                    onPressed: () => widget.onDeleteOpenSlot!(slot.id),
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: colors.error,
                    ),
                  ),
              ],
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

  Widget _buildInstructorsFleetCard({
    required AppColorExtension colors,
    required List<OskDrivingInstructorVehicle> instructors,
    required bool canManageFleet,
  }) {
    return Container(
      key: const Key('osk_schedule_fleet_card'),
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
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Kadra Instruktorska & Flota Pojazdów (${instructors.length})',
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Realni instruktorzy i pojazdy szkoleniowe szkoły widoczni przy rezerwacji jazd przez kursantów.',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (canManageFleet)
                FilledButton.tonalIcon(
                  key: const Key('osk_schedule_add_instructor_button'),
                  onPressed: () => _openInstructorEditorDialog(),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('+ Dodaj instruktora i auto'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (instructors.isEmpty)
            Container(
              key: const Key('osk_schedule_empty_instructors'),
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                'Brak skonfigurowanych instruktorów i pojazdów OSK. '
                'Kliknij „+ Dodaj instruktora i auto”, aby zapisać pierwszą osobę i pojazd szkoleniowy.',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: instructors.map((OskDrivingInstructorVehicle inst) {
                return Container(
                  key: Key('osk_fleet_instructor_${inst.id}'),
                  width: 340,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          CupertinoIcons.car_detailed,
                          size: 18,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              inst.instructorName,
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${inst.carModel} (${inst.plateNumber})',
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              inst.phone.isNotEmpty
                                  ? '${inst.categoriesLabel} • ${inst.phone}'
                                  : inst.categoriesLabel,
                              style: AppTypography.labelSmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (canManageFleet) ...<Widget>[
                        IconButton(
                          key: Key('osk_fleet_edit_${inst.id}'),
                          tooltip: 'Edytuj instruktora',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _openInstructorEditorDialog(inst),
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: colors.textSecondary,
                          ),
                        ),
                        if (widget.onDeleteInstructor != null)
                          IconButton(
                            key: Key('osk_fleet_delete_${inst.id}'),
                            tooltip: 'Usuń instruktora',
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                widget.onDeleteInstructor!(inst.id),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: colors.error,
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              }).toList(growable: false),
            ),
        ],
      ),
    );
  }
}

class _InstructorVehicleEditorDialog extends StatefulWidget {
  final OskDrivingInstructorVehicle? initial;

  const _InstructorVehicleEditorDialog({this.initial});

  @override
  State<_InstructorVehicleEditorDialog> createState() =>
      _InstructorVehicleEditorDialogState();
}

class _InstructorVehicleEditorDialogState
    extends State<_InstructorVehicleEditorDialog> {
  static const List<String> _supportedCategories = <String>[
    'A',
    'A1',
    'A2',
    'AM',
    'B',
    'B+E',
    'C',
    'C+E',
    'D',
    'T',
  ];

  late final TextEditingController _nameController;
  late final TextEditingController _carController;
  late final TextEditingController _plateController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final Set<String> _selectedCategories;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final OskDrivingInstructorVehicle? initial = widget.initial;
    _nameController = TextEditingController(
      text: initial?.instructorName ?? '',
    );
    _carController = TextEditingController(text: initial?.carModel ?? '');
    _plateController = TextEditingController(text: initial?.plateNumber ?? '');
    _phoneController = TextEditingController(text: initial?.phone ?? '');
    _emailController = TextEditingController(text: initial?.email ?? '');
    _selectedCategories = Set<String>.from(
      initial?.categories.isNotEmpty == true
          ? initial!.categories
          : const <String>['B'],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _carController.dispose();
    _plateController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final String name = _nameController.text.trim();
    final String car = _carController.text.trim();
    final String plate = _plateController.text.trim().toUpperCase();
    final String phone = _phoneController.text.trim();
    final String email = _emailController.text.trim();

    if (name.length < 2) {
      setState(() => _errorText = 'Podaj imię i nazwisko instruktora.');
      return;
    }
    if (car.length < 2) {
      setState(() => _errorText = 'Podaj model pojazdu szkoleniowego.');
      return;
    }
    if (plate.length < 3 || plate.length > 24) {
      setState(
        () => _errorText = 'Podaj poprawny numer rejestracyjny (3–24 znaki).',
      );
      return;
    }
    if (_selectedCategories.isEmpty) {
      setState(
        () => _errorText = 'Wybierz co najmniej jedną kategorię uprawnień.',
      );
      return;
    }

    final OskDrivingInstructorVehicle? existing = widget.initial;
    final String id = existing?.id ??
        'inst_${DateTime.now().millisecondsSinceEpoch}';

    Navigator.of(context).pop(
      OskDrivingInstructorVehicle(
        id: id,
        uid: existing?.uid,
        instructorName: name,
        phone: phone,
        email: email,
        carModel: car,
        plateNumber: plate,
        categories: _selectedCategories.toList(growable: false),
        active: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return AlertDialog(
      key: const Key('osk_instructor_editor_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      title: Text(
        widget.initial == null
            ? 'Dodaj instruktora i samochód OSK'
            : 'Edytuj instruktora i samochód OSK',
        style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextField(
                key: const Key('osk_instructor_name_field'),
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Imię i nazwisko instruktora',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: TextField(
                      key: const Key('osk_instructor_car_field'),
                      controller: _carController,
                      decoration: const InputDecoration(
                        labelText: 'Model pojazdu szkoleniowego',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      key: const Key('osk_instructor_plate_field'),
                      controller: _plateController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Nr rejestracyjny',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: const Key('osk_instructor_phone_field'),
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Telefon kontaktowy',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('osk_instructor_email_field'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'E-mail (opcjonalnie)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Kategorie uprawnień',
                style: AppTypography.labelLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _supportedCategories.map((String cat) {
                  final bool selected = _selectedCategories.contains(cat);
                  return FilterChip(
                    key: Key('osk_instructor_cat_$cat'),
                    label: Text(cat),
                    selected: selected,
                    onSelected: (bool next) {
                      setState(() {
                        if (next) {
                          _selectedCategories.add(cat);
                        } else if (_selectedCategories.length > 1) {
                          _selectedCategories.remove(cat);
                        }
                      });
                    },
                  );
                }).toList(growable: false),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _errorText!,
                  style: AppTypography.bodySmall.copyWith(color: colors.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton.icon(
          key: const Key('osk_instructor_save_button'),
          onPressed: _handleSubmit,
          icon: const Icon(Icons.save_rounded, size: 18),
          label: const Text('Zapisz instruktora'),
        ),
      ],
    );
  }
}

class _PublishSingleSlotDialog extends StatefulWidget {
  final List<OskDrivingInstructorVehicle> instructors;
  final String initialInstructorId;
  final DateTime initialDate;

  const _PublishSingleSlotDialog({
    required this.instructors,
    required this.initialInstructorId,
    required this.initialDate,
  });

  @override
  State<_PublishSingleSlotDialog> createState() =>
      _PublishSingleSlotDialogState();
}

class _PublishSingleSlotDialogState extends State<_PublishSingleSlotDialog> {
  late String _instructorId;
  late DateTime _selectedDate;
  OskBookingTimeWindow _window = OskBookingTimeWindow.slot08_10;

  @override
  void initState() {
    super.initState();
    _instructorId = widget.initialInstructorId;
    _selectedDate = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final DateTime today = DateTime.now();
    final List<DateTime> availableDays = List<DateTime>.generate(
      14,
      (int i) => DateTime(today.year, today.month, today.day).add(
        Duration(days: i),
      ),
      growable: false,
    );

    return AlertDialog(
      key: const Key('osk_publish_single_slot_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      title: Text(
        'Wystaw wolny termin jazdy (2h)',
        style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            DropdownButtonFormField<String>(
              key: const Key('osk_single_slot_instructor_dropdown'),
              initialValue: _instructorId,
              decoration: const InputDecoration(
                labelText: 'Instruktor i pojazd',
                border: OutlineInputBorder(),
              ),
              items: widget.instructors
                  .map(
                    (OskDrivingInstructorVehicle i) => DropdownMenuItem<String>(
                      value: i.id,
                      child: Text(i.displayLabel),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (String? value) {
                if (value != null) {
                  setState(() => _instructorId = value);
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<DateTime>(
              key: const Key('osk_single_slot_date_dropdown'),
              initialValue: availableDays.any((DateTime d) => d == _selectedDate)
                  ? _selectedDate
                  : availableDays.first,
              decoration: const InputDecoration(
                labelText: 'Dzień',
                border: OutlineInputBorder(),
              ),
              items: availableDays
                  .map(
                    (DateTime d) => DropdownMenuItem<DateTime>(
                      value: d,
                      child: Text(
                        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}',
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (DateTime? value) {
                if (value != null) {
                  setState(() => _selectedDate = value);
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<OskBookingTimeWindow>(
              key: const Key('osk_single_slot_window_dropdown'),
              initialValue: _window,
              decoration: const InputDecoration(
                labelText: 'Blok godzinowy',
                border: OutlineInputBorder(),
              ),
              items: OskBookingTimeWindow.values
                  .map(
                    (OskBookingTimeWindow w) =>
                        DropdownMenuItem<OskBookingTimeWindow>(
                      value: w,
                      child: Text(w.label),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (OskBookingTimeWindow? value) {
                if (value != null) {
                  setState(() => _window = value);
                }
              },
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          key: const Key('osk_single_slot_submit_button'),
          onPressed: () {
            Navigator.of(context).pop((
              instructorId: _instructorId,
              date: _selectedDate,
              window: _window,
            ));
          },
          child: const Text('Wystaw termin'),
        ),
      ],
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
