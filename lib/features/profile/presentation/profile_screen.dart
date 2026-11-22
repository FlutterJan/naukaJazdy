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
    final rawWidth = MediaQuery.of(context).size.width;
    final uiWidth = rawWidth > 600 ? 600.0 : rawWidth;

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
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          T.t('Profil i Ustawienia'),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              // Karta Subskrypcji PRO
              Card(
                elevation: 0,
                color: colorScheme.primaryContainer.withValues(alpha: 0.7),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: colorScheme.primary,
                    child: Icon(
                      CupertinoIcons.rosette,
                      color: colorScheme.onPrimary,
                    ),
                  ),
                  title: Text(
                    T.t('Nauka Jazdy PRO'),
                    style: const TextStyle(
                      fontFamily: 'Inter',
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
                        : T.t('Analiza AI, brak reklam i tryb offline – 7,99 PLN'),
                    style: const TextStyle(fontFamily: 'Inter'),
                  ),
                  trailing: const Icon(CupertinoIcons.chevron_forward),
                  onTap: () => context.push('/paywall'),
                ),
              ),
              const SizedBox(height: 16),

              // Predykcja zdania egzaminu państwowego WORD
              WordPassProbabilityGaugeCard(
                report: wordPassReport,
                onOpenDetailsTap: () => context.push('/profile/statistics'),
                onBoostActionTap: (String route) => context.push(route),
              ),
              const SizedBox(height: 16),

              // Podsumowanie statystyk
              Card(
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
                      Text(
                        T.tf('Statystyki — Kategoria {code}', <String, Object?>{
                          'code': licenseCode,
                        }),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontFamily: 'Inter',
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
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatTile(
                              label: T.t('Do powtórki'),
                              value: '$wrongCount',
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('profile_statistics_tile'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          CupertinoIcons.gauge,
                          color: colorScheme.primary,
                        ),
                        title: Text(
                          T.t('Szczegółowe statystyki i gotowość WORD'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          T.t(
                            'Prawdopodobieństwo zdania (0–99%), wykresy działów i słabe strony',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => context.push('/profile/statistics'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('profile_exam_history_tile'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          CupertinoIcons.chart_bar_alt_fill,
                          color: colorScheme.primary,
                        ),
                        title: Text(
                          T.t('Historia egzaminów i wykres WORD'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          T.t('Przegląd podejść, zdawalność i trend punktów'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => context.push('/exam/history'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('profile_osk_voucher_tile'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.qr_code_2_rounded,
                          color: colorScheme.primary,
                        ),
                        title: const Text(
                          'Aktywuj Kod Szkoły Jazdy (Voucher OSK)',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Odblokuj PRO i 30h Kurs Teoretyczny kodem z Twojego OSK',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => OskVoucherRedeemSheet.show(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('profile_osk_kiosk_tile'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          CupertinoIcons.desktopcomputer,
                          color: colorScheme.primary,
                        ),
                        title: Text(
                          T.t('Stanowisko Egzaminacyjne OSK (Tryb Kiosk)'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          T.t(
                            'Tryb na laptopy w sali wykładowej OSK z blokadą PIN instruktora i rejestrem',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => context.push('/osk/kiosk'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('profile_osk_device_sync_tile'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.devices_rounded,
                          color: colorScheme.primary,
                        ),
                        title: const Text(
                          'Parowanie Telefon ↔ Laptop (OSK-SYNC)',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Przenieś postępy w 3 sekundy kodem QR, tokenem OSK-SYNC lub przez chmurę OSK',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => context.push('/osk/device-sync'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('profile_osk_training_card_tile'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.assignment_ind_outlined,
                          color: colorScheme.primary,
                        ),
                        title: const Text(
                          'Elektroniczna Karta Zajęć OSK',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Zestawienie 30h teorii, pierwszej pomocy, 30h jazd i egzaminu wewnętrznego',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => context.push('/osk/training-card'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('profile_osk_admin_tile'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.admin_panel_settings_outlined,
                          color: colorScheme.primary,
                        ),
                        title: const Text(
                          'Panel Administracyjny OSK',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Portal właściciela i instruktora OSK: kursanci, kody QR i tryb Live Demo',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => context.push('/osk-admin'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Passa dni nauki + kalendarz Pn-Nd + Dzienny cel
              AppCard(
                key: const Key('profile_streak_card'),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WeeklyStreakCalendar(snapshot: gamification),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Text(
                      T.t('Dzienny cel nauki'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontFamily: 'Inter',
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
              const SizedBox(height: 16),

              // 12 Odznak Osiągnięć
              AchievementsShowcaseCard(snapshot: gamification),
              const SizedBox(height: 16),

              // Kategoria i język
              Card(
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
                      Text(
                        T.t('Kategoria prawa jazdy'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontFamily: 'Inter',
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
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontFamily: 'Inter',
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
              ),
              const SizedBox(height: 16),

              // Motyw, dźwięki, haptyka, data egzaminu
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            T.t('Motyw wyglądu'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFamily: 'Inter',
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
                          if (!ref.read(appSettingsProvider).notificationsEnabled) {
                            final dismissed = await NotificationService.instance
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
              const SizedBox(height: 16),
              const AccessibilitySettingsCard(),
              const SizedBox(height: 16),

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
              const SizedBox(height: 16),

              // Zarządzanie pamięcią offline (zdjęcia i filmy .mp4)
              OfflineMediaPanel(
                selectedCategory: settings.licenseCategory,
              ),
              const SizedBox(height: 16),

              // Kopia zapasowa postępów (.json -> iCloud Drive / Pliki / AirDrop / Schowek)
              const BackupRestoreCard(),
              const SizedBox(height: 16),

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
                  fallbackBuilder: (_) => const DataSourcesDisclaimerScreen(),
                ),
                onClearAllLocalData: () => _confirmAndClearAllLocalData(
                  context,
                  ref,
                  providedPrefs: providedPrefs,
                ),
              ),
              const SizedBox(height: 16),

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
            ],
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
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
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
                    style: AppTypography.labelSmall.copyWith(
                      color: masterEnabled
                          ? colors.success
                          : colors.textSecondary,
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
