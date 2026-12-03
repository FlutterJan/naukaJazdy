import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:nauka_jazdy/core/providers/app_settings_models.dart';

/// Opcjonalny provider wstępnie zainicjalizowanego `SharedPreferences`.
/// Nadpisywany w `main.dart` przez `ProviderScope(overrides: ...)`, dzięki czemu
/// ustawienia (w tym kategoria B i język) są dostępne od pierwszej klatki.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

/// Główny provider ustawień aplikacji.
final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);

/// Notifier zarządzający ustawieniami aplikacji oraz ich trwałością w `SharedPreferences`.
class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const String keyLicenseIndex = AppSettingsKeys.licenseIndex;
  static const String keyLanguageIndex = AppSettingsKeys.languageIndex;
  static const String keyThemeMode = AppSettingsKeys.themeMode;
  static const String keyHapticsEnabled = AppSettingsKeys.hapticsEnabled;
  static const String keySoundEnabled = AppSettingsKeys.soundEnabled;
  static const String keyExamDate = AppSettingsKeys.examDate;
  static const String keyDailyGoalMinutes = AppSettingsKeys.dailyGoalMinutes;
  static const String keyOnboardingCompleted =
      AppSettingsKeys.onboardingCompleted;
  static const String keyNotificationsEnabled =
      AppSettingsKeys.notificationsEnabled;
  static const String keyDailyReminderEnabled =
      AppSettingsKeys.dailyReminderEnabled;
  static const String keyDailyReminderHour = AppSettingsKeys.dailyReminderHour;
  static const String keyDailyReminderMinute =
      AppSettingsKeys.dailyReminderMinute;
  static const String keyStreakSaverEnabled =
      AppSettingsKeys.streakSaverEnabled;
  static const String keyWordCountdownEnabled =
      AppSettingsKeys.wordCountdownEnabled;
  static const String keyPjmModeEnabled = AppSettingsKeys.pjmModeEnabled;
  static const String keyDyslexiaTtsModeEnabled =
      AppSettingsKeys.dyslexiaTtsModeEnabled;
  static const String keyUserJourneyMode = AppSettingsKeys.userJourneyMode;

  SharedPreferences? _prefs;
  bool _hasStartedAsyncLoad = false;

  @override
  AppSettingsState build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    if (_prefs != null) {
      final loaded = AppSettingsState.fromSharedPreferences(_prefs!);
      T.syncFromLanguage(loaded.language);
      HapticService.syncEnabled(loaded.hapticsEnabled);
      return loaded;
    }

    const fallback = AppSettingsState();
    T.syncFromLanguage(fallback.language);
    HapticService.syncEnabled(fallback.hapticsEnabled);

    if (!_hasStartedAsyncLoad) {
      _hasStartedAsyncLoad = true;
      _loadAsync();
    }

    return fallback;
  }

  Future<void> _loadAsync() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    _prefs = prefs;
    final loaded = AppSettingsState.fromSharedPreferences(prefs);
    T.syncFromLanguage(loaded.language);
    HapticService.syncEnabled(loaded.hapticsEnabled);
    state = loaded;
  }

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> _syncNotifications(SharedPreferences prefs) async {
    await NotificationService.instance.syncIfInitialized(
      settings: state,
      prefs: prefs,
    );
  }

  /// Zmienia wybraną kategorię prawa jazdy i zapisuje ją trwale w `SharedPreferences`.
  Future<void> setLicenseCategory(LicenseCategory category) async {
    state = state.copyWith(licenseCategory: category, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setInt(keyLicenseIndex, category.legacyIndex);
    await _syncNotifications(prefs);
  }

  /// Przełącza kategorię prawa jazdy do przodu (`step = 1`) lub do tyłu (`step = -1`).
  Future<void> cycleLicenseCategory({int step = 1}) async {
    const values = LicenseCategory.values;
    final int nextIndex =
        (state.licenseCategory.index + step % values.length + values.length) %
            values.length;
    await setLicenseCategory(values[nextIndex]);
  }

  /// Zmienia język aplikacji i pytań oraz natychmiast synchronizuje klasę [T].
  Future<void> setLanguage(AppLanguage language) async {
    T.syncFromLanguage(language);
    state = state.copyWith(language: language, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setInt(keyLanguageIndex, language.legacyIndex);
    await _syncNotifications(prefs);
  }

  /// Przełącza język interfejsu do przodu (`step = 1`) lub do tyłu (`step = -1`).
  Future<void> cycleLanguage({int step = 1}) async {
    const values = AppLanguage.values;
    final int nextIndex =
        (state.language.index + step % values.length + values.length) %
            values.length;
    await setLanguage(values[nextIndex]);
  }

  /// Zmienia tryb motywu (`ThemeMode.system`, `light`, `dark`).
  Future<void> setThemeMode(ThemeMode themeMode) async {
    state = state.copyWith(themeMode: themeMode, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setString(keyThemeMode, themeMode.name);
  }

  /// Włącza lub wyłącza wibracje haptyczne.
  Future<void> setHapticsEnabled(bool enabled) async {
    HapticService.syncEnabled(enabled);
    state = state.copyWith(hapticsEnabled: enabled, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyHapticsEnabled, enabled);
  }

  /// Włącza lub wyłącza efekty dźwiękowe.
  Future<void> setSoundEnabled(bool enabled) async {
    state = state.copyWith(soundEnabled: enabled, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keySoundEnabled, enabled);
  }

  /// Ustawia lub usuwa datę planowanego egzaminu państwowego i aktualizuje alerty WORD.
  Future<void> setExamDate(DateTime? examDate) async {
    state = state.copyWith(
      examDate: examDate,
      clearExamDate: examDate == null,
      isLoaded: true,
    );
    final prefs = await _getPrefs();
    if (examDate == null) {
      await prefs.remove(keyExamDate);
    } else {
      await prefs.setString(keyExamDate, examDate.toIso8601String());
    }
    await _syncNotifications(prefs);
  }

  /// Ustawia dzienny cel nauki (czas i liczba pytań) oraz przelicza Streak Saver.
  Future<void> setDailyGoal(DailyStudyGoal goal) async {
    state = state.copyWith(dailyGoal: goal, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setInt(keyDailyGoalMinutes, goal.minutes);
    await _syncNotifications(prefs);
  }

  /// Zapisuje flagę ukończenia ekranu powitalnego (`onboarding_completed`).
  Future<void> setOnboardingCompleted(bool completed) async {
    state = state.copyWith(onboardingCompleted: completed, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyOnboardingCompleted, completed);
  }

  /// Oznacza onboarding jako ukończony i trwale zapisuje `onboarding_completed = true`.
  Future<void> completeOnboarding() => setOnboardingCompleted(true);

  /// Ustawia główną zgodę użytkownika na lokalne przypomnienia i aktualizuje harmonogram.
  Future<void> setNotificationsEnabled(bool enabled) async {
    state = state.copyWith(notificationsEnabled: enabled, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyNotificationsEnabled, enabled);
    await _syncNotifications(prefs);
  }

  /// Włącza lub wyłącza codzienne przypomnienie o nauce.
  Future<void> setDailyReminderEnabled(bool enabled) async {
    state = state.copyWith(dailyReminderEnabled: enabled, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyDailyReminderEnabled, enabled);
    await _syncNotifications(prefs);
  }

  /// Ustawia wybraną godzinę codziennego przypomnienia (domyślnie `19:00`).
  Future<void> setDailyReminderTime(TimeOfDay time) async {
    final int hour = time.hour.clamp(0, 23);
    final int minute = time.minute.clamp(0, 59);
    state = state.copyWith(
      dailyReminderHour: hour,
      dailyReminderMinute: minute,
      isLoaded: true,
    );
    final prefs = await _getPrefs();
    await prefs.setInt(keyDailyReminderHour, hour);
    await prefs.setInt(keyDailyReminderMinute, minute);
    await _syncNotifications(prefs);
  }

  /// Włącza lub wyłącza przypomnienie Ochrony Passy (Streak Saver o 20:30).
  Future<void> setStreakSaverEnabled(bool enabled) async {
    state = state.copyWith(streakSaverEnabled: enabled, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyStreakSaverEnabled, enabled);
    await _syncNotifications(prefs);
  }

  /// Włącza lub wyłącza odliczanie do egzaminu WORD (7 dni, 3 dni, 1 dzień przed).
  Future<void> setWordCountdownEnabled(bool enabled) async {
    state = state.copyWith(wordCountdownEnabled: enabled, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyWordCountdownEnabled, enabled);
    await _syncNotifications(prefs);
  }

  /// Włącza lub wyłącza tryb Polskiego Języka Migowego (PJM).
  Future<void> setPjmModeEnabled(bool enabled) async {
    state = state.copyWith(pjmModeEnabled: enabled, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyPjmModeEnabled, enabled);
  }

  /// Włącza lub wyłącza tryb przyjazny dysleksji i czytanie głosowe pytań (TTS).
  Future<void> setDyslexiaTtsModeEnabled(bool enabled) async {
    state = state.copyWith(dyslexiaTtsModeEnabled: enabled, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyDyslexiaTtsModeEnabled, enabled);
  }

  /// Zmienia tryb ścieżki użytkownika (samodzielna nauka B2C vs kursant OSK).
  Future<void> setUserJourneyMode(AppUserJourneyMode mode) async {
    state = state.copyWith(userJourneyMode: mode, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setString(keyUserJourneyMode, mode.name);
  }

  /// Odświeża stan ustawień bezpośrednio z [prefs] (np. po migracji z wersji 1.0).
  Future<void> reloadFromPrefs(SharedPreferences prefs) async {
    _prefs = prefs;
    final loaded = AppSettingsState.fromSharedPreferences(prefs);
    T.syncFromLanguage(loaded.language);
    HapticService.syncEnabled(loaded.hapticsEnabled);
    state = loaded;
    await _syncNotifications(prefs);
  }
}

/// Bezpieczny builder ustawień: korzysta z `Consumer` gdy w drzewie jest
/// `ProviderScope`, a w izolowanych testach widżetowych bez `ProviderScope`
/// zwraca domyślny `AppSettingsState`.
class AppSettingsScopeBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, AppSettingsState settings) builder;

  const AppSettingsScopeBuilder({
    super.key,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasProviderScope = context
            .findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
        null;
    if (!hasProviderScope) {
      return builder(context, const AppSettingsState());
    }
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, _) =>
          builder(context, ref.watch(appSettingsProvider)),
    );
  }
}
