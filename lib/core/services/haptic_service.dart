import 'package:flutter/services.dart';

/// Centralny serwis haptyczny aplikacji opakowujący [HapticFeedback].
///
/// Respektuje globalne ustawienie `hapticsEnabled` z `appSettingsProvider`
/// i bezpiecznie pomija wywołania na platformach nieobsługujących wibracji.
abstract final class HapticService {
  static bool _enabled = true;

  /// Czy wibracje haptyczne są aktualnie włączone w ustawieniach użytkownika.
  static bool get isEnabled => _enabled;

  /// Synchronizuje stan włącznika haptyki ze stanem globalnych ustawień.
  static void syncEnabled(bool enabled) {
    _enabled = enabled;
  }

  /// Lekki impuls — przy kliknięciu kafelka lub wyborze odpowiedzi.
  static Future<void> lightImpact() => _trigger(HapticFeedback.lightImpact);

  /// Średni impuls — przy poprawnej odpowiedzi lub zapisaniu pytania do ulubionych.
  static Future<void> mediumImpact() => _trigger(HapticFeedback.mediumImpact);

  /// Mocny impuls — przy błędnej odpowiedzi lub krytycznym ostrzeżeniu.
  static Future<void> heavyImpact() => _trigger(HapticFeedback.heavyImpact);

  /// Wibracja systemowa — przy błędzie lub upłynięciu czasu na odpowiedź.
  static Future<void> vibrate() => _trigger(HapticFeedback.vibrate);

  /// Krótki klik wyboru — przy przełączaniu kategorii prawa jazdy lub języka.
  static Future<void> selectionClick() =>
      _trigger(HapticFeedback.selectionClick);

  static Future<void> _trigger(Future<void> Function() feedback) async {
    if (!_enabled) return;
    try {
      await feedback();
    } catch (_) {
      // Ignorujemy brak wsparcia kanału haptycznego na platformach desktop/web.
    }
  }
}

