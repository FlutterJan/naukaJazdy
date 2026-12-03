import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_ai_mistake_clinic_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_car_pass_qr_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_internal_exam_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_module_checkpoint_quiz_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_pkk_formalities_guide_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_booking_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_training_card_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_assigned_homework_card.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_announcement_banner.dart';

/// Główny ekran ścieżki szkoleniowej „Twój Kurs OSK – Przepustka do Auta”.
///
/// Prezentuje status dopuszczenia kursanta do jazd praktycznych oraz 4-etapowy
/// lejek szkoleniowy:
/// 1. 15 Modułów E-Wykładów (30 godzin lekcyjnych),
/// 2. Obowiązkowy Trening „Top 100 Pułapek Egzaminacyjnych WORD”,
/// 3. Wyczyszczenie Błędów w Centrum Powtórek,
/// 4. Oficjalny Egzamin Wewnętrzny Teoretyczny OSK (min. 68/74 pkt).
class OskCourseRoadmapScreen extends ConsumerStatefulWidget {
  final OskCourseRepository? repository;
  final ProgressRepository? progressRepository;
  final QuestionRepository? questionRepository;
  final OskCourseCurriculumModel? curriculum;
  final int? topTrapsMasteredOverride;
  final int? unresolvedMistakesOverride;
  final ValueChanged<OskModule>? onOpenModule;
  final VoidCallback? onOpenTraps;
  final VoidCallback? onOpenReviewMistakes;
  final VoidCallback? onStartInternalExam;
  final bool embedded;

  const OskCourseRoadmapScreen({
    super.key,
    this.repository,
    this.progressRepository,
    this.questionRepository,
    this.curriculum,
    this.topTrapsMasteredOverride,
    this.unresolvedMistakesOverride,
    this.onOpenModule,
    this.onOpenTraps,
    this.onOpenReviewMistakes,
    this.onStartInternalExam,
    this.embedded = false,
  });

  @override
  ConsumerState<OskCourseRoadmapScreen> createState() =>
      _OskCourseRoadmapScreenState();
}

