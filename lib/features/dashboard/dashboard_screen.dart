import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/widgets/desktop_bento_dashboard.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/exam/widgets/word_exam_offline_guard.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/widgets/compact_osk_status_strip.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_daily_study_plan_card.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/profile/legal/data_sources_disclaimer_screen.dart';
import 'package:nauka_jazdy/features/profile/services/word_pass_probability_calculator.dart';
import 'package:nauka_jazdy/features/profile/widgets/word_pass_probability_gauge_card.dart';
import 'package:nauka_jazdy/data/presets/word_exam_presets.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/progress_bar.dart';
import 'package:nauka_jazdy/shared/widgets/theme_quick_toggle_pill.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Kolejność 22 działów tematycznych odpowiadająca plikom `assets/pogrupowaneBazy/1..22.csv`.
const List<String> dashboardThematicCategories = <String>[
  'Znaki ostrzegawcze',
  'Znaki zakazu',
  'Znaki nakazu',
  'Znaki informacyjne',
  'Znaki poziome',
  'Sygnalizacja świetlna',
  'Sygnały dawane przez osoby uprawnione',
  'Pierwszeństwo przejazdu',
  'Prędkość i hamowanie',
  'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)',
  'Zatrzymanie i postój',
  'Zachowanie wobec pieszych i rowerzystów',
  'Włączanie się do ruchu',
  'Używanie świateł i sygnałów dźwiękowych',
  'Ruch na drogach specjalnych (autostrady, ekspresowe, strefy ruchu)',
  'Technika kierowania i obsługa pojazdu',
  'Obowiązki kierowcy i dokumenty',
  'Bezpieczeństwo i wyposażenie pojazdu',
  'Wpływ stanu psychofizycznego na jazdę',
  'Postępowanie w razie wypadku',
  'Pierwsza pomoc',
  'Holowanie i awarie',
];

/// Wylicza przewidywaną szansę na zdanie egzaminu (`0..100%`) na podstawie
/// przerobionych pytań, poprawności odpowiedzi oraz średniego wyniku z testów.
int calculateExamPassChance({
  required int answeredQuestions,
  required int correctQuestions,
  required int totalQuestions,
  required int completedTestsCount,
  required double averageTestRatio,
}) {
  if (answeredQuestions <= 0 && completedTestsCount <= 0) {
    return 0;
  }

  final double coverage = totalQuestions <= 0
      ? 0.0
      : (answeredQuestions / totalQuestions).clamp(0.0, 1.0);
  final double accuracy = answeredQuestions <= 0
      ? 0.0
      : (correctQuestions / answeredQuestions).clamp(0.0, 1.0);
  final double normalizedTestRatio = averageTestRatio.clamp(0.0, 1.0);

  // Jakość nauki działami: 40% pokrycia bazy + 60% celności.
  final double studyMastery = coverage * (0.4 + 0.6 * accuracy);

  if (completedTestsCount > 0 && answeredQuestions > 0) {
    final double blended = 0.45 * studyMastery + 0.55 * normalizedTestRatio;
    return (blended * 100).round().clamp(1, 100);
  }

  if (completedTestsCount > 0) {
    final double confidenceFactor = completedTestsCount >= 3 ? 0.85 : 0.65;
    return (normalizedTestRatio * confidenceFactor * 100).round().clamp(1, 85);
  }

  return (studyMastery * 65).round().clamp(1, 65);
}

/// Generuje losową pulę 32 indeksów `lp` pytań (1-indeksowanych wierszy `DANE1.csv`)
/// odwzorowującą strukturę oficjalnego egzaminu WORD (20 podstawowych + 12 specjalistycznych = 74 pkt).
List<int> generateRandomWordExamRowIndices(
  List<QuestionModel> licenseQuestions, {
  math.Random? random,
}) {
  return WordExamGenerator.instance
      .generateFromPool(
        licenseQuestions,
        category: LicenseCategory.b,
        filterByCategory: false,
        random: random,
      )
      .rowIndices;
}

@immutable
class _DashboardSnapshot {
  final int answeredQuestions;
  final int correctQuestions;
  final int totalQuestions;
  final int completedTestsCount;
  final int passedTestsCount;
  final int totalTestsCount;
  final int? lastTestScore;
  final int wrongCount;
  final int favoriteCount;
  final int studyStreakDays;
  final int passChancePercent;
  final double overallProgress;
  final int resumeCategoryIndex;
  final int resumeQuestionIndex;
  final String resumeCategoryTitle;
  final DashboardOskPassData oskPass;

  const _DashboardSnapshot({
    this.answeredQuestions = 0,
    this.correctQuestions = 0,
    this.totalQuestions = 0,
    this.completedTestsCount = 0,
    this.passedTestsCount = 0,
    this.totalTestsCount = 40,
    this.lastTestScore,
    this.wrongCount = 0,
    this.favoriteCount = 0,
    this.studyStreakDays = 0,
    this.passChancePercent = 0,
    this.overallProgress = 0.0,
    this.resumeCategoryIndex = 0,
    this.resumeQuestionIndex = 0,
    this.resumeCategoryTitle = 'Znaki ostrzegawcze',
    this.oskPass = const DashboardOskPassData(),
  });
}

/// Wsteczny alias zachowujący kompatybilność ze starszymi testami.
typedef MainPage = DashboardScreen;

