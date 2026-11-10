import 'package:cached_network_image/cached_network_image.dart';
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
}
