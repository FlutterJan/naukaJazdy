import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/profile/widgets/offline_media_panel.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

/// Minimalny poprawny obraz PNG 1x1 do testów bez dostępu do sieci.
final List<int> _valid1x1PngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

typedef _MockStreamHandler = Future<http.StreamedResponse> Function(
  http.BaseRequest request,
);

class _FakeHttpClient extends http.BaseClient {
  final _MockStreamHandler handler;
  final List<Uri> requestedUris = <Uri>[];
  bool closed = false;

  _FakeHttpClient(this.handler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requestedUris.add(request.url);
    return handler(request);
  }

  @override
  void close() {
    closed = true;
    super.close();
  }
}

class _FakeVideoController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  _FakeVideoController()
      : super(
          const VideoPlayerValue(
            duration: Duration(seconds: 5),
            size: Size(1280, 720),
            isInitialized: true,
          ),
        );

  @override
  Future<void> initialize() async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> play() async {
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> dispose() async {
    super.dispose();
  }
}

QuestionModel _buildQuestion({
  required int id,
  required String mediaFileName,
  required MediaType mediaType,
  List<String> categories = const <String>['B'],
}) {
  return QuestionModel(
    lp: id,
    id: id,
    questionText: <String, String>{'pl': 'Pytanie $id'},
    answers: const <String, List<String>>{},
    correctAnswer: 'Tak',
    mediaFileName: mediaFileName,
    mediaType: mediaType,
    licenseCategories: categories,
    points: 3,
    thematicCategory: 'Zasady ogólne',
    explanationPl: 'Wyjaśnienie pytania $id',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tempDir = await Directory.systemTemp.createTemp('nj_offline_media_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('OfflineMediaManager normalization & caching', () {
    test('normalizes WMV/MP4 video filenames and image basenames safely', () {
      expect(
        OfflineMediaManager.cacheFileNameFor(
          'AK_D05_06_org.wmv',
          MediaType.video,
        ),
        'AK_D05_06_org.mp4',
      );
      expect(
        OfflineMediaManager.cacheFileNameFor(
          'https://raw.githubusercontent.com/JanZamojskiMobile/video/main/Klip_1.wmv',
          MediaType.video,
        ),
        'Klip_1.mp4',
      );
      expect(
        OfflineMediaManager.cacheFileNameFor(
          '../../secret/znak_b20.jpg',
          MediaType.image,
        ),
        'znak_b20.jpg',
      );
    });

    test('downloads category pack, deduplicates items, queues multiple categories and clears cache',
        () async {
      final List<Uri> requested = <Uri>[];
      final prefs = await SharedPreferences.getInstance();

      final manager = OfflineMediaManager.detached(
        directoryResolver: () async => tempDir,
        prefs: prefs,
        clientFactory: () => _FakeHttpClient((request) async {
          requested.add(request.url);
          final body = request.url.path.endsWith('.mp4')
              ? List<int>.filled(4096, 7)
              : _valid1x1PngBytes;
          return http.StreamedResponse(
            Stream<List<int>>.value(body),
            200,
            contentLength: body.length,
          );
        }),
        questionsProvider: (category) {
          if (category == LicenseCategory.b) {
            return <QuestionModel>[
              _buildQuestion(
                id: 1,
                mediaFileName: 'znak_a1.png',
                mediaType: MediaType.image,
              ),
              _buildQuestion(
                id: 2,
                mediaFileName: 'AK_D05_06_org.wmv',
                mediaType: MediaType.video,
              ),
              // Duplikat tego samego filmu nie powinien pobierać się drugi raz.
              _buildQuestion(
                id: 3,
                mediaFileName: 'AK_D05_06_org.mp4',
                mediaType: MediaType.video,
              ),
            ];
          }
          if (category == LicenseCategory.a) {
            return <QuestionModel>[
              _buildQuestion(
                id: 4,
                mediaFileName: 'moto_klip.wmv',
                mediaType: MediaType.video,
                categories: const <String>['A'],
              ),
              _buildQuestion(
                id: 5,
                mediaFileName: 'znak_a1.png',
                mediaType: MediaType.image,
                categories: const <String>['A', 'B'],
              ),
            ];
          }
          return const <QuestionModel>[];
        },
      );

      await manager.initialize();
      expect(manager.state.packFor(LicenseCategory.b).totalItems, 2);

      // Zakolejkowanie B oraz A równolegle.
      await Future.wait(<Future<void>>[
        manager.enqueueCategoryDownload(LicenseCategory.b),
        manager.enqueueCategoryDownload(LicenseCategory.a),
      ]);

      // Czekamy na zakończenie kolejki w tle.
      for (int i = 0; i < 40 && (manager.state.activeCategory != null || manager.state.queuedCategories.isNotEmpty); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      // Weryfikacja pobranych unikalnych adresów GitHub: 2 dla B + 1 nowy dla A (znak_a1 już w cache!).
      expect(requested.length, 3);
      expect(
        requested.map((u) => u.toString()),
        containsAll(<String>[
          'https://raw.githubusercontent.com/JanZamojskiMobile/photo/main/znak_a1.png',
          'https://raw.githubusercontent.com/JanZamojskiMobile/video/main/AK_D05_06_org.mp4',
          'https://raw.githubusercontent.com/JanZamojskiMobile/video/main/moto_klip.mp4',
        ]),
      );

      final packB = manager.state.packFor(LicenseCategory.b);
      final packA = manager.state.packFor(LicenseCategory.a);
      expect(packB.status, OfflinePackStatus.completed);
      expect(packB.percent, 100);
      expect(packB.completedItems, 2);
      expect(packA.status, OfflinePackStatus.completed);
      expect(manager.state.totalCachedFiles, 3);

      // Sprawdzenie synchronicznego odczytu pliku dyskowego (0 ms).
      final localVideo = manager.getCachedMediaFileSync(
        'AK_D05_06_org.wmv',
        MediaType.video,
      );
      final localPhoto = manager.getCachedMediaFileSync(
        'znak_a1.png',
        MediaType.image,
      );
      expect(localVideo, isNotNull);
      expect(localVideo!.existsSync(), isTrue);
      expect(localPhoto, isNotNull);
      expect(localPhoto!.existsSync(), isTrue);

      // Czyszczenie tylko kategorii B zachowuje współdzielony plik znak_a1.png używany przez A.
      await manager.clearCategoryCache(LicenseCategory.b);
      expect(
        manager.getCachedMediaFileSync('AK_D05_06_org.wmv', MediaType.video),
        isNull,
      );
      expect(
        manager.getCachedMediaFileSync('znak_a1.png', MediaType.image),
        isNotNull,
      );
      expect(
        manager.getCachedMediaFileSync('moto_klip.wmv', MediaType.video),
        isNotNull,
      );

      // Pełne czyszczenie usuwa wszystkie pliki z dysku.
      await manager.clearAllCache();
      expect(manager.state.totalCacheBytes, 0);
      expect(manager.state.totalCachedFiles, 0);
      expect(
        manager.getCachedMediaFileSync('moto_klip.wmv', MediaType.video),
        isNull,
      );

      manager.dispose();
    });

    test('supports pausing mid-download without corrupting cache and resuming from remaining items',
        () async {
      final Completer<void> firstChunkArrived = Completer<void>();
      final StreamController<List<int>> secondFileStream =
          StreamController<List<int>>();
      final List<Uri> requested = <Uri>[];
      int videoRequests = 0;

      final manager = OfflineMediaManager.detached(
        directoryResolver: () async => tempDir,
        clientFactory: () => _FakeHttpClient((request) async {
          requested.add(request.url);
          if (request.url.path.endsWith('.png')) {
            return http.StreamedResponse(
              Stream<List<int>>.value(_valid1x1PngBytes),
              200,
              contentLength: _valid1x1PngBytes.length,
            );
          }
          videoRequests++;
          if (videoRequests == 1) {
            // Pierwsze wywołanie zatrzymujemy przed końcem strumienia.
            Future<void>.microtask(() {
              if (!secondFileStream.isClosed) {
                secondFileStream.add(List<int>.filled(512, 1));
                if (!firstChunkArrived.isCompleted) {
                  firstChunkArrived.complete();
                }
              }
            });
            return http.StreamedResponse(
              secondFileStream.stream,
              200,
              contentLength: 2048,
            );
          }
          // Po wznowieniu pobieramy cały plik poprawnie.
          final fullBytes = List<int>.filled(2048, 2);
          return http.StreamedResponse(
            Stream<List<int>>.value(fullBytes),
            200,
            contentLength: fullBytes.length,
          );
        }),
        questionsProvider: (category) {
          if (category != LicenseCategory.b) return const <QuestionModel>[];
          return <QuestionModel>[
            _buildQuestion(
              id: 1,
              mediaFileName: 'photo_1.png',
              mediaType: MediaType.image,
            ),
            _buildQuestion(
              id: 2,
              mediaFileName: 'video_2.wmv',
              mediaType: MediaType.video,
            ),
          ];
        },
      );

      await manager.initialize();
      await manager.enqueueCategoryDownload(LicenseCategory.b);
      await firstChunkArrived.future;

      // Wstrzymujemy pobieranie w połowie 2. pliku.
      await manager.pauseCategory(LicenseCategory.b);
      for (int i = 0;
          i < 30 &&
              manager.state.packFor(LicenseCategory.b).status !=
                  OfflinePackStatus.paused;
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      final pausedState = manager.state.packFor(LicenseCategory.b);
      expect(pausedState.status, OfflinePackStatus.paused);
      expect(pausedState.completedItems, 1);
      expect(
        manager.getCachedMediaFileSync('photo_1.png', MediaType.image),
        isNotNull,
      );
      expect(
        manager.getCachedMediaFileSync('video_2.wmv', MediaType.video),
        isNull,
      );
      // Brak osieroconego pliku .part na dysku.
      final partExists = File(
        '${tempDir.path}${Platform.pathSeparator}videos${Platform.pathSeparator}video_2.mp4.part',
      ).existsSync();
      expect(partExists, isFalse);

      // Wznawiamy paczkę — plik photo_1.png nie powinien być pobierany ponownie.
      requested.clear();
      await manager.resumeCategory(LicenseCategory.b);
      for (int i = 0;
          i < 30 &&
              manager.state.packFor(LicenseCategory.b).status !=
                  OfflinePackStatus.completed;
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      expect(requested.length, 1);
      expect(requested.single.path, endsWith('video_2.mp4'));
      expect(
        manager.state.packFor(LicenseCategory.b).status,
        OfflinePackStatus.completed,
      );
      expect(
        manager.getCachedMediaFileSync('video_2.wmv', MediaType.video),
        isNotNull,
      );

      if (!secondFileStream.isClosed) {
        await secondFileStream.close();
      }
      manager.dispose();
    });
  });

  group('ExamMediaViewer disk-first 0 ms playback', () {
    testWidgets(
        'plays video from local file URI when cached offline and streams GitHub when uncached',
        (tester) async {
      late OfflineMediaManager manager;
      await tester.runAsync(() async {
        manager = OfflineMediaManager.detached(
          directoryResolver: () async => tempDir,
          clientFactory: () => _FakeHttpClient((request) async {
            final bytes = List<int>.filled(2048, 3);
            return http.StreamedResponse(
              Stream<List<int>>.value(bytes),
              200,
              contentLength: bytes.length,
            );
          }),
          questionsProvider: (category) => category == LicenseCategory.b
              ? <QuestionModel>[
                  _buildQuestion(
                    id: 1,
                    mediaFileName: 'cached_clip.wmv',
                    mediaType: MediaType.video,
                  ),
                ]
              : const <QuestionModel>[],
        );
        await manager.initialize();
        await manager.enqueueCategoryDownload(LicenseCategory.b);
        for (int i = 0;
            i < 30 &&
                manager.state.packFor(LicenseCategory.b).status !=
                    OfflinePackStatus.completed;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });

      final List<Uri> requestedVideoUris = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExamMediaViewer(
              mediaFileName: 'cached_clip.wmv',
              mediaType: MediaType.video,
              offlineMediaManager: manager,
              controllerBuilder: (uri) {
                requestedVideoUris.add(uri);
                return _FakeVideoController();
              },
              videoSurfaceBuilder: (_) => const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(requestedVideoUris.length, 1);
      expect(requestedVideoUris.single.scheme, 'file');
      expect(requestedVideoUris.single.path, endsWith('cached_clip.mp4'));
      expect(find.byKey(const Key('media_offline_cache_badge')), findsOneWidget);

      // Teraz odtwarzamy plik nieobecny w cache -> fallback na GitHub HTTPS.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExamMediaViewer(
              mediaFileName: 'remote_only_clip.wmv',
              mediaType: MediaType.video,
              offlineMediaManager: manager,
              controllerBuilder: (uri) {
                requestedVideoUris.add(uri);
                return _FakeVideoController();
              },
              videoSurfaceBuilder: (_) => const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(requestedVideoUris.length, 2);
      expect(requestedVideoUris.last.scheme, 'https');
      expect(
        requestedVideoUris.last.toString(),
        'https://raw.githubusercontent.com/JanZamojskiMobile/video/main/remote_only_clip.mp4',
      );
      expect(find.byKey(const Key('media_offline_cache_badge')), findsNothing);

      manager.dispose();
    });

    testWidgets(
        'renders local cached image via FileImage without CachedNetworkImage and falls back to GitHub when uncached',
        (tester) async {
      late OfflineMediaManager manager;
      await tester.runAsync(() async {
        manager = OfflineMediaManager.detached(
          directoryResolver: () async => tempDir,
          clientFactory: () => _FakeHttpClient((_) async {
            return http.StreamedResponse(
              Stream<List<int>>.value(_valid1x1PngBytes),
              200,
              contentLength: _valid1x1PngBytes.length,
            );
          }),
          questionsProvider: (category) => category == LicenseCategory.b
              ? <QuestionModel>[
                  _buildQuestion(
                    id: 1,
                    mediaFileName: 'cached_sign.png',
                    mediaType: MediaType.image,
                  ),
                ]
              : const <QuestionModel>[],
        );
        await manager.initialize();
        await manager.enqueueCategoryDownload(LicenseCategory.b);
        for (int i = 0;
            i < 30 &&
                manager.state.packFor(LicenseCategory.b).status !=
                    OfflinePackStatus.completed;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExamMediaViewer(
              mediaFileName: 'cached_sign.png',
              mediaType: MediaType.image,
              offlineMediaManager: manager,
            ),
          ),
        ),
      );
      await tester.pump();

      // Obraz odtworzony z dysku -> brak CachedNetworkImage, widoczny badge offline.
      expect(find.byType(CachedNetworkImage), findsNothing);
      expect(find.byType(Image), findsOneWidget);
      expect(find.byKey(const Key('media_offline_cache_badge')), findsOneWidget);

      // Zdjęcie niepobrane -> fallback na CachedNetworkImage (GitHub).
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExamMediaViewer(
              mediaFileName: 'remote_sign.png',
              mediaType: MediaType.image,
              offlineMediaManager: manager,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CachedNetworkImage), findsOneWidget);
      expect(find.byKey(const Key('media_offline_cache_badge')), findsNothing);

      manager.dispose();
    });
  });

  group('OfflineMediaPanel UI in Profil / Ustawienia', () {
    testWidgets(
        'downloads pack with live progress label and clears offline cache via confirmation dialog',
        (tester) async {
      late OfflineMediaManager manager;
      await tester.runAsync(() async {
        manager = OfflineMediaManager.detached(
          directoryResolver: () async => tempDir,
          clientFactory: () => _FakeHttpClient((request) async {
            final bytes = List<int>.filled(1024 * 1024, 5); // 1.0 MB
            return http.StreamedResponse(
              Stream<List<int>>.value(bytes),
              200,
              contentLength: bytes.length,
            );
          }),
          questionsProvider: (category) => category == LicenseCategory.b
              ? <QuestionModel>[
                  _buildQuestion(
                    id: 10,
                    mediaFileName: 'big_clip.wmv',
                    mediaType: MediaType.video,
                  ),
                ]
              : const <QuestionModel>[],
        );
        await manager.initialize();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: OfflineMediaPanel(
                  selectedCategory: LicenseCategory.b,
                  managerOverride: manager,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pamięć offline (Multimedia)'), findsOneWidget);
      expect(find.text('Zajęta pamięć: 0.0 MB'), findsOneWidget);
      expect(find.byKey(const Key('offline_download_B')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('offline_download_B')));
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('offline_download_B')));
        for (int i = 0;
            i < 30 &&
                manager.state.packFor(LicenseCategory.b).status !=
                    OfflinePackStatus.completed;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 15));
        }
      });
      await tester.pumpAndSettle();

      expect(
        manager.state.packFor(LicenseCategory.b).status,
        OfflinePackStatus.completed,
      );
      expect(find.text('Pobrano na dysk'), findsOneWidget);
      expect(find.text('100% pobrano • 1.0 MB'), findsOneWidget);
      expect(find.text('Zajęta pamięć: 1.0 MB'), findsOneWidget);
      expect(find.byKey(const Key('offline_clear_all_button')), findsOneWidget);

      // Czyszczenie całej pamięci podręcznej.
      await tester.ensureVisible(
        find.byKey(const Key('offline_clear_all_button')),
      );
      await tester.tap(find.byKey(const Key('offline_clear_all_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Wyczyść'));
      await tester.pump();
      await tester.runAsync(() async {
        for (int i = 0; i < 30 && manager.state.totalCacheBytes > 0; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 15));
        }
      });
      await tester.pumpAndSettle();

      expect(manager.state.totalCacheBytes, 0);
      expect(find.text('Zajęta pamięć: 0.0 MB'), findsOneWidget);
      expect(find.byKey(const Key('offline_clear_all_button')), findsNothing);

      manager.dispose();
    });

    testWidgets(
        'renders pause, resume and queued statuses accurately in OfflineMediaPanel',
        (tester) async {
      final StreamController<List<int>> streamController =
          StreamController<List<int>>();
      late OfflineMediaManager manager;

      await tester.runAsync(() async {
        manager = OfflineMediaManager.detached(
          directoryResolver: () async => tempDir,
          clientFactory: () => _FakeHttpClient((request) async {
            if (request.url.path.contains('clip_b')) {
              return http.StreamedResponse(
                streamController.stream,
                200,
                contentLength: 1024,
              );
            }
            return http.StreamedResponse(
              Stream<List<int>>.value(List<int>.filled(512, 1)),
              200,
              contentLength: 512,
            );
          }),
          questionsProvider: (category) {
            if (category == LicenseCategory.b) {
              return <QuestionModel>[
                _buildQuestion(
                  id: 1,
                  mediaFileName: 'clip_b.wmv',
                  mediaType: MediaType.video,
                ),
              ];
            }
            if (category == LicenseCategory.a) {
              return <QuestionModel>[
                _buildQuestion(
                  id: 2,
                  mediaFileName: 'clip_a.wmv',
                  mediaType: MediaType.video,
                  categories: const <String>['A'],
                ),
              ];
            }
            return const <QuestionModel>[];
          },
        );
        await manager.initialize();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: OfflineMediaPanel(
                  selectedCategory: LicenseCategory.b,
                  managerOverride: manager,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        await manager.enqueueCategoryDownload(LicenseCategory.b);
        await manager.enqueueCategoryDownload(LicenseCategory.a);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pump();

      expect(find.text('Pobieranie...'), findsOneWidget);
      expect(find.text('W kolejce'), findsOneWidget);
      expect(find.byKey(const Key('offline_pause_B')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('offline_pause_B')));
      await tester.tap(find.byKey(const Key('offline_pause_B')));
      await tester.pump();
      await tester.runAsync(() async {
        for (int i = 0;
            i < 60 &&
                (manager.state.packFor(LicenseCategory.b).status !=
                        OfflinePackStatus.paused ||
                    manager.state.packFor(LicenseCategory.a).status !=
                        OfflinePackStatus.completed);
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();

      expect(find.text('Wstrzymano'), findsOneWidget);
      expect(find.byKey(const Key('offline_resume_B')), findsOneWidget);
      expect(find.text('Pobrano na dysk'), findsOneWidget); // Kat. A zakończona

      if (!streamController.isClosed) {
        unawaited(streamController.close());
      }
      manager.dispose();
    });
  });
}
