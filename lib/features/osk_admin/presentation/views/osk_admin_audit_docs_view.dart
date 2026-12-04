import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_pdf_document_generator.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_b2b_legal_templates_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_starostwo_audit_export_service.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Widok „Dokumentacja i Protokoły dla Starostwa” w Panelu OSK Admin.
/// Pozwala wyfiltrować kursantów po zakresie dat lub grupie kursowej,
/// podejrzeć Zbiorczy Rejestr Osób Szkolonych i wygenerować pełną Teczkę
/// Kontrolną (HTML/A4 + CSV + komplet 32-pytaniowych protokołów).
class OskAdminAuditDocsView extends StatefulWidget {
  final OskAdminState adminState;
  final VoidCallback onOpenProtocol;
  final VoidCallback onOpenTrainingCard;
  final ValueChanged<String>? onExportFeedback;
  final Future<void> Function(Uint8List pdfBytes, String fileName)? onExportPdf;
  final Future<void> Function(Uint8List pdfBytes, String fileName)? onSharePdf;
  final OskPdfDocumentGenerator? pdfGenerator;
  final DateTime? referenceDate;

  const OskAdminAuditDocsView({
    super.key,
    required this.adminState,
    required this.onOpenProtocol,
    required this.onOpenTrainingCard,
    this.onExportFeedback,
    this.onExportPdf,
    this.onSharePdf,
    this.pdfGenerator,
    this.referenceDate,
  });

  @override
  State<OskAdminAuditDocsView> createState() => _OskAdminAuditDocsViewState();
}

class _OskAdminAuditDocsViewState extends State<OskAdminAuditDocsView> {
  OskAuditDateRangePreset _selectedPreset = OskAuditDateRangePreset.year2026;
  String? _selectedGroupName;
  bool _onlyWithInternalExam = false;
  bool _isExportingPdf = false;
  String? _localFeedback;

  @override
  void initState() {
    super.initState();
    unawaited(PlatformLegalConfigService.instance.load());
  }

  OskPdfDocumentGenerator get _pdfGenerator =>
      widget.pdfGenerator ?? const OskPdfDocumentGenerator();

  List<String> get _availableGroups {
    final Set<String> groups = widget.adminState.visibleStudents
        .map((OskAdminStudentRecord s) => s.groupName)
        .where((String g) => g.trim().isNotEmpty)
        .toSet();
    final List<String> sorted = groups.toList()..sort();
    return sorted;
  }

  bool get _isDemoSession =>
      widget.adminState.isDemoSession || widget.adminState.isDemoMode;

  OskStarostwoAuditPackage _buildPackage() {
    return OskStarostwoAuditExportService.buildAuditPackage(
      school: widget.adminState.school,
      students: widget.adminState.visibleStudents,
      dateRangePreset: _selectedPreset,
      selectedGroupName: _selectedGroupName,
      onlyWithInternalExam: _onlyWithInternalExam,
      isDemoSession: _isDemoSession,
      referenceDate: widget.referenceDate,
    );
  }

  Future<void> _copyToClipboardSafe(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (_) {
      // Ignorujemy brak dostępu do schowka w środowiskach ograniczonych/testowych.
    }
  }

