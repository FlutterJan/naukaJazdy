import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/models/ai_instructor_models.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Poziomy pasek z klikalnymi oficjalnymi tarczami znaków drogowych 1:1
/// powiązanych z bieżącym pytaniem egzaminacyjnym WORD.
///
/// Kliknięcie wybranego znaku otwiera nieprzerywający sesji podgląd
/// (BottomSheet na urządzeniach mobilnych, Dialog na laptopach >= 1024 px)
/// z pełną kartą znaku, zasadą pierwszeństwa, pułapką WORD i mandatem.
class RelatedRoadSignsStrip extends StatefulWidget {
  final List<RoadSignModel>? signs;
  final QuestionModel? question;
  final AiQuestionContext? aiContext;
  final String? questionText;
  final String explanationPl;
  final String thematicCategory;
  final List<String> answers;
  final String languageCode;
  final QuestionSignLinkerService? linkerService;
  final RoadSignRepository? repository;
  final EdgeInsetsGeometry padding;

  const RelatedRoadSignsStrip({
    super.key,
    required List<RoadSignModel> this.signs,
    this.languageCode = 'pl',
    this.linkerService,
    this.repository,
    this.padding = const EdgeInsets.only(top: 12),
  })  : question = null,
        aiContext = null,
        questionText = null,
        explanationPl = '',
        thematicCategory = '',
        answers = const <String>[];

  const RelatedRoadSignsStrip.fromQuestion({
    super.key,
    required QuestionModel this.question,
    this.languageCode = 'pl',
    this.linkerService,
    this.repository,
    this.padding = const EdgeInsets.only(top: 12),
  })  : signs = null,
        aiContext = null,
        questionText = null,
        explanationPl = '',
        thematicCategory = '',
        answers = const <String>[];

  const RelatedRoadSignsStrip.fromAiContext({
    super.key,
    required AiQuestionContext this.aiContext,
    this.linkerService,
    this.repository,
    this.padding = const EdgeInsets.only(top: 10),
  })  : signs = null,
        question = null,
        questionText = null,
        explanationPl = '',
        thematicCategory = '',
        answers = const <String>[],
        languageCode = 'pl';

  const RelatedRoadSignsStrip.fromQuestionData({
    super.key,
    required String this.questionText,
    this.explanationPl = '',
    this.thematicCategory = '',
    this.answers = const <String>[],
    this.languageCode = 'pl',
    this.linkerService,
    this.repository,
    this.padding = const EdgeInsets.only(top: 12),
  })  : signs = null,
        question = null,
        aiContext = null;

  @override
  State<RelatedRoadSignsStrip> createState() => _RelatedRoadSignsStripState();
}

class _RelatedRoadSignsStripState extends State<RelatedRoadSignsStrip> {
  List<RoadSignModel> _resolvedSigns = const <RoadSignModel>[];

  RoadSignRepository get _repo =>
      widget.repository ?? RoadSignRepository.instance;

  QuestionSignLinkerService get _linker =>
      widget.linkerService ?? QuestionSignLinkerService.instance;

  @override
  void initState() {
    super.initState();
    _resolveOrLoad();
  }

