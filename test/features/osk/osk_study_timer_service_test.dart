import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/firebase_osk_cloud_backend_adapter.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeStopwatch implements Stopwatch {
  Duration _elapsed = Duration.zero;
  bool _running = false;

  void advance(Duration delta) {
    if (_running) {
      _elapsed += delta;
    }
  }

  @override
  Duration get elapsed => _elapsed;

  @override
  int get elapsedMicroseconds => _elapsed.inMicroseconds;

  @override
  int get elapsedMilliseconds => _elapsed.inMilliseconds;

  @override
  int get elapsedTicks => _elapsed.inMicroseconds;

  @override
  int get frequency => 1000000;

  @override
  bool get isRunning => _running;

  @override
  void reset() {
    _elapsed = Duration.zero;
  }

  @override
  void start() {
    _running = true;
  }

  @override
  void stop() {
    _running = false;
  }
}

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

  group('OskStudyTimerService — Monotonic Stopwatch & Server Interval Sync',
      () {
    test(
      'rejects >120s DateTime.now() clock jumps without activity and tracks solely via Stopwatch',
      () async {
        final _FakeStopwatch fakeStopwatch = _FakeStopwatch();
        DateTime systemClock = DateTime(2026, 6, 1, 10, 0, 0);
        final OskStudyTimerService secureTimer = OskStudyTimerService(
          repository: repository,
          clock: () => systemClock,
          stopwatch: fakeStopwatch,
        );
        addTearDown(secureTimer.dispose);

        await secureTimer.startSlide(
          moduleNumber: 1,
          slide: testSlideLong120s,
          slideIndex: 0,
        );

        // 1. Zegar monotoniczny mierzy realne 15 s mimo skoku DateTime.now() o +15 min.
        fakeStopwatch.advance(const Duration(seconds: 15));
        systemClock = systemClock.add(const Duration(minutes: 15));
        secureTimer.tick();
        expect(secureTimer.activeSessionSeconds, 15);

        // 2. Zegar systemowy przestawiony wstecz o 1 h nie cofa czasu nauki.
        fakeStopwatch.advance(const Duration(seconds: 20));
        systemClock = systemClock.subtract(const Duration(hours: 1));
        secureTimer.tick();
        expect(secureTimer.activeSessionSeconds, 35);
        expect(secureTimer.rejectedClockJumpCount, 1);

        // 3. Skok DateTime.now() > 120 s bez aktywności i bez ruchu Stopwatch wstrzymuje naukę.
        systemClock = systemClock.add(const Duration(seconds: 180));
        secureTimer.tick(const Duration(seconds: 180));
        expect(secureTimer.isPaused, isTrue);
        expect(secureTimer.state.pauseReason, OskStudyPauseReason.inactivity);
        expect(secureTimer.activeSessionSeconds, 35);
        expect(secureTimer.rejectedClockJumpCount, 2);
      },
    );

    test(
      'buffers StudyTimeIntervalRecord and flushes every 60s and on slide change to OskCloudSyncService with FieldValue.serverTimestamp()',
      () async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCloudAuthService authService = OskCloudAuthService.detached();
        await authService.ensureInitialized(prefs: prefs);
        final OskAuthResult authResult = await authService.signInWithSchoolCode(
          schoolCode: 'OSK-EXPE-2026',
          studentName: 'Jan Testowy',
          pkkNumber: '0261104892103456712',
        );
        expect(authResult.success, isTrue);

        final List<Map<String, dynamic>> writtenDocs =
            <Map<String, dynamic>>[];
        final List<String> writtenPaths = <String>[];
        final FirebaseOskCloudBackendAdapter adapter =
            FirebaseOskCloudBackendAdapter(
          prefs: prefs,
          writeDocumentOverride: (
            String documentPath,
            Map<String, dynamic> payload,
          ) async {
            writtenPaths.add(documentPath);
            writtenDocs.add(payload);
          },
        );
        final OskCloudSyncService cloudSync = OskCloudSyncService.detached(
          authService: authService,
          courseRepository: repository,
          adapter: adapter,
        );

        final _FakeStopwatch fakeStopwatch = _FakeStopwatch();
        DateTime clock = DateTime(2026, 6, 1, 12, 0, 0);
        final OskStudyTimerService intervalTimer = OskStudyTimerService(
          repository: repository,
          cloudSyncService: cloudSync,
          clock: () => clock,
          stopwatch: fakeStopwatch,
        );
        addTearDown(intervalTimer.dispose);

        await intervalTimer.startSlide(
          moduleNumber: 2,
          slide: testSlideLong120s,
          slideIndex: 1,
        );

        // Po 30 s interwał pozostaje w buforze lokalnym (jeszcze nie wysłany).
        fakeStopwatch.advance(const Duration(seconds: 30));
        clock = clock.add(const Duration(seconds: 30));
        intervalTimer.tick();
        expect(intervalTimer.pendingIntervalActiveSeconds, 30);
        expect(cloudSync.recordedStudyIntervals, isEmpty);

        // Po kolejnych 30 s (łącznie 60 s) następuje automatyczna wysyłka do chmury.
        fakeStopwatch.advance(const Duration(seconds: 30));
        clock = clock.add(const Duration(seconds: 30));
        intervalTimer.tick();
        await pumpEventQueue();

        expect(cloudSync.recordedStudyIntervals.length, 1);
        final StudyTimeIntervalRecord first =
            cloudSync.recordedStudyIntervals.first;
        expect(first.moduleId, 2);
        expect(first.slideIndex, 1);
        expect(first.activeSeconds, 60);
        expect(first.monotonicElapsedMs, 60000);

        expect(writtenPaths.length, 1);
        expect(writtenPaths.first, startsWith('schools/OSK-EXPE-2026/study_logs/'));
        expect(writtenDocs.first['moduleId'], 2);
        expect(writtenDocs.first['activeSeconds'], 60);
        expect(writtenDocs.first['recordedAt'], isA<FieldValue>());

        // Kolejne 25 s na tym slajdzie + zmiana slajdu wypychają bufor natychmiast.
        fakeStopwatch.advance(const Duration(seconds: 25));
        clock = clock.add(const Duration(seconds: 25));
        intervalTimer.tick();
        await intervalTimer.startSlide(
          moduleNumber: 2,
          slide: testSlide25s,
          slideIndex: 2,
        );
        await pumpEventQueue();

        expect(cloudSync.recordedStudyIntervals.length, 2);
        expect(cloudSync.recordedStudyIntervals.last.activeSeconds, 25);
        expect(cloudSync.recordedStudyIntervals.last.slideIndex, 1);
        expect(writtenDocs.length, 2);
        expect(writtenDocs.last['recordedAt'], isA<FieldValue>());
      },
    );
  });
}
