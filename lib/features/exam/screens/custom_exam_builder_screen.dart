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
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Identyfikatory gotowych presetów 1-Click w Kreatorze Egzaminu Celowanego.
enum CustomExamPresetId {
  threePointKillers,
  intersectionsAndSignals,
  signsMastery,
  fastSprint8Min,
}

/// Metadane jednego z 22 działów tematycznych używanych w Kreatorze Egzaminu Celowanego.
@immutable
class CustomExamThematicCategory {
  final int index;
  final String title;
  final IconData icon;
  final Color color;

  const CustomExamThematicCategory({
    required this.index,
    required this.title,
    required this.icon,
    required this.color,
  });
}

/// Definicja wszystkich 22 działów tematycznych (indeksy `0..21` zgodne z `1..22.csv`).
const List<CustomExamThematicCategory> kCustomExamThematicCategories = [
  CustomExamThematicCategory(
    index: 0,
    title: 'Znaki ostrzegawcze',
    icon: Icons.warning_amber_rounded,
    color: Color(0xFFF59E0B),
  ),
  CustomExamThematicCategory(
    index: 1,
    title: 'Znaki zakazu',
    icon: Icons.block_rounded,
    color: Color(0xFFEF4444),
  ),
  CustomExamThematicCategory(
    index: 2,
    title: 'Znaki nakazu',
    icon: Icons.arrow_circle_up_rounded,
    color: Color(0xFF2563EB),
  ),
  CustomExamThematicCategory(
    index: 3,
    title: 'Znaki informacyjne',
    icon: Icons.info_rounded,
    color: Color(0xFF0EA5E9),
  ),
  CustomExamThematicCategory(
    index: 4,
    title: 'Znaki poziome',
    icon: Icons.edit_road_rounded,
    color: Color(0xFF6366F1),
  ),
  CustomExamThematicCategory(
    index: 5,
    title: 'Sygnalizacja świetlna',
    icon: Icons.traffic_rounded,
    color: Color(0xFF10B981),
  ),
  CustomExamThematicCategory(
    index: 6,
    title: 'Sygnały dawane przez osoby uprawnione',
    icon: Icons.local_police_rounded,
    color: Color(0xFF4F46E5),
  ),
  CustomExamThematicCategory(
    index: 7,
    title: 'Pierwszeństwo przejazdu',
    icon: Icons.fork_right_rounded,
    color: Color(0xFF2563EB),
  ),
  CustomExamThematicCategory(
    index: 8,
    title: 'Prędkość i hamowanie',
    icon: Icons.speed_rounded,
    color: Color(0xFFF97316),
  ),
  CustomExamThematicCategory(
    index: 9,
    title:
        'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)',
    icon: Icons.swap_horiz_rounded,
    color: Color(0xFF0EA5E9),
  ),
  CustomExamThematicCategory(
    index: 10,
    title: 'Zatrzymanie i postój',
    icon: Icons.local_parking_rounded,
    color: Color(0xFF2563EB),
  ),
  CustomExamThematicCategory(
    index: 11,
    title: 'Zachowanie wobec pieszych i rowerzystów',
    icon: Icons.directions_walk_rounded,
    color: Color(0xFF10B981),
  ),
  CustomExamThematicCategory(
    index: 12,
    title: 'Włączanie się do ruchu',
    icon: Icons.merge_rounded,
    color: Color(0xFF06B6D4),
  ),
  CustomExamThematicCategory(
    index: 13,
    title: 'Używanie świateł i sygnałów dźwiękowych',
    icon: Icons.light_mode_rounded,
    color: Color(0xFFF59E0B),
  ),
  CustomExamThematicCategory(
    index: 14,
    title:
        'Ruch na drogach specjalnych (autostrady, ekspresowe, strefy ruchu)',
    icon: Icons.add_road_rounded,
    color: Color(0xFF10B981),
  ),
  CustomExamThematicCategory(
    index: 15,
    title: 'Technika kierowania i obsługa pojazdu',
    icon: Icons.directions_car_filled_rounded,
    color: Color(0xFF2563EB),
  ),
  CustomExamThematicCategory(
    index: 16,
    title: 'Obowiązki kierowcy i dokumenty',
    icon: Icons.badge_rounded,
    color: Color(0xFF8B5CF6),
  ),
  CustomExamThematicCategory(
    index: 17,
    title: 'Bezpieczeństwo i wyposażenie pojazdu',
    icon: Icons.verified_user_rounded,
    color: Color(0xFF10B981),
  ),
  CustomExamThematicCategory(
    index: 18,
    title: 'Wpływ stanu psychofizycznego na jazdę',
    icon: Icons.psychology_rounded,
    color: Color(0xFF8B5CF6),
  ),
  CustomExamThematicCategory(
    index: 19,
    title: 'Postępowanie w razie wypadku',
    icon: Icons.car_crash_rounded,
    color: Color(0xFFEF4444),
  ),
  CustomExamThematicCategory(
    index: 20,
    title: 'Pierwsza pomoc',
    icon: Icons.medical_services_rounded,
    color: Color(0xFFEF4444),
  ),
  CustomExamThematicCategory(
    index: 21,
    title: 'Holowanie i awarie',
    icon: Icons.car_repair_rounded,
    color: Color(0xFFF59E0B),
  ),
];

