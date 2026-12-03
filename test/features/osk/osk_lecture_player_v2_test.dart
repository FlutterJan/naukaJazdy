import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';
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

  const OskModule testModuleV2 = OskModule(
    moduleNumber: 6,
    id: 'osk_module_06',
    titlePl: 'Zatrzymanie, postój i zakazy B-35/B-36',
    subtitlePl: 'Zakazy postoju vs zakazy zatrzymywania się w praktyce WORD',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m06_v2_s01',
        titlePl: 'Zakaz postoju (B-35) vs Zakaz zatrzymywania (B-36)',
        legalBasisPl: 'Art. 46–49 PoRD',
        visualDiagramId: 'parking_distances_49',
        relatedSignCodes: <String>['B-35', 'B-36'],
        bodyParagraphsPl: <String>[
          'Znak B-35 zabrania postoju pojazdu trwającego ponad 1 minutę, ale dopuszcza krótkie zatrzymanie.',
          'Znak B-36 zakazuje nawet sekundowego zatrzymania wynikającego z woli kierującego.',
        ],
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'B-35: zatrzymanie do 1 minuty dozwolone',
            rightLabelPl: 'B-36: zakaz zatrzymania nawet na 1 sekundę',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Postój > 15 m od przystanku',
            rightLabelPl: 'Zatrzymanie < 10 m od przejścia dla pieszych',
            leftGood: true,
            rightGood: false,
          ),
        ],
        keyRuleHighlightPl:
            'Jedna ukośna kreska (B-35) = zakaz postoju powyżej 1 minuty; dwie skrzyżowane (B-36) = zakaz zatrzymywania.',
        mnemonicTipPl:
            'B-35 ma 1 kreskę (zatrzymasz się na chwilę). B-36 ma X (przekreślone absolutnie wszystko!).',
        practicalExamplePl:
            'Na trasie WORD egzaminator prosi o wysadzenie pasażera — za znakiem B-35 możesz to zrobić do 1 minuty, za B-36 nigdy.',
        wordTrapWarningPl:
            'Oba znaki obowiązują po tej stronie drogi, po której są ustawione, i dotyczą także chodnika oraz pobocza!',
        minimumReadSeconds: 5,
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy za znakiem B-36 wolno zatrzymać samochód na 20 sekund, aby wysadzić pasażera?',
          optionsPl: <String>[
            'Tak, do 1 minuty zawsze wolno',
            'Nie, znak B-36 zakazuje nawet chwilowego zatrzymania',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak B-36 to zakaz zatrzymywania się — nie wolno unieruchomić pojazdu nawet na kilka sekund.',
        ),
      ),
      OskLessonSlide(
        id: 'osk_m06_v2_s02',
        titlePl: 'Odległości zakazów z art. 49 PoRD',
        legalBasisPl: 'Art. 49 ust. 1 PoRD',
        bodyParagraphsPl: <String>[
          'Nie wolno zatrzymywać się w odległości mniejszej niż 10 m od przejścia dla pieszych i skrzyżowania.',
        ],
        keyRuleHighlightPl:
            '10 m od przejścia/skrzyżowania/przejazdu, 15 m od przystanku, 1,5 m dla pieszych na chodniku.',
        relatedSignCodes: <String>['D-6'],
        wordTrapWarningPl:
            'Na drodze dwukierunkowej zakaz 10 m przed i za przejściem obowiązuje w obu kierunkach.',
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
    OskModule module = testModuleV2,
    bool disableAnimations = false,
  }) {
    return ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: disableAnimations,
        ),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: OskLecturePlayerScreen(
            module: module,
            repository: repository,
            timerService: timerService,
            ttsService: ttsService,
            autoStartTimer: false,
          ),
        ),
      ),
    );
  }

  testWidgets(
    'renderuje wszystkie bloki Lekcji 2.0 na desktopie 16:9 oraz poprawną kolejność na mobile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_lecture_legal_basis_pill')), findsOneWidget);
      expect(find.text('⚖️ Art. 46–49 PoRD'), findsOneWidget);
      expect(find.byKey(const Key('osk_lecture_visual_diagram')), findsOneWidget);
      expect(find.byType(OskSlideVisualDiagram), findsOneWidget);
      expect(find.byType(RoadSignBadge), findsNWidgets(2));
      expect(find.byKey(const Key('osk_lecture_comparison_table')), findsOneWidget);
      expect(find.text('✓'), findsNWidgets(2));
      expect(find.text('✕'), findsNWidgets(2));
      expect(find.byKey(const Key('osk_lecture_key_rule_card')), findsOneWidget);
      expect(find.byKey(const Key('osk_lecture_mnemonic_card')), findsOneWidget);
      expect(find.text('🧠 Jak zapamiętać w 5 sekund'), findsOneWidget);
      expect(find.byKey(const Key('osk_lecture_practical_example_card')), findsOneWidget);
      expect(find.text('🚗 W praktyce na trasie WORD'), findsOneWidget);
      expect(find.byKey(const Key('osk_lecture_word_trap_card')), findsOneWidget);
      expect(find.byKey(const Key('osk_lecture_inline_check_card')), findsOneWidget);

      // Sprawdź layout mobilny bez błędów przepełnienia
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(buildHarness(size: const Size(390, 844)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('osk_lecture_visual_diagram')), findsOneWidget);
      expect(find.byKey(const Key('osk_lecture_signs_section')), findsOneWidget);

      final double diagramY =
          tester.getTopLeft(find.byKey(const Key('osk_lecture_visual_diagram'))).dy;
      final double signsY =
          tester.getTopLeft(find.byKey(const Key('osk_lecture_signs_section'))).dy;
      final double tableY =
          tester.getTopLeft(find.byKey(const Key('osk_lecture_comparison_table'))).dy;
      final double inlineY =
          tester.getTopLeft(find.byKey(const Key('osk_lecture_inline_check_card'))).dy;
      expect(diagramY < signsY, isTrue);
      expect(signsY < tableY, isTrue);
      expect(tableY < inlineY, isTrue);
    },
  );

  testWidgets(
    'obsługuje interaktywne mikro-pytanie kontrolne, feedback oraz zachętę przed przejściem dalej',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      // Odblokuj timer slajdu 1
      timerService.tick(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Pierwsze kliknięcie "Następny slajd" bez odpowiedzi zachęca do mikro-pytania
      await tester.tap(find.byKey(const Key('osk_lecture_next_slide_button')));
      await tester.pumpAndSettle();
      expect(find.text('Slajd 1 z 2'), findsOneWidget);
      expect(
        find.text('👇 Udziel odpowiedzi poniżej przed przejściem do kolejnego slajdu.'),
        findsOneWidget,
      );

      // Kliknięcie błędnej odpowiedzi (indeks 0) pokazuje czerwony feedback + wyjaśnienie
      await tester.ensureVisible(find.byKey(const Key('osk_lecture_inline_option_0')));
      await tester.tap(find.byKey(const Key('osk_lecture_inline_option_0')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_lecture_inline_explanation')), findsOneWidget);
      expect(find.text('✕ Błędna odpowiedź — zapamiętaj:'), findsOneWidget);

      // Kliknięcie poprawnej odpowiedzi (indeks 1) pokazuje zielony feedback
      await tester.ensureVisible(find.byKey(const Key('osk_lecture_inline_option_1')));
      await tester.tap(find.byKey(const Key('osk_lecture_inline_option_1')));
      await tester.pumpAndSettle();
      expect(find.text('✓ Świetnie! Poprawna odpowiedź.'), findsOneWidget);

      // Teraz przycisk "Następny slajd" przechodzi do slajdu 2
      await tester.tap(find.byKey(const Key('osk_lecture_next_slide_button')));
      await tester.pumpAndSettle();
      expect(find.text('Slajd 2 z 2'), findsOneWidget);
    },
  );

  testWidgets(
    'nie blokuje przejścia na wcześniej zaliczonym slajdzie i czyta nowe pola przez TTS + tryb dwujęzyczny',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await repository.markSlideCompleted('osk_m06_v2_s01');

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      // TTS czyta podstawę prawną, mnemotechnikę i przykład z trasy WORD
      await tester.tap(find.byKey(const Key('osk_lecture_tts_button')));
      await tester.pumpAndSettle();
      expect(ttsBackend.lastSpokenText, contains('Art. 46–49 PoRD'));
      expect(ttsBackend.lastSpokenText, contains('Jak zapamiętać'));
      expect(ttsBackend.lastSpokenText, contains('W praktyce na trasie WORD'));

      // Tryb dwujęzyczny nadal działa poprawnie
      await tester.tap(find.byKey(const Key('osk_lecture_bilingual_toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('osk_lecture_bilingual_panel')), findsOneWidget);

      // Slajd był wcześniej zaliczony -> ArrowRight przechodzi od razu bez zachęty
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('Slajd 2 z 2'), findsOneWidget);
    },
  );

  testWidgets(
    'Tryb skupienia (Focus Mode) chowa boczny spis slajdów i powiększa kartę, diagram oraz tabelę',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      final Finder focusToggle =
          find.byKey(const Key('osk_lecture_focus_mode_toggle'));
      expect(focusToggle, findsOneWidget);
      expect(find.text('Tryb skupienia'), findsOneWidget);
      expect(find.byKey(const Key('osk_lecture_side_panel')), findsOneWidget);
      expect(
        find.byKey(const Key('osk_lecture_desktop_slides_panel')),
        findsOneWidget,
      );

      final Size cardSizeBefore =
          tester.getSize(find.byKey(const Key('osk_lecture_main_card')));
      final Size diagramSizeBefore =
          tester.getSize(find.byKey(const Key('osk_lecture_visual_diagram')));
      final Size tableSizeBefore =
          tester.getSize(find.byKey(const Key('osk_lecture_comparison_table')));

      // Włącz tryb skupienia
      await tester.tap(focusToggle);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_lecture_side_panel')), findsNothing);
      expect(
        find.byKey(const Key('osk_lecture_desktop_slides_panel')),
        findsNothing,
      );

      final Size cardSizeFocused =
          tester.getSize(find.byKey(const Key('osk_lecture_main_card')));
      final Size diagramSizeFocused =
          tester.getSize(find.byKey(const Key('osk_lecture_visual_diagram')));
      final Size tableSizeFocused =
          tester.getSize(find.byKey(const Key('osk_lecture_comparison_table')));

      expect(cardSizeFocused.width, greaterThan(cardSizeBefore.width));
      expect(diagramSizeFocused.width, greaterThan(diagramSizeBefore.width));
      expect(diagramSizeFocused.height, greaterThan(diagramSizeBefore.height));
      expect(tableSizeFocused.width, greaterThan(tableSizeBefore.width));

      // Znaki pozostają dostępne także w trybie skupienia
      expect(find.byKey(const Key('osk_lecture_signs_section')), findsOneWidget);
      expect(find.byType(RoadSignBadge), findsNWidgets(2));

      // Wyłącz tryb skupienia -> panel boczny wraca
      await tester.tap(focusToggle);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('osk_lecture_side_panel')), findsOneWidget);
    },
  );

  testWidgets(
    'Jasny motyw Daylight Precision stosuje białe płótno z cieniem oraz pastelowe pigułki z tekstem #0F172A',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      final Container mainCard = tester.widget<Container>(
        find.byKey(const Key('osk_lecture_main_card')),
      );
      final BoxDecoration mainDeco = mainCard.decoration! as BoxDecoration;
      expect(mainDeco.color, const Color(0xFFFFFFFF));
      expect(mainDeco.boxShadow, AppColors.lightCardShadows);

      final Container legalPill = tester.widget<Container>(
        find.byKey(const Key('osk_lecture_legal_basis_pill')),
      );
      final BoxDecoration legalDeco = legalPill.decoration! as BoxDecoration;
      expect(legalDeco.color, const Color(0xFFEFF6FF));
      final Text legalText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('osk_lecture_legal_basis_pill')),
          matching: find.byType(Text),
        ),
      );
      expect(legalText.style?.color, const Color(0xFF0F172A));

      final Container mnemonicCard = tester.widget<Container>(
        find.byKey(const Key('osk_lecture_mnemonic_card')),
      );
      final BoxDecoration mnemonicDeco =
          mnemonicCard.decoration! as BoxDecoration;
      expect(mnemonicDeco.color, const Color(0xFFFFFBEB));
      final Text mnemonicHeader = tester.widget<Text>(
        find.text('🧠 Jak zapamiętać w 5 sekund'),
      );
      expect(mnemonicHeader.style?.color, const Color(0xFF0F172A));

      final Container practicalCard = tester.widget<Container>(
        find.byKey(const Key('osk_lecture_practical_example_card')),
      );
      final BoxDecoration practicalDeco =
          practicalCard.decoration! as BoxDecoration;
      expect(practicalDeco.color, const Color(0xFFECFDF5));
      final Text practicalHeader = tester.widget<Text>(
        find.text('🚗 W praktyce na trasie WORD'),
      );
      expect(practicalHeader.style?.color, const Color(0xFF0F172A));

      // Tarcze RoadSignBadge są osadzone na czystym białym tle
      final Finder badgeFinder =
          find.byKey(const Key('osk_lecture_sign_badge_B-35'));
      final Container badgePad = tester.widget<Container>(
        find.ancestor(of: badgeFinder, matching: find.byType(Container)).first,
      );
      final BoxDecoration badgePadDeco = badgePad.decoration! as BoxDecoration;
      expect(badgePadDeco.color, Colors.white);
    },
  );

  testWidgets(
    'mobile grupuje bloki poboczne w zwijaną sekcję kontekstową, a desktop zachowuje pełną widoczność',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      // Desktop nie używa zwijanej karty mobilnej
      expect(
        find.byKey(const Key('osk_lecture_mobile_context_section')),
        findsNothing,
      );

      // Mobile grupuje Zestawienie, Jak zapamiętać i W praktyce w zwijaną kartę
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(buildHarness(size: const Size(390, 844)));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_lecture_mobile_context_section')),
        findsOneWidget,
      );
      final Finder toggleFinder =
          find.byKey(const Key('osk_lecture_mobile_context_toggle'));
      expect(toggleFinder, findsOneWidget);

      // Domyślnie zwinięte (ClipRect + Align heightFactor == 0)
      final Align collapsedAlign = tester.widget<Align>(
        find.ancestor(
          of: find.byKey(const Key('osk_lecture_comparison_table')),
          matching: find.byType(Align),
        ).first,
      );
      expect(collapsedAlign.heightFactor, 0.0);

      // Rozwiń sekcję kontekstową
      await tester.ensureVisible(toggleFinder);
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      final Align expandedAlign = tester.widget<Align>(
        find.ancestor(
          of: find.byKey(const Key('osk_lecture_comparison_table')),
          matching: find.byType(Align),
        ).first,
      );
      expect(expandedAlign.heightFactor, 1.0);
    },
  );

  testWidgets(
    'rejestruje wynik 1. próby w inlineCheck i pokazuje informację zwrotną przy Następny slajd',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_lecture_inline_first_attempt_feedback')),
        findsNothing,
      );

      // Najpierw błędna odpowiedź (indeks 0), potem poprawna (indeks 1)
      await tester.ensureVisible(
        find.byKey(const Key('osk_lecture_inline_option_0')),
      );
      await tester.tap(find.byKey(const Key('osk_lecture_inline_option_0')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_lecture_inline_first_attempt_feedback')),
        findsOneWidget,
      );
      expect(find.text('! 1. próba błędna — wybierz poprawną'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('osk_lecture_inline_option_1')),
      );
      await tester.tap(find.byKey(const Key('osk_lecture_inline_option_1')));
      await tester.pumpAndSettle();

      expect(find.text('↺ 1. próba błędna — poprawiono'), findsOneWidget);
    },
  );

  testWidgets(
    'poprawna 1. próba w inlineCheck pokazuje pozytywny feedback przy Następny slajd oraz respektuje disableAnimations',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHarness(disableAnimations: true));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('osk_lecture_inline_option_1')),
      );
      await tester.tap(find.byKey(const Key('osk_lecture_inline_option_1')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_lecture_inline_first_attempt_feedback')),
        findsOneWidget,
      );
      expect(find.text('✓ Za 1. razem poprawnie'), findsOneWidget);

      // Przejście między slajdami przy disableAnimations: true
      timerService.tick(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('osk_lecture_next_slide_button')));
      await tester.pumpAndSettle();
      expect(find.text('Slajd 2 z 2'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Slajd 1 z 2'), findsOneWidget);
    },
  );
}
