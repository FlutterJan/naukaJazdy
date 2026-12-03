import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_ai_mistake_clinic_screen.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wsteczny alias zachowujący pełną kompatybilność z istniejącym routingiem i testami.
typedef ZapisanePyt = ReviewCenterScreen;

/// Kompletne Centrum Powtórek zastępujące dawny ekran `ZapisanePyt`:
/// 1. Do powtórki na dziś (Smart SM-2)
/// 2. Moje Błędy (Ostatnio pomylone, od najczęściej mylonych)
/// 3. Zapisane serduszkiem (Ulubione z miniaturką, `#ID` i wyszukiwarką)
/// 4. Zapisane podpowiedzi i zasady (interaktywne fiszki Flashcards)
class ReviewCenterScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const ReviewCenterScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  ConsumerState<ReviewCenterScreen> createState() => _ReviewCenterScreenState();
}

class _ReviewCenterScreenState extends ConsumerState<ReviewCenterScreen> {
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  Object? _loadError;
  String _searchQuery = '';
  bool _revealAllFlashcards = false;

  @override
  void initState() {
    super.initState();
    if (QuestionRepository.instance.isInitialized &&
        ProgressRepository.instance.isInitialized) {
      _isLoading = false;
    } else {
      _initializeRepositories();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeRepositories() async {
    try {
      await Future.wait([
        QuestionRepository.instance.ensureInitialized(),
        ProgressRepository.instance.ensureInitialized(),
      ]);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error;
      });
    }
  }

  String _langCode(AppLanguage language) => language.code;

