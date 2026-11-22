import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_integrity_guard_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_internal_exam_service.dart';

/// Pojedynczy wiersz tabeli 32 pytań w Oficjalnym Protokole Egzaminu Wewnętrznego OSK.
@immutable
class OskProtocolQuestionRow {
  final int index;
  final int questionId;
  final String officialNumber;
  final String partCode;
  final int points;
  final String studentAnswer;
  final String correctAnswer;
  final bool isCorrect;
  final String thematicCategory;
  final String questionTextPl;

  const OskProtocolQuestionRow({
    required this.index,
    required this.questionId,
    required this.officialNumber,
    required this.partCode,
    required this.points,
    required this.studentAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    this.thematicCategory = '',
    this.questionTextPl = '',
  });

  String get statusSymbol => isCorrect ? '✓' : '✗';
  String get displayStudentAnswer =>
      studentAnswer.trim().isEmpty ? 'Brak' : studentAnswer.trim();
  String get displayCorrectAnswer =>
      correctAnswer.trim().isEmpty ? '—' : correctAnswer.trim();
}

/// Raport Diagnostyczny AI dla Instruktora Jazdy Praktycznej przed 1. jazdą w mieście.
@immutable
class OskInstructorDiagnosticReport {
  final List<String> strengths;
  final List<String> urbanFocusAreas;
  final List<OskDiagnosticCategorySummary> categoryBreakdown;
  final List<String> strongModuleTitles;
  final List<String> weakModuleTitles;
  final String overallReadinessSummaryPl;

  const OskInstructorDiagnosticReport({
    required this.strengths,
    required this.urbanFocusAreas,
    required this.categoryBreakdown,
    required this.strongModuleTitles,
    required this.weakModuleTitles,
    required this.overallReadinessSummaryPl,
  });
}

/// Kompletny model Oficjalnego Protokołu Egzaminu Wewnętrznego OSK (Arkusz A4).
@immutable
class OskExamProtocolDocument {
  static const String officialLegalHeader =
      'PROTOKÓŁ PRZEPROWADZENIA CZĘŚCI TEORETYCZNEJ EGZAMINU WEWNĘTRZNEGO '
      '(zgodnie z art. 23 ust. 2 pkt 4 oraz ust. 4a Ustawy z dnia 5 stycznia 2011 r. o kierujących pojazdami)';

  static const String positiveResultText =
      'POZYTYWNY – Osoba szkolona może rozpocząć część praktyczną szkolenia (jazdy)';
  static const String negativeResultText =
      'NEGATYWNY – Wymagane powtórzenie części teoretycznej egzaminu wewnętrznego';

  // Sekcja I — Dane Ośrodka i Osoby Szkolonej
  final String protocolId;
  final String checksum;
  final String oskSchoolName;
  final String oskAccessCode;
  final String studentFullName;
  final String pkkNumber;
  final String licenseCategoryCode;
  final DateTime startedAt;
  final DateTime completedAt;
  final int durationSeconds;

  // Sekcja II — Podsumowanie Szkolenia Teoretycznego (E-Learning)
  final int completedModulesCount;
  final int totalModulesCount;
  final int completedLegalHours;
  final int requiredLegalHours;
  final int averageQuizScorePercent;
  final int totalActiveStudySeconds;

  // Sekcja III — Wynik Egzaminu Wewnętrznego
  final int score;
  final int maxScore;
  final int passingScore;
  final int basicCorrectCount;
  final int basicTotalCount;
  final int specializedCorrectCount;
  final int specializedTotalCount;
  final bool passed;
  final int focusLostCount;
  final int integrityScorePercent;
  final bool terminatedByIntegrityGuard;
  final String integrityVerificationSummary;

  // Sekcja IV — Wykaz wylosowanych pytań (32 wiersze)
  final List<OskProtocolQuestionRow> questionRows;

  // Sekcja V — Podpisy
  final String studentSignatureLabel;
  final String instructorSignatureLabel;