/// Nowoczesny ekran główny aplikacji w układzie Bento Grid.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  SharedPreferences? _prefs;
  bool _isInitializing = false;
  late math.Random _random;

  @override
  void initState() {
    super.initState();
    _random = math.Random();
    _prefs = ref.read(sharedPreferencesProvider);
    _ensureReady();
  }

  Future<void> _ensureReady() async {
    if (_isInitializing) return;
    _isInitializing = true;

    try {
      final prefsFuture = _prefs != null
          ? Future<SharedPreferences>.value(_prefs)
          : SharedPreferences.getInstance();
      await Future.wait([
        QuestionRepository.instance.ensureInitialized(),
        ProgressRepository.instance.ensureInitialized(),
      ]);
      final prefs = await prefsFuture;
      await Future.wait([
        ExamHistoryRepository.instance.ensureInitialized(prefs: prefs),
        GamificationService.instance.ensureInitialized(prefs: prefs),
      ]);
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
      });
    } finally {
      _isInitializing = false;
    }
  }

  List<List<int>> _testTableForLicense(LicenseCategory category) {
    final tables = WordExamPresets();
    return switch (category) {
      LicenseCategory.a => tables.tabelaA,
      LicenseCategory.b => tables.tabelaB,
      LicenseCategory.c => tables.tabelaC,
      LicenseCategory.d => tables.tabelaD,
      LicenseCategory.t => tables.tabelaT,
    };
  }

  _DashboardSnapshot _computeSnapshot(AppSettingsState settings) {
    final questionRepo = QuestionRepository.instance;
    final progressRepo = ProgressRepository.instance;
    final license = settings.licenseCategory;
    final licenseCode = license.code;
    final licenseIndex = license.legacyIndex;
    final testTable = _testTableForLicense(license);
    final totalTestsCount = testTable.length;

    if (!questionRepo.isInitialized || !progressRepo.isInitialized) {
      return _DashboardSnapshot(totalTestsCount: totalTestsCount);
    }

    int totalQuestions = 0;
    int answeredQuestions = 0;
    int correctQuestions = 0;
    int wrongCount = 0;
    final Set<int> countedIdsForAccuracy = <int>{};

    int? firstNonEmptyCategory;
    int? activeIncompleteCategory;
    int oskCompletedModules = 0;

    for (int i = 0; i < dashboardThematicCategories.length; i++) {
      final questions =
          questionRepo.getQuestionsForThematicCategory(i, licenseCode);
      if (questions.isNotEmpty) {
        firstNonEmptyCategory ??= i;
      }

      final ids = questions.map((q) => q.id).toList();
      final catTotal = ids.length;
      final catAnswered = progressRepo.getAnsweredCountForQuestions(
        licenseCode,
        ids,
      );
      totalQuestions += catTotal;
      answeredQuestions += catAnswered;

      if (i < 22 && catTotal > 0 && catAnswered >= (catTotal * 0.8).ceil()) {
        oskCompletedModules++;
      }

      if (catTotal > 0 &&
          activeIncompleteCategory == null &&
          (progressRepo.getLastQuestionIndex(i, licenseIndex) > 0 ||
              (catAnswered > 0 && catAnswered < catTotal))) {
        activeIncompleteCategory = i;
      }

      for (final id in ids) {
        if (!countedIdsForAccuracy.add(id)) continue;
        final status = progressRepo.getQuestionProgress(licenseCode, id).status;
        if (status == QuestionStatus.correct) {
          correctQuestions++;
        } else if (status == QuestionStatus.wrong) {
          wrongCount++;
        }
      }
    }

    final int favoriteCount =
        progressRepo.getFavoriteQuestionIds(licenseCode: licenseCode).length;

    // Statystyki symulacji egzaminu z SharedPreferences
    int completedTestsCount = 0;
    int passedTestsCount = 0;
    double scoreRatioSum = 0.0;
    int? fallbackLastScore;

    final prefs = _prefs;
    if (prefs != null) {
      for (int i = 0; i < totalTestsCount; i++) {
        final rawJson = prefs.getString(
          'test_result_kat_${licenseIndex}_index_$i',
        );
        if (rawJson == null || rawJson.isEmpty) continue;
        try {
          final decoded = jsonDecode(rawJson);
          if (decoded is Map<String, dynamic>) {
            final int score = (decoded['score'] as num?)?.toInt() ?? 0;
            final int maxPoints = (decoded['maxPoints'] as num?)?.toInt() ?? 74;
            completedTestsCount++;
            if (score >= 68) {
              passedTestsCount++;
            }
            if (maxPoints > 0) {
              scoreRatioSum += (score / maxPoints).clamp(0.0, 1.0);
            }
            fallbackLastScore = score;
          }
        } catch (_) {
          // Pomijamy uszkodzony wpis testu.
        }
      }

      // Uwzględniamy również ostatni zapisany losowy egzamin WORD (`index_-1`).
      final randomRaw = prefs.getString('test_result_kat_${licenseIndex}_index_-1');
      if (randomRaw != null && randomRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(randomRaw);
          if (decoded is Map<String, dynamic>) {
            final int score = (decoded['score'] as num?)?.toInt() ?? 0;
            final int maxPoints = (decoded['maxPoints'] as num?)?.toInt() ?? 74;
            completedTestsCount++;
            if (score >= 68) {
              passedTestsCount++;
            }
            if (maxPoints > 0) {
              scoreRatioSum += (score / maxPoints).clamp(0.0, 1.0);
            }
            fallbackLastScore = score;
          }
        } catch (_) {}
      }
    }

    final int? lastTestScore =
        prefs?.getInt('last_test_score_kat_$licenseIndex') ?? fallbackLastScore;

    final double avgTestRatio =
        completedTestsCount == 0 ? 0.0 : scoreRatioSum / completedTestsCount;

    final int passChance = calculateExamPassChance(
      answeredQuestions: answeredQuestions,
      correctQuestions: correctQuestions,
      totalQuestions: totalQuestions,
      completedTestsCount: completedTestsCount,
      averageTestRatio: avgTestRatio,
    );

    final int combinedTotal = totalQuestions + totalTestsCount;
    final int combinedCompleted = answeredQuestions + passedTestsCount;
    final double overallProgress =
        combinedTotal <= 0 ? 0.0 : (combinedCompleted / combinedTotal).clamp(0.0, 1.0);

    // Wybór ostatniego działu i pytania do szybkiego wznowienia nauki.
    final int? storedLastThematic =
        progressRepo.getLastThematicCategoryIndex(licenseIndex);
    int resumeCategoryIndex = storedLastThematic ??
        activeIncompleteCategory ??
        firstNonEmptyCategory ??
        0;

    List<QuestionModel> resumeQuestions =
        questionRepo.getQuestionsForThematicCategory(
      resumeCategoryIndex,
      licenseCode,
    );
    if (resumeQuestions.isEmpty && firstNonEmptyCategory != null) {
      resumeCategoryIndex = firstNonEmptyCategory;
      resumeQuestions = questionRepo.getQuestionsForThematicCategory(
        resumeCategoryIndex,
        licenseCode,
      );
    }

    int resumeQuestionIndex =
        progressRepo.getLastQuestionIndex(resumeCategoryIndex, licenseIndex);
    if (resumeQuestions.isNotEmpty &&
        resumeQuestionIndex >= resumeQuestions.length) {
      resumeQuestionIndex = 0;
    }

    final String rawCategoryName =
        dashboardThematicCategories[resumeCategoryIndex];
    final String resumeCategoryTitle = T.t(rawCategoryName);

    int oskCompletedTraps = 0;
    final List<QuestionModel> allLicenseQuestions =
        questionRepo.getAllQuestionsForLicense(licenseCode);
    for (final q in allLicenseQuestions) {
      if (q.points == 3 &&
          progressRepo.getQuestionProgress(licenseCode, q.id).status !=
              QuestionStatus.unseen) {
        oskCompletedTraps++;
        if (oskCompletedTraps >= 100) break;
      }
    }

    return _DashboardSnapshot(
      answeredQuestions: answeredQuestions,
      correctQuestions: correctQuestions,
      totalQuestions: totalQuestions,
      completedTestsCount: completedTestsCount,
      passedTestsCount: passedTestsCount,
      totalTestsCount: totalTestsCount,
      lastTestScore: lastTestScore,
      wrongCount: wrongCount,
      favoriteCount: favoriteCount,
      studyStreakDays: progressRepo.calculateStudyStreakDays(),
      passChancePercent: passChance,
      overallProgress: overallProgress,
      resumeCategoryIndex: resumeCategoryIndex,
      resumeQuestionIndex: resumeQuestionIndex,
      resumeCategoryTitle: resumeCategoryTitle,
      oskPass: DashboardOskPassData(
        completedModules: oskCompletedModules,
        totalModules: 15,
        completedTraps: oskCompletedTraps,
        totalTraps: 100,
        reviewCount: wrongCount,
        internalExamPassed: passedTestsCount > 0,
      ),
    );
  }

  void _openQuickSettingsSheet() {
    HapticService.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _QuickCategoryLanguageSheet(),
    );
  }

  void _resumeLastCategory(_DashboardSnapshot stats, LicenseCategory license) {
    HapticService.lightImpact();
    final questionIds = QuestionRepository.instance
        .getQuestionsForThematicCategory(stats.resumeCategoryIndex, license.code)
        .map((q) => q.id)
        .toList();

    context.push(
      '/learn/category/${stats.resumeCategoryIndex}?q=${stats.resumeQuestionIndex}',
      extra: QuestionRouteArgs(
        kategoriaPrawaJazdy: license.legacyIndex,
        index: const <int>[],
        currentPos: stats.resumeQuestionIndex,
        questionIds: questionIds,
      ),
    );
  }

  Future<void> _startRandomWordExam(LicenseCategory license) async {
    HapticService.lightImpact();
    final sheet = await WordExamOfflineGuard.guardAndGenerateWordSheet(
      context,
      ref: ref,
      category: license,
      random: _random,
    );
    if (!mounted || sheet == null) return;

    final rowIndices = sheet.rowIndices;
    if (rowIndices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            T.tf(
              'Brak dostępnych pytań dla kategorii {code}.',
              <String, Object?>{'code': license.code},
            ),
          ),
        ),
      );
      return;
    }

    context.push(
      '/exam/simulation/-1',
      extra: TestSimulationRouteArgs(
        kategoriaPrawaJazdy: license.legacyIndex,
        index: rowIndices,
        currentPos: 0,
        currentScore: 0,
        examMode: ref.read(examSimulationModeProvider),
        examStartedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final subscription = ref.watch(subscriptionProvider);
    ref.watch(progressRevisionProvider);
    ref.watch(examHistoryRevisionProvider);
    ref.watch(gamificationRevisionProvider);
    final sharedPrefs = ref.watch(sharedPreferencesProvider);
    if (sharedPrefs != null && _prefs == null) {
      _prefs = sharedPrefs;
    }
    if (_prefs != null) {
      ExamHistoryRepository.instance.syncFromPrefs(_prefs!);
      GamificationService.instance.syncFromPrefs(_prefs!);
    }

    T.syncFromLanguage(settings.language);
    final colors = context.appColors;
    final bool isRepoLoading = !QuestionRepository.instance.isInitialized ||
        !ProgressRepository.instance.isInitialized;
    final stats = _computeSnapshot(settings);
    final GamificationSnapshot gamification =
        ref.read(gamificationServiceProvider).buildSnapshot(
              licenseCategory: settings.licenseCategory,
              dailyGoal: settings.dailyGoal,
              prefs: _prefs,
            );
    final oskProgress = ref.watch(oskCourseProgressProvider);
    final WordPassPredictionReport wordPassReport = ref
        .read(wordPassProbabilityCalculatorProvider)
        .calculateFromRepositories(
          licenseCode: settings.licenseCategory.code,
          oskProgress: oskProgress,
        );
    final Widget wordPassGaugeCard = WordPassProbabilityGaugeCard(
      report: wordPassReport,
      onOpenDetailsTap: () {
        HapticService.lightImpact();
        context.push('/profile/statistics');
      },
      onBoostActionTap: (String route) {
        HapticService.lightImpact();
        context.push(route);
      },
    );

    final double learnRatio = stats.totalQuestions <= 0
        ? 0.0
        : (stats.answeredQuestions / stats.totalQuestions).clamp(0.0, 1.0);

    final Widget topBar = _DashboardTopBar(
      licenseCategory: settings.licenseCategory,
      streakDays: gamification.currentStreakDays,
      isProUser: subscription.isProUser,
      onLicenseTap: _openQuickSettingsSheet,
      onProTap: () {
        HapticService.lightImpact();
        context.push('/paywall');
      },
    );

    final Widget dailyGoalCard = DailyGoalAndStreakCard(
      snapshot: gamification,
      currentGoal: settings.dailyGoal,
      onSelectGoal: (goal) {
        ref.read(appSettingsProvider.notifier).setDailyGoal(goal);
        ref.read(gamificationRevisionProvider.notifier).bump();
      },
      onOpenAchievements: () {
        HapticService.lightImpact();
        showAllAchievementsSheet(
          context,
          snapshot: gamification,
        );
      },
    );

    Future<void> openTraps() async {
      HapticService.lightImpact();
      final bool allowed = await SubscriptionPaywallTriggers.guardFeatureTrial(
        context,
        ProTrialFeature.topTraps,
        ref: ref,
      );
      if (!allowed || !context.mounted) return;
      await context.push('/learn/traps');
    }

    final bool showOskBanners =
        settings.userJourneyMode == AppUserJourneyMode.oskSchoolStudent ||
            subscription.hasOskVoucher;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isDesktop =
                MediaQuery.sizeOf(context).width >= 1024.0 &&
                    constraints.maxWidth >= 700.0;

            if (isRepoLoading) {
              return _DashboardLoadingSkeleton(
                topBar: topBar,
                isDesktop: isDesktop,
                showOskBanners: showOskBanners,
              );
            }

            if (isDesktop) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showOskBanners)
                    const CompactOskStatusStrip(
                      margin: EdgeInsets.fromLTRB(24, 14, 24, 0),
                    ),
                  Expanded(
                    child: DesktopBentoDashboard(
                      licenseCategory: settings.licenseCategory,
                passChancePercent: stats.passChancePercent,
                overallProgress: stats.overallProgress,
                answeredQuestions: stats.answeredQuestions,
                totalQuestions: stats.totalQuestions,
                passedTestsCount: stats.passedTestsCount,
                totalTestsCount: stats.totalTestsCount,
                lastTestScore: stats.lastTestScore,
                wrongCount: stats.wrongCount,
                favoriteCount: stats.favoriteCount,
                examDate: settings.examDate,
                resumeCategoryTitle: stats.resumeCategoryTitle,
                reduceMotion: MediaQuery.disableAnimationsOf(context),
                showOskPassCard: showOskBanners,
                oskPass: stats.oskPass,
                topBar: topBar,
                dailyGoalCard: dailyGoalCard,
                dailyStudyPlanCard: const OskDailyStudyPlanCard(),
                wordPassProbabilityCard: wordPassGaugeCard,
                disclaimerBanner: const _GovernmentDisclaimerBanner(
                  bannerKey: Key('dashboard_bottom_disclaimer_banner'),
                  govLinkKey: Key('dashboard_bottom_gov_link'),
                  detailsLinkKey: Key('dashboard_bottom_disclaimer_details_link'),
                ),
                onStartWordExam: () =>
                    _startRandomWordExam(settings.licenseCategory),
                onContinueLearning: () =>
                    _resumeLastCategory(stats, settings.licenseCategory),
                onOpenStats: () {
                  HapticService.lightImpact();
                  context.push('/profile/statistics');
                },
                onOpenOskCourse: () {
                  HapticService.lightImpact();
                  context.go('/osk/course');
                },
                onOpenLearn: () => context.go('/learn'),
                onOpenExamHub: () => context.go('/exam'),
                onOpenReviewCenter: () => context.push('/learn/saved'),
                onOpenTraps: openTraps,
                onOpenSignsAndIntersections: () => context.go('/knowledge'),
                onOpenIntersectionsSimulator: () {
                  HapticService.lightImpact();
                  context.push('/knowledge/intersections');
                },
                onOpenPractical: () {
                  HapticService.lightImpact();
                  context.push('/knowledge/practical');
                },
                onOpenSearch: () {
                  HapticService.lightImpact();
                  context.push('/learn/search');
                },
                onOpenFlashcards: () {
                  HapticService.lightImpact();
                  context.push('/learn/flashcards');
                },
                    ),
                  ),
                ],
              );
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: SingleChildScrollView(
                  key: const Key('mobile_dashboard_scroll'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      topBar,
                      if (showOskBanners) ...[
                        const SizedBox(height: 12),
                        const CompactOskStatusStrip(),
                      ],
                      const SizedBox(height: 12),
                      UnifiedHeroNextStepCard(
                        data: UnifiedHeroNextStepData(
                          passChancePercent: stats.passChancePercent,
                          overallProgress: stats.overallProgress,
                          answeredQuestions: stats.answeredQuestions,
                          totalQuestions: stats.totalQuestions,
                          completedTestsCount: stats.completedTestsCount,
                          resumeCategoryTitle: stats.resumeCategoryTitle,
                        ),
                        gamification: gamification,
                        wordPassReport: wordPassReport,
                        examDate: settings.examDate,
                        onOpenStats: () {
                          HapticService.lightImpact();
                          context.push('/profile/statistics');
                        },
                        onContinueTap: () =>
                            _resumeLastCategory(stats, settings.licenseCategory),
                        wordPassGaugeCard: wordPassGaugeCard,
                        dailyStudyPlanCard: const OskDailyStudyPlanCard(),
                      ),
                      const SizedBox(height: 14),
                      Column(
                        key: const Key('mobile_dashboard_bento_grid'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ResponsiveBentoPair(
                            first: _BentoTile(
                              tileKey: const Key('dashboard_bento_tile_learn'),
                              title: T.t('Nauka działami'),
                              icon: CupertinoIcons.book_fill,
                              accentColor: colors.primary,
                              primaryValue: T.tf(
                                '{answered} / {total} pytań',
                                <String, Object?>{
                                  'answered': stats.answeredQuestions,
                                  'total': stats.totalQuestions,
                                },
                              ),
                              footer: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: learnRatio,
                                  minHeight: 6,
                                  color: colors.primary,
                                  backgroundColor: colors.border,
                                ),
                              ),
                              onTap: () => context.go('/learn'),
                            ),
                            second: _BentoTile(
                              tileKey: const Key('dashboard_bento_tile_exam'),
                              title: T.t('Symulacja Egzaminu'),
                              icon: CupertinoIcons.doc_checkmark_fill,
                              accentColor: colors.secondary,
                              primaryValue: T.tf(
                                'Zdanych: {passed}/{total}',
                                <String, Object?>{
                                  'passed': stats.passedTestsCount,
                                  'total': stats.totalTestsCount,
                                },
                              ),
                              footer: _ExamLastScorePill(
                                lastScore: stats.lastTestScore,
                              ),
                              onTap: () => context.go('/exam'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _ResponsiveBentoPair(
                            first: _BentoTile(
                              tileKey: const Key('dashboard_bento_tile_saved'),
                              title: T.t('Powtórka Błędów i Zapisane'),
                              icon: CupertinoIcons.bookmark_fill,
                              accentColor: stats.wrongCount > 0
                                  ? colors.error
                                  : colors.warning,
                              primaryValue: T.tf(
                                '{count} do powtórki',
                                <String, Object?>{'count': stats.wrongCount},
                              ),
                              footer: Text(
                                T.tf('Zapisane: {count}', <String, Object?>{
                                  'count': stats.favoriteCount,
                                }),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.textCaption,
                                ),
                              ),
                              onTap: () => context.push('/learn/saved'),
                            ),
                            second: _BentoTile(
                              tileKey: const Key('dashboard_bento_tile_signs'),
                              title: T.t('Znaki Drogowe i Przepisy'),
                              icon: CupertinoIcons.compass_fill,
                              accentColor: colors.success,
                              primaryValue: T.t('418 znaków 1:1'),
                              footer: Text(
                                T.t('10 kategorii znaków'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.textCaption,
                                ),
                              ),
                              onTap: () => context.go('/knowledge'),
                            ),
                          ),
                        ],
                      ),
                      if (showOskBanners) ...[
                        const SizedBox(height: 14),
                        MobileOskCourseBanner(
                          oskPass: stats.oskPass,
                          onTap: () {
                            HapticService.lightImpact();
                            context.go('/osk/course');
                          },
                          onRedeemVoucherTap: () {
                            HapticService.lightImpact();
                            OskVoucherRedeemSheet.show(context);
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      dailyGoalCard,
                      const SizedBox(height: 14),
                      QuickToolsPillRow(
                        licenseCode: settings.licenseCategory.code,
                        onOpenTraps: openTraps,
                        onOpenFlashcards: () {
                          HapticService.lightImpact();
                          context.push('/learn/flashcards');
                        },
                        onOpenSearch: () {
                          HapticService.lightImpact();
                          context.push('/learn/search');
                        },
                        onStartRandomWordExam: () =>
                            _startRandomWordExam(settings.licenseCategory),
                      ),
                      const SizedBox(height: 16),
                      const _GovernmentDisclaimerBanner(
                        bannerKey: Key('dashboard_bottom_disclaimer_banner'),
                        govLinkKey: Key('dashboard_bottom_gov_link'),
                        detailsLinkKey:
                            Key('dashboard_bottom_disclaimer_details_link'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DashboardTopBar extends StatelessWidget {
  final LicenseCategory licenseCategory;
  final int streakDays;
  final bool isProUser;
  final VoidCallback onLicenseTap;
  final VoidCallback onProTap;

  const _DashboardTopBar({
    required this.licenseCategory,
    required this.streakDays,
    this.isProUser = false,
    required this.onLicenseTap,
    required this.onProTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String dayWord = streakDays == 1 ? T.t('dzień') : T.t('dni');

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                T.t('Cześć, Kierowco!'),
                style: AppTypography.headlineMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Semantics(
                button: true,
                label: T.t('Zmień kategorię prawa jazdy i język'),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: onLicenseTap,
                    borderRadius: BorderRadius.circular(999),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        heightFactor: 1.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: colors.border, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.car_detailed,
                                size: 14,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  T.tf('Kat. {code}', <String, Object?>{
                                    'code': licenseCategory.code,
                                  }),
                                  style: AppTypography.labelLarge.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                CupertinoIcons.chevron_down,
                                size: 13,
                                color: colors.textSecondary,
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
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                excludeSemantics: true,
                label: 'Aktualna passa nauki: $streakDays $dayWord',
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  child: Center(
                    widthFactor: 1.0,
                    heightFactor: 1.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.warningSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: colors.warning.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.flame_fill,
                            size: 14,
                            color: colors.warning,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$streakDays $dayWord',
                            style: AppTypography.labelMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                container: true,
                button: true,
                label: T.t('Nauka Jazdy PRO'),
                excludeSemantics: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: onProTap,
                    borderRadius: BorderRadius.circular(999),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        heightFactor: 1.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: colors.proGradient,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isProUser
                                    ? CupertinoIcons.checkmark_seal_fill
                                    : CupertinoIcons.rosette,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'PRO',
                                style: AppTypography.labelMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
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
              const GlobalCommandPaletteTriggerButton(
                key: Key('dashboard_global_search_button'),
              ),
              const ThemeQuickTogglePill(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dane podsumowania gotowości i kontynuacji nauki dla [UnifiedHeroNextStepCard].
@immutable
class UnifiedHeroNextStepData {
  final int passChancePercent;
  final double overallProgress;
  final int answeredQuestions;
  final int totalQuestions;
  final int completedTestsCount;
  final String resumeCategoryTitle;

  const UnifiedHeroNextStepData({
    required this.passChancePercent,
    required this.overallProgress,
    required this.answeredQuestions,
    required this.totalQuestions,
    required this.completedTestsCount,
    required this.resumeCategoryTitle,
  });
}

/// Skonsolidowana karta główna „Twój Następny Krok & Gotowość WORD”,
/// łącząca wynik gotowości, pasek dziennego celu/serii, rekomendowany następny krok
/// oraz rozwijany panel ze szczegółowym raportem [WordPassProbabilityGaugeCard]
/// i 3-punktowym planem [OskDailyStudyPlanCard].
class UnifiedHeroNextStepCard extends StatefulWidget {
  final UnifiedHeroNextStepData data;
  final GamificationSnapshot gamification;
  final WordPassPredictionReport wordPassReport;
  final DateTime? examDate;
  final VoidCallback onOpenStats;
  final VoidCallback onContinueTap;
  final Widget? wordPassGaugeCard;
  final Widget? dailyStudyPlanCard;
  final bool initiallyExpanded;

  const UnifiedHeroNextStepCard({
    super.key,
    required this.data,
    required this.gamification,
    required this.wordPassReport,
    required this.examDate,
    required this.onOpenStats,
    required this.onContinueTap,
    this.wordPassGaugeCard,
    this.dailyStudyPlanCard,
    this.initiallyExpanded = false,
  });

  @override
  State<UnifiedHeroNextStepCard> createState() =>
      _UnifiedHeroNextStepCardState();
}

class _UnifiedHeroNextStepCardState extends State<UnifiedHeroNextStepCard> {
  late bool _isExpanded;
  bool _toggleHovered = false;
  bool _toggleFocused = false;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  void _toggleExpanded() {
    HapticService.selectionClick();
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  String _buildSubtitle() {
    if (widget.examDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final target = DateTime(
        widget.examDate!.year,
        widget.examDate!.month,
        widget.examDate!.day,
      );
      final diff = target.difference(today).inDays;
      if (diff == 0) {
        return T.t('Dzisiaj Twój egzamin państwowy WORD — powodzenia!');
      } else if (diff > 0) {
        return T.tf(
          'Do egzaminu zostało {days} {unit}.',
          <String, Object?>{
            'days': diff,
            'unit': diff == 1 ? T.t('dzień') : T.t('dni'),
          },
        );
      }
    }

    if (widget.data.passChancePercent >= 75) {
      return T.t('Wysoka gotowość! Utrwal trudniejsze pytania i powtórki.');
    }
    if (widget.data.passChancePercent >= 40) {
      return T.t('Dobry kierunek — rozwiąż kolejny test próbny WORD.');
    }
    if (widget.data.answeredQuestions == 0 &&
        widget.data.completedTestsCount == 0) {
      return T.t('Rozpocznij naukę działami i sprawdź się w symulacji WORD.');
    }
    return T.t('Przerabiaj kolejne działy, aby podnieść pewność na egzaminie.');
  }

  Color _aiTextForTier(AppColorExtension colors, WordReadinessTier tier) {
    switch (tier) {
      case WordReadinessTier.expert:
      case WordReadinessTier.high:
        return colors.successText;
      case WordReadinessTier.medium:
        return colors.warningText;
      case WordReadinessTier.low:
        return colors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    final Color gaugeColor = widget.data.passChancePercent >= 75
        ? colors.success
        : widget.data.passChancePercent >= 40
            ? colors.primary
            : colors.warning;

    final Color aiAccent =
        _aiTextForTier(colors, widget.wordPassReport.readinessTier);

    final int streakDays = widget.gamification.currentStreakDays;
    final String dayWord = streakDays == 1 ? T.t('dzień') : T.t('dni');
    final bool goalDone = widget.gamification.isDailyGoalCompleted;
    final Color goalColor = goalDone ? colors.success : colors.primary;

    final String recommendedStep = widget.wordPassReport.boostActions.isNotEmpty
        ? widget.wordPassReport.boostActions.first.description
        : T.tf('Kontynuuj dział: {title}', <String, Object?>{
            'title': widget.data.resumeCategoryTitle,
          });

    final Widget resolvedDailyPlanCard =
        widget.dailyStudyPlanCard ?? const OskDailyStudyPlanCard();
    final Widget resolvedWordPassGaugeCard = widget.wordPassGaugeCard ??
        WordPassProbabilityGaugeCard(
          report: widget.wordPassReport,
        );

    return AppCard(
      key: const Key('unified_hero_next_step_card'),
      padding: const EdgeInsets.all(20),
      borderColor: gaugeColor.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.sparkles,
                            size: 13,
                            color: colors.primaryText,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              T.t('Twój Następny Krok & Gotowość WORD'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelMedium.copyWith(
                                color: colors.primaryText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      T.t('Szansa na zdanie egzaminu'),
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _buildSubtitle(),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textCaption,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Semantics(
                container: true,
                button: true,
                label: T.t('Szansa na zdanie egzaminu'),
                value: '${widget.data.passChancePercent}%',
                hint: T.t('Otwórz szczegółowe statystyki'),
                excludeSemantics: true,
                child: InkWell(
                  key: const Key('dashboard_open_statistics_gauge'),
                  onTap: widget.onOpenStats,
                  borderRadius: BorderRadius.circular(999),
                  child: CircularPercentIndicator(
                    radius: 41,
                    lineWidth: 8,
                    percent:
                        (widget.data.passChancePercent / 100.0).clamp(0.0, 1.0),
                    animation: !reduceMotion,
                    animationDuration: reduceMotion ? 0 : 550,
                    circularStrokeCap: CircularStrokeCap.round,
                    backgroundColor: colors.border,
                    progressColor: gaugeColor,
                    center: Padding(
                      padding: const EdgeInsets.all(6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${widget.data.passChancePercent}%',
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProgressBar(progress: widget.data.overallProgress),
          const SizedBox(height: 14),
          Container(
            key: const Key('unified_hero_daily_streak_strip'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _HeroCompactPill(
                      icon: goalDone
                          ? Icons.check_circle_rounded
                          : CupertinoIcons.bolt_fill,
                      label: T.tf('Cel dnia: {done}/{target}', <String, Object?>{
                        'done': widget.gamification.todayQuestionsCount,
                        'target': widget.gamification.dailyGoalTarget,
                      }),
                      color: goalDone ? colors.successText : colors.primaryText,
                    ),
                    _HeroCompactPill(
                      icon: CupertinoIcons.flame_fill,
                      label: '$streakDays $dayWord',
                      color: colors.warningText,
                    ),
                    _HeroCompactPill(
                      icon: Icons.analytics_rounded,
                      label: T.tf('AI WORD: {percent}%', <String, Object?>{
                        'percent': widget.wordPassReport.probabilityPercent,
                      }),
                      color: aiAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: widget.gamification.dailyGoalRatio.clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: colors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(goalColor),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.explore_rounded,
                      size: 16,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        recommendedStep,
                        key: const Key('unified_hero_recommended_step_text'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('unified_hero_continue_cta'),
            onPressed: widget.onContinueTap,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(CupertinoIcons.play_fill, size: 18),
            label: Text(
              T.tf('Kontynuuj naukę (Dział: {title})', <String, Object?>{
                'title': widget.data.resumeCategoryTitle,
              }),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: colors.border),
          const SizedBox(height: 10),
          Semantics(
            container: true,
            button: true,
            toggled: _isExpanded,
            label: T.t('Szczegóły analizy AI i plan dnia (3 kroki)'),
            excludeSemantics: true,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _toggleHovered = true),
              onExit: (_) => setState(() => _toggleHovered = false),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const Key('dashboard_expand_ai_plan_toggle'),
                  onTap: _toggleExpanded,
                  onFocusChange: (focused) =>
                      setState(() => _toggleFocused = focused),
                  borderRadius: BorderRadius.circular(12),
                  hoverColor: colors.surfaceElevated,
                  focusColor: colors.primary.withValues(alpha: 0.08),
                  highlightColor: colors.primary.withValues(alpha: 0.06),
                  child: AnimatedContainer(
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _toggleFocused
                          ? colors.primary.withValues(alpha: 0.08)
                          : (_toggleHovered || _isExpanded)
                              ? colors.surfaceElevated
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.sparkles,
                          size: 17,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            T.t('Szczegóły analizy AI i plan dnia (3 kroki)'),
                            style: AppTypography.labelLarge.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: _isExpanded ? 0.5 : 0.0,
                          duration: animDuration,
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 22,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Builder(
            builder: (BuildContext context) {
              final Widget expandedContent = _isExpanded
                  ? Padding(
                      key: const Key('unified_hero_expanded_panel'),
                      padding: const EdgeInsets.only(top: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          resolvedDailyPlanCard,
                          const SizedBox(height: 12),
                          resolvedWordPassGaugeCard,
                        ],
                      ),
                    )
                  : const SizedBox.shrink();

              if (reduceMotion) return expandedContent;
              return AnimatedSize(
                duration: animDuration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: expandedContent,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HeroCompactPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _HeroCompactPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResponsiveBentoPair extends StatelessWidget {
  final Widget first;
  final Widget second;
  final double spacing;

  const _ResponsiveBentoPair({
    required this.first,
    required this.second,
    this.spacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    if (textScale >= 1.45) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          SizedBox(height: spacing),
          second,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: first),
          SizedBox(width: spacing),
          Expanded(child: second),
        ],
      ),
    );
  }
}

class _BentoTile extends StatelessWidget {
  final Key? tileKey;
  final String title;
  final IconData icon;
  final Color accentColor;
  final String primaryValue;
  final Widget footer;
  final VoidCallback onTap;

  const _BentoTile({
    this.tileKey,
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.primaryValue,
    required this.footer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      key: tileKey,
      onTap: onTap,
      borderRadius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: accentColor),
              ),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: colors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                primaryValue,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              footer,
            ],
          ),
        ],
      ),
    );
  }
}

class _ExamLastScorePill extends StatelessWidget {
  final int? lastScore;

  const _ExamLastScorePill({required this.lastScore});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String label = lastScore != null
        ? T.tf('Ostatni: {score} / 74 pkt', <String, Object?>{
            'score': lastScore,
          })
        : T.t('Ostatni: — / 74 pkt');
    final Color textColor = lastScore == null
        ? colors.textCaption
        : (lastScore! >= 68 ? colors.successText : colors.error);

    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.labelMedium.copyWith(
        color: textColor,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Kompaktowa siatka 2×2 czterech narzędzi szybkiego treningu na [DashboardScreen]
/// („Szybki Trening i Narzędzia”), zastępująca pełnoszerokościowe banery pionowe.
class QuickToolsPillRow extends StatelessWidget {
  final String licenseCode;
  final VoidCallback onOpenTraps;
  final VoidCallback onOpenFlashcards;
  final VoidCallback onOpenSearch;
  final VoidCallback onStartRandomWordExam;

  const QuickToolsPillRow({
    super.key = const Key('quick_tools_pill_row'),
    required this.licenseCode,
    required this.onOpenTraps,
    required this.onOpenFlashcards,
    required this.onOpenSearch,
    required this.onStartRandomWordExam,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.bolt_rounded,
              size: 16,
              color: colors.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                T.t('Szybki Trening i Narzędzia'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _ResponsiveBentoPair(
          spacing: 10,
          first: _QuickToolCompactTile(
            tileKey: const Key('dashboard_exam_traps_card'),
            title: T.t('Top 100 Pułapek Egzaminacyjnych'),
            subtitle: T.tf(
              'Kat. {code} • 3 pkt',
              <String, Object?>{'code': licenseCode},
            ),
            icon: Icons.warning_amber_rounded,
            accentColor: colors.warning,
            onTap: onOpenTraps,
          ),
          second: _QuickToolCompactTile(
            tileKey: const Key('dashboard_flashcards_card'),
            title: T.t('Szybkie Fiszki Egzaminacyjne'),
            subtitle: T.tf(
              'Kat. {code} • Swipe',
              <String, Object?>{'code': licenseCode},
            ),
            icon: Icons.style_rounded,
            accentColor: colors.secondary,
            onTap: onOpenFlashcards,
          ),
        ),
        const SizedBox(height: 10),
        _ResponsiveBentoPair(
          spacing: 10,
          first: _QuickToolCompactTile(
            tileKey: const Key('dashboard_search_questions_card'),
            title: T.t('Wyszukiwarka Pytań'),
            subtitle: T.t('#ID, treść i znaki'),
            icon: CupertinoIcons.search,
            accentColor: colors.primary,
            onTap: onOpenSearch,
          ),
          second: _QuickToolCompactTile(
            tileKey: const Key('dashboard_random_word_exam_card'),
            title: T.t('Losowy Egzamin WORD 1-Click'),
            subtitle: T.t('Arkusz 32 pytań'),
            icon: CupertinoIcons.play_circle_fill,
            accentColor: colors.success,
            onTap: onStartRandomWordExam,
          ),
        ),
      ],
    );
  }
}

class _QuickToolCompactTile extends StatelessWidget {
  final Key tileKey;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _QuickToolCompactTile({
    required this.tileKey,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return AppCard(
      key: tileKey,
      onTap: onTap,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      borderColor: accentColor.withValues(alpha: isDark ? 0.35 : 0.25),
      semanticLabel: '$title, $subtitle',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 18,
                color: accentColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMedium.copyWith(
                      height: 1.2,
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      height: 1.2,
                      color: colors.textCaption,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickCategoryLanguageSheet extends ConsumerWidget {
  const _QuickCategoryLanguageSheet();

  static String _licenseSubtitle(LicenseCategory category) {
    return switch (category) {
      LicenseCategory.a => T.t('Motocykle'),
      LicenseCategory.b => T.t('Osobowe'),
      LicenseCategory.c => T.t('Ciężarowe'),
      LicenseCategory.d => T.t('Autobusy'),
      LicenseCategory.t => T.t('Ciągniki'),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);
    final notifier = ref.read(appSettingsProvider.notifier);
    final colors = context.appColors;

    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  T.t('Kategoria'),
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final category in LicenseCategory.values)
                      _SheetOptionTile(
                        isSelected: settings.licenseCategory == category,
                        onTap: () {
                          HapticService.selectionClick();
                          notifier.setLicenseCategory(category);
                        },
                        leading: Image.asset(
                          'assets/kat${category.code}.png',
                          width: 28,
                          height: 28,
                          fit: BoxFit.contain,
                        ),
                        title: T.tf('Kat. {code}', <String, Object?>{
                          'code': category.code,
                        }),
                        subtitle: _licenseSubtitle(category),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  T.t('Język'),
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final lang in AppLanguage.values)
                      _SheetOptionTile(
                        isSelected: settings.language == lang,
                        onTap: () {
                          HapticService.selectionClick();
                          notifier.setLanguage(lang);
                        },
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.asset(
                            'assets/flag${lang.shortLabel}.png',
                            width: 28,
                            height: 20,
                            fit: BoxFit.cover,
                          ),
                        ),
                        title: lang.shortLabel,
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const _GovernmentDisclaimerBanner(
                  bannerKey: Key('dashboard_government_disclaimer_banner'),
                  govLinkKey: Key('dashboard_gov_source_link'),
                  detailsLinkKey: Key('dashboard_disclaimer_details_link'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GovernmentDisclaimerBanner extends StatelessWidget {
  final Key bannerKey;
  final Key govLinkKey;
  final Key detailsLinkKey;

  const _GovernmentDisclaimerBanner({
    required this.bannerKey,
    required this.govLinkKey,
    required this.detailsLinkKey,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      key: bannerKey,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: <Widget>[
          Text(
            T.t(
              'Pytania pochodzą z oficjalnej publicznej bazy pytań egzaminacyjnych Ministerstwa Infrastruktury RP. Aplikacja jest niezależnym narzędziem edukacyjnym i nie jest oficjalnie powiązana z WORD ani organami administracji państwowej.',
            ),
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textCaption,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: <Widget>[
              Semantics(
                link: true,
                child: InkWell(
                  key: govLinkKey,
                  onTap: () async {
                    final uri = Uri.parse(
                      DataSourcesDisclaimerScreen.ministrySourceUrl,
                    );
                    await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    child: Center(
                      widthFactor: 1.0,
                      heightFactor: 1.0,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          DataSourcesDisclaimerScreen.ministrySourceUrl,
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.primaryText,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                link: true,
                child: InkWell(
                  key: detailsLinkKey,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DataSourcesDisclaimerScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    child: Center(
                      widthFactor: 1.0,
                      heightFactor: 1.0,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          T.t('Źródła danych i zastrzeżenie prawne'),
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.textCaption,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetOptionTile extends StatelessWidget {
  final bool isSelected;
  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final String? subtitle;

  const _SheetOptionTile({
    required this.isSelected,
    required this.onTap,
    required this.leading,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Semantics(
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? colors.primary.withValues(alpha: 0.12)
                : colors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? colors.primary : colors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelLarge.copyWith(
                      color: isSelected ? colors.primaryText : colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textCaption,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardLoadingSkeleton extends StatelessWidget {
  final Widget topBar;
  final bool isDesktop;
  final bool showOskBanners;

  const _DashboardLoadingSkeleton({
    required this.topBar,
    required this.isDesktop,
    required this.showOskBanners,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Widget skeletonContent = Column(
      key: const Key('dashboard_loading_skeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        topBar,
        if (showOskBanners) ...[
          const SizedBox(height: 12),
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          height: isDesktop ? 210 : 184,
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Container(
                height: 128,
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                height: 128,
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          height: 108,
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ],
    );

    final Widget wrapped = AnimatedOpacity(
      opacity: 1.0,
      duration: disableAnimations ? Duration.zero : const Duration(milliseconds: 180),
      child: skeletonContent,
    );

    if (isDesktop) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
        child: wrapped,
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: wrapped,
        ),
      ),
    );
  }
}


