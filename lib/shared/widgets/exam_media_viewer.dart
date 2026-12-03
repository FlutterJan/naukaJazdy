import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/platform/platform_io.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shimmer/shimmer.dart';
import 'package:video_player/video_player.dart';

typedef ExamVideoControllerBuilder = VideoPlayerController Function(
  Uri videoUri,
);
typedef ExamVideoSurfaceBuilder = Widget Function(
  VideoPlayerController controller,
);
typedef ExamPhotoProviderBuilder = ImageProvider Function(
  String photoUrl,
);

/// Aktualny stan buforowania i odtwarzania materiału w [ExamMediaViewer].
enum ExamMediaLoadState {
  loading,
  buffering,
  ready,
  playing,
  finished,
  error,
}

/// Profesjonalny odtwarzacz i przeglądarka multimediów egzaminacyjnych WORD
/// (zdjęcia z `CachedNetworkImage` + powiększanie 1.0–3.0x oraz wideo `.mp4` w pełnym kadrze).
class ExamMediaViewer extends StatefulWidget {
  static const int maxAutoRetries = 2;
  static const String videoBaseUrl =
      'https://raw.githubusercontent.com/JanZamojskiMobile/video/main/';
  static const String photoBaseUrl =
      'https://raw.githubusercontent.com/JanZamojskiMobile/photo/main/';

  final String mediaFileName;
  final MediaType mediaType;
  final VideoPlayerController? controller;
  final ExamVideoControllerBuilder? controllerBuilder;
  @visibleForTesting
  final ExamVideoSurfaceBuilder? videoSurfaceBuilder;
  @visibleForTesting
  final ExamPhotoProviderBuilder? photoProviderBuilder;
  final bool autoPlay;
  final int playTrigger;
  final bool examMode;
  final VoidCallback? onStartVideoRequested;
  final ValueChanged<ExamMediaLoadState>? onMediaStateChanged;
  final VoidCallback? onVideoInitialized;
  final VoidCallback? onVideoFinished;
  final double borderRadius;
  final EdgeInsetsGeometry margin;
  final MediaPreloaderService? preloader;
  @visibleForTesting
  final OfflineMediaManager? offlineMediaManager;
  @visibleForTesting
  final Duration autoRetryDelay;
  final String? primaryCdnBaseUrl;
  final String? fallbackCdnBaseUrl;

  const ExamMediaViewer({
    super.key,
    required this.mediaFileName,
    required this.mediaType,
    this.controller,
    this.controllerBuilder,
    this.videoSurfaceBuilder,
    this.photoProviderBuilder,
    this.autoPlay = true,
    this.playTrigger = 0,
    this.examMode = false,
    this.onStartVideoRequested,
    this.onMediaStateChanged,
    this.onVideoInitialized,
    this.onVideoFinished,
    this.borderRadius = 20.0,
    this.margin = EdgeInsets.zero,
    this.preloader,
    this.offlineMediaManager,
    this.autoRetryDelay = const Duration(milliseconds: 600),
    this.primaryCdnBaseUrl,
    this.fallbackCdnBaseUrl,
  });

  /// Buduje pełny adres `.mp4` na podstawie nazwy pliku z bazy CSV.
  static String resolveVideoUrl(String rawFileName) {
    final trimmed = rawFileName.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final clean = trimmed
        .replaceAll(RegExp(r'\.wmv$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\.mp4$', caseSensitive: false), '');
    return '$videoBaseUrl$clean.mp4';
  }

  /// Buduje pełny adres obrazu na podstawie nazwy pliku z bazy CSV.
  static String resolvePhotoUrl(String rawFileName) {
    final trimmed = rawFileName.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return '$photoBaseUrl$trimmed';
  }

  @override
  State<ExamMediaViewer> createState() => _ExamMediaViewerState();
}

