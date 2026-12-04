import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_exam_protocol_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_integrity_guard_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_internal_exam_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_review_booster_card.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';

/// Ekran przeprowadzania Oficjalnego Egzaminu Wewnętrznego Teoretycznego OSK
/// zgodnego z Ustawą o kierujących pojazdami (32 pytania, 74 pkt, próg 68/74 pkt,
/// brak podpowiedzi i AI Instruktora).
class OskInternalExamScreen extends ConsumerStatefulWidget {
  final OskInternalExamService? service;
  final bool enableAutoTimer;
  final ValueChanged<OskInternalExamAttemptRecord>? onOpenProtocol;
  final void Function(
    OskInternalExamAttemptRecord attempt,
    List<OskDiagnosticCategorySummary> diagnostics,
  )? onOpenDiagnosticReport;

  const OskInternalExamScreen({
    super.key,
    this.service,
    this.enableAutoTimer = true,
    this.onOpenProtocol,
    this.onOpenDiagnosticReport,
  });

  @override
  ConsumerState<OskInternalExamScreen> createState() =>
      _OskInternalExamScreenState();
}

class _OskInternalExamScreenState extends ConsumerState<OskInternalExamScreen>
    with WidgetsBindingObserver {
  late final OskInternalExamService _service;
  late final bool _ownsService;
  late final TextEditingController _pinController;
  late final TextEditingController _nameController;
  late final TextEditingController _pkkController;
  late final TextEditingController _schoolController;
  late final FocusNode _examFocusNode;

  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsService = widget.service == null;
    _service = widget.service ?? OskInternalExamService();
    _service.addListener(_onServiceChanged);
    _service.integrityGuard.addListener(_onIntegrityChanged);

    final OskInternalExamState initial = _service.state;
    _pinController = TextEditingController();
    _nameController = TextEditingController(text: initial.studentFullName);
    _pkkController = TextEditingController(text: initial.pkkNumber);
    _schoolController = TextEditingController(text: initial.oskSchoolName);
    _examFocusNode = FocusNode();

    _syncTicker();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _service.integrityGuard.removeListener(_onIntegrityChanged);
    _service.removeListener(_onServiceChanged);
    if (_ownsService) {
      _service.dispose();
    }
    _pinController.dispose();
    _nameController.dispose();
    _pkkController.dispose();
    _schoolController.dispose();
    _examFocusNode.dispose();
    super.dispose();
  }

  void _onServiceChanged() {
    if (!mounted) return;
    _syncTicker();
    setState(() {});
  }

  void _onIntegrityChanged() {
    if (!mounted) return;
    if (_service.integrityGuard.shouldTerminateExam &&
        _service.state.phase == OskInternalExamPhase.inProgress &&
        !_service.state.isSaving) {
      unawaited(_service.abortDueToIntegrityViolation());
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_service.state.phase != OskInternalExamPhase.inProgress) return;
    _service.integrityGuard.handleAppLifecycleStateChanged(state);
  }

  void _syncTicker() {
    final bool shouldRun = widget.enableAutoTimer &&
        _service.state.phase == OskInternalExamPhase.inProgress;
    if (shouldRun && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        _service.tickSecond();
      });
    } else if (!shouldRun && _ticker != null) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  KeyEventResult _handleExamKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final OskInternalExamState examState = _service.state;
    if (examState.phase != OskInternalExamPhase.inProgress) {
      return KeyEventResult.ignored;
    }
    final QuestionModel? question = examState.currentQuestion;
    if (question == null) return KeyEventResult.ignored;

    final LogicalKeyboardKey key = event.logicalKey;
    final bool isCopyOrCutShortcut = key == LogicalKeyboardKey.copy ||
        key == LogicalKeyboardKey.cut ||
        ((HardwareKeyboard.instance.isControlPressed ||
                HardwareKeyboard.instance.isMetaPressed) &&
            (key == LogicalKeyboardKey.keyC || key == LogicalKeyboardKey.keyX));
    if (isCopyOrCutShortcut) {
      _service.integrityGuard.recordCopyShortcutAttempt();
      return KeyEventResult.handled;
    }

    if (question.isYesNo) {
      if (key == LogicalKeyboardKey.keyT ||
          key == LogicalKeyboardKey.digit1 ||
          key == LogicalKeyboardKey.arrowLeft) {
        HapticService.selectionClick();
        _service.submitAnswer('Tak');
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyN ||
          key == LogicalKeyboardKey.digit2 ||
          key == LogicalKeyboardKey.arrowRight) {
        HapticService.selectionClick();
        _service.submitAnswer('Nie');
        return KeyEventResult.handled;
      }
      if ((key == LogicalKeyboardKey.space ||
              key == LogicalKeyboardKey.enter) &&
          examState.isBasicReadingPhase) {
        _service.skipBasicReadingPhase();
        return KeyEventResult.handled;
      }
    } else {
      if (key == LogicalKeyboardKey.keyA || key == LogicalKeyboardKey.digit1) {
        HapticService.selectionClick();
        _service.submitAnswer('A');
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyB || key == LogicalKeyboardKey.digit2) {
        HapticService.selectionClick();
        _service.submitAnswer('B');
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyC || key == LogicalKeyboardKey.digit3) {
        HapticService.selectionClick();
        _service.submitAnswer('C');
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final AppSettingsState settings = ref.watch(appSettingsProvider);
    final OskInternalExamState examState = _service.state;

    return Scaffold(
      key: const Key('osk_internal_exam_screen'),
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        title: const Text('Oficjalny Egzamin Wewnętrzny OSK'),
        actions: [
          if (examState.phase == OskInternalExamPhase.inProgress)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                key: const Key('osk_exam_finish_early_button'),
                onPressed: examState.isSaving
                    ? null
                    : () async {
                        await _service.finishExam();
                      },
                icon: Icon(Icons.flag_rounded, color: colors.error, size: 18),
                label: Text(
                  'Zakończ egzamin',
                  style: AppTypography.labelLarge.copyWith(color: colors.error),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: switch (examState.phase) {
          OskInternalExamPhase.locked => _buildLockedView(colors),
          OskInternalExamPhase.preExamRegistration =>
            _buildRegistrationView(colors, settings),
          OskInternalExamPhase.inProgress =>
            _buildExamInProgressView(colors, settings, examState),
          OskInternalExamPhase.finished =>
            _buildFinishedView(colors, examState),
        },
      ),
    );
  }

  Widget _buildLockedView(AppColorExtension colors) {
    final String? error = _service.state.errorMessage;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 44,
                  color: colors.warning,
                ),
                const SizedBox(height: 16),
                Text(
                  'Egzamin Wewnętrzny OSK wymaga odblokowania',
                  style: AppTypography.headlineSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'Domyślnie egzamin odblokowuje się automatycznie po zaliczeniu wszystkich 22 modułów wykładowych. Kursanci po wykładach stacjonarnych mogą poprosić instruktora o odblokowanie za pomocą PIN-u.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                TextField(
                  key: const Key('osk_instructor_pin_field'),
                  controller: _pinController,
                  enabled: !_service.state.isVerifyingPin,
                  obscureText: true,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: InputDecoration(
                    labelText: 'Kod / PIN Instruktora OSK',
                    hintText: 'Wpisz 4-cyfrowy PIN ustawiony przez szkołę OSK',
                    counterText: '',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onSubmitted: (String value) {
                    unawaited(_service.unlockWithInstructorPin(value));
                  },
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error,
                    key: const Key('osk_pin_error_text'),
                    style: AppTypography.bodySmall.copyWith(color: colors.error),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    key: const Key('osk_unlock_pin_button'),
                    onPressed: _service.state.isVerifyingPin
                        ? null
                        : () {
                            HapticService.mediumImpact();
                            unawaited(
                              _service.unlockWithInstructorPin(
                                _pinController.text,
                              ),
                            );
                          },
                    icon: _service.state.isVerifyingPin
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.lock_open_rounded),
                    label: Text(
                      _service.state.isVerifyingPin
                          ? 'Weryfikacja PIN-u...'
                          : 'Odblokuj PIN-em Instruktora',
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

  Widget _buildRegistrationView(
    AppColorExtension colors,
    AppSettingsState settings,
  ) {
    final OskInternalExamState examState = _service.state;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.assignment_turned_in_rounded,
                      color: colors.primary,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Potwierdzenie danych do Protokołu OSK',
                        style: AppTypography.headlineSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    'Rygor państwowy WORD: 32 pytania (20 podstawowych + 12 specjalistycznych), suma 74 pkt, próg zaliczenia 68/74 pkt. W trakcie egzaminu podpowiedzi oraz AI Instruktor są wyłączone.',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  key: const Key('osk_exam_student_name_field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Imię i Nazwisko kursanta *',
                    hintText: 'np. Jan Kowalski',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('osk_exam_pkk_field'),
                  controller: _pkkController,
                  keyboardType: TextInputType.number,
                  maxLength: 20,
                  decoration: InputDecoration(
                    labelText: 'Numer PKK (20 cyfr, opcjonalnie)',
                    hintText: '00000000000000000000',
                    counterText: '',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('osk_exam_school_name_field'),
                  controller: _schoolController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Nazwa Szkoły Jazdy (OSK, opcjonalnie)',
                    hintText: 'np. OSK Wzorcowa Szkoła Jazdy',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                if (examState.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    examState.errorMessage!,
                    key: const Key('osk_exam_registration_error'),
                    style: AppTypography.bodySmall.copyWith(color: colors.error),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    key: const Key('osk_exam_start_button'),
                    onPressed: () async {
                      HapticService.mediumImpact();
                      await _service.confirmRegistrationAndStart(
                        studentFullName: _nameController.text,
                        pkkNumber: _pkkController.text,
                        oskSchoolName: _schoolController.text,
                        category: settings.licenseCategory,
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text(
                      'Rozpocznij Oficjalny Egzamin Wewnętrzny',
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

  Widget _buildExamInProgressView(
    AppColorExtension colors,
    AppSettingsState settings,
    OskInternalExamState examState,
  ) {
    final QuestionModel? question = examState.currentQuestion;
    if (question == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final String langCode = settings.language.code;
    final String questionText = question.getQuestion(langCode);
    final List<String> answers = question.getAnswers(langCode);
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return Focus(
      focusNode: _examFocusNode,
      autofocus: true,
      onKeyEvent: _handleExamKeyEvent,
      child: Padding(
        padding: EdgeInsets.all(isDesktop ? 24 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildExamStatusHeader(colors, examState, question),
            if (_service.integrityGuard.activeWarningMessage != null) ...[
              const SizedBox(height: 12),
              _buildIntegrityWarningBanner(
                colors,
                _service.integrityGuard.activeWarningMessage!,
              ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 64,
                          child: _buildMediaAndQuestionPanel(
                            colors,
                            question,
                            questionText,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 36,
                          child: _buildAnswerPanel(
                            colors,
                            examState,
                            question,
                            answers,
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildMediaAndQuestionPanel(
                            colors,
                            question,
                            questionText,
                          ),
                          const SizedBox(height: 16),
                          _buildAnswerPanel(
                            colors,
                            examState,
                            question,
                            answers,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntegrityWarningBanner(
    AppColorExtension colors,
    String message,
  ) {
    return Container(
      key: const Key('osk_exam_integrity_warning_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.warning),
      ),
      child: Row(
        children: [
          Icon(Icons.security_rounded, color: colors.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            key: const Key('osk_exam_integrity_warning_dismiss'),
            onPressed: _service.integrityGuard.dismissWarning,
            icon: Icon(Icons.close_rounded, color: colors.textSecondary, size: 18),
            tooltip: 'Zamknij ostrzeżenie',
          ),
        ],
      ),
    );
  }

  Widget _buildExamStatusHeader(
    AppColorExtension colors,
    OskInternalExamState examState,
    QuestionModel question,
  ) {
    final String partLabel = question.isYesNo
        ? 'CZĘŚĆ PODSTAWOWA (TAK/NIE)'
        : 'CZĘŚĆ SPECJALISTYCZNA (A/B/C)';
    final String phaseLabel = examState.isBasicReadingPhase
        ? 'Zapoznanie z pytaniem'
        : 'Czas na odpowiedź';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Pytanie ${examState.currentQuestionIndex + 1} / ${examState.totalQuestions}',
            key: const Key('osk_exam_question_counter'),
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$partLabel • ${question.points} pkt',
              style: AppTypography.labelMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colors.warningSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Tryb Państwowy (brak podpowiedzi i AI)',
              key: const Key('osk_exam_strict_mode_badge'),
              style: AppTypography.labelSmall.copyWith(color: colors.warning),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: examState.remainingSeconds <= 5
                  ? colors.errorSurface
                  : colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$phaseLabel: ${examState.remainingSeconds} s',
              key: const Key('osk_exam_timer_label'),
              style: AppTypography.titleSmall.copyWith(
                color: examState.remainingSeconds <= 5
                    ? colors.error
                    : colors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaAndQuestionPanel(
    AppColorExtension colors,
    QuestionModel question,
    String questionText,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (question.mediaType != MediaType.none &&
              question.mediaFileName.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ExamMediaViewer(
                  mediaFileName: question.mediaFileName,
                  mediaType: question.mediaType,
                  examMode: true,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            questionText,
            key: const Key('osk_exam_question_text'),
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerPanel(
    AppColorExtension colors,
    OskInternalExamState examState,
    QuestionModel question,
    List<String> answers,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Wybierz odpowiedź',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (examState.isBasicReadingPhase) ...[
            OutlinedButton.icon(
              key: const Key('osk_exam_skip_reading_button'),
              onPressed: _service.skipBasicReadingPhase,
              icon: const Icon(Icons.fast_forward_rounded, size: 18),
              label: const Text('Przejdź do odpowiedzi'),
            ),
            const SizedBox(height: 12),
          ],
          if (question.isYesNo) ...[
            _buildAnswerTile(
              key: const Key('osk_exam_answer_tak'),
              colors: colors,
              badge: 'T',
              label: 'Tak',
              onTap: () => _service.submitAnswer('Tak'),
            ),
            const SizedBox(height: 10),
            _buildAnswerTile(
              key: const Key('osk_exam_answer_nie'),
              colors: colors,
              badge: 'N',
              label: 'Nie',
              onTap: () => _service.submitAnswer('Nie'),
            ),
          ] else ...[
            for (int i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _buildAnswerTile(
                key: Key('osk_exam_answer_${<String>['a', 'b', 'c'][i]}'),
                colors: colors,
                badge: <String>['A', 'B', 'C'][i],
                label: i < answers.length && answers[i].isNotEmpty
                    ? answers[i]
                    : 'Odpowiedź ${<String>['A', 'B', 'C'][i]}',
                onTap: () => _service.submitAnswer(<String>['A', 'B', 'C'][i]),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildAnswerTile({
    required Key key,
    required AppColorExtension colors,
    required String badge,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        key: key,
        onPressed: _service.state.isSaving
            ? null
            : () {
                HapticService.selectionClick();
                onTap();
              },
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          alignment: Alignment.centerLeft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: BorderSide(color: colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge,
                style: AppTypography.labelLarge.copyWith(color: colors.primary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppTypography.bodyLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinishedView(
    AppColorExtension colors,
    OskInternalExamState examState,
  ) {
    final OskInternalExamAttemptRecord? attempt = examState.completedAttempt;
    if (attempt == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final bool passed = attempt.passed;
    final Color statusColor = passed ? colors.success : colors.error;
    final Color surfaceColor =
        passed ? colors.successSurface : colors.errorSurface;
    final List<OskDiagnosticCategorySummary> diagnostics =
        _service.buildDiagnosticSummary();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: statusColor.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  key: Key(
                    passed ? 'osk_exam_passed_banner' : 'osk_exam_failed_banner',
                  ),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    examState.statusBannerText,
                    style: AppTypography.titleMedium.copyWith(
                      color: statusColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '${attempt.score} / ${attempt.maxScore} pkt',
                  key: const Key('osk_exam_final_score'),
                  style: AppTypography.displayMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Wymagane minimum: ${OskInternalExamAttemptRecord.passingPoints} / ${attempt.maxScore} pkt • Zarejestrowano ${attempt.questions.length} pytań',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  OskExamIntegrityGuardService.buildProtocolVerificationSummary(
                    focusLostCount: attempt.focusLostCount,
                    integrityScorePercent: attempt.integrityScorePercent,
                    terminatedByIntegrityGuard:
                        attempt.terminatedByIntegrityGuard,
                  ),
                  key: const Key('osk_exam_integrity_summary'),
                  style: AppTypography.labelMedium.copyWith(
                    color: attempt.focusLostCount == 0 &&
                            !attempt.terminatedByIntegrityGuard
                        ? colors.success
                        : colors.warning,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (attempt.terminatedByIntegrityGuard &&
                    attempt.integrityNote.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    attempt.integrityNote,
                    key: const Key('osk_exam_integrity_termination_note'),
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 22),
                if (passed) ...[
                  SizedBox(
                    height: 50,
                    child: FilledButton(
                      key: const Key('osk_generate_protocol_button'),
                      onPressed: () {
                        if (widget.onOpenProtocol != null) {
                          widget.onOpenProtocol!(attempt);
                          return;
                        }
                        _showProtocolPreviewDialog(colors, examState, attempt);
                      },
                      child: const Text(
                        '📄 Wygeneruj Oficjalny Protokół Egzaminu Wewnętrznego (dla OSK i Starostwa)',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      key: const Key('osk_diagnostic_report_button'),
                      onPressed: () {
                        if (widget.onOpenDiagnosticReport != null) {
                          widget.onOpenDiagnosticReport!(attempt, diagnostics);
                          return;
                        }
                        _showDiagnosticPreviewDialog(colors, diagnostics);
                      },
                      child: const Text(
                        '📊 Raport Diagnostyczny AI dla Twojego Instruktora Jazdy',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  OskSchoolReviewBoosterCard(
                    branding: OskSchoolBrandingRegistry.instance
                        .resolveBranding(
                      schoolName: examState.oskSchoolName,
                    ),
                    studentName: examState.studentFullName.isNotEmpty
                        ? examState.studentFullName
                        : 'Kursant',
                    pkkNumber: examState.pkkNumber,
                    internalExamScore: attempt.score,
                    hasPassedInternalExam: passed,
                  ),
                ] else ...[
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      key: const Key('osk_exam_retry_button'),
                      onPressed: _service.resetForNewAttempt,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Rozpocznij nowe podejście'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showProtocolPreviewDialog(
    AppColorExtension colors,
    OskInternalExamState examState,
    OskInternalExamAttemptRecord attempt,
  ) {
    final Map<int, QuestionModel> questionMap = <int, QuestionModel>{
      if (examState.sheet != null)
        for (final QuestionModel q in examState.sheet!.questions) q.id: q,
    };
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => OskExamProtocolScreen(
          progress: OskStudentCourseProgress(
            studentFullName: examState.studentFullName,
            pkkNumber: examState.pkkNumber,
            oskSchoolName: examState.oskSchoolName,
            moduleQuizBestScores: const <int, int>{},
          ),
          attempt: attempt,
          category: examState.category,
          questionsById: questionMap,
        ),
      ),
    );
  }

  void _showDiagnosticPreviewDialog(
    AppColorExtension colors,
    List<OskDiagnosticCategorySummary> diagnostics,
  ) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Raport Diagnostyczny AI dla Instruktora Jazdy'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final OskDiagnosticCategorySummary item in diagnostics)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '• ${item.categoryName}: ${item.correctAnswers}/${item.totalQuestions} poprawnych (stracone pkt: ${item.lostPoints})',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
          ],
        );
      },
    );
  }
}
