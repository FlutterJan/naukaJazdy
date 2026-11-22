import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Abstrakcja bramki platformowej dla lokalnych powiadomień (umożliwia deterministyczne testy).
abstract class LocalNotificationsGateway {
  /// Inicjalizuje plugin bez automatycznego wywoływania systemowego okna uprawnień.
  Future<bool> initialize({
    DidReceiveNotificationResponseCallback? onNotificationResponse,
  });

  /// Zwraca payload trasy jeśli aplikacja została uruchomiona przez kliknięcie powiadomienia.
  Future<String?> getLaunchPayload();

  /// Wywołuje natywne systemowe zapytanie o uprawnienia powiadomień.
  Future<bool> requestPermissions();

  /// Sprawdza bieżący stan uprawnień w systemie bez pokazywania dialogu.
  Future<bool?> arePermissionsGranted();

  /// Planuje powiadomienie z uwzględnieniem strefy czasowej.
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required String channelId,
    required String channelName,
    required String channelDescription,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  });

  /// Anuluje pojedyncze zaplanowane lub aktywne powiadomienie o danym [id].
  Future<void> cancel(int id);

  /// Anuluje wszystkie powiadomienia aplikacji.
  Future<void> cancelAll();

  /// Otwiera systemowe ustawienia powiadomień aplikacji.
  Future<bool> openSystemNotificationSettings();
}

/// Produkcyjna implementacja [LocalNotificationsGateway] oparta o `flutter_local_notifications`.
class FlutterLocalNotificationsGateway implements LocalNotificationsGateway {
  final FlutterLocalNotificationsPlugin _plugin;

  FlutterLocalNotificationsGateway([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  @override
  Future<bool> initialize({
    DidReceiveNotificationResponseCallback? onNotificationResponse,
  }) async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/launcher_icon');
    // Apple HIG: nigdy nie proś o uprawnienia przy starcie aplikacji na zimno.
    const DarwinInitializationSettings darwinSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      requestProvisionalPermission: false,
    );
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    final bool? initialized = await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: onNotificationResponse,
    );
    return initialized ?? true;
  }

  @override
  Future<String?> getLaunchPayload() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details != null && details.didNotificationLaunchApp) {
        return details.notificationResponse?.payload;
      }
    } catch (_) {
      // Na nieobsługiwanych platformach zwracamy bezpiecznie null.
    }
    return null;
  }

  @override
  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final bool? granted = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
      return granted ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final bool? granted = await _plugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
      return granted ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final bool? granted = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return granted ?? true;
    }
    return false;
  }

  @override
  Future<bool?> arePermissionsGranted() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final options = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.checkPermissions();
      return options?.isEnabled;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final options = await _plugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>()
          ?.checkPermissions();
      return options?.isEnabled;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.areNotificationsEnabled();
    }
    return null;
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required String channelId,
    required String channelName,
    required String channelDescription,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    AndroidScheduleMode scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final bool? canExact = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.canScheduleExactNotifications();
      if (canExact == true) {
        scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
      }
    }

    final NotificationDetails details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      ),
      macOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      ),
    );

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      payload: payload,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<bool> openSystemNotificationSettings() async {
    try {
      return await _plugin.openAppNotificationSettings() ?? false;
    } catch (_) {
      return false;
    }
  }
}

class _NoOpNotificationsGateway implements LocalNotificationsGateway {
  @override
  Future<bool> initialize({
    DidReceiveNotificationResponseCallback? onNotificationResponse,
  }) async =>
      true;

  @override
  Future<String?> getLaunchPayload() async => null;

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<bool?> arePermissionsGranted() async => null;

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required String channelId,
    required String channelName,
    required String channelDescription,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {}

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<bool> openSystemNotificationSettings() async => false;
}

/// Serwis zarządzający lokalnymi powiadomieniami push w strefie `Europe/Warsaw`:
/// 1. Codzienne przypomnienie o nauce (domyślnie `19:00`),
/// 2. Ochrona Passy (Streak Saver o `20:30`, gdy dzienny cel nie został osiągnięty),
/// 3. Odliczanie do Egzaminu WORD (`7 dni`, `3 dni` i `1 dzień` przed egzaminem).
class NotificationService {
  static const String warsawTimeZoneId = 'Europe/Warsaw';

