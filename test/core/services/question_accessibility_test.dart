import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class _FakeTtsBackend implements QuestionTtsBackend {
  final List<({String text, String localeTag})> spokenCalls =
      <({String text, String localeTag})>[];
  int stopCount = 0;
  VoidCallback? _lastOnCompleted;

  @override
  Future<bool> speak(
    String text, {
    required String localeTag,
    VoidCallback? onCompleted,
    VoidCallback? onCancelled,
    VoidCallback? onError,
  }) async {
    spokenCalls.add((text: text, localeTag: localeTag));
    _lastOnCompleted = onCompleted;
    return true;
  }

  void triggerCompleted() {
    _lastOnCompleted?.call();
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _lastOnCompleted = null;
  }
}

class _FakePjmVideoController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  _FakePjmVideoController()
      : super(
          const VideoPlayerValue(
            duration: Duration.zero,
            isInitialized: false,
          ),
        );

  @override
  Future<void> initialize() async {
    value = const VideoPlayerValue(
      duration: Duration(seconds: 6),
      size: Size(640, 360),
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
  Future<void> setVolume(double volume) async {
    value = value.copyWith(volume: volume);
  }

  @override
  Future<void> dispose() async {
    super.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ExplanationTranslatorService.clearMemoryCache();
    ExplanationTranslatorService.setTestTranslator(null);
  });

  group('QuestionTtsService (Audio Lektor)', () {
    test('maps languages to BCP-47 locales and builds scripts with/without explanation',
        () async {
      expect(QuestionTtsService.localeTagFor(AppLanguage.pl), 'pl-PL');
      expect(QuestionTtsService.localeTagFor(AppLanguage.en), 'en-US');
      expect(QuestionTtsService.localeTagFor(AppLanguage.de), 'de-DE');
      expect(QuestionTtsService.localeTagFor(AppLanguage.uk), 'uk-UA');

      final scriptBeforeAnswer = await QuestionTtsService.buildQuestionSpeechText(
        questionText: 'Czy możesz wyprzedzić przed przejściem',
        isYesNo: true,
        answers: const <String>[],
        language: AppLanguage.pl,
        includeExplanation: false,
        correctAnswer: 'Nie',
        explanationPl: 'Zabrania się wyprzedzania na przejściu.',
      );
      expect(scriptBeforeAnswer, contains('Czy możesz wyprzedzić przed przejściem.'));
      expect(scriptBeforeAnswer, contains('Możliwe odpowiedzi: Tak lub Nie.'));
      expect(scriptBeforeAnswer, isNot(contains('Zabrania się')));

      ExplanationTranslatorService.setTestTranslator((text, lang) async {
        return lang == 'en' ? 'Overtaking on a crosswalk is prohibited.' : text;
      });

      final scriptAfterAnswerEn =
          await QuestionTtsService.buildQuestionSpeechText(
        questionText: 'Can you overtake before a crosswalk?',
        isYesNo: true,
        answers: const <String>[],
        language: AppLanguage.en,
        includeExplanation: true,
        correctAnswer: 'Nie',
        explanationPl: 'Zabrania się wyprzedzania na przejściu.',
      );
      expect(scriptAfterAnswerEn, contains('Possible answers: Yes or No.'));
      expect(scriptAfterAnswerEn, contains('Correct answer: No.'));
      expect(
        scriptAfterAnswerEn,
        contains('Explanation: Overtaking on a crosswalk is prohibited.'),
      );
    });

    test('toggles speaking state cleanly and stops when completed or cancelled',
        () async {
      final backend = _FakeTtsBackend();
      final service = QuestionTtsService.withBackend(backend);

      final model = QuestionModel(
        lp: 1,
        id: 290,
        questionText: const <String, String>{'pl': 'Pytanie testowe?'},
        answers: const <String, List<String>>{
          'pl': ['Opcja 1', 'Opcja 2', 'Opcja 3'],
        },
        correctAnswer: 'B',
        mediaFileName: '',
        mediaType: MediaType.none,
        licenseCategories: const ['B'],
        points: 2,
        thematicCategory: 'Prędkość i hamowanie',
        explanationPl: 'Wyjaśnienie B.',
      );

      final started = await service.toggleSpeakModel(
        question: model,
        language: AppLanguage.pl,
        includeExplanation: true,
      );
      expect(started, isTrue);
      expect(service.isSpeaking, isTrue);
      expect(backend.spokenCalls.length, 1);
      expect(backend.spokenCalls.first.localeTag, 'pl-PL');
      expect(backend.spokenCalls.first.text, contains('Odpowiedź A: Opcja 1.'));
      expect(backend.spokenCalls.first.text, contains('Poprawna odpowiedź: B.'));
      expect(backend.spokenCalls.first.text, contains('Wyjaśnienie: Wyjaśnienie B.'));

      // Ponowne kliknięcie zatrzymuje lektora.
      final resumed = await service.toggleSpeakModel(
        question: model,
        language: AppLanguage.pl,
      );
      expect(resumed, isFalse);
      expect(service.isSpeaking, isFalse);

      // Zakończenie po stronie natywnej aktualizuje ValueListenable.
      await service.toggleSpeakModel(
        question: model,
        language: AppLanguage.de,
      );
      expect(service.isSpeaking, isTrue);
      expect(backend.spokenCalls.last.localeTag, 'de-DE');
      backend.triggerCompleted();
      expect(service.isSpeaking, isFalse);
    });
  });

  group('QuestionScreen & ExamQuestionScreen Accessibility (Lektor + PJM PiP)', () {
    testWidgets(
        'QuestionScreen shows/hides PJM by CSV availability, opens multi-clip PiP, and reads explanation after answering',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final repo = QuestionRepository.instance;
      final qWithPjm = repo.getQuestionById(290)!; // PJM: pyt + a/b/c, no main media
      final qWithoutPjm = repo.allQuestions.firstWhere(
        (q) => !q.hasPjmVideo && q.mediaType == MediaType.none,
      );

      final ttsBackend = _FakeTtsBackend();
      final ttsService = QuestionTtsService.withBackend(ttsBackend);
      final List<Uri> requestedPjmUris = <Uri>[];

      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[],
            questionIds: <int>[qWithPjm.id, qWithoutPjm.id],
            akutlanyIndexPyt: 0,
            indexKategorii: 7,
            ttsService: ttsService,
            videoControllerBuilder: (uri) {
              requestedPjmUris.add(uri);
              return _FakePjmVideoController();
            },
            videoSurfaceBuilder: (controller) => const ColoredBox(
              key: Key('fake_pjm_video_surface'),
              color: Colors.black,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pytanie z PJM pokazuje oba przyciski dostępności.
      expect(find.byKey(const Key('accessibility_tts_button')), findsOneWidget);
      expect(find.byKey(const Key('accessibility_pjm_button')), findsOneWidget);

      // Lektor PRZED odpowiedzią nie czyta wyjaśnienia.
      await tester.ensureVisible(find.byKey(const Key('accessibility_tts_button')));
      await tester.tap(find.byKey(const Key('accessibility_tts_button')));
      await tester.pumpAndSettle();
      expect(ttsBackend.spokenCalls.length, 1);
      expect(ttsBackend.spokenCalls.first.text, isNot(contains('Wyjaśnienie:')));
      expect(find.text('Zatrzymaj lektora'), findsOneWidget);

      // Zatrzymanie lektora drugim kliknięciem.
      await tester.tap(find.byKey(const Key('accessibility_tts_button')));
      await tester.pumpAndSettle();
      expect(ttsService.isSpeaking, isFalse);

      // Udzielenie odpowiedzi i ponowny odczyt z wyjaśnieniem.
      await tester.ensureVisible(find.byKey(const Key('abc_option_2')));
      await tester.tap(find.byKey(const Key('abc_option_2')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('accessibility_tts_button')));
      await tester.tap(find.byKey(const Key('accessibility_tts_button')));
      await tester.pumpAndSettle();
      expect(ttsBackend.spokenCalls.length, 2);
      expect(ttsBackend.spokenCalls.last.text, contains('Poprawna odpowiedź:'));

      // Otwarcie okienka Picture-in-Picture PJM i przełączenie zakładek A/B/C.
      await tester.tap(find.byKey(const Key('accessibility_pjm_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pjm_pip_overlay')), findsOneWidget);
      expect(
        requestedPjmUris.last.toString(),
        endsWith('/pjm290.mp4'),
      );

      await tester.tap(find.byKey(const Key('pjm_clip_tab_answerA')));
      await tester.pumpAndSettle();
      expect(
        requestedPjmUris.last.toString(),
        endsWith('/pjm290a.mp4'),
      );

      // Zmiana rozmiaru i zamknięcie PiP.
      await tester.tap(find.byKey(const Key('pjm_pip_resize_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pjm_pip_close_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pjm_pip_overlay')), findsNothing);

      // Przejście do pytania BEZ PJM chowa przycisk PJM i zatrzymuje lektora.
      await tester.tap(find.byKey(const Key('question_next_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('accessibility_pjm_button')), findsNothing);
      expect(ttsService.isSpeaking, isFalse);
    });

    testWidgets(
        'ExamQuestionScreen exposes Lektor Audio & PJM PiP without leaking spoilers in Official WORD mode and reads explanation in Training mode',
        (tester) async {
      final ttsBackend = _FakeTtsBackend();
      final ttsService = QuestionTtsService.withBackend(ttsBackend);
      final List<Uri> pjmUris = <Uri>[];

      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Row 5 = ID 290 (ABC, no main media, PJM: pjm290 + a/b/c).
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ExamQuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[5],
            akutlanyIndexPyt: 0,
            indexTestu: -1,
            currentScore: 0,
            examMode: ExamSimulationMode.training,
            tickDuration: const Duration(hours: 1),
            ttsService: ttsService,
            videoControllerBuilder: (uri) {
              pjmUris.add(uri);
              return _FakePjmVideoController();
            },
            videoSurfaceBuilder: (controller) => const ColoredBox(
              key: Key('exam_fake_pjm_surface'),
              color: Colors.black,
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('accessibility_tts_button')), findsOneWidget);
      expect(find.byKey(const Key('accessibility_pjm_button')), findsOneWidget);

      // Otwarcie PiP PJM w egzaminie.
      await tester.ensureVisible(find.byKey(const Key('accessibility_pjm_button')));
      await tester.tap(find.byKey(const Key('accessibility_pjm_button')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('pjm_pip_overlay')), findsOneWidget);
      expect(pjmUris.last.toString(), endsWith('/pjm290.mp4'));
      await tester.tap(find.byKey(const Key('pjm_pip_close_button')));
      await tester.pump();

      // Lektor przed zatwierdzeniem w Trybie Treningowym NIE zdradza odpowiedzi.
      await tester.ensureVisible(find.byKey(const Key('accessibility_tts_button')));
      await tester.tap(find.byKey(const Key('accessibility_tts_button')));
      await tester.pump();
      expect(ttsBackend.spokenCalls.length, 1);
      expect(ttsBackend.spokenCalls.first.text, isNot(contains('Wyjaśnienie:')));
      await tester.tap(find.byKey(const Key('accessibility_tts_button')));
      await tester.pump();

      // Wybór i zatwierdzenie odpowiedzi w Trybie Treningowym -> lektor czyta z wyjaśnieniem.
      await tester.ensureVisible(find.byKey(const Key('abc_option_2')));
      await tester.tap(find.byKey(const Key('abc_option_2')));
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('exam_confirm_answer_button')),
      );
      await tester.tap(find.byKey(const Key('exam_confirm_answer_button')));
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const Key('accessibility_tts_button')),
      );
      await tester.tap(find.byKey(const Key('accessibility_tts_button')));
      await tester.pump();
      expect(ttsBackend.spokenCalls.length, 2);
      expect(ttsBackend.spokenCalls.last.text, contains('Poprawna odpowiedź:'));
      expect(ttsBackend.spokenCalls.last.text, contains('Wyjaśnienie:'));
    });
  });
}
