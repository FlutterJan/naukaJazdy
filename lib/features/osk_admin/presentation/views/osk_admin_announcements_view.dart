import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_announcements_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Widok zarządzania Tablicą Ogłoszeń i Komunikatów OSK w Panelu Kierownika.
class OskAdminAnnouncementsView extends StatefulWidget {
  final OskAdminState adminState;
  final OskSchoolAnnouncementsService? service;

  const OskAdminAnnouncementsView({
    super.key,
    required this.adminState,
    this.service,
  });

  @override
  State<OskAdminAnnouncementsView> createState() =>
      _OskAdminAnnouncementsViewState();
}

class _OskAdminAnnouncementsViewState extends State<OskAdminAnnouncementsView> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  final TextEditingController _linkLabelController = TextEditingController();

  OskAnnouncementType _selectedType = OskAnnouncementType.firstAid;
  String _selectedTargetGroup = 'ALL';
  DateTime? _selectedEventDate;
  String? _validationError;

  OskSchoolAnnouncementsService get _service =>
      widget.service ?? OskSchoolAnnouncementsService.instance;

  @override
  void initState() {
    super.initState();
    _syncRemoteBinding();
  }

  @override
  void didUpdateWidget(covariant OskAdminAnnouncementsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adminState.activeBranchId != widget.adminState.activeBranchId ||
        oldWidget.adminState.school.schoolCode !=
            widget.adminState.school.schoolCode ||
        oldWidget.adminState.authenticatedUid !=
            widget.adminState.authenticatedUid ||
        oldWidget.adminState.isDemoSession != widget.adminState.isDemoSession) {
      _syncRemoteBinding();
    }
  }

  void _syncRemoteBinding() {
    if (widget.service != null) return;
    if (widget.adminState.isDemoSession ||
        widget.adminState.isDemoMode ||
        !FirebaseBootstrap.isAvailable) {
      return;
    }
    final String schoolId =
        (widget.adminState.activeBranchId?.trim().isNotEmpty == true)
            ? widget.adminState.activeBranchId!.trim()
            : widget.adminState.school.schoolCode.trim();
    if (schoolId.isEmpty) return;
    _service.bindSchool(
      schoolId: schoolId,
      userUid: widget.adminState.authenticatedUid,
      isStaff: true,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _linkController.dispose();
    _linkLabelController.dispose();
    super.dispose();
  }

  List<String> _availableGroups() {
    final Set<String> groups = <String>{};
    for (final OskAdminStudentRecord student
        in widget.adminState.visibleStudents) {
      final String g = student.groupName.trim();
      if (g.isNotEmpty) {
        groups.add(g);
      }
    }
    final List<String> sorted = groups.toList()..sort();
    return sorted;
  }

  int _targetStudentCountFor(String targetGroup) {
    final List<OskAdminStudentRecord> students =
        widget.adminState.visibleStudents;
    if (targetGroup == 'ALL') return students.length;
    return students
        .where(
          (OskAdminStudentRecord s) =>
              s.groupName.trim().toLowerCase() ==
              targetGroup.trim().toLowerCase(),
        )
        .length;
  }

  Future<void> _pickEventDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime initial =
        _selectedEventDate ?? now.add(const Duration(days: 2));
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (pickedDate == null || !mounted) return;

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return;

    final TimeOfDay effectiveTime =
        pickedTime ?? const TimeOfDay(hour: 17, minute: 0);
    setState(() {
      _selectedEventDate = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        effectiveTime.hour,
        effectiveTime.minute,
      );
    });
  }

  Future<void> _publish() async {
    final String title = _titleController.text.trim();
    final String body = _bodyController.text.trim();
    if (title.isEmpty || body.isEmpty) {
      setState(() {
        _validationError =
            'Uzupełnij tytuł oraz treść komunikatu przed publikacją.';
      });
      return;
    }

    setState(() => _validationError = null);

    final String? group =
        _selectedTargetGroup == 'ALL' ? null : _selectedTargetGroup;
    final int targetCount = _targetStudentCountFor(_selectedTargetGroup);

    await _service.publishAnnouncement(
      type: _selectedType,
      title: title,
      body: body,
      eventDate: _selectedEventDate,
      actionUrl: _linkController.text.trim().isEmpty
          ? null
          : _linkController.text.trim(),
      actionLabel: _linkLabelController.text.trim().isEmpty
          ? null
          : _linkLabelController.text.trim(),
      targetGroupName: group,
      authorName: widget.adminState.school.leadInstructorName,
      schoolName: widget.adminState.school.schoolName,
      targetStudentCount: targetCount,
    );

    _titleController.clear();
    _bodyController.clear();
    _linkController.clear();
    _linkLabelController.clear();
    setState(() {
      _selectedEventDate = null;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ogłoszenie zostało opublikowane dla kursantów OSK.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final String d = dt.day.toString().padLeft(2, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String h = dt.hour.toString().padLeft(2, '0');
    final String min = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}, $h:$min';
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

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final List<String> groups = _availableGroups();
    final bool isWide = MediaQuery.sizeOf(context).width >= 1024.0;

    return ListenableBuilder(
      listenable: _service,
      builder: (BuildContext context, Widget? _) {
        final List<OskSchoolAnnouncement> items = _service.announcements;
        final Widget composerCard = _buildComposerCard(colors, groups);
        final Widget listCard = _buildPublishedListCard(colors, items);

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(flex: 5, child: composerCard),
              const SizedBox(width: 20),
              Expanded(flex: 6, child: listCard),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            composerCard,
            const SizedBox(height: 16),
            listCard,
          ],
        );
      },
    );
  }

  Widget _buildComposerCard(
    AppColorExtension colors,
    List<String> groups,
  ) {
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
            'Nowe ogłoszenie dla kursantów',
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Komunikat wyświetli się na górze aplikacji kursanta wraz z przyciskiem potwierdzenia odczytu.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Typ komunikatu',
            style: AppTypography.labelLarge.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: OskAnnouncementType.values.map((OskAnnouncementType t) {
              final bool selected = t == _selectedType;
              final Color accent = _accentForType(colors, t);
              return ChoiceChip(
                key: Key('osk_admin_announcement_type_${t.name}'),
                selected: selected,
                onSelected: (_) => setState(() => _selectedType = t),
                selectedColor: accent.withValues(alpha: 0.16),
                label: Text('${t.emoji} ${t.shortLabel}'),
                labelStyle: AppTypography.labelMedium.copyWith(
                  color: selected ? accent : colors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            key: const Key('osk_admin_announcement_group_dropdown'),
            initialValue:
                groups.contains(_selectedTargetGroup) || _selectedTargetGroup == 'ALL'
                    ? _selectedTargetGroup
                    : 'ALL',
            decoration: const InputDecoration(
              labelText: 'Odbiorcy ogłoszenia',
              border: OutlineInputBorder(),
            ),
            items: <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: 'ALL',
                child: Text(
                  'Wszyscy kursanci OSK (${widget.adminState.students.length} osób)',
                ),
              ),
              ...groups.map(
                (String g) => DropdownMenuItem<String>(
                  value: g,
                  child: Text(
                    '$g (${_targetStudentCountFor(g)} osób)',
                  ),
                ),
              ),
            ],
            onChanged: (String? value) {
              if (value != null) {
                setState(() => _selectedTargetGroup = value);
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('osk_admin_announcement_title_field'),
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Tytuł ogłoszenia',
              hintText: 'np. Obowiązkowe zajęcia z Pierwszej Pomocy',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('osk_admin_announcement_body_field'),
            controller: _bodyController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Treść komunikatu',
              hintText: 'Podaj szczegóły, salę, wymagane dokumenty...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('osk_admin_announcement_date_button'),
                  onPressed: _pickEventDateTime,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.event_rounded),
                  label: Text(
                    _selectedEventDate == null
                        ? 'Wybierz datę wydarzenia (opcjonalnie)'
                        : 'Termin: ${_formatDateTime(_selectedEventDate!)}',
                  ),
                ),
              ),
              if (_selectedEventDate != null) ...<Widget>[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Wyczyść datę',
                  onPressed: () => setState(() => _selectedEventDate = null),
                  icon: const Icon(Icons.clear_rounded),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('osk_admin_announcement_link_field'),
            controller: _linkController,
            decoration: const InputDecoration(
              labelText: 'Opcjonalny link lub telefon (np. tel:+48... / https://...)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('osk_admin_announcement_link_label_field'),
            controller: _linkLabelController,
            decoration: const InputDecoration(
              labelText: 'Opcjonalna etykieta przycisku kontaktu',
              hintText: 'np. Zadzwoń do biura OSK',
              border: OutlineInputBorder(),
            ),
          ),
          if (_validationError != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _validationError!,
              style: AppTypography.bodySmall.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('osk_admin_announcement_publish_button'),
              onPressed: _publish,
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.send_rounded),
              label: const Text('Opublikuj ogłoszenie do kursantów'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPublishedListCard(
    AppColorExtension colors,
    List<OskSchoolAnnouncement> items,
  ) {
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
            children: <Widget>[
              Expanded(
                child: Text(
                  'Opublikowane komunikaty (${items.length})',
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Podgląd liczby kursantów, którzy kliknęli „Potwierdzam zapoznanie się”.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                'Brak opublikowanych ogłoszeń. Wyślij pierwszy komunikat z formularza obok.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                final OskSchoolAnnouncement item = items[index];
                final Color accent = _accentForType(colors, item.type);
                return Container(
                  key: Key('osk_admin_announcement_card_${item.id}'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: <Widget>[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${item.type.emoji} ${item.type.shortLabel}',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.card,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: colors.border),
                                  ),
                                  child: Text(
                                    item.targetAudienceLabel,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            key: Key('osk_admin_announcement_delete_${item.id}'),
                            tooltip: 'Usuń ogłoszenie',
                            onPressed: () => _service.deleteAnnouncement(item.id),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.title,
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.body,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      if (item.eventDate != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          'Termin wydarzenia: ${_formatDateTime(item.eventDate!)}',
                          style: AppTypography.labelSmall.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.verified_user_rounded,
                                  size: 16,
                                  color: colors.success,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    item.confirmationCounterLabel,
                                    key: Key(
                                      'osk_admin_announcement_ack_counter_${item.id}',
                                    ),
                                    style: AppTypography.labelMedium.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: item.confirmationRatio,
                                minHeight: 6,
                                backgroundColor: colors.border,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  colors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
