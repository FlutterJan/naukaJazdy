import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/broken_priority_simulator.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Pełny ekran szczegółów znaku drogowego prezentujący dużą tarczę, oficjalną
/// nazwę i kod, analizę pułapek na egzaminie WORD oraz listę powiązanych pytań
/// z [QuestionRepository].
class RoadSignDetailScreen extends StatefulWidget {
  final RoadSignModel? initialSign;
  final String? signCode;
  final String? preferredLicenseCode;

  const RoadSignDetailScreen({
    super.key,
    this.initialSign,
    this.signCode,
    this.preferredLicenseCode,
  }) : assert(initialSign != null || signCode != null);

  @override
  State<RoadSignDetailScreen> createState() => _RoadSignDetailScreenState();
}

class _RoadSignDetailScreenState extends State<RoadSignDetailScreen> {
  RoadSignModel? _sign;
  bool _isLoadingSign = false;
  bool _isLoadingQuestions = false;
  String? _signLoadError;
  List<RelatedQuestionMatch> _relatedQuestions = const <RelatedQuestionMatch>[];

  String _resolvedLicenseCode = 'B';
  String _resolvedLanguageCode = 'pl';
  int _resolvedLanguageIndex = 0;
  bool _didResolveContextSettings = false;

  @override
  void initState() {
    super.initState();
    _sign = widget.initialSign;
    _isLoadingSign = _sign == null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSettingsFromContext();
    if (!_didResolveContextSettings) {
      _didResolveContextSettings = true;
      _loadData();
    }
  }

  void _syncSettingsFromContext() {
    LicenseCategory license = LicenseCategory.fromCode(
      widget.preferredLicenseCode,
    );
    AppLanguage lang = AppLanguage.fromIndex(T.aktualnyJezyk);

    try {
      final settings =
          ProviderScope.containerOf(context, listen: false).read(appSettingsProvider);
      if (widget.preferredLicenseCode == null) {
        license = settings.licenseCategory;
      }
      lang = settings.language;
      T.syncFromLanguage(lang);
    } catch (_) {
      // Działa bezpiecznie także w izolowanych testach bez ProviderScope.
    }

    _resolvedLicenseCode = license.code;
    _resolvedLanguageCode = lang.code;
    _resolvedLanguageIndex = lang.legacyIndex;
  }

  Future<void> _loadData() async {
    RoadSignModel? resolvedSign = _sign;

    if (resolvedSign == null) {
      final String targetCode = widget.signCode ?? '';
      if (RoadSignRepository.instance.isInitialized) {
        resolvedSign = RoadSignRepository.instance.getSignByCode(targetCode);
      } else {
        try {
          await RoadSignRepository.instance.ensureInitialized();
          resolvedSign = RoadSignRepository.instance.getSignByCode(targetCode);
        } catch (error) {
          if (!mounted) return;
          setState(() {
            _isLoadingSign = false;
            _signLoadError = error.toString();
          });
          return;
        }
      }

      if (!mounted) return;
      if (resolvedSign == null) {
        setState(() {
          _isLoadingSign = false;
          _signLoadError = T.tf(
            'Nie znaleziono znaku o kodzie „{code}”.',
            {'code': targetCode},
          );
        });
        return;
      }

      setState(() {
        _sign = resolvedSign;
        _isLoadingSign = false;
      });
    }

    await _loadRelatedQuestions(resolvedSign);
  }

