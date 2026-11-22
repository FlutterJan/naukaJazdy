import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_module_checkpoint_quiz_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<QuestionModel> _buildTestQuestions({int count = 10}) {
  return List<QuestionModel>.generate(count, (int index) {
    final int id = 1000 + index;
    return QuestionModel(
      lp: index + 1,
      id: id,
      questionText: <String, String>{
        'pl': 'Pytanie testowe nr ${index + 1} (znak A-7 ustąp pierwszeństwa)?',
      },
      answers: const <String, List<String>>{
        'pl': <String>[],
      },
      correctAnswer: 'Tak',
      mediaFileName: '',
      mediaType: MediaType.none,
      licenseCategories: const <String>['B'],
      points: 2,
      thematicCategory: 'Znaki ostrzegawcze',
      explanationPl: 'Wyjaśnienie do pytania ${index + 1}: znak A-7 nakazuje ustąpić pierwszeństwa.',
    );
  });
}

String _buildCsvRow({
  required int lp,
  required int id,
  required String questionPl,
  required String thematicCategory,
}) {
  final List<String> cols = List<String>.filled(28, '');
  cols[0] = '$lp';
  cols[1] = '$id';
  cols[2] = questionPl;
  cols[6] = 'Tak';
  cols[8] = 'B';
  cols[25] = '2';
  cols[26] = thematicCategory;
  cols[27] = 'Wyjaśnienie $id';
  return cols.join(';');
}