  Future<void> _handleExportCsv(OskStarostwoAuditPackage package) async {
    final String csv =
        OskStarostwoAuditExportService.buildAuditRegisterCsv(package);
    final String message =
        'Skopiowano rejestr CSV dla Starostwa (${package.rows.length} kursantów, '
        '${package.protocols.length} protokołów).';
    setState(() => _localFeedback = message);
    widget.onExportFeedback?.call(message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    unawaited(_copyToClipboardSafe(csv));
  }

  Future<void> _handleExportPdf(OskStarostwoAuditPackage package) async {
    if (_isExportingPdf) return;
    setState(() => _isExportingPdf = true);
    try {
      final Uint8List pdfBytes =
          await _pdfGenerator.generateStarostwoAuditPackPdf(package);
      final String sanitizedCode = package.school.registryNumber
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final String fileName = 'teczka_starostwa_$sanitizedCode.pdf';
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
      final String message =
          'Wygenerowano Teczkę Kontrolną PDF A4 ($fileName: '
          '${package.rows.length} osób, ${package.protocols.length} protokołów).';
      setState(() => _localFeedback = message);
      widget.onExportFeedback?.call(message);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nie udało się wygenerować PDF A4: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  Future<void> _handleSharePdf(OskStarostwoAuditPackage package) async {
    if (_isExportingPdf) return;
    setState(() => _isExportingPdf = true);
    try {
      final Uint8List pdfBytes =
          await _pdfGenerator.generateStarostwoAuditPackPdf(package);
      final String sanitizedCode = package.school.registryNumber
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final String fileName = 'teczka_starostwa_$sanitizedCode.pdf';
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
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  Future<void> _handleSingleProtocolPdf(OskAuditStudentProtocol protocol) async {
    try {
      final Uint8List pdfBytes =
          await _pdfGenerator.generateAuditSingleProtocolPdf(
        protocol: protocol,
        school: widget.adminState.school,
        isDemoSession: _isDemoSession,
      );
      final String sanitizedNumber = protocol.protocolNumber
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final String fileName = 'protokol_$sanitizedNumber.pdf';
      if (widget.onExportPdf != null) {
        await widget.onExportPdf!(pdfBytes, fileName);
      } else {
        await Printing.layoutPdf(
          name: fileName,
          format: PdfPageFormat.a4,
          onLayout: (PdfPageFormat _) async => pdfBytes,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nie udało się wygenerować PDF protokołu: $e')),
      );
    }
  }

  Future<void> _handleOpenHtmlA4Dialog(
    OskStarostwoAuditPackage package,
  ) async {
    final String html =
        OskStarostwoAuditExportService.buildAuditPackageHtml(package);
    final String message =
        'Wygenerowano i skopiowano Teczkę Kontrolną HTML/A4 '
        '(${package.rows.length} osób, ${package.protocols.length} protokołów po 32 pytania).';
    setState(() => _localFeedback = message);
    widget.onExportFeedback?.call(message);
    unawaited(_copyToClipboardSafe(html));

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _AuditHtmlPreviewDialog(
          package: package,
          htmlContent: html,
        );
      },
    );
  }

  Future<void> _handleOpenB2bLegalDialog({
    required String title,
    required String description,
    required String htmlContent,
    required String pdfFileName,
  }) async {
    unawaited(_copyToClipboardSafe(htmlContent));
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _AuditHtmlPreviewDialog(
          title: title,
          description: description,
          htmlContent: htmlContent,
          pdfFileName: pdfFileName,
        );
      },
    );
  }

  Future<void> _showSingleProtocolDialog(
    OskAuditStudentProtocol protocol,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return AlertDialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.border),
          ),
          title: Text(
            'Protokół ${protocol.protocolNumber}',
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          content: SizedBox(
            width: 760,
            height: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${protocol.studentFullName} • PKK: ${protocol.pkkNumber} • '
                  'Wynik: ${protocol.score}/74 pkt '
                  '(${protocol.passed ? "POZYTYWNY" : "NEGATYWNY"})',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: protocol.questions.length,
                    separatorBuilder: (_, __) =>
                        Divider(height: 1, color: colors.border),
                    itemBuilder: (BuildContext ctx, int index) {
                      final OskAuditProtocolQuestionEntry q =
                          protocol.questions[index];
                      return ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 13,
                          backgroundColor: q.isCorrect
                              ? colors.successSurface
                              : colors.errorSurface,
                          child: Text(
                            q.statusSymbol,
                            style: AppTypography.labelSmall.copyWith(
                              color: q.isCorrect ? colors.success : colors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(
                          '${q.index}. ${q.officialNumber} (${q.partCode}, ${q.points} pkt) — ${q.thematicCategory}',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Odp. kursanta: ${q.studentAnswer} • Poprawna: ${q.correctAnswer}',
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
            FilledButton.icon(
              key: const Key('osk_audit_single_protocol_pdf_button'),
              onPressed: () => _handleSingleProtocolPdf(protocol),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Drukuj / Zapisz PDF A4'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final OskStarostwoAuditPackage package = _buildPackage();
    final List<String> groups = _availableGroups;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildHeaderCard(colors, package),
        const SizedBox(height: 16),
        _buildFiltersCard(colors, groups),
        const SizedBox(height: 16),
        _buildSummaryStrip(colors, package),
        const SizedBox(height: 16),
        _buildRegisterCard(colors, package),
        const SizedBox(height: 16),
        _buildProtocolsCard(colors, package),
        const SizedBox(height: 16),
        _buildB2bLegalCard(colors),
      ],
    );
  }

  Widget _buildHeaderCard(
    AppColorExtension colors,
    OskStarostwoAuditPackage package,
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.account_balance_outlined,
                  color: colors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Eksporter Teczki Kontrolnej dla Starostwa / Wydziału Komunikacji',
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ośrodek: ${widget.adminState.school.schoolName} • '
                      'Nr ewid.: ${widget.adminState.school.registryNumber} • '
                      'Podstawa: art. 23 i art. 27 ustawy o kierujących pojazdami',
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isDemoSession) ...<Widget>[
            Container(
              key: const Key('osk_audit_demo_watermark_notice'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.errorSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.error.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.warning_amber_rounded, color: colors.error, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${OskStarostwoAuditExportService.demoWatermarkText} — eksporty HTML, CSV i PDF wygenerowane w trybie prezentacyjnym są automatycznie oznaczane znakiem wodnym DEMO.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Zakres dokumentacji do kontroli OSK: (1) harmonogramy i ewidencja zajęć teoretycznych '
              'wraz z czasem trwania e-learningu, (2) przeprowadzenie i wyniki egzaminów wewnętrznych '
              '(32 pytania, próg 68/74 pkt) przed wydaniem zaświadczenia o ukończeniu kursu w PKK.',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              Semantics(
                button: true,
                label: 'Drukuj lub zapisz Teczkę Kontrolną PDF A4',
                child: FilledButton.icon(
                  key: const Key('osk_audit_export_pdf_button'),
                  onPressed:
                      _isExportingPdf ? null : () => _handleExportPdf(package),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Drukuj / Zapisz PDF A4'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Udostępnij Teczkę Kontrolną PDF A4',
                child: OutlinedButton.icon(
                  key: const Key('osk_audit_share_pdf_button'),
                  onPressed:
                      _isExportingPdf ? null : () => _handleSharePdf(package),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Udostępnij Teczkę PDF'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Generuj Teczkę Kontrolną HTML A4 do druku',
                child: OutlinedButton.icon(
                  key: const Key('osk_audit_export_html_button'),
                  onPressed: () => _handleOpenHtmlA4Dialog(package),
                  icon: const Icon(Icons.print_outlined, size: 18),
                  label: const Text('Podgląd HTML / A4'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Eksportuj Zbiorczy Rejestr do CSV',
                child: OutlinedButton.icon(
                  key: const Key('osk_audit_export_csv_button'),
                  onPressed: () => _handleExportCsv(package),
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: const Text('Eksportuj Rejestr CSV'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('osk_audit_open_protocol_button'),
                onPressed: widget.onOpenProtocol,
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Protokół Egzaminu Wewn. A4'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('osk_audit_open_training_card_button'),
                onPressed: widget.onOpenTrainingCard,
                icon: const Icon(Icons.assignment_ind_outlined, size: 18),
                label: const Text('Karta Zajęć OSK'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
              ),
            ],
          ),
          if (_localFeedback != null) ...<Widget>[
            const SizedBox(height: 14),
            Container(
              key: const Key('osk_audit_feedback_banner'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.successSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.success.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                _localFeedback!,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFiltersCard(AppColorExtension colors, List<String> groups) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Zakres dat i grupa kursowa',
            style: AppTypography.titleSmall.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ...OskAuditDateRangePreset.values.map(
                (OskAuditDateRangePreset preset) {
                  final bool selected = _selectedPreset == preset;
                  return ChoiceChip(
                    key: Key('osk_audit_preset_${preset.name}'),
                    label: Text(preset.label),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _selectedPreset = preset),
                  );
                },
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String?>(
                  key: const Key('osk_audit_group_dropdown'),
                  initialValue: _selectedGroupName,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Grupa kursowa',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'Wszystkie grupy kursowe',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...groups.map(
                      (String g) => DropdownMenuItem<String?>(
                        value: g,
                        child: Text(g, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (String? value) {
                    setState(() => _selectedGroupName = value);
                  },
                ),
              ),
              FilterChip(
                key: const Key('osk_audit_only_exam_chip'),
                label: const Text('Tylko z egzaminem wewn.'),
                selected: _onlyWithInternalExam,
                onSelected: (bool v) =>
                    setState(() => _onlyWithInternalExam = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip(
    AppColorExtension colors,
    OskStarostwoAuditPackage package,
  ) {
    final List<({String label, String value, IconData icon})> stats =
        <({String label, String value, IconData icon})>[
      (
        label: 'Osób w rejestrze',
        value: '${package.rows.length}',
        icon: Icons.people_outline,
      ),
      (
        label: 'Łączny e-learning',
        value: '${package.totalELearningHours.toStringAsFixed(1)} h',
        icon: Icons.schedule_outlined,
      ),
      (
        label: 'Protokołów (32 pyt.)',
        value: '${package.protocols.length}',
        icon: Icons.fact_check_outlined,
      ),
      (
        label: 'Średni wynik wewn.',
        value: '${package.averageExamScore.toStringAsFixed(1)}/74 pkt',
        icon: Icons.analytics_outlined,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 900 ? 4 : 2;
        final double width =
            (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: stats.map((({String label, String value, IconData icon}) s) {
            return SizedBox(
              width: width,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(s.icon, color: colors.primary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.value,
                            style: AppTypography.titleMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            s.label,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildRegisterCard(
    AppColorExtension colors,
    OskStarostwoAuditPackage package,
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
            '2. Zbiorczy Rejestr Osób Szkolonych (${package.rows.length})',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Zakres: ${package.dateWindow.label} • Suma kontrolna teczki: ${package.packageChecksum}',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          if (package.rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Brak kursantów spełniających wybrane kryteria filtrowania.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStatePropertyAll<Color>(
                  colors.surfaceElevated,
                ),
                columns: const <DataColumn>[
                  DataColumn(label: Text('Lp.')),
                  DataColumn(label: Text('Imię i Nazwisko')),
                  DataColumn(label: Text('Nr PKK')),
                  DataColumn(label: Text('Kat.')),
                  DataColumn(label: Text('E-learning')),
                  DataColumn(label: Text('Śr. testy mod.')),
                  DataColumn(label: Text('Data egz. wewn.')),
                  DataColumn(label: Text('Wynik')),
                  DataColumn(label: Text('Nr Protokołu')),
                ],
                rows: package.rows.map((OskAuditRegisterRow r) {
                  final String dateStr = r.internalExamDate != null
                      ? '${r.internalExamDate!.day.toString().padLeft(2, '0')}.'
                          '${r.internalExamDate!.month.toString().padLeft(2, '0')}.'
                          '${r.internalExamDate!.year}'
                      : '—';
                  return DataRow(
                    cells: <DataCell>[
                      DataCell(Text('${r.ordinal}')),
                      DataCell(Text(r.fullName)),
                      DataCell(Text(r.pkkNumber)),
                      DataCell(Text('Kat. ${r.category}')),
                      DataCell(Text('${r.elearningHours.toStringAsFixed(1)} h')),
                      DataCell(Text('${r.averageModuleTestPercent}%')),
                      DataCell(Text(dateStr)),
                      DataCell(
                        Text(
                          r.formattedScore,
                          style: AppTypography.bodySmall.copyWith(
                            color: r.internalExamScore == null
                                ? colors.textSecondary
                                : (r.passed ? colors.success : colors.error),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      DataCell(Text(r.protocolNumber)),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProtocolsCard(
    AppColorExtension colors,
    OskStarostwoAuditPackage package,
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
            '3. Indywidualne Protokoły Egzaminów Wewnętrznych (${package.protocols.length} × 32 pytania)',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (package.protocols.isEmpty)
            Text(
              'Brak protokołów egzaminów wewnętrznych w wybranym zakresie.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: package.protocols.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (BuildContext ctx, int index) {
                final OskAuditStudentProtocol p = package.protocols[index];
                return InkWell(
                  key: Key('osk_audit_protocol_item_${p.studentId}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showSingleProtocolDialog(p),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          p.passed
                              ? Icons.verified_outlined
                              : Icons.warning_amber_rounded,
                          color: p.passed ? colors.success : colors.error,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${p.studentFullName} • ${p.protocolNumber}',
                                style: AppTypography.titleSmall.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                              Text(
                                'PKK: ${p.pkkNumber} • Wynik: ${p.score}/74 pkt • '
                                'Pytania: ${p.questions.length} (${p.correctCount} poprawnych)',
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'Podgląd 32 pytań',
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildB2bLegalCard(AppColorExtension colors) {
    final OskAdminSchoolProfile school = widget.adminState.school;
    return Container(
      key: const Key('osk_admin_b2b_legal_card'),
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
            '4. Dokumenty RODO i Umowy OSK',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Gotowe wzory dokumentów B2B (art. 28 RODO oraz Regulamin e-learningu PoRD) '
            'z automatycznie podstawionymi danymi szkoły: ${school.schoolName}.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('osk_admin_rodo_preview_btn'),
                onPressed: () {
                  final String html =
                      OskB2bLegalTemplatesService.buildRodoDpaHtml(
                    schoolName: school.schoolName,
                    nip: '',
                    address: school.address,
                  );
                  _handleOpenB2bLegalDialog(
                    title: 'Umowa Powierzenia RODO (art. 28)',
                    description:
                        'Wzór umowy powierzenia przetwarzania danych osobowych (art. 28 RODO) '
                        'dla ${school.schoolName}. Kod HTML został skopiowany do schowka.',
                    htmlContent: html,
                    pdfFileName: 'umowa_powierzenia_rodo_art28.pdf',
                  );
                },
                icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                label: const Text('Podgląd Umowy RODO (art. 28)'),
              ),
              OutlinedButton.icon(
                key: const Key('osk_admin_regulations_preview_btn'),
                onPressed: () {
                  final String html =
                      OskB2bLegalTemplatesService.buildOskElearningRegulationsHtml(
                    schoolName: school.schoolName,
                    address: school.address,
                  );
                  _handleOpenB2bLegalDialog(
                    title: 'Regulamin Szkolenia E-learningowego OSK',
                    description:
                        'Regulamin kursu teoretycznego (30h teorii, art. 23 PoRD, egzamin wewnętrzny) '
                        'dla ${school.schoolName}. Kod HTML został skopiowany do schowka.',
                    htmlContent: html,
                    pdfFileName: 'regulamin_szkolenia_elearning_osk.pdf',
                  );
                },
                icon: const Icon(Icons.gavel_outlined, size: 18),
                label: const Text('Podgląd Regulaminu OSK'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuditHtmlPreviewDialog extends StatelessWidget {
  final OskStarostwoAuditPackage? package;
  final String htmlContent;
  final String? title;
  final String? description;
  final String? pdfFileName;

  const _AuditHtmlPreviewDialog({
    this.package,
    required this.htmlContent,
    this.title,
    this.description,
    this.pdfFileName,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final String dialogTitle =
        title ?? 'Teczka Kontrolna Starostwa (HTML / A4)';
    final String dialogDescription = description ??
        (package != null
            ? 'Dokument zawiera: (1) Kartę Tytułową Ewidencji, '
                '(2) Zbiorczy Rejestr (${package!.rows.length} osób), '
                '(3) ${package!.protocols.length} protokołów po 32 pytania. '
                'Kod HTML został skopiowany do schowka.'
            : 'Podgląd dokumentu HTML / A4. Kod HTML został skopiowany do schowka.');
    return AlertDialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      title: Text(
        dialogTitle,
        style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
      ),
      content: SizedBox(
        width: 780,
        height: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              dialogDescription,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    htmlContent,
                    style: AppTypography.bodySmall.copyWith(
                      fontFamily: 'monospace',
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: htmlContent));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Skopiowano kod HTML/A4 do schowka.'),
                ),
              );
            }
          },
          child: const Text('Kopiuj HTML A4'),
        ),
        if (pdfFileName != null)
          OutlinedButton.icon(
            onPressed: () async {
              try {
                final Uint8List pdfBytes =
                    await OskB2bLegalTemplatesService.buildPdfFromHtml(
                  title: dialogTitle,
                  htmlContent: htmlContent,
                );
                await Printing.layoutPdf(
                  name: pdfFileName!,
                  format: PdfPageFormat.a4,
                  onLayout: (PdfPageFormat _) async => pdfBytes,
                );
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Nie udało się wygenerować PDF: $e'),
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text('Drukuj / Zapisz PDF'),
          ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Zamknij'),
        ),
      ],
    );
  }
}
