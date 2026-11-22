import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_exam_protocol_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_training_card_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_assigned_homework_card.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:nauka_jazdy/features/practical/widgets/osk_practical_skills_checklist_card.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/profile/services/word_pass_probability_calculator.dart';
import 'package:nauka_jazdy/features/profile/widgets/word_pass_probability_gauge_card.dart';

/// Pojedynczy rekord słabego działu wyliczony w Raporcie AI przed jazdą w mieście.
@immutable
class OskStudentUrbanRiskArea {
  final String topicTitle;
  final int accuracyPercent;
  final String riskNote;

  const OskStudentUrbanRiskArea({
    required this.topicTitle,
    required this.accuracyPercent,
    required this.riskNote,
  });
}

/// Raport AI dla instruktora jazdy praktycznej przed pierwszą jazdą w mieście.
@immutable
class OskStudentAiUrbanReport {
  final List<OskStudentUrbanRiskArea> weakAreas;
  final String recommendationForFirstHours;

  const OskStudentAiUrbanReport({
    required this.weakAreas,
    required this.recommendationForFirstHours,
  });
}

/// Dane pojedynczego modułu e-wykładów dla kursanta w Panelu Instruktora.
@immutable
class OskStudentModuleProgressItem {
  final int moduleNumber;
  final String title;
  final int spentMinutes;
  final int requiredMinutes;
  final int? quizScorePercent;
  final bool isCompleted;
  final bool isInProgress;

  const OskStudentModuleProgressItem({
    required this.moduleNumber,
    required this.title,
    required this.spentMinutes,
    required this.requiredMinutes,
    required this.quizScorePercent,
    required this.isCompleted,
    required this.isInProgress,
  });
}

/// Dane pojedynczego podejścia do egzaminu wewnętrznego OSK.
@immutable
class OskStudentInternalExamHistoryItem {
  final int attemptNumber;
  final DateTime completedAt;
  final int durationSeconds;
  final int score;
  final int maxScore;
  final bool passed;

  const OskStudentInternalExamHistoryItem({
    required this.attemptNumber,
    required this.completedAt,
    required this.durationSeconds,
    required this.score,
    this.maxScore = 74,
    required this.passed,
  });

  String get formattedDuration {
    final int minutes = durationSeconds ~/ 60;
    final int seconds = durationSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')} min '
        '${seconds.toString().padLeft(2, '0')} s';
  }
}

/// Otwiera boczny panel „Rentgen Wiedzy Kursanta dla Instruktora”.
Future<void> showOskAdminStudentDetailDrawer({
  required BuildContext context,
  required OskAdminStudentRecord student,
  required OskAdminSchoolProfile school,
  void Function(OskAdminStudentRecord student, String mode)?
      onUnlockInternalExam,
  void Function(OskAdminStudentRecord student)? onApproveForPracticalDrives,
  void Function(OskAdminStudentRecord student, String taskDescription)?
      onAssignHomework,
  void Function(
    OskAdminStudentRecord student,
    OskStudentInternalExamHistoryItem? attempt,
  )? onOpenProtocolA4,
  void Function(OskAdminStudentRecord student)? onOpenTrainingCardA4,
}) {
  final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
  final Duration duration =
      reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Zamknij panel kursanta',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: duration,
    pageBuilder: (
      BuildContext dialogContext,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: OskAdminStudentDetailDrawer(
            student: student,
            school: school,
            onClose: () => Navigator.of(dialogContext).pop(),
            onUnlockInternalExam: onUnlockInternalExam,
            onApproveForPracticalDrives: onApproveForPracticalDrives,
            onAssignHomework: onAssignHomework,
            onOpenProtocolA4: onOpenProtocolA4,
            onOpenTrainingCardA4: onOpenTrainingCardA4,
          ),
        ),
      );
    },
    transitionBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      if (reduceMotion) {
        return child;
      }
      final Animation<Offset> offsetAnimation = Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      );
      return SlideTransition(position: offsetAnimation, child: child);
    },
  );
}

