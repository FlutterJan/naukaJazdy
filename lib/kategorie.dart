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
import 'package:nauka_jazdy/features/learning/widgets/quick_training_hub_view.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/daylight_segmented_tabs.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

enum _CategoryFilter {
  all,
  inProgress,
  unfinished,
  mastered,
}

enum _ThematicCategoryGroup {
  all,
  signs,
  traffic,
  vehicleLaw,
}

extension _ThematicCategoryGroupX on _ThematicCategoryGroup {
  String get id => switch (this) {
        _ThematicCategoryGroup.all => 'all',
        _ThematicCategoryGroup.signs => 'signs',
        _ThematicCategoryGroup.traffic => 'traffic',
        _ThematicCategoryGroup.vehicleLaw => 'vehicle_law',
      };

  Key get filterKey => switch (this) {
        _ThematicCategoryGroup.all =>
          const Key('learn_category_group_filter_all'),
        _ThematicCategoryGroup.signs =>
          const Key('learn_category_group_filter_signs'),
        _ThematicCategoryGroup.traffic =>
          const Key('learn_category_group_filter_traffic'),
        _ThematicCategoryGroup.vehicleLaw =>
          const Key('learn_category_group_filter_vehicle_law'),
      };

  bool containsCategoryIndex(int index) => switch (this) {
        _ThematicCategoryGroup.all => true,
        _ThematicCategoryGroup.signs => index >= 0 && index <= 6,
        _ThematicCategoryGroup.traffic => index >= 7 && index <= 14,
        _ThematicCategoryGroup.vehicleLaw => index >= 15 && index <= 21,
      };

  String get sectionTitle => switch (this) {
        _ThematicCategoryGroup.all => T.t('Wszystkie'),
        _ThematicCategoryGroup.signs => T.pick(
            pl: 'Znaki i Sygnały',
            en: 'Signs & Signals',
            de: 'Zeichen & Signale',
            uk: 'Знаки та сигнали',
          ),
        _ThematicCategoryGroup.traffic => T.pick(
            pl: 'Pierwszeństwo i Manewry',
            en: 'Priority & Maneuvers',
            de: 'Vorfahrt & Manöver',
            uk: 'Пріоритет і маневри',
          ),
        _ThematicCategoryGroup.vehicleLaw => T.pick(
            pl: 'Pojazd, Ratownictwo i Prawo',
            en: 'Vehicle, First Aid & Law',
            de: 'Fahrzeug, Erste Hilfe & Recht',
            uk: 'Авто, допомога і право',
          ),
      };

  String get rangeLabel => switch (this) {
        _ThematicCategoryGroup.all => T.pick(
            pl: 'Działy 01–22',
            en: 'Topics 01–22',
            de: 'Themen 01–22',
            uk: 'Теми 01–22',
          ),
        _ThematicCategoryGroup.signs => T.pick(
            pl: 'Działy 01–07',
            en: 'Topics 01–07',
            de: 'Themen 01–07',
            uk: 'Теми 01–07',
          ),
        _ThematicCategoryGroup.traffic => T.pick(
            pl: 'Działy 08–15',
            en: 'Topics 08–15',
            de: 'Themen 08–15',
            uk: 'Теми 08–15',
          ),
        _ThematicCategoryGroup.vehicleLaw => T.pick(
            pl: 'Działy 16–22',
            en: 'Topics 16–22',
            de: 'Themen 16–22',
            uk: 'Теми 16–22',
          ),
      };

  String get pillLabel => switch (this) {
        _ThematicCategoryGroup.all => T.t('Wszystkie'),
        _ThematicCategoryGroup.signs => T.pick(
            pl: 'Znaki i Sygnały (Działy 1–7)',
            en: 'Signs & Signals (1–7)',
            de: 'Zeichen & Signale (1–7)',
            uk: 'Знаки та сигнали (1–7)',
          ),
        _ThematicCategoryGroup.traffic => T.pick(
            pl: 'Pierwszeństwo i Manewry (Działy 8–15)',
            en: 'Priority & Maneuvers (8–15)',
            de: 'Vorfahrt & Manöver (8–15)',
            uk: 'Пріоритет і маневри (8–15)',
          ),
        _ThematicCategoryGroup.vehicleLaw => T.pick(
            pl: 'Pojazd, Ratownictwo i Prawo (Działy 16–22)',
            en: 'Vehicle, First Aid & Law (16–22)',
            de: 'Fahrzeug, Erste Hilfe & Recht (16–22)',
            uk: 'Авто, допомога і право (16–22)',
          ),
      };

