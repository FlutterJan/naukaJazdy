import 'package:flutter/widgets.dart';

/// Typ zdarzenia wykrytego przez Strażnika Rzetelności Egzaminu Wewnętrznego OSK.
enum OskIntegrityViolationType {
  windowFocusLost,
  copyShortcutAttempt,
}

/// Pojedynczy wpis w dzienniku rzetelności sesji egzaminu wewnętrznego OSK.
@immutable
class OskIntegrityViolationEvent {
  final DateTime timestamp;
  final int questionNumber;
  final OskIntegrityViolationType type;
  final String description;

  const OskIntegrityViolationEvent({
    required this.timestamp,
    required this.questionNumber,
    required this.type,
    required this.description,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'timestamp': timestamp.toIso8601String(),
        'questionNumber': questionNumber,
        'type': type.name,
        'description': description,
      };

  factory OskIntegrityViolationEvent.fromJson(Map<String, dynamic> json) {
    final String rawType = (json['type'] as String?) ?? '';
    final OskIntegrityViolationType resolvedType =
        OskIntegrityViolationType.values.firstWhere(
      (OskIntegrityViolationType t) => t.name == rawType,
      orElse: () => OskIntegrityViolationType.windowFocusLost,
    );
    return OskIntegrityViolationEvent(
      timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      questionNumber: (json['questionNumber'] as num?)?.toInt() ?? 1,
      type: resolvedType,
      description: (json['description'] as String?) ?? '',
    );
  }
}

/// Strażnik Rzetelności Egzaminu Wewnętrznego OSK.
///
/// Monitoruje zdarzenia cyklu życia okna (`AppLifecycleState.inactive`,
/// `paused`, `hidden`), utratę fokusu okna przeglądarki oraz próby użycia
/// skrótów kopiowania treści podczas trwania `OskInternalExamScreen`.
class OskExamIntegrityGuardService extends ChangeNotifier {
  static const int defaultMaxAllowedViolations = 3;

  final DateTime Function() _clock;

  bool _isMonitoring = false;
  bool _strictProctoringEnabled = false;
  int _maxAllowedViolations = defaultMaxAllowedViolations;
  int _currentQuestionNumber = 1;
  bool _isWindowAway = false;
  int _focusLostCount = 0;
  int _copyAttemptCount = 0;
  bool _wasTerminatedForViolation = false;
  String? _activeWarningMessage;
  String? _terminationReason;
  final List<OskIntegrityViolationEvent> _events =
      <OskIntegrityViolationEvent>[];