/// Definicja gotowego presetu egzaminu celowanego.
@immutable
class CustomExamPreset {
  final CustomExamPresetId id;
  final String title;
  final String subtitle;
  final String badgeText;
  final int questionCount;
  final Set<int> thematicCategoryIndices;
  final int? requiredPoints;
  final bool timerEnabled;
  final Duration? globalTimeLimit;
  final IconData icon;
  final Color accentColor;

  const CustomExamPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.questionCount,
    required this.thematicCategoryIndices,
    this.requiredPoints,
    required this.timerEnabled,
    this.globalTimeLimit,
    required this.icon,
    required this.accentColor,
  });
}

/// Katalog 4 oficjalnych presetów egzaminu celowanego.
const List<CustomExamPreset> kCustomExamPresets = [
  CustomExamPreset(
    id: CustomExamPresetId.threePointKillers,
    title: '💀 Zabójcy Egzaminu WORD – Tylko Pytania za 3 Punkty (25 pytań)',
    subtitle:
        'Na państwowym egzaminie pomyłka w trzech pytaniach za 3 punkty to już 65/74 pkt i oblany egzamin!',
    badgeText: 'TYLKO 3 PKT • 25 PYTAŃ',
    questionCount: 25,
    thematicCategoryIndices: <int>{},
    requiredPoints: 3,
    timerEnabled: true,
    icon: Icons.local_fire_department_rounded,
    accentColor: AppColors.error,
  ),
  CustomExamPreset(
    id: CustomExamPresetId.intersectionsAndSignals,
    title: '🔀 Tylko Skrzyżowania, Ronda i Sygnalizacja Świetlna (30 pytań)',
    subtitle:
        'Skoncentrowany trening z pierwszeństwa przejazdu, sygnalizacji świetlnej, włączania się do ruchu i sygnałów.',
    badgeText: 'SKRZYŻOWANIA • 30 PYTAŃ',
    questionCount: 30,
    thematicCategoryIndices: <int>{5, 6, 7, 12},
    timerEnabled: true,
    icon: Icons.traffic_rounded,
    accentColor: AppColors.primary,
  ),
  CustomExamPreset(
    id: CustomExamPresetId.signsMastery,
    title: '🛑 Wielki Sprawdzian ze Znaków Pionowych i Poziomych (30 pytań)',
    subtitle:
        'Kompleksowa weryfikacja znaków ostrzegawczych, zakazu, nakazu, informacyjnych oraz znaków poziomych.',
    badgeText: 'ZNAKI A–D + P • 30 PYTAŃ',
    questionCount: 30,
    thematicCategoryIndices: <int>{0, 1, 2, 3, 4},
    timerEnabled: true,
    icon: Icons.signpost_rounded,
    accentColor: AppColors.warning,
  ),
  CustomExamPreset(
    id: CustomExamPresetId.fastSprint8Min,
    title: '⚡ Szybki Sprint Egzaminacyjny (15 pytań w 8 minut)',
    subtitle:
        'Dynamiczny sprawdzian z całej bazy egzaminacyjnej z łącznym limitem czasu 8 minut na cały arkusz.',
    badgeText: '15 PYTAŃ • 8 MINUT',
    questionCount: 15,
    thematicCategoryIndices: <int>{},
    timerEnabled: false,
    globalTimeLimit: Duration(minutes: 8),
    icon: CupertinoIcons.bolt_fill,
    accentColor: AppColors.secondary,
  ),
];

