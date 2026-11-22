import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/platform/platform_io.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/profile/services/readiness_calculator.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

typedef ShareResultImageCallback = Future<void> Function(
  Uint8List pngBytes,
  String? savedPath,
);

/// Wizualna karta certyfikatu po egzaminie próbnym WORD zaprojektowana
/// pod relacje Instagram / TikTok / Snapchat oraz generowanie PNG.
class ShareableResultCard extends StatelessWidget {
  final int score;
  final int maxPoints;
  final bool passed;
  final String licenseCode;
  final String durationLabel;
  final int readinessPercent;

  const ShareableResultCard({
    super.key,
    required this.score,
    this.maxPoints = 74,
    required this.passed,
    required this.licenseCode,
    required this.durationLabel,
    required this.readinessPercent,
  });

  bool get isPerfectScore => score == maxPoints && maxPoints == 74 && passed;

  String get headlineText => passed
      ? T.tf('{score} / {max} pkt – EGZAMIN ZDANY', <String, Object?>{
          'score': score,
          'max': maxPoints,
        })
      : T.tf('{score} / {max} pkt – WYNIK PRÓBNY', <String, Object?>{
          'score': score,
          'max': maxPoints,
        });

  /// Buduje gotowy do skopiowania opis podsumowania na relacje / komunikatory.
  static String buildFormattedSummary({
    required int score,
    required int maxPoints,
    required bool passed,
    required String licenseCode,
    required String durationLabel,
    required int readinessPercent,
  }) {
    final String outcome = passed
        ? T.tf('{score} / {max} pkt – EGZAMIN ZDANY', <String, Object?>{
            'score': score,
            'max': maxPoints,
          })
        : T.tf('{score} / {max} pkt – WYNIK PRÓBNY', <String, Object?>{
            'score': score,
            'max': maxPoints,
          });
    final String cat = T.tf('Kat. {code}', <String, Object?>{
      'code': licenseCode,
    });
    return '$outcome\n'
        '${T.t('Kategoria')}: $cat • '
        '${T.t('Czas rozwiązania')}: $durationLabel • '
        '${T.t('Gotowość WORD')}: $readinessPercent%\n'
        '${T.t('Nauka Jazdy • Certyfikat WORD')}';
  }

  @override
  Widget build(BuildContext context) {
    final List<Color> gradientColors = isPerfectScore
        ? const <Color>[Color(0xFF064E3B), Color(0xFF059669), Color(0xFFD97706)]
        : passed
            ? const <Color>[Color(0xFF0F172A), Color(0xFF1D4ED8), Color(0xFF059669)]
            : const <Color>[Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)];

    final int clampedReadiness = readinessPercent.clamp(0, 99);

