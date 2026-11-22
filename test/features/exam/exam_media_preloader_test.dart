import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/exam/services/exam_media_preloader_service.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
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
}
