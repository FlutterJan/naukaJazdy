import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/widgets/polish_official_sign_canvas.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Widżet tarczy polskiego znaku drogowego w architekturze 1:1.
///
/// Warstwa 1: oficjalny plik PNG (`assets/signs_png/<normalized_code>.png`)
/// wspierany przez synchroniczny silnik [PolishOfficialSignCanvas] jako fallback
/// oraz dla znaków parametrycznych (`customValue`).
/// Warstwa 2 (opcjonalna): zewnętrzny `imageUrl` (`http`/`https` przez
/// `CachedNetworkImage` lub lokalny asset) z automatycznym fallbackiem do
/// warstwy 1.
class RoadSignBadge extends StatefulWidget {
  final String code;
  final String? category;
  final String? svgOrIconType;
  final String? imageUrl;
  final String? officialAssetPath;
  final String? customValue;
  final double size;
  final bool showCodeLabel;
  final bool interactiveZoomOnTap;
  final String? signName;
  final String? legalRule;
  final Object? heroTag;

  const RoadSignBadge({
    super.key,
    required this.code,
    this.category,
    this.svgOrIconType,
    this.imageUrl,
    this.officialAssetPath,
    this.customValue,
    this.size = 76,
    this.showCodeLabel = true,
    this.interactiveZoomOnTap = false,
    this.signName,
    this.legalRule,
    this.heroTag,
  });

  @override
  State<RoadSignBadge> createState() => _RoadSignBadgeState();
}

