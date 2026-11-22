import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:shimmer/shimmer.dart';
import 'package:video_player/video_player.dart';

class _FakeVideoPlayerController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  bool failOnInit;
  int initCallCount = 0;
  int playCallCount = 0;
  int pauseCallCount = 0;
  int seekToZeroCount = 0;
  double? lastVolume;
  bool disposed = false;

  _FakeVideoPlayerController({
    VideoPlayerValue? initialValue,
    this.failOnInit = false,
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
    if (failOnInit) {
      throw StateError('Simulated offline video error');
    }
    value = const VideoPlayerValue(
      duration: Duration(seconds: 10),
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
    pauseCallCount++;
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
    lastVolume = volume;
    value = value.copyWith(volume: volume);
  }

  void completePlayback() {
    value = value.copyWith(
      position: value.duration,
      isPlaying: false,
    );
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    super.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExamMediaViewer URL helpers', () {
    test('resolves GitHub photo and mp4 video URLs safely', () {
      expect(
        ExamMediaViewer.resolveVideoUrl('AK_D05_06_org.wmv'),
        'https://raw.githubusercontent.com/JanZamojskiMobile/video/main/AK_D05_06_org.mp4',
      );
      expect(
        ExamMediaViewer.resolveVideoUrl('AK_D05_06_org'),
        'https://raw.githubusercontent.com/JanZamojskiMobile/video/main/AK_D05_06_org.mp4',
      );
      expect(
        ExamMediaViewer.resolvePhotoUrl('znak_a1.jpg'),
        'https://raw.githubusercontent.com/JanZamojskiMobile/photo/main/znak_a1.jpg',
      );
    });
  });

  group('ExamMediaViewer images & fallback', () {
    testWidgets('uses BorderRadius 20 and avoids 0.75 crop on images',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Center(
              child: ExamMediaViewer(
                mediaFileName: 'test_sign.jpg',
                mediaType: MediaType.image,
              ),
            ),
          ),
        ),
      );

      final clipRRect = tester.widget<ClipRRect>(find.byType(ClipRRect));
      expect(clipRRect.borderRadius, BorderRadius.circular(20));

      for (final align in tester.widgetList<Align>(find.byType(Align))) {
        expect(align.heightFactor, isNull);
      }

      final aspect = tester.widget<AspectRatio>(find.byType(AspectRatio));
      expect(aspect.aspectRatio, closeTo(16 / 9, 0.01));

      expect(find.byType(CachedNetworkImage), findsOneWidget);
      expect(find.byType(Shimmer), findsOneWidget);
    });

    testWidgets(
        'renders InteractiveViewer with 1.0..3.0 scale for placeholder/image frame without crop',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(
              child: ExamMediaViewer(
                mediaFileName: '',
                mediaType: MediaType.none,
              ),
            ),
          ),
        ),
      );

      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      expect(viewer.minScale, 1.0);
      expect(viewer.maxScale, 3.0);
    });
  });

  group('ExamMediaViewer video lifecycle & controls', () {
    testWidgets(
        'shows Shimmer while uninitialized, then plays, mutes, notifies onVideoInitialized/onVideoFinished and replays',
        (tester) async {
      final controller = _FakeVideoPlayerController();
      var initializedCalls = 0;
      var finishedCalls = 0;

      // 1. Niezainicjalizowany kontroler -> widoczny Shimmer.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: ExamMediaViewer(
                mediaFileName: 'AK_D05_06_org',
                mediaType: MediaType.video,
                controller: controller,
                videoSurfaceBuilder: (_) =>
                    const SizedBox.expand(child: ColoredBox(color: Colors.black)),
                onVideoInitialized: () => initializedCalls++,
                onVideoFinished: () => finishedCalls++,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(Shimmer), findsOneWidget);
      expect(initializedCalls, 0);

      // 2. Po inicjalizacji -> znika Shimmer, wywołuje onVideoInitialized, zachowuje pełny aspectRatio.
      await controller.initialize();
      await tester.pump();
      await tester.pump();

      expect(find.byType(Shimmer), findsNothing);
      expect(initializedCalls, 1);
      expect(find.byType(VideoProgressIndicator), findsOneWidget);
      final aspectRatio = tester.widget<AspectRatio>(find.byType(AspectRatio));
      expect(aspectRatio.aspectRatio, closeTo(16 / 9, 0.01));

      // 3. Mute / Unmute toggle.
      await tester.tap(find.byKey(const Key('media_mute_button')));
      await tester.pump();
      expect(controller.lastVolume, 0.0);

      await tester.tap(find.byKey(const Key('media_mute_button')));
      await tester.pump();
      expect(controller.lastVolume, 1.0);

      // 4. Pełny ekran otwiera dialog i pozwala go zamknąć.
      await tester.tap(find.byKey(const Key('media_fullscreen_button')));
      await tester.pumpAndSettle();
      expect(find.text('Zamknij').evaluate(), isEmpty);
      await tester.tap(find.byTooltip('Zamknij'));
      await tester.pumpAndSettle();

      // 5. Koniec filmu -> onVideoFinished oraz przycisk Replay.
      await controller.play();
      await tester.pump();
      controller.completePlayback();
      await tester.pump();
      await tester.pump();

      expect(finishedCalls, 1);
      expect(find.byKey(const Key('media_replay_button')), findsOneWidget);
      expect(find.text('Odtwórz ponownie'), findsOneWidget);

      await tester.tap(find.byKey(const Key('media_replay_button')));
      await tester.pump();
      expect(controller.seekToZeroCount, greaterThanOrEqualTo(1));
      expect(controller.playCallCount, greaterThanOrEqualTo(2));
    });

    testWidgets(
        'shows offline error with Spróbuj ponownie when video fails and recovers on retry',
        (tester) async {
      bool shouldFail = true;
      late _FakeVideoPlayerController latestController;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: ExamMediaViewer(
                mediaFileName: 'AK_D05_06_org',
                mediaType: MediaType.video,
                controllerBuilder: (_) {
                  latestController =
                      _FakeVideoPlayerController(failOnInit: shouldFail);
                  return latestController;
                },
                videoSurfaceBuilder: (_) =>
                    const SizedBox.expand(child: ColoredBox(color: Colors.black)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Brak połączenia z siecią'), findsOneWidget);
      expect(find.text('Spróbuj ponownie'), findsOneWidget);

      // Przywrócenie sieci i ponowna próba.
      shouldFail = false;
      await tester.tap(find.byKey(const Key('media_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Brak połączenia z siecią'), findsNothing);
      expect(latestController.initCallCount, 1);
      expect(latestController.playCallCount, 1);
    });
  });

  group('ExamMediaViewer study speed, loop & app lifecycle', () {
    testWidgets(
      'Study mode cycles speed (1.0x -> 0.75x -> 1.25x -> 1.0x) and toggles loop, while Exam mode hides both',
      (tester) async {
        final controller = _StudyLifecycleFakeVideoController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                child: ExamMediaViewer(
                  mediaFileName: 'STUDY01.wmv',
                  mediaType: MediaType.video,
                  examMode: false,
                  controllerBuilder: (_) => controller,
                  videoSurfaceBuilder: (_) => const SizedBox.expand(
                    child: ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final speedButton = find.byKey(const Key('media_speed_button'));
        final loopButton = find.byKey(const Key('media_loop_button'));
        expect(speedButton, findsOneWidget);
        expect(loopButton, findsOneWidget);
        expect(find.text('1.0x'), findsOneWidget);

        await tester.tap(speedButton);
        await tester.pump();
        expect(find.text('0.5x'), findsOneWidget);
        expect(controller.playbackSpeedCalls.last, 0.5);

        await tester.tap(speedButton);
        await tester.pump();
        expect(find.text('0.75x'), findsOneWidget);
        expect(controller.playbackSpeedCalls.last, 0.75);

        await tester.tap(speedButton);
        await tester.pump();
        expect(find.text('1.25x'), findsOneWidget);
        expect(controller.playbackSpeedCalls.last, 1.25);

        await tester.tap(speedButton);
        await tester.pump();
        expect(find.text('1.0x'), findsOneWidget);
        expect(controller.playbackSpeedCalls.last, 1.0);

        await tester.tap(loopButton);
        await tester.pump();
        expect(controller.loopingCalls, <bool>[true]);

        await tester.tap(loopButton);
        await tester.pump();
        expect(controller.loopingCalls, <bool>[true, false]);

        // Tryb Egzaminu ukrywa kontrolki prędkości i zapętlenia.
        final examController = _StudyLifecycleFakeVideoController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                child: ExamMediaViewer(
                  mediaFileName: 'EXAM01.wmv',
                  mediaType: MediaType.video,
                  examMode: true,
                  controllerBuilder: (_) => examController,
                  videoSurfaceBuilder: (_) => const SizedBox.expand(
                    child: ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('media_speed_button')), findsNothing);
        expect(find.byKey(const Key('media_loop_button')), findsNothing);
      },
    );

    testWidgets(
      'App lifecycle pauses playing video on background and resumes only in Exam mode',
      (tester) async {
        addTearDown(() {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });

        final studyController = _StudyLifecycleFakeVideoController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 240,
                child: ExamMediaViewer(
                  mediaFileName: 'STUDY_LIFE.wmv',
                  mediaType: MediaType.video,
                  examMode: false,
                  autoPlay: true,
                  controllerBuilder: (_) => studyController,
                  videoSurfaceBuilder: (_) => const SizedBox.expand(
                    child: ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(studyController.playCallCount, 1);
        expect(studyController.value.isPlaying, isTrue);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(studyController.pauseCallCount, 1);
        expect(studyController.value.isPlaying, isFalse);

        // W Trybie Nauki po powrocie z tła film pozostaje wstrzymany.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(studyController.playCallCount, 1);
        expect(studyController.value.isPlaying, isFalse);

        // W Trybie Egzaminu (WORD) powrót z tła automatycznie wznawia film.
        final examController = _StudyLifecycleFakeVideoController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                child: ExamMediaViewer(
                  mediaFileName: 'EXAM_LIFE.wmv',
                  mediaType: MediaType.video,
                  examMode: true,
                  autoPlay: true,
                  controllerBuilder: (_) => examController,
                  videoSurfaceBuilder: (_) => const SizedBox.expand(
                    child: ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(examController.playCallCount, 1);
        expect(examController.value.isPlaying, isTrue);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(examController.pauseCallCount, 1);
        expect(examController.value.isPlaying, isFalse);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(examController.playCallCount, 2);
        expect(examController.value.isPlaying, isTrue);
      },
    );
  });

  group('ExamMediaViewer auto-retry & manual refresh', () {
    testWidgets(
      'automatically retries video up to 2 times on transient network failure and recovers without showing error card',
      (tester) async {
        int buildCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Center(
                child: ExamMediaViewer(
                  mediaFileName: 'RETRY_OK.wmv',
                  mediaType: MediaType.video,
                  autoRetryDelay: const Duration(milliseconds: 120),
                  controllerBuilder: (_) {
                    buildCount++;
                    return _FakeVideoPlayerController(
                      failOnInit: buildCount <= 2,
                    );
                  },
                  videoSurfaceBuilder: (_) => const SizedBox.expand(
                    child: ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        expect(buildCount, 1);
        expect(find.byKey(const Key('media_auto_retry_banner')), findsOneWidget);
        expect(find.text('Brak połączenia z siecią'), findsNothing);

        // Po 1. opóźnieniu -> 1. automatyczna ponowna próba (nadal błąd).
        await tester.pump(const Duration(milliseconds: 130));
        await tester.pump();
        expect(buildCount, 2);
        expect(find.byKey(const Key('media_auto_retry_banner')), findsOneWidget);

        // Po 2. opóźnieniu -> 2. automatyczna ponowna próba (sukces!).
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump();
        expect(buildCount, 3);
        expect(find.byKey(const Key('media_auto_retry_banner')), findsNothing);
        expect(find.text('Brak połączenia z siecią'), findsNothing);
        expect(find.byKey(const Key('media_manual_refresh_button')), findsOneWidget);
      },
    );

    testWidgets(
      'shows offline error card after exhausting 2 auto-retries and supports manual refresh',
      (tester) async {
        int buildCount = 0;
        bool shouldFail = true;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Center(
                child: ExamMediaViewer(
                  mediaFileName: 'RETRY_FAIL.wmv',
                  mediaType: MediaType.video,
                  autoRetryDelay: const Duration(milliseconds: 100),
                  controllerBuilder: (_) {
                    buildCount++;
                    return _FakeVideoPlayerController(failOnInit: shouldFail);
                  },
                  videoSurfaceBuilder: (_) => const SizedBox.expand(
                    child: ColoredBox(color: Colors.black),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // 1 próba początkowa + 2 automatyczne ponowienia = 3 wywołania.
        expect(buildCount, 3);
        expect(find.text('Brak połączenia z siecią'), findsOneWidget);
        expect(find.byKey(const Key('media_retry_button')), findsOneWidget);

        // Ręczne odświeżenie przywraca film.
        shouldFail = false;
        await tester.tap(find.byKey(const Key('media_retry_button')));
        await tester.pumpAndSettle();
        expect(buildCount, 4);
        expect(find.text('Brak połączenia z siecią'), findsNothing);
      },
    );

    testWidgets(
      'auto-retries photo up to 2 times on network error and allows manual refresh in Study mode',
      (tester) async {
        int photoLoads = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Center(
                child: ExamMediaViewer(
                  mediaFileName: 'znak_retry.jpg',
                  mediaType: MediaType.image,
                  examMode: false,
                  autoRetryDelay: const Duration(milliseconds: 100),
                  photoProviderBuilder: (url) => _RetryTestImageProvider(
                    url: url,
                    onAttempt: () {
                      photoLoads++;
                      return photoLoads <= 2;
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump();
        expect(photoLoads, 1);
        expect(find.byKey(const Key('media_auto_retry_banner')), findsOneWidget);

        // 1. automatyczne ponowienie (błąd).
        await tester.pump(const Duration(milliseconds: 110));
        await tester.pump();
        await tester.pump();
        expect(photoLoads, 2);

        // 2. automatyczne ponowienie (sukces po dekodowaniu 1x1 PNG).
        await tester.pump(const Duration(milliseconds: 210));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        await tester.pump();

        expect(photoLoads, 3);
        expect(find.text('Brak połączenia z siecią'), findsNothing);
        expect(find.byKey(const Key('media_manual_refresh_button')), findsOneWidget);

        // Ręczne odświeżenie wymusza kolejne pobranie zdjęcia.
        await tester.tap(find.byKey(const Key('media_manual_refresh_button')));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        expect(photoLoads, 4);
      },
    );
  });
}

class _RetryTestImageStreamCompleter extends ImageStreamCompleter {
  _RetryTestImageStreamCompleter({required bool fail}) {
    Future<void>.microtask(() async {
      if (fail) {
        reportError(
          exception: StateError('Simulated photo network error'),
          stack: StackTrace.current,
          silent: true,
        );
        return;
      }
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 2, 2),
        Paint()..color = const Color(0xFF16A34A),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(2, 2);
      setImage(ImageInfo(image: image, scale: 1.0));
    });
  }
}

class _RetryTestImageProvider extends ImageProvider<_RetryTestImageProvider> {
  final String url;
  final bool Function() onAttempt;

  const _RetryTestImageProvider({
    required this.url,
    required this.onAttempt,
  });

  @override
  Future<_RetryTestImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<_RetryTestImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _RetryTestImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return _RetryTestImageStreamCompleter(fail: onAttempt());
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _RetryTestImageProvider &&
          runtimeType == other.runtimeType &&
          url == other.url;

  @override
  int get hashCode => url.hashCode;
}

class _StudyLifecycleFakeVideoController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  int initCallCount = 0;
  int playCallCount = 0;
  int pauseCallCount = 0;
  final List<double> playbackSpeedCalls = <double>[];
  final List<bool> loopingCalls = <bool>[];

  _StudyLifecycleFakeVideoController()
      : super(
          const VideoPlayerValue(
            duration: Duration.zero,
            isInitialized: false,
          ),
        );

  @override
  Future<void> initialize() async {
    initCallCount++;
    value = const VideoPlayerValue(
      duration: Duration(seconds: 10),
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
    pauseCallCount++;
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> setVolume(double volume) async {
    value = value.copyWith(volume: volume);
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    playbackSpeedCalls.add(speed);
    value = value.copyWith(playbackSpeed: speed);
  }

  @override
  Future<void> setLooping(bool looping) async {
    loopingCalls.add(looping);
    value = value.copyWith(isLooping: looping);
  }

  @override
  Future<void> dispose() async {
    super.dispose();
  }
}