  static const int dailyReminderId = 1001;
  static const int streakSaverId = 1002;
  static const int examCountdown7DaysId = 2007;
  static const int examCountdown3DaysId = 2003;
  static const int examCountdown1DayId = 2001;

  static const List<int> allScheduledIds = <int>[
    dailyReminderId,
    streakSaverId,
    examCountdown7DaysId,
    examCountdown3DaysId,
    examCountdown1DayId,
  ];

  static const int streakSaverHour = 20;
  static const int streakSaverMinute = 30;
  static const int wordCountdownHour = 9;
  static const int wordCountdownMinute = 0;

  static const String dailyChannelId = 'daily_study_reminders';
  static const String streakSaverChannelId = 'streak_saver_alerts';
  static const String wordCountdownChannelId = 'word_exam_countdown';

  static const String keyPrePromptDismissed =
      'notifications_pre_prompt_dismissed_v1';
  static const String keyPermissionRequested =
      'notifications_permission_requested_v1';

  static bool _timeZonesLoaded = false;

  static final NotificationService instance = NotificationService._internal();

  factory NotificationService() => instance;

  NotificationService._internal();

  @visibleForTesting
  NotificationService.detached({
    LocalNotificationsGateway? gateway,
    DateTime Function()? nowProvider,
  })  : _gatewayOverride = gateway,
        _nowProvider = nowProvider;

  LocalNotificationsGateway? _gatewayOverride;
  DateTime Function()? _nowProvider;
  SharedPreferences? _prefs;
  ValueChanged<String>? _onRouteRequested;
  String? _pendingLaunchRoute;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  String? consumePendingLaunchRoute() {
    final String? route = _pendingLaunchRoute;
    _pendingLaunchRoute = null;
    return route;
  }

  static bool get _isRunningFlutterTest => PlatformEnv.isFlutterTest;

  LocalNotificationsGateway get _gateway =>
      _gatewayOverride ??
      ((_isRunningFlutterTest || PlatformEnv.isWeb)
          ? _NoOpNotificationsGateway()
          : FlutterLocalNotificationsGateway());

  /// Gwarantuje jednorazowe wczytanie bazy stref czasowych i ustawienie `Europe/Warsaw`.
  static tz.Location ensureTimeZoneInitialized() {
    if (!_timeZonesLoaded) {
      tzdata.initializeTimeZones();
      _timeZonesLoaded = true;
    }
    final tz.Location warsaw = tz.getLocation(warsawTimeZoneId);
    tz.setLocalLocation(warsaw);
    return warsaw;
  }

  /// Aktualna lokalizacja `Europe/Warsaw`.
  tz.Location get warsawLocation => ensureTimeZoneInitialized();

  /// Konwertuje dowolny [DateTime] na odpowiadający mu moment w strefie `Europe/Warsaw`.
  tz.TZDateTime toWarsawDateTime(DateTime dateTime) {
    final tz.Location warsaw = warsawLocation;
    if (dateTime is tz.TZDateTime && dateTime.location == warsaw) {
      return dateTime;
    }
    return tz.TZDateTime.from(dateTime, warsaw);
  }

  tz.TZDateTime _nowWarsaw([DateTime? overrideNow]) {
    final DateTime? resolved = overrideNow ?? _nowProvider?.call();
    if (resolved != null) {
      return toWarsawDateTime(resolved);
    }
    return tz.TZDateTime.now(warsawLocation);
  }

