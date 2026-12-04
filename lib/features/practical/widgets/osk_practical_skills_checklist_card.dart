import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';

/// Interaktywna Karta Opanowania 20 Obowiązkowych Zadań Egzaminacyjnych WORD (0..3).
///
/// Wykorzystywana w:
/// - Dzienniku Moich Jazd (`DrivingLessonsTrackerScreen`),
/// - Elektronicznej Karcie Zajęć OSK (`OskStudentTrainingCardScreen`),
/// - Panelu Instruktora (`OskAdminStudentDetailDrawer`).
class OskPracticalSkillsChecklistCard extends StatefulWidget {
  final String studentId;
  final String? schoolId;
  final double totalHoursCompleted;
  final String? instructorUid;
  final OskPracticalLessonsChecklistService? service;
  final OskPracticalSkillsChecklist? initialChecklistOverride;
  final ValueChanged<OskPracticalSkillsChecklist>? onChanged;
  final bool isInstructorMode;
  final bool initiallyExpanded;

  const OskPracticalSkillsChecklistCard({
    super.key,
    this.studentId = OskPracticalLessonsChecklistService.defaultStudentId,
    this.schoolId,
    this.totalHoursCompleted = 0.0,
    this.instructorUid,
    this.service,
    this.initialChecklistOverride,
    this.onChanged,
    this.isInstructorMode = false,
    this.initiallyExpanded = true,
  });

  @override
  State<OskPracticalSkillsChecklistCard> createState() =>
      _OskPracticalSkillsChecklistCardState();
}

