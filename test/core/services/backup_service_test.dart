import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/backup_service.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBackupPlatformGateway implements BackupPlatformGateway {
  final Directory tempDir;
  String? sharedFilePath;
  String? sharedFileName;
  String? sharedSubject;
  final ShareResultStatus shareStatusToReturn = ShareResultStatus.success;
  String? pickedJsonToReturn;
  String? clipboardText;

  _FakeBackupPlatformGateway({
    required this.tempDir,
  });

  @override
  Future<Directory> getTemporaryDirectory() async => tempDir;

  @override
  Future<ShareResultStatus> shareBackupFile({
    required String filePath,
    required String fileName,
    required String subject,
    Rect? sharePositionOrigin,
  }) async {
    sharedFilePath = filePath;
    sharedFileName = fileName;
    sharedSubject = subject;
    return shareStatusToReturn;
  }

  @override
  Future<String?> pickBackupJsonContent() async => pickedJsonToReturn;

  @override
  Future<void> writeClipboardText(String text) async {
    clipboardText = text;
  }

  @override
  Future<String?> readClipboardText() async => clipboardText;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late _FakeBackupPlatformGateway fakeGateway;

  setUp(() async {
    T.aktualnyJezyk = 0;
    tempDir = await Directory.systemTemp.createTemp('prawko_backup_test_');
    fakeGateway = _FakeBackupPlatformGateway(tempDir: tempDir);
    BackupService.instance.configureForTest(
      gateway: fakeGateway,
      nowProvider: () => DateTime(2026, 11, 10, 21, 26),
    );
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await ProgressRepository.instance.clearAllProgress(prefs: prefs);
    await ExamHistoryRepository.instance.clearHistory(prefs: prefs);
    DrivingLessonsRepository.instance.resetCache();
    GamificationService.instance.resetCache();
  });

  tearDown(() async {
    BackupService.instance.resetForTest();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('BackupService serialization, checksum validation & restore', () {
    test('generateFileName formats prawko_pro_backup_YYYYMMDD.json', () {
      expect(
        BackupService.generateFileName(DateTime(2026, 11, 10)),
        'prawko_pro_backup_20261110.json',
      );
      expect(
        BackupService.generateFileName(DateTime(2026, 2, 5)),
        'prawko_pro_backup_20260205.json',
      );
    });

    test(
        'exports full learning state (progress, SM-2, exams, driving lessons, gamification, settings) and restores losslessly after full wipe',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLicenseIndex: LicenseCategory.c.legacyIndex,
        AppSettingsNotifier.keyLanguageIndex: AppLanguage.en.legacyIndex,
        AppSettingsNotifier.keyThemeMode: ThemeMode.dark.name,
        AppSettingsNotifier.keyHapticsEnabled: false,
        AppSettingsNotifier.keySoundEnabled: false,
        AppSettingsNotifier.keyExamDate: DateTime(2026, 12, 15).toIso8601String(),
        AppSettingsNotifier.keyDailyGoalMinutes: DailyStudyGoal.intense.minutes,
        AppSettingsNotifier.keyOnboardingCompleted: true,
        AppSettingsNotifier.keyNotificationsEnabled: true,
        AppSettingsNotifier.keyDailyReminderEnabled: true,
        AppSettingsNotifier.keyDailyReminderHour: 20,
        AppSettingsNotifier.keyDailyReminderMinute: 15,
        AppSettingsNotifier.keyStreakSaverEnabled: true,
        AppSettingsNotifier.keyWordCountdownEnabled: false,
        ExamSimulationModeNotifier.prefsKey: ExamSimulationMode.training.name,
        'road_sign_quiz_best_score_v1': 9,
        'road_sign_quiz_best_streak_v1': 7,
        'intersections_completed_cards_v1': <String>['card_1', 'card_4'],
      });
      final sourcePrefs = await SharedPreferences.getInstance();

      final progressRepo = ProgressRepository.detached();
      await progressRepo.syncFromPrefs(sourcePrefs);

      // Odpowiedzi i wieloetapowy stan SuperMemo SM-2.
      final day1 = DateTime(2026, 11, 1, 10, 0);
      await SpacedRepetitionService.recordAnswer(
        licenseCode: 'C',
        questionId: 101,
        isCorrect: true,
        progressRepo: progressRepo,
        answeredAt: day1,
      );
      await SpacedRepetitionService.recordAnswer(
        licenseCode: 'C',
        questionId: 101,
        isCorrect: true,
        progressRepo: progressRepo,
        answeredAt: day1.add(const Duration(days: 1)),
      );
      await SpacedRepetitionService.recordAnswer(
        licenseCode: 'C',
        questionId: 101,
        isCorrect: true,
        progressRepo: progressRepo,
        answeredAt: day1.add(const Duration(days: 4)),
      );
      await SpacedRepetitionService.recordAnswer(
        licenseCode: 'C',
        questionId: 102,
        isCorrect: false,
        progressRepo: progressRepo,
        answeredAt: day1.add(const Duration(days: 2)),
      );
      await progressRepo.setFavorite(
        licenseCode: 'C',
        questionId: 102,
        isFavorite: true,
        explanationHint: 'Ustąp pojazdowi z prawej strony',
      );
      await progressRepo.saveLastQuestionIndex(
        4,
        LicenseCategory.c.legacyIndex,
        19,
      );

      final expectedSm2Mastered = SpacedRepetitionService.getStateForQuestion(
        licenseCode: 'C',
        questionId: 101,
        progressRepo: progressRepo,
      );
      expect(expectedSm2Mastered.masteryLevel, MasteryLevel.mastered);
      expect(expectedSm2Mastered.repetitions, 3);
      expect(expectedSm2Mastered.intervalDays, 7);

      // Historia egzaminów WORD i formaty dodatkowe.
      final historyRepo = ExamHistoryRepository.detached(prefs: sourcePrefs);
      await historyRepo.ensureInitialized(prefs: sourcePrefs);
      await historyRepo.recordAttempt(
        id: 'exam_1',
        date: DateTime(2026, 11, 5, 18, 30),
        licenseCategory: 'C',
        score: 71,
        durationSeconds: 410,
        wrongQuestionIds: const <int>[102],
        testIndex: -1,
        examMode: ExamSimulationMode.officialWord,
        prefs: sourcePrefs,
      );
      await historyRepo.recordAttempt(
        id: 'exam_2',
        date: DateTime(2026, 11, 8, 19, 10),
        licenseCategory: 'C',
        score: 74,
        durationSeconds: 350,
        testIndex: 3,
        examMode: ExamSimulationMode.training,
        prefs: sourcePrefs,
      );
      await ExamFormatStatsStore.saveSprintLastResult(
        sourcePrefs,
        licenseIndex: LicenseCategory.c.legacyIndex,
        score: 23,
      );
      await ExamFormatStatsStore.saveSuddenDeathStreak(
        sourcePrefs,
        licenseIndex: LicenseCategory.c.legacyIndex,
        streak: 18,
      );

      // Dziennik Moich Jazd.
      final lessonsRepo = DrivingLessonsRepository.detached();
      await lessonsRepo.ensureInitialized(prefs: sourcePrefs);
      await lessonsRepo.setTargetHours(40.0);
      await lessonsRepo.addOrUpdateEntry(
        DrivingLessonEntry(
          id: 'lesson_1',
          date: DateTime(2026, 11, 6, 16, 0),
          durationHours: 2.0,
          instructorName: 'Instruktor Tomasz',
          practicedTags: const <String>['Ronda', 'Parkowanie równoległe'],
          rating: 5,
          isExtraLesson: false,
          note: 'Spokojna jazda po centrum',
        ),
      );

      // Eksport i udostępnienie pliku prawko_pro_backup_20261110.json.
      final backupService = BackupService.detached(
        gateway: fakeGateway,
        nowProvider: () => DateTime(2026, 11, 10, 21, 26),
      );
      final exportResult = await backupService.exportAndShareBackup(
        prefs: sourcePrefs,
        progressRepository: progressRepo,
        examHistoryRepository: historyRepo,
        drivingLessonsRepository: lessonsRepo,
      );

      expect(exportResult.fileName, 'prawko_pro_backup_20261110.json');
      expect(fakeGateway.sharedFileName, 'prawko_pro_backup_20261110.json');
      expect(exportResult.questionsCount, 2);
      expect(exportResult.examsCount, 2);
      expect(exportResult.lessonsCount, 1);
      expect(exportResult.favoritesCount, 1);
      expect(exportResult.sm2Count, 2);
      expect(File(fakeGateway.sharedFilePath!).existsSync(), isTrue);

      final Map<String, dynamic> decodedExport =
          jsonDecode(exportResult.jsonContent) as Map<String, dynamic>;
      expect(decodedExport['format'], BackupService.backupFormatId);
      expect(decodedExport['version'], 1);
      expect(decodedExport['checksumAlgorithm'], 'sha256');
      expect(decodedExport['payload'], isA<Map<String, dynamic>>());

      // Symulacja czystego iPhone'a po ponownej instalacji (całkowity reset prefs & repozytoriów).
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final cleanPrefs = await SharedPreferences.getInstance();
      final restoredProgressRepo = ProgressRepository.detached();
      await restoredProgressRepo.syncFromPrefs(cleanPrefs);
      final restoredHistoryRepo = ExamHistoryRepository.detached(
        prefs: cleanPrefs,
      );
      await restoredHistoryRepo.ensureInitialized(prefs: cleanPrefs);
      final restoredLessonsRepo = DrivingLessonsRepository.detached();
      await restoredLessonsRepo.ensureInitialized(prefs: cleanPrefs);
      final restoredGamification = GamificationService.detached();
      restoredGamification.syncFromPrefs(cleanPrefs);

      expect(restoredProgressRepo.getAnsweredCountForQuestions('C', [101, 102]), 0);
      expect(restoredHistoryRepo.getAttempts(), isEmpty);
      expect(restoredLessonsRepo.entries, isEmpty);

      // Przywrócenie z pliku (przekazanego przez FilePicker gateway).
      fakeGateway.pickedJsonToReturn =
          await File(fakeGateway.sharedFilePath!).readAsString();
      final restoreSummary = await backupService.pickAndRestoreBackup(
        prefs: cleanPrefs,
        progressRepository: restoredProgressRepo,
        examHistoryRepository: restoredHistoryRepo,
        drivingLessonsRepository: restoredLessonsRepo,
        gamificationService: restoredGamification,
      );

      expect(restoreSummary, isNotNull);
      expect(restoreSummary!.restoredQuestionsCount, 2);
      expect(restoreSummary.restoredExamsCount, 2);
      expect(restoreSummary.restoredFavoritesCount, 1);
      expect(restoreSummary.restoredSm2Count, 2);
      expect(restoreSummary.restoredLessonsCount, 1);
      expect(restoreSummary.licenseCategory, LicenseCategory.c);
      expect(restoreSummary.language, AppLanguage.en);

      // Weryfikacja przywrócenia ustawień.
      final restoredSettings = AppSettingsState.fromSharedPreferences(cleanPrefs);
      expect(restoredSettings.licenseCategory, LicenseCategory.c);
      expect(restoredSettings.language, AppLanguage.en);
      expect(restoredSettings.themeMode, ThemeMode.dark);
      expect(restoredSettings.hapticsEnabled, isFalse);
      expect(restoredSettings.soundEnabled, isFalse);
      expect(restoredSettings.dailyGoal, DailyStudyGoal.intense);
      expect(restoredSettings.examDate, DateTime(2026, 12, 15));
      expect(restoredSettings.notificationsEnabled, isTrue);
      expect(restoredSettings.dailyReminderHour, 20);
      expect(restoredSettings.dailyReminderMinute, 15);
      expect(restoredSettings.wordCountdownEnabled, isFalse);
      expect(
        cleanPrefs.getString(ExamSimulationModeNotifier.prefsKey),
        ExamSimulationMode.training.name,
      );

      // Weryfikacja ProgressRepository i SM-2.
      expect(
        restoredProgressRepo.getAnsweredCountForQuestions('C', [101, 102]),
        2,
      );
      expect(
        restoredProgressRepo.isQuestionFavorite(102, licenseCode: 'C'),
        isTrue,
      );
      expect(
        restoredProgressRepo.getLastQuestionIndex(
          4,
          LicenseCategory.c.legacyIndex,
        ),
        19,
      );
      expect(
        restoredProgressRepo.getLastThematicCategoryIndex(
          LicenseCategory.c.legacyIndex,
        ),
        4,
      );
      expect(
        restoredProgressRepo.getSavedHints(),
        contains('Ustąp pojazdowi z prawej strony'),
      );

      final restoredSm2Mastered = SpacedRepetitionService.getStateForQuestion(
        licenseCode: 'C',
        questionId: 101,
        progressRepo: restoredProgressRepo,
      );
      expect(restoredSm2Mastered, expectedSm2Mastered);

      final restoredSm2Mistake = SpacedRepetitionService.getStateForQuestion(
        licenseCode: 'C',
        questionId: 102,
        progressRepo: restoredProgressRepo,
      );
      expect(restoredSm2Mistake.masteryLevel, MasteryLevel.hardMistake);

      // Weryfikacja ExamHistoryRepository + Sprint/Sudden Death.
      final restoredAttempts = restoredHistoryRepo.getAttempts(
        licenseCategory: 'C',
      );
      expect(restoredAttempts, hasLength(2));
      expect(restoredAttempts.first.score, 74);
      expect(restoredAttempts.last.wrongQuestionIds, const <int>[102]);
      final restoredSprint = ExamFormatStatsStore.readSprintLastResult(
        cleanPrefs,
        LicenseCategory.c.legacyIndex,
      );
      expect(restoredSprint?.score, 23);
      expect(
        ExamFormatStatsStore.readSuddenDeathBestStreak(
          cleanPrefs,
          LicenseCategory.c.legacyIndex,
        ),
        18,
      );

      // Weryfikacja DrivingLessonsRepository i dodatkowych statystyk.
      expect(restoredLessonsRepo.targetHours, 40.0);
      expect(restoredLessonsRepo.entries, hasLength(1));
      expect(restoredLessonsRepo.entries.single.durationHours, 2.0);
      expect(
        restoredLessonsRepo.entries.single.instructorName,
        'Instruktor Tomasz',
      );
      expect(restoredLessonsRepo.entries.single.note, 'Spokojna jazda po centrum');
      expect(cleanPrefs.getInt('road_sign_quiz_best_score_v1'), 9);
      expect(cleanPrefs.getInt('road_sign_quiz_best_streak_v1'), 7);
      expect(
        cleanPrefs.getStringList('intersections_completed_cards_v1'),
        const <String>['card_1', 'card_4'],
      );
    });

    test(
        'rejects tampered checksum, corrupt JSON, and unsupported future version without touching existing local data',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLicenseIndex: LicenseCategory.b.legacyIndex,
      });
      final prefs = await SharedPreferences.getInstance();
      final progressRepo = ProgressRepository.detached();
      await progressRepo.syncFromPrefs(prefs);
      await progressRepo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 500,
        isCorrect: true,
      );

      final historyRepo = ExamHistoryRepository.detached(prefs: prefs);
      await historyRepo.ensureInitialized(prefs: prefs);
      final lessonsRepo = DrivingLessonsRepository.detached();
      await lessonsRepo.ensureInitialized(prefs: prefs);

      final backupService = BackupService.detached(
        gateway: fakeGateway,
        nowProvider: () => DateTime(2026, 11, 10),
      );
      final validExport = await backupService.buildBackupJson(
        prefs: prefs,
        progressRepository: progressRepo,
        examHistoryRepository: historyRepo,
        drivingLessonsRepository: lessonsRepo,
      );

      // Nowy stan lokalny (pytanie 777), którego nie wolno nadpisać uszkodzoną kopią.
      await progressRepo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 777,
        isCorrect: false,
      );

      // 1. Zmodyfikowany payload bez aktualizacji SHA-256 checksum.
      final Map<String, dynamic> tamperedDoc =
          jsonDecode(validExport.jsonContent) as Map<String, dynamic>;
      ((tamperedDoc['payload'] as Map<String, dynamic>)['settings']
          as Map<String, dynamic>)['licenseCategory'] = 'A';
      await expectLater(
        () => backupService.restoreFromJsonString(
          jsonEncode(tamperedDoc),
          prefs: prefs,
          progressRepository: progressRepo,
          examHistoryRepository: historyRepo,
          drivingLessonsRepository: lessonsRepo,
        ),
        throwsA(
          isA<BackupValidationException>().having(
            (e) => e.code,
            'code',
            BackupValidationErrorCode.invalidChecksum,
          ),
        ),
      );

      // 2. Przyszła nieobsługiwana wersja schematu kopii.
      final Map<String, dynamic> futureDoc =
          jsonDecode(validExport.jsonContent) as Map<String, dynamic>;
      futureDoc['version'] = 99;
      await expectLater(
        () => backupService.restoreFromJsonString(
          jsonEncode(futureDoc),
          prefs: prefs,
          progressRepository: progressRepo,
          examHistoryRepository: historyRepo,
          drivingLessonsRepository: lessonsRepo,
        ),
        throwsA(
          isA<BackupValidationException>().having(
            (e) => e.code,
            'code',
            BackupValidationErrorCode.unsupportedVersion,
          ),
        ),
      );

      // 3. Zepsuty JSON.
      await expectLater(
        () => backupService.restoreFromJsonString(
          '{not-valid-json',
          prefs: prefs,
          progressRepository: progressRepo,
          examHistoryRepository: historyRepo,
          drivingLessonsRepository: lessonsRepo,
        ),
        throwsA(
          isA<BackupValidationException>().having(
            (e) => e.code,
            'code',
            BackupValidationErrorCode.invalidJson,
          ),
        ),
      );

      // Istniejące dane lokalne pozostały całkowicie nienaruszone.
      expect(progressRepo.getAnsweredCountForQuestions('B', [500, 777]), 2);
      expect(
        progressRepo.getQuestionProgress('B', 777).status,
        QuestionStatus.wrong,
      );
    });
  });

  group('ProfileScreen Backup & Restore UI integration', () {
    testWidgets(
        'exports backup file via share sheet, restores valid JSON with summary dialog ("Przywrócono X pytań i Y egzaminów") and handles invalid checksum cleanly at 1.8x text scale',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 812));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
        AppSettingsNotifier.keyLicenseIndex: 1,
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await ProgressRepository.instance.syncFromPrefs(prefs);
        for (final int qId in const <int>[11, 12, 13]) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: qId,
            isCorrect: true,
          );
        }
        await ExamHistoryRepository.instance.recordAttempt(
          id: 'att_1',
          date: DateTime(2026, 11, 9, 12, 0),
          licenseCategory: 'B',
          score: 70,
          durationSeconds: 300,
          prefs: prefs,
        );
        await ExamHistoryRepository.instance.recordAttempt(
          id: 'att_2',
          date: DateTime(2026, 11, 10, 14, 0),
          licenseCategory: 'B',
          score: 74,
          durationSeconds: 280,
          prefs: prefs,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.8),
              ),
              child: child!,
            ),
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final backupCard = find.byKey(const Key('profile_backup_section_card'));
      await tester.scrollUntilVisible(
        backupCard,
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(backupCard, findsOneWidget);
      expect(
        find.text('Zapisane dane: 3 pytań • 2 egzaminów • 0 jazd'),
        findsOneWidget,
      );

      // 1. Eksport pliku przez natywny arkusz udostępniania.
      final exportBtn = find.byKey(const Key('profile_export_backup_button'));
      await tester.scrollUntilVisible(
        exportBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        await tester.tap(exportBtn);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(fakeGateway.sharedFileName, 'prawko_pro_backup_20261110.json');
      final String exportedJson =
          await File(fakeGateway.sharedFilePath!).readAsString();
      expect(
        find.text('Wyeksportowano kopię: prawko_pro_backup_20261110.json'),
        findsOneWidget,
      );

      // Wyczyść bieżący stan przed przywróceniem kopii.
      await tester.runAsync(() async {
        await ProgressRepository.instance.clearAllProgress(prefs: prefs);
        await ExamHistoryRepository.instance.clearHistory(prefs: prefs);
      });
      expect(
        ProgressRepository.instance.getAnsweredCountForQuestions('B', [11, 12, 13]),
        0,
      );

      // 2. Przywrócenie kopii z dysku z podsumowaniem ("Przywrócono 3 pytań i 2 egzaminów").
      fakeGateway.pickedJsonToReturn = exportedJson;
      final restoreBtn = find.byKey(const Key('profile_restore_backup_button'));
      await tester.scrollUntilVisible(
        restoreBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        await tester.tap(restoreBtn);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('backup_restore_summary_dialog')),
        findsOneWidget,
      );
      expect(
        find.text('Przywrócono 3 pytań i 2 egzaminów'),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const Key('backup_restore_summary_close_button')),
      );
      await tester.pumpAndSettle();

      expect(
        ProgressRepository.instance.getAnsweredCountForQuestions('B', [11, 12, 13]),
        3,
      );
      expect(ExamHistoryRepository.instance.getAttempts(), hasLength(2));

      // 3. Próba przywrócenia uszkodzonej kopii ze schowka wyświetla czytelny błąd.
      fakeGateway.clipboardText = exportedJson.replaceFirst('"score": 74', '"score": 99');
      final restoreClipBtn = find.byKey(
        const Key('profile_restore_backup_clipboard_button'),
      );
      await tester.scrollUntilVisible(
        restoreClipBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        await tester.tap(restoreClipBtn);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('backup_restore_error_dialog')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Nieprawidłowa suma kontrolna'),
        findsOneWidget,
      );
      await tester.tap(find.text('Zamknij'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
