import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Zestaw parametrów operacyjnych aplikacji pobieranych z Firebase Remote Config
/// z bezpiecznym cache offline w `SharedPreferences` i wartościami domyślnymi.
@immutable
class PlatformRemoteConfigSnapshot {
  final String mediaCdnPrimaryUrl;
  final String mediaCdnFallbackUrl;
  final bool enableB2bDemoPreview;
  final String revenueCatPublicApiKeyIos;
  final String revenueCatPublicApiKeyAndroid;

  const PlatformRemoteConfigSnapshot({
    this.mediaCdnPrimaryUrl = '',
    this.mediaCdnFallbackUrl = '',
    this.enableB2bDemoPreview = false,
    this.revenueCatPublicApiKeyIos = '',
    this.revenueCatPublicApiKeyAndroid = '',
  });

  PlatformRemoteConfigSnapshot copyWith({
    String? mediaCdnPrimaryUrl,
    String? mediaCdnFallbackUrl,
    bool? enableB2bDemoPreview,
    String? revenueCatPublicApiKeyIos,
    String? revenueCatPublicApiKeyAndroid,
  }) {
    return PlatformRemoteConfigSnapshot(
      mediaCdnPrimaryUrl: mediaCdnPrimaryUrl ?? this.mediaCdnPrimaryUrl,
      mediaCdnFallbackUrl: mediaCdnFallbackUrl ?? this.mediaCdnFallbackUrl,
      enableB2bDemoPreview: enableB2bDemoPreview ?? this.enableB2bDemoPreview,
      revenueCatPublicApiKeyIos:
          revenueCatPublicApiKeyIos ?? this.revenueCatPublicApiKeyIos,
      revenueCatPublicApiKeyAndroid:
          revenueCatPublicApiKeyAndroid ?? this.revenueCatPublicApiKeyAndroid,
    );
  }
}

/// Serwis zarządzający parametrami **Firebase Remote Config**
/// (`media_cdn_primary_url`, `media_cdn_fallback_url`, `enable_b2b_demo_preview`,
/// `revenuecat_public_api_key_ios`, `revenuecat_public_api_key_android`).
class PlatformRemoteConfigService extends ChangeNotifier {
  static const String keyMediaCdnPrimaryUrl = 'media_cdn_primary_url';
  static const String keyMediaCdnFallbackUrl = 'media_cdn_fallback_url';
  static const String keyEnableB2bDemoPreview = 'enable_b2b_demo_preview';
  static const String keyRevenueCatIosApiKey = 'revenuecat_public_api_key_ios';
  static const String keyRevenueCatAndroidApiKey =
      'revenuecat_public_api_key_android';

  static const String _prefsMediaPrimary = 'remote_cfg_media_cdn_primary_v1';
  static const String _prefsMediaFallback = 'remote_cfg_media_cdn_fallback_v1';
  static const String _prefsEnableB2bDemo = 'remote_cfg_enable_b2b_demo_v1';

  static final PlatformRemoteConfigService instance =
      PlatformRemoteConfigService._();

  PlatformRemoteConfigService._();

  PlatformRemoteConfigSnapshot _current = const PlatformRemoteConfigSnapshot();
  bool _initialized = false;

  PlatformRemoteConfigSnapshot get current => _current;
  String get mediaCdnPrimaryUrl => _current.mediaCdnPrimaryUrl;
  String get mediaCdnFallbackUrl => _current.mediaCdnFallbackUrl;
  bool get enableB2bDemoPreview => _current.enableB2bDemoPreview;
  String get revenueCatPublicApiKeyIos => _current.revenueCatPublicApiKeyIos;
  String get revenueCatPublicApiKeyAndroid =>
      _current.revenueCatPublicApiKeyAndroid;
  bool get isInitialized => _initialized;

  /// Wczytuje zapisane lokalnie wartości Remote Config bez odpytywania sieci.
  void loadFromPrefs(SharedPreferences prefs) {
    final String primary =
        (prefs.getString(_prefsMediaPrimary) ?? '').trim();
    final String fallback =
        (prefs.getString(_prefsMediaFallback) ?? '').trim();
    final bool demoPreview = prefs.getBool(_prefsEnableB2bDemo) ?? false;

    _current = _current.copyWith(
      mediaCdnPrimaryUrl: primary,
      mediaCdnFallbackUrl: fallback,
      enableB2bDemoPreview: demoPreview,
    );
  }

