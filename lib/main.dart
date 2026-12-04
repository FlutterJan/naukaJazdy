import 'dart:async';
import 'dart:ui' show FlutterView;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/connectivity_service.dart';
import 'package:nauka_jazdy/core/services/data_migration_service.dart';
import 'package:nauka_jazdy/core/services/database_startup_self_check_service.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/core/services/platform_remote_config_service.dart';
import 'package:nauka_jazdy/core/services/quick_actions_service.dart';
import 'package:nauka_jazdy/core/services/review_prompt_service.dart';
import 'package:nauka_jazdy/core/theme/adaptive_layout.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/shared/widgets/app_error_fallback.dart';
import 'package:nauka_jazdy/shared/widgets/offline_status_banner.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Konfiguruje globalne przechwytywanie błędów Fluttera, nieobsłużonych wyjątków
/// asynchronicznych oraz przyjazny widget zastępczy zamiast ekranu błędu debug.
void configureGlobalErrorHandling({
  AppLogger? logger,
  void Function(FlutterErrorDetails)? fallbackPresentError,
}) {
  final activeLogger = logger ?? AppLogger.instance;

  FlutterError.onError = (FlutterErrorDetails details) {
    activeLogger.error(
      details.library ?? 'FlutterError',
      details.exception,
      stackTrace: details.stack,
      message: details.context?.toDescription(),
    );
    if (fallbackPresentError != null) {
      fallbackPresentError(details);
    } else if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    activeLogger.fatal(
      'PlatformDispatcher',
      error,
      stackTrace: stack,
    );
    return true;
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return AppFriendlyErrorWidget(details: details);
  };
}

/// Ustawia dozwolone orientacje ekranu adaptacyjnie:
/// na tabletach / iPadzie (`shortestSide >= 600`) oraz w trybie desktopowym
/// zezwala na tryb poziomy i Split View, a na smartfonach zachowuje pion.
Future<void> configurePreferredOrientations({
  Size? logicalDisplaySize,
}) async {
  Size resolvedSize = logicalDisplaySize ?? Size.zero;
  if (logicalDisplaySize == null) {
    final Iterable<FlutterView> views =
        WidgetsBinding.instance.platformDispatcher.views;
    if (views.isNotEmpty) {
      final FlutterView view = views.first;
      final double dpr = view.display.devicePixelRatio > 0
          ? view.display.devicePixelRatio
          : 1.0;
      resolvedSize = view.display.size / dpr;
    }
  }
  await SystemChrome.setPreferredOrientations(
    AdaptiveLayout.preferredOrientationsForDisplaySize(resolvedSize),
  );
}

/// Konfiguruje limity pamięci podręcznej obrazów (100 MB / 200 pozycji), chroniąc
/// starsze urządzenia przed ubiciem procesu (OOM Kill) podczas szybkiego przewijania.
void configureImageCacheLimits() {
  PaintingBinding.instance.imageCache
    ..maximumSizeBytes = 100 << 20
    ..maximumSize = 200;
}

Future<void> main() async {
  // Wymagane, aby móc wywołać SystemChrome oraz odczyt ustawień przed runApp.
  WidgetsFlutterBinding.ensureInitialized();
  configureImageCacheLimits();
  configureGlobalErrorHandling();
  AppLogger.instance.info('AppBoot', 'App initialized');
  await FirebaseBootstrap.ensureInitializedSafe();

  final prefs = await SharedPreferences.getInstance();
  await DatabaseStartupSelfCheckService.verifyAndHeal(prefs);
  await DataMigrationService.instance.migrateIfNeeded(prefs: prefs);
  await ReviewPromptService.instance.recordAppSession(prefs: prefs);
  PlatformLegalConfigService.instance.loadFromPrefs(prefs);
  unawaited(PlatformLegalConfigService.instance.load(prefs: prefs));
  await PlatformRemoteConfigService.instance.initialize(prefs: prefs);
  SubscriptionService.instance.configure(
    prefs: prefs,
    gateway: createDefaultSubscriptionBillingGateway(prefs: prefs),
  );
  unawaited(
    SubscriptionService.instance.configureRevenueCatFromRemoteConfig(
      iosApiKey: PlatformRemoteConfigService.instance.revenueCatPublicApiKeyIos,
      androidApiKey:
          PlatformRemoteConfigService.instance.revenueCatPublicApiKeyAndroid,
    ),
  );
  unawaited(SubscriptionService.instance.refreshOfferings());
  unawaited(SubscriptionService.instance.syncEntitlementsFromStore());
  OfflineMediaManager.instance.syncFromPrefs(prefs);
  unawaited(OfflineMediaManager.instance.initialize());
  unawaited(ConnectivityService.instance.initialize());
  OskCloudAuthService.instance.syncFromPrefs(prefs);
  unawaited(_initializeCloudAuthAndSync(prefs));
  await NotificationService.instance.initialize(prefs: prefs);
  final initialSettings = AppSettingsState.fromSharedPreferences(prefs);
  if (initialSettings.notificationsEnabled) {
    unawaited(
      NotificationService.instance.syncSchedules(
        settings: initialSettings,
        prefs: prefs,
      ),
    );
  }

  final AppLanguage bootLanguage =
      AppSettingsState.fromSharedPreferences(prefs).language;
  await QuickActionsService.instance.initialize(language: bootLanguage);

  // Adaptacyjna konfiguracja orientacji (tablety / iPad w trybie poziomym i Split View).
  await configurePreferredOrientations();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MyApp(),
    ),
  );
}

