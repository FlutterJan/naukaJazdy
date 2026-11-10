import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Karta zarządzania paczkami multimediów offline (zdjęcia + `.mp4`) w zakładce Profil.
class OfflineMediaPanel extends ConsumerStatefulWidget {
  final LicenseCategory selectedCategory;
  @visibleForTesting
  final OfflineMediaManager? managerOverride;

  const OfflineMediaPanel({
    super.key,
    required this.selectedCategory,
    this.managerOverride,
  });

  @override
  ConsumerState<OfflineMediaPanel> createState() => _OfflineMediaPanelState();
}

class _OfflineMediaPanelState extends ConsumerState<OfflineMediaPanel> {
  OfflineMediaManager get _manager =>
      widget.managerOverride ??
      ref.read<OfflineMediaManager>(offlineMediaManagerProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_ensureInitialized());
  }

  Future<void> _ensureInitialized() async {
    final manager = _manager;
    await manager.initialize();
    if (!mounted) return;
    if (widget.managerOverride == null &&
        !QuestionRepository.instance.isInitialized) {
      try {
        await QuestionRepository.instance.ensureInitialized();
      } catch (_) {}
    }
    if (!mounted) return;
    if (manager.state.packs.values.every((p) => p.totalItems == 0)) {
      await manager.refresh();
    }
  }

  Future<void> _handleDownload(LicenseCategory category) async {
    final bool allowed = await SubscriptionPaywallTriggers.guardFeatureTrial(
      context,
      ProTrialFeature.offlineDownload,
      ref: ref,
    );
    if (!allowed || !mounted) return;

    final manager = _manager;
    final packBefore = manager.state.packFor(category);
    await manager.enqueueCategoryDownload(category);
    if (!mounted) return;
    final packAfter = manager.state.packFor(category);
    if (packBefore.totalItems == 0 && packAfter.totalItems == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            T.tf('Brak multimediów do pobrania dla kategorii {code}.', <String, Object?>{
              'code': category.code,
            }),
          ),
        ),
      );
    }
  }

  Future<void> _confirmAndClearCategory(LicenseCategory category) async {
    final messenger = ScaffoldMessenger.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(T.t('Wyczyść pamięć podręczną')),
        content: Text(
          T.t(
            'Czy na pewno chcesz usunąć pobrane zdjęcia i filmy? Nadal będzie można je strumieniować online.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(T.t('Anuluj')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(T.t('Usuń')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _manager.clearCategoryCache(category);
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          T.tf('Usunięto pliki offline dla kategorii {code}.', <String, Object?>{
            'code': category.code,
          }),
        ),
      ),
    );
  }

  Future<void> _confirmAndClearAll() async {
    final messenger = ScaffoldMessenger.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(T.t('Wyczyść pamięć podręczną')),
        content: Text(
          T.t(
            'Czy na pewno chcesz usunąć pobrane zdjęcia i filmy? Nadal będzie można je strumieniować online.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(T.t('Anuluj')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(T.t('Wyczyść')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _manager.clearAllCache();
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(T.t('Usunięto lokalną pamięć multimediów offline.')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final OfflineMediaManager manager = widget.managerOverride ??
        ref.watch<OfflineMediaManager>(offlineMediaManagerProvider);
    final subscription = ref.watch(subscriptionProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Sortujemy tak, aby aktualnie wybrana kategoria użytkownika była na górze.
    final List<LicenseCategory> orderedCategories = <LicenseCategory>[
      widget.selectedCategory,
      for (final c in LicenseCategory.values)
        if (c != widget.selectedCategory) c,
    ];

    return ListenableBuilder(
      listenable: manager,
      builder: (context, _) {
        final state = manager.state;
        final bool hasAnyCache =
            state.totalCacheBytes > 0 || state.totalCachedFiles > 0;

        return Card(
          key: const Key('offline_media_panel_card'),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.offline_pin_rounded,
                        color: AppColors.success,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            T.t('Pamięć offline (Multimedia)'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            T.t(
                              'Pobierz zdjęcia i filmy do nauki bez internetu (np. w pociągu lub metrze).',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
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
                    Container(
                      key: const Key('offline_total_size_pill'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.folder_fill,
                            size: 14,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              T.tf('Zajęta pamięć: {mb} MB', <String, Object?>{
                                'mb': state.formattedTotalSizeMb,
                              }),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        T.t('Zdjęcia i wideo (.mp4)'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!subscription.isProUser)
                      Container(
                        key: const Key('offline_trial_limit_pill'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.proPurple.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          T.tf('Limit próbny: {left}/3', <String, Object?>{
                            'left': subscription
                                .remainingTrialsFor(ProTrialFeature.offlineDownload)
                                .clamp(0, 3),
                          }),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.proPurple,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                for (int i = 0; i < orderedCategories.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _OfflinePackTile(
                    pack: state.packFor(orderedCategories[i]),
                    isPreferred:
                        orderedCategories[i] == widget.selectedCategory,
                    onDownload: () => _handleDownload(orderedCategories[i]),
                    onPause: () =>
                        manager.pauseCategory(orderedCategories[i]),
                    onResume: () =>
                        manager.resumeCategory(orderedCategories[i]),
                    onCancel: () =>
                        manager.cancelCategory(orderedCategories[i]),
                    onClear: () =>
                        _confirmAndClearCategory(orderedCategories[i]),
                  ),
                ],
                if (hasAnyCache) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('offline_clear_all_button'),
                      onPressed: _confirmAndClearAll,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(
                          color: colorScheme.error.withValues(alpha: 0.4),
                        ),
                      ),
                      icon: const Icon(CupertinoIcons.trash, size: 18),
                      label: Text(T.t('Wyczyść pamięć podręczną')),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OfflinePackTile extends StatelessWidget {
  final OfflineCategoryPackState pack;
  final bool isPreferred;
  final VoidCallback onDownload;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onCancel;
  final VoidCallback onClear;

  const _OfflinePackTile({
    required this.pack,
    required this.isPreferred,
    required this.onDownload,
    required this.onPause,
    required this.onResume,
    required this.onCancel,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final code = pack.category.code;

    final String statusText;
    final Color statusColor;
    switch (pack.status) {
      case OfflinePackStatus.downloading:
        statusText = T.t('Pobieranie...');
        statusColor = colorScheme.primary;
      case OfflinePackStatus.queued:
        statusText = T.t('W kolejce');
        statusColor = AppColors.warning;
      case OfflinePackStatus.paused:
        statusText = T.t('Wstrzymano');
        statusColor = AppColors.warning;
      case OfflinePackStatus.completed:
        statusText = T.t('Pobrano na dysk');
        statusColor = AppColors.success;
      case OfflinePackStatus.error:
        statusText = T.t('Błąd pobierania');
        statusColor = colorScheme.error;
      case OfflinePackStatus.idle:
        statusText = T.t('Niepobrane');
        statusColor = colorScheme.onSurfaceVariant;
    }

    final bool showProgressBar = pack.status != OfflinePackStatus.idle ||
        pack.completedItems > 0 ||
        pack.downloadedBytes > 0;

    return Container(
      key: Key('offline_pack_tile_$code'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPreferred
            ? colorScheme.primary.withValues(alpha: 0.05)
            : colorScheme.surfaceContainerLow.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPreferred
              ? colorScheme.primary.withValues(alpha: 0.35)
              : colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      T.tf('Kat. {code}', <String, Object?>{'code': code}),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusText,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (pack.status == OfflinePackStatus.idle)
                      FilledButton.tonalIcon(
                        key: Key('offline_download_$code'),
                        onPressed: onDownload,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(
                          CupertinoIcons.cloud_download,
                          size: 16,
                        ),
                        label: Text(T.t('Pobierz paczkę')),
                      )
                    else if (pack.status == OfflinePackStatus.error)
                      FilledButton.tonalIcon(
                        key: Key('offline_retry_$code'),
                        onPressed: onDownload,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(T.t('Ponów')),
                      )
                    else if (pack.status == OfflinePackStatus.downloading ||
                        pack.status == OfflinePackStatus.queued) ...[
                      OutlinedButton.icon(
                        key: Key('offline_pause_$code'),
                        onPressed: onPause,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.pause_rounded, size: 16),
                        label: Text(T.t('Wstrzymaj')),
                      ),
                      IconButton(
                        key: Key('offline_cancel_$code'),
                        tooltip: T.t('Anuluj'),
                        onPressed: onCancel,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ] else if (pack.status == OfflinePackStatus.paused) ...[
                      FilledButton.tonalIcon(
                        key: Key('offline_resume_$code'),
                        onPressed: onResume,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 16),
                        label: Text(T.t('Wznów')),
                      ),
                      IconButton(
                        key: Key('offline_cancel_$code'),
                        tooltip: T.t('Anuluj'),
                        onPressed: onCancel,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ] else if (pack.status == OfflinePackStatus.completed)
                      IconButton(
                        key: Key('offline_clear_$code'),
                        tooltip: T.t('Usuń'),
                        onPressed: onClear,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: Icon(
                          CupertinoIcons.trash,
                          size: 18,
                          color: colorScheme.error,
                        ),
                      ),
                    if ((pack.status == OfflinePackStatus.paused ||
                            pack.status == OfflinePackStatus.error ||
                            pack.status == OfflinePackStatus.idle) &&
                        pack.downloadedBytes > 0)
                      IconButton(
                        key: Key('offline_clear_$code'),
                        tooltip: T.t('Usuń'),
                        onPressed: onClear,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: Icon(
                          CupertinoIcons.trash,
                          size: 18,
                          color: colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (showProgressBar) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pack.totalItems > 0 ? pack.progress : null,
                minHeight: 7,
                backgroundColor:
                    colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
                color: pack.status == OfflinePackStatus.completed
                    ? AppColors.success
                    : colorScheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    T.tf('{percent}% pobrano • {mb} MB', <String, Object?>{
                      'percent': pack.percent,
                      'mb': pack.formattedSizeMb,
                    }),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  T.tf('{done} / {total} plików', <String, Object?>{
                    'done': pack.completedItems,
                    'total': pack.totalItems,
                  }),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ] else if (pack.totalItems > 0) ...[
            const SizedBox(height: 4),
            Text(
              T.tf('{done} / {total} plików', <String, Object?>{
                'done': pack.completedItems,
                'total': pack.totalItems,
              }),
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
