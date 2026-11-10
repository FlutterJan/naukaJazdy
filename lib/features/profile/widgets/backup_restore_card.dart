import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/backup_service.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Karta zarządzania kopią zapasową postępów nauki (`.json`) w iCloud Drive / Plikach / schowku.
class BackupRestoreCard extends ConsumerStatefulWidget {
  const BackupRestoreCard({super.key});

  @override
  ConsumerState<BackupRestoreCard> createState() => _BackupRestoreCardState();
}

class _BackupRestoreCardState extends ConsumerState<BackupRestoreCard> {
  bool _isBusy = false;
  BackupLocalSnapshotSummary? _snapshotSummary;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final summary = await ref.read(backupServiceProvider).getLocalSnapshotSummary(
          prefs: prefs,
        );
    if (!mounted) return;
    setState(() {
      _snapshotSummary = summary;
    });
  }

  Rect? _shareOriginForButton(BuildContext buttonContext) {
    final RenderObject? renderObject = buttonContext.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      return renderObject.localToGlobal(Offset.zero) & renderObject.size;
    }
    return null;
  }

  Future<void> _handleExportFile(BuildContext buttonContext) async {
    if (_isBusy) return;
    HapticService.lightImpact();
    setState(() => _isBusy = true);
    final messenger = ScaffoldMessenger.of(context);
    final shareOrigin = _shareOriginForButton(buttonContext);

    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final result = await ref.read(backupServiceProvider).exportAndShareBackup(
            prefs: prefs,
            sharePositionOrigin: shareOrigin,
          );
      if (!mounted) return;
      setState(() {
        _snapshotSummary = BackupLocalSnapshotSummary(
          questionsCount: result.questionsCount,
          examsCount: result.examsCount,
          lessonsCount: result.lessonsCount,
          sm2Count: result.sm2Count,
          favoritesCount: result.favoritesCount,
        );
      });
      if (result.shareStatus != ShareResultStatus.dismissed) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                T.tf('Wyeksportowano kopię: {fileName}', <String, Object?>{
                  'fileName': result.fileName,
                }),
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (error) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              T.tf(
                'Eksport lub wybór pliku kopii zapasowej nie powiódł się: {error}',
                <String, Object?>{'error': error.toString()},
              ),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleExportClipboard() async {
    if (_isBusy) return;
    HapticService.lightImpact();
    setState(() => _isBusy = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final result =
          await ref.read(backupServiceProvider).exportBackupToClipboard(
                prefs: prefs,
              );
      if (!mounted) return;
      setState(() {
        _snapshotSummary = BackupLocalSnapshotSummary(
          questionsCount: result.questionsCount,
          examsCount: result.examsCount,
          lessonsCount: result.lessonsCount,
          sm2Count: result.sm2Count,
          favoritesCount: result.favoritesCount,
        );
      });
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(T.t('Skopiowano kopię zapasową JSON do schowka.')),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              T.tf(
                'Eksport lub wybór pliku kopii zapasowej nie powiódł się: {error}',
                <String, Object?>{'error': error.toString()},
              ),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleRestoreFromFile() async {
    await _runRestoreFlow(
      () async {
        final prefs = ref.read(sharedPreferencesProvider);
        return ref.read(backupServiceProvider).pickAndRestoreBackup(
              prefs: prefs,
              settingsNotifier: ref.read(appSettingsProvider.notifier),
              simulationModeNotifier:
                  ref.read(examSimulationModeProvider.notifier),
            );
      },
      emptyMessageKey: null,
    );
  }

  Future<void> _handleRestoreFromClipboard() async {
    await _runRestoreFlow(
      () async {
        final prefs = ref.read(sharedPreferencesProvider);
        return ref.read(backupServiceProvider).restoreFromClipboard(
              prefs: prefs,
              settingsNotifier: ref.read(appSettingsProvider.notifier),
              simulationModeNotifier:
                  ref.read(examSimulationModeProvider.notifier),
            );
      },
      emptyMessageKey: 'Schowek nie zawiera danych JSON kopii zapasowej.',
    );
  }

  Future<void> _runRestoreFlow(
    Future<BackupRestoreSummary?> Function() runner, {
    required String? emptyMessageKey,
  }) async {
    if (_isBusy) return;
    HapticService.mediumImpact();
    setState(() => _isBusy = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final BackupRestoreSummary? summary = await runner();
      if (!mounted) return;

      if (summary == null) {
        if (emptyMessageKey != null) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(T.t(emptyMessageKey)),
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
        return;
      }

      final prefs =
          ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
      await NotificationService.instance.syncIfInitialized(prefs: prefs);

      if (!mounted) return;
      ref.read(progressRevisionProvider.notifier).bump();
      ref.read(examHistoryRevisionProvider.notifier).bump();
      ref.read(gamificationRevisionProvider.notifier).bump();

      setState(() {
        _isBusy = false;
        _snapshotSummary = BackupLocalSnapshotSummary(
          questionsCount: summary.restoredQuestionsCount,
          examsCount: summary.restoredExamsCount,
          lessonsCount: summary.restoredLessonsCount,
          sm2Count: summary.restoredSm2Count,
          favoritesCount: summary.restoredFavoritesCount,
        );
      });

      await _showRestoreSummaryDialog(summary);
    } on BackupValidationException catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      await _showErrorDialog(error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      await _showErrorDialog(
        T.tf(
          'Eksport lub wybór pliku kopii zapasowej nie powiódł się: {error}',
          <String, Object?>{'error': error.toString()},
        ),
      );
    } finally {
      if (mounted && _isBusy) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _showRestoreSummaryDialog(BackupRestoreSummary summary) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('backup_restore_summary_dialog'),
          icon: Icon(
            CupertinoIcons.checkmark_seal_fill,
            size: 36,
            color: colorScheme.primary,
          ),
          title: Text(
            T.t('Kopia zapasowa przywrócona'),
            textAlign: TextAlign.center,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  T.tf(
                    'Przywrócono {questions} pytań i {exams} egzaminów',
                    <String, Object?>{
                      'questions': summary.restoredQuestionsCount,
                      'exams': summary.restoredExamsCount,
                    },
                  ),
                  key: const Key('backup_restore_summary_headline'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  T.tf('Ulubione pytania: {count}', <String, Object?>{
                    'count': summary.restoredFavoritesCount,
                  }),
                ),
                const SizedBox(height: 4),
                Text(
                  T.tf('Powtórki SM-2: {count}', <String, Object?>{
                    'count': summary.restoredSm2Count,
                  }),
                ),
                const SizedBox(height: 4),
                Text(
                  T.tf('Jazdy praktyczne: {count}', <String, Object?>{
                    'count': summary.restoredLessonsCount,
                  }),
                ),
                const SizedBox(height: 4),
                Text(
                  T.tf('Aktywna kategoria: Kat. {code}', <String, Object?>{
                    'code': summary.licenseCategory.code,
                  }),
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              key: const Key('backup_restore_summary_close_button'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(T.t('Gotowe')),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showErrorDialog(String message) {
    final colorScheme = Theme.of(context).colorScheme;
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('backup_restore_error_dialog'),
          icon: Icon(
            CupertinoIcons.exclamationmark_triangle_fill,
            size: 34,
            color: colorScheme.error,
          ),
          title: Text(T.t('Nie udało się wczytać kopii zapasowej')),
          content: SingleChildScrollView(child: Text(message)),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(T.t('Zamknij')),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(progressRevisionProvider);
    ref.watch(examHistoryRevisionProvider);
    ref.watch(gamificationRevisionProvider);
    ref.listen<int>(progressRevisionProvider, (_, __) => _loadSummary());
    ref.listen<int>(examHistoryRevisionProvider, (_, __) => _loadSummary());
    ref.listen<int>(gamificationRevisionProvider, (_, __) => _loadSummary());

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final BackupLocalSnapshotSummary summary = _snapshotSummary ??
        const BackupLocalSnapshotSummary(
          questionsCount: 0,
          examsCount: 0,
          lessonsCount: 0,
          sm2Count: 0,
          favoritesCount: 0,
        );

    return Card(
      key: const Key('profile_backup_section_card'),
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
                  CupertinoIcons.cloud_upload_fill,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    T.t('Kopia zapasowa postępów'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_isBusy)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              T.t(
                'Zapisz postępy nauki do iCloud Drive / Plików lub przenieś na nowy telefon',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.checkmark_shield_fill,
                    size: 14,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      T.tf(
                        'Zapisane dane: {questions} pytań • {exams} egzaminów • {lessons} jazd',
                        <String, Object?>{
                          'questions': summary.questionsCount,
                          'exams': summary.examsCount,
                          'lessons': summary.lessonsCount,
                        },
                      ),
                      key: const Key('profile_backup_snapshot_summary_text'),
                      softWrap: true,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Builder(
              builder: (buttonContext) => SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('profile_export_backup_button'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed:
                      _isBusy ? null : () => _handleExportFile(buttonContext),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(CupertinoIcons.share, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          T.t('Eksportuj kopię zapasową postępów'),
                          softWrap: true,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const Key('profile_restore_backup_button'),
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
                onPressed: _isBusy ? null : _handleRestoreFromFile,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(CupertinoIcons.arrow_down_doc, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        T.t('Przywróć z kopii zapasowej'),
                        softWrap: true,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton(
                  key: const Key('profile_export_backup_clipboard_button'),
                  onPressed: _isBusy ? null : _handleExportClipboard,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(CupertinoIcons.doc_on_clipboard, size: 15),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          T.t('Kopiuj JSON do schowka'),
                          softWrap: true,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('profile_restore_backup_clipboard_button'),
                  onPressed: _isBusy ? null : _handleRestoreFromClipboard,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(CupertinoIcons.tray_arrow_down, size: 15),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          T.t('Wklej JSON ze schowka'),
                          softWrap: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