  void _handleBackPressed() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/dashboard');
    }
  }

  List<({QuestionModel question, QuestionProgress progress})>
      _buildMistakeItems(String licenseCode) {
    final questionRepo = QuestionRepository.instance;
    final progressMap =
        ProgressRepository.instance.getProgressMapForLicense(licenseCode);

    final List<({QuestionModel question, QuestionProgress progress})> items = [];
    for (final entry in progressMap.entries) {
      final p = entry.value;
      if (p.mistakeCount <= 0 && p.status != QuestionStatus.wrong) continue;
      final q = questionRepo.getQuestionById(entry.key);
      if (q == null) continue;
      items.add((question: q, progress: p));
    }

    items.sort((a, b) {
      final int mistakesA =
          a.progress.mistakeCount > 0 ? a.progress.mistakeCount : 1;
      final int mistakesB =
          b.progress.mistakeCount > 0 ? b.progress.mistakeCount : 1;
      final int mistakeCompare = mistakesB.compareTo(mistakesA);
      if (mistakeCompare != 0) return mistakeCompare;

      final int activeWrongA = a.progress.status == QuestionStatus.wrong ? 0 : 1;
      final int activeWrongB = b.progress.status == QuestionStatus.wrong ? 0 : 1;
      final int activeCompare = activeWrongA.compareTo(activeWrongB);
      if (activeCompare != 0) return activeCompare;

      final DateTime timeA =
          a.progress.lastAnsweredAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final DateTime timeB =
          b.progress.lastAnsweredAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final int dateCompare = timeB.compareTo(timeA);
      if (dateCompare != 0) return dateCompare;

      return a.question.id.compareTo(b.question.id);
    });

    return items;
  }

  List<QuestionModel> _buildFavoriteQuestions(String licenseCode) {
    final questionRepo = QuestionRepository.instance;
    final favIds =
        ProgressRepository.instance.getFavoriteQuestionIds(licenseCode: licenseCode);
    return <QuestionModel>[
      for (final id in favIds)
        if (questionRepo.getQuestionById(id) != null)
          questionRepo.getQuestionById(id)!,
    ];
  }

  List<QuestionModel> _filterFavorites(
    List<QuestionModel> source,
    String langCode,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return source;
    final cleanIdQuery = query.replaceAll('#', '');

    return source.where((q) {
      if (q.id.toString().contains(cleanIdQuery)) return true;
      if (q.getQuestion(langCode).toLowerCase().contains(query)) return true;
      if (q.explanationPl.toLowerCase().contains(query)) return true;
      return false;
    }).toList(growable: false);
  }

  QuestionModel? _findQuestionForHint(String hint) {
    final trimmed = hint.trim();
    if (trimmed.isEmpty) return null;
    for (final q in QuestionRepository.instance.allQuestions) {
      if (q.explanationPl.trim() == trimmed) {
        return q;
      }
    }
    return null;
  }

  void _openMistakeClinic() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/osk/mistake-clinic');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const OskAiMistakeClinicScreen(),
        ),
      );
    }
  }

  Future<void> _openTrainingSession({
    required String title,
    required List<QuestionModel> questions,
    required int initialIndex,
    required String licenseCode,
  }) async {
    if (questions.isEmpty) return;
    HapticService.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewQuestionSessionScreen(
          sessionTitle: title,
          questions: questions,
          initialIndex: initialIndex,
          licenseCode: licenseCode,
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _toggleFavorite(QuestionModel question, String licenseCode) async {
    final progressRepo = ProgressRepository.instance;
    final bool nextFav =
        !progressRepo.isQuestionFavorite(question.id, licenseCode: licenseCode);
    if (nextFav) {
      HapticService.mediumImpact();
    } else {
      HapticService.lightImpact();
    }

    await progressRepo.setFavorite(
      licenseCode: licenseCode,
      questionId: question.id,
      isFavorite: nextFav,
      explanationHint: question.explanationPl,
    );
    ref.read(progressRevisionProvider.notifier).bump();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _removeHint(String hint) async {
    HapticService.lightImpact();
    await ProgressRepository.instance.removeSavedHint(hint);
    ref.read(progressRevisionProvider.notifier).bump();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _ReviewBackButton(onPressed: _handleBackPressed),
        ),
        body: Center(
          child: CircularProgressIndicator(color: colors.primary),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _ReviewBackButton(onPressed: _handleBackPressed),
        ),
        body: Center(
          child: Text(
            '${T.t("Błąd ładowania pytania")}: $_loadError',
            style: AppTypography.bodyLarge.copyWith(color: colors.textSecondary),
          ),
        ),
      );
    }

    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);
    ref.watch(progressRevisionProvider);

    final String licenseCode = settings.licenseCategory.code;
    final String langCode = _langCode(settings.language);

    final List<QuestionModel> dueQuestions =
        ref.watch(dueForReviewQuestionsProvider);
    final SpacedRepetitionSummary sm2Summary =
        ref.watch(spacedRepetitionSummaryProvider);
    final mistakeItems = _buildMistakeItems(licenseCode);
    final favoriteQuestions = _buildFavoriteQuestions(licenseCode);
    final filteredFavorites = _filterFavorites(favoriteQuestions, langCode);
    final savedHints = ProgressRepository.instance.getSavedHints();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
          leadingWidth: 60,
          leading: _ReviewBackButton(onPressed: _handleBackPressed),
          centerTitle: false,
          titleSpacing: 4,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                T.t('Centrum Powtórek'),
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                T.tf('Kat. {code} • {count} do powtórki dziś', {
                  'code': licenseCode,
                  'count': dueQuestions.length,
                }),
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        body: NestedScrollView(
          headerSliverBuilder: (BuildContext innerContext, bool _) {
            return <Widget>[
              SliverToBoxAdapter(
                child: _CenteredMaxWidth(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    child: _ReviewCenterTopSummary(
                      dueCount: dueQuestions.length,
                      mistakesCount: mistakeItems.length,
                      masteredCount: sm2Summary.masteredCount,
                      hardMistakeCount: sm2Summary.hardMistakeCount,
                      onStartSm2: dueQuestions.isEmpty
                          ? null
                          : () => _openTrainingSession(
                                title: T.t('Smart SM-2 na dziś'),
                                questions: dueQuestions,
                                initialIndex: 0,
                                licenseCode: licenseCode,
                              ),
                      onOpenMistakeClinic: _openMistakeClinic,
                    ),
                  ),
                ),
              ),
              SliverOverlapAbsorber(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                  innerContext,
                ),
                sliver: SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyReviewTabBarDelegate(
                    backgroundColor: colors.background,
                    borderColor: colors.border,
                    tabBar: Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : AppColors.lightSurfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: TabBar(
                        isScrollable: true,
                        tabAlignment: TabAlignment.center,
                        dividerColor: Colors.transparent,
                        indicatorSize: TabBarIndicatorSize.tab,
                        splashBorderRadius: BorderRadius.circular(10),
                        indicator: BoxDecoration(
                          color: isDark ? AppColors.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? colors.primary.withValues(alpha: 0.45)
                                : AppColors.lightBorder,
                          ),
                          boxShadow: isDark ? null : AppColors.lightCardShadows,
                        ),
                        labelPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                        ),
                        labelColor: colors.primary,
                        unselectedLabelColor: colors.textSecondary,
                        labelStyle: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        unselectedLabelStyle: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        tabs: [
                          Tab(
                            key: const Key('review_tab_sm2'),
                            height: 38,
                            child: _ReviewTabChip(
                              icon: Icons.auto_awesome_rounded,
                              label: T.t('Smart SM-2'),
                              count: dueQuestions.length,
                            ),
                          ),
                          Tab(
                            key: const Key('review_tab_mistakes'),
                            height: 38,
                            child: _ReviewTabChip(
                              icon: Icons.error_outline_rounded,
                              label: T.t('Moje Błędy'),
                              count: mistakeItems.length,
                            ),
                          ),
                          Tab(
                            key: const Key('review_tab_favorites'),
                            height: 38,
                            child: _ReviewTabChip(
                              icon: Icons.favorite_rounded,
                              label: T.t('Zapisane'),
                              count: favoriteQuestions.length,
                            ),
                          ),
                          Tab(
                            key: const Key('review_tab_hints'),
                            height: 38,
                            child: _ReviewTabChip(
                              icon: Icons.style_rounded,
                              label: T.t('Wskazówki'),
                              count: savedHints.length,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
            children: [
              _buildSm2Tab(
                colors: colors,
                dueQuestions: dueQuestions,
                summary: sm2Summary,
                licenseCode: licenseCode,
                langCode: langCode,
              ),
              _buildMistakesTab(
                colors: colors,
                mistakeItems: mistakeItems,
                licenseCode: licenseCode,
                langCode: langCode,
              ),
              _buildFavoritesTab(
                colors: colors,
                allFavorites: favoriteQuestions,
                filteredFavorites: filteredFavorites,
                licenseCode: licenseCode,
                langCode: langCode,
              ),
              _buildHintsFlashcardsTab(
                colors: colors,
                savedHints: savedHints,
                langCode: langCode,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSm2Tab({
    required AppColorExtension colors,
    required List<QuestionModel> dueQuestions,
    required SpacedRepetitionSummary summary,
    required String licenseCode,
    required String langCode,
  }) {
    final progressRepo = ProgressRepository.instance;

    return _CenteredReviewListView(
      header: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        backgroundColor: colors.card,
        borderColor: colors.border,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                color: colors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    T.t('Do powtórki na dziś (Smart SM-2)'),
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    T.tf(
                      'Harmonogram SM-2 • Trudne: {hard} • Opanowane: {mastered}',
                      {
                        'hard': summary.hardMistakeCount,
                        'mastered': summary.masteredCount,
                      },
                    ),
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      emptyState: _ReviewEmptyStateCard(
        icon: CupertinoIcons.checkmark_seal_fill,
        iconColor: colors.success,
        title: T.t('Plan SM-2 na dziś wykonany!'),
        subtitle: T.tf(
          'Nie masz żadnych zaległych powtórek dla kategorii {code}. Kolejne pytania wrócą automatycznie zgodnie z harmonogramem SM-2.',
          {'code': licenseCode},
        ),
      ),
      itemCount: dueQuestions.length,
      itemBuilder: (context, i) {
        final q = dueQuestions[i];
        final progress = progressRepo.getQuestionProgress(licenseCode, q.id);
        final ({String text, Color fg, Color bg}) badge =
            switch (progress.masteryLevel) {
          MasteryLevel.hardMistake => (
              text: progress.mistakeCount > 1
                  ? T.tf(
                      'Trudny błąd • {count}x',
                      {'count': progress.mistakeCount},
                    )
                  : T.t('Trudny błąd'),
              fg: colors.error,
              bg: colors.errorSurface,
            ),
          MasteryLevel.mastered => (
              text: T.t('Utrwalenie SM-2'),
              fg: colors.success,
              bg: colors.successSurface,
            ),
          _ => (
              text: T.tf(
                'Powtórka ({reps}/3)',
                {'reps': progress.repetitions},
              ),
              fg: colors.primary,
              bg: colors.primary.withValues(alpha: 0.12),
            ),
        };

        return _ReviewQuestionListCard(
          key: Key('sm2_question_card_${q.id}'),
          question: q,
          langCode: langCode,
          statusLabel: badge.text,
          statusFg: badge.fg,
          statusBg: badge.bg,
          onTap: () => _openTrainingSession(
            title: T.t('Smart SM-2 na dziś'),
            questions: dueQuestions,
            initialIndex: i,
            licenseCode: licenseCode,
          ),
        );
      },
    );
  }

  Widget _buildMistakesTab({
    required AppColorExtension colors,
    required List<({QuestionModel question, QuestionProgress progress})>
        mistakeItems,
    required String licenseCode,
    required String langCode,
  }) {
    final questionsList =
        mistakeItems.map((e) => e.question).toList(growable: false);

    return _CenteredReviewListView(
      header: AppCard(
        padding: const EdgeInsets.all(16),
        backgroundColor: colors.card,
        borderColor: colors.error.withValues(alpha: 0.25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: colors.errorSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.error_outline_rounded,
                    color: colors.error,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.t('Moje Błędy (Ostatnio pomylone)'),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        T.t(
                          'Pytania z błędami w nauce lub egzaminach, od najczęściej mylonych',
                        ),
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const Key('review_start_mistakes_button'),
              onPressed: questionsList.isEmpty
                  ? null
                  : () => _openTrainingSession(
                        title: T.t('Moje Błędy'),
                        questions: questionsList,
                        initialIndex: 0,
                        licenseCode: licenseCode,
                      ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                backgroundColor: colors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.replay_rounded),
              label: Text(
                questionsList.isEmpty
                    ? T.t('Brak błędnych pytań')
                    : T.tf(
                        'Trenuj moje błędy ({count})',
                        {'count': questionsList.length},
                      ),
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('review_open_mistake_clinic_button'),
              onPressed: _openMistakeClinic,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? colors.surfaceElevated
                    : AppColors.lightSurfaceHover,
                foregroundColor: colors.primary,
                side: BorderSide(color: colors.primary.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.medical_services_rounded),
              label: Text(
                T.t('Klinika Błędów AI (Terapia Naprawcza 3 min)'),
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
      emptyState: _ReviewEmptyStateCard(
        icon: CupertinoIcons.hand_thumbsup_fill,
        iconColor: colors.success,
        title: T.t('Zero błędów na koncie!'),
        subtitle: T.t(
          'Gdy pomylisz pytanie w nauce działami lub na próbnym egzaminie, automatycznie trafi ono tutaj, posortowane według liczby pomyłek.',
        ),
      ),
      itemCount: mistakeItems.length,
      itemBuilder: (context, i) {
        final item = mistakeItems[i];
        final int count = math.max(1, item.progress.mistakeCount);
        return _ReviewQuestionListCard(
          key: Key('mistake_question_card_${item.question.id}'),
          question: item.question,
          langCode: langCode,
          statusLabel: T.tf('Pomyłek: {count}', {'count': count}),
          statusFg: colors.error,
          statusBg: colors.errorSurface,
          onTap: () => _openTrainingSession(
            title: T.t('Moje Błędy'),
            questions: questionsList,
            initialIndex: i,
            licenseCode: licenseCode,
          ),
        );
      },
    );
  }

  Widget _buildFavoritesTab({
    required AppColorExtension colors,
    required List<QuestionModel> allFavorites,
    required List<QuestionModel> filteredFavorites,
    required String licenseCode,
    required String langCode,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return _CenteredReviewListView(
      header: AppCard(
        padding: const EdgeInsets.all(12),
        backgroundColor: colors.card,
        borderColor: colors.border,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: colors.errorSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.favorite_rounded,
                    color: colors.error,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    T.t('Zapisane serduszkiem (Ulubione)'),
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('review_favorites_search'),
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                isDense: true,
                hintText: T.t('Szukaj po treści lub numerze #891...'),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: T.t('Wyczyść wyszukiwanie'),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: Icon(
                          Icons.close_rounded,
                          color: colors.textSecondary,
                        ),
                      )
                    : null,
                filled: true,
                fillColor: isDark
                    ? colors.surfaceElevated
                    : AppColors.lightSurfaceElevated,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.primary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              key: const Key('review_start_favorites_button'),
              onPressed: filteredFavorites.isEmpty
                  ? null
                  : () => _openTrainingSession(
                        title: T.t('Sesja z ulubionych'),
                        questions: filteredFavorites,
                        initialIndex: 0,
                        licenseCode: licenseCode,
                      ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
                backgroundColor: colors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: Text(
                filteredFavorites.isEmpty
                    ? T.t('Brak ulubionych pytań')
                    : T.tf(
                        'Rozpocznij sesję z ulubionych ({count})',
                        {'count': filteredFavorites.length},
                      ),
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
      emptyState: allFavorites.isEmpty
          ? _ReviewEmptyStateCard(
              icon: Icons.favorite_border_rounded,
              iconColor: colors.error,
              title: T.t('Nie masz jeszcze ulubionych pytań'),
              subtitle: T.t(
                'Dotknij ikony serca podczas rozwiązywania dowolnego pytania, aby zapisać je do szybkiej powtórki tutaj.',
              ),
            )
          : _ReviewEmptyStateCard(
              icon: Icons.search_off_rounded,
              iconColor: colors.textSecondary,
              title: T.t('Brak wyników wyszukiwania'),
              subtitle: T.t('Spróbuj wpisać inny fragment pytania lub numer ID.'),
            ),
      itemCount: filteredFavorites.length,
      itemBuilder: (context, i) {
        final q = filteredFavorites[i];
        return _ReviewQuestionListCard(
          key: Key('favorite_question_card_${q.id}'),
          question: q,
          langCode: langCode,
          trailingAction: IconButton(
            key: Key('review_favorite_toggle_${q.id}'),
            tooltip: T.t('Usuń z ulubionych'),
            onPressed: () => _toggleFavorite(q, licenseCode),
            icon: Icon(
              Icons.favorite_rounded,
              color: colors.error,
            ),
          ),
          onTap: () => _openTrainingSession(
            title: T.t('Sesja z ulubionych'),
            questions: filteredFavorites,
            initialIndex: i,
            licenseCode: licenseCode,
          ),
        );
      },
    );
  }

  Widget _buildHintsFlashcardsTab({
    required AppColorExtension colors,
    required List<String> savedHints,
    required String langCode,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color amberFg = isDark ? colors.warning : const Color(0xFFB45309);
    return _CenteredReviewListView(
      itemSpacing: 12,
      header: AppCard(
        padding: const EdgeInsets.all(16),
        backgroundColor: colors.card,
        borderColor: colors.warning.withValues(alpha: 0.35),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: colors.warningSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                CupertinoIcons.lightbulb_fill,
                color: amberFg,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    T.t('Zapisane podpowiedzi i zasady'),
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    T.t(
                      'Szybkie fiszki (Wskazówki) do powtórki przed wejściem do sali WORD',
                    ),
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (savedHints.isNotEmpty)
              TextButton(
                key: const Key('flashcards_toggle_all_button'),
                onPressed: () {
                  HapticService.selectionClick();
                  setState(() {
                    _revealAllFlashcards = !_revealAllFlashcards;
                  });
                },
                child: Text(
                  _revealAllFlashcards ? T.t('Zakryj') : T.t('Odkryj'),
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
      emptyState: _ReviewEmptyStateCard(
        icon: CupertinoIcons.lightbulb,
        iconColor: amberFg,
        title: T.t('Brak zapisanych fiszek z zasadami'),
        subtitle: T.t(
          'Gdy zapiszesz pytanie serduszkiem, jego pigułka wiedzy automatycznie pojawi się tutaj jako szybka fiszka powtórkowa.',
        ),
      ),
      itemCount: savedHints.length,
      itemBuilder: (context, i) => _KnowledgeFlashcard(
        key: ValueKey('flashcard_${savedHints[i].hashCode}_$_revealAllFlashcards'),
        index: i,
        hintPl: savedHints[i],
        linkedQuestion: _findQuestionForHint(savedHints[i]),
        languageCode: langCode,
        initiallyRevealed: _revealAllFlashcards,
        onRemove: () => _removeHint(savedHints[i]),
      ),
    );
  }
}

class _CenteredMaxWidth extends StatelessWidget {
  final Widget child;

  const _CenteredMaxWidth({required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680.0),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

class _ReviewCenterTopSummary extends StatefulWidget {
  final int dueCount;
  final int mistakesCount;
  final int masteredCount;
  final int hardMistakeCount;
  final VoidCallback? onStartSm2;
  final VoidCallback onOpenMistakeClinic;

  const _ReviewCenterTopSummary({
    required this.dueCount,
    required this.mistakesCount,
    required this.masteredCount,
    required this.hardMistakeCount,
    required this.onStartSm2,
    required this.onOpenMistakeClinic,
  });

  @override
  State<_ReviewCenterTopSummary> createState() =>
      _ReviewCenterTopSummaryState();
}

class _ReviewCenterTopSummaryState extends State<_ReviewCenterTopSummary> {
  bool _clinicHovered = false;
  bool _clinicFocused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool hasMistakes = widget.mistakesCount > 0;
    final Color clinicAccent = hasMistakes ? colors.error : colors.primary;
    final Color clinicBg = hasMistakes
        ? (isDark
            ? AppColors.errorSurfaceDark
            : (_clinicHovered
                ? AppColors.errorContainerLight
                : AppColors.errorSurfaceLight))
        : (isDark
            ? AppColors.primaryContainerDark.withValues(alpha: 0.45)
            : (_clinicHovered
                ? AppColors.primaryContainerLight
                : AppColors.lightSurfaceHover));
    final Color clinicBorder = _clinicFocused
        ? clinicAccent
        : clinicAccent.withValues(alpha: _clinicHovered ? 0.55 : 0.28);

    return AppCard(
      padding: const EdgeInsets.all(12),
      backgroundColor: colors.card,
      borderColor: isDark ? colors.border : AppColors.lightBorder,
      borderRadius: 18,
      boxShadow: isDark ? null : AppColors.lightHeroShadows,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    T.t('Twój plan na dziś'),
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _StatBadgeChip(
                    label: T.tf('Dziś: {count}', {'count': widget.dueCount}),
                    color: colors.primary,
                    background: colors.primary.withValues(alpha: 0.12),
                  ),
                  _StatBadgeChip(
                    label: T.tf(
                      'Błędy: {count}',
                      {'count': widget.mistakesCount},
                    ),
                    color: hasMistakes ? colors.error : colors.success,
                    background: hasMistakes
                        ? colors.errorSurface
                        : colors.successSurface,
                  ),
                  _StatBadgeChip(
                    label: T.tf(
                      'Opanowane: {count}',
                      {'count': widget.masteredCount},
                    ),
                    color: colors.success,
                    background: colors.successSurface,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const Key('review_start_sm2_button'),
            onPressed: widget.onStartSm2,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              backgroundColor: colors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: colors.surfaceElevated,
              disabledForegroundColor: colors.textSecondary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: Icon(
              widget.dueCount > 0
                  ? Icons.play_arrow_rounded
                  : Icons.check_circle_outline_rounded,
            ),
            label: Text(
              widget.dueCount == 0
                  ? T.t('Wszystko powtórzone na dziś (0 pytań)')
                  : T.tf(
                      'Rozpocznij inteligentną powtórkę na dziś ({count} pytań)',
                      {'count': widget.dueCount},
                    ),
              textAlign: TextAlign.center,
              style: AppTypography.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            label: T.t('Klinika Błędów AI — Terapia Naprawcza 3 min'),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _clinicHovered = true),
              onExit: (_) => setState(() => _clinicHovered = false),
              child: Material(
                color: clinicBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: clinicBorder,
                    width: _clinicFocused ? 1.5 : 1.0,
                  ),
                ),
                child: InkWell(
                  key: const Key('review_center_open_mistake_clinic_btn'),
                  onTap: widget.onOpenMistakeClinic,
                  onFocusChange: (bool value) =>
                      setState(() => _clinicFocused = value),
                  borderRadius: BorderRadius.circular(12),
                  hoverColor: Colors.transparent,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.medical_services_rounded,
                            size: 18,
                            color: clinicAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              hasMistakes
                                  ? T.tf(
                                      'Klinika Błędów AI (Terapia 3 min • {count} błędów)',
                                      {'count': widget.mistakesCount},
                                    )
                                  : T.t(
                                      'Klinika Błędów AI (Terapia Naprawcza 3 min)',
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelMedium.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: clinicAccent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StickyReviewTabBarDelegate extends SliverPersistentHeaderDelegate {
  final Color backgroundColor;
  final Color borderColor;
  final Widget tabBar;

  const _StickyReviewTabBarDelegate({
    required this.backgroundColor,
    required this.borderColor,
    required this.tabBar,
  });

  @override
  double get minExtent => 60.0;

  @override
  double get maxExtent => 60.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent ? borderColor : Colors.transparent,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 648.0),
        child: tabBar,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyReviewTabBarDelegate oldDelegate) {
    return backgroundColor != oldDelegate.backgroundColor ||
        borderColor != oldDelegate.borderColor ||
        tabBar != oldDelegate.tabBar;
  }
}

class _ReviewTabChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;

  const _ReviewTabChip({
    required this.icon,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 6),
        Text(label),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: AppTypography.labelSmall.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _CenteredReviewListView extends StatelessWidget {
  final Widget header;
  final Widget emptyState;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double itemSpacing;

  const _CenteredReviewListView({
    required this.header,
    required this.emptyState,
    required this.itemCount,
    required this.itemBuilder,
    this.itemSpacing = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (BuildContext innerContext) {
        final double rawWidth = MediaQuery.of(innerContext).size.width;
        final double horizontalPadding =
            math.max(16.0, (rawWidth - 680.0) / 2 + 16.0);
        final int totalCount = itemCount == 0 ? 2 : 1 + itemCount;

        return CustomScrollView(
          slivers: <Widget>[
            SliverOverlapInjector(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                innerContext,
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                10,
                horizontalPadding,
                32,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: header,
                      );
                    }
                    if (itemCount == 0) {
                      return emptyState;
                    }
                    final int itemIndex = index - 1;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: itemIndex < itemCount - 1 ? itemSpacing : 0,
                      ),
                      child: itemBuilder(context, itemIndex),
                    );
                  },
                  childCount: totalCount,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatBadgeChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const _StatBadgeChip({
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ReviewEmptyStateCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _ReviewEmptyStateCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      backgroundColor: colors.card,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: iconColor),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionPointsBadge extends StatelessWidget {
  final int points;

  const _QuestionPointsBadge({
    super.key,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ({Color fg, Color bg, Color border}) palette = switch (points) {
      >= 3 => (
          fg: isDark
              ? AppColors.onErrorContainerDark
              : AppColors.onErrorContainerLight,
          bg: isDark ? AppColors.errorSurfaceDark : AppColors.errorContainerLight,
          border: isDark
              ? AppColors.error.withValues(alpha: 0.45)
              : const Color(0xFFFCA5A5),
        ),
      2 => (
          fg: isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E),
          bg: isDark ? AppColors.warningSurfaceDark : const Color(0xFFFEF3C7),
          border: isDark
              ? AppColors.warning.withValues(alpha: 0.45)
              : const Color(0xFFFCD34D),
        ),
      _ => (
          fg: isDark
              ? AppColors.onPrimaryContainerDark
              : AppColors.primaryHover,
          bg: isDark
              ? AppColors.primaryContainerDark
              : AppColors.primaryContainerLight,
          border: isDark
              ? AppColors.primary.withValues(alpha: 0.45)
              : const Color(0xFF93C5FD),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        T.tf('{points} pkt', {'points': points}),
        style: AppTypography.labelSmall.copyWith(
          color: palette.fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ReviewQuestionListCard extends StatelessWidget {
  final QuestionModel question;
  final String langCode;
  final String? statusLabel;
  final Color? statusFg;
  final Color? statusBg;
  final Widget? trailingAction;
  final VoidCallback onTap;

  const _ReviewQuestionListCard({
    super.key,
    required this.question,
    required this.langCode,
    this.statusLabel,
    this.statusFg,
    this.statusBg,
    this.trailingAction,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      backgroundColor: colors.card,
      borderColor: isDark ? colors.border : AppColors.lightBorder,
      borderRadius: 18,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _QuestionThumbnail(question: question),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        '#${question.id}',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _QuestionPointsBadge(
                      key: Key('review_question_points_badge_${question.id}'),
                      points: question.points,
                    ),
                    if (statusLabel != null &&
                        statusFg != null &&
                        statusBg != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          statusLabel!,
                          style: AppTypography.labelSmall.copyWith(
                            color: statusFg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  question.getQuestion(langCode),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (trailingAction != null)
            trailingAction!
          else
            Icon(
              Icons.chevron_right_rounded,
              color: colors.textSecondary,
            ),
        ],
      ),
    );
  }
}

class _QuestionThumbnail extends StatelessWidget {
  final QuestionModel question;

  const _QuestionThumbnail({required this.question});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border),
        ),
        child: _buildInner(colors),
      ),
    );
  }

  Widget _buildInner(AppColorExtension colors) {
    if (question.mediaType == MediaType.image &&
        question.mediaFileName.trim().isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: ExamMediaViewer.resolvePhotoUrl(question.mediaFileName),
        fit: BoxFit.cover,
        memCacheWidth: 192,
        placeholder: (_, __) => Icon(
          Icons.image_outlined,
          size: 24,
          color: colors.textSecondary,
        ),
        errorWidget: (_, __, ___) => Icon(
          Icons.broken_image_outlined,
          size: 24,
          color: colors.textSecondary,
        ),
      );
    }

    if (question.mediaType == MediaType.video) {
      return Icon(
        Icons.play_circle_fill_rounded,
        size: 28,
        color: colors.primary,
      );
    }

    return Icon(
      Icons.quiz_outlined,
      size: 24,
      color: colors.textSecondary,
    );
  }
}

class _KnowledgeFlashcard extends StatefulWidget {
  final int index;
  final String hintPl;
  final QuestionModel? linkedQuestion;
  final String languageCode;
  final bool initiallyRevealed;
  final VoidCallback onRemove;

  const _KnowledgeFlashcard({
    super.key,
    required this.index,
    required this.hintPl,
    required this.linkedQuestion,
    required this.languageCode,
    required this.initiallyRevealed,
    required this.onRemove,
  });

  @override
  State<_KnowledgeFlashcard> createState() => _KnowledgeFlashcardState();
}

class _KnowledgeFlashcardState extends State<_KnowledgeFlashcard> {
  late bool _isRevealed;
  String? _translatedHint;

  @override
  void initState() {
    super.initState();
    _isRevealed = widget.initiallyRevealed;
    _maybeTranslate();
  }

  Future<void> _maybeTranslate() async {
    if (widget.languageCode == 'pl') return;
    final cached = ExplanationTranslatorService.getCached(
      widget.hintPl,
      widget.languageCode,
    );
    if (cached != null) {
      _translatedHint = cached;
      return;
    }
    final res = await ExplanationTranslatorService.translate(
      widget.hintPl,
      widget.languageCode,
    );
    if (!mounted) return;
    setState(() {
      _translatedHint = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Color amberFg = isDark ? colors.warning : const Color(0xFF92400E);
    final String ruleText = _translatedHint ?? widget.hintPl;
    final String frontPrompt = widget.linkedQuestion != null
        ? widget.linkedQuestion!.getQuestion(widget.languageCode)
        : T.tf('Zasada egzaminacyjna #{num}', {'num': widget.index + 1});

    return AppCard(
      onTap: () {
        HapticService.selectionClick();
        setState(() => _isRevealed = !_isRevealed);
      },
      padding: const EdgeInsets.all(16),
      backgroundColor: _isRevealed ? colors.warningSurface : colors.card,
      borderColor: _isRevealed
          ? colors.warning.withValues(alpha: 0.45)
          : colors.border,
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.warningSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: colors.warning.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        widget.linkedQuestion != null
                            ? T.tf('Fiszka #{num}', {
                                'num': widget.linkedQuestion!.id,
                              })
                            : T.tf('Fiszka #{num}', {'num': widget.index + 1}),
                        style: AppTypography.labelSmall.copyWith(
                          color: amberFg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (widget.linkedQuestion != null)
                      _QuestionPointsBadge(
                        points: widget.linkedQuestion!.points,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                _isRevealed
                    ? Icons.visibility_rounded
                    : Icons.touch_app_rounded,
                size: 16,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                _isRevealed
                    ? T.t('Zasada odkryta')
                    : T.t('Dotknij, aby odkryć'),
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                key: Key('flashcard_remove_${widget.index}'),
                tooltip: T.t('Usuń fiszkę'),
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: widget.onRemove,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedCrossFade(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            crossFadeState: _isRevealed
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: Text(
              frontPrompt,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  frontPrompt,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Divider(height: 1, color: colors.warning.withValues(alpha: 0.3)),
                const SizedBox(height: 8),
                Text(
                  ruleText,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dedykowany widok rozwiązywania pytań z Centrum Powtórek z pełnym wsparciem
/// skalowania tabletów (`uiWidth <= 600px`), SM-2, podpowiedziami i wyjaśnieniem.
class ReviewQuestionSessionScreen extends StatefulWidget {
  final String sessionTitle;
  final List<QuestionModel> questions;
  final int initialIndex;
  final String licenseCode;

  const ReviewQuestionSessionScreen({
    super.key,
    required this.sessionTitle,
    required this.questions,
    this.initialIndex = 0,
    required this.licenseCode,
  });

  @override
  State<ReviewQuestionSessionScreen> createState() =>
      _ReviewQuestionSessionScreenState();
}

class _ReviewQuestionSessionScreenState
    extends State<ReviewQuestionSessionScreen> {
  late final PageController _pageController;
  late List<QuestionModel> _sessionQuestions;
  late int _currentIndex;
  bool _isSessionCompleted = false;

  final Map<int, int> _selectedAnswers = <int, int>{};
  final Set<int> _madeMistakes = <int>{};
  final Set<int> _requeuedIds = <int>{};
  final Map<int, bool> _favoriteOverrides = <int, bool>{};

  String get _langCode => switch (T.aktualnyJezyk) {
        1 => 'en',
        2 => 'de',
        3 => 'uk',
        _ => 'pl',
      };

  @override
  void initState() {
    super.initState();
    _sessionQuestions = List<QuestionModel>.from(widget.questions);
    _currentIndex = _sessionQuestions.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, _sessionQuestions.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _isSelectionCorrect(int selectedValue, QuestionModel question) {
    final normalized = question.correctAnswer.trim();
    if (question.isYesNo) {
      return (normalized == 'Tak' && selectedValue == 2) ||
          (normalized == 'Nie' && selectedValue == 1);
    }
    return (normalized == 'A' && selectedValue == 1) ||
        (normalized == 'B' && selectedValue == 2) ||
        (normalized == 'C' && selectedValue == 3);
  }

  void _notifyProgressChanged() {
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(progressRevisionProvider.notifier)
          .bump();
    } catch (_) {}
  }

  Future<void> _handleSelectAnswer(QuestionModel question, int choice) async {
    final bool correctChoice = _isSelectionCorrect(choice, question);
    final bool firstSelection = !_selectedAnswers.containsKey(question.id);

    setState(() {
      if (firstSelection && !correctChoice) {
        _madeMistakes.add(question.id);
      }
      _selectedAnswers[question.id] = choice;
    });

    if (firstSelection) {
      final bool recordedCorrect =
          !_madeMistakes.contains(question.id) && correctChoice;
      await SpacedRepetitionService.instance.recordAnswer(
        licenseCode: widget.licenseCode,
        questionId: question.id,
        isCorrect: recordedCorrect,
      );
      _notifyProgressChanged();
    }
  }

  bool _isFavorite(QuestionModel question) {
    return _favoriteOverrides[question.id] ??
        ProgressRepository.instance.isQuestionFavorite(
          question.id,
          licenseCode: widget.licenseCode,
        );
  }

  Future<void> _toggleFavorite(QuestionModel question) async {
    final bool nextFav = !_isFavorite(question);
    if (nextFav) {
      HapticService.mediumImpact();
    } else {
      HapticService.lightImpact();
    }
    setState(() {
      _favoriteOverrides[question.id] = nextFav;
    });

    await ProgressRepository.instance.setFavorite(
      licenseCode: widget.licenseCode,
      questionId: question.id,
      isFavorite: nextFav,
      explanationHint: question.explanationPl,
    );
    _notifyProgressChanged();
  }

  void _goPrevious() {
    if (_currentIndex <= 0) return;
    HapticService.lightImpact();
    final Duration dur = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);
    _pageController.animateToPage(
      _currentIndex - 1,
      duration: dur,
      curve: Curves.easeOutCubic,
    );
  }

  void _goNextOrFinish() {
    HapticService.lightImpact();
    if (_sessionQuestions.isEmpty ||
        _currentIndex >= _sessionQuestions.length - 1) {
      setState(() => _isSessionCompleted = true);
      return;
    }
    final QuestionModel current = _sessionQuestions[_currentIndex];
    final bool hasAnswered = (_selectedAnswers[current.id] ?? 0) != 0;
    if (!hasAnswered && !_requeuedIds.contains(current.id)) {
      setState(() {
        _requeuedIds.add(current.id);
        _sessionQuestions.add(current);
      });
    }
    final Duration dur = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);
    _pageController.animateToPage(
      _currentIndex + 1,
      duration: dur,
      curve: Curves.easeOutCubic,
    );
  }

  void _restartWithQuestions(List<QuestionModel> nextQuestions) {
    if (nextQuestions.isEmpty) return;
    setState(() {
      _sessionQuestions = List<QuestionModel>.from(nextQuestions);
      _currentIndex = 0;
      _selectedAnswers.clear();
      _madeMistakes.clear();
      _requeuedIds.clear();
      _isSessionCompleted = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    if (_isSessionCompleted) {
      final List<QuestionModel> uniqueQuestions = <QuestionModel>[];
      final Set<int> seenIds = <int>{};
      for (final q in _sessionQuestions) {
        if (seenIds.add(q.id)) {
          uniqueQuestions.add(q);
        }
      }
      int masteredCount = 0;
      final List<QuestionModel> toRepeat = <QuestionModel>[];
      for (final q in uniqueQuestions) {
        final bool answered = _selectedAnswers.containsKey(q.id);
        final bool hadMistake = _madeMistakes.contains(q.id);
        if (answered && !hadMistake) {
          masteredCount++;
        } else {
          toRepeat.add(q);
        }
      }
      final int totalCount = uniqueQuestions.length;
      final int repeatCount = toRepeat.length;

      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leadingWidth: 60,
          leading: _ReviewBackButton(
            onPressed: () {
              HapticService.lightImpact();
              Navigator.of(context).pop();
            },
          ),
          titleSpacing: 4,
          centerTitle: false,
          title: Text(
            T.t('Podsumowanie powtórki'),
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: uiWidth,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  key: const Key('review_session_summary_card'),
                  padding: const EdgeInsets.all(20),
                  borderColor: repeatCount == 0
                      ? colors.success.withValues(alpha: 0.45)
                      : colors.primary.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        repeatCount == 0
                            ? Icons.verified_rounded
                            : Icons.auto_awesome_rounded,
                        size: 40,
                        color: repeatCount == 0 ? colors.success : colors.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        repeatCount == 0
                            ? T.t('Powtórka SM-2 zaliczona!')
                            : T.t('Zakończono sesję powtórki'),
                        textAlign: TextAlign.center,
                        style: AppTypography.titleLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        T.tf(
                          'Opanowano za 1. razem: {mastered} / {total} • Do powtórki: {repeat}',
                          {
                            'mastered': masteredCount,
                            'total': totalCount,
                            'repeat': repeatCount,
                          },
                        ),
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (toRepeat.isNotEmpty) ...[
                        FilledButton.icon(
                          key: const Key('review_session_retry_button'),
                          onPressed: () {
                            HapticService.mediumImpact();
                            _restartWithQuestions(toRepeat);
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            backgroundColor: colors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(
                            T.tf(
                              'Powtórz pominięte i błędne ({count})',
                              {'count': repeatCount},
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      OutlinedButton(
                        key: const Key('review_session_done_button'),
                        onPressed: () {
                          HapticService.lightImpact();
                          Navigator.of(context).pop();
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(T.t('Wróć do Centrum Powtórek')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final int total = _sessionQuestions.length;
    final QuestionModel current = _sessionQuestions[_currentIndex];
    final bool fav = _isFavorite(current);
    final bool hasAnswered = (_selectedAnswers[current.id] ?? 0) != 0;
    final bool isLast = _currentIndex >= total - 1;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: _ReviewBackButton(
          onPressed: () {
            HapticService.lightImpact();
            Navigator.of(context).pop();
          },
        ),
        titleSpacing: 4,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              T.tf(
                'Pytanie {current} / {total}',
                {'current': _currentIndex + 1, 'total': total},
              ),
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.sessionTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('hint_toolbar_button'),
            tooltip: T.t('Podpowiedź'),
            style: IconButton.styleFrom(
              backgroundColor: colors.warningSurface,
              foregroundColor: colors.warning,
            ),
            onPressed: () => showQuestionHintSheet(
              context,
              explanationPl: current.explanationPl,
              languageCode: _langCode,
              points: current.points,
            ),
            icon: const Icon(Icons.lightbulb_rounded, size: 21),
          ),
          const SizedBox(width: 6),
          IconButton(
            key: const Key('saved_solver_favorite_button'),
            tooltip: T.t('Ulubione'),
            style: IconButton.styleFrom(
              backgroundColor: fav ? colors.errorSurface : colors.surfaceElevated,
              side: BorderSide(
                color: fav
                    ? colors.error.withValues(alpha: 0.45)
                    : colors.border,
              ),
            ),
            onPressed: () => _toggleFavorite(current),
            icon: Icon(
              fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: fav ? colors.error : colors.textSecondary,
            ),
          ),
          const SizedBox(width: 10),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentIndex + 1) / math.max(1, total),
            minHeight: 4,
            backgroundColor: colors.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
          ),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: total,
        onPageChanged: (index) {
          HapticService.selectionClick();
          setState(() => _currentIndex = index);
        },
        itemBuilder: (context, index) {
          final QuestionModel q = _sessionQuestions[index];
          final int? selected = _selectedAnswers[q.id];
          final List<String> answers = q.getAnswers(_langCode);

          return Center(
            child: SizedBox(
              key: Key('saved_solver_constrained_body_${q.id}'),
              width: uiWidth,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  uiWidth * 0.04,
                  12,
                  uiWidth * 0.04,
                  28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExamMediaViewer(
                      key: ValueKey('review_media_${q.id}'),
                      mediaFileName: q.mediaFileName,
                      mediaType: q.mediaType,
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: uiWidth * 0.02,
                        vertical: 18,
                      ),
                      child: Text(
                        q.getQuestion(_langCode),
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                          height: 1.45,
                        ),
                      ),
                    ),
                    if (q.isYesNo)
                      YesNoAnswerBar(
                        selectedValue: selected,
                        correctAnswer: q.correctAnswer,
                        mode: AnswerMode.study,
                        onSelected: (choice) => _handleSelectAnswer(q, choice),
                      )
                    else
                      AbcAnswerList(
                        options: <String>[
                          answers.isNotEmpty ? answers[0] : '',
                          answers.length > 1 ? answers[1] : '',
                          answers.length > 2 ? answers[2] : '',
                        ],
                        selectedValue: selected,
                        correctAnswer: q.correctAnswer,
                        mode: AnswerMode.study,
                        onSelected: (choice) => _handleSelectAnswer(q, choice),
                      ),
                    ExamExplanationCard(
                      isVisible: selected != null,
                      isCorrect:
                          selected != null && _isSelectionCorrect(selected, q),
                      points: q.points,
                      correctAnswerLabel: q.correctAnswer,
                      explanationPl: q.explanationPl,
                      languageCode: _langCode,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${T.t('Pytanie:')} #${q.id}',
                      textAlign: TextAlign.center,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: SizedBox(
              width: uiWidth,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _currentIndex > 0 ? _goPrevious : null,
                        icon: const Icon(Icons.arrow_back_rounded, size: 17),
                        label: Text(T.t('Poprzednie')),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          key: const Key('saved_solver_next_button'),
                          onPressed: _goNextOrFinish,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: hasAnswered
                                ? (isLast ? colors.success : colors.primary)
                                : colors.surfaceElevated,
                            foregroundColor:
                                hasAnswered ? Colors.white : colors.textPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            isLast
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                          label: Text(
                            isLast
                                ? T.t('Zakończ powtórkę')
                                : (hasAnswered
                                    ? T.t('Następne pytanie')
                                    : T.t('Pomiń')),
                            style: AppTypography.labelLarge.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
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
      ),
    );
  }
}

class _ReviewBackButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _ReviewBackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return AppBackButton(onPressed: onPressed);
  }
}

