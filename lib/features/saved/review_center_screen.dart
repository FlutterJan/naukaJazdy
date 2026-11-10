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
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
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

    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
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
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: colors.primary,
            unselectedLabelColor: colors.textSecondary,
            indicatorColor: colors.primary,
            indicatorWeight: 2.5,
            dividerColor: colors.border,
            labelStyle: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
            unselectedLabelStyle: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w500,
            ),
            tabs: [
              Tab(
                key: const Key('review_tab_sm2'),
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                text: T.tf('SM-2 Dziś ({count})', {'count': dueQuestions.length}),
              ),
              Tab(
                key: const Key('review_tab_mistakes'),
                icon: const Icon(Icons.error_outline_rounded, size: 18),
                text: T.tf('Moje Błędy ({count})', {'count': mistakeItems.length}),
              ),
              Tab(
                key: const Key('review_tab_favorites'),
                icon: const Icon(Icons.favorite_rounded, size: 18),
                text: T.tf(
                  'Ulubione ({count})',
                  {'count': favoriteQuestions.length},
                ),
              ),
              Tab(
                key: const Key('review_tab_hints'),
                icon: const Icon(Icons.style_rounded, size: 18),
                text: T.tf('Podpowiedzi ({count})', {'count': savedHints.length}),
              ),
            ],
          ),
        ),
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

    return _CenteredReviewScrollContainer(
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          backgroundColor: colors.card,
          borderColor: colors.primary.withValues(alpha: 0.25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: colors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          T.t('Do powtórki na dziś (Smart SM-2)'),
                          style: AppTypography.titleMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          T.t(
                            'Kolejka pytań wyznaczona przez algorytm SuperMemo SM-2',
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatBadgeChip(
                    label: T.tf('Dziś: {count}', {'count': dueQuestions.length}),
                    color: colors.primary,
                    background: colors.primary.withValues(alpha: 0.12),
                  ),
                  _StatBadgeChip(
                    label: T.tf(
                      'Trudne błędy: {count}',
                      {'count': summary.hardMistakeCount},
                    ),
                    color: colors.error,
                    background: colors.errorSurface,
                  ),
                  _StatBadgeChip(
                    label: T.tf(
                      'Opanowane: {count}',
                      {'count': summary.masteredCount},
                    ),
                    color: colors.success,
                    background: colors.successSurface,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('review_start_sm2_button'),
                onPressed: dueQuestions.isEmpty
                    ? null
                    : () => _openTrainingSession(
                          title: T.t('Smart SM-2 na dziś'),
                          questions: dueQuestions,
                          initialIndex: 0,
                          licenseCode: licenseCode,
                        ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: colors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(
                  dueQuestions.isEmpty
                      ? T.t('Wszystko powtórzone na dziś')
                      : T.tf(
                          'Rozpocznij powtórkę na dziś ({count})',
                          {'count': dueQuestions.length},
                        ),
                  style: AppTypography.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (dueQuestions.isEmpty)
          _ReviewEmptyStateCard(
            icon: CupertinoIcons.checkmark_seal_fill,
            iconColor: colors.success,
            title: T.t('Plan SM-2 na dziś wykonany!'),
            subtitle: T.tf(
              'Nie masz żadnych zaległych powtórek dla kategorii {code}. Kolejne pytania wrócą automatycznie zgodnie z harmonogramem SM-2.',
              {'code': licenseCode},
            ),
          )
        else
          for (int i = 0; i < dueQuestions.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final q = dueQuestions[i];
                final progress =
                    progressRepo.getQuestionProgress(licenseCode, q.id);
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
            ),
          ],
      ],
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

    return _CenteredReviewScrollContainer(
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          backgroundColor: colors.card,
          borderColor: colors.error.withValues(alpha: 0.25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.errorSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.error_outline_rounded,
                      color: colors.error,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          T.t('Moje Błędy (Ostatnio pomylone)'),
                          style: AppTypography.titleMedium.copyWith(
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
              const SizedBox(height: 16),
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
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (mistakeItems.isEmpty)
          _ReviewEmptyStateCard(
            icon: CupertinoIcons.hand_thumbsup_fill,
            iconColor: colors.success,
            title: T.t('Zero błędów na koncie!'),
            subtitle: T.t(
              'Gdy pomylisz pytanie w nauce działami lub na próbnym egzaminie, automatycznie trafi ono tutaj, posortowane według liczby pomyłek.',
            ),
          )
        else
          for (int i = 0; i < mistakeItems.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Builder(
              builder: (context) {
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
            ),
          ],
      ],
    );
  }

  Widget _buildFavoritesTab({
    required AppColorExtension colors,
    required List<QuestionModel> allFavorites,
    required List<QuestionModel> filteredFavorites,
    required String licenseCode,
    required String langCode,
  }) {
    return _CenteredReviewScrollContainer(
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          backgroundColor: colors.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.errorSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.favorite_rounded,
                      color: colors.error,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          T.t('Zapisane serduszkiem (Ulubione)'),
                          style: AppTypography.titleMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          T.t(
                            'Przeglądaj zapisane pytania z miniaturką lub uruchom sesję treningową',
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
              TextField(
                key: const Key('review_favorites_search'),
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: T.t('Szukaj po treści lub numerze #891...'),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: colors.textSecondary,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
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
                  fillColor: colors.surfaceElevated,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: colors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),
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
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: colors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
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
        const SizedBox(height: 16),
        if (allFavorites.isEmpty)
          _ReviewEmptyStateCard(
            icon: Icons.favorite_border_rounded,
            iconColor: colors.error,
            title: T.t('Nie masz jeszcze ulubionych pytań'),
            subtitle: T.t(
              'Dotknij ikony serca podczas rozwiązywania dowolnego pytania, aby zapisać je do szybkiej powtórki tutaj.',
            ),
          )
        else if (filteredFavorites.isEmpty)
          _ReviewEmptyStateCard(
            icon: Icons.search_off_rounded,
            iconColor: colors.textSecondary,
            title: T.t('Brak wyników wyszukiwania'),
            subtitle: T.t('Spróbuj wpisać inny fragment pytania lub numer ID.'),
          )
        else
          for (int i = 0; i < filteredFavorites.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Builder(
              builder: (context) {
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
            ),
          ],
      ],
    );
  }

  Widget _buildHintsFlashcardsTab({
    required AppColorExtension colors,
    required List<String> savedHints,
    required String langCode,
  }) {
    return _CenteredReviewScrollContainer(
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          backgroundColor: colors.card,
          borderColor: colors.warning.withValues(alpha: 0.35),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.warningSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  CupertinoIcons.lightbulb_fill,
                  color: colors.warning,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      T.t('Zapisane podpowiedzi i zasady'),
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      T.t(
                        'Szybkie fiszki (Flashcards) do powtórki przed wejściem do sali WORD',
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
        const SizedBox(height: 16),
        if (savedHints.isEmpty)
          _ReviewEmptyStateCard(
            icon: CupertinoIcons.lightbulb,
            iconColor: colors.warning,
            title: T.t('Brak zapisanych fiszek z zasadami'),
            subtitle: T.t(
              'Gdy zapiszesz pytanie serduszkiem, jego pigułka wiedzy automatycznie pojawi się tutaj jako szybka fiszka powtórkowa.',
            ),
          )
        else
          for (int i = 0; i < savedHints.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _KnowledgeFlashcard(
              key: ValueKey('flashcard_${savedHints[i].hashCode}_$_revealAllFlashcards'),
              index: i,
              hintPl: savedHints[i],
              linkedQuestion: _findQuestionForHint(savedHints[i]),
              languageCode: langCode,
              initiallyRevealed: _revealAllFlashcards,
              onRemove: () => _removeHint(savedHints[i]),
            ),
          ],
      ],
    );
  }
}

class _CenteredReviewScrollContainer extends StatelessWidget {
  final List<Widget> children;

  const _CenteredReviewScrollContainer({required this.children});

  @override
  Widget build(BuildContext context) {
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 680.0);

    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: uiWidth,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: children,
        ),
      ),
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
    final ({Color fg, Color bg}) ptsColors = switch (question.points) {
      >= 3 => (fg: colors.error, bg: colors.errorSurface),
      2 => (fg: colors.warning, bg: colors.warningSurface),
      _ => (fg: colors.primary, bg: colors.primary.withValues(alpha: 0.12)),
    };

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      backgroundColor: colors.card,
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: ptsColors.bg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        T.tf('{points} pkt', {'points': question.points}),
                        style: AppTypography.labelSmall.copyWith(
                          color: ptsColors.fg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.warningSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  widget.linkedQuestion != null
                      ? T.tf('Fiszka #{num}', {'num': widget.linkedQuestion!.id})
                      : T.tf('Fiszka #{num}', {'num': widget.index + 1}),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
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
                visualDensity: VisualDensity.compact,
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
            duration: const Duration(milliseconds: 220),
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
  late int _currentIndex;

  final Map<int, int> _selectedAnswers = <int, int>{};
  final Set<int> _madeMistakes = <int>{};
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
    _currentIndex = widget.questions.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.questions.length - 1);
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
      await ProgressRepository.instance.recordQuestionAnswer(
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
    _pageController.animateToPage(
      _currentIndex - 1,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  void _goNextOrFinish() {
    HapticService.lightImpact();
    if (_currentIndex >= widget.questions.length - 1) {
      Navigator.of(context).pop();
      return;
    }
    _pageController.animateToPage(
      _currentIndex + 1,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int total = widget.questions.length;
    final QuestionModel current = widget.questions[_currentIndex];
    final bool fav = _isFavorite(current);
    final bool hasAnswered = (_selectedAnswers[current.id] ?? 0) != 0;
    final bool isLast = _currentIndex >= total - 1;

    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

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
          final QuestionModel q = widget.questions[index];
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
    final colors = context.appColors;
    return Center(
      child: Material(
        color: colors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Padding(
              padding: const EdgeInsets.only(left: 5),
              child: Icon(
                Icons.arrow_back_ios,
                size: 18,
                color: colors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