  /// Inicjalizuje i pobiera konfigurację z Firebase Remote Config (gdy dostępny)
  /// z bezpiecznym fallbackiem do cache offline i wartości domyślnych.
  Future<PlatformRemoteConfigSnapshot> initialize({
    SharedPreferences? prefs,
    FirebaseRemoteConfig? remoteConfigOverride,
  }) async {
    if (prefs != null) {
      loadFromPrefs(prefs);
    }

    final FirebaseRemoteConfig? remoteConfig =
        remoteConfigOverride ?? _resolveRemoteConfigOrNull();
    if (remoteConfig == null) {
      _initialized = true;
      return _current;
    }

    try {
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 8),
          minimumFetchInterval:
              kDebugMode ? const Duration(minutes: 5) : const Duration(hours: 6),
        ),
      );
      await remoteConfig.setDefaults(<String, Object>{
        keyMediaCdnPrimaryUrl: '',
        keyMediaCdnFallbackUrl: '',
        keyEnableB2bDemoPreview: false,
        keyRevenueCatIosApiKey: '',
        keyRevenueCatAndroidApiKey: '',
      });
      await remoteConfig.fetchAndActivate();

      final String nextPrimary =
          remoteConfig.getString(keyMediaCdnPrimaryUrl).trim();
      final String nextFallback =
          remoteConfig.getString(keyMediaCdnFallbackUrl).trim();
      final bool nextDemoPreview =
          remoteConfig.getBool(keyEnableB2bDemoPreview);
      final String nextRcIos =
          remoteConfig.getString(keyRevenueCatIosApiKey).trim();
      final String nextRcAndroid =
          remoteConfig.getString(keyRevenueCatAndroidApiKey).trim();

      _current = PlatformRemoteConfigSnapshot(
        mediaCdnPrimaryUrl: nextPrimary,
        mediaCdnFallbackUrl: nextFallback,
        enableB2bDemoPreview: nextDemoPreview,
        revenueCatPublicApiKeyIos: nextRcIos,
        revenueCatPublicApiKeyAndroid: nextRcAndroid,
      );

      if (prefs != null) {
        await prefs.setString(_prefsMediaPrimary, nextPrimary);
        await prefs.setString(_prefsMediaFallback, nextFallback);
        await prefs.setBool(_prefsEnableB2bDemo, nextDemoPreview);
      }
      _initialized = true;
      notifyListeners();
    } catch (error) {
      AppLogger.instance.info(
        'PlatformRemoteConfigService',
        'Fallback do lokalnego cache Remote Config: $error',
      );
      _initialized = true;
    }
    return _current;
  }

  FirebaseRemoteConfig? _resolveRemoteConfigOrNull() {
    if (!FirebaseBootstrap.isAvailable ||
        !FirebaseBootstrap.hasInitializedDefaultApp) {
      return null;
    }
    try {
      return FirebaseRemoteConfig.instance;
    } catch (_) {
      return null;
    }
  }

  /// Nadpisuje migawkę Remote Config wyłącznie w testach automatycznych.
  @visibleForTesting
  void configureForTesting({
    String? mediaCdnPrimaryUrl,
    String? mediaCdnFallbackUrl,
    bool? enableB2bDemoPreview,
    String? revenueCatPublicApiKeyIos,
    String? revenueCatPublicApiKeyAndroid,
  }) {
    _current = _current.copyWith(
      mediaCdnPrimaryUrl: mediaCdnPrimaryUrl,
      mediaCdnFallbackUrl: mediaCdnFallbackUrl,
      enableB2bDemoPreview: enableB2bDemoPreview,
      revenueCatPublicApiKeyIos: revenueCatPublicApiKeyIos,
      revenueCatPublicApiKeyAndroid: revenueCatPublicApiKeyAndroid,
    );
    _initialized = true;
    notifyListeners();
  }

  /// Przywraca domyślny stan produkcyjny po zakończeniu testu.
  @visibleForTesting
  void resetForTesting() {
    _current = const PlatformRemoteConfigSnapshot();
    _initialized = false;
    notifyListeners();
  }
}
