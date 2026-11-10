import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class _ControllableFakeVideoController
    extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  Completer<void>? pendingInit;
  int playCount = 0;
  int pauseCount = 0;

  _ControllableFakeVideoController({this.pendingInit})
      : super(
          const VideoPlayerValue(
            duration: Duration.zero,
            isInitialized: false,
          ),
        );

  @override
  Future<void> initialize() async {
    if (pendingInit != null) {
      await pendingInit!.future;
    }
    value = const VideoPlayerValue(
      duration: Duration(seconds: 12),
      size: Size(1280, 720),
      isInitialized: true,
      isPlaying: false,
    );
  }

  void setBuffering(bool buffering) {
    value = value.copyWith(isBuffering: buffering);
  }

  @override
  Future<void> play() async {
    playCount++;
    value = value.copyWith(isPlaying: true, isBuffering: false);
  }

  @override
  Future<void> pause() async {
    pauseCount++;
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> setVolume(double volume) async {
    value = value.copyWith(volume: volume);
  }

  void completePlayback() {
    value = value.copyWith(
      position: value.duration,
      isPlaying: false,
      isBuffering: false,
    );
  }

  @override
  Future<void> dispose() async {
    super.dispose();
  }
}

class _DeferredImageStreamCompleter extends ImageStreamCompleter {
  Future<void> completeWith1x1Png() async {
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

class _ControllableImageProvider
    extends ImageProvider<_ControllableImageProvider> {
  final _DeferredImageStreamCompleter completer;
  final bool completeSynchronously;

  const _ControllableImageProvider({
    required this.completer,
    this.completeSynchronously = false,
  });

  @override
  Future<_ControllableImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) {
    return SynchronousFuture<_ControllableImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _ControllableImageProvider key,
    ImageDecoderCallback decode,
  ) {
    if (completeSynchronously) {
      completer.completeWith1x1Png();
    }
    return completer;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('ExamQuestionScreen timer color curve', () {
    test('smoothly shifts green -> yellow -> red (<= 5 s) and secondary when paused',
        () {
      const colors = AppColorExtension.light;

      expect(
        ExamQuestionScreen.resolveTimerColor(
          remainingSeconds: 15,
          totalSeconds: 15,
          isPaused: true,
          colors: colors,
        ),
        colors.secondary,
      );

      final startColor = ExamQuestionScreen.resolveTimerColor(
        remainingSeconds: 15,
        totalSeconds: 15,
        isPaused: false,
        colors: colors,
      );
      expect(startColor, AppColors.success);

      final midColor = ExamQuestionScreen.resolveTimerColor(
        remainingSeconds: 8,
        totalSeconds: 15,
        isPaused: false,
        colors: colors,
      );
      // Połowa czasu wpada w odcień żółto-bursztynowy.
      expect(midColor.toARGB32(), isNot(equals(AppColors.success.toARGB32())));
      expect(midColor.toARGB32(), isNot(equals(AppColors.error.toARGB32())));

      for (final critical in [5, 4, 3, 2, 1]) {
        expect(
          ExamQuestionScreen.resolveTimerColor(
            remainingSeconds: critical,
            totalSeconds: 15,
            isPaused: false,
            colors: colors,
          ),
          AppColors.error,
        );
      }
    });
  });

  group('WORD / PWPW Info-Car 3-phase & 50s simulator timer', () {
    testWidgets(
      'Basic video question: Phase 1 (15s with background buffering) -> Start wideo -> Phase 2 (clock paused during playback & mid-buffering) -> Phase 3 (15s with red last-5s pulse & auto-advance)',
      (tester) async {
        late QuestionModel videoYesNo;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          videoYesNo = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => q.isYesNo && q.mediaType == MediaType.video);
        });

        final initCompleter = Completer<void>();
        late _ControllableFakeVideoController fakeVideo;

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
                videoControllerBuilder: (_) {
                  fakeVideo =
                      _ControllableFakeVideoController(pendingInit: initCompleter);
                  return fakeVideo;
                },
                videoSurfaceBuilder: (_) =>
                    const ColoredBox(color: Colors.black87),
              ),
            ),
            GoRoute(
              path: '/exam/results',
              builder: (_, __) => const Scaffold(
                body: Center(child: Text('Koniec symulacji')),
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

        // FAZA 1: Zapoznanie (15 s) — wideo buforuje się w tle, ale zegar odlicza 15 -> 13 s.
        expect(find.text('Faza 1 • Zapoznanie z pytaniem'), findsOneWidget);
        expect(find.text('15 s / 15 s'), findsOneWidget);
        expect(find.byKey(const Key('exam_start_video_button')), findsOneWidget);
        expect(find.text('Wideo buforuje się w tle...'), findsOneWidget);
        expect(fakeVideo.playCount, 0);

        await tester.pump(const Duration(seconds: 2));
        expect(find.text('13 s / 15 s'), findsOneWidget);

        // Gdy buforowanie w tle się zakończy, pojawia się statyczna 1. klatka BEZ autostartu.
        initCompleter.complete();
        await tester.pump();
        await tester.pump();
        expect(fakeVideo.playCount, 0);
        expect(
          find.text('Pierwsza klatka gotowa • odtwarzanie ruszy po 13 s'),
          findsOneWidget,
        );

        // Użytkownik klika „Start wideo” wcześniej -> Faza 2 (zegar odpowiedzi zatrzymany).
        await tester.ensureVisible(
          find.byKey(const Key('exam_start_video_button')),
        );
        await tester.tap(find.byKey(const Key('exam_start_video_button')));
        await tester.pump();
        await tester.pump();

        expect(fakeVideo.playCount, 1);
        expect(find.text('Odtwarzanie filmu...'), findsWidgets);
        expect(find.text('Zegar zatrzymany'), findsOneWidget);
        expect(find.byKey(const Key('exam_start_video_button')), findsNothing);

        // Czas mija w trakcie oglądania filmu — zegar stoi w miejscu!
        await tester.pump(const Duration(seconds: 8));
        expect(find.text('Odtwarzanie filmu...'), findsWidgets);
        expect(find.text('Zegar zatrzymany'), findsOneWidget);

        // Chwilowe buforowanie sieciowe w trakcie filmu również trzyma zegar zatrzymany.
        fakeVideo.setBuffering(true);
        await tester.pump();
        await tester.pump();
        expect(find.text('Buforowanie wideo...'), findsOneWidget);
        expect(find.text('Zegar zatrzymany'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('Zegar zatrzymany'), findsOneWidget);

        // Powrót płynnego odtwarzania -> „Odtwarzanie filmu...”.
        fakeVideo.setBuffering(false);
        await tester.pump();
        await tester.pump();
        expect(find.text('Odtwarzanie filmu...'), findsWidgets);

        // Koniec filmu -> natychmiastowy start Fazy 3 (15 s na decyzję).
        fakeVideo.completePlayback();
        await tester.pump();
        await tester.pump();
        expect(find.text('Faza 3 • Czas na odpowiedź'), findsOneWidget);
        expect(find.text('15 s / 15 s'), findsOneWidget);

        // Odliczenie 10 s -> ostatnie 5 sekund -> czerwony LinearProgressIndicator z pulsowaniem.
        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('5 s / 15 s'), findsOneWidget);

        final progressBar = tester.widget<LinearProgressIndicator>(
          find.byKey(const Key('exam_timer_progress_bar')),
        );
        final colorAnim = progressBar.valueColor as AlwaysStoppedAnimation<Color>;
        expect(colorAnim.value, AppColors.error);

        // Pozostałe 5 s -> automatyczne przejście do wyników egzaminu.
        for (int s = 0; s < 5; s++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Koniec symulacji'), findsOneWidget);
      },
    );

    testWidgets(
      'Basic video question waits in buffering pause if 15s Phase 1 ends before video finishes buffering',
      (tester) async {
        late QuestionModel videoYesNo;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          videoYesNo = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => q.isYesNo && q.mediaType == MediaType.video);
        });

        final initCompleter = Completer<void>();
        late _ControllableFakeVideoController fakeVideo;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamQuestionScreen(
                index: <int>[videoYesNo.lp],
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: 0,
                currentScore: 0,
                videoControllerBuilder: (_) {
                  fakeVideo =
                      _ControllableFakeVideoController(pendingInit: initCompleter);
                  return fakeVideo;
                },
                videoSurfaceBuilder: (_) =>
                    const ColoredBox(color: Colors.black87),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        // Pełne 15 s Fazy 1 mija, zanim powolny film zdąży się zainicjalizować.
        for (int s = 0; s < 15; s++) {
          await tester.pump(const Duration(seconds: 1));
        }

        // Po 15 s system NIE zużywa czasu na decyzję — zatrzymuje się w oczekiwaniu na bufor.
        expect(find.text('Buforowanie wideo...'), findsOneWidget);
        expect(find.text('Zegar zatrzymany'), findsOneWidget);

        await tester.pump(const Duration(seconds: 6));
        expect(find.text('Zegar zatrzymany'), findsOneWidget);

        // Gdy bufor się ukończy, film rusza sam, a po jego końcu rusza pełne 15 s Fazy 3.
        initCompleter.complete();
        await tester.pump();
        await tester.pump();
        expect(fakeVideo.playCount, 1);
        expect(find.text('Odtwarzanie filmu...'), findsWidgets);

        fakeVideo.completePlayback();
        await tester.pump();
        await tester.pump();
        expect(find.text('Faza 3 • Czas na odpowiedź'), findsOneWidget);
        expect(find.text('15 s / 15 s'), findsOneWidget);
      },
    );

