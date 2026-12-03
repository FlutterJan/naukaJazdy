import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/accessibility/pjm_and_dyslexia_support.dart';
import 'package:nauka_jazdy/core/localization/multilingual_question_explanation_service.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/adaptive_layout.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/services/exam_media_preloader_service.dart';
import 'package:nauka_jazdy/features/exam/widgets/exam_keyboard_shortcuts_controller.dart';
import 'package:nauka_jazdy/features/knowledge/services/legal_article_citation_resolver.dart';
import 'package:nauka_jazdy/features/learning/session_summary_screen.dart';
import 'package:nauka_jazdy/features/osk/data/osk_module_pedagogy_booster_catalog.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_lecturer_note_widgets.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_lecturer_note_override_service.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/related_road_signs_strip.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/shared/widgets/question_accessibility_controls.dart';
import 'package:nauka_jazdy/shared/widgets/question_report_sheet.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wsteczny alias zachowujący pełną kompatybilność z istniejącym kodem i testami.
typedef Question = QuestionScreen;

enum _QuestionGridFilter {
  all,
  wrong,
  unseen,
}

/// Nowoczesny ekran nauki działami z licznikiem postępu, wagą punktową WORD,
/// szufladą siatki pytań (`1..N`), obsługą gestu swipe oraz ergonomicznym
/// dolnym paskiem nawigacji (`Poprzednie`, `Wyjaśnij`, `Następne pytanie`).
class QuestionScreen extends StatefulWidget {
  final int kategoriaPrawaJazdy;
  final List<int> index;
  final int akutlanyIndexPyt;
  final int indexKategorii;
  final List<int>? questionIds;
  @visibleForTesting
  final MediaPreloaderService? preloader;
  @visibleForTesting
  final QuestionTtsService? ttsService;
  @visibleForTesting
  final ExamVideoControllerBuilder? videoControllerBuilder;
  @visibleForTesting
  final ExamVideoSurfaceBuilder? videoSurfaceBuilder;
  @visibleForTesting
  final ExamPhotoProviderBuilder? photoProviderBuilder;
  @visibleForTesting
  final AiInstructorService? aiInstructorService;

  const QuestionScreen({
    super.key,
    required this.kategoriaPrawaJazdy,
    required this.index,
    required this.akutlanyIndexPyt,
    required this.indexKategorii,
    this.questionIds,
    this.preloader,
    this.ttsService,
    this.videoControllerBuilder,
    this.videoSurfaceBuilder,
    this.photoProviderBuilder,
    this.aiInstructorService,
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  PageController? _pageController;

  bool _isLoading = true;
  Object? _loadError;

  List<QuestionModel> _questions = const <QuestionModel>[];
  int _currentIndex = 0;

  /// Wybory i błędy w bieżącej sesji nauki kluczowane po `question.id`.
  final Map<int, int> _sessionSelections = <int, int>{};
  final Set<int> _sessionMistakes = <int>{};
  final Map<int, bool> _favoriteOverrides = <int, bool>{};

  bool _completedCategory = false;
  bool _isPjmPipOpen = false;
  int _selectedPjmClipIndex = 0;
  int _videoReplayTrigger = 0;

  String get _licenseCode =>
      UserProgressModel.licenseCodeForIndex(widget.kategoriaPrawaJazdy);

  AppLanguage get _currentAppLanguage => AppLanguage.values[
      T.aktualnyJezyk.clamp(0, AppLanguage.values.length - 1)];

  String get _currentLangCode => _currentAppLanguage.code;

  MediaPreloaderService get _effectivePreloader =>
      widget.preloader ?? MediaPreloaderService.instance;

  QuestionTtsService get _ttsService =>
      widget.ttsService ?? QuestionTtsService.instance;

  @override
  void initState() {
    super.initState();
    OskLecturerNoteOverrideService.instance.ensureInitialized();
    if (QuestionRepository.instance.isInitialized &&
        ProgressRepository.instance.isInitialized) {
      _applyResolvedQuestions();
    } else {
      _initializeRepositories();
    }
  }

  @override
  void dispose() {
    _ttsService.stop();
    if (!_completedCategory && _questions.isNotEmpty) {
      _saveProgressIndex(_currentIndex);
    }
    _effectivePreloader.evictUnusedPreloads();
    _pageController?.dispose();
    super.dispose();
  }

  void _schedulePreloadNext(int currentIndex) {
    if (_questions.isEmpty || currentIndex + 1 >= _questions.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        _effectivePreloader
            .prefetchWindow(
              questions: _questions,
              currentIndex: currentIndex,
              ahead: 3,
              context: context,
            )
            .catchError((_) {}),
      );
      if (widget.preloader == null) {
        unawaited(
          ExamMediaPreloaderService.instance
              .preloadUpcoming(
                context,
                questions: _questions,
                currentIndex: currentIndex,
              )
              .catchError((_) {}),
        );
      }
    });
  }