String _buildCsvTable(List<String> rows) {
  final String header = List<String>.filled(28, 'H').join(';');
  return <String>[header, ...rows].join('\n');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OskCourseRepository oskCourseRepository;
  late ProgressRepository progressRepository;
  late RoadSignRepository roadSignRepository;

  const OskModule module1 = OskModule(
    moduleNumber: 1,
    id: 'mod_01',
    titlePl: 'Zasady ogólne i znaki drogowe',
    subtitlePl: 'Podstawy PoRD 2026',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[0],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'm01_s01',
        titlePl: 'Slajd 1',
        bodyParagraphsPl: <String>['Treść slajdu 1'],
        keyRuleHighlightPl: 'Zasada 1',
        wordTrapWarningPl: 'Pułapka 1',
        minimumReadSeconds: 10,
      ),
    ],
  );

  const OskModule module2 = OskModule(
    moduleNumber: 2,
    id: 'mod_02',
    titlePl: 'Skrzyżowania i pierwszeństwo',
    subtitlePl: 'Kolejność przejazdu',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[1],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'm02_s01',
        titlePl: 'Slajd 1 M2',
        bodyParagraphsPl: <String>['Treść slajdu 1 M2'],
        keyRuleHighlightPl: 'Zasada 1 M2',
        wordTrapWarningPl: 'Pułapka 1 M2',
        minimumReadSeconds: 10,
      ),
    ],
  );

  const OskCourseCurriculumModel testCurriculum = OskCourseCurriculumModel(
    id: 'test_osk_b',
    titlePl: 'Kurs OSK Test',
    legalBasisPl: 'PoRD 2026',
    modules: <OskModule>[module1, module2],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    oskCourseRepository =
        OskCourseRepository.detached(curriculum: testCurriculum);
    await oskCourseRepository.ensureInitialized(prefs: prefs);
    await oskCourseRepository.markSlideCompleted('m01_s01');

    progressRepository = ProgressRepository.detached();
    await progressRepository.ensureInitialized(prefs: prefs);

    roadSignRepository = RoadSignRepository.detached();
  });

  Widget buildHarness({
    required Widget child,
    Size size = const Size(1280, 800),
  }) {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: child,
        ),
      ),
    );
  }

  test(
    'OskCheckpointQuizSelector priorytetyzuje pytania błędne i nieprzerobione z działów modułu',
    () async {
      final List<String> cat0Rows = <String>[
        for (int i = 1; i <= 14; i++)
          _buildCsvRow(
            lp: i,
            id: i,
            questionPl: 'Pytanie $i',
            thematicCategory: 'Znaki ostrzegawcze',
          ),
      ];
      final List<String> otherRows = <String>[
        for (int i = 100; i <= 105; i++)
          _buildCsvRow(
            lp: i,
            id: i,
            questionPl: 'Inne pytanie $i',
            thematicCategory: 'Inny dział',
          ),
      ];

      final QuestionRepository questionRepo = QuestionRepository.detached();
      await questionRepo.initializeFromCsvStrings(
        mainCsv: _buildCsvTable(<String>[...cat0Rows, ...otherRows]),
        thematicCsvs: <String>[
          _buildCsvTable(cat0Rows),
          _buildCsvTable(otherRows),
        ],
      );

      // Pytania 1..3: błędne, 4..8: poprawne, 9..14: unseen
      for (final int id in <int>[1, 2, 3]) {
        await progressRepository.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: id,
          isCorrect: false,
        );
      }
      for (final int id in <int>[4, 5, 6, 7, 8]) {
        await progressRepository.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: id,
          isCorrect: true,
        );
      }

      final List<QuestionModel> picked =
          OskCheckpointQuizSelector.selectQuestionsForModule(
        module: module1,
        questionRepository: questionRepo,
        progressRepository: progressRepository,
        licenseCode: 'B',
        count: 10,
        random: math.Random(42),
      );

      expect(picked.length, 10);
      final Set<int> pickedIds = picked.map((QuestionModel q) => q.id).toSet();
      // Wszystkie 3 błędne + wszystkie 6 nieprzerobionych muszą się znaleźć przed poprawnymi
      expect(pickedIds, containsAll(<int>[1, 2, 3, 9, 10, 11, 12, 13, 14]));
      // Żadne pytanie z innego działu nie powinno trafić do zestawu
      expect(pickedIds.any((int id) => id >= 100), isFalse);
    },
  );

  testWidgets(
    'Niezaliczenie testu (< 80%, 7/10) pokazuje listę błędnych pytań i blokuje kolejny moduł',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final List<QuestionModel> questions = _buildTestQuestions(count: 10);

      await tester.pumpWidget(
        buildHarness(
          child: OskModuleCheckpointQuizScreen(
            module: module1,
            nextModule: module2,
            oskCourseRepository: oskCourseRepository,
            progressRepository: progressRepository,
            roadSignRepository: roadSignRepository,
            overrideQuestions: questions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 7 poprawnych (TAK -> option 2) + 3 błędne (NIE -> option 1) = 70% (< 80%)
      for (int i = 0; i < 10; i++) {
        final bool answerCorrectly = i < 7;
        final Key optionKey = Key(
          answerCorrectly ? 'checkpoint_option_2' : 'checkpoint_option_1',
        );
        await tester.tap(find.byKey(optionKey));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('checkpoint_feedback_card')), findsOneWidget);
        expect(find.byKey(const Key('checkpoint_ask_ai_button')), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('checkpoint_next_button')));
        await tester.tap(find.byKey(const Key('checkpoint_next_button')));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('checkpoint_summary_failed')), findsOneWidget);
      expect(find.textContaining('70%'), findsWidgets);
      expect(
        find.text('Spróbuj ponownie z nowym zestawem pytań'),
        findsOneWidget,
      );
      expect(find.text('Wróć do slajdów wykładu'), findsOneWidget);
      expect(find.text('Pytania wymagające powtórzenia (3)'), findsOneWidget);
      expect(
        find.textContaining('Wyjaśnienie do pytania 8:'),
        findsOneWidget,
      );

      // Kolejny moduł musi pozostać zablokowany
      expect(oskCourseRepository.progress.isModuleUnlocked(2), isFalse);
    },
  );

  testWidgets(
    'Zaliczenie testu (>= 80%, 8/10) zapisuje wynik, odblokowuje Moduł 2 i nawiguje dalej',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final List<QuestionModel> questions = _buildTestQuestions(count: 10);
      OskModule? openedNextModule;

      await tester.pumpWidget(
        buildHarness(
          child: OskModuleCheckpointQuizScreen(
            module: module1,
            nextModule: module2,
            oskCourseRepository: oskCourseRepository,
            progressRepository: progressRepository,
            roadSignRepository: roadSignRepository,
            overrideQuestions: questions,
            onOpenNextModule: (OskModule m) {
              openedNextModule = m;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pierwsze pytanie za pomocą klawiatury: T (TAK) + Enter (Dalej)
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('checkpoint_feedback_card')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 2 z 10'), findsOneWidget);

      // Pozostałe 9 pytań: 7 poprawnych + 2 błędne -> łącznie 8/10 = 80%
      for (int i = 1; i < 10; i++) {
        final bool answerCorrectly = i < 8;
        final Key optionKey = Key(
          answerCorrectly ? 'checkpoint_option_2' : 'checkpoint_option_1',
        );
        await tester.tap(find.byKey(optionKey));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('checkpoint_next_button')));
        await tester.tap(find.byKey(const Key('checkpoint_next_button')));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('checkpoint_summary_passed')), findsOneWidget);
      expect(
        find.text('🎉 Moduł 1 Zaliczony! Odblokowano Moduł 2'),
        findsOneWidget,
      );
      expect(
        oskCourseRepository.progress.moduleQuizBestScores[1],
        80,
      );
      expect(oskCourseRepository.progress.isModuleUnlocked(2), isTrue);

      await tester.tap(find.byKey(const Key('checkpoint_next_module_button')));
      await tester.pumpAndSettle();
      expect(openedNextModule?.moduleNumber, 2);
    },
  );
}
