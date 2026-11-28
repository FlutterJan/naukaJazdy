import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/exam/widgets/exam_keyboard_shortcuts_controller.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_module_quiz_selector.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_pedagogical_widgets.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/related_road_signs_strip.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';

/// Pojedyncza udzielona odpowiedź w teście kontrolnym modułu OSK.
@immutable
class OskCheckpointAnswerRecord {
  final int questionIndex;
  final QuestionModel question;
  final int selectedOption;
  final String selectedAnswerLabel;
  final String correctAnswerLabel;
  final bool isCorrect;

  const OskCheckpointAnswerRecord({
    required this.questionIndex,
    required this.question,
    required this.selectedOption,
    required this.selectedAnswerLabel,
    required this.correctAnswerLabel,
    required this.isCorrect,
  });
}

/// Fasada kompatybilności delegująca dobór 12 pytań modułowych do [OskModuleQuizSelector].
class OskCheckpointQuizSelector {
  const OskCheckpointQuizSelector._();

  static const int defaultQuestionCount =
      OskModuleQuizSelector.defaultQuestionCount;

  static List<QuestionModel> selectQuestionsForModule({
    required OskModule module,
    required QuestionRepository questionRepository,
    required ProgressRepository progressRepository,
    required String licenseCode,
    QuestionSignLinkerService? signLinkerService,
    int count = defaultQuestionCount,
    Set<int> excludeQuestionIds = const <int>{},
    math.Random? random,
  }) {
    return OskModuleQuizSelector.selectQuestionsForModule(
      module: module,
      questionRepository: questionRepository,
      progressRepository: progressRepository,
      licenseCode: licenseCode,
      signLinkerService: signLinkerService,
      count: count,
      excludeQuestionIds: excludeQuestionIds,
      random: random,
    );
  }
}

/// Ekran Testu Kontrolnego Modułu OSK (12 pytań, próg zaliczenia min. 80%, czyli min. 10/12).
///
/// Po zaliczeniu zapisuje wynik w [OskCourseRepository], odblokowuje kolejny moduł
/// i umożliwia bezpośrednie przejście do następnego wykładu.
class OskModuleCheckpointQuizScreen extends ConsumerStatefulWidget {
  final OskModule module;
  final OskModule? nextModule;
  final OskCourseRepository? oskCourseRepository;
  final QuestionRepository? questionRepository;
  final ProgressRepository? progressRepository;
  final RoadSignRepository? roadSignRepository;
  final List<QuestionModel>? overrideQuestions;
  final int questionCount;
  final ValueChanged<OskModule>? onOpenNextModule;
  final VoidCallback? onBackToLectureSlides;
  final ValueChanged<int>? onBackToSlideIndex;
  final math.Random? random;

  const OskModuleCheckpointQuizScreen({
    super.key,
    required this.module,
    this.nextModule,
    this.oskCourseRepository,
    this.questionRepository,
    this.progressRepository,
    this.roadSignRepository,
    this.overrideQuestions,
    this.questionCount = OskModuleQuizSelector.defaultQuestionCount,
    this.onOpenNextModule,
    this.onBackToLectureSlides,
    this.onBackToSlideIndex,
    this.random,
  });

  @override
  ConsumerState<OskModuleCheckpointQuizScreen> createState() =>
      _OskModuleCheckpointQuizScreenState();
}

