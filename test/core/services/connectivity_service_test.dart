import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/connectivity_service.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    T.aktualnyJezyk = 0;
    await ConnectivityService.instance.resetForTest();
  });

  group('ConnectivityService unit & stream monitoring', () {
    test('detects initial offline/online state and reacts to stream changes',
        () async {
      final controller = StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(controller.close);

      List<ConnectivityResult> nextCheckResult = const <ConnectivityResult>[
        ConnectivityResult.none,
      ];
      final service = ConnectivityService.detached(
        checkConnectivity: () async => nextCheckResult,
        onConnectivityChanged: controller.stream,
      );
      addTearDown(service.dispose);

      await service.initialize();
      expect(service.state.isInitialized, isTrue);
      expect(service.isOffline, isTrue);
      expect(service.isOnline, isFalse);

      // Przejście na Wi-Fi ze strumienia platformowego.
      controller.add(const <ConnectivityResult>[ConnectivityResult.wifi]);
      await Future<void>.delayed(Duration.zero);
      expect(service.isOffline, isFalse);
      expect(service.isOnline, isTrue);

      // Utrata połączenia -> znów offline.
      controller.add(const <ConnectivityResult>[ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      expect(service.isOffline, isTrue);

      // Ręczne odświeżenie przywraca online.
      nextCheckResult = const <ConnectivityResult>[ConnectivityResult.mobile];
      final bool online = await service.checkOnlineNow();
      expect(online, isTrue);
      expect(service.isOffline, isFalse);
    });
  });

  group('Global top Offline Banner', () {
    testWidgets(
      'displays top offline banner only when disconnected and hides it when network returns (TextScaler 1.8 safe)',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_completed': true,
          'kategoriaIndex': LicenseCategory.b.legacyIndex,
          'jezykIndex': AppLanguage.pl.legacyIndex,
        });
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          await RoadSignRepository.instance.ensureInitialized();
        });

        final streamController =
            StreamController<List<ConnectivityResult>>.broadcast();
        addTearDown(streamController.close);

        final connectivityService = ConnectivityService.detached(
          checkConnectivity: () async => const <ConnectivityResult>[
            ConnectivityResult.wifi,
          ],
          onConnectivityChanged: streamController.stream,
        );
        addTearDown(connectivityService.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              connectivityServiceProvider.overrideWithValue(connectivityService),
              appRouterProvider.overrideWith(
                (ref) => createAppRouter(ref, initialLocation: '/dashboard'),
              ),
            ],
            child: const MediaQuery(
              data: MediaQueryData(
                size: Size(375, 812),
                textScaler: TextScaler.linear(1.8),
              ),
              child: MyApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Online -> baner nie jest widoczny.
        expect(find.byKey(const Key('offline_status_banner')), findsNothing);
        expect(
          find.text('Tryb offline – korzystasz z lokalnej bazy pytań i znaków'),
          findsNothing,
        );

        // Utrata internetu -> pojawia się nienachalny baner na górze ekranu.
        streamController.add(const <ConnectivityResult>[ConnectivityResult.none]);
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('offline_status_banner')), findsOneWidget);
        expect(
          find.text('Tryb offline – korzystasz z lokalnej bazy pytań i znaków'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Powrót sieci -> baner automatycznie znika.
        streamController.add(const <ConnectivityResult>[ConnectivityResult.wifi]);
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('offline_status_banner')), findsNothing);
      },
    );
  });

  group('WORD Exam Offline Guard', () {
    Future<({
      SharedPreferences prefs,
      Directory tempDir,
      OfflineMediaManager offlineManager,
    })> prepareTestEnv({required bool offlinePackCompleted}) async {
      final tempDir = await Directory.systemTemp.createTemp(
        'nj_connectivity_guard_',
      );
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
        SubscriptionService.keyIsProUser: true,
        if (offlinePackCompleted)
          'offline_media_pack_statuses_v1': jsonEncode(<String, String>{
            'B': 'completed',
          }),
      });
      final prefs = await SharedPreferences.getInstance();
      await QuestionRepository.instance.ensureInitialized();
      await ProgressRepository.instance.ensureInitialized();
      await RoadSignRepository.instance.ensureInitialized();

      final offlineManager = OfflineMediaManager.detached(
        directoryResolver: () async => tempDir,
        questionsProvider: (_) => const <QuestionModel>[],
        prefs: prefs,
      );
      await offlineManager.initialize();

      return (
        prefs: prefs,
        tempDir: tempDir,
        offlineManager: offlineManager,
      );
    }

    testWidgets(
      'shows offline dialog without video pack, allows "Włącz sieć" check and "Kontynuuj ze zdjęciami" photo-only exam',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1150);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late SharedPreferences prefs;
        late Directory tempDir;
        late OfflineMediaManager offlineManager;
        await tester.runAsync(() async {
          final env = await prepareTestEnv(offlinePackCompleted: false);
          prefs = env.prefs;
          tempDir = env.tempDir;
          offlineManager = env.offlineManager;
        });
        addTearDown(() {
          offlineManager.dispose();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final connectivityService = ConnectivityService.detached(
          checkConnectivity: () async => const <ConnectivityResult>[
            ConnectivityResult.none,
          ],
        );
        addTearDown(connectivityService.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              connectivityServiceProvider.overrideWithValue(connectivityService),
              offlineMediaManagerProvider.overrideWithValue(offlineManager),
              appRouterProvider.overrideWith(
                (ref) => createAppRouter(ref, initialLocation: '/exam'),
              ),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ExamHubScreen), findsOneWidget);
        await tester.tap(find.byKey(const Key('word_random_exam_start_button')));
        await tester.pumpAndSettle();

        // Pojawia się dialog ostrzegawczy.
        expect(
          find.byKey(const Key('word_offline_warning_dialog')),
          findsOneWidget,
        );
        expect(
          find.text(
            'Brak internetu – filmy wideo na egzaminie mogą się nie załadować. Kontynuować ze zdjęciami czy włączyć sieć?',
          ),
          findsOneWidget,
        );

        // Kliknięcie „Włącz sieć" bez sieci pokazuje podpowiedź wewnątrz dialogu.
        await tester.tap(
          find.byKey(const Key('word_offline_enable_network_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('word_offline_still_offline_hint')),
          findsOneWidget,
        );
        expect(find.byType(ExamQuestionScreen), findsNothing);

        // Kliknięcie „Kontynuuj ze zdjęciami" losuje pełny arkusz bez pytań wideo.
        await tester.tap(
          find.byKey(const Key('word_offline_continue_photos_button')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final screen = tester.widget<ExamQuestionScreen>(
          find.byType(ExamQuestionScreen),
        );
        expect(screen.index, hasLength(32));
        for (final rowLp in screen.index) {
          final q = QuestionRepository.instance.getQuestionByCsvRow(rowLp);
          expect(q, isNotNull);
          expect(q!.mediaType, isNot(MediaType.video));
        }
      },
    );

    testWidgets(
      'skips warning dialog offline when category video pack is already downloaded via OfflineMediaManager',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1150);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late SharedPreferences prefs;
        late Directory tempDir;
        late OfflineMediaManager offlineManager;
        await tester.runAsync(() async {
          final env = await prepareTestEnv(offlinePackCompleted: true);
          prefs = env.prefs;
          tempDir = env.tempDir;
          offlineManager = env.offlineManager;
        });
        addTearDown(() {
          offlineManager.dispose();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final connectivityService = ConnectivityService.detached(
          checkConnectivity: () async => const <ConnectivityResult>[
            ConnectivityResult.none,
          ],
        );
        addTearDown(connectivityService.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              connectivityServiceProvider.overrideWithValue(connectivityService),
              offlineMediaManagerProvider.overrideWithValue(offlineManager),
              appRouterProvider.overrideWith(
                (ref) => createAppRouter(ref, initialLocation: '/exam'),
              ),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('word_random_exam_start_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          find.byKey(const Key('word_offline_warning_dialog')),
          findsNothing,
        );
        expect(find.byType(ExamQuestionScreen), findsOneWidget);
      },
    );

    testWidgets(
      'restoring network and tapping "Włącz sieć" inside dialog proceeds into full WORD exam',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1150);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late SharedPreferences prefs;
        late Directory tempDir;
        late OfflineMediaManager offlineManager;
        await tester.runAsync(() async {
          final env = await prepareTestEnv(offlinePackCompleted: false);
          prefs = env.prefs;
          tempDir = env.tempDir;
          offlineManager = env.offlineManager;
        });
        addTearDown(() {
          offlineManager.dispose();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        bool simulatedOnline = false;
        final connectivityService = ConnectivityService.detached(
          checkConnectivity: () async => simulatedOnline
              ? const <ConnectivityResult>[ConnectivityResult.wifi]
              : const <ConnectivityResult>[ConnectivityResult.none],
        );
        addTearDown(connectivityService.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              connectivityServiceProvider.overrideWithValue(connectivityService),
              offlineMediaManagerProvider.overrideWithValue(offlineManager),
              appRouterProvider.overrideWith(
                (ref) => createAppRouter(ref, initialLocation: '/exam'),
              ),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('word_random_exam_start_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('word_offline_warning_dialog')),
          findsOneWidget,
        );

        // Użytkownik włącza Wi-Fi i klika „Włącz sieć".
        simulatedOnline = true;
        await tester.tap(
          find.byKey(const Key('word_offline_enable_network_button')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          find.byKey(const Key('word_offline_warning_dialog')),
          findsNothing,
        );
        expect(find.byType(ExamQuestionScreen), findsOneWidget);
      },
    );
  });
}
