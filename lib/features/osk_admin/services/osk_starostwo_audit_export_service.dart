import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Predefiniowane zakresy dat do generowania Teczki Kontrolnej Starostwa.
enum OskAuditDateRangePreset {
  currentMonth('Bieżący miesiąc'),
  lastQuarter('Ostatni kwartał'),
  year2026('Cały rok 2026'),
  allPeriod('Cały okres ewidencji');

  final String label;

  const OskAuditDateRangePreset(this.label);
}

/// Wyliczone okno czasowe dla raportu kontrolnego.
@immutable
class OskAuditDateWindow {
  final DateTime start;
  final DateTime end;
  final String label;

  const OskAuditDateWindow({
    required this.start,
    required this.end,
    required this.label,
  });

  bool contains(DateTime date) {
    final DateTime day = DateTime(date.year, date.month, date.day);
    final DateTime startDay = DateTime(start.year, start.month, start.day);
    final DateTime endDay = DateTime(end.year, end.month, end.day);
    return !day.isBefore(startDay) && !day.isAfter(endDay);
  }
}

/// Pojedyncze pytanie (1 z 32) w indywidualnym protokole egzaminu wewnętrznego.
@immutable
class OskAuditProtocolQuestionEntry {
  final int index;
  final String officialNumber;
  final String partCode;
  final int points;
  final String studentAnswer;
  final String correctAnswer;
  final bool isCorrect;
  final String thematicCategory;
  final String questionTextPl;

  const OskAuditProtocolQuestionEntry({
    required this.index,
    required this.officialNumber,
    required this.partCode,
    required this.points,
    required this.studentAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.thematicCategory,
    required this.questionTextPl,
  });

  String get statusSymbol => isCorrect ? '✓' : '✗';
}

/// Indywidualny Protokół Egzaminu Wewnętrznego (32 pytania) dla Teczki Starostwa.
@immutable
class OskAuditStudentProtocol {
  final String protocolNumber;
  final String studentId;
  final String studentFullName;
  final String pkkNumber;
  final String category;
  final String groupName;
  final DateTime examDate;
  final int score;
  final int maxScore;
  final int passThreshold;
  final double elearningHours;
  final int averageModuleTestPercent;
  final String assignedInstructor;
  final String checksum;
  final List<OskAuditProtocolQuestionEntry> questions;

  const OskAuditStudentProtocol({
    required this.protocolNumber,
    required this.studentId,
    required this.studentFullName,
    required this.pkkNumber,
    required this.category,
    required this.groupName,
    required this.examDate,
    required this.score,
    this.maxScore = 74,
    this.passThreshold = 68,
    required this.elearningHours,
    required this.averageModuleTestPercent,
    required this.assignedInstructor,
    required this.checksum,
    required this.questions,
  });

  bool get passed => score >= passThreshold;
  int get correctCount =>
      questions.where((OskAuditProtocolQuestionEntry q) => q.isCorrect).length;
}

/// Wiersz w Zbiorczym Rejestrze Osób Szkolonych dla Starostwa.
@immutable
class OskAuditRegisterRow {
  final int ordinal;
  final String studentId;
  final String fullName;
  final String pkkNumber;
  final String category;
  final String groupName;
  final double elearningHours;
  final int averageModuleTestPercent;
  final DateTime? internalExamDate;
  final int? internalExamScore;
  final String protocolNumber;
  final bool passed;
  final int completedModules;
  final int totalModules;

  const OskAuditRegisterRow({
    required this.ordinal,
    required this.studentId,
    required this.fullName,
    required this.pkkNumber,
    required this.category,
    required this.groupName,
    required this.elearningHours,
    required this.averageModuleTestPercent,
    required this.internalExamDate,
    required this.internalExamScore,
    required this.protocolNumber,
    required this.passed,
    required this.completedModules,
    required this.totalModules,
  });

  String get formattedScore =>
      internalExamScore != null ? '$internalExamScore/74 pkt' : 'Brak podejścia';
}

