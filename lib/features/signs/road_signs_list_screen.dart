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
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wsteczny alias zachowujący pełną kompatybilność z istniejącym kodem i testami.
typedef ListaZnakow = RoadSignsListScreen;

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
  late final Future<List<RoadSignModel>> _signsFuture;
  String _searchQuery = '';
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
    final double rawWidth = MediaQuery.of(context).size.width;
    final double rawHeight = MediaQuery.of(context).size.height;
    final double uiWidth = math.min(rawWidth, 600.0);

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
            fontWeight: FontWeight.w600,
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
              final filteredSigns = searchRoadSigns(
                allSigns,
                query: _searchQuery,
                languageIndex: _languageIndex,
              );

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

              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      uiWidth * 0.042,
                      8,
                      uiWidth * 0.042,
                      8,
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
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide:
                              BorderSide(color: colors.primary, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filteredSigns.isEmpty
                        ? Center(
                            child: Text(
                              T.t('Brak znaków pasujących do wyszukiwania.'),
                              style: AppTypography.bodyMedium.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.symmetric(
                              vertical: rawHeight * 0.01,
                            ),
                            itemCount: filteredSigns.length,
                            physics: const BouncingScrollPhysics(),
                            itemBuilder: (BuildContext context, int index) {
                              final sign = filteredSigns[index];
                              final displayName =
                                  sign.getLocalizedName(_languageIndex);

                              return Container(
                                key: ValueKey('sign_list_row_${sign.code}'),
                                margin: EdgeInsets.symmetric(
                                  horizontal: uiWidth * 0.042,
                                  vertical: uiWidth * 0.018,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.card,
                                  borderRadius: BorderRadius.circular(22.0),
                                  border: Border.all(color: colors.border),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Semantics(
                                  container: true,
                                  button: true,
                                  label: '${sign.code}, $displayName',
                                  value: sign.descriptionPl,
                                  excludeSemantics: true,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(22.0),
                                      onTap: () => _openSignDetails(sign),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 14,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    displayName,
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontFamily: 'Inter',
                                                      color: colors.textPrimary,
                                                      fontSize: uiWidth * 0.042,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    sign.descriptionPl,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      fontFamily: 'Inter',
                                                      height: 1.35,
                                                      color:
                                                          colors.textSecondary,
                                                      fontSize: uiWidth * 0.032,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            RoadSignBadge(
                                              code: sign.code,
                                              category: sign.category,
                                              svgOrIconType: sign.svgOrIconType,
                                              imageUrl: sign.imageUrl,
                                              officialAssetPath:
                                                  sign.officialAssetPath,
                                              size: uiWidth * 0.17,
                                              showCodeLabel: true,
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
            },
          ),
        ),
      ),
    );
  }
}

