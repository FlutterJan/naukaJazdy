import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/accessibility/pjm_and_dyslexia_support.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/connectivity_service.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/profile/legal/legal_screens.dart';
import 'package:nauka_jazdy/features/profile/services/word_pass_probability_calculator.dart';
import 'package:nauka_jazdy/features/profile/widgets/backup_restore_card.dart';
import 'package:nauka_jazdy/features/profile/widgets/offline_media_panel.dart';
import 'package:nauka_jazdy/features/profile/widgets/word_pass_probability_gauge_card.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/notification_permission_dialog.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Zakładka Profil: Statystyki, Ustawienia aplikacji, Data egzaminu oraz Subskrypcja PRO.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final subscription = ref.watch(subscriptionProvider);
    T.syncFromLanguage(settings.language);
    ref.watch(progressRevisionProvider);
    ref.watch(examHistoryRevisionProvider);
    ref.watch(gamificationRevisionProvider);
    final providedPrefs = ref.watch(sharedPreferencesProvider);
    if (providedPrefs != null) {
      ExamHistoryRepository.instance.syncFromPrefs(providedPrefs);
      GamificationService.instance.syncFromPrefs(providedPrefs);
    }
    final notifier = ref.read(appSettingsProvider.notifier);
    final GamificationSnapshot gamification =
        ref.read(gamificationServiceProvider).buildSnapshot(
              licenseCategory: settings.licenseCategory,
              dailyGoal: settings.dailyGoal,
              prefs: providedPrefs,
            );
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = context.appColors;
    final rawWidth = MediaQuery.of(context).size.width;
    final uiWidth = rawWidth > 680 ? 680.0 : rawWidth;

    final questionRepo = QuestionRepository.instance;
    final progressRepo = ProgressRepository.instance;
    final licenseCode = settings.licenseCategory.code;
    final List<int> allIds = questionRepo.isInitialized
        ? questionRepo
            .getAllQuestionsForLicense(licenseCode)
            .map((q) => q.id)
            .toList()
        : const <int>[];
    final answeredCount = progressRepo.isInitialized
        ? progressRepo.getAnsweredCountForQuestions(licenseCode, allIds)
        : 0;
    final wrongCount = progressRepo.isInitialized
        ? progressRepo.getWrongCountForQuestions(licenseCode, allIds)
        : 0;
    final oskProgress = ref.watch(oskCourseProgressProvider);
    final WordPassPredictionReport wordPassReport = ref
        .read(wordPassProbabilityCalculatorProvider)
        .calculateFromRepositories(
          licenseCode: licenseCode,
          oskProgress: oskProgress,
        );

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          T.t('Profil i Ustawienia'),
          style: AppTypography.headlineSmall.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: FocusTraversalGroup(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
              children: [
                // =============================================================
                // SEKCJA 1: Teczka Kursanta OSK
                // =============================================================
                _ProfileSectionGroupHeader(
                  key: const Key('profile_section_student_osk'),
                  stepNumber: '1',
                  title: 'Teczka Kursanta OSK',
                  subtitle:
                      'Dokumenty kursu, przepustka QR do auta, grafik jazd i postępy WORD',
                  accentColor: colors.primary,
                ),
                const SizedBox(height: 10),

                // Karta Subskrypcji PRO
                _ProfileIosGroupedCard(
                  backgroundColor:
                      colorScheme.primaryContainer.withValues(alpha: 0.7),
                  borderColor: colors.primary.withValues(alpha: 0.25),
                  child: ListTile(
                    key: const Key('profile_pro_subscription_tile'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        CupertinoIcons.rosette,
                        color: colorScheme.onPrimary,
                        size: 22,
                      ),
                    ),
                    title: Text(
                      T.t('Nauka Jazdy PRO'),
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      subscription.isProUser
                          ? T.tf('Aktywny plan: {plan}', <String, Object?>{
                              'plan': T.t(
                                (subscription.activePlan ?? PaywallPlan.quarterly)
                                    .titleKey,
                              ),
                            })
                          : T.t(
                              'Analiza AI, brak reklam i tryb offline – 7,99 PLN',
                            ),
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    trailing: Icon(
                      CupertinoIcons.chevron_forward,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    onTap: () {
                      HapticService.selectionClick();
                      context.push('/paywall');
                    },
                  ),
                ),
                const SizedBox(height: 14),

                // Teczka Kursanta OSK i Formalności
                _StudentOskFolderCard(
                  completedModulesCount: oskProgress.moduleQuizBestScores.values
                      .where(
                        (int score) =>
                            score >=
                            OskCourseCurriculumModel.defaultPassingQuizPercent,
                      )
                      .length,
                  onOpenCarPassQr: () => context.push('/osk/car-pass'),
                  onOpenTrainingCard: () => context.push('/osk/training-card'),
                  onOpenBookingSchedule: () => context.push('/osk/booking'),
                  onOpenPkkGuide: () => context.push('/osk/pkk-guide'),
                  onOpenDeviceSync: () => context.push('/osk/device-sync'),
                  onRedeemVoucher: () => OskVoucherRedeemSheet.show(context),
                ),
                const SizedBox(height: 14),

                // Predykcja zdania egzaminu państwowego WORD
                WordPassProbabilityGaugeCard(
                  report: wordPassReport,
                  onOpenDetailsTap: () => context.push('/profile/statistics'),
                  onBoostActionTap: (String route) => context.push(route),
                ),
                const SizedBox(height: 14),

                // Podsumowanie statystyk kursanta
                _ProfileIosGroupedCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.tf('Statystyki — Kategoria {code}', <String, Object?>{
                          'code': licenseCode,
                        }),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              label: T.t('Przerobione'),
                              value: '$answeredCount / ${allIds.length}',
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatTile(
                              label: T.t('Do powtórki'),
                              value: '$wrongCount',
                              color: colors.error,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(height: 1, color: colors.border),
                      _ProfileActionRow(
                        key: const Key('profile_statistics_tile'),
                        icon: CupertinoIcons.gauge,
                        accentColor: colors.primary,
                        title: T.t('Szczegółowe statystyki i gotowość WORD'),
                        subtitle: T.t(
                          'Prawdopodobieństwo zdania (0–99%), wykresy działów i słabe strony',
                        ),
                        onTap: () => context.push('/profile/statistics'),
                      ),
                      Divider(height: 1, indent: 52, color: colors.border),
                      _ProfileActionRow(
                        key: const Key('profile_exam_history_tile'),
                        icon: CupertinoIcons.chart_bar_alt_fill,
                        accentColor: colors.secondary,
                        title: T.t('Historia egzaminów i wykres WORD'),
                        subtitle: T.t(
                          'Przegląd podejść, zdawalność i trend punktów',
                        ),
                        onTap: () => context.push('/exam/history'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Passa dni nauki + kalendarz Pn-Nd + Dzienny cel
                AppCard(
                  key: const Key('profile_streak_card'),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WeeklyStreakCalendar(snapshot: gamification),
                      const SizedBox(height: 14),
                      Divider(height: 1, color: colors.border),
                      const SizedBox(height: 12),
                      Text(
                        T.t('Dzienny cel nauki'),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final goal in DailyStudyGoal.values)
                            ChoiceChip(
                              label: Text(
                                '${T.t(goal.label)} (${goal.questions})',
                              ),
                              selected: settings.dailyGoal == goal,
                              onSelected: (_) {
                                notifier.setDailyGoal(goal);
                                ref
                                    .read(gamificationRevisionProvider.notifier)
                                    .bump();
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 12 Odznak Osiągnięć
                AchievementsShowcaseCard(snapshot: gamification),
                const SizedBox(height: 26),

                // =============================================================
                // SEKCJA 2: Wygląd, Język i Dostępność
                // =============================================================
                _ProfileSectionGroupHeader(
                  key: const Key('profile_section_appearance_accessibility'),
                  stepNumber: '2',
                  title: 'Wygląd, Język i Dostępność',
                  subtitle:
                      'Kategoria, motyw, lektor PJM/TTS, powiadomienia i kopia danych',
                  accentColor: colors.secondary,
                ),
                const SizedBox(height: 10),

                // Kategoria i język
                _ProfileIosGroupedCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.t('Kategoria prawa jazdy'),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final category in LicenseCategory.values)
                            ChoiceChip(
                              label: Text(
                                T.tf('Kat. {code}', <String, Object?>{
                                  'code': category.code,
                                }),
                              ),
                              selected: settings.licenseCategory == category,
                              onSelected: (_) =>
                                  notifier.setLicenseCategory(category),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        T.t('Język aplikacji i pytań'),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final lang in AppLanguage.values)
                            ChoiceChip(
                              label: Text(lang.shortLabel),
                              selected: settings.language == lang,
                              onSelected: (_) => notifier.setLanguage(lang),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Motyw, dźwięki, haptyka, data egzaminu
                _ProfileIosGroupedCard(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              T.t('Motyw wyglądu'),
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<ThemeMode>(
                                segments: [
                                  ButtonSegment(
                                    value: ThemeMode.system,
                                    label: Text(T.t('System')),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.light,
                                    label: Text(T.t('Jasny')),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.dark,
                                    label: Text(T.t('Ciemny')),
                                  ),
                                ],
                                selected: {settings.themeMode},
                                onSelectionChanged: (selection) {
                                  notifier.setThemeMode(selection.first);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      SwitchListTile(
                        title: Text(
                          T.t('Wibracje haptyczne'),
                          style: const TextStyle(fontFamily: 'Inter'),
                        ),
                        value: settings.hapticsEnabled,
                        onChanged: notifier.setHapticsEnabled,
                      ),
                      SwitchListTile(
                        title: Text(
                          T.t('Efekty dźwiękowe'),
                          style: const TextStyle(fontFamily: 'Inter'),
                        ),
                        value: settings.soundEnabled,
                        onChanged: notifier.setSoundEnabled,
                      ),
                      ListTile(
                        leading: const Icon(CupertinoIcons.calendar),
                        title: Text(
                          T.t('Planowana data egzaminu WORD'),
                          style: const TextStyle(fontFamily: 'Inter'),
                        ),
                        subtitle: Text(
                          settings.examDate != null
                              ? '${settings.examDate!.day.toString().padLeft(2, '0')}.${settings.examDate!.month.toString().padLeft(2, '0')}.${settings.examDate!.year}'
                              : T.t('Nie ustawiono'),
                          style: const TextStyle(fontFamily: 'Inter'),
                        ),
                        trailing: settings.examDate != null
                            ? IconButton(
                                tooltip: T.t('Usuń datę egzaminu'),
                                icon: const Icon(CupertinoIcons.clear_circled),
                                onPressed: () => notifier.setExamDate(null),
                              )
                            : const Icon(CupertinoIcons.chevron_forward),
                        onTap: () async {
                          final now = DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: settings.examDate ??
                                now.add(const Duration(days: 14)),
                            firstDate: now,
                            lastDate: now.add(const Duration(days: 365 * 2)),
                          );
                          if (picked != null) {
                            await notifier.setExamDate(picked);
                            if (!context.mounted) return;
                            if (!ref
                                .read(appSettingsProvider)
                                .notificationsEnabled) {
                              final dismissed = await NotificationService
                                  .instance
                                  .hasDismissedPrePrompt(prefs: providedPrefs);
                              if (!dismissed && context.mounted) {
                                await NotificationPermissionCoordinator
                                    .promptAndEnable(
                                  context,
                                  ref: ref,
                                  prefsOverride: providedPrefs,
                                );
                              }
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const AccessibilitySettingsCard(),
                const SizedBox(height: 14),

                // Inteligentne lokalne powiadomienia push (codzienne, Streak Saver, WORD)
                _NotificationsSettingsCard(
                  settings: settings,
                  onEnableRemindersTap: () =>
                      NotificationPermissionCoordinator.promptAndEnable(
                    context,
                    ref: ref,
                    prefsOverride: providedPrefs,
                  ),
                  onToggleDailyReminder: (enabled) async {
                    HapticService.selectionClick();
                    if (!settings.notificationsEnabled && enabled) {
                      await NotificationPermissionCoordinator.promptAndEnable(
                        context,
                        ref: ref,
                        prefsOverride: providedPrefs,
                        onPermissionGranted: (n) =>
                            n.setDailyReminderEnabled(true),
                      );
                      return;
                    }
                    await notifier.setDailyReminderEnabled(enabled);
                  },
                  onPickDailyReminderTime: () async {
                    HapticService.lightImpact();
                    final TimeOfDay? picked = await showTimePicker(
                      context: context,
                      initialTime: settings.dailyReminderTime,
                      builder: (pickerContext, child) {
                        return MediaQuery(
                          data: MediaQuery.of(pickerContext)
                              .copyWith(alwaysUse24HourFormat: true),
                          child: child ?? const SizedBox.shrink(),
                        );
                      },
                    );
                    if (picked == null) return;
                    await notifier.setDailyReminderTime(picked);
                    if (!context.mounted) return;
                    if (!ref.read(appSettingsProvider).notificationsEnabled) {
                      await NotificationPermissionCoordinator.promptAndEnable(
                        context,
                        ref: ref,
                        prefsOverride: providedPrefs,
                      );
                    }
                  },
                  onToggleStreakSaver: (enabled) async {
                    HapticService.selectionClick();
                    if (!settings.notificationsEnabled && enabled) {
                      await NotificationPermissionCoordinator.promptAndEnable(
                        context,
                        ref: ref,
                        prefsOverride: providedPrefs,
                        onPermissionGranted: (n) =>
                            n.setStreakSaverEnabled(true),
                      );
                      return;
                    }
                    await notifier.setStreakSaverEnabled(enabled);
                  },
                  onToggleWordCountdown: (enabled) async {
                    HapticService.selectionClick();
                    if (!settings.notificationsEnabled && enabled) {
                      await NotificationPermissionCoordinator.promptAndEnable(
                        context,
                        ref: ref,
                        prefsOverride: providedPrefs,
                        onPermissionGranted: (n) =>
                            n.setWordCountdownEnabled(true),
                      );
                      return;
                    }
                    await notifier.setWordCountdownEnabled(enabled);
                  },
                ),
                const SizedBox(height: 14),

                // Zarządzanie pamięcią offline (zdjęcia i filmy .mp4)
                OfflineMediaPanel(
                  selectedCategory: settings.licenseCategory,
                ),
                const SizedBox(height: 14),

                // Kopia zapasowa postępów (.json -> iCloud Drive / Pliki / AirDrop / Schowek)
                const BackupRestoreCard(),
                const SizedBox(height: 14),

                // Sekcja prawna i zarządzanie danymi (App Store Compliance)
                _LegalAndDataCard(
                  onOpenPrivacy: () => openLegalScreen(
                    context,
                    routePath: '/profile/legal/privacy',
                    fallbackBuilder: (_) => const PrivacyPolicyScreen(),
                  ),
                  onOpenTerms: () => openLegalScreen(
                    context,
                    routePath: '/profile/legal/terms',
                    fallbackBuilder: (_) => const TermsOfUseScreen(),
                  ),
                  onOpenDisclaimer: () => openLegalScreen(
                    context,
                    routePath: '/profile/legal/disclaimer',
                    fallbackBuilder: (_) =>
                        const DataSourcesDisclaimerScreen(),
                  ),
                  onClearAllLocalData: () => _confirmAndClearAllLocalData(
                    context,
                    ref,
                    providedPrefs: providedPrefs,
                  ),
                ),
                const SizedBox(height: 14),

                // Zaawansowana sekcja diagnostyki dla wsparcia technicznego (bez PII)
                Consumer(
                  builder: (context, ref, _) {
                    final bool isOffline = ref.watch(
                      connectivityProvider.select((s) => s.isOffline),
                    );
                    return _DiagnosticsCard(
                      licenseCategory: settings.licenseCategory.code,
                      languageCode: settings.language.code,
                      notificationsEnabled: settings.notificationsEnabled,
                      isOffline: isOffline,
                    );
                  },
                ),
                const SizedBox(height: 26),

                // =============================================================
                // SEKCJA 3: Strefa Instruktora i Szkoły OSK
                // =============================================================
                _ProfileSectionGroupHeader(
                  key: const Key('profile_section_instructor_osk'),
                  stepNumber: '3',
                  title: 'Strefa Instruktora i Szkoły OSK',
                  subtitle:
                      'Narzędzia na salę wykładową, kiosk biurowy, panel OSK i ofertę B2B',
                  accentColor: colors.warning,
                ),
                const SizedBox(height: 10),

                _InstructorOskZoneCard(
                  onOpenClassroomBoard: () {
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ClassroomBoardScreen(),
                      ),
                    );
                  },
                  onOpenKiosk: () => context.push('/osk/kiosk'),
                  onOpenAdminPortal: () => context.push('/osk-admin'),
                  onOpenB2bLanding: () => context.push('/dla-szkol-jazdy'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndClearAllLocalData(
    BuildContext context,
    WidgetRef ref, {
    SharedPreferences? providedPrefs,
  }) async {
    HapticService.mediumImpact();
    final messenger = ScaffoldMessenger.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(T.t('Wyczyść wszystkie postępy i dane lokalne')),
        content: Text(
          T.t(
            'Czy na pewno chcesz trwale usunąć historię egzaminów, postępy nauki, ulubione pytania, dziennik jazd oraz pliki offline?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(T.t('Anuluj')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(T.t('Wyczyść')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final prefs = providedPrefs ?? await SharedPreferences.getInstance();
    await ProgressRepository.instance.clearAllProgress(prefs: prefs);
    await ExamHistoryRepository.instance.clearHistory(prefs: prefs);
    await prefs.remove(DrivingLessonsRepository.storageKey);
    DrivingLessonsRepository.instance.resetCache();
    await prefs.remove(GamificationService.storageKey);
    await prefs.remove(GamificationService.signQuizBestScoreKey);
    GamificationService.instance.resetCache();
    await OfflineMediaManager.instance.clearAllCache();
    await NotificationService.instance.syncIfInitialized(prefs: prefs);

    if (!context.mounted) return;
    ref.read(progressRevisionProvider.notifier).bump();
    ref.read(examHistoryRevisionProvider.notifier).bump();
    ref.read(gamificationRevisionProvider.notifier).bump();

    messenger.showSnackBar(
      SnackBar(
        content: Text(T.t('Wyczyszczono wszystkie postępy i dane lokalne.')),
      ),
    );
  }
}

class _LegalAndDataCard extends StatelessWidget {
  final VoidCallback onOpenPrivacy;
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenDisclaimer;
  final VoidCallback onClearAllLocalData;

  const _LegalAndDataCard({
    required this.onOpenPrivacy,
    required this.onOpenTerms,
    required this.onOpenDisclaimer,
    required this.onClearAllLocalData,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      key: const Key('profile_legal_section_card'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  CupertinoIcons.shield_lefthalf_fill,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    T.t('Informacje prawne i dane'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              T.t('Źródło pytań egzaminacyjnych'),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              T.t(
                'Pytania pochodzą z oficjalnej publicznej bazy pytań egzaminacyjnych Ministerstwa Infrastruktury RP. Aplikacja jest niezależnym narzędziem edukacyjnym i nie jest oficjalnie powiązana z WORD ani organami administracji państwowej.',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            InkWell(
              key: const Key('profile_gov_source_link'),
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
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: Text(
                      DataSourcesDisclaimerScreen.ministrySourceUrl,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            ListTile(
              key: const Key('profile_privacy_policy_tile'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.doc_text),
              title: Text(T.t('Polityka Prywatności')),
              trailing: const Icon(CupertinoIcons.chevron_forward),
              onTap: onOpenPrivacy,
            ),
            ListTile(
              key: const Key('profile_terms_eula_tile'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.doc_checkmark),
              title: Text(T.t('Warunki subskrypcji i EULA')),
              trailing: const Icon(CupertinoIcons.chevron_forward),
              onTap: onOpenTerms,
            ),
            ListTile(
              key: const Key('profile_disclaimer_tile'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.building_2_fill),
              title: Text(T.t('Źródła danych i zastrzeżenie prawne')),
              trailing: const Icon(CupertinoIcons.chevron_forward),
              onTap: onOpenDisclaimer,
            ),
            const Divider(height: 1),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('profile_clear_all_data_button'),
                onPressed: onClearAllLocalData,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  minimumSize: const Size(double.infinity, 46),
                  side: BorderSide(
                    color: colorScheme.error.withValues(alpha: 0.45),
                  ),
                ),
                icon: const Icon(CupertinoIcons.trash_fill, size: 18),
                label: Text(T.t('Wyczyść wszystkie postępy i dane lokalne')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsSettingsCard extends StatelessWidget {
  final AppSettingsState settings;
  final VoidCallback onEnableRemindersTap;
  final ValueChanged<bool> onToggleDailyReminder;
  final VoidCallback onPickDailyReminderTime;
  final ValueChanged<bool> onToggleStreakSaver;
  final ValueChanged<bool> onToggleWordCountdown;

  const _NotificationsSettingsCard({
    required this.settings,
    required this.onEnableRemindersTap,
    required this.onToggleDailyReminder,
    required this.onPickDailyReminderTime,
    required this.onToggleStreakSaver,
    required this.onToggleWordCountdown,
  });

  static String _formatDate(DateTime date) {
    final String dd = date.day.toString().padLeft(2, '0');
    final String mm = date.month.toString().padLeft(2, '0');
    return '$dd.$mm.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = context.appColors;
    final bool masterEnabled = settings.notificationsEnabled;
    final bool dailyActive = masterEnabled && settings.dailyReminderEnabled;
    final bool streakActive = masterEnabled && settings.streakSaverEnabled;
    final bool countdownActive = masterEnabled && settings.wordCountdownEnabled;

    return Card(
      key: const Key('profile_notifications_section_card'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  CupertinoIcons.bell_fill,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    T.t('Powiadomienia i przypomnienia'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (masterEnabled ? colors.success : colors.border)
                        .withValues(alpha: masterEnabled ? 0.14 : 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    T.t(masterEnabled ? 'Aktywne' : 'Wyłączone'),
                    style: AppTypography.labelMedium.copyWith(
                      color: masterEnabled
                          ? colors.successText
                          : colors.textCaption,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              T.t('Lokalne alerty w strefie Europe/Warsaw'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (!masterEnabled) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      T.t('Przypomnimy Ci o powtórkach przed egzaminem w WORD'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const Key('profile_enable_notifications_button'),
                      onPressed: onEnableRemindersTap,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(CupertinoIcons.bell_fill, size: 18),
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
            const SizedBox(height: 8),
            const Divider(height: 1),
            SwitchListTile(
              key: const Key('settings_daily_reminder_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                T.t('Codzienne przypomnienie o nauce'),
                style: const TextStyle(fontFamily: 'Inter'),
              ),
              subtitle: Text(
                T.tf(
                  'Codzienna porcja pytań o {time}',
                  <String, Object?>{'time': settings.formattedDailyReminderTime},
                ),
                style: const TextStyle(fontFamily: 'Inter', fontSize: 12),
              ),
              value: dailyActive,
              onChanged: onToggleDailyReminder,
            ),
            ListTile(
              key: const Key('settings_daily_reminder_time_tile'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                CupertinoIcons.clock,
                color: colorScheme.primary,
              ),
              title: Text(
                T.t('Godzina codziennego przypomnienia'),
                style: const TextStyle(fontFamily: 'Inter'),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      settings.formattedDailyReminderTime,
                      style: AppTypography.labelLarge.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(CupertinoIcons.chevron_forward, size: 18),
                ],
              ),
              onTap: onPickDailyReminderTime,
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const Key('settings_streak_saver_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                T.t('Ochrona Passy (Streak Saver)'),
                style: const TextStyle(fontFamily: 'Inter'),
              ),
              subtitle: Text(
                T.t(
                  'Przypomnienie o 20:30, gdy nie wykonasz dzisiaj dziennego celu pytań',
                ),
                style: const TextStyle(fontFamily: 'Inter', fontSize: 12),
              ),
              value: streakActive,
              onChanged: onToggleStreakSaver,
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const Key('settings_word_countdown_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                T.t('Odliczanie do Egzaminu WORD'),
                style: const TextStyle(fontFamily: 'Inter'),
              ),
              subtitle: Text(
                settings.examDate != null
                    ? T.tf(
                        'Powiadomienia 7 dni, 3 dni oraz 1 dzień przed egzaminem ({date})',
                        <String, Object?>{'date': _formatDate(settings.examDate!)},
                      )
                    : T.t(
                        'Ustaw datę egzaminu WORD powyżej, aby włączyć odliczanie 7, 3 i 1 dzień przed',
                      ),
                style: const TextStyle(fontFamily: 'Inter', fontSize: 12),
              ),
              value: countdownActive,
              onChanged: onToggleWordCountdown,
            ),
          ],
        ),
      ),
    );
  }
}

/// Zwijana sekcja diagnostyczna w Ustawieniach do kopiowania raportu wsparcia technicznego.
class _DiagnosticsCard extends StatefulWidget {
  final String licenseCategory;
  final String languageCode;
  final bool notificationsEnabled;
  final bool isOffline;

  const _DiagnosticsCard({
    required this.licenseCategory,
    required this.languageCode,
    required this.notificationsEnabled,
    required this.isOffline,
  });

  @override
  State<_DiagnosticsCard> createState() => _DiagnosticsCardState();
}

class _DiagnosticsCardState extends State<_DiagnosticsCard> {
  Future<void> _copyDiagnosticReport() async {
    HapticService.lightImpact();
    final String report = AppLogger.instance.buildDiagnosticReport(
      licenseCategory: widget.licenseCategory,
      languageCode: widget.languageCode,
      notificationsEnabled: widget.notificationsEnabled,
      isOffline: widget.isOffline,
    );
    await Clipboard.setData(ClipboardData(text: report));
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(T.t('Skopiowano raport diagnostyczny do schowka.')),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final int logCount = AppLogger.instance.length;

    return Card(
      key: const Key('profile_diagnostics_section_card'),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const Key('profile_diagnostics_expand_tile'),
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          onExpansionChanged: (_) => setState(() {}),
          leading: Icon(
            CupertinoIcons.wrench_fill,
            size: 20,
            color: colorScheme.primary,
          ),
          title: Text(
            T.t('Diagnostyka'),
            style: theme.textTheme.titleSmall?.copyWith(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Text(
            T.t('Narzędzia wsparcia technicznego'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          children: [
            Text(
              T.tf('Zarejestrowane zdarzenia: {count} / {max}', {
                'count': logCount,
                'max': AppLogger.maxEntries,
              }),
              key: const Key('profile_diagnostics_log_count_text'),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              T.t('Raport nie zawiera danych osobowych (PII).'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const Key('profile_copy_diagnostic_report_button'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _copyDiagnosticReport,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(CupertinoIcons.doc_on_clipboard, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        T.t('Kopiuj raport diagnostyczny'),
                        softWrap: true,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSectionGroupHeader extends StatelessWidget {
  final String stepNumber;
  final String title;
  final String subtitle;
  final Color accentColor;

  const _ProfileSectionGroupHeader({
    super.key,
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              stepNumber,
              style: AppTypography.labelMedium.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T.t(title),
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  T.t(subtitle),
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textCaption,
                    height: 1.3,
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

class _ProfileIosGroupedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;

  const _ProfileIosGroupedCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? colors.border),
        boxShadow: isDark ? null : AppColors.lightCardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class _ProfileActionRow extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String? badgeText;
  final VoidCallback onTap;

  const _ProfileActionRow({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticService.selectionClick();
            onTap();
          },
          hoverColor: colors.primary.withValues(alpha: 0.05),
          focusColor: colors.primary.withValues(alpha: 0.08),
          highlightColor: colors.primary.withValues(alpha: 0.06),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textCaption,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (badgeText != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        badgeText!,
                        style: AppTypography.labelMedium.copyWith(
                          color: _accessibleProfileTextAccent(
                            colors,
                            accentColor,
                          ),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 16,
                    color: colors.textSecondary,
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

class _StudentOskFolderCard extends StatelessWidget {
  final int completedModulesCount;
  final VoidCallback onOpenCarPassQr;
  final VoidCallback onOpenTrainingCard;
  final VoidCallback onOpenBookingSchedule;
  final VoidCallback onOpenPkkGuide;
  final VoidCallback onOpenDeviceSync;
  final VoidCallback onRedeemVoucher;

  const _StudentOskFolderCard({
    required this.completedModulesCount,
    required this.onOpenCarPassQr,
    required this.onOpenTrainingCard,
    required this.onOpenBookingSchedule,
    required this.onOpenPkkGuide,
    required this.onOpenDeviceSync,
    required this.onRedeemVoucher,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return _ProfileIosGroupedCard(
      key: const Key('profile_student_osk_folder_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.folder_fill,
                  size: 20,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    T.t('Teczka Kursanta OSK i Formalności'),
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$completedModulesCount / 22',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_car_pass_qr'),
            icon: Icons.qr_code_scanner_rounded,
            accentColor: colors.success,
            title: T.t('Cyfrowa Przepustka do Auta (Kod QR dla Instruktora)'),
            subtitle: T.t(
              'Zweryfikuj ukończenie teorii i okaż kod QR przed jazdą L',
            ),
            badgeText: 'QR',
            onTap: onOpenCarPassQr,
          ),
          Divider(height: 1, indent: 64, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_training_card'),
            icon: Icons.assignment_ind_outlined,
            accentColor: colors.primary,
            title: T.t(
              'Elektroniczna Karta Przeprowadzonych Zajęć (30h + 30h)',
            ),
            subtitle: T.t(
              'Wykaz 22 modułów teorii, RKO, 30h jazd i egzaminu wewnętrznego',
            ),
            badgeText: '30h + 30h',
            onTap: onOpenTrainingCard,
          ),
          Divider(height: 1, indent: 64, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_booking_schedule'),
            icon: CupertinoIcons.calendar_badge_plus,
            accentColor: colors.secondary,
            title: T.t('Grafik i Rezerwacja Jazd Praktycznych'),
            subtitle: T.t(
              'Wybieraj wolne bloki 2h w OSK i zarządzaj swoją pulą 30 godzin',
            ),
            badgeText: T.t('Grafik'),
            onTap: onOpenBookingSchedule,
          ),
          Divider(height: 1, indent: 64, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_pkk_guide'),
            icon: CupertinoIcons.doc_text_search,
            accentColor: colors.warning,
            title: T.t('Przewodnik Formalności PKK — 7 Kroków do Prawa Jazdy'),
            subtitle: T.t(
              'Checklista: lekarz, foto 35×45 mm, numer PKK, WORD i odbiór',
            ),
            badgeText: T.t('7 kroków'),
            onTap: onOpenPkkGuide,
          ),
          Divider(height: 1, indent: 64, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_device_sync'),
            icon: Icons.devices_rounded,
            accentColor: colors.proPurple,
            title: T.t('Parowanie Telefon ↔ Laptop (Kod QR Sync)'),
            subtitle: T.t(
              'Przenieś postępy w 3 sekundy kodem QR lub tokenem OSK-SYNC',
            ),
            badgeText: 'Sync',
            onTap: onOpenDeviceSync,
          ),
          Divider(height: 1, indent: 64, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_osk_voucher_tile'),
            icon: Icons.confirmation_number_outlined,
            accentColor: colors.primary,
            title: T.t('Aktywuj Kod Szkoły Jazdy (Voucher OSK)'),
            subtitle: T.t(
              'Odblokuj PRO i 30h Kurs Teoretyczny kodem z Twojego OSK',
            ),
            badgeText: T.t('Voucher'),
            onTap: onRedeemVoucher,
          ),
        ],
      ),
    );
  }
}

class _InstructorOskZoneCard extends StatelessWidget {
  final VoidCallback onOpenClassroomBoard;
  final VoidCallback onOpenKiosk;
  final VoidCallback onOpenAdminPortal;
  final VoidCallback onOpenB2bLanding;

  const _InstructorOskZoneCard({
    required this.onOpenClassroomBoard,
    required this.onOpenKiosk,
    required this.onOpenAdminPortal,
    required this.onOpenB2bLanding,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return _ProfileIosGroupedCard(
      key: const Key('profile_instructor_zone_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
            child: Row(
              children: [
                Icon(
                  Icons.school_rounded,
                  size: 20,
                  color: colors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    T.t('Strefa Wykładowcy i Szkoły Jazdy (OSK)'),
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'OSK / B2B',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.warningText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_classroom_board'),
            icon: Icons.cast_for_education_rounded,
            accentColor: colors.primary,
            title: T.t('Tablica Wykładowcy / Rzutnik 16:9'),
            subtitle: T.t(
              'Porównywarka 1–4 znaków drogowych z laserem i flamastrem na salę',
            ),
            badgeText: '16:9',
            onTap: onOpenClassroomBoard,
          ),
          Divider(height: 1, indent: 64, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_osk_kiosk'),
            icon: CupertinoIcons.desktopcomputer,
            accentColor: colors.secondary,
            title: T.t('Stanowisko Egzaminacyjne Kiosk Biura OSK'),
            subtitle: T.t(
              'Tryb egzaminu wewnętrznego w biurze OSK z blokadą PIN i protokołem A4',
            ),
            badgeText: 'PIN',
            onTap: onOpenKiosk,
          ),
          Divider(height: 1, indent: 64, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_osk_admin'),
            icon: Icons.admin_panel_settings_outlined,
            accentColor: colors.warning,
            title: T.t('Panel Administracyjny Kierownika i Instruktora OSK'),
            subtitle: T.t(
              'Kursanci, paczki voucherów QR, analityka zdawalności i Live Demo',
            ),
            badgeText: 'Admin',
            onTap: onOpenAdminPortal,
          ),
          Divider(height: 1, indent: 64, color: colors.border),
          _ProfileActionRow(
            key: const Key('profile_open_b2b_landing'),
            icon: Icons.business_center_outlined,
            accentColor: colors.success,
            title: T.t('Prezentacja i Kalkulator dla Szkół Jazdy B2B'),
            subtitle: T.t(
              'Kalkulator oszczędności dla OSK oraz 10 darmowych kodów startowych PRO',
            ),
            badgeText: 'B2B',
            onTap: onOpenB2bLanding,
          ),
        ],
      ),
    );
  }
}

Color _accessibleProfileTextAccent(AppColorExtension colors, Color accent) {
  if (accent == colors.primary) return colors.primaryText;
  if (accent == colors.success) return colors.successText;
  if (accent == colors.warning) return colors.warningText;
  if (accent == colors.secondary) return colors.secondaryText;
  return accent;
}
