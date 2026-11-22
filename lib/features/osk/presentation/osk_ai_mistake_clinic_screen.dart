import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_ai_mistake_clinic_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';

/// Ekran modułu „Klinika Błędów AI”, który prezentuje Karty Diagnostyczne Luk Wiedzy
/// wygenerowane na podstawie błędów kursanta oraz prowadzi przez 3-minutową
/// Terapię Naprawczą (Krok 1: Zasada w 2 zdaniach + SVG, Krok 2: 5 pytań weryfikacyjnych,
/// Krok 3: Odznaka wyeliminowania luki +4 pkt WORD).
class OskAiMistakeClinicScreen extends ConsumerStatefulWidget {
  final OskAiMistakeClinicService? clinicService;
  final ProgressRepository? progressRepository;
  final QuestionRepository? questionRepository;

  const OskAiMistakeClinicScreen({
    super.key,
    this.clinicService,
    this.progressRepository,
    this.questionRepository,
  });

  @override
  ConsumerState<OskAiMistakeClinicScreen> createState() =>
      _OskAiMistakeClinicScreenState();
}

enum _ClinicTherapyStep {
  ruleReview,
  verificationQuiz,
  curedBadge,
}

class _OskAiMistakeClinicScreenState
    extends ConsumerState<OskAiMistakeClinicScreen> {
  final FocusNode _keyboardFocusNode = FocusNode();

  bool _isLoading = true;
  Object? _loadError;
  OskClinicDiagnosisReport? _report;

  OskMistakeGapCard? _activeGap;
  _ClinicTherapyStep _activeStep = _ClinicTherapyStep.ruleReview;

  int _quizIndex = 0;
  String? _selectedAnswer;
  bool _answerSubmitted = false;
  int _correctQuizAnswers = 0;
  DateTime? _lastKeyboardTriggerAt;

  OskAiMistakeClinicService get _clinic =>
      widget.clinicService ?? OskAiMistakeClinicService.instance;

  ProgressRepository get _progressRepo =>
      widget.progressRepository ?? ProgressRepository.instance;

  QuestionRepository get _questionRepo =>
      widget.questionRepository ?? QuestionRepository.instance;

  @override
  void initState() {
    super.initState();
    _clinic.addListener(_onClinicUpdated);
    _initializeClinic();
  }

  @override
  void dispose() {
    _clinic.removeListener(_onClinicUpdated);
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _onClinicUpdated() {
    if (!mounted) return;
    _refreshReport();
  }

  Future<void> _initializeClinic() async {
    try {
      final licenseCode = ref.read(appSettingsProvider).licenseCategory.code;
      await Future.wait(<Future<void>>[
        if (!_questionRepo.isInitialized) _questionRepo.ensureInitialized(),
        if (!_progressRepo.isInitialized) _progressRepo.ensureInitialized(),
        if (widget.questionRepository == null &&
            !RoadSignRepository.instance.isInitialized)
          RoadSignRepository.instance.ensureInitialized(),
        _clinic.ensureInitialized(licenseCode: licenseCode),
      ]);
      if (!mounted) return;
      _refreshReport();
      setState(() {
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error;
      });
    }
  }

  void _refreshReport() {
    final licenseCode = ref.read(appSettingsProvider).licenseCategory.code;
    final report = _clinic.diagnoseGaps(licenseCode: licenseCode);
    setState(() {
      _report = report;
      if (_activeGap != null) {
        for (final card in report.gapCards) {
          if (card.id == _activeGap!.id) {
            _activeGap = card;
            break;
          }
        }
      }
    });
  }

  void _handleBack() {
    HapticService.lightImpact();
    if (_activeGap != null) {
      setState(() {
        _activeGap = null;
        _activeStep = _ClinicTherapyStep.ruleReview;
        _resetQuizState();
      });
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/learn/saved');
    }
  }

  void _startTherapy(OskMistakeGapCard gap) {
    HapticService.mediumImpact();
    setState(() {
      _activeGap = gap;
      _activeStep = _ClinicTherapyStep.ruleReview;
      _resetQuizState();
    });
  }

  void _resetQuizState() {
    _quizIndex = 0;
    _selectedAnswer = null;
    _answerSubmitted = false;
    _correctQuizAnswers = 0;
  }

  void _goToStep2Quiz() {
    HapticService.lightImpact();
    setState(() {
      _activeStep = _ClinicTherapyStep.verificationQuiz;
      _resetQuizState();
    });
    _keyboardFocusNode.requestFocus();
  }

  Future<void> _submitQuizAnswer(String choice) async {
    final gap = _activeGap;
    if (gap == null || _answerSubmitted) return;
    final questions = gap.verificationQuestions;
    if (_quizIndex >= questions.length) return;

    final QuestionModel q = questions[_quizIndex];
    final bool isCorrect =
        choice.trim().toLowerCase() == q.correctAnswer.trim().toLowerCase();

    HapticService.selectionClick();
    setState(() {
      _selectedAnswer = choice;
      _answerSubmitted = true;
      if (isCorrect) {
        _correctQuizAnswers++;
      }
    });

    final licenseCode = ref.read(appSettingsProvider).licenseCategory.code;
    await _clinic.recordVerificationAnswer(
      licenseCode: licenseCode,
      questionId: q.id,
      isCorrect: isCorrect,
    );
    ref.read(progressRevisionProvider.notifier).bump();
  }

  Future<void> _advanceQuizOrFinish() async {
    final gap = _activeGap;
    if (gap == null) return;
    final int total = gap.verificationQuestions.length;

    if (_quizIndex + 1 < total) {
      setState(() {
        _quizIndex++;
        _selectedAnswer = null;
        _answerSubmitted = false;
      });
      return;
    }

    final int requiredToPass = total >= OskAiMistakeClinicService.passThreshold
        ? OskAiMistakeClinicService.passThreshold
        : total;

    if (_correctQuizAnswers >= requiredToPass) {
      final licenseCode = ref.read(appSettingsProvider).licenseCategory.code;
      await _clinic.markGapCured(
        gapId: gap.id,
        licenseCode: licenseCode,
      );
      HapticService.mediumImpact();
      if (!mounted) return;
      setState(() {
        _activeStep = _ClinicTherapyStep.curedBadge;
      });
    } else {
      HapticService.lightImpact();
      if (!mounted) return;
      setState(() {
        _resetQuizState();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Do wyeliminowania luki potrzebujesz min. $requiredToPass/$total poprawnych odpowiedzi. Spróbuj ponownie!',
          ),
        ),
      );
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final now = DateTime.now();
    if (_lastKeyboardTriggerAt != null &&
        now.difference(_lastKeyboardTriggerAt!).inMilliseconds < 180) {
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _lastKeyboardTriggerAt = now;
      _handleBack();
      return KeyEventResult.handled;
    }

    final gap = _activeGap;
    if (gap == null || _activeStep != _ClinicTherapyStep.verificationQuiz) {
      return KeyEventResult.ignored;
    }

    final questions = gap.verificationQuestions;
    if (_quizIndex >= questions.length) return KeyEventResult.ignored;
    final q = questions[_quizIndex];
    final langCode = ref.read(appSettingsProvider).language.code;
    final options = q.answers[langCode] ?? q.answers['pl'] ?? const <String>[];
    final bool isYesNo = options.isEmpty;

    if (!_answerSubmitted) {
      if (isYesNo) {
        if (event.logicalKey == LogicalKeyboardKey.keyT ||
            event.logicalKey == LogicalKeyboardKey.digit1) {
          _lastKeyboardTriggerAt = now;
          _submitQuizAnswer('Tak');
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.keyN ||
            event.logicalKey == LogicalKeyboardKey.digit2) {
          _lastKeyboardTriggerAt = now;
          _submitQuizAnswer('Nie');
          return KeyEventResult.handled;
        }
      } else {
        if (event.logicalKey == LogicalKeyboardKey.keyA ||
            event.logicalKey == LogicalKeyboardKey.digit1) {
          _lastKeyboardTriggerAt = now;
          _submitQuizAnswer('A');
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.keyB ||
            event.logicalKey == LogicalKeyboardKey.digit2) {
          _lastKeyboardTriggerAt = now;
          _submitQuizAnswer('B');
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.keyC ||
            event.logicalKey == LogicalKeyboardKey.digit3) {
          _lastKeyboardTriggerAt = now;
          _submitQuizAnswer('C');
          return KeyEventResult.handled;
        }
      }
    } else if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _lastKeyboardTriggerAt = now;
      _advanceQuizOrFinish();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final settings = ref.watch(appSettingsProvider);
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.card,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            key: const Key('clinic_back_button'),
            tooltip: 'Wróć',
            onPressed: _handleBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(
            _activeGap == null
                ? 'Klinika Błędów AI'
                : 'Terapia Naprawcza (3 min)',
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            if (_report != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.successSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colors.success.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '+${_report!.projectedWordBonusPoints} pkt WORD',
                      key: const Key('clinic_word_bonus_badge'),
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: AnimatedSwitcher(
                duration: animDuration,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeOutCubic,
                child: _buildBody(colors, settings.language.code),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppColorExtension colors, String langCode) {
    if (_isLoading) {
      return const Center(
        key: ValueKey<String>('clinic_loading'),
        child: CircularProgressIndicator(),
      );
    }

    if (_loadError != null) {
      return Center(
        key: const ValueKey<String>('clinic_error'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded, color: colors.error, size: 42),
                const SizedBox(height: 12),
                Text(
                  'Nie udało się uruchomić Kliniki Błędów AI',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$_loadError',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _initializeClinic,
                  child: const Text('Spróbuj ponownie'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_activeGap != null) {
      return _buildTherapyFlow(colors, _activeGap!, langCode);
    }

    final report = _report;
    if (report == null || report.gapCards.isEmpty) {
      return _buildEmptyHealthyState(colors);
    }

    return _buildDiagnosisDashboard(colors, report);
  }

  Widget _buildEmptyHealthyState(AppColorExtension colors) {
    return ListView(
      key: const ValueKey<String>('clinic_empty_state'),
      padding: const EdgeInsets.all(20),
      children: [
        AppCard(
          padding: const EdgeInsets.all(28),
          borderColor: colors.success.withValues(alpha: 0.3),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.successSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.health_and_safety_rounded,
                  color: colors.success,
                  size: 44,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Brak wykrytych luk wiedzy!',
                style: AppTypography.headlineSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Klinika Błędów AI nie znalazła powtarzających się schematów pomyłek na Twoim koncie. Rozwiązuj dalej testy, a gdy pojawi się trudniejszy dział, przygotujemy tu 3-minutową terapię naprawczą.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('clinic_empty_back_button'),
                onPressed: _handleBack,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Wróć do nauki'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDiagnosisDashboard(
    AppColorExtension colors,
    OskClinicDiagnosisReport report,
  ) {
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return ListView(
      key: const ValueKey<String>('clinic_diagnosis_list'),
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          borderColor: colors.primary.withValues(alpha: 0.25),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.medical_services_rounded,
                  color: colors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Diagnoza Luk Wiedzy AI — Kategoria ${report.licenseCode}',
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Zamiast suchej listy ${report.totalMistakesAnalyzed} pomyłek, AI pogrupowało Twoje błędy w ${report.gapCards.length} konkretnych nawyków do naprawienia. Każda terapia trwa ok. 3 minuty.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StatChip(
                          label: 'Wykryte luki: ${report.gapCards.length}',
                          color: colors.error,
                          surfaceColor: colors.errorSurface,
                        ),
                        _StatChip(
                          label:
                              'Wyleczone: ${report.curedCount}/${report.gapCards.length}',
                          color: colors.success,
                          surfaceColor: colors.successSurface,
                        ),
                        _StatChip(
                          label:
                              'Prognozowany zysk: +${report.projectedWordBonusPoints} pkt WORD',
                          color: colors.primary,
                          surfaceColor: colors.primary.withValues(alpha: 0.12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final gap in report.gapCards) ...[
          _buildGapCard(colors, gap),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _buildGapCard(AppColorExtension colors, OskMistakeGapCard gap) {
    final bool isCured = gap.isCured;
    return AppCard(
      key: Key('clinic_gap_card_${gap.id}'),
      padding: const EdgeInsets.all(20),
      borderColor: isCured
          ? colors.success.withValues(alpha: 0.4)
          : colors.warning.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isCured ? colors.successSurface : colors.errorSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isCured
                      ? '✅ Luka wyeliminowana (+${gap.estimatedWordPointGain} pkt)'
                      : 'Luka #${gap.rank} • ${gap.totalMistakeWeight} pomyłek',
                  style: AppTypography.labelMedium.copyWith(
                    color: isCured ? colors.success : colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '3-min terapia',
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            gap.headline,
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            gap.diagnosisSummary,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          if (gap.signCodes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (final code in gap.signCodes)
                  RoadSignBadge(
                    code: code,
                    size: 48,
                    showCodeLabel: true,
                    interactiveZoomOnTap: true,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: Key('clinic_start_therapy_${gap.id}'),
              onPressed: () => _startTherapy(gap),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                backgroundColor: isCured ? colors.success : colors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                isCured
                    ? Icons.verified_rounded
                    : Icons.healing_rounded,
              ),
              label: Text(
                isCured
                    ? 'Powtórz terapię naprawczą'
                    : 'Rozpocznij 3-minutową Terapię Naprawczą',
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTherapyFlow(
    AppColorExtension colors,
    OskMistakeGapCard gap,
    String langCode,
  ) {
    final int stepNumber = switch (_activeStep) {
      _ClinicTherapyStep.ruleReview => 1,
      _ClinicTherapyStep.verificationQuiz => 2,
      _ClinicTherapyStep.curedBadge => 3,
    };

    return ListView(
      key: ValueKey<String>('clinic_therapy_${gap.id}_$stepNumber'),
      padding: const EdgeInsets.all(20),
      children: [
        _buildStepperHeader(colors, stepNumber),
        const SizedBox(height: 16),
        if (_activeStep == _ClinicTherapyStep.ruleReview)
          _buildStep1RuleReview(colors, gap)
        else if (_activeStep == _ClinicTherapyStep.verificationQuiz)
          _buildStep2VerificationQuiz(colors, gap, langCode)
        else
          _buildStep3CuredBadge(colors, gap),
      ],
    );
  }

  Widget _buildStepperHeader(AppColorExtension colors, int activeStep) {
    const labels = <String>[
      '1. Zasada prawna',
      '2. 5 pytań weryfikacyjnych',
      '3. Odznaka WORD',
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++) ...[
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: activeStep == i + 1
                      ? colors.primary.withValues(alpha: 0.12)
                      : activeStep > i + 1
                          ? colors.successSurface
                          : colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: AppTypography.labelMedium.copyWith(
                    color: activeStep == i + 1
                        ? colors.primary
                        : activeStep > i + 1
                            ? colors.success
                            : colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (i < labels.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildStep1RuleReview(
    AppColorExtension colors,
    OskMistakeGapCard gap,
  ) {
    return AppCard(
      key: const Key('clinic_step_1_view'),
      padding: const EdgeInsets.all(22),
      borderColor: colors.primary.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            gap.headline,
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.warningSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Zapamiętaj raz na zawsze: różnica w 2 zdaniach',
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  gap.twoSentenceRule,
                  key: const Key('clinic_two_sentence_rule'),
                  style: AppTypography.bodyLarge.copyWith(
                    color: colors.textPrimary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Oficjalne tarcze znaków drogowych do tej zasady:',
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              for (final code in gap.signCodes)
                RoadSignBadge(
                  code: code,
                  size: 68,
                  showCodeLabel: true,
                  interactiveZoomOnTap: true,
                ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('clinic_to_step_2_button'),
              onPressed: _goToStep2Quiz,
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.quiz_rounded),
              label: Text(
                'Przejdź do ${gap.verificationQuestions.length} pytań weryfikacyjnych',
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2VerificationQuiz(
    AppColorExtension colors,
    OskMistakeGapCard gap,
    String langCode,
  ) {
    final questions = gap.verificationQuestions;
    if (questions.isEmpty) {
      return AppCard(
        key: const Key('clinic_step_2_view'),
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Text('Brak pytań weryfikacyjnych dla tej luki.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _handleBack,
              child: const Text('Wróć'),
            ),
          ],
        ),
      );
    }

    final QuestionModel question = questions[_quizIndex];
    final String prompt =
        question.questionText[langCode] ?? question.questionText['pl'] ?? '';
    final List<String> abcOptions =
        question.answers[langCode] ?? question.answers['pl'] ?? const <String>[];
    final bool isYesNo = abcOptions.isEmpty;

    final List<({String value, String label, String shortcut})> choices = isYesNo
        ? const <({String value, String label, String shortcut})>[
            (value: 'Tak', label: 'TAK', shortcut: 'T'),
            (value: 'Nie', label: 'NIE', shortcut: 'N'),
          ]
        : <({String value, String label, String shortcut})>[
            if (abcOptions.isNotEmpty)
              (value: 'A', label: 'A. ${abcOptions[0]}', shortcut: 'A'),
            if (abcOptions.length > 1)
              (value: 'B', label: 'B. ${abcOptions[1]}', shortcut: 'B'),
            if (abcOptions.length > 2)
              (value: 'C', label: 'C. ${abcOptions[2]}', shortcut: 'C'),
          ];

    return AppCard(
      key: const Key('clinic_step_2_view'),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Pytanie ${_quizIndex + 1} z ${questions.length}',
                  key: const Key('clinic_quiz_counter'),
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'Poprawne: $_correctQuizAnswers',
                style: AppTypography.labelMedium.copyWith(
                  color: colors.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            prompt,
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          for (final choice in choices) ...[
            _buildAnswerOptionButton(
              colors: colors,
              value: choice.value,
              label: choice.label,
              shortcut: choice.shortcut,
              correctAnswer: question.correctAnswer,
            ),
            const SizedBox(height: 10),
          ],
          if (_answerSubmitted) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                question.explanationPl.isNotEmpty
                    ? question.explanationPl
                    : gap.twoSentenceRule,
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('clinic_quiz_next_button'),
                onPressed: _advanceQuizOrFinish,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  _quizIndex + 1 < questions.length
                      ? Icons.arrow_forward_rounded
                      : Icons.verified_rounded,
                ),
                label: Text(
                  _quizIndex + 1 < questions.length
                      ? 'Następne pytanie'
                      : 'Zakończ terapię i odbierz odznakę',
                  style: AppTypography.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnswerOptionButton({
    required AppColorExtension colors,
    required String value,
    required String label,
    required String shortcut,
    required String correctAnswer,
  }) {
    final bool isSelected =
        _selectedAnswer?.toLowerCase() == value.toLowerCase();
    final bool isCorrect =
        correctAnswer.trim().toLowerCase() == value.toLowerCase();

    Color bg = colors.surfaceElevated;
    Color border = colors.border;
    Color textColor = colors.textPrimary;

    if (_answerSubmitted) {
      if (isCorrect) {
        bg = colors.successSurface;
        border = colors.success;
        textColor = colors.success;
      } else if (isSelected) {
        bg = colors.errorSurface;
        border = colors.error;
        textColor = colors.error;
      }
    }

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        key: Key('clinic_quiz_option_$value'),
        onPressed: _answerSubmitted ? null : () => _submitQuizAnswer(value),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          alignment: Alignment.centerLeft,
          backgroundColor: bg,
          foregroundColor: textColor,
          side: BorderSide(color: border, width: _answerSubmitted && (isCorrect || isSelected) ? 2 : 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                shortcut,
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppTypography.bodyLarge.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep3CuredBadge(
    AppColorExtension colors,
    OskMistakeGapCard gap,
  ) {
    return AppCard(
      key: const Key('clinic_step_3_view'),
      padding: const EdgeInsets.all(28),
      borderColor: colors.success.withValues(alpha: 0.45),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.successSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_rounded,
              color: colors.success,
              size: 52,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            key: const Key('clinic_cured_badge'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.successSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.success.withValues(alpha: 0.4)),
            ),
            child: Text(
              '✅ Luka wiedzy wyeliminowana (+${gap.estimatedWordPointGain} pkt do prognozowanego wyniku w WORD)',
              textAlign: TextAlign.center,
              style: AppTypography.titleMedium.copyWith(
                color: colors.success,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Zaliczono $_correctQuizAnswers/${gap.verificationQuestions.length} pytań weryfikacyjnych dla tematu: ${gap.topic.shortLabel}.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('clinic_back_to_list_button'),
              onPressed: _handleBack,
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.list_alt_rounded),
              label: const Text('Wróć do Kart Diagnostycznych Luk'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color surfaceColor;

  const _StatChip({
    required this.label,
    required this.color,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: AppTypography.labelMedium.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
