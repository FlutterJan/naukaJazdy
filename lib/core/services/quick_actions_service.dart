import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:quick_actions/quick_actions.dart';

/// Callback przekazujący docelową trasę `GoRouter` wywołaną przez Quick Action.
typedef QuickActionRouteHandler = void Function(String route);

/// Funkcja przygotowująca wymagane repozytoria przed nawigacją z Quick Action.
typedef QuickActionDependencyPreparer = Future<void> Function(
  String shortcutType,
);

/// Sprawdza synchronicznie, czy zależności skrótu są już gotowe w pamięci.
typedef QuickActionDependencyChecker = bool Function(String shortcutType);

/// Abstrakcja kanału platformowego `quick_actions`, ułatwiająca testy bez natywnych kanałów.
abstract interface class QuickActionsGateway {
  /// Rejestruje callback odbierający skróty przy starcie na zimno i z tła.
  Future<void> initialize(QuickActionHandler handler);

  /// Publikuje listę dynamicznych skrótów ekranu głównego iOS/Android.
  Future<void> setShortcutItems(List<ShortcutItem> items);

  /// Czyści wszystkie skróty ekranu głównego.
  Future<void> clearShortcutItems();
}

/// Produkcyjna implementacja [QuickActionsGateway] delegująca do `package:quick_actions`.
class PluginQuickActionsGateway implements QuickActionsGateway {
  final QuickActions _quickActions;

  const PluginQuickActionsGateway([QuickActions? quickActions])
      : _quickActions = quickActions ?? const QuickActions();

  @override
  Future<void> initialize(QuickActionHandler handler) {
    return _quickActions.initialize(handler);
  }

  @override
  Future<void> setShortcutItems(List<ShortcutItem> items) {
    return _quickActions.setShortcutItems(items);
  }

  @override
  Future<void> clearShortcutItems() {
    return _quickActions.clearShortcutItems();
  }
}

class _NoOpQuickActionsGateway implements QuickActionsGateway {
  const _NoOpQuickActionsGateway();

  @override
  Future<void> initialize(QuickActionHandler handler) async {}

  @override
  Future<void> setShortcutItems(List<ShortcutItem> items) async {}

  @override
  Future<void> clearShortcutItems() async {}
}

/// Provider Riverpod udostępniający [QuickActionsService].
final quickActionsServiceProvider = Provider<QuickActionsService>((ref) {
  return QuickActionsService.instance;
});

/// Serwis zarządzający natywnymi skrótami ekranu głównego (iOS Haptic Touch /
/// Android App Shortcuts) oraz ich bezpieczną integracją z `GoRouter`.
class QuickActionsService {
  QuickActionsService._internal({
    QuickActionsGateway? gateway,
    QuickActionDependencyPreparer? prepareDependencies,
    QuickActionDependencyChecker? areDependenciesReady,
  })  : _gateway = gateway ?? _defaultGateway(),
        _prepareDependencies =
            prepareDependencies ?? _defaultPrepareDependencies,
        _areDependenciesReady =
            areDependenciesReady ?? _defaultAreDependenciesReady;

  /// Konstruktor izolowanej instancji przeznaczony do testów jednostkowych.
  @visibleForTesting
  QuickActionsService.detached({
    required QuickActionsGateway gateway,
    QuickActionDependencyPreparer? prepareDependencies,
    QuickActionDependencyChecker? areDependenciesReady,
  }) : this._internal(
          gateway: gateway,
          prepareDependencies: prepareDependencies,
          areDependenciesReady: areDependenciesReady ??
              (prepareDependencies != null
                  ? (_) => false
                  : _defaultAreDependenciesReady),
        );

  static QuickActionsService _instance = QuickActionsService._internal();
  static QuickActionsService get instance => _instance;

  /// Identyfikator skrótu otwierającego natychmiast nową symulację egzaminu WORD.
  static const String actionQuickExam = 'quick_exam_word';

  /// Identyfikator skrótu otwierającego sesję powtórki błędów / SM-2.
  static const String actionReviewMistakes = 'review_mistakes';

  /// Identyfikator skrótu otwierającego katalog znaków drogowych offline.
  static const String actionRoadSigns = 'road_signs';