    testWidgets(
      'Basic photo question runs 15s Phase 1 then immediately launches 15s decision Phase 3',
      (tester) async {
        late QuestionModel photoYesNo;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          photoYesNo = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => q.isYesNo && q.mediaType == MediaType.image);
        });

        final imageCompleter = _DeferredImageStreamCompleter();

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamQuestionScreen(
                index: <int>[photoYesNo.lp],
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: 0,
                currentScore: 0,
                photoProviderBuilder: (_) => _ControllableImageProvider(
                  completer: imageCompleter,
                  completeSynchronously: true,
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();
        await tester.pump();

        expect(find.text('Faza 1 • Zapoznanie z pytaniem'), findsOneWidget);
        expect(find.text('15 s / 15 s'), findsOneWidget);
        expect(find.byKey(const Key('exam_start_video_button')), findsNothing);

        // Po upływie 15 s zapoznania (zdjęcie bez filmu) od razu uruchamia się 15 s na decyzję.
        for (int s = 0; s < 15; s++) {
          await tester.pump(const Duration(seconds: 1));
        }

        expect(find.text('Faza 2 • Czas na odpowiedź'), findsOneWidget);
        expect(find.text('15 s / 15 s'), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        expect(find.text('14 s / 15 s'), findsOneWidget);
      },
    );

    testWidgets(
      'Specialized A/B/C question uses unified 50s clock and pauses strictly while network photo buffers',
      (tester) async {
        late QuestionModel abcPhotoQuestion;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          abcPhotoQuestion = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => !q.isYesNo && q.mediaType == MediaType.image);
        });

        final imageCompleter = _DeferredImageStreamCompleter();

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamQuestionScreen(
                index: List<int>.filled(21, abcPhotoQuestion.lp),
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 20,
                indexTestu: 0,
                currentScore: 0,
                photoProviderBuilder: (_) => _ControllableImageProvider(
                  completer: imageCompleter,
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        // Zdjęcie jeszcze się pobiera -> zegar 50 s nie ucieka!
        expect(find.text('Buforowanie zdjęcia...'), findsOneWidget);
        expect(find.text('Zegar zatrzymany'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('Zegar zatrzymany'), findsOneWidget);

        // Zdjęcie pobrane -> jednolity licznik 50 s zaczyna odliczanie.
        await tester.runAsync(() => imageCompleter.completeWith1x1Png());
        await tester.pump();
        await tester.pump();

        expect(find.text('Czas na odpowiedź (A/B/C)'), findsOneWidget);
        expect(find.text('50 s / 50 s'), findsOneWidget);

        await tester.pump(const Duration(seconds: 3));
        expect(find.text('47 s / 50 s'), findsOneWidget);
      },
    );

    testWidgets(
      'displays 3 exam status capsules, allows changing answer before Następne pytanie without back button in Official WORD mode',
      (tester) async {
        late QuestionModel basicNoMedia;
        late QuestionModel specializedNoMedia;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          final allB =
              QuestionRepository.instance.getAllQuestionsForLicense('B');
          basicNoMedia = allB
              .firstWhere((q) => q.isYesNo && q.mediaType == MediaType.none);
          specializedNoMedia = allB
              .firstWhere((q) => !q.isYesNo && q.mediaType == MediaType.none);
        });

        final examRows = <int>[
          ...List<int>.filled(20, basicNoMedia.lp),
          ...List<int>.filled(12, specializedNoMedia.lp),
        ];

        int? finalScore;
        List<Map<String, dynamic>>? recordedResults;

        final router = GoRouter(
          initialLocation: '/sim',
          routes: [
            GoRoute(
              path: '/sim',
              builder: (_, __) => ExamQuestionScreen(
                index: <int>[basicNoMedia.lp],
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: 0,
                currentScore: 0,
                examMode: ExamSimulationMode.officialWord,
              ),
            ),
            GoRoute(
              path: '/spec',
              builder: (_, __) => ExamQuestionScreen(
                index: examRows,
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 20,
                indexTestu: 0,
                currentScore: 0,
                examMode: ExamSimulationMode.officialWord,
              ),
            ),
            GoRoute(
              path: '/exam/results',
              builder: (_, state) {
                final extra = state.extra;
                if (extra != null) {
                  final dynamic args = extra;
                  finalScore = args.score as int;
                  recordedResults =
                      args.results as List<Map<String, dynamic>>;
                }
                return const Scaffold(body: Text('Wynik WORD'));
              },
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

        // 3 kapsuły statusu + brak przycisku cofania.
        expect(find.text('Tryb Państwowy'), findsOneWidget);
        expect(
          find.text('Część Podstawowa • Pytanie 1 / 1'),
          findsOneWidget,
        );
        expect(
          find.text('Wartość: ${basicNoMedia.points} pkt'),
          findsOneWidget,
        );
        expect(find.text('Czas: 15 s'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsNothing);
        expect(find.byIcon(Icons.arrow_back_ios), findsNothing);
        expect(find.textContaining('Poprzednie'), findsNothing);

        // Brak natychmiastowej informacji o punktach w Trybie Państwowym.
        expect(
          find.byKey(const Key('exam_confirm_answer_button')),
          findsNothing,
        );

        // Użytkownik może zmieniać odpowiedź przed kliknięciem „Następne pytanie →”.
        final String wrongOptionKey =
            basicNoMedia.correctAnswer == 'Tak'
                ? 'yes_no_option_1'
                : 'yes_no_option_2';
        final String rightOptionKey =
            basicNoMedia.correctAnswer == 'Tak'
                ? 'yes_no_option_2'
                : 'yes_no_option_1';

        await tester.ensureVisible(find.byKey(Key(wrongOptionKey)));
        await tester.tap(find.byKey(Key(wrongOptionKey)));
        await tester.pump();
        expect(
          find.byKey(const Key('exam_training_feedback_card')),
          findsNothing,
        );

        // Zmiana odpowiedzi na poprawną dopóki trwa czas:
        await tester.ensureVisible(find.byKey(Key(rightOptionKey)));
        await tester.tap(find.byKey(Key(rightOptionKey)));
        await tester.pump();
        expect(
          find.byKey(const Key('exam_training_feedback_card')),
          findsNothing,
        );

        await tester.ensureVisible(find.byKey(const Key('exam_next_button')));
        await tester.tap(find.byKey(const Key('exam_next_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wynik WORD'), findsOneWidget);
        expect(finalScore, basicNoMedia.points);
        expect(recordedResults?.single['isCorrect'], isTrue);
        final storedModel = recordedResults?.single['questionModel'];
        expect(storedModel, isA<QuestionModel>());
        expect((storedModel as QuestionModel).id, basicNoMedia.id);
        expect(recordedResults?.single['explanation'], basicNoMedia.explanationPl);

        // Weryfikacja kapsuł części specjalistycznej (Pytanie 21 / 32).
        router.go('/spec');
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        expect(
          find.text('Część Specjalistyczna • Pytanie 21 / 32'),
          findsOneWidget,
        );
        expect(
          find.text('Wartość: ${specializedNoMedia.points} pkt'),
          findsOneWidget,
        );
        expect(find.text('Czas: 50 s'), findsOneWidget);
      },
    );

    testWidgets(
      'Tryb Treningowy Egzaminu reveals earned points and explanation after confirmation while allowing pre-confirmation answer changes',
      (tester) async {
        late QuestionModel specializedNoMedia;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          specializedNoMedia = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => !q.isYesNo && q.mediaType == MediaType.none);
        });

        final int rightIdx = switch (specializedNoMedia.correctAnswer.trim()) {
          'A' => 1,
          'B' => 2,
          _ => 3,
        };
        final int wrongIdx = rightIdx == 1 ? 2 : 1;

        final router = GoRouter(
          initialLocation: '/training',
          routes: [
            GoRoute(
              path: '/training',
              builder: (_, __) => ExamQuestionScreen(
                index: <int>[specializedNoMedia.lp],
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: 0,
                currentScore: 10,
                examMode: ExamSimulationMode.training,
              ),
            ),
            GoRoute(
              path: '/exam/results',
              builder: (_, __) => const Scaffold(body: Text('Koniec treningu')),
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

        expect(find.text('Tryb Treningowy'), findsOneWidget);

        // Wybór błędnej opcji, potem zmiana na poprawną PRZED zatwierdzeniem.
        await tester.ensureVisible(find.byKey(ValueKey('abc_option_$wrongIdx')));
        await tester.tap(find.byKey(ValueKey('abc_option_$wrongIdx')));
        await tester.pump();

        await tester.ensureVisible(find.byKey(ValueKey('abc_option_$rightIdx')));
        await tester.tap(find.byKey(ValueKey('abc_option_$rightIdx')));
        await tester.pump();

        // Przed zatwierdzeniem karta wyniku jeszcze nie jest widoczna.
        expect(
          find.byKey(const Key('exam_training_feedback_card')),
          findsNothing,
        );

        await tester.ensureVisible(
          find.byKey(const Key('exam_confirm_answer_button')),
        );
        await tester.tap(find.byKey(const Key('exam_confirm_answer_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Natychmiastowy wynik punktowy + suma punktów + blokada dalszej zmiany opcji.
        expect(
          find.byKey(const Key('exam_training_feedback_card')),
          findsOneWidget,
        );
        expect(
          find.text(
            'Poprawna odpowiedź! Zdobyto +${specializedNoMedia.points} pkt',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Suma punktów w zestawie: ${10 + specializedNoMedia.points} / 74 pkt',
          ),
          findsOneWidget,
        );

        // Zegar po zatwierdzeniu stoi w miejscu.
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('Czas: 50 s'), findsOneWidget);

        // Próba kliknięcia innej odpowiedzi po zatwierdzeniu nie zmienia wyniku.
        await tester.ensureVisible(find.byKey(ValueKey('abc_option_$wrongIdx')));
        await tester.tap(find.byKey(ValueKey('abc_option_$wrongIdx')));
        await tester.pump();
        expect(
          find.text(
            'Poprawna odpowiedź! Zdobyto +${specializedNoMedia.points} pkt',
          ),
          findsOneWidget,
        );

        // Przejście przyciskiem „Następne pytanie →”.
        await tester.ensureVisible(find.byKey(const Key('exam_next_button')));
        await tester.tap(find.byKey(const Key('exam_next_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Koniec treningu'), findsOneWidget);
      },
    );
  });

  group('ExamQuestionScreen AppLifecycle observer', () {
    testWidgets(
      'Training mode pauses countdown while app is in background and resumes cleanly',
      (tester) async {
        addTearDown(() {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });

        late QuestionModel specializedNoMedia;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          specializedNoMedia = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => !q.isYesNo && q.mediaType == MediaType.none);
        });

        DateTime fakeNow = DateTime(2026, 11, 10, 12, 0, 0);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamQuestionScreen(
                index: <int>[specializedNoMedia.lp],
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: 0,
                currentScore: 0,
                examMode: ExamSimulationMode.training,
                nowProvider: () => fakeNow,
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Czas: 50 s'), findsOneWidget);

        fakeNow = fakeNow.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('Czas: 48 s'), findsOneWidget);

        // Przejście aplikacji w tło wstrzymuje zegar w trybie treningowym.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();

        fakeNow = fakeNow.add(const Duration(seconds: 12));
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('Czas: 48 s'), findsOneWidget);

        // Powrót do aplikacji wznawia odliczanie od zatrzymanej wartości.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(find.text('Czas: 48 s'), findsOneWidget);

        fakeNow = fakeNow.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('Czas: 46 s'), findsOneWidget);
      },
    );

    testWidgets(
      'Official WORD mode synchronizes countdown against elapsed background time',
      (tester) async {
        addTearDown(() {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });

        late QuestionModel specializedNoMedia;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          specializedNoMedia = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => !q.isYesNo && q.mediaType == MediaType.none);
        });

        DateTime fakeNow = DateTime(2026, 11, 10, 12, 0, 0);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamQuestionScreen(
                index: <int>[specializedNoMedia.lp],
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: -1,
                currentScore: 0,
                examMode: ExamSimulationMode.officialWord,
                nowProvider: () => fakeNow,
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Czas: 50 s'), findsOneWidget);

        fakeNow = fakeNow.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('Czas: 48 s'), findsOneWidget);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();

        fakeNow = fakeNow.add(const Duration(seconds: 6));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();

        expect(find.text('Czas: 42 s'), findsOneWidget);
      },
    );

    testWidgets(
      'Official WORD mode transitions reading -> answeringBasic with overflow after long background pause',
      (tester) async {
        addTearDown(() {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });

        late QuestionModel basicPhoto;
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          basicPhoto = QuestionRepository.instance
              .getAllQuestionsForLicense('B')
              .firstWhere((q) => q.isYesNo && q.mediaType == MediaType.image);
        });

        DateTime fakeNow = DateTime(2026, 11, 10, 12, 0, 0);
        final imageCompleter = _DeferredImageStreamCompleter();

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ExamQuestionScreen(
                index: <int>[basicPhoto.lp],
                kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                akutlanyIndexPyt: 0,
                indexTestu: -1,
                currentScore: 0,
                examMode: ExamSimulationMode.officialWord,
                nowProvider: () => fakeNow,
                photoProviderBuilder: (_) => _ControllableImageProvider(
                  completer: imageCompleter,
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        await tester.pump();
        await tester.runAsync(() => imageCompleter.completeWith1x1Png());
        await tester.pump();
        await tester.pump();

        expect(find.text('Faza 1 • Zapoznanie z pytaniem'), findsOneWidget);
        expect(find.text('15 s / 15 s'), findsOneWidget);

        fakeNow = fakeNow.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('13 s / 15 s'), findsOneWidget);

        // 17 s w tle przekracza pozostałe 13 s fazy czytania o 4 s -> 15 - 4 = 11 s decyzji.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();

        fakeNow = fakeNow.add(const Duration(seconds: 17));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();

        expect(find.text('Faza 2 • Czas na odpowiedź'), findsOneWidget);
        expect(find.text('11 s / 15 s'), findsOneWidget);
      },
    );
  });
}
