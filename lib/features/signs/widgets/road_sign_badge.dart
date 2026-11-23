import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/widgets/polish_official_sign_canvas.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wektorowy widżet tarczy polskiego znaku drogowego w architekturze 1:1.
///
/// Warstwa 1: oficjalny plik SVG (`assets/signs_svg/<normalized_code>.svg`)
/// wspierany przez synchroniczny silnik [PolishOfficialSignCanvas] (60 FPS na
/// mobile i Flutter Web, zero migotania i zero zmyślonych ikon Material).
/// Warstwa 2 (opcjonalna): zewnętrzny `imageUrl` (`http`/`https` przez
/// `CachedNetworkImage` lub lokalny asset) z automatycznym fallbackiem do
/// warstwy 1.
class RoadSignBadge extends StatelessWidget {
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
  });

  @override
  Widget build(BuildContext context) {
    final int decodeWidthPx =
        (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(64, 512);

    final Widget shield = ExcludeSemantics(
      child: _buildShieldOrImage(decodeWidthPx: decodeWidthPx),
    );

    final Widget badgeContent = showCodeLabel
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: Center(child: shield),
              ),
              const SizedBox(height: 6),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (size * 0.12).clamp(6.0, 12.0),
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2937),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  code,
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: (size * 0.16).clamp(10.0, 15.0),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          )
        : SizedBox(width: size, height: size, child: shield);

    if (!interactiveZoomOnTap) {
      return badgeContent;
    }

    return Semantics(
      button: true,
      label: '${T.t('Znak drogowy')} $code',
      hint: T.t('Kliknij, aby powiększyć tarczę znaku 1:1'),
      child: Tooltip(
        message: T.t('Powiększ znak 1:1'),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('road_sign_zoom_trigger_${code.trim()}'),
            borderRadius: BorderRadius.circular(16),
            mouseCursor: SystemMouseCursors.click,
            onTap: () => _openZoomModal(context),
            child: Stack(
              alignment: Alignment.center,
              children: [
                badgeContent,
                if (size >= 96)
                  Positioned(
                    right: 2,
                    bottom: showCodeLabel ? 26 : 2,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.78),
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
    );
  }

  Widget _buildShieldOrImage({required int decodeWidthPx}) {
    final Widget layer1 = _OfficialSignVectorLayer(
      code: code,
      officialAssetPath: officialAssetPath,
      customValue: customValue,
      size: size,
    );

    final String url = (imageUrl?.trim().isNotEmpty ?? false)
        ? imageUrl!.trim()
        : RoadSignModel.defaultPngAssetPath(code);
    if (url.isEmpty) {
      return layer1;
    }

    if (url.startsWith('assets/')) {
      if (url.toLowerCase().endsWith('.svg')) {
        return SvgPicture.asset(
          url,
          width: size,
          height: size,
          fit: BoxFit.contain,
          placeholderBuilder: (_) => layer1,
          errorBuilder: (_, __, ___) => layer1,
        );
      }
      return Image.asset(
        url,
        width: size,
        height: size,
        cacheWidth: decodeWidthPx,
        filterQuality: FilterQuality.high,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => layer1,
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
      width: size,
      height: size,
      memCacheWidth: decodeWidthPx,
      fit: BoxFit.contain,
      placeholder: (_, __) => layer1,
      errorWidget: (_, __, ___) => layer1,
    );
  }

  Future<void> _openZoomModal(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final RoadSignModel? repoSign = RoadSignRepository.instance.getSignByCode(code);
    final String resolvedName = (signName?.trim().isNotEmpty ?? false)
        ? signName!.trim()
        : (repoSign?.namePl ?? code);
    final String resolvedRule = (legalRule?.trim().isNotEmpty ?? false)
        ? legalRule!.trim()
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
          code: code,
          officialAssetPath: officialAssetPath ?? repoSign?.officialAssetPath,
          customValue: customValue,
          signName: resolvedName,
          legalRule: resolvedRule,
          wordTrapNotePl: repoSign?.wordTrapNotePl ?? '',
          penaltyInfoPl: repoSign?.penaltyInfoPl ?? '',
          reduceMotion: reduceMotion,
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

/// Warstwa 1: oficjalny plik SVG (`assets/signs_svg/<normalized_code>.svg`)
/// z natychmiastowym renderowaniem 1:1 przez [PolishOfficialSignCanvas].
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

    final String resolvedPngPath = RoadSignModel.defaultPngAssetPath(code);
    final String resolvedSvgPath = (officialAssetPath?.trim().isNotEmpty ?? false)
        ? officialAssetPath!.trim()
        : RoadSignModel.defaultOfficialAssetPath(code);

    final Widget svgFallback = (resolvedSvgPath.isNotEmpty &&
            resolvedSvgPath.toLowerCase().endsWith('.svg'))
        ? SvgPicture.asset(
            resolvedSvgPath,
            width: size,
            height: size,
            fit: BoxFit.contain,
            placeholderBuilder: (_) => canvasShield,
            errorBuilder: (_, __, ___) => canvasShield,
          )
        : canvasShield;

    if (resolvedPngPath.isEmpty) {
      return svgFallback;
    }

    return Image.asset(
      resolvedPngPath,
      width: size,
      height: size,
      filterQuality: FilterQuality.high,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => svgFallback,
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

  const _RoadSignZoomDialog({
    required this.code,
    required this.officialAssetPath,
    required this.customValue,
    required this.signName,
    required this.legalRule,
    required this.wordTrapNotePl,
    required this.penaltyInfoPl,
    required this.reduceMotion,
  });

  @override
  State<_RoadSignZoomDialog> createState() => _RoadSignZoomDialogState();
}

class _RoadSignZoomDialogState extends State<_RoadSignZoomDialog> {
  bool _highContrastMode = false;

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

    return Dialog(
      key: const Key('road_sign_zoom_modal'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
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
          child: SingleChildScrollView(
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
                    child: _OfficialSignVectorLayer(
                      code: widget.code,
                      officialAssetPath: widget.officialAssetPath,
                      customValue: widget.customValue,
                      size: 210,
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
                            ? const Color(0xFFFACC15).withValues(alpha: 0.6)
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
    );
  }
}
