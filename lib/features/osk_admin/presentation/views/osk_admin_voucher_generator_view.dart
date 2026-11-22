import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_qr_matrix.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Filtr statusu kodów dostępu w Menedżerze Pakietów OSK.
enum OskVoucherListFilter {
  all('Wszystkie'),
  free('🟢 Wolne (do rozdania kursantom)'),
  active('🔵 Aktywne (w użyciu)'),
  expired('⚪ Wygasłe');

  final String label;

  const OskVoucherListFilter(this.label);
}

/// Callback wywołujący hurtowe generowanie nowej puli kodów PRO.
typedef OskGenerateVoucherBatchCallback = void Function({
  required int count,
  required String category,
  required int durationDays,
  String? groupName,
});

/// Moduł hurtowego generowania i zarządzania kodami dostępowymi dla kursantów OSK.
class OskAdminVoucherGeneratorView extends StatefulWidget {
  final OskAdminState adminState;
  final OskGenerateVoucherBatchCallback onGenerateBatch;

  const OskAdminVoucherGeneratorView({
    super.key,
    required this.adminState,
    required this.onGenerateBatch,
  });

  /// Buduje gotowy dokument CSV z nagłówkami dla podanej listy rekordów.
  static String buildCsvExport(List<OskAdminVoucherRecord> records) {
    final StringBuffer buffer = StringBuffer();
    buffer.writeln(
      '"Kod","Status","Kategoria","Ważność","Grupa kursowa","Kursant","Data utworzenia","Data wygaśnięcia"',
    );
    for (final OskAdminVoucherRecord record in records) {
      buffer.writeln(record.toCsvRow());
    }
    return buffer.toString();
  }

  /// Buduje dokument HTML A4 gotowy do wydruku kart z kodami QR w przeglądarce.
  static String buildPrintableA4Html({
    required OskAdminSchoolProfile school,
    required List<OskAdminVoucherRecord> records,
  }) {
    final StringBuffer cards = StringBuffer();
    for (final OskAdminVoucherRecord r in records) {
      final String group = r.groupName ?? 'Kurs indywidualny';
      cards.writeln('''
      <div class="card">
        <div class="school">${_escapeHtml(school.schoolName)}</div>
        <div class="meta">Kat. ${_escapeHtml(r.category)} • ${_escapeHtml(r.durationLabel)}</div>
        <div class="code">${_escapeHtml(r.code)}</div>
        <div class="group">Grupa: ${_escapeHtml(group)}</div>
        <div class="hint">Zeskanuj lub wpisz kod w aplikacji Nauka Jazdy PRO</div>
      </div>''');
    }
    return '''<!DOCTYPE html>
<html lang="pl">
<head>
  <meta charset="utf-8" />
  <title>Karty Kodów QR OSK – ${_escapeHtml(school.schoolName)}</title>
  <style>
    @page { size: A4; margin: 12mm; }
    body { font-family: Inter, Arial, sans-serif; color: #0F172A; margin: 0; }
    h1 { font-size: 16px; margin-bottom: 12px; }
    .grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 12px; }
    .card { border: 1.5px dashed #CBD5E1; border-radius: 12px; padding: 14px; page-break-inside: avoid; }
    .school { font-weight: 700; font-size: 13px; color: #2563EB; }
    .meta { font-size: 11px; color: #64748B; margin-top: 2px; }
    .code { font-family: monospace; font-size: 15px; font-weight: 700; margin: 10px 0 6px; letter-spacing: 0.5px; }
    .group { font-size: 11px; color: #334155; }
    .hint { font-size: 10px; color: #64748B; margin-top: 6px; }
  </style>
</head>
<body>
  <h1>Karty dostępu Nauka Jazdy PRO – ${_escapeHtml(school.schoolName)} (${records.length} szt.)</h1>
  <div class="grid">$cards</div>
</body>
</html>''';
  }

  static String _escapeHtml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }

  @override
  State<OskAdminVoucherGeneratorView> createState() =>
      _OskAdminVoucherGeneratorViewState();
}

