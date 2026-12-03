import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_assigned_homework_card.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Szybkie filtry pigułkowe w Centrum Dowodzenia Kursantami OSK.
enum OskRosterQuickFilter {
  all,
  theoryPassed,
  readyForInternalExam,
  inLectures,
  inactiveOver7Days,
  foreignLanguage,
}

/// Kolumny obsługujące sortowanie na żywo w tabeli kursantów OSK.
enum OskRosterSortColumn {
  moduleProgress,
  studyTime,
  examScore,
  lastActivity,
}

/// Dane wejściowe z formularza ręcznego dodawania kursanta przez biuro OSK.
@immutable
class OskAdminNewStudentInput {
  final String fullName;
  final String pkkNumber;
  final String category;
  final String languageCode;
  final String groupName;
  final String phone;
  final String email;
  final String? customAccessCode;

  const OskAdminNewStudentInput({
    required this.fullName,
    required this.pkkNumber,
    required this.category,
    required this.languageCode,
    required this.groupName,
    this.phone = '',
    this.email = '',
    this.customAccessCode,
  });
}

/// Interaktywna tabela i Centrum Dowodzenia Kursantami OSK na żywo.
class OskAdminStudentsRosterView extends StatefulWidget {
  final OskAdminState adminState;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<OskStudentStatus?> onStatusFilterChanged;
  final ValueChanged<OskAdminStudentRecord> onStudentTap;
  final VoidCallback onOpenProtocol;
  final void Function(OskAdminStudentRecord student, String taskDescription)
      onSendTask;
  final void Function(OskAdminNewStudentInput input) onAddStudent;

  const OskAdminStudentsRosterView({
    super.key,
    required this.adminState,
    required this.searchController,
    required this.onSearchChanged,
    required this.onStatusFilterChanged,
    required this.onStudentTap,
    required this.onOpenProtocol,
    required this.onSendTask,
    required this.onAddStudent,
  });

  @override
  State<OskAdminStudentsRosterView> createState() =>
      _OskAdminStudentsRosterViewState();
}

