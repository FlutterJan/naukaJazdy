import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/question_report_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wyświetla Bottom Sheet umożliwiający zgłoszenie uwagi do konkretnego pytania (`#ID`),
/// wybranie rodzaju problemu oraz skopiowanie lub wysłanie pełnej diagnostyki.
Future<QuestionReportDispatchResult?> showQuestionReportSheet(
  BuildContext context, {
  required int questionId,
  required String licenseCategory,
  required String thematicCategory,
  required String languageCode,
  String? mediaFileName,
  QuestionReportService? service,
}) {
  HapticService.lightImpact();
  return showModalBottomSheet<QuestionReportDispatchResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      SharedPreferences? providedPrefs;
      try {
        providedPrefs = ProviderScope.containerOf(
          context,
          listen: false,
        ).read(sharedPreferencesProvider);
      } catch (_) {}

      return QuestionReportSheet(
        questionId: questionId,
        licenseCategory: licenseCategory,
        thematicCategory: thematicCategory,
        languageCode: languageCode,
        mediaFileName: mediaFileName,
        providedPrefs: providedPrefs,
        service: service,
        parentMessenger: ScaffoldMessenger.maybeOf(context),
      );
    },
  );
}

class QuestionReportSheet extends StatefulWidget {
  final int questionId;
  final String licenseCategory;
  final String thematicCategory;
  final String languageCode;
  final String? mediaFileName;
  final SharedPreferences? providedPrefs;
  final QuestionReportService? service;
  final ScaffoldMessengerState? parentMessenger;

  const QuestionReportSheet({
    super.key,
    required this.questionId,
    required this.licenseCategory,
    required this.thematicCategory,
    required this.languageCode,
    this.mediaFileName,
    this.providedPrefs,
    this.service,
    this.parentMessenger,
  });

  @override
  State<QuestionReportSheet> createState() => _QuestionReportSheetState();
}

class _QuestionReportSheetState extends State<QuestionReportSheet> {
  QuestionIssueType _selectedIssue = QuestionIssueType.videoNotLoading;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;

  QuestionReportService get _service =>
      widget.service ?? QuestionReportService.instance;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  QuestionDiagnosticPayload _buildPayload() {
    return QuestionDiagnosticPayload(
      questionId: widget.questionId,
      issueType: _selectedIssue,
      licenseCategory: widget.licenseCategory,
      thematicCategory: widget.thematicCategory,
      languageCode: widget.languageCode,
      mediaFileName: widget.mediaFileName,
      appVersion: QuestionReportService.defaultAppVersion,
      comment: _commentController.text,
      createdAt: DateTime.now(),
    );
  }

  Future<void> _copyDiagnostics() async {
    HapticService.selectionClick();
    final payload = _buildPayload();
    await Clipboard.setData(ClipboardData(text: payload.toDiagnosticText()));
    if (!mounted) return;
    final messenger = widget.parentMessenger ?? ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          T.tf(
            'Skopiowano diagnostykę pytania #{id} do schowka.',
            <String, Object?>{'id': widget.questionId},
          ),
        ),
      ),
    );
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;
    HapticService.mediumImpact();
    setState(() => _isSubmitting = true);

    try {
      final payload = _buildPayload();
      final result = await _service.submitReport(
        payload,
        prefs: widget.providedPrefs,
      );

      if (!result.sentViaEmail && !result.sentViaWebhook) {
        await Clipboard.setData(ClipboardData(text: result.diagnosticText));
      }
      if (!mounted) return;
      final messenger =
          widget.parentMessenger ?? ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop(result);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            (result.sentViaEmail || result.sentViaWebhook)
                ? T.tf(
                    'Zapisano zgłoszenie dla pytania #{id}. Dziękujemy za pomoc!',
                    <String, Object?>{'id': widget.questionId},
                  )
                : T.tf(
                    'Zapisano zgłoszenie #{id} i skopiowano diagnostykę do schowka.',
                    <String, Object?>{'id': widget.questionId},
                  ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final double viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final bool stackActions = MediaQuery.textScalerOf(context).scale(1.0) >= 1.4;

    return SingleChildScrollView(
      key: const Key('question_report_sheet'),
      padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + viewInsetsBottom),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      CupertinoIcons.flag_fill,
                      color: colors.error,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      T.tf(
                        'Zgłoś uwagę do pytania #{id}',
                        <String, Object?>{'id': widget.questionId},
                      ),
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                T.t(
                  'Wybierz rodzaj problemu, abyśmy mogli szybko poprawić treść pytania lub multimedia.',
                ),
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                T.t('Wybierz rodzaj zgłoszenia'),
                style: AppTypography.labelLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final issue in QuestionIssueType.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: _selectedIssue == issue
                        ? colors.primary.withValues(alpha: 0.08)
                        : colors.card,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      key: Key('report_issue_${issue.name}'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticService.selectionClick();
                        setState(() => _selectedIssue = issue);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _selectedIssue == issue
                                ? colors.primary
                                : colors.border,
                            width: _selectedIssue == issue ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                T.t(issue.labelKey),
                                style: AppTypography.bodyMedium.copyWith(
                                  color: _selectedIssue == issue
                                      ? colors.primary
                                      : colors.textPrimary,
                                  fontWeight: _selectedIssue == issue
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            Icon(
                              _selectedIssue == issue
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.circle,
                              color: _selectedIssue == issue
                                  ? colors.primary
                                  : colors.border,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              TextField(
                key: const Key('report_comment_input'),
                controller: _commentController,
                maxLines: 2,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: T.t('Dodatkowy opis (opcjonalnie)'),
                  hintText: T.t('Opisz krótko, co wymaga poprawy...'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                key: const Key('report_diagnostics_preview'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.border.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      T.t('Diagnostyka zgłoszenia'),
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID: #${widget.questionId} • '
                      '${T.tf('Kategoria: Kat. {code}', <String, Object?>{'code': widget.licenseCategory})} • '
                      '${T.tf('Wersja aplikacji: {version}', const <String, Object?>{'version': QuestionReportService.defaultAppVersion})}',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (stackActions)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('report_copy_diagnostics_button'),
                      onPressed: _isSubmitting ? null : _copyDiagnostics,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(CupertinoIcons.doc_on_doc, size: 18),
                      label: Text(
                        T.t('Kopiuj diagnostykę'),
                        softWrap: true,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const Key('report_submit_button'),
                      onPressed: _isSubmitting ? null : _submitReport,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(CupertinoIcons.paperplane_fill, size: 18),
                      label: Text(
                        T.t('Wyślij zgłoszenie'),
                        softWrap: true,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('report_copy_diagnostics_button'),
                        onPressed: _isSubmitting ? null : _copyDiagnostics,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(CupertinoIcons.doc_on_doc, size: 18),
                        label: Text(
                          T.t('Kopiuj diagnostykę'),
                          softWrap: true,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('report_submit_button'),
                        onPressed: _isSubmitting ? null : _submitReport,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          CupertinoIcons.paperplane_fill,
                          size: 18,
                        ),
                        label: Text(
                          T.t('Wyślij zgłoszenie'),
                          softWrap: true,
                          textAlign: TextAlign.center,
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
}
