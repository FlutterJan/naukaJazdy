import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_protocol_generator.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_starostwo_audit_export_service.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Pojedynczy wiersz modułu teoretycznego w Elektronicznej Karcie Zajęć OSK (PDF A4).
@immutable
class OskTrainingCardModuleEntry {
  final int moduleNumber;
  final String title;
  final int legalHours;
  final int activeStudySeconds;
  final int? quizScorePercent;
  final bool isPassed;
  final DateTime? completionDate;

  const OskTrainingCardModuleEntry({
    required this.moduleNumber,
    required this.title,
    required this.legalHours,
    required this.activeStudySeconds,
    required this.quizScorePercent,
    required this.isPassed,
    required this.completionDate,
  });
}

/// Pełny model danych do wygenerowania oficjalnej Karty Przeprowadzonych Zajęć OSK w PDF A4.
@immutable
class OskTrainingCardPdfData {
  final String studentFullName;
  final String pkkNumber;
  final String categoryCode;
  final String oskSchoolName;
  final String oskAccessCode;
  final String oskRegistryNumber;
  final String oskAddress;
  final DateTime? startedAt;
  final List<OskTrainingCardModuleEntry> moduleRows;
  final int completedTheoryHours;
  final int totalTheoryHours;
  final int totalActiveStudySeconds;
  final bool firstAidTheoryPassed;
  final bool firstAidPracticalRkoPassed;
  final int? firstAidQuizScore;
  final double practicalCourseHours;
  final double practicalExtraHours;
  final double practicalTargetHours;
  final double yardHours;
  final double cityHours;
  final double extraUrbanHours;
  final int practicalLessonsCount;
  final List<DrivingLessonEntry> practicalLessons;
  final int? internalExamScore;
  final int internalExamMaxScore;
  final DateTime? internalExamDate;
  final bool internalExamPassed;
  final bool practicalInternalExamPassed;
  final String? checksum;

  const OskTrainingCardPdfData({
    required this.studentFullName,
    required this.pkkNumber,
    required this.categoryCode,
    required this.oskSchoolName,
    this.oskAccessCode = '',
    this.oskRegistryNumber = '',
    this.oskAddress = '',
    this.startedAt,
    required this.moduleRows,
    required this.completedTheoryHours,
    required this.totalTheoryHours,
    required this.totalActiveStudySeconds,
    required this.firstAidTheoryPassed,
    required this.firstAidPracticalRkoPassed,
    this.firstAidQuizScore,
    required this.practicalCourseHours,
    required this.practicalExtraHours,
    required this.practicalTargetHours,
    required this.yardHours,
    required this.cityHours,
    required this.extraUrbanHours,
    required this.practicalLessonsCount,
    this.practicalLessons = const <DrivingLessonEntry>[],
    this.internalExamScore,
    this.internalExamMaxScore = 74,
    this.internalExamDate,
    this.internalExamPassed = false,
    this.practicalInternalExamPassed = false,
    this.checksum,
  });

  String get effectiveChecksum {
    final String? provided = checksum?.trim();
    if (provided != null && provided.isNotEmpty) {
      return provided;
    }
    final String payload =
        '$studentFullName|$pkkNumber|$categoryCode|$oskSchoolName|'
        '$completedTheoryHours/$totalTheoryHours|'
        '${practicalCourseHours.toStringAsFixed(1)}|'
        '${internalExamScore ?? -1}';
    return sha256
        .convert(utf8.encode(payload))
        .toString()
        .substring(0, 8)
        .toUpperCase();
  }
}

/// Zestaw załadowanych czcionek PDF z informacją o osadzeniu `Inter.ttf`.
@immutable
class OskPdfFontBundle {
  final pw.Font regular;
  final pw.Font italic;
  final bool usesEmbeddedInter;

  const OskPdfFontBundle({
    required this.regular,
    required this.italic,
    required this.usesEmbeddedInter,
  });

  pw.ThemeData toThemeData() {
    return pw.ThemeData.withFont(
      base: regular,
      bold: regular,
      italic: italic,
      boldItalic: italic,
      fontFallback: <pw.Font>[regular],
    );
  }
}

/// Binarny generator wielostronicowych dokumentów PDF A4 dla biura OSK i Starostwa
/// z osadzoną czcionką `assets/Inter.ttf` (pełna obsługa polskich znaków `ąćęłńóśźż`).
class OskPdfDocumentGenerator {
  static const String _interRegularAsset = 'assets/Inter.ttf';
  static const String _interItalicAsset = 'assets/Inter-Italic.ttf';

  static pw.Font? _cachedInterRegular;
  static pw.Font? _cachedInterItalic;
  static Future<OskPdfFontBundle>? _pendingLoad;

  final pw.Font? _injectedBaseFont;
  final pw.Font? _injectedItalicFont;
  final AssetBundle? _assetBundle;

  const OskPdfDocumentGenerator({
    pw.Font? baseFont,
    pw.Font? italicFont,
    AssetBundle? assetBundle,
  })  : _injectedBaseFont = baseFont,
        _injectedItalicFont = italicFont,
        _assetBundle = assetBundle;

