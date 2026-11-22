import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';

/// Funkcja dostarczająca bieżący czas (wstrzykiwalna w testach).
typedef OskStudyClock = DateTime Function();

/// Typ interakcji kursanta resetujący licznik bezczynności.
enum OskStudyActivityType {
  mouseMove,
  scroll,
  tapOrClick,
  keyPress,
  ttsPlayback,
  manualResume,
}

/// Powód automatycznego wstrzymania naliczania czasu nauki.
enum OskStudyPauseReason {
  /// Brak aktywności kursanta przez ponad 90 sekund.
  inactivity,

  /// Aplikacja lub karta przeglądarki przeszła w tło (`paused` / `hidden`).
  appBackgrounded,
}

/// Niezmienny obraz stanu zegara i nadzoru aktywności nauki OSK.
@immutable
class OskStudyTimerState {
  final int? activeModuleNumber;
  final String? activeSlideId;
  final int slideMinimumReadSeconds;
  final Duration slideElapsed;
  final Duration idleElapsed;
  final Duration idleTimeout;
  final Duration activeSessionDuration;
  final bool isSlideInitiallyCompleted;
  final bool isSlideCompleted;
  final bool isTtsPlaying;
  final bool isAppInBackground;
  final OskStudyPauseReason? pauseReason;
  final DateTime? lastActivityAt;

  const OskStudyTimerState({
    this.activeModuleNumber,
    this.activeSlideId,
    this.slideMinimumReadSeconds = 0,
    this.slideElapsed = Duration.zero,
    this.idleElapsed = Duration.zero,
    this.idleTimeout = OskStudyTimerService.defaultIdleTimeout,
    this.activeSessionDuration = Duration.zero,
    this.isSlideInitiallyCompleted = false,
    this.isSlideCompleted = false,
    this.isTtsPlaying = false,
    this.isAppInBackground = false,
    this.pauseReason,
    this.lastActivityAt,
  });

  /// Czy naliczanie czasu jest obecnie wstrzymane.
  bool get isPaused => pauseReason != null;

  /// Czy aktywna sesja slajdu jest uruchomiona.
  bool get hasActiveSlide => activeSlideId != null && activeSlideId!.isNotEmpty;

  /// Czy kursant może przejść do kolejnego slajdu bez blokady.
  bool get canAdvanceSlide {
    if (!hasActiveSlide) return true;
    if (isSlideInitiallyCompleted || isSlideCompleted) return true;
    return remainingSlideSeconds <= 0;
  }

  /// Pozostała liczba sekund wymaganego zapoznania się ze slajdem.
  int get remainingSlideSeconds {
    if (!hasActiveSlide) return 0;
    if (isSlideInitiallyCompleted || isSlideCompleted) return 0;
    final int elapsedSeconds = slideElapsed.inSeconds;
    return math.max(0, slideMinimumReadSeconds - elapsedSeconds);
  }

  /// Postęp odliczania minimalnego czasu slajdu w zakresie `0.0..1.0`.
  double get slideReadProgress {
    if (!hasActiveSlide) return 1.0;
    if (isSlideInitiallyCompleted ||
        isSlideCompleted ||
        slideMinimumReadSeconds <= 0) {
      return 1.0;
    }
    return (slideElapsed.inMilliseconds / (slideMinimumReadSeconds * 1000))
        .clamp(0.0, 1.0);
  }

  /// Łączny czas aktywnej nauki w bieżącej sesji (w pełnych sekundach).
  int get activeSessionSeconds => activeSessionDuration.inSeconds;

  /// Tekst przycisku przejścia dalej podczas odliczania blokady slajdu.
  String get nextButtonCountdownLabelPl {
    if (canAdvanceSlide) {
      return 'Następny slajd';
    }
    return 'Zapoznaj się z wykładem (pozostało $remainingSlideSeconds s)…';
  }

  /// Komunikat banera wyświetlany po wstrzymaniu nauki.
  String get pauseBannerMessagePl {
    switch (pauseReason) {
      case OskStudyPauseReason.inactivity:
      case OskStudyPauseReason.appBackgrounded:
        return OskStudyTimerService.inactivityBannerTextPl;
      case null:
        return '';
    }
  }

