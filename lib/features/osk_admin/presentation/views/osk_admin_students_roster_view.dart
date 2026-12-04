import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_assigned_homework_card.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_bulk_import_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';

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
  final void Function(
    List<BulkStudentImportRow> rows, {
    String? targetGroupName,
    required bool generateVouchers,
  })? onBulkImportStudents;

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
    this.onBulkImportStudents,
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
          defaultGroup: OskCourseGroupScheduleGenerator.defaultGroupCode(),
        );
      },
    );
    if (result != null && mounted) {
      widget.onAddStudent(result);
    }
  }

  Future<void> _openBulkImportDialog() async {
    final List<String> availableGroups = widget.adminState.students
        .map((OskAdminStudentRecord s) => s.groupName.trim())
        .where((String g) => g.isNotEmpty)
        .toSet()
        .toList(growable: false)
      ..sort();

    final _BulkImportStudentsResult? result =
        await showDialog<_BulkImportStudentsResult>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _BulkImportStudentsDialog(
          existingStudents: widget.adminState.students,
          existingGroups: availableGroups,
          defaultGroup: availableGroups.isNotEmpty
              ? availableGroups.first
              : OskCourseGroupScheduleGenerator.defaultGroupCode(),
        );
      },
    );
    if (result == null || !mounted || result.validRows.isEmpty) {
      return;
    }

    final void Function(
      List<BulkStudentImportRow> rows, {
      String? targetGroupName,
      required bool generateVouchers,
    })? bulkHandler = widget.onBulkImportStudents;

    if (bulkHandler != null) {
      bulkHandler(
        result.validRows,
        targetGroupName: result.targetGroupName,
        generateVouchers: result.generateVouchers,
      );
      return;
    }

    for (final BulkStudentImportRow row in result.validRows) {
      widget.onAddStudent(
        OskAdminNewStudentInput(
          fullName: row.fullName,
          pkkNumber: row.pkkNumber,
          category: row.category,
          languageCode: row.languageCode,
          groupName: result.targetGroupName ?? row.groupName,
          phone: row.phone,
          email: row.email,
        ),
      );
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
            OutlinedButton.icon(
              key: const Key('osk_admin_bulk_import_button'),
              onPressed: _openBulkImportDialog,
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text('Importuj CSV / PKK'),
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

@immutable
class _BulkImportStudentsResult {
  final List<BulkStudentImportRow> validRows;
  final String? targetGroupName;
  final bool generateVouchers;

  const _BulkImportStudentsResult({
    required this.validRows,
    required this.targetGroupName,
    required this.generateVouchers,
  });
}

class _BulkImportStudentsDialog extends StatefulWidget {
  final List<OskAdminStudentRecord> existingStudents;
  final List<String> existingGroups;
  final String defaultGroup;

  const _BulkImportStudentsDialog({
    required this.existingStudents,
    required this.existingGroups,
    required this.defaultGroup,
  });

  @override
  State<_BulkImportStudentsDialog> createState() =>
      _BulkImportStudentsDialogState();
}

class _BulkImportStudentsDialogState extends State<_BulkImportStudentsDialog> {
  static const String _useFileGroupSentinel = '__USE_FILE_GROUP__';
  static const String _customGroupSentinel = '__CUSTOM_GROUP__';

  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _customGroupController = TextEditingController();

  BulkStudentImportReport _report = const BulkStudentImportReport.empty();
  String _selectedGroupOption = _useFileGroupSentinel;
  bool _generateVouchers = true;
  bool _isPickingFile = false;
  String? _loadedFileName;
  String? _fileError;

  @override
  void initState() {
    super.initState();
    _customGroupController.text = widget.defaultGroup;
  }

  @override
  void dispose() {
    _inputController.dispose();
    _customGroupController.dispose();
    super.dispose();
  }

  String? get _resolvedOverrideGroup {
    if (_selectedGroupOption == _useFileGroupSentinel) {
      return null;
    }
    if (_selectedGroupOption == _customGroupSentinel) {
      final String custom = _customGroupController.text.trim();
      return custom.isEmpty ? widget.defaultGroup : custom;
    }
    return _selectedGroupOption;
  }

  void _recomputeReport(String text) {
    final BulkStudentImportReport nextReport =
        OskAdminBulkImportService.parseAndValidate(
      rawText: text,
      existingStudents: widget.existingStudents,
      defaultGroup: _resolvedOverrideGroup ?? widget.defaultGroup,
    );
    setState(() {
      _report = nextReport;
      _fileError = null;
    });
  }

  Future<void> _pickCsvFile() async {
    if (_isPickingFile) return;
    setState(() {
      _isPickingFile = true;
      _fileError = null;
    });

    try {
      final FilePickerResult? picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const <String>['csv', 'tsv', 'txt'],
        withData: true,
      );
      if (!mounted) return;
      if (picked == null || picked.files.isEmpty) {
        setState(() => _isPickingFile = false);
        return;
      }

      final PlatformFile file = picked.files.first;
      final Uint8List? bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        setState(() {
          _isPickingFile = false;
          _fileError =
              'Wybrany plik jest pusty lub przeglądarka nie przekazała jego zawartości.';
        });
        return;
      }

      final BulkStudentImportReport parsed =
          OskAdminBulkImportService.parseBytes(
        bytes,
        existingStudents: widget.existingStudents,
        defaultGroup: _resolvedOverrideGroup ?? widget.defaultGroup,
      );

      _inputController.text =
          OskAdminBulkImportService.normalizeTabularInput(utf8.decode(bytes));

      setState(() {
        _isPickingFile = false;
        _loadedFileName = file.name;
        _report = parsed;
      });
    } on FormatException catch (err) {
      if (!mounted) return;
      setState(() {
        _isPickingFile = false;
        _fileError = err.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isPickingFile = false;
        _fileError =
            'Nie udało się wczytać pliku CSV/TSV. Wklej tabelę bezpośrednio z Excela poniżej.';
      });
    }
  }

  void _insertSampleTemplate() {
    _inputController.text = OskAdminBulkImportService.sampleCsvTemplate;
    _loadedFileName = null;
    _recomputeReport(_inputController.text);
  }

  void _submit() {
    if (_report.validRows.isEmpty) {
      return;
    }
    Navigator.of(context).pop(
      _BulkImportStudentsResult(
        validRows: _report.validRows,
        targetGroupName: _resolvedOverrideGroup,
        generateVouchers: _generateVouchers,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final List<String> groupOptions = <String>{
      ...widget.existingGroups,
      widget.defaultGroup,
    }.where((String g) => g.trim().isNotEmpty).toList(growable: false)
      ..sort();

    final String delimiterLabel = switch (_report.detectedDelimiter) {
      '\t' => 'Tab (Excel TSV)',
      ',' => 'Przecinek (,)',
      _ => 'Średnik (;)',
    };

    return AlertDialog(
      key: const Key('osk_bulk_import_dialog'),
      title: Row(
        children: <Widget>[
          Icon(Icons.upload_file_rounded, color: colors.primary, size: 22),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Masowy import kursantów (CSV / Excel PKK)'),
          ),
        ],
      ),
      content: SizedBox(
        width: 720,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Wklej tabelę prosto z Excela (Tab) lub wybierz plik .csv / .tsv z kolumnami: '
                'Imię i Nazwisko, PKK (dokładnie 20 cyfr), Kategoria, Kontakt, Grupa.',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  OutlinedButton.icon(
                    key: const Key('osk_bulk_import_pick_file_button'),
                    onPressed: _isPickingFile ? null : _pickCsvFile,
                    icon: _isPickingFile
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.folder_open_rounded, size: 18),
                    label: Text(
                      _isPickingFile
                          ? 'Wczytywanie...'
                          : 'Wybierz plik .csv / .tsv',
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('osk_bulk_import_sample_button'),
                    onPressed: _insertSampleTemplate,
                    icon: const Icon(Icons.playlist_add_check_rounded, size: 18),
                    label: const Text('Wstaw szablon CSV'),
                  ),
                  if (_loadedFileName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        'Plik: $_loadedFileName',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              if (_fileError != null) ...<Widget>[
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  borderRadius: 12,
                  showShadow: false,
                  backgroundColor: isLight
                      ? AppColors.errorSurfaceLight
                      : AppColors.errorSurfaceDark,
                  borderColor: colors.error,
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.error_outline_rounded,
                          color: colors.error, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _fileError!,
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
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_bulk_import_text_field'),
                controller: _inputController,
                minLines: 4,
                maxLines: 7,
                onChanged: _recomputeReport,
                decoration: InputDecoration(
                  labelText: 'Dane CSV / wklejona tabela z Excela',
                  hintText:
                      'Imię i Nazwisko;PKK;Kategoria;Kontakt;Grupa\nJan Kowalski;02611088899911122233;B;501222333;Kat. B – Dzienna',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('osk_bulk_import_group_dropdown'),
                isExpanded: true,
                initialValue: _selectedGroupOption,
                decoration: InputDecoration(
                  labelText: 'Docelowa grupa kursowa',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(
                    value: _useFileGroupSentinel,
                    child: Text(
                      'Użyj kolumny "Grupa" z pliku (domyślnie: ${widget.defaultGroup})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...groupOptions.map(
                    (String group) => DropdownMenuItem<String>(
                      value: group,
                      child: Text(
                        'Przypisz wszystkich do: $group',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const DropdownMenuItem<String>(
                    value: _customGroupSentinel,
                    child: Text(
                      'Wpisz własną nazwę nowej grupy...',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() {
                    _selectedGroupOption = value;
                  });
                  _recomputeReport(_inputController.text);
                },
              ),
              if (_selectedGroupOption == _customGroupSentinel) ...<Widget>[
                const SizedBox(height: 10),
                TextField(
                  key: const Key('osk_bulk_import_custom_group_field'),
                  controller: _customGroupController,
                  onChanged: (_) => _recomputeReport(_inputController.text),
                  decoration: InputDecoration(
                    labelText: 'Nazwa docelowej grupy',
                    hintText: 'np. B-2026/12 Wieczorowa',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              CheckboxListTile(
                key: const Key('osk_bulk_import_vouchers_checkbox'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _generateVouchers,
                onChanged: (bool? value) {
                  if (value == null) return;
                  setState(() => _generateVouchers = value);
                },
                title: const Text(
                  'Automatycznie wygeneruj kody voucherów OSK dla zaimportowanych kursantów',
                ),
                subtitle: Text(
                  _generateVouchers
                      ? 'Każdy poprawny kursant otrzyma unikalny aktywny kod dostępu PRO (180 dni).'
                      : 'Kursanci zostaną dodani bez automatycznego przydziału kodu vouchera.',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              if (_report.totalDataRows > 0) ...<Widget>[
                const SizedBox(height: 10),
                AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: AppCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 14,
                    showShadow: false,
                    backgroundColor: colors.surfaceElevated,
                    borderColor: colors.border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            _ImportSummaryPill(
                              key: const Key('osk_bulk_import_valid_count'),
                              label: 'Poprawne: ${_report.validRows.length}',
                              color: colors.success,
                              surfaceColor: isLight
                                  ? AppColors.successSurfaceLight
                                  : AppColors.successSurfaceDark,
                              icon: Icons.check_circle_rounded,
                            ),
                            _ImportSummaryPill(
                              key: const Key('osk_bulk_import_invalid_count'),
                              label: 'Błędne: ${_report.invalidRows.length}',
                              color: colors.error,
                              surfaceColor: isLight
                                  ? AppColors.errorSurfaceLight
                                  : AppColors.errorSurfaceDark,
                              icon: Icons.error_rounded,
                            ),
                            _ImportSummaryPill(
                              key: const Key('osk_bulk_import_duplicate_count'),
                              label:
                                  'Duplikaty PKK: ${_report.duplicatePkkRows.length}',
                              color: colors.warning,
                              surfaceColor: isLight
                                  ? AppColors.warningSurfaceLight
                                  : AppColors.warningSurfaceDark,
                              icon: Icons.content_copy_rounded,
                            ),
                            Text(
                              'Separator: $delimiterLabel',
                              style: AppTypography.labelSmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (_report.hasErrors) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            'Wiersze z błędnym PKK lub duplikatem są zablokowane i nie zostaną zaimportowane.',
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 220),
                          child: ListView.separated(
                            key: const Key('osk_bulk_import_preview_list'),
                            shrinkWrap: true,
                            itemCount: _report.allRows.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 6),
                            itemBuilder: (BuildContext context, int index) {
                              final BulkStudentImportRow row =
                                  _report.allRows[index];
                              final bool valid = row.isValid;
                              final Color accent =
                                  valid ? colors.success : colors.error;
                              final Color surface = valid
                                  ? (isLight
                                      ? AppColors.successSurfaceLight
                                      : AppColors.successSurfaceDark)
                                  : (isLight
                                      ? AppColors.errorSurfaceLight
                                      : AppColors.errorSurfaceDark);
                              final String effectiveGroup =
                                  _resolvedOverrideGroup ?? row.groupName;

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Icon(
                                      valid
                                          ? Icons.check_circle_rounded
                                          : Icons.cancel_rounded,
                                      color: accent,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            '#${row.rowNumber} • ${row.fullName} • PKK: ${row.pkkNumber}',
                                            style: AppTypography.labelMedium
                                                .copyWith(
                                              color: colors.textPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            valid
                                                ? 'Kat. ${row.category} • Grupa: $effectiveGroup'
                                                    '${row.contact.isNotEmpty ? ' • ${row.contact}' : ''}'
                                                : row.errorReason ??
                                                    'Błąd walidacji wiersza.',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                              color: valid
                                                  ? colors.textSecondary
                                                  : colors.error,
                                              fontWeight: valid
                                                  ? FontWeight.w400
                                                  : FontWeight.w600,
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
                        ),
                      ],
                    ),
                  ),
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
          key: const Key('osk_bulk_import_submit_button'),
          onPressed: _report.validRows.isEmpty ? null : _submit,
          icon: const Icon(Icons.playlist_add_check_rounded, size: 18),
          label: Text('Importuj (${_report.validRows.length})'),
        ),
      ],
    );
  }
}

class _ImportSummaryPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color surfaceColor;
  final IconData icon;

  const _ImportSummaryPill({
    super.key,
    required this.label,
    required this.color,
    required this.surfaceColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