/// Szczegółowy panel diagnostyczny kursanta („Rentgen Wiedzy Kursanta dla Instruktora”).
class OskAdminStudentDetailDrawer extends StatefulWidget {
  final OskAdminStudentRecord student;
  final OskAdminSchoolProfile school;
  final VoidCallback? onClose;
  final void Function(OskAdminStudentRecord student, String mode)?
      onUnlockInternalExam;
  final void Function(OskAdminStudentRecord student)?
      onApproveForPracticalDrives;
  final void Function(OskAdminStudentRecord student, String taskDescription)?
      onAssignHomework;
  final void Function(
    OskAdminStudentRecord student,
    OskStudentInternalExamHistoryItem? attempt,
  )? onOpenProtocolA4;
  final void Function(OskAdminStudentRecord student)? onOpenTrainingCardA4;

  const OskAdminStudentDetailDrawer({
    super.key,
    required this.student,
    required this.school,
    this.onClose,
    this.onUnlockInternalExam,
    this.onApproveForPracticalDrives,
    this.onAssignHomework,
    this.onOpenProtocolA4,
    this.onOpenTrainingCardA4,
  });

  /// Buduje deterministyczny Raport AI dla instruktora przed jazdą w mieście.
  static OskStudentAiUrbanReport buildAiUrbanReport(
    OskAdminStudentRecord student,
  ) {
    final int baseScore = student.internalExamScore != null
        ? ((student.internalExamScore! / 74) * 100).round()
        : (55 + (student.completedModules * 2)).clamp(48, 88);

    final String primaryWeak = student.weakestTopic.trim().isEmpty
        ? 'Pierwszeństwo na skrzyżowaniach'
        : student.weakestTopic.trim();

    final bool hasMinimalGaps =
        primaryWeak.toLowerCase().contains('brak krytycznych');

    final List<OskStudentUrbanRiskArea> areas = <OskStudentUrbanRiskArea>[
      OskStudentUrbanRiskArea(
        topicTitle: hasMinimalGaps
            ? 'Pierwszeństwo na skrzyżowaniach'
            : primaryWeak,
        accuracyPercent: (baseScore - 18).clamp(38, 86),
        riskNote:
            'Zwróć uwagę na ocenę odległości pojazdów nadjeżdżających z prawej strony i stosowanie zasady ograniczonego zaufania.',
      ),
      OskStudentUrbanRiskArea(
        topicTitle: 'Sygnalizacja świetlna S-2 (warunkowy skręt w prawo)',
        accuracyPercent: (baseScore - 12).clamp(44, 89),
        riskNote:
            'Przypomnij o bezwzględnym zatrzymaniu przed sygnalizatorem i ustąpieniu pieszym oraz rowerzystom przed wjazdem na skrzyżowanie.',
      ),
      OskStudentUrbanRiskArea(
        topicTitle: 'Przejazdy kolejowe i tramwajowe (A-9 / A-10 / A-21)',
        accuracyPercent: (baseScore - 9).clamp(48, 91),
        riskNote:
            'Sprawdź nawyk obserwacji torowiska w obu kierunkach oraz upewnij się, że kursant nie wjeżdża na przejazd bez miejsca do zjazdu.',
      ),
    ];

    final String recommendation = student.isTheoryPassed
        ? 'Kursant ma zaliczoną teorię (${student.internalExamScore ?? 68}/74 pkt). '
            'Na pierwszych 2 godzinach w mieście zacznij od strefy spokojnego ruchu, '
            'a następnie zaplanuj 3 skrzyżowania z sygnalizacją S-2 i jeden przejazd z torowiskiem, '
            'aby utrwalić obserwację lusterek i martwego pola.'
        : 'Kursant jest w trakcie teorii (${student.completedModules}/${student.totalModules} modułów). '
            'Przed wyjazdem w gęsty ruch miejski przećwicz na placu ruszanie, obserwację znaków pionowych '
            'oraz bezpieczne zatrzymanie przed przejściem dla pieszych i sygnalizatorem S-2.';

    return OskStudentAiUrbanReport(
      weakAreas: areas,
      recommendationForFirstHours: recommendation,
    );
  }

