import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_b2b_landing_page_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class _DeviceViewportProfile {
  final String label;
  final Size size;
  final double devicePixelRatio;

  const _DeviceViewportProfile({
    required this.label,
    required this.size,
    this.devicePixelRatio = 1.0,
  });
}

const List<_DeviceViewportProfile> _targetProfiles = <_DeviceViewportProfile>[
  _DeviceViewportProfile(
    label: '1. Mały telefon (iPhone SE / kompaktowy Android)',
    size: Size(375, 667),
    devicePixelRatio: 1.0,
  ),
  _DeviceViewportProfile(
    label: '2. Standardowy smartfon (iPhone 16 Pro)',
    size: Size(393, 852),
    devicePixelRatio: 1.0,
  ),
  _DeviceViewportProfile(
    label: '3. Tablet pionowo (iPad)',
    size: Size(820, 1180),
    devicePixelRatio: 1.0,
  ),
  _DeviceViewportProfile(
    label: '4. Laptop w biurze OSK (HD+ 16:9)',
    size: Size(1366, 768),
    devicePixelRatio: 1.0,
  ),
  _DeviceViewportProfile(
    label: '5. Duży monitor / Rzutnik OSK (Full HD 16:9)',
    size: Size(1920, 1080),
    devicePixelRatio: 1.0,
  ),
];

class _FakeVideoController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  _FakeVideoController()
      : super(
          const VideoPlayerValue(
            duration: Duration(seconds: 10),
            size: Size(1280, 720),
            isInitialized: true,
          ),
        );

  @override
  Future<void> initialize() async {}

  @override
  Future<void> play() async {
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> dispose() async {
    super.dispose();
  }
}

class _ImmediateImageStreamCompleter extends ImageStreamCompleter {
  _ImmediateImageStreamCompleter() {
    _emit();
  }

  Future<void> _emit() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 2, 2),
      Paint()..color = const Color(0xFF2563EB),
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(2, 2);
    setImage(ImageInfo(image: image, scale: 1.0));
  }
}

class _ImmediateImageProvider extends ImageProvider<_ImmediateImageProvider> {
  const _ImmediateImageProvider();

  @override
  Future<_ImmediateImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<_ImmediateImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _ImmediateImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return _ImmediateImageStreamCompleter();
  }
}