/// Konfiguracja sesji egzaminu celowanego.
@immutable
class CustomExamConfig {
  final String title;
  final LicenseCategory licenseCategory;
  final Set<int> thematicCategoryIndices;
  final int questionCount;
  final int? requiredPoints;
  final bool timerEnabled;
  final Duration? globalTimeLimit;

  const CustomExamConfig({
    required this.title,
    required this.licenseCategory,
    required this.thematicCategoryIndices,
    required this.questionCount,
    this.requiredPoints,
    this.timerEnabled = true,
    this.globalTimeLimit,
  });
}

/// Wygenerowany arkusz egzaminu celowanego.
@immutable
class CustomExamSheet {
  final String title;
  final List<QuestionModel> questions;
  final bool timerEnabled;
  final Duration? globalTimeLimit;

  const CustomExamSheet({
    required this.title,
    required this.questions,
    required this.timerEnabled,
    this.globalTimeLimit,
  });

  List<int> get rowIndices =>
      questions.map((q) => q.lp).toList(growable: false);

  int get maxPoints => questions.fold<int>(0, (sum, q) => sum + q.points);
}

/// Generator arkuszy dla Kreatora Egzaminu Celowanego.
class CustomExamGenerator {
  final QuestionRepository questionRepository;
  final math.Random _random;

  CustomExamGenerator({
    QuestionRepository? questionRepository,
    math.Random? random,
  })  : questionRepository = questionRepository ?? QuestionRepository.instance,
        _random = random ?? math.Random();

  /// Zwraca pulę dostępnych pytań dla podanej konfiguracji.
  List<QuestionModel> resolveEligiblePool({
    required LicenseCategory licenseCategory,
    required Set<int> thematicCategoryIndices,
    int? requiredPoints,
  }) {
    final Map<int, QuestionModel> uniqueById = <int, QuestionModel>{};
    if (thematicCategoryIndices.isEmpty) {
      for (final q in questionRepository
          .getAllQuestionsForLicense(licenseCategory.code)) {
        uniqueById[q.id] = q;
      }
    } else {
      for (final catIdx in thematicCategoryIndices) {
        if (catIdx < 0 || catIdx >= QuestionRepository.thematicCategoryCount) {
          continue;
        }
        final catQuestions = questionRepository.getQuestionsForThematicCategory(
          catIdx,
          licenseCategory.code,
        );
        for (final q in catQuestions) {
          uniqueById[q.id] = q;
        }
      }
    }

    final List<QuestionModel> pool = uniqueById.values.where((q) {
      if (requiredPoints != null && q.points != requiredPoints) {
        return false;
      }
      return true;
    }).toList(growable: true);

    return pool;
  }

  /// Generuje arkusz egzaminu celowanego z podanej konfiguracji.
  Future<CustomExamSheet> generateSheet(CustomExamConfig config) async {
    await questionRepository.ensureInitialized();
    return generateSheetSync(config);
  }

  /// Synchronicznie generuje arkusz egzaminu celowanego (gdy baza jest w pamięci).
  CustomExamSheet generateSheetSync(CustomExamConfig config) {
    final pool = resolveEligiblePool(
      licenseCategory: config.licenseCategory,
      thematicCategoryIndices: config.thematicCategoryIndices,
      requiredPoints: config.requiredPoints,
    );

    if (pool.isEmpty) {
      return CustomExamSheet(
        title: config.title,
        questions: const <QuestionModel>[],
        timerEnabled: config.timerEnabled,
        globalTimeLimit: config.globalTimeLimit,
      );
    }

    pool.shuffle(_random);
    final int targetCount = math.min(config.questionCount, pool.length);
    final List<QuestionModel> selected = pool.take(targetCount).toList()
      // Najpierw pytania podstawowe (Tak/Nie), następnie specjalistyczne (A/B/C) — zgodnie z układem WORD.
      ..sort((a, b) {
        if (a.isYesNo == b.isYesNo) return 0;
        return a.isYesNo ? -1 : 1;
      });

    return CustomExamSheet(
      title: config.title,
      questions: List<QuestionModel>.unmodifiable(selected),
      timerEnabled: config.timerEnabled,
      globalTimeLimit: config.globalTimeLimit,
    );
  }