  IconData get icon => switch (this) {
        _ThematicCategoryGroup.all => Icons.grid_view_rounded,
        _ThematicCategoryGroup.signs => Icons.traffic_rounded,
        _ThematicCategoryGroup.traffic => Icons.fork_right_rounded,
        _ThematicCategoryGroup.vehicleLaw => Icons.medical_services_rounded,
      };

  Color get accentColor => switch (this) {
        _ThematicCategoryGroup.all => AppColors.primary,
        _ThematicCategoryGroup.signs => AppColors.primary,
        _ThematicCategoryGroup.traffic => AppColors.secondary,
        _ThematicCategoryGroup.vehicleLaw => AppColors.success,
      };
}

sealed class _CategoryListEntry {
  const _CategoryListEntry();
}

class _TrapsBannerEntry extends _CategoryListEntry {
  const _TrapsBannerEntry();
}

class _SectionHeaderEntry extends _CategoryListEntry {
  final _ThematicCategoryGroup group;
  final int categoriesCount;
  final int answeredCount;
  final int totalCount;

  const _SectionHeaderEntry({
    required this.group,
    required this.categoriesCount,
    required this.answeredCount,
    required this.totalCount,
  });
}

class _CategoryRowEntry extends _CategoryListEntry {
  final _CategoryProgressItem left;
  final _CategoryProgressItem? right;

  const _CategoryRowEntry({
    required this.left,
    this.right,
  });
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

/// Zintegrowane centrum nauki teorii (`/learn`) z 3 sub-zakładkami:
/// 1. Działy Pytań (22),
/// 2. Kurs OSK (30h / 22 wykłady),
/// 3. Szybki Trening (Fiszki, Pułapki, Klinika Błędów, Moduły A/C/D/T).
class Kategorie extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const Kategorie({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  ConsumerState<Kategorie> createState() => _KategorieState();
}

class _KategorieState extends ConsumerState<Kategorie> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _listScrollController = ScrollController();
  late int _selectedTabIndex;
  String _searchQuery = '';
  _CategoryFilter _selectedFilter = _CategoryFilter.all;
  _ThematicCategoryGroup _selectedGroup = _ThematicCategoryGroup.all;
  bool _isLoading = true;
  List<_CategoryProgressItem> _items = const <_CategoryProgressItem>[];

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialTabIndex.clamp(0, 2);
    _syncOrLoadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  void _scrollListToTop() {
    if (_listScrollController.hasClients) {
      _listScrollController.jumpTo(0);
    }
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
      if (!_selectedGroup.containsCategoryIndex(item.index)) return false;
      final matchesFilter = switch (_selectedFilter) {
        _CategoryFilter.all => true,
        _CategoryFilter.inProgress => item.isInProgress,
        _CategoryFilter.unfinished => item.isUnfinished,
        _CategoryFilter.mastered => item.isMastered,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      final String chapterNumber = (item.index + 1).toString().padLeft(2, '0');
      return item.title.toLowerCase().contains(query) ||
          item.spec.titleKey.toLowerCase().contains(query) ||
          chapterNumber.contains(query) ||
          '${item.index + 1}'.contains(query);
    }).toList(growable: false);
  }