  /// Inicjalizuje plugin lokalnych powiadomień oraz strefę `Europe/Warsaw`.
  /// Nigdy nie wywołuje systemowego okna z pytaniem o uprawnienia przy zimnym starcie.
  Future<void> initialize({
    SharedPreferences? prefs,
    ValueChanged<String>? onRouteRequested,
  }) async {
    ensureTimeZoneInitialized();
    _prefs = prefs ?? _prefs;
    if (onRouteRequested != null) {
      _onRouteRequested = onRouteRequested;
    }

    await _gateway.initialize(
      onNotificationResponse: _handleNotificationResponse,
    );
    _pendingLaunchRoute ??= await _gateway.getLaunchPayload();
    _isInitialized = true;
  }

  void setRouteHandler(ValueChanged<String>? handler) {
    _onRouteRequested = handler;
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final String? payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    if (_onRouteRequested != null) {
      _onRouteRequested!(payload);
    } else {
      _pendingLaunchRoute = payload;
    }
  }

  /// Sprawdza, czy użytkownik odrzucił już nasz własny ekran wyjaśniający korzyści.
  Future<bool> hasDismissedPrePrompt({SharedPreferences? prefs}) async {
    final targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    return targetPrefs.getBool(keyPrePromptDismissed) ?? false;
  }

  /// Zapisuje informację o odłożeniu własnego ekranu korzyści („Nie teraz”).
  Future<void> markPrePromptDismissed({SharedPreferences? prefs}) async {
    final targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    await targetPrefs.setBool(keyPrePromptDismissed, true);
  }

  /// Sprawdza, czy systemowe zapytanie o uprawnienia było już wcześniej wywołane.
  Future<bool> hasRequestedSystemPermission({SharedPreferences? prefs}) async {
    final targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    return targetPrefs.getBool(keyPermissionRequested) ?? false;
  }

  /// Wywołuje systemowe pytanie iOS/Android o uprawnienia (WYŁĄCZNIE po decyzji użytkownika).
  Future<bool> requestSystemPermissions({SharedPreferences? prefs}) async {
    ensureTimeZoneInitialized();
    final targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    await targetPrefs.setBool(keyPermissionRequested, true);
    return _gateway.requestPermissions();
  }

  Future<bool?> areSystemPermissionsGranted() =>
      _gateway.arePermissionsGranted();

  Future<bool> openSystemNotificationSettings() =>
      _gateway.openSystemNotificationSettings();

  /// Planuje lub aktualizuje wszystkie 3 typy powiadomień zgodnie z ustawieniami użytkownika.
  Future<void> syncSchedules({
    required AppSettingsState settings,
    GamificationSnapshot? gamificationSnapshot,
    SharedPreferences? prefs,
    DateTime? now,
  }) async {
    final tz.Location warsaw = ensureTimeZoneInitialized();
    final tz.TZDateTime warsawNow = _nowWarsaw(now);
    final SharedPreferences? resolvedPrefs = prefs ?? _prefs;
    if (resolvedPrefs != null) {
      _prefs = resolvedPrefs;
    }

    if (!settings.notificationsEnabled) {
      await cancelAllScheduled();
      return;
    }

    await _syncDailyReminder(
      warsaw: warsaw,
      warsawNow: warsawNow,
      settings: settings,
    );

    final GamificationSnapshot snapshot = gamificationSnapshot ??
        GamificationService.instance.buildSnapshot(
          licenseCategory: settings.licenseCategory,
          dailyGoal: settings.dailyGoal,
          prefs: resolvedPrefs,
          now: warsawNow,
        );

    await _syncStreakSaver(
      warsaw: warsaw,
      warsawNow: warsawNow,
      settings: settings,
      snapshot: snapshot,
    );

    await _syncWordExamCountdown(
      warsaw: warsaw,
      warsawNow: warsawNow,
      settings: settings,
    );
  }

  /// Synchronizuje harmonogram wyłącznie wtedy, gdy serwis został już zainicjalizowany.
  Future<void> syncIfInitialized({
    AppSettingsState? settings,
    GamificationSnapshot? gamificationSnapshot,
    SharedPreferences? prefs,
    DateTime? now,
  }) async {
    if (!_isInitialized) return;
    await refreshFromState(
      settings: settings,
      gamificationSnapshot: gamificationSnapshot,
      prefs: prefs,
      now: now,
    );
  }

