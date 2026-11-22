import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/backup_service.dart';
import 'package:nauka_jazdy/core/services/notification_service.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/services/quick_actions_service.dart';
import 'package:nauka_jazdy/core/services/review_prompt_service.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() {
    PlatformEnv.resetOverridesForTesting();
    QuickActionsService.resetForTest();
  });

  group('PlatformEnv facade', () {
    test('reports host test environment defaults safely', () {
      expect(PlatformEnv.isWeb, isFalse);
      expect(PlatformEnv.isFlutterTest, isTrue);
      expect(PlatformEnv.isDesktopBrowser, isFalse);
      expect(PlatformEnv.operatingSystem, isNotEmpty);
      expect(PlatformEnv.pathSeparator, isNotEmpty);
    });

    test('supports Web and desktop browser overrides and resets cleanly', () {
      PlatformEnv.setOverridesForTesting(
        const PlatformEnvOverrides(
          isWeb: true,
          isIOS: false,
          isAndroid: false,
          isDesktopBrowser: true,
          isFlutterTest: false,
          operatingSystem: 'web',
          operatingSystemVersion: 'browser',
          pathSeparator: '/',
        ),
      );

      expect(PlatformEnv.isWeb, isTrue);
      expect(PlatformEnv.isIOS, isFalse);
      expect(PlatformEnv.isAndroid, isFalse);
      expect(PlatformEnv.isDesktopBrowser, isTrue);
      expect(PlatformEnv.isFlutterTest, isFalse);
      expect(PlatformEnv.operatingSystem, 'web');
      expect(PlatformEnv.operatingSystemVersion, 'browser');
      expect(PlatformEnv.pathSeparator, '/');

      PlatformEnv.resetOverridesForTesting();

      expect(PlatformEnv.isWeb, isFalse);
      expect(PlatformEnv.isFlutterTest, isTrue);
    });
  });

  group('Web fallback behavior for services', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      PlatformEnv.setOverridesForTesting(
        const PlatformEnvOverrides(
          isWeb: true,
          isIOS: false,
          isAndroid: false,
          isDesktopBrowser: true,
          isFlutterTest: false,
          operatingSystem: 'web',
          operatingSystemVersion: 'browser',
          pathSeparator: '/',
        ),
      );
    });

    test('AppLogger builds diagnostic report with web platform metadata', () {
      final logger = AppLogger.detached(
        nowProvider: () => DateTime.utc(2026, 11, 22, 12, 0),
      );
      logger.info('WebTest', 'Diagnostic smoke check');

      final report = logger.buildDiagnosticReport();
      expect(report, contains('Platforma: web (browser)'));
      expect(report, contains('Diagnostic smoke check'));
    });

    test('OfflineMediaManager streams on Web without disk File operations',
        () async {
      bool directoryResolverCalled = false;
      final manager = OfflineMediaManager.detached(
        directoryResolver: () async {
          directoryResolverCalled = true;
          throw StateError('Should not resolve disk directory on Web');
        },
        questionsProvider: (LicenseCategory category) => const <QuestionModel>[
          QuestionModel(
            lp: 1,
            id: 1,
            questionText: <String, String>{'pl': 'Pytanie testowe'},
            answers: <String, List<String>>{},
            correctAnswer: 'Tak',
            mediaFileName: 'test_video.mp4',
            mediaType: MediaType.video,
            licenseCategories: <String>['B'],
            points: 3,
            thematicCategory: 'Test',
            explanationPl: 'Wyjaśnienie testowe',
          ),
        ],
      );

      await manager.initialize();

      expect(manager.isInitialized, isTrue);
      expect(directoryResolverCalled, isFalse);
      expect(
        manager.getCachedMediaFileSync('test_video.mp4', MediaType.video),
        isNull,
      );
      expect(
        await manager.getCachedMediaFile('test_video.mp4', MediaType.video),
        isNull,
      );

      await manager.clearAllCache();
      expect(manager.state.totalCachedFiles, 0);
    });

    test('PluginBackupPlatformGateway stores backup bytes in memory on Web',
        () async {
      const gateway = PluginBackupPlatformGateway();
      final payload = jsonEncode(<String, Object?>{'version': 1, 'ok': true});

      final path = await gateway.writeBackupFile(
        fileName: 'prawko_pro_backup_web.json',
        jsonContent: payload,
      );

      expect(path, 'web-memory://prawko_pro_backup_web.json');
    });

    test(
        'NotificationService, ReviewPromptService and QuickActionsService fall back safely on Web',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final notifications = NotificationService.detached();
      await notifications.initialize(prefs: prefs);
      expect(notifications.isInitialized, isTrue);

      final review = ReviewPromptService.detached();
      final prompted = await review.maybeRequestReviewAfterExam(
        score: 74,
        maxPoints: 74,
        examFormat: ExamFormat.fullWord,
        prefs: prefs,
      );
      expect(prompted, isFalse);

      await QuickActionsService.instance.initialize(language: AppLanguage.pl);
      expect(QuickActionsService.instance.isInitialized, isTrue);
    });
  });
}