  // Raport Diagnostyczny AI dla Instruktora
  final OskInstructorDiagnosticReport instructorReport;

  const OskExamProtocolDocument({
    required this.protocolId,
    required this.checksum,
    required this.oskSchoolName,
    required this.oskAccessCode,
    required this.studentFullName,
    required this.pkkNumber,
    required this.licenseCategoryCode,
    required this.startedAt,
    required this.completedAt,
    required this.durationSeconds,
    required this.completedModulesCount,
    required this.totalModulesCount,
    required this.completedLegalHours,
    required this.requiredLegalHours,
    required this.averageQuizScorePercent,
    required this.totalActiveStudySeconds,
    required this.score,
    required this.maxScore,
    required this.passingScore,
    required this.basicCorrectCount,
    required this.basicTotalCount,
    required this.specializedCorrectCount,
    required this.specializedTotalCount,
    required this.passed,
    this.focusLostCount = 0,
    this.integrityScorePercent = 100,
    this.terminatedByIntegrityGuard = false,
    this.integrityVerificationSummary =
        'Weryfikacja samodzielności sesji: 100% (0 opuszczeń okna egzaminacyjnego)',
    required this.questionRows,
    this.studentSignatureLabel = 'Podpis Osoby Szkolonej',
    this.instructorSignatureLabel =
        'Podpis i pieczęć Instruktora / Wykładowcy Przeprowadzającego Egzamin',
    required this.instructorReport,
  });

  String get resultStatement =>
      passed ? positiveResultText : negativeResultText;

  String get formattedScore => '$score / $maxScore pkt';
}

/// Generator Oficjalnego Protokołu Egzaminu Wewnętrznego OSK (A4 / Tekst / HTML)
/// oraz Raportu Diagnostycznego AI dla Instruktora Jazdy Praktycznej.
class OskExamProtocolGenerator {
  const OskExamProtocolGenerator();

