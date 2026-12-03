import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/osk/data/osk_module_pedagogy_booster_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_legal_glossary_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_foreign_student_bilingual_helper.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_pedagogical_widgets.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';

/// Nowoczesny ekran odtwarzacza e-wykładów 30-godzinnego Kursu OSK.
///
/// Obsługuje układy desktopowe 16:9 (`>= 1024 px`) oraz mobilne, prezentując:
/// - treść merytoryczną slajdu zgodną z PoRD 2026,
/// - interaktywne tarcze znaków SVG 1:1 (`RoadSignBadge`),
/// - wyróżnione ramki „Złota Zasada na Egzamin” i „Pułapka WORD”,
/// - lektora audio (`QuestionTtsService`),
/// - Wirtualnego AI Instruktora z pełnym kontekstem slajdu (`AiInstructorSheet`),
/// - nadzór czasu nauki (`OskStudyTimerService`) oraz skróty `ArrowLeft` / `ArrowRight`.
class OskLecturePlayerScreen extends ConsumerStatefulWidget {
  final OskModule module;
  final int initialSlideIndex;
  final OskStudyTimerService? timerService;
  final OskCourseRepository? repository;
  final QuestionTtsService? ttsService;
  final VoidCallback? onStartModuleQuiz;
  final bool autoStartTimer;

  const OskLecturePlayerScreen({
    super.key,
    required this.module,
    this.initialSlideIndex = 0,
    this.timerService,
    this.repository,
    this.ttsService,
    this.onStartModuleQuiz,
    this.autoStartTimer = true,
  });

  @override
  ConsumerState<OskLecturePlayerScreen> createState() =>
      _OskLecturePlayerScreenState();
}