class _OskAdminVoucherGeneratorViewState
    extends State<OskAdminVoucherGeneratorView> {
  static const List<int> _batchCounts = <int>[1, 5, 10, 25, 50, 100];
  static const List<String> _categories = <String>['B', 'A', 'C', 'D', 'T'];
  static const List<(int, String)> _durations = <(int, String)>[
    (90, '90 dni – Standard'),
    (180, '180 dni – Rozszerzony'),
    (365, '365 dni – VIP'),
  ];

  int _selectedCount = 10;
  String _selectedCategory = 'B';
  int _selectedDurationDays = 90;
  final TextEditingController _groupController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  OskVoucherListFilter _activeFilter = OskVoucherListFilter.all;

  @override
  void dispose() {
    _groupController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<OskAdminVoucherRecord> get _allRecords => widget.adminState.voucherRecords;

  List<OskAdminVoucherRecord> get _filteredRecords {
    final String query = _searchController.text.trim().toLowerCase();
    return _allRecords.where((OskAdminVoucherRecord r) {
      final bool statusMatch = switch (_activeFilter) {
        OskVoucherListFilter.all => true,
        OskVoucherListFilter.free => r.status == OskAdminVoucherStatus.free,
        OskVoucherListFilter.active => r.status == OskAdminVoucherStatus.active,
        OskVoucherListFilter.expired =>
          r.status == OskAdminVoucherStatus.expired,
      };
      if (!statusMatch) return false;
      if (query.isEmpty) return true;
      return r.code.toLowerCase().contains(query) ||
          (r.groupName ?? '').toLowerCase().contains(query) ||
          (r.assignedStudentName ?? '').toLowerCase().contains(query) ||
          'kat. ${r.category}'.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  List<String> get _suggestedGroups {
    final Set<String> groups = <String>{
      'Kurs Czerwiec 2026',
    };
    for (final OskAdminStudentRecord s in widget.adminState.students) {
      if (s.groupName.trim().isNotEmpty) {
        groups.add(s.groupName.trim());
      }
    }
    return groups.take(5).toList(growable: false);
  }

  int _countByStatus(OskAdminVoucherStatus status) {
    return _allRecords
        .where((OskAdminVoucherRecord r) => r.status == status)
        .length;
  }

  void _handleGenerateBatch() {
    final String groupText = _groupController.text.trim();
    widget.onGenerateBatch(
      count: _selectedCount,
      category: _selectedCategory,
      durationDays: _selectedDurationDays,
      groupName: groupText.isEmpty ? null : groupText,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Wygenerowano $_selectedCount podpisanych kodów PRO (Kat. $_selectedCategory, $_selectedDurationDays dni).',
        ),
      ),
    );
  }

  Future<void> _copySmsMessage(OskAdminVoucherRecord record) async {
    final String message =
        record.buildSmsWhatsAppMessage(widget.adminState.school.schoolName);
    await Clipboard.setData(ClipboardData(text: message));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Skopiowano kod i wiadomość SMS/WhatsApp dla ${record.code}.',
        ),
      ),
    );
  }

  Future<void> _copyRawCode(OskAdminVoucherRecord record) async {
    await Clipboard.setData(ClipboardData(text: record.code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Skopiowano kod ${record.code}.')),
    );
  }

  Future<void> _exportCsvToClipboard(List<OskAdminVoucherRecord> records) async {
    final String csv = OskAdminVoucherGeneratorView.buildCsvExport(records);
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Wyeksportowano ${records.length} kodów do CSV i skopiowano do schowka.',
        ),
      ),
    );
  }

  Future<void> _openQrPrintDialog(List<OskAdminVoucherRecord> records) async {
    final List<OskAdminVoucherRecord> printable = records.isNotEmpty
        ? records
        : _allRecords
            .where((OskAdminVoucherRecord r) =>
                r.status == OskAdminVoucherStatus.free)
            .toList(growable: false);
    final List<OskAdminVoucherRecord> targetRecords =
        printable.isNotEmpty ? printable : _allRecords;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _VoucherQrPrintDialog(
          school: widget.adminState.school,
          records: targetRecords,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final List<OskAdminVoucherRecord> filtered = _filteredRecords;
    final int freeCount = _countByStatus(OskAdminVoucherStatus.free);
    final int activeCount = _countByStatus(OskAdminVoucherStatus.active);
    final int expiredCount = _countByStatus(OskAdminVoucherStatus.expired);
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildBatchCreatorCard(colors),
        const SizedBox(height: 18),
        _buildManagerCard(
          colors: colors,
          filtered: filtered,
          freeCount: freeCount,
          activeCount: activeCount,
          expiredCount: expiredCount,
          isDesktop: isDesktop,
        ),
      ],
    );
  }

  Widget _buildBatchCreatorCard(AppColorExtension colors) {
    final String schoolShort = OskAdminStateService.normalizeSchoolShortCode(
      widget.adminState.school.schoolCode,
    );
    final String previewFormat =
        'OSK-$schoolShort-$_selectedCategory$_selectedDurationDays-XXXX';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.confirmation_number_outlined,
                  color: colors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Kreator Nowej Puli Kodów (Batch Voucher Generator)',
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Generuj unikalne, kryptograficznie podpisane kody PRO w formacie $previewFormat.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '1. Liczba kodów do wygenerowania',
            style: AppTypography.labelLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _batchCounts.map((int count) {
              final bool selected = _selectedCount == count;
              return ChoiceChip(
                key: Key('voucher_count_chip_$count'),
                label: Text('$count szt.'),
                selected: selected,
                onSelected: (_) => setState(() => _selectedCount = count),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 16),
          Text(
            '2. Domyślna kategoria prawa jazdy',
            style: AppTypography.labelLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _categories.map((String cat) {
              final bool selected = _selectedCategory == cat;
              return ChoiceChip(
                key: Key('voucher_category_chip_$cat'),
                label: Text('Kat. $cat'),
                selected: selected,
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 16),
          Text(
            '3. Okres ważności od momentu aktywacji przez kursanta',
            style: AppTypography.labelLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _durations.map(((int, String) item) {
              final int days = item.$1;
              final String label = item.$2;
              final bool selected = _selectedDurationDays == days;
              return ChoiceChip(
                key: Key('voucher_duration_chip_$days'),
                label: Text(label),
                selected: selected,
                onSelected: (_) => setState(() => _selectedDurationDays = days),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 16),
          Text(
            '4. Opcjonalne przypisanie do grupy kursowej',
            style: AppTypography.labelLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('voucher_group_field'),
            controller: _groupController,
            decoration: InputDecoration(
              hintText: 'np. Kurs Czerwiec 2026',
              prefixIcon: const Icon(Icons.groups_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _suggestedGroups.map((String group) {
              return ActionChip(
                label: Text(group, style: AppTypography.bodySmall),
                onPressed: () {
                  setState(() {
                    _groupController.text = group;
                  });
                },
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  key: const Key('voucher_generate_batch_button'),
                  onPressed: _handleGenerateBatch,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text('Wygeneruj Pakiety Kodów PRO'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManagerCard({
    required AppColorExtension colors,
    required List<OskAdminVoucherRecord> filtered,
    required int freeCount,
    required int activeCount,
    required int expiredCount,
    required bool isDesktop,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Baza Kodów Dostępu OSK (${_allRecords.length})',
                    style: AppTypography.titleLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Wolne: $freeCount • Aktywne: $activeCount • Wygasłe: $expiredCount',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  OutlinedButton.icon(
                    key: const Key('voucher_export_csv_button'),
                    onPressed: filtered.isEmpty
                        ? null
                        : () => _exportCsvToClipboard(filtered),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Eksportuj CSV do schowka'),
                  ),
                  FilledButton.tonalIcon(
                    key: const Key('voucher_print_qr_a4_button'),
                    onPressed: _allRecords.isEmpty
                        ? null
                        : () => _openQrPrintDialog(filtered),
                    icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                    label: const Text('Drukuj karty A4 z QR'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _buildFilterChip(
                key: const Key('voucher_filter_all'),
                filter: OskVoucherListFilter.all,
                count: _allRecords.length,
              ),
              _buildFilterChip(
                key: const Key('voucher_filter_free'),
                filter: OskVoucherListFilter.free,
                count: freeCount,
              ),
              _buildFilterChip(
                key: const Key('voucher_filter_active'),
                filter: OskVoucherListFilter.active,
                count: activeCount,
              ),
              _buildFilterChip(
                key: const Key('voucher_filter_expired'),
                filter: OskVoucherListFilter.expired,
                count: expiredCount,
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('voucher_search_field'),
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Szukaj po kodzie OSK, grupie kursowej lub kursancie...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Wyczyść wyszukiwanie',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear_rounded),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              isDense: true,
            ),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.inbox_outlined,
                    color: colors.textSecondary,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Brak kodów spełniających wybrane kryteria.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else if (isDesktop)
            _buildDesktopTable(colors, filtered)
          else
            _buildMobileList(colors, filtered),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required Key key,
    required OskVoucherListFilter filter,
    required int count,
  }) {
    final bool selected = _activeFilter == filter;
    return ChoiceChip(
      key: key,
      label: Text('${filter.label} ($count)'),
      selected: selected,
      onSelected: (_) => setState(() => _activeFilter = filter),
    );
  }

  Widget _buildDesktopTable(
    AppColorExtension colors,
    List<OskAdminVoucherRecord> records,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          Container(
            color: colors.surfaceElevated,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: Text(
                    'Kod PRO (Podpis HMAC)',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Status',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Pakiet',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Grupa / Kursant',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'Akcje szybkie',
                    textAlign: TextAlign.right,
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...records.map((OskAdminVoucherRecord record) {
            return Container(
              key: Key('voucher_row_${record.code}'),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.border)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: SelectableText(
                      record.code,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _VoucherStatusBadge(status: record.status),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'Kat. ${record.category} • ${record.durationDays} dni',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          record.groupName ?? 'Bez grupy',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (record.assignedStudentName != null)
                          Text(
                            record.assignedStudentName!,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        FilledButton.tonalIcon(
                          key: Key('voucher_copy_sms_${record.code}'),
                          onPressed: () => _copySmsMessage(record),
                          icon: const Icon(Icons.sms_outlined, size: 16),
                          label: const Text(
                            'Skopiuj kod i wiadomość SMS/WhatsApp dla kursanta',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          key: Key('voucher_copy_raw_${record.code}'),
                          tooltip: 'Skopiuj sam kod',
                          onPressed: () => _copyRawCode(record),
                          icon: Icon(
                            Icons.copy_rounded,
                            size: 18,
                            color: colors.textSecondary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Pokaż kartę QR',
                          onPressed: () => _openQrPrintDialog(
                            <OskAdminVoucherRecord>[record],
                          ),
                          icon: Icon(
                            Icons.qr_code_2_rounded,
                            size: 18,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMobileList(
    AppColorExtension colors,
    List<OskAdminVoucherRecord> records,
  ) {
    return Column(
      children: records.map((OskAdminVoucherRecord record) {
        return Container(
          key: Key('voucher_row_${record.code}'),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: SelectableText(
                      record.code,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  _VoucherStatusBadge(status: record.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Kat. ${record.category} • ${record.durationLabel} • ${record.groupName ?? 'Bez grupy'}',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              if (record.assignedStudentName != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  'Kursant: ${record.assignedStudentName}',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton.tonalIcon(
                    key: Key('voucher_copy_sms_${record.code}'),
                    onPressed: () => _copySmsMessage(record),
                    icon: const Icon(Icons.sms_outlined, size: 16),
                    label: const Text(
                      'Skopiuj kod i wiadomość SMS/WhatsApp dla kursanta',
                    ),
                  ),
                  IconButton(
                    key: Key('voucher_copy_raw_${record.code}'),
                    tooltip: 'Skopiuj sam kod',
                    onPressed: () => _copyRawCode(record),
                    icon: const Icon(Icons.copy_rounded, size: 18),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _VoucherStatusBadge extends StatelessWidget {
  final OskAdminVoucherStatus status;

  const _VoucherStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final (Color bg, Color fg, String text) = switch (status) {
      OskAdminVoucherStatus.free => (
          colors.successSurface,
          colors.success,
          '🟢 Wolny',
        ),
      OskAdminVoucherStatus.active => (
          colors.primary.withValues(alpha: 0.12),
          colors.primary,
          '🔵 Aktywny',
        ),
      OskAdminVoucherStatus.expired => (
          colors.surfaceElevated,
          colors.textSecondary,
          '⚪ Wygasły',
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: AppTypography.labelMedium.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _VoucherQrPrintDialog extends StatelessWidget {
  final OskAdminSchoolProfile school;
  final List<OskAdminVoucherRecord> records;

  const _VoucherQrPrintDialog({
    required this.school,
    required this.records,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final List<OskAdminVoucherRecord> previewList =
        records.take(12).toList(growable: false);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Karty A4 z Kodami QR (${records.length} szt.)',
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Gotowy arkusz do wydruku i wręczenia kursantom w biurze ${school.schoolName}.',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zamknij',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 2.0,
                  ),
                  itemCount: previewList.length,
                  itemBuilder: (BuildContext ctx, int idx) {
                    final OskAdminVoucherRecord item = previewList[idx];
                    final OskQrMatrix qr = OskQrMatrix.fromText(item.code);
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 84,
                            height: 84,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: colors.border),
                            ),
                            child: CustomPaint(
                              painter: OskQrCodePainter(matrix: qr),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  school.schoolName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelSmall.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.code,
                                  style: AppTypography.labelLarge.copyWith(
                                    color: colors.textPrimary,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Kat. ${item.category} • ${item.durationDays} dni',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                                if (item.groupName != null)
                                  Text(
                                    item.groupName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: colors.textSecondary,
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
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Zamknij'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    key: const Key('voucher_copy_a4_html_button'),
                    onPressed: () async {
                      final String html =
                          OskAdminVoucherGeneratorView.buildPrintableA4Html(
                        school: school,
                        records: records,
                      );
                      await Clipboard.setData(ClipboardData(text: html));
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Skopiowano arkusz HTML A4 (${records.length} kart QR) do schowka.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.print_rounded, size: 18),
                    label: const Text('Kopiuj arkusz A4 HTML do druku'),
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