  /// Buduje kompletny dokument protokołu na podstawie postępu e-kursu i podejścia egzaminacyjnego.
  OskExamProtocolDocument generate({
    required OskStudentCourseProgress progress,
    required OskInternalExamAttemptRecord attempt,
    LicenseCategory category = LicenseCategory.b,
    Map<int, QuestionModel> questionsById = const <int, QuestionModel>{},
    List<OskModule>? curriculumModules,
  }) {
    final List<OskModule> modules =
        curriculumModules ?? OskCourseCurriculumCatalog.allModules;

    final String cleanSchool = progress.oskSchoolName.trim().isNotEmpty
        ? progress.oskSchoolName.trim()
        : 'Ośrodek Szkolenia Kierowców';
    final String cleanCode = progress.oskAccessCode.trim().isNotEmpty
        ? progress.oskAccessCode.trim()
        : 'OSK-STANDARD';
    final String cleanStudent = progress.studentFullName.trim().isNotEmpty
        ? progress.studentFullName.trim()
        : 'Kursant OSK';
    final String cleanPkk = progress.pkkNumber.trim().isNotEmpty
        ? progress.pkkNumber.trim()
        : 'Nie podano';

    final DateTime completedAt = attempt.attemptedAt;
    final int safeDuration = attempt.durationSeconds > 0
        ? attempt.durationSeconds
        : 600;
    final DateTime startedAt = completedAt.subtract(
      Duration(seconds: safeDuration),
    );

    // Sekcja II: Statystyki ${modules.length} modułów (30h lekcyjnych)
    int completedModulesCount = 0;
    int completedLegalHours = 0;
    int quizScoreSum = 0;
    int quizCount = 0;
    for (final OskModule module in modules) {
      final int? best = progress.moduleQuizBestScores[module.moduleNumber];
      if (best != null) {
        quizScoreSum += best;
        quizCount += 1;
        if (best >= module.passingQuizScorePercent) {
          completedModulesCount += 1;
          completedLegalHours += module.legalHoursCount;
        }
      }
    }
    final int averageQuizScorePercent =
        quizCount == 0 ? 0 : (quizScoreSum / quizCount).round();

    // Sekcja IV: Tabela pytań (1..32)
    final List<OskProtocolQuestionRow> rows = <OskProtocolQuestionRow>[];
    int basicCorrect = 0;
    int basicTotal = 0;
    int specializedCorrect = 0;
    int specializedTotal = 0;

    for (int i = 0; i < attempt.questions.length; i++) {
      final OskInternalExamQuestionRecord rec = attempt.questions[i];
      final int lp = i + 1;
      final bool isBasic = lp <= WordExamGenerator.basicQuestionsCount;
      if (isBasic) {
        basicTotal += 1;
        if (rec.isCorrect) basicCorrect += 1;
      } else {
        specializedTotal += 1;
        if (rec.isCorrect) specializedCorrect += 1;
      }

      final QuestionModel? q = questionsById[rec.questionId];
      rows.add(
        OskProtocolQuestionRow(
          index: lp,
          questionId: rec.questionId,
          officialNumber: rec.resolvedOfficialQuestionCode,
          partCode: isBasic ? 'P' : 'S',
          points: rec.pointsValue,
          studentAnswer: rec.selectedAnswer,
          correctAnswer: rec.correctAnswer,
          isCorrect: rec.isCorrect,
          thematicCategory: q?.thematicCategory.trim() ?? '',
          questionTextPl: (q?.questionText['pl'] ?? '').trim(),
        ),
      );
    }

    final String canonicalPayload =
        '${attempt.attemptId}|${completedAt.toIso8601String()}|$cleanStudent|$cleanPkk|${category.code}|${attempt.score}|${attempt.maxScore}|${rows.length}';
    final String digestHex = sha256
        .convert(utf8.encode(canonicalPayload))
        .toString()
        .toUpperCase();
    final String checksum = digestHex.substring(0, 8);
    final String protocolId =
        'OSK-${completedAt.year}-${digestHex.substring(8, 14)}';

    final OskInstructorDiagnosticReport report = _buildInstructorReport(
      progress: progress,
      attempt: attempt,
      rows: rows,
      modules: modules,
    );

    final String integritySummary =
        OskExamIntegrityGuardService.buildProtocolVerificationSummary(
      focusLostCount: attempt.focusLostCount,
      integrityScorePercent: attempt.integrityScorePercent,
      terminatedByIntegrityGuard: attempt.terminatedByIntegrityGuard,
    );

    return OskExamProtocolDocument(
      protocolId: protocolId,
      checksum: checksum,
      oskSchoolName: cleanSchool,
      oskAccessCode: cleanCode,
      studentFullName: cleanStudent,
      pkkNumber: cleanPkk,
      licenseCategoryCode: category.code,
      startedAt: startedAt,
      completedAt: completedAt,
      durationSeconds: safeDuration,
      completedModulesCount: completedModulesCount,
      totalModulesCount: modules.length,
      completedLegalHours: completedLegalHours,
      requiredLegalHours: OskCourseCurriculumModel.requiredTotalLegalHours,
      averageQuizScorePercent: averageQuizScorePercent,
      totalActiveStudySeconds: progress.totalActiveStudySeconds,
      score: attempt.score,
      maxScore: attempt.maxScore,
      passingScore: OskInternalExamAttemptRecord.passingPoints,
      basicCorrectCount: basicCorrect,
      basicTotalCount: basicTotal == 0
          ? WordExamGenerator.basicQuestionsCount
          : basicTotal,
      specializedCorrectCount: specializedCorrect,
      specializedTotalCount: specializedTotal == 0
          ? WordExamGenerator.specializedQuestionsCount
          : specializedTotal,
      passed: attempt.passed,
      focusLostCount: attempt.focusLostCount,
      integrityScorePercent: attempt.integrityScorePercent,
      terminatedByIntegrityGuard: attempt.terminatedByIntegrityGuard,
      integrityVerificationSummary: integritySummary,
      questionRows: List<OskProtocolQuestionRow>.unmodifiable(rows),
      instructorReport: report,
    );
  }