class _ExamMediaViewerState extends State<ExamMediaViewer>
    with WidgetsBindingObserver {
  static const List<double> _speedOptions = <double>[1.0, 0.5, 0.75, 1.25];

  final TransformationController _zoomController = TransformationController();

  VideoPlayerController? _ownedController;
  VideoPlayerController? _listenedController;

  // W przeglądarkach (Chrome/Safari/Edge) polityka Autoplay wymaga wyciszenia na starcie.
  bool _isMuted = kIsWeb;
  bool _hasVideoError = false;
  bool _notifiedInitialized = false;
  bool _isFinished = false;
  double _playbackSpeed = 1.0;
  bool _isLooping = false;
  bool _pausedByLifecycle = false;
  int _retryAttempt = 0;
  int _autoRetryCount = 0;
  bool _isAutoRetrying = false;
  int? _lastPhotoAutoRetryAttemptKey;
  Timer? _autoRetryTimer;
  int _initGeneration = 0;
  ExamMediaLoadState? _lastEmittedLoadState;
  File? _localMediaFile;
  bool _usingFallbackMirror = false;
  bool _hasTriedFallbackMirror = false;

  VideoPlayerController? get _activeController =>
      widget.controller ?? _ownedController;

  MediaPreloaderService get _effectivePreloader =>
      widget.preloader ?? MediaPreloaderService.instance;

  OfflineMediaManager get _effectiveOfflineManager =>
      widget.offlineMediaManager ?? OfflineMediaManager.instance;

  bool get _hasMediaFile => widget.mediaFileName.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupMedia();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _activeController;
    if (controller == null || widget.mediaType != MediaType.video) {
      return;
    }

    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        if (controller.value.isInitialized && controller.value.isPlaying) {
          _pausedByLifecycle = true;
          unawaited(controller.pause());
        }
      case AppLifecycleState.resumed:
        if (_pausedByLifecycle) {
          _pausedByLifecycle = false;
          if (widget.examMode && !_isFinished && controller.value.isInitialized) {
            unawaited(controller.play());
          }
        }
    }
  }

  @override
  void didUpdateWidget(covariant ExamMediaViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool mediaChanged = oldWidget.mediaFileName != widget.mediaFileName ||
        oldWidget.mediaType != widget.mediaType;
    final bool controllerChanged = oldWidget.controller != widget.controller;

    if (mediaChanged) {
      _zoomController.value = Matrix4.identity();
      _retryAttempt = 0;
    }

    if (mediaChanged || controllerChanged) {
      _lastEmittedLoadState = null;
      _setupMedia();
      return;
    }

    if (oldWidget.playTrigger != widget.playTrigger && widget.playTrigger > 0) {
      _startPlaybackIfReady();
    }
  }

  @override
  void dispose() {
    _cancelAutoRetry();
    WidgetsBinding.instance.removeObserver(this);
    _detachControllerListener();
    _disposeOwnedController();
    _zoomController.dispose();
    super.dispose();
  }

  void _cancelAutoRetry() {
    _autoRetryTimer?.cancel();
    _autoRetryTimer = null;
  }

  void _scheduleAutoRetry({
    required int generation,
    required VoidCallback onRetry,
  }) {
    if (!mounted ||
        generation != _initGeneration ||
        _autoRetryCount >= ExamMediaViewer.maxAutoRetries ||
        (_autoRetryTimer?.isActive ?? false)) {
      return;
    }

    final int nextAttempt = _autoRetryCount + 1;
    setState(() {
      _autoRetryCount = nextAttempt;
      _isAutoRetrying = true;
      _hasVideoError = false;
    });
    _emitMediaLoadState(ExamMediaLoadState.loading, postFrame: true);

    _autoRetryTimer = Timer(widget.autoRetryDelay * nextAttempt, () {
      if (!mounted || generation != _initGeneration) return;
      setState(() {
        _isAutoRetrying = false;
      });
      onRetry();
    });
  }

  void _setupMedia() {
    _cancelAutoRetry();
    _detachControllerListener();
    _hasVideoError = false;
    _notifiedInitialized = false;
    _isFinished = false;
    _autoRetryCount = 0;
    _isAutoRetrying = false;
    _lastPhotoAutoRetryAttemptKey = null;
    _localMediaFile = null;
    _usingFallbackMirror = false;
    _hasTriedFallbackMirror = false;

    if (widget.mediaType != MediaType.video || !_hasMediaFile) {
      _disposeOwnedController();
      if (widget.mediaType == MediaType.none || !_hasMediaFile) {
        _emitMediaLoadState(ExamMediaLoadState.ready, postFrame: true);
      } else {
        _localMediaFile = _effectiveOfflineManager.getCachedMediaFileSync(
          widget.mediaFileName,
          MediaType.image,
        );
        if (_localMediaFile != null) {
          _emitMediaLoadState(ExamMediaLoadState.ready, postFrame: true);
        } else {
          _emitMediaLoadState(ExamMediaLoadState.loading, postFrame: true);
          if (_effectiveOfflineManager.hasStartedInitialization &&
              !_effectiveOfflineManager.isInitialized) {
            final int generation = ++_initGeneration;
            unawaited(_resolveLocalPhotoAsync(generation));
          }
        }
      }
      return;
    }

    _emitMediaLoadState(ExamMediaLoadState.loading, postFrame: true);

    if (widget.controller != null) {
      _disposeOwnedController();
      _attachControllerListener(widget.controller!);
      _syncInitialExternalState(widget.controller!);
      return;
    }

    _initializeOwnedVideo();
  }

  Future<void> _resolveLocalPhotoAsync(int generation) async {
    final file = await _effectiveOfflineManager.getCachedMediaFile(
      widget.mediaFileName,
      MediaType.image,
    );
    if (!mounted || generation != _initGeneration || file == null) {
      return;
    }
    setState(() {
      _localMediaFile = file;
    });
  }

  void _emitMediaLoadState(
    ExamMediaLoadState nextState, {
    bool postFrame = false,
  }) {
    if (_lastEmittedLoadState == nextState) return;
    _lastEmittedLoadState = nextState;
    final callback = widget.onMediaStateChanged;
    if (callback == null) return;
    if (postFrame) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) callback(nextState);
      });
    } else {
      callback(nextState);
    }
  }

  Future<void> _startPlaybackIfReady() async {
    final controller = _activeController;
    if (controller == null || _isFinished) return;
    final value = controller.value;
    if (!value.isInitialized || value.isPlaying) return;
    await controller.play();
    if (!mounted) return;
    _syncVideoStateToParent();
  }

  void _syncVideoStateToParent({bool postFrame = false}) {
    if (widget.mediaType != MediaType.video || !_hasMediaFile) return;
    if (_isAutoRetrying) {
      _emitMediaLoadState(ExamMediaLoadState.loading, postFrame: postFrame);
      return;
    }
    final controller = _activeController;
    if (_hasVideoError) {
      _emitMediaLoadState(ExamMediaLoadState.error, postFrame: postFrame);
      return;
    }
    if (controller == null) {
      _emitMediaLoadState(ExamMediaLoadState.loading, postFrame: postFrame);
      return;
    }
    final value = controller.value;
    if (value.hasError) {
      _emitMediaLoadState(ExamMediaLoadState.error, postFrame: postFrame);
    } else if (!value.isInitialized) {
      _emitMediaLoadState(ExamMediaLoadState.loading, postFrame: postFrame);
    } else if (value.isBuffering) {
      _emitMediaLoadState(ExamMediaLoadState.buffering, postFrame: postFrame);
    } else if (_isFinished || _hasReachedVideoEnd(value)) {
      _emitMediaLoadState(ExamMediaLoadState.finished, postFrame: postFrame);
    } else if (value.isPlaying) {
      _emitMediaLoadState(ExamMediaLoadState.playing, postFrame: postFrame);
    } else {
      _emitMediaLoadState(ExamMediaLoadState.ready, postFrame: postFrame);
    }
  }

  bool _hasReachedVideoEnd(VideoPlayerValue value) {
    return value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 120) &&
        !value.isPlaying;
  }

  void _syncInitialExternalState(VideoPlayerController controller) {
    final value = controller.value;
    if (value.hasError) {
      _hasVideoError = true;
    }
    if (value.isInitialized && !_notifiedInitialized) {
      _notifiedInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onVideoInitialized?.call();
        if (widget.playTrigger > 0) {
          _startPlaybackIfReady();
        }
      });
    }
    _checkCompletion(value, notifyCallback: false);
    _syncVideoStateToParent(postFrame: true);
  }

  ({String primary, String? fallback}) _resolveMediaUrls(MediaType type) {
    final String? widgetPrimary = widget.primaryCdnBaseUrl?.trim();
    final String? widgetFallback = widget.fallbackCdnBaseUrl?.trim();
    final String normalizedName = MediaCdnConfig.normalizeMediaFilename(
      widget.mediaFileName,
      type,
    );

    final String primaryUrl;
    if (widgetPrimary != null && widgetPrimary.isNotEmpty) {
      primaryUrl = MediaCdnConfig.resolveMediaUrl(widgetPrimary, normalizedName);
    } else if (const bool.hasEnvironment('MEDIA_CDN_URL')) {
      primaryUrl = MediaCdnConfig.resolvePrimaryMediaUrl(normalizedName);
    } else {
      primaryUrl = type == MediaType.video
          ? ExamMediaViewer.resolveVideoUrl(widget.mediaFileName)
          : ExamMediaViewer.resolvePhotoUrl(widget.mediaFileName);
    }

    String? fallbackUrl;
    if (widgetFallback != null && widgetFallback.isNotEmpty) {
      fallbackUrl =
          MediaCdnConfig.resolveMediaUrl(widgetFallback, normalizedName);
    } else if (const bool.hasEnvironment('MEDIA_FALLBACK_URL')) {
      fallbackUrl = MediaCdnConfig.resolveFallbackMediaUrl(normalizedName);
    } else if (widgetPrimary != null && widgetPrimary.isNotEmpty) {
      fallbackUrl = MediaCdnConfig.resolveFallbackMediaUrl(normalizedName);
    }

    if (fallbackUrl != null &&
        (fallbackUrl.isEmpty || fallbackUrl == primaryUrl)) {
      fallbackUrl = null;
    }

    return (primary: primaryUrl, fallback: fallbackUrl);
  }

  bool _trySwitchToFallbackMirror(MediaType type) {
    if (_hasTriedFallbackMirror) return false;
    final urls = _resolveMediaUrls(type);
    if (urls.fallback == null) return false;
    _hasTriedFallbackMirror = true;
    _usingFallbackMirror = true;
    return true;
  }

  Future<void> _initializeOwnedVideo() async {
    _disposeOwnedController();
    final int generation = ++_initGeneration;

    final urls = _resolveMediaUrls(MediaType.video);
    final String resolvedUrl =
        (_usingFallbackMirror && urls.fallback != null)
            ? urls.fallback!
            : urls.primary;
    final uri = Uri.parse(resolvedUrl);

    // Najpierw sprawdzamy lokalny cache offline (0 ms ładowania z dysku).
    File? localVideo = _effectiveOfflineManager.getCachedMediaFileSync(
      widget.mediaFileName,
      MediaType.video,
    );
    if (localVideo == null &&
        _effectiveOfflineManager.hasStartedInitialization &&
        !_effectiveOfflineManager.isInitialized) {
      localVideo = await _effectiveOfflineManager.getCachedMediaFile(
        widget.mediaFileName,
        MediaType.video,
      );
      if (!mounted || generation != _initGeneration) return;
    }
    _localMediaFile = localVideo;

    final VideoPlayerController? preloaded =
        localVideo == null && widget.controllerBuilder == null
            ? _effectivePreloader.consumePreloadedController(resolvedUrl)
            : null;
    if (preloaded != null) {
      _ownedController = preloaded;
      _attachControllerListener(preloaded);
      try {
        await preloaded.setVolume(_isMuted ? 0.0 : 1.0);
        await _applyStudyPlaybackPreferences(preloaded);
        if ((widget.autoPlay || widget.playTrigger > 0) &&
            mounted &&
            generation == _initGeneration) {
          await preloaded.play();
        }
      if (!mounted || generation != _initGeneration) return;
      if (!_notifiedInitialized && preloaded.value.isInitialized) {
        _notifiedInitialized = true;
        widget.onVideoInitialized?.call();
      }
      _autoRetryCount = 0;
      _isAutoRetrying = false;
      _syncVideoStateToParent();
      setState(() {});
    } catch (_) {
      _handleOwnedVideoLoadFailure(generation);
    }
    return;
  }

    VideoPlayerController created;
    final Uri effectiveUri =
        localVideo != null ? Uri.file(localVideo.path) : uri;
    final String registryKey =
        localVideo != null ? effectiveUri.toString() : resolvedUrl;
    try {
      if (widget.controllerBuilder != null) {
        created = widget.controllerBuilder!(effectiveUri);
      } else if (localVideo != null) {
        created = createLocalVideoController(
          localVideo,
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
      } else {
        created = VideoPlayerController.networkUrl(
          uri,
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
      }
    } catch (_) {
      _handleOwnedVideoLoadFailure(generation);
      return;
    }

    _ownedController = created;
    _effectivePreloader.registerActiveController(created, registryKey);
    _attachControllerListener(created);

    try {
      await created.initialize();
      if (!mounted || generation != _initGeneration) {
        await _effectivePreloader.safeDisposeController(created);
        return;
      }

      await created.setVolume(_isMuted ? 0.0 : 1.0);
      await _applyStudyPlaybackPreferences(created);
      if ((widget.autoPlay || widget.playTrigger > 0) &&
          mounted &&
          generation == _initGeneration) {
        await created.play();
      }
      if (!mounted || generation != _initGeneration) return;

      if (!_notifiedInitialized && created.value.isInitialized) {
        _notifiedInitialized = true;
        widget.onVideoInitialized?.call();
      }
      _autoRetryCount = 0;
      _isAutoRetrying = false;
      _syncVideoStateToParent();
      setState(() {});
    } catch (_) {
      _handleOwnedVideoLoadFailure(generation);
    }
  }

  void _handleOwnedVideoLoadFailure(int expectedGeneration) {
    if (!mounted || expectedGeneration != _initGeneration) return;
    _disposeOwnedController();
    if (_localMediaFile == null && _trySwitchToFallbackMirror(MediaType.video)) {
      unawaited(_initializeOwnedVideo());
      return;
    }
    if (_localMediaFile == null &&
        _autoRetryCount < ExamMediaViewer.maxAutoRetries) {
      _scheduleAutoRetry(
        generation: _initGeneration,
        onRetry: _initializeOwnedVideo,
      );
      return;
    }
    setState(() {
      _isAutoRetrying = false;
      _hasVideoError = true;
    });
    _syncVideoStateToParent();
  }

  void _attachControllerListener(VideoPlayerController controller) {
    _listenedController = controller;
    controller.addListener(_onControllerChanged);
  }

  void _detachControllerListener() {
    _listenedController?.removeListener(_onControllerChanged);
    _listenedController = null;
  }

  void _disposeOwnedController() {
    _initGeneration++;
    final owned = _ownedController;
    _ownedController = null;
    if (owned != null) {
      owned.removeListener(_onControllerChanged);
      _effectivePreloader.safeDisposeController(owned);
    }
  }

  void _onControllerChanged() {
    final controller = _activeController;
    if (controller == null || !mounted) return;
    final value = controller.value;

    if (value.hasError && !_hasVideoError && !_isAutoRetrying) {
      if (widget.controller == null) {
        _handleOwnedVideoLoadFailure(_initGeneration);
        return;
      }
      setState(() {
        _hasVideoError = true;
      });
      _syncVideoStateToParent();
      return;
    }

    if (value.isInitialized) {
      _autoRetryCount = 0;
      _isAutoRetrying = false;
    }

    if (value.isInitialized && !_notifiedInitialized) {
      _notifiedInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onVideoInitialized?.call();
        if (widget.playTrigger > 0 && !value.isPlaying && !_isFinished) {
          _startPlaybackIfReady();
        }
      });
    }

    _checkCompletion(value, notifyCallback: true);
    _syncVideoStateToParent(postFrame: true);
  }

  Future<void> _applyStudyPlaybackPreferences(
    VideoPlayerController controller,
  ) async {
    if (widget.examMode) return;
    if (_playbackSpeed != 1.0) {
      try {
        await controller.setPlaybackSpeed(_playbackSpeed);
      } catch (_) {}
    }
    if (_isLooping) {
      try {
        await controller.setLooping(true);
      } catch (_) {}
    }
  }

  void _checkCompletion(
    VideoPlayerValue value, {
    required bool notifyCallback,
  }) {
    if (_isLooping) return;
    final bool hasEnded = _hasReachedVideoEnd(value);

    if (hasEnded && !_isFinished) {
      if (mounted) {
        setState(() {
          _isFinished = true;
        });
      } else {
        _isFinished = true;
      }
      if (notifyCallback) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onVideoFinished?.call();
        });
      }
    } else if (value.isPlaying && _isFinished) {
      if (mounted) {
        setState(() {
          _isFinished = false;
        });
      } else {
        _isFinished = false;
      }
    }
  }

  void _retryVideo() {
    HapticService.lightImpact();
    _cancelAutoRetry();
    setState(() {
      _autoRetryCount = 0;
      _isAutoRetrying = false;
      _hasVideoError = false;
      _isFinished = false;
      _notifiedInitialized = false;
      _usingFallbackMirror = false;
      _hasTriedFallbackMirror = false;
    });
    _emitMediaLoadState(ExamMediaLoadState.loading);
    if (widget.controller != null) {
      widget.controller!.initialize().catchError((_) {
        if (mounted) {
          setState(() => _hasVideoError = true);
          _emitMediaLoadState(ExamMediaLoadState.error);
        }
      });
    } else {
      _initializeOwnedVideo();
    }
  }

  Future<void> _performPhotoRetry({
    required String photoUrl,
    ImageProvider? customProvider,
  }) async {
    if (customProvider != null) {
      try {
        await customProvider.evict();
      } catch (_) {}
    } else {
      try {
        await CachedNetworkImage.evictFromCache(photoUrl).timeout(
          const Duration(milliseconds: 200),
        );
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _localMediaFile = _effectiveOfflineManager.getCachedMediaFileSync(
        widget.mediaFileName,
        MediaType.image,
      );
      _retryAttempt++;
    });
  }

  Future<void> _retryImage({
    String? photoUrl,
    ImageProvider? customProvider,
  }) async {
    HapticService.lightImpact();
    _cancelAutoRetry();
    setState(() {
      _autoRetryCount = 0;
      _isAutoRetrying = false;
      _lastPhotoAutoRetryAttemptKey = null;
      _usingFallbackMirror = false;
      _hasTriedFallbackMirror = false;
    });
    _emitMediaLoadState(ExamMediaLoadState.loading);
    final urls = _resolveMediaUrls(MediaType.image);
    final String url = photoUrl ?? urls.primary;
    ImageProvider? effectiveCustomProvider = customProvider;
    if (effectiveCustomProvider == null &&
        widget.photoProviderBuilder != null) {
      final File? localPhoto = _localMediaFile ??
          _effectiveOfflineManager.getCachedMediaFileSync(
            widget.mediaFileName,
            MediaType.image,
          );
      final String key =
          localPhoto != null ? Uri.file(localPhoto.path).toString() : url;
      effectiveCustomProvider = widget.photoProviderBuilder!(key);
    }
    await _performPhotoRetry(
      photoUrl: url,
      customProvider: effectiveCustomProvider,
    );
  }

  void _manualRefresh() {
    if (widget.mediaType == MediaType.video) {
      _retryVideo();
    } else if (widget.mediaType == MediaType.image) {
      unawaited(_retryImage());
    }
  }

  Widget _buildPhotoErrorState({
    required String photoUrl,
    ImageProvider? customProvider,
  }) {
    if (_localMediaFile == null && _trySwitchToFallbackMirror(MediaType.image)) {
      final int generation = _initGeneration;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || generation != _initGeneration) return;
        setState(() {});
      });
      _emitMediaLoadState(ExamMediaLoadState.loading, postFrame: true);
      return const _MediaShimmerSkeleton();
    }

    if (_localMediaFile == null &&
        _autoRetryCount < ExamMediaViewer.maxAutoRetries) {
      final int attemptKey = (_initGeneration * 1000) + _retryAttempt;
      if (_lastPhotoAutoRetryAttemptKey != attemptKey) {
        _lastPhotoAutoRetryAttemptKey = attemptKey;
        final int generation = _initGeneration;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || generation != _initGeneration) return;
          _scheduleAutoRetry(
            generation: generation,
            onRetry: () => _performPhotoRetry(
              photoUrl: photoUrl,
              customProvider: customProvider,
            ),
          );
        });
      }
      _emitMediaLoadState(ExamMediaLoadState.loading, postFrame: true);
      return _MediaRetryLoadingView(
        attempt: (_autoRetryCount + 1).clamp(1, ExamMediaViewer.maxAutoRetries),
        maxAttempts: ExamMediaViewer.maxAutoRetries,
        onManualRefresh: () => _retryImage(
          photoUrl: photoUrl,
          customProvider: customProvider,
        ),
      );
    }

    _emitMediaLoadState(ExamMediaLoadState.error, postFrame: true);
    return _MediaOfflineError(
      onRetry: () => _retryImage(
        photoUrl: photoUrl,
        customProvider: customProvider,
      ),
    );
  }

  void _togglePlayPause(VideoPlayerController controller) {
    HapticService.lightImpact();
    if (_isFinished) {
      _replayVideo(controller);
      return;
    }
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  Future<void> _replayVideo(VideoPlayerController controller) async {
    HapticService.lightImpact();
    setState(() {
      _isFinished = false;
    });
    await controller.seekTo(Duration.zero);
    await controller.play();
  }

  /// Odtwarza wideo od początku w zwolnionym tempie `0.5x`, aby kursant lub
  /// wykładowca OSK mógł przeanalizować skrzyżowanie i zatrzymać klatkę ze znakiem.
  Future<void> _replayInSlowMotion(VideoPlayerController controller) async {
    HapticService.lightImpact();
    try {
      await controller.setPlaybackSpeed(0.5);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _playbackSpeed = 0.5;
      _isFinished = false;
    });
    await controller.seekTo(Duration.zero);
    await controller.play();
  }

  Future<void> _toggleMute(VideoPlayerController controller) async {
    HapticService.selectionClick();
    final nextMuted = !_isMuted;
    await controller.setVolume(nextMuted ? 0.0 : 1.0);
    if (!mounted) return;
    setState(() {
      _isMuted = nextMuted;
    });
  }

  Future<void> _cyclePlaybackSpeed(VideoPlayerController controller) async {
    HapticService.selectionClick();
    final int currentIndex = _speedOptions.indexOf(_playbackSpeed);
    final double nextSpeed =
        _speedOptions[(currentIndex + 1) % _speedOptions.length];
    try {
      await controller.setPlaybackSpeed(nextSpeed);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _playbackSpeed = nextSpeed;
    });
  }

  Future<void> _toggleLooping(VideoPlayerController controller) async {
    HapticService.selectionClick();
    final bool nextLoop = !_isLooping;
    try {
      await controller.setLooping(nextLoop);
    } catch (_) {}
    if (!mounted) return;
    final bool restartIfEnded = nextLoop && _isFinished;
    setState(() {
      _isLooping = nextLoop;
      if (restartIfEnded) {
        _isFinished = false;
      }
    });
    if (restartIfEnded) {
      await controller.seekTo(Duration.zero);
      await controller.play();
    }
  }

  void _openFullscreen() {
    HapticService.lightImpact();
    final controller = _activeController;
    final File? localPhoto = widget.mediaType == MediaType.image
        ? (_localMediaFile ??
            _effectiveOfflineManager.getCachedMediaFileSync(
              widget.mediaFileName,
              MediaType.image,
            ))
        : null;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: T.t('Zamknij pełny ekran'),
      barrierColor: Colors.black,
      pageBuilder: (dialogContext, _, __) {
        return _FullscreenMediaDialog(
          mediaType: widget.mediaType,
          mediaFileName: widget.mediaFileName,
          localPhotoFile: localPhoto,
          videoController: controller,
          videoSurfaceBuilder: widget.videoSurfaceBuilder,
          photoProviderBuilder: widget.photoProviderBuilder,
          examMode: widget.examMode,
          isMuted: _isMuted,
          playbackSpeed: _playbackSpeed,
          isLooping: _isLooping,
          onToggleMute:
              controller != null ? () => _toggleMute(controller) : null,
          onCycleSpeed: controller != null && !widget.examMode
              ? () => _cyclePlaybackSpeed(controller)
              : null,
          onToggleLoop: controller != null && !widget.examMode
              ? () => _toggleLooping(controller)
              : null,
          onReplay: controller != null ? () => _replayVideo(controller) : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radius = BorderRadius.circular(widget.borderRadius);

    return Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: radius,
        border: Border.all(color: colors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: _buildBody(colors),
      ),
    );
  }

  Widget _buildBody(AppColorExtension colors) {
    if (widget.mediaType == MediaType.none || !_hasMediaFile) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          color: colors.surfaceElevated,
          child: InteractiveViewer(
            transformationController: _zoomController,
            minScale: 1.0,
            maxScale: 3.0,
            child: Image.asset(
              'assets/brakZdjecia.jpg',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    if (widget.mediaType == MediaType.image) {
      final File? localPhoto = _localMediaFile ??
          _effectiveOfflineManager.getCachedMediaFileSync(
            widget.mediaFileName,
            MediaType.image,
          );
      final bool isLocalPhoto = localPhoto != null;
      final urls = _resolveMediaUrls(MediaType.image);
      final String imageUrl = (_usingFallbackMirror && urls.fallback != null)
          ? urls.fallback!
          : urls.primary;
      final String effectivePhotoKey =
          isLocalPhoto ? Uri.file(localPhoto.path).toString() : imageUrl;
      final ImageProvider? resolvedProvider = widget.photoProviderBuilder != null
          ? widget.photoProviderBuilder!(effectivePhotoKey)
          : (isLocalPhoto ? createLocalFileImageProvider(localPhoto) : null);

      Widget buildPhotoError() => _buildPhotoErrorState(
            photoUrl: imageUrl,
            customProvider: resolvedProvider,
          );

      final Widget imageWidget = _isAutoRetrying
          ? _MediaRetryLoadingView(
              attempt: _autoRetryCount.clamp(1, ExamMediaViewer.maxAutoRetries),
              maxAttempts: ExamMediaViewer.maxAutoRetries,
              onManualRefresh: () => _retryImage(
                photoUrl: imageUrl,
                customProvider: resolvedProvider,
              ),
            )
          : (resolvedProvider != null
              ? Image(
                  key: ValueKey('photo_${effectivePhotoKey}_$_retryAttempt'),
                  image: resolvedProvider,
                  fit: BoxFit.contain,
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                    final bool loaded = wasSynchronouslyLoaded || frame != null;
                    if (!loaded) {
                      _emitMediaLoadState(
                        ExamMediaLoadState.loading,
                        postFrame: true,
                      );
                      return const _MediaShimmerSkeleton();
                    }
                    _autoRetryCount = 0;
                    _lastPhotoAutoRetryAttemptKey = null;
                    _emitMediaLoadState(
                      ExamMediaLoadState.ready,
                      postFrame: true,
                    );
                    return InteractiveViewer(
                      transformationController: _zoomController,
                      minScale: 1.0,
                      maxScale: 3.0,
                      panEnabled: true,
                      child: SizedBox.expand(child: child),
                    );
                  },
                  errorBuilder: (_, __, ___) => buildPhotoError(),
                )
              : CachedNetworkImage(
                  key: ValueKey('photo_${imageUrl}_$_retryAttempt'),
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                  placeholder: (_, __) {
                    _emitMediaLoadState(
                      ExamMediaLoadState.loading,
                      postFrame: true,
                    );
                    return const _MediaShimmerSkeleton();
                  },
                  errorWidget: (_, __, ___) => buildPhotoError(),
                  imageBuilder: (context, imageProvider) {
                    _autoRetryCount = 0;
                    _lastPhotoAutoRetryAttemptKey = null;
                    _emitMediaLoadState(
                      ExamMediaLoadState.ready,
                      postFrame: true,
                    );
                    return InteractiveViewer(
                      transformationController: _zoomController,
                      minScale: 1.0,
                      maxScale: 3.0,
                      panEnabled: true,
                      child: SizedBox.expand(
                        child: Image(
                          image: imageProvider,
                          fit: BoxFit.contain,
                        ),
                      ),
                    );
                  },
                ));

      return AspectRatio(
        aspectRatio: 16 / 9,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool showStudyRefreshOverlay =
                !widget.examMode && !isLocalPhoto && constraints.maxWidth >= 260;
            return Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: const Color(0xFF0B0F19),
                  child: imageWidget,
                ),
                if (isLocalPhoto)
                  const Positioned(
                    left: 10,
                    top: 10,
                    child: _OfflineCacheBadge(),
                  ),
                if (showStudyRefreshOverlay && !_isAutoRetrying)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: _OverlayIconButton(
                      key: const Key('media_manual_refresh_button'),
                      icon: CupertinoIcons.refresh,
                      tooltip: T.t('Odśwież materiał'),
                      onPressed: _manualRefresh,
                    ),
                  ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: _OverlayIconButton(
                    key: const Key('media_fullscreen_button'),
                    icon: Icons.fullscreen_rounded,
                    tooltip: T.t('Pełny ekran'),
                    onPressed: _openFullscreen,
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    if (_isAutoRetrying) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: _MediaRetryLoadingView(
          attempt: _autoRetryCount.clamp(1, ExamMediaViewer.maxAutoRetries),
          maxAttempts: ExamMediaViewer.maxAutoRetries,
          onManualRefresh: _retryVideo,
        ),
      );
    }

    final controller = _activeController;
    if (_hasVideoError) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: _MediaOfflineError(onRetry: _retryVideo),
      );
    }

    if (controller == null) {
      return const AspectRatio(
        aspectRatio: 16 / 9,
        child: _MediaShimmerSkeleton(),
      );
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        if (value.hasError) {
          return AspectRatio(
            aspectRatio: 16 / 9,
            child: _MediaOfflineError(onRetry: _retryVideo),
          );
        }

        if (!value.isInitialized) {
          return const AspectRatio(
            aspectRatio: 16 / 9,
            child: _MediaShimmerSkeleton(),
          );
        }

        final double aspect =
            value.aspectRatio > 0 ? value.aspectRatio : (16 / 9);
        final bool showReplay = _isFinished ||
            (value.duration > Duration.zero &&
                value.position >=
                    value.duration - const Duration(milliseconds: 120) &&
                !value.isPlaying);

        return AspectRatio(
          aspectRatio: aspect,
          child: ColoredBox(
            color: Colors.black,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool showStudyRefreshOverlay = !widget.examMode &&
                    _localMediaFile == null &&
                    constraints.maxWidth >= 260;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    widget.videoSurfaceBuilder != null
                        ? widget.videoSurfaceBuilder!(controller)
                        : VideoPlayer(controller),
                    if (_localMediaFile != null)
                      const Positioned(
                        left: 10,
                        top: 10,
                        child: _OfflineCacheBadge(),
                      ),
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: widget.examMode
                            ? (widget.playTrigger == 0
                                ? widget.onStartVideoRequested
                                : null)
                            : () => _togglePlayPause(controller),
                      ),
                    ),
                    if (showStudyRefreshOverlay)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: _OverlayIconButton(
                          key: const Key('media_manual_refresh_button'),
                          icon: CupertinoIcons.refresh,
                          tooltip: T.t('Odśwież materiał'),
                          onPressed: _manualRefresh,
                        ),
                      ),
                if (value.isBuffering) ...[
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: _MediaShimmerSkeleton(),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                ],
                if (showReplay && !widget.examMode)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const Key('media_replay_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                Colors.black.withValues(alpha: 0.72),
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          onPressed: () => _replayVideo(controller),
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: Text(T.t('Odtwórz ponownie')),
                        ),
                        FilledButton.icon(
                          key: const Key('media_replay_slow_motion_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                context.appColors.primary.withValues(alpha: 0.9),
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          onPressed: () => _replayInSlowMotion(controller),
                          icon: const Icon(Icons.slow_motion_video_rounded,
                              size: 18),
                          label: Text(
                            T.t('🔁 Odtwórz ponownie / Zwolnione tempo 0.5x'),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (showReplay && widget.examMode)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      T.t('Film zakończony'),
                      style: AppTypography.labelMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (!value.isPlaying && !value.isBuffering)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.52),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      key: const Key('media_play_button'),
                      tooltip: T.t('Odtwórz wideo'),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      icon: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 44,
                      ),
                      onPressed: widget.examMode
                          ? widget.onStartVideoRequested
                          : () => _togglePlayPause(controller),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _VideoControlBar(
                    controller: controller,
                    value: value,
                    isMuted: _isMuted,
                    playbackSpeed: _playbackSpeed,
                    isLooping: _isLooping,
                    examMode: widget.examMode,
                    onTogglePlay: widget.examMode
                        ? () {}
                        : () => _togglePlayPause(controller),
                    onReplay:
                        widget.examMode ? () {} : () => _replayVideo(controller),
                    onReplaySlowMotion: widget.examMode
                        ? null
                        : () => _replayInSlowMotion(controller),
                    onCycleSpeed: widget.examMode
                        ? null
                        : () => _cyclePlaybackSpeed(controller),
                    onToggleLoop: widget.examMode
                        ? null
                        : () => _toggleLooping(controller),
                    onToggleMute: () => _toggleMute(controller),
                    onFullscreen: _openFullscreen,
                  ),
                ),
              ],
            );
              },
            ),
          ),
        );
      },
    );
  }
}