  @override
  void didUpdateWidget(covariant RelatedRoadSignsStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signs != widget.signs ||
        oldWidget.question != widget.question ||
        oldWidget.aiContext != widget.aiContext ||
        oldWidget.questionText != widget.questionText ||
        oldWidget.explanationPl != widget.explanationPl ||
        oldWidget.thematicCategory != widget.thematicCategory ||
        oldWidget.languageCode != widget.languageCode) {
      _resolveOrLoad();
    }
  }

  void _resolveOrLoad() {
    if (widget.signs != null) {
      _resolvedSigns = widget.signs!;
      return;
    }
    if (_repo.isInitialized) {
      _resolvedSigns = _computeSigns();
      return;
    }
    _resolvedSigns = const <RoadSignModel>[];
    _repo.ensureInitialized().then((_) {
      if (!mounted) return;
      setState(() {
        _resolvedSigns = _computeSigns();
      });
    }).catchError((_) {});
  }

  List<RoadSignModel> _computeSigns() {
    final QuestionModel? q = widget.question;
    if (q != null) {
      return _linker.findRelatedSignsForQuestion(
        q,
        languageCode: widget.languageCode,
      );
    }
    final AiQuestionContext? ai = widget.aiContext;
    if (ai != null) {
      return _linker.findRelatedSignsForAiContext(ai);
    }
    final String? qText = widget.questionText;
    if (qText != null) {
      return _linker.findRelatedSigns(
        questionText: qText,
        explanationPl: widget.explanationPl,
        thematicCategory: widget.thematicCategory,
        answers: widget.answers,
      );
    }
    return const <RoadSignModel>[];
  }

  String get _effectiveLanguageCode =>
      widget.aiContext?.languageCode ?? widget.languageCode;

  @override
  Widget build(BuildContext context) {
    if (_resolvedSigns.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = context.appColors;
    final AppLanguage lang = AppLanguage.fromCode(_effectiveLanguageCode);
    final int langIndex = lang.legacyIndex;

    return Padding(
      key: const Key('related_road_signs_strip'),
      padding: widget.padding,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.traffic_rounded,
                  size: 16,
                  color: colors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    T.t('Powiązane znaki drogowe', language: lang),
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  T.t('Kliknij znak', language: lang),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < _resolvedSigns.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    _RelatedSignChipCard(
                      sign: _resolvedSigns[i],
                      language: lang,
                      langIndex: langIndex,
                      onTap: () => _openSignDetail(
                        context,
                        _resolvedSigns[i],
                        lang,
                        langIndex,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSignDetail(
    BuildContext context,
    RoadSignModel sign,
    AppLanguage lang,
    int langIndex,
  ) {
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024.0;
    if (isDesktop) {
      return showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540, maxHeight: 680),
              child: _RoadSignQuickDetailContent(
                sign: sign,
                language: lang,
                langIndex: langIndex,
                isDialog: true,
              ),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return FractionallySizedBox(
          heightFactor: 0.78,
          child: _RoadSignQuickDetailContent(
            sign: sign,
            language: lang,
            langIndex: langIndex,
            isDialog: false,
          ),
        );
      },
    );
  }
}

class _RelatedSignChipCard extends StatelessWidget {
  final RoadSignModel sign;
  final AppLanguage language;
  final int langIndex;
  final VoidCallback onTap;

  const _RelatedSignChipCard({
    required this.sign,
    required this.language,
    required this.langIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final RoadSignWordInsight insight = getWordInsightForSign(sign);
    final bool hasTrap =
        sign.wordTrapNotePl.trim().isNotEmpty ||
        (insight.trapHighlight?.trim().isNotEmpty ?? false);
    final String signTitle = sign.getLocalizedName(langIndex);
    final String resolvedImageUrl =
        (sign.imageUrl != null && sign.imageUrl!.trim().isNotEmpty)
            ? sign.imageUrl!.trim()
            : RoadSignModel.defaultPngAssetPath(sign.code);

    return Semantics(
      button: true,
      label: '${sign.code} $signTitle',
      hint: T.t('Otwórz kartę znaku z przepisem i mandatem', language: language),
      child: Material(
        color: isDark ? colors.card : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: Key('related_sign_chip_${sign.code}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          hoverColor: isDark
              ? colors.primary.withValues(alpha: 0.14)
              : AppColors.lightSurfaceHover,
          focusColor: colors.primary.withValues(alpha: 0.16),
          child: Container(
            width: 184,
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: hasTrap
                    ? colors.warning.withValues(alpha: 0.60)
                    : (isDark ? colors.border : AppColors.lightBorderStrong),
                width: 1.2,
              ),
              boxShadow: isDark ? null : AppColors.lightCardShadows,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? colors.border : AppColors.lightBorder,
                    ),
                  ),
                  child: Center(
                    child: RoadSignBadge(
                      code: sign.code,
                      category: sign.category,
                      svgOrIconType: sign.svgOrIconType,
                      imageUrl: resolvedImageUrl,
                      officialAssetPath: sign.officialAssetPath,
                      size: 42,
                      showCodeLabel: false,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              sign.code,
                              style: AppTypography.labelSmall.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        signTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                      if (hasTrap) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.warningSurface,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: colors.warning.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            T.t('Pułapka WORD', language: language),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 10,
                              color: isDark
                                  ? colors.warning
                                  : const Color(0xFFB45309),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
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

class _RoadSignQuickDetailContent extends StatelessWidget {
  final RoadSignModel sign;
  final AppLanguage language;
  final int langIndex;
  final bool isDialog;

  const _RoadSignQuickDetailContent({
    required this.sign,
    required this.language,
    required this.langIndex,
    required this.isDialog,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final RoadSignWordInsight insight = getWordInsightForSign(sign);
    final String localizedName = sign.getLocalizedName(langIndex);
    final String resolvedImageUrl =
        (sign.imageUrl != null && sign.imageUrl!.trim().isNotEmpty)
            ? sign.imageUrl!.trim()
            : RoadSignModel.defaultPngAssetPath(sign.code);
    final String trapText = sign.wordTrapNotePl.trim().isNotEmpty
        ? sign.wordTrapNotePl.trim()
        : (insight.trapHighlight?.trim() ?? '');
    final String ruleText = sign.legalRule.trim().isNotEmpty
        ? sign.legalRule.trim()
        : insight.wordExamRule;
    final String penaltyText = sign.penaltyInfoPl.trim();

    return Material(
      key: Key('related_sign_detail_modal_${sign.code}'),
      color: colors.card,
      borderRadius: isDialog
          ? BorderRadius.circular(22)
          : const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: isDialog ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isDialog)
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${sign.code} • $localizedName',
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  key: const Key('related_sign_detail_close_button'),
                  tooltip: T.t('Zamknij', language: language),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: colors.textSecondary),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? colors.border
                              : AppColors.lightBorderStrong,
                        ),
                        boxShadow: isDark ? null : AppColors.lightCardShadows,
                      ),
                      child: RoadSignBadge(
                        code: sign.code,
                        category: sign.category,
                        svgOrIconType: sign.svgOrIconType,
                        imageUrl: resolvedImageUrl,
                        officialAssetPath: sign.officialAssetPath,
                        size: 132,
                        showCodeLabel: true,
                        interactiveZoomOnTap: true,
                        signName: localizedName,
                        legalRule: ruleText,
                      ),
                    ),
                  ),
                  if (langIndex != 0 && sign.namePl.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      sign.namePl,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                  if (sign.descriptionPl.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _DetailSectionBlock(
                      icon: Icons.info_outline_rounded,
                      accent: colors.primary,
                      surface: colors.surfaceElevated,
                      title: T.t('Znaczenie znaku', language: language),
                      body: sign.descriptionPl.trim(),
                    ),
                  ],
                  if (ruleText.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _DetailSectionBlock(
                      icon: Icons.gavel_rounded,
                      accent: colors.primary,
                      surface: colors.primary.withValues(alpha: 0.10),
                      title: T.t(
                        'Zasada pierwszeństwa i przepis',
                        language: language,
                      ),
                      body: ruleText,
                    ),
                  ],
                  if (trapText.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _DetailSectionBlock(
                      icon: Icons.warning_amber_rounded,
                      accent: colors.warning,
                      surface: colors.warningSurface,
                      title: T.t('Pułapka WORD', language: language),
                      body: trapText,
                    ),
                  ],
                  if (penaltyText.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _DetailSectionBlock(
                      icon: Icons.receipt_long_rounded,
                      accent: colors.error,
                      surface: colors.errorSurface,
                      title: T.t('Mandat i punkty karne', language: language),
                      body: penaltyText,
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      key: const Key('related_sign_detail_continue_button'),
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(T.t('Wróć do pytania', language: language)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSectionBlock extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final Color surface;
  final String title;
  final String body;

  const _DetailSectionBlock({
    required this.icon,
    required this.accent,
    required this.surface,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