class _OskPracticalSkillsChecklistCardState
    extends State<OskPracticalSkillsChecklistCard> {
  OskPracticalSkillCategory? _selectedCategory;
  bool _onlyNeedsPractice = false;
  late bool _isExpanded;

  OskPracticalLessonsChecklistService get _service =>
      widget.service ?? OskPracticalLessonsChecklistService.instance;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    if (widget.service == null && !_service.isInitialized) {
      _initServiceSafely();
    }
    _loadRemoteIfConfigured();
    _service.addListener(_onServiceUpdated);
  }

  @override
  void didUpdateWidget(covariant OskPracticalSkillsChecklistCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      (oldWidget.service ?? OskPracticalLessonsChecklistService.instance)
          .removeListener(_onServiceUpdated);
      _service.addListener(_onServiceUpdated);
    }
    if (oldWidget.schoolId != widget.schoolId ||
        oldWidget.studentId != widget.studentId ||
        oldWidget.service != widget.service) {
      _loadRemoteIfConfigured();
    }
  }

  Future<void> _initServiceSafely() async {
    try {
      await _service.ensureInitialized();
    } catch (_) {
      // W środowisku testowym bez SharedPreferences zachowujemy pustą pamięć podręczną.
    }
  }

  void _loadRemoteIfConfigured() {
    final String cleanSchoolId = widget.schoolId?.trim() ?? '';
    final String cleanStudentId = widget.studentId.trim();
    if (cleanSchoolId.isEmpty || cleanStudentId.isEmpty) {
      return;
    }
    _service.loadFromRemote(
      schoolId: cleanSchoolId,
      studentId: cleanStudentId,
    );
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceUpdated);
    super.dispose();
  }

  void _onServiceUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  OskPracticalSkillsChecklist get _checklist {
    if (widget.initialChecklistOverride != null && !_service.isInitialized) {
      return widget.initialChecklistOverride!;
    }
    final OskPracticalSkillsChecklist stored =
        _service.checklistFor(studentId: widget.studentId);
    if (widget.initialChecklistOverride != null &&
        stored.updatedAt == null &&
        stored.totalScore == 0) {
      return widget.initialChecklistOverride!;
    }
    return stored;
  }

  Future<void> _updateSkill(String skillId, int level) async {
    HapticService.selectionClick();
    if (widget.initialChecklistOverride != null &&
        _service.checklistFor(studentId: widget.studentId).updatedAt == null &&
        _service.checklistFor(studentId: widget.studentId).totalScore == 0) {
      await _service.replaceChecklist(
        widget.initialChecklistOverride!.copyWithSkillLevel(skillId, level),
        studentId: widget.studentId,
        schoolId: widget.schoolId,
        totalHoursCompleted: widget.totalHoursCompleted,
        instructorUid: widget.instructorUid,
      );
    } else {
      await _service.setSkillLevel(
        skillId,
        level,
        studentId: widget.studentId,
        schoolId: widget.schoolId,
        totalHoursCompleted: widget.totalHoursCompleted,
        instructorUid: widget.instructorUid,
      );
    }
    widget.onChanged?.call(_service.checklistFor(studentId: widget.studentId));
  }

  Color _colorForLevel(int level, AppColorExtension colors) {
    return switch (level) {
      0 => colors.textSecondary,
      1 => colors.error,
      2 => colors.warning,
      _ => colors.success,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final OskPracticalSkillsChecklist checklist = _checklist;
    final int readiness = checklist.readinessPercent;
    final List<OskPracticalSkillItem> pending = checklist.skillsNeedingPractice;

    final List<OskPracticalSkillItem> visibleSkills =
        OskPracticalSkillsChecklist.mandatorySkills.where((
      OskPracticalSkillItem skill,
    ) {
      if (_selectedCategory != null && skill.category != _selectedCategory) {
        return false;
      }
      if (_onlyNeedsPractice &&
          checklist.levelValueFor(skill.id) >=
              OskPracticalSkillsChecklist.maxLevel) {
        return false;
      }
      return true;
    }).toList(growable: false);

    final Color readinessColor = readiness >= 85
        ? colors.success
        : readiness >= 50
            ? colors.warning
            : colors.primary;

    return Container(
      key: const Key('osk_practical_skills_checklist_card'),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: readinessColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.fact_check_rounded,
                  color: readinessColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.isInstructorMode
                          ? 'Karta Opanowania 20 Zadań Egzaminacyjnych (Ocena Instruktora)'
                          : 'Karta Opanowania 20 Zadań Egzaminacyjnych WORD',
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      checklist.readinessLabel,
                      key: const Key('osk_practical_readiness_label'),
                      style: AppTypography.titleMedium.copyWith(
                        color: readinessColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('osk_practical_checklist_toggle_expand'),
                tooltip: _isExpanded ? 'Zwiń listę' : 'Rozwiń listę',
                onPressed: () => setState(() => _isExpanded = !_isExpanded),
                icon: Icon(
                  _isExpanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: readiness / 100.0),
              duration:
                  reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double value, Widget? child) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: colors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(readinessColor),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _StatPill(
                label:
                    'Opanowane na WORD: ${checklist.masteredCount} / ${OskPracticalSkillsChecklist.totalSkillsCount}',
                color: colors.success,
                backgroundColor: colors.successSurface,
              ),
              _StatPill(
                label: 'Do przećwiczenia: ${pending.length}',
                color: pending.isEmpty ? colors.success : colors.warning,
                backgroundColor: pending.isEmpty
                    ? colors.successSurface
                    : colors.warningSurface,
              ),
              _StatPill(
                label: checklist.isInternalPracticalExamPassed
                    ? 'Egzamin wewn. praktyczny: ZDANY'
                    : 'Egzamin wewn. praktyczny: W TOKU',
                color: checklist.isInternalPracticalExamPassed
                    ? colors.success
                    : colors.textSecondary,
                backgroundColor: checklist.isInternalPracticalExamPassed
                    ? colors.successSurface
                    : colors.surfaceElevated,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Sekcja: Lista manewrów do przećwiczenia na ostatnich godzinach jazd
          Container(
            key: const Key('osk_practical_skills_to_practice_box'),
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: pending.isEmpty
                  ? colors.successSurface
                  : colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: pending.isEmpty
                    ? colors.success.withValues(alpha: 0.4)
                    : colors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      pending.isEmpty
                          ? Icons.verified_rounded
                          : Icons.tune_rounded,
                      size: 18,
                      color:
                          pending.isEmpty ? colors.success : colors.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pending.isEmpty
                            ? 'Wszystkie 20 zadań opanowane na poziom egzaminu WORD!'
                            : 'Manewry do przećwiczenia na ostatnich godzinach (${pending.length}):',
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (pending.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: pending.take(6).map((OskPracticalSkillItem item) {
                      final OskPracticalSkillLevel level =
                          checklist.levelFor(item.id);
                      final Color lvlColor =
                          _colorForLevel(level.value, colors);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: lvlColor.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          '${item.number}. ${item.titlePl} (${level.value}/3)',
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                  if (pending.length > 6) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      '+ ${pending.length - 6} kolejnych zadań poniżej (ocena 0–2)',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),

          if (_isExpanded) ...<Widget>[
            const SizedBox(height: 14),
            // Legenda skali 0..3
            Wrap(
              spacing: 10,
              runSpacing: 6,
              children: OskPracticalSkillLevel.values.map((
                OskPracticalSkillLevel lvl,
              ) {
                final Color c = _colorForLevel(lvl.value, colors);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        lvl.shortCode,
                        style: AppTypography.labelSmall.copyWith(
                          color: c,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      lvl.labelPl,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: 12),

            // Filtry kategorii + tylko do przećwiczenia
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  FilterChip(
                    key: const Key('osk_skills_filter_all'),
                    label: const Text('Wszystkie (20)'),
                    selected: _selectedCategory == null && !_onlyNeedsPractice,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = null;
                        _onlyNeedsPractice = false;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    key: const Key('osk_skills_filter_pending'),
                    label: Text('Do przećwiczenia (${pending.length})'),
                    selected: _onlyNeedsPractice,
                    onSelected: (bool v) {
                      setState(() => _onlyNeedsPractice = v);
                    },
                  ),
                  for (final OskPracticalSkillCategory cat
                      in OskPracticalSkillCategory.values) ...<Widget>[
                    const SizedBox(width: 8),
                    FilterChip(
                      key: Key('osk_skills_filter_${cat.name}'),
                      label: Text(cat.labelPl),
                      selected: _selectedCategory == cat,
                      onSelected: (bool selected) {
                        setState(() {
                          _selectedCategory = selected ? cat : null;
                        });
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Lista zadań z oceną 0..3
            for (int i = 0; i < visibleSkills.length; i++) ...<Widget>[
              _SkillRatingRow(
                skill: visibleSkills[i],
                currentLevel: checklist.levelValueFor(visibleSkills[i].id),
                onSelectLevel: (int level) =>
                    _updateSkill(visibleSkills[i].id, level),
                colorForLevel: (int level) => _colorForLevel(level, colors),
              ),
              if (i < visibleSkills.length - 1) const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;

  const _StatPill({
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SkillRatingRow extends StatelessWidget {
  final OskPracticalSkillItem skill;
  final int currentLevel;
  final ValueChanged<int> onSelectLevel;
  final Color Function(int level) colorForLevel;

  const _SkillRatingRow({
    required this.skill,
    required this.currentLevel,
    required this.onSelectLevel,
    required this.colorForLevel,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final OskPracticalSkillLevel levelEnum =
        OskPracticalSkillLevel.fromValue(currentLevel);
    final Color activeColor = colorForLevel(currentLevel);

    return Container(
      key: Key('osk_skill_row_${skill.number}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: currentLevel == 3
              ? colors.success.withValues(alpha: 0.45)
              : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: activeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${skill.number}',
                  style: AppTypography.labelMedium.copyWith(
                    color: activeColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      skill.titlePl,
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${skill.category.labelPl} • ${levelEnum.labelPl}',
                      style: AppTypography.labelSmall.copyWith(
                        color: activeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (skill.wordCriteriaPl != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        skill.wordCriteriaPl!,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: OskPracticalSkillLevel.values.map((
              OskPracticalSkillLevel lvl,
            ) {
              final bool isSelected = currentLevel == lvl.value;
              final Color btnColor = colorForLevel(lvl.value);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: lvl.value < 3 ? 6 : 0,
                  ),
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: 'Zadanie ${skill.number}: ${lvl.labelPl}',
                    child: InkWell(
                      key: Key('osk_skill_${skill.number}_level_${lvl.value}'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onSelectLevel(lvl.value),
                      child: Container(
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? btnColor.withValues(alpha: 0.18)
                              : colors.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? btnColor : colors.border,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          lvl.shortCode,
                          style: AppTypography.labelLarge.copyWith(
                            color: isSelected ? btnColor : colors.textSecondary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }
}