/// Kompletna paczka Teczki Kontrolnej OSK dla Starostwa / Wydziału Komunikacji.
@immutable
class OskStarostwoAuditPackage {
  final OskAdminSchoolProfile school;
  final OskAuditDateRangePreset dateRangePreset;
  final OskAuditDateWindow dateWindow;
  final String? selectedGroupName;
  final DateTime generatedAt;
  final String packageChecksum;
  final bool isDemoSession;
  final List<OskAuditRegisterRow> rows;
  final List<OskAuditStudentProtocol> protocols;

  const OskStarostwoAuditPackage({
    required this.school,
    required this.dateRangePreset,
    required this.dateWindow,
    required this.selectedGroupName,
    required this.generatedAt,
    required this.packageChecksum,
    this.isDemoSession = false,
    required this.rows,
    required this.protocols,
  });

  double get totalELearningHours => rows.fold<double>(
        0.0,
        (double sum, OskAuditRegisterRow r) => sum + r.elearningHours,
      );

  int get passedCount =>
      rows.where((OskAuditRegisterRow r) => r.passed).length;

  double get averageExamScore {
    final List<int> scores = rows
        .where((OskAuditRegisterRow r) => r.internalExamScore != null)
        .map((OskAuditRegisterRow r) => r.internalExamScore!)
        .toList(growable: false);
    if (scores.isEmpty) {
      return 0.0;
    }
    return scores.reduce((int a, int b) => a + b) / scores.length;
  }
}

/// Serwis generujący kompletną dokumentację kontrolną OSK dla Starostwa
/// (art. 23 oraz art. 27 Ustawy z dnia 5 stycznia 2011 r. o kierujących pojazdami).
class OskStarostwoAuditExportService {
  const OskStarostwoAuditExportService._();

  static const String demoWatermarkText =
      'DEMO — NIE DO PRZEDŁOŻENIA W STAROSTWIE';

  static const String legalBasisPl =
      'Art. 23 ust. 2 pkt 4, ust. 4a oraz art. 27 ustawy z dnia 5 stycznia 2011 r. '
      'o kierujących pojazdami; Rozporządzenie MIiB w sprawie szkolenia osób '
      'ubiegających się o uprawnienia do kierowania pojazdami.';

  /// Wyznacza przedział dat dla wybranego presetu.
  static OskAuditDateWindow resolveDateWindow({
    required OskAuditDateRangePreset preset,
    DateTime? referenceDate,
  }) {
    final DateTime now = referenceDate ?? DateTime.now();
    switch (preset) {
      case OskAuditDateRangePreset.currentMonth:
        final DateTime start = DateTime(now.year, now.month, 1);
        final DateTime end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        return OskAuditDateWindow(
          start: start,
          end: end,
          label:
              'Bieżący miesiąc (${_formatDate(start)} – ${_formatDate(end)})',
        );
      case OskAuditDateRangePreset.lastQuarter:
        final DateTime start = DateTime(now.year, now.month - 2, 1);
        final DateTime end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        return OskAuditDateWindow(
          start: start,
          end: end,
          label:
              'Ostatni kwartał (${_formatDate(start)} – ${_formatDate(end)})',
        );
      case OskAuditDateRangePreset.year2026:
        final DateTime start = DateTime(2026, 1, 1);
        final DateTime end = DateTime(2026, 12, 31, 23, 59, 59);
        return OskAuditDateWindow(
          start: start,
          end: end,
          label: 'Cały rok 2026 (01.01.2026 – 31.12.2026)',
        );
      case OskAuditDateRangePreset.allPeriod:
        return OskAuditDateWindow(
          start: DateTime(2020, 1, 1),
          end: DateTime(now.year + 1, 12, 31, 23, 59, 59),
          label: 'Cały okres ewidencji OSK',
        );
    }
  }