class _OskLecturePlayerScreenState
    extends ConsumerState<OskLecturePlayerScreen> with WidgetsBindingObserver {
  late final OskCourseRepository _repository;
  late final OskStudyTimerService _timerService;
  late final QuestionTtsService _ttsService;
  late final bool _ownsTimerService;

  final FocusNode _keyboardFocusNode = FocusNode(
    debugLabel: 'osk_lecture_keyboard_focus',
  );
  final ScrollController _contentScrollController = ScrollController();
  final Map<String, GlobalKey> _inlineCheckSectionKeys =
      <String, GlobalKey>{};

  late int _currentSlideIndex;
  int _slideTransitionDirection = 1;
  int _initialModuleSeconds = 0;
  int _sessionStartSeconds = 0;
  late bool _bilingualModeEnabled;
  late AppLanguage _bilingualTargetLanguage;
  bool _focusModeEnabled = false;
  bool _mobileExtrasExpanded = false;
  final Map<String, int> _selectedInlineAnswers = <String, int>{};
  final Map<String, bool> _inlineFirstAttemptCorrect = <String, bool>{};
  final Set<String> _nudgedInlineSlides = <String>{};
  late final Set<String> _previouslyCompletedSlideIds;

  GlobalKey _inlineCheckKeyForSlide(String slideId) =>
      _inlineCheckSectionKeys.putIfAbsent(slideId, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final AppLanguage initialAppLang = ref.read(appSettingsProvider).language;
    _bilingualModeEnabled = initialAppLang != AppLanguage.pl;
    _bilingualTargetLanguage =
        OskForeignStudentBilingualHelper.resolveForeignLanguage(initialAppLang);

    _repository = widget.repository ?? OskCourseRepository.instance;
    _ttsService = widget.ttsService ?? QuestionTtsService.instance;
    _previouslyCompletedSlideIds =
        Set<String>.from(_repository.progress.completedSlideIds);

    if (widget.timerService != null) {
      _timerService = widget.timerService!;
      _ownsTimerService = false;
    } else {
      _timerService = OskStudyTimerService(repository: _repository);
      _ownsTimerService = true;
    }

    final int maxIndex =
        widget.module.slides.isEmpty ? 0 : widget.module.slides.length - 1;
    _currentSlideIndex = widget.initialSlideIndex.clamp(0, maxIndex);

    _initialModuleSeconds = _repository
            .progress.activeStudySecondsPerModule[widget.module.moduleNumber] ??
        0;
    _sessionStartSeconds = _timerService.activeSessionSeconds;

    _timerService.addListener(_onTimerChanged);
    _ttsService.isSpeakingListenable.addListener(_onTtsSpeakingChanged);

    if (widget.autoStartTimer) {
      _timerService.startAutoTick();
    }

    if (widget.module.slides.isNotEmpty) {
      unawaited(_activateCurrentSlide());
    }
  }

  @override
  void didUpdateWidget(covariant OskLecturePlayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module.id != widget.module.id ||
        oldWidget.initialSlideIndex != widget.initialSlideIndex) {
      final int maxIndex =
          widget.module.slides.isEmpty ? 0 : widget.module.slides.length - 1;
      _currentSlideIndex = widget.initialSlideIndex.clamp(0, maxIndex);
      _slideTransitionDirection = 1;
      _mobileExtrasExpanded = false;
      if (widget.module.slides.isNotEmpty) {
        unawaited(_activateCurrentSlide());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timerService.removeListener(_onTimerChanged);
    _ttsService.isSpeakingListenable.removeListener(_onTtsSpeakingChanged);
    unawaited(_ttsService.stop());
    _keyboardFocusNode.dispose();
    _contentScrollController.dispose();
    if (_ownsTimerService) {
      _timerService.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timerService.handleAppLifecycleState(state);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(_ttsService.stop());
    }
  }

  void _onTimerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onTtsSpeakingChanged() {
    final bool isSpeaking = _ttsService.isSpeaking;
    _timerService.setTtsPlaying(isSpeaking);
    if (mounted) {
      setState(() {});
    }
  }

  OskLessonSlide? get _currentSlide {
    if (widget.module.slides.isEmpty) return null;
    return widget.module.slides[_currentSlideIndex];
  }

  bool get _isFirstSlide => _currentSlideIndex <= 0;

  bool get _isLastSlide =>
      widget.module.slides.isEmpty ||
      _currentSlideIndex >= widget.module.slides.length - 1;

  int get _displayedModuleSeconds {
    final int liveDelta =
        (_timerService.activeSessionSeconds - _sessionStartSeconds)
            .clamp(0, 86400);
    return _initialModuleSeconds + liveDelta;
  }

  Future<void> _activateCurrentSlide() async {
    final OskLessonSlide? slide = _currentSlide;
    if (slide == null) return;
    await _ttsService.stop();
    if (!mounted) return;
    await _timerService.startSlide(
      moduleNumber: widget.module.moduleNumber,
      slide: slide,
      slideIndex: _currentSlideIndex,
    );
    if (_contentScrollController.hasClients) {
      _contentScrollController.jumpTo(0);
    }
  }

  Future<void> _goToSlide(int targetIndex) async {
    if (widget.module.slides.isEmpty) return;
    final int clamped =
        targetIndex.clamp(0, widget.module.slides.length - 1);
    if (clamped == _currentSlideIndex) return;

    final int direction = clamped >= _currentSlideIndex ? 1 : -1;
    HapticService.selectionClick();
    _timerService.registerActivity(type: OskStudyActivityType.tapOrClick);
    setState(() {
      _slideTransitionDirection = direction;
      _currentSlideIndex = clamped;
      _mobileExtrasExpanded = false;
    });
    await _activateCurrentSlide();
  }

  Future<void> _goToPreviousSlide() async {
    if (_isFirstSlide) return;
    await _goToSlide(_currentSlideIndex - 1);
  }

  void _toggleFocusMode() {
    HapticService.selectionClick();
    _timerService.registerActivity(type: OskStudyActivityType.tapOrClick);
    setState(() {
      _focusModeEnabled = !_focusModeEnabled;
    });
  }

  Future<void> _handlePrimaryNextAction() async {
    if (!_timerService.canAdvanceSlide) {
      return;
    }
    _timerService.registerActivity(type: OskStudyActivityType.tapOrClick);

    final OskLessonSlide? slide = _currentSlide;
    if (slide != null && slide.inlineCheck != null) {
      final bool isAnswered = _selectedInlineAnswers.containsKey(slide.id);
      final bool wasPreviouslyDone =
          _previouslyCompletedSlideIds.contains(slide.id);
      final bool alreadyNudged = _nudgedInlineSlides.contains(slide.id);

      if (!isAnswered && !wasPreviouslyDone && !alreadyNudged) {
        HapticService.selectionClick();
        setState(() {
          _nudgedInlineSlides.add(slide.id);
        });
        final BuildContext? checkCtx =
            _inlineCheckKeyForSlide(slide.id).currentContext;
        if (checkCtx != null) {
          final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
          unawaited(
            Scrollable.ensureVisible(
              checkCtx,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: 0.25,
            ),
          );
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Sprawdź wiedzę w mikro-pytaniu kontrolnym na dole slajdu (lub kliknij ponownie, aby przejść dalej).',
              ),
              duration: Duration(seconds: 3),
            ),
          );
        return;
      }
    }

    if (_isLastSlide) {
      HapticService.mediumImpact();
      await _ttsService.stop();
      await _timerService.flushPendingStudySeconds();
      if (!mounted) return;
      if (widget.onStartModuleQuiz != null) {
        widget.onStartModuleQuiz!.call();
      } else {
        Navigator.of(context).maybePop(true);
      }
      return;
    }

    await _goToSlide(_currentSlideIndex + 1);
  }

  Future<void> _toggleSlideTts() async {
    final OskLessonSlide? slide = _currentSlide;
    if (slide == null) return;

    _timerService.registerActivity(type: OskStudyActivityType.ttsPlayback);
    final StringBuffer buffer = StringBuffer()..writeln(slide.titlePl);
    if (slide.legalBasisPl != null && slide.legalBasisPl!.trim().isNotEmpty) {
      buffer.writeln('Podstawa prawna: ${slide.legalBasisPl}');
    }
    buffer
      ..writeln(slide.bodyParagraphsPl.join(' '))
      ..writeln('Złota zasada na egzamin: ${slide.keyRuleHighlightPl}');
    if (slide.mnemonicTipPl != null && slide.mnemonicTipPl!.trim().isNotEmpty) {
      buffer.writeln('Jak zapamiętać: ${slide.mnemonicTipPl}');
    }
    if (slide.practicalExamplePl != null &&
        slide.practicalExamplePl!.trim().isNotEmpty) {
      buffer.writeln('W praktyce na trasie WORD: ${slide.practicalExamplePl}');
    }
    buffer.writeln('Pułapka WORD: ${slide.wordTrapWarningPl}');

    await _ttsService.toggleSpeakText(
      utteranceKey: 'osk_slide_${slide.id}',
      text: buffer.toString(),
      language: AppLanguage.pl,
    );
  }

  void _openAiInstructorForSlide() {
    final OskLessonSlide? slide = _currentSlide;
    if (slide == null) return;
    _timerService.registerActivity(type: OskStudyActivityType.tapOrClick);

    final String signsSummary = slide.relatedSignCodes.isEmpty
        ? ''
        : '\nPowiązane znaki: ${slide.relatedSignCodes.join(', ')}.';
    final String legalSummary =
        (slide.legalBasisPl != null && slide.legalBasisPl!.trim().isNotEmpty)
            ? 'Podstawa prawna: ${slide.legalBasisPl}\n\n'
            : '';
    final String practicalSummary = (slide.practicalExamplePl != null &&
            slide.practicalExamplePl!.trim().isNotEmpty)
        ? '\nW praktyce na trasie WORD: ${slide.practicalExamplePl}'
        : '';

    final AiQuestionContext lectureContext = AiQuestionContext(
      questionText:
          'Wykład OSK — Moduł ${widget.module.moduleNumber}: ${widget.module.titlePl}\n'
          'Slajd: ${slide.titlePl}',
      isYesNo: false,
      answerOptions: <String>[
        'Złota zasada: ${slide.keyRuleHighlightPl}',
        'Pułapka WORD: ${slide.wordTrapWarningPl}',
      ],
      correctAnswer: slide.keyRuleHighlightPl,
      thematicCategory: widget.module.titlePl,
      explanationPl:
          '$legalSummary${slide.bodyParagraphsPl.join('\n\n')}\n\n'
          'Złota zasada na egzamin: ${slide.keyRuleHighlightPl}'
          '$practicalSummary\n'
          'Pułapka WORD: ${slide.wordTrapWarningPl}$signsSummary',
      languageCode: 'pl',
      licenseCode: 'B',
      questionTextPl: slide.titlePl,
    );

    showAiInstructorSheet(
      context,
      questionContext: lectureContext,
    );
  }

  Future<void> _openSlidesListSheet() async {
    _timerService.registerActivity(type: OskStudyActivityType.tapOrClick);
    final Set<String> completedIds =
        _repository.progress.completedSlideIds;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        final colors = sheetContext.appColors;
        final bool isDark =
            Theme.of(sheetContext).brightness == Brightness.dark;
        final Color primaryContainer = isDark
            ? AppColors.primaryContainerDark
            : AppColors.primaryContainerLight;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
          ),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.format_list_bulleted_rounded,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Slajdy modułu ${widget.module.moduleNumber.toString().padLeft(2, '0')}',
                        style: AppTypography.titleLarge.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Zamknij listę',
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: colors.border),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.module.slides.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) {
                    final OskLessonSlide slide = widget.module.slides[index];
                    final bool isCurrent = index == _currentSlideIndex;
                    final bool isDone = completedIds.contains(slide.id);
                    final bool isUnlocked = isDone ||
                        isCurrent ||
                        index <= _currentSlideIndex;

                    return InkWell(
                      key: Key('osk_lecture_sheet_slide_$index'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: isUnlocked
                          ? () {
                              Navigator.of(sheetContext).pop();
                              unawaited(_goToSlide(index));
                            }
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? primaryContainer
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                isCurrent ? colors.primary : colors.border,
                            width: isCurrent ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: isDone
                                  ? AppColors.success
                                  : (isCurrent
                                      ? colors.primary
                                      : colors.textSecondary),
                              child: Icon(
                                isDone
                                    ? Icons.check_rounded
                                    : (isUnlocked
                                        ? Icons.play_arrow_rounded
                                        : Icons.lock_outline_rounded),
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Slajd ${index + 1} z ${widget.module.slides.length}',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: isCurrent
                                          ? colors.primary
                                          : colors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    slide.titlePl,
                                    style: AppTypography.titleSmall.copyWith(
                                      color: isUnlocked
                                          ? colors.textPrimary
                                          : colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final FocusNode? primary = FocusManager.instance.primaryFocus;
    if (primary?.context?.widget is EditableText) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _timerService.registerActivity(type: OskStudyActivityType.keyPress);
      if (!_isFirstSlide) {
        unawaited(_goToPreviousSlide());
      }
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _timerService.registerActivity(type: OskStudyActivityType.keyPress);
      if (_timerService.canAdvanceSlide) {
        unawaited(_handlePrimaryNextAction());
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final OskStudyTimerState timerState = _timerService.state;
    final OskLessonSlide? slide = _currentSlide;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) =>
          _timerService.registerActivity(type: OskStudyActivityType.tapOrClick),
      onPointerHover: (_) =>
          _timerService.registerActivity(type: OskStudyActivityType.mouseMove),
      child: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Scaffold(
          key: const Key('osk_lecture_player_screen'),
          backgroundColor: colors.background,
          body: SafeArea(
            child: FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bool isDesktop = constraints.maxWidth >= 1024;
                  return Column(
                    children: [
                      _buildTopBar(
                        context,
                        colors,
                        timerState,
                        reduceMotion,
                        isDesktop: isDesktop,
                      ),
                      if (timerState.isPaused)
                        _buildPauseBanner(colors, timerState),
                      Expanded(
                        child: slide == null
                            ? _buildEmptyState(colors)
                            : NotificationListener<ScrollNotification>(
                                onNotification:
                                    (ScrollNotification notification) {
                                  if (notification is ScrollUpdateNotification) {
                                    _timerService.registerActivity(
                                      type: OskStudyActivityType.scroll,
                                    );
                                  }
                                  return false;
                                },
                                child: _buildSlideBody(
                                  context: context,
                                  colors: colors,
                                  slide: slide,
                                  timerState: timerState,
                                  isDesktop: isDesktop,
                                ),
                              ),
                      ),
                      _buildBottomControlBar(context, colors, timerState),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    AppColorExtension colors,
    OskStudyTimerState timerState,
    bool reduceMotion, {
    required bool isDesktop,
  }) {
    final int totalSlides = widget.module.slides.length;
    final double slideProgress = totalSlides == 0
        ? 0.0
        : (_currentSlideIndex + 1) / totalSlides;
    final String paddedModule =
        widget.module.moduleNumber.toString().padLeft(2, '0');
    final bool isSpeaking = _ttsService.isSpeaking;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: isDesktop
          ? const EdgeInsets.fromLTRB(16, 10, 16, 10)
          : const EdgeInsets.fromLTRB(8, 6, 12, 8),
      decoration: BoxDecoration(
        color: isDark ? colors.card : AppColors.lightCard,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Wróć do kursu OSK',
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Moduł $paddedModule z ${OskCourseCurriculumModel.totalModulesCount}: ${widget.module.titlePl}',
                      key: const Key('osk_lecture_module_header'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      totalSlides == 0
                          ? 'Brak slajdów'
                          : 'Slajd ${_currentSlideIndex + 1} z $totalSlides',
                      key: const Key('osk_lecture_slide_progress_text'),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                key: const Key('osk_lecture_study_timer_badge'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: timerState.isPaused
                      ? colors.warningSurface
                      : colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: timerState.isPaused
                        ? AppColors.warning
                        : colors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      timerState.isPaused
                          ? Icons.pause_circle_outline_rounded
                          : Icons.timer_outlined,
                      size: 16,
                      color: timerState.isPaused
                          ? AppColors.warning
                          : colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _formatDurationSeconds(_displayedModuleSeconds),
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (isDesktop) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: _focusModeEnabled
                      ? 'Wyłącz tryb skupienia (pokaż spis slajdów)'
                      : 'Włącz tryb skupienia (ukryj spis slajdów)',
                  child: Semantics(
                    button: true,
                    toggled: _focusModeEnabled,
                    label: 'Tryb skupienia',
                    child: OutlinedButton.icon(
                      key: const Key('osk_lecture_focus_mode_toggle'),
                      onPressed: _toggleFocusMode,
                      icon: Icon(
                        _focusModeEnabled
                            ? Icons.fullscreen_exit_rounded
                            : Icons.center_focus_strong_outlined,
                        size: 18,
                      ),
                      label: const Text('Tryb skupienia'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        backgroundColor: _focusModeEnabled
                            ? (isDark
                                ? AppColors.primaryContainerDark
                                : const Color(0xFFEFF6FF))
                            : colors.surfaceElevated,
                        foregroundColor: _focusModeEnabled
                            ? colors.primary
                            : colors.textPrimary,
                        side: BorderSide(
                          color: _focusModeEnabled
                              ? colors.primary
                              : colors.border,
                          width: _focusModeEnabled ? 1.5 : 1,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: AppTypography.labelLarge.copyWith(
                          fontWeight: _focusModeEnabled
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              IconButton.filledTonal(
                key: const Key('osk_lecture_tts_button'),
                onPressed: _currentSlide == null ? null : _toggleSlideTts,
                icon: Icon(
                  isSpeaking
                      ? Icons.stop_circle_outlined
                      : Icons.volume_up_rounded,
                ),
                tooltip: isSpeaking ? 'Zatrzymaj lektora' : 'Odsłuchaj slajd',
              ),
              const SizedBox(width: 6),
              IconButton.outlined(
                key: const Key('osk_lecture_slides_list_button'),
                onPressed: _openSlidesListSheet,
                icon: const Icon(Icons.format_list_bulleted_rounded),
                tooltip: 'Lista slajdów modułu',
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: slideProgress),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  backgroundColor: colors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPauseBanner(
    AppColorExtension colors,
    OskStudyTimerState timerState,
  ) {
    return Material(
      color: colors.warningSurface,
      child: InkWell(
        key: const Key('osk_lecture_pause_banner'),
        onTap: _timerService.resumeStudy,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.warning.withValues(alpha: 0.4)),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.pause_circle_filled_rounded,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  timerState.pauseBannerMessagePl,
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppColorExtension colors) {
    return Center(
      child: Text(
        'Ten moduł nie zawiera jeszcze slajdów wykładowych.',
        style: AppTypography.bodyLarge.copyWith(color: colors.textSecondary),
      ),
    );
  }

  Widget _buildSlideBody({
    required BuildContext context,
    required AppColorExtension colors,
    required OskLessonSlide slide,
    required OskStudyTimerState timerState,
    required bool isDesktop,
  }) {
    final bool hasSigns = slide.relatedSignCodes.isNotEmpty;
    final bool hasLegalBasis =
        slide.legalBasisPl != null && slide.legalBasisPl!.trim().isNotEmpty;
    final bool hasVisualDiagram = slide.visualDiagramId != null &&
        OskSlideVisualDiagram.isSupported(slide.visualDiagramId!);
    final bool hasComparison = slide.comparisonRows.isNotEmpty;
    final bool hasMnemonic =
        slide.mnemonicTipPl != null && slide.mnemonicTipPl!.trim().isNotEmpty;
    final bool hasPracticalExample = slide.practicalExamplePl != null &&
        slide.practicalExamplePl!.trim().isNotEmpty;
    final bool hasInlineCheck = slide.inlineCheck != null;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bool showDesktopSidePanel = isDesktop && !_focusModeEnabled;
    final bool isExpandedFocusDesktop = isDesktop && _focusModeEnabled;
    final Color primaryContainer = isDark
        ? AppColors.primaryContainerDark
        : AppColors.primaryContainerLight;
    final OskModulePedagogyPack? pedagogyPack =
        OskModulePedagogyBoosterCatalog.forModule(widget.module.moduleNumber);

    void openModuleCheatSheet() {
      _timerService.registerActivity(type: OskStudyActivityType.tapOrClick);
      unawaited(
        showOskModuleCheatSheetModal(
          context,
          module: widget.module,
          onJumpToSlide: (int targetIdx) {
            final Set<String> completedIds =
                _repository.progress.completedSlideIds;
            final bool unlocked = targetIdx <= _currentSlideIndex ||
                completedIds.contains(widget.module.slides[targetIdx].id);
            if (unlocked) {
              unawaited(_goToSlide(targetIdx));
            }
          },
        ),
      );
    }

    final Widget statusBadge = Container(
      key: const Key('osk_lecture_slide_status_badge'),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 10 : 8,
        vertical: isDesktop ? 4 : 3,
      ),
      decoration: BoxDecoration(
        color: timerState.canAdvanceSlide
            ? colors.successSurface
            : primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isDesktop
            ? (timerState.canAdvanceSlide
                ? 'Slajd zaliczony'
                : 'Wymagany czas czytania: ${timerState.remainingSlideSeconds} s')
            : (timerState.canAdvanceSlide
                ? '✓ Zaliczony'
                : '⏱ ${timerState.remainingSlideSeconds} s'),
        style: AppTypography.labelMedium.copyWith(
          color: timerState.canAdvanceSlide
              ? AppColors.success
              : colors.primary,
        ),
      ),
    );

    final Widget cheatSheetChip = ActionChip(
      key: const Key('osk_lecture_cheatsheet_chip'),
      avatar: Icon(
        Icons.bolt_rounded,
        size: isDesktop ? 16 : 15,
        color: colors.primary,
      ),
      label: Text(isDesktop ? 'Pigułka i Praktyka' : 'Pigułka'),
      onPressed: openModuleCheatSheet,
      visualDensity: isDesktop ? VisualDensity.standard : VisualDensity.compact,
      materialTapTargetSize: isDesktop
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
      backgroundColor: colors.surfaceElevated,
      side: BorderSide(color: colors.border),
      labelStyle: AppTypography.labelMedium.copyWith(
        color: colors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    );

    final Widget bilingualChip = FilterChip(
      key: const Key('osk_lecture_bilingual_toggle'),
      selected: _bilingualModeEnabled,
      onSelected: (bool selected) {
        HapticService.selectionClick();
        _timerService.registerActivity(
          type: OskStudyActivityType.tapOrClick,
        );
        setState(() {
          _bilingualModeEnabled = selected;
        });
      },
      label: Text(
        isDesktop
            ? '🌐 Tryb Dwujęzyczny (Polski + Twój język)'
            : '🌐 Dwujęzyczny',
      ),
      visualDensity: isDesktop ? VisualDensity.standard : VisualDensity.compact,
      materialTapTargetSize: isDesktop
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
      selectedColor: primaryContainer,
      checkmarkColor: colors.primary,
      labelStyle: AppTypography.labelMedium.copyWith(
        color: _bilingualModeEnabled
            ? colors.primary
            : colors.textPrimary,
      ),
      side: BorderSide(
        color: _bilingualModeEnabled ? colors.primary : colors.border,
      ),
    );

    final Widget mainContentCard = Container(
      key: const Key('osk_lecture_main_card'),
      padding: EdgeInsets.all(
        isExpandedFocusDesktop ? 36 : (isDesktop ? 28 : 14),
      ),
      decoration: BoxDecoration(
        color: isDark ? colors.card : AppColors.lightCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: isDark ? null : AppColors.lightCardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                statusBadge,
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    cheatSheetChip,
                    bilingualChip,
                  ],
                ),
              ],
            )
          else
            SingleChildScrollView(
              key: const Key('osk_lecture_header_chips_row'),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  statusBadge,
                  const SizedBox(width: 6),
                  cheatSheetChip,
                  const SizedBox(width: 6),
                  bilingualChip,
                ],
              ),
            ),
          if (_isFirstSlide &&
              pedagogyPack != null &&
              widget.module.slides.length >= 4) ...[
            const SizedBox(height: 14),
            OskModuleMentalModelCard(
              pack: pedagogyPack,
              onOpenFullCheatSheet: openModuleCheatSheet,
            ),
          ],
          const SizedBox(height: 14),
          Text(
            slide.titlePl,
            style: isDesktop
                ? AppTypography.headlineMedium.copyWith(
                    color: colors.textPrimary,
                  )
                : AppTypography.headlineSmall.copyWith(
                    color: colors.textPrimary,
                  ),
          ),
          if (hasLegalBasis) ...[
            const SizedBox(height: 12),
            _buildLegalBasisPill(
              colors,
              primaryContainer,
              slide.legalBasisPl!.trim(),
            ),
          ],
          if (hasVisualDiagram) ...[
            const SizedBox(height: 18),
            OskSlideVisualDiagram(
              key: const Key('osk_lecture_visual_diagram'),
              diagramId: slide.visualDiagramId!,
              height: isExpandedFocusDesktop ? 330 : (isDesktop ? 260 : 220),
            ),
          ],
          if (!showDesktopSidePanel && hasSigns) ...[
            const SizedBox(height: 16),
            _buildRelatedSignsSection(
              colors,
              slide.relatedSignCodes,
              isDark: isDark,
            ),
          ],
          const SizedBox(height: 18),
          _buildKeyRuleCard(colors, slide.keyRuleHighlightPl),
          const SizedBox(height: 16),
          OskScannableTheorySteps(paragraphs: slide.bodyParagraphsPl),
          if (isDesktop) ...[
            if (hasComparison) ...[
              const SizedBox(height: 20),
              _buildComparisonTableCard(
                colors,
                slide.comparisonRows,
                isExpandedFocus: isExpandedFocusDesktop,
              ),
            ],
            if (hasMnemonic) ...[
              const SizedBox(height: 16),
              _buildMnemonicCard(colors, slide.mnemonicTipPl!.trim()),
            ],
            const SizedBox(height: 14),
            if (hasPracticalExample)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _buildPracticalExampleCard(
                        colors,
                        slide.practicalExamplePl!.trim(),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildWordTrapCard(colors, slide.wordTrapWarningPl),
                    ),
                  ],
                ),
              )
            else
              _buildWordTrapCard(colors, slide.wordTrapWarningPl),
          ] else ...[
            if (hasComparison || hasMnemonic || hasPracticalExample) ...[
              const SizedBox(height: 16),
              _buildMobileContextExtrasCard(
                colors: colors,
                slide: slide,
                reduceMotion: reduceMotion,
                hasComparison: hasComparison,
                hasMnemonic: hasMnemonic,
                hasPracticalExample: hasPracticalExample,
              ),
            ],
            const SizedBox(height: 14),
            _buildWordTrapCard(colors, slide.wordTrapWarningPl),
          ],
          if (hasInlineCheck) ...[
            const SizedBox(height: 20),
            _buildInlineCheckCard(
              context: context,
              colors: colors,
              slide: slide,
              reduceMotion: reduceMotion,
            ),
          ],
          _buildAnimatedReveal(
            reduceMotion: reduceMotion,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              reverseDuration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              transitionBuilder: (Widget child, Animation<double> animation) {
                if (reduceMotion) return child;
                return FadeTransition(opacity: animation, child: child);
              },
              child: _bilingualModeEnabled
                  ? Padding(
                      key: ValueKey<String>('bilingual_open_${slide.id}'),
                      padding: const EdgeInsets.only(top: 16),
                      child: _buildBilingualAssistancePanel(
                        context,
                        colors,
                        slide,
                      ),
                    )
                  : const SizedBox.shrink(
                      key: ValueKey<String>('bilingual_closed'),
                    ),
            ),
          ),
          if (_isLastSlide &&
              pedagogyPack != null &&
              widget.module.slides.length >= 4) ...[
            const SizedBox(height: 20),
            OskModulePracticalWorkshopCard(pack: pedagogyPack),
          ],
        ],
      ),
    );

    final ValueKey<String> slideTransitionKey =
        ValueKey<String>('osk_slide_${slide.id}');
    final Widget animatedMainContentCard = AnimatedSwitcher(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      reverseDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (Widget child, Animation<double> animation) {
        if (reduceMotion) return child;
        final bool isEntering = child.key == slideTransitionKey;
        final double dx =
            (isEntering ? 0.04 : -0.04) * _slideTransitionDirection;
        final Animation<Offset> offsetAnimation = Tween<Offset>(
          begin: Offset(dx, 0),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetAnimation,
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: slideTransitionKey,
        child: mainContentCard,
      ),
    );

    if (showDesktopSidePanel) {
      return SingleChildScrollView(
        controller: _contentScrollController,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: animatedMainContentCard),
                const SizedBox(width: 24),
                Expanded(
                  flex: 4,
                  child: _buildDesktopSidePanel(
                    colors: colors,
                    slide: slide,
                    isDark: isDark,
                    hasSigns: hasSigns,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      controller: _contentScrollController,
      padding: isDesktop
          ? const EdgeInsets.symmetric(horizontal: 32, vertical: 24)
          : const EdgeInsets.fromLTRB(12, 10, 12, 14),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isExpandedFocusDesktop ? 1040 : 880,
          ),
          child: animatedMainContentCard,
        ),
      ),
    );
  }

  Widget _buildMobileContextExtrasCard({
    required AppColorExtension colors,
    required OskLessonSlide slide,
    required bool reduceMotion,
    required bool hasComparison,
    required bool hasMnemonic,
    required bool hasPracticalExample,
  }) {
    final List<String> sectionNames = <String>[
      if (hasComparison) 'Zestawienie',
      if (hasMnemonic) 'Jak zapamiętać',
      if (hasPracticalExample) 'W praktyce',
    ];

    return Container(
      key: const Key('osk_lecture_mobile_context_section'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _mobileExtrasExpanded,
            label: 'Materiały pomocnicze: ${sectionNames.join(', ')}',
            child: InkWell(
              key: const Key('osk_lecture_mobile_context_toggle'),
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticService.selectionClick();
                _timerService.registerActivity(
                  type: OskStudyActivityType.tapOrClick,
                );
                setState(() {
                  _mobileExtrasExpanded = !_mobileExtrasExpanded;
                });
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.layers_outlined,
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Materiały pomocnicze',
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sectionNames.join(' • '),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        '${sectionNames.length}',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _mobileExtrasExpanded ? 0.5 : 0.0,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 22,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _mobileExtrasExpanded ? 1.0 : 0.0),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, double factor, Widget? child) {
              return ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: factor.clamp(0.0, 1.0),
                  child: IgnorePointer(
                    ignoring: !_mobileExtrasExpanded,
                    child: ExcludeSemantics(
                      excluding: !_mobileExtrasExpanded,
                      child: Opacity(
                        opacity: factor.clamp(0.0, 1.0),
                        child: child,
                      ),
                    ),
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Divider(height: 1, color: colors.border),
                  const SizedBox(height: 12),
                  if (hasComparison)
                    _buildComparisonTableCard(
                      colors,
                      slide.comparisonRows,
                    ),
                  if (hasMnemonic) ...[
                    if (hasComparison) const SizedBox(height: 12),
                    _buildMnemonicCard(colors, slide.mnemonicTipPl!.trim()),
                  ],
                  if (hasPracticalExample) ...[
                    if (hasComparison || hasMnemonic)
                      const SizedBox(height: 12),
                    _buildPracticalExampleCard(
                      colors,
                      slide.practicalExamplePl!.trim(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopSidePanel({
    required AppColorExtension colors,
    required OskLessonSlide slide,
    required bool isDark,
    required bool hasSigns,
  }) {
    return Column(
      key: const Key('osk_lecture_side_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDesktopSlidesOutlineCard(colors: colors, isDark: isDark),
        if (hasSigns) ...[
          const SizedBox(height: 18),
          _buildRelatedSignsSection(
            colors,
            slide.relatedSignCodes,
            isDark: isDark,
          ),
        ],
      ],
    );
  }

  Widget _buildDesktopSlidesOutlineCard({
    required AppColorExtension colors,
    required bool isDark,
  }) {
    final Set<String> completedIds = _repository.progress.completedSlideIds;
    final int totalSlides = widget.module.slides.length;
    final Color activeBg =
        isDark ? AppColors.primaryContainerDark : const Color(0xFFEFF6FF);

    return Container(
      key: const Key('osk_lecture_desktop_slides_panel'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.format_list_bulleted_rounded,
                size: 20,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Spis slajdów',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark ? colors.card : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  '${_currentSlideIndex + 1}/$totalSlides',
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 340),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: totalSlides,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (BuildContext context, int index) {
                final OskLessonSlide itemSlide = widget.module.slides[index];
                final bool isCurrent = index == _currentSlideIndex;
                final bool isDone = completedIds.contains(itemSlide.id);
                final bool isUnlocked =
                    isDone || isCurrent || index <= _currentSlideIndex;
                final String statusLabel = isCurrent
                    ? 'Aktualny'
                    : (isDone
                        ? 'Zaliczony'
                        : (isUnlocked ? 'Dostępny' : 'Zablokowany'));

                return Semantics(
                  button: isUnlocked,
                  selected: isCurrent,
                  label: 'Slajd ${index + 1}: ${itemSlide.titlePl}',
                  child: Material(
                    color: isCurrent
                        ? activeBg
                        : (isDark ? colors.card : AppColors.lightCard),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      key: Key('osk_lecture_side_slide_$index'),
                      borderRadius: BorderRadius.circular(12),
                      mouseCursor: isUnlocked
                          ? SystemMouseCursors.click
                          : SystemMouseCursors.basic,
                      onTap: isUnlocked
                          ? () => unawaited(_goToSlide(index))
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCurrent ? colors.primary : colors.border,
                            width: isCurrent ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                isDone
                                    ? Icons.check_circle_rounded
                                    : (isCurrent
                                        ? Icons.play_circle_filled_rounded
                                        : (isUnlocked
                                            ? Icons.radio_button_unchecked_rounded
                                            : Icons.lock_outline_rounded)),
                                size: 18,
                                color: isDone
                                    ? AppColors.success
                                    : (isCurrent
                                        ? colors.primary
                                        : colors.textSecondary),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${index + 1}. ${itemSlide.titlePl}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelLarge.copyWith(
                                      color: isUnlocked
                                          ? colors.textPrimary
                                          : colors.textSecondary,
                                      fontWeight: isCurrent
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    statusLabel,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: isCurrent
                                          ? colors.primary
                                          : colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildRelatedSignsSection(
    AppColorExtension colors,
    List<String> signCodes, {
    required bool isDark,
  }) {
    return Container(
      key: const Key('osk_lecture_signs_section'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.traffic_rounded, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Znaki z tego wykładu',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Kliknij tarczę znaku, aby powiększyć ją w skali 1:1.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: signCodes
                .map(
                  (String code) => Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? colors.border : AppColors.lightBorder,
                      ),
                    ),
                    child: RoadSignBadge(
                      key: Key('osk_lecture_sign_badge_$code'),
                      code: code,
                      size: 76,
                      showCodeLabel: true,
                      interactiveZoomOnTap: true,
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyRuleCard(AppColorExtension colors, String keyRuleText) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primaryContainer = isDark
        ? AppColors.primaryContainerDark
        : AppColors.primaryContainerLight;

    return Container(
      key: const Key('osk_lecture_key_rule_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: primaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '💡 Złota Zasada na Egzamin',
            style: AppTypography.titleSmall.copyWith(
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            keyRuleText,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWordTrapCard(AppColorExtension colors, String trapText) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const Key('osk_lecture_word_trap_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '⚠️ Pułapka WORD',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.warning : const Color(0xFF92400E),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            trapText,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? colors.textPrimary : const Color(0xFF0F172A),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegalBasisPill(
    AppColorExtension colors,
    Color primaryContainer,
    String legalBasisPl,
  ) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String displayLabel =
        legalBasisPl.startsWith('⚖️') ? legalBasisPl : '⚖️ $legalBasisPl';
    return Semantics(
      label: 'Podstawa prawna: $legalBasisPl',
      child: Container(
        key: const Key('osk_lecture_legal_basis_pill'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? primaryContainer : const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: colors.primary.withValues(alpha: isDark ? 0.45 : 0.25),
          ),
        ),
        child: Text(
          displayLabel,
          style: AppTypography.labelMedium.copyWith(
            color: isDark ? colors.textPrimary : const Color(0xFF0F172A),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildComparisonTableCard(
    AppColorExtension colors,
    List<OskSlideComparisonRow> rows, {
    bool isExpandedFocus = false,
  }) {
    return Container(
      key: const Key('osk_lecture_comparison_table'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              isExpandedFocus ? 20 : 16,
              12,
              isExpandedFocus ? 20 : 16,
              10,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.compare_arrows_rounded,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Zestawienie porównawcze (Wolno vs Zabronione)',
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          for (int i = 0; i < rows.length; i++) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _buildComparisonCell(
                      colors: colors,
                      text: rows[i].leftLabelPl,
                      isGood: rows[i].leftGood,
                      isExpandedFocus: isExpandedFocus,
                    ),
                  ),
                  VerticalDivider(width: 1, color: colors.border),
                  Expanded(
                    child: _buildComparisonCell(
                      colors: colors,
                      text: rows[i].rightLabelPl,
                      isGood: rows[i].rightGood,
                      isExpandedFocus: isExpandedFocus,
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1) Divider(height: 1, color: colors.border),
          ],
        ],
      ),
    );
  }

  Widget _buildComparisonCell({
    required AppColorExtension colors,
    required String text,
    required bool isGood,
    bool isExpandedFocus = false,
  }) {
    final Color statusColor = isGood ? AppColors.success : colors.error;
    final Color cellBg = isGood
        ? colors.successSurface.withValues(alpha: 0.45)
        : colors.errorSurface.withValues(alpha: 0.45);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isExpandedFocus ? 16 : 12,
        vertical: isExpandedFocus ? 13 : 10,
      ),
      color: cellBg,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isGood ? '✓' : '✕',
            style: AppTypography.titleSmall.copyWith(
              color: statusColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMnemonicCard(AppColorExtension colors, String mnemonicTipPl) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color mnemonicBg = isDark
        ? AppColors.proContainerDark.withValues(alpha: 0.45)
        : const Color(0xFFFFFBEB);
    final Color mnemonicHeadingColor =
        isDark ? AppColors.onProContainerDark : const Color(0xFF0F172A);
    final Color mnemonicBodyColor =
        isDark ? colors.textPrimary : const Color(0xFF0F172A);

    return Container(
      key: const Key('osk_lecture_mnemonic_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: mnemonicBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? AppColors.proPurple.withValues(alpha: 0.4)
              : AppColors.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🧠 Jak zapamiętać w 5 sekund',
            style: AppTypography.titleSmall.copyWith(
              color: mnemonicHeadingColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            mnemonicTipPl,
            style: AppTypography.bodyMedium.copyWith(
              color: mnemonicBodyColor,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPracticalExampleCard(
    AppColorExtension colors,
    String practicalExamplePl,
  ) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const Key('osk_lecture_practical_example_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? colors.successSurface : const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.success.withValues(alpha: isDark ? 0.4 : 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🚗 W praktyce na trasie WORD',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.success : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            practicalExamplePl,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? colors.textPrimary : const Color(0xFF0F172A),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedReveal({
    required bool reduceMotion,
    required AlignmentGeometry alignment,
    required Widget child,
  }) {
    if (reduceMotion) return child;
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      alignment: alignment,
      child: child,
    );
  }

  Widget _buildInlineCheckCard({
    required BuildContext context,
    required AppColorExtension colors,
    required OskLessonSlide slide,
    required bool reduceMotion,
  }) {
    final OskSlideInlineCheck check = slide.inlineCheck!;
    final int? selectedIndex = _selectedInlineAnswers[slide.id];
    final bool isAnswered = selectedIndex != null;
    final bool isCorrect = isAnswered && selectedIndex == check.correctOptionIndex;
    final bool isNudged = _nudgedInlineSlides.contains(slide.id) && !isAnswered;

    return AnimatedContainer(
      key: _inlineCheckKeyForSlide(slide.id),
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isAnswered
              ? (isCorrect ? AppColors.success : colors.error)
              : (isNudged ? AppColors.warning : colors.primary.withValues(alpha: 0.45)),
          width: isNudged || isAnswered ? 1.75 : 1.25,
        ),
      ),
      child: Column(
        key: const Key('osk_lecture_inline_check_card'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isAnswered
                    ? (isCorrect
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded)
                    : Icons.quiz_rounded,
                size: 20,
                color: isAnswered
                    ? (isCorrect ? AppColors.success : colors.error)
                    : colors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mikro-Pytanie Kontrolne',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isAnswered)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isCorrect ? colors.successSurface : colors.errorSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isCorrect ? 'Poprawnie ✓' : 'Sprawdź wyjaśnienie',
                    style: AppTypography.labelSmall.copyWith(
                      color: isCorrect ? AppColors.success : colors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (isNudged) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.warningSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                '👇 Udziel odpowiedzi poniżej przed przejściem do kolejnego slajdu.',
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            check.questionPl,
            style: AppTypography.bodyLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < check.optionsPl.length; i++) ...[
            _buildInlineCheckOption(
              colors: colors,
              slideId: slide.id,
              optionIndex: i,
              optionText: check.optionsPl[i],
              correctOptionIndex: check.correctOptionIndex,
              selectedIndex: selectedIndex,
            ),
            if (i < check.optionsPl.length - 1) const SizedBox(height: 8),
          ],
          _buildAnimatedReveal(
            reduceMotion: reduceMotion,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              reverseDuration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              transitionBuilder: (Widget child, Animation<double> animation) {
                if (reduceMotion) return child;
                return FadeTransition(opacity: animation, child: child);
              },
              child: isAnswered
                  ? Padding(
                      key: ValueKey<String>(
                        'inline_exp_${slide.id}_$isCorrect',
                      ),
                      padding: const EdgeInsets.only(top: 14),
                      child: Container(
                        key: const Key('osk_lecture_inline_explanation'),
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isCorrect
                              ? colors.successSurface
                              : colors.errorSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: (isCorrect ? AppColors.success : colors.error)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCorrect
                                  ? '✓ Świetnie! Poprawna odpowiedź.'
                                  : '✕ Błędna odpowiedź — zapamiętaj:',
                              style: AppTypography.titleSmall.copyWith(
                                color: isCorrect
                                    ? AppColors.success
                                    : colors.error,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              check.explanationPl,
                              style: AppTypography.bodyMedium.copyWith(
                                color: colors.textPrimary,
                                height: 1.45,
                              ),
                            ),
                            if (!isCorrect) ...[
                              const SizedBox(height: 8),
                              Text(
                                '👉 Kliknij teraz poprawny wariant powyżej, aby utrwalić właściwy odruch w pamięci.',
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(
                      key: ValueKey<String>('inline_exp_hidden'),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInlineCheckOption({
    required AppColorExtension colors,
    required String slideId,
    required int optionIndex,
    required String optionText,
    required int correctOptionIndex,
    required int? selectedIndex,
  }) {
    final bool isAnswered = selectedIndex != null;
    final bool isSelected = selectedIndex == optionIndex;
    final bool isCorrectOption = optionIndex == correctOptionIndex;

    Color bgColor = colors.card;
    Color borderColor = colors.border;
    Color iconColor = colors.textSecondary;
    IconData? trailingIcon;

    if (isAnswered) {
      if (isCorrectOption) {
        bgColor = colors.successSurface;
        borderColor = AppColors.success;
        iconColor = AppColors.success;
        trailingIcon = Icons.check_circle_rounded;
      } else if (isSelected) {
        bgColor = colors.errorSurface;
        borderColor = colors.error;
        iconColor = colors.error;
        trailingIcon = Icons.cancel_rounded;
      }
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: Key('osk_lecture_inline_option_$optionIndex'),
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticService.selectionClick();
          _timerService.registerActivity(type: OskStudyActivityType.tapOrClick);
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          setState(() {
            if (!_inlineFirstAttemptCorrect.containsKey(slideId)) {
              _inlineFirstAttemptCorrect[slideId] =
                  optionIndex == correctOptionIndex;
            }
            _selectedInlineAnswers[slideId] = optionIndex;
            _nudgedInlineSlides.remove(slideId);
          });
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: isSelected || (isAnswered && isCorrectOption) ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  optionText,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(trailingIcon, color: iconColor, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBilingualAssistancePanel(
    BuildContext context,
    AppColorExtension colors,
    OskLessonSlide slide,
  ) {
    final OskBilingualSlideAssistance assistance =
        OskForeignStudentBilingualHelper.buildSlideAssistance(
      slide: slide,
      targetLanguage: _bilingualTargetLanguage,
    );
    final OskGlossaryTerm command = assistance.featuredExaminerCommand;
    const String cmdUtteranceKey = 'osk_lecture_bilingual_command';
    final bool isCmdPlaying =
        _ttsService.isSpeaking && _ttsService.activeKey == cmdUtteranceKey;

    return Container(
      key: const Key('osk_lecture_bilingual_panel'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '🌐 PL ↔ ${OskForeignStudentBilingualHelper.languageFlagAndCode(_bilingualTargetLanguage)}',
                style: AppTypography.titleSmall.copyWith(
                  color: colors.primary,
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final AppLanguage lang
                      in OskForeignStudentBilingualHelper.foreignLanguages)
                    ChoiceChip(
                      key: Key('osk_lecture_bilingual_lang_${lang.code}'),
                      label: Text(
                        OskForeignStudentBilingualHelper.languageFlagAndCode(
                          lang,
                        ),
                      ),
                      selected: _bilingualTargetLanguage == lang,
                      onSelected: (_) {
                        HapticService.selectionClick();
                        setState(() {
                          _bilingualTargetLanguage = lang;
                        });
                      },
                      visualDensity: VisualDensity.compact,
                    ),
                  TextButton.icon(
                    key: const Key('osk_lecture_open_glossary_button'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => OskLegalGlossaryScreen(
                            initialForeignLanguage: _bilingualTargetLanguage,
                            ttsService: _ttsService,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.menu_book_rounded, size: 16),
                    label: Text(
                      'Słownik WORD (${OskForeignStudentBilingualHelper.glossaryTerms.length})',
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            assistance.translatedTitle,
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            assistance.translatedKeyRule,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            assistance.translatedWordTrap,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
              height: 1.45,
            ),
          ),
          if (assistance.translatedLegalBasis != null) ...[
            const SizedBox(height: 8),
            Text(
              key: const Key('osk_lecture_bilingual_legal_basis'),
              '⚖️ ${assistance.translatedLegalBasis!}',
              style: AppTypography.bodySmall.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ],
          if (assistance.translatedMnemonicTip != null) ...[
            const SizedBox(height: 6),
            Text(
              key: const Key('osk_lecture_bilingual_mnemonic_tip'),
              '💡 ${assistance.translatedMnemonicTip!}',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Komenda Egzaminatora WORD (PL):',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        command.polishTerm,
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        command.translationFor(_bilingualTargetLanguage),
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: const Key('osk_lecture_bilingual_command_tts_button'),
                  onPressed: () {
                    HapticService.selectionClick();
                    unawaited(
                      OskForeignStudentBilingualHelper.speakPolishCommand(
                        command.polishTerm,
                        ttsService: _ttsService,
                        utteranceKey: cmdUtteranceKey,
                      ),
                    );
                  },
                  icon: Icon(
                    isCmdPlaying
                        ? Icons.stop_circle_outlined
                        : Icons.volume_up_rounded,
                    size: 18,
                  ),
                  label: Text(isCmdPlaying ? 'Stop' : 'Wymowa PL'),
                ),
              ],
            ),
          ),
          if (assistance.matchedTerms.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: assistance.matchedTerms.map((OskGlossaryTerm term) {
                return Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '${term.polishTerm} → ${term.translationFor(_bilingualTargetLanguage)}',
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFirstAttemptFeedbackPill(
    AppColorExtension colors, {
    required bool firstAttemptCorrect,
    required bool currentlyCorrect,
  }) {
    final Color bgColor =
        firstAttemptCorrect ? colors.successSurface : colors.warningSurface;
    final Color borderColor = (firstAttemptCorrect
            ? AppColors.success
            : AppColors.warning)
        .withValues(alpha: 0.45);
    final IconData icon = firstAttemptCorrect
        ? Icons.check_circle_rounded
        : (currentlyCorrect
            ? Icons.replay_rounded
            : Icons.error_outline_rounded);
    final Color iconColor =
        firstAttemptCorrect ? AppColors.success : AppColors.warning;
    final String label = firstAttemptCorrect
        ? '✓ Za 1. razem poprawnie'
        : (currentlyCorrect
            ? '↺ 1. próba błędna — poprawiono'
            : '! 1. próba błędna — wybierz poprawną');

    return Container(
      key: const Key('osk_lecture_inline_first_attempt_feedback'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControlBar(
    BuildContext context,
    AppColorExtension colors,
    OskStudyTimerState timerState,
  ) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final OskLessonSlide? slide = _currentSlide;
    final bool? firstAttemptCorrect =
        slide == null ? null : _inlineFirstAttemptCorrect[slide.id];
    final bool currentlyCorrect = slide?.inlineCheck != null &&
        _selectedInlineAnswers[slide!.id] ==
            slide.inlineCheck!.correctOptionIndex;

    final bool canAdvance = timerState.canAdvanceSlide;
    final String desktopNextLabel = canAdvance
        ? (_isLastSlide
            ? 'Rozpocznij Test Zaliczeniowy Modułu ➔'
            : 'Następny slajd ➔')
        : timerState.nextButtonCountdownLabelPl;
    final String compactNextLabel = canAdvance
        ? (_isLastSlide ? 'Test modułu ➔' : 'Następny slajd ➔')
        : 'Czytaj (${timerState.remainingSlideSeconds} s)';

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isCompact = constraints.maxWidth < 760;

        if (isCompact) {
          return Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: BoxDecoration(
              color: colors.card,
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildAnimatedReveal(
                  reduceMotion: reduceMotion,
                  alignment: Alignment.topRight,
                  child: AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                      if (reduceMotion) return child;
                      return FadeTransition(opacity: animation, child: child);
                    },
                    child: firstAttemptCorrect != null
                        ? Padding(
                            key: ValueKey<String>(
                              'compact_attempt_${slide!.id}_${firstAttemptCorrect}_$currentlyCorrect',
                            ),
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: _buildFirstAttemptFeedbackPill(
                                colors,
                                firstAttemptCorrect: firstAttemptCorrect,
                                currentlyCorrect: currentlyCorrect,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(
                            key: ValueKey<String>('compact_attempt_none'),
                          ),
                  ),
                ),
                Row(
                  children: [
                    Tooltip(
                      message: 'Poprzedni slajd',
                      child: Semantics(
                        button: true,
                        label: 'Poprzedni slajd',
                        child: OutlinedButton(
                          key: const Key('osk_lecture_prev_slide_button'),
                          onPressed: _isFirstSlide ? null : _goToPreviousSlide,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            fixedSize: const Size(44, 44),
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Icon(Icons.arrow_back_rounded, size: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Dopytaj AI Instruktora o ten slajd',
                      child: Semantics(
                        button: true,
                        label: 'Dopytaj AI Instruktora o ten slajd',
                        child: OutlinedButton(
                          key: const Key('osk_lecture_ai_instructor_button'),
                          onPressed: _currentSlide == null
                              ? null
                              : _openAiInstructorForSlide,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome_rounded, size: 17),
                              SizedBox(width: 4),
                              Text('AI'),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        key: const Key('osk_lecture_next_slide_button'),
                        onPressed: canAdvance ? _handlePrimaryNextAction : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          backgroundColor: _isLastSlide && canAdvance
                              ? AppColors.success
                              : colors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          compactNextLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        final Widget aiButton = OutlinedButton.icon(
          key: const Key('osk_lecture_ai_instructor_button'),
          onPressed: _currentSlide == null ? null : _openAiInstructorForSlide,
          icon: const Icon(Icons.auto_awesome_rounded, size: 18),
          label: const Text('✨ Dopytaj AI Instruktora o ten slajd'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );

        final Widget prevButton = OutlinedButton(
          key: const Key('osk_lecture_prev_slide_button'),
          onPressed: _isFirstSlide ? null : _goToPreviousSlide,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text('⬅ Poprzedni slajd'),
        );

        final Widget nextButton = FilledButton(
          key: const Key('osk_lecture_next_slide_button'),
          onPressed: canAdvance ? _handlePrimaryNextAction : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size(44, 44),
            backgroundColor: _isLastSlide && canAdvance
                ? AppColors.success
                : colors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            desktopNextLabel,
            textAlign: TextAlign.center,
          ),
        );

        return Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: colors.card,
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Row(
                children: [
                  Flexible(child: aiButton),
                  const SizedBox(width: 12),
                  const Spacer(),
                  prevButton,
                  if (firstAttemptCorrect != null) ...[
                    const SizedBox(width: 10),
                    Flexible(
                      child: AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                          if (reduceMotion) return child;
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey<String>(
                            'desktop_attempt_${slide!.id}_${firstAttemptCorrect}_$currentlyCorrect',
                          ),
                          child: _buildFirstAttemptFeedbackPill(
                            colors,
                            firstAttemptCorrect: firstAttemptCorrect,
                            currentlyCorrect: currentlyCorrect,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 12),
                  Flexible(child: nextButton),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatDurationSeconds(int totalSeconds) {
    final int clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final int minutes = clamped ~/ 60;
    final int seconds = clamped % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}
