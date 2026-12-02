import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTtsBackend implements QuestionTtsBackend {
  String? lastSpokenText;
  bool stopped = false;

  @override
  Future<bool> speak(
    String text, {
    required String localeTag,
    VoidCallback? onCompleted,
    VoidCallback? onCancelled,
    VoidCallback? onError,
  }) async {
    lastSpokenText = text;
    return true;
  }

  @override
  Future<void> stop() async {
    stopped = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OskCourseRepository repository;
  late OskStudyTimerService timerService;
  late QuestionTtsService ttsService;
  late _FakeTtsBackend ttsBackend;

  const OskModule testModule = OskModule(
    moduleNumber: 4,
    id: 'osk_module_04',
    titlePl: 'Skrzyżowania i pierwszeństwo',
    subtitlePl: 'Reguła prawej ręki, pierwszeństwo łamane i rondo',
    legalHoursCount: 2,
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m04_s01',
        titlePl: 'Droga z pierwszeństwem i ustąpienie',
        bodyParagraphsPl: <String>[
          'Znak D-1 oznacza początek drogi z pierwszeństwem przejazdu.',
          'Znak A-7 zobowiązuje do ustąpienia pierwszeństwa pojazdom na drodze poprzecznej.',
        ],
        keyRuleHighlightPl:
            'Na drodze z pierwszeństwem masz pierwszeństwo przed pojazdami z dróg podporządkowanych.',
        relatedSignCodes: <String>['D-1', 'A-7'],
        wordTrapWarningPl:
            'Znak A-7 wymaga ustąpienia pierwszeństwa nawet wtedy, gdy nie ma linii zatrzymania.',
        minimumReadSeconds: 10,
      ),
      OskLessonSlide(
        id: 'osk_m04_s02',
        titlePl: 'Skrzyżowanie o ruchu okrężnym',
        bodyParagraphsPl: <String>[
          'Przed wjazdem na rondo ze znakiem A-7 ustępujesz pojazdom znajdującym się na rondzie.',
        ],
        keyRuleHighlightPl:
            'Zjeżdżając z ronda zawsze włącz prawy kierunkowskaz.',
        relatedSignCodes: <String>['C-12'],
        wordTrapWarningPl:
            'Nie włączaj lewego kierunkowskazu przy wjeździe na standardowe rondo.',
        minimumReadSeconds: 5,
      ),
    ],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    repository = OskCourseRepository.detached();
    await repository.ensureInitialized(prefs: prefs);
    timerService = OskStudyTimerService(repository: repository);
    ttsBackend = _FakeTtsBackend();
    ttsService = QuestionTtsService.withBackend(ttsBackend);
  });

  tearDown(() {
    timerService.dispose();
  });

  Widget buildHarness({
    Size size = const Size(1280, 720),
    VoidCallback? onStartModuleQuiz,
  }) {
    return ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(size: size),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: OskLecturePlayerScreen(
            module: testModule,
            repository: repository,
            timerService: timerService,
            ttsService: ttsService,
            autoStartTimer: false,
            onStartModuleQuiz: onStartModuleQuiz,
          ),
        ),
      ),
    );
  }

  testWidgets(
    'wyświetla treść slajdu, oficjalne znaki SVG i blokuje przejście przed upływem czasu',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      expect(
        find.text('Moduł 04 z 22: Skrzyżowania i pierwszeństwo'),
        findsOneWidget,
      );
      expect(find.text('Slajd 1 z 2'), findsOneWidget);
      expect(
        find.text('Droga z pierwszeństwem i ustąpienie'),
        findsOneWidget,
      );
      expect(find.text('💡 Złota Zasada na Egzamin'), findsOneWidget);
      expect(find.text('⚠️ Pułapka WORD'), findsOneWidget);
      expect(find.text('Znaki z tego wykładu'), findsOneWidget);
      expect(find.byType(RoadSignBadge), findsNWidgets(2));
      expect(find.byKey(const Key('osk_lecture_sign_badge_D-1')), findsOneWidget);
      expect(find.byKey(const Key('osk_lecture_sign_badge_A-7')), findsOneWidget);

      // Przycisk dalej powinien być zablokowany przed upływem 10 s
      final FilledButton nextBtnBefore = tester.widget<FilledButton>(
        find.byKey(const Key('osk_lecture_next_slide_button')),
      );
      expect(nextBtnBefore.onPressed, isNull);
      expect(
        find.text('Zapoznaj się z wykładem (pozostało 10 s)…'),
        findsOneWidget,
      );

      // Symulujemy upływ 10 sekund nauki
      timerService.tick(const Duration(seconds: 10));
      await tester.pumpAndSettle();

      final FilledButton nextBtnAfter = tester.widget<FilledButton>(
        find.byKey(const Key('osk_lecture_next_slide_button')),
      );
      expect(nextBtnAfter.onPressed, isNotNull);
      expect(find.text('Następny slajd ➔'), findsOneWidget);
    },
  );

  testWidgets(
    'przechodzi przez slajdy, obsługuje klawiaturę ArrowRight/ArrowLeft i uruchamia test modułu',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      bool quizStarted = false;
      await tester.pumpWidget(
        buildHarness(onStartModuleQuiz: () => quizStarted = true),
      );
      await tester.pumpAndSettle();

      // Odblokuj slajd 1 i przejdź do slajdu 2 za pomocą przycisku
      timerService.tick(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('osk_lecture_next_slide_button')));
      await tester.pumpAndSettle();

      expect(find.text('Slajd 2 z 2'), findsOneWidget);
      expect(
        find.text('Skrzyżowanie o ruchu okrężnym'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('osk_lecture_sign_badge_C-12')), findsOneWidget);

      // Cofnij klawiszem ArrowLeft do slajdu 1
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Slajd 1 z 2'), findsOneWidget);

      // Wróć klawiszem ArrowRight na slajd 2 (slajd 1 jest już zaliczony)
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('Slajd 2 z 2'), findsOneWidget);

      // Odblokuj ostatni slajd i kliknij Rozpocznij Test Zaliczeniowy Modułu
      timerService.tick(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(
        find.text('Rozpocznij Test Zaliczeniowy Modułu ➔'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('osk_lecture_next_slide_button')));
      await tester.pumpAndSettle();

      expect(quizStarted, isTrue);
    },
  );

  testWidgets(
    'otwiera arkusz AI Instruktora oraz listę slajdów na telefonie bez błędów układu',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness(size: const Size(390, 844)));
      await tester.pumpAndSettle();

      // Lista slajdów
      await tester.tap(find.byKey(const Key('osk_lecture_slides_list_button')));
      await tester.pumpAndSettle();
      expect(find.text('Slajdy modułu 04'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // AI Instruktor
      await tester.tap(
        find.byKey(const Key('osk_lecture_ai_instructor_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AiInstructorSheet), findsOneWidget);
    },
  );

  testWidgets(
    'układ mobilny (390x844) utrzymuje 3 przyciski dolne i 3 chipy nagłówka w pojedynczych zwartych wierszach',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness(size: const Size(390, 844)));
      await tester.pumpAndSettle();

      final Finder prevFinder =
          find.byKey(const Key('osk_lecture_prev_slide_button'));
      final Finder aiFinder =
          find.byKey(const Key('osk_lecture_ai_instructor_button'));
      final Finder nextFinder =
          find.byKey(const Key('osk_lecture_next_slide_button'));

      expect(prevFinder, findsOneWidget);
      expect(aiFinder, findsOneWidget);
      expect(nextFinder, findsOneWidget);

      final Rect prevRect = tester.getRect(prevFinder);
      final Rect aiRect = tester.getRect(aiFinder);
      final Rect nextRect = tester.getRect(nextFinder);

      expect((prevRect.center.dy - aiRect.center.dy).abs(), lessThanOrEqualTo(4.0));
      expect((aiRect.center.dy - nextRect.center.dy).abs(), lessThanOrEqualTo(4.0));
      expect(prevRect.height, lessThanOrEqualTo(52.0));
      expect(aiRect.height, lessThanOrEqualTo(52.0));
      expect(nextRect.height, lessThanOrEqualTo(52.0));

      final Finder statusFinder =
          find.byKey(const Key('osk_lecture_slide_status_badge'));
      final Finder cheatFinder =
          find.byKey(const Key('osk_lecture_cheatsheet_chip'));
      final Finder bilingualFinder =
          find.byKey(const Key('osk_lecture_bilingual_toggle'));

      expect(statusFinder, findsOneWidget);
      expect(cheatFinder, findsOneWidget);
      expect(bilingualFinder, findsOneWidget);

      final Rect statusRect = tester.getRect(statusFinder);
      final Rect cheatRect = tester.getRect(cheatFinder);
      final Rect bilingualRect = tester.getRect(bilingualFinder);

      expect((statusRect.center.dy - cheatRect.center.dy).abs(), lessThanOrEqualTo(4.0));
      expect((cheatRect.center.dy - bilingualRect.center.dy).abs(), lessThanOrEqualTo(4.0));
    },
  );
}
