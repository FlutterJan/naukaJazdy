import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/accessibility/pjm_and_dyslexia_support.dart';
import 'package:nauka_jazdy/core/localization/multilingual_question_explanation_service.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/adaptive_layout.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/exam/exam_results_screen.dart';
import 'package:nauka_jazdy/features/exam/services/exam_media_preloader_service.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/exam/widgets/desktop_word_exam_station_layout.dart';
import 'package:nauka_jazdy/features/exam/widgets/exam_keyboard_shortcuts_controller.dart';
import 'package:nauka_jazdy/features/knowledge/services/legal_article_citation_resolver.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/related_road_signs_strip.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/shared/widgets/question_accessibility_controls.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:nauka_jazdy/features/exam/exam_results_screen.dart';
export 'package:nauka_jazdy/features/exam/widgets/desktop_word_exam_station_layout.dart';

/// Wsteczny alias zachowujący pełną kompatybilność z istniejącym routingiem i testami.
typedef TestQuestion = ExamQuestionScreen;

/// Fazy zegara zgodne z państwowym egzaminem teoretycznym WORD (PWPW Info-Car).
enum ExamTimerPhase {
  /// Faza 1 (Tak/Nie): 15 sekund na zapoznanie z pytaniem i pierwszym kadrem (wideo buforuje w tle).
  reading,

  /// Oczekiwanie na zbuforowanie filmu lub zdjęcia przez słabe łącze (zegar wstrzymany).
  bufferingWait,

  /// Faza 2 (Tak/Nie z filmem): odtwarzanie wideo (zegar odpowiedzi zatrzymany).
  playingVideo,

  /// Faza 3 (Tak/Nie): 15 sekund na decyzję po filmie lub po Fazie 1 zdjęcia.
  answeringBasic,

  /// Pytanie specjalistyczne A/B/C: jednolity czas 50 sekund (pauzowany przy buforowaniu).
  answeringSpecialized,
}

/// Symulator pytania egzaminacyjnego WORD (PWPW Info-Car):
/// - Część podstawowa (Tak/Nie): Faza 1 (15 s zapoznanie z buforowaniem wideo w tle) ->
///   Faza 2 (odtwarzanie filmu bez uciekającego czasu / oczekiwanie przy buforowaniu) ->
///   Faza 3 (15 s na decyzję).
/// - Część specjalistyczna (A/B/C): jednolity czas 50 s z pauzą na czas buforowania.
/// - Wizualny pasek czasu (`LinearProgressIndicator`) zielony -> żółty -> czerwony z pulsowaniem w ostatnich 5 s.
class ExamQuestionScreen extends StatefulWidget {
  static const int basicReadingSeconds = 15;
  static const int basicDecisionSeconds = 15;
  static const int specializedSeconds = WordExamGenerator.specializedTimeSeconds;
  static const int criticalPulseSeconds = 5;

  final int kategoriaPrawaJazdy;
  final List<int> index;
  final int akutlanyIndexPyt;
  final int indexTestu;
  final int currentScore;
  final List<Map<String, dynamic>> resultsList;
  final ExamSimulationMode examMode;
  final ExamFormat? examFormat;
  final ExamDifficultyMode difficultyMode;
  final bool initialStressAudioMuted;
  final int? suddenDeathInitialBest;
  final DateTime? examStartedAt;
  final bool timerEnabled;
  final Duration? globalTimeLimit;
  final String? customExamTitle;
  final MediaPreloaderService? preloader;
  @visibleForTesting
  final VoidCallback? onStressTickSound;
  @visibleForTesting
  final ExamVideoControllerBuilder? videoControllerBuilder;
  @visibleForTesting
  final ExamVideoSurfaceBuilder? videoSurfaceBuilder;
  @visibleForTesting
  final ExamPhotoProviderBuilder? photoProviderBuilder;
  @visibleForTesting
  final QuestionTtsService? ttsService;
  @visibleForTesting
  final Duration tickDuration;
  @visibleForTesting
  final DateTime Function()? nowProvider;
  final void Function(
    int score,
    int maxPoints,
    Duration elapsed,
    List<Map<String, dynamic>> results,
  )? onExamCompleted;

  const ExamQuestionScreen({
    super.key,
    required this.kategoriaPrawaJazdy,
    required this.index,
    required this.akutlanyIndexPyt,
    required this.indexTestu,
    required this.currentScore,
    this.resultsList = const [],
    this.examMode = ExamSimulationMode.officialWord,
    this.examFormat,
    this.difficultyMode = ExamDifficultyMode.standard,
    this.initialStressAudioMuted = false,
    this.suddenDeathInitialBest,
    this.examStartedAt,
    this.timerEnabled = true,
    this.globalTimeLimit,
    this.customExamTitle,
    this.preloader,
    this.onStressTickSound,
    this.videoControllerBuilder,
    this.videoSurfaceBuilder,
    this.photoProviderBuilder,
    this.ttsService,
    this.tickDuration = const Duration(seconds: 1),
    this.nowProvider,
    this.onExamCompleted,
  });

  /// Wyznacza płynny kolor paska czasu: zielony -> żółty -> czerwony (ostatnie 5 s).
  @visibleForTesting
  static Color resolveTimerColor({
    required int remainingSeconds,
    required int totalSeconds,
    required bool isPaused,
    required AppColorExtension colors,
  }) {
    if (isPaused) {
      return colors.secondary;
    }
    if (remainingSeconds <= criticalPulseSeconds) {
      return AppColors.error;
    }
    final double ratio = totalSeconds <= 0
        ? 0.0
        : (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
    final double criticalRatio =
        totalSeconds <= criticalPulseSeconds
            ? 0.0
            : (criticalPulseSeconds / totalSeconds);

    if (ratio >= 0.55) {
      final double t = ((1.0 - ratio) / 0.45).clamp(0.0, 1.0);
      return Color.lerp(AppColors.success, AppColors.warning, t) ??
          AppColors.success;
    }
    final double span = (0.55 - criticalRatio).clamp(0.01, 1.0);
    final double t = ((0.55 - ratio) / span).clamp(0.0, 1.0);
    return Color.lerp(AppColors.warning, AppColors.error, t) ??
        AppColors.warning;
  }

  @override
  State<ExamQuestionScreen> createState() => _ExamQuestionScreenState();
}

class _ExamQuestionScreenState extends State<ExamQuestionScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Timer? _timer;
  late final AnimationController _pulseController;
  final ValueNotifier<int> _countdownNotifier = ValueNotifier<int>(
    ExamQuestionScreen.basicReadingSeconds,
  );

  ExamTimerPhase _phase = ExamTimerPhase.reading;
  ExamMediaLoadState _mediaLoadState = ExamMediaLoadState.ready;
  int _phaseTotalSeconds = ExamQuestionScreen.basicReadingSeconds;
  int _playTrigger = 0;

  int get _countdown => _countdownNotifier.value;
  set _countdown(int value) {
    _countdownNotifier.value = value;
  }

  bool isYesNot = true;
  int odpowiedz = 0;
  bool _hasConfirmedTrainingAnswer = false;
  List<String> dane = List.filled(12, '');
  QuestionModel? _loadedQuestionModel;
  late final DateTime _examStartedAt;
  bool _isLifecyclePaused = false;
  DateTime? _backgroundPausedAt;
  Duration _pausedTotalDuration = Duration.zero;
  bool _isLoading = true;
  bool _isExitingQuestion = false;
  bool _reduceMotion = false;
  int _suddenDeathBestRecord = 0;
  int? _suddenDeathBaseline;
  bool _isPjmPipOpen = false;
  int _selectedPjmClipIndex = 0;

  MediaPreloaderService get _effectivePreloader =>
      widget.preloader ?? MediaPreloaderService.instance;

  QuestionTtsService get _ttsService =>
      widget.ttsService ?? QuestionTtsService.instance;

  AppLanguage get _currentAppLanguage => AppLanguage.values[
      T.aktualnyJezyk.clamp(0, AppLanguage.values.length - 1)];

  bool get _isHardcoreWordStress =>
      widget.difficultyMode == ExamDifficultyMode.hardcoreWordStress;

  bool get _isTrainingMode =>
      !_isHardcoreWordStress && widget.examMode == ExamSimulationMode.training;

  late bool _isStressAudioMuted;

  ExamFormat get _effectiveFormat =>
      widget.examFormat ??
      switch (widget.indexTestu) {
        -2 => ExamFormat.sprint,
        -3 => ExamFormat.suddenDeath,
        -4 => ExamFormat.custom,
        >= 0 => ExamFormat.trainingSet,
        _ => ExamFormat.fullWord,
      };

  bool get _isSuddenDeath => _effectiveFormat == ExamFormat.suddenDeath;

  MediaType get _mediaType {
    if (dane[3] == 'film' && dane[2].isNotEmpty) {
      return MediaType.video;
    }
    if (dane[2].isNotEmpty) {
      return MediaType.image;
    }
    return MediaType.none;
  }

  bool get _isMediaBuffering =>
      _mediaType != MediaType.none &&
      (_mediaLoadState == ExamMediaLoadState.loading ||
          _mediaLoadState == ExamMediaLoadState.buffering ||
          _mediaLoadState == ExamMediaLoadState.error);

  /// Czy odliczanie jest wstrzymane wyłącznie przez buforowanie sieciowe lub oczekiwanie na wideo.
  bool get _isBufferingPause {
    if (_isLoading || _isExitingQuestion || _hasConfirmedTrainingAnswer) {
      return false;
    }
    switch (_phase) {
      case ExamTimerPhase.bufferingWait:
        return true;
      case ExamTimerPhase.playingVideo:
        return false;
      case ExamTimerPhase.reading:
        return _mediaType == MediaType.image && _isMediaBuffering;
      case ExamTimerPhase.answeringBasic:
        return _mediaType == MediaType.image && _isMediaBuffering;
      case ExamTimerPhase.answeringSpecialized:
        return _isMediaBuffering;
    }
  }

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  /// Czy w bieżącym stanie zegar powinien stać w miejscu (film, buforowanie, pauza w tle lub po zatwierdzeniu w trybie treningowym).
  bool get _isClockPaused {
    if (!widget.timerEnabled && widget.globalTimeLimit == null) {
      return true;
    }
    if (_isLoading ||
        _isExitingQuestion ||
        _hasConfirmedTrainingAnswer ||
        _isLifecyclePaused) {
      return true;
    }
    if (_phase == ExamTimerPhase.playingVideo &&
        widget.globalTimeLimit == null) {
      return true;
    }
    return widget.globalTimeLimit == null && _isBufferingPause;
  }