  OskInstructorDiagnosticReport _buildInstructorReport({
    required OskStudentCourseProgress progress,
    required OskInternalExamAttemptRecord attempt,
    required List<OskProtocolQuestionRow> rows,
    required List<OskModule> modules,
  }) {
    final Map<String, ({int total, int correct, int lost})> categoryStats =
        <String, ({int total, int correct, int lost})>{};

    final List<OskProtocolQuestionRow> wrongRows = <OskProtocolQuestionRow>[];
    for (final OskProtocolQuestionRow row in rows) {
      final String cat = row.thematicCategory.isNotEmpty
          ? row.thematicCategory
          : (row.partCode == 'P'
              ? 'Część podstawowa (Przepisy i znaki)'
              : 'Część specjalistyczna (Technika i manewry)');
      final ({int total, int correct, int lost}) prev =
          categoryStats[cat] ?? (total: 0, correct: 0, lost: 0);
      categoryStats[cat] = (
        total: prev.total + 1,
        correct: prev.correct + (row.isCorrect ? 1 : 0),
        lost: prev.lost + (row.isCorrect ? 0 : row.points),
      );
      if (!row.isCorrect) {
        wrongRows.add(row);
      }
    }

    final List<OskDiagnosticCategorySummary> breakdown = categoryStats.entries
        .map(
          (MapEntry<String, ({int total, int correct, int lost})> entry) =>
              OskDiagnosticCategorySummary(
            categoryName: entry.key,
            totalQuestions: entry.value.total,
            correctAnswers: entry.value.correct,
            lostPoints: entry.value.lost,
          ),
        )
        .toList()
      ..sort(
        (OskDiagnosticCategorySummary a, OskDiagnosticCategorySummary b) =>
            b.lostPoints.compareTo(a.lostPoints),
      );

    final List<String> strongModules = <String>[];
    final List<String> weakModules = <String>[];
    for (final OskModule m in modules) {
      final int? best = progress.moduleQuizBestScores[m.moduleNumber];
      if (best == null) continue;
      if (best >= 95) {
        strongModules.add('${m.titlePl} ($best%)');
      } else if (best < 90) {
        weakModules.add('${m.titlePl} ($best%)');
      }
    }

    final List<String> strengths = <String>[];
    if (attempt.score == attempt.maxScore) {
      strengths.add(
        'Bezbłędny wynik egzaminu wewnętrznego (${attempt.score}/${attempt.maxScore} pkt) — wzorowe opanowanie przepisów ruchu drogowego.',
      );
    } else {
      for (final OskDiagnosticCategorySummary item in breakdown) {
        if (item.lostPoints == 0 && item.totalQuestions >= 2) {
          strengths.add(
            'Bezbłędna znajomość działu „${item.categoryName}” (${item.correctAnswers}/${item.totalQuestions} poprawnych odpowiedzi).',
          );
        }
      }
    }
    if (strongModules.isNotEmpty) {
      strengths.add(
        'Wysokie wyniki testów kontrolnych e-kursu w modułach: ${strongModules.take(3).join(', ')}.',
      );
    }
    if (strengths.isEmpty) {
      strengths.add(
        'Kursant ukończył wymaganą ścieżkę teoretyczną i uzyskał ${attempt.score}/${attempt.maxScore} pkt na egzaminie wewnętrznym.',
      );
    }

    final List<String> urbanFocus = <String>[];
    for (final OskProtocolQuestionRow wrong in wrongRows) {
      final String combined =
          '${wrong.thematicCategory} ${wrong.questionTextPl}'.toLowerCase();
      if (combined.contains('t-6') ||
          combined.contains('łaman') ||
          combined.contains('pierwszeństw') ||
          combined.contains('skrzyżowan')) {
        _addUnique(
          urbanFocus,
          'Kursant popełnił błąd w pytaniu nr ${wrong.officialNumber} (skrzyżowania / pierwszeństwo przejazdu, w tym układy z tabliczką T-6a) – przećwicz ten manewr na pierwszych 2 godzinach jazd!',
        );
      } else if (combined.contains('s-2') ||
          combined.contains('warunkow') ||
          combined.contains('sygnaliz')) {
        _addUnique(
          urbanFocus,
          'Błąd w pytaniu nr ${wrong.officialNumber} dotyczącym sygnalizacji świetlnej / warunkowego skrętu (S-2) – zwróć uwagę na pełne zatrzymanie przed sygnalizatorem podczas jazdy w mieście.',
        );
      } else if (combined.contains('pies') ||
          combined.contains('przejści') ||
          combined.contains('rower')) {
        _addUnique(
          urbanFocus,
          'Błąd w pytaniu nr ${wrong.officialNumber} o ochronę pieszych i rowerzystów – przećwicz skanowanie przejść dla pieszych i martwego pola przy skręcie w prawo.',
        );
      } else if (combined.contains('prędkoś') ||
          combined.contains('wyprzedz') ||
          combined.contains('hamowan')) {
        _addUnique(
          urbanFocus,
          'Błąd w pytaniu nr ${wrong.officialNumber} (prędkość / wyprzedzanie / odstęp) – skontroluj ocenę odległości i dostosowanie prędkości w ruchu miejskim.',
        );
      } else {
        _addUnique(
          urbanFocus,
          'Pytanie nr ${wrong.officialNumber} (część ${wrong.partCode}, waga ${wrong.points} pkt, dział: ${wrong.thematicCategory.isEmpty ? 'Przepisy ogólne' : wrong.thematicCategory}) wymaga krótkiego omówienia przed wyjazdem na miasto.',
        );
      }
    }

    for (final String weakMod in weakModules.take(2)) {
      _addUnique(
        urbanFocus,
        'Niższy wynik w module e-kursu: $weakMod – warto zweryfikować tę wiedzę praktycznie w trakcie pierwszych jazd.',
      );
    }

    if (urbanFocus.isEmpty) {
      urbanFocus.add(
        'Brak krytycznych luk teoretycznych – na pierwszych 2 godzinach jazd w mieście skup się na płynności zmiany biegów, obserwacji lusterek oraz skrzyżowaniach równorzędnych i z łamanym pierwszeństwem (T-6a).',
      );
    }

    final String summary = attempt.passed
        ? 'Kursant jest merytorycznie gotowy do rozpoczęcia części praktycznej szkolenia (${attempt.score}/${attempt.maxScore} pkt).'
        : 'Kursant wymaga powtórzenia materiału teoretycznego przed dopuszczeniem do jazd praktycznych (${attempt.score}/${attempt.maxScore} pkt).';

    return OskInstructorDiagnosticReport(
      strengths: List<String>.unmodifiable(strengths),
      urbanFocusAreas: List<String>.unmodifiable(urbanFocus),
      categoryBreakdown:
          List<OskDiagnosticCategorySummary>.unmodifiable(breakdown),
      strongModuleTitles: List<String>.unmodifiable(strongModules),
      weakModuleTitles: List<String>.unmodifiable(weakModules),
      overallReadinessSummaryPl: summary,
    );
  }

