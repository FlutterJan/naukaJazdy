import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppSettingsNotifier & T synchronization', () {
    test('defaults to LicenseCategory.b, AppLanguage.pl, ThemeMode.light and persists changes',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final initial = container.read(appSettingsProvider);
      expect(initial.licenseCategory, LicenseCategory.b);
      expect(initial.language, AppLanguage.pl);
      expect(initial.themeMode, ThemeMode.light);
      expect(initial.hapticsEnabled, isTrue);
      expect(initial.soundEnabled, isTrue);
      expect(initial.examDate, isNull);
      expect(initial.userJourneyMode, AppUserJourneyMode.selfStudyB2c);
      expect(initial.isLoaded, isTrue);

      final notifier = container.read(appSettingsProvider.notifier);
      final examDate = DateTime(2026, 12, 15);

      await notifier.setLicenseCategory(LicenseCategory.d);
      await notifier.setLanguage(AppLanguage.de);
      await notifier.setThemeMode(ThemeMode.dark);
      await notifier.setHapticsEnabled(false);
      await notifier.setSoundEnabled(false);
      await notifier.setExamDate(examDate);
      await notifier.setUserJourneyMode(AppUserJourneyMode.oskSchoolStudent);

      expect(T.aktualnyJezyk, AppLanguage.de.legacyIndex);
      expect(T.t('Nauka'), 'Lernen');
      expect(
        prefs.getString(AppSettingsKeys.userJourneyMode),
        AppUserJourneyMode.oskSchoolStudent.name,
      );

      // Nowy kontener z tym samym SharedPreferences powinien odtworzyć wszystkie wartości.
      final restoredContainer = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(restoredContainer.dispose);

      final restored = restoredContainer.read(appSettingsProvider);
      expect(restored.licenseCategory, LicenseCategory.d);
      expect(restored.language, AppLanguage.de);
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.hapticsEnabled, isFalse);
      expect(restored.soundEnabled, isFalse);
      expect(restored.examDate, examDate);
      expect(restored.userJourneyMode, AppUserJourneyMode.oskSchoolStudent);
      expect(T.aktualnyJezyk, AppLanguage.de.legacyIndex);

      await restoredContainer.read(appSettingsProvider.notifier).setExamDate(null);
      expect(restoredContainer.read(appSettingsProvider).examDate, isNull);
    });

    testWidgets('MyApp reacts immediately to language and themeMode changes',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pump();

      final element = tester.element(find.byType(MyApp));
      final container = ProviderScope.containerOf(element);

      expect(container.read(appSettingsProvider).licenseCategory, LicenseCategory.b);
      await container.read(appSettingsProvider.notifier).setLanguage(AppLanguage.uk);
      await container.read(appSettingsProvider.notifier).setThemeMode(ThemeMode.dark);
      await tester.pump();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);
      expect(T.aktualnyJezyk, AppLanguage.uk.legacyIndex);
      expect(T.t('Nauka'), 'Навчання');
    });
  });
}