  ({
    bool isCorrect,
    int pointsPossible,
    int pointsEarned,
    String correctAnswer,
  }) _evaluateSelectedAnswer() {
    bool isCorrect = false;
    final int points = int.tryParse(dane[10]) ?? 0;
    final String correctAnswer = dane[1];

    if (isYesNot) {
      if ((correctAnswer.contains('Tak') && odpowiedz == 2) ||
          (correctAnswer.contains('Nie') && odpowiedz == 1)) {
        isCorrect = true;
      }
    } else {
      if ((correctAnswer == 'A' && odpowiedz == 1) ||
          (correctAnswer == 'B' && odpowiedz == 2) ||
          (correctAnswer == 'C' && odpowiedz == 3)) {
        isCorrect = true;
      }
    }

    final int pointsEarned = (odpowiedz == 0) ? 0 : (isCorrect ? points : 0);
    return (
      isCorrect: isCorrect,
      pointsPossible: points,
      pointsEarned: pointsEarned,
      correctAnswer: correctAnswer,
    );
  }

  String? _selectedUserAnswerLabel() {
    if (odpowiedz == 0) return null;
    if (isYesNot) {
      return odpowiedz == 2 ? 'Tak' : 'Nie';
    }
    return switch (odpowiedz) {
      1 => 'A',
      2 => 'B',
      3 => 'C',
      _ => null,
    };
  }

  AiQuestionContext _buildTrainingAiContext({
    required String questionText,
    required String answer1,
    required String answer2,
    required String answer3,
    required int points,
  }) {
    final model = _loadedQuestionModel;
    final licenseCode =
        UserProgressModel.licenseCodeForIndex(widget.kategoriaPrawaJazdy);
    final userAns = _selectedUserAnswerLabel();
    if (model != null) {
      return AiQuestionContext.fromQuestionModel(
        model,
        languageCode: _currentAppLanguage.code,
        userAnswer: userAns,
        licenseCode: licenseCode,
      );
    }
    return AiQuestionContext(
      questionId: int.tryParse(dane[9].trim()),
      questionText: questionText,
      isYesNo: isYesNot,
      answerOptions: isYesNot
          ? <String>[T.t('Tak'), T.t('Nie')]
          : <String>[answer1, answer2, answer3],
      correctAnswer: dane[1],
      userAnswer: userAns,
      points: points.clamp(1, 3),
      thematicCategory: 'Egzamin państwowy WORD',
      explanationPl: dane[8].trim(),
      languageCode: _currentAppLanguage.code,
      licenseCode: licenseCode,
      questionTextPl: dane[0].trim().isNotEmpty ? dane[0].trim() : questionText,
    );
  }

  bool get _isCriticalLastFiveSeconds =>
      !_isClockPaused &&
      _countdown > 0 &&
      _countdown <= ExamQuestionScreen.criticalPulseSeconds;

  @override
  void initState() {
    super.initState();
    _isStressAudioMuted = widget.initialStressAudioMuted;
    WidgetsBinding.instance.addObserver(this);
    _examStartedAt = widget.examStartedAt ?? _now();
    _suddenDeathBaseline = widget.suddenDeathInitialBest;
    _suddenDeathBestRecord = widget.suddenDeathInitialBest ?? 0;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _loadSuddenDeathRecord();
    _loadQuestionData(synchronousInInitState: true);
  }

  Future<SharedPreferences> _resolvePrefs() async {
    if (mounted) {
      try {
        final provided = ProviderScope.containerOf(context, listen: false)
            .read(sharedPreferencesProvider);
        if (provided != null) return provided;
      } catch (_) {}
    }
    return SharedPreferences.getInstance();
  }

  Future<void> _loadSuddenDeathRecord() async {
    if (!_isSuddenDeath) return;
    final prefs = await _resolvePrefs();
    if (!mounted) return;
    final storedBest = ExamFormatStatsStore.readSuddenDeathBestStreak(
      prefs,
      widget.kategoriaPrawaJazdy,
    );
    setState(() {
      _suddenDeathBaseline ??= storedBest;
      _suddenDeathBestRecord =
          storedBest > _suddenDeathBestRecord ? storedBest : _suddenDeathBestRecord;
    });
  }

  Future<List<String>> processCsvDataAsync(int rowIndex) async {
    final loaded = await _loadCsvRowData(rowIndex);
    return loaded.fields;
  }

  static const List<String> _languageCodesByLegacyIndex = <String>[
    'pl',
    'en',
    'de',
    'uk',
  ];

  ({List<String> fields, QuestionModel? model})? _tryBuildQuestionFromCache(
    int rowIndex,
  ) {
    final repo = QuestionRepository.instance;
    if (!repo.isInitialized) return null;

    QuestionModel? model = repo.getQuestionByCsvRow(rowIndex);
    if (model != null && model.lp != rowIndex) {
      model = null;
      for (final candidate in repo.allQuestions) {
        if (candidate.lp == rowIndex) {
          model = candidate;
          break;
        }
      }
    }
    if (model == null) return null;

    final int langIndex = T.aktualnyJezyk;
    final String langCode =
        (langIndex >= 0 && langIndex < _languageCodesByLegacyIndex.length)
            ? _languageCodesByLegacyIndex[langIndex]
            : 'pl';
    final List<String> answers = model.getAnswers(langCode);
    final List<String> fields = List<String>.filled(12, '');
    fields[0] = model.getQuestion(langCode);
    fields[1] = model.correctAnswer;
    fields[2] = model.mediaFileName;
    fields[3] = model.mediaType == MediaType.video ? 'film' : 'zdjecie';
    fields[4] = answers.isNotEmpty ? answers[0] : '';
    fields[5] = answers.length > 1 ? answers[1] : '';
    fields[6] = answers.length > 2 ? answers[2] : '';
    fields[7] = model.id.toString();
    fields[8] = model.explanationPl;
    fields[9] = model.lp.toString();
    fields[10] = model.points.toString();
    fields[11] = QuestionRepository.normalizeThematicCategory(
      model.thematicCategory,
    );
    return (fields: fields, model: model);
  }

  Future<({List<String> fields, QuestionModel? model})> _loadCsvRowData(
    int rowIndex,
  ) async {
    final cached = _tryBuildQuestionFromCache(rowIndex);
    if (cached != null) return cached;

    final int przesuniecie = T.aktualnyJezyk;
    final int x = przesuniecie > 0 ? przesuniecie * 4 + 7 : 0;
    const String assetPath = 'assets/DANE1.csv';
    final List<String> loadedDane = List.filled(12, '');
    QuestionModel? parsedModel;

    try {
      final String input = await rootBundle.loadString(assetPath);
      final List<List<dynamic>> rows = QuestionRepository.parseCsvRows(input);

      if (rowIndex < rows.length) {
        final row = rows[rowIndex];
        final values = row.map((cell) => cell.toString()).toList();
        parsedModel = QuestionRepository.buildNormalizedQuestion(row);

        if (values.length > 27) {
          loadedDane[0] = values[2 + x];
          loadedDane[1] = values[6];
          loadedDane[2] = values[7].replaceAll('.wmv', '');
          loadedDane[3] = values[7].contains('.wmv') ? 'film' : 'zdjecie';
          loadedDane[4] = values[3 + x];
          loadedDane[5] = values[4 + x];
          loadedDane[6] = values[5 + x];
          loadedDane[7] = values[1];
          loadedDane[8] = values[27];
          loadedDane[9] = values[0];
          loadedDane[10] = values[25];
          loadedDane[11] =
              QuestionRepository.normalizeThematicCategory(values[26]);
        }
      }
    } catch (_) {
      // Pozostaw puste pola w przypadku błędu odczytu CSV.
    }

    return (fields: loadedDane, model: parsedModel);
  }

