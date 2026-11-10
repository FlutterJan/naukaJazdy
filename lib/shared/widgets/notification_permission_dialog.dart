import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Własny dialog wyjaśniający korzyści powiadomień zgodny z Apple HIG
/// (wyświetlany ZANIM pojawi się systemowe zapytanie iOS/Android o uprawnienia).
class NotificationPermissionDialog extends StatelessWidget {
  const NotificationPermissionDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);

    final List<({IconData icon, Color color, String text})> benefits =
        <({IconData icon, Color color, String text})>[
      (
        icon: CupertinoIcons.clock_fill,
        color: colors.primary,
        text: T.t(
          'Codzienne krótkie przypomnienie o wybranej godzinie (domyślnie 19:00)',
        ),
      ),
      (
        icon: CupertinoIcons.flame_fill,
        color: colors.warning,
        text: T.t('Alert o 20:30 chroniący Twoją passę, zanim wygaśnie'),
      ),
      (
        icon: CupertinoIcons.calendar_today,
        color: colors.success,
        text: T.t(
          'Odliczanie na 7 dni, 3 dni i 1 dzień przed egzaminem państwowym',
        ),
      ),
    ];

    return Dialog(
      key: const Key('notification_pre_permission_dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    CupertinoIcons.bell_fill,
                    size: 30,
                    color: colors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                T.t('Bądź gotowy na egzamin WORD'),
                textAlign: TextAlign.center,
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                T.t('Przypomnimy Ci o powtórkach przed egzaminem w WORD'),
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colors.border.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < benefits.length; i++) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: benefits[i].color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              benefits[i].icon,
                              size: 16,
                              color: benefits[i].color,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              benefits[i].text,
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w500,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (i < benefits.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                key: const Key('notification_pre_prompt_enable_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  HapticService.mediumImpact();
                  Navigator.of(context).pop(true);
                },
                child: Text(
                  T.t('Włącz przypomnienia'),
                  textAlign: TextAlign.center,
                  softWrap: true,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('notification_pre_prompt_later_button'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  HapticService.selectionClick();
                  Navigator.of(context).pop(false);
                },
                child: Text(
                  T.t('Nie teraz'),
                  textAlign: TextAlign.center,
                  softWrap: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Koordynator dwuetapowej prośby o uprawnienia zgodny z Apple HIG:
/// 1) wyświetla własny [NotificationPermissionDialog],
/// 2) dopiero po kliknięciu „Włącz przypomnienia” wywołuje systemowe pytanie OS.
class NotificationPermissionCoordinator {
  NotificationPermissionCoordinator._();

  /// Pokazuje dialog korzyści, a po akceptacji prosi system OS o uprawnienia
  /// i włącza zaplanowane powiadomienia.
  static Future<bool> promptAndEnable(
    BuildContext context, {
    WidgetRef? ref,
    SharedPreferences? prefsOverride,
    Future<void> Function(AppSettingsNotifier notifier)? onPermissionGranted,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final notifier = container.read(appSettingsProvider.notifier);
    final SharedPreferences? prefs =
        prefsOverride ?? container.read(sharedPreferencesProvider);
    final ScaffoldMessengerState? messenger =
        ScaffoldMessenger.maybeOf(context);
    final NotificationService service = NotificationService.instance;

    final bool? acceptedPrePrompt = await showDialog<bool>(
      context: context,
      builder: (_) => const NotificationPermissionDialog(),
    );

    if (acceptedPrePrompt != true) {
      await service.markPrePromptDismissed(prefs: prefs);
      return false;
    }

    final bool granted = await service.requestSystemPermissions(prefs: prefs);
    if (!granted) {
      await notifier.setNotificationsEnabled(false);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            T.t(
              'Brak zgody na powiadomienia. Możesz ją zmienić w Ustawieniach systemu.',
            ),
          ),
          action: SnackBarAction(
            label: T.t('Otwórz ustawienia'),
            onPressed: () => service.openSystemNotificationSettings(),
          ),
        ),
      );
      return false;
    }

    await notifier.setNotificationsEnabled(true);
    if (onPermissionGranted != null) {
      await onPermissionGranted(notifier);
    }
    await service.syncSchedules(
      settings: container.read(appSettingsProvider),
      prefs: prefs,
    );

    messenger?.showSnackBar(
      SnackBar(content: Text(T.t('Powiadomienia zostały włączone.'))),
    );
    return true;
  }
}
