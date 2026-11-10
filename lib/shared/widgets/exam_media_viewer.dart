import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:shimmer/shimmer.dart';
import 'package:video_player/video_player.dart';

typedef ExamVideoControllerBuilder = VideoPlayerController Function(
  Uri videoUri,
);
typedef ExamVideoSurfaceBuilder = Widget Function(
  VideoPlayerController controller,
);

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
  final bool autoPlay;
  final VoidCallback? onVideoInitialized;
  final VoidCallback? onVideoFinished;
  final double borderRadius;
  final EdgeInsetsGeometry margin;

  const ExamMediaViewer({
    super.key,
    required this.mediaFileName,
    required this.mediaType,
    this.controller,
    this.controllerBuilder,
    this.videoSurfaceBuilder,
    this.autoPlay = true,
    this.onVideoInitialized,
    this.onVideoFinished,
    this.borderRadius = 20.0,
    this.margin = EdgeInsets.zero,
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

  VideoPlayerController? get _activeController =>
      widget.controller ?? _ownedController;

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
      _setupMedia();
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

    if (widget.mediaType != MediaType.video || !_hasMediaFile) {
      _disposeOwnedController();
      return;
    }

    if (widget.controller != null) {
      _disposeOwnedController();
      _attachControllerListener(widget.controller!);
      _syncInitialExternalState(widget.controller!);
      return;
    }

    _initializeOwnedVideo();
  }

  void _syncInitialExternalState(VideoPlayerController controller) {
    final value = controller.value;
    if (value.hasError) {
      _hasVideoError = true;
    }
    if (value.isInitialized && !_notifiedInitialized) {
      _notifiedInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onVideoInitialized?.call();
      });
    }
    _checkCompletion(value, notifyCallback: false);
  }

  Future<void> _initializeOwnedVideo() async {
    _disposeOwnedController();
    final int generation = ++_initGeneration;

    final uri = Uri.parse(
      ExamMediaViewer.resolveVideoUrl(widget.mediaFileName),
    );
    VideoPlayerController created;
    try {
      created = widget.controllerBuilder != null
          ? widget.controllerBuilder!(uri)
          : VideoPlayerController.networkUrl(uri);
    } catch (_) {
      if (!mounted || generation != _initGeneration) return;
      setState(() {
        _hasVideoError = true;
      });
      return;
    }

    _ownedController = created;
    _attachControllerListener(created);

    try {
      await created.initialize();
      if (!mounted || generation != _initGeneration) {
        await created.dispose();
        return;
      }

      await created.setVolume(_isMuted ? 0.0 : 1.0);
      if (widget.autoPlay && mounted && generation == _initGeneration) {
        await created.play();
      }
      if (!mounted || generation != _initGeneration) return;

      if (!_notifiedInitialized && created.value.isInitialized) {
        _notifiedInitialized = true;
        widget.onVideoInitialized?.call();
      }
      setState(() {});
    } catch (_) {
      if (!mounted || generation != _initGeneration) return;
      setState(() {
        _hasVideoError = true;
      });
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
      owned.dispose();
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
      return;
    }

    if (value.isInitialized && !_notifiedInitialized) {
      _notifiedInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onVideoInitialized?.call();
      });
    }

    _checkCompletion(value, notifyCallback: true);
  }

  void _checkCompletion(
    VideoPlayerValue value, {
    required bool notifyCallback,
  }) {
    final bool hasEnded = value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 120) &&
        !value.isPlaying;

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
    if (widget.controller != null) {
      widget.controller!.initialize().catchError((_) {
        if (mounted) {
          setState(() => _hasVideoError = true);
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
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Zamknij pełny ekran',
      barrierColor: Colors.black,
      pageBuilder: (dialogContext, _, __) {
        return _FullscreenMediaDialog(
          mediaType: widget.mediaType,
          mediaFileName: widget.mediaFileName,
          videoController: controller,
          videoSurfaceBuilder: widget.videoSurfaceBuilder,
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
      final imageUrl = ExamMediaViewer.resolvePhotoUrl(widget.mediaFileName);
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: const Color(0xFF0B0F19),
              child: CachedNetworkImage(
                key: ValueKey('photo_${imageUrl}_$_retryAttempt'),
                imageUrl: imageUrl,
                fit: BoxFit.contain,
                placeholder: (_, __) => const _MediaShimmerSkeleton(),
                errorWidget: (_, __, ___) => _MediaOfflineError(
                  onRetry: _retryImage,
                ),
                imageBuilder: (context, imageProvider) => InteractiveViewer(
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
                ),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: _OverlayIconButton(
                key: const Key('media_fullscreen_button'),
                icon: Icons.fullscreen_rounded,
                tooltip: 'Pełny ekran',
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
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _togglePlayPause(controller),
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
                if (showReplay)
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
                    label: const Text('Odtwórz ponownie'),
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
                      onPressed: () => _togglePlayPause(controller),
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
                    onTogglePlay: () => _togglePlayPause(controller),
                    onReplay: () => _replayVideo(controller),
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
  final VoidCallback onTogglePlay;
  final VoidCallback onReplay;
  final VoidCallback onToggleMute;
  final VoidCallback onFullscreen;

  const _VideoControlBar({
    required this.controller,
    required this.value,
    required this.isMuted,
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

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 6),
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
            allowScrubbing: true,
            padding: const EdgeInsets.symmetric(vertical: 4),
            colors: VideoProgressColors(
              playedColor: colors.primary,
              bufferedColor: Colors.white38,
              backgroundColor: Colors.white24,
            ),
          ),
          Row(
            children: [
              _BarIconButton(
                icon: value.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                tooltip: value.isPlaying ? 'Pauza' : 'Odtwórz',
                onPressed: onTogglePlay,
              ),
              _BarIconButton(
                icon: Icons.replay_rounded,
                tooltip: 'Powtórz',
                onPressed: onReplay,
              ),
              const SizedBox(width: 4),
              Text(
                '${_formatDuration(value.position)} / ${_formatDuration(value.duration)}',
                style: AppTypography.labelSmall.copyWith(
                  color: Colors.white,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              _BarIconButton(
                key: const Key('media_mute_button'),
                icon: isMuted
                    ? Icons.volume_off_rounded
                    : Icons.volume_up_rounded,
                tooltip: isMuted ? 'Włącz dźwięk' : 'Wycisz',
                onPressed: onToggleMute,
              ),
              _BarIconButton(
                key: const Key('media_fullscreen_button'),
                icon: Icons.fullscreen_rounded,
                tooltip: 'Pełny ekran',
                onPressed: onFullscreen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _BarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      tooltip: tooltip,
      icon: Icon(icon, color: Colors.white, size: 20),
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
                'Brak połączenia z siecią',
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Nie udało się wczytać materiału multimedialnego.',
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
                label: const Text('Spróbuj ponownie'),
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
  final VideoPlayerController? videoController;
  final ExamVideoSurfaceBuilder? videoSurfaceBuilder;
  final bool isMuted;
  final VoidCallback? onToggleMute;
  final VoidCallback? onReplay;

  const _FullscreenMediaDialog({
    required this.mediaType,
    required this.mediaFileName,
    this.videoController,
    this.videoSurfaceBuilder,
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
                                  onTogglePlay: () {
                                    if (value.isPlaying) {
                                      controller.pause();
                                    } else {
                                      controller.play();
                                    }
                                  },
                                  onReplay: () => widget.onReplay?.call(),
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
                      child: CachedNetworkImage(
                        imageUrl: ExamMediaViewer.resolvePhotoUrl(
                          widget.mediaFileName,
                        ),
                        fit: BoxFit.contain,
                        placeholder: (_, __) => const _MediaShimmerSkeleton(),
                      ),
                    ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: _OverlayIconButton(
                icon: CupertinoIcons.xmark,
                tooltip: 'Zamknij',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