  void _addUnique(List<String> list, String value) {
    if (!list.contains(value)) {
      list.add(value);
    }
  }

  /// Formatuje pełny protokół oraz raport instruktora jako czytelny dokument tekstowy.
  String formatPlainText(OskExamProtocolDocument doc) {
    final StringBuffer sb = StringBuffer()
      ..writeln('========================================================================')
      ..writeln(OskExamProtocolDocument.officialLegalHeader)
      ..writeln('========================================================================')
      ..writeln('ID Protokołu: ${doc.protocolId}   |   Suma kontrolna SHA-256: ${doc.checksum}')
      ..writeln('')
      ..writeln('SEKCJA I — DANE OŚRODKA I OSOBY SZKOLONEJ')
      ..writeln('  Ośrodek (OSK):           ${doc.oskSchoolName} (${doc.oskAccessCode})')
      ..writeln('  Imię i nazwisko:         ${doc.studentFullName}')
      ..writeln('  Numer PKK:               ${doc.pkkNumber}')
      ..writeln('  Kategoria prawa jazdy:   ${doc.licenseCategoryCode}')
      ..writeln('  Rozpoczęcie egzaminu:    ${_formatDateTime(doc.startedAt)}')
      ..writeln('  Zakończenie egzaminu:    ${_formatDateTime(doc.completedAt)}')
      ..writeln('  Czas trwania:            ${_formatDuration(doc.durationSeconds)}')
      ..writeln('')
      ..writeln('SEKCJA II — PODSUMOWANIE SZKOLENIA TEORETYCZNEGO (E-LEARNING)')
      ..writeln('  Ukończone moduły:        ${doc.completedModulesCount} / ${doc.totalModulesCount} (${doc.completedLegalHours} / ${doc.requiredLegalHours} godz. lekcyjnych)')
      ..writeln('  Średni wynik testów:     ${doc.averageQuizScorePercent}%')
      ..writeln('  Czas nauki w e-kursie:   ${_formatDuration(doc.totalActiveStudySeconds)}')
      ..writeln('')
      ..writeln('SEKCJA III — WYNIK EGZAMINU WEWNĘTRZNEGO')
      ..writeln('  Uzyskana liczba punktów: ${doc.formattedScore} (wymagane min. ${doc.passingScore} pkt)')
      ..writeln('  Część podstawowa (1–20): ${doc.basicCorrectCount} / ${doc.basicTotalCount} poprawnych')
      ..writeln('  Część specjalist. (21–32): ${doc.specializedCorrectCount} / ${doc.specializedTotalCount} poprawnych')
      ..writeln('  ${doc.integrityVerificationSummary}')
      ..writeln('  WYNIK KOŃCOWY:           ${doc.resultStatement}')
      ..writeln('')
      ..writeln('SEKCJA IV — WYKAZ WYLOSOWANYCH PYTAŃ (${doc.questionRows.length})')
      ..writeln('  Lp. | Nr pyt.  | Cz. | Waga | Odp. kursanta | Odp. prawidłowa | Status');

    for (final OskProtocolQuestionRow r in doc.questionRows) {
      sb.writeln(
        '  ${r.index.toString().padLeft(2)}  | '
        '${r.officialNumber.padRight(8)} | '
        ' ${r.partCode}  | '
        '${r.points} pkt | '
        '${r.displayStudentAnswer.padRight(13)} | '
        '${r.displayCorrectAnswer.padRight(15)} | '
        '${r.statusSymbol}',
      );
    }

    sb
      ..writeln('')
      ..writeln('SEKCJA V — PODPISY')
      ..writeln('  ${doc.studentSignatureLabel}: ________________________________')
      ..writeln('  ${doc.instructorSignatureLabel}: _________________________')
      ..writeln('')
      ..writeln('========================================================================')
      ..writeln('RAPORT DIAGNOSTYCZNY AI DLA INSTRUKTORA PRZED 1. JAZDĄ W MIEŚCIE')
      ..writeln('========================================================================')
      ..writeln('Podsumowanie: ${doc.instructorReport.overallReadinessSummaryPl}')
      ..writeln('Mocne strony kursanta:');
    for (final String s in doc.instructorReport.strengths) {
      sb.writeln('  + $s');
    }
    sb.writeln('Obszary wymagające uwagi podczas pierwszych jazd w mieście:');
    for (final String u in doc.instructorReport.urbanFocusAreas) {
      sb.writeln('  ! $u');
    }
    return sb.toString();
  }

