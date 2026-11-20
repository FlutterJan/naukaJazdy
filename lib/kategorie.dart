import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

enum _CategoryFilter {
  all,
  inProgress,
  unfinished,
  mastered,
}

@immutable
class _ThematicCategorySpec {
  final String titleKey;
  final IconData icon;
  final Color color;

  const _ThematicCategorySpec({
    required this.titleKey,
    required this.icon,
    required this.color,
  });
}

@immutable
class _CategoryProgressItem {
  final int index;
  final String title;
  final _ThematicCategorySpec spec;
  final int totalCount;
  final int answeredCount;
  final int correctCount;
  final int wrongCount;

  const _CategoryProgressItem({
    required this.index,
    required this.title,
    required this.spec,
    required this.totalCount,
    required this.answeredCount,
    required this.correctCount,
    required this.wrongCount,
  });

  bool get isMastered => totalCount > 0 && answeredCount >= totalCount;
  bool get isInProgress => answeredCount > 0 && answeredCount < totalCount;
  bool get isUnfinished => totalCount == 0 || answeredCount < totalCount;
}

/// Dedykowana specyfikacja ikon i akcentów dla każdego z 22 działów tematycznych.
const List<_ThematicCategorySpec> _thematicCategorySpecs = [
  _ThematicCategorySpec(
    titleKey: 'Znaki ostrzegawcze',
    icon: Icons.warning_amber_rounded,
    color: Color(0xFFF59E0B),
  ),
  _ThematicCategorySpec(
    titleKey: 'Znaki zakazu',
    icon: Icons.block_rounded,
    color: Color(0xFFEF4444),
  ),
  _ThematicCategorySpec(
    titleKey: 'Znaki nakazu',
    icon: Icons.arrow_circle_up_rounded,
    color: Color(0xFF2563EB),
  ),
  _ThematicCategorySpec(
    titleKey: 'Znaki informacyjne',
    icon: Icons.info_rounded,
    color: Color(0xFF0EA5E9),
  ),
  _ThematicCategorySpec(
    titleKey: 'Znaki poziome',
    icon: Icons.edit_road_rounded,
    color: Color(0xFF6366F1),
  ),
  _ThematicCategorySpec(
    titleKey: 'Sygnalizacja świetlna',
    icon: Icons.traffic_rounded,
    color: Color(0xFF10B981),
  ),
  _ThematicCategorySpec(
    titleKey: 'Sygnały dawane przez osoby uprawnione',
    icon: Icons.local_police_rounded,
    color: Color(0xFF4F46E5),
  ),
  _ThematicCategorySpec(
    titleKey: 'Pierwszeństwo przejazdu',
    icon: Icons.fork_right_rounded,
    color: Color(0xFF2563EB),
  ),
  _ThematicCategorySpec(
    titleKey: 'Prędkość i hamowanie',
    icon: Icons.speed_rounded,
    color: Color(0xFFF97316),
  ),
  _ThematicCategorySpec(
    titleKey:
        'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)',
    icon: Icons.swap_horiz_rounded,
    color: Color(0xFF0EA5E9),
  ),
  _ThematicCategorySpec(
    titleKey: 'Zatrzymanie i postój',
    icon: Icons.local_parking_rounded,
    color: Color(0xFF2563EB),
  ),
  _ThematicCategorySpec(
    titleKey: 'Zachowanie wobec pieszych i rowerzystów',
    icon: Icons.directions_walk_rounded,
    color: Color(0xFF10B981),
  ),
  _ThematicCategorySpec(
    titleKey: 'Włączanie się do ruchu',
    icon: Icons.merge_rounded,
    color: Color(0xFF06B6D4),
  ),
  _ThematicCategorySpec(
    titleKey: 'Używanie świateł i sygnałów dźwiękowych',
    icon: Icons.light_mode_rounded,
    color: Color(0xFFF59E0B),
  ),
  _ThematicCategorySpec(
    titleKey:
        'Ruch na drogach specjalnych (autostrady, ekspresowe, strefy ruchu)',
    icon: Icons.add_road_rounded,
    color: Color(0xFF10B981),
  ),
  _ThematicCategorySpec(
    titleKey: 'Technika kierowania i obsługa pojazdu',
    icon: Icons.directions_car_filled_rounded,
    color: Color(0xFF2563EB),
  ),
  _ThematicCategorySpec(
    titleKey: 'Obowiązki kierowcy i dokumenty',
    icon: Icons.badge_rounded,
    color: Color(0xFF8B5CF6),
  ),
  _ThematicCategorySpec(
    titleKey: 'Bezpieczeństwo i wyposażenie pojazdu',
    icon: Icons.verified_user_rounded,
    color: Color(0xFF10B981),
  ),
  _ThematicCategorySpec(
    titleKey: 'Wpływ stanu psychofizycznego na jazdę',
    icon: Icons.psychology_rounded,
    color: Color(0xFF8B5CF6),
  ),
  _ThematicCategorySpec(
    titleKey: 'Postępowanie w razie wypadku',
    icon: Icons.car_crash_rounded,
    color: Color(0xFFEF4444),
  ),
  _ThematicCategorySpec(
    titleKey: 'Pierwsza pomoc',
    icon: Icons.medical_services_rounded,
    color: Color(0xFFEF4444),
  ),
  _ThematicCategorySpec(
    titleKey: 'Holowanie i awarie',
    icon: Icons.car_repair_rounded,
    color: Color(0xFFF59E0B),
  ),
];

