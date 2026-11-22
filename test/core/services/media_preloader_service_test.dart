import 'dart:async';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/testQuestion.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class _TrackingFakeVideoController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  final String label;
  final Completer<void>? initCompleter;
  final bool failOnInit;

  int initCallCount = 0;
  int playCallCount = 0;
  int disposeCallCount = 0;
  double? lastVolume;
  Duration? lastSeekTo;

  _TrackingFakeVideoController({
    required this.label,
    this.initCompleter,
    this.failOnInit = false,
    VideoPlayerValue? initialValue,
  }) : super(
          initialValue ??
              const VideoPlayerValue(
                duration: Duration.zero,
                isInitialized: false,
              ),
        );

  @override
  Future<void> initialize() async {
    initCallCount++;
    if (initCompleter != null) {
      await initCompleter!.future;
    }
    if (failOnInit) {
      throw StateError('Simulated video init failure');
    }
    value = const VideoPlayerValue(
      duration: Duration(seconds: 12),
      size: Size(1280, 720),
      isInitialized: true,
      isPlaying: false,
    );
  }

  @override
  Future<void> play() async {
    playCallCount++;
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> seekTo(Duration position) async {
    lastSeekTo = position;
    value = value.copyWith(position: position);
  }

  @override
  Future<void> setVolume(double volume) async {
    lastVolume = volume;
    value = value.copyWith(volume: volume);
  }

  @override
  Future<void> dispose() async {
    disposeCallCount++;
    super.dispose();
  }
}