    return Semantics(
      container: true,
      label: '$headlineText, ${T.tf('Kat. {code}', {'code': licenseCode})}, '
          '${T.t('Czas rozwiązania')}: $durationLabel, '
          '${T.t('Gotowość WORD')}: $clampedReadiness%',
      child: Container(
        key: const Key('shareable_result_certificate_card'),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.rosette,
                        color: AppColors.proGold,
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          T.t('Nauka Jazdy • Certyfikat WORD'),
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isPerfectScore)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.proGold,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      T.t('PERFEKCYJNY WYNIK 74/74'),
                      style: AppTypography.labelSmall.copyWith(
                        color: const Color(0xFF0F172A),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  passed
                      ? CupertinoIcons.checkmark_seal_fill
                      : CupertinoIcons.flag_fill,
                  color: passed ? AppColors.proGold : Colors.white,
                  size: 34,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              headlineText,
              textAlign: TextAlign.center,
              style: AppTypography.headlineSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              T.t('Gotowy na relację Instagram / TikTok / Snapchat'),
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.24),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceAround,
                spacing: 12,
                runSpacing: 12,
                children: [
                  _CertificateStatCell(
                    icon: CupertinoIcons.car_detailed,
                    label: T.t('Kategoria'),
                    value: T.tf('Kat. {code}', <String, Object?>{
                      'code': licenseCode,
                    }),
                  ),
                  _CertificateStatCell(
                    icon: CupertinoIcons.clock_fill,
                    label: T.t('Czas rozwiązania'),
                    value: durationLabel,
                  ),
                  _CertificateStatCell(
                    icon: CupertinoIcons.chart_bar_alt_fill,
                    label: T.t('Gotowość WORD'),
                    value: '$clampedReadiness%',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Nauka Jazdy - testy i wiedza',
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(
                color: Colors.white.withValues(alpha: 0.55),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CertificateStatCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _CertificateStatCell({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 84),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.proGold),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.labelSmall.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            style: AppTypography.titleSmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Otwiera arkusz podglądu certyfikatu wyniku egzaminu WORD umożliwiający
/// skopiowanie sformatowanego tekstu oraz wygenerowanie grafiki PNG pod relacje.
Future<void> showShareableResultSheet(
  BuildContext context, {
  required int score,
  required int maxPoints,
  required bool passed,
  required String licenseCode,
  required String durationLabel,
  int? readinessPercent,
  ShareResultImageCallback? onImageGenerated,
}) async {
  final int computedReadiness = readinessPercent ??
      const ReadinessCalculator()
          .calculateFromRepositories(licenseCode: licenseCode)
          .probabilityPercent;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) {
      return _ShareResultSheetContent(
        score: score,
        maxPoints: maxPoints,
        passed: passed,
        licenseCode: licenseCode,
        durationLabel: durationLabel,
        readinessPercent: computedReadiness,
        onImageGenerated: onImageGenerated,
      );
    },
  );
}

class _ShareResultSheetContent extends StatefulWidget {
  final int score;
  final int maxPoints;
  final bool passed;
  final String licenseCode;
  final String durationLabel;
  final int readinessPercent;
  final ShareResultImageCallback? onImageGenerated;

  const _ShareResultSheetContent({
    required this.score,
    required this.maxPoints,
    required this.passed,
    required this.licenseCode,
    required this.durationLabel,
    required this.readinessPercent,
    this.onImageGenerated,
  });

  @override
  State<_ShareResultSheetContent> createState() =>
      _ShareResultSheetContentState();
}

class _ShareResultSheetContentState extends State<_ShareResultSheetContent> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _isGenerating = false;

  Future<void> _copySummary() async {
    HapticService.lightImpact();
    final String summary = ShareableResultCard.buildFormattedSummary(
      score: widget.score,
      maxPoints: widget.maxPoints,
      passed: widget.passed,
      licenseCode: widget.licenseCode,
      durationLabel: widget.durationLabel,
      readinessPercent: widget.readinessPercent,
    );
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(T.t('Skopiowano podsumowanie wyniku do schowka!')),
      ),
    );
  }

  Future<void> _generatePng() async {
    if (_isGenerating) return;
    HapticService.mediumImpact();
    setState(() => _isGenerating = true);

    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) return;

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      String? savedPath;
      if (!PlatformEnv.isWeb) {
        try {
          final Directory baseDir = PlatformEnv.isFlutterTest
              ? Directory.systemTemp
              : await getPlatformTempDirectory();
          final file = File(
            '${baseDir.path}${PlatformEnv.pathSeparator}prawko_wynik_${widget.score}_${widget.maxPoints}.png',
          );
          file.writeAsBytesSync(pngBytes);
          savedPath = file.path;
        } catch (_) {}
      }

      await widget.onImageGenerated?.call(pngBytes, savedPath);

      if (!mounted) return;
      final int kb = (pngBytes.lengthInBytes / 1024).ceil();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            T.tf('Wygenerowano grafikę certyfikatu PNG ({size} KB).', <String, Object?>{
              'size': kb,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  T.t('Udostępnij wynik'),
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: T.t('Zamknij'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(CupertinoIcons.xmark),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RepaintBoundary(
            key: _boundaryKey,
            child: ShareableResultCard(
              score: widget.score,
              maxPoints: widget.maxPoints,
              passed: widget.passed,
              licenseCode: widget.licenseCode,
              durationLabel: widget.durationLabel,
              readinessPercent: widget.readinessPercent,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('share_result_copy_button'),
            onPressed: _copySummary,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 18),
            label: Text(T.t('Kopiuj tekst podsumowania')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('share_result_png_button'),
            onPressed: _isGenerating ? null : _generatePng,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: _isGenerating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(CupertinoIcons.photo_on_rectangle, size: 18),
            label: Text(T.t('Generuj obrazek PNG (Story)')),
          ),
        ],
      ),
    );
  }
}