  Future<void> _loadRelatedQuestions(RoadSignModel sign) async {
    if (QuestionRepository.instance.isInitialized) {
      _computeMatches(sign);
      return;
    }

    setState(() {
      _isLoadingQuestions = true;
    });

    try {
      await QuestionRepository.instance.ensureInitialized();
      try {
        await ProgressRepository.instance.ensureInitialized();
      } catch (_) {}
      if (!mounted) return;
      _computeMatches(sign);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingQuestions = false;
      });
    }
  }

  void _computeMatches(RoadSignModel sign) {
    final matches = findRelatedExamQuestions(
      QuestionRepository.instance.allQuestions,
      signCode: sign.code,
      preferredLicenseCode: _resolvedLicenseCode,
    );
    setState(() {
      _relatedQuestions = matches;
      _isLoadingQuestions = false;
    });
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/knowledge');
    }
  }

  void _openContrastSign(RoadSignModel contrastSign) {
    HapticService.selectionClick();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/knowledge/sign/${Uri.encodeComponent(contrastSign.code)}',
        extra: contrastSign,
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoadSignDetailScreen(
            initialSign: contrastSign,
            preferredLicenseCode: _resolvedLicenseCode,
          ),
        ),
      );
    }
  }

  void _practiceAllRelatedQuestions() {
    if (_relatedQuestions.isEmpty) return;
    HapticService.mediumImpact();

    final List<int> ids = _relatedQuestions
        .map((m) => m.question.id)
        .toList(growable: false);
    final int licenseIndex =
        LicenseCategory.fromCode(_resolvedLicenseCode).legacyIndex;

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/learn/category/0?q=0',
        extra: QuestionRouteArgs(
          kategoriaPrawaJazdy: licenseIndex,
          index: const <int>[],
          questionIds: ids,
          currentPos: 0,
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: licenseIndex,
            index: const <int>[],
            questionIds: ids,
            akutlanyIndexPyt: 0,
            indexKategorii: 0,
          ),
        ),
      );
    }
  }

  Future<void> _openQuestionPreview(QuestionModel question) async {
    HapticService.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionPreviewScreen(
          question: question,
          licenseCode: _resolvedLicenseCode,
          languageCode: _resolvedLanguageCode,
        ),
      ),
    );
  }

  void _openKeywordSearch(RoadSignModel sign) {
    HapticService.lightImpact();
    final String query = sign.namePl.split('(').first.trim();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionSearchScreen(initialQuery: query),
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionSearchScreen(initialQuery: query),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    if (_isLoadingSign) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: _buildAppBar(
          colors,
          title: widget.signCode ?? T.t('Szczegóły znaku'),
        ),
        body: Center(
          child: CircularProgressIndicator(color: colors.primary),
        ),
      );
    }

    final sign = _sign;
    if (sign == null || _signLoadError != null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: _buildAppBar(
          colors,
          title: widget.signCode ?? T.t('Znak drogowy'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.signpost_outlined,
                  size: 48,
                  color: colors.textSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  _signLoadError ?? T.t('Nie udało się wczytać znaku.'),
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final categoryMeta = getCategoryMeta(sign.category);
    final insight = getWordInsightForSign(sign);
    final String localizedName = sign.getLocalizedName(_resolvedLanguageIndex);

    final List<RoadSignModel> contrastSigns = <RoadSignModel>[];
    if (RoadSignRepository.instance.isInitialized) {
      for (final code in insight.contrastSignCodes) {
        final found = RoadSignRepository.instance.getSignByCode(code);
        if (found != null && found.code != sign.code) {
          contrastSigns.add(found);
        }
      }
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: _buildAppBar(
        colors,
        title: '${sign.code} • ${T.t(categoryMeta.titlePl)}',
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  uiWidth * 0.042,
                  10,
                  uiWidth * 0.042,
                  12,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SignHeroCard(
                        sign: sign,
                        localizedName: localizedName,
                        languageIndex: _resolvedLanguageIndex,
                        categoryMeta: categoryMeta,
                      ),
                      const SizedBox(height: 14),
                      _WordInsightCard(
                        insight: insight,
                        contrastSigns: contrastSigns,
                        languageIndex: _resolvedLanguageIndex,
                        onSelectContrastSign: _openContrastSign,
                      ),
                      if (supportsBrokenPrioritySimulator(sign.code)) ...[
                        const SizedBox(height: 14),
                        BrokenPriorityIntersectionSimulator(
                          signCode: sign.code,
                        ),
                      ],
                      const SizedBox(height: 18),
                      _RelatedQuestionsHeader(
                        count: _relatedQuestions.length,
                        isLoading: _isLoadingQuestions,
                        onPracticeTap: _relatedQuestions.isNotEmpty
                            ? _practiceAllRelatedQuestions
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              if (_isLoadingQuestions)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_relatedQuestions.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    uiWidth * 0.042,
                    4,
                    uiWidth * 0.042,
                    32,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Icon(
                            Icons.manage_search_rounded,
                            size: 36,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            T.tf(
                              'Brak pytań w bazie wymieniających wprost kod {code}.',
                              {'code': sign.code},
                            ),
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            T.t(
                              'Znak może występować w pytaniach na zdjęciach lub filmach pod swoją nazwą opisową.',
                            ),
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => _openKeywordSearch(sign),
                            icon: const Icon(Icons.search_rounded, size: 18),
                            label: Text(T.t('Szukaj po nazwie w bazie pytań')),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    uiWidth * 0.042,
                    4,
                    uiWidth * 0.042,
                    32,
                  ),
                  sliver: SliverList.separated(
                    itemCount: _relatedQuestions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final match = _relatedQuestions[index];
                      return _RelatedQuestionCard(
                        key: Key('sign_related_question_${match.question.id}'),
                        match: match,
                        languageCode: _resolvedLanguageCode,
                        preferredLicenseCode: _resolvedLicenseCode,
                        onTap: () => _openQuestionPreview(match.question),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar(AppColorExtension colors, {required String title}) {
    return AppBar(
      backgroundColor: colors.background,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leadingWidth: 60,
      leading: AppBackButton(onPressed: _handleBack),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.titleMedium.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SignHeroCard extends StatelessWidget {
  final RoadSignModel sign;
  final String localizedName;
  final int languageIndex;
  final RoadSignCategoryMeta categoryMeta;

  const _SignHeroCard({
    required this.sign,
    required this.localizedName,
    required this.languageIndex,
    required this.categoryMeta,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        children: [
          // Jasna platforma ekspozycyjna chroni oficjalne barwy tarcz znaków w trybie ciemnym.
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: colors.border.withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: RoadSignBadge(
              code: sign.code,
              category: sign.category,
              svgOrIconType: sign.svgOrIconType,
              imageUrl: sign.imageUrl,
              officialAssetPath: sign.officialAssetPath,
              size: 152,
              showCodeLabel: false,
              interactiveZoomOnTap: true,
              signName: sign.getLocalizedName(languageIndex),
              legalRule: sign.legalRule.isNotEmpty
                  ? sign.legalRule
                  : sign.descriptionPl,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              Container(
                key: const Key('sign_detail_code_pill'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2937),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  sign.code,
                  style: AppTypography.labelLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: categoryMeta.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: categoryMeta.accentColor.withValues(alpha: 0.30),
                  ),
                ),
                child: Text(
                  T.t(categoryMeta.titlePl),
                  style: AppTypography.labelMedium.copyWith(
                    color: categoryMeta.accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            localizedName,
            textAlign: TextAlign.center,
            style: AppTypography.headlineSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (languageIndex != 0 && localizedName != sign.namePl) ...[
            const SizedBox(height: 4),
            Text(
              sign.namePl,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (sign.descriptionPl.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              sign.descriptionPl,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
                height: 1.48,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WordInsightCard extends StatelessWidget {
  final RoadSignWordInsight insight;
  final List<RoadSignModel> contrastSigns;
  final int languageIndex;
  final ValueChanged<RoadSignModel> onSelectContrastSign;

  const _WordInsightCard({
    required this.insight,
    required this.contrastSigns,
    required this.languageIndex,
    required this.onSelectContrastSign,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardBg =
        isDark ? const Color(0xFF281F10) : const Color(0xFFFFFBEB);
    final Color cardBorder =
        isDark ? const Color(0xFF6B4C13) : const Color(0xFFFCD34D);
    final Color titleColor =
        isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
    final Color bodyColor =
        isDark ? const Color(0xFFFEF3C7) : const Color(0xFF451A03);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.school_rounded,
                  size: 20,
                  color: titleColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  T.t('Co dokładnie oznacza na egzaminie WORD?'),
                  style: AppTypography.titleSmall.copyWith(
                    color: titleColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            insight.wordExamRule,
            style: AppTypography.bodyMedium.copyWith(
              color: bodyColor,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
          if (insight.trapHighlight != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.28)
                    : Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.error.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: colors.error,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        T.t('Pułapka egzaminacyjna WORD'),
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    T.t(insight.trapHighlight!),
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (contrastSigns.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              T.t('Porównaj i nie pomyl na egzaminie:'),
              style: AppTypography.labelMedium.copyWith(
                color: titleColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final other in contrastSigns)
                  Material(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      key: Key('sign_contrast_${other.code}'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onSelectContrastSign(other),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: RoadSignBadge(
                                code: other.code,
                                category: other.category,
                                svgOrIconType: other.svgOrIconType,
                                imageUrl: other.imageUrl,
                                officialAssetPath: other.officialAssetPath,
                                size: 28,
                                showCodeLabel: false,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  other.code,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 165),
                                  child: Text(
                                    other.getLocalizedName(languageIndex),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: colors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RelatedQuestionsHeader extends StatelessWidget {
  final int count;
  final bool isLoading;
  final VoidCallback? onPracticeTap;

  const _RelatedQuestionsHeader({
    required this.count,
    required this.isLoading,
    required this.onPracticeTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            isLoading
                ? T.t('Powiązane pytania egzaminacyjne (...)')
                : T.tf(
                    'Powiązane pytania egzaminacyjne ({count})',
                    {'count': count},
                  ),
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (onPracticeTap != null)
          FilledButton.tonalIcon(
            key: const Key('sign_practice_related_button'),
            onPressed: onPracticeTap,
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: Text(T.tf('Przećwicz ({count})', {'count': count})),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              textStyle: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _RelatedQuestionCard extends StatelessWidget {
  final RelatedQuestionMatch match;
  final String languageCode;
  final String preferredLicenseCode;
  final VoidCallback onTap;

  const _RelatedQuestionCard({
    super.key,
    required this.match,
    required this.languageCode,
    required this.preferredLicenseCode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final q = match.question;
    final ({Color fg, Color bg}) ptsColors = switch (q.points) {
      >= 3 => (fg: colors.error, bg: colors.errorSurface),
      2 => (fg: colors.warning, bg: colors.warningSurface),
      _ => (fg: colors.primary, bg: colors.primary.withValues(alpha: 0.12)),
    };

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _DetailPill(
                      label: '#${q.id}',
                      fg: colors.textSecondary,
                      bg: colors.surfaceElevated,
                      borderColor: colors.border,
                    ),
                    _DetailPill(
                      label: T.tf('{points} pkt', {'points': q.points}),
                      fg: ptsColors.fg,
                      bg: ptsColors.bg,
                    ),
                    _DetailPill(
                      label: match.matchLocationLabel,
                      fg: colors.primary,
                      bg: colors.primary.withValues(alpha: 0.10),
                    ),
                    if (!match.matchesPreferredLicense &&
                        q.licenseCategories.isNotEmpty)
                      _DetailPill(
                        label: T.tf('Kat. {code}', {
                          'code': q.licenseCategories.take(3).join('/'),
                        }),
                        fg: colors.textSecondary,
                        bg: colors.surfaceElevated,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  q.getQuestion(languageCode),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                if (q.explanationPl.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    q.explanationPl,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  final Color? borderColor;

  const _DetailPill({
    required this.label,
    required this.fg,
    required this.bg,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