class _OskCourseRoadmapScreenState
    extends ConsumerState<OskCourseRoadmapScreen> {
  late final OskCourseRepository _repository;
  late final ProgressRepository _progressRepository;
  late final QuestionRepository _questionRepository;
  late final OskCourseCurriculumModel _curriculum;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? OskCourseRepository.instance;
    _progressRepository =
        widget.progressRepository ?? ProgressRepository.instance;
    _questionRepository =
        widget.questionRepository ?? QuestionRepository.instance;
    _curriculum =
        widget.curriculum ?? OskCourseCurriculumCatalog.fullCategoryBCurriculum;
    _repository.setCurriculum(_curriculum);
  }

  ({int topTrapsMastered, int unresolvedMistakes}) _computePracticeMetrics(
    String licenseCode,
  ) {
    int trapsMastered = widget.topTrapsMasteredOverride ?? 0;
    int wrongCount = widget.unresolvedMistakesOverride ?? 0;

    if ((widget.topTrapsMasteredOverride == null ||
            widget.unresolvedMistakesOverride == null) &&
        _questionRepository.isInitialized &&
        _progressRepository.isInitialized) {
      final List<QuestionModel> allQuestions =
          _questionRepository.getAllQuestionsForLicense(licenseCode);
      final Map<int, QuestionProgress> progressMap =
          _progressRepository.getProgressMapForLicense(licenseCode);

      if (widget.topTrapsMasteredOverride == null) {
        trapsMastered = countMasteredTop100Traps(
          licenseQuestions: allQuestions,
          progressMap: progressMap,
        );
      }

      if (widget.unresolvedMistakesOverride == null) {
        int wrong = 0;
        for (final QuestionModel q in allQuestions) {
          if (progressMap[q.id]?.status == QuestionStatus.wrong) {
            wrong++;
          }
        }
        wrongCount = wrong;
      }
    }

    return (
      topTrapsMastered: trapsMastered,
      unresolvedMistakes: wrongCount,
    );
  }

  String _formatStudyTime(int totalSeconds) {
    final int safeSeconds = totalSeconds < 0 ? 0 : totalSeconds;
    final int totalMinutes = safeSeconds ~/ 60;
    final int hours = totalMinutes ~/ 60;
    final int minutes = totalMinutes % 60;
    final String paddedMin = minutes.toString().padLeft(2, '0');
    return '$hours h $paddedMin min / ${OskCourseCurriculumModel.requiredTotalLegalHours} h lekcyjnych';
  }

  Future<void> _openEditProfileDialog(
    OskStudentCourseProgress progress,
  ) async {
    HapticService.lightImpact();
    final _StudentProfileFormResult? result =
        await showDialog<_StudentProfileFormResult>(
      context: context,
      builder: (BuildContext dialogContext) => _EditStudentProfileDialog(
        initialFullName: progress.studentFullName,
        initialPkkNumber: progress.pkkNumber,
        initialSchoolName: progress.oskSchoolName,
        initialAccessCode: progress.oskAccessCode,
      ),
    );
    if (result == null || !mounted) return;
    await _repository.updateStudentProfile(
      studentFullName: result.fullName,
      pkkNumber: result.pkkNumber,
      oskSchoolName: result.schoolName,
      oskAccessCode: result.accessCode,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Zapisano dane kursanta i szkoły jazdy OSK.'),
      ),
    );
  }

  void _openTrainingCard() {
    HapticService.lightImpact();
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/osk/training-card');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OskStudentTrainingCardScreen(
            oskRepository: _repository,
            curriculum: _curriculum,
          ),
        ),
      );
    }
  }

  void _openCarPass() {
    HapticService.lightImpact();
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/osk/car-pass');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const OskCarPassQrScreen(),
        ),
      );
    }
  }

  void _openBooking() {
    HapticService.lightImpact();
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/osk/booking');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OskStudentBookingScreen(
            courseRepository: _repository,
          ),
        ),
      );
    }
  }

  void _openPkkGuide() {
    HapticService.lightImpact();
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/osk/pkk-guide');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const OskPkkFormalitiesGuideScreen(),
        ),
      );
    }
  }

  Future<void> _openProtocolDialog(OskStudentCourseProgress progress) async {
    HapticService.lightImpact();
    final OskInternalExamAttemptRecord? bestPassed = progress
        .internalExamAttempts
        .where((OskInternalExamAttemptRecord a) => a.passed)
        .fold<OskInternalExamAttemptRecord?>(
          null,
          (OskInternalExamAttemptRecord? best, OskInternalExamAttemptRecord cur) {
            if (best == null || cur.score > best.score) return cur;
            return best;
          },
        );

    final String studentName = progress.studentFullName.trim().isNotEmpty
        ? progress.studentFullName.trim()
        : 'Kursant';
    final String schoolName = progress.oskSchoolName.trim().isNotEmpty
        ? progress.oskSchoolName.trim()
        : 'Ośrodek Szkolenia Kierowców';
    final String pkk = progress.pkkNumber.trim().isNotEmpty
        ? progress.pkkNumber.trim()
        : 'Brak numeru PKK';
    final String code = progress.oskAccessCode.trim().isNotEmpty
        ? progress.oskAccessCode.trim()
        : 'Brak kodu OSK';
    final String examScoreText = bestPassed != null
        ? '${bestPassed.score}/${bestPassed.maxScore} pkt (ZDANY)'
        : '${progress.bestInternalExamScore}/74 pkt';
    final String examDateText = bestPassed != null
        ? _formatDateTime(bestPassed.attemptedAt)
        : _formatDateTime(DateTime.now());

    final int modulesCount = _curriculum.modules.length;
    final String plainProtocol = '''
PROTOKÓŁ EGZAMINU WEWNĘTRZNEGO TEORETYCZNEGO OSK
================================================
Kursant: $studentName
Numer PKK: $pkk
Szkoła Jazdy (OSK): $schoolName ($code)
Łączny czas e-wykładów: ${_formatStudyTime(progress.totalActiveStudySeconds)}
Moduły teoretyczne: $modulesCount/$modulesCount zaliczonych (min. 80%)
Wynik egzaminu wewnętrznego: $examScoreText
Data zaliczenia: $examDateText
Status: DOPUSZCZONY DO JAZD PRAKTYCZNYCH W AUCIE
''';

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return AlertDialog(
          key: const Key('osk_protocol_preview_dialog'),
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.border),
          ),
          title: Row(
            children: [
              Icon(Icons.verified_rounded, color: colors.success),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Protokół Egzaminu Wewnętrznego OSK'),
              ),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: SelectableText(
                  plainProtocol,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontFamily: 'monospace',
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
            FilledButton.icon(
              key: const Key('osk_copy_protocol_button'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: plainProtocol));
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Skopiowano protokół egzaminu wewnętrznego do schowka.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Kopiuj dla instruktora'),
            ),
          ],
        );
      },
    );
  }

  void _handleOpenModule(
    OskModule module,
    OskStudentCourseProgress progress,
  ) {
    final bool unlocked = progress.isModuleUnlocked(
      module.moduleNumber,
      curriculum: _curriculum,
    );
    if (!unlocked) {
      HapticService.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Moduł ${module.moduleNumber} jest zablokowany. Ukończ slajdy i zalicz quiz Modułu ${module.moduleNumber - 1} na min. 80%.',
          ),
        ),
      );
      return;
    }

    HapticService.lightImpact();
    if (widget.onOpenModule != null) {
      widget.onOpenModule!(module);
      return;
    }

    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (BuildContext navContext) => OskLecturePlayerScreen(
          module: module,
          repository: _repository,
          onStartModuleQuiz: () => _openModuleQuiz(module),
        ),
      ),
    );
  }

  void _openModuleQuiz(OskModule module) {
    final OskModule? nextModule =
        _curriculum.moduleByNumber(module.moduleNumber + 1);
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (BuildContext navContext) => OskModuleCheckpointQuizScreen(
          module: module,
          nextModule: nextModule,
          oskCourseRepository: _repository,
          questionRepository: _questionRepository,
          progressRepository: _progressRepository,
          onOpenNextModule: (OskModule next) {
            Navigator.of(navContext).pop();
            _handleOpenModule(next, _repository.progress);
          },
          onBackToLectureSlides: () => Navigator.of(navContext).pop(),
        ),
      ),
    );
  }

  void _handleOpenTraps() {
    HapticService.lightImpact();
    if (widget.onOpenTraps != null) {
      widget.onOpenTraps!();
      return;
    }
    context.push('/learn/traps');
  }

  void _handleOpenReviewMistakes() {
    HapticService.lightImpact();
    if (widget.onOpenReviewMistakes != null) {
      widget.onOpenReviewMistakes!();
      return;
    }
    context.push('/learn/saved?tab=mistakes');
  }

  void _handleOpenMistakeClinic() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/osk/mistake-clinic');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const OskAiMistakeClinicScreen(),
      ),
    );
  }

  void _handleStartInternalExam({required bool prerequisitesMet}) {
    if (!prerequisitesMet) return;
    HapticService.lightImpact();
    if (widget.onStartInternalExam != null) {
      widget.onStartInternalExam!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const OskInternalExamScreen(),
      ),
    );
  }

  void _handleStartTrialExam() {
    HapticService.lightImpact();
    GoRouter.maybeOf(context)?.push('/exam');
  }

  static String _formatDateTime(DateTime date) {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String year = date.year.toString();
    final String hour = date.hour.toString().padLeft(2, '0');
    final String min = date.minute.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$min';
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final settings = ref.watch(appSettingsProvider);
    ref.watch(progressRevisionProvider);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    final ({int topTrapsMastered, int unresolvedMistakes}) metrics =
        _computePracticeMetrics(settings.licenseCategory.code);

    final Widget roadmapBody = ValueListenableBuilder<OskStudentCourseProgress>(
      valueListenable: _repository.progressNotifier,
      builder: (
        BuildContext context,
        OskStudentCourseProgress progress,
        Widget? _,
      ) {
        final bool stage1Done = progress.areAllModulesCompleted;
        final bool stage2Done = metrics.topTrapsMastered >=
            OskStudentCourseProgress.requiredTopTrapsMastered;
        final bool stage3Done = metrics.unresolvedMistakes <=
            OskStudentCourseProgress.maxAllowedUnresolvedMistakes;
        final bool stage4PrerequisitesMet =
            stage1Done && stage2Done && stage3Done;
        final bool isReadyForCar = progress.isReadyForCarPracticalLessons(
          topTrapsMastered: metrics.topTrapsMastered,
          unresolvedMistakesCount: metrics.unresolvedMistakes,
        );

        int passedModulesCount = 0;
        for (final OskModule m in _curriculum.modules) {
          final int score = progress.moduleQuizBestScores[m.moduleNumber] ?? 0;
          if (score >= m.passingQuizScorePercent) {
            passedModulesCount++;
          }
        }

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool isDesktop = constraints.maxWidth >= 1024;
            return SingleChildScrollView(
              key: const Key('osk_roadmap_scroll'),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 28 : 16,
                vertical: 20,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const OskSchoolAnnouncementBanner(
                        margin: EdgeInsets.only(bottom: 12),
                      ),
                      const OskAssignedHomeworkCard(
                        margin: EdgeInsets.only(bottom: 12),
                      ),
                      _RoadmapHeaderCard(
                        progress: progress,
                        formattedStudyTime: _formatStudyTime(
                          progress.totalActiveStudySeconds,
                        ),
                        passedModulesCount: passedModulesCount,
                        totalModulesCount: _curriculum.modules.length,
                        isReadyForCar: isReadyForCar,
                        animDuration: animDuration,
                        onEditProfile: () => _openEditProfileDialog(progress),
                        onDownloadProtocol: () => _openProtocolDialog(progress),
                      ),
                      const SizedBox(height: 18),
                      _StageStepperContainer(
                        stepNumber: 1,
                        isCompleted: stage1Done,
                        isActive: !stage1Done,
                        showConnector: true,
                        child: _Stage1ModulesCard(
                          modules: _curriculum.modules,
                          progress: progress,
                          curriculum: _curriculum,
                          passedModulesCount: passedModulesCount,
                          animDuration: animDuration,
                          onModuleTap: (OskModule m) =>
                              _handleOpenModule(m, progress),
                          onModuleQuizTap: _openModuleQuiz,
                        ),
                      ),
                      _StageStepperContainer(
                        stepNumber: 2,
                        isCompleted: stage2Done,
                        isActive: stage1Done && !stage2Done,
                        showConnector: true,
                        child: _Stage2TopTrapsCard(
                          masteredCount: metrics.topTrapsMastered,
                          requiredCount: OskStudentCourseProgress
                              .requiredTopTrapsMastered,
                          animDuration: animDuration,
                          onOpenTraps: _handleOpenTraps,
                        ),
                      ),
                      _StageStepperContainer(
                        stepNumber: 3,
                        isCompleted: stage3Done,
                        isActive: stage1Done && stage2Done && !stage3Done,
                        showConnector: true,
                        child: _Stage3MistakesCard(
                          unresolvedMistakes: metrics.unresolvedMistakes,
                          onClearMistakes: _handleOpenReviewMistakes,
                          onOpenMistakeClinic: _handleOpenMistakeClinic,
                        ),
                      ),
                      _StageStepperContainer(
                        stepNumber: 4,
                        isCompleted: progress.hasPassedInternalExam,
                        isActive: stage4PrerequisitesMet &&
                            !progress.hasPassedInternalExam,
                        showConnector: false,
                        child: _Stage4InternalExamCard(
                          prerequisitesMet: stage4PrerequisitesMet,
                          totalModulesCount: _curriculum.modules.length,
                          attempts: progress.internalExamAttempts,
                          hasPassed: progress.hasPassedInternalExam,
                          onStartExam: () => _handleStartInternalExam(
                            prerequisitesMet: stage4PrerequisitesMet,
                          ),
                          onStartTrialExam: _handleStartTrialExam,
                          formatDateTime: _formatDateTime,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _OskCourseToolsSection(
                        animDuration: animDuration,
                        onOpenCarPass: _openCarPass,
                        onOpenTrainingCard: _openTrainingCard,
                        onOpenBooking: _openBooking,
                        onOpenPkkGuide: _openPkkGuide,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (widget.embedded) {
      return ColoredBox(
        key: const Key('osk_course_roadmap_screen'),
        color: colors.background,
        child: roadmapBody,
      );
    }

    return Scaffold(
      key: const Key('osk_course_roadmap_screen'),
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Twój Kurs OSK – Przepustka do Auta',
              style: AppTypography.titleLarge.copyWith(
                color: colors.textPrimary,
              ),
            ),
            Text(
              'Kategoria ${settings.licenseCategory.code} • 30 godzin lekcyjnych teorii',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.border),
        ),
      ),
      body: roadmapBody,
    );
  }
}

class _RoadmapHeaderCard extends StatelessWidget {
  final OskStudentCourseProgress progress;
  final String formattedStudyTime;
  final int passedModulesCount;
  final int totalModulesCount;
  final bool isReadyForCar;
  final Duration animDuration;
  final VoidCallback onEditProfile;
  final VoidCallback onDownloadProtocol;

  const _RoadmapHeaderCard({
    required this.progress,
    required this.formattedStudyTime,
    required this.passedModulesCount,
    required this.totalModulesCount,
    required this.isReadyForCar,
    required this.animDuration,
    required this.onEditProfile,
    required this.onDownloadProtocol,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final String studentName = progress.studentFullName.trim().isNotEmpty
        ? progress.studentFullName.trim()
        : 'Kursant (uzupełnij dane)';
    final bool hasOskSchool = progress.oskSchoolName.trim().isNotEmpty ||
        progress.oskAccessCode.trim().isNotEmpty;
    final String schoolLabel = hasOskSchool
        ? <String>[
            if (progress.oskSchoolName.trim().isNotEmpty)
              progress.oskSchoolName.trim(),
            if (progress.oskAccessCode.trim().isNotEmpty)
              'Kod OSK: ${progress.oskAccessCode.trim()}',
          ].join(' • ')
        : 'Brak podpiętej szkoły jazdy OSK';

    final double timeProgress = (progress.totalActiveStudySeconds /
            (OskCourseCurriculumModel.requiredTotalLegalMinutes * 60))
        .clamp(0.0, 1.0);
    final int modulesPercent = totalModulesCount == 0
        ? 0
        : ((passedModulesCount / totalModulesCount) * 100).round().clamp(0, 100);

    final Color statusColor = isReadyForCar ? colors.success : colors.warning;
    final Color statusSurface =
        isReadyForCar ? colors.successSurface : colors.warningSurface;
    final String statusText = isReadyForCar
        ? 'TEORIA ZALICZONA (EGZAMIN WEWNĘTRZNY ZDANY) – MOŻESZ WSIĄŚĆ DO AUTA!'
        : 'W TRAKCIE SZKOLENIA TEORETYCZNEGO • Ukończ 4 etapy poniżej';

    return AnimatedContainer(
      key: const Key('osk_roadmap_header_card'),
      duration: animDuration,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isReadyForCar ? colors.success : colors.border,
          width: isReadyForCar ? 1.5 : 1,
        ),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: statusSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Icon(
                  isReadyForCar
                      ? Icons.directions_car_filled_rounded
                      : Icons.school_rounded,
                  color: statusColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'PRZEPUSTKA DO AUTA',
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textSecondary,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isReadyForCar
                                ? colors.successSurface
                                : colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isReadyForCar
                                  ? colors.success.withValues(alpha: 0.35)
                                  : colors.border,
                            ),
                          ),
                          child: Text(
                            'Moduły: $passedModulesCount z $totalModulesCount ($modulesPercent%)',
                            style: AppTypography.labelSmall.copyWith(
                              color: isReadyForCar
                                  ? colors.success
                                  : colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      studentName,
                      key: const Key('osk_student_name_text'),
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      schoolLabel,
                      key: const Key('osk_school_name_text'),
                      style: AppTypography.bodySmall.copyWith(
                        color: hasOskSchool
                            ? colors.primary
                            : colors.textSecondary,
                        fontWeight:
                            hasOskSchool ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    if (progress.pkkNumber.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'PKK: ${progress.pkkNumber.trim()}',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Czas e-wykładów',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  formattedStudyTime,
                  key: const Key('osk_total_study_time_text'),
                  textAlign: TextAlign.end,
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: timeProgress,
              minHeight: 7,
              backgroundColor: colors.surfaceElevated,
              color: isReadyForCar ? colors.success : colors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            key: const Key('osk_pass_status_banner'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: statusSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isReadyForCar
                      ? Icons.verified_rounded
                      : Icons.pending_actions_rounded,
                  color: statusColor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusText,
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const Key('osk_edit_student_profile_button'),
                onPressed: onEditProfile,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  side: BorderSide(color: colors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.badge_outlined, size: 17),
                label: const Text('Wpisz / Zmień dane kursanta i kod OSK'),
              ),
              if (isReadyForCar)
                FilledButton.icon(
                  key: const Key('osk_download_protocol_button'),
                  onPressed: onDownloadProtocol,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 17),
                  label: const Text(
                    'Protokół Egzaminu Wewnętrznego dla Instruktora',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StageStepperContainer extends StatelessWidget {
  final int stepNumber;
  final bool isCompleted;
  final bool isActive;
  final bool showConnector;
  final Widget child;

  const _StageStepperContainer({
    required this.stepNumber,
    required this.isCompleted,
    required this.isActive,
    required this.showConnector,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color badgeColor = isCompleted
        ? colors.success
        : (isActive ? colors.primary : colors.surfaceElevated);
    final Color badgeTextColor =
        (isCompleted || isActive) ? Colors.white : colors.textSecondary;

    return Stack(
      children: [
        if (showConnector)
          Positioned(
            left: 15,
            top: 36,
            bottom: 4,
            child: Container(
              width: 2,
              color: isCompleted ? colors.success : colors.border,
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 32,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: isCompleted
                    ? const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 18,
                      )
                    : Text(
                        '$stepNumber',
                        style: AppTypography.labelLarge.copyWith(
                          color: badgeTextColor,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: showConnector ? 20 : 0),
                child: child,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoadmapBlockSpec {
  final int blockNumber;
  final String romanNumeral;
  final int startModule;
  final int endModule;
  final String descriptionPl;

  const _RoadmapBlockSpec({
    required this.blockNumber,
    required this.romanNumeral,
    required this.startModule,
    required this.endModule,
    required this.descriptionPl,
  });

  bool containsModule(int moduleNumber) =>
      moduleNumber >= startModule && moduleNumber <= endModule;
}

const List<_RoadmapBlockSpec> _kRoadmapBlockSpecs = <_RoadmapBlockSpec>[
  _RoadmapBlockSpec(
    blockNumber: 1,
    romanNumeral: 'I',
    startModule: 1,
    endModule: 8,
    descriptionPl: 'Fundamenty PoRD, Hierarchia i Znaki Drogowe',
  ),
  _RoadmapBlockSpec(
    blockNumber: 2,
    romanNumeral: 'II',
    startModule: 9,
    endModule: 14,
    descriptionPl:
        'Skrzyżowania, Pierwszeństwo, Prędkość, Manewry i Parkowanie',
  ),
  _RoadmapBlockSpec(
    blockNumber: 3,
    romanNumeral: 'III',
    startModule: 15,
    endModule: 19,
    descriptionPl:
        'Piesi, Rowerzyści, Kolej, Autostrady, Światła i Przyczepy',
  ),
  _RoadmapBlockSpec(
    blockNumber: 4,
    romanNumeral: 'IV',
    startModule: 20,
    endModule: 22,
    descriptionPl:
        'Budowa Auta, ADAS/EV, Pierwsza Pomoc RKO/AED, Prawo i Egzamin WORD',
  ),
];

class _Stage1ModulesCard extends StatefulWidget {
  final List<OskModule> modules;
  final OskStudentCourseProgress progress;
  final OskCourseCurriculumModel curriculum;
  final int passedModulesCount;
  final Duration animDuration;
  final ValueChanged<OskModule> onModuleTap;
  final ValueChanged<OskModule> onModuleQuizTap;

  const _Stage1ModulesCard({
    required this.modules,
    required this.progress,
    required this.curriculum,
    required this.passedModulesCount,
    required this.animDuration,
    required this.onModuleTap,
    required this.onModuleQuizTap,
  });

  @override
  State<_Stage1ModulesCard> createState() => _Stage1ModulesCardState();
}

class _Stage1ModulesCardState extends State<_Stage1ModulesCard> {
  late Set<int> _expandedBlocks;
  late int _lastActiveBlockNumber;

  @override
  void initState() {
    super.initState();
    _lastActiveBlockNumber = _resolveActiveBlockNumber();
    _expandedBlocks = <int>{_lastActiveBlockNumber};
  }

  @override
  void didUpdateWidget(covariant _Stage1ModulesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int activeBlockNumber = _resolveActiveBlockNumber();
    if (activeBlockNumber != _lastActiveBlockNumber) {
      _lastActiveBlockNumber = activeBlockNumber;
      _expandedBlocks.add(activeBlockNumber);
    }
  }

  int _resolveActiveBlockNumber() {
    for (final OskModule module in widget.modules) {
      final int bestScore =
          widget.progress.moduleQuizBestScores[module.moduleNumber] ?? 0;
      final bool passed = bestScore >= module.passingQuizScorePercent;
      if (!passed) {
        for (final _RoadmapBlockSpec spec in _kRoadmapBlockSpecs) {
          if (spec.containsModule(module.moduleNumber)) {
            return spec.blockNumber;
          }
        }
      }
    }
    return _kRoadmapBlockSpecs.first.blockNumber;
  }

  void _toggleBlock(int blockNumber) {
    setState(() {
      if (_expandedBlocks.contains(blockNumber)) {
        _expandedBlocks.remove(blockNumber);
      } else {
        _expandedBlocks.add(blockNumber);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final List<OskModule> modules = widget.modules;
    final int passedModulesCount = widget.passedModulesCount;
    final int totalHours = modules.fold<int>(
      0,
      (int sum, OskModule m) => sum + m.legalHoursCount,
    );
    final double ratio = modules.isEmpty
        ? 0.0
        : (passedModulesCount / modules.length).clamp(0.0, 1.0);
    final int activeBlockNumber = _resolveActiveBlockNumber();

    return Container(
      key: const Key('osk_stage_1_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: passedModulesCount >= modules.length
              ? colors.success.withValues(alpha: 0.45)
              : colors.border,
        ),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ETAP 1: ${modules.length} Modułów E-Wykładów ($totalHours godzin lekcyjnych)',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '4 bloki tematyczne • slajdy i test modułu (min. 80%).',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: passedModulesCount >= modules.length
                      ? colors.successSurface
                      : colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: passedModulesCount >= modules.length
                        ? colors.success.withValues(alpha: 0.35)
                        : colors.border,
                  ),
                ),
                child: Text(
                  '$passedModulesCount / ${modules.length}',
                  style: AppTypography.labelLarge.copyWith(
                    color: passedModulesCount >= modules.length
                        ? colors.success
                        : colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              key: const Key('osk_modules_progress_bar'),
              value: ratio,
              minHeight: 8,
              backgroundColor: colors.surfaceElevated,
              color: passedModulesCount >= modules.length
                  ? colors.success
                  : colors.primary,
            ),
          ),
          const SizedBox(height: 14),
          Column(
            children: [
              for (int bIdx = 0; bIdx < _kRoadmapBlockSpecs.length; bIdx++) ...[
                if (bIdx > 0) const SizedBox(height: 12),
                _buildBlockSection(
                  context: context,
                  colors: colors,
                  isLight: isLight,
                  spec: _kRoadmapBlockSpecs[bIdx],
                  blockModules: modules
                      .where(
                        (OskModule m) =>
                            _kRoadmapBlockSpecs[bIdx].containsModule(
                          m.moduleNumber,
                        ),
                      )
                      .toList(growable: false),
                  isActiveBlock:
                      _kRoadmapBlockSpecs[bIdx].blockNumber == activeBlockNumber,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBlockSection({
    required BuildContext context,
    required AppColorExtension colors,
    required bool isLight,
    required _RoadmapBlockSpec spec,
    required List<OskModule> blockModules,
    required bool isActiveBlock,
  }) {
    if (blockModules.isEmpty) {
      return const SizedBox.shrink();
    }
    final bool isExpanded = _expandedBlocks.contains(spec.blockNumber);
    final int blockHours = blockModules.fold<int>(
      0,
      (int sum, OskModule m) => sum + m.legalHoursCount,
    );
    final int passedInBlock = blockModules.where((OskModule m) {
      final int bestScore =
          widget.progress.moduleQuizBestScores[m.moduleNumber] ?? 0;
      return bestScore >= m.passingQuizScorePercent;
    }).length;
    final bool allPassed = passedInBlock >= blockModules.length;
    final double blockRatio = blockModules.isEmpty
        ? 0.0
        : (passedInBlock / blockModules.length).clamp(0.0, 1.0);
    final String startPad = spec.startModule.toString().padLeft(2, '0');
    final String endPad = spec.endModule.toString().padLeft(2, '0');

    return Container(
      key: Key('osk_module_block_${spec.blockNumber}'),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: allPassed
              ? colors.success.withValues(alpha: 0.45)
              : (isActiveBlock
                  ? colors.primary.withValues(alpha: 0.45)
                  : colors.border),
        ),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: isExpanded,
            label:
                'Blok ${spec.romanNumeral} Moduły $startPad–$endPad, $blockHours godzin, ${spec.descriptionPl}',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: Key('osk_module_block_header_${spec.blockNumber}'),
                onTap: () => _toggleBlock(spec.blockNumber),
                borderRadius: BorderRadius.circular(16),
                hoverColor: colors.primary.withValues(alpha: 0.04),
                focusColor: colors.primary.withValues(alpha: 0.08),
                highlightColor: colors.primary.withValues(alpha: 0.05),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: allPassed
                                  ? colors.successSurface
                                  : (isActiveBlock
                                      ? colors.primary.withValues(alpha: 0.12)
                                      : colors.surfaceElevated),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: allPassed
                                    ? colors.success.withValues(alpha: 0.4)
                                    : (isActiveBlock
                                        ? colors.primary.withValues(alpha: 0.4)
                                        : colors.border),
                              ),
                            ),
                            child: Text(
                              spec.romanNumeral,
                              style: AppTypography.labelLarge.copyWith(
                                color: allPassed
                                    ? colors.success
                                    : (isActiveBlock
                                        ? colors.primary
                                        : colors.textPrimary),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Blok ${spec.romanNumeral} (Moduły $startPad–$endPad • ${blockHours}h)',
                                  style: AppTypography.titleSmall.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  spec.descriptionPl,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: allPassed
                                  ? colors.successSurface
                                  : colors.surfaceElevated,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: allPassed
                                    ? colors.success.withValues(alpha: 0.35)
                                    : colors.border,
                              ),
                            ),
                            child: Text(
                              '$passedInBlock/${blockModules.length}',
                              style: AppTypography.labelMedium.copyWith(
                                color: allPassed
                                    ? colors.success
                                    : colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          AnimatedRotation(
                            turns: isExpanded ? 0.5 : 0.0,
                            duration: widget.animDuration,
                            child: Icon(
                              Icons.expand_more_rounded,
                              color: colors.textSecondary,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: blockRatio,
                          minHeight: 4,
                          backgroundColor: colors.surfaceElevated,
                          color: allPassed ? colors.success : colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: widget.animDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                    child: Column(
                      children: [
                        for (int index = 0;
                            index < blockModules.length;
                            index++) ...[
                          if (index > 0) const SizedBox(height: 8),
                          _buildModuleTile(
                            context: context,
                            colors: colors,
                            isLight: isLight,
                            module: blockModules[index],
                          ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleTile({
    required BuildContext context,
    required AppColorExtension colors,
    required bool isLight,
    required OskModule module,
  }) {
    final bool unlocked = widget.progress.isModuleUnlocked(
      module.moduleNumber,
      curriculum: widget.curriculum,
    );
    final int bestScore =
        widget.progress.moduleQuizBestScores[module.moduleNumber] ?? 0;
    final bool passed = bestScore >= module.passingQuizScorePercent;
    final int doneSlides = module.slides
        .where(
          (OskLessonSlide s) =>
              widget.progress.completedSlideIds.contains(s.id),
        )
        .length;

    final IconData statusIcon = !unlocked
        ? Icons.lock_outline_rounded
        : (passed ? Icons.check_circle_rounded : Icons.schedule_rounded);
    final Color iconColor = !unlocked
        ? colors.textSecondary
        : (passed ? colors.success : colors.warning);
    final String subtitleText = !unlocked
        ? 'Zablokowany • Zalicz Moduł ${module.moduleNumber - 1} na min. 80%'
        : (passed
            ? 'Zaliczony • Quiz: $bestScore% • ${module.legalHoursCount}h'
            : 'W trakcie • Slajdy: $doneSlides/${module.slides.length} • ${module.legalHoursCount}h lekcyjne');

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: passed
              ? colors.success.withValues(alpha: 0.4)
              : colors.border,
        ),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: Key('osk_module_tile_${module.moduleNumber}'),
          onTap: () => widget.onModuleTap(module),
          borderRadius: BorderRadius.circular(14),
          hoverColor: colors.primary.withValues(alpha: 0.04),
          focusColor: colors.primary.withValues(alpha: 0.08),
          highlightColor: colors.primary.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            child: Row(
              children: [
                Icon(statusIcon, color: iconColor, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Moduł ${module.moduleNumber.toString().padLeft(2, '0')}: ${module.titlePl}',
                        style: AppTypography.titleSmall.copyWith(
                          color: unlocked
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitleText,
                        style: AppTypography.bodySmall.copyWith(
                          color:
                              passed ? colors.success : colors.textSecondary,
                          fontWeight:
                              passed ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unlocked) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    key: Key('osk_module_quiz_btn_${module.moduleNumber}'),
                    onPressed: () => widget.onModuleQuizTap(module),
                    child: Text(passed ? 'Popraw quiz' : 'Quiz'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stage2TopTrapsCard extends StatelessWidget {
  final int masteredCount;
  final int requiredCount;
  final Duration animDuration;
  final VoidCallback onOpenTraps;

  const _Stage2TopTrapsCard({
    required this.masteredCount,
    required this.requiredCount,
    required this.animDuration,
    required this.onOpenTraps,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final bool isDone = masteredCount >= requiredCount;
    final double ratio = (masteredCount / 100).clamp(0.0, 1.0);

    return Container(
      key: const Key('osk_stage_2_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDone ? colors.success.withValues(alpha: 0.4) : colors.border,
        ),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ETAP 2: Obowiązkowy Trening „Top 100 Pułapek Egzaminacyjnych WORD”',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Opanuj min. $requiredCount ze 100 pytań 3-punktowych WORD.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Postęp pułapek WORD',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$masteredCount / 100 (wymagane min. $requiredCount)',
                  key: const Key('osk_traps_progress_text'),
                  textAlign: TextAlign.end,
                  style: AppTypography.titleSmall.copyWith(
                    color: isDone ? colors.success : colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: colors.surfaceElevated,
              color: isDone ? colors.success : colors.warning,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('osk_open_traps_button'),
            onPressed: onOpenTraps,
            icon: const Icon(Icons.bolt_rounded, size: 18),
            label: Text(
              isDone
                  ? 'Powtórz Top 100 Pułapek WORD'
                  : 'Trenuj Top 100 Pułapek WORD',
            ),
          ),
        ],
      ),
    );
  }
}

class _Stage3MistakesCard extends StatelessWidget {
  final int unresolvedMistakes;
  final VoidCallback onClearMistakes;
  final VoidCallback onOpenMistakeClinic;

  const _Stage3MistakesCard({
    required this.unresolvedMistakes,
    required this.onClearMistakes,
    required this.onOpenMistakeClinic,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final bool isDone = unresolvedMistakes == 0;

    return Container(
      key: const Key('osk_stage_3_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDone ? colors.success.withValues(alpha: 0.4) : colors.border,
        ),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ETAP 3: Wyczyszczenie Błędów w Centrum Powtórek',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isDone
                          ? 'Brak zaległych błędnych pytań — konto błędów wyczyszczone!'
                          : 'Masz $unresolvedMistakes zaległych błędnych pytań do poprawy.',
                      key: const Key('osk_mistakes_count_text'),
                      style: AppTypography.bodySmall.copyWith(
                        color: isDone ? colors.success : colors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isDone ? colors.successSurface : colors.errorSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (isDone ? colors.success : colors.error)
                        .withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  '$unresolvedMistakes błędów',
                  style: AppTypography.labelLarge.copyWith(
                    color: isDone ? colors.success : colors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                key: const Key('osk_clear_mistakes_button'),
                onPressed: onClearMistakes,
                style: FilledButton.styleFrom(
                  backgroundColor:
                      isDone ? colors.surfaceElevated : colors.error,
                  foregroundColor: isDone ? colors.textPrimary : Colors.white,
                ),
                icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                label: const Text('Wyczyść błędy przed egzaminem wewnętrznym'),
              ),
              OutlinedButton.icon(
                key: const Key('osk_open_mistake_clinic_button'),
                onPressed: onOpenMistakeClinic,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.primary,
                  side:
                      BorderSide(color: colors.primary.withValues(alpha: 0.45)),
                ),
                icon: const Icon(Icons.medical_services_outlined, size: 18),
                label: const Text('Klinika Błędów AI (3-min Terapia Luk)'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stage4InternalExamCard extends StatelessWidget {
  final bool prerequisitesMet;
  final int totalModulesCount;
  final List<OskInternalExamAttemptRecord> attempts;
  final bool hasPassed;
  final VoidCallback onStartExam;
  final VoidCallback onStartTrialExam;
  final String Function(DateTime) formatDateTime;

  const _Stage4InternalExamCard({
    required this.prerequisitesMet,
    required this.totalModulesCount,
    required this.attempts,
    required this.hasPassed,
    required this.onStartExam,
    required this.onStartTrialExam,
    required this.formatDateTime,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final Color statusColor = hasPassed
        ? colors.success
        : (prerequisitesMet ? colors.primary : colors.warning);
    final Color statusBg = hasPassed
        ? colors.successSurface
        : (prerequisitesMet ? colors.primary.withValues(alpha: 0.12) : colors.warningSurface);
    final String statusLabel = hasPassed
        ? 'EGZAMIN ZDANY'
        : (prerequisitesMet ? 'ODBLOKOWANY' : 'ZABLOKOWANY • ETAPY 1–3');

    return Container(
      key: const Key('osk_stage_4_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasPassed
              ? colors.success.withValues(alpha: 0.5)
              : colors.border,
        ),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'ETAP 4: Oficjalny Egzamin Wewnętrzny Teoretyczny OSK (min. 68/74 pkt)',
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              Container(
                key: prerequisitesMet || hasPassed
                    ? null
                    : const Key('osk_stage_4_locked_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  statusLabel,
                  style: AppTypography.labelSmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            prerequisitesMet
                ? 'Etapy 1–3 ukończone. Rozpocznij oficjalny egzamin wewnętrzny (32 pytania, rygor WORD, protokół A4).'
                : 'Oficjalny Egzamin Wewnętrzny OSK odblokuje się po ukończeniu Etapów 1–3 ($totalModulesCount modułów, min. 80 pułapek, 0 błędów).',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('osk_start_internal_exam_button'),
            onPressed: prerequisitesMet ? onStartExam : null,
            style: FilledButton.styleFrom(
              backgroundColor:
                  prerequisitesMet ? colors.primary : colors.surfaceElevated,
              foregroundColor:
                  prerequisitesMet ? Colors.white : colors.textSecondary,
              disabledBackgroundColor: colors.surfaceElevated,
              disabledForegroundColor: colors.textSecondary,
            ),
            icon: Icon(
              prerequisitesMet
                  ? Icons.assignment_turned_in_rounded
                  : Icons.lock_outline_rounded,
              size: 18,
            ),
            label: Text(
              prerequisitesMet
                  ? 'Uruchom Oficjalny Egzamin Wewnętrzny'
                  : 'Oficjalny Egzamin Wewnętrzny zablokowany',
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tryb Próbny (Ćwiczebny WORD)',
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Możesz trenować symulację WORD w dowolnym momencie — tryb próbny nie zalicza Etapu 4 i nie generuje protokołu A4.',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('osk_start_trial_exam_button'),
                  onPressed: onStartTrialExam,
                  icon: const Icon(Icons.quiz_outlined, size: 18),
                  label: const Text('Uruchom Egzamin Próbny WORD'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Historia dotychczasowych podejść',
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (attempts.isEmpty)
            Text(
              'Brak dotychczasowych podejść do egzaminu wewnętrznego.',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            Column(
              children: [
                for (int index = 0; index < attempts.length; index++) ...[
                  if (index > 0) const SizedBox(height: 8),
                  Builder(
                    builder: (BuildContext context) {
                      final OskInternalExamAttemptRecord attempt =
                          attempts[index];
                      final Color statusColor =
                          attempt.passed ? colors.success : colors.error;
                      final Color surfaceColor = attempt.passed
                          ? colors.successSurface
                          : colors.errorSurface;
                      return Container(
                        key: Key('osk_internal_exam_attempt_$index'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              attempt.passed
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: statusColor,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Wynik: ${attempt.score}/${attempt.maxScore} pkt',
                                    style: AppTypography.titleSmall.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    formatDateTime(attempt.attemptedAt),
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
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: surfaceColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                attempt.passed ? 'ZDANY' : 'NIEZDANY',
                                style: AppTypography.labelMedium.copyWith(
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _OskCourseToolsSection extends StatefulWidget {
  final Duration animDuration;
  final VoidCallback onOpenCarPass;
  final VoidCallback onOpenTrainingCard;
  final VoidCallback onOpenBooking;
  final VoidCallback onOpenPkkGuide;

  const _OskCourseToolsSection({
    required this.animDuration,
    required this.onOpenCarPass,
    required this.onOpenTrainingCard,
    required this.onOpenBooking,
    required this.onOpenPkkGuide,
  });

  @override
  State<_OskCourseToolsSection> createState() => _OskCourseToolsSectionState();
}

class _OskCourseToolsSectionState extends State<_OskCourseToolsSection> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      key: const Key('osk_tools_and_documents_section'),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
        boxShadow: isLight ? AppColors.lightCardShadows : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _isExpanded,
            label: 'Narzędzia Kursu i Dokumenty OSK',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                key: const Key('osk_tools_section_toggle'),
                onTap: () => setState(() => _isExpanded = !_isExpanded),
                borderRadius: BorderRadius.circular(18),
                hoverColor: colors.primary.withValues(alpha: 0.04),
                focusColor: colors.primary.withValues(alpha: 0.08),
                highlightColor: colors.primary.withValues(alpha: 0.05),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: colors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Icon(
                          Icons.folder_shared_outlined,
                          color: colors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Narzędzia Kursu i Dokumenty OSK',
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Przepustka QR, Karta Zajęć, Grafik Jazd i Przewodnik PKK',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: _isExpanded ? 0.5 : 0.0,
                        duration: widget.animDuration,
                        child: Icon(
                          Icons.expand_more_rounded,
                          color: colors.textSecondary,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: widget.animDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: LayoutBuilder(
                      builder: (
                        BuildContext context,
                        BoxConstraints constraints,
                      ) {
                        final int columns =
                            constraints.maxWidth >= 540 ? 2 : 1;
                        const double spacing = 10;
                        final double tileWidth = columns == 1
                            ? constraints.maxWidth
                            : (constraints.maxWidth - spacing) / 2;

                        final List<Widget> tiles = <Widget>[
                          _OskCompactToolTile(
                            tileKey: const Key('osk_open_car_pass_button'),
                            icon: Icons.qr_code_2_rounded,
                            title: 'Przepustka QR',
                            subtitle: 'Cyfrowy status do okazania w aucie',
                            onTap: widget.onOpenCarPass,
                          ),
                          _OskCompactToolTile(
                            tileKey: const Key('osk_open_training_card_button'),
                            icon: Icons.assignment_ind_outlined,
                            title: 'Karta Zajęć',
                            subtitle: 'Ewidencja 30h teorii i jazd A4',
                            onTap: widget.onOpenTrainingCard,
                          ),
                          _OskCompactToolTile(
                            tileKey: const Key('osk_open_booking_button'),
                            icon: Icons.calendar_month_rounded,
                            title: 'Grafik Jazd',
                            subtitle: 'Rezerwacja terminów jazd w OSK',
                            onTap: widget.onOpenBooking,
                          ),
                          _OskCompactToolTile(
                            tileKey: const Key('osk_open_pkk_guide_button'),
                            icon: Icons.checklist_rtl_rounded,
                            title: 'Przewodnik PKK',
                            subtitle: 'Formalności krok po kroku 2026',
                            onTap: widget.onOpenPkkGuide,
                          ),
                        ];

                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: tiles
                              .map(
                                (Widget tile) => SizedBox(
                                  width: tileWidth,
                                  child: tile,
                                ),
                              )
                              .toList(growable: false),
                        );
                      },
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
        ],
      ),
    );
  }
}

class _OskCompactToolTile extends StatelessWidget {
  final Key tileKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OskCompactToolTile({
    required this.tileKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      decoration: BoxDecoration(
        color: isLight ? colors.surfaceElevated.withValues(alpha: 0.65) : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: tileKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          hoverColor: colors.primary.withValues(alpha: 0.06),
          focusColor: colors.primary.withValues(alpha: 0.1),
          highlightColor: colors.primary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(icon, color: colors.primary, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.textSecondary,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentProfileFormResult {
  final String fullName;
  final String pkkNumber;
  final String schoolName;
  final String accessCode;

  const _StudentProfileFormResult({
    required this.fullName,
    required this.pkkNumber,
    required this.schoolName,
    required this.accessCode,
  });
}

class _EditStudentProfileDialog extends StatefulWidget {
  final String initialFullName;
  final String initialPkkNumber;
  final String initialSchoolName;
  final String initialAccessCode;

  const _EditStudentProfileDialog({
    required this.initialFullName,
    required this.initialPkkNumber,
    required this.initialSchoolName,
    required this.initialAccessCode,
  });

  @override
  State<_EditStudentProfileDialog> createState() =>
      _EditStudentProfileDialogState();
}

class _EditStudentProfileDialogState extends State<_EditStudentProfileDialog> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _pkkController;
  late final TextEditingController _schoolNameController;
  late final TextEditingController _accessCodeController;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.initialFullName);
    _pkkController = TextEditingController(text: widget.initialPkkNumber);
    _schoolNameController =
        TextEditingController(text: widget.initialSchoolName);
    _accessCodeController =
        TextEditingController(text: widget.initialAccessCode);
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _pkkController.dispose();
    _schoolNameController.dispose();
    _accessCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return AlertDialog(
      key: const Key('osk_edit_profile_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      title: const Text('Dane kursanta i kod OSK'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('osk_input_full_name'),
                controller: _fullNameController,
                decoration: const InputDecoration(
                  labelText: 'Imię i nazwisko kursanta',
                  hintText: 'np. Jan Kowalski',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_input_pkk'),
                controller: _pkkController,
                decoration: const InputDecoration(
                  labelText: 'Numer PKK (opcjonalnie)',
                  hintText: '20-cyfrowy numer Profilu Kandydata na Kierowcę',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_input_school_name'),
                controller: _schoolNameController,
                decoration: const InputDecoration(
                  labelText: 'Nazwa szkoły jazdy (OSK)',
                  hintText: 'np. OSK Wzorcowa Warszawa',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_input_access_code'),
                controller: _accessCodeController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Kod szkoły OSK',
                  hintText: 'np. OSK-WAW-2026',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          key: const Key('osk_save_profile_button'),
          onPressed: () {
            Navigator.of(context).pop(
              _StudentProfileFormResult(
                fullName: _fullNameController.text.trim(),
                pkkNumber: _pkkController.text.trim(),
                schoolName: _schoolNameController.text.trim(),
                accessCode: _accessCodeController.text.trim().toUpperCase(),
              ),
            );
          },
          child: const Text('Zapisz'),
        ),
      ],
    );
  }
}
