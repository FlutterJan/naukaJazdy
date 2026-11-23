import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/knowledge/dashboard_lights_screen.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:nauka_jazdy/features/knowledge/intersections_guide_screen.dart';
import 'package:nauka_jazdy/features/practical/driving_lessons_tracker_screen.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/broken_priority_simulator.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/daylight_segmented_tabs.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wsteczny alias zachowujący pełną kompatybilność z istniejącym kodem i testami.
typedef ZnakiDrogowe = RoadSignsHomeScreen;

/// Ekran główny modułu znaków drogowych z globalną wyszukiwarką po kodzie/nazwie,
/// przyciskiem szybkiego quizu na czas oraz siatką 10 oficjalnych kategorii.
class RoadSignsHomeScreen extends StatefulWidget {
  final int initialTabIndex;

  const RoadSignsHomeScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<RoadSignsHomeScreen> createState() => _RoadSignsHomeScreenState();
}

class _RoadSignsHomeScreenState extends State<RoadSignsHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedTabIndex = 0;
  bool _isRepoLoading = false;
  List<RoadSignModel> _allSigns = const <RoadSignModel>[];
  int _bestQuizScore = 0;
  int _completedIntersectionsCount = 0;
  DrivingLessonsSummary? _lessonsSummary;

  int _languageIndex = 0;
  String _licenseCode = 'B';

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialTabIndex.clamp(0, 2);
    _initSignsAndStats();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSettingsFromContext();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncSettingsFromContext() {
    AppLanguage lang = AppLanguage.fromIndex(T.aktualnyJezyk);
    LicenseCategory license = LicenseCategory.b;
    try {
      final settings =
          ProviderScope.containerOf(context, listen: false).read(appSettingsProvider);
      lang = settings.language;
      license = settings.licenseCategory;
      T.syncFromLanguage(lang);
    } catch (_) {}
    _languageIndex = lang.legacyIndex;
    _licenseCode = license.code;
  }

  Future<void> _initSignsAndStats() async {
    if (RoadSignRepository.instance.isInitialized) {
      _allSigns = RoadSignRepository.instance.allSigns;
    } else {
      _isRepoLoading = true;
      try {
        await RoadSignRepository.instance.ensureInitialized();
        if (mounted) {
          setState(() {
            _allSigns = RoadSignRepository.instance.allSigns;
            _isRepoLoading = false;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _isRepoLoading = false;
          });
        }
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final int savedBest = prefs.getInt('road_sign_quiz_best_score_v1') ?? 0;
      final int savedIntersections =
          (prefs.getStringList('intersections_completed_cards_v1') ??
                  const <String>[])
              .length;
      await DrivingLessonsRepository.instance.ensureInitialized(
        prefs: prefs,
        defaultCategory: LicenseCategory.fromCode(_licenseCode),
      );
      final lessonsSummary = DrivingLessonsRepository.instance.computeSummary();
      if (mounted &&
          (savedBest != _bestQuizScore ||
              savedIntersections != _completedIntersectionsCount ||
              lessonsSummary.totalHours != _lessonsSummary?.totalHours ||
              lessonsSummary.targetHours != _lessonsSummary?.targetHours)) {
        setState(() {
          _bestQuizScore = savedBest;
          _completedIntersectionsCount = savedIntersections;
          _lessonsSummary = lessonsSummary;
        });
      }
    } catch (_) {}
  }

  void _openCategory(RoadSignCategoryMeta meta) {
    HapticService.lightImpact();
    final String pageTitle = T.t(meta.titlePl);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/knowledge/signs/${meta.routeIndex}',
        extra: SignsCategoryRouteArgs(
          categoryId: meta.id,
          title: pageTitle,
        ),
      );
    }
  }

  void _openSignDetails(RoadSignModel sign) {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/knowledge/sign/${Uri.encodeComponent(sign.code)}',
        extra: sign,
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoadSignDetailScreen(
            initialSign: sign,
            preferredLicenseCode: _licenseCode,
          ),
        ),
      );
    }
  }

  Future<void> _openQuiz() async {
    HapticService.mediumImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push('/knowledge/quiz');
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const RoadSignQuizScreen(),
        ),
      );
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final int updated = prefs.getInt('road_sign_quiz_best_score_v1') ?? 0;
      if (mounted && updated != _bestQuizScore) {
        setState(() {
          _bestQuizScore = updated;
        });
      }
    } catch (_) {}
  }

  void _openBrokenPrioritySimulator() {
    HapticService.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const BrokenPrioritySimulatorScreen(),
      ),
    );
  }

  void _openClassroomBoard() {
    HapticService.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ClassroomBoardScreen(),
      ),
    );
  }

  void _openTwinSignsModule() {
    HapticService.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RoadSignQuizScreen(
          initialMode: RoadSignQuizMode.twinSigns,
        ),
      ),
    );
  }

  Future<void> _openIntersectionsGuide() async {
    HapticService.mediumImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push('/knowledge/intersections');
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const IntersectionsGuideScreen(),
        ),
      );
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final int updated =
          (prefs.getStringList('intersections_completed_cards_v1') ??
                  const <String>[])
              .length;
      if (mounted && updated != _completedIntersectionsCount) {
        setState(() {
          _completedIntersectionsCount = updated;
        });
      }
    } catch (_) {}
  }

  void _openCheatsheet() {
    HapticService.mediumImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/knowledge/cheatsheet');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const HighwayCodeCheatsheetScreen(),
        ),
      );
    }
  }

  void _openPracticalExam() {
    HapticService.mediumImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/knowledge/practical');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const PracticalExamScreen(),
        ),
      );
    }
  }

  void _openDashboardLights() {
    HapticService.mediumImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/knowledge/lights');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const DashboardLightsScreen(),
        ),
      );
    }
  }

  Future<void> _openLessonsTracker() async {
    HapticService.mediumImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push('/knowledge/lessons');
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const DrivingLessonsTrackerScreen(),
        ),
      );
    }
    try {
      await DrivingLessonsRepository.instance.ensureInitialized(
        defaultCategory: LicenseCategory.fromCode(_licenseCode),
      );
      final updated = DrivingLessonsRepository.instance.computeSummary();
      if (mounted) {
        setState(() => _lessonsSummary = updated);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final bool hasScope =
        context.findAncestorWidgetOfExactType<ProviderScope>() != null ||
            context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
                null;
    if (hasScope) {
      return Consumer(
        builder: (context, ref, _) {
          final settings = ref.watch(appSettingsProvider);
          T.syncFromLanguage(settings.language);
          _languageIndex = settings.language.legacyIndex;
          _licenseCode = settings.licenseCategory.code;
          return _buildScaffold(context);
        },
      );
    }
    _syncSettingsFromContext();
    return _buildScaffold(context);
  }

  Widget _buildScaffold(BuildContext context) {
    final colors = context.appColors;
    final Size screenSize = MediaQuery.sizeOf(context);
    final double rawWidth = screenSize.width;
    final double uiWidth = rawWidth >= 1024
        ? math.min(rawWidth, 1160.0)
        : (rawWidth >= 600 ? math.min(rawWidth, 880.0) : rawWidth);
    final double hPad = rawWidth >= 600 ? 20.0 : 16.0;

    final bool isSearching = _searchQuery.trim().isNotEmpty;
    final List<RoadSignModel> searchResults = isSearching
        ? searchRoadSigns(
            _allSigns,
            query: _searchQuery,
            languageIndex: _languageIndex,
          )
        : const <RoadSignModel>[];

    final bool canPop =
        (GoRouter.maybeOf(context)?.canPop() ?? false) ||
            Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        toolbarHeight: rawWidth < 600 ? 50 : kToolbarHeight,
        surfaceTintColor: colors.background,
        backgroundColor: colors.background,
        title: Text(
          T.t('Znaki drogowe'),
          textAlign: TextAlign.left,
          style: AppTypography.headlineSmall.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                tooltip: T.t('Wstecz'),
                icon: Container(
                  margin: const EdgeInsets.only(left: 8),
                  child: const Icon(Icons.arrow_back_ios),
                ),
                onPressed: () {
                  if (GoRouter.maybeOf(context)?.canPop() ?? false) {
                    context.pop();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              )
            : null,
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: Column(
            children: [
              // 1. Globalna wyszukiwarka wszystkich znaków po kodzie (B-36, A-7, D-1) lub nazwie.
              Padding(
                padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 8),
                child: TextField(
                  key: const Key('signs_global_search_field'),
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: T.t(
                      'Szukaj znaku po kodzie (np. B-36, A-7, D-1) lub nazwie...',
                    ),
                    hintStyle: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                    prefixIcon: Icon(
                      CupertinoIcons.search,
                      size: 19,
                      color: colors.textSecondary,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            key: const Key('signs_global_search_clear_button'),
                            tooltip: T.t('Wyczyść wyszukiwanie'),
                            icon: Icon(
                              Icons.clear_rounded,
                              size: 19,
                              color: colors.textSecondary,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: colors.card,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: colors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),
              // 2. Nawigacja segmentowa 3 logicznych widoków (/knowledge)
              Padding(
                padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 8),
                child: DaylightSegmentedTabs(
                  key: const Key('knowledge_hub_segmented_tabs'),
                  selectedIndex: _selectedTabIndex,
                  onChanged: (int index) {
                    if (_selectedTabIndex == index && !isSearching) return;
                    setState(() {
                      _selectedTabIndex = index;
                      if (_searchQuery.isNotEmpty) {
                        _searchController.clear();
                        _searchQuery = '';
                      }
                    });
                  },
                  items: <DaylightTabItem>[
                    DaylightTabItem(
                      id: 'signs',
                      label: T.pick(
                        pl: 'Znaki',
                        en: 'Signs',
                        de: 'Zeichen',
                        uk: 'Знаки',
                      ),
                      icon: Icons.traffic_rounded,
                      badgeText:
                          _allSigns.isNotEmpty ? '${_allSigns.length}' : '418',
                      tabKey: const Key('knowledge_tab_signs'),
                    ),
                    DaylightTabItem(
                      id: 'simulators',
                      label: T.pick(
                        pl: 'Symulatory & Ściąga',
                        en: 'Simulators & Guide',
                        de: 'Simulatoren & Info',
                        uk: 'Симулятори & Гід',
                      ),
                      icon: Icons.tune_rounded,
                      tabKey: const Key('knowledge_tab_simulators'),
                    ),
                    DaylightTabItem(
                      id: 'practical',
                      label: T.pick(
                        pl: 'Plac WORD & Auto',
                        en: 'Yard & Car',
                        de: 'Platz & Auto',
                        uk: 'Майданчик & Авто',
                      ),
                      icon: Icons.directions_car_filled_rounded,
                      tabKey: const Key('knowledge_tab_practical'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: isSearching
                    ? _buildSearchResultsList(
                        colors: colors,
                        uiWidth: math.min(uiWidth, 760.0),
                        results: searchResults,
                      )
                    : switch (_selectedTabIndex) {
                        1 => _buildSimulatorsTabBody(
                            colors: colors,
                            uiWidth: math.min(uiWidth, 760.0),
                          ),
                        2 => _buildPracticalTabBody(
                            colors: colors,
                            uiWidth: math.min(uiWidth, 760.0),
                          ),
                        _ => _buildSignsCatalogTabBody(
                            colors: colors,
                            rawWidth: rawWidth,
                            horizontalPadding: hPad,
                          ),
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResultsList({
    required AppColorExtension colors,
    required double uiWidth,
    required List<RoadSignModel> results,
  }) {
    if (_isRepoLoading && _allSigns.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: colors.primary),
      );
    }

    if (results.isEmpty) {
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
              const SizedBox(height: 10),
              Text(
                T.tf(
                  'Brak znaków dla zapytania „{query}”.',
                  {'query': _searchQuery.trim()},
                ),
                textAlign: TextAlign.center,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                T.t(
                  'Spróbuj wpisać kod znaku (np. B-36, A-7, D-1) lub nazwę potoczną.',
                ),
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final sample in const ['B-36', 'A-7', 'D-1', 'STOP', 'S-2'])
                    ActionChip(
                      label: Text(sample),
                      onPressed: () {
                        _searchController.text = sample;
                        setState(() => _searchQuery = sample);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            uiWidth * 0.048,
            0,
            uiWidth * 0.048,
            8,
          ),
          child: Text(
            T.tf(
              'Znaleziono {count} znaków we wszystkich kategoriach',
              {'count': results.length},
            ),
            style: AppTypography.labelMedium.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final sign = results[index];
              final categoryMeta = getCategoryMeta(sign.category);
              final displayName = sign.getLocalizedName(_languageIndex);

              return Container(
                key: ValueKey('sign_search_row_${sign.code}'),
                margin: EdgeInsets.symmetric(
                  horizontal: uiWidth * 0.045,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Semantics(
                  container: true,
                  button: true,
                  label: '${sign.code}, $displayName',
                  value: '${T.t(categoryMeta.titlePl)}. ${sign.descriptionPl}',
                  excludeSemantics: true,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _openSignDetails(sign),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: colors.border),
                              ),
                              child: RoadSignBadge(
                                code: sign.code,
                                category: sign.category,
                                svgOrIconType: sign.svgOrIconType,
                                imageUrl: sign.imageUrl,
                                officialAssetPath: sign.officialAssetPath,
                                size: 56,
                                showCodeLabel: true,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: categoryMeta.accentColor
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      T.t(categoryMeta.titlePl),
                                      style: AppTypography.labelSmall.copyWith(
                                        color: categoryMeta.accentColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    displayName,
                                    style: AppTypography.titleSmall.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    sign.descriptionPl,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: colors.textSecondary,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: colors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSignsCatalogTabBody({
    required AppColorExtension colors,
    required double rawWidth,
    required double horizontalPadding,
  }) {
    const List<RoadSignCategoryMeta> metas = roadSignCategoriesMeta;
    final double textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
    final bool wideTrainingRow = rawWidth >= 720;
    final bool isDesktopOrTablet = rawWidth >= 600;
    final int crossAxisCount = rawWidth >= 1120
        ? 5
        : (rawWidth >= 840 ? 4 : (rawWidth >= 600 ? 3 : 2));
    final double gridSpacing = isDesktopOrTablet ? 12.0 : 8.0;
    final double cardHeight = (isDesktopOrTablet ? 112.0 : 98.0) * textScale;

    return SingleChildScrollView(
      key: const Key('knowledge_signs_tab_scroll'),
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        2,
        horizontalPadding,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Kompaktowy rząd treningu znaków (Quiz + 25 Par Bliźniaczych + Tablica OSK 16:9)
          if (wideTrainingRow)
            IntrinsicHeight(
              key: const Key('knowledge_signs_training_row'),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: _QuizEntryCard(
                      bestScore: _bestQuizScore,
                      onTap: _openQuiz,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: _CompactTrainingActionPill(
                      buttonKey: const Key('knowledge_twin_signs_button'),
                      icon: Icons.bolt_rounded,
                      iconColor: colors.error,
                      iconBg: colors.errorSurface,
                      title: T.pick(
                        pl: '25 Par Bliźniaczych',
                        en: '25 Twin Sign Pairs',
                        de: '25 Zwillingspaare',
                        uk: '25 Пар Близнюків',
                      ),
                      semanticLabel: T.t('Bliźniacze Znaki WORD (25 Par)'),
                      badgeLabel: 'WORD',
                      badgeColor: colors.error,
                      badgeBg: colors.errorSurface,
                      onTap: _openTwinSignsModule,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: _CompactTrainingActionPill(
                      buttonKey: const Key('knowledge_classroom_board_button'),
                      icon: Icons.cast_for_education_rounded,
                      iconColor: colors.proPurple,
                      iconBg: colors.proPurple.withValues(alpha: 0.14),
                      title: T.pick(
                        pl: 'Tablica Wykładowcy',
                        en: 'Instructor Board',
                        de: 'Dozententafel',
                        uk: 'Дошка Викладача',
                      ),
                      semanticLabel: T.t('Tryb Wykładowcy / Rzutnik 16:9'),
                      badgeLabel: '16:9',
                      badgeColor: colors.proPurple,
                      badgeBg: colors.proPurple.withValues(alpha: 0.14),
                      onTap: _openClassroomBoard,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              key: const Key('knowledge_signs_training_row'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _QuizEntryCard(
                  bestScore: _bestQuizScore,
                  onTap: _openQuiz,
                ),
                const SizedBox(height: 8),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _CompactTrainingActionPill(
                          buttonKey: const Key('knowledge_twin_signs_button'),
                          icon: Icons.bolt_rounded,
                          iconColor: colors.error,
                          iconBg: colors.errorSurface,
                          title: T.pick(
                            pl: '25 Par Bliźniaczych',
                            en: '25 Twin Pairs',
                            de: '25 Zwillingspaare',
                            uk: '25 Пар Близнюків',
                          ),
                          semanticLabel: T.t('Bliźniacze Znaki WORD (25 Par)'),
                          badgeLabel: 'WORD',
                          badgeColor: colors.error,
                          badgeBg: colors.errorSurface,
                          onTap: _openTwinSignsModule,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactTrainingActionPill(
                          buttonKey:
                              const Key('knowledge_classroom_board_button'),
                          icon: Icons.cast_for_education_rounded,
                          iconColor: colors.proPurple,
                          iconBg: colors.proPurple.withValues(alpha: 0.14),
                          title: T.pick(
                            pl: 'Tablica Wykładowcy',
                            en: 'Instructor Board',
                            de: 'Dozententafel',
                            uk: 'Дошка Викладача',
                          ),
                          semanticLabel:
                              T.t('Tryb Wykładowcy / Rzutnik 16:9'),
                          badgeLabel: '16:9',
                          badgeColor: colors.proPurple,
                          badgeBg: colors.proPurple.withValues(alpha: 0.14),
                          onTap: _openClassroomBoard,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          SizedBox(height: isDesktopOrTablet ? 14 : 10),
          // 2. Siatka 10 Oficjalnych Kategorii Znaków Drogowych (2 kolumny mobile, 3-5 kolumn tablet/desktop)
          GridView.builder(
            key: const Key('signs_categories_grid'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: metas.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: gridSpacing,
              mainAxisSpacing: gridSpacing,
              mainAxisExtent: cardHeight,
            ),
            itemBuilder: (context, index) {
              final meta = metas[index];
              final int count = RoadSignRepository.instance.isInitialized
                  ? RoadSignRepository.instance
                      .getSignsForCategory(meta.id)
                      .length
                  : 0;
              return _SignCategoryGridCard(
                meta: meta,
                count: count,
                isDesktopOrTablet: isDesktopOrTablet,
                onTap: () => _openCategory(meta),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSimulatorsTabBody({
    required AppColorExtension colors,
    required double uiWidth,
  }) {
    final double hPad = uiWidth * 0.045;
    return SingleChildScrollView(
      key: const Key('knowledge_simulators_tab_scroll'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _KnowledgeTabSectionHeader(
            horizontalPadding: hPad,
            title: T.pick(
              pl: 'Symulatory skrzyżowań i ściąga PoRD 2026',
              en: 'Intersection simulators & Road Code',
              de: 'Kreuzungssimulatoren & StVO',
              uk: 'Симулятори перехресть і ПДР',
            ),
            subtitle: T.pick(
              pl: 'Interaktywne narzędzia teoretyczne i taryfikator',
              en: 'Interactive theory tools and rules reference',
              de: 'Interaktive Theoriewerkzeuge und Regeln',
              uk: 'Інтерактивні теоретичні тренажери та правила',
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
            child: _KnowledgeModuleCard(
              buttonKey: const Key('knowledge_broken_priority_simulator_button'),
              icon: Icons.compare_arrows_rounded,
              iconColor: colors.primary,
              iconBg: colors.primary.withValues(alpha: 0.14),
              title: T.t('Symulator Łamanego Pierwszeństwa'),
              subtitle: T.t(
                'Animacja 2D: D-1 + T-6a, A-7 + T-6c, A-5 i rondo z tramwajem',
              ),
              badgeLabel: T.t('2D'),
              onTap: _openBrokenPrioritySimulator,
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
            child: _KnowledgeModuleCard(
              buttonKey: const Key('knowledge_intersections_button'),
              icon: Icons.alt_route_rounded,
              iconColor: colors.warning,
              iconBg: colors.warningSurface,
              title: T.t('Wykłady o Skrzyżowaniach i Pierwszeństwie'),
              subtitle: T.t(
                '8 interaktywnych schematów • Hierarchia, tramwaj i ronda',
              ),
              badgeLabel: _completedIntersectionsCount > 0
                  ? '$_completedIntersectionsCount/8'
                  : null,
              onTap: _openIntersectionsGuide,
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
            child: _KnowledgeModuleCard(
              buttonKey: const Key('knowledge_cheatsheet_button'),
              icon: Icons.calculate_outlined,
              iconColor: colors.secondary,
              iconBg: colors.secondary.withValues(alpha: 0.14),
              title: T.t('Ściąga WORD: Liczby i Przepisy'),
              subtitle: T.t(
                'Limity prędkości, kalkulator odstępu, 3-2-1 i Taryfikator 2026',
              ),
              onTap: _openCheatsheet,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPracticalTabBody({
    required AppColorExtension colors,
    required double uiWidth,
  }) {
    final double hPad = uiWidth * 0.045;
    return SingleChildScrollView(
      key: const Key('knowledge_practical_tab_scroll'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _KnowledgeTabSectionHeader(
            horizontalPadding: hPad,
            title: T.pick(
              pl: 'Plac manewrowy WORD i obsługa auta',
              en: 'WORD maneuvering yard & car checks',
              de: 'Übungsplatz & Fahrzeugtechnik',
              uk: 'Майданчик WORD і будова авто',
            ),
            subtitle: T.pick(
              pl: 'Zadanie 1 na placu, kontrolki i ewidencja jazd',
              en: 'Task 1 inspection, dashboard lights and driving log',
              de: 'Aufgabe 1, Kontrollleuchten und Fahrstundenbuch',
              uk: 'Завдання 1 на майданчику, індикатори та журнал водіння',
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
            child: _KnowledgeModuleCard(
              buttonKey: const Key('knowledge_practical_button'),
              icon: Icons.directions_car_filled_rounded,
              iconColor: colors.success,
              iconBg: colors.successSurface,
              title: T.t('Egzamin Praktyczny WORD'),
              subtitle: T.t(
                'Komora silnika (5 aut), losowanie na placu, łuk i górka',
              ),
              onTap: _openPracticalExam,
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
            child: _KnowledgeModuleCard(
              buttonKey: const Key('knowledge_lights_button'),
              icon: Icons.warning_amber_rounded,
              iconColor: colors.warning,
              iconBg: const Color(0xFF0E131B),
              customLeading: Padding(
                padding: const EdgeInsets.all(5),
                child: Image.asset(
                  'assets/kontrolki.png',
                  fit: BoxFit.contain,
                  cacheWidth: 128,
                ),
              ),
              title: T.t('Kontrolki na Desce Rozdzielczej'),
              subtitle: T.t(
                'Czerwone, żółte i zielone/niebieskie • Co robić w trasie',
              ),
              onTap: _openDashboardLights,
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
            child: _KnowledgeModuleCard(
              buttonKey: const Key('knowledge_lessons_button'),
              icon: Icons.edit_calendar_rounded,
              iconColor: colors.primary,
              iconBg: colors.primary.withValues(alpha: 0.12),
              title: T.t('Dziennik Moich Jazd'),
              subtitle: T.t(
                'Licznik godzin kursu, jazdy doszkalające, manewry i notatki',
              ),
              badgeLabel: _lessonsSummary != null
                  ? '${formatDrivingHours(_lessonsSummary!.totalHours)}/${formatDrivingHours(_lessonsSummary!.targetHours)} h'
                  : '0/30 h',
              onTap: _openLessonsTracker,
            ),
          ),
        ],
      ),
    );
  }

  static const Map<String, String> _categoryIconicSignCodes = <String, String>{
    'mandatory': 'C-5',
    'prohibition': 'B-20',
    'horizontal': 'P-10',
    'additional': 'G-3',
    'traffic_lights': 'S-1',
    'information': 'D-1',
    'warning': 'A-7',
    'complementary': 'F-10',
    'plates': 'T-6a',
    'direction': 'E-15a',
  };

  static String previewSignCodeForCategory(String categoryId) {
    return _categoryIconicSignCodes[categoryId] ?? 'A-7';
  }
}

class _SignCategoryGridCard extends StatelessWidget {
  final RoadSignCategoryMeta meta;
  final int count;
  final bool isDesktopOrTablet;
  final VoidCallback onTap;

  const _SignCategoryGridCard({
    required this.meta,
    required this.count,
    required this.isDesktopOrTablet,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final String previewCode =
        _RoadSignsHomeScreenState.previewSignCodeForCategory(meta.id);
    final RoadSignModel? repoSign = RoadSignRepository.instance.isInitialized
        ? RoadSignRepository.instance.getSignByCode(previewCode)
        : null;
    final Color countAccent = isLight
        ? meta.accentColor
        : (Color.lerp(meta.accentColor, Colors.white, 0.35) ?? meta.accentColor);
    final double previewBoxSize = isDesktopOrTablet ? 46.0 : 40.0;
    final double signSize = isDesktopOrTablet ? 36.0 : 32.0;

    return Semantics(
      key: ValueKey('sign_cat_${meta.id}'),
      container: true,
      button: true,
      label: T.t(meta.titlePl),
      value: count > 0 ? T.tf('{count} znaków', {'count': count}) : null,
      excludeSemantics: true,
      child: Material(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          mouseCursor: SystemMouseCursors.click,
          hoverColor: meta.accentColor.withValues(alpha: 0.06),
          focusColor: colors.primary.withValues(alpha: 0.12),
          highlightColor: meta.accentColor.withValues(alpha: 0.10),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktopOrTablet ? 12 : 10,
              vertical: isDesktopOrTablet ? 11 : 9,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.border),
              boxShadow: isLight ? AppColors.lightCardShadows : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: previewBoxSize,
                      height: previewBoxSize,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: colors.border.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Center(
                        child: RoadSignBadge(
                          code: previewCode,
                          category: meta.id,
                          svgOrIconType: repoSign?.svgOrIconType,
                          imageUrl: repoSign?.imageUrl ??
                              RoadSignModel.defaultPngAssetPath(previewCode),
                          officialAssetPath: repoSign?.officialAssetPath ??
                              RoadSignModel.defaultOfficialAssetPath(
                                previewCode,
                              ),
                          size: signSize,
                          showCodeLabel: false,
                        ),
                      ),
                    ),
                    if (count > 0)
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: meta.accentColor.withValues(
                              alpha: isLight ? 0.10 : 0.22,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            T.tf('{count} znaków', {'count': count}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: isDesktopOrTablet ? 11.0 : 10.5,
                              fontWeight: FontWeight.w700,
                              color: countAccent,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  T.t(meta.titlePl),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    fontSize: isDesktopOrTablet ? 14.0 : 13.0,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: colors.textPrimary,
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

class _CompactTrainingActionPill extends StatelessWidget {
  final Key buttonKey;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String semanticLabel;
  final String badgeLabel;
  final Color badgeColor;
  final Color badgeBg;
  final VoidCallback onTap;

  const _CompactTrainingActionPill({
    required this.buttonKey,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.semanticLabel,
    required this.badgeLabel,
    required this.badgeColor,
    required this.badgeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Tooltip(
      message: semanticLabel,
      child: Material(
        color: colors.card,
        borderRadius: BorderRadius.circular(14),
        child: Semantics(
          container: true,
          button: true,
          label: semanticLabel,
          value: badgeLabel,
          excludeSemantics: true,
          child: InkWell(
            key: buttonKey,
            borderRadius: BorderRadius.circular(14),
            mouseCursor: SystemMouseCursors.click,
            hoverColor: iconColor.withValues(alpha: 0.06),
            focusColor: colors.primary.withValues(alpha: 0.12),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
                boxShadow: isLight ? AppColors.lightCardShadows : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: iconColor, size: 17),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 10.0,
                        fontWeight: FontWeight.w800,
                        color: isLight
                            ? badgeColor
                            : (Color.lerp(badgeColor, Colors.white, 0.3) ??
                                badgeColor),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuizEntryCard extends StatelessWidget {
  final int bestScore;
  final VoidCallback onTap;

  const _QuizEntryCard({
    required this.bestScore,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String subtitle = T.pick(
      pl: 'Na czas • 10 pytań',
      en: 'Timed • 10 questions',
      de: 'Auf Zeit • 10 Fragen',
      uk: 'На час • 10 питань',
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.primary,
              Color.lerp(colors.primary, colors.secondary, 0.45) ??
                  colors.secondary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: colors.primary.withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Semantics(
          container: true,
          button: true,
          label: T.t('Quiz ze znaków drogowych'),
          value: bestScore > 0 ? '$subtitle, $bestScore/10' : subtitle,
          excludeSemantics: true,
          child: InkWell(
            key: const Key('signs_quiz_button'),
            borderRadius: BorderRadius.circular(16),
            mouseCursor: SystemMouseCursors.click,
            hoverColor: Colors.white.withValues(alpha: 0.08),
            focusColor: Colors.white.withValues(alpha: 0.16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.timer_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          T.t('Quiz ze znaków drogowych'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 11.2,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.90),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (bestScore > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$bestScore/10',
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 11.0,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KnowledgeTabSectionHeader extends StatelessWidget {
  final double horizontalPadding;
  final String title;
  final String subtitle;

  const _KnowledgeTabSectionHeader({
    required this.horizontalPadding,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 2, horizontalPadding, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _KnowledgeModuleCard extends StatelessWidget {
  final Key buttonKey;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Widget? customLeading;
  final String title;
  final String subtitle;
  final String? badgeLabel;
  final VoidCallback onTap;

  const _KnowledgeModuleCard({
    required this.buttonKey,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.customLeading,
    required this.title,
    required this.subtitle,
    this.badgeLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    return Material(
      color: colors.card,
      borderRadius: BorderRadius.circular(22),
      child: Semantics(
        container: true,
        button: true,
        label: title,
        value: badgeLabel != null ? '$subtitle, $badgeLabel' : subtitle,
        excludeSemantics: true,
        child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
            boxShadow: isLight ? AppColors.lightCardShadows : null,
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: customLeading ??
                    Icon(
                      icon,
                      color: iconColor,
                      size: 26,
                    ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12.2,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (badgeLabel != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: colors.successSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeLabel!,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: colors.success,
                    ),
                  ),
                ),
              ],
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: colors.textSecondary,
                size: 16,
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
