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
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wsteczny alias zachowujący pełną kompatybilność z istniejącym kodem i testami.
typedef ListaZnakow = RoadSignsListScreen;

/// Definicja pigułki szybkiego filtrowania podkategorii na [RoadSignsListScreen].
@immutable
class RoadSignSubfilterOption {
  final String id;
  final String label;
  final int count;
  final bool Function(RoadSignModel sign) matches;

  const RoadSignSubfilterOption({
    required this.id,
    required this.label,
    required this.count,
    required this.matches,
  });
}

/// Wyznacza podfiltry podkategorii znaków, gdy kategoria [categoryId] zawiera
/// więcej niż jedną rodzinę prefiksów kodów (np. `additional` -> G, U, KP, AT/BT;
/// `traffic_lights` -> S-1..S-7, S-3a..h, SB/ST).
List<RoadSignSubfilterOption> resolveRoadSignSubfilters(
  String categoryId,
  List<RoadSignModel> signs,
) {
  if (signs.length < 2) return const <RoadSignSubfilterOption>[];

  final String normalizedCat = categoryId.trim().toLowerCase();

  List<RoadSignSubfilterOption> buildFromBuckets(
    List<({String id, String label, bool Function(RoadSignModel) test})> defs,
  ) {
    final List<RoadSignSubfilterOption> nonEmpty = <RoadSignSubfilterOption>[];
    for (final def in defs) {
      final int matchedCount = signs.where(def.test).length;
      if (matchedCount > 0) {
        nonEmpty.add(
          RoadSignSubfilterOption(
            id: def.id,
            label: def.label,
            count: matchedCount,
            matches: def.test,
          ),
        );
      }
    }
    if (nonEmpty.length < 2) return const <RoadSignSubfilterOption>[];

    return <RoadSignSubfilterOption>[
      RoadSignSubfilterOption(
        id: 'all',
        label: 'Wszystkie',
        count: signs.length,
        matches: (_) => true,
      ),
      ...nonEmpty,
    ];
  }

  if (normalizedCat == 'additional') {
    return buildFromBuckets([
      (
        id: 'G',
        label: 'Kolejowe (G)',
        test: (s) => s.code.trim().toUpperCase().startsWith('G-'),
      ),
      (
        id: 'U',
        label: 'Urządzenia BRD (U)',
        test: (s) => s.code.trim().toUpperCase().startsWith('U-'),
      ),
      (
        id: 'KP',
        label: 'Policjant (KP)',
        test: (s) => s.code.trim().toUpperCase().startsWith('KP-'),
      ),
      (
        id: 'AT_BT',
        label: 'Tramwajowe (AT/BT)',
        test: (s) {
          final u = s.code.trim().toUpperCase();
          return u.startsWith('AT-') || u.startsWith('BT-');
        },
      ),
    ]);
  }

  if (normalizedCat == 'traffic_lights') {
    final RegExp directionalRegex = RegExp(r'^S-3[A-H]$', caseSensitive: false);
    return buildFromBuckets([
      (
        id: 'S_GENERAL',
        label: 'Ogólne (S-1..S-7)',
        test: (s) {
          final u = s.code.trim().toUpperCase();
          return u.startsWith('S-') && !directionalRegex.hasMatch(u);
        },
      ),
      (
        id: 'S_DIR',
        label: 'Kierunkowe (S-3a..h)',
        test: (s) => directionalRegex.hasMatch(s.code.trim()),
      ),
      (
        id: 'SB_ST',
        label: 'Autobusy i Tramwaje (SB/ST)',
        test: (s) {
          final u = s.code.trim().toUpperCase();
          return u.startsWith('SB') || u.startsWith('ST');
        },
      ),
    ]);
  }

  // Ogólna heurystyka rodzin prefiksów literowych kodów dla pozostałych kategorii.
  final RegExp prefixRegex = RegExp(r'^[A-Za-z]+');
  final Map<String, int> prefixCounts = <String, int>{};
  for (final sign in signs) {
    final Match? match = prefixRegex.firstMatch(sign.code.trim().toUpperCase());
    if (match == null) continue;
    final String prefix = match.group(0)!;
    prefixCounts[prefix] = (prefixCounts[prefix] ?? 0) + 1;
  }

  if (prefixCounts.length < 2) {
    return const <RoadSignSubfilterOption>[];
  }

  final List<String> sortedPrefixes = prefixCounts.keys.toList()..sort();
  return <RoadSignSubfilterOption>[
    RoadSignSubfilterOption(
      id: 'all',
      label: 'Wszystkie',
      count: signs.length,
      matches: (_) => true,
    ),
    for (final prefix in sortedPrefixes)
      RoadSignSubfilterOption(
        id: prefix,
        label: '$prefix-*',
        count: prefixCounts[prefix]!,
        matches: (s) {
          final Match? m = prefixRegex.firstMatch(s.code.trim().toUpperCase());
          return m?.group(0) == prefix;
        },
      ),
  ];
}