Future<void> _pumpAndAssertZeroOverflow({
  required WidgetTester tester,
  required _DeviceViewportProfile profile,
  required String screenName,
  required SharedPreferences prefs,
  required Widget child,
  VoidCallback? extraAssertions,
}) async {
  tester.view.physicalSize = profile.size;
  tester.view.devicePixelRatio = profile.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final List<FlutterErrorDetails> capturedErrors = <FlutterErrorDetails>[];
  final FlutterExceptionHandler? originalOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    capturedErrors.add(details);
  };

  try {
    final GoRouter router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, __) => child,
        ),
        GoRoute(
          path: '/:rest(.*)',
          builder: (_, __) => const Scaffold(body: SizedBox.shrink()),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final Object? pendingException = tester.takeException();
    expect(
      pendingException,
      isNull,
      reason:
          '[$screenName @ ${profile.label}] Wykryto wyjątek: $pendingException',
    );
    expect(
      capturedErrors,
      isEmpty,
      reason:
          '[$screenName @ ${profile.label}] Wykryto błędy layoutu/FlutterError: '
          '${capturedErrors.map((e) => e.exceptionAsString()).join(' | ')}',
    );

    extraAssertions?.call();

    // Oczyszczenie drzewa przed kolejnym ekranem, aby zatrzymać ewentualne timery.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  } finally {
    FlutterError.onError = originalOnError;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late List<int> examQuestionIndices;

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async {
        if (call.method == 'getTemporaryDirectory' ||
            call.method == 'getApplicationSupportDirectory' ||
            call.method == 'getApplicationDocumentsDirectory') {
          return Directory.systemTemp.path;
        }
        return null;
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (MethodCall call) async => 1,
    );

    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    T.aktualnyJezyk = 0;

    await QuestionRepository.instance.ensureInitialized();
    await ProgressRepository.instance.ensureInitialized();
    await RoadSignRepository.instance.ensureInitialized();

    final List<QuestionModel> bQuestions =
        QuestionRepository.instance.getAllQuestionsForLicense('B');
    final QuestionModel basicPhotoQ = bQuestions.firstWhere(
      (q) => q.isYesNo && q.mediaType != MediaType.video,
    );
    final QuestionModel specializedQ = bQuestions.firstWhere(
      (q) => !q.isYesNo,
    );
    examQuestionIndices = <int>[
      ...List<int>.filled(20, basicPhotoQ.lp),
      ...List<int>.filled(12, specializedQ.lp),
    ];
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    T.aktualnyJezyk = 0;
  });

  for (final _DeviceViewportProfile profile in _targetProfiles) {
    group('Audyt Zero-Overflow — ${profile.label}', () {
      testWidgets('DashboardScreen renderuje się bez overflow', (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'DashboardScreen',
          prefs: prefs,
          child: const DashboardScreen(),
        );
      });

      testWidgets('OskCourseRoadmapScreen renderuje się bez overflow',
          (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'OskCourseRoadmapScreen',
          prefs: prefs,
          child: const OskCourseRoadmapScreen(),
        );
      });

      testWidgets('OskLecturePlayerScreen renderuje się bez overflow',
          (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'OskLecturePlayerScreen',
          prefs: prefs,
          child: OskLecturePlayerScreen(
            module: OskCourseCurriculumCatalog.allModules.first,
            autoStartTimer: false,
          ),
        );
      });

      testWidgets(
          'ExamQuestionScreen (mobilny / DesktopWordExamStationLayout) renderuje się bez overflow',
          (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'ExamQuestionScreen',
          prefs: prefs,
          child: ExamQuestionScreen(
            index: examQuestionIndices,
            kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
            akutlanyIndexPyt: 0,
            indexTestu: -1,
            currentScore: 0,
            examMode: ExamSimulationMode.officialWord,
            examFormat: ExamFormat.fullWord,
            timerEnabled: false,
            videoControllerBuilder: (_) => _FakeVideoController(),
            videoSurfaceBuilder: (_) => const ColoredBox(color: Colors.black87),
            photoProviderBuilder: (_) => const _ImmediateImageProvider(),
          ),
          extraAssertions: () {
            if (profile.size.width >= 1024) {
              expect(
                find.byKey(const Key('desktop_word_exam_station_layout')),
                findsOneWidget,
              );
            }
          },
        );
      });

      testWidgets('RoadSignsHomeScreen renderuje się bez overflow',
          (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'RoadSignsHomeScreen',
          prefs: prefs,
          child: const RoadSignsHomeScreen(),
        );
      });

      testWidgets('ClassroomBoardScreen renderuje się bez overflow',
          (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'ClassroomBoardScreen',
          prefs: prefs,
          child: const ClassroomBoardScreen(),
        );
      });

      testWidgets('OskAdminPortalScreen renderuje się bez overflow',
          (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'OskAdminPortalScreen',
          prefs: prefs,
          child: const OskAdminPortalScreen(),
        );
      });

      testWidgets('OskB2bLandingPageScreen renderuje się bez overflow',
          (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'OskB2bLandingPageScreen',
          prefs: prefs,
          child: const OskB2bLandingPageScreen(),
        );
      });

      testWidgets('PaywallScreen renderuje się bez overflow', (tester) async {
        await _pumpAndAssertZeroOverflow(
          tester: tester,
          profile: profile,
          screenName: 'PaywallScreen',
          prefs: prefs,
          child: const PaywallScreen(),
        );
      });
    });
  }
}
