import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_protocol_generator.dart';
import 'package:nauka_jazdy/features/osk/services/osk_internal_exam_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_pdf_document_generator.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Ekran podglądu i eksportu Oficjalnego Protokołu Egzaminu Wewnętrznego OSK (A4)
/// wraz z Raportem Diagnostycznym AI dla Instruktora Jazdy Praktycznej.
class OskExamProtocolScreen extends ConsumerStatefulWidget {
  final OskExamProtocolDocument? document;
  final OskStudentCourseProgress? progress;
  final OskInternalExamAttemptRecord? attempt;
  final LicenseCategory? category;
  final Map<int, QuestionModel>? questionsById;
  final Future<void> Function(String text, String subject)? onShareText;
  final Future<void> Function(String html, String fileName)? onExportHtml;
  final Future<void> Function(Uint8List pdfBytes, String fileName)? onExportPdf;
  final Future<void> Function(Uint8List pdfBytes, String fileName)? onSharePdf;
  final OskPdfDocumentGenerator? pdfGenerator;

  const OskExamProtocolScreen({
    super.key,
    this.document,
    this.progress,
    this.attempt,
    this.category,
    this.questionsById,
    this.onShareText,
    this.onExportHtml,
    this.onExportPdf,
    this.onSharePdf,
    this.pdfGenerator,
  });

  @override
  ConsumerState<OskExamProtocolScreen> createState() =>
      _OskExamProtocolScreenState();
}

class _OskExamProtocolScreenState extends ConsumerState<OskExamProtocolScreen> {
  static const OskExamProtocolGenerator _generator =
      OskExamProtocolGenerator();

