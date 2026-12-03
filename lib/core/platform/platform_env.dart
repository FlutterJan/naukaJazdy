import 'package:flutter/foundation.dart';

import 'platform_env_web.dart'
    if (dart.library.io) 'platform_env_io.dart' as impl;

/// Zestaw opcjonalnych nadpisań środowiska na potrzeby testów jednostkowych.
@immutable
class PlatformEnvOverrides {
  final bool? isWeb;
  final bool? isIOS;
  final bool? isAndroid;
  final bool? isMacOS;
  final bool? isWindows;
  final bool? isLinux;
  final bool? isDesktopBrowser;
  final bool? isFlutterTest;
  final String? operatingSystem;
  final String? operatingSystemVersion;
  final String? pathSeparator;

  const PlatformEnvOverrides({
    this.isWeb,
    this.isIOS,
    this.isAndroid,
    this.isMacOS,
    this.isWindows,
    this.isLinux,
    this.isDesktopBrowser,
    this.isFlutterTest,
    this.operatingSystem,
    this.operatingSystemVersion,
    this.pathSeparator,
  });
}

/// Wieloplatformowa fasada środowiska uruchomieniowego (`Web` / `iOS` / `Android` / `Desktop` / `Test`).
///
/// Eliminuje bezpośrednie odwołania do `dart:io` (`Platform.*`) w kodzie aplikacji,
/// umożliwiając bezbłędną kompilację i działanie w `Flutter Web` oraz deterministyczne testy.
abstract final class PlatformEnv {
  static PlatformEnvOverrides? _overrides;

  @visibleForTesting
  static void setOverridesForTesting(PlatformEnvOverrides? overrides) {
    _overrides = overrides;
  }

  @visibleForTesting
  static void resetOverridesForTesting() {
    _overrides = null;
  }

  /// `true`, gdy aplikacja działa w przeglądarce (`Flutter Web`).
  static bool get isWeb => _overrides?.isWeb ?? impl.isWeb;

  /// `true`, gdy aplikacja działa natywnie na iOS.
  static bool get isIOS => _overrides?.isIOS ?? impl.isIOS;

  /// `true`, gdy aplikacja działa natywnie na Androidzie.
  static bool get isAndroid => _overrides?.isAndroid ?? impl.isAndroid;

  /// `true`, gdy aplikacja działa natywnie na macOS.
  static bool get isMacOS => _overrides?.isMacOS ?? impl.isMacOS;

  /// `true`, gdy aplikacja działa natywnie na Windowsie.
  static bool get isWindows => _overrides?.isWindows ?? impl.isWindows;

  /// `true`, gdy aplikacja działa natywnie na Linuksie.
  static bool get isLinux => _overrides?.isLinux ?? impl.isLinux;

  /// `true`, gdy aplikacja działa w przeglądarce na komputerze (macOS / Windows / Linux).
  static bool get isDesktopBrowser =>
      _overrides?.isDesktopBrowser ?? impl.isDesktopBrowser;

  /// `true`, gdy kod wykonuje się w środowisku `flutter test`.
  static bool get isFlutterTest =>
      _overrides?.isFlutterTest ?? impl.isFlutterTest;

  /// Nazwa systemu operacyjnego (`'web'` w przeglądarce).
  static String get operatingSystem =>
      _overrides?.operatingSystem ?? impl.operatingSystem;

  /// Wersja systemu operacyjnego (`'browser'` w przeglądarce).
  static String get operatingSystemVersion =>
      _overrides?.operatingSystemVersion ?? impl.operatingSystemVersion;

  /// Separator ścieżek odpowiedni dla bieżącej platformy (`'/'` w przeglądarce).
  static String get pathSeparator =>
      _overrides?.pathSeparator ?? impl.pathSeparator;

  /// Bezpieczny odczyt zmiennej środowiskowej (`null` w przeglądarce).
  static String? environmentVariable(String name) =>
      impl.environmentVariable(name);

  /// `true`, gdy błąd jest natywnym wyjątkiem gniazda sieciowego (`SocketException`).
  static bool isSocketException(Object error) => impl.isSocketException(error);
}
