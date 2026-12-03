import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_pdf_document_generator.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/practical/widgets/osk_practical_skills_checklist_card.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Elektroniczna Karta Przeprowadzonych Zajęć Teoretycznych i Praktycznych Kursanta.
///
/// Odwzorowuje urzędową strukturę Karty Przeprowadzonych Zajęć OSK w Polsce:
/// - Dane nagłówkowe (kursant, PKK, kategoria, OSK, data rozpoczęcia),
/// - Część I: Zajęcia Teoretyczne (22 moduły = 30h lekcyjnych po 45 min),
/// - Część II: Nauka Udzielania Pierwszej Pomocy (4h lekcyjne + RKO 30:2),
/// - Część III: Zajęcia Praktyczne (30h zegarowych z `DrivingLessonsRepository`),
/// - Część IV: Egzamin Wewnętrzny (teoretyczny `XX / 74 pkt` i praktyczny) + eksport A4.
class OskStudentTrainingCardScreen extends ConsumerStatefulWidget {
  final OskCourseRepository? oskRepository;
  final DrivingLessonsRepository? drivingRepository;
  final OskCourseCurriculumModel? curriculum;
  final LicenseCategory? category;
  final Future<void> Function(String html, String fileName)? onExportHtml;
  final Future<void> Function(String text, String subject)? onShareText;
  final Future<void> Function(Uint8List pdfBytes, String fileName)? onExportPdf;
  final Future<void> Function(Uint8List pdfBytes, String fileName)? onSharePdf;
  final OskPdfDocumentGenerator? pdfGenerator;

  const OskStudentTrainingCardScreen({
    super.key,
    this.oskRepository,
    this.drivingRepository,
    this.curriculum,
    this.category,
    this.onExportHtml,
    this.onShareText,
    this.onExportPdf,
    this.onSharePdf,
    this.pdfGenerator,
  });

  @override
  ConsumerState<OskStudentTrainingCardScreen> createState() =>
      _OskStudentTrainingCardScreenState();
}

