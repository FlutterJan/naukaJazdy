import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/accessibility/pjm_and_dyslexia_support.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class _FakeVideoController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  _FakeVideoController()
      : super(
          const VideoPlayerValue(
            duration: Duration(seconds: 8),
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

List<dynamic> _buildCsvRow({
  String lp = '1',
  String id = '100',
  String pjmQ = '',
  String pjmA = '',
  String pjmB = '',
  String pjmC = '',
  String correct = 'A',
}) {
  final row = List<String>.filled(28, '');
  row[0] = lp;
  row[1] = id;
  row[2] = 'Czy kierowca ma obowiązek ustąpić pierwszeństwa?';
  row[3] = 'Tak, zawsze';
  row[4] = 'Tylko pieszym';
  row[5] = 'Nie';
  row[6] = correct;
  row[7] = 'AK_D10_30_org.wmv';
  row[8] = 'B';
  row[9] = pjmQ;
  row[10] = pjmA;
  row[11] = pjmB;
  row[12] = pjmC;
  row[25] = '3';
  row[26] = 'Zachowanie wobec pieszych i rowerzystów';
  row[27] = 'Tak. Zgodnie z PoRD kierowca ma obowiązek ustąpić pierwszeństwa.';
  return row;
}

void main() {
  group('QuestionModel — parsowanie kolumn PJM 9..12 z CSV', () {
    test('odczytuje pjmQuestionMedia, A/B/C oraz hasPjmTranslation == true', () {
      final row = _buildCsvRow(
        id: '100',
        pjmQ: 'pjm100_q.wmv',
        pjmA: 'pjm100_a.wmv',
        pjmB: 'pjm100_b.wmv',
        pjmC: 'pjm100_c.wmv',
      );

      final model = QuestionModel.fromCsvRow(row);

      expect(model.pjmQuestionMedia, 'pjm100_q.wmv');
      expect(model.pjmAnswerAMedia, 'pjm100_a.wmv');
      expect(model.pjmAnswerBMedia, 'pjm100_b.wmv');
      expect(model.pjmAnswerCMedia, 'pjm100_c.wmv');
      expect(model.hasPjmTranslation, isTrue);

      final clips = PjmAndAccessibilitySupport.resolvePjmClips(model);
      expect(clips.length, 4);
      expect(clips[0].target, PjmClipTarget.question);
      expect(clips[1].target, PjmClipTarget.answerA);
      expect(clips[2].target, PjmClipTarget.answerB);
      expect(clips[3].target, PjmClipTarget.answerC);
    });

    test('zwraca hasPjmTranslation == false i puste media gdy kolumny 9..12 puste', () {
      final row = _buildCsvRow(id: '99');

      final model = QuestionModel.fromCsvRow(row);

      expect(model.pjmQuestionMedia, isNull);
      expect(model.pjmAnswerAMedia, isNull);
      expect(model.pjmAnswerBMedia, isNull);
      expect(model.pjmAnswerCMedia, isNull);
      expect(model.hasPjmTranslation, isFalse);
      expect(PjmAndAccessibilitySupport.resolvePjmClips(model), isEmpty);
    });
  });

  group('PjmAndAccessibilitySupport — styl dysleksji', () {
    test('zwiększa letterSpacing, wordSpacing i height gdy włączony', () {
      const base = TextStyle(fontSize: 18, height: 1.3);

      final disabled = PjmAndAccessibilitySupport.applyDyslexiaTextStyle(
        base,
        enabled: false,
      );
      final enabled = PjmAndAccessibilitySupport.applyDyslexiaTextStyle(
        base,
        enabled: true,
      );

      expect(disabled.letterSpacing, isNull);
      expect(disabled.height, 1.3);
      expect(
        enabled.letterSpacing,
        PjmAndAccessibilitySupport.dyslexiaLetterSpacing,
      );
      expect(
        enabled.wordSpacing,
        PjmAndAccessibilitySupport.dyslexiaWordSpacing,
      );
      expect(
        enabled.height,
        PjmAndAccessibilitySupport.dyslexiaLineHeight,
      );
    });
  });

  group('Przełączniki dostępności i widżety PJM / TTS', () {
    testWidgets(
      'AccessibilitySettingsCard przełącza PJM i Dysleksja+TTS oraz zapisuje w SharedPreferences',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return MaterialApp(
                  theme: AppTheme.lightTheme,
                  home: const Scaffold(
                    body: SingleChildScrollView(
                      child: AccessibilitySettingsCard(),
                    ),
                  ),
                );
              },
            ),
          ),
        );

        expect(container.read(appSettingsProvider).pjmModeEnabled, isFalse);
        expect(
          container.read(appSettingsProvider).dyslexiaTtsModeEnabled,
          isFalse,
        );

        await tester.tap(find.byKey(const Key('profile_pjm_mode_switch')));
        await tester.pumpAndSettle();
        expect(container.read(appSettingsProvider).pjmModeEnabled, isTrue);
        expect(prefs.getBool(AppSettingsKeys.pjmModeEnabled), isTrue);

        await tester.tap(
          find.byKey(const Key('profile_dyslexia_tts_mode_switch')),
        );
        await tester.pumpAndSettle();
        expect(
          container.read(appSettingsProvider).dyslexiaTtsModeEnabled,
          isTrue,
        );
        expect(prefs.getBool(AppSettingsKeys.dyslexiaTtsModeEnabled), isTrue);
      },
    );

    testWidgets(
      'AccessibilityModeQuickToggles na pasku WORD przełącza oba tryby dostępności',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return MaterialApp(
                  theme: AppTheme.lightTheme,
                  home: const Scaffold(
                    body: AccessibilityModeQuickToggles(compact: true),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('quick_toggle_pjm_mode')));
        await tester.pumpAndSettle();
        expect(container.read(appSettingsProvider).pjmModeEnabled, isTrue);

        await tester.tap(
          find.byKey(const Key('quick_toggle_dyslexia_tts_mode')),
        );
        await tester.pumpAndSettle();
        expect(
          container.read(appSettingsProvider).dyslexiaTtsModeEnabled,
          isTrue,
        );
      },
    );

    testWidgets(
      'PjmInterpreterVideoPanel i DyslexiaReadAloudButton renderują klipy PJM i wywołują TTS',
      (tester) async {
        final question = QuestionModel.fromCsvRow(
          _buildCsvRow(
            id: '205',
            pjmQ: 'pjm205_q.wmv',
            pjmA: 'pjm205_a.wmv',
            pjmB: 'pjm205_b.wmv',
          ),
        );

        bool ttsTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    PjmTranslationAvailabilityBadge(question: question),
                    const SizedBox(height: 8),
                    PjmInterpreterVideoPanel(
                      question: question,
                      videoControllerBuilder: (_) => _FakeVideoController(),
                      videoSurfaceBuilder: (_) =>
                          const SizedBox(key: Key('fake_pjm_video_surface')),
                    ),
                    const SizedBox(height: 8),
                    DyslexiaReadAloudButton(
                      isSpeaking: false,
                      onPressed: () => ttsTapped = true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(const Key('pjm_interpreter_video_panel')),
          findsOneWidget,
        );
        expect(find.text('pjm205_q.wmv'), findsOneWidget);

        await tester.tap(find.byKey(const Key('pjm_clip_chip_answerA')));
        await tester.pump();
        expect(find.text('pjm205_a.wmv'), findsOneWidget);

        final readAloudFinder =
            find.byKey(const Key('dyslexia_read_aloud_button'));
        await tester.ensureVisible(readAloudFinder);
        await tester.tap(readAloudFinder);
        await tester.pump();
        expect(ttsTapped, isTrue);
      },
    );
  });
}
