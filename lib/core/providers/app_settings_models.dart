import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Klucze trwałości ustawień w [SharedPreferences].
abstract final class AppSettingsKeys {
  static const String licenseIndex = 'kategoriaIndex';
  static const String languageIndex = 'jezykIndex';
  static const String themeMode = 'app_theme_mode';
  static const String hapticsEnabled = 'app_haptics_enabled';
  static const String soundEnabled = 'app_sound_enabled';
  static const String examDate = 'app_exam_date';
  static const String dailyGoalMinutes = 'app_daily_goal_minutes';
  static const String onboardingCompleted = 'onboarding_completed';
  static const String notificationsEnabled = 'app_notifications_enabled';
  static const String dailyReminderEnabled = 'app_daily_reminder_enabled';
  static const String dailyReminderHour = 'app_daily_reminder_hour';
  static const String dailyReminderMinute = 'app_daily_reminder_minute';
  static const String streakSaverEnabled = 'app_streak_saver_enabled';
  static const String wordCountdownEnabled = 'app_word_countdown_enabled';
  static const String pjmModeEnabled = 'app_pjm_mode_enabled';
  static const String dyslexiaTtsModeEnabled = 'app_dyslexia_tts_mode_enabled';
  static const String userJourneyMode = 'app_user_journey_mode_v1';
}

/// Tryb ścieżki użytkownika: nauka samodzielna B2C vs kursant szkoły jazdy OSK (B2B).
enum AppUserJourneyMode {
  selfStudyB2c,
  oskSchoolStudent;

  static AppUserJourneyMode fromStorage(String? value) {
    return switch (value?.trim()) {
      'oskSchoolStudent' => AppUserJourneyMode.oskSchoolStudent,
      _ => AppUserJourneyMode.selfStudyB2c,
    };
  }
}

/// Dostępne kategorie prawa jazdy w aplikacji (domyślnie `LicenseCategory.b`).
enum LicenseCategory {
  a('A', 0),
  b('B', 1),
  c('C', 2),
  d('D', 3),
  t('T', 4);

  final String code;
  final int legacyIndex;

  const LicenseCategory(this.code, this.legacyIndex);

  static LicenseCategory fromIndex(int? index) {
    if (index == null || index < 0 || index >= values.length) {
      return LicenseCategory.b;
    }
    return values[index];
  }

  static LicenseCategory fromCode(String? code) {
    final String? normalized = code?.trim().toUpperCase();
    for (final category in values) {
      if (category.code == normalized) {
        return category;
      }
    }
    return LicenseCategory.b;
  }
}

/// Dostępne języki interfejsu i bazy pytań.
enum AppLanguage {
  pl('PL', 'pl', 0),
  en('ENG', 'en', 1),
  de('GER', 'de', 2),
  uk('UKR', 'uk', 3);

  final String shortLabel;
  final String code;
  final int legacyIndex;

  const AppLanguage(this.shortLabel, this.code, this.legacyIndex);

  static AppLanguage fromIndex(int? index) {
    if (index == null || index < 0 || index >= values.length) {
      return AppLanguage.pl;
    }
    return values[index];
  }

  static AppLanguage fromCode(String? code) {
    final String? normalized = code?.trim().toLowerCase();
    return switch (normalized) {
      'en' || 'eng' => AppLanguage.en,
      'de' || 'ger' => AppLanguage.de,
      'uk' || 'ukr' || 'ua' => AppLanguage.uk,
      _ => AppLanguage.pl,
    };
  }
}

/// Dzienny cel nauki w stylu aplikacji edukacyjnych (czas / liczba pytań).
enum DailyStudyGoal {
  casual(minutes: 5, questions: 20, label: 'Luźny'),
  regular(minutes: 15, questions: 50, label: 'Rekomendowany'),
  intense(minutes: 25, questions: 80, label: 'Intensywny'),
  express(minutes: 40, questions: 120, label: 'Ekspresowy');

  final int minutes;
  final int questions;
  final String label;

  const DailyStudyGoal({
    required this.minutes,
    required this.questions,
    required this.label,
  });

  static DailyStudyGoal fromMinutes(int? minutes) {
    for (final goal in values) {
      if (goal.minutes == minutes) return goal;
    }
    return DailyStudyGoal.regular;
  }
}

/// Niezmienny stan globalnych ustawień aplikacji.
@immutable
class AppSettingsState {
  static const int defaultDailyReminderHour = 19;
  static const int defaultDailyReminderMinute = 0;