  static const PdfColor _inkPrimary = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _inkSecondary = PdfColor.fromInt(0xFF475569);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFCBD5E1);
  static const PdfColor _surfaceLight = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor _surfaceMuted = PdfColor.fromInt(0xFFF1F5F9);
  static const PdfColor _primaryBlue = PdfColor.fromInt(0xFF2563EB);
  static const PdfColor _successGreen = PdfColor.fromInt(0xFF047857);
  static const PdfColor _successBg = PdfColor.fromInt(0xFFECFDF5);
  static const PdfColor _errorRed = PdfColor.fromInt(0xFFB91C1C);
  static const PdfColor _errorBg = PdfColor.fromInt(0xFFFEF2F2);

  /// Ładuje i buforuje czcionki `Inter.ttf` oraz `Inter-Italic.ttf` z paczki zasobów.
  Future<OskPdfFontBundle> loadInterFonts() async {
    if (_injectedBaseFont != null) {
      return OskPdfFontBundle(
        regular: _injectedBaseFont,
        italic: _injectedItalicFont ?? _injectedBaseFont,
        usesEmbeddedInter: true,
      );
    }

    if (_cachedInterRegular != null) {
      return OskPdfFontBundle(
        regular: _cachedInterRegular!,
        italic: _cachedInterItalic ?? _cachedInterRegular!,
        usesEmbeddedInter: true,
      );
    }

    if (_assetBundle == null && _pendingLoad != null) {
      return _pendingLoad!;
    }

    final Future<OskPdfFontBundle> future = _loadFontsFromBundle(
      _assetBundle ?? rootBundle,
    );
    if (_assetBundle == null) {
      _pendingLoad = future;
    }

    try {
      return await future;
    } finally {
      if (_assetBundle == null) {
        _pendingLoad = null;
      }
    }
  }

  Future<OskPdfFontBundle> _loadFontsFromBundle(AssetBundle bundle) async {
    try {
      final ByteData regularData = await bundle.load(_interRegularAsset);
      final pw.Font regularFont = pw.Font.ttf(regularData);

      pw.Font italicFont = regularFont;
      try {
        final ByteData italicData = await bundle.load(_interItalicAsset);
        italicFont = pw.Font.ttf(italicData);
      } catch (_) {
        italicFont = regularFont;
      }

      if (_assetBundle == null) {
        _cachedInterRegular = regularFont;
        _cachedInterItalic = italicFont;
      }

      return OskPdfFontBundle(
        regular: regularFont,
        italic: italicFont,
        usesEmbeddedInter: true,
      );
    } catch (_) {
      // Bezpieczny fallback wyłącznie w środowiskach testowych bez zamontowanych assetów.
      return OskPdfFontBundle(
        regular: pw.Font.helvetica(),
        italic: pw.Font.helveticaOblique(),
        usesEmbeddedInter: false,
      );
    }
  }

  /// Generuje binarny dokument PDF A4 Oficjalnego Protokołu Egzaminu Wewnętrznego OSK.
  Future<Uint8List> generateExamProtocolPdf(
    OskExamProtocolDocument doc, {
    String? schoolRegistryNumber,
    String? schoolAddress,
  }) async {
    final OskPdfFontBundle fonts = await loadInterFonts();
    final OskSchoolBrandingModel? branding = OskSchoolBrandingRegistry.instance
        .resolveBranding(accessCode: doc.oskAccessCode);

    final String effectiveRegistry = (schoolRegistryNumber ?? '').trim().isNotEmpty
        ? schoolRegistryNumber!.trim()
        : ((branding?.oskRegistryNumber ?? '').trim().isNotEmpty
            ? branding!.oskRegistryNumber.trim()
            : 'Brak / do uzupełnienia');
    final String effectiveAddress = (schoolAddress ?? '').trim().isNotEmpty
        ? schoolAddress!.trim()
        : ((branding?.address ?? '').trim().isNotEmpty
            ? branding!.address.trim()
            : '—');

    final pw.Document pdf = pw.Document(
      title: 'Protokół Egzaminu Wewnętrznego OSK — ${doc.protocolId}',
      author: doc.oskSchoolName,
      theme: fonts.toThemeData(),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 36),
        footer: (pw.Context ctx) => _buildPageFooter(
          leftText: 'Protokół ${doc.protocolId} • Suma kontrolna SHA-256: ${doc.checksum}',
          pageNumber: ctx.pageNumber,
          pagesCount: ctx.pagesCount,
        ),
        build: (pw.Context ctx) => <pw.Widget>[
          _buildProtocolHeaderBox(
            doc: doc,
            registryNumber: effectiveRegistry,
            address: effectiveAddress,
          ),
          pw.SizedBox(height: 12),
          _buildSectionBar('Sekcja I — Dane Ośrodka i Osoby Szkolonej'),
          pw.SizedBox(height: 6),
          _buildMetaGrid(<({String label, String value})>[
            (label: 'Nazwa OSK', value: '${doc.oskSchoolName} (${doc.oskAccessCode})'),
            (label: 'Nr ewidencyjny OSK', value: effectiveRegistry),
            (label: 'Adres ośrodka', value: effectiveAddress),
            (label: 'Imię i nazwisko kursanta', value: doc.studentFullName),
            (label: 'Numer PKK', value: doc.pkkNumber),
            (label: 'Kategoria prawa jazdy', value: 'Kat. ${doc.licenseCategoryCode}'),
            (label: 'Rozpoczęcie', value: _formatDateTime(doc.startedAt)),
            (label: 'Zakończenie / Czas', value: '${_formatDateTime(doc.completedAt)} (${_formatDuration(doc.durationSeconds)})'),
          ]),
          pw.SizedBox(height: 10),
          _buildSectionBar('Sekcja II — Podsumowanie Szkolenia Teoretycznego (E-Learning)'),
          pw.SizedBox(height: 6),
          _buildMetaGrid(<({String label, String value})>[
            (
              label: 'Zaliczone moduły',
              value: '${doc.completedModulesCount} / ${doc.totalModulesCount} modułów',
            ),
            (
              label: 'Wymiar godzinowy',
              value: '${doc.completedLegalHours} / ${doc.requiredLegalHours} godz. lekcyjnych',
            ),
            (
              label: 'Średni wynik testów',
              value: '${doc.averageQuizScorePercent}%',
            ),
            (
              label: 'Czas nauki w e-kursie',
              value: _formatDuration(doc.totalActiveStudySeconds),
            ),
          ]),
          pw.SizedBox(height: 10),
          _buildSectionBar('Sekcja III — Wynik Egzaminu Wewnętrznego'),
          pw.SizedBox(height: 6),
          _buildMetaGrid(<({String label, String value})>[
            (
              label: 'Uzyskana liczba punktów',
              value: '${doc.formattedScore} (min. ${doc.passingScore} pkt)',
            ),
            (
              label: 'Część podstawowa (1–20)',
              value: '${doc.basicCorrectCount} / ${doc.basicTotalCount} poprawnych',
            ),
            (
              label: 'Część specjalistyczna (21–32)',
              value: '${doc.specializedCorrectCount} / ${doc.specializedTotalCount} poprawnych',
            ),
            (
              label: 'Rzetelność sesji',
              value: doc.integrityVerificationSummary,
            ),
          ]),
          pw.SizedBox(height: 6),
          _buildVerdictBanner(
            text: 'WYNIK KOŃCOWY: ${doc.resultStatement}',
            passed: doc.passed,
          ),
          pw.SizedBox(height: 10),
          _buildSectionBar(
            'Sekcja IV — Wykaz wylosowanych pytań egzaminacyjnych (${doc.questionRows.length})',
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerCount: 1,
            headerStyle: const pw.TextStyle(
              fontSize: 8.5,
              color: _inkPrimary,
            ),
            cellStyle: const pw.TextStyle(
              fontSize: 8,
              color: _inkPrimary,
            ),
            headerDecoration: const pw.BoxDecoration(color: _surfaceMuted),
            border: pw.TableBorder.all(color: _borderColor, width: 0.6),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 5,
              vertical: 3.5,
            ),
            columnWidths: const <int, pw.TableColumnWidth>{
              0: pw.FixedColumnWidth(24),
              1: pw.FixedColumnWidth(58),
              2: pw.FixedColumnWidth(32),
              3: pw.FixedColumnWidth(34),
              4: pw.FlexColumnWidth(2.4),
              5: pw.FixedColumnWidth(54),
              6: pw.FixedColumnWidth(54),
              7: pw.FixedColumnWidth(32),
            },
            cellAlignments: const <int, pw.Alignment>{
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.center,
              3: pw.Alignment.center,
              4: pw.Alignment.centerLeft,
              5: pw.Alignment.center,
              6: pw.Alignment.center,
              7: pw.Alignment.center,
            },
            headers: const <String>[
              'Lp.',
              'Nr pytania',
              'Część',
              'Waga',
              'Dział tematyczny',
              'Odp. kursanta',
              'Poprawna',
              'Status',
            ],
            data: doc.questionRows
                .map(
                  (OskProtocolQuestionRow r) => <String>[
                    '${r.index}',
                    r.officialNumber,
                    r.partCode,
                    '${r.points} pkt',
                    r.thematicCategory.isEmpty ? 'Przepisy ogólne' : r.thematicCategory,
                    r.displayStudentAnswer,
                    r.displayCorrectAnswer,
                    r.statusSymbol,
                  ],
                )
                .toList(growable: false),
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: _surfaceLight,
              border: pw.Border.all(color: _borderColor, width: 0.6),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(
              'Klauzula zgodności PoRD: Dokument wygenerowano zgodnie z art. 23 ust. 2 pkt 4 oraz ust. 4a '
              'Ustawy z dnia 5 stycznia 2011 r. o kierujących pojazdami oraz Rozporządzeniem Ministra '
              'Infrastruktury w sprawie szkolenia osób ubiegających się o uprawnienia do kierowania pojazdami '
              '(stan prawny 2026). Integralność danych potwierdza skrót SHA-256: ${doc.checksum}.',
              style: const pw.TextStyle(fontSize: 8, color: _inkSecondary),
            ),
          ),
          pw.SizedBox(height: 12),
          _buildSectionBar('Sekcja V — Podpisy i Pieczęć'),
          pw.SizedBox(height: 10),
          _buildSignatureRow(
            leftLabel: doc.studentSignatureLabel,
            rightLabel: '${doc.instructorSignatureLabel}\n(Pieczęć OSK i czytelny podpis)',
          ),
          pw.NewPage(),
          _buildSectionBar('Raport Diagnostyczny AI dla Instruktora przed 1. Jazdą w Mieście'),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: _surfaceLight,
              border: pw.Border.all(color: _borderColor, width: 0.8),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  'Ocena ogólna: ${doc.instructorReport.overallReadinessSummaryPl}',
                  style: const pw.TextStyle(fontSize: 10, color: _inkPrimary),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Mocne strony kursanta:',
                  style: const pw.TextStyle(fontSize: 9.5, color: _successGreen),
                ),
                pw.SizedBox(height: 4),
                ...doc.instructorReport.strengths.map(
                  (String s) => pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 3, left: 6),
                    child: pw.Text(
                      '✓ $s',
                      style: const pw.TextStyle(fontSize: 9, color: _inkPrimary),
                    ),
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Obszary wymagające szczególnej uwagi podczas pierwszych jazd w mieście:',
                  style: const pw.TextStyle(fontSize: 9.5, color: _errorRed),
                ),
                pw.SizedBox(height: 4),
                ...doc.instructorReport.urbanFocusAreas.map(
                  (String u) => pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 3, left: 6),
                    child: pw.Text(
                      '• $u',
                      style: const pw.TextStyle(fontSize: 9, color: _inkPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Generuje binarny dokument PDF A4 Elektronicznej Karty Przeprowadzonych Zajęć OSK
  /// (30h teorii z datami + 4h pierwszej pomocy z RKO 30:2 + 30h jazd praktycznych + egzamin wewnętrzny).
  Future<Uint8List> generateTrainingCardPdf(OskTrainingCardPdfData data) async {
    final OskPdfFontBundle fonts = await loadInterFonts();
    final String checksum = data.effectiveChecksum;

    final pw.Document pdf = pw.Document(
      title: 'Karta Przeprowadzonych Zajęć OSK — ${data.studentFullName}',
      author: data.oskSchoolName,
      theme: fonts.toThemeData(),
    );

    final String startDateStr =
        data.startedAt != null ? _formatDate(data.startedAt!) : 'Brak aktywności';
    final String examDateStr =
        data.internalExamDate != null ? _formatDate(data.internalExamDate!) : 'Brak podejścia';
    final String examScoreStr = data.internalExamScore != null
        ? '${data.internalExamScore} / ${data.internalExamMaxScore} pkt'
        : '— / ${data.internalExamMaxScore} pkt';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 36),
        footer: (pw.Context ctx) => _buildPageFooter(
          leftText: 'Karta Zajęć OSK • PKK: ${data.pkkNumber} • SHA-256: $checksum',
          pageNumber: ctx.pageNumber,
          pagesCount: ctx.pagesCount,
        ),
        build: (pw.Context ctx) => <pw.Widget>[
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _inkPrimary, width: 1.2),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  'ELEKTRONICZNA KARTA PRZEPROWADZONYCH ZAJĘĆ TEORETYCZNYCH I PRAKTYCZNYCH',
                  style: const pw.TextStyle(fontSize: 11.5, color: _inkPrimary),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Wzór zgodny z Rozporządzeniem Ministra Infrastruktury w sprawie szkolenia osób '
                  'ubiegających się o uprawnienia do kierowania pojazdami (stan prawny 2026)',
                  style: const pw.TextStyle(fontSize: 8.5, color: _inkSecondary),
                ),
                pw.SizedBox(height: 8),
                _buildMetaGrid(<({String label, String value})>[
                  (label: 'Osoba szkolona', value: data.studentFullName),
                  (label: 'Numer PKK', value: data.pkkNumber),
                  (label: 'Kategoria', value: 'Kat. ${data.categoryCode}'),
                  (label: 'Data rozpoczęcia', value: startDateStr),
                  (
                    label: 'Ośrodek (OSK)',
                    value: data.oskAccessCode.isNotEmpty
                        ? '${data.oskSchoolName} (${data.oskAccessCode})'
                        : data.oskSchoolName,
                  ),
                  (
                    label: 'Nr ewid. / Adres OSK',
                    value: '${data.oskRegistryNumber.isNotEmpty ? data.oskRegistryNumber : "—"} • '
                        '${data.oskAddress.isNotEmpty ? data.oskAddress : "—"}',
                  ),
                ]),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          _buildSectionBar(
            'Część I — Zajęcia Teoretyczne (${data.moduleRows.length} modułów • '
            '${data.completedTheoryHours} / ${data.totalTheoryHours} godz. lekcyjnych)',
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerCount: 1,
            headerStyle: const pw.TextStyle(fontSize: 8.5, color: _inkPrimary),
            cellStyle: const pw.TextStyle(fontSize: 8, color: _inkPrimary),
            headerDecoration: const pw.BoxDecoration(color: _surfaceMuted),
            border: pw.TableBorder.all(color: _borderColor, width: 0.6),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
            columnWidths: const <int, pw.TableColumnWidth>{
              0: pw.FixedColumnWidth(24),
              1: pw.FlexColumnWidth(3.2),
              2: pw.FixedColumnWidth(58),
              3: pw.FixedColumnWidth(36),
              4: pw.FixedColumnWidth(62),
              5: pw.FixedColumnWidth(40),
              6: pw.FixedColumnWidth(64),
            },
            cellAlignments: const <int, pw.Alignment>{
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.center,
              3: pw.Alignment.center,
              4: pw.Alignment.center,
              5: pw.Alignment.center,
              6: pw.Alignment.center,
            },
            headers: const <String>[
              'Nr',
              'Moduł tematyczny',
              'Data zalicz.',
              'Wymiar',
              'Czas w systemie',
              'Test',
              'Status',
            ],
            data: data.moduleRows
                .map(
                  (OskTrainingCardModuleEntry r) => <String>[
                    r.moduleNumber.toString().padLeft(2, '0'),
                    r.title,
                    r.completionDate != null ? _formatDate(r.completionDate!) : '—',
                    '${r.legalHours}h',
                    _formatShortDuration(r.activeStudySeconds),
                    r.quizScorePercent != null ? '${r.quizScorePercent}%' : '—',
                    r.isPassed ? 'ZALICZONO' : 'W TRAKCIE',
                  ],
                )
                .toList(growable: false),
          ),
          pw.SizedBox(height: 10),
          _buildSectionBar('Część II — Nauka Udzielania Pierwszej Pomocy (4 godziny lekcyjne)'),
          pw.SizedBox(height: 6),
          _buildMetaGrid(<({String label, String value})>[
            (
              label: 'Moduł teoretyczny pierwszej pomocy (2h)',
              value: data.firstAidTheoryPassed ? 'ZALICZONO' : 'W TRAKCIE',
            ),
            (
              label: 'Ćwiczenia praktyczne RKO 30:2 (2h)',
              value: data.firstAidPracticalRkoPassed ? 'ZALICZONO' : 'W TRAKCIE',
            ),
            (
              label: 'Wynik testu Moduł 21',
              value: data.firstAidQuizScore != null ? '${data.firstAidQuizScore}%' : 'Brak podejścia',
            ),
            (
              label: 'Łączny czas e-learningu',
              value: _formatShortDuration(data.totalActiveStudySeconds),
            ),
          ]),
          pw.SizedBox(height: 10),
          _buildSectionBar(
            'Część III — Zajęcia Praktyczne (${_formatHours(data.practicalCourseHours)} / '
            '${_formatHours(data.practicalTargetHours)} h zegarowych)',
          ),
          pw.SizedBox(height: 6),
          _buildMetaGrid(<({String label, String value})>[
            (label: 'Plac manewrowy', value: '${_formatHours(data.yardHours)} h'),
            (label: 'Ruch miejski', value: '${_formatHours(data.cityHours)} h'),
            (label: 'Poza obszarem zabudowanym', value: '${_formatHours(data.extraUrbanHours)} h'),
            (
              label: 'Wpisy / Jazdy doszkalające',
              value: '${data.practicalLessonsCount} wpisów • ${_formatHours(data.practicalExtraHours)} h dodatk.',
            ),
          ]),
          if (data.practicalLessons.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerCount: 1,
              headerStyle: const pw.TextStyle(fontSize: 8.5, color: _inkPrimary),
              cellStyle: const pw.TextStyle(fontSize: 8, color: _inkPrimary),
              headerDecoration: const pw.BoxDecoration(color: _surfaceMuted),
              border: pw.TableBorder.all(color: _borderColor, width: 0.6),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FixedColumnWidth(24),
                1: pw.FixedColumnWidth(62),
                2: pw.FixedColumnWidth(42),
                3: pw.FlexColumnWidth(1.4),
                4: pw.FlexColumnWidth(2.4),
              },
              headers: const <String>[
                'Lp.',
                'Data jazdy',
                'Wymiar',
                'Instruktor',
                'Zakres / Uwagi',
              ],
              data: <List<String>>[
                for (int i = 0; i < data.practicalLessons.length; i++)
                  <String>[
                    '${i + 1}',
                    _formatDate(data.practicalLessons[i].date),
                    '${_formatHours(data.practicalLessons[i].durationHours)} h',
                    data.practicalLessons[i].instructorName.trim().isNotEmpty
                        ? data.practicalLessons[i].instructorName.trim()
                        : 'Instruktor OSK',
                    _formatLessonScope(data.practicalLessons[i]),
                  ],
              ],
            ),
          ],
          pw.SizedBox(height: 10),
          _buildSectionBar('Część IV — Egzamin Wewnętrzny (Teoretyczny i Praktyczny)'),
          pw.SizedBox(height: 6),
          _buildMetaGrid(<({String label, String value})>[
            (label: 'Data egzaminu teoretycznego', value: examDateStr),
            (
              label: 'Wynik części teoretycznej',
              value: '$examScoreStr (${data.internalExamPassed ? "POZYTYWNY" : "W TRAKCIE"})',
            ),
            (
              label: 'Część praktyczna',
              value: data.practicalInternalExamPassed ? 'ZALICZONO' : 'W TRAKCIE',
            ),
            (label: 'Suma kontrolna SHA-256', value: checksum),
          ]),
          pw.SizedBox(height: 14),
          _buildSignatureRow(
            leftLabel: 'Czytelny podpis osoby szkolonej',
            rightLabel: 'Podpis i pieczęć instruktora / kierownika OSK',
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Generuje wielostronicową Teczkę Kontrolną Starostwa (strona tytułowa + rejestr + protokoły).
  Future<Uint8List> generateStarostwoAuditPackPdf(
    OskStarostwoAuditPackage package,
  ) async {
    final OskPdfFontBundle fonts = await loadInterFonts();
    final String groupLabel = package.selectedGroupName == null ||
            package.selectedGroupName!.trim().isEmpty
        ? 'Wszystkie grupy kursowe'
        : package.selectedGroupName!.trim();

    final pw.Document pdf = pw.Document(
      title: 'Teczka Kontrolna Starostwa — ${package.school.schoolName}',
      author: package.school.schoolName,
      theme: fonts.toThemeData(),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 36),
        header: package.isDemoSession
            ? (pw.Context ctx) => pw.Container(
                  width: double.infinity,
                  margin: const pw.EdgeInsets.only(bottom: 10),
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: pw.BoxDecoration(
                    color: const PdfColor.fromInt(0xFFFEF2F2),
                    border: pw.Border.all(color: _errorRed, width: 1.0),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      OskStarostwoAuditExportService.demoWatermarkText,
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: _errorRed,
                      ),
                    ),
                  ),
                )
            : null,
        footer: (pw.Context ctx) => _buildPageFooter(
          leftText: package.isDemoSession
              ? '${OskStarostwoAuditExportService.demoWatermarkText} • OSK ${package.school.registryNumber}'
              : 'Teczka Kontrolna Starostwa • OSK ${package.school.registryNumber} • '
                  'SHA-256: ${package.packageChecksum}',
          pageNumber: ctx.pageNumber,
          pagesCount: ctx.pagesCount,
        ),
        build: (pw.Context ctx) => <pw.Widget>[
          // Strona 1: Karta Tytułowa
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _inkPrimary, width: 1.5),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  'TECZKA KONTROLNA OSK DLA STAROSTWA / WYDZIAŁU KOMUNIKACJI',
                  style: const pw.TextStyle(fontSize: 9, color: _primaryBlue),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'KARTA TYTUŁOWA EWIDENCJI SZKOLENIA TEORETYCZNEGO I EGZAMINÓW WEWNĘTRZNYCH OSK',
                  style: const pw.TextStyle(fontSize: 13.5, color: _inkPrimary),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Podstawa prawna: ${OskStarostwoAuditExportService.legalBasisPl}',
                  style: const pw.TextStyle(fontSize: 8.5, color: _inkSecondary),
                ),
                pw.SizedBox(height: 12),
                _buildMetaGrid(<({String label, String value})>[
                  (label: 'Nazwa OSK', value: package.school.schoolName),
                  (label: 'Nr ewidencyjny OSK', value: package.school.registryNumber),
                  (label: 'Adres ośrodka', value: package.school.address),
                  (label: 'Kierownik OSK', value: package.school.leadInstructorName),
                  (label: 'Zakres dat ewidencji', value: package.dateWindow.label),
                  (label: 'Grupa kursowa', value: groupLabel),
                  (label: 'Data wygenerowania', value: _formatDate(package.generatedAt)),
                  (label: 'Suma kontrolna SHA-256', value: package.packageChecksum),
                ]),
                pw.SizedBox(height: 12),
                pw.Row(
                  children: <pw.Widget>[
                    _buildKpiBox('${package.rows.length}', 'Osób w rejestrze'),
                    pw.SizedBox(width: 8),
                    _buildKpiBox(
                      '${package.totalELearningHours.toStringAsFixed(1)} h',
                      'Łączny e-learning',
                    ),
                    pw.SizedBox(width: 8),
                    _buildKpiBox(
                      '${package.protocols.length}',
                      'Protokołów (32 pyt.)',
                    ),
                    pw.SizedBox(width: 8),
                    _buildKpiBox(
                      '${package.averageExamScore.toStringAsFixed(1)}/74 pkt',
                      'Średni wynik wewn.',
                    ),
                  ],
                ),
                pw.SizedBox(height: 14),
                pw.Text(
                  'Zakres kontroli objęty dokumentacją:',
                  style: const pw.TextStyle(fontSize: 9.5, color: _inkPrimary),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '1. Harmonogramy i ewidencja zajęć teoretycznych (w tym czas trwania e-learningu art. 23 PoRD).\n'
                  '2. Przeprowadzenie i wyniki egzaminów wewnętrznych teoretycznych (32 pytania, próg 68/74 pkt) '
                  'przed wydaniem zaświadczenia o ukończeniu kursu w PKK.',
                  style: const pw.TextStyle(fontSize: 8.8, color: _inkSecondary),
                ),
                pw.SizedBox(height: 22),
                _buildSignatureRow(
                  leftLabel: 'Pieczęć i podpis Kierownika OSK (${package.school.leadInstructorName})',
                  rightLabel: 'Adnotacja i podpis organu kontrolującego (Starostwo)',
                ),
              ],
            ),
          ),

          // Strona 2: Zbiorczy Rejestr Osób Szkolonych
          pw.NewPage(),
          _buildSectionBar('2. ZBIORCZY REJESTR OSÓB SZKOLONYCH (${package.rows.length})'),
          pw.SizedBox(height: 6),
          if (package.rows.isEmpty)
            pw.Text(
              'Brak kursantów spełniających wybrane kryteria zakresu dat / grupy kursowej.',
              style: const pw.TextStyle(fontSize: 9.5, color: _inkSecondary),
            )
          else
            pw.TableHelper.fromTextArray(
              headerCount: 1,
              headerStyle: const pw.TextStyle(fontSize: 8, color: _inkPrimary),
              cellStyle: const pw.TextStyle(fontSize: 7.5, color: _inkPrimary),
              headerDecoration: const pw.BoxDecoration(color: _surfaceMuted),
              border: pw.TableBorder.all(color: _borderColor, width: 0.6),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FixedColumnWidth(20),
                1: pw.FlexColumnWidth(1.8),
                2: pw.FlexColumnWidth(1.8),
                3: pw.FixedColumnWidth(32),
                4: pw.FixedColumnWidth(42),
                5: pw.FixedColumnWidth(40),
                6: pw.FixedColumnWidth(52),
                7: pw.FixedColumnWidth(50),
                8: pw.FlexColumnWidth(1.5),
              },
              headers: const <String>[
                'Lp.',
                'Imię i Nazwisko',
                'Nr PKK',
                'Kat.',
                'E-learn.',
                'Testy',
                'Data egz.',
                'Wynik',
                'Nr Protokołu',
              ],
              data: package.rows
                  .map(
                    (OskAuditRegisterRow r) => <String>[
                      '${r.ordinal}',
                      r.fullName,
                      r.pkkNumber,
                      'Kat. ${r.category}',
                      '${r.elearningHours.toStringAsFixed(1)} h',
                      '${r.averageModuleTestPercent}%',
                      r.internalExamDate != null ? _formatDate(r.internalExamDate!) : '—',
                      r.formattedScore,
                      r.protocolNumber,
                    ],
                  )
                  .toList(growable: false),
            ),

          // Strona 3+: Podsumowanie i wykaz protokołów
          pw.NewPage(),
          _buildSectionBar(
            '3. PODSUMOWANIE PROTOKOŁÓW EGZAMINÓW WEWNĘTRZNYCH (${package.protocols.length})',
          ),
          pw.SizedBox(height: 6),
          if (package.protocols.isEmpty)
            pw.Text(
              'Brak zakończonych egzaminów wewnętrznych w wybranym zakresie filtrów.',
              style: const pw.TextStyle(fontSize: 9.5, color: _inkSecondary),
            )
          else ...<pw.Widget>[
            pw.TableHelper.fromTextArray(
              headerCount: 1,
              headerStyle: const pw.TextStyle(fontSize: 8, color: _inkPrimary),
              cellStyle: const pw.TextStyle(fontSize: 7.5, color: _inkPrimary),
              headerDecoration: const pw.BoxDecoration(color: _surfaceMuted),
              border: pw.TableBorder.all(color: _borderColor, width: 0.6),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              headers: const <String>[
                'Nr protokołu',
                'Kursant',
                'PKK',
                'Data',
                'Wynik',
                'Poprawne',
                'Status',
                'SHA-256',
              ],
              data: package.protocols
                  .map(
                    (OskAuditStudentProtocol p) => <String>[
                      p.protocolNumber,
                      p.studentFullName,
                      p.pkkNumber,
                      _formatDate(p.examDate),
                      '${p.score}/${p.maxScore} pkt',
                      '${p.correctCount}/${p.questions.length}',
                      p.passed ? 'POZYTYWNY' : 'NEGATYWNY',
                      p.checksum,
                    ],
                  )
                  .toList(growable: false),
            ),
            pw.SizedBox(height: 12),
            ...package.protocols.take(25).map(
              (OskAuditStudentProtocol p) => pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: _borderColor, width: 0.7),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: <pw.Widget>[
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: <pw.Widget>[
                        pw.Text(
                          'Protokół ${p.protocolNumber} — ${p.studentFullName}',
                          style: const pw.TextStyle(fontSize: 9.5, color: _inkPrimary),
                        ),
                        pw.Text(
                          p.passed
                              ? 'POZYTYWNY (${p.score}/${p.maxScore} pkt)'
                              : 'NEGATYWNY (${p.score}/${p.maxScore} pkt)',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            color: p.passed ? _successGreen : _errorRed,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'PKK: ${p.pkkNumber} • Kat. ${p.category} (${p.groupName}) • '
                      'E-learning: ${p.elearningHours.toStringAsFixed(1)} h • '
                      'Instruktor: ${p.assignedInstructor} • SHA-256: ${p.checksum}',
                      style: const pw.TextStyle(fontSize: 7.8, color: _inkSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  /// Generuje indywidualny protokół PDF A4 (32 pytania) z rekordu audytu Starostwa.
  Future<Uint8List> generateAuditSingleProtocolPdf({
    required OskAuditStudentProtocol protocol,
    required OskAdminSchoolProfile school,
    bool isDemoSession = false,
  }) async {
    final OskPdfFontBundle fonts = await loadInterFonts();
    final pw.Document pdf = pw.Document(
      title: 'Protokół ${protocol.protocolNumber}',
      author: school.schoolName,
      theme: fonts.toThemeData(),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 36),
        header: isDemoSession
            ? (pw.Context ctx) => pw.Container(
                  width: double.infinity,
                  margin: const pw.EdgeInsets.only(bottom: 10),
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: pw.BoxDecoration(
                    color: const PdfColor.fromInt(0xFFFEF2F2),
                    border: pw.Border.all(color: _errorRed, width: 1.0),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      OskStarostwoAuditExportService.demoWatermarkText,
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: _errorRed,
                      ),
                    ),
                  ),
                )
            : null,
        footer: (pw.Context ctx) => _buildPageFooter(
          leftText: isDemoSession
              ? '${OskStarostwoAuditExportService.demoWatermarkText} • ${protocol.protocolNumber}'
              : 'Protokół ${protocol.protocolNumber} • SHA-256: ${protocol.checksum}',
          pageNumber: ctx.pageNumber,
          pagesCount: ctx.pagesCount,
        ),
        build: (pw.Context ctx) => <pw.Widget>[
          _buildSectionBar('INDYWIDUALNY PROTOKÓŁ EGZAMINU WEWNĘTRZNEGO OSK (32 PYTANIA)'),
          pw.SizedBox(height: 8),
          _buildMetaGrid(<({String label, String value})>[
            (label: 'Nr protokołu', value: protocol.protocolNumber),
            (label: 'OSK / Nr ewid.', value: '${school.schoolName} (${school.registryNumber})'),
            (label: 'Osoba szkolona', value: protocol.studentFullName),
            (label: 'Numer PKK', value: protocol.pkkNumber),
            (label: 'Kategoria / Grupa', value: 'Kat. ${protocol.category} • ${protocol.groupName}'),
            (label: 'Data egzaminu', value: _formatDate(protocol.examDate)),
            (label: 'Instruktor / Egzaminator', value: protocol.assignedInstructor),
            (label: 'Wynik', value: '${protocol.score}/${protocol.maxScore} pkt (${protocol.passed ? "POZYTYWNY" : "NEGATYWNY"})'),
          ]),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headerCount: 1,
            headerStyle: const pw.TextStyle(fontSize: 8, color: _inkPrimary),
            cellStyle: const pw.TextStyle(fontSize: 7.5, color: _inkPrimary),
            headerDecoration: const pw.BoxDecoration(color: _surfaceMuted),
            border: pw.TableBorder.all(color: _borderColor, width: 0.6),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            headers: const <String>[
              'Lp.',
              'Nr pytania',
              'Część',
              'Waga',
              'Dział tematyczny',
              'Odp. kursanta',
              'Poprawna',
              'Status',
            ],
            data: protocol.questions
                .map(
                  (OskAuditProtocolQuestionEntry q) => <String>[
                    '${q.index}',
                    q.officialNumber,
                    q.partCode,
                    '${q.points} pkt',
                    q.thematicCategory,
                    q.studentAnswer,
                    q.correctAnswer,
                    q.statusSymbol,
                  ],
                )
                .toList(growable: false),
          ),
          pw.SizedBox(height: 16),
          _buildSignatureRow(
            leftLabel: 'Podpis osoby egzaminowanej',
            rightLabel: 'Podpis i pieczęć Kierownika OSK (${school.leadInstructorName})',
          ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildProtocolHeaderBox({
    required OskExamProtocolDocument doc,
    required String registryNumber,
    required String address,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _inkPrimary, width: 1.2),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  OskExamProtocolDocument.officialLegalHeader,
                  style: const pw.TextStyle(fontSize: 10, color: _inkPrimary),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'OSK: ${doc.oskSchoolName} (${doc.oskAccessCode}) • Nr ewid.: $registryNumber',
                  style: const pw.TextStyle(fontSize: 8.5, color: _inkSecondary),
                ),
                pw.Text(
                  'Adres: $address',
                  style: const pw.TextStyle(fontSize: 8.5, color: _inkSecondary),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: pw.BoxDecoration(
              color: _surfaceLight,
              border: pw.Border.all(color: _borderColor, width: 0.7),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: <pw.Widget>[
                pw.Text(
                  doc.protocolId,
                  style: const pw.TextStyle(fontSize: 9, color: _primaryBlue),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'SHA-256: ${doc.checksum}',
                  style: const pw.TextStyle(fontSize: 8, color: _inkSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSectionBar(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: const pw.BoxDecoration(
        color: _surfaceMuted,
        border: pw.Border(
          left: pw.BorderSide(color: _primaryBlue, width: 3),
        ),
      ),
      child: pw.Text(
        title,
        style: const pw.TextStyle(fontSize: 9.5, color: _inkPrimary),
      ),
    );
  }

  pw.Widget _buildMetaGrid(List<({String label, String value})> items) {
    final List<pw.TableRow> rows = <pw.TableRow>[];
    for (int i = 0; i < items.length; i += 2) {
      final ({String label, String value}) left = items[i];
      final ({String label, String value})? right =
          i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        pw.TableRow(
          children: <pw.Widget>[
            _buildMetaCell(left.label, left.value),
            if (right != null)
              _buildMetaCell(right.label, right.value)
            else
              pw.SizedBox(),
          ],
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(1),
        1: pw.FlexColumnWidth(1),
      },
      children: rows,
    );
  }

  pw.Widget _buildMetaCell(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 4.5),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 7.5, color: _inkSecondary),
          ),
          pw.SizedBox(height: 1.5),
          pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 8.8, color: _inkPrimary),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildVerdictBanner({
    required String text,
    required bool passed,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: pw.BoxDecoration(
        color: passed ? _successBg : _errorBg,
        border: pw.Border.all(
          color: passed ? _successGreen : _errorRed,
          width: 0.9,
        ),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9.5,
          color: passed ? _successGreen : _errorRed,
        ),
      ),
    );
  }

  pw.Widget _buildKpiBox(String value, String label) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: _surfaceLight,
          border: pw.Border.all(color: _borderColor, width: 0.7),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 12, color: _inkPrimary),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 7.5, color: _inkSecondary),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildSignatureRow({
    required String leftLabel,
    required String rightLabel,
  }) {
    return pw.Row(
      children: <pw.Widget>[
        pw.Expanded(child: _buildSignatureBox(leftLabel)),
        pw.SizedBox(width: 24),
        pw.Expanded(child: _buildSignatureBox(rightLabel)),
      ],
    );
  }

  pw.Widget _buildSignatureBox(String label) {
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(8, 28, 8, 6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor, width: 0.6),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        children: <pw.Widget>[
          pw.Divider(color: _inkSecondary, thickness: 0.6),
          pw.SizedBox(height: 3),
          pw.Text(
            label,
            textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(fontSize: 7.8, color: _inkSecondary),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPageFooter({
    required String leftText,
    required int pageNumber,
    required int pagesCount,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 5),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _borderColor, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text(
            leftText,
            style: const pw.TextStyle(fontSize: 7.5, color: _inkSecondary),
          ),
          pw.Text(
            'Strona $pageNumber z $pagesCount',
            style: const pw.TextStyle(fontSize: 7.5, color: _inkSecondary),
          ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime dt) {
    final DateTime local = dt.toLocal();
    final String d = local.day.toString().padLeft(2, '0');
    final String m = local.month.toString().padLeft(2, '0');
    return '$d.$m.${local.year}';
  }

  static String _formatDateTime(DateTime dt) {
    final DateTime local = dt.toLocal();
    final String d = local.day.toString().padLeft(2, '0');
    final String m = local.month.toString().padLeft(2, '0');
    final String h = local.hour.toString().padLeft(2, '0');
    final String min = local.minute.toString().padLeft(2, '0');
    return '$d.$m.${local.year}, $h:$min';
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

  static String _formatShortDuration(int totalSeconds) {
    if (totalSeconds <= 0) return '0 min';
    final int hours = totalSeconds ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    if (minutes > 0) {
      return '$minutes min';
    }
    return '${totalSeconds}s';
  }

  static String _formatHours(double hours) {
    if ((hours - hours.roundToDouble()).abs() < 0.05) {
      return '${hours.round()}';
    }
    return hours.toStringAsFixed(1);
  }

  static String _formatLessonScope(DrivingLessonEntry entry) {
    final List<String> parts = <String>[
      if (entry.practicedTags.isNotEmpty) entry.practicedTags.join(', '),
      if (entry.note.trim().isNotEmpty) entry.note.trim(),
    ];
    return parts.isEmpty ? 'Jazda szkoleniowa' : parts.join(' — ');
  }
}