  /// Buduje konfigurację na podstawie jednego z 4 gotowych presetów.
  static CustomExamConfig configFromPreset(
    CustomExamPreset preset, {
    required LicenseCategory licenseCategory,
  }) {
    return CustomExamConfig(
      title: preset.title,
      licenseCategory: licenseCategory,
      thematicCategoryIndices: preset.thematicCategoryIndices,
      questionCount: preset.questionCount,
      requiredPoints: preset.requiredPoints,
      timerEnabled: preset.timerEnabled,
      globalTimeLimit: preset.globalTimeLimit,
    );
  }
}

/// Ekran Kreatora Egzaminów Celowanych („Tylko Pytania za 3 Pkt / Wybrane Działy”).
class CustomExamBuilderScreen extends ConsumerStatefulWidget {
  const CustomExamBuilderScreen({super.key});

  @override
  ConsumerState<CustomExamBuilderScreen> createState() =>
      _CustomExamBuilderScreenState();
}

class _CustomExamBuilderScreenState
    extends ConsumerState<CustomExamBuilderScreen> {
  static const List<int> _questionCountOptions = <int>[10, 20, 32, 50];

  final Set<int> _selectedCategories = <int>{7, 5};
  int _selectedQuestionCount = 20;
  bool _timerEnabled = true;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    QuestionRepository.instance.ensureInitialized().then((_) {
      if (mounted) setState(() {});
    });
  }

  CustomExamGenerator get _generator => CustomExamGenerator(
        questionRepository: ref.read(questionRepositoryProvider),
      );

  Future<void> _launchPreset(
    CustomExamPreset preset,
    LicenseCategory category,
  ) async {
    if (_isGenerating) return;
    HapticService.mediumImpact();
    final config = CustomExamGenerator.configFromPreset(
      preset,
      licenseCategory: category,
    );
    await _startCustomExamWithConfig(config);
  }

  Future<void> _launchCustomConfiguration(LicenseCategory category) async {
    if (_isGenerating || _selectedCategories.isEmpty) return;
    HapticService.mediumImpact();
    final config = CustomExamConfig(
      title: T.tf(
        'Egzamin celowany ({count} pytań)',
        {'count': _selectedQuestionCount},
      ),
      licenseCategory: category,
      thematicCategoryIndices: Set<int>.unmodifiable(_selectedCategories),
      questionCount: _selectedQuestionCount,
      timerEnabled: _timerEnabled,
    );
    await _startCustomExamWithConfig(config);
  }

  Future<void> _startCustomExamWithConfig(CustomExamConfig config) async {
    setState(() => _isGenerating = true);
    try {
      final sheet = await _generator.generateSheet(config);
      if (!mounted) return;
      if (sheet.rowIndices.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              T.tf(
                'Brak pytań spełniających kryteria dla kategorii {code}.',
                {'code': config.licenseCategory.code},
              ),
            ),
          ),
        );
        return;
      }

      final ExamSimulationMode selectedMode =
          ref.read(examSimulationModeProvider);
      final DateTime startedAt = DateTime.now();
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        await router.push(
          '/exam/simulation/-4',
          extra: TestSimulationRouteArgs(
            currentScore: 0,
            kategoriaPrawaJazdy: config.licenseCategory.legacyIndex,
            index: sheet.rowIndices,
            currentPos: 0,
            examMode: selectedMode,
            examFormat: ExamFormat.custom,
            examStartedAt: startedAt,
            timerEnabled: sheet.timerEnabled,
            globalTimeLimit: sheet.globalTimeLimit,
            customExamTitle: sheet.title,
          ),
        );
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ExamQuestionScreen(
              kategoriaPrawaJazdy: config.licenseCategory.legacyIndex,
              index: sheet.rowIndices,
              akutlanyIndexPyt: 0,
              indexTestu: -4,
              currentScore: 0,
              examMode: selectedMode,
              examFormat: ExamFormat.custom,
              examStartedAt: startedAt,
              timerEnabled: sheet.timerEnabled,
              globalTimeLimit: sheet.globalTimeLimit,
              customExamTitle: sheet.title,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);
    final colors = context.appColors;
    final double width = MediaQuery.sizeOf(context).width;
    final bool isDesktop = width >= 1024.0;
    final bool isTablet = width >= 600.0;
    final repo = ref.watch(questionRepositoryProvider);
    final LicenseCategory category = settings.licenseCategory;

    final int customPoolSize = repo.isInitialized
        ? _generator
            .resolveEligiblePool(
              licenseCategory: category,
              thematicCategoryIndices: _selectedCategories,
            )
            .length
        : 0;
    final int effectiveQuestionCount = customPoolSize == 0
        ? 0
        : math.min(_selectedQuestionCount, customPoolSize);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          T.t('Kreator Egzaminu Celowanego'),
          style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  T.tf('Kat. {code}', {'code': category.code}),
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: FocusTraversalGroup(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isDesktop ? 1120 : 760),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: _BuilderIntroBanner(categoryCode: category.code),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      T.t('Gotowe Presety 1-Click'),
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isTablet ? 2 : 1,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: isTablet ? 196 : 186,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final preset = kCustomExamPresets[index];
                        return _PresetCard(
                          preset: preset,
                          isGenerating: _isGenerating,
                          onTap: () => _launchPreset(preset, category),
                        );
                      },
                      childCount: kCustomExamPresets.length,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: _CustomModeConfigHeader(
                      selectedCount: _selectedCategories.length,
                      totalCategories: kCustomExamThematicCategories.length,
                      onSelectAll: () {
                        HapticService.selectionClick();
                        setState(() {
                          _selectedCategories.addAll(
                            kCustomExamThematicCategories.map((c) => c.index),
                          );
                        });
                      },
                      onClearAll: () {
                        HapticService.selectionClick();
                        setState(() => _selectedCategories.clear());
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            T.t('1. Wybierz liczbę pytań'),
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _questionCountOptions.map((count) {
                              final bool selected =
                                  _selectedQuestionCount == count;
                              return ChoiceChip(
                                key: Key('custom_exam_count_$count'),
                                label: Text(
                                  T.tf('{count} pytań', {'count': count}),
                                ),
                                selected: selected,
                                onSelected: (_) {
                                  HapticService.selectionClick();
                                  setState(
                                    () => _selectedQuestionCount = count,
                                  );
                                },
                              );
                            }).toList(growable: false),
                          ),
                          const SizedBox(height: 16),
                          const Divider(height: 1),
                          const SizedBox(height: 8),
                          SwitchListTile.adaptive(
                            key: const Key('custom_exam_timer_switch'),
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              T.t('Licznik czasu WORD (20s / 15s / 50s)'),
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              _timerEnabled
                                  ? T.t(
                                      'Włączony — pełna presja czasu jak na egzaminie państwowym.',
                                    )
                                  : T.t(
                                      'Wyłączony — spokojna analiza pytań bez odliczania sekund.',
                                    ),
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                            value: _timerEnabled,
                            onChanged: (value) {
                              HapticService.selectionClick();
                              setState(() => _timerEnabled = value);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      T.t('2. Zaznacz działy tematyczne (22 działy)'),
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isDesktop ? 3 : (isTablet ? 2 : 1),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: 64,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final cat = kCustomExamThematicCategories[index];
                        final bool isSelected =
                            _selectedCategories.contains(cat.index);
                        final int catPoolCount = repo.isInitialized
                            ? repo
                                .getQuestionsForThematicCategory(
                                  cat.index,
                                  category.code,
                                )
                                .length
                            : 0;
                        return _CategorySelectionTile(
                          category: cat,
                          questionCount: catPoolCount,
                          isSelected: isSelected,
                          onTap: () {
                            HapticService.selectionClick();
                            setState(() {
                              if (isSelected) {
                                _selectedCategories.remove(cat.index);
                              } else {
                                _selectedCategories.add(cat.index);
                              }
                            });
                          },
                        );
                      },
                      childCount: kCustomExamThematicCategories.length,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                color: colors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _selectedCategories.isEmpty
                                      ? T.t('Wybierz co najmniej jeden dział')
                                      : T.tf(
                                          'Pula wybranych działów: {pool} pytań',
                                          {'pool': customPoolSize},
                                        ),
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            key: const Key('custom_exam_start_button'),
                            onPressed: (_isGenerating ||
                                    _selectedCategories.isEmpty ||
                                    (repo.isInitialized &&
                                        effectiveQuestionCount == 0))
                                ? null
                                : () => _launchCustomConfiguration(category),
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: _isGenerating
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    CupertinoIcons.play_arrow_solid,
                                    size: 18,
                                  ),
                            label: Text(
                              effectiveQuestionCount > 0
                                  ? T.tf(
                                      'Rozpocznij egzamin ({count} pytań)',
                                      {'count': effectiveQuestionCount},
                                    )
                                  : T.tf(
                                      'Rozpocznij egzamin ({count} pytań)',
                                      {'count': _selectedQuestionCount},
                                    ),
                              style: AppTypography.titleSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _BuilderIntroBanner extends StatelessWidget {
  final String categoryCode;

  const _BuilderIntroBanner({required this.categoryCode});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.gps_fixed_rounded,
            color: colors.primary,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T.t('Trenuj dokładnie to, na czym najłatwiej stracić punkty'),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  T.tf(
                    'Wybierz gotowy preset 1-Click lub własny zestaw działów dla Kat. {code}. Po zakończeniu otrzymasz pełny raport ze znakami SVG i podstawami prawnymi.',
                    {'code': categoryCode},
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
    );
  }
}

class _PresetCard extends StatefulWidget {
  final CustomExamPreset preset;
  final bool isGenerating;
  final VoidCallback onTap;

  const _PresetCard({
    required this.preset,
    required this.isGenerating,
    required this.onTap,
  });

  @override
  State<_PresetCard> createState() => _PresetCardState();
}

class _PresetCardState extends State<_PresetCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;
    final preset = widget.preset;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _isHovered
                ? preset.accentColor.withValues(alpha: 0.65)
                : preset.accentColor.withValues(alpha: 0.25),
            width: _isHovered ? 1.5 : 1.0,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: Key('custom_exam_preset_${preset.id.name}'),
            borderRadius: BorderRadius.circular(18),
            onTap: widget.isGenerating ? null : widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: preset.accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          T.t(preset.badgeText),
                          style: AppTypography.labelSmall.copyWith(
                            color: preset.accentColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        preset.icon,
                        color: preset.accentColor,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    T.t(preset.title),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      T.t(preset.subtitle),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        T.t('Uruchom 1-Click'),
                        style: AppTypography.labelMedium.copyWith(
                          color: preset.accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: preset.accentColor,
                      ),
                    ],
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

class _CustomModeConfigHeader extends StatelessWidget {
  final int selectedCount;
  final int totalCategories;
  final VoidCallback onSelectAll;
  final VoidCallback onClearAll;

  const _CustomModeConfigHeader({
    required this.selectedCount,
    required this.totalCategories,
    required this.onSelectAll,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            T.tf(
              'Tryb Własny ({selected}/{total})',
              {'selected': selectedCount, 'total': totalCategories},
            ),
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton(
          key: const Key('custom_exam_select_all_button'),
          onPressed: onSelectAll,
          child: Text(T.t('Zaznacz wszystkie')),
        ),
        TextButton(
          key: const Key('custom_exam_clear_all_button'),
          onPressed: onClearAll,
          child: Text(T.t('Wyczyść')),
        ),
      ],
    );
  }
}

class _CategorySelectionTile extends StatelessWidget {
  final CustomExamThematicCategory category;
  final int questionCount;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategorySelectionTile({
    required this.category,
    required this.questionCount,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: isSelected
          ? category.color.withValues(alpha: 0.12)
          : colors.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: Key('custom_exam_category_${category.index}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? category.color
                  : colors.border.withValues(alpha: 0.6),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                category.icon,
                color: isSelected ? category.color : colors.textSecondary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      T.t(category.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    Text(
                      T.tf('{count} pyt.', {'count': questionCount}),
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Checkbox(
                value: isSelected,
                onChanged: (_) => onTap(),
                activeColor: category.color,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