class _OskModuleCheckpointQuizScreenState
    extends ConsumerState<OskModuleCheckpointQuizScreen> {
  late final OskCourseRepository _oskCourseRepository;
  late final QuestionRepository _questionRepository;
  late final ProgressRepository _progressRepository;
  late final RoadSignRepository _roadSignRepository;

  final FocusNode _keyboardFocusNode = FocusNode(
    debugLabel: 'osk_checkpoint_quiz_focus',
  );
  final ScrollController _scrollController = ScrollController();

  late final ExamKeyboardShortcutsController _keyboardController;

  List<QuestionModel> _questions = const <QuestionModel>[];
  final List<OskCheckpointAnswerRecord> _answerRecords =
      <OskCheckpointAnswerRecord>[];
  Set<int> _previousAttemptQuestionIds = <int>{};

  bool _isLoading = true;
  String? _loadError;
  int _currentIndex = 0;
  int? _selectedOption;
  bool _isCompleted = false;
  bool _scorePersistedForAttempt = false;
  int _mediaPlayTrigger = 0;

  @override
  void initState() {
    super.initState();
    _oskCourseRepository =
        widget.oskCourseRepository ?? OskCourseRepository.instance;
    _questionRepository =
        widget.questionRepository ?? QuestionRepository.instance;
    _progressRepository =
        widget.progressRepository ?? ProgressRepository.instance;
    _roadSignRepository =
        widget.roadSignRepository ?? RoadSignRepository.instance;

    _keyboardController = ExamKeyboardShortcutsController(
      isYesNo: true,
      canSelectAnswer: true,
      isStudyMode: true,
      onSelectOption: _handleAnswerSelected,
      onAdvanceOrSubmit: _handleAdvancePressed,
      onToggleAiInstructor: _openAiInstructorForCurrent,
      onReplayVideo: () {
        if (!mounted) return;
        setState(() => _mediaPlayTrigger++);
      },
    );

    unawaited(_initializeQuiz());
  }

  @override
  void dispose() {
    _keyboardController.dispose();
    _keyboardFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String get _activeLicenseCode {
    try {
      return ref.read(appSettingsProvider).licenseCategory.code;
    } catch (_) {
      return 'B';
    }
  }

  String get _activeLanguageCode {
    try {
      return ref.read(appSettingsProvider).language.code;
    } catch (_) {
      return 'pl';
    }
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  OskModule? get _resolvedNextModule {
    if (widget.nextModule != null) {
      return widget.nextModule;
    }
    final int nextNum = widget.module.moduleNumber + 1;
    if (nextNum > OskCourseCurriculumModel.totalModulesCount) {
      return null;
    }
    return _oskCourseRepository.curriculum.moduleByNumber(nextNum) ??
        OskCourseCurriculumCatalog.fullCategoryBCurriculum
            .moduleByNumber(nextNum);
  }

  Future<void> _initializeQuiz({bool isRetry = false}) async {
    if (widget.overrideQuestions != null) {
      final List<QuestionModel> provided = List<QuestionModel>.from(
        widget.overrideQuestions!,
      );
      if (isRetry && provided.length > 1) {
        provided.shuffle(widget.random ?? math.Random());
      }
      if (!mounted) return;
      setState(() {
        _questions = List<QuestionModel>.unmodifiable(provided);
        _resetAttemptState();
        _isLoading = false;
        _loadError = null;
      });
      _syncKeyboardController();
      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      if (!_questionRepository.isInitialized) {
        await _questionRepository.ensureInitialized();
      }
      if (!_progressRepository.isInitialized) {
        await _progressRepository.ensureInitialized();
      }
      if (!_roadSignRepository.isInitialized) {
        unawaited(_roadSignRepository.ensureInitialized());
      }

      final List<QuestionModel> picked =
          OskModuleQuizSelector.selectQuestionsForModule(
        module: widget.module,
        questionRepository: _questionRepository,
        progressRepository: _progressRepository,
        licenseCode: _activeLicenseCode,
        signLinkerService:
            QuestionSignLinkerService.withRepository(_roadSignRepository),
        count: widget.questionCount,
        excludeQuestionIds:
            isRetry ? _previousAttemptQuestionIds : const <int>{},
        random: widget.random,
      );

      if (!mounted) return;
      setState(() {
        _questions = picked;
        _resetAttemptState();
        _isLoading = false;
      });
      _syncKeyboardController();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Nie udało się wczytać pytań testu kontrolnego: $error';
      });
    }
  }

  void _resetAttemptState() {
    _answerRecords.clear();
    _currentIndex = 0;
    _selectedOption = null;
    _isCompleted = false;
    _scorePersistedForAttempt = false;
    _mediaPlayTrigger = 0;
    _keyboardController.resetAdvanceDebounce();
  }

  QuestionModel? get _currentQuestion {
    if (_questions.isEmpty ||
        _currentIndex < 0 ||
        _currentIndex >= _questions.length) {
      return null;
    }
    return _questions[_currentIndex];
  }

  void _syncKeyboardController() {
    final QuestionModel? question = _currentQuestion;
    _keyboardController.isYesNo = question?.isYesNo ?? true;
    _keyboardController.canSelectAnswer =
        !_isLoading && !_isCompleted && _selectedOption == null;
  }

  int _correctOptionFor(QuestionModel question) {
    if (question.isYesNo) {
      return question.correctAnswer.trim() == 'Tak' ? 2 : 1;
    }
    return switch (question.correctAnswer.trim().toUpperCase()) {
      'A' => 1,
      'B' => 2,
      'C' => 3,
      _ => 1,
    };
  }

  String _labelForOption(
    QuestionModel question,
    int option,
    String languageCode,
  ) {
    if (question.isYesNo) {
      return option == 2 ? 'Tak' : 'Nie';
    }
    final List<String> answers = question.getAnswers(languageCode);
    final int idx = option - 1;
    final String letter = switch (option) {
      1 => 'A',
      2 => 'B',
      3 => 'C',
      _ => '',
    };
    if (idx >= 0 && idx < answers.length && answers[idx].isNotEmpty) {
      return '$letter. ${answers[idx]}';
    }
    return letter;
  }

  String _rawAnswerCodeForOption(QuestionModel question, int option) {
    if (question.isYesNo) {
      return option == 2 ? 'Tak' : 'Nie';
    }
    return switch (option) {
      1 => 'A',
      2 => 'B',
      3 => 'C',
      _ => '',
    };
  }

  void _handleAnswerSelected(int option) {
    if (_isLoading || _isCompleted || _selectedOption != null) {
      return;
    }
    final QuestionModel? question = _currentQuestion;
    if (question == null) return;

    final int correctOption = _correctOptionFor(question);
    final bool isCorrect = option == correctOption;
    final String langCode = _activeLanguageCode;

    if (isCorrect) {
      HapticService.lightImpact();
    } else {
      HapticService.heavyImpact();
    }

    final OskCheckpointAnswerRecord record = OskCheckpointAnswerRecord(
      questionIndex: _currentIndex,
      question: question,
      selectedOption: option,
      selectedAnswerLabel: _labelForOption(question, option, langCode),
      correctAnswerLabel: _labelForOption(question, correctOption, langCode),
      isCorrect: isCorrect,
    );

    setState(() {
      _selectedOption = option;
      _answerRecords.add(record);
    });
    _syncKeyboardController();

    if (_progressRepository.isInitialized) {
      unawaited(
        _progressRepository.recordQuestionAnswer(
          licenseCode: _activeLicenseCode,
          questionId: question.id,
          isCorrect: isCorrect,
        ),
      );
    }
  }

  Future<void> _handleAdvancePressed() async {
    if (_isLoading || _isCompleted || _selectedOption == null) {
      return;
    }

    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _mediaPlayTrigger = 0;
      });
      _syncKeyboardController();
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      return;
    }

    await _finishQuiz();
  }

  Future<void> _finishQuiz() async {
    if (_isCompleted) return;

    final int scorePercent = _calculateScorePercent();
    _previousAttemptQuestionIds =
        _questions.map((QuestionModel q) => q.id).toSet();

    setState(() {
      _isCompleted = true;
    });
    _syncKeyboardController();

    if (!_scorePersistedForAttempt) {
      _scorePersistedForAttempt = true;
      await _oskCourseRepository.recordModuleQuizScore(
        widget.module.moduleNumber,
        scorePercent,
      );
    }
  }

  int _calculateScorePercent() {
    if (_questions.isEmpty) return 0;
    final int correctCount =
        _answerRecords.where((OskCheckpointAnswerRecord r) => r.isCorrect).length;
    return ((correctCount / _questions.length) * 100).round();
  }

  void _openAiInstructorForCurrent() {
    final QuestionModel? question = _currentQuestion;
    if (question == null || _selectedOption == null) return;
    _openAiInstructorForQuestion(
      question,
      userAnswer: _rawAnswerCodeForOption(question, _selectedOption!),
    );
  }

  void _openAiInstructorForQuestion(
    QuestionModel question, {
    String? userAnswer,
  }) {
    unawaited(
      showAiInstructorSheet(
        context,
        questionContext: AiQuestionContext.fromQuestionModel(
          question,
          languageCode: _activeLanguageCode,
          userAnswer: userAnswer,
          licenseCode: _activeLicenseCode,
        ),
      ),
    );
  }

  Future<void> _handleRetryWithNewQuestions() async {
    HapticService.selectionClick();
    await _initializeQuiz(isRetry: true);
  }

  void _handleBackToSlides() {
    HapticService.selectionClick();
    if (widget.onBackToLectureSlides != null) {
      widget.onBackToLectureSlides!.call();
      return;
    }
    Navigator.of(context).maybePop(false);
  }

  void _handleBackToTopicSlide(int slideIndex) {
    HapticService.selectionClick();
    if (widget.onBackToSlideIndex != null) {
      widget.onBackToSlideIndex!.call(slideIndex);
      return;
    }
    final int safeIndex = widget.module.slides.isEmpty
        ? 0
        : slideIndex.clamp(0, widget.module.slides.length - 1);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OskLecturePlayerScreen(
          module: widget.module,
          initialSlideIndex: safeIndex,
          repository: _oskCourseRepository,
        ),
      ),
    );
  }

  void _handleOpenNextModule(OskModule nextModule) {
    HapticService.mediumImpact();
    if (widget.onOpenNextModule != null) {
      widget.onOpenNextModule!.call(nextModule);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OskLecturePlayerScreen(
          module: nextModule,
          repository: _oskCourseRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double width = MediaQuery.sizeOf(context).width;
    final bool isDesktop =
        width >= ExamKeyboardShortcutsController.wideScreenBreakpoint;

    return ExamKeyboardListener(
      isYesNo: _currentQuestion?.isYesNo ?? true,
      canSelectAnswer: !_isLoading && !_isCompleted && _selectedOption == null,
      isStudyMode: true,
      onSelectOption: _handleAnswerSelected,
      onAdvanceOrSubmit: _handleAdvancePressed,
      onToggleAiInstructor: _openAiInstructorForCurrent,
      controller: _keyboardController,
      focusNode: _keyboardFocusNode,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.card,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            key: const Key('checkpoint_back_button'),
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Wróć do slajdów wykładu',
            onPressed: _handleBackToSlides,
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Test kontrolny • Moduł ${widget.module.moduleNumber}',
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                widget.module.titlePl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              key: const Key('checkpoint_open_cheatsheet_button'),
              tooltip: 'Pigułka i przykłady modułu',
              icon: Icon(Icons.bolt_rounded, color: colors.primary),
              onPressed: () => showOskModuleCheatSheetModal(
                context,
                module: widget.module,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Próg: ${widget.module.passingQuizScorePercent}%',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: _buildBody(context, isDesktop: isDesktop),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, {required bool isDesktop}) {
    final colors = context.appColors;

    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: colors.primary),
            const SizedBox(height: 16),
            Text(
              'Losowanie zestawu 10 pytań WORD...',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (_loadError != null || _questions.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded, size: 48, color: colors.error),
                const SizedBox(height: 12),
                Text(
                  _loadError ?? 'Brak pytań przypisanych do tego modułu.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _handleBackToSlides,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Wróć do slajdów wykładu'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_isCompleted) {
      return _buildSummaryView(context, isDesktop: isDesktop);
    }

    return _buildQuestionView(context, isDesktop: isDesktop);
  }

  Widget _buildQuestionView(BuildContext context, {required bool isDesktop}) {
    final colors = context.appColors;
    final QuestionModel question = _currentQuestion!;
    final String langCode = _activeLanguageCode;
    final int correctCount = _answerRecords
        .where((OskCheckpointAnswerRecord r) => r.isCorrect)
        .length;
    final double progressValue =
        (_currentIndex + (_selectedOption != null ? 1 : 0)) / _questions.length;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 16,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: colors.card,
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'Pytanie ${_currentIndex + 1} z ${_questions.length}',
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Poprawne: $correctCount/${_answerRecords.length}',
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progressValue),
                      duration: _reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      builder: (_, double val, __) => LinearProgressIndicator(
                        value: val,
                        minHeight: 8,
                        backgroundColor: colors.surfaceElevated,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(colors.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.all(isDesktop ? 28 : 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: isDesktop
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: _buildQuestionPromptCard(
                              context,
                              question: question,
                              langCode: langCode,
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 5,
                            child: _buildAnswersAndFeedbackColumn(
                              context,
                              question: question,
                              langCode: langCode,
                              showKeyboardHints: true,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildQuestionPromptCard(
                            context,
                            question: question,
                            langCode: langCode,
                          ),
                          const SizedBox(height: 16),
                          _buildAnswersAndFeedbackColumn(
                            context,
                            question: question,
                            langCode: langCode,
                            showKeyboardHints: false,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionPromptCard(
    BuildContext context, {
    required QuestionModel question,
    required String langCode,
  }) {
    final colors = context.appColors;
    final String questionText = question.getQuestion(langCode);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${question.points} pkt',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (question.thematicCategory.trim().isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    question.thematicCategory,
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (question.mediaType != MediaType.none &&
              question.mediaFileName.trim().isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ExamMediaViewer(
                  mediaFileName: question.mediaFileName,
                  mediaType: question.mediaType,
                  autoPlay: true,
                  playTrigger: _mediaPlayTrigger,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            questionText,
            style: AppTypography.headlineSmall.copyWith(
              color: colors.textPrimary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswersAndFeedbackColumn(
    BuildContext context, {
    required QuestionModel question,
    required String langCode,
    required bool showKeyboardHints,
  }) {
    final bool hasAnswered = _selectedOption != null;
    final int correctOption = _correctOptionFor(question);

    final List<({int option, String shortcut, String text})> options =
        question.isYesNo
            ? const <({int option, String shortcut, String text})>[
                (option: 2, shortcut: 'T', text: 'TAK'),
                (option: 1, shortcut: 'N', text: 'NIE'),
              ]
            : <({int option, String shortcut, String text})>[
                for (int i = 0; i < 3; i++)
                  (
                    option: i + 1,
                    shortcut: ['A', 'B', 'C'][i],
                    text: _labelForOption(question, i + 1, langCode),
                  ),
              ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in options) ...[
          _AnswerOptionTile(
            key: Key('checkpoint_option_${item.option}'),
            label: item.text,
            shortcutKey: showKeyboardHints ? item.shortcut : null,
            isSelected: _selectedOption == item.option,
            isCorrect: hasAnswered && item.option == correctOption,
            isWrongSelected:
                hasAnswered && _selectedOption == item.option && item.option != correctOption,
            isDisabled: hasAnswered,
            reduceMotion: _reduceMotion,
            onTap: () => _handleAnswerSelected(item.option),
          ),
          const SizedBox(height: 10),
        ],
        if (hasAnswered) ...[
          const SizedBox(height: 6),
          _buildFeedbackCard(
            context,
            question: question,
            langCode: langCode,
            isCorrect: _selectedOption == correctOption,
            correctLabel: _labelForOption(question, correctOption, langCode),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              key: const Key('checkpoint_next_button'),
              onPressed: _handleAdvancePressed,
              icon: Icon(
                _currentIndex < _questions.length - 1
                    ? Icons.arrow_forward_rounded
                    : Icons.fact_check_rounded,
              ),
              label: Text(
                _currentIndex < _questions.length - 1
                    ? 'Następne pytanie'
                    : 'Zakończ test i zobacz wynik',
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFeedbackCard(
    BuildContext context, {
    required QuestionModel question,
    required String langCode,
    required bool isCorrect,
    required String correctLabel,
  }) {
    final colors = context.appColors;
    final Color accent = isCorrect ? colors.success : colors.error;
    final Color surface = isCorrect ? colors.successSurface : colors.errorSurface;
    final String explanation = question.explanationPl.trim();
    final int matchedSlideIdx = widget.module.slides.isEmpty
        ? -1
        : OskModuleQuizSelector.findBestMatchingSlideIndex(
            module: widget.module,
            question: question,
            signLinkerService:
                QuestionSignLinkerService.withRepository(_roadSignRepository),
          );
    final OskLessonSlide? matchedSlide =
        matchedSlideIdx >= 0 && matchedSlideIdx < widget.module.slides.length
            ? widget.module.slides[matchedSlideIdx]
            : null;

    return Container(
      key: const Key('checkpoint_feedback_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  color: accent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isCorrect
                        ? 'Poprawna odpowiedź!'
                        : 'Błędna odpowiedź — poprawna to: $correctLabel',
                    style: AppTypography.titleSmall.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (explanation.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              explanation,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textPrimary,
                height: 1.45,
              ),
            ),
          ],
          if (matchedSlide != null) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('checkpoint_matched_slide_rule_box'),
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
                    '💡 Złota zasada ze Slajdu ${matchedSlideIdx + 1}: ${matchedSlide.titlePl}',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    matchedSlide.keyRuleHighlightPl,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      height: 1.42,
                    ),
                  ),
                  if ((matchedSlide.practicalExamplePl ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '🚗 W praktyce: ${matchedSlide.practicalExamplePl!.trim()}',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          RelatedRoadSignsStrip.fromQuestion(
            question: question,
            languageCode: langCode,
            repository: _roadSignRepository,
          ),
          const SizedBox(height: 12),
          AskAiInstructorButton(
            key: const Key('checkpoint_ask_ai_button'),
            onPressed: _openAiInstructorForCurrent,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryView(BuildContext context, {required bool isDesktop}) {
    final colors = context.appColors;
    final int correctCount = _answerRecords
        .where((OskCheckpointAnswerRecord r) => r.isCorrect)
        .length;
    final int totalCount = _questions.length;
    final int scorePercent = _calculateScorePercent();
    final bool passed = scorePercent >= widget.module.passingQuizScorePercent;
    final OskModule? nextModule = _resolvedNextModule;
    final List<OskCheckpointAnswerRecord> wrongRecords = _answerRecords
        .where((OskCheckpointAnswerRecord r) => !r.isCorrect)
        .toList(growable: false);
    final QuestionSignLinkerService signLinker =
        QuestionSignLinkerService.withRepository(_roadSignRepository);
    final List<OskMistakeTopicGroup> mistakeBreakdown =
        OskModuleQuizSelector.buildMistakeTopicBreakdown(
      module: widget.module,
      wrongQuestions: wrongRecords
          .map((OskCheckpointAnswerRecord r) => r.question)
          .toList(growable: false),
      signLinkerService: signLinker,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 32 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                key: Key(
                  passed
                      ? 'checkpoint_summary_passed'
                      : 'checkpoint_summary_failed',
                ),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: (passed ? colors.success : colors.error)
                        .withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: passed
                            ? colors.successSurface
                            : colors.errorSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        passed
                            ? Icons.verified_rounded
                            : Icons.replay_circle_filled_rounded,
                        size: 38,
                        color: passed ? colors.success : colors.error,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      passed
                          ? (nextModule != null
                              ? '🎉 Moduł ${widget.module.moduleNumber} Zaliczony! Odblokowano Moduł ${nextModule.moduleNumber}'
                              : '🎉 Moduł ${widget.module.moduleNumber} Zaliczony! Ukończono wszystkie moduły kursu')
                          : 'Test kontrolny niezaliczony ($scorePercent%)',
                      textAlign: TextAlign.center,
                      style: AppTypography.headlineSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Wynik: $correctCount / $totalCount ($scorePercent%) • Wymagane minimum: ${widget.module.passingQuizScorePercent}%',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLarge.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (passed) ...[
                      if (nextModule != null)
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton.icon(
                            key: const Key('checkpoint_next_module_button'),
                            onPressed: () => _handleOpenNextModule(nextModule),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(
                              'Przejdź do Modułu ${nextModule.moduleNumber}: ${nextModule.titlePl}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          key: const Key('checkpoint_back_to_slides_button'),
                          onPressed: _handleBackToSlides,
                          icon: const Icon(Icons.menu_book_rounded),
                          label: const Text('Wróć do slajdów wykładu'),
                        ),
                      ),
                    ] else ...[
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          key: const Key('checkpoint_retry_button'),
                          onPressed: _handleRetryWithNewQuestions,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text(
                            'Spróbuj ponownie z nowym zestawem pytań',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          key: const Key('checkpoint_back_to_slides_button'),
                          onPressed: _handleBackToSlides,
                          icon: const Icon(Icons.menu_book_rounded),
                          label: const Text('Wróć do slajdów wykładu'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (wrongRecords.isNotEmpty) ...[
                const SizedBox(height: 24),
                if (mistakeBreakdown.isNotEmpty) ...[
                  _MistakeTopicBreakdownCard(
                    groups: mistakeBreakdown,
                    totalWrongCount: wrongRecords.length,
                    onBackToSlide: _handleBackToTopicSlide,
                  ),
                  const SizedBox(height: 20),
                ],
                Text(
                  'Pytania wymagające powtórzenia (${wrongRecords.length})',
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                for (final OskCheckpointAnswerRecord record in wrongRecords) ...[
                  () {
                    final int matchedSlideIndex =
                        OskModuleQuizSelector.findBestMatchingSlideIndex(
                      module: widget.module,
                      question: record.question,
                      signLinkerService: signLinker,
                    );
                    final OskLessonSlide? matchedSlide =
                        widget.module.slides.isEmpty
                            ? null
                            : widget.module.slides[matchedSlideIndex];
                    return _WrongAnswerReviewCard(
                      record: record,
                      languageCode: _activeLanguageCode,
                      roadSignRepository: _roadSignRepository,
                      matchedSlideIndex: matchedSlideIndex,
                      matchedSlideTitle: matchedSlide?.titlePl,
                      onBackToTopicSlide: matchedSlide == null
                          ? null
                          : () => _handleBackToTopicSlide(matchedSlideIndex),
                      onAskAi: () => _openAiInstructorForQuestion(
                        record.question,
                        userAnswer: _rawAnswerCodeForOption(
                          record.question,
                          record.selectedOption,
                        ),
                      ),
                    );
                  }(),
                  const SizedBox(height: 12),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerOptionTile extends StatefulWidget {
  final String label;
  final String? shortcutKey;
  final bool isSelected;
  final bool isCorrect;
  final bool isWrongSelected;
  final bool isDisabled;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _AnswerOptionTile({
    super.key,
    required this.label,
    required this.shortcutKey,
    required this.isSelected,
    required this.isCorrect,
    required this.isWrongSelected,
    required this.isDisabled,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_AnswerOptionTile> createState() => _AnswerOptionTileState();
}

class _AnswerOptionTileState extends State<_AnswerOptionTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    Color backgroundColor = colors.card;
    Color borderColor = _isHovered && !widget.isDisabled
        ? colors.primary
        : colors.border;
    Color textColor = colors.textPrimary;

    if (widget.isCorrect) {
      backgroundColor = colors.successSurface;
      borderColor = colors.success;
      textColor = colors.success;
    } else if (widget.isWrongSelected) {
      backgroundColor = colors.errorSurface;
      borderColor = colors.error;
      textColor = colors.error;
    } else if (widget.isSelected) {
      backgroundColor = colors.primary.withValues(alpha: 0.12);
      borderColor = colors.primary;
      textColor = colors.primary;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Semantics(
        button: true,
        selected: widget.isSelected,
        label: widget.label,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: widget.isDisabled ? null : widget.onTap,
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: widget.reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  width: widget.isCorrect || widget.isWrongSelected ? 1.8 : 1.2,
                ),
              ),
              child: Row(
                children: [
                  if (widget.shortcutKey != null) ...[
                    KeyboardShortcutKeyBadge(
                      label: widget.shortcutKey!,
                      inverted: widget.isSelected,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      widget.label,
                      style: AppTypography.titleSmall.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (widget.isCorrect)
                    Icon(Icons.check_circle_rounded, color: colors.success)
                  else if (widget.isWrongSelected)
                    Icon(Icons.cancel_rounded, color: colors.error),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MistakeTopicBreakdownCard extends StatelessWidget {
  final List<OskMistakeTopicGroup> groups;
  final int totalWrongCount;
  final ValueChanged<int> onBackToSlide;

  const _MistakeTopicBreakdownCard({
    required this.groups,
    required this.totalWrongCount,
    required this.onBackToSlide,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      key: const Key('checkpoint_mistake_breakdown_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics_outlined, color: colors.warning, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Rozkład błędnych pytań według tematów modułu ($totalWrongCount)',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < groups.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceElevated.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Slajd ${groups[i].slideIndex + 1}: ${groups[i].slide.titlePl}',
                          style: AppTypography.labelLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Błędnych pytań: ${groups[i].questions.length} z $totalWrongCount',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    key: Key(
                      'checkpoint_breakdown_slide_button_${groups[i].slideIndex}',
                    ),
                    onPressed: () => onBackToSlide(groups[i].slideIndex),
                    icon: const Icon(Icons.menu_book_rounded, size: 18),
                    label: const Text('Wróć do konkretnego slajdu z tym tematem'),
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

class _WrongAnswerReviewCard extends StatelessWidget {
  final OskCheckpointAnswerRecord record;
  final String languageCode;
  final RoadSignRepository roadSignRepository;
  final int? matchedSlideIndex;
  final String? matchedSlideTitle;
  final VoidCallback? onBackToTopicSlide;
  final VoidCallback onAskAi;

  const _WrongAnswerReviewCard({
    required this.record,
    required this.languageCode,
    required this.roadSignRepository,
    this.matchedSlideIndex,
    this.matchedSlideTitle,
    this.onBackToTopicSlide,
    required this.onAskAi,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String explanation = record.question.explanationPl.trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pytanie ${record.questionIndex + 1}: ${record.question.getQuestion(languageCode)}',
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.errorSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Twoja odpowiedź: ${record.selectedAnswerLabel}',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.successSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Poprawna: ${record.correctAnswerLabel}',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (explanation.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              explanation,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
          RelatedRoadSignsStrip.fromQuestion(
            question: record.question,
            languageCode: languageCode,
            repository: roadSignRepository,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AskAiInstructorButton.compact(onPressed: onAskAi),
              if (onBackToTopicSlide != null)
                OutlinedButton.icon(
                  key: Key(
                    'checkpoint_back_to_topic_slide_${record.question.id}',
                  ),
                  onPressed: onBackToTopicSlide,
                  icon: const Icon(Icons.slideshow_rounded, size: 18),
                  label: Text(
                    matchedSlideIndex != null && matchedSlideTitle != null
                        ? 'Wróć do konkretnego slajdu z tym tematem (${matchedSlideIndex! + 1})'
                        : 'Wróć do konkretnego slajdu z tym tematem',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