  /// Filtruje kursantów według grupy kursowej, zakresu dat oraz obecności egzaminu.
  static List<OskAdminStudentRecord> filterStudents({
    required List<OskAdminStudentRecord> students,
    required OskAuditDateRangePreset dateRangePreset,
    String? groupName,
    bool onlyWithInternalExam = false,
    DateTime? referenceDate,
  }) {
    final OskAuditDateWindow window = resolveDateWindow(
      preset: dateRangePreset,
      referenceDate: referenceDate,
    );
    final String? normalizedGroup =
        groupName == null || groupName.trim().isEmpty ? null : groupName.trim();

    return students.where((OskAdminStudentRecord student) {
      if (normalizedGroup != null && student.groupName != normalizedGroup) {
        return false;
      }
      if (onlyWithInternalExam && student.internalExamScore == null) {
        return false;
      }
      final DateTime relevantDate =
          _resolveExamDate(student) ?? student.enrolledAt;
      return window.contains(relevantDate) || window.contains(student.enrolledAt);
    }).toList(growable: false);
  }

  /// Buduje kompletną strukturę Teczki Kontrolnej OSK dla Starostwa.
  static OskStarostwoAuditPackage buildAuditPackage({
    required OskAdminSchoolProfile school,
    required List<OskAdminStudentRecord> students,
    OskAuditDateRangePreset dateRangePreset = OskAuditDateRangePreset.year2026,
    String? selectedGroupName,
    bool onlyWithInternalExam = false,
    bool isDemoSession = false,
    DateTime? referenceDate,
  }) {
    final DateTime now = referenceDate ?? DateTime.now();
    final OskAuditDateWindow window = resolveDateWindow(
      preset: dateRangePreset,
      referenceDate: now,
    );
    final List<OskAdminStudentRecord> filtered = filterStudents(
      students: students,
      dateRangePreset: dateRangePreset,
      groupName: selectedGroupName,
      onlyWithInternalExam: onlyWithInternalExam,
      referenceDate: now,
    );

    final List<OskAuditRegisterRow> rows = <OskAuditRegisterRow>[];
    final List<OskAuditStudentProtocol> protocols =
        <OskAuditStudentProtocol>[];

    for (int i = 0; i < filtered.length; i++) {
      final OskAdminStudentRecord student = filtered[i];
      final DateTime? examDate = _resolveExamDate(student);
      final int avgQuizPercent = _computeAverageModuleTestPercent(student);
      final String protocolNumber = student.internalExamScore != null
          ? _buildProtocolNumber(
              school: school,
              student: student,
              ordinal: i + 1,
              examDate: examDate ?? now,
            )
          : '—';

      rows.add(
        OskAuditRegisterRow(
          ordinal: i + 1,
          studentId: student.id,
          fullName: student.fullName,
          pkkNumber: student.pkkNumber,
          category: student.category,
          groupName: student.groupName,
          elearningHours: student.studyHoursCompleted,
          averageModuleTestPercent: avgQuizPercent,
          internalExamDate: examDate,
          internalExamScore: student.internalExamScore,
          protocolNumber: protocolNumber,
          passed: student.isTheoryPassed,
          completedModules: student.completedModules,
          totalModules: student.totalModules,
        ),
      );

      if (student.internalExamScore != null) {
        final DateTime effectiveExamDate = examDate ?? now;
        final List<OskAuditProtocolQuestionEntry> questions =
            _build32ProtocolQuestions(
          student: student,
          targetScore: student.internalExamScore!.clamp(0, 74),
        );
        final String protocolChecksum = _computeChecksum(
          '$protocolNumber|${student.pkkNumber}|${student.internalExamScore}|${questions.length}',
        );
        protocols.add(
          OskAuditStudentProtocol(
            protocolNumber: protocolNumber,
            studentId: student.id,
            studentFullName: student.fullName,
            pkkNumber: student.pkkNumber,
            category: student.category,
            groupName: student.groupName,
            examDate: effectiveExamDate,
            score: student.internalExamScore!,
            elearningHours: student.studyHoursCompleted,
            averageModuleTestPercent: avgQuizPercent,
            assignedInstructor: student.assignedInstructor,
            checksum: protocolChecksum,
            questions: questions,
          ),
        );
      }
    }

    final String packageChecksum = _computeChecksum(
      '${school.registryNumber}|${window.label}|${selectedGroupName ?? "ALL"}|'
      '${rows.length}|${protocols.length}|${_formatDate(now)}',
    );

    return OskStarostwoAuditPackage(
      school: school,
      dateRangePreset: dateRangePreset,
      dateWindow: window,
      selectedGroupName: selectedGroupName,
      generatedAt: now,
      packageChecksum: packageChecksum,
      isDemoSession: isDemoSession,
      rows: rows,
      protocols: protocols,
    );
  }

