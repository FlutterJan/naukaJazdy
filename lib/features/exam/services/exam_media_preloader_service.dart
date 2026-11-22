import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:video_player/video_player.dart';

/// Czysty stan ładowania i odtwarzania materiału wideo/obrazu
/// w webowym oraz mobilnym silniku multimediów egzaminacyjnych WORD.
enum ExamMediaWebLoadState {
  initializing,
  readyToPlay,
  playing,
  completed,
  fallbackImage,
}

typedef ExamVideoMetadataPrefetcher = Future<void> Function(Uri videoUri);

/// Provider udostępniający globalną instancję [ExamMediaPreloaderService].
final examMediaPreloaderProvider = Provider<ExamMediaPreloaderService>(
  (ref) => ExamMediaPreloaderService.instance,
);

/// Kontroler odtwarzania multimediów egzaminacyjnych dostosowany do Flutter Web
/// (polityka Autoplay Chrome/Safari/Edge z wyciszeniem `setVolume(0)`,
/// detekcja gotowości pierwszej klatki oraz zwolnione tempo `0.5x` do analizy znaków).
class ExamMediaWebController extends ChangeNotifier {
  ExamMediaWebLoadState _loadState = ExamMediaWebLoadState.initializing;
  double _playbackSpeed = 1.0;
  bool _isMuted = true;
  bool _isLooping = false;
  VideoPlayerController? _controller;
  VoidCallback? _controllerListener;

  ExamMediaWebLoadState get loadState => _loadState;
  double get playbackSpeed => _playbackSpeed;
  bool get isSlowMotion => _playbackSpeed < 1.0;
  bool get isMuted => _isMuted;
  bool get isLooping => _isLooping;
  VideoPlayerController? get videoController => _controller;

  /// Czy pierwsza klatka materiału (lub obraz zastępczy) jest gotowa do wyświetlenia.
  bool get isFirstFrameReady =>
      _loadState == ExamMediaWebLoadState.readyToPlay ||
      _loadState == ExamMediaWebLoadState.playing ||
      _loadState == ExamMediaWebLoadState.completed ||
      _loadState == ExamMediaWebLoadState.fallbackImage;

  /// Czy licznik czasu egzaminu powinien być wstrzymany w oczekiwaniu na materiał.
  bool get shouldPauseExamTimer =>
      _loadState == ExamMediaWebLoadState.initializing;

  /// Podpina [controller] i wymusza wyciszenie `setVolume(0)` wymagane przez
  /// politykę `Autoplay` przeglądarek Chrome, Safari i Edge.
  Future<void> attachController(
    VideoPlayerController controller, {
    bool muteForAutoplay = true,
  }) async {
    detachController();
    _controller = controller;
    _setState(ExamMediaWebLoadState.initializing);

    if (muteForAutoplay) {
      _isMuted = true;
      try {
        await controller.setVolume(0.0);
      } catch (_) {}
    }

    _controllerListener = () => _syncFromVideoValue(controller.value);
    controller.addListener(_controllerListener!);
    _syncFromVideoValue(controller.value);
  }

  /// Odłącza bieżący kontroler wideo bez jego natychmiastowego niszczenia.
  void detachController() {
    final ctrl = _controller;
    final listener = _controllerListener;
    if (ctrl != null && listener != null) {
      ctrl.removeListener(listener);
    }
    _controllerListener = null;
    _controller = null;
  }

  /// Oznacza przejście do statycznego obrazu / trybu awaryjnego (`fallbackImage`).
  void markFallbackImage() {
    detachController();
    _setState(ExamMediaWebLoadState.fallbackImage);
  }

  /// Resetuje stan przed załadowaniem kolejnego pytania.
  void reset() {
    detachController();
    _playbackSpeed = 1.0;
    _isLooping = false;
    _isMuted = true;
    _setState(ExamMediaWebLoadState.initializing);
  }

