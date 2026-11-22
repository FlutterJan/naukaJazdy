import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_qr_matrix.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_voucher_print_sheet_generator.dart';

/// Ekran podglądu na żywo oraz eksportu/druku arkuszy A4 (układ 2x4 = 8 kart/str.)
/// z Kartami Startowymi Kursanta OSK i wektorowymi kodami QR.
class OskVoucherPrintPreviewScreen extends StatefulWidget {
  final OskAdminSchoolProfile school;
  final List<OskAdminVoucherRecord> records;
  final String? initialSchoolPhone;

  const OskVoucherPrintPreviewScreen({
    super.key,
    required this.school,
    required this.records,
    this.initialSchoolPhone,
  });

  @override
  State<OskVoucherPrintPreviewScreen> createState() =>
      _OskVoucherPrintPreviewScreenState();
}

class _OskVoucherPrintPreviewScreenState
    extends State<OskVoucherPrintPreviewScreen> {
  late final TextEditingController _phoneController;
  final FocusNode _keyboardFocusNode = FocusNode();
  int _currentPageIndex = 0;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: widget.initialSchoolPhone ?? '+48 500 600 700',
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  List<List<OskAdminVoucherRecord>> get _pages =>
      OskVoucherPrintSheetGenerator.paginateCards(widget.records);

  String get _resolvedPhone => OskVoucherPrintSheetGenerator.resolveSchoolPhone(
        schoolPhone: _phoneController.text,
        school: widget.school,
      );

  void _goToPage(int index) {
    final List<List<OskAdminVoucherRecord>> pages = _pages;
    if (pages.isEmpty) return;
    final int clamped = index.clamp(0, pages.length - 1);
    if (clamped != _currentPageIndex) {
      setState(() => _currentPageIndex = clamped);
    }
  }

  Future<void> _copyPrintableHtml() async {
    final String html = OskVoucherPrintSheetGenerator.buildPrintableA4Html(
      school: widget.school,
      records: widget.records,
      schoolPhone: _phoneController.text,
    );
    await Clipboard.setData(ClipboardData(text: html));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Skopiowano arkusz HTML/SVG A4 (${widget.records.length} kart QR, ${_pages.length} str.) do schowka. Wklej do pliku .html i wydrukuj (Ctrl+P / Cmd+P).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    final List<List<OskAdminVoucherRecord>> pages = _pages;
    final int safePageIndex =
        pages.isEmpty ? 0 : _currentPageIndex.clamp(0, pages.length - 1);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _goToPage(safePageIndex - 1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _goToPage(safePageIndex + 1),
      },
      child: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        child: Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.card,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 8,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Karty A4 z Kodami QR (${widget.records.length} szt.)',
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  'Arkusz A4 (2×4 = 8 kart/str.) z liniami cięcia • ${widget.school.schoolName}',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: FilledButton.icon(
                  key: const Key('voucher_copy_a4_html_button'),
                  onPressed: widget.records.isEmpty ? null : _copyPrintableHtml,
                  icon: const Icon(Icons.print_rounded, size: 18),
                  label: const Text('Kopiuj arkusz A4 HTML/SVG do druku'),
                ),
              ),
            ],
          ),
          body: widget.records.isEmpty
              ? _EmptyPreviewState(colors: colors)
              : Column(
                  children: <Widget>[
                    _PreviewControlBar(
                      colors: colors,
                      phoneController: _phoneController,
                      onPhoneChanged: (_) => setState(() {}),
                      currentPageIndex: safePageIndex,
                      totalPages: pages.length,
                      onPreviousPage: safePageIndex > 0
                          ? () => _goToPage(safePageIndex - 1)
                          : null,
                      onNextPage: safePageIndex < pages.length - 1
                          ? () => _goToPage(safePageIndex + 1)
                          : null,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 920),
                            child: AnimatedSwitcher(
                              duration: animDuration,
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeOutCubic,
                              child: _A4SheetPaper(
                                key: ValueKey<int>(safePageIndex),
                                school: widget.school,
                                schoolPhone: _resolvedPhone,
                                pageRecords: pages[safePageIndex],
                                pageNumber: safePageIndex + 1,
                                totalPages: pages.length,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _PreviewControlBar extends StatelessWidget {
  final AppColorExtension colors;
  final TextEditingController phoneController;
  final ValueChanged<String> onPhoneChanged;
  final int currentPageIndex;
  final int totalPages;
  final VoidCallback? onPreviousPage;
  final VoidCallback? onNextPage;

  const _PreviewControlBar({
    required this.colors,
    required this.phoneController,
    required this.onPhoneChanged,
    required this.currentPageIndex,
    required this.totalPages,
    this.onPreviousPage,
    this.onNextPage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(
          top: BorderSide(color: colors.border),
          bottom: BorderSide(color: colors.border),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 280,
                child: TextField(
                  key: const Key('voucher_school_phone_field'),
                  controller: phoneController,
                  onChanged: onPhoneChanged,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: 'Telefon biura OSK na karcie',
                    hintText: '+48 500 600 700',
                    prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    key: const Key('a4_prev_page_button'),
                    tooltip: 'Poprzednia strona A4 (←)',
                    onPressed: onPreviousPage,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      'Strona A4: ${currentPageIndex + 1} / $totalPages',
                      key: const Key('a4_page_indicator'),
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('a4_next_page_button'),
                    tooltip: 'Następna strona A4 (→)',
                    onPressed: onNextPage,
                    icon: const Icon(Icons.chevron_right_rounded),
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

class _A4SheetPaper extends StatelessWidget {
  final OskAdminSchoolProfile school;
  final String schoolPhone;
  final List<OskAdminVoucherRecord> pageRecords;
  final int pageNumber;
  final int totalPages;

  const _A4SheetPaper({
    super.key,
    required this.school,
    required this.schoolPhone,
    required this.pageRecords,
    required this.pageNumber,
    required this.totalPages,
  });

  @override
  Widget build(BuildContext context) {
    final Color accentColor = Color(school.accentColorHex);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Arkusz A4 • ${school.schoolName}',
                style: AppTypography.labelSmall.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
              Text(
                'Strona $pageNumber / $totalPages (${pageRecords.length} z 8 kart)',
                style: AppTypography.labelSmall.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (BuildContext ctx, BoxConstraints constraints) {
              final int columns = constraints.maxWidth >= 560 ? 2 : 1;
              final double cardWidth = columns == 2
                  ? (constraints.maxWidth - 14) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: pageRecords
                    .map(
                      (OskAdminVoucherRecord record) => SizedBox(
                        width: cardWidth,
                        child: OskVoucherStarterCardWidget(
                          school: school,
                          schoolPhone: schoolPhone,
                          record: record,
                          accentColor: accentColor,
                        ),
                      ),
                    )
                    .toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Pojedyncza Karta Startowa Kursanta OSK w układzie A4 2×4 z linią cięcia nożyczkami,
/// Co-Brandingiem OSK, kodem w ramce, wektorowym kodem QR i instrukcją 3 kroków.
class OskVoucherStarterCardWidget extends StatelessWidget {
  final OskAdminSchoolProfile school;
  final String schoolPhone;
  final OskAdminVoucherRecord record;
  final Color accentColor;

  const OskVoucherStarterCardWidget({
    super.key,
    required this.school,
    required this.schoolPhone,
    required this.record,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final OskQrMatrix qrMatrix = OskQrMatrix.fromText(record.code);
    final String groupText = record.groupName?.trim().isNotEmpty == true
        ? record.groupName!.trim()
        : 'Kurs indywidualny';

    return Semantics(
      label: 'Karta startowa kursanta z kodem ${record.code}',
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          CustomPaint(
            painter: const _DashedCutBorderPainter(
              color: Color(0xFF94A3B8),
              radius: 10,
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: accentColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                school.schoolName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMedium.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        schoolPhone,
                        style: AppTypography.labelSmall.copyWith(
                          color: const Color(0xFF334155),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 6),
                  Text(
                    OskVoucherPrintSheetGenerator.cardPackageTitle,
                    style: AppTypography.labelSmall.copyWith(
                      color: const Color(0xFF0F172A),
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: accentColor,
                                  width: 1.6,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'TWÓJ KOD DOSTĘPU PRO',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: const Color(0xFF475569),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  SelectableText(
                                    record.code,
                                    style: AppTypography.labelLarge.copyWith(
                                      color: const Color(0xFF0F172A),
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Kat. ${record.category} • ${record.durationLabel} • $groupText',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: const Color(0xFF475569),
                                      fontSize: 9.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (int i = 0;
                                i <
                                    OskVoucherPrintSheetGenerator
                                        .studentSteps.length;
                                i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Text(
                                  '${i + 1}. ${OskVoucherPrintSheetGenerator.studentSteps[i]}',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: const Color(0xFF1E293B),
                                    fontSize: 10,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 92,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Column(
                          children: <Widget>[
                            SizedBox(
                              width: 76,
                              height: 76,
                              child: CustomPaint(
                                key: Key('starter_card_qr_${record.code}'),
                                painter: OskQrCodePainter(matrix: qrMatrix),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Zeskanuj aparatem',
                              textAlign: TextAlign.center,
                              style: AppTypography.labelSmall.copyWith(
                                color: const Color(0xFF475569),
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Expanded(
                        flex: 3,
                        child: _PenLineField(
                          label: 'Imię i nazwisko kursanta:',
                          prefill: record.assignedStudentName,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        flex: 2,
                        child: _PenLineField(
                          label: 'Data wydania:',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: -9,
            right: 12,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: const Icon(
                Icons.content_cut_rounded,
                size: 14,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PenLineField extends StatelessWidget {
  final String label;
  final String? prefill;

  const _PenLineField({
    required this.label,
    this.prefill,
  });

  @override
  Widget build(BuildContext context) {
    final String value = (prefill ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: const Color(0xFF475569),
            fontSize: 9.5,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(bottom: 2),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFF64748B), width: 1),
            ),
          ),
          child: Text(
            value.isEmpty ? ' ' : value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: const Color(0xFF0F172A),
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedCutBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedCutBorderPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final Path path = Path()..addRRect(rrect);

    const double dashLength = 6.0;
    const double gapLength = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCutBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

class _EmptyPreviewState extends StatelessWidget {
  final AppColorExtension colors;

  const _EmptyPreviewState({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.qr_code_2_rounded,
              size: 48,
              color: colors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              'Brak kodów dostępu do wydruku.',
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Wygeneruj nową pulę kodów PRO w panelu OSK, aby przygotować arkusz A4.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
