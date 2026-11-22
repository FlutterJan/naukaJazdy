import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/database_startup_self_check_service.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DatabaseStartupSelfCheckService', () {
    test('returns clean report when SharedPreferences is empty or valid', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsKeys.licenseIndex: LicenseCategory.b.legacyIndex,
        AppSettingsKeys.languageIndex: AppLanguage.pl.legacyIndex,
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppLogger logger = AppLogger.detached();

      final StartupSelfCheckReport report =
          await DatabaseStartupSelfCheckService.verifyAndHeal(
        prefs,
        now: DateTime.utc(2026, 6, 1, 12, 0),
        logger: logger,
      );

      expect(report.isClean, isTrue);
      expect(report.didHeal, isFalse);
      expect(report.healedKeys, isEmpty);
      expect(logger.entries.length, 1);
      expect(logger.entries.single.level, AppLogLevel.info);
      expect(logger.entries.single.tag, DatabaseStartupSelfCheckService.logTag);
    });

    test(
      'salvages valid records from truncated JSON without throwing FormatException and allows clean app startup',
      () async {
        final String validExamJson = jsonEncode(<String, dynamic>{
          'id': 'exam_valid_1',
          'timestampMs': DateTime.utc(2026, 5, 20, 10, 0).millisecondsSinceEpoch,
          'licenseCategory': 'B',
          'score': 71,
          'totalPoints': 74,
          'passed': true,
          'durationSeconds': 912,
          'mode': 'word32',
        });
        final String corruptedExamHistory =
            '[$validExamJson,{"id":"exam_broken_2","score":42,"totalPoi';

        final String validQuestionProgressJson = jsonEncode(<String, dynamic>{
          'status': 'correct',
          'wrongCount': 0,
          'isFavorite': true,
          'lastAnsweredAtMs':
              DateTime.utc(2026, 5, 21, 9, 0).millisecondsSinceEpoch,
        });
        final String corruptedProgressB =
            '{"101":$validQuestionProgressJson,"102":{"status":"wrong","wrongCou';

        const String corruptedOskCourseJson =
            '{"studentFullName":"Jan Kowalski","pkkNumber":"12345678901234567890","moduleProgressById":{"mod_01":{"moduleId":"mod_01"';

        const String corruptedLockedPreviews =
            '{"4":[101,102,103],"5":[201,202';

        SharedPreferences.setMockInitialValues(<String, Object>{
          ExamHistoryRepository.storageKey: corruptedExamHistory,
          'user_progress_v2_B': corruptedProgressB,
          OskCourseRepository.storageKey: corruptedOskCourseJson,
          OskVoucherService.keyActiveVoucherJson: '{"payload":{"normalizedCode":',
          OskVoucherService.keyRedeemedCodes: '["OSK-2026-ABCD", ""]',
          SubscriptionService.keyLockedCatPreviews: corruptedLockedPreviews,
          AppSettingsKeys.licenseIndex: 99,
          AppSettingsKeys.languageIndex: -3,
        });

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final AppLogger logger = AppLogger.detached();

        final StartupSelfCheckReport report =
            await DatabaseStartupSelfCheckService.verifyAndHeal(
          prefs,
          now: DateTime.utc(2026, 6, 1, 12, 0),
          logger: logger,
        );

        expect(report.isClean, isFalse);
        expect(report.didHeal, isTrue);
        expect(report.normalizedLicenseCategory, isTrue);
        expect(report.normalizedLanguage, isTrue);
        expect(report.recoveredRecordsCount, greaterThanOrEqualTo(3));
        expect(
          report.healedKeys,
          containsAll(<String>[
            ExamHistoryRepository.storageKey,
            'user_progress_v2_B',
            OskCourseRepository.storageKey,
            OskVoucherService.keyActiveVoucherJson,
            OskVoucherService.keyRedeemedCodes,
            SubscriptionService.keyLockedCatPreviews,
            AppSettingsKeys.licenseIndex,
            AppSettingsKeys.languageIndex,
          ]),
        );
        expect(logger.entries.single.level, AppLogLevel.warning);

        // Weryfikacja normalizacji indeksów kategorii (B=1) i języka (PL=0).
        expect(
          prefs.getInt(AppSettingsKeys.licenseIndex),
          LicenseCategory.b.legacyIndex,
        );
        expect(
          prefs.getInt(AppSettingsKeys.languageIndex),
          AppLanguage.pl.legacyIndex,
        );
        final AppSettingsState settings =
            AppSettingsState.fromSharedPreferences(prefs);
        expect(settings.licenseCategory, LicenseCategory.b);
        expect(settings.language, AppLanguage.pl);

        // Weryfikacja, że repozytoria startują czysto i zachowały ocalałe rekordy.
        final ExamHistoryRepository examRepo =
            ExamHistoryRepository.detached(prefs: prefs);
        await examRepo.ensureInitialized(prefs: prefs);
        final List<ExamAttempt> attempts = examRepo.getAttempts();
        expect(attempts.length, 1);
        expect(attempts.single.id, 'exam_valid_1');
        expect(attempts.single.score, 71);

        final ProgressRepository progressRepo = ProgressRepository.detached();
        await progressRepo.ensureInitialized(prefs: prefs);
        final QuestionProgress? q101 =
            progressRepo.currentProgress.progressByLicense['B']?[101];
        expect(q101?.status, QuestionStatus.correct);
        expect(q101?.isFavorite, isTrue);

        final OskCourseRepository oskRepo = OskCourseRepository.detached();
        await oskRepo.ensureInitialized(prefs: prefs);
        expect(oskRepo.progress.studentFullName, 'Jan Kowalski');
        expect(oskRepo.progress.pkkNumber, '12345678901234567890');

        expect(
          prefs.getStringList(OskVoucherService.keyRedeemedCodes),
          <String>['OSK-2026-ABCD'],
        );

        final SubscriptionService subService = SubscriptionService.instance;
        subService.configure(prefs: prefs);
        expect(subService.state.lockedCategoryPreviewQuestionIds[4], <int>{
          101,
          102,
          103,
        });
      },
    );

    test(
      'detects clock rollback and revokes expired OSK voucher / PRO entitlement',
      () async {
        final DateTime lastVerified = DateTime.utc(2026, 6, 15, 12, 0);
        final DateTime voucherExpiredAt = DateTime.utc(2026, 6, 10, 12, 0);
        final DateTime rolledBackClock = DateTime.utc(2026, 6, 1, 12, 0);

        SharedPreferences.setMockInitialValues(<String, Object>{
          DatabaseStartupSelfCheckService.keyLastVerifiedClockMs:
              lastVerified.millisecondsSinceEpoch,
          SubscriptionService.keyIsProUser: true,
          SubscriptionService.keyEntitlementSource:
              EntitlementSource.oskSchoolVoucher.name,
          SubscriptionService.keyOskVoucherExpiresAtMs:
              voucherExpiredAt.millisecondsSinceEpoch,
          SubscriptionService.keyDailyExamDate: '2026-06-20',
          SubscriptionService.keyDailyExamsUsed: 1,
        });

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final AppLogger logger = AppLogger.detached();

        final StartupSelfCheckReport report =
            await DatabaseStartupSelfCheckService.verifyAndHeal(
          prefs,
          now: rolledBackClock,
          logger: logger,
        );

        expect(report.clockAnomalyDetected, isTrue);
        expect(report.repairedClockOrEntitlements, isTrue);
        expect(prefs.getBool(SubscriptionService.keyIsProUser), isFalse);
        expect(
          prefs.getString(SubscriptionService.keyEntitlementSource),
          EntitlementSource.none.name,
        );
        expect(prefs.getInt(SubscriptionService.keyDailyExamsUsed), 0);
      },
    );
  });
}