  List<_CategoryListEntry> _buildListEntries(
    List<_CategoryProgressItem> filtered, {
    required bool isTablet,
    required bool showTrapsBanner,
  }) {
    final List<_CategoryListEntry> entries = <_CategoryListEntry>[];
    if (showTrapsBanner) {
      entries.add(const _TrapsBannerEntry());
    }

    const List<_ThematicCategoryGroup> sections = <_ThematicCategoryGroup>[
      _ThematicCategoryGroup.signs,
      _ThematicCategoryGroup.traffic,
      _ThematicCategoryGroup.vehicleLaw,
    ];

    for (final section in sections) {
      final List<_CategoryProgressItem> sectionItems = filtered
          .where((item) => section.containsCategoryIndex(item.index))
          .toList(growable: false);
      if (sectionItems.isEmpty) continue;

      int sectionAnswered = 0;
      int sectionTotal = 0;
      for (final item in sectionItems) {
        sectionAnswered += item.answeredCount;
        sectionTotal += item.totalCount;
      }

      entries.add(
        _SectionHeaderEntry(
          group: section,
          categoriesCount: sectionItems.length,
          answeredCount: sectionAnswered,
          totalCount: sectionTotal,
        ),
      );

      if (!isTablet) {
        for (final item in sectionItems) {
          entries.add(_CategoryRowEntry(left: item));
        }
      } else {
        for (int i = 0; i < sectionItems.length; i += 2) {
          entries.add(
            _CategoryRowEntry(
              left: sectionItems[i],
              right: i + 1 < sectionItems.length ? sectionItems[i + 1] : null,
            ),
          );
        }
      }
    }

    return entries;
  }