  final LicenseCategory licenseCategory;
  final AppLanguage language;
  final ThemeMode themeMode;
  final bool hapticsEnabled;
  final bool soundEnabled;
  final DateTime? examDate;
  final DailyStudyGoal dailyGoal;
  final bool onboardingCompleted;
  final bool notificationsEnabled;
  final bool dailyReminderEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final bool streakSaverEnabled;
  final bool wordCountdownEnabled;
  final bool pjmModeEnabled;
  final bool dyslexiaTtsModeEnabled;
  final AppUserJourneyMode userJourneyMode;
  final bool isLoaded;

  const AppSettingsState({
    this.licenseCategory = LicenseCategory.b,
    this.language = AppLanguage.pl,
    this.themeMode = ThemeMode.light,
    this.hapticsEnabled = true,
    this.soundEnabled = true,
    this.examDate,
    this.dailyGoal = DailyStudyGoal.regular,
    this.onboardingCompleted = false,
    this.notificationsEnabled = false,
    this.dailyReminderEnabled = true,
    this.dailyReminderHour = defaultDailyReminderHour,
    this.dailyReminderMinute = defaultDailyReminderMinute,
    this.streakSaverEnabled = true,
    this.wordCountdownEnabled = true,
    this.pjmModeEnabled = false,
    this.dyslexiaTtsModeEnabled = false,
    this.userJourneyMode = AppUserJourneyMode.selfStudyB2c,
    this.isLoaded = false,
  });

  /// Wybrana godzina codziennego przypomnienia o nauce (domyślnie `19:00`).
  TimeOfDay get dailyReminderTime =>
      TimeOfDay(hour: dailyReminderHour, minute: dailyReminderMinute);

  /// Sformatowana etykieta godziny przypomnienia (`HH:mm`).
  String get formattedDailyReminderTime =>
      '${dailyReminderHour.toString().padLeft(2, '0')}:'
      '${dailyReminderMinute.toString().padLeft(2, '0')}';

  /// Odczytuje stan ustawień z podanego [SharedPreferences].
  factory AppSettingsState.fromSharedPreferences(SharedPreferences prefs) {
    final LicenseCategory licenseCategory =
        LicenseCategory.fromIndex(prefs.getInt(AppSettingsKeys.licenseIndex));
    final AppLanguage language =
        AppLanguage.fromIndex(prefs.getInt(AppSettingsKeys.languageIndex));
    final ThemeMode themeMode =
        parseThemeMode(prefs.getString(AppSettingsKeys.themeMode));
    final bool hapticsEnabled =
        prefs.getBool(AppSettingsKeys.hapticsEnabled) ?? true;
    final bool soundEnabled =
        prefs.getBool(AppSettingsKeys.soundEnabled) ?? true;
    final String? rawDate = prefs.getString(AppSettingsKeys.examDate);
    final DateTime? examDate =
        rawDate != null ? DateTime.tryParse(rawDate) : null;
    final DailyStudyGoal dailyGoal = DailyStudyGoal.fromMinutes(
      prefs.getInt(AppSettingsKeys.dailyGoalMinutes),
    );
    final bool onboardingCompleted =
        prefs.getBool(AppSettingsKeys.onboardingCompleted) ?? false;
    final bool notificationsEnabled =
        prefs.getBool(AppSettingsKeys.notificationsEnabled) ?? false;
    final bool dailyReminderEnabled =
        prefs.getBool(AppSettingsKeys.dailyReminderEnabled) ?? true;
    final int dailyReminderHour =
        (prefs.getInt(AppSettingsKeys.dailyReminderHour) ??
                defaultDailyReminderHour)
            .clamp(0, 23);
    final int dailyReminderMinute =
        (prefs.getInt(AppSettingsKeys.dailyReminderMinute) ??
                defaultDailyReminderMinute)
            .clamp(0, 59);
    final bool streakSaverEnabled =
        prefs.getBool(AppSettingsKeys.streakSaverEnabled) ?? true;
    final bool wordCountdownEnabled =
        prefs.getBool(AppSettingsKeys.wordCountdownEnabled) ?? true;
    final bool pjmModeEnabled =
        prefs.getBool(AppSettingsKeys.pjmModeEnabled) ?? false;
    final bool dyslexiaTtsModeEnabled =
        prefs.getBool(AppSettingsKeys.dyslexiaTtsModeEnabled) ?? false;
    final AppUserJourneyMode userJourneyMode = AppUserJourneyMode.fromStorage(
      prefs.getString(AppSettingsKeys.userJourneyMode),
    );

    return AppSettingsState(
      licenseCategory: licenseCategory,
      language: language,
      themeMode: themeMode,
      hapticsEnabled: hapticsEnabled,
      soundEnabled: soundEnabled,
      examDate: examDate,
      dailyGoal: dailyGoal,
      onboardingCompleted: onboardingCompleted,
      notificationsEnabled: notificationsEnabled,
      dailyReminderEnabled: dailyReminderEnabled,
      dailyReminderHour: dailyReminderHour,
      dailyReminderMinute: dailyReminderMinute,
      streakSaverEnabled: streakSaverEnabled,
      wordCountdownEnabled: wordCountdownEnabled,
      pjmModeEnabled: pjmModeEnabled,
      dyslexiaTtsModeEnabled: dyslexiaTtsModeEnabled,
      userJourneyMode: userJourneyMode,
      isLoaded: true,
    );
  }

