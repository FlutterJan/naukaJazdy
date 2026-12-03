import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/progress_bar.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

/// Zbiorczy stan 5 etapów ścieżki „Przepustka do Auta – Kurs Teoretyczny OSK”.
@immutable
class DashboardOskPassData {
  final int completedModules;
  final int totalModules;
  final int completedTraps;
  final int totalTraps;
  final int reviewCount;
  final bool internalExamPassed;

  const DashboardOskPassData({
    this.completedModules = 0,
    this.totalModules = 15,
    this.completedTraps = 0,
    this.totalTraps = 100,
    this.reviewCount = 0,
    this.internalExamPassed = false,
  });

  double get overallCompletionRatio {
    final double modulesRatio =
        totalModules <= 0 ? 0.0 : (completedModules / totalModules).clamp(0.0, 1.0);
    final double trapsRatio =
        totalTraps <= 0 ? 0.0 : (completedTraps / totalTraps).clamp(0.0, 1.0);
    final double examRatio = internalExamPassed ? 1.0 : 0.0;
    return (0.5 * modulesRatio + 0.3 * trapsRatio + 0.2 * examRatio)
        .clamp(0.0, 1.0);
  }
}

/// Kompaktowy baner wejścia do Kursu OSK na ekranach mobilnych (`< 1024 px`)
/// ze zintegrowanym przyciskiem aktywacji vouchera OSK.
class MobileOskCourseBanner extends StatelessWidget {
  final DashboardOskPassData oskPass;
  final VoidCallback onTap;
  final VoidCallback? onRedeemVoucherTap;

