import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/review_prompt_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/notification_permission_dialog.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wsteczny alias zachowujący pełną kompatybilność z istniejącym kodem (`Koniec`) i testami.
typedef Koniec = SessionSummaryScreen;

/// Argumenty trasy przekazywane do ekranu podsumowania ukończonego działu.
@immutable
class SessionSummaryArgs {
  final int categoryIndex;
  final int licenseIndex;
  final int? correctCount;
  final int? totalCount;
  final List<int>? wrongQuestionIds;
  final int? xpEarned;
  final bool? isFullCategoryCompleted;

  const SessionSummaryArgs({
    this.categoryIndex = 0,
    this.licenseIndex = 1,
    this.correctCount,
    this.totalCount,
    this.wrongQuestionIds,
    this.xpEarned,
    this.isFullCategoryCompleted,
  });
}

/// Angażujący ekran podsumowania ukończonego działu tematycznego ze sprężystą
/// animacją trofeum, statystykami skuteczności, zdobytym XP, passą oraz 3 akcjami.
class SessionSummaryScreen extends StatefulWidget {
  final int? categoryIndex;
  final int? licenseIndex;
  final int? correctCount;
  final int? totalCount;
  final List<int>? wrongQuestionIds;
  final int? xpEarned;
  final bool? isFullCategoryCompleted;

  const SessionSummaryScreen({
    super.key,
    this.categoryIndex,
    this.licenseIndex,
    this.correctCount,
    this.totalCount,
    this.wrongQuestionIds,
    this.xpEarned,
    this.isFullCategoryCompleted,
  });

  @override
  State<SessionSummaryScreen> createState() => _SessionSummaryScreenState();
}