  void _applyLoadedQuestion(
    ({List<String> fields, QuestionModel? model}) loaded, {
    required bool useSetState,
  }) {
    final loadedDane = loaded.fields;

    final bool yesNoQuestion =
        loadedDane[1].contains('Tak') || loadedDane[1].contains('Nie');
    final MediaType resolvedType =
        (loadedDane[3] == 'film' && loadedDane[2].isNotEmpty)
            ? MediaType.video
            : (loadedDane[2].isNotEmpty ? MediaType.image : MediaType.none);

    void updateFields() {
      dane = loadedDane;
      _loadedQuestionModel = loaded.model;
      isYesNot = yesNoQuestion;
      odpowiedz = 0;
      _hasConfirmedTrainingAnswer = false;
      _playTrigger = 0;
      _mediaLoadState = resolvedType == MediaType.none
          ? ExamMediaLoadState.ready
          : ExamMediaLoadState.loading;

      if (widget.globalTimeLimit != null) {
        final int remainingTotal =
            (widget.globalTimeLimit! - _elapsedSinceStart())
                .inSeconds
                .clamp(0, widget.globalTimeLimit!.inSeconds);
        _phase = yesNoQuestion
            ? ExamTimerPhase.answeringBasic
            : ExamTimerPhase.answeringSpecialized;
        _countdown = remainingTotal;
        _phaseTotalSeconds = widget.globalTimeLimit!.inSeconds;
      } else if (!widget.timerEnabled) {
        _phase = yesNoQuestion
            ? ExamTimerPhase.answeringBasic
            : ExamTimerPhase.answeringSpecialized;
        _countdown = 0;
        _phaseTotalSeconds = 1;
      } else if (yesNoQuestion) {
        _phase = ExamTimerPhase.reading;
        _countdown = ExamQuestionScreen.basicReadingSeconds;
        _phaseTotalSeconds = ExamQuestionScreen.basicReadingSeconds;
      } else {
        _phase = ExamTimerPhase.answeringSpecialized;
        _countdown = ExamQuestionScreen.specializedSeconds;
        _phaseTotalSeconds = ExamQuestionScreen.specializedSeconds;
      }

      _isLoading = false;
    }

    if (useSetState) {
      setState(updateFields);
    } else {
      updateFields();
    }

    _syncTimerAndPulse();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _schedulePreloadNextQuestion();
      }
    });
  }

  Future<void> _loadQuestionData({bool synchronousInInitState = false}) async {
    if (widget.index.isEmpty ||
        widget.akutlanyIndexPyt < 0 ||
        widget.akutlanyIndexPyt >= widget.index.length) {
      if (synchronousInInitState) {
        _isLoading = false;
      } else if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    final cached = _tryBuildQuestionFromCache(
      widget.index[widget.akutlanyIndexPyt],
    );
    if (cached != null) {
      _applyLoadedQuestion(cached, useSetState: !synchronousInInitState);
      return;
    }

    final loaded =
        await _loadCsvRowData(widget.index[widget.akutlanyIndexPyt]);
    if (!mounted) return;
    _applyLoadedQuestion(loaded, useSetState: true);
  }

  Future<void> _schedulePreloadNextQuestion() async {
    final int nextPos = widget.akutlanyIndexPyt + 1;
    if (nextPos < 0 || nextPos >= widget.index.length) return;
    if (!QuestionRepository.instance.isInitialized) {
      try {
        await QuestionRepository.instance.ensureInitialized();
      } catch (_) {
        return;
      }
    }
    if (!mounted) return;

    const QuestionModel emptyPlaceholder = QuestionModel(
      lp: 0,
      id: 0,
      questionText: <String, String>{},
      answers: <String, List<String>>{},
      correctAnswer: '',
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: <String>[],
      thematicCategory: '',
      explanationPl: '',
    );

    final List<QuestionModel> resolvedQuestions = List<QuestionModel>.generate(
      widget.index.length,
      (int idx) {
        if (idx <= widget.akutlanyIndexPyt ||
            idx > widget.akutlanyIndexPyt + 3) {
          return emptyPlaceholder;
        }
        return QuestionRepository.instance
                .getQuestionByCsvRow(widget.index[idx]) ??
            emptyPlaceholder;
      },
      growable: false,
    );

    unawaited(
      _effectivePreloader
          .prefetchWindow(
            questions: resolvedQuestions,
            currentIndex: widget.akutlanyIndexPyt,
            ahead: 3,
            context: context,
          )
          .catchError((_) {}),
    );

    if (widget.preloader == null) {
      unawaited(
        ExamMediaPreloaderService.instance
            .preloadUpcomingByCsvRows(
              context,
              csvRows: widget.index,
              currentIndex: widget.akutlanyIndexPyt,
              questionResolver: QuestionRepository.instance.getQuestionByCsvRow,
            )
            .catchError((_) {}),
      );
    }
  }

  @override
  void didUpdateWidget(covariant ExamQuestionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.akutlanyIndexPyt != widget.akutlanyIndexPyt ||
        oldWidget.index != widget.index) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _schedulePreloadNextQuestion();
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion != disableAnimations) {
      _reduceMotion = disableAnimations;
      if (_reduceMotion) {
        if (_pulseController.isAnimating || _pulseController.value != 0.0) {
          _pulseController.stop();
          _pulseController.value = 0.0;
        }
      } else if (!_isLoading) {
        _syncTimerAndPulse();
      }
    }
  }

  void _syncTimerAndPulse() {
    if (!mounted) return;
    if (_isClockPaused) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(widget.tickDuration, (_) => _onTimerTick());
    }

    if (_isCriticalLastFiveSeconds && !_reduceMotion) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else if (_pulseController.isAnimating || _pulseController.value != 0.0) {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _isExitingQuestion) return;

    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _ttsService.stop();
        if (!_isLifecyclePaused) {
          setState(() {
            _isLifecyclePaused = true;
            _backgroundPausedAt ??= _now();
          });
          _syncTimerAndPulse();
        }
      case AppLifecycleState.resumed:
        if (!_isLifecyclePaused) return;
        final DateTime? pausedAt = _backgroundPausedAt;
        final Duration backgroundDuration;
        if (pausedAt == null) {
          backgroundDuration = Duration.zero;
        } else {
          final Duration diff = _now().difference(pausedAt);
          backgroundDuration = diff.isNegative ? Duration.zero : diff;
        }

        if (_isTrainingMode) {
          setState(() {
            _isLifecyclePaused = false;
            _backgroundPausedAt = null;
            _pausedTotalDuration += backgroundDuration;
          });
          _syncTimerAndPulse();
        } else {
          _advanceOfficialClockForBackground(backgroundDuration.inSeconds);
        }
    }
  }

  void _advanceOfficialClockForBackground(int elapsedSeconds) {
    final bool wasClockSuspended = _isLoading ||
        _isExitingQuestion ||
        _phase == ExamTimerPhase.playingVideo ||
        _isBufferingPause;

    setState(() {
      _isLifecyclePaused = false;
      _backgroundPausedAt = null;
    });

    if (wasClockSuspended || elapsedSeconds <= 0) {
      _syncTimerAndPulse();
      return;
    }

    if (elapsedSeconds < _countdown) {
      _countdown -= elapsedSeconds;
      _syncTimerAndPulse();
      return;
    }

    // W oficjalnym trybie WORD czas fazy upłynął w trakcie pobytu w tle.
    if (_phase == ExamTimerPhase.reading) {
      if (_mediaType == MediaType.video) {
        _onStartVideoRequested();
        return;
      }

      final int overflowSeconds = elapsedSeconds - _countdown;
      if (overflowSeconds < ExamQuestionScreen.basicDecisionSeconds) {
        setState(() {
          _phase = ExamTimerPhase.answeringBasic;
          _phaseTotalSeconds = ExamQuestionScreen.basicDecisionSeconds;
          _countdown =
              ExamQuestionScreen.basicDecisionSeconds - overflowSeconds;
        });
        _syncTimerAndPulse();
        return;
      }
    }

    _countdown = 0;
    _timer?.cancel();
    _timer = null;
    _pulseController.stop();
    HapticService.vibrate();
    _calculateAndGoNext();
  }

  Duration _elapsedSinceStart() {
    final Duration rawElapsed = _now().difference(_examStartedAt);
    final Duration adjusted = rawElapsed - _pausedTotalDuration;
    return adjusted.isNegative ? Duration.zero : adjusted;
  }

  void _onTimerTick() {
    if (!mounted || _isClockPaused) {
      _syncTimerAndPulse();
      return;
    }

    if (widget.globalTimeLimit != null) {
      final int remainingTotal =
          (widget.globalTimeLimit! - _elapsedSinceStart()).inSeconds;
      if (remainingTotal <= 0) {
        _countdown = 0;
        _timer?.cancel();
        _timer = null;
        _pulseController.stop();
        HapticService.vibrate();
        _calculateAndGoNext(forceFinishOnGlobalTimeout: true);
        return;
      }
      _countdown = remainingTotal;
      _syncTimerAndPulse();
      return;
    }

    if (!widget.timerEnabled) {
      _syncTimerAndPulse();
      return;
    }

    if (_countdown > 1) {
      // Odświeża wyłącznie pasek zegara bez przebudowy całego ekranu i wideo.
      _countdown--;
      _triggerStressTickSound();
      _syncTimerAndPulse();
      return;
    }

    // Czas bieżącej fazy dobiegł końca.
    if (_phase == ExamTimerPhase.reading) {
      if (_mediaType == MediaType.video) {
        _onStartVideoRequested();
      } else {
        _enterBasicAnsweringPhase();
      }
      return;
    }

    _countdown = 0;
    _timer?.cancel();
    _timer = null;
    _pulseController.stop();
    HapticService.vibrate();
    _calculateAndGoNext();
  }

  void _triggerStressTickSound() {
    if (!_isHardcoreWordStress || _isStressAudioMuted) return;
    if (_phase == ExamTimerPhase.reading) return;
    if (_countdown <= 0 ||
        _countdown > ExamQuestionScreen.criticalPulseSeconds) {
      return;
    }
    widget.onStressTickSound?.call();
    try {
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}
    HapticService.selectionClick();
  }

  void _onStartVideoRequested() {
    if (!mounted || _isExitingQuestion) return;
    if (!isYesNot || _mediaType != MediaType.video) return;
    if (_phase != ExamTimerPhase.reading) return;

    _timer?.cancel();
    _timer = null;

    setState(() {
      _playTrigger++;
      _countdown = ExamQuestionScreen.basicDecisionSeconds;
      _phaseTotalSeconds = ExamQuestionScreen.basicDecisionSeconds;

      if (_mediaLoadState == ExamMediaLoadState.finished) {
        _phase = ExamTimerPhase.answeringBasic;
      } else if (_mediaLoadState == ExamMediaLoadState.playing) {
        _phase = ExamTimerPhase.playingVideo;
      } else {
        // Jeśli wideo jeszcze się buforuje lub oczekuje na start playbacku,
        // zegar odpowiedzi pozostaje wstrzymany.
        _phase = ExamTimerPhase.bufferingWait;
      }
    });

    _syncTimerAndPulse();
  }

  void _enterBasicAnsweringPhase() {
    if (!mounted || _isExitingQuestion) return;
    setState(() {
      _phase = ExamTimerPhase.answeringBasic;
      _countdown = ExamQuestionScreen.basicDecisionSeconds;
      _phaseTotalSeconds = ExamQuestionScreen.basicDecisionSeconds;
    });
    _syncTimerAndPulse();
  }

  void _onMediaStateChanged(ExamMediaLoadState nextState) {
    if (!mounted || _isExitingQuestion) return;
    if (_mediaLoadState == nextState) return;

    setState(() {
      _mediaLoadState = nextState;

      if (isYesNot && _mediaType == MediaType.video) {
        if (_phase == ExamTimerPhase.bufferingWait) {
          if (nextState == ExamMediaLoadState.playing) {
            _phase = ExamTimerPhase.playingVideo;
          } else if (nextState == ExamMediaLoadState.finished) {
            _phase = ExamTimerPhase.answeringBasic;
            _countdown = ExamQuestionScreen.basicDecisionSeconds;
            _phaseTotalSeconds = ExamQuestionScreen.basicDecisionSeconds;
          }
        } else if (_phase == ExamTimerPhase.playingVideo) {
          if (nextState == ExamMediaLoadState.loading ||
              nextState == ExamMediaLoadState.buffering ||
              nextState == ExamMediaLoadState.error) {
            _phase = ExamTimerPhase.bufferingWait;
          } else if (nextState == ExamMediaLoadState.finished) {
            _phase = ExamTimerPhase.answeringBasic;
            _countdown = ExamQuestionScreen.basicDecisionSeconds;
            _phaseTotalSeconds = ExamQuestionScreen.basicDecisionSeconds;
          }
        }
      }
    });

    _syncTimerAndPulse();
  }

  Future<void> _saveTestResult(
    int score,
    int maxPoints, {
    required Duration elapsed,
    required List<Map<String, dynamic>> resultsList,
  }) async {
    SharedPreferences? providedPrefs;
    ProviderContainer? container;
    if (mounted) {
      try {
        container = ProviderScope.containerOf(context, listen: false);
        providedPrefs = container.read(sharedPreferencesProvider);
      } catch (_) {}
    }

    final prefs = providedPrefs ?? await SharedPreferences.getInstance();
    final String key =
        'test_result_kat_${widget.kategoriaPrawaJazdy}_index_${widget.indexTestu}';
    final Map<String, dynamic> testData = <String, dynamic>{
      'score': score,
      'maxPoints': maxPoints,
    };
    await prefs.setString(key, jsonEncode(testData));
    await prefs.setInt(
      'last_test_score_kat_${widget.kategoriaPrawaJazdy}',
      score,
    );

    final int durationSeconds = elapsed.inSeconds < 0 ? 0 : elapsed.inSeconds;
    await ExamHistoryRepository.instance.recordAttempt(
      licenseCategory: UserProgressModel.licenseCodeForIndex(
        widget.kategoriaPrawaJazdy,
      ),
      score: score,
      maxPoints: maxPoints,
      passed: WordExamGenerator.isPassingScore(score),
      durationSeconds: durationSeconds,
      wrongQuestionIds: extractWrongExamQuestionIds(resultsList),
      testIndex: widget.indexTestu,
      examMode: widget.examMode,
      prefs: prefs,
    );
    await GamificationService.instance.recordExamCompleted(prefs: prefs);

    if (mounted && container != null) {
      try {
        container.read(progressRevisionProvider.notifier).bump();
        container.read(examHistoryRevisionProvider.notifier).bump();
        container.read(gamificationRevisionProvider.notifier).bump();
      } catch (_) {}
    }
  }

  Future<void> _saveSprintResult(int score, int maxPoints) async {
    final prefs = await _resolvePrefs();
    await ExamFormatStatsStore.saveSprintLastResult(
      prefs,
      licenseIndex: widget.kategoriaPrawaJazdy,
      score: score,
      maxPoints: maxPoints,
    );
    await GamificationService.instance.recordExamCompleted(prefs: prefs);
    _bumpProgressProviders();
  }

  Future<({int bestStreak, bool isNewRecord})> _saveSuddenDeathResult(
    int streak, {
    int? initialBaseline,
  }) async {
    final prefs = await _resolvePrefs();
    final saved = await ExamFormatStatsStore.saveSuddenDeathStreak(
      prefs,
      licenseIndex: widget.kategoriaPrawaJazdy,
      streak: streak,
      initialBestBaseline: initialBaseline,
    );
    await GamificationService.instance.recordExamCompleted(prefs: prefs);
    _bumpProgressProviders();
    return saved;
  }

  void _bumpProgressProviders() {
    if (!mounted) return;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      container.read(progressRevisionProvider.notifier).bump();
      container.read(examHistoryRevisionProvider.notifier).bump();
      container.read(gamificationRevisionProvider.notifier).bump();
    } catch (_) {}
  }

  void _confirmTrainingAnswer() {
    if (!_isTrainingMode ||
        odpowiedz == 0 ||
        _hasConfirmedTrainingAnswer ||
        _isExitingQuestion) {
      return;
    }
    final evaluation = _evaluateSelectedAnswer();
    if (evaluation.isCorrect) {
      HapticService.mediumImpact();
    } else {
      HapticService.heavyImpact();
    }
    setState(() {
      _hasConfirmedTrainingAnswer = true;
    });
    _syncTimerAndPulse();
  }

  Future<void> _calculateAndGoNext({
    bool forceFinishOnGlobalTimeout = false,
  }) async {
    _timer?.cancel();
    _timer = null;
    _pulseController.stop();
    _ttsService.stop();

    if (!_isExitingQuestion && mounted) {
      setState(() {
        _isExitingQuestion = true;
      });
    }

    final evaluation = _evaluateSelectedAnswer();
    final bool isCorrect = evaluation.isCorrect;
    final int points = evaluation.pointsPossible;
    final int pointsEarned = evaluation.pointsEarned;
    final String correctAnswer = evaluation.correctAnswer;
    final int newScore = widget.currentScore + pointsEarned;

    String userAnswerString;
    if (odpowiedz == 0) {
      userAnswerString = T.t('Brak');
    } else if (isYesNot) {
      userAnswerString = (odpowiedz == 1) ? T.t('Nie') : T.t('Tak');
    } else {
      userAnswerString = (odpowiedz == 1)
          ? 'A'
          : (odpowiedz == 2)
              ? 'B'
              : 'C';
    }

    final Map<String, dynamic> resultData = <String, dynamic>{
      'questionText': dane[0],
      'userAnswer': userAnswerString,
      'correctAnswer': correctAnswer,
      'isCorrect': isCorrect,
      'points': pointsEarned,
      'pointsPossible': points,
      'questionId': dane[7],
      'mediaFile': dane[2],
      'mediaType': dane[3],
      'thematicCategory': dane[11],
      'explanation': dane[8],
      if (!isYesNot) 'answers': <String>[dane[4], dane[5], dane[6]],
      if (_loadedQuestionModel != null) 'questionModel': _loadedQuestionModel,
    };

    final int? answeredQuestionId = int.tryParse(dane[7].trim());
    if (answeredQuestionId != null) {
      await ProgressRepository.instance.ensureInitialized();
      await ProgressRepository.instance.recordQuestionAnswer(
        licenseCode: UserProgressModel.licenseCodeForIndex(
          widget.kategoriaPrawaJazdy,
        ),
        questionId: answeredQuestionId,
        isCorrect: isCorrect,
      );
      if (_phase != ExamTimerPhase.reading &&
          odpowiedz != 0 &&
          _countdown <= 1) {
        final prefs = await _resolvePrefs();
        await WordExamStressStore.recordLastSecondAnswer(
          prefs,
          licenseCode: UserProgressModel.licenseCodeForIndex(
            widget.kategoriaPrawaJazdy,
          ),
          questionId: answeredQuestionId,
        );
      }
      if (mounted) {
        try {
          ProviderScope.containerOf(context, listen: false)
              .read(progressRevisionProvider.notifier)
              .bump();
        } catch (_) {}
      }
    }

    final List<Map<String, dynamic>> newResultsList =
        List<Map<String, dynamic>>.from(widget.resultsList)..add(resultData);

    final bool suddenDeathEndedByError = _isSuddenDeath && !isCorrect;
    final bool reachedLastQuestion =
        widget.akutlanyIndexPyt >= widget.index.length - 1;
    final bool shouldFinishExam = suddenDeathEndedByError ||
        reachedLastQuestion ||
        forceFinishOnGlobalTimeout;

    if (shouldFinishExam) {
      final Duration rawElapsed = _now().difference(_examStartedAt);
      final Duration adjustedElapsed =
          _isTrainingMode ? (rawElapsed - _pausedTotalDuration) : rawElapsed;
      final Duration elapsed =
          adjustedElapsed.isNegative ? Duration.zero : adjustedElapsed;
      int finalScoreToShow = newScore;
      int? sdBestStreak;
      bool sdIsNewRecord = false;

      if (_effectiveFormat == ExamFormat.sprint) {
        await _saveSprintResult(newScore, WordExamGenerator.sprintMaxPoints);
      } else if (_isSuddenDeath) {
        HapticService.heavyImpact();
        final int streak =
            newResultsList.where((r) => r['isCorrect'] == true).length;
        final saved = await _saveSuddenDeathResult(
          streak,
          initialBaseline: _suddenDeathBaseline ?? _suddenDeathBestRecord,
        );
        finalScoreToShow = streak;
        sdBestStreak = saved.bestStreak;
        sdIsNewRecord = saved.isNewRecord;
    } else if (_effectiveFormat == ExamFormat.custom) {
        // Egzamin celowany ma zmienną pulę punktów; nie nadpisuje głównego wyniku WORD.
      } else {
        const int maxPointsInTest = WordExamGenerator.maxPoints;
        await _saveTestResult(
          newScore,
          maxPointsInTest,
          elapsed: elapsed,
          resultsList: newResultsList,
        );
        if (_isHardcoreWordStress) {
          final prefs = await _resolvePrefs();
          await WordExamStressStore.saveHardcoreStressResult(
            prefs,
            licenseIndex: widget.kategoriaPrawaJazdy,
            score: newScore,
            maxPoints: maxPointsInTest,
          );
          if (WordExamGenerator.isPassingScore(newScore)) {
            await GamificationService.instance.unlockWordStressResistantBadge(
              prefs: prefs,
            );
            _bumpProgressProviders();
          }
        }
      }

      await _effectivePreloader.evictUnusedPreloads();

      if (!mounted) return;
      if (widget.onExamCompleted != null) {
        final int maxPoints = switch (_effectiveFormat) {
          ExamFormat.sprint => WordExamGenerator.sprintMaxPoints,
          ExamFormat.custom => newResultsList.fold<int>(
              0,
              (sum, r) => sum + ((r['pointsPossible'] as int?) ?? 0),
            ),
          _ => WordExamGenerator.maxPoints,
        };
        widget.onExamCompleted!(
          finalScoreToShow,
          maxPoints,
          elapsed,
          newResultsList,
        );
        return;
      }
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.pushReplacement(
          '/exam/results',
          extra: TestResultsRouteArgs(
            score: finalScoreToShow,
            totalQuestions: newResultsList.length,
            results: newResultsList,
            elapsedDuration: elapsed,
            kategoriaPrawaJazdy: widget.kategoriaPrawaJazdy,
            examMode: widget.examMode,
            examFormat: _effectiveFormat,
            difficultyMode: widget.difficultyMode,
            suddenDeathBestStreak: sdBestStreak,
            isNewRecord: sdIsNewRecord,
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => TestResultsScreen(
              score: finalScoreToShow,
              totalQuestions: newResultsList.length,
              results: newResultsList,
              elapsedDuration: elapsed,
              kategoriaPrawaJazdy: widget.kategoriaPrawaJazdy,
              examMode: widget.examMode,
              examFormat: _effectiveFormat,
              difficultyMode: widget.difficultyMode,
              suddenDeathBestStreak: sdBestStreak,
              isNewRecord: sdIsNewRecord,
            ),
          ),
        );
      }
    } else {
      if (_isSuddenDeath && isCorrect) {
        final int currentStreak = widget.akutlanyIndexPyt + 1;
        if (currentStreak > _suddenDeathBestRecord) {
          _suddenDeathBestRecord = currentStreak;
          await _saveSuddenDeathResult(
            currentStreak,
            initialBaseline: _suddenDeathBaseline,
          );
        }
      }
      if (!mounted) return;
      final router = GoRouter.maybeOf(context);
      final int nextPos = widget.akutlanyIndexPyt + 1;
      final int resolvedBaseline =
          _suddenDeathBaseline ?? _suddenDeathBestRecord;
      if (router != null && widget.onExamCompleted == null) {
        router.pushReplacement(
          '/exam/simulation/${widget.indexTestu}?q=$nextPos',
          extra: TestSimulationRouteArgs(
            kategoriaPrawaJazdy: widget.kategoriaPrawaJazdy,
            index: widget.index,
            currentPos: nextPos,
            currentScore: newScore,
            resultsList: newResultsList,
            examMode: widget.examMode,
            examFormat: _effectiveFormat,
            difficultyMode: widget.difficultyMode,
            stressAudioMuted: _isStressAudioMuted,
            suddenDeathInitialBest: _isSuddenDeath ? resolvedBaseline : null,
            examStartedAt: _examStartedAt,
            timerEnabled: widget.timerEnabled,
            globalTimeLimit: widget.globalTimeLimit,
            customExamTitle: widget.customExamTitle,
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ExamQuestionScreen(
              key: ValueKey('exam_${widget.indexTestu}_$nextPos'),
              kategoriaPrawaJazdy: widget.kategoriaPrawaJazdy,
              index: widget.index,
              akutlanyIndexPyt: nextPos,
              indexTestu: widget.indexTestu,
              currentScore: newScore,
              resultsList: newResultsList,
              examMode: widget.examMode,
              examFormat: _effectiveFormat,
              difficultyMode: widget.difficultyMode,
              initialStressAudioMuted: _isStressAudioMuted,
              suddenDeathInitialBest: _isSuddenDeath ? resolvedBaseline : null,
              examStartedAt: _examStartedAt,
              timerEnabled: widget.timerEnabled,
              globalTimeLimit: widget.globalTimeLimit,
              customExamTitle: widget.customExamTitle,
              preloader: widget.preloader,
              videoControllerBuilder: widget.videoControllerBuilder,
              videoSurfaceBuilder: widget.videoSurfaceBuilder,
              photoProviderBuilder: widget.photoProviderBuilder,
              ttsService: widget.ttsService,
              tickDuration: widget.tickDuration,
              nowProvider: widget.nowProvider,
              onStressTickSound: widget.onStressTickSound,
              onExamCompleted: widget.onExamCompleted,
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pulseController.dispose();
    _countdownNotifier.dispose();
    _ttsService.stop();
    super.dispose();
  }

  String _phaseLabelText() {
    if (_hasConfirmedTrainingAnswer) {
      return T.t('Tryb Treningowy • Odpowiedź zatwierdzona');
    }
    if (widget.globalTimeLimit != null) {
      return T.t('Sprint na czas • Łączny limit arkusza');
    }
    if (!widget.timerEnabled) {
      return T.t('Tryb bez limitu czasu');
    }
    if (_phase == ExamTimerPhase.playingVideo) {
      return T.t('Odtwarzanie filmu...');
    }
    if (_phase == ExamTimerPhase.bufferingWait || _isBufferingPause) {
      if (_mediaType == MediaType.video) {
        return T.t('Buforowanie wideo...');
      }
      if (_mediaType == MediaType.image) {
        return T.t('Buforowanie zdjęcia...');
      }
      return T.t('Oczekiwanie na multimedia...');
    }
    switch (_phase) {
      case ExamTimerPhase.reading:
        return T.t('Faza 1 • Zapoznanie z pytaniem');
      case ExamTimerPhase.answeringBasic:
        return _mediaType == MediaType.video
            ? T.t('Faza 3 • Czas na odpowiedź')
            : T.t('Faza 2 • Czas na odpowiedź');
      case ExamTimerPhase.answeringSpecialized:
        return T.t('Czas na odpowiedź (A/B/C)');
      case ExamTimerPhase.bufferingWait:
      case ExamTimerPhase.playingVideo:
        return T.t('Odtwarzanie filmu...');
    }
  }

  String _timerCapsuleText([int? countdownOverride]) {
    if (widget.globalTimeLimit != null) {
      final int seconds = (countdownOverride ?? _countdown).clamp(0, 86400);
      final int mins = seconds ~/ 60;
      final int secs = seconds % 60;
      return '⏱ ${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    if (!widget.timerEnabled) {
      return T.t('Bez limitu');
    }
    if (_phase == ExamTimerPhase.playingVideo) {
      return T.t('Odtwarzanie filmu...');
    }
    if (_isBufferingPause) {
      return T.t('Buforowanie...');
    }
    final int seconds = countdownOverride ?? _countdown;
    return "${T.t('Czas:')} $seconds s";
  }

  @override
  Widget build(BuildContext context) {
    try {
      T.syncFromLanguage(
        ProviderScope.containerOf(context, listen: false)
            .read(appSettingsProvider)
            .language,
      );
    } catch (_) {}
    final colors = context.appColors;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(T.t('Ładowanie pytania...')),
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
        ),
        backgroundColor: colors.background,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final double rawHeight = MediaQuery.of(context).size.height;

    final String pytanie = dane[0];
    final String odpowiedz1 = dane[4];
    final String odpowiedz2 = dane[5];
    final String odpowiedz3 = dane[6];
    final String nrPytania = dane[7];
    final int pkt = int.tryParse(dane[10]) ?? 0;

    final bool paused = _isClockPaused;
    final bool bufferingPause = _isBufferingPause;
    final String partTitle =
        isYesNot ? T.t('Część Podstawowa') : T.t('Część Specjalistyczna');
    final int questionNumber = widget.akutlanyIndexPyt + 1;
    final int totalQuestions = widget.index.length;
    final evaluation =
        _hasConfirmedTrainingAnswer ? _evaluateSelectedAnswer() : null;
    final String appBarTitle = switch (_effectiveFormat) {
      ExamFormat.sprint => T.t('Szybki Sprint 10/25'),
      ExamFormat.suddenDeath => T.t('Nagła Śmierć'),
      _ => T.t('Egzamin WORD'),
    };
    final String statusPartLabel = _isSuddenDeath
        ? T.tf('Seria: {streak} • Rekord: {best}', {
            'streak': widget.akutlanyIndexPyt,
            'best': _suddenDeathBestRecord,
          })
        : T.tf('{part} • Pytanie {current} / {total}', {
            'part': partTitle,
            'current': questionNumber,
            'total': totalQuestions,
          });

    void handleSelectOption(int value) {
      if (_hasConfirmedTrainingAnswer || _isExitingQuestion) return;
      setState(() {
        odpowiedz = value;
      });
    }

    void handleKeyboardAdvance() {
      if (_isExitingQuestion || odpowiedz == 0) return;
      if (_isTrainingMode && !_hasConfirmedTrainingAnswer) {
        _confirmTrainingAnswer();
        return;
      }
      _calculateAndGoNext();
    }

    Widget buildMediaSection({EdgeInsetsGeometry margin = EdgeInsets.zero}) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            child: ExamMediaViewer(
              key: ValueKey('exam_media_viewer_$nrPytania'),
              mediaFileName: dane[2],
              mediaType: _mediaType,
              preloader: _effectivePreloader,
              controllerBuilder: widget.videoControllerBuilder,
              videoSurfaceBuilder: widget.videoSurfaceBuilder,
              photoProviderBuilder: widget.photoProviderBuilder,
              // Dla pytań podstawowych Tak/Nie wideo ładuje 1. klatkę
              // i buforuje w tle bez autostartu do Fazy 2.
              autoPlay: !isYesNot && _mediaType == MediaType.video,
              playTrigger: _playTrigger,
              examMode: true,
              onStartVideoRequested: isYesNot && _mediaType == MediaType.video
                  ? _onStartVideoRequested
                  : null,
              onMediaStateChanged: _onMediaStateChanged,
              onVideoFinished: () {
                if (isYesNot &&
                    (_phase == ExamTimerPhase.playingVideo ||
                        _phase == ExamTimerPhase.bufferingWait)) {
                  _enterBasicAnsweringPhase();
                }
              },
              margin: margin,
            ),
          ),
          if (isYesNot &&
              _mediaType == MediaType.video &&
              _phase == ExamTimerPhase.reading)
            Padding(
              padding: EdgeInsets.only(
                left: margin.horizontal / 2,
                right: margin.horizontal / 2,
                top: 6,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _mediaLoadState == ExamMediaLoadState.ready
                        ? ValueListenableBuilder<int>(
                            valueListenable: _countdownNotifier,
                            builder: (context, countdownSec, _) => Text(
                              T.tf(
                                'Pierwsza klatka gotowa • odtwarzanie ruszy po {sec} s',
                                {'sec': countdownSec},
                              ),
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          )
                        : Text(
                            T.t('Wideo buforuje się w tle...'),
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    key: const Key('exam_start_video_button'),
                    onPressed: _onStartVideoRequested,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(T.t('Start wideo')),
                  ),
                ],
              ),
            )
          else if (isYesNot &&
              _mediaType != MediaType.video &&
              _phase == ExamTimerPhase.reading)
            Padding(
              padding: EdgeInsets.only(
                left: margin.horizontal / 2,
                right: margin.horizontal / 2,
                top: 6,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      T.t(
                        'Po fazie zapoznania rozpocznie się 15 s na odpowiedź',
                      ),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    key: const Key('exam_skip_reading_button'),
                    onPressed: _enterBasicAnsweringPhase,
                    child: Text(T.t('Przejdź do odpowiedzi')),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    Widget buildAccessibilitySection() {
      return AppSettingsScopeBuilder(
        builder: (context, settingsState) {
          final bool dyslexiaTtsEnabled = settingsState.dyslexiaTtsModeEnabled;
          return ValueListenableBuilder<bool>(
            valueListenable: _ttsService.isSpeakingListenable,
            builder: (context, isSpeaking, _) {
              final bool hasPjm = _loadedQuestionModel?.hasPjmVideo ?? false;
              void handleTtsToggle() {
                final bool canRevealExplanation =
                    _isTrainingMode && _hasConfirmedTrainingAnswer;
                _ttsService.toggleSpeakRaw(
                  utteranceKey:
                      'exam_${widget.indexTestu}_${widget.akutlanyIndexPyt}_${canRevealExplanation ? 'exp' : 'q'}',
                  questionText: pytanie,
                  isYesNo: isYesNot,
                  answers: isYesNot
                      ? const <String>[]
                      : <String>[odpowiedz1, odpowiedz2, odpowiedz3],
                  language: _currentAppLanguage,
                  includeExplanation: canRevealExplanation,
                  correctAnswer: canRevealExplanation ? dane[1] : null,
                  explanationPl: canRevealExplanation
                      ? (_loadedQuestionModel?.explanationPl ?? dane[8])
                      : null,
                );
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  QuestionAccessibilityBar(
                    isSpeaking: isSpeaking,
                    hasPjm: hasPjm,
                    isPjmOpen: _isPjmPipOpen,
                    onToggleTts: handleTtsToggle,
                    onTogglePjm: hasPjm
                        ? () {
                            setState(() {
                              _selectedPjmClipIndex = 0;
                              _isPjmPipOpen = !_isPjmPipOpen;
                            });
                          }
                        : null,
                  ),
                  if (dyslexiaTtsEnabled) ...[
                    const SizedBox(height: 8),
                    DyslexiaReadAloudButton(
                      isSpeaking: isSpeaking,
                      onPressed: handleTtsToggle,
                    ),
                  ],
                ],
              );
            },
          );
        },
      );
    }

    Widget buildAnswersSection() {
      if (isYesNot) {
        return YesNoAnswerBar(
          selectedValue: odpowiedz == 0 ? null : odpowiedz,
          correctAnswer: _hasConfirmedTrainingAnswer ? dane[1] : null,
          mode: _hasConfirmedTrainingAnswer
              ? AnswerMode.study
              : AnswerMode.exam,
          enabled: !_hasConfirmedTrainingAnswer,
          onSelected: handleSelectOption,
        );
      }
      return AbcAnswerList(
        options: [odpowiedz1, odpowiedz2, odpowiedz3],
        selectedValue: odpowiedz == 0 ? null : odpowiedz,
        correctAnswer: _hasConfirmedTrainingAnswer ? dane[1] : null,
        mode:
            _hasConfirmedTrainingAnswer ? AnswerMode.study : AnswerMode.exam,
        enabled: !_hasConfirmedTrainingAnswer,
        onSelected: handleSelectOption,
      );
    }

    Future<void> openTrainingAiInstructor() async {
      _ttsService.stop();
      final bool allowed = await SubscriptionPaywallTriggers.guardFeatureTrial(
        context,
        ProTrialFeature.aiInstructor,
      );
      if (!allowed || !context.mounted) return;
      showAiInstructorSheet(
        context,
        questionContext: _buildTrainingAiContext(
          questionText: pytanie,
          answer1: odpowiedz1,
          answer2: odpowiedz2,
          answer3: odpowiedz3,
          points: pkt,
        ),
      );
    }

    Widget buildTrainingFeedbackSection({bool includeRelatedSigns = false}) {
      if (evaluation == null) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TrainingFeedbackCard(
            isCorrect: evaluation.isCorrect,
            pointsEarned: evaluation.pointsEarned,
            pointsPossible: evaluation.pointsPossible,
            correctAnswer: evaluation.correctAnswer,
            runningTotalScore: widget.currentScore + evaluation.pointsEarned,
            explanation: dane[8].trim(),
            languageCode: _currentAppLanguage.code,
            questionModel: _loadedQuestionModel,
          ),
          if (includeRelatedSigns)
            _loadedQuestionModel != null
                ? RelatedRoadSignsStrip.fromQuestion(
                    question: _loadedQuestionModel!,
                    languageCode: _currentAppLanguage.code,
                  )
                : RelatedRoadSignsStrip.fromQuestionData(
                    questionText: pytanie,
                    explanationPl: dane[8],
                    answers: isYesNot
                        ? const <String>[]
                        : <String>[odpowiedz1, odpowiedz2, odpowiedz3],
                    languageCode: _currentAppLanguage.code,
                  ),
          const SizedBox(height: 10),
          AskAiInstructorButton(
            key: const Key('exam_training_ask_ai_button'),
            onPressed: openTrainingAiInstructor,
          ),
        ],
      );
    }

    Widget buildPrimaryActionButton() {
      final bool isWideDesktop = MediaQuery.sizeOf(context).width >=
          ExamKeyboardShortcutsController.wideScreenBreakpoint;
      return SizedBox(
        width: double.infinity,
        child: (_isTrainingMode && !_hasConfirmedTrainingAnswer)
            ? FilledButton.icon(
                key: const Key('exam_confirm_answer_button'),
                onPressed: odpowiedz != 0 ? _confirmTrainingAnswer : null,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.warning,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  T.t('Zatwierdź odpowiedź'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              )
            : FilledButton.icon(
                key: const Key('exam_next_button'),
                onPressed: odpowiedz != 0 ? _calculateAndGoNext : null,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.arrow_forward),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        T.t('Następne pytanie'),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (isWideDesktop) ...[
                      const SizedBox(width: 8),
                      KeyboardShortcutKeyBadge(
                        key: const Key('key_hint_space'),
                        label: '${T.t('Spacja')} ➔',
                        inverted: true,
                      ),
                    ],
                  ],
                ),
              ),
      );
    }

    Widget buildExamIdCaption({bool centered = true}) {
      return Text(
        T.tf(
          'ID: #{id} • Zmiana odpowiedzi możliwa przed przejściem dalej',
          {'id': nrPytania},
        ),
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: AppTypography.labelSmall.copyWith(
          color: colors.textSecondary,
        ),
      );
    }

    final String phaseLabel = _phaseLabelText();
    final bool isPlayingVideoPhase = _phase == ExamTimerPhase.playingVideo;
    final Widget statusPanel = RepaintBoundary(
      child: ValueListenableBuilder<int>(
        valueListenable: _countdownNotifier,
        builder: (context, countdownSeconds, _) {
          final Color barColor = ExamQuestionScreen.resolveTimerColor(
            remainingSeconds: countdownSeconds,
            totalSeconds: _phaseTotalSeconds,
            isPaused: paused,
            colors: colors,
          );
          final double barProgress = _phaseTotalSeconds <= 0
              ? 0.0
              : (countdownSeconds / _phaseTotalSeconds).clamp(0.0, 1.0);
          final bool isCriticalNow = !paused &&
              countdownSeconds > 0 &&
              countdownSeconds <= ExamQuestionScreen.criticalPulseSeconds;

          return _ExamStatusPanel(
            partLabel: statusPartLabel,
            pointsValue: pkt,
            timerCapsuleText: _timerCapsuleText(countdownSeconds),
            phaseLabel: phaseLabel,
            countdownSeconds: countdownSeconds,
            totalSeconds: _phaseTotalSeconds,
            progress: barProgress,
            color: barColor,
            isPaused: paused,
            isBuffering: bufferingPause,
            isPlayingVideo: isPlayingVideoPhase,
            isCritical: isCriticalNow,
            pulseAnimation: _pulseController,
          );
        },
      ),
    );

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bool isDesktopWordStation = MediaQuery.sizeOf(context).width >= 1024.0;
    final String licenseCode =
        UserProgressModel.licenseCodeForIndex(widget.kategoriaPrawaJazdy);
    final String desktopPartCounterLabel = _isSuddenDeath
        ? T.tf('Seria: {streak} • Rekord: {best}', {
            'streak': widget.akutlanyIndexPyt,
            'best': _suddenDeathBestRecord,
          })
        : (widget.index.length == WordExamGenerator.totalQuestionsCount &&
                widget.akutlanyIndexPyt < WordExamGenerator.basicQuestionsCount)
            ? T.tf('Część podstawowa ({current} z {total})', {
                'current': questionNumber,
                'total': WordExamGenerator.basicQuestionsCount,
              })
            : (widget.index.length == WordExamGenerator.totalQuestionsCount &&
                    widget.akutlanyIndexPyt >=
                        WordExamGenerator.basicQuestionsCount)
                ? T.tf('Część specjalistyczna ({current} z {total})', {
                    'current':
                        questionNumber - WordExamGenerator.basicQuestionsCount,
                    'total': WordExamGenerator.specializedQuestionsCount,
                  })
                : T.tf('{part} ({current} z {total})', {
                    'part': partTitle,
                    'current': questionNumber,
                    'total': totalQuestions,
                  });

    return ExamKeyboardListener(
      isYesNo: isYesNot,
      canSelectAnswer: !_hasConfirmedTrainingAnswer && !_isExitingQuestion,
      isStudyMode: _isTrainingMode,
      onSelectOption: handleSelectOption,
      onAdvanceOrSubmit: handleKeyboardAdvance,
      onToggleAiInstructor: _isTrainingMode ? openTrainingAiInstructor : null,
      onReplayVideo: (_isTrainingMode && _mediaType == MediaType.video)
          ? () => setState(() => _playTrigger++)
          : null,
      onHintRequested: _isTrainingMode
          ? () => showQuestionHintSheet(
                context,
                explanationPl:
                    _loadedQuestionModel?.explanationPl ?? dane[8],
                languageCode: _currentAppLanguage.code,
                points: pkt,
              )
          : null,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: isDesktopWordStation
            ? null
            : AppBar(
                toolbarHeight: 54,
                automaticallyImplyLeading: false,
                backgroundColor: colors.background,
                surfaceTintColor: Colors.transparent,
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        appBarTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleLarge.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      key: _isHardcoreWordStress
                          ? const Key('hardcore_stress_mode_badge')
                          : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _isHardcoreWordStress
                            ? AppColors.error.withValues(alpha: 0.14)
                            : _isTrainingMode
                                ? colors.warningSurface
                                : colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _isHardcoreWordStress
                            ? '🔥 STRES WORD'
                            : _isTrainingMode
                                ? T.t('Tryb Treningowy')
                                : T.t('Tryb Państwowy'),
                        style: AppTypography.labelSmall.copyWith(
                          color: _isHardcoreWordStress
                              ? (isDark
                                  ? AppColors.error
                                  : const Color(0xFFB91C1C))
                              : _isTrainingMode
                                  ? (isDark
                                      ? colors.warning
                                      : const Color(0xFFB45309))
                                  : (isDark
                                      ? colors.primary
                                      : AppColors.primaryHover),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (_isHardcoreWordStress)
                    IconButton(
                      key: const Key('hardcore_stress_mute_button'),
                      tooltip: _isStressAudioMuted
                          ? 'Włącz tykanie zegara'
                          : 'Wycisz tykanie zegara',
                      onPressed: () {
                        setState(() {
                          _isStressAudioMuted = !_isStressAudioMuted;
                        });
                      },
                      icon: Icon(
                        _isStressAudioMuted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        color: _isStressAudioMuted
                            ? colors.textSecondary
                            : AppColors.error,
                      ),
                    ),
                  IconButton(
                    tooltip: T.t('Zakończ egzamin'),
                    onPressed: () {
                      showAlertDialog(
                        context,
                        answeredCount: widget.resultsList.length,
                        refundDailyExamOnEarlyExit:
                            _effectiveFormat == ExamFormat.fullWord &&
                            widget.indexTestu < 0 &&
                            !_isHardcoreWordStress,
                      );
                    },
                    icon: const Icon(
                      Icons.cancel,
                      color: Color.fromARGB(160, 244, 67, 54),
                    ),
                  ),
                ],
              ),
        body: IgnorePointer(
          ignoring: _isExitingQuestion,
          child: AnimatedOpacity(
            key: const Key('exam_question_exit_fade'),
            opacity: _isExitingQuestion ? 0.0 : 1.0,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 1024.0) {
                  final Widget? relatedSignsWidget =
                      (_isTrainingMode && _hasConfirmedTrainingAnswer)
                          ? (_loadedQuestionModel != null
                              ? RelatedRoadSignsStrip.fromQuestion(
                                  question: _loadedQuestionModel!,
                                  languageCode: _currentAppLanguage.code,
                                )
                              : RelatedRoadSignsStrip.fromQuestionData(
                                  questionText: pytanie,
                                  explanationPl: dane[8],
                                  answers: isYesNot
                                      ? const <String>[]
                                      : <String>[
                                          odpowiedz1,
                                          odpowiedz2,
                                          odpowiedz3,
                                        ],
                                  languageCode: _currentAppLanguage.code,
                                ))
                          : null;

                  return ValueListenableBuilder<int>(
                    valueListenable: _countdownNotifier,
                    builder: (context, countdownSeconds, _) {
                      final Color barColor = ExamQuestionScreen.resolveTimerColor(
                        remainingSeconds: countdownSeconds,
                        totalSeconds: _phaseTotalSeconds,
                        isPaused: paused,
                        colors: colors,
                      );
                      final double barProgress = _phaseTotalSeconds <= 0
                          ? 0.0
                          : (countdownSeconds / _phaseTotalSeconds)
                              .clamp(0.0, 1.0);
                      final bool isCriticalNow = !paused &&
                          countdownSeconds > 0 &&
                          countdownSeconds <=
                              ExamQuestionScreen.criticalPulseSeconds;

                      return AppSettingsScopeBuilder(
                        builder: (context, settingsState) {
                          final QuestionModel? activeModel =
                              _loadedQuestionModel;
                          final bool showPjmPanel =
                              settingsState.pjmModeEnabled &&
                                  activeModel != null &&
                                  activeModel.hasPjmTranslation;

                          return DesktopWordExamStationLayout(
                            licenseCategoryCode: licenseCode,
                            partCounterLabel: desktopPartCounterLabel,
                            pointsValue: pkt,
                            isTrainingMode: _isTrainingMode,
                            phaseLabel: phaseLabel,
                            countdownSeconds: countdownSeconds,
                            totalSeconds: _phaseTotalSeconds,
                            timerProgress: barProgress,
                            timerColor: barColor,
                            isClockPaused: paused,
                            isBuffering: bufferingPause,
                            isPlayingVideo: isPlayingVideoPhase,
                            isCriticalTime: isCriticalNow,
                            pulseAnimation: _pulseController,
                            onFinishExamPressed: () => showAlertDialog(
                              context,
                              answeredCount: widget.resultsList.length,
                              refundDailyExamOnEarlyExit:
                                  _effectiveFormat == ExamFormat.fullWord &&
                                  widget.indexTestu < 0 &&
                                  !_isHardcoreWordStress,
                            ),
                            mediaSection: buildMediaSection(),
                            questionText: pytanie,
                            questionId: nrPytania,
                            isYesNo: isYesNot,
                            showHintShortcut: _isTrainingMode,
                            answersSection: buildAnswersSection(),
                            accessibilitySection: buildAccessibilitySection(),
                            trainingFeedbackSection: evaluation != null
                                ? buildTrainingFeedbackSection()
                                : null,
                            relatedSignsStrip: relatedSignsWidget,
                            primaryActionButton: buildPrimaryActionButton(),
                            topAccessibilityToggles:
                                const AccessibilityModeQuickToggles(
                                    compact: true),
                            dyslexiaModeEnabled:
                                settingsState.dyslexiaTtsModeEnabled,
                            pjmStatusBadge: settingsState.pjmModeEnabled &&
                                    activeModel != null
                                ? PjmTranslationAvailabilityBadge(
                                    question: activeModel,
                                    isPanelOpen: _isPjmPipOpen,
                                    onTap: activeModel.hasPjmTranslation
                                        ? () {
                                            setState(() {
                                              _selectedPjmClipIndex = 0;
                                              _isPjmPipOpen = !_isPjmPipOpen;
                                            });
                                          }
                                        : null,
                                  )
                                : null,
                            pjmPanelSection: showPjmPanel
                                ? PjmInterpreterVideoPanel(
                                    question: activeModel,
                                    videoControllerBuilder:
                                        widget.videoControllerBuilder,
                                    videoSurfaceBuilder:
                                        widget.videoSurfaceBuilder,
                                  )
                                : null,
                          );
                        },
                      );
                    },
                  );
                }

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
                      child: Column(
                        children: [
                          statusPanel,
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                4,
                                20,
                                12,
                              ),
                              child: Row(
                                key: const Key('exam_two_column_layout'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    flex: 11,
                                    child: SingleChildScrollView(
                                      primary: false,
                                      padding: const EdgeInsets.only(
                                        right: 10,
                                        bottom: 12,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          buildMediaSection(),
                                          const SizedBox(height: 10),
                                          buildExamIdCaption(centered: false),
                                          const SizedBox(height: 8),
                                          KeyboardShortcutsStrip(
                                            isYesNo: isYesNot,
                                            showHintShortcut: _isTrainingMode,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    flex: 10,
                                    child: SingleChildScrollView(
                                      primary: false,
                                      padding: const EdgeInsets.only(
                                        left: 6,
                                        bottom: 16,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(18),
                                            decoration: BoxDecoration(
                                              color: colors.card,
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                              border: Border.all(
                                                color: isDark
                                                    ? colors.border
                                                    : AppColors.lightBorderStrong,
                                              ),
                                              boxShadow: isDark
                                                  ? null
                                                  : AppColors.lightCardShadows,
                                            ),
                                            child: Text(
                                              pytanie,
                                              textAlign: TextAlign.start,
                                              style: AppTypography.bodyLarge
                                                  .copyWith(
                                                fontSize: 17,
                                                height: 1.45,
                                                color: colors.textPrimary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          buildAnswersSection(),
                                          const SizedBox(height: 12),
                                          buildAccessibilitySection(),
                                          buildTrainingFeedbackSection(
                                            includeRelatedSigns: true,
                                          ),
                                          const SizedBox(height: 18),
                                          buildPrimaryActionButton(),
                                        ],
                                      ),
                                    ),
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

                final double uiWidth = AdaptiveLayout.compactContentWidth(
                  constraints.maxWidth,
                );
                return Center(
                  child: SizedBox(
                    width: uiWidth,
                    child: Column(
                      children: [
                        statusPanel,
                        Expanded(
                          child: SingleChildScrollView(
                            primary: false,
                            child: Column(
                              children: [
                                SizedBox(height: rawHeight * 0.01),
                                buildMediaSection(
                                  margin: EdgeInsets.symmetric(
                                    horizontal: uiWidth * 0.04,
                                    vertical: uiWidth * 0.015,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: uiWidth * 0.04,
                                  ),
                                  child: buildAccessibilitySection(),
                                ),
                                Container(
                                  margin: EdgeInsets.symmetric(
                                    horizontal: uiWidth * 0.04,
                                    vertical: 14,
                                  ),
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
                                    boxShadow: isDark
                                        ? null
                                        : AppColors.lightCardShadows,
                                  ),
                                  child: Text(
                                    pytanie,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodyLarge.copyWith(
                                      fontSize: 17,
                                      height: 1.45,
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                SizedBox(height: rawHeight * 0.01),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: uiWidth * 0.04,
                                  ),
                                  child: buildAnswersSection(),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: uiWidth * 0.04,
                                  ),
                                  child: buildTrainingFeedbackSection(
                                    includeRelatedSigns: true,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: uiWidth * 0.04,
                                  ),
                                  child: buildPrimaryActionButton(),
                                ),
                                const SizedBox(height: 10),
                                buildExamIdCaption(centered: true),
                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (_isHardcoreWordStress)
              Positioned(
                top: 8,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  ignoring: true,
                  child: ValueListenableBuilder<int>(
                    valueListenable: _countdownNotifier,
                    builder: (context, countdownSeconds, _) {
                      final bool showCriticalWarning = !_isClockPaused &&
                          _phase != ExamTimerPhase.reading &&
                          countdownSeconds > 0 &&
                          countdownSeconds <=
                              ExamQuestionScreen.criticalPulseSeconds;
                      if (!showCriticalWarning) {
                        return const SizedBox.shrink();
                      }
                      return Center(
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            final double opacity = reduceMotion
                                ? 1.0
                                : (0.85 + 0.15 * _pulseController.value);
                            return Opacity(opacity: opacity, child: child);
                          },
                          child: Container(
                            key: const Key('hardcore_stress_critical_warning'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppColors.error.withValues(alpha: 0.35),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '⚠️ OSTATNIE $countdownSeconds s! DECYDUJ TERAZ!',
                                  style: AppTypography.labelMedium.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            if (_isPjmPipOpen && (_loadedQuestionModel?.hasPjmVideo ?? false))
              Positioned.fill(
                child: PjmPipOverlay(
                  clips: _loadedQuestionModel!.availablePjmClips,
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
          ),
        ),
      ),
    );
  }
}

class _ExamStatusPanel extends StatelessWidget {
  final String partLabel;
  final int pointsValue;
  final String timerCapsuleText;
  final String phaseLabel;
  final int countdownSeconds;
  final int totalSeconds;
  final double progress;
  final Color color;
  final bool isPaused;
  final bool isBuffering;
  final bool isPlayingVideo;
  final bool isCritical;
  final Animation<double> pulseAnimation;

  const _ExamStatusPanel({
    required this.partLabel,
    required this.pointsValue,
    required this.timerCapsuleText,
    required this.phaseLabel,
    required this.countdownSeconds,
    required this.totalSeconds,
    required this.progress,
    required this.color,
    required this.isPaused,
    required this.isBuffering,
    required this.isPlayingVideo,
    required this.isCritical,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    try {
      T.syncFromLanguage(
        ProviderScope.containerOf(context, listen: false)
            .read(appSettingsProvider)
            .language,
      );
    } catch (_) {}
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Color pointsAccent = switch (pointsValue) {
      3 => isDark ? AppColors.error : const Color(0xFFB91C1C),
      2 => isDark ? AppColors.warning : const Color(0xFFB45309),
      _ => isDark ? AppColors.primary : AppColors.primaryHover,
    };

    return Container(
      key: const Key('exam_status_panel'),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCritical ? AppColors.error.withValues(alpha: 0.5) : colors.border,
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ]
            : AppColors.lightCardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.start,
            children: [
              _StatusCapsule(
                key: const Key('exam_capsule_part_progress'),
                text: partLabel,
                icon: Icons.fact_check_outlined,
                foregroundColor: colors.textPrimary,
                backgroundColor: colors.surfaceElevated,
                borderColor: colors.border,
              ),
              _StatusCapsule(
                key: const Key('exam_capsule_points'),
                text: T.tf('Wartość: {points} pkt', {'points': pointsValue}),
                icon: Icons.stars_rounded,
                foregroundColor: pointsAccent,
                backgroundColor: pointsAccent.withValues(alpha: 0.12),
                borderColor: pointsAccent.withValues(alpha: 0.35),
              ),
              AnimatedBuilder(
                animation: pulseAnimation,
                child: _StatusCapsule(
                  key: const Key('exam_capsule_timer'),
                  text: timerCapsuleText,
                  icon: isPlayingVideo
                      ? Icons.play_circle_outline_rounded
                      : isPaused
                          ? Icons.pause_circle_outline_rounded
                          : Icons.timer_outlined,
                  foregroundColor: isCritical
                      ? AppColors.error
                      : isPaused
                          ? colors.secondary
                          : colors.textPrimary,
                  backgroundColor: color.withValues(alpha: 0.12),
                  borderColor: color.withValues(alpha: 0.35),
                ),
                builder: (context, child) {
                  final double pulseValue =
                      (isCritical && !reduceMotion) ? pulseAnimation.value : 0.0;
                  final double scale = 1.0 + (0.015 * pulseValue);
                  final double opacity = (isCritical && !reduceMotion)
                      ? (0.84 + 0.16 * pulseValue)
                      : 1.0;
                  return Transform.scale(
                    key: const Key('exam_timer_pulse_container'),
                    scale: scale,
                    child: Opacity(
                      opacity: opacity,
                      child: child,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  phaseLabel,
                  key: const Key('exam_phase_label'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: isCritical
                        ? AppColors.error
                        : isPaused
                            ? colors.secondary
                            : colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (isPaused)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isBuffering) ...[
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.secondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ] else ...[
                      Icon(
                        Icons.pause_circle_outline_rounded,
                        size: 15,
                        color: colors.secondary,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      T.t('Zegar zatrzymany'),
                      key: const Key('exam_timer_status_text'),
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  '$countdownSeconds s / $totalSeconds s',
                  key: const Key('exam_timer_status_text'),
                  style: AppTypography.labelMedium.copyWith(
                    color: isCritical ? AppColors.error : colors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: color),
            curve: Curves.easeOutCubic,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 240),
            builder: (context, animatedColor, _) {
              final resolvedColor = animatedColor ?? color;
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: progress),
                curve: Curves.easeOutCubic,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                builder: (context, animatedValue, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      key: const Key('exam_timer_progress_bar'),
                      value: isBuffering ? null : animatedValue,
                      minHeight: 8,
                      backgroundColor: colors.border,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        resolvedColor,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatusCapsule extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;

  const _StatusCapsule({
    super.key,
    required this.text,
    required this.icon,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainingFeedbackCard extends StatelessWidget {
  final bool isCorrect;
  final int pointsEarned;
  final int pointsPossible;
  final String correctAnswer;
  final int runningTotalScore;
  final String explanation;
  final String languageCode;
  final QuestionModel? questionModel;

  const _TrainingFeedbackCard({
    required this.isCorrect,
    required this.pointsEarned,
    required this.pointsPossible,
    required this.correctAnswer,
    required this.runningTotalScore,
    required this.explanation,
    required this.languageCode,
    this.questionModel,
  });

  @override
  Widget build(BuildContext context) {
    try {
      T.syncFromLanguage(
        ProviderScope.containerOf(context, listen: false)
            .read(appSettingsProvider)
            .language,
      );
    } catch (_) {}
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String? localizedExplanation = questionModel != null
        ? MultilingualQuestionExplanationService.instance
            .localizedExplanationFor(
              questionModel!,
              AppLanguage.fromCode(languageCode),
            )
        : null;
    final String? legalCitation = questionModel != null
        ? LegalArticleCitationResolver.instance
            .resolveForQuestion(questionModel!)
            .localizedPill(languageCode)
        : null;

    return Column(
      key: const Key('exam_training_feedback_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExamExplanationCard(
          isVisible: true,
          isCorrect: isCorrect,
          points: pointsPossible > 0 ? pointsPossible : pointsEarned,
          correctAnswerLabel: correctAnswer,
          explanationPl: explanation,
          languageCode: languageCode,
          localizedExplanation: localizedExplanation,
          legalCitation: legalCitation,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? colors.surfaceElevated : AppColors.lightSurfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.score_rounded,
                size: 16,
                color: isDark ? colors.primary : AppColors.primaryHover,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  T.tf('Suma punktów w zestawie: {score} / {max} pkt', {
                    'score': runningTotalScore,
                    'max': WordExamGenerator.maxPoints,
                  }),
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Okno dialogowe potwierdzenia wyjścia z trwającego egzaminu WORD.
Future<void> showAlertDialog(
  BuildContext context, {
  int answeredCount = 0,
  bool refundDailyExamOnEarlyExit = false,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final colors = dialogContext.appColors;
      final Widget okButton = TextButton(
        style: TextButton.styleFrom(
          backgroundColor: colors.errorSurface,
          foregroundColor: colors.error,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          T.t('Wyjdź'),
          style: AppTypography.labelLarge.copyWith(
            color: colors.error,
            fontWeight: FontWeight.w700,
          ),
        ),
        onPressed: () async {
          MediaPreloaderService.instance.evictUnusedPreloads();
          if (refundDailyExamOnEarlyExit && answeredCount < 5) {
            try {
              await ProviderScope.containerOf(
                context,
                listen: false,
              ).read(subscriptionProvider.notifier).refundUnusedDailyExam(
                    answeredCount: answeredCount,
                  );
            } catch (_) {
              await SubscriptionService.instance.refundUnusedDailyExam(
                answeredCount: answeredCount,
              );
            }
          }
          if (dialogContext.mounted) {
            Navigator.of(dialogContext).pop();
          }
          if (!context.mounted) return;
          final router = GoRouter.maybeOf(context);
          if (router != null) {
            if (router.canPop()) {
              context.pop();
            } else {
              router.go('/exam');
            }
          } else if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
      );

      final Widget cancelButton = TextButton(
        style: TextButton.styleFrom(
          backgroundColor: colors.surfaceElevated,
          foregroundColor: colors.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          T.t('Anuluj'),
          style: AppTypography.labelLarge.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: () {
          Navigator.of(dialogContext).pop();
        },
      );

      return AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.border),
        ),
        title: Text(
          T.t('Zakończ'),
          style: AppTypography.headlineSmall.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          T.t('Czy napewno chcesz zakończyć test?'),
          style: AppTypography.bodyLarge.copyWith(
            color: colors.textSecondary,
          ),
        ),
        actions: [
          cancelButton,
          okButton,
        ],
      );
    },
  );
}