  static ThemeMode parseThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  AppSettingsState copyWith({
    LicenseCategory? licenseCategory,
    AppLanguage? language,
    ThemeMode? themeMode,
    bool? hapticsEnabled,
    bool? soundEnabled,
    DateTime? examDate,
    bool clearExamDate = false,
    DailyStudyGoal? dailyGoal,
    bool? onboardingCompleted,
    bool? notificationsEnabled,
    bool? dailyReminderEnabled,
    int? dailyReminderHour,
    int? dailyReminderMinute,
    bool? streakSaverEnabled,
    bool? wordCountdownEnabled,
    bool? pjmModeEnabled,
    bool? dyslexiaTtsModeEnabled,
    AppUserJourneyMode? userJourneyMode,
    bool? isLoaded,
  }) {
    return AppSettingsState(
      licenseCategory: licenseCategory ?? this.licenseCategory,
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      examDate: clearExamDate ? null : (examDate ?? this.examDate),
      dailyGoal: dailyGoal ?? this.dailyGoal,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderHour: dailyReminderHour ?? this.dailyReminderHour,
      dailyReminderMinute: dailyReminderMinute ?? this.dailyReminderMinute,
      streakSaverEnabled: streakSaverEnabled ?? this.streakSaverEnabled,
      wordCountdownEnabled: wordCountdownEnabled ?? this.wordCountdownEnabled,
      pjmModeEnabled: pjmModeEnabled ?? this.pjmModeEnabled,
      dyslexiaTtsModeEnabled:
          dyslexiaTtsModeEnabled ?? this.dyslexiaTtsModeEnabled,
      userJourneyMode: userJourneyMode ?? this.userJourneyMode,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettingsState &&
        other.licenseCategory == licenseCategory &&
        other.language == language &&
        other.themeMode == themeMode &&
        other.hapticsEnabled == hapticsEnabled &&
        other.soundEnabled == soundEnabled &&
        other.examDate == examDate &&
        other.dailyGoal == dailyGoal &&
        other.onboardingCompleted == onboardingCompleted &&
        other.notificationsEnabled == notificationsEnabled &&
        other.dailyReminderEnabled == dailyReminderEnabled &&
        other.dailyReminderHour == dailyReminderHour &&
        other.dailyReminderMinute == dailyReminderMinute &&
        other.streakSaverEnabled == streakSaverEnabled &&
        other.wordCountdownEnabled == wordCountdownEnabled &&
        other.pjmModeEnabled == pjmModeEnabled &&
        other.dyslexiaTtsModeEnabled == dyslexiaTtsModeEnabled &&
        other.userJourneyMode == userJourneyMode &&
        other.isLoaded == isLoaded;
  }

  @override
  int get hashCode => Object.hash(
        licenseCategory,
        language,
        themeMode,
        hapticsEnabled,
        soundEnabled,
        examDate,
        dailyGoal,
        onboardingCompleted,
        notificationsEnabled,
        dailyReminderEnabled,
        dailyReminderHour,
        dailyReminderMinute,
        streakSaverEnabled,
        wordCountdownEnabled,
        pjmModeEnabled,
        dyslexiaTtsModeEnabled,
        userJourneyMode,
        isLoaded,
      );
}