QuestionModel _buildQuestion({
  required int id,
  required String mediaFileName,
  required MediaType mediaType,
}) {
  return QuestionModel(
    lp: id,
    id: id,
    questionText: <String, String>{'pl': 'Pytanie $id'},
    answers: const <String, List<String>>{},
    correctAnswer: 'Tak',
    mediaFileName: mediaFileName,
    mediaType: mediaType,
    licenseCategories: const <String>['B'],
    thematicCategory: 'Test',
    explanationPl: 'Wyjaśnienie $id',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('MediaPreloaderService unit behavior', () {
    testWidgets(
      'preloadNextFromList precaches image of question i + 1, deduplicates, and retries after error',
      (tester) async {
        final List<String> precacheCalls = <String>[];
        bool shouldThrowOnFirstCall = true;

        final preloader = MediaPreloaderService.detached(
          imagePrecacher: (url, context) async {
            precacheCalls.add(url);
            if (shouldThrowOnFirstCall) {
              shouldThrowOnFirstCall = false;
              throw StateError('Transient image fetch failure');
            }
          },
        );

        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        final questions = <QuestionModel>[
          _buildQuestion(id: 1, mediaFileName: 'p0.jpg', mediaType: MediaType.image),
          _buildQuestion(id: 2, mediaFileName: 'p1.jpg', mediaType: MediaType.image),
          _buildQuestion(id: 3, mediaFileName: '', mediaType: MediaType.none),
        ];

        // Pierwsze wywołanie dla i=0 trafia w błąd (p1 usuwane z cache -> można ponowić).
        await preloader.preloadNextFromList(
          capturedContext,
          questions: questions,
          currentIndex: 0,
        );
        expect(
          precacheCalls,
          <String>[MediaPreloaderService.resolvePhotoUrl('p1.jpg')],
        );

        // Drugie wywołanie dla i=0 ponawia p1 i zapamiętuje je w _precachedImages.
        await preloader.preloadNextFromList(
          capturedContext,
          questions: questions,
          currentIndex: 0,
        );
        expect(precacheCalls.length, 2);

        // Trzecie wywołanie dla i=0 pomija duplikat p1.
        await preloader.preloadNextFromList(
          capturedContext,
          questions: questions,
          currentIndex: 0,
        );
        expect(precacheCalls.length, 2);

        // Dla i=1 pytanie i+1 to MediaType.none -> brak wywołania.
        await preloader.preloadNextFromList(
          capturedContext,
          questions: questions,
          currentIndex: 1,
        );
        expect(precacheCalls.length, 2);

        // Dla ostatniego pytania i=2 -> brak wywołania.
        await preloader.preloadNextFromList(
          capturedContext,
          questions: questions,
          currentIndex: 2,
        );
        expect(precacheCalls.length, 2);
      },
    );

    test(
      'enforces maxActiveControllers <= 2 in RAM, evicts unused preload, and falls back to buffer prefetch',
      () async {
        final List<_TrackingFakeVideoController> createdControllers =
            <_TrackingFakeVideoController>[];
        final List<Uri> prefetchedUris = <Uri>[];

        final preloader = MediaPreloaderService.detached(
          videoControllerFactory: (uri) {
            final c = _TrackingFakeVideoController(
              label: uri.pathSegments.last,
            );
            createdControllers.add(c);
            return c;
          },
          videoBufferPrefetcher: (uri) async {
            prefetchedUris.add(uri);
          },
        );

        // 1. Rejestrujemy 1 kontroler w użyciu i pre-loadujemy v1 -> łącznie 2 kontrolery w RAM.
        final active0 = _TrackingFakeVideoController(label: 'active0.mp4');
        await active0.initialize();
        preloader.registerActiveController(active0, 'active0');
        expect(preloader.inUseControllerCount, 1);
        expect(preloader.activeControllerCount, 1);

        final v1 = await preloader.preloadVideo('V_01.wmv');
        expect(v1, isNotNull);
        expect(createdControllers, hasLength(1));
        expect(createdControllers[0].lastVolume, 0.0);
        expect(createdControllers[0].lastSeekTo, Duration.zero);
        expect(preloader.preloadedControllerCount, 1);
        expect(preloader.activeControllerCount, 2);

        // 2. Pre-load kolejnego wideo v2 musi najpierw zwolnić nieużywane v1, aby limit <= 2 był zachowany.
        final v2 = await preloader.preloadVideo('V_02.wmv');
        expect(v2, isNotNull);
        expect(createdControllers[0].disposeCallCount, 1);
        expect(preloader.totalDisposedCount, 1);
        expect(preloader.preloadedControllerCount, 1);
        expect(preloader.activeControllerCount, 2);

        // 3. Gdy 2 kontrolery są już aktywne w UI, preloadVideo nie tworzy 3. dekodera,
        //    lecz wywołuje prefetcher nagłówków/bufora HTTP.
        final active1 = _TrackingFakeVideoController(label: 'active1.mp4');
        await active1.initialize();
        preloader.registerActiveController(active1, 'active1');
        expect(createdControllers[1].disposeCallCount, 1);
        expect(preloader.inUseControllerCount, 2);
        expect(preloader.preloadedControllerCount, 0);
        expect(preloader.activeControllerCount, 2);

        final v3 = await preloader.preloadVideo('V_03.wmv');
        expect(v3, isNull);
        expect(createdControllers, hasLength(2));
        expect(preloader.activeControllerCount, 2);
        expect(
          prefetchedUris,
          <Uri>[Uri.parse(MediaPreloaderService.resolveVideoUrl('V_03.wmv'))],
        );

        await preloader.safeDisposeController(active0);
        await preloader.safeDisposeController(active1);
        expect(preloader.activeControllerCount, 0);
      },
    );

    test(
      'consumePreloadedController skips invalid controllers, safeDisposeController is idempotent, and evictUnusedPreloads cancels in-flight init',
      () async {
        final completer = Completer<void>();
        final List<_TrackingFakeVideoController> created =
            <_TrackingFakeVideoController>[];

        final preloader = MediaPreloaderService.detached(
          videoControllerFactory: (uri) {
            final c = _TrackingFakeVideoController(
              label: uri.pathSegments.last,
              initCompleter: uri.toString().contains('SLOW') ? completer : null,
              failOnInit: uri.toString().contains('FAIL'),
            );
            created.add(c);
            return c;
          },
        );

        // Test idempotentnego safeDisposeController przy wielokrotnym wywołaniu.
        final ready = await preloader.preloadVideo('FAST.wmv');
        expect(ready, isNotNull);
        final consumed = preloader.consumePreloadedController('FAST.wmv');
        expect(identical(consumed, ready), isTrue);
        expect(preloader.inUseControllerCount, 1);
        expect(preloader.preloadedControllerCount, 0);

        await Future.wait(<Future<void>>[
          preloader.safeDisposeController(ready!),
          preloader.safeDisposeController(ready),
          preloader.safeDisposeController(ready),
        ]);
        expect(created[0].disposeCallCount, 1);
        expect(preloader.totalDisposedCount, 1);
        expect(preloader.activeControllerCount, 0);

        // Test bezpiecznego czyszczenia przy błędzie initialize().
        final failedResult = await preloader.preloadVideo('FAIL.wmv');
        expect(failedResult, isNull);
        expect(created[1].disposeCallCount, 1);
        expect(preloader.activeControllerCount, 0);

        // Test anulowania trwającej inicjalizacji przez evictUnusedPreloads.
        final slowFuture = preloader.preloadVideo('SLOW.wmv');
        expect(created, hasLength(3));
        await preloader.evictUnusedPreloads();

        completer.complete();
        final slowResult = await slowFuture;
        expect(slowResult, isNull);
        expect(created[2].disposeCallCount, 1);
        expect(preloader.activeControllerCount, 0);
      },
    );
  });

  group('MediaPreloaderService widget integration', () {
    testWidgets(
      'ExamMediaViewer reuses preloaded controller and rapid question changes safely dispose every previous controller',
      (tester) async {
        final List<_TrackingFakeVideoController> factoryCreated =
            <_TrackingFakeVideoController>[];
        final preloader = MediaPreloaderService.detached(
          videoControllerFactory: (uri) {
            final c = _TrackingFakeVideoController(label: uri.pathSegments.last);
            factoryCreated.add(c);
            return c;
          },
        );

        final preloaded = await preloader.preloadVideo('VID_PRELOADED.wmv');
        expect(preloaded, isNotNull);
        expect(preloader.preloadedControllerCount, 1);

        // Krok 1: montujemy ExamMediaViewer z już przygotowanym kontrolerem z preloader-a.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ExamMediaViewer(
                key: const ValueKey<String>('q_preloaded'),
                mediaFileName: 'VID_PRELOADED',
                mediaType: MediaType.video,
                preloader: preloader,
                videoSurfaceBuilder: (_) => const SizedBox.expand(
                  key: Key('fake_video_surface'),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byKey(const Key('fake_video_surface')), findsOneWidget);
        expect(preloader.inUseControllerCount, 1);
        expect(preloader.preloadedControllerCount, 0);
        expect(preloader.activeControllerCount, 1);
        final firstFake = factoryCreated.single;
        expect(firstFake.playCallCount, greaterThanOrEqualTo(1));

        // Krok 2: symulujemy szybkie klikanie "Następne" (4 filmy pod rząd).
        final List<_TrackingFakeVideoController> rapidControllers =
            <_TrackingFakeVideoController>[];
        for (int idx = 1; idx <= 4; idx++) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: ExamMediaViewer(
                  key: ValueKey<String>('rapid_$idx'),
                  mediaFileName: 'VID_RAPID_$idx',
                  mediaType: MediaType.video,
                  preloader: preloader,
                  controllerBuilder: (uri) {
                    final c = _TrackingFakeVideoController(
                      label: uri.pathSegments.last,
                    );
                    rapidControllers.add(c);
                    return c;
                  },
                  videoSurfaceBuilder: (_) => const SizedBox.expand(),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(
            preloader.activeControllerCount,
            lessThanOrEqualTo(MediaPreloaderService.maxActiveControllers),
          );
        }

        // Pierwszy przejęty kontroler oraz wszystkie poprzednie muszą być bezpiecznie zwolnione dokładnie raz.
        expect(firstFake.disposeCallCount, 1);
        for (int i = 0; i < rapidControllers.length - 1; i++) {
          expect(rapidControllers[i].disposeCallCount, 1);
        }
        expect(rapidControllers.last.disposeCallCount, 0);

        // Odmontowanie widżetu zwalnia także ostatni kontroler.
        await tester.pumpWidget(const SizedBox.shrink());
        expect(rapidControllers.last.disposeCallCount, 1);
        expect(preloader.activeControllerCount, 0);
      },
    );

    testWidgets(
      'QuestionScreen precaches photo of question i + 1 and evicts unused video preloads on dispose',
      (tester) async {
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
        });

        final imageQuestions = QuestionRepository.instance.allQuestions
            .where((q) => q.mediaType == MediaType.image)
            .take(3)
            .toList();
        expect(imageQuestions, hasLength(3));

        final List<String> precachedUrls = <String>[];
        final List<_TrackingFakeVideoController> createdVideos =
            <_TrackingFakeVideoController>[];
        final preloader = MediaPreloaderService.detached(
          imagePrecacher: (url, _) async {
            precachedUrls.add(url);
          },
          videoControllerFactory: (uri) {
            final c = _TrackingFakeVideoController(label: uri.pathSegments.last);
            createdVideos.add(c);
            return c;
          },
        );

        // Umieszczamy nieużywany pre-load wideo, aby sprawdzić czyszczenie w dispose().
        final danglingVideo = await preloader.preloadVideo('DANGLING.wmv');
        expect(danglingVideo, isNotNull);
        expect(preloader.preloadedControllerCount, 1);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: QuestionScreen(
                kategoriaPrawaJazdy: 1,
                index: const <int>[],
                questionIds: imageQuestions.map((q) => q.id).toList(),
                akutlanyIndexPyt: 0,
                indexKategorii: 7,
                preloader: preloader,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        // Na pytaniu 0 powinno rozpocząć się pre-cachowanie zdjęcia pytania 1.
        expect(
          precachedUrls,
          contains(
            MediaPreloaderService.resolvePhotoUrl(
              imageQuestions[1].mediaFileName,
            ),
          ),
        );

        // Przejście do pytania 1 przez Pomiń powinno zainicjować pre-cachowanie zdjęcia pytania 2.
        await tester.tap(find.text('Pomiń'));
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        expect(find.text('Pytanie 2 / 3'), findsOneWidget);
        expect(
          precachedUrls,
          contains(
            MediaPreloaderService.resolvePhotoUrl(
              imageQuestions[2].mediaFileName,
            ),
          ),
        );

        // Zamknięcie ekranu nauki musi wyczyścić nieużywane pre-loady wideo.
        await tester.pumpWidget(const SizedBox.shrink());
        expect(createdVideos.single.disposeCallCount, 1);
        expect(preloader.preloadedControllerCount, 0);
      },
    );

    testWidgets(
      'TestQuestion precaches photo of next exam question and evicts unused preloads when finishing exam',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late List<int> photoRowIndices;
        late List<QuestionModel> expectedQuestions;

        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();

          // Znajdujemy dwa wiersze Tak/Nie w DANE1.csv zawierające zdjęcia,
          // dla których getQuestionByCsvRow odpowiada dokładnie temu samemu pytaniu.
          final rawCsv = await rootBundle.loadString('assets/DANE1.csv');
          final rows = const CsvToListConverter(
            fieldDelimiter: ';',
            eol: '\n',
          ).convert(rawCsv.replaceAll('\r\n', '\n'));
          final foundRows = <int>[];
          final foundModels = <QuestionModel>[];

          for (int rowIdx = 1; rowIdx < rows.length; rowIdx++) {
            final cells = rows[rowIdx];
            if (cells.length <= 7) continue;
            final int? id = int.tryParse(cells[1].toString().trim());
            final String answer = cells[6].toString().trim();
            final String media = cells[7].toString().trim();
            if (id == null ||
                (answer != 'Tak' && answer != 'Nie') ||
                media.isEmpty ||
                media.toLowerCase().contains('.wmv')) {
              continue;
            }
            final byRow =
                QuestionRepository.instance.getQuestionByCsvRow(rowIdx);
            if (byRow != null &&
                byRow.id == id &&
                byRow.mediaType == MediaType.image) {
              foundRows.add(rowIdx);
              foundModels.add(byRow);
              if (foundRows.length == 2) break;
            }
          }

          photoRowIndices = foundRows;
          expectedQuestions = foundModels;
        });

        expect(photoRowIndices, hasLength(2));

        final List<String> precachedUrls = <String>[];
        final List<_TrackingFakeVideoController> preloadedVideos =
            <_TrackingFakeVideoController>[];
        final preloader = MediaPreloaderService.detached(
          imagePrecacher: (url, _) async {
            precachedUrls.add(url);
          },
          videoControllerFactory: (uri) {
            final c = _TrackingFakeVideoController(label: uri.pathSegments.last);
            preloadedVideos.add(c);
            return c;
          },
        );

        final router = GoRouter(
          initialLocation: '/exam/simulation/0',
          routes: <RouteBase>[
            GoRoute(
              path: '/exam/simulation/:testIndex',
              builder: (context, state) {
                final extra = state.extra;
                if (extra is TestSimulationRouteArgs) {
                  return TestQuestion(
                    key: ValueKey<String>('exam_q_${extra.currentPos}'),
                    kategoriaPrawaJazdy: extra.kategoriaPrawaJazdy,
                    index: extra.index,
                    akutlanyIndexPyt: extra.currentPos,
                    indexTestu: 0,
                    currentScore: extra.currentScore,
                    resultsList: extra.resultsList,
                    preloader: preloader,
                  );
                }
                return TestQuestion(
                  key: const ValueKey<String>('exam_q_0'),
                  kategoriaPrawaJazdy: 1,
                  index: photoRowIndices,
                  akutlanyIndexPyt: 0,
                  indexTestu: 0,
                  currentScore: 0,
                  preloader: preloader,
                );
              },
            ),
            GoRoute(
              path: '/exam/results',
              builder: (_, __) => const Scaffold(
                body: Center(child: Text('Wynik testu')),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );

        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        await tester.pump();
        await tester.pump();

        // Pytanie 0 zostało wczytane, a zdjęcie pytania 1 powinno zostać wstępnie pobrane.
        expect(
          precachedUrls,
          contains(
            MediaPreloaderService.resolvePhotoUrl(
              expectedQuestions[1].mediaFileName,
            ),
          ),
        );

        // Zaznaczamy odpowiedź i przechodzimy do kolejnego pytania (strzałka dalej).
        await tester.ensureVisible(find.text('Tak').first);
        await tester.tap(find.text('Tak').first);
        await tester.pump();

        // Dodajemy nieużywany pre-load przed zakończeniem egzaminu, aby sprawdzić czyszczenie na końcu.
        await preloader.preloadVideo('EXAM_UNUSED.wmv');
        expect(preloader.preloadedControllerCount, 1);

        await tester.ensureVisible(find.byIcon(Icons.arrow_forward));
        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pump();
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 350));
        });
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        // Na pytaniu 1 zaznaczamy odpowiedź i kończymy egzamin.
        await tester.ensureVisible(find.text('Tak').first);
        await tester.tap(find.text('Tak').first);
        await tester.pump();

        await tester.ensureVisible(find.byIcon(Icons.arrow_forward));
        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pump();
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        });
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }

        expect(find.text('Wynik testu'), findsOneWidget);
        expect(preloadedVideos.single.disposeCallCount, 1);
        expect(preloader.preloadedControllerCount, 0);
      },
    );

    test(
      'default video controller factory enables mixWithOthers so background music keeps playing',
      () async {
        final controller = MediaPreloaderService.defaultVideoControllerFactory(
          Uri.parse('https://example.com/clip.mp4'),
        );
        expect(controller.videoPlayerOptions?.mixWithOthers, isTrue);
        await controller.dispose();
      },
    );
  });
}