  OskStudyTimerState copyWith({
    int? activeModuleNumber,
    bool clearActiveModuleNumber = false,
    String? activeSlideId,
    bool clearActiveSlideId = false,
    int? slideMinimumReadSeconds,
    Duration? slideElapsed,
    Duration? idleElapsed,
    Duration? idleTimeout,
    Duration? activeSessionDuration,
    bool? isSlideInitiallyCompleted,
    bool? isSlideCompleted,
    bool? isTtsPlaying,
    bool? isAppInBackground,
    OskStudyPauseReason? pauseReason,
    bool clearPauseReason = false,
    DateTime? lastActivityAt,
    bool clearLastActivityAt = false,
  }) {
    return OskStudyTimerState(
      activeModuleNumber: clearActiveModuleNumber
          ? null
          : (activeModuleNumber ?? this.activeModuleNumber),
      activeSlideId:
          clearActiveSlideId ? null : (activeSlideId ?? this.activeSlideId),
      slideMinimumReadSeconds:
          slideMinimumReadSeconds ?? this.slideMinimumReadSeconds,
      slideElapsed: slideElapsed ?? this.slideElapsed,
      idleElapsed: idleElapsed ?? this.idleElapsed,
      idleTimeout: idleTimeout ?? this.idleTimeout,
      activeSessionDuration:
          activeSessionDuration ?? this.activeSessionDuration,
      isSlideInitiallyCompleted:
          isSlideInitiallyCompleted ?? this.isSlideInitiallyCompleted,
      isSlideCompleted: isSlideCompleted ?? this.isSlideCompleted,
      isTtsPlaying: isTtsPlaying ?? this.isTtsPlaying,
      isAppInBackground: isAppInBackground ?? this.isAppInBackground,
      pauseReason:
          clearPauseReason ? null : (pauseReason ?? this.pauseReason),
      lastActivityAt:
          clearLastActivityAt ? null : (lastActivityAt ?? this.lastActivityAt),
    );
  }
}

/// Serwis nadzorujący rzeczywisty czas nauki e-learningowej kursanta OSK
/// zgodnie z art. 23 ust. 3 ustawy o kierujących pojazdami.
///
/// Odpowiada za:
/// - blokadę przeklikania nieukończonych slajdów (`minimumReadSeconds`),
/// - swobodną nawigację po slajdach już zaliczonych,
/// - wykrywanie bezczynności po `90 s` oraz przejścia aplikacji w tło,
/// - okresowy zapis aktywnie przepracowanych sekund do [OskCourseRepository].
class OskStudyTimerService extends ChangeNotifier {
  static const Duration defaultIdleTimeout = Duration(seconds: 90);
  static const int defaultFlushIntervalSeconds = 5;
  static const String inactivityBannerTextPl =
      'Nauka wstrzymana z powodu braku aktywności – kliknij, aby kontynuować';

  final OskCourseRepository _repository;
  final OskStudyClock _clock;
  final Duration idleTimeout;
  final int flushIntervalSeconds;

  OskStudyTimerState _state;
  Timer? _autoTickTimer;
  int _unflushedModuleSeconds = 0;
  bool _isDisposed = false;

  OskStudyTimerService({
    OskCourseRepository? repository,
    OskStudyClock? clock,
    this.idleTimeout = defaultIdleTimeout,
    this.flushIntervalSeconds = defaultFlushIntervalSeconds,
  })  : assert(idleTimeout > Duration.zero, 'idleTimeout musi być dodatni'),
        assert(
          flushIntervalSeconds > 0,
          'flushIntervalSeconds musi być dodatni',
        ),
        _repository = repository ?? OskCourseRepository.instance,
        _clock = clock ?? DateTime.now,
        _state = OskStudyTimerState(idleTimeout: idleTimeout);

  /// Aktualny niezmienny stan zegara nauki.
  OskStudyTimerState get state => _state;

  /// Czy naliczanie czasu jest wstrzymane.
  bool get isPaused => _state.isPaused;

  /// Czy można przejść do kolejnego slajdu.
  bool get canAdvanceSlide => _state.canAdvanceSlide;

  /// Liczba sekund pozostała do odblokowania bieżącego slajdu.
  int get remainingSlideSeconds => _state.remainingSlideSeconds;

  /// Etykieta przycisku przejścia dalej z licznikiem lub bez.
  String get nextButtonCountdownLabelPl => _state.nextButtonCountdownLabelPl;