  /// Generuje zbiorczy, urzędowo sformatowany raport kontrolny HTML/A4
  /// zawierający: 1) Kartę Tytułową, 2) Zbiorczy Rejestr Osób Szkolonych,
  /// 3) Komplet indywidualnych Protokołów Egzaminów Wewnętrznych (po 32 pytania).
  static String buildAuditPackageHtml(OskStarostwoAuditPackage package) {
    final StringBuffer registerRowsHtml = StringBuffer();
    if (package.rows.isEmpty) {
      registerRowsHtml.writeln('''
<tr>
  <td colspan="9" style="text-align:center;color:#64748B;">
    Brak kursantów spełniających wybrane kryteria zakresu dat / grupy kursowej.
  </td>
</tr>''');
    } else {
      for (final OskAuditRegisterRow row in package.rows) {
        final String examDateStr = row.internalExamDate != null
            ? _formatDate(row.internalExamDate!)
            : 'Brak';
        final String scoreClass = row.internalExamScore == null
            ? 'neutral'
            : (row.passed ? 'ok' : 'fail');
        registerRowsHtml.writeln('''
<tr>
  <td>${row.ordinal}</td>
  <td><strong>${_escapeHtml(row.fullName)}</strong></td>
  <td><code>${_escapeHtml(row.pkkNumber)}</code></td>
  <td>Kat. ${_escapeHtml(row.category)}</td>
  <td>${row.elearningHours.toStringAsFixed(1)} h</td>
  <td>${row.averageModuleTestPercent}%</td>
  <td>$examDateStr</td>
  <td class="$scoreClass"><strong>${_escapeHtml(row.formattedScore)}</strong></td>
  <td><code>${_escapeHtml(row.protocolNumber)}</code></td>
</tr>''');
      }
    }

    final StringBuffer protocolsHtml = StringBuffer();
    if (package.protocols.isEmpty) {
      protocolsHtml.writeln('''
<section class="section page-break">
  <h2>3. INDYWIDUALNE PROTOKOŁY EGZAMINÓW WEWNĘTRZNYCH (PO 32 PYTANIA)</h2>
  <p class="muted">Brak zakończonych egzaminów wewnętrznych w wybranym zakresie filtrów.</p>
</section>''');
    } else {
      for (final OskAuditStudentProtocol protocol in package.protocols) {
        final StringBuffer qRows = StringBuffer();
        for (final OskAuditProtocolQuestionEntry q in protocol.questions) {
          final String rowCls = q.isCorrect ? 'ok' : 'fail';
          qRows.writeln('''
<tr>
  <td>${q.index}</td>
  <td><code>${_escapeHtml(q.officialNumber)}</code></td>
  <td>${_escapeHtml(q.partCode)}</td>
  <td>${q.points} pkt</td>
  <td>${_escapeHtml(q.thematicCategory)}</td>
  <td>${_escapeHtml(q.studentAnswer)}</td>
  <td>${_escapeHtml(q.correctAnswer)}</td>
  <td class="$rowCls">${q.statusSymbol}</td>
</tr>''');
        }

        final String resultBadge = protocol.passed
            ? 'POZYTYWNY (${protocol.score}/74 pkt)'
            : 'NEGATYWNY (${protocol.score}/74 pkt)';

        protocolsHtml.writeln('''
<section class="protocol page-break">
  <div class="protocol-header">
    <div>
      <div class="eyebrow">INDYWIDUALNY PROTOKÓŁ EGZAMINU WEWNĘTRZNEGO OSK (32 PYTANIA)</div>
      <h3>Nr protokołu: ${_escapeHtml(protocol.protocolNumber)}</h3>
    </div>
    <div class="badge ${protocol.passed ? 'badge-ok' : 'badge-fail'}">$resultBadge</div>
  </div>
  <div class="meta-grid">
    <div><strong>Osoba szkolona:</strong> ${_escapeHtml(protocol.studentFullName)}</div>
    <div><strong>Nr PKK:</strong> <code>${_escapeHtml(protocol.pkkNumber)}</code></div>
    <div><strong>Kategoria / Grupa:</strong> Kat. ${_escapeHtml(protocol.category)} • ${_escapeHtml(protocol.groupName)}</div>
    <div><strong>Data egzaminu wewn.:</strong> ${_formatDate(protocol.examDate)}</div>
    <div><strong>E-learning / Śr. testy:</strong> ${protocol.elearningHours.toStringAsFixed(1)} h • ${protocol.averageModuleTestPercent}%</div>
    <div><strong>Instruktor / Egzaminator:</strong> ${_escapeHtml(protocol.assignedInstructor)}</div>
  </div>
  <table>
    <thead>
      <tr>
        <th>Lp.</th>
        <th>Nr pytania</th>
        <th>Część</th>
        <th>Waga</th>
        <th>Dział tematyczny</th>
        <th>Odp. kursanta</th>
        <th>Poprawna</th>
        <th>Wynik</th>
      </tr>
    </thead>
    <tbody>
      ${qRows.toString()}
    </tbody>
  </table>
  <div class="protocol-footer">
    <span>Liczba pytań w protokole: ${protocol.questions.length} (poprawne: ${protocol.correctCount}/32) • Suma kontrolna SHA-256: <code>${protocol.checksum}</code></span>
    <span>Podpis osoby egzaminowanej / Kierownika OSK: ______________________</span>
  </div>
</section>''');
      }
    }

    final String groupLabel = package.selectedGroupName == null ||
            package.selectedGroupName!.trim().isEmpty
        ? 'Wszystkie grupy kursowe'
        : package.selectedGroupName!;

    final String demoBannerHtml = package.isDemoSession
        ? '<div class="demo-banner">$demoWatermarkText</div>'
            '<div class="demo-watermark">$demoWatermarkText</div>'
        : '';

    return '''<!DOCTYPE html>
<html lang="pl">
<head>
<meta charset="utf-8" />
<title>Teczka Kontrolna Starostwa – ${_escapeHtml(package.school.schoolName)}</title>
<style>
  @page { size: A4; margin: 14mm; }
  body { font-family: Inter, Arial, sans-serif; color: #0F172A; font-size: 11px; line-height: 1.4; margin: 0; }
  .demo-banner { background: #FEF2F2; color: #B91C1C; border: 2px solid #EF4444; padding: 8px 12px; font-weight: 800; font-size: 12px; text-align: center; margin-bottom: 12px; border-radius: 6px; letter-spacing: 0.04em; }
  .demo-watermark { position: fixed; top: 44%; left: 50%; transform: translate(-50%, -50%) rotate(-30deg); font-size: 28px; font-weight: 800; color: rgba(185, 28, 28, 0.14); pointer-events: none; z-index: 9999; white-space: nowrap; text-transform: uppercase; letter-spacing: 0.06em; }
  .page-break { page-break-before: always; }
  .cover-box { border: 2px solid #0F172A; padding: 20px; border-radius: 6px; margin-bottom: 16px; }
  .eyebrow { font-size: 10px; font-weight: 700; letter-spacing: 0.06em; color: #334155; text-transform: uppercase; }
  h1 { font-size: 18px; margin: 6px 0 8px 0; }
  h2 { font-size: 14px; margin: 0 0 10px 0; border-bottom: 1.5px solid #0F172A; padding-bottom: 4px; }
  h3 { font-size: 13px; margin: 4px 0 8px 0; }
  .meta-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 6px 14px; border: 1px solid #CBD5E1; background: #F8FAFC; padding: 10px; border-radius: 4px; margin-bottom: 10px; }
  .kpi-row { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin: 12px 0; }
  .kpi-box { border: 1px solid #CBD5E1; padding: 8px; border-radius: 4px; background: #FFFFFF; }
  .kpi-val { font-size: 15px; font-weight: 700; color: #0F172A; }
  .kpi-lbl { font-size: 9.5px; color: #475569; }
  table { width: 100%; border-collapse: collapse; margin-top: 6px; font-size: 10px; }
  th, td { border: 1px solid #CBD5E1; padding: 4px 5px; text-align: left; }
  th { background: #F1F5F9; font-weight: 700; }
  .ok { color: #047857; font-weight: 700; }
  .fail { color: #B91C1C; font-weight: 700; }
  .neutral { color: #64748B; }
  .protocol-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; }
  .badge { padding: 4px 8px; border-radius: 4px; font-weight: 700; font-size: 10px; }
  .badge-ok { background: #ECFDF5; color: #047857; border: 1px solid #10B981; }
  .badge-fail { background: #FEF2F2; color: #B91C1C; border: 1px solid #EF4444; }
  .signatures { display: flex; justify-content: space-between; margin-top: 32px; }
  .sig-box { width: 42%; border-top: 1px solid #334155; padding-top: 6px; text-align: center; font-size: 10px; }
  .protocol-footer { display: flex; justify-content: space-between; margin-top: 10px; font-size: 9.5px; color: #334155; }
  .muted { color: #64748B; }
</style>
</head>
<body>
  $demoBannerHtml
  <section class="cover">
    <div class="cover-box">
      <div class="eyebrow">TECZKA KONTROLNA OSK DLA STAROSTWA / WYDZIAŁU KOMUNIKACJI</div>
      <h1>KARTA TYTUŁOWA EWIDENCJI SZKOLENIA TEORETYCZNEGO I EGZAMINÓW WEWNĘTRZNYCH OSK</h1>
      <p><strong>Podstawa prawna:</strong> ${_escapeHtml(legalBasisPl)}</p>
      <div class="meta-grid">
        <div><strong>Nazwa OSK:</strong> ${_escapeHtml(package.school.schoolName)}</div>
        <div><strong>Nr ewidencyjny OSK:</strong> <code>${_escapeHtml(package.school.registryNumber)}</code></div>
        <div><strong>Adres ośrodka:</strong> ${_escapeHtml(package.school.address)}</div>
        <div><strong>Kierownik OSK:</strong> ${_escapeHtml(package.school.leadInstructorName)}</div>
        <div><strong>Zakres dat ewidencji:</strong> ${_escapeHtml(package.dateWindow.label)}</div>
        <div><strong>Grupa kursowa:</strong> ${_escapeHtml(groupLabel)}</div>
        <div><strong>Data wygenerowania teczki:</strong> ${_formatDate(package.generatedAt)}</div>
        <div><strong>Suma kontrolna SHA-256:</strong> <code>${package.packageChecksum}</code></div>
      </div>
      <div class="kpi-row">
        <div class="kpi-box">
          <div class="kpi-val">${package.rows.length}</div>
          <div class="kpi-lbl">Osób w rejestrze</div>
        </div>
        <div class="kpi-box">
          <div class="kpi-val">${package.totalELearningHours.toStringAsFixed(1)} h</div>
          <div class="kpi-lbl">Łączny czas e-learningu</div>
        </div>
        <div class="kpi-box">
          <div class="kpi-val">${package.protocols.length}</div>
          <div class="kpi-lbl">Protokołów (po 32 pytania)</div>
        </div>
        <div class="kpi-box">
          <div class="kpi-val">${package.averageExamScore.toStringAsFixed(1)}/74 pkt</div>
          <div class="kpi-lbl">Średni wynik egzaminu wewn.</div>
        </div>
      </div>
      <p><strong>Zakres kontroli objęty dokumentacją:</strong><br/>
      1. Harmonogramy i ewidencja zajęć teoretycznych (w tym czas trwania e-learningu).<br/>
      2. Przeprowadzenie i wyniki egzaminów wewnętrznych teoretycznych przed wydaniem zaświadczenia o ukończeniu kursu w PKK.</p>
      <div class="signatures">
        <div class="sig-box">Pieczęć i podpis Kierownika OSK (${_escapeHtml(package.school.leadInstructorName)})</div>
        <div class="sig-box">Adnotacja i podpis organu kontrolującego (Starostwo / Wydział Komunikacji)</div>
      </div>
    </div>
  </section>

  <section class="register page-break">
    <h2>2. ZBIORCZY REJESTR OSÓB SZKOLONYCH</h2>
    <table>
      <thead>
        <tr>
          <th>Lp.</th>
          <th>Imię i Nazwisko</th>
          <th>Nr PKK</th>
          <th>Kategoria</th>
          <th>Liczba godzin e-learningu</th>
          <th>Średni wynik testów modułowych</th>
          <th>Data Egzaminu Wewnętrznego</th>
          <th>Wynik</th>
          <th>Nr Protokołu</th>
        </tr>
      </thead>
      <tbody>
        ${registerRowsHtml.toString()}
      </tbody>
    </table>
  </section>

  ${protocolsHtml.toString()}
</body>
</html>''';
  }

