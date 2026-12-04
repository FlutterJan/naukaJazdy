import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_homework_practice_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';

/// Wyróżniona karta zdalnego zadania treningowego od instruktora OSK,
/// wyświetlana na górze [DashboardScreen] oraz [OskCourseRoadmapScreen].
class OskAssignedHomeworkCard extends StatelessWidget {
  final OskInstructorAssignmentsService? service;
  final OskInstructorAssignment? assignmentOverride;
  final String? studentId;
  final ValueChanged<OskInstructorAssignment>? onSolveTap;
  final EdgeInsetsGeometry margin;

  const OskAssignedHomeworkCard({
    super.key,
    this.service,
    this.assignmentOverride,
    this.studentId,
    this.onSolveTap,
    this.margin = EdgeInsets.zero,
  });

  String _formatDueDate(DateTime dueAt) {
    final String day = dueAt.day.toString().padLeft(2, '0');
    final String month = dueAt.month.toString().padLeft(2, '0');
    final String hour = dueAt.hour.toString().padLeft(2, '0');
    final String minute = dueAt.minute.toString().padLeft(2, '0');
    return '$day.$month.${dueAt.year}, $hour:$minute';
  }

  void _handleSolve(BuildContext context, OskInstructorAssignment assignment) {
    if (onSolveTap != null) {
      onSolveTap!(assignment);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OskHomeworkPracticeScreen(
          assignment: assignment,
          assignmentsService: service,
        ),
      ),
    );
  }

  void _ensureCloudBinding(OskInstructorAssignmentsService resolvedService) {
    if (service != null || !FirebaseBootstrap.isAvailable) return;
    final String? voucherSchoolId =
        OskVoucherService.instance.activeVoucher?.payload.schoolId.trim();
    final String? sessionSchoolId =
        OskCloudAuthService.instance.currentSession.schoolCode?.trim();
    final String schoolId = (voucherSchoolId != null && voucherSchoolId.isNotEmpty)
        ? voucherSchoolId
        : (sessionSchoolId ?? '');
    if (schoolId.isEmpty) return;

    final String effectiveStudentId = (studentId?.trim().isNotEmpty ?? false)
        ? studentId!.trim()
        : (FirebaseBootstrap.authOrNull?.currentUser?.uid.trim() ?? '');
    if (effectiveStudentId.isEmpty) return;

    resolvedService.bindStudentAssignments(
      schoolId: schoolId,
      studentId: effectiveStudentId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final OskInstructorAssignmentsService resolvedService =
        service ?? OskInstructorAssignmentsService.instance;

    if (assignmentOverride != null) {
      return _buildCard(context, assignmentOverride!);
    }

    _ensureCloudBinding(resolvedService);
    final String? effectiveStudentId =
        (studentId?.trim().isNotEmpty ?? false)
            ? studentId!.trim()
            : FirebaseBootstrap.authOrNull?.currentUser?.uid.trim();

    return ListenableBuilder(
      listenable: resolvedService,
      builder: (BuildContext context, Widget? _) {
        final OskInstructorAssignment? assignment =
            resolvedService.getVisibleAssignmentForStudent(
          studentId: effectiveStudentId,
        );
        if (assignment == null) {
          return const SizedBox.shrink();
        }
        return _buildCard(context, assignment);
      },
    );
  }

  Widget _buildCard(
    BuildContext context,
    OskInstructorAssignment assignment,
  ) {
    final AppColorExtension colors = context.appColors;
    final bool isCompleted = assignment.isCompleted;
    final Color accentColor = isCompleted ? colors.success : colors.primary;
    final Color surfaceTint = isCompleted
        ? colors.success.withValues(alpha: 0.08)
        : colors.primary.withValues(alpha: 0.07);
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return AnimatedContainer(
      key: const Key('osk_assigned_homework_card'),
      duration: animDuration,
      curve: Curves.easeOutCubic,
      margin: margin,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: surfaceTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isCompleted
                      ? Icons.task_alt_rounded
                      : Icons.assignment_turned_in_rounded,
                  color: accentColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '🎯 Zadanie od Twojego Instruktora (${assignment.instructorName})',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      assignment.title,
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: surfaceTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: accentColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Termin: ${_formatDueDate(assignment.dueAt)}',
                      style: AppTypography.labelSmall.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (assignment.instructorNote.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.format_quote_rounded,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      assignment.instructorNote,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: assignment.progressRatio,
              minHeight: 7,
              backgroundColor: colors.border,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: <Widget>[
              if (isCompleted)
                Container(
                  key: const Key('osk_homework_completed_badge'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    assignment.adminStatusLabel,
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Text(
                  'Postęp: ${assignment.answeredCount}/${assignment.targetQuestionCount} pytań',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              if (!isCompleted)
                FilledButton.icon(
                  key: const Key('osk_homework_solve_button'),
                  onPressed: () => _handleSolve(context, assignment),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: Text(assignment.solveButtonLabel),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Wspólny dialog dla Instruktora OSK do zlecenia zdalnego zadania treningowego
/// przed kolejną jazdą (5 gotowych szablonów lub dowolny z 22 działów).
Future<OskInstructorAssignment?> showOskAssignHomeworkDialog({
  required BuildContext context,
  required String studentId,
  required String studentName,
  required String instructorName,
  OskInstructorAssignmentsService? service,
  String? initialNote,
  Key confirmButtonKey = const Key('osk_send_task_confirm'),
}) async {
  final OskInstructorAssignmentsService resolvedService =
      service ?? OskInstructorAssignmentsService.instance;

  return showDialog<OskInstructorAssignment>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _OskAssignHomeworkDialog(
        studentId: studentId,
        studentName: studentName,
        instructorName: instructorName,
        service: resolvedService,
        initialNote: initialNote,
        confirmButtonKey: confirmButtonKey,
      );
    },
  );
}

class _OskAssignHomeworkDialog extends StatefulWidget {
  final String studentId;
  final String studentName;
  final String instructorName;
  final OskInstructorAssignmentsService service;
  final String? initialNote;
  final Key confirmButtonKey;

  const _OskAssignHomeworkDialog({
    required this.studentId,
    required this.studentName,
    required this.instructorName,
    required this.service,
    this.initialNote,
    required this.confirmButtonKey,
  });

  @override
  State<_OskAssignHomeworkDialog> createState() =>
      _OskAssignHomeworkDialogState();
}

class _OskAssignHomeworkDialogState extends State<_OskAssignHomeworkDialog> {
  bool _useCustomTopic = false;
  OskHomeworkTemplate _selectedTemplate =
      OskInstructorAssignmentsService.templates.first;
  int _selectedCustomCategory = 8; // Pierwszeństwo przejazdu
  int _customQuestionCount = 20;
  int _dueDaysOffset = 1;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.initialNote ?? _selectedTemplate.defaultInstructorNote,
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _selectTemplate(OskHomeworkTemplate template) {
    setState(() {
      _useCustomTopic = false;
      _selectedTemplate = template;
      _noteController.text = template.defaultInstructorNote;
    });
  }

  void _submit() {
    final DateTime now = DateTime.now();
    final DateTime dueAt = DateTime(
      now.year,
      now.month,
      now.day + _dueDaysOffset,
      18,
    );

    final OskInstructorAssignment created;
    if (_useCustomTopic) {
      final String categoryTitle =
          dashboardThematicCategories[_selectedCustomCategory - 1];
      created = widget.service.assignCustomTopic(
        studentId: widget.studentId,
        studentName: widget.studentName,
        instructorName: widget.instructorName,
        title: '$categoryTitle ($_customQuestionCount pytań)',
        categoryIndices: <int>[_selectedCustomCategory],
        questionCount: _customQuestionCount,
        instructorNote: _noteController.text,
        dueAt: dueAt,
        now: now,
      );
    } else {
      created = widget.service.assignFromTemplate(
        studentId: widget.studentId,
        studentName: widget.studentName,
        instructorName: widget.instructorName,
        template: _selectedTemplate,
        customNote: _noteController.text,
        dueAt: dueAt,
        now: now,
      );
    }

    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return AlertDialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      title: Text(
        '📚 Zleć zadanie przed kolejną jazdą — ${widget.studentName}',
        style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Wybierz gotowy szablon po jeździe lub dowolny dział tematyczny:',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              ...OskInstructorAssignmentsService.templates.map(
                (OskHomeworkTemplate tpl) {
                  final bool isSelected =
                      !_useCustomTopic && _selectedTemplate.id == tpl.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      key: Key('osk_homework_template_${tpl.id}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _selectTemplate(tpl),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.primary.withValues(alpha: 0.1)
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? colors.primary : colors.border,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: isSelected
                                  ? colors.primary
                                  : colors.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                tpl.title,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              InkWell(
                key: const Key('osk_homework_custom_topic_toggle'),
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() {
                    _useCustomTopic = true;
                  });
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: _useCustomTopic
                        ? colors.primary.withValues(alpha: 0.1)
                        : colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _useCustomTopic ? colors.primary : colors.border,
                      width: _useCustomTopic ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        _useCustomTopic
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 18,
                        color: _useCustomTopic
                            ? colors.primary
                            : colors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Dowolny dział tematyczny (1–22)',
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: _useCustomTopic
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_useCustomTopic) ...<Widget>[
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _selectedCustomCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Dział tematyczny',
                    border: OutlineInputBorder(),
                  ),
                  items: List<DropdownMenuItem<int>>.generate(
                    dashboardThematicCategories.length,
                    (int idx) => DropdownMenuItem<int>(
                      value: idx + 1,
                      child: Text(
                        '${idx + 1}. ${dashboardThematicCategories[idx]}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  onChanged: (int? val) {
                    if (val != null) {
                      setState(() => _selectedCustomCategory = val);
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: _customQuestionCount,
                  decoration: const InputDecoration(
                    labelText: 'Liczba pytań',
                    border: OutlineInputBorder(),
                  ),
                  items: const <int>[10, 15, 20, 25, 30]
                      .map(
                        (int count) => DropdownMenuItem<int>(
                          value: count,
                          child: Text('$count pytań'),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (int? val) {
                    if (val != null) {
                      setState(() => _customQuestionCount = val);
                    }
                  },
                ),
              ],
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: _dueDaysOffset,
                decoration: const InputDecoration(
                  labelText: 'Termin wykonania',
                  border: OutlineInputBorder(),
                ),
                items: const <DropdownMenuItem<int>>[
                  DropdownMenuItem<int>(
                    value: 1,
                    child: Text('Jutro do godz. 18:00 (przed kolejną jazdą)'),
                  ),
                  DropdownMenuItem<int>(
                    value: 2,
                    child: Text('Za 2 dni do godz. 18:00'),
                  ),
                  DropdownMenuItem<int>(
                    value: 7,
                    child: Text('Za 7 dni do godz. 18:00'),
                  ),
                ],
                onChanged: (int? val) {
                  if (val != null) {
                    setState(() => _dueDaysOffset = val);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_send_task_input'),
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notatka od instruktora dla kursanta',
                  border: OutlineInputBorder(),
                ),
              ),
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
          key: widget.confirmButtonKey,
          onPressed: _submit,
          icon: const Icon(Icons.send_rounded, size: 18),
          label: const Text('Wyślij zadanie'),
        ),
      ],
    );
  }
}