  /// Ustawia prędkość odtwarzania (`1.0`, `0.5`, `0.75`, `1.25`).
  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = speed.clamp(0.25, 2.0).toDouble();
    _playbackSpeed = clamped;
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isInitialized) {
      try {
        await ctrl.setPlaybackSpeed(clamped);
      } catch (_) {}
    }
    notifyListeners();
  }

  /// Przełącza prędkość między normalnym tempem `1.0x` a zwolnionym `0.5x`.
  Future<void> toggleSlowMotion() async {
    final double nextSpeed = isSlowMotion ? 1.0 : 0.5;
    await setPlaybackSpeed(nextSpeed);
  }

  /// Odtwarza film od początku w zwolnionym tempie `0.5x`, aby umożliwić
  /// dokładną analizę sytuacji na skrzyżowaniu i zatrzymanie klatki ze znakiem.
  Future<void> replayInSlowMotion() async {
    await setPlaybackSpeed(0.5);
    final ctrl = _controller;
    if (ctrl == null) return;
    await ctrl.seekTo(Duration.zero);
    await ctrl.play();
    _syncFromVideoValue(ctrl.value);
  }

  /// Odtwarza materiał od początku z bieżącą prędkością.
  Future<void> replay() async {
    final ctrl = _controller;
    if (ctrl == null) return;
    await ctrl.seekTo(Duration.zero);
    await ctrl.play();
    _syncFromVideoValue(ctrl.value);
  }

  /// Zatrzymuje lub wznawia odtwarzanie (np. zatrzymanie klatki ze znakiem).
  Future<void> togglePlayPause() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (ctrl.value.isPlaying) {
      await ctrl.pause();
    } else {
      await ctrl.play();
    }
    _syncFromVideoValue(ctrl.value);
  }

  /// Przełącza wyciszenie dźwięku.
  Future<void> toggleMute() async {
    final bool nextMuted = !_isMuted;
    _isMuted = nextMuted;
    final ctrl = _controller;
    if (ctrl != null) {
      try {
        await ctrl.setVolume(nextMuted ? 0.0 : 1.0);
      } catch (_) {}
    }
    notifyListeners();
  }

  /// Mapuje bieżący stan na [ExamMediaLoadState] używany przez [ExamMediaViewer].
  ExamMediaLoadState toViewerLoadState() {
    return switch (_loadState) {
      ExamMediaWebLoadState.initializing => ExamMediaLoadState.loading,
      ExamMediaWebLoadState.readyToPlay => ExamMediaLoadState.ready,
      ExamMediaWebLoadState.playing => ExamMediaLoadState.playing,
      ExamMediaWebLoadState.completed => ExamMediaLoadState.finished,
      ExamMediaWebLoadState.fallbackImage => ExamMediaLoadState.ready,
    };
  }

  void _syncFromVideoValue(VideoPlayerValue value) {
    if (value.hasError) {
      _setState(ExamMediaWebLoadState.fallbackImage);
      return;
    }
    if (!value.isInitialized || value.isBuffering) {
      _setState(ExamMediaWebLoadState.initializing);
      return;
    }
    final bool hasEnded = !_isLooping &&
        value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 120) &&
        !value.isPlaying;
    if (hasEnded) {
      _setState(ExamMediaWebLoadState.completed);
      return;
    }
    if (value.isPlaying) {
      _setState(ExamMediaWebLoadState.playing);
      return;
    }
    _setState(ExamMediaWebLoadState.readyToPlay);
  }

  void _setState(ExamMediaWebLoadState next) {
    if (_loadState == next) return;
    _loadState = next;
    notifyListeners();
  }

  @override
  void dispose() {
    detachController();
    super.dispose();
  }
}

/// Serwis wstępnego buforowania multimediów egzaminacyjnych (`N+1` oraz `N+2`)
/// zoptymalizowany pod przeglądarki desktopowe (`Flutter Web`) oraz urządzenia mobilne.
///
/// Zapewnia:
/// - wstępne buforowanie zdjęcia lub metadanych wideo dla kolejnych 2 pytań (`N+1`, `N+2`),
/// - czysty stan ładowania [ExamMediaWebLoadState] (`initializing`, `readyToPlay`,
///   `playing`, `completed`, `fallbackImage`),
/// - wymuszenie wyciszenia `setVolume(0)` dla polityki `Autoplay` Chrome/Safari/Edge.
class ExamMediaPreloaderService extends ChangeNotifier {
  static const int defaultLookaheadCount = 2;

  static final ExamMediaPreloaderService instance =
      ExamMediaPreloaderService._internal();

  ExamMediaPreloaderService._internal()
      : _mediaPreloader = MediaPreloaderService.instance,
        _offlineMediaManager = OfflineMediaManager.instance,
        _metadataPrefetcher = _defaultMetadataPrefetcher;

  @visibleForTesting
  ExamMediaPreloaderService.detached({
    MediaPreloaderService? mediaPreloader,
    OfflineMediaManager? offlineMediaManager,
    ExamVideoMetadataPrefetcher? metadataPrefetcher,
  })  : _mediaPreloader = mediaPreloader ?? MediaPreloaderService.instance,
        _offlineMediaManager = offlineMediaManager,
        _metadataPrefetcher =
            metadataPrefetcher ?? _defaultMetadataPrefetcher;