/// Nowoczesny ekran wyboru jednego z 22 działów tematycznych z wyszukiwarką,
/// szybkimi filtrami, segmentowym paskiem postępu i resetem postępu po przytrzymaniu.
class Kategorie extends ConsumerStatefulWidget {
  const Kategorie({super.key});

  @override
  ConsumerState<Kategorie> createState() => _KategorieState();
}

class _KategorieState extends ConsumerState<Kategorie> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _CategoryFilter _selectedFilter = _CategoryFilter.all;
  bool _isLoading = true;
  List<_CategoryProgressItem> _items = const <_CategoryProgressItem>[];

  @override
  void initState() {
    super.initState();
    _syncOrLoadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncOrLoadData() {
    if (QuestionRepository.instance.isInitialized &&
        ProgressRepository.instance.isInitialized) {
      _items = _buildItems(ref.read(appSettingsProvider).licenseCategory);
      _isLoading = false;
      return;
    }
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      QuestionRepository.instance.ensureInitialized(),
      ProgressRepository.instance.ensureInitialized(),
    ]);
    if (!mounted) return;
    setState(() {
      _items = _buildItems(ref.read(appSettingsProvider).licenseCategory);
      _isLoading = false;
    });
  }

  void _refreshItems() {
    if (!QuestionRepository.instance.isInitialized ||
        !ProgressRepository.instance.isInitialized) {
      _loadInitialData();
      return;
    }
    setState(() {
      _items = _buildItems(ref.read(appSettingsProvider).licenseCategory);
      _isLoading = false;
    });
  }

  List<_CategoryProgressItem> _buildItems(LicenseCategory licenseCategory) {
    final questionRepo = QuestionRepository.instance;
    final progressRepo = ProgressRepository.instance;
    final licenseCode = licenseCategory.code;

    return List<_CategoryProgressItem>.generate(
      _thematicCategorySpecs.length,
      (index) {
        final spec = _thematicCategorySpecs[index];
        final questions =
            questionRepo.getQuestionsForThematicCategory(index, licenseCode);
        final ids = questions.map((q) => q.id).toList(growable: false);

        final int answered =
            progressRepo.getAnsweredCountForQuestions(licenseCode, ids);
        final int correct =
            progressRepo.getCorrectCountForQuestions(licenseCode, ids);
        final int wrong =
            progressRepo.getWrongCountForQuestions(licenseCode, ids);

        return _CategoryProgressItem(
          index: index,
          title: T.t(spec.titleKey),
          spec: spec,
          totalCount: questions.length,
          answeredCount: answered,
          correctCount: correct,
          wrongCount: wrong,
        );
      },
      growable: false,
    );
  }

  List<_CategoryProgressItem> _filteredItems(
    List<_CategoryProgressItem> source,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    return source.where((item) {
      final matchesFilter = switch (_selectedFilter) {
        _CategoryFilter.all => true,
        _CategoryFilter.inProgress => item.isInProgress,
        _CategoryFilter.unfinished => item.isUnfinished,
        _CategoryFilter.mastered => item.isMastered,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query) ||
          item.spec.titleKey.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  Future<void> _openCategory(_CategoryProgressItem item) async {
    final bool allowed = await SubscriptionPaywallTriggers.guardCategoryEntry(
      context,
      item.index,
      ref: ref,
    );
    if (!allowed || !mounted) return;

    final LicenseCategory currentLicense =
        ref.read(appSettingsProvider).licenseCategory;
    final questions = QuestionRepository.instance
        .getQuestionsForThematicCategory(item.index, currentLicense.code);
    if (questions.isEmpty) return;

    int nextIndexToStart = ProgressRepository.instance.getLastQuestionIndex(
      item.index,
      currentLicense.legacyIndex,
    );
    if (nextIndexToStart < 0 || nextIndexToStart >= questions.length) {
      nextIndexToStart = 0;
    }

    if (!mounted) return;
    await context.push(
      '/learn/category/${item.index}?q=$nextIndexToStart',
      extra: QuestionRouteArgs(
        kategoriaPrawaJazdy: currentLicense.legacyIndex,
        index: const <int>[],
        questionIds: questions.map((q) => q.id).toList(),
        currentPos: nextIndexToStart,
      ),
    );
    if (mounted) {
      _refreshItems();
    }
  }

  Future<void> _confirmAndResetCategory(_CategoryProgressItem item) async {
    HapticService.mediumImpact();
    final LicenseCategory currentLicense =
        ref.read(appSettingsProvider).licenseCategory;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors = dialogContext.appColors;
        return AlertDialog(
          title: Text(
            T.t('Resetuj postęp działu'),
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          content: Text(
            T.tf(
              'Czy chcesz wyzerować postęp w dziale „{title}” dla kategorii {code}?',
              <String, Object?>{
                'title': item.title,
                'code': currentLicense.code,
              },
            ),
            style:
                AppTypography.bodyMedium.copyWith(color: colors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(T.t('Anuluj')),
            ),
            FilledButton(
              key: Key('confirm_reset_category_${item.index}'),
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(T.t('Resetuj postęp')),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final questions = QuestionRepository.instance
        .getQuestionsForThematicCategory(item.index, currentLicense.code);
    await ProgressRepository.instance.resetCategoryProgress(
      thematicIndex: item.index,
      licenseIndex: currentLicense.legacyIndex,
      questionIds: questions.map((q) => q.id),
    );
    ref.read(progressRevisionProvider.notifier).bump();
    if (!mounted) return;
    _refreshItems();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          T.tf('Zresetowano postęp: {title}', <String, Object?>{
            'title': item.title,
          }),
        ),
      ),
    );
  }

  static String _formatQuestionCount(int count) {
    if (count == 1) return T.t('1 pytanie');
    final int mod10 = count % 10;
    final int mod100 = count % 100;
    if (mod10 >= 2 && mod10 <= 4 && !(mod100 >= 12 && mod100 <= 14)) {
      return T.tf('{count} pytania', <String, Object?>{'count': count});
    }
    return T.tf('{count} pytań', <String, Object?>{'count': count});
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);
    ref.listen<AppSettingsState>(appSettingsProvider, (previous, next) {
      if (previous?.licenseCategory != next.licenseCategory ||
          previous?.language != next.language) {
        _refreshItems();
      }
    });
    ref.listen<int>(progressRevisionProvider, (previous, next) {
      _refreshItems();
    });

    final subscription = ref.watch(subscriptionProvider);
    final colors = context.appColors;
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isTablet = screenWidth > 600;
    final GoRouter? router = GoRouter.maybeOf(context);
    final bool canPop = router?.canPop() ?? Navigator.of(context).canPop();

    final items = QuestionRepository.instance.isInitialized &&
            ProgressRepository.instance.isInitialized
        ? _buildItems(settings.licenseCategory)
        : _items;
    final filtered = _filteredItems(items);
    final bool showTrapsBanner =
        _searchQuery.trim().isEmpty && _selectedFilter == _CategoryFilter.all;
    final int categoryRowCount =
        isTablet ? (filtered.length / 2).ceil() : filtered.length;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                tooltip: T.t('Wstecz'),
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: () {
                  if (router?.canPop() ?? false) {
                    context.pop();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              )
            : null,
        title: Text(
          '${T.t('Nauka')} • ${T.tf('Kat. {code}', <String, Object?>{
            'code': settings.licenseCategory.code,
          })}',
          style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
        ),
        actions: [
          IconButton(
            key: const Key('kategorie_global_search_button'),
            tooltip: T.t('Szukaj pytania w całej bazie'),
            icon: const Icon(CupertinoIcons.search),
            onPressed: () {
              HapticService.lightImpact();
              final goRouter = GoRouter.maybeOf(context);
              if (goRouter != null) {
                goRouter.push('/learn/search');
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const QuestionSearchScreen(),
                  ),
                );
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () {
                final goRouter = GoRouter.maybeOf(context);
                if (goRouter != null) {
                  goRouter.push('/learn/saved');
                }
              },
              icon: const Icon(CupertinoIcons.bookmark_fill, size: 17),
              label: Text(T.t('Zapisane pytania')),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isTablet ? 920 : 600),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            key: const Key('category_search_field'),
                            controller: _searchController,
                            onChanged: (value) {
                              setState(() {
                                _searchQuery = value;
                              });
                            },
                            decoration: InputDecoration(
                              hintText: T.t('Szukaj działu tematycznego...'),
                              prefixIcon: const Icon(CupertinoIcons.search),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      tooltip: T.t('Wyczyść wyszukiwanie'),
                                      icon: const Icon(
                                        CupertinoIcons.clear_circled_solid,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _FilterBar(
                            selected: _selectedFilter,
                            totalCategoriesCount: items.length,
                            onSelected: (filter) {
                              HapticService.selectionClick();
                              setState(() => _selectedFilter = filter);
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? _EmptyFilterState(
                              onReset: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _selectedFilter = _CategoryFilter.all;
                                });
                              },
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                6,
                                16,
                                28,
                              ),
                              itemCount:
                                  categoryRowCount + (showTrapsBanner ? 1 : 0),
                              itemBuilder: (context, rawIndex) {
                                if (showTrapsBanner && rawIndex == 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _KategorieExamTrapsBanner(
                                      licenseCode: settings.licenseCategory.code,
                                      onTap: () async {
                                        HapticService.lightImpact();
                                        final bool allowed =
                                            await SubscriptionPaywallTriggers
                                                .guardFeatureTrial(
                                          context,
                                          ProTrialFeature.topTraps,
                                          ref: ref,
                                        );
                                        if (!allowed || !context.mounted) return;
                                        final goRouter =
                                            GoRouter.maybeOf(context);
                                        if (goRouter != null) {
                                          await goRouter.push('/learn/traps');
                                        } else {
                                          await Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  const ExamTrapsScreen(),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  );
                                }
                                final int index =
                                    showTrapsBanner ? rawIndex - 1 : rawIndex;
                                if (!isTablet) {
                                  final item = filtered[index];
                                  return Padding(
                                    key: ValueKey('category_item_${item.index}'),
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _ThematicCategoryCard(
                                      item: item,
                                      questionCountLabel:
                                          _formatQuestionCount(item.totalCount),
                                      isLockedPro: subscription
                                          .isCategoryLocked(item.index),
                                      remainingPreviewQuestions: subscription
                                          .remainingPreviewQuestionsForCategory(
                                        item.index,
                                      ),
                                      onTap: () => _openCategory(item),
                                      onLongPress: () =>
                                          _confirmAndResetCategory(item),
                                    ),
                                  );
                                }

                                final leftIndex = index * 2;
                                final rightIndex = leftIndex + 1;
                                final leftItem = filtered[leftIndex];
                                final rightItem = rightIndex < filtered.length
                                    ? filtered[rightIndex]
                                    : null;

                                return Padding(
                                  key: ValueKey(
                                    'category_tablet_row_${leftItem.index}',
                                  ),
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(
                                          child: _ThematicCategoryCard(
                                            item: leftItem,
                                            questionCountLabel:
                                                _formatQuestionCount(
                                              leftItem.totalCount,
                                            ),
                                            isLockedPro:
                                                subscription.isCategoryLocked(
                                              leftItem.index,
                                            ),
                                            remainingPreviewQuestions: subscription
                                                .remainingPreviewQuestionsForCategory(
                                              leftItem.index,
                                            ),
                                            onTap: () =>
                                                _openCategory(leftItem),
                                            onLongPress: () =>
                                                _confirmAndResetCategory(
                                              leftItem,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: rightItem != null
                                              ? _ThematicCategoryCard(
                                                  item: rightItem,
                                                  questionCountLabel:
                                                      _formatQuestionCount(
                                                    rightItem.totalCount,
                                                  ),
                                                  isLockedPro: subscription
                                                      .isCategoryLocked(
                                                    rightItem.index,
                                                  ),
                                                  remainingPreviewQuestions:
                                                      subscription
                                                          .remainingPreviewQuestionsForCategory(
                                                    rightItem.index,
                                                  ),
                                                  onTap: () =>
                                                      _openCategory(rightItem),
                                                  onLongPress: () =>
                                                      _confirmAndResetCategory(
                                                    rightItem,
                                                  ),
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                      ],
                                    ),
                                  ),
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
}

class _FilterBar extends StatelessWidget {
  final _CategoryFilter selected;
  final int totalCategoriesCount;
  final ValueChanged<_CategoryFilter> onSelected;

  const _FilterBar({
    required this.selected,
    required this.totalCategoriesCount,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final filters = [
      (
        _CategoryFilter.all,
        T.tf('Wszystkie ({count})', <String, Object?>{
          'count': totalCategoriesCount,
        }),
      ),
      (_CategoryFilter.inProgress, T.t('W trakcie')),
      (_CategoryFilter.unfinished, T.t('Nieukończone')),
      (_CategoryFilter.mastered, T.t('Opanowane (100%)')),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final filter in filters)
          ChoiceChip(
            label: Text(filter.$2),
            selected: selected == filter.$1,
            onSelected: (_) => onSelected(filter.$1),
          ),
      ],
    );
  }
}

class _ThematicCategoryCard extends StatelessWidget {
  final _CategoryProgressItem item;
  final String questionCountLabel;
  final bool isLockedPro;
  final int remainingPreviewQuestions;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ThematicCategoryCard({
    required this.item,
    required this.questionCountLabel,
    this.isLockedPro = false,
    this.remainingPreviewQuestions =
        SubscriptionLimits.freeLockedCategoryPreviewQuestions,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int percent = item.totalCount <= 0
        ? 0
        : ((item.answeredCount / item.totalCount) * 100).round().clamp(0, 100);

    return AppCard(
      key: ValueKey('category_card_${item.index}'),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: item.spec.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  item.spec.icon,
                  size: 24,
                  color: item.spec.color,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          questionCountLabel,
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        if (isLockedPro)
                          Container(
                            key: Key('category_pro_preview_${item.index}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.proPurple.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              T.tf('Darmowe: {left}/5 pytań', <String, Object?>{
                                'left': remainingPreviewQuestions.clamp(0, 5),
                              }),
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.proPurple,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (item.answeredCount > 0)
                          Text(
                            T.tf(
                              '• Poprawne: {correct}  Błędne: {wrong}',
                              <String, Object?>{
                                'correct': item.correctCount,
                                'wrong': item.wrongCount,
                              },
                            ),
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isLockedPro)
                Container(
                  key: Key('category_pro_lock_${item.index}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColors.proGradient,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.lock_fill,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        T.t('PRO'),
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: colors.textSecondary,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _SegmentedAnswerProgressBar(
                  totalCount: item.totalCount,
                  correctCount: item.correctCount,
                  wrongCount: item.wrongCount,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$percent%',
                style: AppTypography.labelMedium.copyWith(
                  color: item.isMastered ? colors.success : colors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentedAnswerProgressBar extends StatelessWidget {
  final int totalCount;
  final int correctCount;
  final int wrongCount;

  const _SegmentedAnswerProgressBar({
    required this.totalCount,
    required this.correctCount,
    required this.wrongCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int safeCorrect = correctCount.clamp(0, totalCount);
    final int remainingAfterCorrect = (totalCount - safeCorrect).clamp(0, totalCount);
    final int safeWrong = wrongCount.clamp(0, remainingAfterCorrect);
    final int unseen = (totalCount - safeCorrect - safeWrong).clamp(0, totalCount);

    if (totalCount <= 0 || (safeCorrect == 0 && safeWrong == 0)) {
      return Container(
        height: 7,
        decoration: BoxDecoration(
          color: colors.border,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 7,
        child: Row(
          children: [
            if (safeCorrect > 0)
              Expanded(
                flex: safeCorrect,
                child: ColoredBox(
                  color: colors.success,
                  child: const SizedBox.expand(),
                ),
              ),
            if (safeWrong > 0)
              Expanded(
                flex: safeWrong,
                child: ColoredBox(
                  color: colors.error,
                  child: const SizedBox.expand(),
                ),
              ),
            if (unseen > 0)
              Expanded(
                flex: unseen,
                child: ColoredBox(
                  color: colors.border,
                  child: const SizedBox.expand(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyFilterState extends StatelessWidget {
  final VoidCallback onReset;

  const _EmptyFilterState({required this.onReset});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.search,
              size: 40,
              color: colors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              T.t('Brak działów spełniających kryteria'),
              textAlign: TextAlign.center,
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              T.t('Zmień wyszukiwaną frazę lub wybierz inny filtr.'),
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onReset,
              child: Text(T.t('Wyczyść filtry')),
            ),
          ],
        ),
      ),
    );
  }
}


class _KategorieExamTrapsBanner extends StatelessWidget {
  final String licenseCode;
  final VoidCallback onTap;

  const _KategorieExamTrapsBanner({
    required this.licenseCode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      key: const Key('kategorie_exam_traps_banner'),
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      backgroundColor: colors.warningSurface,
      borderColor: colors.warning.withValues(alpha: 0.45),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: colors.warning.withValues(alpha: 0.35),
              ),
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              size: 24,
              color: colors.warning,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T.t('Top 100 Pułapek Egzaminacyjnych WORD'),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  T.tf(
                    'Kat. {code} • Wyselekcjonowane pytania za 3 pkt',
                    <String, Object?>{'code': licenseCode},
                  ),
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 16,
            color: colors.warning,
          ),
        ],
      ),
    );
  }
}