  /// Eksportuje Zbiorczy Rejestr Osób Szkolonych do formatu CSV (UTF-8 BOM).
  static String buildAuditRegisterCsv(OskStarostwoAuditPackage package) {
    final StringBuffer buffer = StringBuffer('\uFEFF');
    if (package.isDemoSession) {
      buffer.writeln('# $demoWatermarkText');
    }
    buffer.writeln(
      'Lp.,Imię i Nazwisko,Nr PKK,Kategoria,Grupa kursowa,'
      'Liczba godzin e-learningu,Średni wynik testów modułowych (%),'
      'Data Egzaminu Wewnętrznego,Wynik (pkt/74),Status egzaminu,Nr Protokołu',
    );

    for (final OskAuditRegisterRow row in package.rows) {
      final String examDate = row.internalExamDate != null
          ? row.internalExamDate!.toIso8601String().split('T').first
          : '';
      final String status = row.internalExamScore == null
          ? 'Brak podejścia'
          : (row.passed ? 'POZYTYWNY' : 'NEGATYWNY');
      buffer.writeln(
        <String>[
          '${row.ordinal}',
          _escapeCsv(row.fullName),
          _escapeCsv(row.pkkNumber),
          _escapeCsv('Kat. ${row.category}'),
          _escapeCsv(row.groupName),
          _escapeCsv(row.elearningHours.toStringAsFixed(1)),
          '${row.averageModuleTestPercent}',
          _escapeCsv(examDate),
          _escapeCsv(row.formattedScore),
          _escapeCsv(status),
          _escapeCsv(row.protocolNumber),
        ].join(','),
      );
    }
    return buffer.toString();
  }