  OskExamProtocolDocument? _resolvedDocument;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _resolveDocument();
  }

  @override
  void didUpdateWidget(covariant OskExamProtocolScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document != widget.document ||
        oldWidget.attempt != widget.attempt ||
        oldWidget.progress != widget.progress) {
      _resolveDocument();
    }
  }

  void _resolveDocument() {
    if (widget.document != null) {
      _resolvedDocument = widget.document;
      return;
    }

    final OskStudentCourseProgress effectiveProgress =
        widget.progress ?? OskCourseRepository.instance.progress;
    final OskInternalExamAttemptRecord? effectiveAttempt = widget.attempt ??
        (effectiveProgress.internalExamAttempts.isNotEmpty
            ? effectiveProgress.internalExamAttempts.first
            : null);

    if (effectiveAttempt == null) {
      _resolvedDocument = null;
      return;
    }

    final LicenseCategory effectiveCategory =
        widget.category ?? ref.read(appSettingsProvider).licenseCategory;

    Map<int, QuestionModel> questionMap =
        widget.questionsById ?? const <int, QuestionModel>{};
    if (questionMap.isEmpty && QuestionRepository.instance.isInitialized) {
      questionMap = <int, QuestionModel>{
        for (final QuestionModel q in QuestionRepository.instance.allQuestions)
          q.id: q,
      };
    }

    _resolvedDocument = _generator.generate(
      progress: effectiveProgress,
      attempt: effectiveAttempt,
      category: effectiveCategory,
      questionsById: questionMap,
    );
  }

  Future<void> _copyPlainText(OskExamProtocolDocument doc) async {
    final String text = _generator.formatPlainText(doc);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Skopiowano pełny protokół OSK i raport dla instruktora do schowka.',
        ),
      ),
    );
  }

  Future<void> _shareProtocol(OskExamProtocolDocument doc) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final String text = _generator.formatPlainText(doc);
      final String subject =
          'Protokół Egzaminu Wewnętrznego OSK ${doc.protocolId} – ${doc.studentFullName}';
      if (widget.onShareText != null) {
        await widget.onShareText!(text, subject);
      } else {
        await SharePlus.instance.share(
          ShareParams(text: text, subject: subject),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  OskPdfDocumentGenerator get _pdfGenerator =>
      widget.pdfGenerator ?? const OskPdfDocumentGenerator();

  Future<void> _exportPdfA4(OskExamProtocolDocument doc) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final Uint8List pdfBytes =
          await _pdfGenerator.generateExamProtocolPdf(doc);
      final String fileName = '${doc.protocolId}_protokol_A4.pdf';
      if (widget.onExportPdf != null) {
        await widget.onExportPdf!(pdfBytes, fileName);
      } else {
        await Printing.layoutPdf(
          name: fileName,
          format: PdfPageFormat.a4,
          onLayout: (PdfPageFormat _) async => pdfBytes,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Przygotowano protokół PDF A4 ($fileName).'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nie udało się wygenerować PDF A4: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _sharePdfA4(OskExamProtocolDocument doc) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final Uint8List pdfBytes =
          await _pdfGenerator.generateExamProtocolPdf(doc);
      final String fileName = '${doc.protocolId}_protokol_A4.pdf';
      if (widget.onSharePdf != null) {
        await widget.onSharePdf!(pdfBytes, fileName);
      } else {
        await Printing.sharePdf(bytes: pdfBytes, filename: fileName);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nie udało się udostępnić PDF A4: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _exportHtmlA4(OskExamProtocolDocument doc) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final String html = _generator.generatePrintableHtml(doc);
      final String fileName = '${doc.protocolId}_protokol_A4.html';
      if (widget.onExportHtml != null) {
        await widget.onExportHtml!(html, fileName);
      } else {
        final XFile htmlFile = XFile.fromData(
          Uint8List.fromList(utf8.encode(html)),
          mimeType: 'text/html',
          name: fileName,
        );
        await SharePlus.instance.share(
          ShareParams(
            files: <XFile>[htmlFile],
            subject: 'Protokół A4 do druku (${doc.protocolId})',
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Wygenerowano arkusz A4 HTML ($fileName) gotowy do wydruku (Ctrl+P / Cmd+P).',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final OskExamProtocolDocument? doc = _resolvedDocument;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
        if (doc != null)
          const SingleActivator(LogicalKeyboardKey.keyC, control: true): () =>
              _copyPlainText(doc),
        if (doc != null)
          const SingleActivator(LogicalKeyboardKey.keyC, meta: true): () =>
              _copyPlainText(doc),
      },
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.card,
          foregroundColor: colors.textPrimary,
          elevation: 0,
          title: const Text('Protokół Egzaminu Wewnętrznego OSK'),
          actions: doc == null
              ? null
              : <Widget>[
                  IconButton(
                    key: const Key('protocol_copy_button'),
                    tooltip: 'Kopiuj protokół do schowka',
                    onPressed: _isBusy ? null : () => _copyPlainText(doc),
                    icon: const Icon(Icons.copy_rounded),
                  ),
                  IconButton(
                    key: const Key('protocol_share_button'),
                    tooltip: 'Udostępnij protokół',
                    onPressed: _isBusy ? null : () => _shareProtocol(doc),
                    icon: const Icon(Icons.share_rounded),
                  ),
                  if (isDesktop)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: OutlinedButton.icon(
                        key: const Key('protocol_export_html_button'),
                        onPressed: _isBusy ? null : () => _exportHtmlA4(doc),
                        icon: const Icon(Icons.code_rounded, size: 18),
                        label: const Text('HTML A4'),
                      ),
                    )
                  else
                    IconButton(
                      key: const Key('protocol_export_html_button'),
                      tooltip: 'Eksportuj HTML A4',
                      onPressed: _isBusy ? null : () => _exportHtmlA4(doc),
                      icon: const Icon(Icons.code_rounded),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilledButton.icon(
                      key: const Key('protocol_print_pdf_button'),
                      onPressed: _isBusy ? null : () => _exportPdfA4(doc),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                      label: Text(
                        isDesktop ? 'Drukuj / Zapisz PDF A4' : 'PDF A4',
                      ),
                    ),
                  ),
                ],
        ),
        body: doc == null
            ? _buildEmptyState(colors)
            : SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 16,
                    vertical: 20,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildProtocolA4Sheet(context, colors, doc, isDesktop),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            alignment: WrapAlignment.end,
                            children: <Widget>[
                              OutlinedButton.icon(
                                key: const Key('protocol_share_pdf_button'),
                                onPressed:
                                    _isBusy ? null : () => _sharePdfA4(doc),
                                icon: const Icon(Icons.share_outlined, size: 18),
                                label: const Text('Udostępnij PDF A4'),
                              ),
                              FilledButton.icon(
                                key: const Key('protocol_sheet_print_pdf_button'),
                                onPressed:
                                    _isBusy ? null : () => _exportPdfA4(doc),
                                icon: const Icon(
                                  Icons.picture_as_pdf_outlined,
                                  size: 18,
                                ),
                                label: const Text('Drukuj / Zapisz PDF A4'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _buildInstructorDiagnosticCard(colors, doc),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildEmptyState(AppColorExtension colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.description_outlined,
                size: 48,
                color: colors.textSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                'Brak zapisanego egzaminu wewnętrznego',
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Aby wygenerować oficjalny protokół A4 dla OSK i Starostwa, ukończ najpierw Oficjalny Egzamin Wewnętrzny Teoretyczny.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProtocolA4Sheet(
    BuildContext context,
    AppColorExtension colors,
    OskExamProtocolDocument doc,
    bool isDesktop,
  ) {
    return Container(
      key: const Key('osk_protocol_a4_sheet'),
      padding: EdgeInsets.all(isDesktop ? 28 : 16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Nagłówek urzędowy dokumentacji OSK
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      OskExamProtocolDocument.officialLegalHeader,
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ośrodek: ${doc.oskSchoolName} (${doc.oskAccessCode})',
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
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      doc.protocolId,
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'SHA-256: ${doc.checksum}',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: colors.border, height: 1),
          const SizedBox(height: 16),

          // Sekcja I
          _buildSectionHeader(
            colors,
            'Sekcja I — Dane Ośrodka i Osoby Szkolonej',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: <Widget>[
              _buildMetaPair(colors, 'Nazwa OSK', doc.oskSchoolName),
              _buildMetaPair(colors, 'Imię i Nazwisko', doc.studentFullName),
              _buildMetaPair(colors, 'Numer PKK', doc.pkkNumber),
              _buildMetaPair(colors, 'Kategoria', doc.licenseCategoryCode),
              _buildMetaPair(
                colors,
                'Rozpoczęcie',
                _formatDateTime(doc.startedAt),
              ),
              _buildMetaPair(
                colors,
                'Zakończenie',
                _formatDateTime(doc.completedAt),
              ),
              _buildMetaPair(
                colors,
                'Czas trwania',
                _formatDuration(doc.durationSeconds),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Sekcja II
          _buildSectionHeader(
            colors,
            'Sekcja II — Podsumowanie Szkolenia Teoretycznego (E-Learning)',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: <Widget>[
              _buildMetaPair(
                colors,
                'Zaliczone moduły',
                '${doc.completedModulesCount} / ${doc.totalModulesCount} modułów',
              ),
              _buildMetaPair(
                colors,
                'Wymiar godzinowy',
                '${doc.completedLegalHours} / ${doc.requiredLegalHours} godz. lekcyjnych',
              ),
              _buildMetaPair(
                colors,
                'Średni wynik testów',
                '${doc.averageQuizScorePercent}%',
              ),
              _buildMetaPair(
                colors,
                'Czas nauki e-kursu',
                _formatDuration(doc.totalActiveStudySeconds),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Sekcja III
          _buildSectionHeader(
            colors,
            'Sekcja III — Wynik Egzaminu Wewnętrznego',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: <Widget>[
              _buildMetaPair(
                colors,
                'Uzyskana liczba punktów',
                '${doc.formattedScore} (min. ${doc.passingScore} pkt)',
              ),
              _buildMetaPair(
                colors,
                'Część podstawowa (1–20)',
                '${doc.basicCorrectCount} / ${doc.basicTotalCount} poprawnych',
              ),
              _buildMetaPair(
                colors,
                'Część specjalistyczna (21–32)',
                '${doc.specializedCorrectCount} / ${doc.specializedTotalCount} poprawnych',
              ),
              _buildMetaPair(
                colors,
                'Rzetelność sesji',
                doc.integrityVerificationSummary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: doc.passed
                  ? colors.success.withValues(alpha: 0.12)
                  : colors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: doc.passed ? colors.success : colors.error,
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  doc.passed
                      ? Icons.verified_rounded
                      : Icons.cancel_outlined,
                  color: doc.passed ? colors.success : colors.error,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Wynik końcowy: ${doc.resultStatement}',
                    style: AppTypography.titleSmall.copyWith(
                      color: doc.passed ? colors.success : colors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Sekcja IV
          _buildSectionHeader(
            colors,
            'Sekcja IV — Wykaz wylosowanych pytań (${doc.questionRows.length})',
          ),
          const SizedBox(height: 10),
          _buildQuestionsTable(colors, doc.questionRows),
          const SizedBox(height: 20),

          // Sekcja V
          _buildSectionHeader(colors, 'Sekcja V — Podpisy i Pieczęć'),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                child: _buildSignatureBox(colors, doc.studentSignatureLabel),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: _buildSignatureBox(colors, doc.instructorSignatureLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionsTable(
    AppColorExtension colors,
    List<OskProtocolQuestionRow> rows,
  ) {
    return Container(
      key: const Key('osk_protocol_questions_table'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 38,
          dataRowMinHeight: 34,
          dataRowMaxHeight: 40,
          columnSpacing: 18,
          headingRowColor: WidgetStateProperty.all(colors.surfaceElevated),
          columns: const <DataColumn>[
            DataColumn(label: Text('Lp.')),
            DataColumn(label: Text('Nr pytania')),
            DataColumn(label: Text('Część')),
            DataColumn(label: Text('Waga')),
            DataColumn(label: Text('Odp. kursanta')),
            DataColumn(label: Text('Odp. prawidłowa')),
            DataColumn(label: Text('Status')),
          ],
          rows: rows.map((OskProtocolQuestionRow row) {
            return DataRow(
              cells: <DataCell>[
                DataCell(Text('${row.index}')),
                DataCell(Text(row.officialNumber)),
                DataCell(Text(row.partCode)),
                DataCell(Text('${row.points} pkt')),
                DataCell(Text(row.displayStudentAnswer)),
                DataCell(Text(row.displayCorrectAnswer)),
                DataCell(
                  Text(
                    row.statusSymbol,
                    style: AppTypography.labelLarge.copyWith(
                      color: row.isCorrect ? colors.success : colors.error,
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildInstructorDiagnosticCard(
    AppColorExtension colors,
    OskExamProtocolDocument doc,
  ) {
    final OskInstructorDiagnosticReport report = doc.instructorReport;
    return Container(
      key: const Key('osk_instructor_diagnostic_card'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.auto_awesome_rounded, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Raport Diagnostyczny AI dla Instruktora przed 1. Jazdą w Mieście',
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            report.overallReadinessSummaryPl,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Mocne strony kursanta',
            style: AppTypography.titleSmall.copyWith(color: colors.success),
          ),
          const SizedBox(height: 6),
          for (final String strength in report.strengths)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '✓ ',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      strength,
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Text(
            'Obszary wymagające szczególnej uwagi podczas pierwszych jazd w ruchu miejskim',
            style: AppTypography.titleSmall.copyWith(color: colors.warning),
          ),
          const SizedBox(height: 6),
          for (final String focus in report.urbanFocusAreas)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '• ',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      focus,
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (report.categoryBreakdown.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Text(
              'Rozkład wyników według działów tematycznych',
              style: AppTypography.titleSmall.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: report.categoryBreakdown.map((
                OskDiagnosticCategorySummary item,
              ) {
                final bool hasErrors = item.lostPoints > 0;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: hasErrors ? colors.warning : colors.border,
                    ),
                  ),
                  child: Text(
                    '${item.categoryName}: ${item.correctAnswers}/${item.totalQuestions}',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(AppColorExtension colors, String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: colors.primary, width: 3)),
      ),
      child: Text(
        title,
        style: AppTypography.titleSmall.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildMetaPair(
    AppColorExtension colors,
    String label,
    String value,
  ) {
    return SizedBox(
      width: 240,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignatureBox(AppColorExtension colors, String label) {
    return Column(
      children: <Widget>[
        const SizedBox(height: 28),
        Divider(color: colors.border, thickness: 1),
        const SizedBox(height: 6),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(color: colors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  static String _formatDateTime(DateTime dt) {
    final String d = dt.day.toString().padLeft(2, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String h = dt.hour.toString().padLeft(2, '0');
    final String min = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}, $h:$min';
  }

  static String _formatDuration(int seconds) {
    final int safe = seconds < 0 ? 0 : seconds;
    final int h = safe ~/ 3600;
    final int m = (safe % 3600) ~/ 60;
    final int s = safe % 60;
    if (h > 0) {
      return '${h}h ${m.toString().padLeft(2, '0')}m ${s.toString().padLeft(2, '0')}s';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