  Future<void> _pushRouteOrScreen(
    String route,
    WidgetBuilder fallbackBuilder,
  ) async {
    HapticService.lightImpact();
    final GoRouter? goRouter = GoRouter.maybeOf(context);
    if (goRouter != null) {
      await goRouter.push(route);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: fallbackBuilder),
    );
  }

  Future<void> _openTraps() async {
    HapticService.lightImpact();
    final bool allowed = await SubscriptionPaywallTriggers.guardFeatureTrial(
      context,
      ProTrialFeature.topTraps,
      ref: ref,
    );
    if (!allowed || !mounted) return;
    await _pushRouteOrScreen(
      '/learn/traps',
      (_) => const ExamTrapsScreen(),
    );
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
    if (questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            T.tf(
              'Brak pytań w dziale „{title}” dla kategorii {code}.',
              <String, Object?>{
                'title': item.title,
                'code': currentLicense.code,
              },
            ),
          ),
        ),
      );
      return;
    }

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
    final bool showTrapsBanner = _searchQuery.trim().isEmpty &&
        _selectedFilter == _CategoryFilter.all &&
        _selectedGroup == _ThematicCategoryGroup.all;
    final List<_CategoryListEntry> listEntries = _buildListEntries(
      filtered,
      isTablet: isTablet,
      showTrapsBanner: showTrapsBanner,
    );

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        toolbarHeight: isTablet ? kToolbarHeight : 46,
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
          if (screenWidth < 460)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                tooltip: T.t('Zapisane pytania'),
                icon: Icon(
                  CupertinoIcons.bookmark_fill,
                  size: 20,
                  color: colors.primary,
                ),
                onPressed: () {
                  final goRouter = GoRouter.maybeOf(context);
                  if (goRouter != null) {
                    goRouter.push('/learn/saved');
                  }
                },
              ),
            )
          else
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
      body: Column(
        children: [
          ColoredBox(
            color: colors.background,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isTablet ? 920 : 600),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
                  child: DaylightSegmentedTabs(
                    key: const Key('learn_hub_segmented_tabs'),
                    selectedIndex: _selectedTabIndex,
                    onChanged: (int index) {
                      if (_selectedTabIndex == index) return;
                      setState(() {
                        _selectedTabIndex = index;
                      });
                    },
                    items: <DaylightTabItem>[
                      DaylightTabItem(
                        id: 'categories',
                        label: T.pick(
                          pl: 'Działy Pytań',
                          en: 'Topics',
                          de: 'Themen',
                          uk: 'Теми',
                        ),
                        icon: Icons.grid_view_rounded,
                        badgeText: '22',
                        tabKey: const Key('learn_tab_categories'),
                      ),
                      DaylightTabItem(
                        id: 'osk_course',
                        label: T.pick(
                          pl: 'Kurs OSK',
                          en: 'OSK Course',
                          de: 'OSK-Kurs',
                          uk: 'Курс OSK',
                        ),
                        icon: Icons.school_rounded,
                        badgeText: '30h',
                        tabKey: const Key('learn_tab_osk_course'),
                      ),
                      DaylightTabItem(
                        id: 'quick_training',
                        label: T.pick(
                          pl: 'Szybki Trening',
                          en: 'Quick Train',
                          de: 'Schnelltest',
                          uk: 'Швидкий тест',
                        ),
                        icon: Icons.bolt_rounded,
                        tabKey: const Key('learn_tab_quick_training'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: switch (_selectedTabIndex) {
              1 => const OskCourseRoadmapScreen(embedded: true),
              2 => QuickTrainingHubView(
                  licenseCode: settings.licenseCategory.code,
                  isTablet: isTablet,
                  onOpenTraps: _openTraps,
                  onNavigate: _pushRouteOrScreen,
                ),
              _ => _isLoading
                  ? Center(
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: isTablet ? 920 : 600),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                          child: Column(
                            key: const Key('kategorie_loading_skeleton'),
                            children: List<Widget>.generate(
                              4,
                              (index) => Padding(
                                padding: EdgeInsets.only(
                                  bottom: index < 3 ? 12 : 0,
                                ),
                                child: Container(
                                  height: 88,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceElevated,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: colors.border),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: isTablet ? 920 : 600),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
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
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      hintText:
                                          T.t('Szukaj działu tematycznego...'),
                                      hintStyle:
                                          AppTypography.bodySmall.copyWith(
                                        color: colors.textSecondary,
                                      ),
                                      prefixIcon: const Icon(
                                        CupertinoIcons.search,
                                        size: 18,
                                      ),
                                      prefixIconConstraints:
                                          const BoxConstraints(
                                        minWidth: 36,
                                        minHeight: 36,
                                      ),
                                      suffixIconConstraints:
                                          const BoxConstraints(
                                        minWidth: 36,
                                        minHeight: 36,
                                      ),
                                      suffixIcon: _searchQuery.isNotEmpty
                                          ? IconButton(
                                              tooltip: T
                                                  .t('Wyczyść wyszukiwanie'),
                                              icon: const Icon(
                                                CupertinoIcons
                                                    .clear_circled_solid,
                                              ),
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(
                                                  () => _searchQuery = '',
                                                );
                                              },
                                            )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  _ThematicGroupFilterBar(
                                    selected: _selectedGroup,
                                    totalCategoriesCount: items.length,
                                    onSelected: (group) {
                                      HapticService.selectionClick();
                                      setState(() => _selectedGroup = group);
                                      _scrollListToTop();
                                    },
                                  ),
                                  const SizedBox(height: 4),
                                  _FilterBar(
                                    selected: _selectedFilter,
                                    totalCategoriesCount: items.length,
                                    onSelected: (filter) {
                                      HapticService.selectionClick();
                                      setState(() => _selectedFilter = filter);
                                      _scrollListToTop();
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
                                          _selectedFilter =
                                              _CategoryFilter.all;
                                          _selectedGroup =
                                              _ThematicCategoryGroup.all;
                                        });
                                        _scrollListToTop();
                                      },
                                    )
                                  : ListView.builder(
                                      key: ValueKey(
                                        'categories_list_${_selectedGroup.id}_${_selectedFilter.index}',
                                      ),
                                      controller: _listScrollController,
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        2,
                                        16,
                                        28,
                                      ),
                                      itemCount: listEntries.length,
                                      itemBuilder: (context, index) {
                                        final _CategoryListEntry entry =
                                            listEntries[index];
                                        switch (entry) {
                                          case _TrapsBannerEntry():
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 10,
                                              ),
                                              child: _KategorieExamTrapsBanner(
                                                licenseCode: settings
                                                    .licenseCategory.code,
                                                onTap: _openTraps,
                                              ),
                                            );
                                          case _SectionHeaderEntry():
                                            return Padding(
                                              padding: EdgeInsets.only(
                                                top: index == 0 ? 2 : 10,
                                                bottom: 10,
                                              ),
                                              child: _ThematicSectionHeader(
                                                group: entry.group,
                                                categoriesCount:
                                                    entry.categoriesCount,
                                                answeredCount:
                                                    entry.answeredCount,
                                                totalCount: entry.totalCount,
                                              ),
                                            );
                                          case _CategoryRowEntry():
                                            final leftItem = entry.left;
                                            final rightItem = entry.right;
                                            if (!isTablet) {
                                              return Padding(
                                                key: ValueKey(
                                                  'category_item_${leftItem.index}',
                                                ),
                                                padding: const EdgeInsets.only(
                                                  bottom: 12,
                                                ),
                                                child: _ThematicCategoryCard(
                                                  item: leftItem,
                                                  questionCountLabel:
                                                      _formatQuestionCount(
                                                    leftItem.totalCount,
                                                  ),
                                                  isLockedPro: subscription
                                                      .isCategoryLocked(
                                                    leftItem.index,
                                                  ),
                                                  remainingPreviewQuestions:
                                                      subscription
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
                                              );
                                            }

                                            return Padding(
                                              key: ValueKey(
                                                'category_tablet_row_${leftItem.index}',
                                              ),
                                              padding: const EdgeInsets.only(
                                                bottom: 12,
                                              ),
                                              child: IntrinsicHeight(
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    Expanded(
                                                      child:
                                                          _ThematicCategoryCard(
                                                        item: leftItem,
                                                        questionCountLabel:
                                                            _formatQuestionCount(
                                                          leftItem.totalCount,
                                                        ),
                                                        isLockedPro: subscription
                                                            .isCategoryLocked(
                                                          leftItem.index,
                                                        ),
                                                        remainingPreviewQuestions:
                                                            subscription
                                                                .remainingPreviewQuestionsForCategory(
                                                          leftItem.index,
                                                        ),
                                                        onTap: () =>
                                                            _openCategory(
                                                          leftItem,
                                                        ),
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
                                                                rightItem
                                                                    .totalCount,
                                                              ),
                                                              isLockedPro:
                                                                  subscription
                                                                      .isCategoryLocked(
                                                                rightItem.index,
                                                              ),
                                                              remainingPreviewQuestions:
                                                                  subscription
                                                                      .remainingPreviewQuestionsForCategory(
                                                                rightItem.index,
                                                              ),
                                                              onTap: () =>
                                                                  _openCategory(
                                                                rightItem,
                                                              ),
                                                              onLongPress: () =>
                                                                  _confirmAndResetCategory(
                                                                rightItem,
                                                              ),
                                                            )
                                                          : const SizedBox
                                                              .shrink(),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                        }
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
            },
          ),
        ],
      ),
    );
  }
}

class _ThematicGroupFilterBar extends StatelessWidget {
  final _ThematicCategoryGroup selected;
  final int totalCategoriesCount;
  final ValueChanged<_ThematicCategoryGroup> onSelected;

  const _ThematicGroupFilterBar({
    required this.selected,
    required this.totalCategoriesCount,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    const List<_ThematicCategoryGroup> groups = <_ThematicCategoryGroup>[
      _ThematicCategoryGroup.all,
      _ThematicCategoryGroup.signs,
      _ThematicCategoryGroup.traffic,
      _ThematicCategoryGroup.vehicleLaw,
    ];

    return SingleChildScrollView(
      key: const Key('learn_category_group_filter_bar'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < groups.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _ThematicGroupFilterPill(
              group: groups[i],
              isSelected: selected == groups[i],
              totalCategoriesCount: totalCategoriesCount,
              onTap: () => onSelected(groups[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThematicGroupFilterPill extends StatefulWidget {
  final _ThematicCategoryGroup group;
  final bool isSelected;
  final int totalCategoriesCount;
  final VoidCallback onTap;

  const _ThematicGroupFilterPill({
    required this.group,
    required this.isSelected,
    required this.totalCategoriesCount,
    required this.onTap,
  });

  @override
  State<_ThematicGroupFilterPill> createState() =>
      _ThematicGroupFilterPillState();
}

class _ThematicGroupFilterPillState extends State<_ThematicGroupFilterPill> {
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Color accent = widget.group.accentColor;

    final Color bgColor = widget.isSelected
        ? accent
        : (_isHovered || _isFocused)
            ? (isDark
                ? colors.surfaceElevated
                : accent.withValues(alpha: 0.08))
            : colors.card;
    final Color borderColor = widget.isSelected
        ? accent
        : (_isFocused
            ? colors.primary
            : (_isHovered
                ? accent.withValues(alpha: 0.45)
                : colors.border));
    final Color textColor =
        widget.isSelected ? Colors.white : colors.textPrimary;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.group == _ThematicCategoryGroup.all
          ? '${widget.group.pillLabel} (${widget.totalCategoriesCount})'
          : widget.group.pillLabel,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (hovered) {
          if (_isHovered == hovered) return;
          setState(() => _isHovered = hovered);
        },
        onShowFocusHighlight: (focused) {
          if (_isFocused == focused) return;
          setState(() => _isFocused = focused);
        },
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: widget.group.filterKey,
            borderRadius: BorderRadius.circular(999),
            onTap: widget.onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: Center(
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: AnimatedContainer(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  constraints: const BoxConstraints(minHeight: 32),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: borderColor,
                      width: _isFocused && !widget.isSelected ? 1.5 : 1.0,
                    ),
                    boxShadow: !isDark && widget.isSelected
                        ? <BoxShadow>[
                            BoxShadow(
                              color: accent.withValues(alpha: 0.22),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.group.icon,
                        size: 14,
                        color: widget.isSelected ? Colors.white : accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        widget.group.pillLabel,
                        style: AppTypography.labelMedium.copyWith(
                          color: textColor,
                          fontWeight: widget.isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                      if (widget.group == _ThematicCategoryGroup.all) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: widget.isSelected
                                ? Colors.white.withValues(alpha: 0.22)
                                : colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${widget.totalCategoriesCount}',
                            style: AppTypography.labelSmall.copyWith(
                              color: widget.isSelected
                                  ? Colors.white
                                  : colors.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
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

class _ThematicSectionHeader extends StatelessWidget {
  final _ThematicCategoryGroup group;
  final int categoriesCount;
  final int answeredCount;
  final int totalCount;

  const _ThematicSectionHeader({
    required this.group,
    required this.categoriesCount,
    required this.answeredCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color accent = group.accentColor;
    final int percent = totalCount <= 0
        ? 0
        : ((answeredCount / totalCount) * 100).round().clamp(0, 100);

    return Container(
      key: Key('learn_category_section_header_${group.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(group.icon, size: 17, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.sectionTitle,
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${group.rangeLabel} • $categoriesCount',
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: colors.border),
            ),
            child: Text(
              '$percent%',
              style: AppTypography.labelSmall.copyWith(
                color: percent >= 100 ? colors.success : colors.textPrimary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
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

    return SingleChildScrollView(
      key: const Key('learn_category_status_filter_bar'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < filters.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: ChoiceChip(
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                label: Text(filters[i].$2),
                selected: selected == filters[i].$1,
                onSelected: (_) => onSelected(filters[i].$1),
              ),
            ),
          ],
        ],
      ),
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
    final String chapterNumber = (item.index + 1).toString().padLeft(2, '0');
    final int completionPercent = item.totalCount <= 0
        ? 0
        : ((item.answeredCount / item.totalCount) * 100).round().clamp(0, 100);
    final int accuracyPercent = item.answeredCount <= 0
        ? 0
        : ((item.correctCount / item.answeredCount) * 100)
            .round()
            .clamp(0, 100);
    final Color accuracyColor = item.answeredCount <= 0
        ? colors.textSecondary
        : (accuracyPercent >= 80
            ? colors.success
            : (accuracyPercent >= 50 ? colors.warning : colors.error));
    final String progressLabel = T.pick(
      pl: 'opracowano ${item.answeredCount} / ${item.totalCount} pytań',
      en: 'completed ${item.answeredCount} / ${item.totalCount} questions',
      de: '${item.answeredCount} / ${item.totalCount} Fragen bearbeitet',
      uk: 'опрацьовано ${item.answeredCount} / ${item.totalCount} питань',
    );
    final String accuracyLabel = T.pick(
      pl: '$accuracyPercent% poprawnych',
      en: '$accuracyPercent% correct',
      de: '$accuracyPercent% richtig',
      uk: '$accuracyPercent% правильних',
    );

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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          key: Key('category_number_${item.index}'),
                          margin: const EdgeInsets.only(top: 1, right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            chapterNumber,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  progressLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                accuracyLabel,
                style: AppTypography.labelSmall.copyWith(
                  color: accuracyColor,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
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
                '$completionPercent%',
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
