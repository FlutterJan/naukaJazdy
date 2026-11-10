import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/services/connectivity_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Kontener najwyższego poziomu wyświetlający subtelny baner offline u góry ekranu
/// wyłącznie wtedy, gdy urządzenie nie ma dostępu do internetu.
class ConnectivityBannerShell extends ConsumerWidget {
  final Widget child;

  const ConnectivityBannerShell({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(connectivityProvider);

    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: connectivity.isOffline
              ? const OfflineStatusBanner()
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: connectivity.isOffline
              ? MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: child,
                )
              : child,
        ),
      ],
    );
  }
}

/// Dyskretny, nienachalny baner informujący o działaniu w lokalnym trybie offline.
class OfflineStatusBanner extends StatelessWidget {
  const OfflineStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String message =
        T.t('Tryb offline – korzystasz z lokalnej bazy pytań i znaków');

    return Material(
      color: colors.warningSurface,
      child: SafeArea(
        bottom: false,
        child: Semantics(
          liveRegion: true,
          label: message,
          excludeSemantics: true,
          child: Container(
            key: const Key('offline_status_banner'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: colors.warningSurface,
              border: Border(
                bottom: BorderSide(
                  color: colors.warning.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.wifi_slash,
                  size: 16,
                  color: colors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
