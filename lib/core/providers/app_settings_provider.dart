import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  final LicenseCategory licenseCategory;
  final AppLanguage language;
  final ThemeMode themeMode;
  final bool hapticsEnabled;
  final bool soundEnabled;
  final DateTime? examDate;
  final DailyStudyGoal dailyGoal;
  final bool onboardingCompleted;
  final bool isLoaded;

  const AppSettingsState({
    this.licenseCategory = LicenseCategory.b,
    this.language = AppLanguage.pl,
    this.themeMode = ThemeMode.system,
    this.hapticsEnabled = true,
    this.soundEnabled = true,
    this.examDate,
    this.dailyGoal = DailyStudyGoal.regular,
    this.onboardingCompleted = false,
    this.isLoaded = false,
  });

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
        isLoaded,
      );
}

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
  static const String keyLicenseIndex = 'kategoriaIndex';
  static const String keyLanguageIndex = 'jezykIndex';
  static const String keyThemeMode = 'app_theme_mode';
  static const String keyHapticsEnabled = 'app_haptics_enabled';
  static const String keySoundEnabled = 'app_sound_enabled';
  static const String keyExamDate = 'app_exam_date';
  static const String keyDailyGoalMinutes = 'app_daily_goal_minutes';
  static const String keyOnboardingCompleted = 'onboarding_completed';

  SharedPreferences? _prefs;
  bool _hasStartedAsyncLoad = false;

  @override
  AppSettingsState build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    if (_prefs != null) {
      final loaded = _readStateFromPrefs(_prefs!);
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
    final loaded = _readStateFromPrefs(prefs);
    T.syncFromLanguage(loaded.language);
    HapticService.syncEnabled(loaded.hapticsEnabled);
    state = loaded;
  }

  AppSettingsState _readStateFromPrefs(SharedPreferences prefs) {
    final LicenseCategory licenseCategory =
        LicenseCategory.fromIndex(prefs.getInt(keyLicenseIndex));
    final AppLanguage language =
        AppLanguage.fromIndex(prefs.getInt(keyLanguageIndex));
    final ThemeMode themeMode = _parseThemeMode(prefs.getString(keyThemeMode));
    final bool hapticsEnabled = prefs.getBool(keyHapticsEnabled) ?? true;
    final bool soundEnabled = prefs.getBool(keySoundEnabled) ?? true;
    final String? rawDate = prefs.getString(keyExamDate);
    final DateTime? examDate =
        rawDate != null ? DateTime.tryParse(rawDate) : null;
    final DailyStudyGoal dailyGoal = DailyStudyGoal.fromMinutes(
      prefs.getInt(keyDailyGoalMinutes),
    );
    final bool onboardingCompleted =
        prefs.getBool(keyOnboardingCompleted) ?? false;

    return AppSettingsState(
      licenseCategory: licenseCategory,
      language: language,
      themeMode: themeMode,
      hapticsEnabled: hapticsEnabled,
      soundEnabled: soundEnabled,
      examDate: examDate,
      dailyGoal: dailyGoal,
      onboardingCompleted: onboardingCompleted,
      isLoaded: true,
    );
  }

  static ThemeMode _parseThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  /// Zmienia wybraną kategorię prawa jazdy i zapisuje ją trwale w `SharedPreferences`.
  Future<void> setLicenseCategory(LicenseCategory category) async {
    state = state.copyWith(licenseCategory: category, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setInt(keyLicenseIndex, category.legacyIndex);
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

  /// Ustawia lub usuwa datę planowanego egzaminu państwowego.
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
  }

  /// Ustawia dzienny cel nauki (czas i liczba pytań).
  Future<void> setDailyGoal(DailyStudyGoal goal) async {
    state = state.copyWith(dailyGoal: goal, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setInt(keyDailyGoalMinutes, goal.minutes);
  }

  /// Zapisuje flagę ukończenia ekranu powitalnego (`onboarding_completed`).
  Future<void> setOnboardingCompleted(bool completed) async {
    state = state.copyWith(onboardingCompleted: completed, isLoaded: true);
    final prefs = await _getPrefs();
    await prefs.setBool(keyOnboardingCompleted, completed);
  }

  /// Oznacza onboarding jako ukończony i trwale zapisuje `onboarding_completed = true`.
  Future<void> completeOnboarding() => setOnboardingCompleted(true);
}

