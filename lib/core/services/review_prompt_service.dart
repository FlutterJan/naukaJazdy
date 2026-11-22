import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abstrakcja natywnego API oceny w sklepie (`in_app_review`) umożliwiająca testy jednostkowe.
abstract class InAppReviewGateway {
  /// Sprawdza, czy system pozwala wywołać natywne okno oceny (StoreKit / Play Core).
  Future<bool> isAvailable();

  /// Wywołuje natywne okno oceny w aplikacji (`requestReview()`).
  Future<void> requestReview();
}

/// Produkcyjna bramka oparta o `InAppReview.instance`.
class PluginInAppReviewGateway implements InAppReviewGateway {
  final InAppReview _inAppReview;

  PluginInAppReviewGateway([InAppReview? inAppReview])
      : _inAppReview = inAppReview ?? InAppReview.instance;

  @override
  Future<bool> isAvailable() => _inAppReview.isAvailable();

  @override
  Future<void> requestReview() => _inAppReview.requestReview();
}

class _NoOpInAppReviewGateway implements InAppReviewGateway {
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<void> requestReview() async {}
}

/// Serwis zarządzający inteligentnym momentem prośby o ocenę w App Store / Google Play (`in_app_review`).
///
/// Natywne okno `requestReview()` może zostać wywołane WYŁĄCZNIE wtedy, gdy:
/// 1. Użytkownik właśnie zdał pełną symulację egzaminu WORD z wynikiem `>= 68/74 pkt`
///    LUB ukończył cały dział tematyczny ze skutecznością `>= 90%`,
/// 2. Odbył co najmniej 3 sesje uruchomienia aplikacji (`>= 3`),
/// 3. Minęło co najmniej 45 dni od ostatniej prośby o ocenę (zapis w `SharedPreferences`).
class ReviewPromptService {
  static const String keyAppSessionCount = 'review_app_session_count_v1';
  static const String keyLastReviewPromptAt = 'review_last_prompt_at_v1';

  static const int minAppSessions = 3;
  static const Duration cooldownDuration = Duration(days: 45);
  static const int minWordPassScore = WordExamGenerator.passingScore; // 68
  static const int fullWordMaxPoints = WordExamGenerator.maxPoints; // 74
  static const int minCategoryAccuracyPercent = 90;

  static final ReviewPromptService instance = ReviewPromptService._internal();

  factory ReviewPromptService() => instance;

  ReviewPromptService._internal();

  @visibleForTesting
  ReviewPromptService.detached({
    InAppReviewGateway? gateway,
    DateTime Function()? nowProvider,
  })  : _gatewayOverride = gateway,
        _nowProvider = nowProvider;

  InAppReviewGateway? _gatewayOverride;
  DateTime Function()? _nowProvider;
  SharedPreferences? _prefs;
  bool _hasRecordedSessionThisLaunch = false;

  static bool get _isRunningFlutterTest => PlatformEnv.isFlutterTest;

  InAppReviewGateway get _gateway =>
      _gatewayOverride ??
      ((_isRunningFlutterTest || PlatformEnv.isWeb)
          ? _NoOpInAppReviewGateway()
          : PluginInAppReviewGateway());

  DateTime _now([DateTime? overrideNow]) =>
      overrideNow ?? _nowProvider?.call() ?? DateTime.now();

  /// Rejestruje nową sesję uruchomienia aplikacji (raz na zimny start) w `SharedPreferences`.
  Future<int> recordAppSession({
    SharedPreferences? prefs,
    bool forceIncrement = false,
  }) async {
    final targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    final int current = targetPrefs.getInt(keyAppSessionCount) ?? 0;
    if (_hasRecordedSessionThisLaunch && !forceIncrement) {
      return current;
    }
    _hasRecordedSessionThisLaunch = true;
    final int next = current + 1;
    await targetPrefs.setInt(keyAppSessionCount, next);
    return next;
  }

  /// Zwraca liczbę zapisanych sesji w aplikacji.
  Future<int> getAppSessionCount({SharedPreferences? prefs}) async {
    final targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    return targetPrefs.getInt(keyAppSessionCount) ?? 0;
  }

  /// Zwraca datę ostatniego wywołania okna oceny (lub `null`, jeśli nie było).
  Future<DateTime?> getLastPromptAt({SharedPreferences? prefs}) async {
    final targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    final String? raw = targetPrefs.getString(keyLastReviewPromptAt);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  /// Sprawdza warunek po zakończeniu egzaminu WORD (`>= 68/74 pkt`) i wywołuje `requestReview()`,
  /// jeśli spełniono próg sesji (`>= 3`) oraz karencję (`45 dni`).
  Future<bool> maybeRequestReviewAfterExam({
    required int score,
    required int maxPoints,
    required ExamFormat examFormat,
    SharedPreferences? prefs,
    DateTime? now,
  }) {
    final bool qualified = examFormat == ExamFormat.fullWord &&
        maxPoints >= fullWordMaxPoints &&
        score >= minWordPassScore;
    return _tryPromptReview(
      qualified: qualified,
      prefs: prefs,
      now: now,
    );
  }

  /// Sprawdza warunek po ukończeniu całego działu tematycznego (`>= 90%`) i wywołuje `requestReview()`,
  /// jeśli spełniono próg sesji (`>= 3`) oraz karencję (`45 dni`).
  Future<bool> maybeRequestReviewAfterCategory({
    required int correctCount,
    required int totalCount,
    required bool isFullCategoryCompleted,
    SharedPreferences? prefs,
    DateTime? now,
  }) {
    final bool qualified = isFullCategoryCompleted &&
        totalCount > 0 &&
        correctCount * 100 >= totalCount * minCategoryAccuracyPercent;
    return _tryPromptReview(
      qualified: qualified,
      prefs: prefs,
      now: now,
    );
  }

  Future<bool> _tryPromptReview({
    required bool qualified,
    SharedPreferences? prefs,
    DateTime? now,
  }) async {
    if (!qualified) return false;

    final SharedPreferences targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;

    final int sessionCount = targetPrefs.getInt(keyAppSessionCount) ?? 0;
    if (sessionCount < minAppSessions) {
      return false;
    }

    final DateTime currentTime = _now(now);
    final String? lastPromptRaw = targetPrefs.getString(keyLastReviewPromptAt);
    final DateTime? lastPromptAt =
        lastPromptRaw != null ? DateTime.tryParse(lastPromptRaw) : null;
    if (lastPromptAt != null &&
        currentTime.difference(lastPromptAt) < cooldownDuration) {
      return false;
    }

    try {
      final bool available = await _gateway.isAvailable();
      if (!available) return false;
      await _gateway.requestReview();
      await targetPrefs.setString(
        keyLastReviewPromptAt,
        currentTime.toIso8601String(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  void configureForTest({
    InAppReviewGateway? gateway,
    DateTime Function()? nowProvider,
    SharedPreferences? prefs,
  }) {
    _gatewayOverride = gateway;
    _nowProvider = nowProvider;
    _prefs = prefs;
  }

  @visibleForTesting
  void resetForTest() {
    _gatewayOverride = null;
    _nowProvider = null;
    _prefs = null;
    _hasRecordedSessionThisLaunch = false;
  }
}
