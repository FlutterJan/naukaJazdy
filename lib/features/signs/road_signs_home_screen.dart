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
import 'package:nauka_jazdy/features/compendium/presentation/osk_penalty_recidivism_simulator_screen.dart';
import 'package:nauka_jazdy/features/knowledge/dashboard_lights_screen.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:nauka_jazdy/features/knowledge/intersections_guide_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_braking_distance_physics_lab_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_first_aid_interactive_trainer_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_interactive_intersection_lab_screen.dart';
import 'package:nauka_jazdy/features/practical/driving_lessons_tracker_screen.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_dashboard_warning_lights_simulator_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_maneuvering_yard_simulator_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_voice_examiner_simulator_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_word_exam_cars_guide_screen.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/broken_priority_simulator.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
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

  void _pushRouteOrScreen(String route, WidgetBuilder fallbackBuilder) {
    HapticService.mediumImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: fallbackBuilder),
      );
    }
  }

  void _openIntersectionLab30() {
    _pushRouteOrScreen(
      '/osk/intersection-lab',
      (_) => const OskInteractiveIntersectionLabScreen(),
    );
  }

  void _openBrokenPrioritySimulator() {
    HapticService.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const BrokenPrioritySimulatorScreen(),
      ),
    );
  }

  void _openBrakingLab() {
    _pushRouteOrScreen(
      '/osk/braking-lab',
      (_) => const OskBrakingDistancePhysicsLabScreen(),
    );
  }

  void _openPenaltySimulator() {
    _pushRouteOrScreen(
      '/compendium/penalty-simulator',
      (_) => const OskPenaltyRecidivismSimulatorScreen(),
    );
  }

  void _openFirstAidTrainer() {
    _pushRouteOrScreen(
      '/osk/first-aid',
      (_) => const OskFirstAidInteractiveTrainerScreen(),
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

  void _openYardSimulator() {
    _pushRouteOrScreen(
      '/osk/yard-simulator',
      (_) => const OskManeuveringYardSimulatorScreen(),
    );
  }

  void _openVoiceExaminer() {
    _pushRouteOrScreen(
      '/osk/voice-examiner',
      (_) => const OskVoiceExaminerSimulatorScreen(),
    );
  }

  void _openWordCarsGuide() {
    _pushRouteOrScreen(
      '/osk/word-cars',
      (_) => const OskWordExamCarsGuideScreen(),
    );
  }

  void _openCockpit32Lights() {
    _pushRouteOrScreen(
      '/osk/dashboard-lights',
      (_) => const OskDashboardWarningLightsSimulatorScreen(),
    );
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
        surfaceTintColor: Colors.transparent,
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
              // 1. Nawigacja segmentowa 3 logicznych widoków (/knowledge)
              Padding(
                padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 8),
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
                child: switch (_selectedTabIndex) {
                  1 => _buildSimulatorsTabBody(
                      colors: colors,
                      rawWidth: rawWidth,
                      horizontalPadding: hPad,
                    ),
                  2 => _buildPracticalTabBody(
                      colors: colors,
                      rawWidth: rawWidth,
                      horizontalPadding: hPad,
                    ),
                  _ => _buildSignsTabBody(
                      colors: colors,
                      rawWidth: rawWidth,
                      uiWidth: uiWidth,
                      horizontalPadding: hPad,
                      isSearching: isSearching,
                      searchResults: searchResults,
                    ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSignsTabBody({
    required AppColorExtension colors,
    required double rawWidth,
    required double uiWidth,
    required double horizontalPadding,
    required bool isSearching,
    required List<RoadSignModel> searchResults,
  }) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 8),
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
        Expanded(
          child: isSearching
              ? _buildSearchResultsList(
                  colors: colors,
                  uiWidth: math.min(uiWidth, 760.0),
                  results: searchResults,
                )
              : _buildSignsCatalogTabBody(
                  colors: colors,
                  rawWidth: rawWidth,
                  horizontalPadding: horizontalPadding,
                ),
        ),
      ],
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
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final sign = results[index];
              final categoryMeta = getCategoryMeta(sign.category);
              final displayName = sign.getLocalizedName(_languageIndex);
              final bool isDark =
                  Theme.of(context).brightness == Brightness.dark;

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
                                color: isDark
                                    ? colors.surfaceElevated
                                    : Colors.white,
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
                                      style: AppTypography.labelMedium.copyWith(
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
                                      color: colors.textCaption,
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
    required double rawWidth,
    required double horizontalPadding,
  }) {
    final bool isTwoColumns = rawWidth >= 720;

    final List<_SimulatorToolItem> intersectionTools = <_SimulatorToolItem>[
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_intersection_lab_30_button'),
        icon: Icons.directions_rounded,
        accentColor: colors.primary,
        title: T.pick(
          pl: 'Laboratorium 30 Skrzyżowań WORD 2D',
          en: '30 WORD Intersections 2D Lab',
          de: '30 Kreuzungen 2D-Labor',
          uk: 'Лабораторія 30 перехресть WORD 2D',
        ),
        subtitle: T.pick(
          pl: '5 poziomów PoRD 2026: klikalna kolejność przejazdu, animacje kolizji i AI Instruktor',
          en: '5 traffic law levels: clickable crossing order, collision 2D and AI Instructor',
          de: '5 StVO-Stufen: klickbare Vorfahrt, Kollisions-2D und KI-Fahrlehrer',
          uk: '5 рівнів ПДР: клікабельна черговість, колізії 2D та AI-інструктор',
        ),
        badgeLabel: T.pick(
          pl: '30 scen 2D',
          en: '30 2D scenes',
          de: '30 2D-Szenen',
          uk: '30 сцен 2D',
        ),
        onTap: _openIntersectionLab30,
      ),
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_broken_priority_simulator_button'),
        icon: Icons.compare_arrows_rounded,
        accentColor: colors.proPurple,
        title: T.pick(
          pl: 'Symulator Łamanego Pierwszeństwa 2D',
          en: 'Broken Priority 2D Simulator',
          de: 'Abknickende Vorfahrt 2D-Simulator',
          uk: 'Симулятор ламаної головної дороги 2D',
        ),
        subtitle: T.pick(
          pl: 'Animacja 2D: D-1 + T-6a, A-7 + T-6c, A-5 i rondo z tramwajem',
          en: '2D animation: D-1 + T-6a, A-7 + T-6c, A-5 and tram roundabout',
          de: '2D-Animation: D-1 + T-6a, A-7 + T-6c, A-5 und Kreisverkehr mit Tram',
          uk: '2D-анімація: D-1 + T-6a, A-7 + T-6c, A-5 і коло з трамваєм',
        ),
        badgeLabel: '2D',
        onTap: _openBrokenPrioritySimulator,
      ),
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_intersections_button'),
        icon: Icons.alt_route_rounded,
        accentColor: colors.warning,
        title: T.pick(
          pl: 'Wykłady o Skrzyżowaniach i Pierwszeństwie (8 schematów)',
          en: 'Intersections & Priority Lectures (8 diagrams)',
          de: 'Kreuzungen & Vorfahrt (8 Schemata)',
          uk: 'Лекції про перехрестя та пріоритет (8 схем)',
        ),
        subtitle: T.pick(
          pl: '8 interaktywnych schematów • Hierarchia dyrektyw, tramwaj, rower i ronda',
          en: '8 interactive diagrams • Hierarchy, trams, cyclists and roundabouts',
          de: '8 interaktive Schemata • Hierarchie, Straßenbahn, Radfahrer und Kreisel',
          uk: '8 інтерактивних схем • Ієрархія, трамвай, велосипедист і кола',
        ),
        badgeLabel: _completedIntersectionsCount > 0
            ? '$_completedIntersectionsCount/8'
            : T.pick(
                pl: '8 schematów',
                en: '8 diagrams',
                de: '8 Schemata',
                uk: '8 схем',
              ),
        onTap: _openIntersectionsGuide,
      ),
    ];

    final List<_SimulatorToolItem> rulesPhysicsFirstAidTools = <_SimulatorToolItem>[
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_cheatsheet_button'),
        icon: Icons.calculate_outlined,
        accentColor: colors.secondary,
        title: T.pick(
          pl: 'Ściąga WORD: Liczby, Limity Prędkości i Przepisy 2026',
          en: 'WORD Cheat Sheet: Speed Limits & 2026 Rules',
          de: 'Spickzettel: Tempolimits & Regeln 2026',
          uk: 'Шпаргалка WORD: Ліміти швидкості та правила 2026',
        ),
        subtitle: T.pick(
          pl: '8 profili prędkości, trójkąt Art. 50, zakazy Art. 49, alkohol i badania 3-2-1',
          en: '8 speed profiles, warning triangle, parking bans, alcohol & 3-2-1 rules',
          de: '8 Tempolimits, Warndreieck, Parkverbote, Alkohol & 3-2-1-Regeln',
          uk: '8 профілів швидкості, трикутник, заборони, алкоголь і правила 3-2-1',
        ),
        badgeLabel: 'PoRD 2026',
        onTap: _openCheatsheet,
      ),
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_braking_lab_button'),
        icon: Icons.speed_rounded,
        accentColor: colors.primary,
        title: T.pick(
          pl: 'Symulator Fizyki Drogi Hamowania i Zatrzymania',
          en: 'Braking & Stopping Distance Physics Lab',
          de: 'Bremsweg- & Anhalteweg-Physiklabor',
          uk: 'Симулятор фізики гальмівного шляху та зупинки',
        ),
        subtitle: T.pick(
          pl: 'Suwak prędkości, czas reakcji, 4 nawierzchnie i przejścia 30/50/100 m',
          en: 'Speed slider, reaction time, 4 road surfaces & 30/50/100 m targets',
          de: 'Temposchieber, Reaktionszeit, 4 Beläge & 30/50/100 m-Vergleich',
          uk: 'Повзунок швидкості, час реакції, 4 покриття і відстані 30/50/100 м',
        ),
        badgeLabel: T.pick(
          pl: 'Fizyka 2D',
          en: '2D Physics',
          de: '2D-Physik',
          uk: 'Фізика 2D',
        ),
        onTap: _openBrakingLab,
      ),
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_penalty_simulator_button'),
        icon: Icons.gavel_rounded,
        accentColor: colors.error,
        title: T.pick(
          pl: 'Kalkulator Punktów Karnych, Mandatów i Recydywy 2026',
          en: '2026 Penalty Points, Fines & Recidivism Calculator',
          de: '2026 Bußgeld-, Punkte- & Wiederholungsrechner',
          uk: 'Калькулятор штрафних балів, штрафів і рецидиву 2026',
        ),
        subtitle: T.pick(
          pl: 'Taryfikator 2x recydywa, zatrzymanie prawa jazdy >50 km/h i limit 20 pkt',
          en: '2x recidivism fines, >50 km/h license suspension & 20-pt rookie cap',
          de: '2x Wiederholungsstrafe, >50 km/h Fahrverbot & 20-Pkt-Limit',
          uk: '2x рецидив, вилучення прав >50 км/год і ліміт 20 балів',
        ),
        badgeLabel: T.pick(
          pl: '2x Recydywa',
          en: '2x Recidivism',
          de: '2x Rückfall',
          uk: '2x Рецидив',
        ),
        onTap: _openPenaltySimulator,
      ),
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_first_aid_trainer_button'),
        icon: Icons.medical_services_rounded,
        accentColor: colors.success,
        title: T.pick(
          pl: 'Interaktywny Trener Pierwszej Pomocy (Metronom RKO 30:2 & AED)',
          en: 'Interactive First Aid Trainer (CPR 30:2 Metronome & AED)',
          de: 'Interaktiver Erste-Hilfe-Trainer (HLW 30:2 & AED)',
          uk: 'Інтерактивний тренажер першої допомоги (СЛР 30:2 і АЗД)',
        ),
        subtitle: T.pick(
          pl: 'Metronom RKO 110 BPM, elektrody AED na tułowiu i 7 scenariuszy wypadków',
          en: '110 BPM CPR metronome, AED pad placement & 7 crash scenarios',
          de: '110 BPM HLW-Metronom, AED-Elektroden & 7 Unfallszenarien',
          uk: 'Метроном СЛР 110 BPM, електроди АЗД і 7 сценаріїв ДТП',
        ),
        badgeLabel: 'RKO 30:2',
        onTap: _openFirstAidTrainer,
      ),
    ];

    return SingleChildScrollView(
      key: const Key('knowledge_simulators_tab_scroll'),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        4,
        horizontalPadding,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SimulatorSectionHeader(
            key: const Key('knowledge_simulators_intersections_section'),
            icon: Icons.alt_route_rounded,
            accentColor: colors.primary,
            title: T.pick(
              pl: 'Skrzyżowania i Pierwszeństwo',
              en: 'Intersections & Priority',
              de: 'Kreuzungen & Vorfahrt',
              uk: 'Перехрестя та пріоритет',
            ),
            subtitle: T.pick(
              pl: 'Interaktywne symulacje 2D kolejności przejazdu oraz schematy WORD',
              en: 'Interactive 2D right-of-way simulations and WORD diagrams',
              de: 'Interaktive 2D-Vorfahrtssimulationen und Prüfungsschemata',
              uk: 'Інтерактивні 2D-симуляції черговості проїзду та схеми WORD',
            ),
            countLabel: '${intersectionTools.length}',
          ),
          const SizedBox(height: 10),
          _SimulatorCardsGrid(
            items: intersectionTools,
            isTwoColumns: isTwoColumns,
          ),
          const SizedBox(height: 20),
          _SimulatorSectionHeader(
            key: const Key('knowledge_simulators_rules_section'),
            icon: Icons.tune_rounded,
            accentColor: colors.secondary,
            title: T.pick(
              pl: 'Przepisy, Fizyka i Ratownictwo',
              en: 'Traffic Law, Physics & First Aid',
              de: 'Verkehrsrecht, Physik & Erste Hilfe',
              uk: 'ПДР, фізика та перша допомога',
            ),
            subtitle: T.pick(
              pl: 'Ściąga PoRD 2026, symulator drogi hamowania, taryfikator i RKO/AED',
              en: '2026 highway code, braking physics, fine calculator and CPR/AED',
              de: 'StVO 2026, Bremsphysik, Bußgeldrechner und Erste Hilfe',
              uk: 'Шпаргалка ПДР 2026, фізика гальмування, штрафи та СЛР/АЗД',
            ),
            countLabel: '${rulesPhysicsFirstAidTools.length}',
          ),
          const SizedBox(height: 10),
          _SimulatorCardsGrid(
            items: rulesPhysicsFirstAidTools,
            isTwoColumns: isTwoColumns,
          ),
        ],
      ),
    );
  }

  Widget _buildPracticalTabBody({
    required AppColorExtension colors,
    required double rawWidth,
    required double horizontalPadding,
  }) {
    final bool isTwoColumns = rawWidth >= 720;
    final String lessonsBadge = _lessonsSummary != null
        ? '${formatDrivingHours(_lessonsSummary!.totalHours)}/${formatDrivingHours(_lessonsSummary!.targetHours)} h'
        : '0/30 h';

    final List<_SimulatorToolItem> yardAndExamTools = <_SimulatorToolItem>[
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_practical_button'),
        icon: Icons.directions_car_filled_rounded,
        accentColor: colors.success,
        title: T.pick(
          pl: 'Egzamin Praktyczny WORD — Pod Maską i Światła',
          en: 'WORD Practical Exam — Under Hood & Lights',
          de: 'Praktische Prüfung — Motorraum & Lichter',
          uk: 'Практичний іспит WORD — Під капотом і світло',
        ),
        subtitle: T.pick(
          pl: 'Zadanie 1 na placu: płyny pod maską, 9 świateł zewnętrznych, łuk i górka',
          en: 'Task 1 check: fluids under hood, 9 exterior lights, arch & hill start',
          de: 'Aufgabe 1: Flüssigkeiten, 9 Außenlichter, Bogen & Berganfahrt',
          uk: 'Завдання 1: рідини під капотом, 9 вогнів, дуга та естакада',
        ),
        badgeLabel: T.pick(
          pl: 'Zadanie 1',
          en: 'Task 1',
          de: 'Aufgabe 1',
          uk: 'Завдання 1',
        ),
        onTap: _openPracticalExam,
      ),
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_yard_simulator_button'),
        icon: Icons.grid_view_rounded,
        accentColor: colors.primary,
        title: T.pick(
          pl: 'Symulator Placu Manewrowego 2D (Łuk, Górka i 3 Parkowania)',
          en: '2D Maneuvering Yard Simulator (Arch, Hill & 3 Parkings)',
          de: '2D-Übungsplatz-Simulator (Bogen, Berg & 3 Parkarten)',
          uk: 'Симулятор майданчика 2D (Дуга, гірка та 3 паркування)',
        ),
        subtitle: T.pick(
          pl: 'Łuk 2D, ruszanie na wzniesieniu 0,2 m, 3 parkowania z lusterkami i 12 błędów',
          en: '2D arch, 0.2 m hill start, 3 parking modes with mirrors & 12 mistakes',
          de: '2D-Bogen, 0,2 m Berganfahrt, 3 Parkarten mit Spiegeln & 12 Fehler',
          uk: 'Дуга 2D, старт на підйомі 0,2 м, 3 паркування і 12 помилок',
        ),
        badgeLabel: T.pick(
          pl: 'Plac 2D',
          en: '2D Yard',
          de: '2D Platz',
          uk: 'Майданчик 2D',
        ),
        onTap: _openYardSimulator,
      ),
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_voice_examiner_button'),
        icon: Icons.record_voice_over_rounded,
        accentColor: colors.proPurple,
        title: T.pick(
          pl: 'AI Egzaminator Głosowy na Placu Manewrowym (5 min)',
          en: 'AI Voice Examiner on Maneuvering Yard (5 min)',
          de: 'KI-Sprachprüfer auf dem Übungsplatz (5 Min.)',
          uk: 'AI Голосовий екзаменатор на майданчику (5 хв)',
        ),
        subtitle: T.pick(
          pl: 'Komendy głosowe TTS, 1 z 5 płynów, 1 z 9 świateł i werdykt WORD',
          en: 'TTS voice prompts, 1 of 5 fluids, 1 of 9 lights and WORD verdict',
          de: 'TTS-Kommandos, 1 von 5 Flüssigkeiten, 1 von 9 Lichtern & Urteil',
          uk: 'Голосові команди TTS, 1 з 5 рідин, 1 з 9 вогнів і вердикт WORD',
        ),
        badgeLabel: T.pick(
          pl: '5 min AI',
          en: '5 min AI',
          de: '5 Min. KI',
          uk: '5 хв AI',
        ),
        onTap: _openVoiceExaminer,
      ),
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_word_cars_button'),
        icon: Icons.garage_rounded,
        accentColor: colors.warning,
        title: T.pick(
          pl: 'Atlas 5 Samochodów Egzaminacyjnych WORD w Polsce',
          en: 'Atlas of 5 Official WORD Exam Cars in Poland',
          de: 'Atlas der 5 offiziellen Prüfungsautos in Polen',
          uk: 'Атлас 5 екзаменаційних авто WORD у Польщі',
        ),
        subtitle: T.pick(
          pl: 'Komora silnika 1:1, kolory korków, maska, sprzęgło, bieg R i miasta WORD',
          en: '1:1 engine bay, cap colors, hood latch, clutch, reverse gear & cities',
          de: '1:1 Motorraum, Deckelfarben, Haube, Kupplung, Rückwärtsgang & Städte',
          uk: 'Моторний відсік 1:1, кольори кришок, капот, зчеплення та міста WORD',
        ),
        badgeLabel: T.pick(
          pl: '5 aut WORD',
          en: '5 WORD cars',
          de: '5 Autos',
          uk: '5 авто WORD',
        ),
        onTap: _openWordCarsGuide,
      ),
    ];

    final List<_SimulatorToolItem> cockpitAndLogTools = <_SimulatorToolItem>[
      _SimulatorToolItem(
        buttonKey: const Key('knowledge_cockpit_32_lights_button'),
        icon: Icons.warning_amber_rounded,
        accentColor: colors.error,
        title: T.pick(
          pl: 'Wirtualny Kokpit WORD — Symulator 32 Kontrolek + Quiz',
          en: 'WORD Virtual Cockpit — 32 Warning Lights Simulator + Quiz',
          de: 'Virtuelles Cockpit — 32 Kontrollleuchten-Simulator + Quiz',
          uk: 'Віртуальний кокпіт WORD — Симулятор 32 індикаторів + Квіз',
        ),
        subtitle: T.pick(
          pl: '10 czerwonych, 14 żółtych i 8 zielonych/niebieskich kontrolek + test 10 pytań',
          en: '10 red, 14 amber & 8 green/blue dashboard lights + 10-question quiz',
          de: '10 rote, 14 gelbe & 8 grüne/blaue Leuchten + 10-Fragen-Quiz',
          uk: '10 червоних, 14 жовтих та 8 зелених/синіх індикаторів + тест',
        ),
        badgeLabel: T.pick(
          pl: '32 kontrolki',
          en: '32 lights',
          de: '32 Leuchten',
          uk: '32 індикатори',
        ),
        onTap: _openCockpit32Lights,
        secondaryActionKey: const Key('knowledge_lights_button'),
        secondaryActionLabel: T.pick(
          pl: 'Katalog opisowy (3 grupy)',
          en: 'Color reference guide',
          de: 'Farbkatalog öffnen',
          uk: 'Описовий каталог (3 групи)',
        ),
        secondaryActionIcon: Icons.menu_book_rounded,
        onSecondaryActionTap: _openDashboardLights,
      ),
      _SimulatorToolItem(
        outerKey: const Key('knowledge_lessons_button'),
        buttonKey: const Key('knowledge_lessons_tracker_button'),
        icon: Icons.edit_calendar_rounded,
        accentColor: colors.secondary,
        title: T.pick(
          pl: 'Dziennik 30 Godzin Jazd Praktycznych i 20 Zadań WORD',
          en: '30h Practical Driving Log & 20 WORD Maneuvers',
          de: '30h Fahrstundenbuch & 20 Prüfungsaufgaben',
          uk: 'Щоденник 30 годин водіння та 20 завдань WORD',
        ),
        subtitle: T.pick(
          pl: 'Ewidencja godzin kursu, karta 20 obowiązkowych zadań WORD i notatki',
          en: 'Course hours tracker, 20 mandatory WORD maneuvers card & notes',
          de: 'Stundenzähler, 20 Pflichtaufgaben & Fahrlehrer-Notizen',
          uk: 'Облік годин курсу, карта 20 завдань WORD та нотатки',
        ),
        badgeLabel: lessonsBadge,
        onTap: _openLessonsTracker,
      ),
    ];

    return SingleChildScrollView(
      key: const Key('knowledge_practical_tab_scroll'),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        4,
        horizontalPadding,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SimulatorSectionHeader(
            key: const Key('knowledge_practical_maneuvers_section'),
            icon: Icons.directions_car_filled_rounded,
            accentColor: colors.success,
            title: T.pick(
              pl: 'Plac Manewrowy WORD i Obsługa Auta',
              en: 'WORD Maneuvering Yard & Vehicle Checks',
              de: 'Übungsplatz & Fahrzeugtechnik',
              uk: 'Майданчик WORD і будова авто',
            ),
            subtitle: T.pick(
              pl: 'Zadanie 1 pod maską, symulator łuku i parkowań, AI egzaminator i 5 aut',
              en: 'Task 1 inspection, 2D arch & parking simulator, AI examiner and 5 cars',
              de: 'Aufgabe 1, 2D-Übungsplatz, KI-Prüfer und 5 Prüfungsautos',
              uk: 'Завдання 1 під капотом, симулятор 2D, AI-екзаменатор і 5 авто',
            ),
            countLabel: '${yardAndExamTools.length}',
          ),
          const SizedBox(height: 10),
          _SimulatorCardsGrid(
            items: yardAndExamTools,
            isTwoColumns: isTwoColumns,
          ),
          const SizedBox(height: 20),
          _SimulatorSectionHeader(
            key: const Key('knowledge_practical_cockpit_section'),
            icon: Icons.speed_rounded,
            accentColor: colors.secondary,
            title: T.pick(
              pl: 'Kokpit Pojazdu i Dziennik 30h Jazd',
              en: 'Vehicle Cockpit & 30h Driving Log',
              de: 'Cockpit & 30h Fahrstundenbuch',
              uk: 'Кокпіт авто та щоденник 30 год водіння',
            ),
            subtitle: T.pick(
              pl: 'Wirtualny kokpit 32 kontrolek, katalog opisowy i postęp 20 zadań WORD',
              en: '32 warning lights cockpit, reference guide and 20 WORD tasks tracker',
              de: '32 Kontrollleuchten, Katalog und Fortschritt der 20 Aufgaben',
              uk: 'Віртуальний кокпіт 32 індикаторів, каталог і прогрес 20 завдань',
            ),
            countLabel: '${cockpitAndLogTools.length}',
          ),
          const SizedBox(height: 10),
          _SimulatorCardsGrid(
            items: cockpitAndLogTools,
            isTwoColumns: isTwoColumns,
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
                        color: isLight ? Colors.white : colors.surfaceElevated,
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
                    Flexible(
                      child: SizedBox(
                        height: 32,
                        child: Align(
                          alignment: Alignment.topRight,
                          child: count > 0
                              ? Container(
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
                                      fontSize:
                                          isDesktopOrTablet ? 11.0 : 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: countAccent,
                                    ),
                                  ),
                                )
                              : Container(
                                  width: 58,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceElevated,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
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
                      style: AppTypography.labelMedium.copyWith(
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
                          style: AppTypography.bodySmall.copyWith(
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.92),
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
                        style: AppTypography.labelMedium.copyWith(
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

@immutable
class _SimulatorToolItem {
  final Key? outerKey;
  final Key buttonKey;
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final VoidCallback onTap;
  final Key? secondaryActionKey;
  final String? secondaryActionLabel;
  final IconData? secondaryActionIcon;
  final VoidCallback? onSecondaryActionTap;

  const _SimulatorToolItem({
    this.outerKey,
    required this.buttonKey,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.onTap,
    this.secondaryActionKey,
    this.secondaryActionLabel,
    this.secondaryActionIcon,
    this.onSecondaryActionTap,
  });
}

class _SimulatorSectionHeader extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String countLabel;

  const _SimulatorSectionHeader({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.countLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: isDark ? 0.20 : 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: accentColor.withValues(alpha: isDark ? 0.34 : 0.22),
            ),
          ),
          child: Icon(icon, size: 18, color: accentColor),
        ),
        const SizedBox(width: 10),
        Expanded(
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
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textCaption,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isDark ? colors.surfaceElevated : colors.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.border),
          ),
          child: Text(
            countLabel,
            style: AppTypography.labelMedium.copyWith(
              color: colors.textCaption,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _SimulatorCardsGrid extends StatelessWidget {
  final List<_SimulatorToolItem> items;
  final bool isTwoColumns;

  const _SimulatorCardsGrid({
    required this.items,
    required this.isTwoColumns,
  });

  Widget _buildCard(_SimulatorToolItem item) {
    final card = _SimulatorToolCard(item: item);
    if (item.outerKey == null) return card;
    return KeyedSubtree(key: item.outerKey, child: card);
  }

  @override
  Widget build(BuildContext context) {
    if (!isTwoColumns) {
      return Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildCard(items[i]),
          ],
        ],
      );
    }

    final int rowCount = (items.length / 2).ceil();
    return Column(
      children: [
        for (int row = 0; row < rowCount; row++) ...[
          if (row > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildCard(items[row * 2]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: (row * 2 + 1) < items.length
                      ? _buildCard(items[row * 2 + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SimulatorToolCard extends StatelessWidget {
  final _SimulatorToolItem item;

  const _SimulatorToolCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    final Color iconBgColor = item.accentColor.withValues(
      alpha: isDark ? 0.18 : 0.11,
    );
    final Color iconBorderColor = item.accentColor.withValues(
      alpha: isDark ? 0.34 : 0.22,
    );
    final Color badgeBgColor = item.accentColor.withValues(
      alpha: isDark ? 0.20 : 0.10,
    );
    final Color badgeTextColor = isDark
        ? (Color.lerp(item.accentColor, Colors.white, 0.30) ?? item.accentColor)
        : _accessibleSignTextAccent(colors, item.accentColor);

    final bool hasSecondaryAction = item.secondaryActionKey != null &&
        item.secondaryActionLabel != null &&
        item.onSecondaryActionTap != null;

    final Widget mainContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: iconBorderColor),
            ),
            child: Icon(
              item.icon,
              size: 22,
              color: item.accentColor,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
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
                        color: badgeBgColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.badgeLabel,
                        style: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.w800,
                          color: badgeTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  item.subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textCaption,
                    fontSize: 12.2,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );

    if (!hasSecondaryAction) {
      return AppCard(
        key: item.buttonKey,
        onTap: item.onTap,
        borderRadius: 18,
        pressedScale: reduceMotion ? 1.0 : 0.985,
        borderColor: colors.border,
        padding: const EdgeInsets.all(15),
        semanticButton: true,
        semanticLabel: '${item.title}, ${item.badgeLabel}',
        semanticHint: item.subtitle,
        excludeChildSemantics: true,
        child: mainContent,
      );
    }

    return AppCard(
      borderRadius: 18,
      borderColor: colors.border,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            button: true,
            label: '${item.title}, ${item.badgeLabel}',
            hint: item.subtitle,
            excludeSemantics: true,
            child: InkWell(
              key: item.buttonKey,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              hoverColor: isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : AppColors.lightSurfaceHover.withValues(alpha: 0.45),
              splashColor: colors.primary.withValues(alpha: 0.08),
              highlightColor: colors.primary.withValues(alpha: 0.04),
              onTap: () {
                HapticService.lightImpact();
                item.onTap();
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 10),
                child: mainContent,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(72, 0, 15, 15),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Material(
                color: isDark ? colors.surfaceElevated : colors.background,
                borderRadius: BorderRadius.circular(10),
                child: Semantics(
                  container: true,
                  button: true,
                  label: item.secondaryActionLabel!,
                  excludeSemantics: true,
                  child: InkWell(
                    key: item.secondaryActionKey,
                    borderRadius: BorderRadius.circular(10),
                    mouseCursor: SystemMouseCursors.click,
                    hoverColor: colors.primary.withValues(alpha: 0.08),
                    focusColor: colors.primary.withValues(alpha: 0.14),
                    onTap: () {
                      HapticService.lightImpact();
                      item.onSecondaryActionTap?.call();
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.secondaryActionIcon ??
                                  Icons.open_in_new_rounded,
                              size: 14,
                              color: colors.primaryText,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                item.secondaryActionLabel!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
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
            ),
          ),
        ],
      ),
    );
  }
}

Color _accessibleSignTextAccent(AppColorExtension colors, Color accent) {
  if (accent == colors.primary) return colors.primaryText;
  if (accent == colors.success) return colors.successText;
  if (accent == colors.warning) return colors.warningText;
  if (accent == colors.secondary) return colors.secondaryText;
  return accent;
}