class _SessionSummaryScreenState extends State<SessionSummaryScreen> {
  bool _hasEvaluatedReviewPrompt = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasEvaluatedReviewPrompt) return;
      _hasEvaluatedReviewPrompt = true;
      _evaluateCategoryReviewPrompt();
    });
  }

  void _evaluateCategoryReviewPrompt() {
    final stats = _computeStats();
    final questionRepo = QuestionRepository.instance;
    final int fullCategoryCount = questionRepo.isInitialized
        ? questionRepo
            .getQuestionsForThematicCategory(
              stats.categoryIndex,
              stats.licenseCode,
            )
            .length
        : 0;
    final bool completedWholeCategory = widget.isFullCategoryCompleted ??
        (fullCategoryCount > 0 && stats.totalCount >= fullCategoryCount);

    SharedPreferences? providedPrefs;
    try {
      providedPrefs = ProviderScope.containerOf(context, listen: false)
          .read(sharedPreferencesProvider);
    } catch (_) {}

    unawaited(
      ReviewPromptService.instance.maybeRequestReviewAfterCategory(
        correctCount: stats.correctCount,
        totalCount: stats.totalCount,
        isFullCategoryCompleted: completedWholeCategory,
        prefs: providedPrefs,
      ),
    );
  }
  int? _resolveLicenseIndexFromProvider() {
    try {
      return ProviderScope.containerOf(context, listen: false)
          .read(appSettingsProvider)
          .licenseCategory
          .legacyIndex;
    } catch (_) {
      return null;
    }
  }

  bool _shouldShowReminderOptIn() {
    try {
      return !ProviderScope.containerOf(context, listen: false)
          .read(appSettingsProvider)
          .notificationsEnabled;
    } catch (_) {
      return false;
    }
  }

  _SessionSummaryStats _computeStats() {
    final progressRepo = ProgressRepository.instance;
    final questionRepo = QuestionRepository.instance;

    final int licenseIndex = widget.licenseIndex ??
        _resolveLicenseIndexFromProvider() ??
        progressRepo.selectedLicenseIndex;
    final String licenseCode =
        UserProgressModel.licenseCodeForIndex(licenseIndex);

    final int categoryIndex = (widget.categoryIndex ??
            progressRepo.getLastThematicCategoryIndex(licenseIndex) ??
            0)
        .clamp(0, dashboardThematicCategories.length - 1);

    final List<QuestionModel> categoryQuestions = questionRepo.isInitialized
        ? questionRepo.getQuestionsForThematicCategory(categoryIndex, licenseCode)
        : const <QuestionModel>[];

    final List<int> resolvedWrongIds;
    if (widget.wrongQuestionIds != null) {
      resolvedWrongIds = widget.wrongQuestionIds!;
    } else if (progressRepo.isInitialized && categoryQuestions.isNotEmpty) {
      resolvedWrongIds = <int>[
        for (final q in categoryQuestions)
          if (progressRepo.getQuestionProgress(licenseCode, q.id).status ==
              QuestionStatus.wrong)
            q.id,
      ];
    } else {
      resolvedWrongIds = const <int>[];
    }

    final int total = widget.totalCount ?? categoryQuestions.length;
    final int correct;
    if (widget.correctCount != null) {
      correct = widget.correctCount!;
    } else if (progressRepo.isInitialized && categoryQuestions.isNotEmpty) {
      correct = progressRepo.getCorrectCountForQuestions(
        licenseCode,
        categoryQuestions.map((q) => q.id),
      );
    } else {
      correct = 0;
    }

    final int accuracyPercent =
        total <= 0 ? 100 : ((correct / total) * 100).round().clamp(0, 100);
    final int xpEarned = widget.xpEarned ?? (correct * 10 + 50);
    final int streakDays = progressRepo.isInitialized
        ? progressRepo.calculateStudyStreakDays()
        : 0;

    return _SessionSummaryStats(
      categoryIndex: categoryIndex,
      licenseIndex: licenseIndex,
      licenseCode: licenseCode,
      categoryTitle: T.t(dashboardThematicCategories[categoryIndex]),
      correctCount: correct,
      wrongIds: resolvedWrongIds,
      totalCount: total,
      accuracyPercent: accuracyPercent,
      xpEarned: xpEarned,
      streakDays: streakDays,
    );
  }

  int _findNextCategoryIndex(int currentCategory, String licenseCode) {
    final questionRepo = QuestionRepository.instance;
    const int count = 22;
    if (!questionRepo.isInitialized) {
      return (currentCategory + 1) % count;
    }
    for (int offset = 1; offset <= count; offset++) {
      final candidate = (currentCategory + offset) % count;
      if (questionRepo
          .getQuestionsForThematicCategory(candidate, licenseCode)
          .isNotEmpty) {
        return candidate;
      }
    }
    return (currentCategory + 1) % count;
  }

  void _startMistakeDrill(_SessionSummaryStats stats) {
    if (stats.wrongIds.isEmpty) return;
    HapticService.mediumImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.pushReplacement(
        '/learn/category/${stats.categoryIndex}?q=0',
        extra: QuestionRouteArgs(
          kategoriaPrawaJazdy: stats.licenseIndex,
          index: const <int>[],
          questionIds: stats.wrongIds,
          currentPos: 0,
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: stats.licenseIndex,
            index: const <int>[],
            questionIds: stats.wrongIds,
            akutlanyIndexPyt: 0,
            indexKategorii: stats.categoryIndex,
          ),
        ),
      );
    }
  }

  void _openNextCategory(_SessionSummaryStats stats) {
    HapticService.lightImpact();
    final int nextCat =
        _findNextCategoryIndex(stats.categoryIndex, stats.licenseCode);
    final List<int> nextIds = QuestionRepository.instance.isInitialized
        ? QuestionRepository.instance
            .getQuestionsForThematicCategory(nextCat, stats.licenseCode)
            .map((q) => q.id)
            .toList()
        : const <int>[];

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.pushReplacement(
        '/learn/category/$nextCat?q=0',
        extra: QuestionRouteArgs(
          kategoriaPrawaJazdy: stats.licenseIndex,
          index: const <int>[],
          questionIds: nextIds,
          currentPos: 0,
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: stats.licenseIndex,
            index: const <int>[],
            questionIds: nextIds,
            akutlanyIndexPyt: 0,
            indexKategorii: nextCat,
          ),
        ),
      );
    }
  }

  void _backToCategories() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/learn');
      }
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const Kategorie()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final stats = _computeStats();
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);
    final int wrongCount = stats.wrongIds.length;
    final String dayWord = stats.streakDays == 1 ? T.t('dzień') : T.t('dni');

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: T.t('Wstecz'),
          icon: const Padding(
            padding: EdgeInsets.only(left: 5),
            child: Icon(Icons.arrow_back_ios, size: 18),
          ),
          onPressed: () {
            final GoRouter? router = GoRouter.maybeOf(context);
            if (router?.canPop() ?? false) {
              context.pop();
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              router?.go('/learn');
            }
          },
        ),
        title: Text(
          T.t('Podsumowanie działu'),
          style: AppTypography.titleLarge.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: TweenAnimationBuilder<double>(
                    key: const Key('summary_trophy_animation'),
                    tween: Tween<double>(begin: 0.35, end: 1.0),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) {
                      return Transform.scale(
                        scale: scale,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 118,
                      height: 118,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            colors.warningSurface,
                            colors.warning.withValues(alpha: 0.18),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.warning.withValues(alpha: 0.45),
                          width: 1.5,
                        ),
                      ),
                      child: Image.asset(
                        'assets/trophy.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  T.t('Gratulacje! Ukończono dział'),
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  stats.categoryTitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        T.tf(
                          '{percent}% poprawnych odpowiedzi',
                          <String, Object?>{'percent': stats.accuracyPercent},
                        ),
                        key: const Key('summary_accuracy_text'),
                        textAlign: TextAlign.center,
                        style: AppTypography.titleLarge.copyWith(
                          color: stats.accuracyPercent >= 75
                              ? colors.success
                              : colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (stats.accuracyPercent / 100).clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: colors.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            stats.accuracyPercent >= 75
                                ? colors.success
                                : colors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: T.t('Opanowane pytania'),
                              value: '${stats.correctCount}',
                              valueColor: colors.success,
                              backgroundColor: colors.successSurface,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricTile(
                              label: T.t('Błędy do poprawy'),
                              value: '$wrongCount',
                              valueColor: wrongCount > 0
                                  ? colors.error
                                  : colors.textSecondary,
                              backgroundColor: wrongCount > 0
                                  ? colors.errorSurface
                                  : colors.surfaceElevated,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              key: const Key('summary_xp_pill'),
                              label: T.t('Zdobyte doświadczenie'),
                              value: '+${stats.xpEarned} XP',
                              valueColor: colors.primary,
                              backgroundColor:
                                  colors.primary.withValues(alpha: 0.12),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricTile(
                              key: const Key('summary_streak_pill'),
                              label: T.t('Dzienna passa'),
                              value: '🔥 ${stats.streakDays} $dayWord',
                              valueColor: colors.warning,
                              backgroundColor: colors.warningSurface,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('summary_fix_mistakes_button'),
                  onPressed:
                      wrongCount > 0 ? () => _startMistakeDrill(stats) : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    backgroundColor: colors.error,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: colors.surfaceElevated,
                    disabledForegroundColor: colors.textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(
                    T.tf(
                      'Popraw błędne pytania z tego działu ({count})',
                      <String, Object?>{'count': wrongCount},
                    ),
                    style: AppTypography.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('summary_next_category_button'),
                  onPressed: () => _openNextCategory(stats),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    backgroundColor: colors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    T.t('Kolejny dział tematyczny →'),
                    style: AppTypography.labelLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  key: const Key('summary_back_to_categories_button'),
                  onPressed: _backToCategories,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    foregroundColor: colors.textPrimary,
                    side: BorderSide(color: colors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    T.t('Wróć do listy działów'),
                    style: AppTypography.labelLarge.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_shouldShowReminderOptIn()) ...[
                  const SizedBox(height: 16),
                  AppCard(
                    key: const Key('summary_reminder_opt_in_card'),
                    padding: const EdgeInsets.all(14),
                    borderRadius: 16,
                    showShadow: false,
                    backgroundColor: colors.primary.withValues(alpha: 0.08),
                    borderColor: colors.primary.withValues(alpha: 0.25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          T.t('Przypomnimy Ci o powtórkach przed egzaminem w WORD'),
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const Key('summary_enable_reminders_button'),
                          onPressed: () async {
                            await NotificationPermissionCoordinator
                                .promptAndEnable(context);
                            if (mounted) {
                              setState(() {});
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.notifications_active_outlined),
                          label: Text(
                            T.t('Włącz przypomnienia'),
                            softWrap: true,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

@immutable
class _SessionSummaryStats {
  final int categoryIndex;
  final int licenseIndex;
  final String licenseCode;
  final String categoryTitle;
  final int correctCount;
  final List<int> wrongIds;
  final int totalCount;
  final int accuracyPercent;
  final int xpEarned;
  final int streakDays;

  const _SessionSummaryStats({
    required this.categoryIndex,
    required this.licenseIndex,
    required this.licenseCode,
    required this.categoryTitle,
    required this.correctCount,
    required this.wrongIds,
    required this.totalCount,
    required this.accuracyPercent,
    required this.xpEarned,
    required this.streakDays,
  });
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color backgroundColor;

  const _MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleMedium.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

