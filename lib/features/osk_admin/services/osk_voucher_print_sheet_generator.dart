import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/features/osk/services/osk_qr_matrix.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Generator arkuszy A4 (układ 2x4 = 8 kart na stronę) z Kartami Startowymi
/// dla kursantów OSK, gotowymi do wydruku na zwykłej drukarce biurowej.
class OskVoucherPrintSheetGenerator {
  const OskVoucherPrintSheetGenerator._();

  /// Liczba kart startowych mieszczących się na jednej stronie A4 (2 kolumny x 4 wiersze).
  static const int cardsPerA4Page = 8;

  /// Domyślny tytuł pakietu na każdej Karcie Startowej Kursanta.
  static const String cardPackageTitle =
      'TWÓJ PAKIET KURSANTA PRO – E-WYKŁADY, TESTY WORD 2026 & AI INSTRUKTOR';

  /// Trzy proste kroki aktywacji dla kursanta drukowane na każdej karcie.
  static const List<String> studentSteps = <String>[
    'Pobierz aplikację „Nauka Jazdy – Testy i Wiedza” (iPhone / Android) lub otwórz na laptopie',
    'Kliknij „Mam kod ze szkoły jazdy” i wpisz powyższy kod',
    'Ukończ moduły teoretyczne i zdaj Egzamin Wewnętrzny, aby rozpocząć jazdy w aucie!',
  ];

  /// Dzieli listę voucherów na strony A4 po maksymalnie [cardsPerPage] kart (domyślnie 8).
  static List<List<OskAdminVoucherRecord>> paginateCards(
    List<OskAdminVoucherRecord> records, {
    int cardsPerPage = cardsPerA4Page,
  }) {
    if (records.isEmpty || cardsPerPage <= 0) {
      return const <List<OskAdminVoucherRecord>>[];
    }
    final List<List<OskAdminVoucherRecord>> pages =
        <List<OskAdminVoucherRecord>>[];
    for (int i = 0; i < records.length; i += cardsPerPage) {
      final int end = (i + cardsPerPage < records.length)
          ? i + cardsPerPage
          : records.length;
      pages.add(List<OskAdminVoucherRecord>.unmodifiable(records.sublist(i, end)));
    }
    return List<List<OskAdminVoucherRecord>>.unmodifiable(pages);
  }

  /// Buduje wektorowy kod QR w formacie SVG na podstawie [OskQrMatrix].
  static String buildQrSvg(
    String data, {
    String darkHex = '#0F172A',
    String lightHex = '#FFFFFF',
    int quietZoneModules = 2,
  }) {
    final OskQrMatrix matrix = OskQrMatrix.fromText(data);
    final int totalSize = matrix.size + quietZoneModules * 2;
    final StringBuffer rects = StringBuffer();

    for (int r = 0; r < matrix.size; r++) {
      for (int c = 0; c < matrix.size; c++) {
        if (matrix.isDark(r, c)) {
          final int x = c + quietZoneModules;
          final int y = r + quietZoneModules;
          rects.write('<rect x="$x" y="$y" width="1.03" height="1.03" fill="$darkHex"/>');
        }
      }
    }

    return '<svg xmlns="http://www.w3.org/2000/svg" '
        'viewBox="0 0 $totalSize $totalSize" '
        'shape-rendering="crispEdges" role="img" '
        'aria-label="Kod QR ${_escapeHtml(data)}">'
        '<rect width="$totalSize" height="$totalSize" fill="$lightHex"/>'
        '$rects'
        '</svg>';
  }