  /// Generuje kompletny dokument HTML5 sformatowany do druku A4 (`Ctrl+P` / `Cmd+P`).
  String generatePrintableHtml(OskExamProtocolDocument doc) {
    final StringBuffer rowsHtml = StringBuffer();
    for (final OskProtocolQuestionRow r in doc.questionRows) {
      final String statusClass = r.isCorrect ? 'ok' : 'err';
      rowsHtml.writeln('''
        <tr>
          <td class="center">${r.index}</td>
          <td>${_escapeHtml(r.officialNumber)}</td>
          <td class="center">${r.partCode}</td>
          <td class="center">${r.points} pkt</td>
          <td class="center">${_escapeHtml(r.displayStudentAnswer)}</td>
          <td class="center">${_escapeHtml(r.displayCorrectAnswer)}</td>
          <td class="center $statusClass">${r.statusSymbol}</td>
        </tr>
      ''');
    }

    final String strengthsHtml = doc.instructorReport.strengths
        .map((String s) => '<li>${_escapeHtml(s)}</li>')
        .join('\n');
    final String focusHtml = doc.instructorReport.urbanFocusAreas
        .map((String s) => '<li>${_escapeHtml(s)}</li>')
        .join('\n');

    final String resultClass = doc.passed ? 'result-pass' : 'result-fail';

    return '''<!DOCTYPE html>
<html lang="pl">
<head>
  <meta charset="UTF-8" />
  <title>Protokół Egzaminu Wewnętrznego OSK — ${_escapeHtml(doc.protocolId)}</title>
  <style>
    @page { size: A4; margin: 14mm; }
    * { box-sizing: border-box; }
    body { font-family: Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", Arial, sans-serif; color: #0F172A; font-size: 11px; line-height: 1.45; margin: 0; padding: 16px; background: #fff; }
    .header { border-bottom: 2px solid #0F172A; padding-bottom: 8px; margin-bottom: 12px; display: flex; justify-content: space-between; gap: 12px; }
    .header h1 { font-size: 13px; margin: 0 0 4px 0; text-transform: uppercase; }
    .meta-badge { font-family: monospace; font-size: 10px; border: 1px solid #CBD5E1; padding: 6px 8px; border-radius: 6px; background: #F8FAFC; white-space: nowrap; }
    .section { margin-bottom: 12px; }
    .section-title { font-size: 11px; font-weight: 700; text-transform: uppercase; background: #F1F5F9; padding: 4px 8px; border-left: 3px solid #2563EB; margin-bottom: 6px; }
    .grid { display: grid; grid-template-columns: 1fr 1fr; gap: 6px 16px; padding: 0 4px; }
    .result-box { padding: 8px 10px; border-radius: 6px; font-weight: 700; margin-top: 6px; }
    .result-pass { background: #ECFDF5; border: 1px solid #10B981; color: #065F46; }
    .result-fail { background: #FEF2F2; border: 1px solid #EF4444; color: #991B1B; }
    table { width: 100%; border-collapse: collapse; font-size: 10px; }
    th, td { border: 1px solid #CBD5E1; padding: 3px 6px; }
    th { background: #F8FAFC; font-weight: 700; }
    .center { text-align: center; }
    .ok { color: #059669; font-weight: 700; }
    .err { color: #DC2626; font-weight: 700; }
    .signatures { display: grid; grid-template-columns: 1fr 1fr; gap: 28px; margin-top: 22px; }
    .sig-box { border-top: 1px dashed #64748B; padding-top: 6px; text-align: center; font-size: 10px; color: #475569; }
    .ai-report { page-break-before: always; border: 1px solid #CBD5E1; border-radius: 8px; padding: 12px; background: #F8FAFC; }
    .ai-report h2 { font-size: 13px; margin: 0 0 8px 0; color: #1E3A8A; }
    ul { margin: 4px 0 10px 18px; padding: 0; }
    @media print { body { padding: 0; } .no-print { display: none; } }
  </style>
</head>
<body>
  <div class="header">
    <div>
      <h1>${_escapeHtml(OskExamProtocolDocument.officialLegalHeader)}</h1>
      <div>Ośrodek Szkolenia Kierowców: <strong>${_escapeHtml(doc.oskSchoolName)}</strong> (${_escapeHtml(doc.oskAccessCode)})</div>
    </div>
    <div class="meta-badge">
      ID: ${_escapeHtml(doc.protocolId)}<br/>
      SHA-256: ${_escapeHtml(doc.checksum)}
    </div>
  </div>

  <div class="section">
    <div class="section-title">Sekcja I — Dane Ośrodka i Osoby Szkolonej</div>
    <div class="grid">
      <div><strong>Imię i nazwisko:</strong> ${_escapeHtml(doc.studentFullName)}</div>
      <div><strong>Numer PKK:</strong> ${_escapeHtml(doc.pkkNumber)}</div>
      <div><strong>Kategoria prawa jazdy:</strong> ${_escapeHtml(doc.licenseCategoryCode)}</div>
      <div><strong>Czas trwania:</strong> ${_formatDuration(doc.durationSeconds)}</div>
      <div><strong>Rozpoczęcie:</strong> ${_formatDateTime(doc.startedAt)}</div>
      <div><strong>Zakończenie:</strong> ${_formatDateTime(doc.completedAt)}</div>
    </div>
  </div>

  <div class="section">
    <div class="section-title">Sekcja II — Podsumowanie Szkolenia Teoretycznego (E-Learning)</div>
    <div class="grid">
      <div><strong>Moduły tematyczne:</strong> ${doc.completedModulesCount} / ${doc.totalModulesCount} zaliczonych</div>
      <div><strong>Wymiar godzinowy:</strong> ${doc.completedLegalHours} / ${doc.requiredLegalHours} godz. lekcyjnych</div>
      <div><strong>Średni wynik testów kontrolnych:</strong> ${doc.averageQuizScorePercent}%</div>
      <div><strong>Zarejestrowany czas nauki:</strong> ${_formatDuration(doc.totalActiveStudySeconds)}</div>
    </div>
  </div>

  <div class="section">
    <div class="section-title">Sekcja III — Wynik Egzaminu Wewnętrznego</div>
    <div class="grid">
      <div><strong>Uzyskane punkty:</strong> ${_escapeHtml(doc.formattedScore)} (min. ${doc.passingScore} pkt)</div>
      <div><strong>Część podstawowa (1–20):</strong> ${doc.basicCorrectCount} / ${doc.basicTotalCount} poprawnych</div>
      <div><strong>Część specjalistyczna (21–32):</strong> ${doc.specializedCorrectCount} / ${doc.specializedTotalCount} poprawnych</div>
      <div><strong>Rzetelność sesji:</strong> ${_escapeHtml(doc.integrityVerificationSummary)}</div>
    </div>
    <div class="result-box $resultClass">${_escapeHtml(doc.resultStatement)}</div>
  </div>

  <div class="section">
    <div class="section-title">Sekcja IV — Wykaz wylosowanych pytań egzaminacyjnych (${doc.questionRows.length})</div>
    <table>
      <thead>
        <tr>
          <th>Lp.</th>
          <th>Nr pytania</th>
          <th>Część</th>
          <th>Waga</th>
          <th>Odp. kursanta</th>
          <th>Odp. prawidłowa</th>
          <th>Status</th>
        </tr>
      </thead>
      <tbody>
        $rowsHtml
      </tbody>
    </table>
  </div>

  <div class="section">
    <div class="section-title">Sekcja V — Podpisy</div>
    <div class="signatures">
      <div class="sig-box">${_escapeHtml(doc.studentSignatureLabel)}</div>
      <div class="sig-box">${_escapeHtml(doc.instructorSignatureLabel)}</div>
    </div>
  </div>

  <div class="ai-report">
    <h2>Raport Diagnostyczny AI dla Instruktora przed 1. Jazdą w Mieście</h2>
    <p><strong>Ocena ogólna:</strong> ${_escapeHtml(doc.instructorReport.overallReadinessSummaryPl)}</p>
    <p><strong>Mocne strony kursanta:</strong></p>
    <ul>$strengthsHtml</ul>
    <p><strong>Obszary wymagające szczególnej uwagi podczas pierwszych jazd w ruchu miejskim:</strong></p>
    <ul>$focusHtml</ul>
  </div>
</body>
</html>''';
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

  static String _escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}
