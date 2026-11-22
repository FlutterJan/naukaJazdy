import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/services/osk_module_quiz_selector.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _buildCsvRow({
  required int lp,
  required int id,
  required String questionPl,
  required String thematicCategory,
  String explanationPl = '',
}) {
  final List<String> cols = List<String>.filled(28, '');
  cols[0] = '$lp';
  cols[1] = '$id';
  cols[2] = questionPl;
  cols[6] = 'Tak';
  cols[8] = 'B';
  cols[25] = '2';
  cols[26] = thematicCategory;
  cols[27] = explanationPl.isNotEmpty ? explanationPl : 'Wyjaśnienie $id';
  return cols.join(';');
}

String _buildCsvTable(List<String> rows) {
  final String header = List<String>.filled(28, 'H').join(';');
  return <String>[header, ...rows].join('\n');
}

RoadSignRepository _buildTestRoadSignRepository() {
  final RoadSignRepository repo = RoadSignRepository.detached();
  final Map<String, dynamic> payload = <String, dynamic>{
    'signs': <Map<String, dynamic>>[
      <String, dynamic>{
        'code': 'B-25',
        'category': 'prohibition',
        'namePl': 'Zakaz wyprzedzania',
        'nameEn': 'No overtaking',
        'nameDe': 'Überholverbot',
        'nameUk': 'Обгін заборонено',
        'descriptionPl': 'Zabrania wyprzedzania pojazdów silnikowych wielośladowych.',
        'legalRule': 'Art. 24 PoRD.',
        'svgOrIconType': 'prohibition_b25',
      },
      <String, dynamic>{
        'code': 'C-12',
        'category': 'mandatory',
        'namePl': 'Ruch okrężny',
        'nameEn': 'Roundabout',
        'nameDe': 'Kreisverkehr',
        'nameUk': 'Круговий рух',
        'descriptionPl': 'Nakazuje jazdę dookoła wyspy.',
        'legalRule': 'Ruch okrężny na skrzyżowaniu.',
        'svgOrIconType': 'mandatory_c12',
      },
      <String, dynamic>{
        'code': 'D-40',
        'category': 'information',
        'namePl': 'Strefa zamieszkania',
        'nameEn': 'Living street',
        'nameDe': 'Verkehrsberuhigter Bereich',
        'nameUk': 'Житлова зона',
        'descriptionPl': 'Prędkość maksymalna 20 km/h.',
        'legalRule': 'Pieszy ma pierwszeństwo.',
        'svgOrIconType': 'info_d40',
      },
    ],
  };
  repo.parseFromJsonString(jsonEncode(payload));
  return repo;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProgressRepository progressRepository;
  late RoadSignRepository roadSignRepository;
  late QuestionSignLinkerService signLinkerService;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    progressRepository = ProgressRepository.detached();
    await progressRepository.ensureInitialized(prefs: prefs);

    roadSignRepository = _buildTestRoadSignRepository();
    signLinkerService = QuestionSignLinkerService.withRepository(
      roadSignRepository,
    );
  });

  test('Domyślna długość testu kontrolnego modułu to 12 pytań', () {
    expect(OskModuleQuizSelector.defaultQuestionCount, 12);
    expect(OskModuleQuizSelector.signCodeMatchWeight, 10);
    expect(OskModuleQuizSelector.keywordMatchWeight, 5);
    expect(OskModuleQuizSelector.unseenOrWrongWeight, 3);
  });

  test(
    'Punktacja +10 (kod znaku), +5 (słowo kluczowe) i +3 (unseen/błąd) precyzyjnie rozróżnia moduły w tym samym dziale CSV',
    () async {
      // Ten sam duży dział CSV ("Manewry na drodze") zawiera pytania o wyprzedzanie (B-25)
      // oraz pytania o cofanie / zawracanie.
      final List<String> sharedCategoryRows = <String>[
        for (int i = 1; i <= 8; i++)
          _buildCsvRow(
            lp: i,
            id: i,
            questionPl: 'Czy znak B-25 zabrania wyprzedzania pojazdu $i?',
            thematicCategory: 'Manewry na drodze',
            explanationPl: 'Znak B-25 wprowadza zakaz wyprzedzania.',
          ),
        for (int i = 9; i <= 14; i++)
          _buildCsvRow(
            lp: i,
            id: i,
            questionPl: 'Czy wolno wyprzedzać przed wierzchołkiem wzniesienia ($i)?',
            thematicCategory: 'Manewry na drodze',
            explanationPl: 'Wyprzedzanie przy braku widoczności jest zabronione.',
          ),
        for (int i = 15; i <= 26; i++)
          _buildCsvRow(
            lp: i,
            id: i,
            questionPl: 'Czy wolno cofać w tunelu lub na autostradzie ($i)?',
            thematicCategory: 'Manewry na drodze',
            explanationPl: 'Cofanie w tunelu i na drodze ekspresowej jest zabronione.',
          ),
      ];

      final QuestionRepository questionRepo = QuestionRepository.detached();
      await questionRepo.initializeFromCsvStrings(
        mainCsv: _buildCsvTable(sharedCategoryRows),
        thematicCsvs: <String>[
          _buildCsvTable(sharedCategoryRows),
        ],
      );

      const OskModule overtakingModule = OskModule(
        moduleNumber: 12,
        id: 'mod_overtaking',
        titlePl: 'Wyprzedzanie',
        subtitlePl: 'Zasady i zakazy wyprzedzania',
        legalHoursCount: 2,
        relatedThematicCategoryIndices: <int>[0],
        topicKeywordsPl: <String>['wyprzedzania', 'wyprzedzać', 'wyprzedzanie'],
        slides: <OskLessonSlide>[
          OskLessonSlide(
            id: 's_overtaking',
            titlePl: 'Zakaz wyprzedzania B-25',
            bodyParagraphsPl: <String>['Znak B-25 zakazuje wyprzedzania.'],
            keyRuleHighlightPl: 'B-25 zakazuje wyprzedzania pojazdów silnikowych.',
            relatedSignCodes: <String>['B-25'],
            wordTrapWarningPl: 'Uwaga na ciągniki.',
          ),
        ],
      );

      const OskModule reversingModule = OskModule(
        moduleNumber: 13,
        id: 'mod_reversing',
        titlePl: 'Cofanie i zawracanie',
        subtitlePl: 'Zakazy cofania w tunelu i na autostradzie',
        legalHoursCount: 1,
        relatedThematicCategoryIndices: <int>[0],
        topicKeywordsPl: <String>['cofać', 'cofanie'],
        slides: <OskLessonSlide>[
          OskLessonSlide(
            id: 's_reversing',
            titlePl: 'Zakazy cofania',
            bodyParagraphsPl: <String>['Nie wolno cofać w tunelu i na autostradzie.'],
            keyRuleHighlightPl: 'Cofanie na autostradzie jest zabronione.',
            relatedSignCodes: <String>[],
            wordTrapWarningPl: 'Dotyczy też drogi ekspresowej.',
          ),
        ],
      );

      // Oznaczamy wszystkie pytania jako rozwiązane poprawnie, z wyjątkiem jednego
      // pytania o cofaniu — sprawdzimy, czy +10/+5 nadal wygrywa dla modułu wyprzedzania.
      for (int id = 1; id <= 26; id++) {
        await progressRepository.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: id,
          isCorrect: true,
        );
      }
      // Pytanie 15 (cofanie) ma historię błędu (+3 pkt), ale w module wyprzedzania
      // pytania 1..8 (znak B-25: +10 + +5 = 15 pkt) i 9..14 (słowo: +5 pkt) muszą wygrać.
      await progressRepository.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 15,
        isCorrect: false,
      );

      final OskScoredQuizQuestion topScored =
          OskModuleQuizSelector.scoreQuestionForModule(
        module: overtakingModule,
        question: questionRepo.allQuestions.firstWhere((q) => q.id == 1),
        progressRepository: progressRepository,
        licenseCode: 'B',
        signLinkerService: signLinkerService,
      );
      expect(topScored.totalScore, 15); // +10 (B-25) + 5 (wyprzedzania) + 0 (poprawne)
      expect(topScored.matchedSignCodes, contains('B-25'));
      expect(topScored.matchedKeywords, isNotEmpty);

      final List<QuestionModel> overtakingPicked =
          OskModuleQuizSelector.selectQuestionsForModule(
        module: overtakingModule,
        questionRepository: questionRepo,
        progressRepository: progressRepository,
        licenseCode: 'B',
        signLinkerService: signLinkerService,
        random: math.Random(1),
      );

      expect(overtakingPicked.length, 12);
      // Wszystkie 12 pytań dobranych do modułu wyprzedzania musi dotyczyć wyprzedzania (ID 1..14),
      // a 8 pierwszych z nich (ID 1..8 ze znakiem B-25) musi znaleźć się w zestawie.
      final Set<int> overtakingIds = overtakingPicked.map((q) => q.id).toSet();
      expect(overtakingIds, containsAll(<int>[1, 2, 3, 4, 5, 6, 7, 8]));
      expect(overtakingIds.every((int id) => id <= 14), isTrue);

      final List<QuestionModel> reversingPicked =
          OskModuleQuizSelector.selectQuestionsForModule(
        module: reversingModule,
        questionRepository: questionRepo,
        progressRepository: progressRepository,
        licenseCode: 'B',
        signLinkerService: signLinkerService,
        random: math.Random(1),
      );

      expect(reversingPicked.length, 12);
      // Wszystkie 12 pytań dobranych do modułu cofania musi dotyczyć cofania (ID 15..26).
      expect(reversingPicked.every((q) => q.id >= 15 && q.id <= 26), isTrue);
      // Pytanie 15 (z błędem) dostaje +5 (słowo) + 3 (błąd) = 8 pkt i jest na początku.
      expect(reversingPicked.first.id, 15);
    },
  );

  test(
    'findBestMatchingSlideIndex i buildMistakeTopicBreakdown wskazują konkretny slajd z tematem błędu',
    () {
      const OskModule module = OskModule(
        moduleNumber: 4,
        id: 'mod_04',
        titlePl: 'Skrzyżowania i strefy',
        subtitlePl: 'Strefa zamieszkania oraz ronda',
        legalHoursCount: 2,
        relatedThematicCategoryIndices: <int>[0],
        slides: <OskLessonSlide>[
          OskLessonSlide(
            id: 's0',
            titlePl: 'Strefa zamieszkania D-40',
            bodyParagraphsPl: <String>['W strefie zamieszkania obowiązuje limit 20 km/h.'],
            keyRuleHighlightPl: 'Pieszy ma pierwszeństwo przed pojazdem.',
            relatedSignCodes: <String>['D-40'],
            wordTrapWarningPl: 'Parkowanie tylko w wyznaczonych miejscach.',
          ),
          OskLessonSlide(
            id: 's1',
            titlePl: 'Rondo i ruch okrężny C-12',
            bodyParagraphsPl: <String>['Znak C-12 nakazuje ruch okrężny wokół wyspy.'],
            keyRuleHighlightPl: 'Tramwaj zjeżdżający z ronda ma pierwszeństwo.',
            relatedSignCodes: <String>['C-12'],
            wordTrapWarningPl: 'Sprawdź czy przed rondem stoi A-7.',
          ),
        ],
      );

      const QuestionModel roundaboutQuestion = QuestionModel(
        lp: 1,
        id: 501,
        questionText: <String, String>{
          'pl': 'Jak należy zachować się przed znakiem C-12 na rondzie?',
        },
        answers: <String, List<String>>{'pl': <String>[]},
        correctAnswer: 'Tak',
        mediaFileName: '',
        mediaType: MediaType.none,
        licenseCategories: <String>['B'],
        points: 2,
        thematicCategory: 'Pierwszeństwo przejazdu',
        explanationPl: 'Znak C-12 oznacza skrzyżowanie o ruchu okrężnym.',
      );

      final int bestIndex = OskModuleQuizSelector.findBestMatchingSlideIndex(
        module: module,
        question: roundaboutQuestion,
        signLinkerService: signLinkerService,
      );
      expect(bestIndex, 1);

      final List<OskMistakeTopicGroup> breakdown =
          OskModuleQuizSelector.buildMistakeTopicBreakdown(
        module: module,
        wrongQuestions: <QuestionModel>[roundaboutQuestion],
        signLinkerService: signLinkerService,
      );
      expect(breakdown.length, 1);
      expect(breakdown.first.slideIndex, 1);
      expect(breakdown.first.slide.id, 's1');
      expect(breakdown.first.questions.single.id, 501);
    },
  );
}