Future<void> _initializeCloudAuthAndSync(SharedPreferences prefs) async {
  await OskCloudAuthService.instance.ensureInitialized(prefs: prefs);
  await OskCloudSyncService.instance.syncNow();
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  bool _isFirstFrameRendered = false;
  String? _deferredQuickActionRoute;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.setRouteHandler(_handleNotificationRoute);
    final String? pendingLaunchRoute =
        NotificationService.instance.consumePendingLaunchRoute();
    if (pendingLaunchRoute != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleNotificationRoute(pendingLaunchRoute);
      });
    }

    QuickActionsService.instance.setRouteHandler(_handleQuickActionRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _isFirstFrameRendered = true;
      final String? deferred = _deferredQuickActionRoute;
      if (deferred != null) {
        _deferredQuickActionRoute = null;
        _navigateToQuickActionRoute(deferred);
      } else {
        unawaited(QuickActionsService.instance.dispatchPendingShortcut());
      }
    });
  }

  @override
  void dispose() {
    QuickActionsService.instance.setRouteHandler(null);
    NotificationService.instance.setRouteHandler(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _handleQuickActionRoute(String route) {
    if (!mounted || !QuickActionsService.isSupportedRoute(route)) return;
    if (!_isFirstFrameRendered ||
        SchedulerBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks) {
      _deferredQuickActionRoute = route;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final String? queued = _deferredQuickActionRoute;
        if (queued != null) {
          _deferredQuickActionRoute = null;
          _navigateToQuickActionRoute(queued);
        }
      });
      return;
    }
    _navigateToQuickActionRoute(route);
  }

  void _navigateToQuickActionRoute(String route) {
    if (!mounted) return;
    try {
      final router = ref.read(appRouterProvider);
      final String currentPath = router.routeInformationProvider.value.uri.path;
      if (route == QuickActionsService.routeQuickExam &&
          currentPath == '/exam/simulation/-1') {
        // Wymusza utworzenie nowej symulacji WORD także wtedy, gdy egzamin był już otwarty.
        router.go(
          '/exam/simulation/-1?launch=${DateTime.now().microsecondsSinceEpoch}',
        );
        return;
      }
      router.go(route);
    } catch (_) {
      // Ignorujemy wywołanie przed gotowością routera.
    }
  }

  void _handleNotificationRoute(String route) {
    if (!mounted) return;
    if (route != '/learn' && route != '/exam' && route != '/dashboard') {
      return;
    }
    try {
      ref.read(appRouterProvider).go(route);
    } catch (_) {
      // Ignorujemy wywołanie przed gotowością routera.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_resyncNotificationsOnResume());
      unawaited(SubscriptionService.instance.syncEntitlementsFromStore());
    }
  }

  Future<void> _resyncNotificationsOnResume() async {
    final service = NotificationService.instance;
    if (!service.isInitialized) return;
    final bool? granted = await service.areSystemPermissionsGranted();
    if (!mounted) return;
    final settings = ref.read(appSettingsProvider);
    if (granted == false && settings.notificationsEnabled) {
      await ref.read(appSettingsProvider.notifier).setNotificationsEnabled(false);
      return;
    }
    if (settings.notificationsEnabled) {
      await service.syncSchedules(
        settings: settings,
        prefs: ref.read(sharedPreferencesProvider),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLanguage language = ref.watch(
      appSettingsProvider.select((s) => s.language),
    );
    final ThemeMode themeMode = ref.watch(
      appSettingsProvider.select((s) => s.themeMode),
    );
    final router = ref.watch(appRouterProvider);
    T.syncFromLanguage(language);
    unawaited(
      QuickActionsService.instance.syncShortcutItems(
        language: language,
      ),
    );

    return MaterialApp.router(
      title: 'Nauka Jazdy - testy i wiedza',
      routerConfig: router,
      builder: (context, child) {
        final brightness = Theme.of(context).brightness;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.systemOverlayStyleFor(brightness),
          child: GlobalCommandPaletteShortcutScope(
            navigatorContextResolver: () => rootNavigatorKey.currentContext,
            child: ConnectivityBannerShell(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
    );
  }
}
