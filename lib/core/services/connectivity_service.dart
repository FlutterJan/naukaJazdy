import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';

typedef ConnectivityChecker = Future<List<ConnectivityResult>> Function();

/// Niemodyfikowalny stan łączności sieciowej urządzenia.
@immutable
class ConnectivityState {
  final bool isInitialized;
  final bool isOffline;
  final List<ConnectivityResult> results;

  const ConnectivityState({
    this.isInitialized = false,
    this.isOffline = false,
    this.results = const <ConnectivityResult>[ConnectivityResult.wifi],
  });

  bool get isOnline => !isOffline;

  ConnectivityState copyWith({
    bool? isInitialized,
    bool? isOffline,
    List<ConnectivityResult>? results,
  }) {
    return ConnectivityState(
      isInitialized: isInitialized ?? this.isInitialized,
      isOffline: isOffline ?? this.isOffline,
      results: results ?? this.results,
    );
  }
}

/// Provider udostępniający serwis [ConnectivityService].
final connectivityServiceProvider = Provider<ConnectivityService>(
  (ref) => ConnectivityService.instance,
);

/// Główny provider Riverpod obserwujący bieżący stan internetu (`online` vs `offline`).
final connectivityProvider =
    NotifierProvider<ConnectivityNotifier, ConnectivityState>(
  ConnectivityNotifier.new,
);

/// Notifier synchronizujący stan [ConnectivityService] z drzewem widgetów.
class ConnectivityNotifier extends Notifier<ConnectivityState> {
  late ConnectivityService _service;

  void _onServiceChanged() {
    if (!ref.mounted) return;
    state = _service.state;
  }

  @override
  ConnectivityState build() {
    _service = ref.watch(connectivityServiceProvider);
    _service.addListener(_onServiceChanged);
    ref.onDispose(() {
      _service.removeListener(_onServiceChanged);
    });

    Future<void>.microtask(_service.initialize);
    return _service.state;
  }

  /// Ręcznie wymusza natychmiastowe ponowne sprawdzenie połączenia z siecią.
  Future<bool> refresh() => _service.checkOnlineNow();
}

/// Warstwa monitorowania łączności internetowej oparta o `connectivity_plus`.
///
/// Bezpiecznie obsługuje środowiska testowe i brak kanałów natywnych
/// (domyślnie zakłada stan online, dopóki platforma nie zgłosi `ConnectivityResult.none`).
class ConnectivityService extends ChangeNotifier {
  static final ConnectivityService instance = ConnectivityService._internal();

  ConnectivityService._internal()
      : _checker = null,
        _streamOverride = null;

  /// Izolowany konstruktor testowy umożliwiający wstrzyknięcie strumienia zdarzeń sieciowych.
  @visibleForTesting
  ConnectivityService.detached({
    ConnectivityChecker? checkConnectivity,
    Stream<List<ConnectivityResult>>? onConnectivityChanged,
  })  : _checker = checkConnectivity,
        _streamOverride = onConnectivityChanged;

  final ConnectivityChecker? _checker;
  final Stream<List<ConnectivityResult>>? _streamOverride;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Future<void>? _initFuture;
  bool _hasTestOverride = false;
  bool _disposed = false;

  ConnectivityState _state = const ConnectivityState();

  /// Aktualny stan łączności urządzenia.
  ConnectivityState get state => _state;

  /// Czy urządzenie jest aktualnie pozbawione dostępu do sieci.
  bool get isOffline => _state.isOffline;

  /// Czy urządzenie posiada aktywny interfejs sieciowy (`Wi-Fi`, `mobile`, `ethernet`, itp.).
  bool get isOnline => _state.isOnline;

  /// Rozstrzyga, czy lista wyników `connectivity_plus` oznacza brak sieci.
  static bool isOfflineResults(List<ConnectivityResult> results) {
    return results.isEmpty ||
        results.every((result) => result == ConnectivityResult.none);
  }

  /// Jednorazowo inicjalizuje sprawdzanie i nasłuch zmian stanu sieci.
  Future<void> initialize() {
    return _initFuture ??= _performInitialize();
  }

  Future<void> _performInitialize() async {
    _attachStreamIfNeeded();
    if (_hasTestOverride) {
      if (!_state.isInitialized) {
        _state = _state.copyWith(isInitialized: true);
        _safeNotify();
      }
      return;
    }
    await checkOnlineNow();
  }

  bool get _skipNativeChannel =>
      _checker == null &&
      _streamOverride == null &&
      PlatformEnv.isFlutterTest;

  void _attachStreamIfNeeded() {
    if (_subscription != null || _disposed || _skipNativeChannel) return;

    try {
      final Stream<List<ConnectivityResult>> stream =
          _streamOverride ?? Connectivity().onConnectivityChanged;
      _subscription = stream.listen(
        (results) {
          if (_hasTestOverride || _disposed) return;
          _applyResults(results);
        },
        onError: (_, __) {},
        cancelOnError: false,
      );
    } catch (_) {
      // Brak kanału natywnego w testach jednostkowych — pozostajemy w stanie kontrolowanym.
    }
  }

  /// Sprawdza bieżący status internetu i aktualizuje stan serwisu.
  Future<bool> checkOnlineNow() async {
    _attachStreamIfNeeded();
    if (_hasTestOverride) {
      return _state.isOnline;
    }
    if (_skipNativeChannel) {
      if (!_state.isInitialized) {
        _state = _state.copyWith(isInitialized: true);
        _safeNotify();
      }
      return _state.isOnline;
    }

    try {
      final List<ConnectivityResult> results = _checker != null
          ? await _checker()
          : await Connectivity().checkConnectivity();
      _applyResults(results);
    } catch (_) {
      if (!_state.isInitialized) {
        _state = _state.copyWith(isInitialized: true);
        _safeNotify();
      }
    }
    return _state.isOnline;
  }

  void _applyResults(List<ConnectivityResult> results) {
    final List<ConnectivityResult> normalized =
        List<ConnectivityResult>.unmodifiable(
      results.isEmpty
          ? const <ConnectivityResult>[ConnectivityResult.none]
          : results,
    );
    final bool nextOffline = isOfflineResults(normalized);
    final bool changed = !_state.isInitialized ||
        _state.isOffline != nextOffline ||
        !listEquals(_state.results, normalized);

    if (!changed) return;
    _state = ConnectivityState(
      isInitialized: true,
      isOffline: nextOffline,
      results: normalized,
    );
    _safeNotify();
  }

  /// Pozwala testom widgetowym zasymulować natychmiastową zmianę łączności.
  @visibleForTesting
  void setResultsForTest(List<ConnectivityResult> results) {
    _hasTestOverride = true;
    _applyResults(results);
  }

  /// Przywraca stan początkowy singletona po testach.
  @visibleForTesting
  Future<void> resetForTest() async {
    _hasTestOverride = false;
    _initFuture = null;
    await _subscription?.cancel();
    _subscription = null;
    _state = const ConnectivityState();
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    _subscription = null;
    super.dispose();
  }
}