  const MobileOskCourseBanner({
    super.key,
    required this.oskPass,
    required this.onTap,
    this.onRedeemVoucherTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String examStatus = oskPass.internalExamPassed
        ? T.t('Zaliczony')
        : T.t('Oczekuje');

    return AppCard(
      key: const Key('mobile_osk_course_banner'),
      onTap: onTap,
      borderRadius: 18,
      borderColor: colors.primary.withValues(alpha: 0.30),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  CupertinoIcons.rosette,
                  size: 22,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      T.t('Twój Kurs OSK – Przepustka do Auta'),
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${T.t('Moduły E-Wykładów')}: ${oskPass.completedModules}/${oskPass.totalModules} • '
                      '${T.t('Egzamin Wewnętrzny')}: $examStatus',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.primary,
              ),
            ],
          ),
          if (onRedeemVoucherTap != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colors.border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      T.t('Masz kod ze swojej szkoły jazdy?'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _MobileOskVoucherPillButton(
                    key: const Key('dashboard_osk_voucher_button'),
                    onTap: onRedeemVoucherTap!,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MobileOskVoucherPillButton extends StatefulWidget {
  final VoidCallback onTap;

  const _MobileOskVoucherPillButton({
    super.key,
    required this.onTap,
  });

  @override
  State<_MobileOskVoucherPillButton> createState() =>
      _MobileOskVoucherPillButtonState();
}

class _MobileOskVoucherPillButtonState
    extends State<_MobileOskVoucherPillButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 140);

    return Semantics(
      button: true,
      label: T.t('Aktywuj kod ze szkoły jazdy OSK'),
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (focused) => setState(() => _focused = focused),
            borderRadius: BorderRadius.circular(12),
            hoverColor: colors.primary.withValues(alpha: 0.14),
            splashColor: colors.primary.withValues(alpha: 0.16),
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 38),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _hovered
                    ? colors.primary.withValues(alpha: 0.16)
                    : colors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _focused
                      ? colors.primary
                      : colors.primary.withValues(alpha: 0.30),
                  width: _focused ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.qr_code_2_rounded,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    T.t('Kod OSK'),
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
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

/// Wielokolumnowy układ Bento Grid 16:9 dla ekranów laptopowych (`>= 1024 px`).
class DesktopBentoDashboard extends StatelessWidget {
  final LicenseCategory licenseCategory;
  final int passChancePercent;
  final double overallProgress;
  final int answeredQuestions;
  final int totalQuestions;
  final int passedTestsCount;
  final int totalTestsCount;
  final int? lastTestScore;
  final int wrongCount;
  final int favoriteCount;
  final DateTime? examDate;
  final String resumeCategoryTitle;
  final bool reduceMotion;
  final bool showOskPassCard;
  final DashboardOskPassData oskPass;
  final Widget topBar;
  final Widget dailyGoalCard;
  final Widget? dailyStudyPlanCard;
  final Widget? wordPassProbabilityCard;
  final Widget disclaimerBanner;
  final VoidCallback onStartWordExam;
  final VoidCallback onContinueLearning;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenOskCourse;
  final VoidCallback onOpenLearn;
  final VoidCallback onOpenExamHub;
  final VoidCallback onOpenReviewCenter;
  final VoidCallback onOpenTraps;
  final VoidCallback onOpenSignsAndIntersections;
  final VoidCallback onOpenIntersectionsSimulator;
  final VoidCallback onOpenPractical;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenFlashcards;

  const DesktopBentoDashboard({
    super.key,
    required this.licenseCategory,
    required this.passChancePercent,
    required this.overallProgress,
    required this.answeredQuestions,
    required this.totalQuestions,
    required this.passedTestsCount,
    required this.totalTestsCount,
    required this.lastTestScore,
    required this.wrongCount,
    required this.favoriteCount,
    required this.examDate,
    required this.resumeCategoryTitle,
    required this.reduceMotion,
    this.showOskPassCard = true,
    required this.oskPass,
    required this.topBar,
    required this.dailyGoalCard,
    this.dailyStudyPlanCard,
    this.wordPassProbabilityCard,
    required this.disclaimerBanner,
    required this.onStartWordExam,
    required this.onContinueLearning,
    required this.onOpenStats,
    required this.onOpenOskCourse,
    required this.onOpenLearn,
    required this.onOpenExamHub,
    required this.onOpenReviewCenter,
    required this.onOpenTraps,
    required this.onOpenSignsAndIntersections,
    required this.onOpenIntersectionsSimulator,
    required this.onOpenPractical,
    required this.onOpenSearch,
    required this.onOpenFlashcards,
  });

  @override
  Widget build(BuildContext context) {
    final double learnRatio = totalQuestions <= 0
        ? 0.0
        : (answeredQuestions / totalQuestions).clamp(0.0, 1.0);
    final colors = context.appColors;
    final bool hasBothAnalyticsCards =
        wordPassProbabilityCard != null && dailyStudyPlanCard != null;

    return SingleChildScrollView(
      key: const Key('desktop_bento_dashboard'),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              topBar,
              const SizedBox(height: 14),
              // Górny rząd Bento (2/3 Hero + opcjonalnie 1/3 Przepustka do Auta)
              if (showOskPassCard)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 2,
                        child: _DesktopHeroCard(
                          licenseCategory: licenseCategory,
                          passChancePercent: passChancePercent,
                          overallProgress: overallProgress,
                          answeredQuestions: answeredQuestions,
                          totalQuestions: totalQuestions,
                          passedTestsCount: passedTestsCount,
                          totalTestsCount: totalTestsCount,
                          lastTestScore: lastTestScore,
                          examDate: examDate,
                          resumeCategoryTitle: resumeCategoryTitle,
                          reduceMotion: reduceMotion,
                          onOpenStats: onOpenStats,
                          onStartWordExam: onStartWordExam,
                          onContinueLearning: onContinueLearning,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 1,
                        child: _DesktopOskPassCard(
                          oskPass: oskPass,
                          reduceMotion: reduceMotion,
                          onContinueLecture: onOpenOskCourse,
                        ),
                      ),
                    ],
                  ),
                )
              else
                _DesktopHeroCard(
                  licenseCategory: licenseCategory,
                  passChancePercent: passChancePercent,
                  overallProgress: overallProgress,
                  answeredQuestions: answeredQuestions,
                  totalQuestions: totalQuestions,
                  passedTestsCount: passedTestsCount,
                  totalTestsCount: totalTestsCount,
                  lastTestScore: lastTestScore,
                  examDate: examDate,
                  resumeCategoryTitle: resumeCategoryTitle,
                  reduceMotion: reduceMotion,
                  onOpenStats: onOpenStats,
                  onStartWordExam: onStartWordExam,
                  onContinueLearning: onContinueLearning,
                ),
              const SizedBox(height: 14),
              // Zintegrowany 2-kolumnowy wiersz analityczny (50% / 50%)
              if (hasBothAnalyticsCards) ...[
                Row(
                  key: const Key('desktop_bento_analytics_row'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: wordPassProbabilityCard!),
                    const SizedBox(width: 16),
                    Expanded(child: dailyStudyPlanCard!),
                  ],
                ),
                const SizedBox(height: 14),
              ] else if (wordPassProbabilityCard != null) ...[
                wordPassProbabilityCard!,
                const SizedBox(height: 14),
              ] else if (dailyStudyPlanCard != null) ...[
                dailyStudyPlanCard!,
                const SizedBox(height: 14),
              ],
              // Środkowy rząd: Dzienny cel + szybkie skróty nauki i powtórek
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 2,
                      child: dailyGoalCard,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _DesktopCompactMetricTile(
                              key: const Key('desktop_bento_learn_tile'),
                              title: T.t('Nauka działami'),
                              subtitle: T.tf(
                                '{answered} / {total} pytań',
                                <String, Object?>{
                                  'answered': answeredQuestions,
                                  'total': totalQuestions,
                                },
                              ),
                              icon: CupertinoIcons.book_fill,
                              accentColor: colors.primary,
                              progress: learnRatio,
                              onTap: onOpenLearn,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: _DesktopCompactMetricTile(
                              key: const Key('desktop_bento_review_tile'),
                              title: T.t('Powtórka Błędów i Zapisane'),
                              subtitle:
                                  '${T.tf('{count} do powtórki', <String, Object?>{'count': wrongCount})} • ${T.tf('Zapisane: {count}', <String, Object?>{'count': favoriteCount})}',
                              icon: CupertinoIcons.bookmark_fill,
                              accentColor:
                                  wrongCount > 0 ? colors.error : colors.warning,
                              onTap: onOpenReviewCenter,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Dolny rząd Bento (3 równe kolumny)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _DesktopBottomBentoCard(
                        key: const Key('desktop_bento_traps_card'),
                        emoji: '🔥',
                        title: T.t('Top 100 Pułapek Egzaminacyjnych WORD'),
                        description: T.tf(
                          'Kat. {code} • Tylko pytania za 3 pkt • Tramwaje, policjant, przeczenia',
                          <String, Object?>{'code': licenseCategory.code},
                        ),
                        badgeText: '${oskPass.completedTraps}/${oskPass.totalTraps}',
                        accentColor: colors.warning,
                        actionLabel: T.t('Trenuj pułapki'),
                        onTap: onOpenTraps,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _DesktopBottomBentoCard(
                        key: const Key('desktop_bento_signs_card'),
                        emoji: '🛑',
                        title: T.t('Znaki Drogowe 1:1 & Symulator Skrzyżowań'),
                        description: T.t(
                          'Oficjalne tarcze 1:1 wg Czerwonej Księgi oraz interaktywny symulator pierwszeństwa',
                        ),
                        badgeText: T.t('418 znaków'),
                        accentColor: colors.success,
                        actionLabel: T.t('Katalog znaków'),
                        secondaryActionLabel: T.t('Symulator skrzyżowań'),
                        onSecondaryTap: onOpenIntersectionsSimulator,
                        onTap: onOpenSignsAndIntersections,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _DesktopBottomBentoCard(
                        key: const Key('desktop_bento_practical_card'),
                        emoji: '🚗',
                        title: T.t(
                          'Pod Maską i Światła (Przygotowanie do placu manewrowego)',
                        ),
                        description: T.t(
                          'Zadanie 1 na egzaminie praktycznym: płyny eksploatacyjne, światła i sygnały',
                        ),
                        badgeText: T.t('Plac WORD'),
                        accentColor: colors.secondary,
                        actionLabel: T.t('Otwórz instruktaż'),
                        onTap: onOpenPractical,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Dodatkowy pasek narzędziowy (Egzaminy, Wyszukiwarka, Fiszki)
              Row(
                children: [
                  Expanded(
                    child: _DesktopUtilityPill(
                      key: const Key('desktop_bento_exam_hub_pill'),
                      icon: CupertinoIcons.doc_checkmark_fill,
                      label: T.t('Symulacja Egzaminu'),
                      value: T.tf(
                        'Zdanych: {passed}/{total}',
                        <String, Object?>{
                          'passed': passedTestsCount,
                          'total': totalTestsCount,
                        },
                      ),
                      accentColor: colors.secondary,
                      onTap: onOpenExamHub,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DesktopUtilityPill(
                      key: const Key('desktop_bento_search_pill'),
                      icon: CupertinoIcons.search,
                      label: T.t('Wyszukaj pytanie w całej bazie'),
                      value: T.t('Numer #ID lub słowo'),
                      accentColor: colors.primary,
                      onTap: onOpenSearch,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DesktopUtilityPill(
                      key: const Key('desktop_bento_flashcards_pill'),
                      icon: Icons.style_rounded,
                      label: T.t('Szybkie Fiszki (Swipe Mode)'),
                      value: T.t('Prędkości, wymiary, alkohol'),
                      accentColor: colors.proPurple,
                      onTap: onOpenFlashcards,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              disclaimerBanner,
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopHeroCard extends StatelessWidget {
  final LicenseCategory licenseCategory;
  final int passChancePercent;
  final double overallProgress;
  final int answeredQuestions;
  final int totalQuestions;
  final int passedTestsCount;
  final int totalTestsCount;
  final int? lastTestScore;
  final DateTime? examDate;
  final String resumeCategoryTitle;
  final bool reduceMotion;
  final VoidCallback onOpenStats;
  final VoidCallback onStartWordExam;
  final VoidCallback onContinueLearning;

  const _DesktopHeroCard({
    required this.licenseCategory,
    required this.passChancePercent,
    required this.overallProgress,
    required this.answeredQuestions,
    required this.totalQuestions,
    required this.passedTestsCount,
    required this.totalTestsCount,
    required this.lastTestScore,
    required this.examDate,
    required this.resumeCategoryTitle,
    required this.reduceMotion,
    required this.onOpenStats,
    required this.onStartWordExam,
    required this.onContinueLearning,
  });

  String _examCountdownLabel() {
    if (examDate == null) {
      return T.t('Brak wyznaczonej daty egzaminu');
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(examDate!.year, examDate!.month, examDate!.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) {
      return T.t('Egzamin dzisiaj!');
    }
    if (diff > 0) {
      return T.tf(
        'Do egzaminu: {days} {unit}',
        <String, Object?>{
          'days': diff,
          'unit': diff == 1 ? T.t('dzień') : T.t('dni'),
        },
      );
    }
    return T.t('Termin egzaminu minął');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color gaugeColor = passChancePercent >= 75
        ? colors.success
        : passChancePercent >= 40
            ? colors.primary
            : colors.warning;

    return AppCard(
      key: const Key('desktop_bento_hero_card'),
      padding: const EdgeInsets.all(18),
      backgroundColor: isDark ? colors.card : AppColors.lightCard,
      boxShadow: isDark ? null : AppColors.lightCardShadows,
      borderColor: isDark
          ? colors.primary.withValues(alpha: 0.28)
          : colors.primary.withValues(alpha: 0.22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          T.tf('KATEGORIA {code}', <String, Object?>{
                            'code': licenseCategory.code,
                          }),
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        T.t('GOTOWOŚĆ EGZAMINACYJNA'),
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    key: const Key('desktop_hero_exam_countdown'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.calendar,
                          size: 14,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _examCountdownLabel(),
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Semantics(
                    container: true,
                    button: true,
                    label: T.t('Szansa na zdanie egzaminu'),
                    value: '$passChancePercent%',
                    hint: T.t('Otwórz szczegółowe statystyki'),
                    excludeSemantics: true,
                    child: InkWell(
                      key: const Key('desktop_hero_statistics_gauge'),
                      onTap: onOpenStats,
                      borderRadius: BorderRadius.circular(999),
                      child: CircularPercentIndicator(
                        radius: 44,
                        lineWidth: 8,
                        percent: (passChancePercent / 100.0).clamp(0.0, 1.0),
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
                              '$passChancePercent%',
                              style: AppTypography.headlineSmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          T.t('Szansa na zdanie egzaminu'),
                          style: AppTypography.headlineSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            _HeroStatChip(
                              label: T.t('Przerobione pytania'),
                              value: '$answeredQuestions / $totalQuestions',
                            ),
                            _HeroStatChip(
                              label: T.t('Zdane egzaminy'),
                              value: '$passedTestsCount / $totalTestsCount',
                            ),
                            _HeroStatChip(
                              label: T.t('Ostatni wynik'),
                              value: lastTestScore != null
                                  ? '$lastTestScore / 74 pkt'
                                  : '— / 74 pkt',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ProgressBar(progress: overallProgress),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                key: const Key('desktop_hero_start_word_exam_button'),
                onPressed: onStartWordExam,
                icon: const Icon(CupertinoIcons.play_fill, size: 18),
                label: Text(T.t('Szybki Start Symulacji WORD')),
              ),
              OutlinedButton.icon(
                key: const Key('desktop_hero_continue_learning_button'),
                onPressed: onContinueLearning,
                icon: const Icon(CupertinoIcons.book_fill, size: 17),
                label: Text(
                  T.tf('Kontynuuj: {title}', <String, Object?>{
                    'title': resumeCategoryTitle,
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStatChip extends StatelessWidget {
  final String label;
  final String value;

  const _HeroStatChip({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
          ),
        ),
        Text(
          value,
          style: AppTypography.labelLarge.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DesktopOskPassCard extends StatelessWidget {
  final DashboardOskPassData oskPass;
  final bool reduceMotion;
  final VoidCallback onContinueLecture;

  const _DesktopOskPassCard({
    required this.oskPass,
    required this.reduceMotion,
    required this.onContinueLecture,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String examStatusLabel = oskPass.internalExamPassed
        ? T.t('Zaliczony')
        : T.t('Oczekuje');

    return AppCard(
      key: const Key('desktop_bento_osk_pass_card'),
      padding: const EdgeInsets.all(18),
      backgroundColor: isDark ? colors.card : AppColors.lightCard,
      boxShadow: isDark ? null : AppColors.lightCardShadows,
      borderColor: isDark
          ? colors.primary.withValues(alpha: 0.35)
          : colors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      CupertinoIcons.rosette,
                      size: 19,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      T.t('Przepustka do Auta – Kurs Teoretyczny OSK'),
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: oskPass.overallCompletionRatio,
                  minHeight: 6,
                  color: oskPass.internalExamPassed
                      ? colors.success
                      : colors.primary,
                  backgroundColor: colors.border,
                ),
              ),
              const SizedBox(height: 10),
              _OskStageRow(
                label:
                    '${T.t('Moduły E-Wykładów')}: ${oskPass.completedModules}/${oskPass.totalModules}',
                isCompleted: oskPass.completedModules >= oskPass.totalModules,
              ),
              const SizedBox(height: 5),
              _OskStageRow(
                label:
                    '${T.t('Top 100 Pułapek')}: ${oskPass.completedTraps}/${oskPass.totalTraps}',
                isCompleted: oskPass.completedTraps >= oskPass.totalTraps,
              ),
              const SizedBox(height: 5),
              _OskStageRow(
                label: T.tf('Centrum Powtórek: {count} błędów', <String, Object?>{
                  'count': oskPass.reviewCount,
                }),
                isCompleted: oskPass.reviewCount == 0 &&
                    oskPass.completedModules > 0,
              ),
              const SizedBox(height: 5),
              _OskStageRow(
                label: T.t('Znaki 1:1 i Skrzyżowania'),
                isCompleted: oskPass.completedModules >= 4,
              ),
              const SizedBox(height: 5),
              _OskStageRow(
                label: '${T.t('Egzamin Wewnętrzny')}: $examStatusLabel',
                isCompleted: oskPass.internalExamPassed,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('desktop_osk_continue_lecture_button'),
            onPressed: onContinueLecture,
            child: Text(
              T.t('Kontynuuj Moduł Wykładowy ➔'),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _OskStageRow extends StatelessWidget {
  final String label;
  final bool isCompleted;

  const _OskStageRow({
    required this.label,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Icon(
          isCompleted
              ? CupertinoIcons.checkmark_circle_fill
              : CupertinoIcons.circle,
          size: 15,
          color: isCompleted ? colors.success : colors.textSecondary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              color: isCompleted ? colors.textPrimary : colors.textSecondary,
              fontWeight: isCompleted ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

class _DesktopCompactMetricTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final double? progress;
  final VoidCallback onTap;

  const _DesktopCompactMetricTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      backgroundColor: isDark ? colors.card : AppColors.lightCard,
      boxShadow: isDark ? null : AppColors.lightCardShadows,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: colors.textSecondary,
              ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                color: accentColor,
                backgroundColor: colors.border,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DesktopBottomBentoCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String description;
  final String badgeText;
  final Color accentColor;
  final String actionLabel;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryTap;
  final VoidCallback onTap;

  const _DesktopBottomBentoCard({
    super.key,
    required this.emoji,
    required this.title,
    required this.description,
    required this.badgeText,
    required this.accentColor,
    required this.actionLabel,
    this.secondaryActionLabel,
    this.onSecondaryTap,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      backgroundColor: isDark ? colors.card : AppColors.lightCard,
      boxShadow: isDark ? null : AppColors.lightCardShadows,
      borderColor: isDark
          ? accentColor.withValues(alpha: 0.35)
          : colors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 19),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: AppTypography.labelSmall.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel,
                    style: AppTypography.labelLarge.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    CupertinoIcons.arrow_right,
                    size: 14,
                    color: accentColor,
                  ),
                ],
              ),
              if (secondaryActionLabel != null && onSecondaryTap != null)
                TextButton(
                  onPressed: onSecondaryTap,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(48, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(secondaryActionLabel!),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DesktopUtilityPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final VoidCallback onTap;

  const _DesktopUtilityPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      backgroundColor: isDark ? colors.card : AppColors.lightCard,
      boxShadow: isDark ? null : AppColors.lightCardShadows,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: accentColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            CupertinoIcons.chevron_forward,
            size: 16,
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }
}