  Future<void> _initializeRepositories() async {
    try {
      await Future.wait([
        QuestionRepository.instance.ensureInitialized(),
        ProgressRepository.instance.ensureInitialized(),
      ]);
      if (!mounted) return;
      setState(_applyResolvedQuestions);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error;
      });
    }
  }

  void _applyResolvedQuestions() {
    final resolved = _resolveQuestionsList();
    _questions = resolved;
    _currentIndex = resolved.isEmpty
        ? 0
        : widget.akutlanyIndexPyt.clamp(0, resolved.length - 1);
    _pageController?.dispose();
    _pageController = PageController(initialPage: _currentIndex);
    _isLoading = false;
    _loadError = null;
    _schedulePreloadNext(_currentIndex);
  }

  List<QuestionModel> _resolveQuestionsList() {
    final questionRepo = QuestionRepository.instance;
    if (widget.questionIds != null && widget.questionIds!.isNotEmpty) {
      return widget.questionIds!
          .map(questionRepo.getQuestionById)
          .whereType<QuestionModel>()
          .toList(growable: false);
    }

    if (widget.index.isNotEmpty) {
      final categoryQuestions = questionRepo
          .getAllQuestionsForThematicCategory(widget.indexKategorii);
      return <QuestionModel>[
        for (final rowIndex in widget.index)
          if (rowIndex >= 0 && rowIndex < categoryQuestions.length)
            categoryQuestions[rowIndex],
      ];
    }

    return questionRepo.getQuestionsForThematicCategory(
      widget.indexKategorii,
      _licenseCode,
    );
  }

  Future<void> _saveProgressIndex(int indexToSave) async {
    await ProgressRepository.instance.saveLastQuestionIndex(
      widget.indexKategorii,
      widget.kategoriaPrawaJazdy,
      indexToSave,
    );
  }

  void _notifyProgressChanged() {
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(progressRevisionProvider.notifier)
          .bump();
    } catch (_) {
      // Ignorujemy brak ProviderScope w izolowanych testach jednostkowych.
    }
  }

  bool _isSelectionCorrect(
    int selectedValue,
    String correctAnswer,
    bool yesNo,
  ) {
    final normalized = correctAnswer.trim();
    if (yesNo) {
      return (normalized == 'Tak' && selectedValue == 2) ||
          (normalized == 'Nie' && selectedValue == 1);
    }
    return (normalized == 'A' && selectedValue == 1) ||
        (normalized == 'B' && selectedValue == 2) ||
        (normalized == 'C' && selectedValue == 3);
  }

  String? _selectedAnswerLabel(QuestionModel question, int? selectedValue) {
    if (selectedValue == null) return null;
    if (question.isYesNo) {
      return selectedValue == 2 ? 'Tak' : 'Nie';
    }
    return switch (selectedValue) {
      1 => 'A',
      2 => 'B',
      3 => 'C',
      _ => null,
    };
  }

  bool _isQuestionFavorite(QuestionModel question) {
    return _favoriteOverrides[question.id] ??
        ProgressRepository.instance.isQuestionFavorite(
          question.id,
          licenseCode: _licenseCode,
        );
  }

  Future<void> _toggleFavorite(QuestionModel question) async {
    final bool nextFavorite = !_isQuestionFavorite(question);
    if (nextFavorite) {
      HapticService.mediumImpact();
    } else {
      HapticService.lightImpact();
    }
    setState(() {
      _favoriteOverrides[question.id] = nextFavorite;
    });

    await ProgressRepository.instance.setFavorite(
      licenseCode: _licenseCode,
      questionId: question.id,
      isFavorite: nextFavorite,
      explanationHint: question.explanationPl,
    );
    _notifyProgressChanged();
  }

  Future<void> _openAiInstructorFor(QuestionModel question) async {
    _ttsService.stop();
    final bool allowed = await SubscriptionPaywallTriggers.guardFeatureTrial(
      context,
      ProTrialFeature.aiInstructor,
    );
    if (!allowed || !mounted) return;
    final int? selectedValue = _sessionSelections[question.id];
    showAiInstructorSheet(
      context,
      questionContext: AiQuestionContext.fromQuestionModel(
        question,
        languageCode: _currentLangCode,
        userAnswer: _selectedAnswerLabel(question, selectedValue),
        licenseCode: _licenseCode,
      ),
      service: widget.aiInstructorService,
    );
  }

  Future<void> _handleAnswerSelection(
    QuestionModel question,
    int newValue,
  ) async {
    final bool correctChoice = _isSelectionCorrect(
      newValue,
      question.correctAnswer,
      question.isYesNo,
    );
    final bool isFirstSelection = !_sessionSelections.containsKey(question.id);

    setState(() {
      if (isFirstSelection && !correctChoice) {
        _sessionMistakes.add(question.id);
      }
      _sessionSelections[question.id] = newValue;
    });

    if (isFirstSelection) {
      final bool recordedCorrect =
          !_sessionMistakes.contains(question.id) && correctChoice;
      await ProgressRepository.instance.recordQuestionAnswer(
        licenseCode: _licenseCode,
        questionId: question.id,
        isCorrect: recordedCorrect,
      );
      await SubscriptionService.instance.recordLockedCategoryQuestionAnswered(
        categoryIndex: widget.indexKategorii,
        questionId: question.id,
      );
      await _saveProgressIndex(_currentIndex);
      _notifyProgressChanged();
    }
  }

  void _handlePageChanged(int newIndex) {
    if (newIndex == _currentIndex) return;
    if (newIndex > _currentIndex &&
        !SubscriptionService.instance.state
            .canOpenCategory(widget.indexKategorii)) {
      final int revertIndex = _currentIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pageController?.jumpToPage(revertIndex);
        SubscriptionPaywallTriggers.guardLockedCategoryAdvance(
          context,
          widget.indexKategorii,
        );
      });
      return;
    }
    HapticService.selectionClick();
    _ttsService.stop();
    final bool nextHasPjm = newIndex >= 0 &&
        newIndex < _questions.length &&
        _questions[newIndex].hasPjmVideo;
    setState(() {
      _currentIndex = newIndex;
      _selectedPjmClipIndex = 0;
      if (!nextHasPjm) {
        _isPjmPipOpen = false;
      }
    });
    _saveProgressIndex(newIndex);
    _schedulePreloadNext(newIndex);
  }

  void _goToPrevious() {
    if (_currentIndex <= 0) return;
    HapticService.lightImpact();
    final int target = _currentIndex - 1;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    _saveProgressIndex(target);
    if (reduceMotion) {
      _pageController?.jumpToPage(target);
    } else {
      _pageController?.animateToPage(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _goToNext() async {
    if (_questions.isEmpty) return;
    HapticService.lightImpact();
    _ttsService.stop();

    if (_currentIndex >= _questions.length - 1) {
      _completedCategory = true;
      await _saveProgressIndex(0);
      _notifyProgressChanged();
      if (!mounted) return;

      final List<int> wrongIds = <int>[];
      int correctCount = 0;
      final progressRepo = ProgressRepository.instance;
      for (final q in _questions) {
        final bool sessionMistake = _sessionMistakes.contains(q.id);
        final status = progressRepo.getQuestionProgress(_licenseCode, q.id).status;
        if (sessionMistake || status == QuestionStatus.wrong) {
          wrongIds.add(q.id);
        } else if (status == QuestionStatus.correct) {
          correctCount++;
        }
      }
      final int xpEarned = correctCount * 10 + 50;
      final int fullCategoryCount = QuestionRepository.instance.isInitialized
          ? QuestionRepository.instance
              .getQuestionsForThematicCategory(
                widget.indexKategorii,
                _licenseCode,
              )
              .length
          : 0;
      final bool isFullCategoryCompleted = _questions.isNotEmpty &&
          ((widget.questionIds == null || widget.questionIds!.isEmpty) ||
              (fullCategoryCount > 0 &&
                  _questions.length >= fullCategoryCount));

      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.pushReplacement(
          '/learn/congratulations',
          extra: SessionSummaryArgs(
            categoryIndex: widget.indexKategorii,
            licenseIndex: widget.kategoriaPrawaJazdy,
            correctCount: correctCount,
            totalCount: _questions.length,
            wrongQuestionIds: wrongIds,
            xpEarned: xpEarned,
            isFullCategoryCompleted: isFullCategoryCompleted,
          ),
        );
      } else {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => SessionSummaryScreen(
              categoryIndex: widget.indexKategorii,
              licenseIndex: widget.kategoriaPrawaJazdy,
              correctCount: correctCount,
              totalCount: _questions.length,
              wrongQuestionIds: wrongIds,
              xpEarned: xpEarned,
              isFullCategoryCompleted: isFullCategoryCompleted,
            ),
          ),
        );
      }
      return;
    }

    final int target = _currentIndex + 1;
    final bool canAdvance =
        await SubscriptionPaywallTriggers.guardLockedCategoryAdvance(
      context,
      widget.indexKategorii,
    );
    if (!canAdvance || !mounted) return;

    await _saveProgressIndex(target);
    if (!mounted) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _pageController?.jumpToPage(target);
    } else {
      _pageController?.animateToPage(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _jumpToIndex(int targetIndex) {
    if (targetIndex < 0 || targetIndex >= _questions.length) return;
    if (targetIndex == _currentIndex) return;
    HapticService.selectionClick();
    _ttsService.stop();
    final bool nextHasPjm = _questions[targetIndex].hasPjmVideo;
    setState(() {
      _currentIndex = targetIndex;
      _selectedPjmClipIndex = 0;
      if (!nextHasPjm) {
        _isPjmPipOpen = false;
      }
    });
    _pageController?.jumpToPage(targetIndex);
    _saveProgressIndex(targetIndex);
    _schedulePreloadNext(targetIndex);
  }

  Future<void> _handleBackPressed() async {
    HapticService.lightImpact();
    _ttsService.stop();
    if (!_completedCategory && _questions.isNotEmpty) {
      await _saveProgressIndex(_currentIndex);
    }
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/learn');
    }
  }

  Future<void> _openQuestionGridSheet() async {
    if (_questions.isEmpty) return;
    HapticService.lightImpact();
    final int? pickedIndex = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.appColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _QuestionNavigatorSheet(
        questions: _questions,
        currentIndex: _currentIndex,
        licenseCode: _licenseCode,
        categoryTitle: _resolvedCategoryTitle,
        languageCode: _currentLangCode,
      ),
    );
    if (pickedIndex != null && mounted) {
      _jumpToIndex(pickedIndex);
    }
  }

  String get _resolvedCategoryTitle {
    if (widget.indexKategorii >= 0 &&
        widget.indexKategorii < dashboardThematicCategories.length) {
      return T.t(dashboardThematicCategories[widget.indexKategorii]);
    }
    return T.t('Nauka');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _BackIconButton(onPressed: _handleBackPressed),
        ),
        body: Center(
          child: CircularProgressIndicator(color: colors.primary),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _BackIconButton(onPressed: _handleBackPressed),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              '${T.t("Błąd ładowania pytania")}: $_loadError',
              textAlign: TextAlign.center,
              style: AppTypography.bodyLarge.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _BackIconButton(onPressed: _handleBackPressed),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.question_circle,
                  size: 48,
                  color: colors.textSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  T.t('Brak pytań w tym dziale dla wybranej kategorii.'),
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyLarge.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _handleBackPressed,
                  child: Text(T.t('Powrót do menu')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final int total = _questions.length;
    final int safeIndex = _currentIndex.clamp(0, total - 1);
    final QuestionModel currentQuestion = _questions[safeIndex];
    final bool isFavorite = _isQuestionFavorite(currentQuestion);
    final bool hasAnswered =
        (_sessionSelections[currentQuestion.id] ?? 0) != 0;
    final bool isLast = safeIndex >= total - 1;
    final double progressRatio = (safeIndex + 1) / math.max(1, total);

    void openCurrentHint() => showQuestionHintSheet(
          context,
          explanationPl: currentQuestion.explanationPl,
          languageCode: _currentLangCode,
          points: currentQuestion.points,
          localizedExplanation: MultilingualQuestionExplanationService.instance
              .localizedExplanationFor(
            currentQuestion,
            AppLanguage.fromCode(_currentLangCode),
          ),
        );

    return ExamKeyboardListener(
      isYesNo: currentQuestion.isYesNo,
      isStudyMode: true,
      onSelectOption: (choice) =>
          _handleAnswerSelection(currentQuestion, choice),
      onAdvanceOrSubmit: _goToNext,
      onToggleAiInstructor: () => _openAiInstructorFor(currentQuestion),
      onReplayVideo: currentQuestion.mediaType == MediaType.video
          ? () => setState(() => _videoReplayTrigger++)
          : null,
      onHintRequested: openCurrentHint,
      child: Scaffold(
        backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: _BackIconButton(onPressed: _handleBackPressed),
        titleSpacing: 4,
        centerTitle: false,
        title: InkWell(
          onTap: _openQuestionGridSheet,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${T.t('Pytanie')} ${safeIndex + 1} / $total',
                  key: const Key('question_progress_counter'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _resolvedCategoryTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          _QuestionPointsBadge(
            key: const Key('question_points_badge'),
            points: currentQuestion.points,
          ),
          const SizedBox(width: 6),
          _HeaderIconButton(
            key: const Key('question_grid_button'),
            icon: Icons.grid_view_rounded,
            tooltip: T.t('Lista pytań w dziale'),
            color: colors.textPrimary,
            backgroundColor: colors.surfaceElevated,
            borderColor: colors.border,
            onPressed: _openQuestionGridSheet,
          ),
          const SizedBox(width: 6),
          _HeaderIconButton(
            key: const Key('question_favorite_button'),
            icon: isFavorite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            tooltip: T.t('Zapisz do ulubionych'),
            color: isFavorite ? colors.error : colors.textSecondary,
            backgroundColor:
                isFavorite ? colors.errorSurface : colors.surfaceElevated,
            borderColor: isFavorite
                ? colors.error.withValues(alpha: 0.45)
                : colors.border,
            onPressed: () => _toggleFavorite(currentQuestion),
          ),
          const SizedBox(width: 12),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(5),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progressRatio),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            builder: (context, animatedValue, _) {
              return LinearProgressIndicator(
                key: const Key('question_linear_progress'),
                value: animatedValue.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: colors.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
              );
            },
          ),
        ),
      ),
      body: Stack(
        children: [
          PageView.builder(
            key: const Key('question_page_view'),
            controller: _pageController,
            itemCount: total,
            onPageChanged: _handlePageChanged,
            itemBuilder: (context, pageIndex) {
              final QuestionModel question = _questions[pageIndex];
              final int? selectedValue = _sessionSelections[question.id];
              return _QuestionPageBody(
                question: question,
                categoryIndex: widget.indexKategorii,
                languageCode: _currentLangCode,
                selectedValue: selectedValue,
                isSelectionCorrect: selectedValue != null &&
                    _isSelectionCorrect(
                      selectedValue,
                      question.correctAnswer,
                      question.isYesNo,
                    ),
                preloader: _effectivePreloader,
                photoProviderBuilder: widget.photoProviderBuilder,
                ttsService: _ttsService,
                isPjmOpen: _isPjmPipOpen && pageIndex == safeIndex,
                onToggleTts: () {
                  _ttsService.toggleSpeakModel(
                    question: question,
                    language: _currentAppLanguage,
                    includeExplanation: selectedValue != null,
                  );
                },
                onTogglePjm: question.hasPjmVideo
                    ? () {
                        setState(() {
                          _selectedPjmClipIndex = 0;
                          _isPjmPipOpen = !_isPjmPipOpen;
                        });
                      }
                    : null,
                onAskAiInstructor: () => _openAiInstructorFor(question),
                videoReplayTrigger: _videoReplayTrigger,
                onAnswerSelected: (choice) =>
                    _handleAnswerSelection(question, choice),
                onReportIssue: () => showQuestionReportSheet(
                  context,
                  questionId: question.id,
                  licenseCategory: _licenseCode,
                  thematicCategory: question.thematicCategory,
                  languageCode: _currentLangCode,
                  mediaFileName: question.mediaFileName,
                ),
              );
            },
          ),
          if (_isPjmPipOpen && currentQuestion.hasPjmVideo)
            Positioned.fill(
              child: PjmPipOverlay(
                clips: currentQuestion.availablePjmClips,
                selectedIndex: _selectedPjmClipIndex,
                onSelectClip: (clipIdx) =>
                    setState(() => _selectedPjmClipIndex = clipIdx),
                onClose: () => setState(() => _isPjmPipOpen = false),
                preloader: _effectivePreloader,
                videoControllerBuilder: widget.videoControllerBuilder,
                videoSurfaceBuilder: widget.videoSurfaceBuilder,
              ),
            ),
        ],
      ),
      bottomNavigationBar: _QuestionBottomBar(
        canGoPrevious: safeIndex > 0,
        hasAnswered: hasAnswered,
        isLastQuestion: isLast,
        prevLabel: T.t('Poprzednie'),
        explainLabel: T.t('Wyjaśnij'),
        nextLabel: isLast ? T.t('Zakończ dział') : T.t('Następne pytanie'),
        skipLabel: isLast ? T.t('Zakończ') : T.t('Pomiń'),
        onPreviousPressed: _goToPrevious,
        onExplainPressed: openCurrentHint,
        onNextPressed: _goToNext,
      ),
      ),
    );
  }
}

