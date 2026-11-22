import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/onboarding/onboarding_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class _PerfFakeVideoController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  _PerfFakeVideoController()
      : super(
          const VideoPlayerValue(
            duration: Duration.zero,
            isInitialized: false,
          ),
        );

  @override
  Future<void> initialize() async {
    value = const VideoPlayerValue(
      duration: Duration(seconds: 10),
      size: Size(1280, 720),
      isInitialized: true,
      isPlaying: false,
    );
  }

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'kategoriaIndex': 1,
      'jezykIndex': 0,
    });
  });

  group('Performance Pass verification', () {
    test('configureImageCacheLimits sets 100 MB memory cap and 200 items limit',
        () {
      configureImageCacheLimits();
      expect(PaintingBinding.instance.imageCache.maximumSizeBytes, 100 << 20);
      expect(PaintingBinding.instance.imageCache.maximumSize, 200);
    });

    testWidgets(
        'ExamQuestionScreen 1-second timer updates ONLY status bar without rebuilding ExamMediaViewer',
        (tester) async {
      late QuestionModel videoYesNo;
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        videoYesNo = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .firstWhere((q) => q.isYesNo && q.mediaType == MediaType.video);
      });

      int mediaSurfaceBuildCount = 0;

      final router = GoRouter(
        initialLocation: '/sim',
        routes: [
          GoRoute(
            path: '/sim',
            builder: (_, __) => ExamQuestionScreen(
              index: <int>[videoYesNo.lp],
              kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
              akutlanyIndexPyt: 0,
              indexTestu: 0,
              currentScore: 0,
              videoControllerBuilder: (_) => _PerfFakeVideoController(),
              videoSurfaceBuilder: (_) {
                mediaSurfaceBuildCount++;
                return const ColoredBox(color: Colors.black87);
              },
            ),
          ),
          GoRoute(
            path: '/exam/results',
            builder: (_, __) => const Scaffold(body: SizedBox.shrink()),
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
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('15 s / 15 s'), findsOneWidget);
      expect(
        find.text('Pierwsza klatka gotowa • odtwarzanie ruszy po 15 s'),
        findsOneWidget,
      );

      // Zerujemy licznik przebudów powierzchni wideo po ustabilizowaniu ładowania.
      final int buildsAfterLoad = mediaSurfaceBuildCount;
      expect(buildsAfterLoad, greaterThan(0));

      // Upływ kolejnych 5 sekund (15 s -> 10 s) aktualizuje wyłącznie zegar.
      for (int sec = 14; sec >= 10; sec--) {
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('$sec s / 15 s'), findsOneWidget);
        expect(find.text('Czas: $sec s'), findsOneWidget);
        expect(
          find.text('Pierwsza klatka gotowa • odtwarzanie ruszy po $sec s'),
          findsOneWidget,
        );
        expect(mediaSurfaceBuildCount, buildsAfterLoad);
      }
    });

    testWidgets(
        'ExamTrapsScreen uses lazy CustomScrollView + SliverList instead of building all 100 traps eagerly',
        (tester) async {
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExamTrapsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CustomScrollView), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();
      final Finder builtTrapCards = find.byWidgetPredicate(
        (w) => w.key?.toString().contains('exam_trap_card_') ?? false,
      );
      // Leniwe renderowanie buduje wyłącznie elementy w oknie widoku + cacheExtent (< 100).
      expect(builtTrapCards.evaluate().length, lessThan(25));
      expect(builtTrapCards.evaluate().length, greaterThan(0));
    });

    testWidgets(
        'OnboardingScreen renders without shrinkWrap:true GridView inside SingleChildScrollView',
        (tester) async {
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const OnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final shrinkWrapGrids = tester.widgetList<GridView>(find.byType(GridView)).where(
            (g) => g.shrinkWrap,
          );
      expect(shrinkWrapGrids, isEmpty);
      expect(find.byKey(const ValueKey('onboarding_lang_pl')), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding_lang_uk')), findsOneWidget);
    });
  });
}