class _VideoControlBar extends StatelessWidget {
  final VideoPlayerController controller;
  final VideoPlayerValue value;
  final bool isMuted;
  final double playbackSpeed;
  final bool isLooping;
  final bool examMode;
  final VoidCallback onTogglePlay;
  final VoidCallback onReplay;
  final VoidCallback? onReplaySlowMotion;
  final VoidCallback? onCycleSpeed;
  final VoidCallback? onToggleLoop;
  final VoidCallback onToggleMute;
  final VoidCallback onFullscreen;

  const _VideoControlBar({
    required this.controller,
    required this.value,
    required this.isMuted,
    this.playbackSpeed = 1.0,
    this.isLooping = false,
    this.examMode = false,
    required this.onTogglePlay,
    required this.onReplay,
    this.onReplaySlowMotion,
    this.onCycleSpeed,
    this.onToggleLoop,
    required this.onToggleMute,
    required this.onFullscreen,
  });

  static String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(1, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  static String _formatSpeed(double speed) {
    if (speed == 0.5) return '0.5x';
    if (speed == 0.75) return '0.75x';
    if (speed == 1.25) return '1.25x';
    return '1.0x';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isCompact = constraints.maxWidth < 335;
        final String timeText = isCompact
            ? _formatDuration(value.position)
            : '${_formatDuration(value.position)} / ${_formatDuration(value.duration)}';

        final Widget timeWidget = FittedBox(
          alignment: Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: Text(
            timeText,
            maxLines: 1,
            style: AppTypography.labelSmall.copyWith(
              color: Colors.white,
              fontSize: isCompact ? 10.5 : null,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        );

        final List<Widget> trailingControls = <Widget>[
          if (!examMode && onReplaySlowMotion != null)
            _BarIconButton(
              key: const Key('media_slow_motion_replay_bar_button'),
              compact: isCompact,
              icon: Icons.slow_motion_video_rounded,
              iconColor: playbackSpeed == 0.5 ? colors.primary : Colors.white,
              isSelected: playbackSpeed == 0.5,
              tooltip: T.t('🔁 Odtwórz ponownie / Zwolnione tempo 0.5x'),
              onPressed: onReplaySlowMotion!,
            ),
          if (!examMode && onCycleSpeed != null)
            _SpeedToggleButton(
              speedLabel: _formatSpeed(playbackSpeed),
              isCustomSpeed: playbackSpeed != 1.0,
              accentColor: colors.primary,
              onPressed: onCycleSpeed!,
            ),
          if (!examMode && onToggleLoop != null)
            _BarIconButton(
              key: const Key('media_loop_button'),
              compact: isCompact,
              icon: Icons.repeat_rounded,
              iconColor: isLooping ? colors.primary : Colors.white,
              isSelected: isLooping,
              tooltip: isLooping
                  ? T.t('Wyłącz zapętlenie')
                  : T.t('Zapętl wideo'),
              onPressed: onToggleLoop!,
            ),
          _BarIconButton(
            key: const Key('media_mute_button'),
            compact: isCompact,
            icon: isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            tooltip: isMuted ? T.t('Włącz dźwięk') : T.t('Wycisz'),
            onPressed: onToggleMute,
          ),
          _BarIconButton(
            key: const Key('media_fullscreen_button'),
            compact: isCompact,
            icon: Icons.fullscreen_rounded,
            tooltip: T.t('Pełny ekran'),
            onPressed: onFullscreen,
          ),
        ];

        final Widget controlsRow = isCompact
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!examMode) ...[
                      _BarIconButton(
                        compact: isCompact,
                        icon: value.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        tooltip:
                            value.isPlaying ? T.t('Pauza') : T.t('Odtwórz'),
                        onPressed: onTogglePlay,
                      ),
                      _BarIconButton(
                        compact: isCompact,
                        icon: Icons.replay_rounded,
                        tooltip: T.t('Powtórz'),
                        onPressed: onReplay,
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: timeWidget,
                    ),
                    ...trailingControls,
                  ],
                ),
              )
            : Row(
                children: [
                  if (!examMode) ...[
                    _BarIconButton(
                      compact: isCompact,
                      icon: value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      tooltip: value.isPlaying ? T.t('Pauza') : T.t('Odtwórz'),
                      onPressed: onTogglePlay,
                    ),
                    _BarIconButton(
                      compact: isCompact,
                      icon: Icons.replay_rounded,
                      tooltip: T.t('Powtórz'),
                      onPressed: onReplay,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(child: timeWidget),
                  ...trailingControls,
                ],
              );

        return Container(
          padding: EdgeInsets.fromLTRB(
            isCompact ? 6 : 10,
            isCompact ? 6 : 12,
            isCompact ? 6 : 10,
            isCompact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.72),
              ],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              VideoProgressIndicator(
                controller,
                allowScrubbing: !examMode,
                padding: EdgeInsets.symmetric(vertical: isCompact ? 2 : 4),
                colors: VideoProgressColors(
                  playedColor: colors.primary,
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.white24,
                ),
              ),
              controlsRow,
            ],
          ),
        );
      },
    );
  }
}

