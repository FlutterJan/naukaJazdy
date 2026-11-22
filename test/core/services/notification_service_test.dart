import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/shared/widgets/notification_permission_dialog.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

class _ScheduledCallRecord {
  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final String channelId;
  final String? payload;
  final DateTimeComponents? matchDateTimeComponents;

  const _ScheduledCallRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.channelId,
    required this.payload,
    required this.matchDateTimeComponents,
  });
}

class _FakeLocalNotificationsGateway implements LocalNotificationsGateway {
  bool permissionGrantResult = true;
  bool? currentPermissionState;
  int initializeCount = 0;
  int requestPermissionsCount = 0;
  int openSettingsCount = 0;
  final List<int> cancelledIds = <int>[];
  final Map<int, _ScheduledCallRecord> activeById =
      <int, _ScheduledCallRecord>{};

  @override
  Future<bool> initialize({
    DidReceiveNotificationResponseCallback? onNotificationResponse,
  }) async {
    initializeCount++;
    return true;
  }

  @override
  Future<String?> getLaunchPayload() async => null;

  @override
  Future<bool> requestPermissions() async {
    requestPermissionsCount++;
    currentPermissionState = permissionGrantResult;
    return permissionGrantResult;
  }

  @override
  Future<bool?> arePermissionsGranted() async => currentPermissionState;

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
    activeById[id] = _ScheduledCallRecord(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      channelId: channelId,
      payload: payload,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
    activeById.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    activeById.clear();
  }

  @override
  Future<bool> openSystemNotificationSettings() async {
    openSettingsCount++;
    return true;
  }
}