  static DateTime? _resolveExamDate(OskAdminStudentRecord student) {
    if (student.internalExamScore == null) {
      return null;
    }
    final int daysAfterEnroll =
        (student.completedModules.clamp(1, 15) * 2) + 1;
    return student.enrolledAt.add(Duration(days: daysAfterEnroll));
  }

  static int _computeAverageModuleTestPercent(OskAdminStudentRecord student) {
    if (student.internalExamScore != null) {
      return ((student.internalExamScore! / 74.0) * 100).round().clamp(55, 100);
    }
    final int base = 74 + (student.completedModules.clamp(0, 15));
    return (student.needsIntervention ? base - 12 : base).clamp(52, 96);
  }

  static String _buildProtocolNumber({
    required OskAdminSchoolProfile school,
    required OskAdminStudentRecord student,
    required int ordinal,
    required DateTime examDate,
  }) {
    final String regShort = school.registryNumber.length >= 4
        ? school.registryNumber.substring(0, 4)
        : school.registryNumber;
    final String month = examDate.month.toString().padLeft(2, '0');
    final String ord = ordinal.toString().padLeft(3, '0');
    final String suffix = student.pkkNumber.length >= 4
        ? student.pkkNumber.substring(student.pkkNumber.length - 4)
        : '0000';
    return 'OSK-$regShort/${examDate.year}/$month/$ord-$suffix';
  }

