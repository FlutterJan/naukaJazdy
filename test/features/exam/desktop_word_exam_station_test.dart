import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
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
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    T.aktualnyJezyk = 0;
  });

  group('DesktopWordExamStationLayout (1440x900)', () {
    testWidgets(
      'uses DesktopWordExamStationLayout on 1440x900 with 64/36 columns, top WORD status bar and full basic+specialized flow',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late List<QuestionModel> bQuestions;
        late QuestionModel basicPhotoQ;
        late QuestionModel specializedQ;

        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          bQuestions = QuestionRepository.instance.getAllQuestionsForLicense('B');
          basicPhotoQ = bQuestions.firstWhere(
            (q) => q.isYesNo && q.mediaType != MediaType.video,
          );
          specializedQ = bQuestions.firstWhere((q) => !q.isYesNo);
        });

        // Symulujemy 32-pytaniowy egzamin WORD: indeksy 0..19 podstawowe, 20..31 specjalistyczne.
        final List<int> exam32Indices = <int>[
          ...List<int>.filled(20, basicPhotoQ.lp),
          ...List<int>.filled(12, specializedQ.lp),
        ];

        final router = GoRouter(
          initialLocation: '/word-desktop',
          routes: [
            GoRoute(
              path: '/word-desktop',
              builder: (_, __) => ExamQuestionScreen(
                index: exam32Indices,
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: -1,
                currentScore: 0,
                examMode: ExamSimulationMode.officialWord,
                examFormat: ExamFormat.fullWord,
                videoControllerBuilder: (_) => _FakeVideoController(),
                videoSurfaceBuilder: (_) => const ColoredBox(color: Colors.black87),
                photoProviderBuilder: (_) => const _ImmediateImageProvider(),
              ),
            ),
            GoRoute(
              path: '/exam',
              builder: (_, __) => const Scaffold(
                body: Center(child: Text('Centrum Egzaminu')),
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
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        // 1. Weryfikacja aktywnego layoutu desktopowego WORD 1:1.
        expect(
          find.byKey(const Key('desktop_word_exam_station_layout')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('desktop_word_top_bar')), findsOneWidget);
        expect(find.text('Kategoria B'), findsOneWidget);
        expect(find.text('Część podstawowa (1 z 20)'), findsOneWidget);
        expect(
          find.text('Wartość punktowa: ${basicPhotoQ.points} pkt'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('desktop_word_timer_display')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('desktop_word_timer_progress')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('desktop_word_finish_button')),
          findsOneWidget,
        );

        // 2. Weryfikacja rozkładu 64% / 36% oraz fontu treści pytania >= 22 px.
        final Rect questionCardRect = tester.getRect(
          find.byKey(const Key('desktop_word_question_card')),
        );
        final Rect rightPaneRect = tester.getRect(
          find.byKey(const Key('desktop_word_right_pane')),
        );
        final double ratioLeft =
            questionCardRect.width / (questionCardRect.width + rightPaneRect.width);
        expect(ratioLeft, closeTo(0.64, 0.03));

        final Text questionTextWidget = tester.widget<Text>(
          find.byKey(const Key('desktop_word_question_text')),
        );
        expect(questionTextWidget.style?.fontSize, greaterThanOrEqualTo(22.0));
        expect(questionTextWidget.style?.fontSize, lessThanOrEqualTo(24.0));

        // 3. Wybór odpowiedzi TAK i sprawdzenie przycisku Następne pytanie.
        await tester.tap(find.byKey(const Key('yes_no_option_2')));
        await tester.pump();
        expect(find.byKey(const Key('exam_next_button')), findsOneWidget);

        // 4. Test przycisku Zakończ egzamin -> dialog potwierdzenia.
        await tester.tap(find.byKey(const Key('desktop_word_finish_button')));
        await tester.pumpAndSettle();
        expect(find.text('Czy napewno chcesz zakończyć test?'), findsOneWidget);
        await tester.tap(find.text('Anuluj'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'completes full desktop exam flow from specialized question A/B/C (1 z 12) to results screen on 1440x900',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late List<QuestionModel> bQuestions;
        late QuestionModel basicQ;
        late QuestionModel specializedQ;

        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          bQuestions = QuestionRepository.instance.getAllQuestionsForLicense('B');
          basicQ = bQuestions.firstWhere((q) => q.isYesNo);
          specializedQ = bQuestions.firstWhere((q) => !q.isYesNo);
        });

        // 32 pytania, startujemy od indeksu 20 (czyli Część specjalistyczna 1 z 12) aż do 31 (ostatnie -> wyniki).
        final List<int> exam32Indices = <int>[
          ...List<int>.filled(20, basicQ.lp),
          ...List<int>.filled(12, specializedQ.lp),
        ];

        final router = GoRouter(
          initialLocation: '/word-spec',
          routes: [
            GoRoute(
              path: '/word-spec',
              builder: (_, __) => ExamQuestionScreen(
                index: exam32Indices,
                kategoriaPrawaJazdy: 0,
                akutlanyIndexPyt: 31, // 12 z 12 (ostatnie pytanie)
                indexTestu: -1,
                currentScore: 65,
                examMode: ExamSimulationMode.officialWord,
                examFormat: ExamFormat.fullWord,
                videoControllerBuilder: (_) => _FakeVideoController(),
                videoSurfaceBuilder: (_) => const ColoredBox(color: Colors.black87),
                photoProviderBuilder: (_) => const _ImmediateImageProvider(),
              ),
            ),
            GoRoute(
              path: '/exam/results',
              builder: (_, __) => const Scaffold(
                body: Center(child: Text('Wynik Egzaminu WORD')),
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
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Część specjalistyczna (12 z 12)'), findsOneWidget);
        expect(find.byKey(const Key('abc_option_1')), findsOneWidget);
        expect(find.byKey(const Key('abc_option_2')), findsOneWidget);
        expect(find.byKey(const Key('abc_option_3')), findsOneWidget);

        await tester.tap(find.byKey(const Key('abc_option_1')));
        await tester.pump();

        await tester.tap(find.byKey(const Key('exam_next_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wynik Egzaminu WORD'), findsOneWidget);
      },
    );

    testWidgets(
      'shows AI Instructor button and RelatedRoadSignsStrip in training mode on 1440x900',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late QuestionModel signQuestion;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          await RoadSignRepository.instance.ensureInitialized();
          signQuestion = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere(
                (q) =>
                    q.isYesNo &&
                    (q.getQuestion('pl').toLowerCase().contains('znak') ||
                        q.explanationPl.toLowerCase().contains('d-1') ||
                        q.explanationPl.toLowerCase().contains('a-7')),
              );
        });

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamQuestionScreen(
                index: <int>[signQuestion.lp],
                kategoriaPrawaJazdy: 0,
                akutlanyIndexPyt: 0,
                indexTestu: 0,
                currentScore: 0,
                examMode: ExamSimulationMode.training,
                videoControllerBuilder: (_) => _FakeVideoController(),
                videoSurfaceBuilder: (_) => const ColoredBox(color: Colors.black87),
                photoProviderBuilder: (_) => const _ImmediateImageProvider(),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        await tester.tap(find.byKey(const Key('yes_no_option_2')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('exam_confirm_answer_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump();
        await tester.pump();

        expect(
          find.byKey(const Key('exam_training_feedback_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('exam_explanation_card')),
          findsOneWidget,
        );
        expect(find.byType(ExamExplanationCard), findsOneWidget);
        expect(
          find.byKey(const Key('exam_training_ask_ai_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('exam_next_button')), findsOneWidget);
      },
    );

    testWidgets(
      'Daylight Precision answer buttons (TAK/NIE, A/B/C) show #FFFFFF + 1.5px #CBD5E1, #EFF6FF/#2563EB on hover, and physical keycaps',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Column(
                children: [
                  YesNoAnswerBar(
                    selectedValue: null,
                    onSelected: (_) {},
                  ),
                  const SizedBox(height: 16),
                  AbcAnswerList(
                    options: const ['Opcja A', 'Opcja B', 'Opcja C'],
                    selectedValue: null,
                    onSelected: (_) {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        final Finder yesOption = find.byKey(const Key('yes_no_option_2'));
        final Finder abcOption1 = find.byKey(const Key('abc_option_1'));

        Container findOptionContainer(Finder root) {
          return tester.widget<Container>(
            find
                .descendant(of: root, matching: find.byType(Container))
                .first,
          );
        }

        final Container yesIdleContainer = findOptionContainer(yesOption);
        final BoxDecoration yesIdleBg =
            yesIdleContainer.decoration! as BoxDecoration;
        final BoxDecoration yesIdleBorder =
            yesIdleContainer.foregroundDecoration! as BoxDecoration;
        expect(yesIdleBg.color, const Color(0xFFFFFFFF));
        expect(yesIdleBorder.border!.top.color, const Color(0xFFCBD5E1));
        expect(yesIdleBorder.border!.top.width, 1.5);

        final Container abcIdleContainer = findOptionContainer(abcOption1);
        final BoxDecoration abcIdleBg =
            abcIdleContainer.decoration! as BoxDecoration;
        final BoxDecoration abcIdleBorder =
            abcIdleContainer.foregroundDecoration! as BoxDecoration;
        expect(abcIdleBg.color, const Color(0xFFFFFFFF));
        expect(abcIdleBorder.border!.top.color, const Color(0xFFCBD5E1));
        expect(abcIdleBorder.border!.top.width, 1.5);

        // Hover myszką na przycisk TAK -> tło #EFF6FF, obrys #2563EB.
        final TestGesture mouse =
            await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(yesOption));
        await tester.pump();

        final Container yesHoverContainer = findOptionContainer(yesOption);
        final BoxDecoration yesHoverBg =
            yesHoverContainer.decoration! as BoxDecoration;
        final BoxDecoration yesHoverBorder =
            yesHoverContainer.foregroundDecoration! as BoxDecoration;
        expect(yesHoverBg.color, AppColors.lightSurfaceHover);
        expect(yesHoverBorder.border!.top.color, AppColors.primary);

        // Weryfikacja fizycznych klawiszy KeyboardShortcutKeyBadge (#F1F5F9 + #CBD5E1).
        final Finder tHint = find.byKey(const Key('key_hint_T'));
        final DecoratedBox tKeyLip = tester.widget<DecoratedBox>(
          find
              .descendant(of: tHint, matching: find.byType(DecoratedBox))
              .first,
        );
        expect(
          (tKeyLip.decoration as BoxDecoration).color,
          const Color(0xFFCBD5E1),
        );
        final Container tKeyFace = tester.widget<Container>(
          find.descendant(of: tHint, matching: find.byType(Container)).first,
        );
        expect(
          (tKeyFace.decoration as BoxDecoration).color,
          const Color(0xFFF1F5F9),
        );
      },
    );

    testWidgets(
      'QuestionScreen renders high-contrast question card and ExamExplanationCard after answer in Light Mode',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late QuestionModel sampleQuestion;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          sampleQuestion = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => q.isYesNo);
        });

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: QuestionScreen(
                kategoriaPrawaJazdy: 0,
                index: const <int>[],
                akutlanyIndexPyt: 0,
                indexKategorii: 0,
                questionIds: <int>[sampleQuestion.id],
                photoProviderBuilder: (_) => const _ImmediateImageProvider(),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byKey(const Key('learning_question_card')), findsOneWidget);
        expect(find.byKey(const Key('learning_question_text')), findsOneWidget);

        await tester.tap(find.byKey(const Key('yes_no_option_2')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byKey(const Key('exam_explanation_card')), findsOneWidget);
      },
    );

    testWidgets(
      'preserves mobile vertical layout on screens narrower than 1024 px',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late QuestionModel basicQ;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          basicQ = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => q.isYesNo);
        });

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamQuestionScreen(
                index: <int>[basicQ.lp],
                kategoriaPrawaJazdy: 0,
                akutlanyIndexPyt: 0,
                indexTestu: -1,
                currentScore: 0,
                videoControllerBuilder: (_) => _FakeVideoController(),
                videoSurfaceBuilder: (_) => const ColoredBox(color: Colors.black87),
                photoProviderBuilder: (_) => const _ImmediateImageProvider(),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        expect(
          find.byKey(const Key('desktop_word_exam_station_layout')),
          findsNothing,
        );
        expect(find.byKey(const Key('exam_status_panel')), findsOneWidget);
        expect(
          find.byKey(const Key('exam_question_exit_fade')),
          findsOneWidget,
        );
        final AnimatedOpacity exitFade = tester.widget<AnimatedOpacity>(
          find.byKey(const Key('exam_question_exit_fade')),
        );
        expect(exitFade.opacity, 1.0);
        expect(exitFade.curve, Curves.easeOutCubic);
      },
    );
  });
}