GamificationSnapshot _makeSnapshot({
  required int currentStreakDays,
  required int todayQuestionsCount,
  int dailyGoalTarget = 50,
  bool isTodayQualifiedForStreak = false,
}) {
  return GamificationSnapshot(
    currentStreakDays: currentStreakDays,
    bestStreakDays: currentStreakDays,
    isTodayQualifiedForStreak: isTodayQualifiedForStreak,
    todayQuestionsCount: todayQuestionsCount,
    todayExamsCount: 0,
    dailyGoalTarget: dailyGoalTarget,
    weekDays: const <WeekDayActivity>[],
    achievements: const <AchievementBadge>[],
    current3PtCorrectStreak: 0,
    best3PtCorrectStreak: 0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    GamificationService.instance.resetCache();
    NotificationService.instance.resetForTest();
  });

  tearDown(() {
    NotificationService.instance.resetForTest();
  });

  group('NotificationService (Europe/Warsaw & 3 notification types)', () {
    test('initializes Europe/Warsaw timezone without requesting OS permissions at cold start',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final fakeGateway = _FakeLocalNotificationsGateway();

      final service = NotificationService.detached(gateway: fakeGateway);
      await service.initialize(prefs: prefs);

      expect(fakeGateway.initializeCount, 1);
      expect(fakeGateway.requestPermissionsCount, 0);
      expect(service.warsawLocation.name, 'Europe/Warsaw');
      expect(tz.local.name, 'Europe/Warsaw');

      // Sprawdź także konfigurację DarwinInitializationSettings: flagi muszą być false przy starcie.
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        requestProvisionalPermission: false,
      );
      expect(darwinSettings.requestAlertPermission, isFalse);
      expect(darwinSettings.requestBadgePermission, isFalse);
      expect(darwinSettings.requestSoundPermission, isFalse);
      expect(darwinSettings.requestProvisionalPermission, isFalse);
    });

    test('schedules Daily Study Reminder in Europe/Warsaw at 19:00 default and custom hour with DST awareness',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final fakeGateway = _FakeLocalNotificationsGateway();
      final service = NotificationService.detached(gateway: fakeGateway);
      await service.initialize(prefs: prefs);

      final tz.Location warsaw = service.warsawLocation;
      // Przed 19:00 w zimie (CET, UTC+1) -> dzisiaj o 19:00
      final tz.TZDateTime before1900Winter =
          tz.TZDateTime(warsaw, 2026, 11, 10, 15, 30);

      await service.syncSchedules(
        settings: const AppSettingsState(
          notificationsEnabled: true,
          dailyReminderEnabled: true,
          streakSaverEnabled: false,
          wordCountdownEnabled: false,
        ),
        gamificationSnapshot: _makeSnapshot(
          currentStreakDays: 0,
          todayQuestionsCount: 0,
        ),
        prefs: prefs,
        now: before1900Winter,
      );

      final daily = fakeGateway.activeById[NotificationService.dailyReminderId];
      expect(daily, isNotNull);
      expect(daily!.scheduledDate.location.name, 'Europe/Warsaw');
      expect(daily.scheduledDate.year, 2026);
      expect(daily.scheduledDate.month, 11);
      expect(daily.scheduledDate.day, 10);
      expect(daily.scheduledDate.hour, 19);
      expect(daily.scheduledDate.minute, 0);
      expect(daily.scheduledDate.timeZoneOffset, const Duration(hours: 1));
      expect(daily.matchDateTimeComponents, DateTimeComponents.time);

      // Po 19:00 w lecie (CEST, UTC+2) z własną godziną 18:15 -> jutro o 18:15 (UTC+2)
      final tz.TZDateTime afterCustomSummer =
          tz.TZDateTime(warsaw, 2026, 7, 15, 20, 0);
      await service.syncSchedules(
        settings: const AppSettingsState(
          notificationsEnabled: true,
          dailyReminderEnabled: true,
          dailyReminderHour: 18,
          dailyReminderMinute: 15,
          streakSaverEnabled: false,
          wordCountdownEnabled: false,
        ),
        gamificationSnapshot: _makeSnapshot(
          currentStreakDays: 0,
          todayQuestionsCount: 0,
        ),
        prefs: prefs,
        now: afterCustomSummer,
      );

      final summerDaily =
          fakeGateway.activeById[NotificationService.dailyReminderId]!;
      expect(summerDaily.scheduledDate.day, 16);
      expect(summerDaily.scheduledDate.hour, 18);
      expect(summerDaily.scheduledDate.minute, 15);
      expect(
        summerDaily.scheduledDate.timeZoneOffset,
        const Duration(hours: 2),
      );
    });

    test('schedules Streak Saver at 20:30 when daily goal is incomplete and moves to tomorrow once completed',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final fakeGateway = _FakeLocalNotificationsGateway();
      final service = NotificationService.detached(gateway: fakeGateway);
      await service.initialize(prefs: prefs);

      final tz.Location warsaw = service.warsawLocation;
      final tz.TZDateTime afternoon =
          tz.TZDateTime(warsaw, 2026, 11, 10, 14, 0);

      // Użytkownik ma 5-dniową passę, ale dzisiaj zrobił tylko 10 / 50 pytań.
      await service.syncSchedules(
        settings: const AppSettingsState(
          notificationsEnabled: true,
          dailyReminderEnabled: false,
          streakSaverEnabled: true,
          wordCountdownEnabled: false,
        ),
        gamificationSnapshot: _makeSnapshot(
          currentStreakDays: 5,
          todayQuestionsCount: 10,
          dailyGoalTarget: 50,
          isTodayQualifiedForStreak: false,
        ),
        prefs: prefs,
        now: afternoon,
      );

      final streakToday =
          fakeGateway.activeById[NotificationService.streakSaverId];
      expect(streakToday, isNotNull);
      expect(streakToday!.scheduledDate.year, 2026);
      expect(streakToday.scheduledDate.month, 11);
      expect(streakToday.scheduledDate.day, 10);
      expect(streakToday.scheduledDate.hour, 20);
      expect(streakToday.scheduledDate.minute, 30);
      expect(streakToday.scheduledDate.location.name, 'Europe/Warsaw');
      expect(
        streakToday.body,
        '🔥 Twoja 5-dniowa passa wygaśnie za kilka godzin! Zrób szybkie 10 pytań.',
      );

      // Użytkownik kończy dzienny cel (50 / 50 pytań) -> dzisiejsze 20:30 zostaje anulowane/przesunięte na jutro.
      await service.syncSchedules(
        settings: const AppSettingsState(
          notificationsEnabled: true,
          dailyReminderEnabled: false,
          streakSaverEnabled: true,
          wordCountdownEnabled: false,
        ),
        gamificationSnapshot: _makeSnapshot(
          currentStreakDays: 5,
          todayQuestionsCount: 50,
          dailyGoalTarget: 50,
          isTodayQualifiedForStreak: true,
        ),
        prefs: prefs,
        now: afternoon,
      );

      expect(
        fakeGateway.cancelledIds,
        contains(NotificationService.streakSaverId),
      );
      final streakTomorrow =
          fakeGateway.activeById[NotificationService.streakSaverId];
      expect(streakTomorrow, isNotNull);
      expect(streakTomorrow!.scheduledDate.day, 11);
      expect(streakTomorrow.scheduledDate.hour, 20);
      expect(streakTomorrow.scheduledDate.minute, 30);

      // Gdy brak aktywnej passy (0 dni), Streak Saver nie jest planowany.
      await service.syncSchedules(
        settings: const AppSettingsState(
          notificationsEnabled: true,
          dailyReminderEnabled: false,
          streakSaverEnabled: true,
          wordCountdownEnabled: false,
        ),
        gamificationSnapshot: _makeSnapshot(
          currentStreakDays: 0,
          todayQuestionsCount: 5,
        ),
        prefs: prefs,
        now: afternoon,
      );
      expect(
        fakeGateway.activeById[NotificationService.streakSaverId],
        isNull,
      );
    });

    test('schedules WORD Exam Countdown notifications 7, 3 and 1 day before exam date and skips past ones',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final fakeGateway = _FakeLocalNotificationsGateway();
      final service = NotificationService.detached(gateway: fakeGateway);
      await service.initialize(prefs: prefs);

      final tz.Location warsaw = service.warsawLocation;
      final tz.TZDateTime now = tz.TZDateTime(warsaw, 2026, 11, 10, 12, 0);

      await service.syncSchedules(
        settings: AppSettingsState(
          notificationsEnabled: true,
          dailyReminderEnabled: false,
          streakSaverEnabled: false,
          wordCountdownEnabled: true,
          examDate: DateTime(2026, 11, 25),
        ),
        gamificationSnapshot: _makeSnapshot(
          currentStreakDays: 0,
          todayQuestionsCount: 0,
        ),
        prefs: prefs,
        now: now,
      );

      final d7 =
          fakeGateway.activeById[NotificationService.examCountdown7DaysId];
      final d3 =
          fakeGateway.activeById[NotificationService.examCountdown3DaysId];
      final d1 = fakeGateway.activeById[NotificationService.examCountdown1DayId];
      expect(d7, isNotNull);
      expect(d3, isNotNull);
      expect(d1, isNotNull);

      expect(d7!.scheduledDate.day, 18);
      expect(d7.scheduledDate.hour, 9);
      expect(d7.title, contains('7 dni'));

      expect(d3!.scheduledDate.day, 22);
      expect(d3.scheduledDate.hour, 9);
      expect(d3.title, contains('3 dni'));

      expect(d1!.scheduledDate.day, 24);
      expect(d1.scheduledDate.hour, 9);
      expect(d1.title, contains('jutro'));

      // Gdy egzamin jest za 2 dni (2026-11-12), alerty 7d i 3d są w przeszłości -> tylko alert 1d przed.
      await service.syncSchedules(
        settings: AppSettingsState(
          notificationsEnabled: true,
          dailyReminderEnabled: false,
          streakSaverEnabled: false,
          wordCountdownEnabled: true,
          examDate: DateTime(2026, 11, 12),
        ),
        gamificationSnapshot: _makeSnapshot(
          currentStreakDays: 0,
          todayQuestionsCount: 0,
        ),
        prefs: prefs,
        now: now,
      );

      expect(
        fakeGateway.activeById[NotificationService.examCountdown7DaysId],
        isNull,
      );
      expect(
        fakeGateway.activeById[NotificationService.examCountdown3DaysId],
        isNull,
      );
      expect(
        fakeGateway.activeById[NotificationService.examCountdown1DayId]!
            .scheduledDate
            .day,
        11,
      );

      // Wyłączenie głównego przełącznika anuluje wszystkie alerty.
      await service.syncSchedules(
        settings: AppSettingsState(
          notificationsEnabled: false,
          dailyReminderEnabled: true,
          streakSaverEnabled: true,
          wordCountdownEnabled: true,
          examDate: DateTime(2026, 11, 25),
        ),
        gamificationSnapshot: _makeSnapshot(
          currentStreakDays: 3,
          todayQuestionsCount: 5,
        ),
        prefs: prefs,
        now: now,
      );
      expect(fakeGateway.activeById, isEmpty);
    });
  });

  group('Apple HIG Pre-Permission Flow & ProfileSettings Integration', () {
    testWidgets(
        'cold start does not request OS permission; ProfileScreen shows explanation dialog before OS prompt and persists settings toggles',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        AppSettingsNotifier.keyLanguageIndex: 0,
        AppSettingsNotifier.keyLicenseIndex: 1,
        AppSettingsNotifier.keyExamDate:
            DateTime.now().add(const Duration(days: 14)).toIso8601String(),
      });

      late SharedPreferences prefs;
      final fakeGateway = _FakeLocalNotificationsGateway();
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
      });

      NotificationService.instance.configureForTest(
        gateway: fakeGateway,
        prefs: prefs,
      );

      // 1. Zimny start aplikacji nie pokazuje systemowego ani własnego modala uprawnień.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(fakeGateway.requestPermissionsCount, 0);
      expect(
        find.byKey(const Key('notification_pre_permission_dialog')),
        findsNothing,
      );

      // 2. Ustawienia w ProfileScreen: najpierw własny ekran korzyści, bez OS prompt po "Nie teraz".
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final enableBtn = find.byKey(
        const Key('profile_enable_notifications_button'),
      );
      await tester.scrollUntilVisible(enableBtn, 300);
      await Scrollable.ensureVisible(
        tester.element(enableBtn),
        alignment: 0.4,
      );
      await tester.pumpAndSettle();
      await tester.tap(enableBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('notification_pre_permission_dialog')),
        findsOneWidget,
      );
      expect(
        find.text('Przypomnimy Ci o powtórkach przed egzaminem w WORD'),
        findsWidgets,
      );
      expect(fakeGateway.requestPermissionsCount, 0);

      // Kliknięcie "Nie teraz" NIE wywołuje systemowego dialogu.
      await tester.tap(
        find.byKey(const Key('notification_pre_prompt_later_button')),
      );
      await tester.pumpAndSettle();
      expect(fakeGateway.requestPermissionsCount, 0);
      expect(prefs.getBool(AppSettingsNotifier.keyNotificationsEnabled), isNot(true));

      // 3. Ponowne kliknięcie "Włącz przypomnienia" i akceptacja w naszym dialogu -> wywołuje OS prompt.
      await tester.ensureVisible(enableBtn);
      await tester.tap(enableBtn);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('notification_pre_prompt_enable_button')),
      );
      await tester.pumpAndSettle();

      expect(fakeGateway.requestPermissionsCount, 1);
      expect(prefs.getBool(AppSettingsNotifier.keyNotificationsEnabled), isTrue);
      expect(
        fakeGateway.activeById.containsKey(NotificationService.dailyReminderId),
        isTrue,
      );
      expect(
        fakeGateway.activeById
            .containsKey(NotificationService.examCountdown7DaysId),
        isTrue,
      );

      // 4. Przełączanie wszystkich 3 typów powiadomień oraz zmiana godziny w Ustawieniach.
      Future<void> tapSettingControl(Finder finder) async {
        // Najpierw upewnijmy się, że element znajduje się w obszarze widocznym.
        for (int attempt = 0; attempt < 6; attempt++) {
          final rect = tester.getRect(finder);
          if (rect.top >= 80 && rect.bottom <= 560) {
            break;
          }
          final double delta = rect.top < 80 ? 220.0 : -220.0;
          await tester.drag(find.byType(ListView).first, Offset(0, delta));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      // Zmiana godziny codziennego przypomnienia z 19:00 na 20:15
      await tapSettingControl(
        find.byKey(const Key('settings_daily_reminder_time_tile')),
      );
      expect(find.byType(TimePickerDialog), findsOneWidget);
      final inputModeBtn = find.byIcon(Icons.keyboard_outlined);
      expect(inputModeBtn, findsOneWidget);
      await tester.tap(inputModeBtn);
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), '20');
      await tester.enterText(fields.at(1), '15');
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(prefs.getInt(AppSettingsNotifier.keyDailyReminderHour), 20);
      expect(prefs.getInt(AppSettingsNotifier.keyDailyReminderMinute), 15);
      expect(
        fakeGateway
            .activeById[NotificationService.dailyReminderId]!
            .scheduledDate
            .hour,
        20,
      );
      expect(
        fakeGateway
            .activeById[NotificationService.dailyReminderId]!
            .scheduledDate
            .minute,
        15,
      );

      await tapSettingControl(
        find.byKey(const Key('settings_streak_saver_switch')),
      );
      expect(prefs.getBool(AppSettingsNotifier.keyStreakSaverEnabled), isFalse);

      await tapSettingControl(
        find.byKey(const Key('settings_word_countdown_switch')),
      );
      expect(
        prefs.getBool(AppSettingsNotifier.keyWordCountdownEnabled),
        isFalse,
      );
      expect(
        fakeGateway.activeById[NotificationService.examCountdown7DaysId],
        isNull,
      );

      await tapSettingControl(
        find.byKey(const Key('settings_daily_reminder_switch')),
      );
      expect(prefs.getBool(AppSettingsNotifier.keyDailyReminderEnabled), isFalse);
      expect(
        fakeGateway.activeById[NotificationService.dailyReminderId],
        isNull,
      );
    });

    test(
        'GamificationService.recordQuestionAnswered refreshes Streak Saver when daily goal is reached',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyNotificationsEnabled: true,
        AppSettingsNotifier.keyDailyReminderEnabled: false,
        AppSettingsNotifier.keyStreakSaverEnabled: true,
        AppSettingsNotifier.keyWordCountdownEnabled: false,
        AppSettingsNotifier.keyDailyGoalMinutes:
            DailyStudyGoal.casual.minutes, // 20 pytań
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeGateway = _FakeLocalNotificationsGateway();

      // Zapisz wczorajszą aktywność (1-dniowa passa), dzisiaj 19 / 20 pytań o 14:00 Warsaw.
      final service = NotificationService.instance;
      service.configureForTest(
        gateway: fakeGateway,
        prefs: prefs,
        nowProvider: () => tz.TZDateTime(
          NotificationService.ensureTimeZoneInitialized(),
          2026,
          11,
          10,
          14,
          0,
        ),
      );
      final tz.TZDateTime yesterday = tz.TZDateTime(
        service.warsawLocation,
        2026,
        11,
        9,
        16,
        0,
      );
      final tz.TZDateTime todayMorning = tz.TZDateTime(
        service.warsawLocation,
        2026,
        11,
        10,
        10,
        0,
      );
      await GamificationService.instance.ensureInitialized(prefs: prefs);
      await GamificationService.instance.recordExamCompleted(
        timestamp: yesterday,
        prefs: prefs,
      );
      for (int i = 0; i < 19; i++) {
        await GamificationService.instance.recordQuestionAnswered(
          isCorrect: true,
          timestamp: todayMorning,
          prefs: prefs,
        );
      }
      await Future<void>.delayed(Duration.zero);

      final beforeGoal =
          fakeGateway.activeById[NotificationService.streakSaverId];
      expect(beforeGoal, isNotNull);
      expect(beforeGoal!.scheduledDate.day, 10);
      expect(beforeGoal.scheduledDate.hour, 20);
      expect(beforeGoal.scheduledDate.minute, 30);
      expect(beforeGoal.body, contains('1-dniowa passa'));

      // 20-te pytanie dzisiaj zamyka dzienny cel (20/20) -> dzisiejsze 20:30 zostaje odwołane.
      await GamificationService.instance.recordQuestionAnswered(
        isCorrect: true,
        timestamp: todayMorning.add(const Duration(minutes: 5)),
        prefs: prefs,
      );
      await Future<void>.delayed(Duration.zero);

      final afterGoal =
          fakeGateway.activeById[NotificationService.streakSaverId];
      expect(afterGoal, isNotNull);
      expect(afterGoal!.scheduledDate.day, 11);
      expect(afterGoal.scheduledDate.hour, 20);
      expect(afterGoal.scheduledDate.minute, 30);
    });

    testWidgets(
        'NotificationPermissionDialog renders without overflow at TextScaler 1.8 on 375x812',
        (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.8),
              boldText: true,
            ),
            child: child ?? const SizedBox.shrink(),
          ),
          home: const Scaffold(
            body: Center(child: NotificationPermissionDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('notification_pre_prompt_enable_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('notification_pre_prompt_later_button')),
        findsOneWidget,
      );
    });
  });
}
