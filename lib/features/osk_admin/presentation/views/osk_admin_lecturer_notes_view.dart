import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_lecturer_note_widgets.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_lecturer_note_override_service.dart';

/// Widok zarządzania Wskazówkami Wykładowcy OSK do pytań egzaminacyjnych
/// w Panelu Administracyjnym OSK.
class OskAdminLecturerNotesView extends StatefulWidget {
  final OskAdminState adminState;
  final OskLecturerNoteOverrideService? service;

  const OskAdminLecturerNotesView({
    super.key,
    required this.adminState,
    this.service,
  });

  @override
  State<OskAdminLecturerNotesView> createState() =>
      _OskAdminLecturerNotesViewState();
}

class _OskAdminLecturerNotesViewState extends State<OskAdminLecturerNotesView> {
  final TextEditingController _questionQueryController =
      TextEditingController();
  bool _showPresets = true;

  OskLecturerNoteOverrideService get _service =>
      widget.service ?? OskLecturerNoteOverrideService.instance;

  String get _effectiveSchoolId {
    final String? branchId = widget.adminState.activeBranchId?.trim();
    if (branchId != null && branchId.isNotEmpty) {
      return branchId;
    }
    return widget.adminState.school.schoolCode.trim();
  }

  @override
  void initState() {
    super.initState();
    _service.ensureInitialized();
    _syncRemoteBinding();
  }

  @override
  void didUpdateWidget(covariant OskAdminLecturerNotesView oldWidget) {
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
    final String schoolId = _effectiveSchoolId;
    if (schoolId.isEmpty) return;
    _service.bindSchool(
      schoolId: schoolId,
      schoolName: widget.adminState.school.schoolName,
      authorUid: widget.adminState.authenticatedUid,
    );
  }

  @override
  void dispose() {
    _questionQueryController.dispose();
    super.dispose();
  }

  List<QuestionModel> _searchMatchingQuestions(String rawQuery) {
    final String q = rawQuery.trim();
    if (q.isEmpty) return const <QuestionModel>[];
    final List<QuestionModel> all = QuestionRepository.instance.allQuestions;
    if (all.isEmpty) return const <QuestionModel>[];

    final String stripped = q.startsWith('#') ? q.substring(1).trim() : q;
    final int? parsedId = int.tryParse(stripped);
    if (parsedId != null) {
      final QuestionModel? exact =
          QuestionRepository.instance.getByOfficialQuestionNumber(parsedId);
      if (exact != null) return <QuestionModel>[exact];
    }

    final String lower = stripped.toLowerCase();
    return all
        .where(
          (QuestionModel item) =>
              item.id.toString().contains(stripped) ||
              item.getQuestion('pl').toLowerCase().contains(lower),
        )
        .take(8)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final String schoolId = _effectiveSchoolId;
    final String schoolName = widget.adminState.school.schoolName;
    final String authorName =
        widget.adminState.school.leadInstructorName.trim().isNotEmpty
            ? widget.adminState.school.leadInstructorName.trim()
            : 'Wykładowca OSK';

    return ListenableBuilder(
      listenable: _service,
      builder: (BuildContext context, _) {
        final List<OskLecturerNoteOverride> allNotes =
            _service.getNotesForSchool(
          schoolId,
          schoolName: schoolName,
          includePresets: _showPresets,
        );
        final int customCount = allNotes.where((n) => !n.isPreset).length;
        final List<QuestionModel> searchResults =
            _searchMatchingQuestions(_questionQueryController.text);
        final int? directQuestionId = int.tryParse(
          _questionQueryController.text.trim().replaceFirst('#', ''),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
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
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '👨‍🏫 Wskazówki Wykładowcy OSK do Pytań Ministerstwa',
                              style: AppTypography.titleLarge.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Dodaj lokalne przykłady skrzyżowań WORD i własne komentarze eksperckie. Pojawią się w złotej ramce u wszystkich kursantów $schoolName.',
                              style: AppTypography.bodyMedium.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          'Własne: $customCount • Wzorcowe: ${OskLecturerNoteOverrideService.presetExpertNotes.length}',
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          key: const Key('osk_admin_lecturer_search_field'),
                          controller: _questionQueryController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search_rounded),
                            labelText:
                                'Wpisz numer pytania (np. #99, 600) lub fragment treści',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (directQuestionId != null && directQuestionId > 0)
                        OskAddLecturerNoteButton(
                          questionId: directQuestionId,
                          service: _service,
                          schoolIdOverride: schoolId,
                          schoolNameOverride: schoolName,
                          authorNameOverride: authorName,
                        ),
                    ],
                  ),
                  if (searchResults.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ...searchResults.map(
                      (QuestionModel q) => Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Pytanie #${q.id} (${q.points} pkt)',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    q.getQuestion('pl'),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            OskAddLecturerNoteButton(
                              questionId: q.id,
                              service: _service,
                              schoolIdOverride: schoolId,
                              schoolNameOverride: schoolName,
                              authorNameOverride: authorName,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Aktywne wskazówki wykładowcy (${allNotes.length})',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                FilterChip(
                  label: const Text('Pokaż 25 wzorcowych wskazówek OSK'),
                  selected: _showPresets,
                  onSelected: (bool v) => setState(() => _showPresets = v),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...allNotes.map(
              (OskLecturerNoteOverride note) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          'Pytanie #${note.questionId}',
                          style: AppTypography.labelLarge.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        OskAddLecturerNoteButton(
                          questionId: note.questionId,
                          service: _service,
                          schoolIdOverride: schoolId,
                          schoolNameOverride: schoolName,
                          authorNameOverride: authorName,
                        ),
                      ],
                    ),
                    OskLecturerNoteGoldCard(
                      questionId: note.questionId,
                      service: _service,
                      schoolIdOverride: schoolId,
                      schoolNameOverride: schoolName,
                      includePresets: _showPresets,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
