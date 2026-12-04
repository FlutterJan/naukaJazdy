import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_lecturer_note_override_service.dart';

/// Wyróżniona złotą ramką karta z komentarzem eksperckim wykładowcy OSK,
/// wyświetlana u kursantów bezpośrednio nad standardowym wyjaśnieniem.
class OskLecturerNoteGoldCard extends StatelessWidget {
  final int questionId;
  final bool isVisible;
  final OskLecturerNoteOverrideService? service;
  final String? schoolIdOverride;
  final String? schoolNameOverride;
  final bool includePresets;
  final VoidCallback? onEditPressed;

  const OskLecturerNoteGoldCard({
    super.key,
    required this.questionId,
    this.isVisible = true,
    this.service,
    this.schoolIdOverride,
    this.schoolNameOverride,
    this.includePresets = true,
    this.onEditPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();

    final OskLecturerNoteOverrideService effectiveService =
        service ?? OskLecturerNoteOverrideService.instance;
    if (service == null && FirebaseBootstrap.isAvailable) {
      final OskActiveSchoolContext ctx =
          OskLecturerNoteOverrideService.resolveActiveSchoolContext(
        overrideSchoolId: schoolIdOverride,
        overrideSchoolName: schoolNameOverride,
      );
      if (ctx.hasLinkedSchool) {
        effectiveService.bindSchool(
          schoolId: ctx.schoolId,
          schoolName: ctx.schoolName,
        );
      }
    }

    return ListenableBuilder(
      listenable: effectiveService,
      builder: (BuildContext context, _) {
        final OskActiveSchoolContext schoolCtx =
            OskLecturerNoteOverrideService.resolveActiveSchoolContext(
          overrideSchoolId: schoolIdOverride,
          overrideSchoolName: schoolNameOverride,
        );
        final OskLecturerNoteOverride? note =
            effectiveService.getNoteForQuestion(
          questionId: questionId,
          schoolId: schoolCtx.schoolId,
          schoolName: schoolCtx.schoolName,
          includePresets: includePresets,
        );
        if (note == null) {
          return const SizedBox.shrink();
        }

        final AppColorExtension colors = context.appColors;
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
        final Color goldBorder =
            isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
        final Color goldSurface =
            isDark ? const Color(0xFF271C08) : const Color(0xFFFFFBEB);
        final Color goldBadgeBg =
            isDark ? const Color(0xFF452B06) : const Color(0xFFFEF3C7);
        final Color goldTitleColor =
            isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);

        return AnimatedOpacity(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          opacity: 1.0,
          child: Container(
            key: Key('osk_lecturer_note_gold_card_$questionId'),
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: goldSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: goldBorder,
                width: 1.8,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: goldBorder.withValues(alpha: isDark ? 0.18 : 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '👨‍🏫 Wskazówka Wykładowcy z Twojej Szkoły Jazdy (${note.schoolName}):',
                        style: AppTypography.labelLarge.copyWith(
                          color: goldTitleColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (onEditPressed != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Edytuj wskazówkę wykładowcy OSK',
                        onPressed: onEditPressed,
                        icon: Icon(
                          Icons.edit_note_rounded,
                          size: 20,
                          color: goldTitleColor,
                        ),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  note.noteText,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: goldBadgeBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: goldBorder.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        note.isPreset
                            ? 'Wzorcowa wskazówka OSK'
                            : 'Własna notatka OSK',
                        style: AppTypography.labelSmall.copyWith(
                          color: goldTitleColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (note.cityWordHint != null &&
                        note.cityWordHint!.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          '📍 ${note.cityWordHint}',
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    Text(
                      'Autor: ${note.authorName}',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Przycisk dla wykładowcy / instruktora OSK pozwalający dodać lub edytować
/// wskazówkę ekspercką do bieżącego pytania.
class OskAddLecturerNoteButton extends StatelessWidget {
  final int questionId;
  final OskLecturerNoteOverrideService? service;
  final String? schoolIdOverride;
  final String? schoolNameOverride;
  final String? authorNameOverride;
  final VoidCallback? onSaved;

  const OskAddLecturerNoteButton({
    super.key,
    required this.questionId,
    this.service,
    this.schoolIdOverride,
    this.schoolNameOverride,
    this.authorNameOverride,
    this.onSaved,
  });

  @override
  Widget build(BuildContext context) {
    final OskLecturerNoteOverrideService effectiveService =
        service ?? OskLecturerNoteOverrideService.instance;
    if (service == null && FirebaseBootstrap.isAvailable) {
      final OskActiveSchoolContext ctx =
          OskLecturerNoteOverrideService.resolveActiveSchoolContext(
        overrideSchoolId: schoolIdOverride,
        overrideSchoolName: schoolNameOverride,
      );
      if (ctx.hasLinkedSchool) {
        effectiveService.bindSchool(
          schoolId: ctx.schoolId,
          schoolName: ctx.schoolName,
        );
      }
    }

    return ListenableBuilder(
      listenable: effectiveService,
      builder: (BuildContext context, _) {
        final OskActiveSchoolContext schoolCtx =
            OskLecturerNoteOverrideService.resolveActiveSchoolContext(
          overrideSchoolId: schoolIdOverride,
          overrideSchoolName: schoolNameOverride,
        );
        final OskLecturerNoteOverride? customNote =
            effectiveService.getNoteForQuestion(
          questionId: questionId,
          schoolId: schoolCtx.schoolId,
          schoolName: schoolCtx.schoolName,
          includePresets: false,
        );
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final Color goldAccent =
            isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309);
        final Color goldBg =
            isDark ? const Color(0xFF271C08) : const Color(0xFFFFFBEB);

        return OutlinedButton.icon(
          key: Key('osk_add_lecturer_note_btn_$questionId'),
          onPressed: () async {
            HapticService.selectionClick();
            final bool changed = await showOskLecturerNoteEditorDialog(
              context,
              questionId: questionId,
              service: effectiveService,
              schoolIdOverride: schoolCtx.schoolId,
              schoolNameOverride: schoolCtx.schoolName,
              authorNameOverride:
                  authorNameOverride ?? schoolCtx.defaultAuthorName,
            );
            if (changed) {
              onSaved?.call();
            }
          },
          icon: Icon(
            customNote != null
                ? Icons.edit_note_rounded
                : Icons.add_comment_outlined,
            size: 18,
            color: goldAccent,
          ),
          label: Text(
            customNote != null
                ? '✏️ Edytuj wskazówkę wykładowcy OSK'
                : '➕ Dodaj wskazówkę wykładowcy OSK do tego pytania',
            style: AppTypography.labelMedium.copyWith(
              color: goldAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: goldBg,
            side: BorderSide(color: goldAccent.withValues(alpha: 0.65)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
        );
      },
    );
  }
}

/// Otwiera dialog edycji lub dodania autorskiej wskazówki wykładowcy OSK
/// dla pytania [questionId]. Zwraca `true`, jeśli zapisano lub usunięto notatkę.
Future<bool> showOskLecturerNoteEditorDialog(
  BuildContext context, {
  required int questionId,
  OskLecturerNoteOverrideService? service,
  String? schoolIdOverride,
  String? schoolNameOverride,
  String? authorNameOverride,
}) async {
  final OskLecturerNoteOverrideService effectiveService =
      service ?? OskLecturerNoteOverrideService.instance;
  await effectiveService.ensureInitialized();

  final OskActiveSchoolContext schoolCtx =
      OskLecturerNoteOverrideService.resolveActiveSchoolContext(
    overrideSchoolId: schoolIdOverride,
    overrideSchoolName: schoolNameOverride,
  );
  final OskLecturerNoteOverride? existingCustom =
      effectiveService.getNoteForQuestion(
    questionId: questionId,
    schoolId: schoolCtx.schoolId,
    schoolName: schoolCtx.schoolName,
    includePresets: false,
  );
  final OskLecturerNoteOverride? existingAny =
      effectiveService.getNoteForQuestion(
    questionId: questionId,
    schoolId: schoolCtx.schoolId,
    schoolName: schoolCtx.schoolName,
    includePresets: true,
  );

  if (!context.mounted) return false;

  final bool? result = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _OskLecturerNoteEditorDialog(
        questionId: questionId,
        service: effectiveService,
        schoolCtx: schoolCtx,
        existingCustom: existingCustom,
        initialNoteText: existingCustom?.noteText ?? existingAny?.noteText ?? '',
        initialCityHint: existingCustom?.cityWordHint ??
            existingAny?.cityWordHint ??
            (schoolCtx.city != 'Polska' ? 'WORD ${schoolCtx.city}' : ''),
        initialAuthorName: existingCustom?.authorName ??
            authorNameOverride ??
            schoolCtx.defaultAuthorName,
      );
    },
  );

  return result ?? false;
}

class _OskLecturerNoteEditorDialog extends StatefulWidget {
  final int questionId;
  final OskLecturerNoteOverrideService service;
  final OskActiveSchoolContext schoolCtx;
  final OskLecturerNoteOverride? existingCustom;
  final String initialNoteText;
  final String initialCityHint;
  final String initialAuthorName;

  const _OskLecturerNoteEditorDialog({
    required this.questionId,
    required this.service,
    required this.schoolCtx,
    required this.existingCustom,
    required this.initialNoteText,
    required this.initialCityHint,
    required this.initialAuthorName,
  });

  @override
  State<_OskLecturerNoteEditorDialog> createState() =>
      _OskLecturerNoteEditorDialogState();
}

class _OskLecturerNoteEditorDialogState
    extends State<_OskLecturerNoteEditorDialog> {
  late final TextEditingController _noteController;
  late final TextEditingController _cityController;
  late final TextEditingController _authorController;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.initialNoteText);
    _cityController = TextEditingController(text: widget.initialCityHint);
    _authorController = TextEditingController(text: widget.initialAuthorName);
  }

  @override
  void dispose() {
    _noteController.dispose();
    _cityController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return FocusTraversalGroup(
      child: AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.border),
        ),
        title: Text(
          '👨‍🏫 Wskazówka Wykładowcy OSK (Pytanie #${widget.questionId})',
          style: AppTypography.titleMedium.copyWith(
            color: colors.textPrimary,
          ),
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Szkoła jazdy: ${widget.schoolCtx.schoolName} (${widget.schoolCtx.schoolId}). Notatka pojawi się w złotej ramce nad standardowym wyjaśnieniem u wszystkich kursantów Twojego OSK.',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('osk_lecturer_note_text_field'),
                  controller: _noteController,
                  maxLines: 4,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Treść wskazówki eksperckiej OSK *',
                    hintText:
                        'Np. Uwaga! Takie samo skrzyżowanie z łamanym pierwszeństwem mamy we Wrocławiu przy ul. Bardzkiej obok WORD-u!',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('osk_lecturer_note_city_field'),
                  controller: _cityController,
                  decoration: const InputDecoration(
                    labelText: 'Lokalizacja / WORD (opcjonalnie)',
                    hintText: 'Np. WORD Wrocław – ul. Bardzka',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('osk_lecturer_note_author_field'),
                  controller: _authorController,
                  decoration: const InputDecoration(
                    labelText: 'Autor wskazówki (wykładowca/instruktor)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_validationError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _validationError!,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: <Widget>[
          if (widget.existingCustom != null)
            TextButton.icon(
              key: const Key('osk_lecturer_note_delete_btn'),
              onPressed: () async {
                await widget.service.deleteNote(
                  schoolId: widget.schoolCtx.schoolId,
                  questionId: widget.questionId,
                );
                if (context.mounted) {
                  Navigator.of(context).pop(true);
                }
              },
              icon: Icon(Icons.delete_outline, color: colors.error),
              label: Text(
                'Usuń własną notatkę',
                style: TextStyle(color: colors.error),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton.icon(
            key: const Key('osk_lecturer_note_save_btn'),
            onPressed: () async {
              if (_noteController.text.trim().isEmpty) {
                setState(() {
                  _validationError =
                      'Wpisz treść wskazówki wykładowcy OSK przed zapisem.';
                });
                return;
              }
              await widget.service.upsertNote(
                schoolId: widget.schoolCtx.schoolId,
                schoolName: widget.schoolCtx.schoolName,
                questionId: widget.questionId,
                noteText: _noteController.text,
                authorName: _authorController.text,
                cityWordHint: _cityController.text,
              );
              if (context.mounted) {
                Navigator.of(context).pop(true);
              }
            },
            icon: const Icon(Icons.save_rounded),
            label: const Text('Zapisz wskazówkę OSK'),
          ),
        ],
      ),
    );
  }
}
