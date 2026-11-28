import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_qr_matrix.dart';

/// Pojedynczy brakujący etap szkolenia teoretycznego wyświetlany na przepustce.
@immutable
class OskCarPassMissingStage {
  final String id;
  final String title;
  final String detail;
  final String routePath;

  const OskCarPassMissingStage({
    required this.id,
    required this.title,
    required this.detail,
    required this.routePath,
  });
}

/// Ekran Cyfrowej „Przepustki do Auta” (Car Ready Pass) z zabezpieczeniami
/// przeciw podrobieniu (animowany hologram + zegar czasu rzeczywistego co do sekundy,
/// wektorowy kod QR oraz 8-znakowy hash weryfikacyjny SHA-256).
class OskCarPassQrScreen extends ConsumerStatefulWidget {
  final int? topTrapsMasteredOverride;
  final int? unresolvedMistakesOverride;
  final DateTime? initialNow;

  const OskCarPassQrScreen({
    super.key,
    this.topTrapsMasteredOverride,
    this.unresolvedMistakesOverride,
    this.initialNow,
  });

  @override
  ConsumerState<OskCarPassQrScreen> createState() => _OskCarPassQrScreenState();
}

class _OskCarPassQrScreenState extends ConsumerState<OskCarPassQrScreen>
    with SingleTickerProviderStateMixin {
  late DateTime _now;
  Timer? _clockTimer;
  late final AnimationController _hologramController;
  bool _copiedHash = false;

  @override
  void initState() {
    super.initState();
    _now = widget.initialNow ?? DateTime.now();
    _hologramController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _now = _now.add(const Duration(seconds: 1));
      });
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _hologramController.dispose();
    super.dispose();
  }

  void _syncAnimationWithSettings(bool reduceMotion) {
    if (reduceMotion) {
      if (_hologramController.isAnimating) {
        _hologramController.stop();
      }
      _hologramController.value = 0.25;
    } else if (!_hologramController.isAnimating) {
      _hologramController.repeat(reverse: true);
    }
  }

  ({int topTrapsMastered, int unresolvedMistakes}) _computePracticeMetrics(
    String licenseCode,
  ) {
    int trapsMastered = widget.topTrapsMasteredOverride ?? 0;
    int wrongCount = widget.unresolvedMistakesOverride ?? 0;

    final QuestionRepository qRepo = QuestionRepository.instance;
    final ProgressRepository pRepo = ProgressRepository.instance;

    if ((widget.topTrapsMasteredOverride == null ||
            widget.unresolvedMistakesOverride == null) &&
        qRepo.isInitialized &&
        pRepo.isInitialized) {
      final List<QuestionModel> allQuestions =
          qRepo.getAllQuestionsForLicense(licenseCode);
      final Map<int, QuestionProgress> progressMap =
          pRepo.getProgressMapForLicense(licenseCode);

      if (widget.topTrapsMasteredOverride == null) {
        int counted = 0;
        for (final QuestionModel q in allQuestions) {
          if (q.points == 3) {
            final QuestionStatus? status = progressMap[q.id]?.status;
            if (status != null && status != QuestionStatus.unseen) {
              counted++;
              if (counted >= 100) break;
            }
          }
        }
        trapsMastered = counted;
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

  int _completedModulesCount(
    OskStudentCourseProgress progress,
    OskCourseCurriculumModel curriculum,
  ) {
    int count = 0;
    for (final OskModule module in curriculum.modules) {
      final int best = progress.moduleQuizBestScores[module.moduleNumber] ?? 0;
      if (best >= module.passingQuizScorePercent) {
        count++;
      }
    }
    return count;
  }

  OskInternalExamAttemptRecord? _latestPassedAttempt(
    OskStudentCourseProgress progress,
  ) {
    final List<OskInternalExamAttemptRecord> passed = progress
        .internalExamAttempts
        .where((OskInternalExamAttemptRecord a) => a.passed)
        .toList();
    if (passed.isEmpty) return null;
    passed.sort(
      (OskInternalExamAttemptRecord a, OskInternalExamAttemptRecord b) =>
          b.attemptedAt.compareTo(a.attemptedAt),
    );
    return passed.first;
  }

  OskInternalExamAttemptRecord? _latestAttempt(
    OskStudentCourseProgress progress,
  ) {
    if (progress.internalExamAttempts.isEmpty) return null;
    final List<OskInternalExamAttemptRecord> sorted =
        List<OskInternalExamAttemptRecord>.from(progress.internalExamAttempts)
          ..sort(
            (OskInternalExamAttemptRecord a, OskInternalExamAttemptRecord b) =>
                b.attemptedAt.compareTo(a.attemptedAt),
          );
    return sorted.first;
  }

  String _buildProtocolNumber(
    OskInternalExamAttemptRecord attempt,
    String licenseCode,
  ) {
    final DateTime d = attempt.attemptedAt;
    final String y = d.year.toString();
    final String m = d.month.toString().padLeft(2, '0');
    final String day = d.day.toString().padLeft(2, '0');
    final String cleanId = attempt.attemptId
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .toUpperCase();
    final String suffix = cleanId.isEmpty
        ? '0001'
        : (cleanId.length > 6 ? cleanId.substring(cleanId.length - 6) : cleanId);
    return 'OSK-PROT-$y$m$day-$licenseCode-$suffix';
  }

  String _computeVerificationHash({
    required String studentName,
    required String schoolName,
    required String licenseCode,
    required bool isReady,
    required int completedModules,
    required int topTrapsMastered,
    required int bestScore,
    required String protocolNumber,
  }) {
    final String seed = <String>[
      studentName,
      schoolName,
      licenseCode,
      isReady ? 'READY' : 'IN_PROGRESS',
      '$completedModules/${OskCourseCurriculumModel.totalModulesCount}',
      '$topTrapsMastered/100',
      '$bestScore/74',
      protocolNumber,
    ].join('|');
    final Digest digest = sha256.convert(utf8.encode(seed));
    return digest.toString().substring(0, 8).toUpperCase();
  }

  List<OskCarPassMissingStage> _collectMissingStages({
    required OskStudentCourseProgress progress,
    required int completedModules,
    required int topTrapsMastered,
    required int unresolvedMistakes,
  }) {
    final List<OskCarPassMissingStage> missing = <OskCarPassMissingStage>[];
    if (!progress.areAllModulesCompleted) {
      final int left =
          OskCourseCurriculumModel.totalModulesCount - completedModules;
      missing.add(
        OskCarPassMissingStage(
          id: 'modules',
          title:
              'E-Wykłady OSK ($completedModules / ${OskCourseCurriculumModel.totalModulesCount} modułów)',
          detail:
              'Do ukończenia pozostało $left z ${OskCourseCurriculumModel.totalModulesCount} modułów teoretycznych (wymagane >= 80% w każdym teście kontrolnym).',
          routePath: '/osk/course',
        ),
      );
    }
    if (topTrapsMastered < OskStudentCourseProgress.requiredTopTrapsMastered) {
      final int left =
          OskStudentCourseProgress.requiredTopTrapsMastered - topTrapsMastered;
      missing.add(
        OskCarPassMissingStage(
          id: 'traps',
          title: 'Top 100 Pułapek WORD ($topTrapsMastered / 100)',
          detail:
              'Opanuj jeszcze $left pytań wysokiego ryzyka (wymagane min. ${OskStudentCourseProgress.requiredTopTrapsMastered} / 100).',
          routePath: '/exam-traps',
        ),
      );
    }
    if (unresolvedMistakes >
        OskStudentCourseProgress.maxAllowedUnresolvedMistakes) {
      missing.add(
        OskCarPassMissingStage(
          id: 'mistakes',
          title: 'Nierozwiązane błędy ($unresolvedMistakes)',
          detail:
              'Popraw wszystkie $unresolvedMistakes błędnych pytań w Centrum Powtórek przed przystąpieniem do jazd.',
          routePath: '/saved',
        ),
      );
    }
    if (!progress.hasPassedInternalExam) {
      missing.add(
        const OskCarPassMissingStage(
          id: 'internal_exam',
          title: 'Egzamin Wewnętrzny Teoretyczny',
          detail:
              'Zdaj oficjalny egzamin wewnętrzny OSK na minimum 68 / 74 pkt.',
          routePath: '/osk/course',
        ),
      );
    }
    return missing;
  }

  /// Wyznacza dokładnie 3 najważniejsze zagadnienia drogowe dla instruktora na 1. jazdę.
  List<String> _buildAiInstructorTips({
    required OskStudentCourseProgress progress,
    required OskCourseCurriculumModel curriculum,
    required OskInternalExamAttemptRecord? attempt,
  }) {
    final List<String> tips = <String>[];

    if (attempt != null) {
      final List<OskInternalExamQuestionRecord> wrongQuestions = attempt
          .questions
          .where((OskInternalExamQuestionRecord q) => !q.isCorrect)
          .toList();
      final QuestionRepository qRepo = QuestionRepository.instance;
      for (final OskInternalExamQuestionRecord wrong in wrongQuestions) {
        if (tips.length >= 3) break;
        final QuestionModel? model =
            qRepo.isInitialized ? qRepo.getQuestionById(wrong.questionId) : null;
        final String text = (model?.questionText['pl'] ?? '').toLowerCase();
        if (text.contains('t-6') ||
            text.contains('łaman') ||
            text.contains('pierwszeństw') ||
            text.contains('skrzyżowan')) {
          _addUniqueTip(
            tips,
            'Skrzyżowania i łamane pierwszeństwo (T-6a / A-7 / D-1) — kursant miał błąd w pytaniu nr ${wrong.officialNumber}; przećwicz ocenę pierwszeństwa w realnym ruchu miejskim.',
          );
        } else if (text.contains('s-2') ||
            text.contains('warunkow') ||
            text.contains('sygnaliz') ||
            text.contains('strzałk')) {
          _addUniqueTip(
            tips,
            'Sygnalizacja świetlna i warunkowy skręt (S-2) — zwróć uwagę na pełne zatrzymanie przed sygnalizatorem (pyt. nr ${wrong.officialNumber}).',
          );
        } else if (text.contains('pies') ||
            text.contains('przejści') ||
            text.contains('rower')) {
          _addUniqueTip(
            tips,
            'Ochrona pieszych i rowerzystów — kontroluj skanowanie przejść oraz martwego pola przy skręcie w prawo (pyt. nr ${wrong.officialNumber}).',
          );
        } else {
          _addUniqueTip(
            tips,
            'Omówienie błędu z egzaminu (pyt. nr ${wrong.officialNumber}, waga ${wrong.points} pkt) — zweryfikuj zastosowanie tego przepisu na pierwszym odcinku miejskim.',
          );
        }
      }
    }

    // Analiza słabszych modułów z e-wykładów
    final List<OskModule> weakModules = curriculum.modules.where((OskModule m) {
      final int score = progress.moduleQuizBestScores[m.moduleNumber] ?? 0;
      return score > 0 && score < 90;
    }).toList()
      ..sort((OskModule a, OskModule b) {
        final int sa = progress.moduleQuizBestScores[a.moduleNumber] ?? 0;
        final int sb = progress.moduleQuizBestScores[b.moduleNumber] ?? 0;
        return sa.compareTo(sb);
      });

    for (final OskModule mod in weakModules) {
      if (tips.length >= 3) break;
      final int score = progress.moduleQuizBestScores[mod.moduleNumber] ?? 0;
      _addUniqueTip(
        tips,
        'Moduł ${mod.moduleNumber}: ${mod.titlePl} ($score%) — zweryfikuj ten obszar praktycznie na pierwszych 2 godzinach jazd w mieście.',
      );
    }

    const List<String> fallbackTips = <String>[
      'Skrzyżowania równorzędne i z łamanym pierwszeństwem (T-6a) — wczesne rozpoznawanie znaków A-7 / D-1 oraz prawidłowe ustępowanie z prawej strony.',
      'Przejścia dla pieszych i strefa zamieszkania (D-40) — redukcja prędkości przed przejściem, skanowanie chodników i pełna kontrola martwego pola przy skręcie.',
      'Płynność ruszania, zmiany biegów i zachowanie bezpiecznego odstępu — stabilne utrzymanie toru jazdy na pasie oraz właściwe sygnalizowanie manewrów.',
    ];

    for (final String fallback in fallbackTips) {
      if (tips.length >= 3) break;
      _addUniqueTip(tips, fallback);
    }

    return tips.take(3).toList(growable: false);
  }

  void _addUniqueTip(List<String> list, String value) {
    if (!list.contains(value)) {
      list.add(value);
    }
  }

  String _formatDate(DateTime dt) {
    final String d = dt.day.toString().padLeft(2, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}';
  }

  String _formatTimeWithSeconds(DateTime dt) {
    final String h = dt.hour.toString().padLeft(2, '0');
    final String m = dt.minute.toString().padLeft(2, '0');
    final String s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Future<void> _copyHash(String hash) async {
    await Clipboard.setData(ClipboardData(text: hash));
    if (!mounted) return;
    setState(() => _copiedHash = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Skopiowano kod weryfikacyjny SHA-256: $hash'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/osk/course');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final AppSettingsState settings = ref.watch(appSettingsProvider);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncAnimationWithSettings(reduceMotion);

    final OskStudentCourseProgress progress =
        ref.watch(oskCourseProgressProvider);
    final OskSchoolBrandingModel? branding = ref
        .watch(oskSchoolBrandingRegistryProvider)
        .resolveBranding(
          schoolName: progress.oskSchoolName,
          accessCode: progress.oskAccessCode,
        );
    const OskCourseCurriculumModel curriculum =
        OskCourseCurriculumCatalog.fullCategoryBCurriculum;

    final String licenseCode = settings.licenseCategory.code;
    final ({int topTrapsMastered, int unresolvedMistakes}) practice =
        _computePracticeMetrics(licenseCode);

    final int completedModules = _completedModulesCount(progress, curriculum);
    final bool isReadyForCar = progress.isReadyForCarPracticalLessons(
      topTrapsMastered: practice.topTrapsMastered,
      unresolvedMistakesCount: practice.unresolvedMistakes,
    );

    final List<OskCarPassMissingStage> missingStages = isReadyForCar
        ? const <OskCarPassMissingStage>[]
        : _collectMissingStages(
            progress: progress,
            completedModules: completedModules,
            topTrapsMastered: practice.topTrapsMastered,
            unresolvedMistakes: practice.unresolvedMistakes,
          );

    final OskInternalExamAttemptRecord? passedAttempt =
        _latestPassedAttempt(progress);
    final OskInternalExamAttemptRecord? latestAttempt =
        passedAttempt ?? _latestAttempt(progress);

    final String studentName = progress.studentFullName.trim().isNotEmpty
        ? progress.studentFullName.trim()
        : 'Kursant OSK (uzupełnij dane)';
    final String schoolName = (branding != null &&
            branding.schoolName.trim().isNotEmpty)
        ? branding.schoolName.trim()
        : (progress.oskSchoolName.trim().isNotEmpty
            ? progress.oskSchoolName.trim()
            : 'Ośrodek Szkolenia Kierowców (OSK)');

    final String protocolNumber = passedAttempt != null
        ? _buildProtocolNumber(passedAttempt, licenseCode)
        : (latestAttempt != null
            ? _buildProtocolNumber(latestAttempt, licenseCode)
            : 'BRAK-PROTOKOŁU');

    final String verificationHash = _computeVerificationHash(
      studentName: studentName,
      schoolName: schoolName,
      licenseCode: licenseCode,
      isReady: isReadyForCar,
      completedModules: completedModules,
      topTrapsMastered: practice.topTrapsMastered,
      bestScore: passedAttempt?.score ?? progress.bestInternalExamScore,
      protocolNumber: protocolNumber,
    );

    final String qrPayload = jsonEncode(<String, Object?>{
      'type': 'OSK_CAR_PASS_V1',
      'status': isReadyForCar ? 'APPROVED' : 'IN_PROGRESS',
      'student': studentName,
      'cat': licenseCode,
      'school': schoolName,
      'modules': '$completedModules/${OskCourseCurriculumModel.totalModulesCount}',
      'traps': practice.topTrapsMastered,
      'exam': passedAttempt?.score ?? progress.bestInternalExamScore,
      'protocol': protocolNumber,
      'sha256_8': verificationHash,
    });
    final OskQrMatrix qrMatrix = OskQrMatrix.fromText(qrPayload);

    final List<String> aiTips = _buildAiInstructorTips(
      progress: progress,
      curriculum: curriculum,
      attempt: latestAttempt,
    );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _navigateBack,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.background,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              key: const Key('car_pass_back_button'),
              tooltip: 'Powrót',
              onPressed: _navigateBack,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            title: Text(
              'Cyfrowa Przepustka do Auta',
              style: AppTypography.titleLarge.copyWith(
                color: colors.textPrimary,
              ),
            ),
            actions: <Widget>[
              if (passedAttempt != null)
                TextButton.icon(
                  key: const Key('car_pass_open_protocol_button'),
                  onPressed: () => context.push('/osk/protocol'),
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text('Protokół A4'),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _WalletPassCard(
                        colors: colors,
                        isReadyForCar: isReadyForCar,
                        missingCount: missingStages.length,
                        hologramAnimation: _hologramController,
                        reduceMotion: reduceMotion,
                        liveDateText: _formatDate(_now),
                        liveTimeText: _formatTimeWithSeconds(_now),
                        studentName: studentName,
                        pkkNumber: progress.pkkNumber.trim(),
                        licenseCode: licenseCode,
                        schoolName: schoolName,
                        schoolRegistry: branding?.oskRegistryNumber.trim() ?? '',
                        completedModules: completedModules,
                        topTrapsMastered: practice.topTrapsMastered,
                        passedAttempt: passedAttempt,
                        latestAttempt: latestAttempt,
                        protocolNumber: protocolNumber,
                        protocolDateText: passedAttempt != null
                            ? _formatDate(passedAttempt.attemptedAt)
                            : null,
                        qrMatrix: qrMatrix,
                        verificationHash: verificationHash,
                        copiedHash: _copiedHash,
                        onCopyHash: () => _copyHash(verificationHash),
                        aiTips: aiTips,
                      ),
                      if (missingStages.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 16),
                        _MissingStagesCard(
                          colors: colors,
                          missingStages: missingStages,
                          onOpenRoute: (String route) => context.push(route),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WalletPassCard extends StatelessWidget {
  final AppColorExtension colors;
  final bool isReadyForCar;
  final int missingCount;
  final Animation<double> hologramAnimation;
  final bool reduceMotion;
  final String liveDateText;
  final String liveTimeText;
  final String studentName;
  final String pkkNumber;
  final String licenseCode;
  final String schoolName;
  final String schoolRegistry;
  final int completedModules;
  final int topTrapsMastered;
  final OskInternalExamAttemptRecord? passedAttempt;
  final OskInternalExamAttemptRecord? latestAttempt;
  final String protocolNumber;
  final String? protocolDateText;
  final OskQrMatrix qrMatrix;
  final String verificationHash;
  final bool copiedHash;
  final VoidCallback onCopyHash;
  final List<String> aiTips;

  const _WalletPassCard({
    required this.colors,
    required this.isReadyForCar,
    required this.missingCount,
    required this.hologramAnimation,
    required this.reduceMotion,
    required this.liveDateText,
    required this.liveTimeText,
    required this.studentName,
    required this.pkkNumber,
    required this.licenseCode,
    required this.schoolName,
    required this.schoolRegistry,
    required this.completedModules,
    required this.topTrapsMastered,
    required this.passedAttempt,
    required this.latestAttempt,
    required this.protocolNumber,
    required this.protocolDateText,
    required this.qrMatrix,
    required this.verificationHash,
    required this.copiedHash,
    required this.onCopyHash,
    required this.aiTips,
  });

  @override
  Widget build(BuildContext context) {
    final Color statusColor = isReadyForCar ? colors.success : colors.warning;
    final Color statusSurface =
        isReadyForCar ? colors.successSurface : colors.warningSurface;
    final String statusText = isReadyForCar
        ? '🟢 DOPUSZCZONY DO JAZD PRAKTYCZNYCH – TEORIA ZALICZONA'
        : '🟠 SZKOLENIE TEORETYCZNE W TOKU – BRAKUJE $missingCount ETAPÓW';

    return Container(
      key: const Key('car_pass_wallet_card'),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: statusColor.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // 1. Pasek hologramowy + zegar czasu rzeczywistego co do sekundy (anty-screenshot)
          _HologramLiveHeader(
            colors: colors,
            statusColor: statusColor,
            hologramAnimation: hologramAnimation,
            reduceMotion: reduceMotion,
            liveDateText: liveDateText,
            liveTimeText: liveTimeText,
            schoolName: schoolName,
            schoolRegistry: schoolRegistry,
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // 2. Tarcza statusu głównego
                Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const Key('car_pass_status_shield'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: statusSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          isReadyForCar
                              ? Icons.verified_user_rounded
                              : Icons.pending_actions_rounded,
                          color: statusColor,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            statusText,
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // 3. Dane kursanta + Kategoria + Szkoła
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'KURSANT',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: colors.textSecondary,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  studentName,
                                  key: const Key('car_pass_student_name'),
                                  style: AppTypography.titleLarge.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                                if (pkkNumber.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    'PKK: $pkkNumber',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Container(
                            key: const Key('car_pass_category_badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colors.primary.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              'Kat. $licenseCode',
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(color: colors.border, height: 1),
                      const SizedBox(height: 12),
                      _MetricRow(
                        colors: colors,
                        icon: Icons.apartment_rounded,
                        label: 'Szkoła Jazdy (OSK)',
                        value: schoolName,
                        valueColor: colors.textPrimary,
                      ),
                      const SizedBox(height: 10),
                      _MetricRow(
                        colors: colors,
                        icon: Icons.menu_book_rounded,
                        label: 'E-Wykłady',
                        value: completedModules >=
                                OskCourseCurriculumModel.totalModulesCount
                            ? '${OskCourseCurriculumModel.totalModulesCount} / ${OskCourseCurriculumModel.totalModulesCount} modułów (30h lekcyjnych)'
                            : '$completedModules / ${OskCourseCurriculumModel.totalModulesCount} modułów (${completedModules * 2}h / 30h lekcyjnych)',
                        valueColor: completedModules >=
                                OskCourseCurriculumModel.totalModulesCount
                            ? colors.success
                            : colors.textPrimary,
                      ),
                      const SizedBox(height: 10),
                      _MetricRow(
                        colors: colors,
                        icon: Icons.bolt_rounded,
                        label: 'Top 100 Pułapek WORD',
                        value: topTrapsMastered >=
                                OskStudentCourseProgress.requiredTopTrapsMastered
                            ? 'Zaliczono ($topTrapsMastered / 100)'
                            : '$topTrapsMastered / 100 (wymagane 80)',
                        valueColor: topTrapsMastered >=
                                OskStudentCourseProgress.requiredTopTrapsMastered
                            ? colors.success
                            : colors.textPrimary,
                      ),
                      const SizedBox(height: 10),
                      _MetricRow(
                        colors: colors,
                        icon: Icons.fact_check_rounded,
                        label: 'Egzamin Wewnętrzny Teoretyczny',
                        value: passedAttempt != null
                            ? '${passedAttempt!.score} / 74 pkt (ZDANY)'
                            : (latestAttempt != null
                                ? '${latestAttempt!.score} / 74 pkt (NIEZDANY)'
                                : 'Niezdany / Brak podejścia'),
                        valueColor: passedAttempt != null
                            ? colors.success
                            : colors.warning,
                      ),
                      if (passedAttempt != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(left: 26),
                          child: Text(
                            'Data: $protocolDateText • Protokół: $protocolNumber',
                            key: const Key('car_pass_protocol_meta'),
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 4. Kod QR + 8-znakowy Hash SHA-256
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: colors.border),
                  ),
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final bool compact = constraints.maxWidth < 430;
                      final Widget qrWidget = Center(
                        child: OskQrCodeView(
                          key: const Key('car_pass_qr_view'),
                          matrix: qrMatrix,
                          size: compact ? 180 : 164,
                        ),
                      );
                      final Widget hashDetails = Column(
                        crossAxisAlignment: compact
                            ? CrossAxisAlignment.center
                            : CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'KOD WERYFIKACYJNY DLA INSTRUKTORA',
                            textAlign:
                                compact ? TextAlign.center : TextAlign.start,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Zeskanuj kod QR lub porównaj sumę kontrolną SHA-256 przed rozpoczęciem 1. jazdy.',
                            textAlign:
                                compact ? TextAlign.center : TextAlign.start,
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            key: const Key('car_pass_sha256_badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: colors.card,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.fingerprint_rounded,
                                  size: 18,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'SHA-256: $verificationHash',
                                  style: AppTypography.titleSmall.copyWith(
                                    color: colors.textPrimary,
                                    fontFamily: 'monospace',
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton.icon(
                            key: const Key('car_pass_copy_hash_button'),
                            onPressed: onCopyHash,
                            icon: Icon(
                              copiedHash
                                  ? Icons.check_rounded
                                  : Icons.copy_rounded,
                              size: 16,
                            ),
                            label: Text(
                              copiedHash
                                  ? 'Skopiowano hash'
                                  : 'Kopiuj hash weryfikacyjny',
                            ),
                          ),
                        ],
                      );

                      if (compact) {
                        return Column(
                          children: <Widget>[
                            qrWidget,
                            const SizedBox(height: 14),
                            hashDetails,
                          ],
                        );
                      }
                      return Row(
                        children: <Widget>[
                          qrWidget,
                          const SizedBox(width: 18),
                          Expanded(child: hashDetails),
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 18),

                // 5. Sekcja na dole karty: „Wskazówka AI dla Instruktora na 1. jazdę”
                Container(
                  key: const Key('car_pass_ai_instructor_tips'),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: colors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Wskazówka AI dla Instruktora na 1. jazdę',
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (int i = 0; i < aiTips.length; i++) ...<Widget>[
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: i == aiTips.length - 1 ? 0 : 8,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  aiTips[i],
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: colors.textPrimary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HologramLiveHeader extends StatelessWidget {
  final AppColorExtension colors;
  final Color statusColor;
  final Animation<double> hologramAnimation;
  final bool reduceMotion;
  final String liveDateText;
  final String liveTimeText;
  final String schoolName;
  final String schoolRegistry;

  const _HologramLiveHeader({
    required this.colors,
    required this.statusColor,
    required this.hologramAnimation,
    required this.reduceMotion,
    required this.liveDateText,
    required this.liveTimeText,
    required this.schoolName,
    required this.schoolRegistry,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: hologramAnimation,
      builder: (BuildContext context, Widget? child) {
        final double t = reduceMotion ? 0.35 : hologramAnimation.value;
        final double pulseAlpha =
            reduceMotion ? 0.95 : (0.45 + 0.55 * math.sin(t * math.pi));
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.0 + t * 1.4, -0.8),
              end: Alignment(0.6 + t * 1.2, 1.0),
              colors: <Color>[
                colors.primary,
                Color.lerp(colors.primary, statusColor, 0.45 + 0.25 * t) ??
                    statusColor,
                colors.secondary,
              ],
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'PRZEPUSTKA DO AUTA • OSK',
                      style: AppTypography.labelSmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      schoolName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (schoolRegistry.isNotEmpty)
                      Text(
                        'Nr ew. OSK: $schoolRegistry',
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                key: const Key('car_pass_live_clock'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.26),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(
                              alpha: pulseAlpha.clamp(0.3, 1.0),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          liveTimeText,
                          style: AppTypography.titleMedium.copyWith(
                            color: Colors.white,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      liveDateText,
                      style: AppTypography.labelSmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetricRow extends StatelessWidget {
  final AppColorExtension colors;
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  const _MetricRow({
    required this.colors,
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: colors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.titleSmall.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MissingStagesCard extends StatelessWidget {
  final AppColorExtension colors;
  final List<OskCarPassMissingStage> missingStages;
  final ValueChanged<String> onOpenRoute;

  const _MissingStagesCard({
    required this.colors,
    required this.missingStages,
    required this.onOpenRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('car_pass_missing_stages_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Co jeszcze musisz dokończyć, aby odblokować jazdy:',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < missingStages.length; i++) ...<Widget>[
            Container(
              key: Key('car_pass_missing_stage_${missingStages[i].id}'),
              margin: EdgeInsets.only(
                bottom: i == missingStages.length - 1 ? 0 : 10,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.radio_button_unchecked_rounded,
                    color: colors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          missingStages[i].title,
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          missingStages[i].detail,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => onOpenRoute(missingStages[i].routePath),
                    child: const Text('Przejdź'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