  /// Nazwy ikon natywnych (iOS `Assets.xcassets/*.imageset`, Android `res/drawable/*.xml`).
  static const String iconQuickExam = 'ic_shortcut_exam';
  static const String iconReviewMistakes = 'ic_shortcut_review';
  static const String iconRoadSigns = 'ic_shortcut_signs';

  /// Docelowe trasy `GoRouter` odpowiadające poszczególnym skrótom.
  static const String routeQuickExam = '/exam/simulation/-1';
  static const String routeReviewMistakes =
      '/learn/saved/review-session?tab=mistakes';
  static const String routeRoadSigns = '/knowledge';

  static bool get _isFlutterTestEnvironment =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static bool get _isSupportedMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  static QuickActionsGateway _defaultGateway() {
    if (_isFlutterTestEnvironment || !_isSupportedMobilePlatform) {
      return const _NoOpQuickActionsGateway();
    }
    return const PluginQuickActionsGateway();
  }

  static bool _defaultAreDependenciesReady(String shortcutType) {
    return switch (shortcutType) {
      actionQuickExam || actionReviewMistakes =>
        QuestionRepository.instance.isInitialized &&
            ProgressRepository.instance.isInitialized,
      actionRoadSigns => RoadSignRepository.instance.isInitialized,
      _ => true,
    };
  }

  static Future<void> _defaultPrepareDependencies(String shortcutType) async {
    try {
      switch (shortcutType) {
        case actionQuickExam:
        case actionReviewMistakes:
          await Future.wait<void>(<Future<void>>[
            QuestionRepository.instance.ensureInitialized(),
            ProgressRepository.instance.ensureInitialized(),
          ]);
        case actionRoadSigns:
          await RoadSignRepository.instance.ensureInitialized();
      }
    } catch (error) {
      AppLogger.instance.warning(
        'QuickActions',
        'Preloading dependencies failed for $shortcutType',
        error: error,
      );
    }
  }

  /// Konfiguruje singleton w testach integracyjnych z podstawioną bramką platformową.
  @visibleForTesting
  static void configureForTest({
    required QuickActionsGateway gateway,
    QuickActionDependencyPreparer? prepareDependencies,
    QuickActionDependencyChecker? areDependenciesReady,
  }) {
    _instance = QuickActionsService._internal(
      gateway: gateway,
      prepareDependencies: prepareDependencies,
      areDependenciesReady: areDependenciesReady ??
          (prepareDependencies != null
              ? (_) => false
              : _defaultAreDependenciesReady),
    );
  }

  /// Przywraca domyślną instancję singletona po zakończeniu testu.
  @visibleForTesting
  static void resetForTest() {
    _instance = QuickActionsService._internal();
  }

  final QuickActionsGateway _gateway;
  final QuickActionDependencyPreparer _prepareDependencies;
  final QuickActionDependencyChecker _areDependenciesReady;

  bool _initialized = false;
  bool _shortcutsPublished = false;
  AppLanguage? _lastSyncedLanguage;
  String? _pendingShortcutType;
  QuickActionRouteHandler? _routeHandler;
  int _dispatchEpoch = 0;

  bool get isInitialized => _initialized;
  String? get pendingShortcutType => _pendingShortcutType;
  String? get pendingLaunchRoute => _pendingShortcutType == null
      ? null
      : resolveRouteForShortcut(_pendingShortcutType!);

  /// Mapuje identyfikator skrótu [shortcutType] na docelową trasę `GoRouter`.
  static String? resolveRouteForShortcut(String shortcutType) {
    return switch (shortcutType) {
      actionQuickExam => routeQuickExam,
      actionReviewMistakes => routeReviewMistakes,
      actionRoadSigns => routeRoadSigns,
      _ => null,
    };
  }

  /// Sprawdza, czy trasa pochodzi ze wspieranego skrótu Quick Actions.
  static bool isSupportedRoute(String route) {
    final Uri? uri = Uri.tryParse(route);
    if (uri == null) return false;
    return uri.path == '/exam/simulation/-1' ||
        uri.path == '/learn/saved/review-session' ||
        uri.path == '/learn/saved' ||
        uri.path == '/knowledge';
  }

