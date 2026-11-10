import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/connectivity_service.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wynik weryfikacji gotowości sieciowej i paczki wideo przed startem Egzaminu WORD.
enum WordExamOfflineAction {
  /// Dostępny internet lub pobrana lokalna paczka wideo -> pełny arkusz WORD.
  proceedFullExam,

  /// Brak sieci i paczki wideo, ale użytkownik chce kontynuować bez filmów online.
  continueWithPhotosOnly,

  /// Użytkownik zrezygnował ze startu egzaminu.
  cancelled,
}

/// Strażnik sprawdzający przed startem losowego egzaminu WORD, czy urządzenie ma
/// połączenie z internetem albo pobraną lokalnie paczkę multimediów offline.
abstract final class WordExamOfflineGuard {
  /// Weryfikuje dostępność internetu / wideo offline dla [category].
  ///
  /// Jeśli brakuje zarówno sieci, jak i pobranej paczki wideo, wyświetla dialog
  /// ostrzegawczy pozwalający kontynuować ze zdjęciami albo ponownie sprawdzić sieć.
  static Future<WordExamOfflineAction> checkBeforeStart(
    BuildContext context, {
    required WidgetRef ref,
    required LicenseCategory category,
  }) async {
    final ConnectivityService connectivity =
        ref.read(connectivityServiceProvider);
    final OfflineMediaManager offlineMedia =
        ref.read(offlineMediaManagerProvider);

    final bool isOnline = await connectivity.checkOnlineNow();
    if (!context.mounted) return WordExamOfflineAction.cancelled;
    if (isOnline) {
      return WordExamOfflineAction.proceedFullExam;
    }

    if (!offlineMedia.isInitialized) {
      await offlineMedia.initialize();
      if (!context.mounted) return WordExamOfflineAction.cancelled;
    }

    if (offlineMedia.hasDownloadedVideosForCategory(category)) {
      return WordExamOfflineAction.proceedFullExam;
    }

    final WordExamOfflineAction? decision =
        await showDialog<WordExamOfflineAction>(
      context: context,
      builder: (dialogContext) => _WordOfflineWarningDialog(
        connectivity: connectivity,
      ),
    );

    return decision ?? WordExamOfflineAction.cancelled;
  }

  /// Wspólny przepływ startu pełnego arkusza WORD (strażnik offline -> opcjonalny limit
  /// dzienny -> losowanie arkusza z ewentualnym pominięciem filmów online).
  ///
  /// Zwraca `null`, gdy start został przerwany lub zablokowany przez bramkę.
  static Future<WordExamSheet?> guardAndGenerateWordSheet(
    BuildContext context, {
    required WidgetRef ref,
    required LicenseCategory category,
    bool guardDailyQuota = true,
    Set<int> excludeQuestionIds = const <int>{},
    math.Random? random,
    VoidCallback? beforeGeneration,
  }) async {
    final WordExamOfflineAction action = await checkBeforeStart(
      context,
      ref: ref,
      category: category,
    );
    if (action == WordExamOfflineAction.cancelled || !context.mounted) {
      return null;
    }

    if (guardDailyQuota) {
      final bool allowed = await SubscriptionPaywallTriggers.guardDailyExam(
        context,
        ref: ref,
      );
      if (!allowed || !context.mounted) {
        return null;
      }
    }

    beforeGeneration?.call();

    final bool excludeVideos =
        action == WordExamOfflineAction.continueWithPhotosOnly;
    final WordExamGenerator generator = ref.read(wordExamGeneratorProvider);
    WordExamSheet sheet = await generator.generateExam(
      category: category,
      excludeQuestionIds: excludeQuestionIds,
      excludeVideoQuestions: excludeVideos,
      random: random,
    );
    if (sheet.rowIndices.isEmpty && excludeVideos) {
      sheet = await generator.generateExam(
        category: category,
        excludeQuestionIds: excludeQuestionIds,
        excludeVideoQuestions: false,
        random: random,
      );
    }
    return sheet;
  }
}

class _WordOfflineWarningDialog extends StatefulWidget {
  final ConnectivityService connectivity;

  const _WordOfflineWarningDialog({required this.connectivity});

  @override
  State<_WordOfflineWarningDialog> createState() =>
      _WordOfflineWarningDialogState();
}

class _WordOfflineWarningDialogState extends State<_WordOfflineWarningDialog> {
  bool _isCheckingNetwork = false;
  bool _showStillOfflineHint = false;

  Future<void> _handleEnableNetwork() async {
    if (_isCheckingNetwork) return;
    setState(() {
      _isCheckingNetwork = true;
    });

    final bool onlineNow = await widget.connectivity.checkOnlineNow();
    if (!mounted) return;

    if (onlineNow) {
      Navigator.of(context).pop(WordExamOfflineAction.proceedFullExam);
      return;
    }

    setState(() {
      _isCheckingNetwork = false;
      _showStillOfflineHint = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AlertDialog(
      key: const Key('word_offline_warning_dialog'),
      title: Row(
        children: [
          Icon(
            CupertinoIcons.wifi_slash,
            color: colors.warning,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              T.t('Brak połączenia z internetem'),
              style: AppTypography.titleLarge.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              T.t(
                'Brak internetu – filmy wideo na egzaminie mogą się nie załadować. Kontynuować ze zdjęciami czy włączyć sieć?',
              ),
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            if (_showStillOfflineHint) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('word_offline_still_offline_hint'),
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.warningSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  T.t(
                    'Połączenie nadal niedostępne. Włącz Wi-Fi lub dane komórkowe i spróbuj ponownie.',
                  ),
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('word_offline_cancel_button'),
          onPressed: _isCheckingNetwork
              ? null
              : () =>
                  Navigator.of(context).pop(WordExamOfflineAction.cancelled),
          child: Text(T.t('Anuluj')),
        ),
        OutlinedButton.icon(
          key: const Key('word_offline_enable_network_button'),
          onPressed: _isCheckingNetwork ? null : _handleEnableNetwork,
          icon: _isCheckingNetwork
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(CupertinoIcons.wifi, size: 16),
          label: Text(
            T.t('Włącz sieć'),
            softWrap: true,
            textAlign: TextAlign.center,
          ),
        ),
        FilledButton.icon(
          key: const Key('word_offline_continue_photos_button'),
          onPressed: _isCheckingNetwork
              ? null
              : () => Navigator.of(context).pop(
                    WordExamOfflineAction.continueWithPhotosOnly,
                  ),
          icon: const Icon(CupertinoIcons.photo, size: 16),
          label: Text(
            T.t('Kontynuuj ze zdjęciami'),
            softWrap: true,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