  /// Odświeża harmonogram na podstawie aktualnego stanu w [SharedPreferences] i repozytoriach.
  Future<void> refreshFromState({
    AppSettingsState? settings,
    GamificationSnapshot? gamificationSnapshot,
    SharedPreferences? prefs,
    DateTime? now,
  }) async {
    final SharedPreferences targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    final AppSettingsState resolvedSettings =
        settings ?? AppSettingsState.fromSharedPreferences(targetPrefs);
    await syncSchedules(
      settings: resolvedSettings,
      gamificationSnapshot: gamificationSnapshot,
      prefs: targetPrefs,
      now: now,
    );
  }

  Future<void> cancelAllScheduled() async {
    for (final int id in allScheduledIds) {
      await _gateway.cancel(id);
    }
  }

  Future<void> _syncDailyReminder({
    required tz.Location warsaw,
    required tz.TZDateTime warsawNow,
    required AppSettingsState settings,
  }) async {
    if (!settings.dailyReminderEnabled) {
      await _gateway.cancel(dailyReminderId);
      return;
    }

    final int hour = settings.dailyReminderHour.clamp(0, 23);
    final int minute = settings.dailyReminderMinute.clamp(0, 59);
    tz.TZDateTime scheduled = tz.TZDateTime(
      warsaw,
      warsawNow.year,
      warsawNow.month,
      warsawNow.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(warsawNow)) {
      final DateTime nextDay = DateTime.utc(
        warsawNow.year,
        warsawNow.month,
        warsawNow.day,
      ).add(const Duration(days: 1));
      scheduled = tz.TZDateTime(
        warsaw,
        nextDay.year,
        nextDay.month,
        nextDay.day,
        hour,
        minute,
      );
    }

    await _gateway.zonedSchedule(
      id: dailyReminderId,
      title: T.t('Czas na codzienną naukę 🚗', language: settings.language),
      body: T.t(
        'Zrób krótką serię pytań z bazy Ministerstwa, aby utrzymać rytm przed egzaminem.',
        language: settings.language,
      ),
      scheduledDate: scheduled,
      channelId: dailyChannelId,
      channelName: T.t('Codzienna nauka', language: settings.language),
      channelDescription: T.t(
        'Codzienne przypomnienia o rozwiązaniu pytań na prawo jazdy',
        language: settings.language,
      ),
      payload: '/learn',
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _syncStreakSaver({
    required tz.Location warsaw,
    required tz.TZDateTime warsawNow,
    required AppSettingsState settings,
    required GamificationSnapshot snapshot,
  }) async {
    if (!settings.streakSaverEnabled) {
      await _gateway.cancel(streakSaverId);
      return;
    }

    final int streakDays = snapshot.currentStreakDays;
    if (streakDays <= 0) {
      await _gateway.cancel(streakSaverId);
      return;
    }

    final tz.TZDateTime today2030 = tz.TZDateTime(
      warsaw,
      warsawNow.year,
      warsawNow.month,
      warsawNow.day,
      streakSaverHour,
      streakSaverMinute,
    );

    tz.TZDateTime? targetSchedule;
    if (!snapshot.isDailyGoalCompleted && warsawNow.isBefore(today2030)) {
      targetSchedule = today2030;
    } else if (snapshot.isDailyGoalCompleted ||
        snapshot.isTodayQualifiedForStreak) {
      // Cel dnia / passa na dziś już zabezpieczona — anuluj dzisiejszy alert
      // i przygotuj jednorazową ochronę na jutro o 20:30 w strefie Europe/Warsaw.
      final DateTime tomorrow = DateTime.utc(
        warsawNow.year,
        warsawNow.month,
        warsawNow.day,
      ).add(const Duration(days: 1));
      targetSchedule = tz.TZDateTime(
        warsaw,
        tomorrow.year,
        tomorrow.month,
        tomorrow.day,
        streakSaverHour,
        streakSaverMinute,
      );
    }

    if (targetSchedule == null) {
      await _gateway.cancel(streakSaverId);
      return;
    }

    await _gateway.cancel(streakSaverId);
    await _gateway.zonedSchedule(
      id: streakSaverId,
      title: T.t('Ochrona Passy • Nauka Jazdy', language: settings.language),
      body: T.tf(
        '🔥 Twoja {days}-dniowa passa wygaśnie za kilka godzin! Zrób szybkie 10 pytań.',
        <String, Object?>{'days': streakDays},
        language: settings.language,
      ),
      scheduledDate: targetSchedule,
      channelId: streakSaverChannelId,
      channelName: T.t('Ochrona Passy', language: settings.language),
      channelDescription: T.t(
        'Wieczorne przypomnienia chroniące codzienną passę nauki',
        language: settings.language,
      ),
      payload: '/learn',
    );
  }

  Future<void> _syncWordExamCountdown({
    required tz.Location warsaw,
    required tz.TZDateTime warsawNow,
    required AppSettingsState settings,
  }) async {
    final DateTime? examDate = settings.examDate;
    const List<({int daysBefore, int id, String titleKey, String bodyKey})>
        milestones = <({int daysBefore, int id, String titleKey, String bodyKey})>[
      (
        daysBefore: 7,
        id: examCountdown7DaysId,
        titleKey: 'Egzamin w WORD za 7 dni 📅',
        bodyKey:
            'Został tydzień do egzaminu państwowego! Sprawdź trudne pytania i zrób próbny test 32 pytań.',
      ),
      (
        daysBefore: 3,
        id: examCountdown3DaysId,
        titleKey: 'Egzamin w WORD za 3 dni ⏳',
        bodyKey:
            'To ostatnie 3 dni na powtórkę błędów i znaków drogowych. Celuj w wynik 74/74 pkt!',
      ),
      (
        daysBefore: 1,
        id: examCountdown1DayId,
        titleKey: 'Egzamin w WORD już jutro! 🎯',
        bodyKey:
            'Jutro Twój wielki dzień! Zrób ostatnią szybką powtórkę i dobrze się wyśpij przed egzaminem.',
      ),
    ];

    if (!settings.wordCountdownEnabled || examDate == null) {
      for (final milestone in milestones) {
        await _gateway.cancel(milestone.id);
      }
      return;
    }

    final DateTime examCalendarDay = DateTime.utc(
      examDate.year,
      examDate.month,
      examDate.day,
    );

    for (final milestone in milestones) {
      final DateTime targetDay = examCalendarDay.subtract(
        Duration(days: milestone.daysBefore),
      );
      final tz.TZDateTime scheduled = tz.TZDateTime(
        warsaw,
        targetDay.year,
        targetDay.month,
        targetDay.day,
        wordCountdownHour,
        wordCountdownMinute,
      );

      if (scheduled.isAfter(warsawNow)) {
        await _gateway.zonedSchedule(
          id: milestone.id,
          title: T.t(milestone.titleKey, language: settings.language),
          body: T.t(milestone.bodyKey, language: settings.language),
          scheduledDate: scheduled,
          channelId: wordCountdownChannelId,
          channelName: T.t('Odliczanie WORD', language: settings.language),
          channelDescription: T.t(
            'Alerty przed zaplanowanym terminem egzaminu państwowego',
            language: settings.language,
          ),
          payload: '/exam',
        );
      } else {
        await _gateway.cancel(milestone.id);
      }
    }
  }

  /// Konfiguruje lub resetuje serwis na potrzeby testów jednostkowych.
  @visibleForTesting
  void configureForTest({
    LocalNotificationsGateway? gateway,
    DateTime Function()? nowProvider,
    SharedPreferences? prefs,
  }) {
    _gatewayOverride = gateway;
    _nowProvider = nowProvider;
    _prefs = prefs;
    _isInitialized = gateway != null;
  }

  @visibleForTesting
  void resetForTest() {
    _gatewayOverride = null;
    _nowProvider = null;
    _prefs = null;
    _onRouteRequested = null;
    _pendingLaunchRoute = null;
    _isInitialized = false;
  }
}
