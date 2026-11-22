import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_device_sync_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cross_device_pairing_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_gzip_codec.dart';
import 'package:nauka_jazdy/features/osk/services/osk_gzip_codec_web.dart'
    as web_gzip;
import 'package:nauka_jazdy/features/osk/services/osk_qr_matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskGzipCodec & Web GZIP compatibility', () {
    test('Web pure-Dart GZIP roundtrip & interoperability with dart:io gzip',
        () {
      const String sample =
          '{"studentFullName":"Jan Kowalski","oskAccessCode":"OSK-WAW-01",'
          '"completedSlideIds":["m01_s01","m01_s02","m02_s01"]}';
      final List<int> input = utf8.encode(sample);

      final List<int> webCompressed = web_gzip.encodeGzip(input);
      final List<int> ioDecompressed = gzip.decode(webCompressed);
      expect(utf8.decode(ioDecompressed), sample);

      final List<int> ioCompressed = gzip.encode(input);
      final List<int> webDecompressed = web_gzip.decodeGzip(ioCompressed);
      expect(utf8.decode(webDecompressed), sample);

      final List<int> codecCompressed = OskGzipCodec.encode(input);
      expect(utf8.decode(OskGzipCodec.decode(codecCompressed)), sample);
    });
  });

  group('OskCrossDevicePairingService (Urządzenie A -> Urządzenie B CRDT)', () {
    test(
        'eksport z telefonu A -> modyfikacja na laptopie B -> scalenie bez utraty danych',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      // --- Urządzenie A (Telefon) ---
      final OskCourseRepository repoA = OskCourseRepository.detached();
      await repoA.ensureInitialized(prefs: prefs);
      await repoA.updateStudentProfile(
        studentFullName: 'Anna Nowak',
        pkkNumber: '12345678901234567890',
        oskSchoolName: 'OSK Ekspert Warszawa',
        oskAccessCode: 'OSK-WAW-2026',
      );
      await repoA.markSlideCompleted('m01_s01');
      await repoA.markSlideCompleted('m01_s02');
      await repoA.recordModuleQuizScore(1, 90);
      await repoA.addActiveStudySeconds(1, 2400);
      await repoA.recordInternalExamAttempt(
        OskInternalExamAttemptRecord(
          attemptId: 'exam_phone_1',
          attemptedAt: DateTime(2026, 5, 10, 8, 30),
          score: 64,
          maxScore: 74,
          durationSeconds: 980,
          questions: const <OskInternalExamQuestionRecord>[],
        ),
      );

      final OskCloudAuthService authA = OskCloudAuthService.detached();
      final OskCloudSyncService cloudA = OskCloudSyncService.detached(
        authService: authA,
        courseRepository: repoA,
        adapter: LocalSharedStorageOskCloudAdapter(),
      );
      cloudA.recordLocalQuestionProgress(
        const OskSyncedQuestionRecord(
          questionId: 101,
          status: QuestionStatus.correct,
          isMastered: true,
          isFavorite: true,
          mistakeCount: 0,
          updatedAtMs: 1000,
        ),
      );
      cloudA.recordLocalQuestionProgress(
        const OskSyncedQuestionRecord(
          questionId: 102,
          status: QuestionStatus.wrong,
          isMastered: false,
          isFavorite: false,
          mistakeCount: 2,
          updatedAtMs: 1000,
        ),
      );

      final OskCrossDevicePairingService pairingA =
          OskCrossDevicePairingService.detached(
        courseRepository: repoA,
        cloudSyncService: cloudA,
      );

      final OskCrossDeviceExportResult exported =
          pairingA.exportSyncPackage(now: DateTime(2026, 5, 10, 9, 0));

      expect(exported.token, startsWith('OSK-SYNC-1.'));
      expect(exported.qrMatrix, isNotNull);
      expect(exported.qrMatrix!.size, greaterThanOrEqualTo(21));

      // --- Urządzenie B (Laptop z własnymi nowymi postępami offline) ---
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final OskCourseRepository repoB = OskCourseRepository.detached();
      await repoB.ensureInitialized();
      await repoB.markSlideCompleted('m02_s01');
      await repoB.recordModuleQuizScore(2, 100);
      await repoB.addActiveStudySeconds(2, 3600);
      await repoB.addActiveStudySeconds(1, 1800);
      await repoB.recordInternalExamAttempt(
        OskInternalExamAttemptRecord(
          attemptId: 'exam_laptop_2',
          attemptedAt: DateTime(2026, 5, 10, 18, 0),
          score: 72,
          maxScore: 74,
          durationSeconds: 850,
          questions: const <OskInternalExamQuestionRecord>[],
        ),
      );

      final OskCloudAuthService authB = OskCloudAuthService.detached();
      final OskCloudSyncService cloudB = OskCloudSyncService.detached(
        authService: authB,
        courseRepository: repoB,
        adapter: LocalSharedStorageOskCloudAdapter(),
      );
      cloudB.recordLocalQuestionProgress(
        const OskSyncedQuestionRecord(
          questionId: 205,
          status: QuestionStatus.correct,
          isMastered: true,
          isFavorite: false,
          mistakeCount: 0,
          updatedAtMs: 2000,
        ),
      );

      final OskCrossDevicePairingService pairingB =
          OskCrossDevicePairingService.detached(
        courseRepository: repoB,
        cloudSyncService: cloudB,
      );

      // Scalenie CRDT na urządzeniu B
      final OskCrossDeviceImportResult importResult =
          await pairingB.importSyncPackage(exported.token);

      // Dane z obu urządzeń muszą zostać zachowane!
      expect(repoB.progress.oskAccessCode, 'OSK-WAW-2026');
      expect(repoB.progress.studentFullName, 'Anna Nowak');
      expect(
        repoB.progress.completedSlideIds,
        containsAll(<String>['m01_s01', 'm01_s02', 'm02_s01']),
      );
      expect(repoB.progress.moduleQuizBestScores[1], 90);
      expect(repoB.progress.moduleQuizBestScores[2], 100);
      expect(repoB.progress.activeStudySecondsPerModule[1], 2400);
      expect(repoB.progress.activeStudySecondsPerModule[2], 3600);
      expect(
        repoB.progress.internalExamAttempts.map((a) => a.attemptId),
        containsAll(<String>['exam_phone_1', 'exam_laptop_2']),
      );
      expect(importResult.passedModulesCount, 2);
      expect(importResult.masteredQuestionsCount, 2);
      expect(importResult.mistakesCount, 1);
      expect(importResult.favoritesCount, 1);
    });

    test('odrzuca zmodyfikowany token z błędnym podpisem SHA-256', () async {
      final OskCourseRepository repo = OskCourseRepository.detached();
      await repo.ensureInitialized();
      final OskCloudSyncService cloud = OskCloudSyncService.detached(
        authService: OskCloudAuthService.detached(),
        courseRepository: repo,
        adapter: LocalSharedStorageOskCloudAdapter(),
      );
      final OskCrossDevicePairingService pairing =
          OskCrossDevicePairingService.detached(
        courseRepository: repo,
        cloudSyncService: cloud,
      );

      final OskCrossDeviceExportResult exported = pairing.exportSyncPackage();
      final String tampered =
          '${exported.token.substring(0, exported.token.length - 1)}'
          '${exported.token.endsWith('0') ? '1' : '0'}';

      expect(
        () => pairing.parseAndVerifyToken(tampered),
        throwsA(isA<OskCrossDevicePairingException>()),
      );
    });

    test('OskQrMatrix generuje poprawną macierz z wzorcami pozycjonującymi 7x7',
        () {
      final OskQrMatrix matrix = OskQrMatrix.fromText('OSK-SYNC-1.TEST.1234');
      expect(matrix.size, greaterThanOrEqualTo(21));
      // Lewy górny finder pattern 7x7: narożniki i środek 3x3 ciemne
      expect(matrix.isDark(0, 0), isTrue);
      expect(matrix.isDark(0, 6), isTrue);
      expect(matrix.isDark(6, 0), isTrue);
      expect(matrix.isDark(3, 3), isTrue);
      expect(matrix.isDark(1, 1), isFalse);
    });
  });

  group('OskDeviceSyncScreen Widget Tests', () {
    Future<void> pumpSyncScreen(
      WidgetTester tester, {
      required Size size,
      required OskCrossDevicePairingService pairingService,
      required OskCloudSyncService cloudSyncService,
      required OskCloudAuthService authService,
    }) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskDeviceSyncScreen(
              pairingServiceOverride: pairingService,
              cloudSyncServiceOverride: cloudSyncService,
              authServiceOverride: authService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
        'renderuje QR, token OSK-SYNC, chmurę i scala pakiet z urządzenia A na B',
        (WidgetTester tester) async {
      // Przygotuj token z urządzenia A
      final OskCourseRepository repoA = OskCourseRepository.detached();
      await repoA.ensureInitialized();
      await repoA.updateStudentProfile(
        studentFullName: 'Marek Kierowca',
        pkkNumber: '99998888777766665555',
        oskSchoolName: 'OSK Turbo',
        oskAccessCode: 'OSK-KRK-77',
      );
      await repoA.recordModuleQuizScore(1, 95);
      final OskCloudSyncService cloudA = OskCloudSyncService.detached(
        authService: OskCloudAuthService.detached(),
        courseRepository: repoA,
        adapter: LocalSharedStorageOskCloudAdapter(),
      );
      final OskCrossDevicePairingService pairingA =
          OskCrossDevicePairingService.detached(
        courseRepository: repoA,
        cloudSyncService: cloudA,
      );
      final String tokenFromA = pairingA.exportSyncPackage().token;

      // Urządzenie B (ekran desktopowy 1440x900)
      final OskCourseRepository repoB = OskCourseRepository.detached();
      await repoB.ensureInitialized();
      final OskCloudAuthService authB = OskCloudAuthService.detached();
      final OskCloudSyncService cloudB = OskCloudSyncService.detached(
        authService: authB,
        courseRepository: repoB,
        adapter: LocalSharedStorageOskCloudAdapter(),
      );
      final OskCrossDevicePairingService pairingB =
          OskCrossDevicePairingService.detached(
        courseRepository: repoB,
        cloudSyncService: cloudB,
      );

      await pumpSyncScreen(
        tester,
        size: const Size(1440, 900),
        pairingService: pairingB,
        cloudSyncService: cloudB,
        authService: authB,
      );

      expect(find.byKey(const Key('osk_sync_mode1_card')), findsOneWidget);
      expect(find.byKey(const Key('osk_sync_mode2_card')), findsOneWidget);
      expect(find.byKey(const Key('osk_qr_code_view')), findsOneWidget);
      expect(
        find.byKey(const Key('osk_cloud_sync_now_button')),
        findsOneWidget,
      );

      // Wklejenie kodu z urządzenia A i uruchomienie CRDT Merge
      await tester.enterText(
        find.byKey(const Key('osk_sync_import_field')),
        tokenFromA,
      );
      await tester.ensureVisible(
        find.byKey(const Key('osk_merge_sync_token_button')),
      );
      await tester.tap(find.byKey(const Key('osk_merge_sync_token_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_sync_import_success_banner')),
        findsOneWidget,
      );
      expect(repoB.progress.oskAccessCode, 'OSK-KRK-77');
      expect(repoB.progress.moduleQuizBestScores[1], 95);

      // Sprawdź też brak overflow na telefonie 390x844
      await pumpSyncScreen(
        tester,
        size: const Size(390, 844),
        pairingService: pairingB,
        cloudSyncService: cloudB,
        authService: authB,
      );
      expect(find.byKey(const Key('osk_qr_code_view')), findsOneWidget);
    });
  });
}