  /// Tekst banera pauzy (pusty, gdy nauka nie jest wstrzymana).
  String get pauseBannerMessagePl => _state.pauseBannerMessagePl;

  /// Czas aktywnej nauki w bieżącej sesji w sekundach.
  int get activeSessionSeconds => _state.activeSessionSeconds;

  /// Rozpoczyna lub przełącza śledzenie dla wskazanego modułu i slajdu.
  Future<void> startSlide({
    required int moduleNumber,
    required OskLessonSlide slide,
    bool? alreadyCompletedOverride,
  }) async {
    await flushPendingStudySeconds();

    final bool alreadyCompleted = alreadyCompletedOverride ??
        _repository.progress.completedSlideIds.contains(slide.id);
    final int minimumSeconds = math.max(0, slide.minimumReadSeconds);
    final bool immediatelyCompleted =
        alreadyCompleted || minimumSeconds == 0;

    _state = _state.copyWith(
      activeModuleNumber: moduleNumber,
      activeSlideId: slide.id,
      slideMinimumReadSeconds: minimumSeconds,
      slideElapsed: Duration.zero,
      idleElapsed: Duration.zero,
      isSlideInitiallyCompleted: alreadyCompleted,
      isSlideCompleted: immediatelyCompleted,
      clearPauseReason: !_state.isAppInBackground,
      pauseReason: _state.isAppInBackground
          ? OskStudyPauseReason.appBackgrounded
          : null,
      lastActivityAt: _clock(),
    );

    if (!alreadyCompleted && immediatelyCompleted) {
      unawaited(_repository.markSlideCompleted(slide.id));
    }

    _notifySafe();
  }

  /// Uruchamia automatyczne tykanie co 1 sekundę w środowisku UI.
  void startAutoTick({Duration interval = const Duration(seconds: 1)}) {
    stopAutoTick();
    _autoTickTimer = Timer.periodic(interval, (_) {
      tick(interval);
    });
  }

  /// Zatrzymuje automatyczny zegar okresowy.
  void stopAutoTick() {
    _autoTickTimer?.cancel();
    _autoTickTimer = null;
  }

  /// Rejestruje interakcję kursanta (ruch myszy, kliknięcie, scroll, klawiatura)
  /// i resetuje zegar bezczynności.
  void registerActivity({
    OskStudyActivityType type = OskStudyActivityType.tapOrClick,
  }) {
    if (_isDisposed) return;
    if (_state.isAppInBackground) {
      return;
    }

    // Jeśli nauka była zatrzymana przez bezczynność, wymagamy kliknięcia w baner
    // (`resumeStudy`) lub jawnego `manualResume`, aby nie odblokować przypadkowym ruchem.
    if (_state.pauseReason == OskStudyPauseReason.inactivity &&
        type != OskStudyActivityType.manualResume) {
      return;
    }

    _state = _state.copyWith(
      idleElapsed: Duration.zero,
      clearPauseReason: true,
      lastActivityAt: _clock(),
    );
    _notifySafe();
  }

  /// Ustawia stan odtwarzania lektora (TTS). Aktywny lektor podtrzymuje sesję.
  void setTtsPlaying(bool isPlaying) {
    if (_isDisposed || _state.isTtsPlaying == isPlaying) return;
    _state = _state.copyWith(
      isTtsPlaying: isPlaying,
      idleElapsed: isPlaying ? Duration.zero : _state.idleElapsed,
      lastActivityAt: isPlaying ? _clock() : _state.lastActivityAt,
    );
    _notifySafe();
  }

  /// Wznawia naukę po kliknięciu banera pauzy.
  void resumeStudy() {
    if (_isDisposed || _state.isAppInBackground) return;
    _state = _state.copyWith(
      idleElapsed: Duration.zero,
      clearPauseReason: true,
      lastActivityAt: _clock(),
    );
    _notifySafe();
  }

