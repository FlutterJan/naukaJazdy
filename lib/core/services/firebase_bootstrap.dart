import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';

/// Bezpieczna fasada inicjalizacji Firebase z automatycznym fallbackiem
/// do lokalnego zapisu w testach lub przed wgraniem konfiguracji natywnej.
abstract final class FirebaseBootstrap {
  static bool? _availabilityOverrideForTesting;

  /// Zwraca `true`, gdy domyślna instancja Firebase została zainicjalizowana.
  static bool get isAvailable {
    final bool? override = _availabilityOverrideForTesting;
    if (override != null) {
      return override;
    }
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Nadpisuje dostępność Firebase na potrzeby testów jednostkowych.
  @visibleForTesting
  static void setAvailabilityOverrideForTesting(bool? value) {
    _availabilityOverrideForTesting = value;
  }

  /// Resetuje nadpisania testowe do stanu domyślnego.
  @visibleForTesting
  static void resetForTesting() {
    _availabilityOverrideForTesting = null;
  }

  /// Bezpiecznie inicjalizuje Firebase. Zwraca `false` zamiast rzucać wyjątek
  /// w testach widżetowych lub gdy brakuje `google-services.json` / `GoogleService-Info.plist`.
  static Future<bool> ensureInitializedSafe({
    FirebaseOptions? options,
  }) async {
    try {
      if (Firebase.apps.isNotEmpty) {
        return true;
      }
      await Firebase.initializeApp(options: options);
      return Firebase.apps.isNotEmpty;
    } catch (error) {
      AppLogger.instance.info(
        'FirebaseBootstrap',
        'Firebase niedostępny — fallback do lokalnego trybu offline: $error',
      );
      return false;
    }
  }
}
