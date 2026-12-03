import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/notification_permission_dialog.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// 3-krokowy ekran powitalny wyświetlany przy pierwszym uruchomieniu aplikacji
/// (gdy flaga `onboarding_completed` w `SharedPreferences` ma wartość `false`).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 3;

  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isCompleting = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToStep(int step) async {
    final clamped = step.clamp(0, _totalSteps - 1);
    HapticService.lightImpact();
    setState(() => _currentStep = clamped);
    await _pageController.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeOnboarding() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    HapticService.mediumImpact();

    await ref.read(appSettingsProvider.notifier).completeOnboarding();
    if (!mounted) return;
    GoRouter.maybeOf(context)?.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);
    final notifier = ref.read(appSettingsProvider.notifier);
    final colors = context.appColors;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: _OnboardingProgressHeader(
                    currentStep: _currentStep,
                    totalSteps: _totalSteps,
                    onBack: _currentStep > 0
                        ? () => _goToStep(_currentStep - 1)
                        : null,
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _StepLanguageAndLicense(
                        selectedJourneyMode: settings.userJourneyMode,
                        selectedLanguage: settings.language,
                        selectedLicense: settings.licenseCategory,
                        onJourneyModeSelected: (mode) {
                          HapticService.selectionClick();
                          notifier.setUserJourneyMode(mode);
                        },
                        onLanguageSelected: (lang) {
                          HapticService.selectionClick();
                          notifier.setLanguage(lang);
                        },
                        onLicenseSelected: (category) {
                          HapticService.selectionClick();
                          notifier.setLicenseCategory(category);
                        },
                      ),
                      _StepExamDateAndGoal(
                        examDate: settings.examDate,
                        dailyGoal: settings.dailyGoal,
                        onClearExamDate: () {
                          HapticService.selectionClick();
                          notifier.setExamDate(null);
                        },
                        onPickExamDate: () async {
                          HapticService.lightImpact();
                          final now = DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: settings.examDate ??
                                now.add(const Duration(days: 14)),
                            firstDate: DateTime(now.year, now.month, now.day),
                            lastDate: now.add(const Duration(days: 365 * 2)),
                          );
                          if (picked != null) {
                            HapticService.selectionClick();
                            await notifier.setExamDate(picked);
                            if (!context.mounted || !mounted) return;
                            if (!ref
                                .read(appSettingsProvider)
                                .notificationsEnabled) {
                              final dismissed = await NotificationService
                                  .instance
                                  .hasDismissedPrePrompt(
                                prefs: ref.read(sharedPreferencesProvider),
                              );
                              if (!dismissed && context.mounted && mounted) {
                                await NotificationPermissionCoordinator
                                    .promptAndEnable(context, ref: ref);
                              }
                            }
                          }
                        },
                        onDailyGoalSelected: (goal) {
                          HapticService.selectionClick();
                          notifier.setDailyGoal(goal);
                        },
                      ),
                      _StepValueProposition(settings: settings),
                    ],
                  ),
                ),
                _BottomCtaBar(
                  currentStep: _currentStep,
                  totalSteps: _totalSteps,
                  isCompleting: _isCompleting,
                  onNext: () => _goToStep(_currentStep + 1),
                  onFinish: _completeOnboarding,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingProgressHeader extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final VoidCallback? onBack;

  const _OnboardingProgressHeader({
    required this.currentStep,
    required this.totalSteps,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double ratio = (currentStep + 1) / totalSteps;

    return Row(
      children: [
        if (onBack != null)
          SizedBox(
            width: 40,
            height: 40,
            child: InkWell(
              key: const Key('onboarding_back_button'),
              borderRadius: BorderRadius.circular(12),
              onTap: onBack,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Icon(
                  CupertinoIcons.chevron_left,
                  size: 18,
                  color: colors.textPrimary,
                ),
              ),
            ),
          )
        else
          const SizedBox(width: 40, height: 40),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              color: colors.border,
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.primary, colors.secondary],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.border),
          ),
          child: Text(
            '${currentStep + 1} / $totalSteps',
            style: AppTypography.labelMedium.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _StepLanguageAndLicense extends StatelessWidget {
  static const List<({AppLanguage lang, String nativeName})> _languages = [
    (lang: AppLanguage.pl, nativeName: 'Polski'),
    (lang: AppLanguage.en, nativeName: 'English'),
    (lang: AppLanguage.de, nativeName: 'Deutsch'),
    (lang: AppLanguage.uk, nativeName: 'Українська'),
  ];

  /// Kolejność kategorii eksponująca rekomendowaną Kat. B na pierwszej pozycji.
  static const List<
      ({LicenseCategory category, String subtitle, bool recommended})>
      _licenses = [
    (
      category: LicenseCategory.b,
      subtitle: 'Samochód osobowy',
      recommended: true,
    ),
    (category: LicenseCategory.a, subtitle: 'Motocykl', recommended: false),
    (category: LicenseCategory.c, subtitle: 'Ciężarówka', recommended: false),
    (category: LicenseCategory.d, subtitle: 'Autobus', recommended: false),
    (category: LicenseCategory.t, subtitle: 'Ciągnik', recommended: false),
  ];

  final AppUserJourneyMode selectedJourneyMode;
  final AppLanguage selectedLanguage;
  final LicenseCategory selectedLicense;
  final ValueChanged<AppUserJourneyMode> onJourneyModeSelected;
  final ValueChanged<AppLanguage> onLanguageSelected;
  final ValueChanged<LicenseCategory> onLicenseSelected;

  const _StepLanguageAndLicense({
    required this.selectedJourneyMode,
    required this.selectedLanguage,
    required this.selectedLicense,
    required this.onJourneyModeSelected,
    required this.onLanguageSelected,
    required this.onLicenseSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bool isOskSelected =
        selectedJourneyMode == AppUserJourneyMode.oskSchoolStudent;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            T.t('Witaj w Nauce Jazdy'),
            style: AppTypography.headlineMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            T.t(
              'Wybierz język pytań oraz kategorię prawa jazdy, do której się przygotowujesz.',
            ),
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            T.t('Jak się przygotowujesz?'),
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _JourneyModeChoiceCard(
            cardKey: const Key('onboarding_mode_b2c'),
            icon: CupertinoIcons.car_detailed,
            title: T.t('Uczę się samodzielnie (Egzamin WORD)'),
            subtitle: T.t(
              'Czysty plan nauki pod egzamin państwowy 2026 bez modułów OSK',
            ),
            isSelected: !isOskSelected,
            onTap: () =>
                onJourneyModeSelected(AppUserJourneyMode.selfStudyB2c),
          ),
          const SizedBox(height: 10),
          _JourneyModeChoiceCard(
            cardKey: const Key('onboarding_mode_osk'),
            icon: Icons.qr_code_2_rounded,
            title: T.t('Mam kod ze szkoły jazdy OSK'),
            subtitle: T.t(
              'E-wykłady 30h, Karta Zajęć, zadania od instruktora i dostęp PRO',
            ),
            isSelected: isOskSelected,
            onTap: () =>
                onJourneyModeSelected(AppUserJourneyMode.oskSchoolStudent),
          ),
          AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            child: isOskSelected
                ? Padding(
                    key: const ValueKey<String>('onboarding_osk_redeem_panel'),
                    padding: const EdgeInsets.only(top: 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        key: const Key('onboarding_mode_osk_redeem_button'),
                        onPressed: () => OskVoucherRedeemSheet.show(context),
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 18,
                        ),
                        label: Text(T.t('Wpisz kod ze szkoły jazdy OSK')),
                      ),
                    ),
                  )
                : const SizedBox.shrink(
                    key: ValueKey<String>('onboarding_osk_redeem_empty'),
                  ),
          ),
          const SizedBox(height: 20),
          Text(
            T.t('Język pytań i interfejsu'),
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (int row = 0; row < _languages.length; row += 2) ...[
            if (row > 0) const SizedBox(height: 10),
            Row(
              children: [
                for (int col = 0; col < 2; col++) ...[
                  if (col > 0) const SizedBox(width: 10),
                  Expanded(
                    child: row + col < _languages.length
                        ? () {
                            final entry = _languages[row + col];
                            final isSelected = selectedLanguage == entry.lang;
                            return SizedBox(
                              height: 58,
                              child: AppCard(
                                key: ValueKey(
                                  'onboarding_lang_${entry.lang.code}',
                                ),
                                borderRadius: 16,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                backgroundColor: isSelected
                                    ? colors.primary.withValues(alpha: 0.1)
                                    : colors.card,
                                borderColor: isSelected
                                    ? colors.primary
                                    : colors.border,
                                borderWidth: isSelected ? 2 : 1,
                                showShadow: false,
                                enableHaptics: false,
                                onTap: () => onLanguageSelected(entry.lang),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: Image.asset(
                                        'assets/flag${entry.lang.shortLabel}.png',
                                        width: 28,
                                        height: 20,
                                        cacheWidth: 84,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        entry.nativeName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.labelLarge
                                            .copyWith(
                                          color: isSelected
                                              ? colors.primary
                                              : colors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }()
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 22),
          Text(
            T.t('Kategoria prawa jazdy'),
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final item in _licenses)
            AppCard(
              key: ValueKey('onboarding_license_${item.category.code}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              borderRadius: 16,
              backgroundColor: selectedLicense == item.category
                  ? colors.primary.withValues(alpha: 0.08)
                  : colors.card,
              borderColor: selectedLicense == item.category
                  ? colors.primary
                  : colors.border,
              borderWidth: selectedLicense == item.category ? 2 : 1,
              showShadow: false,
              enableHaptics: false,
              onTap: () => onLicenseSelected(item.category),
              child: Row(
                children: [
                  Image.asset(
                    'assets/kat${item.category.code}.png',
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              T.tf('Kategoria {code}', <String, Object?>{
                                'code': item.category.code,
                              }),
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (item.recommended) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  T.t('Rekomendowana'),
                                  style: AppTypography.labelSmall.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          T.t(item.subtitle),
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selectedLicense == item.category
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    color: selectedLicense == item.category
                        ? colors.primary
                        : colors.border,
                    size: 22,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _JourneyModeChoiceCard extends StatelessWidget {
  final Key cardKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _JourneyModeChoiceCard({
    required this.cardKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: AppCard(
        key: cardKey,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        borderRadius: 16,
        backgroundColor: isSelected
            ? colors.primary.withValues(alpha: 0.08)
            : colors.card,
        borderColor: isSelected ? colors.primary : colors.border,
        borderWidth: isSelected ? 2 : 1,
        showShadow: false,
        enableHaptics: false,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.primary.withValues(alpha: 0.14)
                    : colors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? colors.primary : colors.textSecondary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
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
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              color: isSelected ? colors.primary : colors.border,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepExamDateAndGoal extends StatelessWidget {
  final DateTime? examDate;
  final DailyStudyGoal dailyGoal;
  final VoidCallback onClearExamDate;
  final VoidCallback onPickExamDate;
  final ValueChanged<DailyStudyGoal> onDailyGoalSelected;

  const _StepExamDateAndGoal({
    required this.examDate,
    required this.dailyGoal,
    required this.onClearExamDate,
    required this.onPickExamDate,
    required this.onDailyGoalSelected,
  });

  static String _formatDate(DateTime date) {
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    return '$dd.$mm.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool hasExamDate = examDate != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            T.t('Kiedy masz egzamin w WORD?'),
            style: AppTypography.headlineMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            T.t('Dopasujemy przypomnienia i codzienne tempo przygotowań.'),
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            key: const Key('onboarding_no_exam_date'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            borderRadius: 16,
            backgroundColor: !hasExamDate
                ? colors.primary.withValues(alpha: 0.08)
                : colors.card,
            borderColor: !hasExamDate ? colors.primary : colors.border,
            borderWidth: !hasExamDate ? 2 : 1,
            showShadow: false,
            enableHaptics: false,
            onTap: onClearExamDate,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    CupertinoIcons.clock,
                    color: colors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    T.t('Jeszcze nie mam terminu – uczę się we własnym tempie'),
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  !hasExamDate
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                  color: !hasExamDate ? colors.primary : colors.border,
                  size: 22,
                ),
              ],
            ),
          ),
          AppCard(
            key: const Key('onboarding_pick_exam_date'),
            margin: const EdgeInsets.only(bottom: 22),
            padding: const EdgeInsets.all(14),
            borderRadius: 16,
            backgroundColor: hasExamDate
                ? colors.primary.withValues(alpha: 0.08)
                : colors.card,
            borderColor: hasExamDate ? colors.primary : colors.border,
            borderWidth: hasExamDate ? 2 : 1,
            showShadow: false,
            enableHaptics: false,
            onTap: onPickExamDate,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    CupertinoIcons.calendar,
                    color: colors.secondary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.t('Wybierz planowaną datę egzaminu'),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasExamDate
                            ? T.tf('Wybrano: {date}', <String, Object?>{
                                'date': _formatDate(examDate!),
                              })
                            : T.t('Dotknij, aby wskazać termin w kalendarzu'),
                        style: AppTypography.bodySmall.copyWith(
                          color: hasExamDate
                              ? colors.primary
                              : colors.textSecondary,
                          fontWeight: hasExamDate
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  hasExamDate
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.chevron_forward,
                  color: hasExamDate ? colors.primary : colors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
          Text(
            T.t('Dzienny cel nauki'),
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final goal in DailyStudyGoal.values)
            AppCard(
              key: ValueKey('onboarding_goal_${goal.minutes}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              borderRadius: 16,
              backgroundColor: dailyGoal == goal
                  ? colors.primary.withValues(alpha: 0.08)
                  : colors.card,
              borderColor:
                  dailyGoal == goal ? colors.primary : colors.border,
              borderWidth: dailyGoal == goal ? 2 : 1,
              showShadow: false,
              enableHaptics: false,
              onTap: () => onDailyGoalSelected(goal),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          T.tf(
                            '{minutes} min / {questions} pytań dziennie',
                            <String, Object?>{
                              'minutes': goal.minutes,
                              'questions': goal.questions,
                            },
                          ),
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          T.t(goal.label),
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    dailyGoal == goal
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    color:
                        dailyGoal == goal ? colors.primary : colors.border,
                    size: 22,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StepValueProposition extends StatelessWidget {
  final AppSettingsState settings;

  const _StepValueProposition({required this.settings});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final licenseCode = settings.licenseCategory.code;
    final repo = QuestionRepository.instance;
    final int? liveCount = repo.isInitialized
        ? repo.getAllQuestionsForLicense(licenseCode).length
        : null;

    final String dateSummary = settings.examDate != null
        ? T.tf('Plan do egzaminu: {date}', <String, Object?>{
            'date':
                '${settings.examDate!.day.toString().padLeft(2, '0')}.${settings.examDate!.month.toString().padLeft(2, '0')}.${settings.examDate!.year}',
          })
        : T.t('Tempo: we własnym tempie');

    final pillars = [
      (
        icon: CupertinoIcons.checkmark_shield_fill,
        color: colors.success,
        title: liveCount != null
            ? T.tf('Kompletna baza: {count} pytań dla Kat. {code}', <String, Object?>{
                'count': liveCount,
                'code': licenseCode,
              })
            : T.tf('Kompletna baza pytań WORD dla Kat. {code}', <String, Object?>{
                'code': licenseCode,
              }),
        subtitle: T.t('Wideo 16:9 w pełnym kadrze oraz zdjęcia ze znakami w HD.'),
      ),
      (
        icon: CupertinoIcons.flame_fill,
        color: colors.warning,
        title: T.tf(
          'Cel dzienny: {minutes} min / {questions} pytań dziennie',
          <String, Object?>{
            'minutes': settings.dailyGoal.minutes,
            'questions': settings.dailyGoal.questions,
          },
        ),
        subtitle: dateSummary,
      ),
      (
        icon: CupertinoIcons.compass_fill,
        color: colors.primary,
        title: T.t('Symulator WORD 32 pytania + znaki drogowe offline'),
        subtitle: T.tf(
          'Natychmiastowe wyjaśnienia po każdej odpowiedzi w języku {lang}.',
          <String, Object?>{'lang': settings.language.shortLabel},
        ),
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            gradient: LinearGradient(
              colors: [
                colors.primary.withValues(alpha: 0.14),
                colors.secondary.withValues(alpha: 0.10),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderColor: colors.primary.withValues(alpha: 0.3),
            showShadow: false,
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.rosette,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  T.tf(
                    'Twój plan na Kat. {code}: 100% oficjalnej bazy Ministerstwa Infrastruktury 2026',
                    <String, Object?>{'code': licenseCode},
                  ),
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (final pillar in pillars)
            AppCard(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              borderRadius: 16,
              showShadow: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: pillar.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(pillar.icon, color: pillar.color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pillar.title,
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          pillar.subtitle,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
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

class _BottomCtaBar extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final bool isCompleting;
  final VoidCallback onNext;
  final VoidCallback onFinish;

  const _BottomCtaBar({
    required this.currentStep,
    required this.totalSteps,
    required this.isCompleting,
    required this.onNext,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLastStep = currentStep >= totalSteps - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(top: BorderSide(color: colors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: Key(
                  isLastStep
                      ? 'onboarding_finish_button'
                      : 'onboarding_next_button',
                ),
                onPressed: isCompleting ? null : (isLastStep ? onFinish : onNext),
                child: Text(
                  isLastStep ? T.t('Rozpocznij naukę') : T.t('Dalej'),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              key: const Key('onboarding_osk_voucher_button'),
              onPressed: isCompleting
                  ? null
                  : () => OskVoucherRedeemSheet.show(context),
              icon: Icon(
                Icons.qr_code_2_rounded,
                size: 18,
                color: colors.primary,
              ),
              label: Text(
                'Masz kod ze swojej szkoły jazdy? Wpisz go tutaj',
                style: AppTypography.labelMedium.copyWith(
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