class _SpeedToggleButton extends StatelessWidget {
  final String speedLabel;
  final bool isCustomSpeed;
  final Color accentColor;
  final VoidCallback onPressed;

  const _SpeedToggleButton({
    required this.speedLabel,
    required this.isCustomSpeed,
    required this.accentColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: T.t('Prędkość odtwarzania'),
      value: speedLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: T.t('Prędkość odtwarzania'),
        child: InkWell(
          key: const Key('media_speed_button'),
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isCustomSpeed
                      ? accentColor.withValues(alpha: 0.28)
                      : Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isCustomSpeed
                        ? accentColor
                        : Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    speedLabel,
                    maxLines: 1,
                    style: AppTypography.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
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

class _BarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool compact;
  final Color iconColor;
  final bool? isSelected;

  const _BarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.compact = false,
    this.iconColor = Colors.white,
    this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: tooltip,
      excludeSemantics: true,
      child: IconButton(
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: EdgeInsets.all(compact ? 6 : 8),
          minimumSize: const Size(44, 44),
        ),
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        tooltip: tooltip,
        icon: Icon(icon, color: iconColor, size: compact ? 17 : 20),
        onPressed: onPressed,
      ),
    );
  }
}

class _OverlayIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _OverlayIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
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
          color: Colors.black.withValues(alpha: 0.56),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: Center(
                child: Icon(icon, color: Colors.white, size: 20),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MediaShimmerSkeleton extends StatelessWidget {
  const _MediaShimmerSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color baseColor =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFE2E8F0);
    final Color highlightColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC);

    if (MediaQuery.disableAnimationsOf(context)) {
      return ColoredBox(
        color: baseColor,
        child: const SizedBox.expand(),
      );
    }

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: ColoredBox(
        color: colors.surfaceElevated,
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _MediaRetryLoadingView extends StatelessWidget {
  final int attempt;
  final int maxAttempts;
  final VoidCallback onManualRefresh;

  const _MediaRetryLoadingView({
    required this.attempt,
    required this.maxAttempts,
    required this.onManualRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Stack(
      fit: StackFit.expand,
      children: [
        const _MediaShimmerSkeleton(),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  key: const Key('media_auto_retry_banner'),
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.card.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        T.tf('Ponawianie próby ({attempt}/{max})...', {
                          'attempt': attempt,
                          'max': maxAttempts,
                        }),
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('media_retry_loading_button'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: colors.card.withValues(alpha: 0.94),
                    foregroundColor: colors.textPrimary,
                    side: BorderSide(color: colors.border),
                  ),
                  onPressed: onManualRefresh,
                  icon: const Icon(CupertinoIcons.refresh, size: 15),
                  label: Text(T.t('Ponów ładowanie')),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 10,
          top: 10,
          child: _OverlayIconButton(
            key: const Key('media_manual_refresh_button'),
            icon: CupertinoIcons.refresh,
            tooltip: T.t('Odśwież materiał'),
            onPressed: onManualRefresh,
          ),
        ),
      ],
    );
  }
}

class _MediaOfflineError extends StatelessWidget {
  final VoidCallback onRetry;

  const _MediaOfflineError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      color: colors.surfaceElevated,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                CupertinoIcons.wifi_slash,
                size: 34,
                color: colors.textSecondary,
              ),
              const SizedBox(height: 8),
              Text(
                T.t('Brak połączenia z siecią'),
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                T.t('Nie udało się wczytać materiału multimedialnego.'),
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('media_retry_button'),
                onPressed: onRetry,
                icon: const Icon(CupertinoIcons.refresh, size: 16),
                label: Text(T.t('Spróbuj ponownie')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FullscreenMediaDialog extends StatefulWidget {
  final MediaType mediaType;
  final String mediaFileName;
  final File? localPhotoFile;
  final VideoPlayerController? videoController;
  final ExamVideoSurfaceBuilder? videoSurfaceBuilder;
  final ExamPhotoProviderBuilder? photoProviderBuilder;
  final bool examMode;
  final bool isMuted;
  final double playbackSpeed;
  final bool isLooping;
  final VoidCallback? onToggleMute;
  final Future<void> Function()? onCycleSpeed;
  final Future<void> Function()? onToggleLoop;
  final VoidCallback? onReplay;

  const _FullscreenMediaDialog({
    required this.mediaType,
    required this.mediaFileName,
    this.localPhotoFile,
    this.videoController,
    this.videoSurfaceBuilder,
    this.photoProviderBuilder,
    this.examMode = false,
    required this.isMuted,
    this.playbackSpeed = 1.0,
    this.isLooping = false,
    this.onToggleMute,
    this.onCycleSpeed,
    this.onToggleLoop,
    this.onReplay,
  });

  @override
  State<_FullscreenMediaDialog> createState() => _FullscreenMediaDialogState();
}

class _FullscreenMediaDialogState extends State<_FullscreenMediaDialog> {
  static const List<double> _speedOptions = <double>[1.0, 0.5, 0.75, 1.25];

  late bool _muted = widget.isMuted;
  late double _playbackSpeed = widget.playbackSpeed;
  late bool _isLooping = widget.isLooping;

  @override
  Widget build(BuildContext context) {
    final controller = widget.videoController;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: widget.mediaType == MediaType.video && controller != null
                  ? ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: controller,
                      builder: (context, value, _) {
                        final aspect = value.aspectRatio > 0
                            ? value.aspectRatio
                            : (16 / 9);
                        return AspectRatio(
                          aspectRatio: aspect,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              widget.videoSurfaceBuilder != null
                                  ? widget.videoSurfaceBuilder!(controller)
                                  : VideoPlayer(controller),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: _VideoControlBar(
                                  controller: controller,
                                  value: value,
                                  isMuted: _muted,
                                  playbackSpeed: _playbackSpeed,
                                  isLooping: _isLooping,
                                  examMode: widget.examMode,
                                  onTogglePlay: widget.examMode
                                      ? () {}
                                      : () {
                                          if (value.isPlaying) {
                                            controller.pause();
                                          } else {
                                            controller.play();
                                          }
                                        },
                                  onReplay: widget.examMode
                                      ? () {}
                                      : () => widget.onReplay?.call(),
                                  onCycleSpeed: widget.examMode ||
                                          widget.onCycleSpeed == null
                                      ? null
                                      : () async {
                                          final idx = _speedOptions
                                              .indexOf(_playbackSpeed);
                                          final next = _speedOptions[
                                              (idx + 1) % _speedOptions.length];
                                          setState(() => _playbackSpeed = next);
                                          await widget.onCycleSpeed!();
                                        },
                                  onToggleLoop: widget.examMode ||
                                          widget.onToggleLoop == null
                                      ? null
                                      : () async {
                                          setState(
                                            () => _isLooping = !_isLooping,
                                          );
                                          await widget.onToggleLoop!();
                                        },
                                  onToggleMute: () {
                                    setState(() => _muted = !_muted);
                                    widget.onToggleMute?.call();
                                  },
                                  onFullscreen: () =>
                                      Navigator.of(context).pop(),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    )
                  : InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: Builder(
                        builder: (context) {
                          final localPhoto = widget.localPhotoFile;
                          final String photoKey = localPhoto != null
                              ? Uri.file(localPhoto.path).toString()
                              : ExamMediaViewer.resolvePhotoUrl(
                                  widget.mediaFileName,
                                );
                          final ImageProvider? provider =
                              widget.photoProviderBuilder != null
                                  ? widget.photoProviderBuilder!(photoKey)
                                  : (localPhoto != null
                                      ? createLocalFileImageProvider(localPhoto)
                                      : null);
                          if (provider != null) {
                            return Image(
                              image: provider,
                              fit: BoxFit.contain,
                            );
                          }
                          return CachedNetworkImage(
                            imageUrl: ExamMediaViewer.resolvePhotoUrl(
                              widget.mediaFileName,
                            ),
                            fit: BoxFit.contain,
                            placeholder: (_, __) =>
                                const _MediaShimmerSkeleton(),
                          );
                        },
                      ),
                    ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: _OverlayIconButton(
                icon: CupertinoIcons.xmark,
                tooltip: T.t('Zamknij'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineCacheBadge extends StatelessWidget {
  const _OfflineCacheBadge();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        key: const Key('media_offline_cache_badge'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.68),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: AppColors.success.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.offline_pin_rounded,
              size: 13,
              color: AppColors.success,
            ),
            const SizedBox(width: 4),
            Text(
              T.t('Offline (0 ms)'),
              style: AppTypography.labelSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
