import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/knowledge/services/legal_article_citation_resolver.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Elegancka, animowana karta wyjaśnienia merytorycznego rozwijana bezpośrednio
/// pod przyciskami odpowiedzi w Trybie Nauki (`AnimatedSize` + `AnimatedOpacity`).
class ExamExplanationCard extends StatefulWidget {
  final bool isVisible;
  final bool isCorrect;
  final int points;
  final String correctAnswerLabel;
  final String explanationPl;
  final String languageCode;
  final String? localizedExplanation;
  final String? trapHighlightText;
  final String? legalCitation;

  const ExamExplanationCard({
    super.key,
    required this.isVisible,
    required this.isCorrect,
    required this.points,
    required this.correctAnswerLabel,
    required this.explanationPl,
    required this.languageCode,
    this.localizedExplanation,
    this.trapHighlightText,
    this.legalCitation,
  });

  @override
  State<ExamExplanationCard> createState() => _ExamExplanationCardState();
}

class _ExamExplanationCardState extends State<ExamExplanationCard> {
  String? _translatedText;
  bool _isTranslating = false;
  int _requestGeneration = 0;

  bool get _needsTranslation =>
      (widget.localizedExplanation == null ||
          widget.localizedExplanation!.trim().isEmpty) &&
      widget.languageCode.trim().toLowerCase() != 'pl' &&
      widget.explanationPl.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _syncTranslation();
  }

  @override
  void didUpdateWidget(covariant ExamExplanationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.explanationPl != widget.explanationPl ||
        oldWidget.languageCode != widget.languageCode ||
        oldWidget.localizedExplanation != widget.localizedExplanation) {
      _syncTranslation();
    }
  }

  Future<void> _syncTranslation() async {
    final int gen = ++_requestGeneration;
    if (!_needsTranslation) {
      if (_translatedText != null || _isTranslating) {
        setState(() {
          _translatedText = null;
          _isTranslating = false;
        });
      }
      return;
    }

    final cached = ExplanationTranslatorService.getCached(
      widget.explanationPl,
      widget.languageCode,
    );
    if (cached != null) {
      if (mounted) {
        setState(() {
          _translatedText = cached;
          _isTranslating = false;
        });
      }
      return;
    }

    setState(() {
      _translatedText = null;
      _isTranslating = true;
    });

    final result = await ExplanationTranslatorService.translate(
      widget.explanationPl,
      widget.languageCode,
    );
    if (!mounted || gen != _requestGeneration) return;
    setState(() {
      _translatedText = result;
      _isTranslating = false;
    });
  }

  String get _resolvedLegalCitationText {
    final String? explicit = widget.legalCitation?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    if (widget.explanationPl.trim().isEmpty) return '';
    return LegalArticleCitationResolver.instance
        .resolve(
          questionTextPl: '',
          explanationPl: widget.explanationPl,
        )
        .localizedPill(widget.languageCode);
  }

  String _headerText() {
    final String lang = widget.languageCode.trim().toLowerCase();
    final int pts = widget.points;
    if (widget.isCorrect) {
      return switch (lang) {
        'en' => '✓ Correct! (+$pts pts)',
        'de' => '✓ Richtig! (+$pts Pkt)',
        'uk' => '✓ Правильно! (+$pts б.)',
        _ => '✓ Dobrze! (+$pts pkt)',
      };
    }

    final String formattedCorrect = _localizedCorrectLabel(
      widget.correctAnswerLabel,
    );
    return switch (lang) {
      'en' => '✗ Wrong answer (Correct: $formattedCorrect)',
      'de' => '✗ Falsche Antwort (Richtig: $formattedCorrect)',
      'uk' => '✗ Неправильна відповідь (Правильна: $formattedCorrect)',
      _ => '✗ Błędna odpowiedź (Poprawna: $formattedCorrect)',
    };
  }

  static String _localizedCorrectLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed == 'Tak' || trimmed == 'Nie') {
      return T.t(trimmed);
    }
    return trimmed;
  }

  String _sectionTitle() {
    return switch (widget.languageCode.trim().toLowerCase()) {
      'en' => 'Explanation',
      'de' => 'Erklärung',
      'uk' => 'Пояснення',
      _ => 'Wyjaśnienie',
    };
  }

  String _emptyExplanationText() {
    return switch (widget.languageCode.trim().toLowerCase()) {
      'en' => 'No additional explanation is available for this question.',
      'de' => 'Für diese Frage liegt keine zusätzliche Erklärung vor.',
      'uk' => 'Для цього питання немає додаткового пояснення.',
      _ => 'Brak dodatkowego wyjaśnienia dla tego pytania.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Color statusColor = widget.isCorrect ? colors.success : colors.error;
    final Color statusTextColor = isDark
        ? statusColor
        : (widget.isCorrect
            ? const Color(0xFF047857)
            : const Color(0xFFB91C1C));
    final Color cardBackground = isDark
        ? (widget.isCorrect ? colors.successSurface : colors.errorSurface)
        : AppColors.lightCard;
    final Color cardBorderColor = isDark
        ? statusColor.withValues(alpha: 0.45)
        : statusColor.withValues(alpha: 0.35);
    final String? precomputed = widget.localizedExplanation?.trim();
    final String bodyText = (precomputed != null && precomputed.isNotEmpty)
        ? precomputed
        : (widget.explanationPl.trim().isEmpty
            ? _emptyExplanationText()
            : (_translatedText ?? widget.explanationPl));

    return AnimatedSize(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        opacity: widget.isVisible ? 1.0 : 0.0,
        child: widget.isVisible
            ? Padding(
                padding: const EdgeInsets.only(top: 16),
                child: AppCard(
                  key: const Key('exam_explanation_card'),
                  borderRadius: 18,
                  padding: EdgeInsets.zero,
                  backgroundColor: cardBackground,
                  borderColor: cardBorderColor,
                  borderWidth: isDark ? 1.5 : 1.0,
                  showShadow: !isDark,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: 4,
                        child: ColoredBox(
                          key: const Key('exam_explanation_accent_bar'),
                          color: statusColor,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(
                                  widget.isCorrect
                                      ? CupertinoIcons.checkmark_circle_fill
                                      : CupertinoIcons.xmark_circle_fill,
                                  size: 20,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _headerText(),
                                    style: AppTypography.titleSmall.copyWith(
                                      color: statusTextColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(
                                      alpha: isDark ? 0.14 : 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    border: isDark
                                        ? null
                                        : Border.all(
                                            color: statusColor.withValues(
                                              alpha: 0.25,
                                            ),
                                          ),
                                  ),
                                  child: Text(
                                    '${widget.points} pkt',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: statusTextColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(
                                  CupertinoIcons.lightbulb_fill,
                                  size: 14,
                                  color: isDark
                                      ? colors.warning
                                      : const Color(0xFFB45309),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _sectionTitle(),
                                  style: AppTypography.labelMedium.copyWith(
                                    color: isDark
                                        ? colors.textSecondary
                                        : AppColors.lightTextCaption,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (_isTranslating) ...[
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.8,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              bodyText,
                              style: AppTypography.bodyMedium.copyWith(
                                color: colors.textPrimary,
                                height: 1.5,
                              ),
                            ),
                            if (_resolvedLegalCitationText.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              LegalBasisPill(
                                key: const Key('exam_legal_basis_pill'),
                                text: _resolvedLegalCitationText,
                              ),
                            ],
                            if (widget.trapHighlightText != null &&
                                widget.trapHighlightText!
                                    .trim()
                                    .isNotEmpty) ...[
                              const SizedBox(height: 12),
                              _TrapHighlightBox(
                                key: const Key('exam_trap_highlight_box'),
                                text: widget.trapHighlightText!,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : const SizedBox(width: double.infinity, height: 0),
      ),
    );
  }
}

/// Wyświetla nowoczesny dolny arkusz podpowiedzi wywoływany przyciskiem żarówki
/// z paska narzędzi przed (lub w trakcie) udzielania odpowiedzi.
Future<void> showQuestionHintSheet(
  BuildContext context, {
  required String explanationPl,
  required String languageCode,
  required int points,
  String? localizedExplanation,
  String? trapHighlightText,
}) {
  HapticService.lightImpact();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _HintBottomSheetBody(
      explanationPl: explanationPl,
      languageCode: languageCode,
      points: points,
      localizedExplanation: localizedExplanation,
      trapHighlightText: trapHighlightText,
    ),
  );
}

class _HintBottomSheetBody extends StatefulWidget {
  final String explanationPl;
  final String languageCode;
  final int points;
  final String? localizedExplanation;
  final String? trapHighlightText;

  const _HintBottomSheetBody({
    required this.explanationPl,
    required this.languageCode,
    required this.points,
    this.localizedExplanation,
    this.trapHighlightText,
  });

  @override
  State<_HintBottomSheetBody> createState() => _HintBottomSheetBodyState();
}

class _HintBottomSheetBodyState extends State<_HintBottomSheetBody> {
  String? _translated;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadTranslation();
  }

  Future<void> _loadTranslation() async {
    if ((widget.localizedExplanation != null &&
            widget.localizedExplanation!.trim().isNotEmpty) ||
        widget.languageCode.trim().toLowerCase() == 'pl' ||
        widget.explanationPl.trim().isEmpty) {
      return;
    }
    final cached = ExplanationTranslatorService.getCached(
      widget.explanationPl,
      widget.languageCode,
    );
    if (cached != null) {
      setState(() => _translated = cached);
      return;
    }
    setState(() => _loading = true);
    final res = await ExplanationTranslatorService.translate(
      widget.explanationPl,
      widget.languageCode,
    );
    if (!mounted) return;
    setState(() {
      _translated = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String? precomputed = widget.localizedExplanation?.trim();
    final String text = (precomputed != null && precomputed.isNotEmpty)
        ? precomputed
        : (widget.explanationPl.trim().isEmpty
            ? 'Brak dodatkowej podpowiedzi dla tego pytania.'
            : (_translated ?? widget.explanationPl));

    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.warningSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        CupertinoIcons.lightbulb_fill,
                        color: colors.warning,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        T.t('Podpowiedź'),
                        style: AppTypography.titleLarge.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        T.tf('{points} pkt', <String, Object?>{
                          'points': widget.points,
                        }),
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          text,
                          style: AppTypography.bodyLarge.copyWith(
                            color: colors.textPrimary,
                            height: 1.55,
                          ),
                        ),
                        if (widget.trapHighlightText != null &&
                            widget.trapHighlightText!.trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _TrapHighlightBox(text: widget.trapHighlightText!),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(T.t('Zamknij')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrapHighlightBox extends StatelessWidget {
  final String text;

  const _TrapHighlightBox({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color accentColor =
        isDark ? colors.warning : const Color(0xFFB45309);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colors.warning.withValues(alpha: isDark ? 0.5 : 0.45),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 17,
                color: accentColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  T.t('Na czym polega podchwytliwość:'),
                  style: AppTypography.labelMedium.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Elegancka pigułka podstawy prawnej (PoRD 2026 / Rozporządzenie w sprawie
/// znaków i sygnałów drogowych) wyświetlana pod wyjaśnieniem i w karcie AI Instruktora.
class LegalBasisPill extends StatelessWidget {
  final String text;

  const LegalBasisPill({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color backgroundColor = isDark
        ? colors.primary.withValues(alpha: 0.14)
        : AppColors.lightSurfaceHover;
    final Color borderColor = isDark
        ? colors.primary.withValues(alpha: 0.32)
        : AppColors.primaryContainerLight;
    final Color textColor =
        isDark ? AppColors.onPrimaryContainerDark : AppColors.primaryHover;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      ),
    );
  }
}