class _BackIconButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _BackIconButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return AppBackButton(onPressed: onPressed);
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onPressed;

  const _HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.backgroundColor,
    required this.borderColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: borderColor),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon, size: 19, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionPointsBadge extends StatelessWidget {
  final int points;

  const _QuestionPointsBadge({
    super.key,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ({Color text, Color bg, Color border}) palette = switch (points) {
      >= 3 => (
          text: isDark ? colors.error : const Color(0xFFB91C1C),
          bg: colors.errorSurface,
          border: colors.error.withValues(alpha: 0.45),
        ),
      2 => (
          text: isDark ? colors.warning : const Color(0xFFB45309),
          bg: colors.warningSurface,
          border: colors.warning.withValues(alpha: 0.45),
        ),
      _ => (
          text: isDark ? colors.primary : AppColors.primaryHover,
          bg: colors.primary.withValues(alpha: 0.14),
          border: colors.primary.withValues(alpha: 0.4),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        T.tf('{points} pkt', {'points': points}),
        style: AppTypography.labelMedium.copyWith(
          color: palette.text,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _QuestionPageBody extends StatelessWidget {
  final QuestionModel question;
  final int categoryIndex;
  final String languageCode;
  final int? selectedValue;
  final bool isSelectionCorrect;
  final MediaPreloaderService preloader;
  final ExamPhotoProviderBuilder? photoProviderBuilder;
  final QuestionTtsService ttsService;
  final bool isPjmOpen;
  final VoidCallback onToggleTts;
  final VoidCallback? onTogglePjm;
  final VoidCallback onAskAiInstructor;
  final ValueChanged<int> onAnswerSelected;
  final VoidCallback onReportIssue;
  final int videoReplayTrigger;

  const _QuestionPageBody({
    required this.question,
    required this.categoryIndex,
    required this.languageCode,
    required this.selectedValue,
    required this.isSelectionCorrect,
    required this.preloader,
    this.photoProviderBuilder,
    required this.ttsService,
    required this.isPjmOpen,
    required this.onToggleTts,
    this.onTogglePjm,
    required this.onAskAiInstructor,
    required this.onAnswerSelected,
    required this.onReportIssue,
    this.videoReplayTrigger = 0,
  });

  Widget _buildAnswerOptions(List<String> answers) {
    if (question.isYesNo) {
      return YesNoAnswerBar(
        selectedValue: selectedValue,
        correctAnswer: question.correctAnswer,
        mode: AnswerMode.study,
        onSelected: onAnswerSelected,
      );
    }
    return AbcAnswerList(
      options: <String>[
        answers.isNotEmpty ? answers[0] : '',
        answers.length > 1 ? answers[1] : '',
        answers.length > 2 ? answers[2] : '',
      ],
      selectedValue: selectedValue,
      correctAnswer: question.correctAnswer,
      mode: AnswerMode.study,
      onSelected: onAnswerSelected,
    );
  }

  Widget _buildAccessibilityAndAiSection(
    BuildContext context,
    AppSettingsState settings,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (settings.pjmModeEnabled) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: PjmTranslationAvailabilityBadge(
              question: question,
              isPanelOpen: isPjmOpen,
              onTap: onTogglePjm,
            ),
          ),
          if (question.hasPjmTranslation) ...[
            const SizedBox(height: 10),
            PjmInterpreterVideoPanel(
              question: question,
              preloader: preloader,
            ),
          ],
          const SizedBox(height: 10),
        ],
        ValueListenableBuilder<bool>(
          valueListenable: ttsService.isSpeakingListenable,
          builder: (context, isSpeaking, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QuestionAccessibilityBar(
                  isSpeaking: isSpeaking,
                  hasPjm: question.hasPjmVideo,
                  isPjmOpen: isPjmOpen,
                  onToggleTts: onToggleTts,
                  onTogglePjm: onTogglePjm,
                ),
                if (settings.dyslexiaTtsModeEnabled) ...[
                  const SizedBox(height: 8),
                  DyslexiaReadAloudButton(
                    isSpeaking: isSpeaking,
                    onPressed: onToggleTts,
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        AskAiInstructorButton(
          key: const Key('question_ask_ai_button'),
          onPressed: onAskAiInstructor,
        ),
        const SizedBox(height: 8),
        OskAddLecturerNoteButton(
          questionId: question.id,
        ),
      ],
    );
  }

  Widget _buildExplanationCard(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bool isAnswered = selectedValue != null;
    final Widget postAnswerExtras = AnimatedOpacity(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      opacity: isAnswered ? 1.0 : 0.0,
      child: isAnswered
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RelatedRoadSignsStrip.fromQuestion(
                  question: question,
                  languageCode: languageCode,
                ),
                _MatchedOskLectureBridgeCard(
                  question: question,
                  categoryIndex: categoryIndex,
                  isWrongAnswer: !isSelectionCorrect,
                ),
              ],
            )
          : const SizedBox.shrink(),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OskLecturerNoteGoldCard(
          questionId: question.id,
          isVisible: isAnswered,
          onEditPressed: () {
            showOskLecturerNoteEditorDialog(
              context,
              questionId: question.id,
            );
          },
        ),
        ExamExplanationCard(
          isVisible: isAnswered,
          isCorrect: isSelectionCorrect,
          points: question.points,
          correctAnswerLabel: question.correctAnswer,
          explanationPl: question.explanationPl,
          languageCode: languageCode,
          localizedExplanation: MultilingualQuestionExplanationService.instance
              .localizedExplanationFor(
            question,
            AppLanguage.fromCode(languageCode),
          ),
          legalCitation: LegalArticleCitationResolver.instance
              .resolveForQuestion(question)
              .localizedPill(languageCode),
        ),
        if (reduceMotion)
          postAnswerExtras
        else
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: postAnswerExtras,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<String> answers = question.getAnswers(languageCode);

    return AppSettingsScopeBuilder(
      builder: (context, settings) {
        final bool dyslexiaEnabled = settings.dyslexiaTtsModeEnabled;
        return LayoutBuilder(
          builder: (context, constraints) {
        final bool twoColumn = AdaptiveLayout.useTwoColumnQuestionLayout(
          context,
          constraints,
        );

        if (twoColumn) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AdaptiveLayout.maxWorkstationWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Row(
                  key: const Key('question_two_column_layout'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 11,
                      child: SingleChildScrollView(
                        primary: false,
                        padding: const EdgeInsets.only(right: 10, bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ExamMediaViewer(
                              key: ValueKey('media_${question.id}'),
                              mediaFileName: question.mediaFileName,
                              mediaType: question.mediaType,
                              playTrigger: videoReplayTrigger,
                              preloader: preloader,
                              photoProviderBuilder: photoProviderBuilder,
                            ),
                            const SizedBox(height: 10),
                            _QuestionMetaFooterRow(
                              questionId: question.id,
                              centered: false,
                              onReportIssue: onReportIssue,
                            ),
                            const SizedBox(height: 8),
                            KeyboardShortcutsStrip(
                              isYesNo: question.isYesNo,
                              showHintShortcut: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 10,
                      child: SingleChildScrollView(
                        primary: false,
                        padding: const EdgeInsets.only(left: 6, bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              key: const Key('learning_question_card'),
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: colors.card,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isDark
                                      ? colors.border
                                      : AppColors.lightBorderStrong,
                                ),
                                boxShadow:
                                    isDark ? null : AppColors.lightCardShadows,
                              ),
                              child: Text(
                                question.getQuestion(languageCode),
                                key: const Key('learning_question_text'),
                                textAlign: TextAlign.start,
                                style: PjmAndAccessibilitySupport
                                    .applyDyslexiaTextStyle(
                                  AppTypography.bodyLarge.copyWith(
                                    fontSize: 18,
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                    height: 1.45,
                                  ),
                                  enabled: dyslexiaEnabled,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _buildAnswerOptions(answers),
                            const SizedBox(height: 12),
                            _buildAccessibilityAndAiSection(context, settings),
                            _buildExplanationCard(context),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final double uiWidth = AdaptiveLayout.compactContentWidth(
          constraints.maxWidth,
        );
        return Center(
          child: SizedBox(
            width: uiWidth,
            child: SingleChildScrollView(
              primary: false,
              padding: EdgeInsets.fromLTRB(
                uiWidth * 0.04,
                12,
                uiWidth * 0.04,
                28,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExamMediaViewer(
                    key: ValueKey('media_${question.id}'),
                    mediaFileName: question.mediaFileName,
                    mediaType: question.mediaType,
                    playTrigger: videoReplayTrigger,
                    preloader: preloader,
                    photoProviderBuilder: photoProviderBuilder,
                  ),
                  Container(
                    key: const Key('learning_question_card'),
                    margin: const EdgeInsets.symmetric(vertical: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark
                            ? colors.border
                            : AppColors.lightBorderStrong,
                      ),
                      boxShadow: isDark ? null : AppColors.lightCardShadows,
                    ),
                    child: Text(
                      question.getQuestion(languageCode),
                      key: const Key('learning_question_text'),
                      textAlign: TextAlign.center,
                      style:
                          PjmAndAccessibilitySupport.applyDyslexiaTextStyle(
                        AppTypography.bodyLarge.copyWith(
                          fontSize: 17.5,
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                        ),
                        enabled: dyslexiaEnabled,
                      ),
                    ),
                  ),
                  _buildAnswerOptions(answers),
                  const SizedBox(height: 12),
                  _buildAccessibilityAndAiSection(context, settings),
                  _buildExplanationCard(context),
                  const SizedBox(height: 16),
                  _QuestionMetaFooterRow(
                    questionId: question.id,
                    centered: true,
                    onReportIssue: onReportIssue,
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
  }
}

class _MatchedOskLectureBridgeCard extends StatelessWidget {
  final QuestionModel question;
  final int categoryIndex;
  final bool isWrongAnswer;

  const _MatchedOskLectureBridgeCard({
    required this.question,
    required this.categoryIndex,
    required this.isWrongAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final OskMatchedLectureReference? matched =
        OskModulePedagogyBoosterCatalog.findBestSlideForQuestion(
      question,
      preferredThematicCategoryIndex: categoryIndex,
    );
    if (matched == null) return const SizedBox.shrink();

    final colors = context.appColors;
    final String modNum =
        matched.module.moduleNumber.toString().padLeft(2, '0');
    final String practical = (matched.slide.practicalExamplePl ?? '').trim();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        key: const Key('question_matched_lecture_bridge'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isWrongAnswer
                ? colors.primary.withValues(alpha: 0.45)
                : colors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.school_rounded,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Moduł $modNum • Slajd ${matched.slideIndex + 1}: ${matched.slide.titlePl}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '💡 ${matched.slide.keyRuleHighlightPl}',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                height: 1.42,
              ),
            ),
            if (isWrongAnswer && practical.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '🚗 Przykład z drogi: $practical',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('question_open_matched_lecture_btn'),
                onPressed: () {
                  HapticService.selectionClick();
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OskLecturePlayerScreen(
                        module: matched.module,
                        initialSlideIndex: matched.slideIndex,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.menu_book_rounded, size: 16),
                label: Text('Otwórz ten slajd wykładu (Moduł $modNum)'),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(44, 38),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionMetaFooterRow extends StatelessWidget {
  final int questionId;
  final bool centered;
  final VoidCallback onReportIssue;

  const _QuestionMetaFooterRow({
    required this.questionId,
    required this.centered,
    required this.onReportIssue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Text idLabel = Text(
      '${T.t('Pytanie:')} #$questionId',
      textAlign: centered ? TextAlign.center : TextAlign.start,
      style: AppTypography.labelSmall.copyWith(
        color: colors.textSecondary,
      ),
    );
    final Widget reportButton = TextButton(
      key: const Key('question_report_button'),
      onPressed: onReportIssue,
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: colors.textSecondary,
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
      ),
      child: Text(
        T.tf(
          '🚩 Zgłoś uwagę do pytania #{id}',
          <String, Object?>{'id': questionId},
        ),
        textAlign: TextAlign.center,
        softWrap: true,
        style: AppTypography.labelMedium.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    if (centered) {
      return Column(
        children: [
          idLabel,
          const SizedBox(height: 8),
          Center(child: reportButton),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: idLabel),
        const SizedBox(width: 8),
        Flexible(child: reportButton),
      ],
    );
  }
}

class _QuestionBottomBar extends StatelessWidget {
  final bool canGoPrevious;
  final bool hasAnswered;
  final bool isLastQuestion;
  final String prevLabel;
  final String explainLabel;
  final String nextLabel;
  final String skipLabel;
  final VoidCallback onPreviousPressed;
  final VoidCallback onExplainPressed;
  final VoidCallback onNextPressed;

  const _QuestionBottomBar({
    required this.canGoPrevious,
    required this.hasAnswered,
    required this.isLastQuestion,
    required this.prevLabel,
    required this.explainLabel,
    required this.nextLabel,
    required this.skipLabel,
    required this.onPreviousPressed,
    required this.onExplainPressed,
    required this.onNextPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Color explainAccent =
        isDark ? colors.warning : const Color(0xFFB45309);
    final Color strongBorder = isDark
        ? AppColors.darkBorderStrong
        : AppColors.lightBorderStrong;

    return AnimatedContainer(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(top: BorderSide(color: colors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AdaptiveLayout.isTabletWindow(context)
                  ? 840
                  : AdaptiveLayout.maxCompactContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      key: const Key('question_prev_button'),
                      onPressed: canGoPrevious ? onPreviousPressed : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        side: BorderSide(
                          color: canGoPrevious ? strongBorder : colors.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        foregroundColor: colors.textPrimary,
                        disabledForegroundColor:
                            colors.textSecondary.withValues(alpha: 0.45),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.arrow_back_rounded, size: 17),
                            const SizedBox(width: 4),
                            Text(
                              prevLabel,
                              style: AppTypography.labelLarge.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: Material(
                      color: colors.warningSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: colors.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: InkWell(
                        key: const Key('question_explain_button'),
                        onTap: onExplainPressed,
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.lightbulb_fill,
                                    size: 16,
                                    color: explainAccent,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    explainLabel,
                                    style: AppTypography.labelLarge.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: explainAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        key: const Key('question_next_button'),
                        onPressed: onNextPressed,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          backgroundColor: hasAnswered
                              ? (isLastQuestion
                                  ? colors.success
                                  : colors.primary)
                              : colors.surfaceElevated,
                          foregroundColor:
                              hasAnswered ? Colors.white : colors.textPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: hasAnswered
                                ? BorderSide.none
                                : BorderSide(color: strongBorder),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                hasAnswered ? nextLabel : skipLabel,
                                style: AppTypography.labelLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: hasAnswered
                                      ? Colors.white
                                      : colors.textPrimary,
                                ),
                              ),
                              if (MediaQuery.sizeOf(context).width >=
                                  ExamKeyboardShortcutsController
                                      .wideScreenBreakpoint) ...[
                                const SizedBox(width: 6),
                                KeyboardShortcutKeyBadge(
                                  key: const Key('key_hint_space'),
                                  label: '${T.t('Spacja')} ➔',
                                  inverted: hasAnswered,
                                ),
                              ],
                              const SizedBox(width: 6),
                              Icon(
                                hasAnswered && isLastQuestion
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                                color: hasAnswered
                                    ? Colors.white
                                    : colors.textPrimary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionNavigatorSheet extends StatefulWidget {
  final List<QuestionModel> questions;
  final int currentIndex;
  final String licenseCode;
  final String categoryTitle;
  final String languageCode;

  const _QuestionNavigatorSheet({
    required this.questions,
    required this.currentIndex,
    required this.licenseCode,
    required this.categoryTitle,
    required this.languageCode,
  });

  @override
  State<_QuestionNavigatorSheet> createState() =>
      _QuestionNavigatorSheetState();
}

class _QuestionNavigatorSheetState extends State<_QuestionNavigatorSheet> {
  _QuestionGridFilter _filter = _QuestionGridFilter.all;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final progressRepo = ProgressRepository.instance;

    int correctCount = 0;
    int wrongCount = 0;
    int unseenCount = 0;
    final List<({int index, QuestionStatus status})> entries = [];

    for (int i = 0; i < widget.questions.length; i++) {
      final status = progressRepo
          .getQuestionProgress(widget.licenseCode, widget.questions[i].id)
          .status;
      switch (status) {
        case QuestionStatus.correct:
          correctCount++;
        case QuestionStatus.wrong:
          wrongCount++;
        case QuestionStatus.unseen:
          unseenCount++;
      }
      final bool matches = switch (_filter) {
        _QuestionGridFilter.all => true,
        _QuestionGridFilter.wrong => status == QuestionStatus.wrong,
        _QuestionGridFilter.unseen => status == QuestionStatus.unseen,
      };
      if (matches) {
        entries.add((index: i, status: status));
      }
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.68,
      minChildSize: 0.42,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkBorderStrong
                          : AppColors.lightBorderStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              T.t('Pytania w dziale'),
                              style: AppTypography.titleLarge.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${widget.categoryTitle} • ${widget.currentIndex + 1} / ${widget.questions.length}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: T.t('Zamknij'),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _LegendDot(
                        color: colors.success,
                        label: '${T.t('Poprawne')} ($correctCount)',
                      ),
                      _LegendDot(
                        color: colors.error,
                        label: '${T.t('Błędne')} ($wrongCount)',
                      ),
                      _LegendDot(
                        color: colors.textSecondary,
                        label: '${T.t('Nierozwiązane')} ($unseenCount)',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _GridFilterChip(
                        label:
                            '${T.t('Wszystkie')} (${widget.questions.length})',
                        selected: _filter == _QuestionGridFilter.all,
                        onTap: () =>
                            setState(() => _filter = _QuestionGridFilter.all),
                      ),
                      _GridFilterChip(
                        label: '${T.t('Błędne')} ($wrongCount)',
                        selected: _filter == _QuestionGridFilter.wrong,
                        onTap: () =>
                            setState(() => _filter = _QuestionGridFilter.wrong),
                      ),
                      _GridFilterChip(
                        label: '${T.t('Nierozwiązane')} ($unseenCount)',
                        selected: _filter == _QuestionGridFilter.unseen,
                        onTap: () => setState(
                            () => _filter = _QuestionGridFilter.unseen),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: colors.border),
                Expanded(
                  child: entries.isEmpty
                      ? Center(
                          child: Text(
                            T.t('Brak pytań pasujących do filtra.'),
                            style: AppTypography.bodyMedium.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        )
                      : GridView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.all(20),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 56,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.0,
                          ),
                          itemCount: entries.length,
                          itemBuilder: (context, gridPos) {
                            final item = entries[gridPos];
                            final bool isCurrent =
                                item.index == widget.currentIndex;

                            final ({Color bg, Color border, Color text}) tileColors =
                                switch (item.status) {
                              QuestionStatus.correct => (
                                  bg: colors.successSurface,
                                  border: colors.success,
                                  text: colors.success,
                                ),
                              QuestionStatus.wrong => (
                                  bg: colors.errorSurface,
                                  border: colors.error,
                                  text: colors.error,
                                ),
                              QuestionStatus.unseen => (
                                  bg: colors.surfaceElevated,
                                  border: colors.border,
                                  text: colors.textSecondary,
                                ),
                            };

                            return Material(
                              color: tileColors.bg,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: isCurrent
                                      ? colors.primary
                                      : tileColors.border,
                                  width: isCurrent ? 2.5 : 1.2,
                                ),
                              ),
                              child: InkWell(
                                key: Key('question_grid_item_${item.index}'),
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  HapticService.selectionClick();
                                  Navigator.of(context).pop(item.index);
                                },
                                child: Center(
                                  child: Text(
                                    '${item.index + 1}',
                                    style: AppTypography.labelLarge.copyWith(
                                      color: isCurrent
                                          ? (item.status == QuestionStatus.unseen
                                              ? colors.primary
                                              : tileColors.text)
                                          : tileColors.text,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _GridFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GridFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        HapticService.selectionClick();
        onTap();
      },
      selectedColor: colors.primary.withValues(alpha: 0.14),
      backgroundColor: colors.surfaceElevated,
      side: BorderSide(
        color: selected ? colors.primary : colors.border,
      ),
      labelStyle: AppTypography.labelMedium.copyWith(
        color: selected ? colors.primary : colors.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
    );
  }
}