  /// Buduje zlokalizowaną listę 3 skrótów ekranu głównego zgodnie z aktualnym językiem UI.
  static List<ShortcutItem> buildDefaultShortcutItems() {
    return <ShortcutItem>[
      ShortcutItem(
        type: actionQuickExam,
        localizedTitle: T.t('Szybki Egzamin WORD'),
        localizedSubtitle: T.t('Nowa symulacja egzaminu WORD'),
        icon: iconQuickExam,
      ),
      ShortcutItem(
        type: actionReviewMistakes,
        localizedTitle: T.t('Powtórka Błędów'),
        localizedSubtitle: T.t('Błędne pytania i powtórki SM-2'),
        icon: iconReviewMistakes,
      ),
      ShortcutItem(
        type: actionRoadSigns,
        localizedTitle: T.t('Znaki Drogowe'),
        localizedSubtitle: T.t('Katalog znaków drogowych offline'),
        icon: iconRoadSigns,
      ),
    ];
  }

  /// Inicjalizuje kanał `quick_actions` i rejestruje domyślne skróty ekranu głównego.
  Future<void> initialize({AppLanguage? language}) async {
    if (_initialized) {
      await syncShortcutItems(language: language);
      return;
    }

    _initialized = true;
    try {
      await _gateway.initialize(_handleShortcutTriggered);
      AppLogger.instance.info('QuickActions', 'Initialized quick actions channel');
    } catch (error) {
      AppLogger.instance.warning(
        'QuickActions',
        'Channel initialize failed',
        error: error,
      );
    }

    await syncShortcutItems(language: language, force: true);
  }

  /// Aktualizuje tytuły i podtytuły skrótów po zmianie języka aplikacji.
  Future<void> syncShortcutItems({
    AppLanguage? language,
    bool force = false,
  }) async {
    if (!_initialized) return;

    if (language != null) {
      T.syncFromLanguage(language);
    }
    final AppLanguage effectiveLanguage =
        language ?? AppLanguage.fromIndex(T.aktualnyJezyk);

    if (!force &&
        _shortcutsPublished &&
        _lastSyncedLanguage == effectiveLanguage) {
      return;
    }

    try {
      await _gateway.setShortcutItems(buildDefaultShortcutItems());
      _shortcutsPublished = true;
      _lastSyncedLanguage = effectiveLanguage;
    } catch (error) {
      AppLogger.instance.warning(
        'QuickActions',
        'Failed to publish shortcut items',
        error: error,
      );
    }
  }

  /// Rejestruje aktywny handler nawigacji `GoRouter` podpięty do cyklu życia [MyApp].
  void setRouteHandler(QuickActionRouteHandler? handler) {
    _routeHandler = handler;
  }

  /// Realizuje ewentualny skrót przechwycony podczas zimnego startu aplikacji.
  Future<bool> dispatchPendingShortcut() async {
    final String? shortcutType = _pendingShortcutType;
    if (shortcutType == null) return false;
    _pendingShortcutType = null;
    return _dispatchShortcut(shortcutType);
  }

  void _handleShortcutTriggered(String shortcutType) {
    unawaited(_dispatchShortcut(shortcutType));
  }

  Future<bool> _dispatchShortcut(String shortcutType) async {
    final String? route = resolveRouteForShortcut(shortcutType);
    if (route == null) {
      AppLogger.instance.warning(
        'QuickActions',
        'Ignored unknown quick action type: $shortcutType',
      );
      return false;
    }

    final int epoch = ++_dispatchEpoch;
    AppLogger.instance.info(
      'QuickActions',
      'Quick action received: $shortcutType -> $route',
    );

    if (_routeHandler == null) {
      _pendingShortcutType = shortcutType;
      // Rozgrzej dane równolegle podczas startu aplikacji na zimno.
      if (!_areDependenciesReady(shortcutType)) {
        unawaited(_prepareDependencies(shortcutType));
      }
      return false;
    }

    if (!_areDependenciesReady(shortcutType)) {
      await _prepareDependencies(shortcutType);
      if (epoch != _dispatchEpoch) {
        return false;
      }
    }

    final QuickActionRouteHandler? activeHandler = _routeHandler;
    if (activeHandler == null) {
      _pendingShortcutType = shortcutType;
      return false;
    }

    activeHandler(route);
    return true;
  }
}