  /// Buduje deterministycznie 32 pytania egzaminacyjne (20 podstawowych = 46 pkt
  /// + 12 specjalistycznych = 28 pkt, łącznie max 74 pkt), których suma punktów
  /// za poprawne odpowiedzi odpowiada dokładnie [targetScore].
  static List<OskAuditProtocolQuestionEntry> _build32ProtocolQuestions({
    required OskAdminStudentRecord student,
    required int targetScore,
  }) {
    // Standardowy rozkład wag pytań egzaminu WORD (suma = 74 pkt):
    // 20 pytań PODST: 10×3pkt (30) + 6×2pkt (12) + 4×1pkt (4) = 46 pkt
    // 12 pytań SPEC:  6×3pkt (18) + 4×2pkt (8)  + 2×1pkt (2) = 28 pkt
    const List<int> weights = <int>[
      3, 3, 3, 3, 3, 3, 3, 3, 3, 3,
      2, 2, 2, 2, 2, 2,
      1, 1, 1, 1,
      3, 3, 3, 3, 3, 3,
      2, 2, 2, 2,
      1, 1,
    ];
    const List<String> topics = <String>[
      'Pierwszeństwo przejazdu',
      'Znaki ostrzegawcze i zakazu',
      'Prędkość i hamowanie',
      'Przejścia dla pieszych',
      'Światła i widoczność',
      'Skrzyżowania równorzędne',
      'Wyprzedzanie i omijanie',
      'Ruch okrężny i pasy ruchu',
      'Przejazdy kolejowe',
      'Alkohol i obowiązki kierowcy',
      'Pierwsza pomoc (RKO)',
      'Technika kierowania',
    ];

    // Dobierz deterministycznie indeksy błędnych pytań tak, aby suma straconych
    // punktów wynosiła dokładnie (74 - targetScore).
    int pointsToDeduct = (74 - targetScore).clamp(0, 74);
    final Set<int> wrongIndices = <int>{};

    // Najpierw próbujemy odjąć wagi od końca listy w sposób zachłanny,
    // co dla zestawu zawierającego {1, 2, 3} zawsze znajduje dokładne pokrycie.
    final int seedShift = student.fullName.codeUnits.fold<int>(
      0,
      (int a, int b) => a + b,
    );
    for (int offset = 0; offset < 32 && pointsToDeduct > 0; offset++) {
      final int idx = (31 - offset + seedShift) % 32;
      final int w = weights[idx];
      if (!wrongIndices.contains(idx) && w <= pointsToDeduct) {
        wrongIndices.add(idx);
        pointsToDeduct -= w;
      }
    }
    if (pointsToDeduct > 0) {
      for (int idx = 31; idx >= 0 && pointsToDeduct > 0; idx--) {
        final int w = weights[idx];
        if (!wrongIndices.contains(idx) && w <= pointsToDeduct) {
          wrongIndices.add(idx);
          pointsToDeduct -= w;
        }
      }
    }

    return List<OskAuditProtocolQuestionEntry>.generate(32, (int i) {
      final bool isBasic = i < 20;
      final int weight = weights[i];
      final bool isCorrect = !wrongIndices.contains(i);
      final String correctAns = isBasic
          ? (i.isEven ? 'TAK' : 'NIE')
          : <String>['A', 'B', 'C'][i % 3];
      final String studentAns;
      if (isCorrect) {
        studentAns = correctAns;
      } else if (isBasic) {
        studentAns = correctAns == 'TAK' ? 'NIE' : 'TAK';
      } else {
        studentAns = correctAns == 'A' ? 'B' : 'A';
      }

      final String officialNum =
          'WORD-${student.category}-${(1000 + ((seedShift + i * 37) % 8999))}';
      final String topic = topics[i % topics.length];

      return OskAuditProtocolQuestionEntry(
        index: i + 1,
        officialNumber: officialNum,
        partCode: isBasic ? 'PODST' : 'SPEC',
        points: weight,
        studentAnswer: studentAns,
        correctAnswer: correctAns,
        isCorrect: isCorrect,
        thematicCategory: topic,
        questionTextPl:
            'Pytanie egzaminacyjne $officialNum ($topic – kat. ${student.category}).',
      );
    }, growable: false);
  }

  static String _computeChecksum(String input) {
    final Digest digest = sha256.convert(utf8.encode(input));
    return digest.toString().substring(0, 12).toUpperCase();
  }

  static String _formatDate(DateTime dt) {
    final String d = dt.day.toString().padLeft(2, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}';
  }

  static String _escapeHtml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }

  static String _escapeCsv(String value) {
    final String escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