class _RoadSignBadgeState extends State<RoadSignBadge> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() {
      _isPressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final int decodeWidthPx = (widget.size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(64, 512);

    final Widget rawShield = ExcludeSemantics(
      child: _buildShieldOrImage(decodeWidthPx: decodeWidthPx),
    );
    final Widget shield = (widget.heroTag != null && !disableAnimations)
        ? Hero(
            tag: widget.heroTag!,
            child: rawShield,
          )
        : rawShield;

    final Widget badgeContent = widget.showCodeLabel
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: widget.size,
                height: widget.size,
                child: Center(child: shield),
              ),
              const SizedBox(height: 6),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (widget.size * 0.12).clamp(6.0, 12.0),
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2937),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.code,
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: (widget.size * 0.16).clamp(10.0, 15.0),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          )
        : SizedBox(width: widget.size, height: widget.size, child: shield);

    if (!widget.interactiveZoomOnTap) {
      return badgeContent;
    }

    return Semantics(
      button: true,
      label: '${T.t('Znak drogowy')} ${widget.code}',
      hint: T.t('Kliknij, aby powiększyć tarczę znaku 1:1'),
      child: Tooltip(
        message: T.t('Powiększ znak 1:1'),
        child: AnimatedScale(
          scale: (_isPressed && !disableAnimations) ? 0.96 : 1.0,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: Key('road_sign_zoom_trigger_${widget.code.trim()}'),
              borderRadius: BorderRadius.circular(16),
              mouseCursor: SystemMouseCursors.click,
              onTapDown: (_) => _setPressed(true),
              onTapUp: (_) => _setPressed(false),
              onTapCancel: () => _setPressed(false),
              onTap: () => _openZoomModal(context),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  badgeContent,
                  if (widget.size >= 96)
                    Positioned(
                      right: 2,
                      bottom: widget.showCodeLabel ? 26 : 2,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF0F172A).withValues(alpha: 0.78),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 1.2,
                            ),
                          ),
                          child: const Icon(
                            Icons.zoom_in_rounded,
                            size: 16,
                            color: Colors.white,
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

  Widget _buildShieldOrImage({required int decodeWidthPx}) {
    final Widget layer1 = _OfficialSignVectorLayer(
      code: widget.code,
      officialAssetPath: widget.officialAssetPath,
      customValue: widget.customValue,
      size: widget.size,
    );

    if (widget.customValue != null && widget.customValue!.trim().isNotEmpty) {
      return layer1;
    }

    final String url = (widget.imageUrl?.trim().isNotEmpty ?? false)
        ? widget.imageUrl!.trim()
        : RoadSignModel.defaultPngAssetPath(widget.code);
    if (url.isEmpty) {
      return layer1;
    }

    if (url.startsWith('assets/')) {
      if (url.toLowerCase().endsWith('.svg')) {
        return layer1;
      }
      final String defaultPng = RoadSignModel.defaultPngAssetPath(widget.code);
      return Image.asset(
        url,
        width: widget.size,
        height: widget.size,
        cacheWidth: decodeWidthPx,
        filterQuality: FilterQuality.high,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => url == defaultPng
            ? PolishOfficialSignCanvas(
                code: widget.code,
                size: widget.size,
                customValue: widget.customValue,
              )
            : layer1,
      );
    }

    final Uri? parsedUri = Uri.tryParse(url);
    final bool isNetworkUrl = parsedUri != null &&
        (parsedUri.scheme == 'http' || parsedUri.scheme == 'https') &&
        parsedUri.host.isNotEmpty;

    if (!isNetworkUrl) {
      return layer1;
    }

    return CachedNetworkImage(
      imageUrl: url,
      width: widget.size,
      height: widget.size,
      memCacheWidth: decodeWidthPx,
      fit: BoxFit.contain,
      placeholder: (_, __) => layer1,
      errorWidget: (_, __, ___) => layer1,
    );
  }

  Future<void> _openZoomModal(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final RoadSignModel? repoSign =
        RoadSignRepository.instance.getSignByCode(widget.code);
    final String resolvedName = (widget.signName?.trim().isNotEmpty ?? false)
        ? widget.signName!.trim()
        : (repoSign?.namePl ?? widget.code);
    final String resolvedRule = (widget.legalRule?.trim().isNotEmpty ?? false)
        ? widget.legalRule!.trim()
        : (repoSign != null
            ? (repoSign.legalRule.isNotEmpty
                ? repoSign.legalRule
                : repoSign.descriptionPl)
            : '');

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      transitionDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 190),
      pageBuilder: (dialogContext, _, __) {
        return _RoadSignZoomDialog(
          code: widget.code,
          officialAssetPath:
              widget.officialAssetPath ?? repoSign?.officialAssetPath,
          customValue: widget.customValue,
          signName: resolvedName,
          legalRule: resolvedRule,
          wordTrapNotePl: repoSign?.wordTrapNotePl ?? '',
          penaltyInfoPl: repoSign?.penaltyInfoPl ?? '',
          reduceMotion: reduceMotion,
          heroTag: widget.heroTag,
        );
      },
      transitionBuilder: (dialogContext, animation, _, child) {
        if (reduceMotion) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

/// Warstwa 1: oficjalny plik PNG (`assets/signs_png/<normalized_code>.png`)
/// z natychmiastowym fallbackiem 1:1 przez [PolishOfficialSignCanvas].
class _OfficialSignVectorLayer extends StatelessWidget {
  final String code;
  final String? officialAssetPath;
  final String? customValue;
  final double size;

  const _OfficialSignVectorLayer({
    required this.code,
    required this.officialAssetPath,
    required this.customValue,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final Widget canvasShield = PolishOfficialSignCanvas(
      code: code,
      size: size,
      customValue: customValue,
    );

    // Znak z dynamiczną wartością parametryczną (np. inna prędkość lub tonaż)
    // renderujemy bezpośrednio silnikiem geometrycznym PolishOfficialSignCanvas.
    if (customValue != null && customValue!.trim().isNotEmpty) {
      return canvasShield;
    }

    final String rawOfficialPath = officialAssetPath?.trim() ?? '';
    final String resolvedPngPath = (rawOfficialPath.isNotEmpty &&
            !rawOfficialPath.startsWith('assets/signs_svg/') &&
            !rawOfficialPath.toLowerCase().endsWith('.svg'))
        ? rawOfficialPath
        : RoadSignModel.defaultPngAssetPath(code);

    if (resolvedPngPath.isEmpty) {
      return canvasShield;
    }

    final int decodeWidthPx =
        (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(64, 512);

    return Image.asset(
      resolvedPngPath,
      width: size,
      height: size,
      cacheWidth: decodeWidthPx,
      filterQuality: FilterQuality.high,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => canvasShield,
    );
  }
}

class _RoadSignZoomDialog extends StatefulWidget {
  final String code;
  final String? officialAssetPath;
  final String? customValue;
  final String signName;
  final String legalRule;
  final String wordTrapNotePl;
  final String penaltyInfoPl;
  final bool reduceMotion;
  final Object? heroTag;

  const _RoadSignZoomDialog({
    required this.code,
    required this.officialAssetPath,
    required this.customValue,
    required this.signName,
    required this.legalRule,
    required this.wordTrapNotePl,
    required this.penaltyInfoPl,
    required this.reduceMotion,
    this.heroTag,
  });

  @override
  State<_RoadSignZoomDialog> createState() => _RoadSignZoomDialogState();
}

class _RoadSignZoomDialogState extends State<_RoadSignZoomDialog>
    with SingleTickerProviderStateMixin {
  static const double _zoomScaleThreshold = 1.02;
  static const double _dismissDistanceThreshold = 110.0;
  static const double _dismissVelocityThreshold = 700.0;

  bool _highContrastMode = false;
  final TransformationController _zoomCtrl = TransformationController();
  late final AnimationController _dismissDragCtrl;
  double _currentScale = 1.0;
  bool _ivDraggingVertically = false;
  bool _isClosingFromSwipe = false;

  @override
  void initState() {
    super.initState();
    _dismissDragCtrl = AnimationController.unbounded(vsync: this);
    _zoomCtrl.addListener(_handleZoomChanged);
  }

  @override
  void dispose() {
    _zoomCtrl.removeListener(_handleZoomChanged);
    _zoomCtrl.dispose();
    _dismissDragCtrl.dispose();
    super.dispose();
  }

  void _handleZoomChanged() {
    final bool wasZoomed = _currentScale > _zoomScaleThreshold;
    final double nextScale = _zoomCtrl.value.getMaxScaleOnAxis();
    _currentScale = nextScale;
    final bool isZoomed = nextScale > _zoomScaleThreshold;

    if (isZoomed && _dismissDragCtrl.value != 0.0) {
      _dismissDragCtrl.stop();
      _dismissDragCtrl.value = 0.0;
    }
    if (wasZoomed != isZoomed && mounted) {
      setState(() {});
    }
  }

  void _startVerticalDismissDrag() {
    if (_currentScale > _zoomScaleThreshold || _isClosingFromSwipe) return;
    _dismissDragCtrl.stop();
  }

  void _updateVerticalDismissDrag(double deltaY) {
    if (_currentScale > _zoomScaleThreshold || _isClosingFromSwipe) return;
    _dismissDragCtrl.value += deltaY;
  }

  void _finishVerticalDismissDrag({required double velocityY}) {
    if (_isClosingFromSwipe) return;
    if (_currentScale > _zoomScaleThreshold) {
      _snapBackDismissDrag();
      return;
    }

    final double dy = _dismissDragCtrl.value;
    if (dy.abs() > _dismissDistanceThreshold ||
        velocityY.abs() > _dismissVelocityThreshold) {
      _isClosingFromSwipe = true;
      Navigator.of(context).pop();
      return;
    }

    _snapBackDismissDrag(velocityY: velocityY);
  }

  void _snapBackDismissDrag({double velocityY = 0.0}) {
    if (widget.reduceMotion) {
      _dismissDragCtrl.value = 0.0;
      return;
    }
    final SpringSimulation spring = SpringSimulation(
      SpringDescription.withDampingRatio(
        mass: 1.0,
        stiffness: 360.0,
        ratio: 0.9,
      ),
      _dismissDragCtrl.value,
      0.0,
      velocityY,
    );
    _dismissDragCtrl.animateWith(spring);
  }

  void _handleViewerInteractionStart(ScaleStartDetails details) {
    _ivDraggingVertically = false;
    if (details.pointerCount == 1 && _currentScale <= _zoomScaleThreshold) {
      _startVerticalDismissDrag();
    }
  }

  void _handleViewerInteractionUpdate(ScaleUpdateDetails details) {
    if (details.pointerCount != 1 || _currentScale > _zoomScaleThreshold) {
      if (_ivDraggingVertically) {
        _ivDraggingVertically = false;
        _snapBackDismissDrag();
      }
      return;
    }

    final Offset delta = details.focalPointDelta;
    if (!_ivDraggingVertically) {
      if (delta.dy.abs() > delta.dx.abs() && delta.dy.abs() > 1.0) {
        _ivDraggingVertically = true;
      } else {
        return;
      }
    }
    _updateVerticalDismissDrag(delta.dy);
  }

  void _handleViewerInteractionEnd(ScaleEndDetails details) {
    if (!_ivDraggingVertically) return;
    _ivDraggingVertically = false;
    _finishVerticalDismissDrag(velocityY: details.velocity.pixelsPerSecond.dy);
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color surfaceColor =
        _highContrastMode ? const Color(0xFF000000) : colors.card;
    final Color titleColor =
        _highContrastMode ? Colors.white : colors.textPrimary;
    final Color bodyColor =
        _highContrastMode ? const Color(0xFFE2E8F0) : colors.textSecondary;
    final Color borderColor =
        _highContrastMode ? const Color(0xFFFACC15) : colors.border;
    final bool allowSwipeToDismiss = _currentScale <= _zoomScaleThreshold;

    final Widget rawVectorLayer = _OfficialSignVectorLayer(
      code: widget.code,
      officialAssetPath: widget.officialAssetPath,
      customValue: widget.customValue,
      size: 210,
    );
    final Widget zoomedShield =
        (widget.heroTag != null && !widget.reduceMotion)
            ? Hero(
                tag: widget.heroTag!,
                child: rawVectorLayer,
              )
            : rawVectorLayer;

    return Dialog(
      key: const Key('road_sign_zoom_modal'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragStart:
              allowSwipeToDismiss ? (_) => _startVerticalDismissDrag() : null,
          onVerticalDragUpdate: allowSwipeToDismiss
              ? (details) => _updateVerticalDismissDrag(details.delta.dy)
              : null,
          onVerticalDragEnd: allowSwipeToDismiss
              ? (details) => _finishVerticalDismissDrag(
                    velocityY: details.velocity.pixelsPerSecond.dy,
                  )
              : null,
          onVerticalDragCancel:
              allowSwipeToDismiss ? () => _snapBackDismissDrag() : null,
          child: AnimatedBuilder(
            animation: _dismissDragCtrl,
            builder: (context, child) {
              final double offsetY = _dismissDragCtrl.value;
              final double opacity =
                  (1.0 - (offsetY.abs() / 360.0)).clamp(0.55, 1.0);
              return Transform.translate(
                offset: Offset(0, offsetY),
                child: Opacity(
                  opacity: opacity,
                  child: child,
                ),
              );
            },
            child: AnimatedContainer(
              duration: widget.reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: borderColor,
                  width: _highContrastMode ? 2.0 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (!allowSwipeToDismiss || _isClosingFromSwipe) {
                    return false;
                  }
                  if (notification is OverscrollNotification &&
                      notification.overscroll < 0) {
                    _updateVerticalDismissDrag(-notification.overscroll);
                  } else if (notification is ScrollEndNotification &&
                      notification.dragDetails != null &&
                      _dismissDragCtrl.value != 0.0) {
                    _finishVerticalDismissDrag(
                      velocityY:
                          notification.dragDetails!.velocity.pixelsPerSecond.dy,
                    );
                  }
                  return false;
                },
                child: SingleChildScrollView(
                  physics: allowSwipeToDismiss
                      ? const ClampingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _highContrastMode
                                ? const Color(0xFFFACC15)
                                : const Color(0xFF1F2937),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            widget.code,
                            style: AppTypography.labelLarge.copyWith(
                              color: _highContrastMode
                                  ? const Color(0xFF000000)
                                  : Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          key: const Key('road_sign_zoom_contrast_toggle'),
                          tooltip: T.t('Tryb wysokiego kontrastu'),
                          onPressed: () {
                            setState(() {
                              _highContrastMode = !_highContrastMode;
                            });
                          },
                          icon: Icon(
                            Icons.contrast_rounded,
                            color: _highContrastMode
                                ? const Color(0xFFFACC15)
                                : colors.textSecondary,
                          ),
                        ),
                        IconButton(
                          key: const Key('road_sign_zoom_close_btn'),
                          tooltip: T.t('Zamknij'),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: titleColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: _highContrastMode
                                ? const Color(0xFFFACC15)
                                : colors.border,
                            width: _highContrastMode ? 2.5 : 1.0,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: InteractiveViewer(
                            transformationController: _zoomCtrl,
                            minScale: 1.0,
                            maxScale: 3.0,
                            panEnabled: _currentScale > _zoomScaleThreshold,
                            onInteractionStart: _handleViewerInteractionStart,
                            onInteractionUpdate: _handleViewerInteractionUpdate,
                            onInteractionEnd: _handleViewerInteractionEnd,
                            child: zoomedShield,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.signName,
                      textAlign: TextAlign.center,
                      style: AppTypography.titleLarge.copyWith(
                        color: titleColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (widget.legalRule.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _highContrastMode
                              ? const Color(0xFF111827)
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _highContrastMode
                                ? const Color(0xFFFACC15)
                                    .withValues(alpha: 0.6)
                                : colors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.gavel_rounded,
                                  size: 16,
                                  color: _highContrastMode
                                      ? const Color(0xFFFACC15)
                                      : colors.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  T.t('Zasada prawna'),
                                  style: AppTypography.labelLarge.copyWith(
                                    color: _highContrastMode
                                        ? const Color(0xFFFACC15)
                                        : colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.legalRule,
                              style: AppTypography.bodyMedium.copyWith(
                                color: bodyColor,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (widget.wordTrapNotePl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _highContrastMode
                              ? const Color(0xFF1F2937)
                              : AppColors.warning.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 18,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.wordTrapNotePl,
                                style: AppTypography.bodySmall.copyWith(
                                  color: bodyColor,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (widget.penaltyInfoPl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _highContrastMode
                              ? const Color(0xFF1F2937)
                              : AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.payments_outlined,
                              size: 18,
                              color: AppColors.error,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.penaltyInfoPl,
                                style: AppTypography.bodySmall.copyWith(
                                  color: bodyColor,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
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