  final MediaPreloaderService _mediaPreloader;
  final OfflineMediaManager? _offlineMediaManager;
  final ExamVideoMetadataPrefetcher _metadataPrefetcher;
  final ExamMediaWebController webController = ExamMediaWebController();

  final Set<String> _prefetchedUrls = <String>{};
  final Set<int> _preloadedQuestionIds = <int>{};

  Set<String> get prefetchedUrls => Set<String>.unmodifiable(_prefetchedUrls);
  Set<int> get preloadedQuestionIds =>
      Set<int>.unmodifiable(_preloadedQuestionIds);

  ExamMediaWebLoadState get currentState => webController.loadState;

  static Future<void> _defaultMetadataPrefetcher(Uri videoUri) async {
    final client = http.Client();
    try {
      await client.head(videoUri).timeout(const Duration(seconds: 3));
    } catch (_) {
      // Błąd sieci nie może blokować egzaminu — ignorujemy przy prefetchingu.
    } finally {
      client.close();
    }
  }

  /// Podczas rozwiązywania pytania [currentIndex] (`N`), w tle wstępnie buforuje
  /// zdjęcia lub metadane/kontrolery wideo dla pytań `N+1` oraz `N+2`.
  Future<void> preloadUpcoming(
    BuildContext context, {
    required List<QuestionModel> questions,
    required int currentIndex,
    int lookaheadCount = defaultLookaheadCount,
  }) async {
    if (questions.isEmpty || lookaheadCount <= 0) return;

    for (int offset = 1; offset <= lookaheadCount; offset++) {
      final int targetIndex = currentIndex + offset;
      if (targetIndex < 0 || targetIndex >= questions.length) {
        break;
      }
      if (!context.mounted) return;
      final question = questions[targetIndex];
      await _preloadSingleUpcomingQuestion(
        context,
        question: question,
        isImmediateNext: offset == 1,
      );
    }
  }

  /// Wariant dla ekranów operujących na indeksach wierszy CSV (`widget.index`).
  Future<void> preloadUpcomingByCsvRows(
    BuildContext context, {
    required List<int> csvRows,
    required int currentIndex,
    required QuestionModel? Function(int csvRow) questionResolver,
    int lookaheadCount = defaultLookaheadCount,
  }) async {
    if (csvRows.isEmpty || lookaheadCount <= 0) return;

    for (int offset = 1; offset <= lookaheadCount; offset++) {
      final int targetIndex = currentIndex + offset;
      if (targetIndex < 0 || targetIndex >= csvRows.length) {
        break;
      }
      if (!context.mounted) return;
      final question = questionResolver(csvRows[targetIndex]);
      if (question == null) continue;
      await _preloadSingleUpcomingQuestion(
        context,
        question: question,
        isImmediateNext: offset == 1,
      );
    }
  }

  Future<void> _preloadSingleUpcomingQuestion(
    BuildContext context, {
    required QuestionModel question,
    required bool isImmediateNext,
  }) async {
    final String mediaName = question.mediaFileName.trim();
    if (mediaName.isEmpty || question.mediaType == MediaType.none) {
      return;
    }

    _preloadedQuestionIds.add(question.lp);

    final localCached = _offlineMediaManager?.getCachedMediaFileSync(
      mediaName,
      question.mediaType,
    );
    if (localCached != null) {
      return;
    }

    if (question.mediaType == MediaType.image) {
      final String url = MediaPreloaderService.resolvePhotoUrl(mediaName);
      _prefetchedUrls.add(url);
      await _mediaPreloader.preloadQuestionMedia(context, question: question);
      notifyListeners();
      return;
    }

    if (question.mediaType == MediaType.video) {
      final String videoUrl = MediaPreloaderService.resolveVideoUrl(mediaName);
      _prefetchedUrls.add(videoUrl);

      if (isImmediateNext) {
        // Pytanie N+1: pełny preload kontrolera z wymuszonym wyciszeniem (Autoplay).
        final controller = await _mediaPreloader.preloadVideo(videoUrl);
        if (controller != null) {
          try {
            await controller.setVolume(0.0);
          } catch (_) {}
        }
      } else {
        // Pytanie N+2: lekkie buforowanie metadanych/nagłówków HTTP bez tworzenia
        // nadmiarowego dekodera wideo w pamięci RAM.
        await _metadataPrefetcher(Uri.parse(videoUrl));
      }
      notifyListeners();
    }
  }

  /// Czyści rejestr wstępnie pobranych adresów przy zakończeniu sesji.
  void clearTracking() {
    _prefetchedUrls.clear();
    _preloadedQuestionIds.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    webController.dispose();
    super.dispose();
  }
}