class _OskAdminStudentsRosterViewState
    extends State<OskAdminStudentsRosterView> {
  OskRosterQuickFilter _quickFilter = OskRosterQuickFilter.all;
  OskRosterSortColumn _sortColumn = OskRosterSortColumn.lastActivity;
  bool _sortAscending = true;

  @override
  void didUpdateWidget(covariant OskAdminStudentsRosterView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final OskStudentStatus? nextStatus = widget.adminState.statusFilter;
    if (nextStatus != oldWidget.adminState.statusFilter && nextStatus != null) {
      _quickFilter = switch (nextStatus) {
        OskStudentStatus.readyForCar => OskRosterQuickFilter.theoryPassed,
        OskStudentStatus.inProgress => OskRosterQuickFilter.inLectures,
        OskStudentStatus.needsIntervention => OskRosterQuickFilter.all,
      };
    }
  }

  void _selectQuickFilter(OskRosterQuickFilter filter) {
    setState(() {
      _quickFilter = filter;
    });
    if (widget.adminState.statusFilter != null) {
      widget.onStatusFilterChanged(null);
    }
  }

  void _toggleSort(OskRosterSortColumn column) {
    setState(() {
      if (_sortColumn == column) {
        _sortAscending = !_sortAscending;
      } else {
        _sortColumn = column;
        _sortAscending = column == OskRosterSortColumn.lastActivity;
      }
    });
  }

  List<OskAdminStudentRecord> _computeVisibleStudents() {
    final List<OskAdminStudentRecord> baseList =
        widget.adminState.statusFilter != null
            ? widget.adminState.filteredStudents
            : widget.adminState.visibleStudents.where((OskAdminStudentRecord s) {
                final String query =
                    widget.adminState.searchQuery.trim().toLowerCase();
                if (query.isEmpty) return true;
                return s.fullName.toLowerCase().contains(query) ||
                    s.pkkNumber.toLowerCase().contains(query) ||
                    s.effectiveAccessCode.toLowerCase().contains(query) ||
                    s.groupName.toLowerCase().contains(query) ||
                    s.languageCode.toLowerCase().contains(query);
              }).toList(growable: false);

    final Iterable<OskAdminStudentRecord> filtered =
        widget.adminState.statusFilter != null
            ? baseList
            : baseList.where((OskAdminStudentRecord s) {
                switch (_quickFilter) {
                  case OskRosterQuickFilter.all:
                    return true;
                  case OskRosterQuickFilter.theoryPassed:
                    return s.isTheoryPassed;
                  case OskRosterQuickFilter.readyForInternalExam:
                    return s.completedModules >= s.totalModules;
                  case OskRosterQuickFilter.inLectures:
                    return s.completedModules < s.totalModules;
                  case OskRosterQuickFilter.inactiveOver7Days:
                    return s.lastActivityDaysAgo > 7;
                  case OskRosterQuickFilter.foreignLanguage:
                    return s.languageCode.toUpperCase() != 'PL';
                }
              });

    final List<OskAdminStudentRecord> sorted = filtered.toList(growable: false);
    sorted.sort((OskAdminStudentRecord a, OskAdminStudentRecord b) {
      final int cmp;
      switch (_sortColumn) {
        case OskRosterSortColumn.moduleProgress:
          cmp = a.progressRatio.compareTo(b.progressRatio);
          break;
        case OskRosterSortColumn.studyTime:
          cmp = a.studyHoursCompleted.compareTo(b.studyHoursCompleted);
          break;
        case OskRosterSortColumn.examScore:
          final int scoreA = a.internalExamScore ?? -1;
          final int scoreB = b.internalExamScore ?? -1;
          cmp = scoreA.compareTo(scoreB);
          break;
        case OskRosterSortColumn.lastActivity:
          cmp = a.lastActivityDaysAgo.compareTo(b.lastActivityDaysAgo);
          break;
      }
      if (cmp != 0) {
        return _sortAscending ? cmp : -cmp;
      }
      return a.fullName.compareTo(b.fullName);
    });
    return sorted;
  }

  Future<void> _openAddStudentDialog() async {
    final OskAdminNewStudentInput? result =
        await showDialog<OskAdminNewStudentInput>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _AddStudentDialog(
          defaultGroup: '${widget.adminState.school.city.isNotEmpty ? 'B' : 'B'}-2026/11 Dzienna',
        );
      },
    );
    if (result != null && mounted) {
      widget.onAddStudent(result);
    }
  }

  Future<void> _openSendTaskDialog(OskAdminStudentRecord student) async {
    final OskInstructorAssignment? created = await showOskAssignHomeworkDialog(
      context: context,
      studentId: student.id,
      studentName: student.fullName,
      instructorName: student.assignedInstructor,
    );
    if (created != null && mounted) {
      widget.onSendTask(student, created.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final List<OskAdminStudentRecord> allStudents =
        widget.adminState.visibleStudents;
    final List<OskAdminStudentRecord> visibleStudents = _computeVisibleStudents();

    final int theoryPassedCount =
        allStudents.where((OskAdminStudentRecord s) => s.isTheoryPassed).length;
    final int readyForExamCount = allStudents
        .where((OskAdminStudentRecord s) => s.completedModules >= s.totalModules)
        .length;
    final int inLecturesCount = allStudents
        .where((OskAdminStudentRecord s) => s.completedModules < s.totalModules)
        .length;
    final int inactiveCount = allStudents
        .where((OskAdminStudentRecord s) => s.lastActivityDaysAgo > 7)
        .length;
    final int foreignCount = allStudents
        .where((OskAdminStudentRecord s) => s.languageCode.toUpperCase() != 'PL')
        .length;

    return Container(
      key: const Key('osk_admin_students_roster_view'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeaderRow(colors, visibleStudents.length, allStudents.length),
          const SizedBox(height: 14),
          _buildFilterChipsRow(
            colors: colors,
            totalCount: allStudents.length,
            theoryPassedCount: theoryPassedCount,
            readyForExamCount: readyForExamCount,
            inLecturesCount: inLecturesCount,
            inactiveCount: inactiveCount,
            foreignCount: foreignCount,
          ),
          const SizedBox(height: 16),
          if (visibleStudents.isEmpty)
            _buildEmptyState(colors)
          else
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool isDesktopTable = constraints.maxWidth >= 960;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (isDesktopTable)
                      _buildDesktopSortHeader(colors)
                    else
                      _buildCompactSortBar(colors),
                    const SizedBox(height: 8),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleStudents.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color: colors.border,
                      ),
                      itemBuilder: (BuildContext context, int index) {
                        final OskAdminStudentRecord student =
                            visibleStudents[index];
                        return isDesktopTable
                            ? _DesktopStudentRosterRow(
                                student: student,
                                onDetailsTap: () => widget.onStudentTap(student),
                                onProtocolTap: widget.onOpenProtocol,
                                onSendTaskTap: () =>
                                    _openSendTaskDialog(student),
                              )
                            : _CompactStudentRosterCard(
                                student: student,
                                onDetailsTap: () => widget.onStudentTap(student),
                                onProtocolTap: widget.onOpenProtocol,
                                onSendTaskTap: () =>
                                    _openSendTaskDialog(student),
                              );
                      },
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildHeaderRow(
    AppColorExtension colors,
    int visibleCount,
    int totalCount,
  ) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Centrum Dowodzenia Kursantami OSK',
              style: AppTypography.titleLarge.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Widok na żywo: $visibleCount z $totalCount kursantów • kliknij nagłówek kolumny, aby posortować',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 340,
              child: TextField(
                key: const Key('osk_admin_students_search_field'),
                controller: widget.searchController,
                onChanged: widget.onSearchChanged,
                decoration: InputDecoration(
                  isDense: true,
                  hintText:
                      'Szukaj: imię, nazwisko, PKK, kod dostępu, grupa...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: widget.searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Wyczyść wyszukiwanie',
                          onPressed: () {
                            widget.searchController.clear();
                            widget.onSearchChanged('');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            FilledButton.icon(
              key: const Key('osk_roster_add_student_button'),
              onPressed: _openAddStudentDialog,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('+ Dodaj kursanta i przypisz kod'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChipsRow({
    required AppColorExtension colors,
    required int totalCount,
    required int theoryPassedCount,
    required int readyForExamCount,
    required int inLecturesCount,
    required int inactiveCount,
    required int foreignCount,
  }) {
    final bool hasExternalFilter = widget.adminState.statusFilter != null;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        FilterChip(
          key: const Key('osk_roster_chip_all'),
          label: Text('Wszyscy ($totalCount)'),
          selected:
              !hasExternalFilter && _quickFilter == OskRosterQuickFilter.all,
          onSelected: (_) => _selectQuickFilter(OskRosterQuickFilter.all),
        ),
        FilterChip(
          key: const Key('osk_roster_chip_theory_passed'),
          label: Text('🟢 Dopuszczony do jazd (Teoria zdana) ($theoryPassedCount)'),
          selected: !hasExternalFilter &&
              _quickFilter == OskRosterQuickFilter.theoryPassed,
          onSelected: (_) =>
              _selectQuickFilter(OskRosterQuickFilter.theoryPassed),
        ),
        FilterChip(
          key: const Key('osk_roster_chip_ready_exam'),
          label: Text(
            '🎯 Gotowi do Egzaminu Wewnętrznego (22/22 modułów) ($readyForExamCount)',
          ),
          selected: !hasExternalFilter &&
              _quickFilter == OskRosterQuickFilter.readyForInternalExam,
          onSelected: (_) =>
              _selectQuickFilter(OskRosterQuickFilter.readyForInternalExam),
        ),
        FilterChip(
          key: const Key('osk_roster_chip_in_lectures'),
          label: Text('⏳ W trakcie e-wykładów ($inLecturesCount)'),
          selected: !hasExternalFilter &&
              _quickFilter == OskRosterQuickFilter.inLectures,
          onSelected: (_) =>
              _selectQuickFilter(OskRosterQuickFilter.inLectures),
        ),
        FilterChip(
          key: const Key('osk_roster_chip_inactive'),
          label: Text('⚠️ Brak aktywności > 7 dni ($inactiveCount)'),
          selected: !hasExternalFilter &&
              _quickFilter == OskRosterQuickFilter.inactiveOver7Days,
          onSelected: (_) =>
              _selectQuickFilter(OskRosterQuickFilter.inactiveOver7Days),
        ),
        FilterChip(
          key: const Key('osk_roster_chip_foreign'),
          label: Text('🌍 Kursanci obcojęzyczni (UA/EN/DE) ($foreignCount)'),
          selected: !hasExternalFilter &&
              _quickFilter == OskRosterQuickFilter.foreignLanguage,
          onSelected: (_) =>
              _selectQuickFilter(OskRosterQuickFilter.foreignLanguage),
        ),
      ],
    );
  }

  Widget _buildDesktopSortHeader(AppColorExtension colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 3,
            child: Text(
              'KURSANT / PKK / KOD',
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Wrap(
              spacing: 4,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _SortableColumnButton(
                  buttonKey: const Key('osk_sort_modules'),
                  label: 'E-WYKŁADY (%)',
                  isActive: _sortColumn == OskRosterSortColumn.moduleProgress,
                  ascending: _sortAscending,
                  onTap: () => _toggleSort(OskRosterSortColumn.moduleProgress),
                ),
                _SortableColumnButton(
                  buttonKey: const Key('osk_sort_time'),
                  label: 'CZAS',
                  isActive: _sortColumn == OskRosterSortColumn.studyTime,
                  ascending: _sortAscending,
                  onTap: () => _toggleSort(OskRosterSortColumn.studyTime),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'TOP 100 PUŁAPEK WORD',
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: _SortableColumnButton(
              buttonKey: const Key('osk_sort_exam'),
              label: 'EGZAMIN WEWN.',
              isActive: _sortColumn == OskRosterSortColumn.examScore,
              ascending: _sortAscending,
              onTap: () => _toggleSort(OskRosterSortColumn.examScore),
            ),
          ),
          SizedBox(
            width: 122,
            child: _SortableColumnButton(
              buttonKey: const Key('osk_sort_activity'),
              label: 'AKTYWNOŚĆ',
              isActive: _sortColumn == OskRosterSortColumn.lastActivity,
              ascending: _sortAscending,
              onTap: () => _toggleSort(OskRosterSortColumn.lastActivity),
            ),
          ),
          SizedBox(
            width: 165,
            child: Text(
              'DECYZJA',
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          SizedBox(
            width: 235,
            child: Text(
              'SZYBKIE AKCJE',
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactSortBar(AppColorExtension colors) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          'Sortuj:',
          style: AppTypography.labelMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
        _SortableColumnButton(
          buttonKey: const Key('osk_sort_modules'),
          label: 'Moduły %',
          isActive: _sortColumn == OskRosterSortColumn.moduleProgress,
          ascending: _sortAscending,
          onTap: () => _toggleSort(OskRosterSortColumn.moduleProgress),
        ),
        _SortableColumnButton(
          buttonKey: const Key('osk_sort_time'),
          label: 'Czas',
          isActive: _sortColumn == OskRosterSortColumn.studyTime,
          ascending: _sortAscending,
          onTap: () => _toggleSort(OskRosterSortColumn.studyTime),
        ),
        _SortableColumnButton(
          buttonKey: const Key('osk_sort_exam'),
          label: 'Egzamin',
          isActive: _sortColumn == OskRosterSortColumn.examScore,
          ascending: _sortAscending,
          onTap: () => _toggleSort(OskRosterSortColumn.examScore),
        ),
        _SortableColumnButton(
          buttonKey: const Key('osk_sort_activity'),
          label: 'Aktywność',
          isActive: _sortColumn == OskRosterSortColumn.lastActivity,
          ascending: _sortAscending,
          onTap: () => _toggleSort(OskRosterSortColumn.lastActivity),
        ),
      ],
    );
  }

  Widget _buildEmptyState(AppColorExtension colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Center(
        child: Column(
          children: <Widget>[
            Icon(
              Icons.person_search_rounded,
              size: 42,
              color: colors.textSecondary,
            ),
            const SizedBox(height: 10),
            Text(
              'Brak kursantów spełniających wybrane kryteria wyszukiwania.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortableColumnButton extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final bool isActive;
  final bool ascending;
  final VoidCallback onTap;

  const _SortableColumnButton({
    required this.buttonKey,
    required this.label,
    required this.isActive,
    required this.ascending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return InkWell(
      key: buttonKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: isActive ? colors.primary : colors.textSecondary,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              isActive
                  ? (ascending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded)
                  : Icons.unfold_more_rounded,
              size: 14,
              color: isActive ? colors.primary : colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _DesktopStudentRosterRow extends StatelessWidget {
  final OskAdminStudentRecord student;
  final VoidCallback onDetailsTap;
  final VoidCallback onProtocolTap;
  final VoidCallback onSendTaskTap;

  const _DesktopStudentRosterRow({
    required this.student,
    required this.onDetailsTap,
    required this.onProtocolTap,
    required this.onSendTaskTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final int traps = student.effectiveTopTrapsMastered;

    return InkWell(
      key: Key('osk_admin_student_row_${student.id}'),
      onTap: onDetailsTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        student.fullName,
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      _RosterMetaTag(text: 'Kat. ${student.category}'),
                      _RosterMetaTag(text: student.languageFlagLabel),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'PKK: ${student.pkkNumber} • ${student.groupName}',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Text(
                    'Kod: ${student.effectiveAccessCode}',
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${student.completedModules} / ${student.totalModules} modułów • ${student.formattedStudyDuration}',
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
                          student.completedModules >= student.totalModules
                              ? colors.success
                              : colors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '$traps / 100',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: traps / 100.0,
                        minHeight: 7,
                        backgroundColor: colors.surfaceElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          traps >= 80 ? colors.success : colors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                student.internalExamResultLabel,
                style: AppTypography.labelMedium.copyWith(
                  color: student.internalExamScore == null
                      ? (isLight
                          ? AppColors.lightTextCaption
                          : colors.textSecondary)
                      : student.internalExamScore! >= 68
                          ? (isLight
                              ? const Color(0xFF047857)
                              : colors.success)
                          : (isLight ? const Color(0xFFB91C1C) : colors.error),
                ),
              ),
            ),
            SizedBox(
              width: 122,
              child: Text(
                student.lastActivityDaysAgo == 0
                    ? 'Dziś'
                    : '${student.lastActivityDaysAgo} dni temu',
                style: AppTypography.bodySmall.copyWith(
                  color: student.lastActivityDaysAgo > 7
                      ? colors.error
                      : colors.textSecondary,
                  fontWeight: student.lastActivityDaysAgo > 7
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
            SizedBox(
              width: 165,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _DecisionBadge(isTheoryPassed: student.isTheoryPassed),
              ),
            ),
            SizedBox(
              width: 235,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  OutlinedButton(
                    key: Key('osk_action_details_${student.id}'),
                    onPressed: onDetailsTap,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                    ),
                    child: const Text('Szczegóły / Rentgen'),
                  ),
                  OutlinedButton(
                    key: Key('osk_action_protocol_${student.id}'),
                    onPressed: onProtocolTap,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                    ),
                    child: const Text('Protokół A4'),
                  ),
                  FilledButton.tonal(
                    key: Key('osk_action_task_${student.id}'),
                    onPressed: onSendTaskTap,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                    ),
                    child: const Text('📚 Zleć zadanie przed kolejną jazdą'),
                  ),
                  ListenableBuilder(
                    listenable: OskInstructorAssignmentsService.instance,
                    builder: (BuildContext context, Widget? _) {
                      final OskInstructorAssignment? latest =
                          OskInstructorAssignmentsService.instance
                              .getLatestAssignmentForStudent(student.id);
                      if (latest == null) return const SizedBox.shrink();
                      return _StudentAssignmentStatusBadge(assignment: latest);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactStudentRosterCard extends StatelessWidget {
  final OskAdminStudentRecord student;
  final VoidCallback onDetailsTap;
  final VoidCallback onProtocolTap;
  final VoidCallback onSendTaskTap;

  const _CompactStudentRosterCard({
    required this.student,
    required this.onDetailsTap,
    required this.onProtocolTap,
    required this.onSendTaskTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final int traps = student.effectiveTopTrapsMastered;

    return InkWell(
      key: Key('osk_admin_student_row_${student.id}'),
      onTap: onDetailsTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        student.fullName,
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      _RosterMetaTag(text: 'Kat. ${student.category}'),
                      _RosterMetaTag(text: student.languageFlagLabel),
                    ],
                  ),
                ),
                _DecisionBadge(isTheoryPassed: student.isTheoryPassed),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'PKK: ${student.pkkNumber} • ${student.groupName} • Kod: ${student.effectiveAccessCode}',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'E-wykłady: ${student.completedModules}/${student.totalModules} modułów (${student.formattedStudyDuration}) • Pułapki: $traps/100',
              style: AppTypography.labelMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Egzamin wewn.: ${student.internalExamResultLabel} • Aktywność: ${student.lastActivityDaysAgo == 0 ? 'Dziś' : '${student.lastActivityDaysAgo} dni temu'}',
              style: AppTypography.bodySmall.copyWith(
                color: student.lastActivityDaysAgo > 7
                    ? (isLight ? const Color(0xFFB91C1C) : colors.error)
                    : (isLight
                        ? AppColors.lightTextCaption
                        : colors.textSecondary),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton(
                  key: Key('osk_action_details_${student.id}'),
                  onPressed: onDetailsTap,
                  child: const Text('Szczegóły / Rentgen'),
                ),
                OutlinedButton(
                  key: Key('osk_action_protocol_${student.id}'),
                  onPressed: onProtocolTap,
                  child: const Text('Protokół A4'),
                ),
                FilledButton.tonal(
                  key: Key('osk_action_task_${student.id}'),
                  onPressed: onSendTaskTap,
                  child: const Text('📚 Zleć zadanie przed kolejną jazdą'),
                ),
                ListenableBuilder(
                  listenable: OskInstructorAssignmentsService.instance,
                  builder: (BuildContext context, Widget? _) {
                    final OskInstructorAssignment? latest =
                        OskInstructorAssignmentsService.instance
                            .getLatestAssignmentForStudent(student.id);
                    if (latest == null) return const SizedBox.shrink();
                    return _StudentAssignmentStatusBadge(assignment: latest);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentAssignmentStatusBadge extends StatelessWidget {
  final OskInstructorAssignment assignment;

  const _StudentAssignmentStatusBadge({required this.assignment});

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final bool completed = assignment.isCompleted;
    final Color fg = completed
        ? (isLight ? const Color(0xFF047857) : colors.success)
        : colors.primary;
    final Color bg = completed
        ? colors.success.withValues(alpha: 0.14)
        : colors.primary.withValues(alpha: 0.12);

    return Container(
      key: Key('osk_student_assignment_status_${assignment.studentId}'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Text(
        assignment.adminStatusLabel,
        style: AppTypography.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DecisionBadge extends StatelessWidget {
  final bool isTheoryPassed;

  const _DecisionBadge({required this.isTheoryPassed});

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final Color fg = isTheoryPassed
        ? (isLight ? const Color(0xFF047857) : colors.success)
        : (isLight ? const Color(0xFFB45309) : colors.warning);
    final Color bg = isTheoryPassed
        ? colors.success.withValues(alpha: 0.14)
        : colors.warning.withValues(alpha: 0.16);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Text(
        isTheoryPassed ? '🟢 MOŻE WSIĄŚĆ DO AUTA' : '🟠 WYMAGA TEORII',
        style: AppTypography.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RosterMetaTag extends StatelessWidget {
  final String text;

  const _RosterMetaTag({required this.text});

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: colors.textPrimary,
        ),
      ),
    );
  }
}

class _AddStudentDialog extends StatefulWidget {
  final String defaultGroup;

  const _AddStudentDialog({required this.defaultGroup});

  @override
  State<_AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<_AddStudentDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _pkkController = TextEditingController();
  final TextEditingController _groupController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  String _selectedCategory = 'B';
  String _selectedLanguage = 'PL';

  @override
  void initState() {
    super.initState();
    _groupController.text = widget.defaultGroup;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pkkController.dispose();
    _groupController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    Navigator.of(context).pop(
      OskAdminNewStudentInput(
        fullName: _nameController.text.trim(),
        pkkNumber: _pkkController.text.trim(),
        category: _selectedCategory,
        languageCode: _selectedLanguage,
        groupName: _groupController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        customAccessCode: _codeController.text.trim().isEmpty
            ? null
            : _codeController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return AlertDialog(
      key: const Key('osk_roster_add_student_dialog'),
      title: const Text('Dodaj kursanta i przypisz kod OSK'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Kursant otrzyma dostęp do kursu teoretycznego oraz kod parujący z kontem OSK.',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('osk_add_student_name_field'),
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Imię i nazwisko *',
                    hintText: 'np. Jan Kowalski',
                    border: OutlineInputBorder(),
                  ),
                  validator: (String? value) {
                    if (value == null || value.trim().length < 3) {
                      return 'Podaj imię i nazwisko (min. 3 znaki).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('osk_add_student_pkk_field'),
                  controller: _pkkController,
                  decoration: const InputDecoration(
                    labelText: 'Numer PKK *',
                    hintText: 'np. 0261109988776655443',
                    border: OutlineInputBorder(),
                  ),
                  validator: (String? value) {
                    if (value == null || value.trim().length < 5) {
                      return 'Podaj poprawny numer PKK (min. 5 znaków).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: const Key('osk_add_student_category_field'),
                        initialValue: _selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Kategoria',
                          border: OutlineInputBorder(),
                        ),
                        items: const <String>['B', 'A', 'C', 'D', 'T']
                            .map(
                              (String cat) => DropdownMenuItem<String>(
                                value: cat,
                                child: Text('Kat. $cat'),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (String? value) {
                          if (value != null) {
                            setState(() => _selectedCategory = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: const Key('osk_add_student_language_field'),
                        initialValue: _selectedLanguage,
                        decoration: const InputDecoration(
                          labelText: 'Język nauki',
                          border: OutlineInputBorder(),
                        ),
                        items: const <String>['PL', 'UA', 'EN', 'DE']
                            .map(
                              (String lang) => DropdownMenuItem<String>(
                                value: lang,
                                child: Text(lang),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (String? value) {
                          if (value != null) {
                            setState(() => _selectedLanguage = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('osk_add_student_group_field'),
                  controller: _groupController,
                  decoration: const InputDecoration(
                    labelText: 'Grupa kursowa',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('osk_add_student_code_field'),
                  controller: _codeController,
                  decoration: const InputDecoration(
                    labelText: 'Kod dostępu OSK (opcjonalnie)',
                    hintText: 'Pozostaw puste, aby wygenerować automatycznie',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Telefon (opcjonalnie)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'E-mail (opcjonalnie)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton.icon(
          key: const Key('osk_add_student_submit_button'),
          onPressed: _submit,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: const Text('Dodaj i przypisz kod'),
        ),
      ],
    );
  }
}