  /// Obsługuje zmianę stanu cyklu życia aplikacji lub karty przeglądarki.
  void handleAppLifecycleState(AppLifecycleState lifecycleState) {
    if (_isDisposed) return;

    switch (lifecycleState) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _state = _state.copyWith(
          isAppInBackground: true,
          pauseReason: OskStudyPauseReason.appBackgrounded,
        );
        unawaited(flushPendingStudySeconds());
        _notifySafe();
      case AppLifecycleState.resumed:
        _state = _state.copyWith(isAppInBackground: false);
        _notifySafe();
      case AppLifecycleState.inactive:
        break;
    }
  }

  /// Wstrzykuje przyrost czasu (`Duration`) — wykorzystywane zarówno przez
  /// wewnętrzny `Timer.periodic`, jak i bezpośrednio w testach jednostkowych.
  void tick(Duration elapsed) {
    if (_isDisposed || elapsed <= Duration.zero) return;
    if (!_state.hasActiveSlide) return;
    if (_state.isPaused || _state.isAppInBackground) return;

    Duration effectiveElapsed = elapsed;
    bool enteredInactivityPause = false;
    Duration nextIdleElapsed = Duration.zero;

    if (!_state.isTtsPlaying) {
      final Duration candidateIdle = _state.idleElapsed + elapsed;
      if (candidateIdle >= idleTimeout) {
        final Duration remainingBeforeIdle = idleTimeout - _state.idleElapsed;
        effectiveElapsed = remainingBeforeIdle > Duration.zero
            ? remainingBeforeIdle
            : Duration.zero;
        nextIdleElapsed = idleTimeout;
        enteredInactivityPause = true;
      } else {
        nextIdleElapsed = candidateIdle;
      }
    }

    final int prevActiveWholeSeconds = _state.activeSessionDuration.inSeconds;
    final Duration nextActiveSession =
        _state.activeSessionDuration + effectiveElapsed;
    final int nextActiveWholeSeconds = nextActiveSession.inSeconds;
    final int deltaWholeSeconds =
        math.max(0, nextActiveWholeSeconds - prevActiveWholeSeconds);

    final Duration nextSlideElapsed = _state.slideElapsed + effectiveElapsed;
    final bool reachedMinimum = _state.isSlideInitiallyCompleted ||
        _state.isSlideCompleted ||
        nextSlideElapsed.inSeconds >= _state.slideMinimumReadSeconds;
    final bool newlyCompleted = !_state.isSlideCompleted && reachedMinimum;

    _state = _state.copyWith(
      slideElapsed: nextSlideElapsed,
      idleElapsed: nextIdleElapsed,
      activeSessionDuration: nextActiveSession,
      isSlideCompleted: reachedMinimum,
      pauseReason:
          enteredInactivityPause ? OskStudyPauseReason.inactivity : null,
      lastActivityAt: _state.isTtsPlaying ? _clock() : _state.lastActivityAt,
    );

    if (newlyCompleted && _state.activeSlideId != null) {
      unawaited(_repository.markSlideCompleted(_state.activeSlideId!));
    }

    if (deltaWholeSeconds > 0) {
      _unflushedModuleSeconds += deltaWholeSeconds;
      if (_unflushedModuleSeconds >= flushIntervalSeconds ||
          enteredInactivityPause) {
        unawaited(flushPendingStudySeconds());
      }
    } else if (enteredInactivityPause) {
      unawaited(flushPendingStudySeconds());
    }

    _notifySafe();
  }

  /// Zapisuje dotychczas zgromadzone sekundy aktywnej nauki do repozytorium.
  Future<void> flushPendingStudySeconds() async {
    final int? moduleNumber = _state.activeModuleNumber;
    if (moduleNumber == null || _unflushedModuleSeconds <= 0) {
      return;
    }
    final int toFlush = _unflushedModuleSeconds;
    _unflushedModuleSeconds = 0;
    await _repository.addActiveStudySeconds(moduleNumber, toFlush);
  }

  /// Kończy bieżącą sesję slajdu i zapisuje zgromadzony czas.
  Future<void> stopSession() async {
    stopAutoTick();
    await flushPendingStudySeconds();
    _state = OskStudyTimerState(idleTimeout: idleTimeout);
    _notifySafe();
  }

  void _notifySafe() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    stopAutoTick();
    unawaited(flushPendingStudySeconds());
    super.dispose();
  }
}

/// Provider Riverpod dostarczający instancję [OskStudyTimerService].
final Provider<OskStudyTimerService> oskStudyTimerServiceProvider =
    Provider.autoDispose<OskStudyTimerService>((Ref ref) {
  final OskStudyTimerService service = OskStudyTimerService(
    repository: OskCourseRepository.instance,
  );
  ref.onDispose(service.dispose);
  return service;
});
