import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/services/platform_remote_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/exam/services/exam_media_preloader_service.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:shimmer/shimmer.dart';
import 'package:video_player/video_player.dart';

class _FakeVideoController extends ValueNotifier<VideoPlayerValue>
    implements VideoPlayerController {
  _FakeVideoController({
    this.pendingInit,
    bool startInitialized = false,
  }) : super(
          VideoPlayerValue(
            duration: const Duration(seconds: 6),
            size: const Size(1280, 720),
            isInitialized: startInitialized,
          ),
        );

  final Completer<void>? pendingInit;
  final List<double> volumeHistory = <double>[];
  final List<double> speedHistory = <double>[];
  int playCount = 0;
  int pauseCount = 0;
  int seekToZeroCount = 0;

  @override
  Future<void> initialize() async {
    if (pendingInit != null) {
      await pendingInit!.future;
    }
    value = value.copyWith(
      isInitialized: true,
      duration: const Duration(seconds: 6),
      size: const Size(1280, 720),
    );
  }

  @override
  Future<void> play() async {
    playCount++;
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    pauseCount++;
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> seekTo(Duration position) async {
    if (position == Duration.zero) {
      seekToZeroCount++;
    }
    value = value.copyWith(position: position);
  }

  @override
  Future<void> setVolume(double volume) async {
    volumeHistory.add(volume);
    value = value.copyWith(volume: volume);
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    speedHistory.add(speed);
    value = value.copyWith(playbackSpeed: speed);
  }

  @override
  Future<void> setLooping(bool looping) async {
    value = value.copyWith(isLooping: looping);
  }

  void completePlayback() {
    value = value.copyWith(
      isPlaying: false,
      position: value.duration,
    );
  }

  @override
  Future<void> dispose() async {
    super.dispose();
  }

  int get textureId => 1;

  @override
  int get playerId => 1;

  @override
  String get dataSource => 'https://example.com/video.mp4';

  @override
  DataSourceType get dataSourceType => DataSourceType.network;

  @override
  String get package => '';

  @override
  VideoFormat? get formatHint => null;

  @override
  Future<Duration?> get position async => value.position;

  @override
  Map<String, String> get httpHeaders => const <String, String>{};

  @override
  Future<ClosedCaptionFile>? get closedCaptionFile => null;

  @override
  VideoPlayerOptions? get videoPlayerOptions => null;

  @override
  Future<void> setClosedCaptionFile(
    Future<ClosedCaptionFile>? closedCaptionFile,
  ) async {}

  @override
  Future<void> setCaptionOffset(Duration offset) async {}

  @override
  VideoViewType get viewType => VideoViewType.textureView;

  @override
  Future<List<VideoAudioTrack>> getAudioTracks() async =>
      const <VideoAudioTrack>[];

  @override
  Future<List<VideoTrack>> getVideoTracks() async => const <VideoTrack>[];

  @override
  bool isAudioTrackSupportAvailable() => false;

  @override
  bool isVideoTrackSupportAvailable() => false;

  @override
  Future<void> selectAudioTrack(String trackId) async {}

  @override
  Future<void> selectVideoTrack(VideoTrack? track) async {}

  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(
    bool preventSleep,
  ) async {}
}

QuestionModel _buildQuestion({
  required int lp,
  required MediaType mediaType,
  required String mediaFileName,
}) {
  return QuestionModel(
    lp: lp,
    id: 1000 + lp,
    questionText: <String, String>{'pl': 'Pytanie $lp'},
    answers: const <String, List<String>>{'pl': <String>[]},
    correctAnswer: 'Tak',
    mediaFileName: mediaFileName,
    mediaType: mediaType,
    licenseCategories: const <String>['B'],
    thematicCategory: 'Znaki drogowe',
    explanationPl: 'Wyjaśnienie $lp',
  );
}

void main() {
  group('ExamMediaPreloaderService & ExamMediaWebController', () {
    testWidgets(
      'preloadUpcoming pre-caches media and video metadata for N+1 and N+2 with muted Autoplay',
      (tester) async {
        final List<String> precachedImages = <String>[];
        final List<Uri> createdVideoUris = <Uri>[];
        final List<Uri> prefetchedMetadataUris = <Uri>[];
        final List<_FakeVideoController> createdControllers =
            <_FakeVideoController>[];

        final mediaPreloader = MediaPreloaderService.detached(
          imagePrecacher: (url, _) async {
            precachedImages.add(url);
          },
          videoControllerFactory: (uri) {
            createdVideoUris.add(uri);
            final ctrl = _FakeVideoController();
            createdControllers.add(ctrl);
            return ctrl;
          },
          videoBufferPrefetcher: (uri) async {
            prefetchedMetadataUris.add(uri);
          },
        );

        final service = ExamMediaPreloaderService.detached(
          mediaPreloader: mediaPreloader,
          metadataPrefetcher: (uri) async {
            prefetchedMetadataUris.add(uri);
          },
        );

        final questions = <QuestionModel>[
          _buildQuestion(
            lp: 1,
            mediaType: MediaType.image,
            mediaFileName: 'q1.jpg',
          ),
          _buildQuestion(
            lp: 2,
            mediaType: MediaType.video,
            mediaFileName: 'q2.wmv',
          ),
          _buildQuestion(
            lp: 3,
            mediaType: MediaType.video,
            mediaFileName: 'q3.wmv',
          ),
          _buildQuestion(
            lp: 4,
            mediaType: MediaType.image,
            mediaFileName: 'q4.jpg',
          ),
        ];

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

        // Gdy kursant jest na pytaniu N = 0, preloader buforuje N+1 (q2.mp4) oraz N+2 (q3.mp4).
        await service.preloadUpcoming(
          capturedContext,
          questions: questions,
          currentIndex: 0,
        );

        expect(service.preloadedQuestionIds, containsAll(<int>[2, 3]));
        expect(service.preloadedQuestionIds.contains(4), isFalse);
        expect(
          createdVideoUris.map((u) => u.toString()),
          contains(MediaPreloaderService.resolveVideoUrl('q2.wmv')),
        );
        expect(
          prefetchedMetadataUris.map((u) => u.toString()),
          contains(MediaPreloaderService.resolveVideoUrl('q3.wmv')),
        );
        // Wyciszenie audio (setVolume(0)) wymagane przez politykę Autoplay przeglądarek.
        expect(createdControllers.single.volumeHistory, contains(0.0));

        // Gdy kursant przechodzi na N = 1, preloader buforuje N+1 (q3.mp4) oraz N+2 (q4.jpg).
        await service.preloadUpcoming(
          capturedContext,
          questions: questions,
          currentIndex: 1,
        );

        expect(
          precachedImages,
          contains(MediaPreloaderService.resolvePhotoUrl('q4.jpg')),
        );
        expect(service.preloadedQuestionIds, contains(4));
      },
    );

    test(
      'ExamMediaWebController exposes clean load states, Autoplay mute and 1.0x / 0.5x speed control',
      () async {
        final webCtrl = ExamMediaWebController();
        final initCompleter = Completer<void>();
        final fakeVideo = _FakeVideoController(pendingInit: initCompleter);

        expect(webCtrl.loadState, ExamMediaWebLoadState.initializing);
        expect(webCtrl.shouldPauseExamTimer, isTrue);
        expect(webCtrl.isFirstFrameReady, isFalse);

        final attachFuture = webCtrl.attachController(
          fakeVideo,
          muteForAutoplay: true,
        );
        await attachFuture;

        // Przed zakończeniem inicjalizacji: nadal initializing, audio wyciszone.
        expect(fakeVideo.volumeHistory, <double>[0.0]);
        expect(webCtrl.isMuted, isTrue);
        expect(webCtrl.loadState, ExamMediaWebLoadState.initializing);

        // Pierwsza klatka gotowa -> readyToPlay, zegar może ruszyć.
        initCompleter.complete();
        await fakeVideo.initialize();
        expect(webCtrl.loadState, ExamMediaWebLoadState.readyToPlay);
        expect(webCtrl.isFirstFrameReady, isTrue);
        expect(webCtrl.shouldPauseExamTimer, isFalse);

        // Odtwarzanie -> playing.
        await fakeVideo.play();
        expect(webCtrl.loadState, ExamMediaWebLoadState.playing);

        // Przełączenie prędkości 1.0x -> 0.5x -> 1.0x.
        expect(webCtrl.playbackSpeed, 1.0);
        await webCtrl.toggleSlowMotion();
        expect(webCtrl.playbackSpeed, 0.5);
        expect(webCtrl.isSlowMotion, isTrue);
        expect(fakeVideo.speedHistory.last, 0.5);

        await webCtrl.toggleSlowMotion();
        expect(webCtrl.playbackSpeed, 1.0);
        expect(webCtrl.isSlowMotion, isFalse);
        expect(fakeVideo.speedHistory.last, 1.0);

        // Zakończenie odtwarzania -> completed, a replayInSlowMotion włącza 0.5x od początku.
        fakeVideo.completePlayback();
        expect(webCtrl.loadState, ExamMediaWebLoadState.completed);

        await webCtrl.replayInSlowMotion();
        expect(webCtrl.playbackSpeed, 0.5);
        expect(fakeVideo.seekToZeroCount, greaterThanOrEqualTo(1));
        expect(webCtrl.loadState, ExamMediaWebLoadState.playing);

        // Zatrzymanie klatki ze znakiem drogowym.
        await webCtrl.togglePlayPause();
        expect(fakeVideo.pauseCount, 1);

        // Przejście na obraz zastępczy -> fallbackImage.
        webCtrl.markFallbackImage();
        expect(webCtrl.loadState, ExamMediaWebLoadState.fallbackImage);

        webCtrl.dispose();
      },
    );

    testWidgets(
      'ExamMediaViewer in study/review mode provides 0.5x slow-motion replay button and pauses frame',
      (tester) async {
        final fakeVideo = _FakeVideoController(startInitialized: true);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 640,
                  child: ExamMediaViewer(
                    mediaFileName: 'skrzyzowanie.wmv',
                    mediaType: MediaType.video,
                    examMode: false,
                    autoPlay: false,
                    controller: fakeVideo,
                    videoSurfaceBuilder: (_) =>
                        const ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Symulujemy zakończenie filmu w trybie nauki / podglądu po egzaminie.
        fakeVideo.completePlayback();
        await tester.pump();
        await tester.pump();

        final slowReplayBtn = find.byKey(
          const Key('media_replay_slow_motion_button'),
        );
        expect(slowReplayBtn, findsOneWidget);
        expect(
          find.text('🔁 Odtwórz ponownie / Zwolnione tempo 0.5x'),
          findsOneWidget,
        );

        await tester.tap(slowReplayBtn);
        await tester.pump();

        expect(fakeVideo.speedHistory, contains(0.5));
        expect(fakeVideo.seekToZeroCount, greaterThanOrEqualTo(1));
        expect(fakeVideo.value.isPlaying, isTrue);
        expect(find.text('0.5x'), findsOneWidget);
      },
    );
  });

  group('MediaCdnConfig, prefetchWindow & CDN mirror fallback', () {
    test('MediaCdnConfig resolves primary & fallback URLs from Remote Config and cleans double slashes', () {
      PlatformRemoteConfigService.instance.resetForTesting();
      addTearDown(PlatformRemoteConfigService.instance.resetForTesting);

      expect(MediaCdnConfig.primaryCdnBaseUrl, isEmpty);
      expect(MediaCdnConfig.fallbackCdnBaseUrl, isEmpty);

      PlatformRemoteConfigService.instance.configureForTesting(
        mediaCdnPrimaryUrl: 'https://cdn.naukajazdy.test/',
        mediaCdnFallbackUrl: 'https://mirror.naukajazdy.test/',
      );

      expect(
        MediaCdnConfig.primaryCdnBaseUrl,
        'https://cdn.naukajazdy.test/',
      );
      expect(
        MediaCdnConfig.fallbackCdnBaseUrl,
        'https://mirror.naukajazdy.test/',
      );
      expect(
        MediaCdnConfig.resolvePrimaryMediaUrl('/video//AK_D05_06_org.mp4'),
        'https://cdn.naukajazdy.test/video/AK_D05_06_org.mp4',
      );
      expect(
        MediaCdnConfig.resolveFallbackMediaUrl('///photo//znak_a1.jpg'),
        'https://mirror.naukajazdy.test/photo/znak_a1.jpg',
      );
      expect(
        MediaCdnConfig.resolveMediaUrl(
          'https://cdn.example.com/media///',
          '//clips//01.mp4',
        ),
        'https://cdn.example.com/media/clips/01.mp4',
      );
      expect(
        MediaCdnConfig.resolvePrimaryMediaUrl(
          'https://r2.example.com//bucket//file.jpg',
        ),
        'https://r2.example.com/bucket/file.jpg',
      );
      expect(MediaCdnConfig.resolvePrimaryMediaUrl('   '), '');
    });

    testWidgets(
      'prefetchWindow prefetches currentIndex + 1..3 and deduplicates repeated & overlapping calls',
      (tester) async {
        final List<String> precachedImages = <String>[];
        final List<Uri> createdVideoUris = <Uri>[];
        final List<Uri> headRequests = <Uri>[];

        final preloader = MediaPreloaderService.detached(
          primaryCdnBaseUrl: 'https://primary.cdn.test/',
          fallbackCdnBaseUrl: 'https://fallback.cdn.test/',
          imagePrecacher: (url, _) async {
            precachedImages.add(url);
          },
          videoControllerFactory: (uri) {
            createdVideoUris.add(uri);
            return _FakeVideoController();
          },
          httpClientFactory: () => MockClient((request) async {
            headRequests.add(request.url);
            return http.Response('', 200);
          }),
        );

        final questions = <QuestionModel>[
          _buildQuestion(lp: 1, mediaType: MediaType.image, mediaFileName: 'q0.jpg'),
          _buildQuestion(lp: 2, mediaType: MediaType.video, mediaFileName: 'q1.wmv'),
          _buildQuestion(lp: 3, mediaType: MediaType.image, mediaFileName: 'q2.jpg'),
          _buildQuestion(lp: 4, mediaType: MediaType.video, mediaFileName: 'q3.wmv'),
          _buildQuestion(lp: 5, mediaType: MediaType.image, mediaFileName: 'q4.jpg'),
        ];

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

        // Okno dla currentIndex = 0 -> pobiera 1 (video ctrl), 2 (image), 3 (video HEAD).
        await preloader.prefetchWindow(
          questions: questions,
          currentIndex: 0,
          ahead: 3,
          context: capturedContext,
        );

        expect(
          createdVideoUris.map((u) => u.toString()),
          <String>['https://primary.cdn.test/q1.mp4'],
        );
        expect(
          precachedImages,
          <String>['https://primary.cdn.test/q2.jpg'],
        );
        expect(
          headRequests.map((u) => u.toString()),
          <String>['https://primary.cdn.test/q3.mp4'],
        );

        // Powtórne wywołanie dla tego samego indeksu 0 nie duplikuje żadnych żądań.
        await preloader.prefetchWindow(
          questions: questions,
          currentIndex: 0,
          ahead: 3,
          context: capturedContext,
        );

        expect(createdVideoUris, hasLength(1));
        expect(precachedImages, hasLength(1));
        expect(headRequests, hasLength(1));

        // Przesunięcie na currentIndex = 1 -> okno 2..4: q2.jpg i q3.mp4 są zdeduplikowane,
        // a q4.jpg zostaje pobrane po raz pierwszy.
        await preloader.prefetchWindow(
          questions: questions,
          currentIndex: 1,
          ahead: 3,
          context: capturedContext,
        );

        expect(
          precachedImages,
          <String>[
            'https://primary.cdn.test/q2.jpg',
            'https://primary.cdn.test/q4.jpg',
          ],
        );
        expect(headRequests, hasLength(1));
      },
    );

    test(
      'MediaPreloaderService falls back once to fallbackCdnBaseUrl on HTTP >= 400 or timeout',
      () async {
        final List<Uri> requestedHeadUris = <Uri>[];
        final preloader = MediaPreloaderService.detached(
          primaryCdnBaseUrl: 'https://primary.cdn.test/',
          fallbackCdnBaseUrl: 'https://fallback.cdn.test/',
          httpClientFactory: () => MockClient((request) async {
            requestedHeadUris.add(request.url);
            if (request.url.host == 'primary.cdn.test') {
              return http.Response('Not Found', 404);
            }
            return http.Response('', 200);
          }),
        );

        final questions = <QuestionModel>[
          _buildQuestion(lp: 1, mediaType: MediaType.none, mediaFileName: ''),
          _buildQuestion(lp: 2, mediaType: MediaType.image, mediaFileName: 'q1.jpg'),
        ];

        // Bez BuildContext prefetchWindow wykonuje HEAD z fallbackiem przy HTTP >= 400.
        await preloader.prefetchWindow(
          questions: questions,
          currentIndex: 0,
          ahead: 3,
        );

        expect(
          requestedHeadUris.map((u) => u.toString()),
          <String>[
            'https://primary.cdn.test/q1.jpg',
            'https://fallback.cdn.test/q1.jpg',
          ],
        );
      },
    );

    testWidgets(
      'ExamMediaViewer tries fallbackCdnBaseUrl once before _MediaRetryLoadingView and respects disableAnimations',
      (tester) async {
        final List<Uri> attemptedUris = <Uri>[];

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Center(
                  child: ExamMediaViewer(
                    mediaFileName: 'mirror_clip.wmv',
                    mediaType: MediaType.video,
                    primaryCdnBaseUrl: 'https://primary.cdn.test/',
                    fallbackCdnBaseUrl: 'https://fallback.cdn.test/',
                    autoRetryDelay: const Duration(milliseconds: 80),
                    controllerBuilder: (uri) {
                      attemptedUris.add(uri);
                      return _FakeVideoController(
                        pendingInit: Completer<void>()
                          ..completeError(StateError('HTTP 503')),
                      );
                    },
                    videoSurfaceBuilder: (_) =>
                        const ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump();

        // Najpierw primary, potem automatycznie dokładnie 1 próba z fallbackCdnBaseUrl,
        // zanim pojawi się _MediaRetryLoadingView z przyciskiem Ponów ładowanie.
        expect(
          attemptedUris.take(2).map((u) => u.toString()),
          <String>[
            'https://primary.cdn.test/mirror_clip.mp4',
            'https://fallback.cdn.test/mirror_clip.mp4',
          ],
        );
        expect(find.byKey(const Key('media_auto_retry_banner')), findsOneWidget);
        expect(find.byKey(const Key('media_retry_loading_button')), findsOneWidget);
        expect(find.text('Ponów ładowanie'), findsOneWidget);
        // Przy disableAnimations == true _MediaShimmerSkeleton nie uruchamia Shimmer.
        expect(find.byType(Shimmer), findsNothing);
      },
    );
  });
}