  /// Formatuje kolor akcentu szkoły jako `#RRGGBB`.
  static String formatAccentHex(int accentColorHex) {
    final int rgb = accentColorHex & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Zwraca numer telefonu szkoły do Co-Brandingu OSK (lub czytelny fallback).
  static String resolveSchoolPhone({
    String? schoolPhone,
    required OskAdminSchoolProfile school,
  }) {
    final String cleaned = (schoolPhone ?? '').trim();
    if (cleaned.isNotEmpty) {
      return cleaned;
    }
    if (school.registryNumber.trim().isNotEmpty) {
      return 'OSK ${school.registryNumber.trim()}';
    }
    return 'tel. biuro OSK';
  }

  /// Generuje kompletny dokument HTML5 + SVG A4 (`@media print`) z układem 2x4
  /// (8 kart na stronę) oraz przerywanymi liniami cięcia nożyczkami.
  static String buildPrintableA4Html({
    required OskAdminSchoolProfile school,
    required List<OskAdminVoucherRecord> records,
    String? schoolPhone,
    bool autoPrint = false,
  }) {
    final List<List<OskAdminVoucherRecord>> pages = paginateCards(records);
    final String accentHex = formatAccentHex(school.accentColorHex);
    final String resolvedPhone = resolveSchoolPhone(
      schoolPhone: schoolPhone,
      school: school,
    );
    final StringBuffer pagesHtml = StringBuffer();

    for (int pageIndex = 0; pageIndex < pages.length; pageIndex++) {
      final List<OskAdminVoucherRecord> pageRecords = pages[pageIndex];
      final bool isLastPage = pageIndex == pages.length - 1;
      final StringBuffer cardsHtml = StringBuffer();

      for (final OskAdminVoucherRecord record in pageRecords) {
        final String qrSvg = buildQrSvg(record.code);
        final String groupText = record.groupName?.trim().isNotEmpty == true
            ? record.groupName!.trim()
            : 'Kurs indywidualny';
        final String prefilledStudent =
            record.assignedStudentName?.trim().isNotEmpty == true
                ? _escapeHtml(record.assignedStudentName!.trim())
                : '';

        cardsHtml.writeln('''
      <article class="starter-card">
        <div class="cut-badge" aria-hidden="true">✂</div>
        <header class="card-header">
          <div class="school-brand">
            <span class="school-dot"></span>
            <span class="school-name">${_escapeHtml(school.schoolName)}</span>
          </div>
          <div class="school-phone">${_escapeHtml(resolvedPhone)}</div>
        </header>

        <div class="package-title">${_escapeHtml(cardPackageTitle)}</div>

        <div class="code-qr-row">
          <div class="code-column">
            <div class="code-box">
              <div class="code-label">TWÓJ KOD DOSTĘPU PRO</div>
              <div class="code-value">${_escapeHtml(record.code)}</div>
              <div class="code-meta">Kat. ${_escapeHtml(record.category)} • ${_escapeHtml(record.durationLabel)} • ${_escapeHtml(groupText)}</div>
            </div>
            <ol class="steps-list">
              <li>${_escapeHtml(studentSteps[0])}</li>
              <li>${_escapeHtml(studentSteps[1])}</li>
              <li>${_escapeHtml(studentSteps[2])}</li>
            </ol>
          </div>
          <div class="qr-box">
            $qrSvg
            <div class="qr-caption">Zeskanuj aparatem</div>
          </div>
        </div>

        <footer class="pen-fields">
          <div class="pen-field">
            <span class="pen-label">Imię i nazwisko kursanta:</span>
            <span class="pen-line">$prefilledStudent</span>
          </div>
          <div class="pen-field pen-field-date">
            <span class="pen-label">Data wydania:</span>
            <span class="pen-line"></span>
          </div>
        </footer>
      </article>''');
      }

      pagesHtml.writeln('''
  <section class="a4-page${isLastPage ? '' : ' page-break'}" aria-label="Strona ${pageIndex + 1} z ${pages.length}">
    <div class="sheet-toolbar-meta">
      <span>Arkusz Kart Startowych OSK • ${_escapeHtml(school.schoolName)}</span>
      <span>Strona ${pageIndex + 1} / ${pages.length} (${pageRecords.length} z $cardsPerA4Page kart)</span>
    </div>
    <div class="cards-grid">
      $cardsHtml
    </div>
  </section>''');
    }

    final String printScript = autoPrint
        ? '<script>window.addEventListener("load", function() { window.print(); });</script>'
        : '';

    return '''<!DOCTYPE html>
<html lang="pl">
<head>
  <meta charset="utf-8" />
  <title>Karty Startowe Kursanta A4 – ${_escapeHtml(school.schoolName)}</title>
  <style>
    @page { size: A4; margin: 8mm; }
    * {
      box-sizing: border-box;
      -webkit-print-color-adjust: exact;
      print-color-adjust: exact;
    }
    body {
      font-family: Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif;
      color: #0F172A;
      background: #F1F5F9;
      margin: 0;
      padding: 16px;
    }
    .screen-header {
      max-width: 210mm;
      margin: 0 auto 14px auto;
      padding: 12px 16px;
      background: #FFFFFF;
      border: 1px solid #CBD5E1;
      border-radius: 12px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: 12px;
    }
    .screen-header h1 {
      margin: 0;
      font-size: 15px;
      color: #0F172A;
    }
    .screen-header p {
      margin: 2px 0 0 0;
      font-size: 12px;
      color: #475569;
    }
    .print-btn {
      background: $accentHex;
      color: #FFFFFF;
      border: none;
      border-radius: 8px;
      padding: 9px 14px;
      font-weight: 700;
      font-size: 12px;
      cursor: pointer;
    }
    .a4-page {
      width: 194mm;
      min-height: 278mm;
      margin: 0 auto 16px auto;
      background: #FFFFFF;
      padding: 4mm;
      border-radius: 6px;
      box-shadow: 0 4px 18px rgba(15, 23, 42, 0.08);
    }
    .page-break {
      page-break-after: always;
      break-after: page;
    }
    .sheet-toolbar-meta {
      display: flex;
      justify-content: space-between;
      font-size: 8pt;
      color: #64748B;
      margin-bottom: 3mm;
      padding-bottom: 1.5mm;
      border-bottom: 1px solid #E2E8F0;
    }
    .cards-grid {
      display: grid;
      grid-template-columns: repeat(2, 1fr);
      grid-auto-rows: 64mm;
      gap: 4mm;
    }
    .starter-card {
      position: relative;
      border: 1.2pt dashed #94A3B8;
      border-radius: 6px;
      padding: 3.2mm 3.5mm;
      display: flex;
      flex-direction: column;
      justify-content: space-between;
      background: #FFFFFF;
      page-break-inside: avoid;
      break-inside: avoid;
    }
    .cut-badge {
      position: absolute;
      top: -7pt;
      right: 6pt;
      background: #FFFFFF;
      padding: 0 3px;
      font-size: 8.5pt;
      color: #64748B;
      line-height: 1;
    }
    .card-header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: 6px;
      border-bottom: 1px solid #E2E8F0;
      padding-bottom: 1.5mm;
    }
    .school-brand {
      display: flex;
      align-items: center;
      gap: 5px;
      min-width: 0;
    }
    .school-dot {
      width: 7px;
      height: 7px;
      border-radius: 50%;
      background: $accentHex;
      flex-shrink: 0;
    }
    .school-name {
      font-size: 8.5pt;
      font-weight: 800;
      color: $accentHex;
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
    }
    .school-phone {
      font-size: 7.5pt;
      font-weight: 700;
      color: #334155;
      white-space: nowrap;
    }
    .package-title {
      font-size: 6.7pt;
      font-weight: 800;
      color: #0F172A;
      letter-spacing: 0.2px;
      margin: 1.4mm 0 1.2mm 0;
      text-transform: uppercase;
    }
    .code-qr-row {
      display: flex;
      gap: 2.8mm;
      align-items: stretch;
      flex: 1;
    }
    .code-column {
      flex: 1;
      display: flex;
      flex-direction: column;
      justify-content: space-between;
      min-width: 0;
    }
    .code-box {
      border: 1.4pt solid $accentHex;
      background: #F8FAFC;
      border-radius: 5px;
      padding: 1.6mm 2.2mm;
    }
    .code-label {
      font-size: 6pt;
      font-weight: 700;
      color: #475569;
      letter-spacing: 0.3px;
    }
    .code-value {
      font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
      font-size: 10pt;
      font-weight: 800;
      color: #0F172A;
      letter-spacing: 0.4px;
      margin-top: 0.4mm;
      word-break: break-all;
    }
    .code-meta {
      font-size: 6.2pt;
      color: #475569;
      margin-top: 0.5mm;
    }
    .steps-list {
      margin: 1.4mm 0 0 0;
      padding-left: 3.6mm;
      font-size: 6.2pt;
      line-height: 1.28;
      color: #1E293B;
    }
    .steps-list li {
      margin-bottom: 0.4mm;
    }
    .qr-box {
      width: 23mm;
      flex-shrink: 0;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      border: 1px solid #CBD5E1;
      border-radius: 5px;
      padding: 1.4mm;
      background: #FFFFFF;
    }
    .qr-box svg {
      width: 19.5mm;
      height: 19.5mm;
      display: block;
    }
    .qr-caption {
      font-size: 5.5pt;
      font-weight: 600;
      color: #475569;
      margin-top: 0.8mm;
      text-align: center;
    }
    .pen-fields {
      display: flex;
      gap: 3mm;
      margin-top: 1.6mm;
      padding-top: 1.4mm;
      border-top: 1px dotted #CBD5E1;
      font-size: 6.4pt;
      color: #334155;
    }
    .pen-field {
      flex: 1.5;
      display: flex;
      align-items: flex-end;
      gap: 3px;
    }
    .pen-field-date {
      flex: 0.9;
    }
    .pen-label {
      white-space: nowrap;
      font-weight: 600;
    }
    .pen-line {
      flex: 1;
      border-bottom: 1px solid #64748B;
      min-height: 8pt;
      font-weight: 700;
      color: #0F172A;
      padding-left: 2px;
    }
    @media print {
      body {
        background: #FFFFFF;
        padding: 0;
      }
      .screen-header {
        display: none !important;
      }
      .a4-page {
        width: 100%;
        min-height: auto;
        margin: 0;
        padding: 0;
        box-shadow: none;
        border-radius: 0;
      }
    }
  </style>
</head>
<body>
  <div class="screen-header">
    <div>
      <h1>Karty Startowe Kursanta PRO (Arkusz A4) – ${_escapeHtml(school.schoolName)}</h1>
      <p>Łącznie ${records.length} kart (${pages.length} str. A4, układ 2×4 z liniami cięcia). Naciśnij Drukuj lub Ctrl+P / Cmd+P.</p>
    </div>
    <button class="print-btn" type="button" onclick="window.print()">🖨️ Drukuj arkusz A4</button>
  </div>
  $pagesHtml
  $printScript
</body>
</html>''';
  }

  @visibleForTesting
  static String escapeHtml(String value) => _escapeHtml(value);

  static String _escapeHtml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}