/// Ekran wyświetlający listę znaków drogowych z lokalnej bazy offline
/// (`assets/road_signs_pl.json`) wraz z wyszukiwarką i przejściem do szczegółów znaku.
class RoadSignsListScreen extends StatefulWidget {
  final String? categoryId;
  // Zachowane dla wstecznej kompatybilności wywołań.
  // ignore: non_constant_identifier_names
  final String URL;
  final String name;

  const RoadSignsListScreen({
    super.key,
    this.categoryId,
    // ignore: non_constant_identifier_names
    this.URL = '',
    required this.name,
  });

  @override
  State<RoadSignsListScreen> createState() => _RoadSignsListScreenState();
}

class _RoadSignsListScreenState extends State<RoadSignsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  late Future<List<RoadSignModel>> _signsFuture;
  String _searchQuery = '';
  String _selectedSubfilterId = 'all';
  String _licenseCode = 'B';
  int _languageIndex = 0;

  String get _resolvedCategoryKey {
    final raw = (widget.categoryId != null && widget.categoryId!.isNotEmpty)
        ? widget.categoryId!
        : widget.URL;
    return RoadSignRepository.resolveCategoryId(raw);
  }

  @override
  void initState() {
    super.initState();
    _signsFuture = _loadOfflineSigns();
  }

  @override
  void didUpdateWidget(covariant RoadSignsListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categoryId != widget.categoryId ||
        oldWidget.URL != widget.URL) {
      _selectedSubfilterId = 'all';
      _searchQuery = '';
      _searchController.clear();
      _signsFuture = _loadOfflineSigns();
    }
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

  Future<List<RoadSignModel>> _loadOfflineSigns() async {
    await RoadSignRepository.instance.ensureInitialized();
    return RoadSignRepository.instance.getSignsForCategory(_resolvedCategoryKey);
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

  void _openCategoryQuiz() {
    HapticService.mediumImpact();
    final catId = _resolvedCategoryKey;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/knowledge/quiz?category=${Uri.encodeComponent(catId)}',
        extra: RoadSignQuizRouteArgs(categoryFilter: catId),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoadSignQuizScreen(initialCategoryFilter: catId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 760.0);
    final double horizontalPadding = rawWidth >= 600 ? 20.0 : 16.0;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: T.t('Wstecz'),
          icon: Container(
            margin: const EdgeInsets.only(left: 8),
            child: const Icon(Icons.arrow_back_ios),
          ),
          onPressed: () {
            if (GoRouter.maybeOf(context)?.canPop() ?? false) {
              context.pop();
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              GoRouter.maybeOf(context)?.go('/knowledge');
            }
          },
        ),
        surfaceTintColor: colors.background,
        backgroundColor: colors.background,
        title: Text(
          T.t(widget.name),
          textAlign: TextAlign.left,
          style: AppTypography.titleLarge.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              onPressed: _openCategoryQuiz,
              icon: const Icon(Icons.quiz_outlined, size: 18),
              label: Text(T.t('Quiz')),
            ),
          ),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: FutureBuilder<List<RoadSignModel>>(
            future: _signsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: colors.primary),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      T.t('Brak znaków lub problem z połączeniem.'),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                );
              }

              final allSigns = snapshot.data ?? const <RoadSignModel>[];
              if (allSigns.isEmpty) {
                return Center(
                  child: Text(
                    T.t('Brak znaków lub problem z połączeniem.'),
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                );
              }

              final List<RoadSignSubfilterOption> subfilters =
                  resolveRoadSignSubfilters(_resolvedCategoryKey, allSigns);
              final RoadSignSubfilterOption? activeSubfilter =
                  subfilters.isEmpty
                      ? null
                      : subfilters.firstWhere(
                          (f) => f.id == _selectedSubfilterId,
                          orElse: () => subfilters.first,
                        );
              final List<RoadSignModel> subfilteredSigns =
                  activeSubfilter == null
                      ? allSigns
                      : allSigns
                          .where(activeSubfilter.matches)
                          .toList(growable: false);
              final filteredSigns = searchRoadSigns(
                subfilteredSigns,
                query: _searchQuery,
                languageIndex: _languageIndex,
              );

              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      8,
                      horizontalPadding,
                      subfilters.length > 1 ? 10 : 8,
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                      decoration: InputDecoration(
                        hintText: T.t('Szukaj po kodzie (np. A-7) lub nazwie...'),
                        hintStyle: AppTypography.bodyMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                        prefixIcon: Icon(
                          CupertinoIcons.search,
                          size: 18,
                          color: colors.textSecondary,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: T.t('Wyczyść wyszukiwanie'),
                                icon: Icon(
                                  Icons.clear,
                                  size: 18,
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
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              BorderSide(color: colors.primary, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  if (subfilters.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SingleChildScrollView(
                        key: const Key('signs_subfilter_bar'),
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        child: Row(
                          children: [
                            for (int i = 0; i < subfilters.length; i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              _SubfilterChoiceChip(
                                option: subfilters[i],
                                selected: activeSubfilter?.id == subfilters[i].id,
                                onSelected: () {
                                  HapticService.selectionClick();
                                  setState(() {
                                    _selectedSubfilterId = subfilters[i].id;
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: filteredSigns.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    T.t('Brak znaków pasujących do wyszukiwania.'),
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                  if (_searchQuery.isNotEmpty ||
                                      _selectedSubfilterId != 'all') ...[
                                    const SizedBox(height: 12),
                                    OutlinedButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _searchQuery = '';
                                          _selectedSubfilterId = 'all';
                                        });
                                      },
                                      child: Text(T.t('Pokaż wszystkie')),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              6,
                              horizontalPadding,
                              24,
                            ),
                            itemCount: filteredSigns.length,
                            physics: const BouncingScrollPhysics(),
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (BuildContext context, int index) {
                              final sign = filteredSigns[index];
                              final displayName =
                                  sign.getLocalizedName(_languageIndex);
                              final Widget signBadge = RoadSignBadge(
                                code: sign.code,
                                category: sign.category,
                                svgOrIconType: sign.svgOrIconType,
                                imageUrl: sign.imageUrl,
                                officialAssetPath: sign.officialAssetPath,
                                size: 68,
                                showCodeLabel: true,
                              );

                              return AppCard(
                                key: ValueKey('sign_list_row_${sign.code}'),
                                onTap: () => _openSignDetails(sign),
                                borderRadius: 18.0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                semanticButton: true,
                                semanticLabel: '${sign.code}, $displayName',
                                semanticValue: sign.descriptionPl,
                                excludeChildSemantics: true,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayName,
                                            style: AppTypography.titleMedium
                                                .copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: colors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            sign.descriptionPl,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                              height: 1.4,
                                              color: colors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    if (isDark)
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: signBadge,
                                      )
                                    else
                                      signBadge,
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SubfilterChoiceChip extends StatelessWidget {
  final RoadSignSubfilterOption option;
  final bool selected;
  final VoidCallback onSelected;

  const _SubfilterChoiceChip({
    required this.option,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ChoiceChip(
      key: Key('signs_subfilter_chip_${option.id}'),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(),
      backgroundColor: colors.card,
      selectedColor: colors.primary,
      side: BorderSide(
        color: selected ? colors.primary : colors.border,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            T.t(option.label),
            style: AppTypography.labelMedium.copyWith(
              color: selected ? Colors.white : colors.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white.withValues(alpha: 0.22)
                  : colors.surfaceElevated,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${option.count}',
              style: AppTypography.labelSmall.copyWith(
                color: selected ? Colors.white : colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

