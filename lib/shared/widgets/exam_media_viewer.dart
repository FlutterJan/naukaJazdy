import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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

class _ExamMediaViewerState extends State<ExamMediaViewer> {
  final TransformationController _zoomController = TransformationController();

  VideoPlayerController? _ownedController;
  VideoPlayerController? _listenedController;

  bool _isMuted = false;
  bool _hasVideoError = false;
  bool _notifiedInitialized = false;
  bool _isFinished = false;
  int _retryAttempt = 0;
  int _initGeneration = 0;
  ExamMediaLoadState? _lastEmittedLoadState;
  File? _localMediaFile;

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
    _setupMedia();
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
    _detachControllerListener();
    _disposeOwnedController();
    _zoomController.dispose();
    super.dispose();
  }

  void _setupMedia() {
    _detachControllerListener();
    _hasVideoError = false;
    _notifiedInitialized = false;
    _isFinished = false;
    _localMediaFile = null;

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

  Future<void> _initializeOwnedVideo() async {
    _disposeOwnedController();
    final int generation = ++_initGeneration;

    final String resolvedUrl =
        ExamMediaViewer.resolveVideoUrl(widget.mediaFileName);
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
        _syncVideoStateToParent();
        setState(() {});
      } catch (_) {
        if (!mounted || generation != _initGeneration) return;
        setState(() {
          _hasVideoError = true;
        });
        _syncVideoStateToParent();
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
        created = VideoPlayerController.file(localVideo);
      } else {
        created = VideoPlayerController.networkUrl(uri);
      }
    } catch (_) {
      if (!mounted || generation != _initGeneration) return;
      setState(() {
        _hasVideoError = true;
      });
      _syncVideoStateToParent();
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
      _syncVideoStateToParent();
      setState(() {});
    } catch (_) {
      if (!mounted || generation != _initGeneration) return;
      setState(() {
        _hasVideoError = true;
      });
      _syncVideoStateToParent();
    }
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

    if (value.hasError && !_hasVideoError) {
      setState(() {
        _hasVideoError = true;
      });
      _syncVideoStateToParent();
      return;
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

  void _checkCompletion(
    VideoPlayerValue value, {
    required bool notifyCallback,
  }) {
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
    setState(() {
      _hasVideoError = false;
      _isFinished = false;
      _notifiedInitialized = false;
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

  Future<void> _retryImage() async {
    HapticService.lightImpact();
    final url = ExamMediaViewer.resolvePhotoUrl(widget.mediaFileName);
    await CachedNetworkImage.evictFromCache(url);
    if (!mounted) return;
    setState(() {
      _localMediaFile = _effectiveOfflineManager.getCachedMediaFileSync(
        widget.mediaFileName,
        MediaType.image,
      );
      _retryAttempt++;
    });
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

  Future<void> _toggleMute(VideoPlayerController controller) async {
    HapticService.selectionClick();
    final nextMuted = !_isMuted;
    await controller.setVolume(nextMuted ? 0.0 : 1.0);
    if (!mounted) return;
    setState(() {
      _isMuted = nextMuted;
    });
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
          onToggleMute:
              controller != null ? () => _toggleMute(controller) : null,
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
      final String imageUrl =
          ExamMediaViewer.resolvePhotoUrl(widget.mediaFileName);
      final String effectivePhotoKey =
          isLocalPhoto ? Uri.file(localPhoto.path).toString() : imageUrl;
      final ImageProvider? resolvedProvider = widget.photoProviderBuilder != null
          ? widget.photoProviderBuilder!(effectivePhotoKey)
          : (isLocalPhoto ? FileImage(localPhoto) : null);

      final Widget imageWidget = resolvedProvider != null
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
              errorBuilder: (_, __, ___) {
                _emitMediaLoadState(
                  ExamMediaLoadState.error,
                  postFrame: true,
                );
                return _MediaOfflineError(
                  onRetry: () {
                    _emitMediaLoadState(ExamMediaLoadState.loading);
                    _retryImage();
                  },
                );
              },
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
              errorWidget: (_, __, ___) {
                _emitMediaLoadState(
                  ExamMediaLoadState.error,
                  postFrame: true,
                );
                return _MediaOfflineError(
                  onRetry: () {
                    _emitMediaLoadState(ExamMediaLoadState.loading);
                    _retryImage();
                  },
                );
              },
              imageBuilder: (context, imageProvider) {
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
            );

      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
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
            child: Stack(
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
                if (value.isBuffering)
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
                if (showReplay && !widget.examMode)
                  FilledButton.icon(
                    key: const Key('media_replay_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.72),
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => _replayVideo(controller),
                    icon: const Icon(Icons.replay_rounded, size: 20),
                    label: Text(T.t('Odtwórz ponownie')),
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
                    examMode: widget.examMode,
                    onTogglePlay: widget.examMode
                        ? () {}
                        : () => _togglePlayPause(controller),
                    onReplay:
                        widget.examMode ? () {} : () => _replayVideo(controller),
                    onToggleMute: () => _toggleMute(controller),
                    onFullscreen: _openFullscreen,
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

class _VideoControlBar extends StatelessWidget {
  final VideoPlayerController controller;
  final VideoPlayerValue value;
  final bool isMuted;
  final bool examMode;
  final VoidCallback onTogglePlay;
  final VoidCallback onReplay;
  final VoidCallback onToggleMute;
  final VoidCallback onFullscreen;

  const _VideoControlBar({
    required this.controller,
    required this.value,
    required this.isMuted,
    this.examMode = false,
    required this.onTogglePlay,
    required this.onReplay,
    required this.onToggleMute,
    required this.onFullscreen,
  });

  static String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(1, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isCompact = constraints.maxWidth < 290;
        final String timeText = isCompact
            ? _formatDuration(value.position)
            : '${_formatDuration(value.position)} / ${_formatDuration(value.duration)}';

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
              Row(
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
                    SizedBox(width: isCompact ? 2 : 4),
                  ],
                  Expanded(
                    child: Text(
                      timeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: Colors.white,
                        fontSize: isCompact ? 10.5 : null,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  _BarIconButton(
                    key: const Key('media_mute_button'),
                    compact: isCompact,
                    icon: isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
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
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool compact;

  const _BarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      style: compact
          ? IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.all(3),
              minimumSize: const Size(28, 28),
            )
          : null,
      padding: compact ? const EdgeInsets.all(3) : const EdgeInsets.all(6),
      constraints: compact
          ? const BoxConstraints.tightFor(width: 28, height: 28)
          : const BoxConstraints(minWidth: 32, minHeight: 32),
      tooltip: tooltip,
      icon: Icon(icon, color: Colors.white, size: compact ? 17 : 20),
      onPressed: onPressed,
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
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, color: Colors.white, size: 20),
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
  final VoidCallback? onToggleMute;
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
    this.onToggleMute,
    this.onReplay,
  });

  @override
  State<_FullscreenMediaDialog> createState() => _FullscreenMediaDialogState();
}

class _FullscreenMediaDialogState extends State<_FullscreenMediaDialog> {
  late bool _muted = widget.isMuted;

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
                                      ? FileImage(localPhoto)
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