class _OskStudentTrainingCardScreenState
    extends ConsumerState<OskStudentTrainingCardScreen> {
  late final OskCourseRepository _oskRepository;
  late final DrivingLessonsRepository _drivingRepository;
  late final OskCourseCurriculumModel _curriculum;
  late final OskPdfDocumentGenerator _pdfGenerator;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _oskRepository = widget.oskRepository ?? OskCourseRepository.instance;
    _drivingRepository =
        widget.drivingRepository ?? DrivingLessonsRepository.instance;
    _curriculum =
        widget.curriculum ?? OskCourseCurriculumCatalog.fullCategoryBCurriculum;
    _pdfGenerator = widget.pdfGenerator ?? const OskPdfDocumentGenerator();
    _oskRepository.setCurriculum(_curriculum);
    _initRepositories();
  }

  Future<void> _initRepositories() async {
    if (widget.oskRepository == null && !_oskRepository.isInitialized) {
      await _oskRepository.ensureInitialized();
    }
    if (widget.drivingRepository == null &&
        !_drivingRepository.isInitialized) {
      await _drivingRepository.ensureInitialized();
    }
    if (mounted) {
      setState(() {});
    }
  }

  _TrainingCardSnapshot _buildSnapshot(LicenseCategory activeCategory) {
    final OskStudentCourseProgress progress = _oskRepository.progress;
    final List<DrivingLessonEntry> lessons = _drivingRepository.entries;
    final DrivingLessonsSummary drivingSummary =
        _drivingRepository.computeSummary();

    final String schoolName = _resolveSchoolName(progress);
    final DateTime? startedAt = _resolveStartDate(progress, lessons);

    // Część I: 22 moduły teoretyczne (30h lekcyjnych)
    final List<_ModuleRowData> moduleRows = <_ModuleRowData>[];
    int completedTheoryHours = 0;
    for (final OskModule module in _curriculum.modules) {
      final int bestScore =
          progress.moduleQuizBestScores[module.moduleNumber] ?? 0;
      final bool hasScore =
          progress.moduleQuizBestScores.containsKey(module.moduleNumber);
      final bool passed =
          hasScore && bestScore >= module.passingQuizScorePercent;
      if (passed) {
        completedTheoryHours += module.legalHoursCount;
      }
      final int studySeconds =
          progress.activeStudySecondsPerModule[module.moduleNumber] ?? 0;
      final DateTime? completionDate =
          passed ? (progress.updatedAt ?? DateTime.now()) : null;

      moduleRows.add(
        _ModuleRowData(
          moduleNumber: module.moduleNumber,
          title: module.titlePl,
          legalHours: module.legalHoursCount,
          activeStudySeconds: studySeconds,
          quizScorePercent: hasScore ? bestScore : null,
          isPassed: passed,
          completionDate: completionDate,
        ),
      );
    }

    // Część II: Pierwsza pomoc (Moduł 21 + RKO 30:2)
    final OskModule? firstAidModule = _curriculum.moduleByNumber(21);
    final int firstAidScore = progress.moduleQuizBestScores[21] ?? 0;
    final bool firstAidTheoryPassed = firstAidModule != null
        ? firstAidScore >= firstAidModule.passingQuizScorePercent
        : firstAidScore >= OskCourseCurriculumModel.defaultPassingQuizPercent;
    final bool rkoSlidesDone = firstAidModule != null &&
        firstAidModule.slides.isNotEmpty &&
        firstAidModule.slides.every(
          (OskLessonSlide s) => progress.completedSlideIds.contains(s.id),
        );
    final bool firstAidPracticalPassed = firstAidTheoryPassed || rkoSlidesDone;

    // Część III: Zajęcia praktyczne (podział godzinowy wg tagów i notatek)
    double yardHours = 0;
    double cityHours = 0;
    double extraUrbanHours = 0;

    for (final DrivingLessonEntry entry in lessons) {
      final String tagsLower =
          entry.practicedTags.join(' ').toLowerCase();
      final String noteLower = entry.note.toLowerCase();
      final String combined = '$tagsLower $noteLower';

      final bool isExtraUrban = combined.contains('poza') ||
          combined.contains('autostrad') ||
          combined.contains('ekspres') ||
          combined.contains('podwyższonej') ||
          combined.contains('krajow');
      final bool isYard = combined.contains('łuk') ||
          combined.contains('górka') ||
          combined.contains('plac') ||
          combined.contains('parkowanie');

      if (isExtraUrban) {
        extraUrbanHours += entry.durationHours;
      } else if (isYard &&
          !combined.contains('trasa egzaminacyjna') &&
          !combined.contains('ronda')) {
        yardHours += entry.durationHours;
      } else if (isYard) {
        yardHours += entry.durationHours * 0.4;
        cityHours += entry.durationHours * 0.6;
      } else {
        cityHours += entry.durationHours;
      }
    }

    // Część IV: Egzamin wewnętrzny
    final OskInternalExamAttemptRecord? latestExam =
        progress.internalExamAttempts.isNotEmpty
            ? progress.internalExamAttempts.first
            : null;
    final OskInternalExamAttemptRecord? bestExam = _findBestAttempt(
      progress.internalExamAttempts,
    );
    final OskInternalExamAttemptRecord? displayExam = bestExam ?? latestExam;

    final double requiredPracticalHours =
        DrivingLessonsRepository.recommendedTargetForCategory(activeCategory);
    final bool practicalExamPassed = progress.hasPassedInternalExam &&
        drivingSummary.courseHours >= requiredPracticalHours;

    return _TrainingCardSnapshot(
      studentFullName: progress.studentFullName.trim().isNotEmpty
          ? progress.studentFullName.trim()
          : 'Nieuzupełniono',
      pkkNumber: progress.pkkNumber.trim().isNotEmpty
          ? progress.pkkNumber.trim()
          : 'Brak numeru PKK',
      categoryCode: activeCategory.code,
      oskSchoolName: schoolName,
      oskAccessCode: progress.oskAccessCode.trim(),
      startedAt: startedAt,
      moduleRows: moduleRows,
      completedTheoryHours: completedTheoryHours,
      totalTheoryHours: _curriculum.totalLegalHours,
      totalActiveStudySeconds: progress.totalActiveStudySeconds,
      firstAidTheoryPassed: firstAidTheoryPassed,
      firstAidPracticalRkoPassed: firstAidPracticalPassed,
      firstAidQuizScore: progress.moduleQuizBestScores[21],
      practicalCourseHours: drivingSummary.courseHours,
      practicalExtraHours: drivingSummary.extraHours,
      practicalTargetHours: math.max(
        drivingSummary.targetHours,
        requiredPracticalHours,
      ),
      yardHours: yardHours,
      cityHours: cityHours,
      extraUrbanHours: extraUrbanHours,
      practicalLessonsCount: drivingSummary.lessonsCount,
      internalExamAttempt: displayExam,
      practicalInternalExamPassed: practicalExamPassed,
    );
  }

  String _resolveSchoolName(OskStudentCourseProgress progress) {
    if (progress.oskSchoolName.trim().isNotEmpty) {
      return progress.oskSchoolName.trim();
    }
    final OskSchoolBrandingModel? branding =
        OskSchoolBrandingRegistry.instance.resolveBranding(
      accessCode: progress.oskAccessCode,
    );
    if (branding != null && branding.schoolName.trim().isNotEmpty) {
      return branding.schoolName.trim();
    }
    return 'Ośrodek Szkolenia Kierowców (OSK)';
  }

  DateTime? _resolveStartDate(
    OskStudentCourseProgress progress,
    List<DrivingLessonEntry> lessons,
  ) {
    DateTime? earliest;
    for (final DrivingLessonEntry entry in lessons) {
      if (earliest == null || entry.date.isBefore(earliest)) {
        earliest = entry.date;
      }
    }
    for (final OskInternalExamAttemptRecord attempt
        in progress.internalExamAttempts) {
      if (earliest == null || attempt.attemptedAt.isBefore(earliest)) {
        earliest = attempt.attemptedAt;
      }
    }
    if (earliest != null) return earliest;
    return progress.updatedAt;
  }

  OskInternalExamAttemptRecord? _findBestAttempt(
    List<OskInternalExamAttemptRecord> attempts,
  ) {
    if (attempts.isEmpty) return null;
    OskInternalExamAttemptRecord best = attempts.first;
    for (final OskInternalExamAttemptRecord attempt in attempts) {
      if (attempt.score > best.score) {
        best = attempt;
      }
    }
    return best;
  }

  OskTrainingCardPdfData _buildPdfData(_TrainingCardSnapshot s) {
    final OskSchoolBrandingModel? branding = OskSchoolBrandingRegistry.instance
        .resolveBranding(accessCode: s.oskAccessCode);
    final OskInternalExamAttemptRecord? exam = s.internalExamAttempt;

    return OskTrainingCardPdfData(
      studentFullName: s.studentFullName,
      pkkNumber: s.pkkNumber,
      categoryCode: s.categoryCode,
      oskSchoolName: s.oskSchoolName,
      oskAccessCode: s.oskAccessCode,
      oskRegistryNumber: branding?.oskRegistryNumber ?? '',
      oskAddress: branding?.address ?? '',
      startedAt: s.startedAt,
      moduleRows: s.moduleRows
          .map(
            (_ModuleRowData m) => OskTrainingCardModuleEntry(
              moduleNumber: m.moduleNumber,
              title: m.title,
              legalHours: m.legalHours,
              activeStudySeconds: m.activeStudySeconds,
              quizScorePercent: m.quizScorePercent,
              isPassed: m.isPassed,
              completionDate: m.completionDate,
            ),
          )
          .toList(growable: false),
      completedTheoryHours: s.completedTheoryHours,
      totalTheoryHours: s.totalTheoryHours,
      totalActiveStudySeconds: s.totalActiveStudySeconds,
      firstAidTheoryPassed: s.firstAidTheoryPassed,
      firstAidPracticalRkoPassed: s.firstAidPracticalRkoPassed,
      firstAidQuizScore: s.firstAidQuizScore,
      practicalCourseHours: s.practicalCourseHours,
      practicalExtraHours: s.practicalExtraHours,
      practicalTargetHours: s.practicalTargetHours,
      yardHours: s.yardHours,
      cityHours: s.cityHours,
      extraUrbanHours: s.extraUrbanHours,
      practicalLessonsCount: s.practicalLessonsCount,
      practicalLessons: _drivingRepository.entries,
      internalExamScore: exam?.score,
      internalExamMaxScore: exam?.maxScore ?? 74,
      internalExamDate: exam?.attemptedAt,
      internalExamPassed: exam?.passed ?? false,
      practicalInternalExamPassed: s.practicalInternalExamPassed,
    );
  }

  Future<void> _exportPdfA4(_TrainingCardSnapshot snapshot) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final OskTrainingCardPdfData pdfData = _buildPdfData(snapshot);
      final Uint8List pdfBytes =
          await _pdfGenerator.generateTrainingCardPdf(pdfData);
      final String sanitizedPkk =
          snapshot.pkkNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final String fileName = 'karta_zajec_OSK_$sanitizedPkk.pdf';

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
          content: Text(
            'Przygotowano Kartę Przeprowadzonych Zajęć PDF A4 ($fileName).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nie udało się wygenerować PDF A4: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _sharePdfA4(_TrainingCardSnapshot snapshot) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final OskTrainingCardPdfData pdfData = _buildPdfData(snapshot);
      final Uint8List pdfBytes =
          await _pdfGenerator.generateTrainingCardPdf(pdfData);
      final String sanitizedPkk =
          snapshot.pkkNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final String fileName = 'karta_zajec_OSK_$sanitizedPkk.pdf';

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
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _exportA4Html(_TrainingCardSnapshot snapshot) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final String html = _generatePrintableHtml(snapshot);
      final String sanitizedPkk =
          snapshot.pkkNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final String fileName = 'karta_zajec_OSK_$sanitizedPkk.html';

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
            subject:
                'Karta Przeprowadzonych Zajęć OSK – ${snapshot.studentFullName}',
          ),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Wygenerowano Kartę Przeprowadzonych Zajęć A4 ($fileName) gotową do wydruku.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _copyPlainText(_TrainingCardSnapshot snapshot) async {
    final String text = _generatePlainText(snapshot);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Skopiowano Elektroniczną Kartę Zajęć do schowka.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final LicenseCategory activeCategory =
        widget.category ?? ref.watch(appSettingsProvider).licenseCategory;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return ValueListenableBuilder<OskStudentCourseProgress>(
      valueListenable: _oskRepository.progressNotifier,
      builder: (BuildContext context, _, __) {
        final _TrainingCardSnapshot snapshot = _buildSnapshot(activeCategory);

        return CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.escape): () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            const SingleActivator(LogicalKeyboardKey.keyP, control: true):
                () => _exportPdfA4(snapshot),
            const SingleActivator(LogicalKeyboardKey.keyP, meta: true): () =>
                _exportPdfA4(snapshot),
          },
          child: Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(
              backgroundColor: colors.card,
              foregroundColor: colors.textPrimary,
              elevation: 0,
              title: const Text('Karta Przeprowadzonych Zajęć OSK'),
              actions: <Widget>[
                IconButton(
                  key: const Key('osk_training_card_copy_button'),
                  tooltip: 'Kopiuj tekst karty',
                  onPressed: () => _copyPlainText(snapshot),
                  icon: const Icon(Icons.copy_all_outlined),
                ),
                if (isDesktop)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton.icon(
                      key: const Key('osk_training_card_export_a4_button'),
                      onPressed:
                          _isExporting ? null : () => _exportA4Html(snapshot),
                      icon: const Icon(Icons.code_outlined, size: 18),
                      label: const Text('HTML A4'),
                    ),
                  )
                else
                  IconButton(
                    key: const Key('osk_training_card_export_a4_button'),
                    tooltip: 'Eksportuj HTML A4',
                    onPressed:
                        _isExporting ? null : () => _exportA4Html(snapshot),
                    icon: const Icon(Icons.code_outlined),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton.icon(
                    key: const Key('osk_training_card_print_pdf_button'),
                    onPressed:
                        _isExporting ? null : () => _exportPdfA4(snapshot),
                    icon: _isExporting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: Text(
                      isDesktop ? 'Drukuj / Zapisz PDF A4' : 'PDF A4',
                    ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isDesktop ? 24 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _buildOfficialHeaderCard(colors, snapshot, isDesktop),
                        const SizedBox(height: 16),
                        _buildPartOneTheorySection(colors, snapshot),
                        const SizedBox(height: 16),
                        _buildPartTwoFirstAidSection(colors, snapshot),
                        const SizedBox(height: 16),
                        _buildPartThreePracticalSection(
                          colors,
                          snapshot,
                          isDesktop,
                        ),
                        const SizedBox(height: 16),
                        _buildPartFourInternalExamSection(
                          colors,
                          snapshot,
                          isDesktop,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOfficialHeaderCard(
    AppColorExtension colors,
    _TrainingCardSnapshot snapshot,
    bool isDesktop,
  ) {
    final String startDateStr = snapshot.startedAt != null
        ? _formatDate(snapshot.startedAt!)
        : 'Brak aktywności';

    return Container(
      key: const Key('osk_training_card_header'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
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
                  Icons.assignment_ind_outlined,
                  color: colors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'ELEKTRONICZNA KARTA PRZEPROWADZONYCH ZAJĘĆ',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Wzór zgodny z Rozporządzeniem Ministra Infrastruktury w sprawie szkolenia osób ubiegających się o uprawnienia do kierowania pojazdami',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: <Widget>[
              _HeaderField(
                label: 'Imię i nazwisko osoby szkolonej',
                value: snapshot.studentFullName,
                colors: colors,
                minWidth: isDesktop ? 240 : 150,
              ),
              _HeaderField(
                label: 'Numer PKK',
                value: snapshot.pkkNumber,
                colors: colors,
                minWidth: isDesktop ? 200 : 150,
              ),
              _HeaderField(
                label: 'Kategoria prawa jazdy',
                value: 'Kat. ${snapshot.categoryCode}',
                colors: colors,
                minWidth: 120,
              ),
              _HeaderField(
                label: 'Nazwa OSK',
                value: snapshot.oskSchoolName,
                colors: colors,
                minWidth: isDesktop ? 240 : 160,
              ),
              _HeaderField(
                label: 'Data rozpoczęcia szkolenia',
                value: startDateStr,
                colors: colors,
                minWidth: 160,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPartOneTheorySection(
    AppColorExtension colors,
    _TrainingCardSnapshot snapshot,
  ) {
    return Container(
      key: const Key('osk_training_card_part1_theory'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SectionTitleRow(
            partBadge: 'CZĘŚĆ I',
            title:
                'Zajęcia Teoretyczne (${snapshot.moduleRows.length} modułów • ${snapshot.totalTheoryHours} godzin lekcyjnych po 45 min)',
            trailingText:
                '${snapshot.completedTheoryHours} / ${snapshot.totalTheoryHours} h • ${_formatDuration(snapshot.totalActiveStudySeconds)}',
            colors: colors,
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 760),
              child: Table(
                border: TableBorder.all(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
                columnWidths: const <int, TableColumnWidth>{
                  0: FixedColumnWidth(48),
                  1: FlexColumnWidth(3.0),
                  2: FixedColumnWidth(104),
                  3: FixedColumnWidth(84),
                  4: FixedColumnWidth(116),
                  5: FixedColumnWidth(92),
                  6: FixedColumnWidth(120),
                },
                children: <TableRow>[
                  TableRow(
                    decoration: BoxDecoration(color: colors.surfaceElevated),
                    children: <Widget>[
                      _tableHeaderCell('Nr', colors),
                      _tableHeaderCell('Temat modułu wykładowego', colors),
                      _tableHeaderCell('Data zalicz.', colors),
                      _tableHeaderCell('Wymiar', colors),
                      _tableHeaderCell('Czas w systemie', colors),
                      _tableHeaderCell('Test (%)', colors),
                      _tableHeaderCell('Status', colors),
                    ],
                  ),
                  for (final _ModuleRowData row in snapshot.moduleRows)
                    TableRow(
                      children: <Widget>[
                        _tableDataCell(
                          row.moduleNumber.toString().padLeft(2, '0'),
                          colors,
                          align: TextAlign.center,
                        ),
                        _tableDataCell(row.title, colors),
                        _tableDataCell(
                          row.completionDate != null
                              ? _formatDate(row.completionDate!)
                              : '—',
                          colors,
                          align: TextAlign.center,
                        ),
                        _tableDataCell(
                          '${row.legalHours}h',
                          colors,
                          align: TextAlign.center,
                        ),
                        _tableDataCell(
                          _formatDuration(row.activeStudySeconds),
                          colors,
                          align: TextAlign.center,
                        ),
                        _tableDataCell(
                          row.quizScorePercent != null
                              ? '${row.quizScorePercent}%'
                              : '—',
                          colors,
                          align: TextAlign.center,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: Center(
                            child: _StatusPill(
                              label: row.isPassed ? 'ZALICZONO' : 'W TRAKCIE',
                              isSuccess: row.isPassed,
                              colors: colors,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartTwoFirstAidSection(
    AppColorExtension colors,
    _TrainingCardSnapshot snapshot,
  ) {
    return Container(
      key: const Key('osk_training_card_part2_first_aid'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SectionTitleRow(
            partBadge: 'CZĘŚĆ II',
            title: 'Nauka Udzielania Pierwszej Pomocy (4 godziny lekcyjne)',
            trailingText:
                snapshot.firstAidQuizScore != null
                    ? 'Test: ${snapshot.firstAidQuizScore}%'
                    : 'Moduł 21 + RKO 30:2',
            colors: colors,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _CheckInfoTile(
                title: 'Moduł teoretyczny pierwszej pomocy (2h)',
                subtitle:
                    'Łańcuch przeżycia, zabezpieczenie miejsca wypadku, wezwanie 112',
                isPassed: snapshot.firstAidTheoryPassed,
                passedLabel: 'ZALICZONO',
                pendingLabel: 'W TRAKCIE',
                colors: colors,
              ),
              _CheckInfoTile(
                title: 'Ćwiczenia praktyczne RKO 30:2 (2h)',
                subtitle:
                    'Resuscytacja krążeniowo-oddechowa (30 uciśnięć : 2 wdechy), pozycja bezpieczna',
                isPassed: snapshot.firstAidPracticalRkoPassed,
                passedLabel: 'ZALICZONO',
                pendingLabel: 'W TRAKCIE',
                colors: colors,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPartThreePracticalSection(
    AppColorExtension colors,
    _TrainingCardSnapshot snapshot,
    bool isDesktop,
  ) {
    final String totalFormatted =
        formatDrivingHours(snapshot.practicalCourseHours);
    final String targetFormatted =
        formatDrivingHours(snapshot.practicalTargetHours);
    final double ratio = snapshot.practicalTargetHours > 0
        ? (snapshot.practicalCourseHours / snapshot.practicalTargetHours)
            .clamp(0.0, 1.0)
        : 0.0;

    return Container(
      key: const Key('osk_training_card_part3_practical'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SectionTitleRow(
            partBadge: 'CZĘŚĆ III',
            title:
                'Zajęcia Praktyczne (30 godzin zegarowych jazd z instruktorem)',
            trailingText: '$totalFormatted / $targetFormatted h',
            colors: colors,
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: colors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _MetricCard(
                label: 'Plac manewrowy',
                value: '${formatDrivingHours(snapshot.yardHours)} h',
                subtitle: 'Łuk, ruszanie na wzniesieniu, obsługa pojazdu',
                colors: colors,
                minWidth: isDesktop ? 240 : 150,
              ),
              _MetricCard(
                label: 'Ruch miejski',
                value: '${formatDrivingHours(snapshot.cityHours)} h',
                subtitle: 'Skrzyżowania, ronda, parkowanie, trasy miejskie',
                colors: colors,
                minWidth: isDesktop ? 240 : 150,
              ),
              _MetricCard(
                label: 'Poza obszarem zabudowanym / drogi szybkiego ruchu',
                value: '${formatDrivingHours(snapshot.extraUrbanHours)} h',
                subtitle: 'Min. 4h jazdy poza miastem (drogi o podwyższonej prędkości)',
                colors: colors,
                minWidth: isDesktop ? 280 : 160,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Liczba wpisów w dzienniku: ${snapshot.practicalLessonsCount} • Dodatkowe jazdy doszkalające: ${formatDrivingHours(snapshot.practicalExtraHours)} h',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('osk_training_card_open_lessons_button'),
                onPressed: () => context.push('/driving-lessons'),
                icon: const Icon(Icons.directions_car_outlined, size: 18),
                label: const Text('Dziennik Jazd'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const OskPracticalSkillsChecklistCard(
            initiallyExpanded: false,
          ),
        ],
      ),
    );
  }

  Widget _buildPartFourInternalExamSection(
    AppColorExtension colors,
    _TrainingCardSnapshot snapshot,
    bool isDesktop,
  ) {
    final OskInternalExamAttemptRecord? attempt = snapshot.internalExamAttempt;
    final String examDateStr =
        attempt != null ? _formatDate(attempt.attemptedAt) : 'Brak podejścia';
    final String theoryScoreStr = attempt != null
        ? '${attempt.score} / ${attempt.maxScore} pkt'
        : '— / 74 pkt';
    final bool theoryPassed = attempt?.passed ?? false;

    return Container(
      key: const Key('osk_training_card_part4_internal_exam'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SectionTitleRow(
            partBadge: 'CZĘŚĆ IV',
            title: 'Egzamin Wewnętrzny (Teoretyczny i Praktyczny)',
            trailingText: examDateStr,
            colors: colors,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _MetricCard(
                label: 'Część teoretyczna (wynik punktowy)',
                value: theoryScoreStr,
                subtitle: theoryPassed
                    ? 'ZALICZONO (próg 68 / 74 pkt) • Data: $examDateStr'
                    : 'Wymagane min. 68 / 74 pkt • Data: $examDateStr',
                colors: colors,
                minWidth: isDesktop ? 320 : 200,
              ),
              _MetricCard(
                label: 'Część praktyczna (status)',
                value: snapshot.practicalInternalExamPassed
                    ? 'ZALICZONO'
                    : 'W TRAKCIE',
                subtitle: snapshot.practicalInternalExamPassed
                    ? 'Spełniono wymiar godzin praktycznych i zaliczono teorię'
                    : 'Wymagane ukończenie ${formatDrivingHours(snapshot.practicalTargetHours)}h jazd i zdanie części teoretycznej',
                colors: colors,
                minWidth: isDesktop ? 320 : 200,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.end,
              children: <Widget>[
                OutlinedButton.icon(
                  key: const Key('osk_training_card_footer_export_a4_button'),
                  onPressed: _isExporting ? null : () => _exportA4Html(snapshot),
                  icon: const Icon(Icons.code_outlined, size: 18),
                  label: const Text('Eksportuj HTML A4'),
                ),
                OutlinedButton.icon(
                  key: const Key('osk_training_card_share_pdf_button'),
                  onPressed: _isExporting ? null : () => _sharePdfA4(snapshot),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Udostępnij PDF A4'),
                ),
                FilledButton.icon(
                  key: const Key('osk_training_card_footer_print_pdf_button'),
                  onPressed: _isExporting ? null : () => _exportPdfA4(snapshot),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Drukuj / Zapisz PDF A4'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableHeaderCell(String text, AppColorExtension colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Text(
        text,
        style: AppTypography.labelMedium.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _tableDataCell(
    String text,
    AppColorExtension colors, {
    TextAlign align = TextAlign.left,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Text(
        text,
        textAlign: align,
        style: AppTypography.bodySmall.copyWith(
          color: colors.textPrimary,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final DateTime local = date.toLocal();
    final String d = local.day.toString().padLeft(2, '0');
    final String m = local.month.toString().padLeft(2, '0');
    return '$d.$m.${local.year}';
  }

  String _formatDuration(int totalSeconds) {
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

  String _generatePlainText(_TrainingCardSnapshot s) {
    final StringBuffer sb = StringBuffer()
      ..writeln('ELEKTRONICZNA KARTA PRZEPROWADZONYCH ZAJĘĆ OSK')
      ..writeln('Kursant: ${s.studentFullName} | PKK: ${s.pkkNumber}')
      ..writeln(
        'Kategoria: ${s.categoryCode} | OSK: ${s.oskSchoolName} | Start: ${s.startedAt != null ? _formatDate(s.startedAt!) : "—"}',
      )
      ..writeln('\nCZĘŚĆ I — ZAJĘCIA TEORETYCZNE (${s.completedTheoryHours}/${s.totalTheoryHours}h):');
    for (final _ModuleRowData row in s.moduleRows) {
      sb.writeln(
        '${row.moduleNumber.toString().padLeft(2, '0')}. ${row.title} | ${row.legalHours}h | ${_formatDuration(row.activeStudySeconds)} | ${row.quizScorePercent ?? 0}% | ${row.isPassed ? "ZALICZONO" : "W TRAKCIE"}',
      );
    }
    sb
      ..writeln('\nCZĘŚĆ II — PIERWSZA POMOC (4h):')
      ..writeln(
        'Teoria: ${s.firstAidTheoryPassed ? "ZALICZONO" : "W TRAKCIE"} | Ćwiczenia RKO 30:2: ${s.firstAidPracticalRkoPassed ? "ZALICZONO" : "W TRAKCIE"}',
      )
      ..writeln('\nCZĘŚĆ III — ZAJĘCIA PRAKTYCZNE (${formatDrivingHours(s.practicalCourseHours)} / ${formatDrivingHours(s.practicalTargetHours)} h):')
      ..writeln(
        'Plac manewrowy: ${formatDrivingHours(s.yardHours)}h | Ruch miejski: ${formatDrivingHours(s.cityHours)}h | Poza obszarem zabudowanym: ${formatDrivingHours(s.extraUrbanHours)}h',
      )
      ..writeln('\nCZĘŚĆ IV — EGZAMIN WEWNĘTRZNY:')
      ..writeln(
        'Teoretyczny: ${s.internalExamAttempt != null ? "${s.internalExamAttempt!.score} / ${s.internalExamAttempt!.maxScore} pkt" : "Brak"} | Praktyczny: ${s.practicalInternalExamPassed ? "ZALICZONO" : "W TRAKCIE"}',
      );
    return sb.toString();
  }

  String _generatePrintableHtml(_TrainingCardSnapshot s) {
    String esc(String input) => const HtmlEscape().convert(input);
    final StringBuffer rowsHtml = StringBuffer();
    for (final _ModuleRowData r in s.moduleRows) {
      rowsHtml.writeln('''
<tr>
  <td style="text-align:center;">${r.moduleNumber.toString().padLeft(2, '0')}</td>
  <td>${esc(r.title)}</td>
  <td style="text-align:center;">${r.completionDate != null ? _formatDate(r.completionDate!) : '—'}</td>
  <td style="text-align:center;">${r.legalHours}h</td>
  <td style="text-align:center;">${esc(_formatDuration(r.activeStudySeconds))}</td>
  <td style="text-align:center;">${r.quizScorePercent != null ? '${r.quizScorePercent}%' : '—'}</td>
  <td style="text-align:center;font-weight:700;">${r.isPassed ? 'ZALICZONO' : 'W TRAKCIE'}</td>
</tr>''');
    }

    final OskInternalExamAttemptRecord? exam = s.internalExamAttempt;
    final String examDate =
        exam != null ? _formatDate(exam.attemptedAt) : '—';
    final String examScore =
        exam != null ? '${exam.score} / ${exam.maxScore} pkt' : 'Brak podejścia';

    return '''<!DOCTYPE html>
<html lang="pl">
<head>
<meta charset="UTF-8" />
<title>Karta Przeprowadzonych Zajęć OSK – ${esc(s.studentFullName)}</title>
<style>
  @page { size: A4; margin: 14mm; }
  body { font-family: Arial, Helvetica, sans-serif; color: #0f172a; font-size: 11px; line-height: 1.4; }
  h1 { font-size: 16px; margin: 0 0 4px 0; text-transform: uppercase; }
  h2 { font-size: 12px; margin: 14px 0 6px 0; background: #f1f5f9; padding: 5px 8px; border-left: 4px solid #2563eb; }
  table { width: 100%; border-collapse: collapse; margin-top: 6px; }
  th, td { border: 1px solid #cbd5e1; padding: 4px 6px; }
  th { background: #f8fafc; font-weight: 700; text-align: left; }
  .grid { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin: 8px 0; }
  .box { border: 1px solid #cbd5e1; padding: 8px; border-radius: 4px; }
  .signs { display: flex; justify-content: space-between; margin-top: 28px; }
  .sign-box { width: 44%; border-top: 1px dashed #64748b; padding-top: 4px; text-align: center; font-size: 10px; color: #475569; }
</style>
</head>
<body>
  <h1>Karta Przeprowadzonych Zajęć Teoretycznych i Praktycznych</h1>
  <div>Ośrodek Szkolenia Kierowców: <strong>${esc(s.oskSchoolName)}</strong></div>
  <div class="grid">
    <div class="box"><strong>Osoba szkolona:</strong> ${esc(s.studentFullName)}<br/><strong>Numer PKK:</strong> ${esc(s.pkkNumber)}</div>
    <div class="box"><strong>Kategoria:</strong> ${esc(s.categoryCode)}<br/><strong>Data rozpoczęcia:</strong> ${s.startedAt != null ? _formatDate(s.startedAt!) : '—'}</div>
  </div>

  <h2>Część I: Zajęcia Teoretyczne (30 godzin lekcyjnych po 45 min)</h2>
  <table>
    <thead>
      <tr>
        <th>Nr</th><th>Moduł tematyczny</th><th>Data zalicz.</th><th>Godz.</th><th>Czas w systemie</th><th>Test</th><th>Status</th>
      </tr>
    </thead>
    <tbody>$rowsHtml</tbody>
  </table>

  <h2>Część II: Nauka Udzielania Pierwszej Pomocy (4 godziny lekcyjne)</h2>
  <div class="box">
    Moduł teoretyczny pierwszej pomocy (2h): <strong>${s.firstAidTheoryPassed ? 'ZALICZONO' : 'W TRAKCIE'}</strong> &nbsp;|&nbsp;
    Ćwiczenia praktyczne RKO 30:2 (2h): <strong>${s.firstAidPracticalRkoPassed ? 'ZALICZONO' : 'W TRAKCIE'}</strong>
  </div>

  <h2>Część III: Zajęcia Praktyczne (30 godzin zegarowych jazd)</h2>
  <div class="box">
    Wyjeżdżono z instruktorem: <strong>${formatDrivingHours(s.practicalCourseHours)} / ${formatDrivingHours(s.practicalTargetHours)} h</strong><br/>
    Plac manewrowy: <strong>${formatDrivingHours(s.yardHours)} h</strong> &nbsp;|&nbsp;
    Ruch miejski: <strong>${formatDrivingHours(s.cityHours)} h</strong> &nbsp;|&nbsp;
    Poza obszarem zabudowanym / drogi o podwyższonej prędkości: <strong>${formatDrivingHours(s.extraUrbanHours)} h</strong>
  </div>

  <h2>Część IV: Egzamin Wewnętrzny (Teoretyczny i Praktyczny)</h2>
  <div class="box">
    Data egzaminu teoretycznego: <strong>$examDate</strong> &nbsp;|&nbsp;
    Wynik części teoretycznej: <strong>$examScore</strong> &nbsp;|&nbsp;
    Status części praktycznej: <strong>${s.practicalInternalExamPassed ? 'ZALICZONO' : 'W TRAKCIE'}</strong>
  </div>

  <div class="signs">
    <div class="sign-box">Czytelny podpis osoby szkolonej</div>
    <div class="sign-box">Podpis i pieczęć instruktora / kierownika OSK</div>
  </div>
</body>
</html>''';
  }
}

class _HeaderField extends StatelessWidget {
  final String label;
  final String value;
  final AppColorExtension colors;
  final double minWidth;

  const _HeaderField({
    required this.label,
    required this.value,
    required this.colors,
    required this.minWidth,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth),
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
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitleRow extends StatelessWidget {
  final String partBadge;
  final String title;
  final String trailingText;
  final AppColorExtension colors;

  const _SectionTitleRow({
    required this.partBadge,
    required this.title,
    required this.trailingText,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                partBadge,
                style: AppTypography.labelSmall.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                title,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Text(
          trailingText,
          style: AppTypography.labelMedium.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final bool isSuccess;
  final AppColorExtension colors;

  const _StatusPill({
    required this.label,
    required this.isSuccess,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final Color fg = isSuccess ? colors.success : colors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CheckInfoTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isPassed;
  final String passedLabel;
  final String pendingLabel;
  final AppColorExtension colors;

  const _CheckInfoTile({
    required this.title,
    required this.subtitle,
    required this.isPassed,
    required this.passedLabel,
    required this.pendingLabel,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 260, maxWidth: 500),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isPassed ? Icons.check_circle_rounded : Icons.schedule_rounded,
            color: isPassed ? colors.success : colors.warning,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                _StatusPill(
                  label: isPassed ? passedLabel : pendingLabel,
                  isSuccess: isPassed,
                  colors: colors,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final AppColorExtension colors;
  final double minWidth;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.colors,
    required this.minWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: minWidth, maxWidth: 360),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleRowData {
  final int moduleNumber;
  final String title;
  final int legalHours;
  final int activeStudySeconds;
  final int? quizScorePercent;
  final bool isPassed;
  final DateTime? completionDate;

  const _ModuleRowData({
    required this.moduleNumber,
    required this.title,
    required this.legalHours,
    required this.activeStudySeconds,
    required this.quizScorePercent,
    required this.isPassed,
    required this.completionDate,
  });
}

class _TrainingCardSnapshot {
  final String studentFullName;
  final String pkkNumber;
  final String categoryCode;
  final String oskSchoolName;
  final String oskAccessCode;
  final DateTime? startedAt;
  final List<_ModuleRowData> moduleRows;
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
  final OskInternalExamAttemptRecord? internalExamAttempt;
  final bool practicalInternalExamPassed;

  const _TrainingCardSnapshot({
    required this.studentFullName,
    required this.pkkNumber,
    required this.categoryCode,
    required this.oskSchoolName,
    required this.oskAccessCode,
    required this.startedAt,
    required this.moduleRows,
    required this.completedTheoryHours,
    required this.totalTheoryHours,
    required this.totalActiveStudySeconds,
    required this.firstAidTheoryPassed,
    required this.firstAidPracticalRkoPassed,
    required this.firstAidQuizScore,
    required this.practicalCourseHours,
    required this.practicalExtraHours,
    required this.practicalTargetHours,
    required this.yardHours,
    required this.cityHours,
    required this.extraUrbanHours,
    required this.practicalLessonsCount,
    required this.internalExamAttempt,
    required this.practicalInternalExamPassed,
  });
}