  /// Buduje szczegółowy wykaz wszystkich 22 modułów e-wykładów kursanta.
  static List<OskStudentModuleProgressItem> buildModuleBreakdown(
    OskAdminStudentRecord student,
  ) {
    const List<OskModule> catalog = OskCourseCurriculumCatalog.allModules;
    final int completedCount =
        student.completedModules.clamp(0, catalog.length);
    final int totalMinutesSpent = (student.studyHoursCompleted * 60).round();
    final int seed = student.id.codeUnits.fold<int>(0, (int a, int b) => a + b);

    int remainingMinutes = totalMinutesSpent;
    final List<OskStudentModuleProgressItem> items =
        <OskStudentModuleProgressItem>[];

    for (int i = 0; i < catalog.length; i++) {
      final OskModule module = catalog[i];
      final int requiredMinutes =
          module.legalHoursCount * OskCourseCurriculumModel.lessonHourMinutes;
      final bool isDone = i < completedCount;
      final bool isCurrent = !isDone && i == completedCount;

      int spentMinutes = 0;
      if (isDone) {
        final int target = (requiredMinutes + ((seed + i * 3) % 7))
            .clamp(requiredMinutes, requiredMinutes + 15);
        spentMinutes = remainingMinutes >= target
            ? target
            : (remainingMinutes > 0 ? remainingMinutes : requiredMinutes);
        remainingMinutes =
            (remainingMinutes - spentMinutes).clamp(0, totalMinutesSpent);
      } else if (isCurrent && remainingMinutes > 0) {
        spentMinutes = remainingMinutes.clamp(5, requiredMinutes - 5);
        remainingMinutes = 0;
      }

      int? quizScore;
      if (isDone) {
        final int base = student.internalExamScore != null
            ? ((student.internalExamScore! / 74) * 100).round()
            : 84;
        quizScore = (base - 4 + ((seed + i * 7) % 15)).clamp(80, 100);
      } else if (isCurrent && student.lastActivityDaysAgo <= 3) {
        quizScore = 60 + ((seed + i) % 15);
      }

      items.add(
        OskStudentModuleProgressItem(
          moduleNumber: module.moduleNumber,
          title: module.titlePl,
          spentMinutes: spentMinutes,
          requiredMinutes: requiredMinutes,
          quizScorePercent: quizScore,
          isCompleted: isDone,
          isInProgress: isCurrent,
        ),
      );
    }

    return items;
  }

  /// Buduje listę podejść do egzaminu wewnętrznego kursanta.
  static List<OskStudentInternalExamHistoryItem> buildExamHistory(
    OskAdminStudentRecord student,
  ) {
    final int attempts = student.internalExamAttempts;
    final int? latestScore = student.internalExamScore;
    if (attempts <= 0 || latestScore == null) {
      return const <OskStudentInternalExamHistoryItem>[];
    }

    final DateTime anchorDate =
        DateTime(2026, 11, 22, 11, 30).subtract(
      Duration(days: student.lastActivityDaysAgo),
    );
    final List<OskStudentInternalExamHistoryItem> history =
        <OskStudentInternalExamHistoryItem>[];

    for (int i = attempts; i >= 1; i--) {
      final bool isLatest = i == attempts;
      final int score = isLatest
          ? latestScore
          : (latestScore - 6 - ((attempts - i) * 3)).clamp(48, 67);
      final DateTime attemptDate =
          anchorDate.subtract(Duration(days: (attempts - i) * 4));
      final int durationSeconds = 1040 + ((i * 137) % 340);

      history.add(
        OskStudentInternalExamHistoryItem(
          attemptNumber: i,
          completedAt: attemptDate,
          durationSeconds: durationSeconds,
          score: score,
          passed: score >= 68,
        ),
      );
    }

    return history;
  }

  @override
  State<OskAdminStudentDetailDrawer> createState() =>
      _OskAdminStudentDetailDrawerState();
}

