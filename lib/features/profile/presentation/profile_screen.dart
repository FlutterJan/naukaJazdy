import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';

/// Zakładka Profil: Statystyki, Ustawienia aplikacji, Data egzaminu oraz Subskrypcja PRO.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    ref.watch(progressRevisionProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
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

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Profil i Ustawienia',
          style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600),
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
                  title: const Text(
                    'Nauka Jazdy PRO',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text(
                    'Analiza AI, brak reklam i tryb offline – 7,99 PLN',
                    style: TextStyle(fontFamily: 'Inter'),
                  ),
                  trailing: const Icon(CupertinoIcons.chevron_forward),
                  onTap: () => context.push('/paywall'),
                ),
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
                        'Statystyki — Kategoria $licenseCode',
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
                              label: 'Przerobione',
                              value: '$answeredCount / ${allIds.length}',
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatTile(
                              label: 'Do powtórki',
                              value: '$wrongCount',
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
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
                        'Kategoria prawa jazdy',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final category in LicenseCategory.values)
                            ChoiceChip(
                              label: Text('Kat. ${category.code}'),
                              selected: settings.licenseCategory == category,
                              onSelected: (_) =>
                                  notifier.setLicenseCategory(category),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Język aplikacji i pytań',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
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
                            'Motyw wyglądu',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              segments: const [
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  label: Text('System'),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  label: Text('Jasny'),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.dark,
                                  label: Text('Ciemny'),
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
                      title: const Text(
                        'Wibracje haptyczne',
                        style: TextStyle(fontFamily: 'Inter'),
                      ),
                      value: settings.hapticsEnabled,
                      onChanged: notifier.setHapticsEnabled,
                    ),
                    SwitchListTile(
                      title: const Text(
                        'Efekty dźwiękowe',
                        style: TextStyle(fontFamily: 'Inter'),
                      ),
                      value: settings.soundEnabled,
                      onChanged: notifier.setSoundEnabled,
                    ),
                    ListTile(
                      leading: const Icon(CupertinoIcons.calendar),
                      title: const Text(
                        'Planowana data egzaminu WORD',
                        style: TextStyle(fontFamily: 'Inter'),
                      ),
                      subtitle: Text(
                        settings.examDate != null
                            ? '${settings.examDate!.day.toString().padLeft(2, '0')}.${settings.examDate!.month.toString().padLeft(2, '0')}.${settings.examDate!.year}'
                            : 'Nie ustawiono',
                        style: const TextStyle(fontFamily: 'Inter'),
                      ),
                      trailing: settings.examDate != null
                          ? IconButton(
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
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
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
