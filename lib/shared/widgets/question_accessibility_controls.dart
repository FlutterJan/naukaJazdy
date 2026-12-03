import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/localization/app_localizations.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';

/// Pasek opcjonalnych przycisków dostępności pytania:
/// - **Lektor Audio** (treść pytania, odpowiedzi oraz wyjaśnienia po odpowiedzi)
/// - **Tłumaczenie PJM** (okienko Picture-in-Picture z nagraniem migowym z CSV).
class QuestionAccessibilityBar extends StatelessWidget {
  final bool isSpeaking;
  final bool hasPjm;
  final bool isPjmOpen;
  final VoidCallback onToggleTts;
  final VoidCallback? onTogglePjm;

  const QuestionAccessibilityBar({
    super.key,
    required this.isSpeaking,
    required this.hasPjm,
    required this.isPjmOpen,
    required this.onToggleTts,
    this.onTogglePjm,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Semantics(
      container: true,
      child: Center(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            Tooltip(
              message: T.t('Lektor Audio (pytanie, odpowiedzi i wyjaśnienie)'),
              child: _AccessibilityPillButton(
                key: const Key('accessibility_tts_button'),
                icon: isSpeaking
                    ? Icons.stop_circle_rounded
                    : Icons.volume_up_rounded,
                label: isSpeaking
                    ? T.t('Zatrzymaj lektora')
                    : T.t('Odczytaj pytanie'),
                active: isSpeaking,
                activeColor: colors.primary,
                onTap: () {
                  HapticService.selectionClick();
                  onToggleTts();
                },
              ),
            ),
            if (hasPjm && onTogglePjm != null)
              Tooltip(
                message: T.t('Polski Język Migowy (okienko PiP)'),
                child: _AccessibilityPillButton(
                  key: const Key('accessibility_pjm_button'),
                  icon: Icons.sign_language_rounded,
                  label: isPjmOpen
                      ? T.t('Ukryj PJM')
                      : T.t('Tłumaczenie PJM'),
                  active: isPjmOpen,
                  activeColor: colors.secondary,
                  onTap: () {
                    HapticService.selectionClick();
                    onTogglePjm!();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AccessibilityPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _AccessibilityPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color bg = active
        ? activeColor.withValues(alpha: 0.14)
        : colors.surfaceElevated;
    final Color border = active
        ? activeColor.withValues(alpha: 0.55)
        : colors.border;
    final Color fg = active ? activeColor : colors.textPrimary;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.labelMedium.copyWith(
                  color: fg,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pływające, przesuwane i skalowalne okienko Picture-in-Picture
/// wyświetlające tłumaczenie na Polski Język Migowy (PJM).
class PjmPipOverlay extends StatefulWidget {
  final List<PjmClipSpec> clips;
  final int selectedIndex;
  final ValueChanged<int> onSelectClip;
  final VoidCallback onClose;
  final MediaPreloaderService? preloader;
  final ExamVideoControllerBuilder? videoControllerBuilder;
  final ExamVideoSurfaceBuilder? videoSurfaceBuilder;
  final double bottomSafeOffset;

  const PjmPipOverlay({
    super.key,
    required this.clips,
    required this.selectedIndex,
    required this.onSelectClip,
    required this.onClose,
    this.preloader,
    this.videoControllerBuilder,
    this.videoSurfaceBuilder,
    this.bottomSafeOffset = 14,
  });

  @override
  State<PjmPipOverlay> createState() => _PjmPipOverlayState();
}

class _PjmPipOverlayState extends State<PjmPipOverlay>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  bool _isDragging = false;
  bool _didStartEntrance = false;
  Offset? _customOffset;

  late final AnimationController _entranceController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  late final Animation<double> _scaleAnimation = Tween<double>(
    begin: 0.94,
    end: 1.0,
  ).animate(
    CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    ),
  );
  late final Animation<double> _opacityAnimation = Tween<double>(
    begin: 0.0,
    end: 1.0,
  ).animate(
    CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartEntrance) {
      _didStartEntrance = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _entranceController.value = 1.0;
      } else {
        _entranceController.forward();
      }
    }
  }

  @override
  void didUpdateWidget(covariant PjmPipOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clips != widget.clips && widget.clips.isEmpty) {
      _customOffset = null;
    } else if (oldWidget.clips.isEmpty && widget.clips.isNotEmpty) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _entranceController.value = 1.0;
      } else {
        _entranceController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  double _resolvePipWidth(double maxWidth) {
    if (_isExpanded) {
      return math.min(308.0, math.max(180.0, maxWidth - 20.0));
    }
    return math.min(216.0, math.max(168.0, maxWidth * 0.52));
  }

  double _estimatedPipHeight(double width, bool hasTabs) {
    // Nagłówek (~36) + wideo 16:9 + opcjonalny pasek zakładek Pytanie/A/B/C (~38) + obramowanie.
    return (width * 9 / 16) + 38 + (hasTabs ? 40 : 6);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.clips.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final int safeIndex = widget.selectedIndex.clamp(0, widget.clips.length - 1);
    final PjmClipSpec activeClip = widget.clips[safeIndex];
    final bool hasMultipleClips = widget.clips.length > 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = constraints.maxWidth;
        final double maxHeight = constraints.maxHeight;
        final double pipWidth = _resolvePipWidth(maxWidth);
        final double pipHeight =
            _estimatedPipHeight(pipWidth, hasMultipleClips);

        const double margin = 12.0;
        final double maxX = math.max(margin, maxWidth - pipWidth - margin);
        final double maxY = math.max(
          margin,
          maxHeight - pipHeight - widget.bottomSafeOffset,
        );

        final Offset effectiveOffset = _customOffset != null
            ? Offset(
                _customOffset!.dx.clamp(margin, maxX),
                _customOffset!.dy.clamp(margin, maxY),
              )
            : Offset(maxX, maxY);

        void dockToNearestEdge({double horizontalVelocity = 0.0}) {
          final Offset current = _customOffset ?? effectiveOffset;
          final double currentX = current.dx.clamp(margin, maxX);
          final double targetX;
          if (horizontalVelocity.abs() > 350) {
            targetX = horizontalVelocity < 0 ? margin : maxX;
          } else {
            targetX = currentX <= (margin + maxX) / 2 ? margin : maxX;
          }
          setState(() {
            _isDragging = false;
            _customOffset = Offset(
              targetX,
              current.dy.clamp(margin, maxY),
            );
          });
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedPositioned(
              duration: (_isDragging || reduceMotion)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              left: effectiveOffset.dx,
              top: effectiveOffset.dy,
              width: pipWidth,
              child: FadeTransition(
                opacity: _opacityAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  alignment: Alignment.bottomRight,
                  child: Material(
                    key: const Key('pjm_pip_overlay'),
                    elevation: 10,
                    shadowColor: Colors.black.withValues(alpha: 0.35),
                    color: colors.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: colors.secondary.withValues(alpha: 0.55),
                        width: 1.4,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GestureDetector(
                          key: const Key('pjm_pip_drag_handle'),
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (_) {
                            setState(() {
                              _isDragging = true;
                              _customOffset ??= effectiveOffset;
                            });
                          },
                          onPanUpdate: (details) {
                            setState(() {
                              final Offset current =
                                  _customOffset ?? effectiveOffset;
                              final Offset next = current + details.delta;
                              _customOffset = Offset(
                                next.dx.clamp(margin, maxX),
                                next.dy.clamp(margin, maxY),
                              );
                            });
                          },
                          onPanEnd: (details) {
                            dockToNearestEdge(
                              horizontalVelocity:
                                  details.velocity.pixelsPerSecond.dx,
                            );
                          },
                          onPanCancel: () {
                            dockToNearestEdge();
                          },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
                        color: colors.secondary.withValues(alpha: 0.12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.sign_language_rounded,
                              size: 15,
                              color: colors.secondary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                T.tf('PJM • {label}', <String, Object?>{
                                  'label': T.t(activeClip.labelKey),
                                }),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: _isExpanded
                                  ? T.t('Zmniejsz okienko PJM')
                                  : T.t('Powiększ okienko PJM'),
                              excludeSemantics: true,
                              child: Tooltip(
                                message: _isExpanded
                                    ? T.t('Zmniejsz okienko PJM')
                                    : T.t('Powiększ okienko PJM'),
                                child: InkWell(
                                  key: const Key('pjm_pip_resize_button'),
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () {
                                    HapticService.selectionClick();
                                    setState(() => _isExpanded = !_isExpanded);
                                  },
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: 44,
                                      minHeight: 44,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        _isExpanded
                                            ? Icons.close_fullscreen_rounded
                                            : Icons.open_in_full_rounded,
                                        size: 16,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: T.t('Zamknij okienko PJM'),
                              excludeSemantics: true,
                              child: Tooltip(
                                message: T.t('Zamknij okienko PJM'),
                                child: InkWell(
                                  key: const Key('pjm_pip_close_button'),
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () {
                                    HapticService.lightImpact();
                                    widget.onClose();
                                  },
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: 44,
                                      minHeight: 44,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ExamMediaViewer(
                      key: ValueKey('pjm_media_${activeClip.fileName}'),
                      mediaFileName: activeClip.fileName,
                      mediaType: MediaType.video,
                      preloader: widget.preloader,
                      controllerBuilder: widget.videoControllerBuilder,
                      videoSurfaceBuilder: widget.videoSurfaceBuilder,
                      autoPlay: true,
                      borderRadius: 0,
                    ),
                    if (hasMultipleClips)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          border: Border(
                            top: BorderSide(color: colors.border),
                          ),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (int i = 0; i < widget.clips.length; i++) ...[
                                if (i > 0) const SizedBox(width: 5),
                                _PjmClipChip(
                                  key: Key(
                                    'pjm_clip_tab_${widget.clips[i].target.name}',
                                  ),
                                  label: T.t(widget.clips[i].labelKey),
                                  selected: i == safeIndex,
                                  onTap: () {
                                    HapticService.selectionClick();
                                    widget.onSelectClip(i);
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PjmClipChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PjmClipChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: selected
          ? colors.secondary.withValues(alpha: 0.16)
          : colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: selected
              ? colors.secondary.withValues(alpha: 0.6)
              : colors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: selected ? colors.secondary : colors.textSecondary,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