  OskExamIntegrityGuardService({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  bool get isMonitoring => _isMonitoring;
  bool get strictProctoringEnabled => _strictProctoringEnabled;
  int get maxAllowedViolations => _maxAllowedViolations;
  bool get isWindowAway => _isWindowAway;
  int get focusLostCount => _focusLostCount;
  int get copyAttemptCount => _copyAttemptCount;
  int get totalViolationsCount => _focusLostCount + _copyAttemptCount;
  bool get wasTerminatedForViolation => _wasTerminatedForViolation;
  String? get activeWarningMessage => _activeWarningMessage;
  String? get terminationReason => _terminationReason;

  List<OskIntegrityViolationEvent> get events =>
      List<OskIntegrityViolationEvent>.unmodifiable(_events);

  bool get shouldTerminateExam =>
      _strictProctoringEnabled && _focusLostCount >= _maxAllowedViolations;

  /// Wskaźnik rzetelności sesji w skali `0..100%`.
  int get integrityScorePercent {
    if (_focusLostCount == 0 && _copyAttemptCount == 0) {
      return 100;
    }
    final int penalty = (_focusLostCount * 20) + (_copyAttemptCount * 10);
    return (100 - penalty).clamp(0, 100);
  }

  /// Weryfikowalny opis rzetelności sesji na Protokół Egzaminu Wewnętrznego A4.
  String get protocolVerificationSummary => buildProtocolVerificationSummary(
        focusLostCount: _focusLostCount,
        integrityScorePercent: integrityScorePercent,
        terminatedByIntegrityGuard: _wasTerminatedForViolation,
      );

  /// Buduje znormalizowany napis weryfikacji samodzielności na protokół A4.
  static String buildProtocolVerificationSummary({
    required int focusLostCount,
    int? integrityScorePercent,
    bool terminatedByIntegrityGuard = false,
  }) {
    if (focusLostCount <= 0 && !terminatedByIntegrityGuard) {
      return 'Weryfikacja samodzielności sesji: 100% (0 opuszczeń okna egzaminacyjnego)';
    }
    final int safeScore =
        integrityScorePercent ?? (100 - (focusLostCount * 20)).clamp(0, 100);
    final String noun = _pluralizeWindowLeaves(focusLostCount);
    final String terminationSuffix = terminatedByIntegrityGuard
        ? ' — PRZERWANO (naruszenie samodzielności)'
        : '';
    return 'Weryfikacja samodzielności sesji: $safeScore% ($focusLostCount $noun okna egzaminacyjnego$terminationSuffix)';
  }

  /// Rozpoczyna monitorowanie nowej sesji egzaminacyjnej.
  void startMonitoring({
    bool strictProctoringEnabled = false,
    int maxAllowedViolations = defaultMaxAllowedViolations,
    int currentQuestionNumber = 1,
  }) {
    _isMonitoring = true;
    _strictProctoringEnabled = strictProctoringEnabled;
    _maxAllowedViolations =
        maxAllowedViolations < 1 ? 1 : maxAllowedViolations;
    _currentQuestionNumber =
        currentQuestionNumber < 1 ? 1 : currentQuestionNumber;
    _isWindowAway = false;
    _focusLostCount = 0;
    _copyAttemptCount = 0;
    _wasTerminatedForViolation = false;
    _activeWarningMessage = null;
    _terminationReason = null;
    _events.clear();
    notifyListeners();
  }

  /// Aktualizuje numer bieżącego pytania do precyzyjnego logowania zdarzeń.
  void updateCurrentQuestionNumber(int questionNumber) {
    if (questionNumber >= 1) {
      _currentQuestionNumber = questionNumber;
    }
  }

  /// Zatrzymuje monitorowanie po zakończeniu egzaminu.
  void stopMonitoring() {
    _isMonitoring = false;
    _isWindowAway = false;
    notifyListeners();
  }

  /// Resetuje stan strażnika przed nowym podejściem.
  void reset() {
    _isMonitoring = false;
    _strictProctoringEnabled = false;
    _maxAllowedViolations = defaultMaxAllowedViolations;
    _currentQuestionNumber = 1;
    _isWindowAway = false;
    _focusLostCount = 0;
    _copyAttemptCount = 0;
    _wasTerminatedForViolation = false;
    _activeWarningMessage = null;
    _terminationReason = null;
    _events.clear();
    notifyListeners();
  }

  /// Reaguje na zmianę `AppLifecycleState` aplikacji / karty przeglądarki.
  void handleAppLifecycleStateChanged(AppLifecycleState state) {
    if (!_isMonitoring) return;

    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (!_isWindowAway) {
          _isWindowAway = true;
          _recordFocusLostInternal(
            reason: 'Opuszczenie okna / przełączenie karty (${state.name})',
          );
        }
      case AppLifecycleState.resumed:
        if (_isWindowAway) {
          _isWindowAway = false;
          notifyListeners();
        }
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Rejestruje jawną utratę fokusu okna (np. zdarzenie `window.blur` w przeglądarce).
  void recordWindowFocusLost({int? questionNumber, String? reason}) {
    if (!_isMonitoring) return;
    if (questionNumber != null && questionNumber >= 1) {
      _currentQuestionNumber = questionNumber;
    }
    if (_isWindowAway) return;
    _isWindowAway = true;
    _recordFocusLostInternal(
      reason: reason ?? 'Utrata fokusu okna przeglądarki podczas egzaminu',
    );
  }

  /// Oznacza powrót fokusu okna przeglądarki.
  void markWindowFocusRestored() {
    if (!_isMonitoring || !_isWindowAway) return;
    _isWindowAway = false;
    notifyListeners();
  }

  /// Rejestruje zablokowaną próbę skopiowania treści pytania (`Ctrl+C` / `Cmd+C`).
  void recordCopyShortcutAttempt({int? questionNumber}) {
    if (!_isMonitoring) return;
    if (questionNumber != null && questionNumber >= 1) {
      _currentQuestionNumber = questionNumber;
    }
    _copyAttemptCount += 1;
    _events.add(
      OskIntegrityViolationEvent(
        timestamp: _clock(),
        questionNumber: _currentQuestionNumber,
        type: OskIntegrityViolationType.copyShortcutAttempt,
        description:
            'Zablokowano próbę kopiowania treści pytania nr $_currentQuestionNumber.',
      ),
    );
    _activeWarningMessage =
        '⚠️ Ostrzeżenie: Kopiowanie treści pytań podczas Oficjalnego Egzaminu Wewnętrznego jest zablokowane i odnotowywane w protokole OSK.';
    notifyListeners();
  }

  /// Zamyka aktywny baner ostrzegawczy po przeczytaniu przez kursanta.
  void dismissWarning() {
    if (_activeWarningMessage == null) return;
    _activeWarningMessage = null;
    notifyListeners();
  }

  void _recordFocusLostInternal({required String reason}) {
    _focusLostCount += 1;
    _events.add(
      OskIntegrityViolationEvent(
        timestamp: _clock(),
        questionNumber: _currentQuestionNumber,
        type: OskIntegrityViolationType.windowFocusLost,
        description:
            '$reason przy pytaniu nr $_currentQuestionNumber.',
      ),
    );
    _activeWarningMessage =
        '⚠️ Ostrzeżenie $_focusLostCount/$_maxAllowedViolations: Wykryto opuszczenie okna podczas Oficjalnego Egzaminu Wewnętrznego. Kolejne opuszczenia zostaną odnotowane na protokole dla instruktora OSK';

    if (shouldTerminateExam) {
      _wasTerminatedForViolation = true;
      _terminationReason =
          'Egzamin przerwany automatycznie z wynikiem negatywnym — naruszenie samodzielności ($_focusLostCount/$_maxAllowedViolations opuszczeń okna w trybie rygorystycznym).';
      _isMonitoring = false;
    }
    notifyListeners();
  }

  static String _pluralizeWindowLeaves(int count) {
    if (count == 1) return 'opuszczenie';
    final int mod10 = count % 10;
    final int mod100 = count % 100;
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'opuszczenia';
    }
    return 'opuszczeń';
  }
}
