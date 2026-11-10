import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/data_migration_service.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('DataMigrationService (v1.0 -> v2.0)', () {
    test(
        'losslessly migrates v1.0 settings, favorites, progress, hints and exam results',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': 2, // Kat. C
        'jezykIndex': 1, // EN
        'saved_question_indices': <String>['99', '100'],
        'ListaZadan': <String>['290', '355', '400'],
        '290': <String>['290', 'true', 'true'],
        // 355 celowo bez rekordu towarzyszącego (gołe ID w ListaZadan -> ulubione)
        '400': <String>['400', 'true', 'false'], // rozwiązane, ale nieulubione
        'ulubione_podpowiedzi': <String>[
          '  Zasada prawej ręki  ',
          '',
          'Zasada prawej ręki',
          'Pieszy na przejściu ma pierwszeństwo',
        ],
        'answered_count_category_0': 15,
        'answered_count_category_3_2': '7',
        'progress_category_4_2': 22,
        'test_result_kat_2_index_0': jsonEncode(<String, Object>{
          'score': 70,
          'maxPoints': 74,
          'date': '2026-10-01T12:00:00.000',
          'durationSeconds': 420,
        }),
        'test_result_kat_2_index_-1': '68',
        'test_result_kat_1_index_4': '65/74',
      });

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final ProgressRepository progressRepo = ProgressRepository.detached();
      final ExamHistoryRepository historyRepo =
          ExamHistoryRepository.detached(prefs: prefs);
      final DataMigrationService migrationService =
          DataMigrationService.detached();

      final ProviderContainer container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      // Uruchamiamy AppSettingsNotifier przed migracją, aby zweryfikować aktualizację stanu na żywo.
      final AppSettingsNotifier settingsNotifier =
          container.read(appSettingsProvider.notifier);

      final DataMigrationResult result = await migrationService.migrateIfNeeded(
        prefs: prefs,
        settingsNotifier: settingsNotifier,
        progressRepository: progressRepo,
        examHistoryRepository: historyRepo,
        nowProvider: () => DateTime(2026, 11, 10, 12, 0),
      );

      expect(result.didMigrate, isTrue);
      expect(result.previousSchemaVersion, isNull);
      expect(result.currentSchemaVersion, DataMigrationService.currentSchemaVersion);
      expect(result.migratedLicenseCategory, LicenseCategory.c);
      expect(result.migratedLanguage, AppLanguage.en);
      expect(result.migratedExamCount, 3);
      expect(result.markedOnboardingCompleted, isTrue);

      // 1. AppSettingsNotifier + SharedPreferences
      final AppSettingsState settingsState = container.read(appSettingsProvider);
      expect(settingsState.licenseCategory, LicenseCategory.c);
      expect(settingsState.language, AppLanguage.en);
      expect(settingsState.onboardingCompleted, isTrue);
      expect(T.aktualnyJezyk, AppLanguage.en.legacyIndex);
      expect(prefs.getInt(DataMigrationService.schemaVersionKey), 2);
      expect(prefs.getBool(AppSettingsNotifier.keyOnboardingCompleted), isTrue);

      // 2. ProgressRepository (ulubione pytania, podpowiedzi, pozycje w działach)
      expect(progressRepo.selectedLicenseCode, 'C');
      expect(progressRepo.selectedLanguageIndex, AppLanguage.en.legacyIndex);
      expect(progressRepo.isQuestionFavorite(99, licenseCode: 'C'), isTrue);
      expect(progressRepo.isQuestionFavorite(100, licenseCode: 'C'), isTrue);
      expect(progressRepo.isQuestionFavorite(290, licenseCode: 'C'), isTrue);
      expect(progressRepo.isQuestionFavorite(355, licenseCode: 'C'), isTrue);
      expect(progressRepo.isQuestionFavorite(400, licenseCode: 'C'), isFalse);
      expect(progressRepo.getFavoriteQuestionIds(), [99, 100, 290, 355]);
      expect(
        progressRepo.getSavedHints(),
        <String>[
          'Zasada prawej ręki',
          'Pieszy na przejściu ma pierwszeństwo',
        ],
      );
      expect(progressRepo.getLastQuestionIndex(0, 2), 15);
      expect(progressRepo.getLastQuestionIndex(3, 2), 7);
      expect(progressRepo.getLastQuestionIndex(4, 2), 22);

      // 3. ExamHistoryRepository (zestawy + egzamin losowy)
      final cAttempts = historyRepo.getAttempts(
        licenseCategory: 'C',
        newestFirst: false,
      );
      expect(cAttempts, hasLength(2));
      expect(cAttempts[0].score, 70);
      expect(cAttempts[0].maxPoints, 74);
      expect(cAttempts[0].passed, isTrue);
      expect(cAttempts[0].testIndex, 0);
      expect(cAttempts[0].durationSeconds, 420);

      expect(cAttempts[1].score, 68);
      expect(cAttempts[1].passed, isTrue);
      expect(cAttempts[1].testIndex, -1);
      expect(cAttempts[1].isRandomWordExam, isTrue);

      final bAttempts = historyRepo.getAttempts(licenseCategory: 'B');
      expect(bAttempts, hasLength(1));
      expect(bAttempts.first.score, 65);
      expect(bAttempts.first.maxPoints, 74);
      expect(bAttempts.first.passed, isFalse);
      expect(bAttempts.first.testIndex, 4);

      // 4. Ponowne wywołanie przy schema_version == 2 jest idempotentne (brak duplikatów).
      final DataMigrationResult secondRun =
          await migrationService.migrateIfNeeded(
        prefs: prefs,
        settingsNotifier: settingsNotifier,
        progressRepository: progressRepo,
        examHistoryRepository: historyRepo,
      );
      expect(secondRun.didMigrate, isFalse);
      expect(historyRepo.getAttempts(), hasLength(3));
    });

    test(
        'migrates settings even when schema_version == 1 and keeps onboarding false if no questions were solved',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'schema_version': 1,
        'kategoriaIndex': 0, // Kat. A
        'jezykIndex': 2, // DE
        'answered_count_category_0': 0,
      });

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final ProgressRepository progressRepo = ProgressRepository.detached();
      final ExamHistoryRepository historyRepo =
          ExamHistoryRepository.detached(prefs: prefs);
      final DataMigrationService migrationService =
          DataMigrationService.detached();

      final ProviderContainer container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final DataMigrationResult result = await migrationService.migrateIfNeeded(
        prefs: prefs,
        settingsNotifier: container.read(appSettingsProvider.notifier),
        progressRepository: progressRepo,
        examHistoryRepository: historyRepo,
      );

      expect(result.didMigrate, isTrue);
      expect(result.previousSchemaVersion, 1);
      expect(result.markedOnboardingCompleted, isFalse);

      final AppSettingsState state = container.read(appSettingsProvider);
      expect(state.licenseCategory, LicenseCategory.a);
      expect(state.language, AppLanguage.de);
      expect(state.onboardingCompleted, isFalse);
      expect(prefs.getInt(DataMigrationService.schemaVersionKey), 2);
      expect(prefs.getBool(AppSettingsNotifier.keyOnboardingCompleted), isNull);
    });

    test('sets schema_version = 2 without skipping onboarding on fresh 2.0 install',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final DataMigrationResult result =
          await DataMigrationService.detached().migrateIfNeeded(
        prefs: prefs,
        progressRepository: ProgressRepository.detached(),
        examHistoryRepository: ExamHistoryRepository.detached(prefs: prefs),
      );

      expect(result.didMigrate, isFalse);
      expect(result.previousSchemaVersion, isNull);
      expect(result.currentSchemaVersion, 2);
      expect(result.markedOnboardingCompleted, isFalse);
      expect(prefs.getInt(DataMigrationService.schemaVersionKey), 2);
      expect(prefs.getBool(AppSettingsNotifier.keyOnboardingCompleted), isNull);
    });
  });
}