class _OskAdminStudentDetailDrawerState
    extends State<OskAdminStudentDetailDrawer> {
  late OskAdminStudentRecord _student;
  String? _localFeedback;

  @override
  void initState() {
    super.initState();
    _student = widget.student;
  }

  @override
  void didUpdateWidget(covariant OskAdminStudentDetailDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.student != widget.student) {
      _student = widget.student;
    }
  }

  String _formatDate(DateTime dt) {
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = dt.month.toString().padLeft(2, '0');
    return '$day.$month.${dt.year}';
  }

  String _formatDateTime(DateTime dt) {
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    return '${_formatDate(dt)} $hh:$mm';
  }

  Future<void> _copyAccessCode() async {
    await Clipboard.setData(ClipboardData(text: _student.effectiveAccessCode));
    if (!mounted) return;
    setState(() {
      _localFeedback =
          'Skopiowano kod aktywacyjny ${_student.effectiveAccessCode} do schowka.';
    });
  }

  Future<void> _handleUnlockInternalExam() async {
    final String? chosenMode = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return AlertDialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: colors.border),
          ),
          title: Text(
            'Odblokuj Egzamin Wewnętrzny',
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          content: Text(
            'Wybierz tryb odblokowania egzaminu wewnętrznego dla ${_student.fullName}:',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Anuluj'),
            ),
            OutlinedButton(
              key: const Key('osk_unlock_mode_ext_button'),
              onPressed: () =>
                  Navigator.of(dialogContext).pop('eksternistyczny'),
              child: const Text('Eksternistyczny'),
            ),
            FilledButton(
              key: const Key('osk_unlock_mode_stationary_button'),
              onPressed: () => Navigator.of(dialogContext).pop('stacjonarny'),
              child: const Text('Stacjonarny (OSK)'),
            ),
          ],
        );
      },
    );

    if (chosenMode == null || !mounted) return;

    setState(() {
      _student = _student.copyWith(
        internalExamUnlocked: true,
        internalExamMode: chosenMode,
      );
      _localFeedback =
          'Odblokowano Egzamin Wewnętrzny (tryb $chosenMode) dla ${_student.fullName}.';
    });
    widget.onUnlockInternalExam?.call(_student, chosenMode);
  }

  void _handleApprovePracticalDrives() {
    setState(() {
      _student = _student.copyWith(
        practicalDrivesApproved: true,
        firstDriveTomorrow: true,
      );
      _localFeedback =
          'Zatwierdzono dopuszczenie do jazd praktycznych dla ${_student.fullName}.';
    });
    widget.onApproveForPracticalDrives?.call(_student);
  }

  Future<void> _handleAssignHomework() async {
    final OskStudentAiUrbanReport report =
        OskAdminStudentDetailDrawer.buildAiUrbanReport(_student);
    final String defaultNote =
        'Powtórka celowana: ${report.weakAreas.first.topicTitle} oraz '
        '${report.weakAreas[1].topicTitle} (min. 20 pytań + symulacja).';

    final OskInstructorAssignment? created = await showOskAssignHomeworkDialog(
      context: context,
      studentId: _student.id,
      studentName: _student.fullName,
      instructorName: _student.assignedInstructor,
      initialNote: defaultNote,
      confirmButtonKey: const Key('osk_student_homework_submit'),
    );

    if (created == null || !mounted) return;

    final String summary = '${created.title} — ${created.instructorNote}';
    setState(() {
      _localFeedback =
          'Zlecono zadanie dla ${_student.fullName}: ${created.title}';
    });
    widget.onAssignHomework?.call(_student, summary);
  }

  void _openExamProtocolScreen([OskStudentInternalExamHistoryItem? attempt]) {
    if (widget.onOpenProtocolA4 != null) {
      widget.onOpenProtocolA4!(_student, attempt);
      return;
    }

    final int score = attempt?.score ?? _student.internalExamScore ?? 70;
    final DateTime completedAt = attempt?.completedAt ?? DateTime(2026, 11, 22);
    final int durationSec = attempt?.durationSeconds ?? 1140;

    final OskInternalExamAttemptRecord syntheticAttempt =
        OskInternalExamAttemptRecord(
      attemptId: 'PROTO-${_student.id}-${attempt?.attemptNumber ?? 1}',
      attemptedAt: completedAt,
      score: score,
      maxScore: 74,
      durationSeconds: durationSec,
      questions: const <OskInternalExamQuestionRecord>[],
    );

    final Set<String> completedSlides = <String>{
      for (final OskModule module
          in OskCourseCurriculumCatalog.allModules.take(
        _student.completedModules.clamp(0, 15),
      ))
        for (final OskLessonSlide slide in module.slides) slide.id,
    };

    final OskStudentCourseProgress syntheticProgress = OskStudentCourseProgress(
      studentFullName: _student.fullName,
      pkkNumber: _student.pkkNumber,
      oskSchoolName: widget.school.schoolName,
      oskAccessCode: _student.effectiveAccessCode,
      completedSlideIds: completedSlides,
      moduleQuizBestScores: <int, int>{
        for (int i = 1; i <= _student.completedModules.clamp(0, 15); i++)
          i: 86,
      },
      activeStudySecondsPerModule: <int, int>{
        for (int i = 1; i <= 15; i++)
          i: i <= _student.completedModules ? 5400 : 0,
      },
      internalExamAttempts: <OskInternalExamAttemptRecord>[syntheticAttempt],
      curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
    );

    final LicenseCategory category = LicenseCategory.values.firstWhere(
      (LicenseCategory c) =>
          c.code.toUpperCase() == _student.category.toUpperCase(),
      orElse: () => LicenseCategory.b,
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OskExamProtocolScreen(
          progress: syntheticProgress,
          attempt: syntheticAttempt,
          category: category,
        ),
      ),
    );
  }

  Future<void> _handleOpenProtocolAndCardA4() async {
    final List<OskStudentInternalExamHistoryItem> history =
        OskAdminStudentDetailDrawer.buildExamHistory(_student);
    final String? selection = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return AlertDialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: colors.border),
          ),
          title: Text(
            'Dokumentacja A4 kursanta',
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          content: Text(
            'Wybierz dokument urzędowy do otwarcia lub eksportu A4 dla ${_student.fullName}:',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
            OutlinedButton(
              key: const Key('osk_doc_choice_training_card'),
              onPressed: () => Navigator.of(dialogContext).pop('card'),
              child: const Text('Karta Zajęć (A4)'),
            ),
            FilledButton(
              key: const Key('osk_doc_choice_protocol'),
              onPressed: () => Navigator.of(dialogContext).pop('protocol'),
              child: const Text('Protokół Egzaminu (A4)'),
            ),
          ],
        );
      },
    );

    if (selection == null || !mounted) return;
    if (selection == 'protocol') {
      _openExamProtocolScreen(history.isNotEmpty ? history.first : null);
    } else {
      if (widget.onOpenTrainingCardA4 != null) {
        widget.onOpenTrainingCardA4!(_student);
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const OskStudentTrainingCardScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double drawerWidth =
        screenWidth >= 760 ? 680.0 : (screenWidth * 0.96).clamp(320.0, 680.0);

    final OskStudentAiUrbanReport aiReport =
        OskAdminStudentDetailDrawer.buildAiUrbanReport(_student);
    final List<OskStudentModuleProgressItem> modules =
        OskAdminStudentDetailDrawer.buildModuleBreakdown(_student);
    final List<OskStudentInternalExamHistoryItem> examHistory =
        OskAdminStudentDetailDrawer.buildExamHistory(_student);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          widget.onClose?.call();
        },
      },
      child: Focus(
        autofocus: true,
        child: Container(
          key: const Key('osk_student_detail_drawer'),
          width: drawerWidth,
          height: double.infinity,
          decoration: BoxDecoration(
            color: colors.background,
            border: Border(left: BorderSide(color: colors.border, width: 1)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 28,
                offset: const Offset(-6, 0),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              children: <Widget>[
                _buildHeader(colors),
                if (_localFeedback != null) _buildFeedbackBanner(colors),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildPkkSummaryCard(colors),
                        const SizedBox(height: 16),
                        WordPassProbabilityGaugeCard(
                          report: const WordPassProbabilityCalculator()
                              .calculateForOskStudent(_student),
                          isInstructorView: true,
                        ),
                        const SizedBox(height: 16),
                        _buildAiUrbanReportCard(colors, aiReport),
                        const SizedBox(height: 16),
                        _buildInstructorActionsCard(colors),
                        const SizedBox(height: 16),
                        OskPracticalSkillsChecklistCard(
                          studentId: _student.id,
                          isInstructorMode: true,
                          initiallyExpanded: false,
                          initialChecklistOverride:
                              OskPracticalLessonsChecklistService
                                  .buildSeedChecklist(
                            completedModules: _student.completedModules,
                            practicalDrivesApproved:
                                _student.effectivePracticalApproved,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildExamHistoryCard(colors, examHistory),
                        const SizedBox(height: 16),
                        _buildModulesCard(colors, modules),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppColorExtension colors) {
    final (Color badgeColor, Color badgeSurface) = switch (_student.status) {
      OskStudentStatus.readyForCar => (
        colors.success,
        colors.successSurface,
      ),
      OskStudentStatus.needsIntervention => (
        colors.error,
        colors.errorSurface,
      ),
      OskStudentStatus.inProgress => (
        colors.primary,
        colors.primary.withValues(alpha: 0.12),
      ),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.biotech_rounded,
              color: colors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Rentgen Wiedzy Kursanta dla Instruktora',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        _student.fullName,
                        style: AppTypography.headlineSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        _student.status.label,
                        style: AppTypography.labelSmall.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Kat. ${_student.category} • ${_student.languageFlagLabel} • ${_student.groupName}',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('osk_student_detail_close_button'),
            tooltip: 'Zamknij panel (Esc)',
            onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.close_rounded, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackBanner(AppColorExtension colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: colors.successSurface,
        border: Border(bottom: BorderSide(color: colors.success)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.check_circle_rounded, size: 18, color: colors.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _localFeedback!,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPkkSummaryCard(AppColorExtension colors) {
    return Container(
      key: const Key('osk_student_detail_pkk_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.badge_outlined, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Text(
                'Podsumowanie Statusu i Danych PKK',
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: <Widget>[
              _InfoTile(
                label: 'Imię i nazwisko',
                value: _student.fullName,
                colors: colors,
              ),
              _InfoTile(
                label: 'Telefon',
                value: _student.phone,
                colors: colors,
              ),
              _InfoTile(
                label: 'Numer PKK',
                value: _student.pkkNumber,
                colors: colors,
                monospace: true,
              ),
              _InfoTile(
                label: 'Instruktor prowadzący',
                value: _student.assignedInstructor,
                colors: colors,
              ),
              _InfoTile(
                label: 'Kod aktywacyjny',
                value: _student.effectiveAccessCode,
                colors: colors,
                monospace: true,
                trailing: InkWell(
                  onTap: _copyAccessCode,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: colors.primary,
                    ),
                  ),
                ),
              ),
              _InfoTile(
                label: 'Ważność pakietu',
                value: _formatDate(_student.packageExpiresAt),
                colors: colors,
              ),
              _InfoTile(
                label: 'Czas nauki / Moduły',
                value:
                    '${_student.formattedStudyDuration} • ${_student.completedModules}/${_student.totalModules}',
                colors: colors,
              ),
              _InfoTile(
                label: 'Dopuszczenie do jazd',
                value: _student.effectivePracticalApproved
                    ? 'Zatwierdzone'
                    : (_student.internalExamUnlocked
                        ? 'Egzamin odblokowany (${_student.internalExamMode ?? 'stacjonarny'})'
                        : 'Oczekuje na teorię'),
                colors: colors,
              ),
            ],
          ),
          if (_student.wordStressResistantBadge ||
              GamificationService.instance.isWordStressResistantUnlocked) ...[
            const SizedBox(height: 14),
            Container(
              key: const Key('osk_student_word_stress_badge'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.shield_rounded,
                    size: 20,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '🛡️ Odporny na Stres WORD (Zdany Najtrudniejszy Zestaw)',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAiUrbanReportCard(
    AppColorExtension colors,
    OskStudentAiUrbanReport report,
  ) {
    return Container(
      key: const Key('osk_student_detail_ai_report_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.auto_awesome_rounded, size: 20, color: colors.warning),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Raport AI: Na co uważać z tym kursantem w ruchu miejskim',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...report.weakAreas.map(
            (OskStudentUrbanRiskArea area) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          area.topicTitle,
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.errorSurface,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${area.accuracyPercent}% trafności',
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    area.riskNote,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.directions_car_filled_rounded,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Rekomendacja na pierwsze godziny: ${report.recommendationForFirstHours}',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructorActionsCard(AppColorExtension colors) {
    return Container(
      key: const Key('osk_student_detail_actions_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Akcje Instruktora OSK',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('osk_student_action_unlock_exam'),
              onPressed: _handleUnlockInternalExam,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.lock_open_rounded, size: 18),
              label: Text(
                _student.internalExamUnlocked
                    ? '🔓 Egzamin Wewnętrzny odblokowany (${_student.internalExamMode ?? 'stacjonarny'})'
                    : '🔓 Odblokuj Egzamin Wewnętrzny (tryb stacjonarny / eksternistyczny)',
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('osk_student_action_approve_drives'),
              onPressed: _student.effectivePracticalApproved
                  ? null
                  : _handleApprovePracticalDrives,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                backgroundColor: colors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(
                _student.effectivePracticalApproved
                    ? '✅ Dopuszczenie do jazd praktycznych zatwierdzone'
                    : '✅ Zatwierdź dopuszczenie do jazd praktycznych',
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('osk_student_action_assign_homework'),
              onPressed: _handleAssignHomework,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.menu_book_rounded, size: 18),
              label: const Text(
                '📚 Zleć zadanie przed kolejną jazdą',
              ),
            ),
          ),
          ListenableBuilder(
            listenable: OskInstructorAssignmentsService.instance,
            builder: (BuildContext context, Widget? _) {
              final OskInstructorAssignment? latest =
                  OskInstructorAssignmentsService.instance
                      .getLatestAssignmentForStudent(_student.id);
              if (latest == null) return const SizedBox.shrink();
              final AppColorExtension colors = context.appColors;
              final Color statusColor =
                  latest.isCompleted ? colors.success : colors.primary;
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  key: Key('osk_drawer_assignment_status_${_student.id}'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    'Ostatnie zadanie: ${latest.title} — ${latest.adminStatusLabel}',
                    style: AppTypography.bodySmall.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              key: const Key('osk_student_action_open_protocol_a4'),
              onPressed: _handleOpenProtocolAndCardA4,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text(
                '📄 Pobierz Protokół Egzaminu Wewnętrznego i Kartę Zajęć (A4)',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamHistoryCard(
    AppColorExtension colors,
    List<OskStudentInternalExamHistoryItem> history,
  ) {
    return Container(
      key: const Key('osk_student_detail_exam_history'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.assignment_turned_in_outlined,
                  size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Historia Egzaminów Wewnętrznych (${history.length})',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (history.isEmpty)
            Text(
              'Kursant nie przystąpił jeszcze do Egzaminu Wewnętrznego OSK.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            ...history.map((OskStudentInternalExamHistoryItem item) {
              final Color statusColor =
                  item.passed ? colors.success : colors.error;
              final Color statusSurface =
                  item.passed ? colors.successSurface : colors.errorSurface;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Podejście #${item.attemptNumber} • ${_formatDateTime(item.completedAt)}',
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Czas trwania: ${item.formattedDuration}',
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusSurface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${item.score}/${item.maxScore} pkt',
                        style: AppTypography.labelMedium.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      key: Key(
                        'osk_student_exam_protocol_btn_${item.attemptNumber}',
                      ),
                      onPressed: () => _openExamProtocolScreen(item),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                      label: const Text('Protokół A4'),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildModulesCard(
    AppColorExtension colors,
    List<OskStudentModuleProgressItem> modules,
  ) {
    return Container(
      key: const Key('osk_student_detail_modules_list'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.play_lesson_outlined, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Szczegółowy Wykaz 15 Modułów E-Wykładów',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...modules.map((OskStudentModuleProgressItem m) {
            final Color badgeColor = m.isCompleted
                ? colors.success
                : (m.isInProgress ? colors.warning : colors.textSecondary);
            final Color badgeSurface = m.isCompleted
                ? colors.successSurface
                : (m.isInProgress
                    ? colors.warningSurface
                    : colors.surfaceElevated);
            final String statusLabel = m.isCompleted
                ? 'ZALICZONY'
                : (m.isInProgress ? 'W TRAKCIE' : 'OCZEKUJE');

            return Container(
              key: Key('osk_student_module_row_${m.moduleNumber}'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeSurface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      m.moduleNumber.toString().padLeft(2, '0'),
                      style: AppTypography.labelMedium.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          m.title,
                          style: AppTypography.bodyMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Czas: ${m.spentMinutes} min / ${m.requiredMinutes} min',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        m.quizScorePercent != null
                            ? '${m.quizScorePercent}%'
                            : '—',
                        style: AppTypography.titleSmall.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        statusLabel,
                        style: AppTypography.labelSmall.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final AppColorExtension colors;
  final bool monospace;
  final Widget? trailing;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.colors,
    this.monospace = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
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
          Row(
            children: <Widget>[
              Flexible(
                child: Text(
                  value,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: monospace
                        ? const <FontFeature>[FontFeature.tabularFigures()]
                        : null,
                  ),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 4),
                trailing!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}
