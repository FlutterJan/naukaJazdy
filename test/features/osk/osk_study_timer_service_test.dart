import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const OskLessonSlide testSlide25s = OskLessonSlide(
    id: 'm1_s1',
    titlePl: 'Zasady ogólne ruchu drogowego',
    bodyParagraphsPl: <String>['Treść wykładu testowego.'],
    keyRuleHighlightPl: 'Zasada szczególnej ostrożności.',
    wordTrapWarningPl: 'Pułapka WORD.',
    minimumReadSeconds: 25,
  );

  const OskLessonSlide testSlideLong120s = OskLessonSlide(
    id: 'm1_s2',
    titlePl: 'Rozbudowany wykład o pierwszeństwie',
    bodyParagraphsPl: <String>['Długi akapit merytoryczny.'],
    keyRuleHighlightPl: 'Pierwszeństwo na skrzyżowaniach.',
    wordTrapWarningPl: 'Uwaga na tabliczkę T-6a.',
    minimumReadSeconds: 120,
  );

  late OskCourseRepository repository;
  late DateTime fakeNow;
  late OskStudyTimerService timerService;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    repository = OskCourseRepository.detached();
    await repository.ensureInitialized(prefs: prefs);
    fakeNow = DateTime(2026, 5, 10, 12, 0, 0);
    timerService = OskStudyTimerService(
      repository: repository,
      clock: () => fakeNow,
    );
  });

  tearDown(() {
    timerService.dispose();
  });

  group('OskStudyTimerService — Slide Minimum Timer (Anti-Skip)', () {
    test('blocks advancing on uncompleted slide and shows remaining countdown',
        () async {
      await timerService.startSlide(moduleNumber: 1, slide: testSlide25s);

      expect(timerService.canAdvanceSlide, isFalse);
      expect(timerService.remainingSlideSeconds, 25);
      expect(
        timerService.nextButtonCountdownLabelPl,
        'Zapoznaj się z wykładem (pozostało 25 s)…',
      );

      timerService.tick(const Duration(seconds: 13));
      expect(timerService.canAdvanceSlide, isFalse);
      expect(timerService.remainingSlideSeconds, 12);
      expect(
        timerService.nextButtonCountdownLabelPl,
        'Zapoznaj się z wykładem (pozostało 12 s)…',
      );
    });

    test('unlocks slide and marks it completed after minimumReadSeconds',
        () async {
      await timerService.startSlide(moduleNumber: 1, slide: testSlide25s);

      timerService.tick(const Duration(seconds: 25));
      await pumpEventQueue();

      expect(timerService.canAdvanceSlide, isTrue);
      expect(timerService.remainingSlideSeconds, 0);
      expect(timerService.nextButtonCountdownLabelPl, 'Następny slajd');
      expect(repository.progress.completedSlideIds, contains('m1_s1'));
    });

    test('does not block already completed slide on revisit', () async {
      await repository.markSlideCompleted('m1_s1');

      await timerService.startSlide(moduleNumber: 1, slide: testSlide25s);

      expect(timerService.canAdvanceSlide, isTrue);
      expect(timerService.remainingSlideSeconds, 0);
      expect(timerService.state.isSlideInitiallyCompleted, isTrue);
      expect(timerService.nextButtonCountdownLabelPl, 'Następny slajd');
    });
  });

  group('OskStudyTimerService — Anti-Idle & Lifecycle Guard', () {
    test('pauses study after 90s without activity and stops counting time',
        () async {
      await timerService.startSlide(moduleNumber: 1, slide: testSlideLong120s);

      timerService.tick(const Duration(seconds: 89));
      expect(timerService.isPaused, isFalse);
      expect(timerService.activeSessionSeconds, 89);

      // Przekroczenie progu 90 s bez aktywności uruchamia pauzę.
      timerService.tick(const Duration(seconds: 10));
      expect(timerService.isPaused, isTrue);
      expect(timerService.state.pauseReason, OskStudyPauseReason.inactivity);
      expect(
        timerService.pauseBannerMessagePl,
        'Nauka wstrzymana z powodu braku aktywności – kliknij, aby kontynuować',
      );
      // Do naliczonego czasu trafia tylko 90 s (ostatnia sekunda przed pauzą).
      expect(timerService.activeSessionSeconds, 90);

      // Dalsze tykanie w stanie pauzy nie zwiększa czasu nauki ani slajdu.
      timerService.tick(const Duration(seconds: 30));
      expect(timerService.activeSessionSeconds, 90);
      expect(timerService.remainingSlideSeconds, 30);

      // Przypadkowy ruch myszą nie odblokowuje pauzy bezczynności bez kliknięcia.
      timerService.registerActivity(type: OskStudyActivityType.mouseMove);
      expect(timerService.isPaused, isTrue);

      // Kliknięcie banera wznawia naukę i pozwala naliczać kolejne sekundy.
      timerService.resumeStudy();
      expect(timerService.isPaused, isFalse);
      expect(timerService.pauseBannerMessagePl, isEmpty);

      timerService.tick(const Duration(seconds: 30));
      expect(timerService.activeSessionSeconds, 120);
      expect(timerService.canAdvanceSlide, isTrue);
    });

    test('resets idle timer on user interactions and active TTS playback',
        () async {
      await timerService.startSlide(moduleNumber: 1, slide: testSlideLong120s);

      timerService.tick(const Duration(seconds: 60));
      fakeNow = fakeNow.add(const Duration(seconds: 60));
      timerService.registerActivity(type: OskStudyActivityType.keyPress);

      // Kolejne 60 s (łącznie 120 s od startu, ale 60 s od aktywności) -> brak pauzy.
      timerService.tick(const Duration(seconds: 60));
      expect(timerService.isPaused, isFalse);
      expect(timerService.activeSessionSeconds, 120);

      // Włączony lektor podtrzymuje aktywność nawet przez >90 s bez kliknięć.
      timerService.setTtsPlaying(true);
      timerService.tick(const Duration(seconds: 95));
      expect(timerService.isPaused, isFalse);
      expect(timerService.activeSessionSeconds, 215);
    });

    test('pauses when app/browser tab goes to background and resumes cleanly',
        () async {
      await timerService.startSlide(moduleNumber: 2, slide: testSlide25s);
      timerService.tick(const Duration(seconds: 10));

      timerService.handleAppLifecycleState(AppLifecycleState.hidden);
      expect(timerService.isPaused, isTrue);
      expect(
        timerService.state.pauseReason,
        OskStudyPauseReason.appBackgrounded,
      );
      expect(
        timerService.pauseBannerMessagePl,
        'Nauka wstrzymana z powodu braku aktywności – kliknij, aby kontynuować',
      );

      // Czas w tle nie jest naliczany.
      timerService.tick(const Duration(seconds: 20));
      expect(timerService.activeSessionSeconds, 10);
      expect(timerService.remainingSlideSeconds, 15);

      timerService.handleAppLifecycleState(AppLifecycleState.resumed);
      timerService.resumeStudy();
      expect(timerService.isPaused, isFalse);

      timerService.tick(const Duration(seconds: 15));
      expect(timerService.activeSessionSeconds, 25);
      expect(timerService.canAdvanceSlide, isTrue);
    });

    test('flushes active study seconds to OskCourseRepository', () async {
      await timerService.startSlide(moduleNumber: 3, slide: testSlide25s);

      timerService.tick(const Duration(seconds: 12));
      await timerService.flushPendingStudySeconds();

      expect(repository.progress.activeStudySecondsPerModule[3], 12);
    });
  });
}
