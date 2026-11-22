import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_ai_mistake_clinic_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_ai_mistake_clinic_service.dart';
import 'package:nauka_jazdy/features/saved/review_center_screen.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _buildCsvRow({
  required int lp,
  required int id,
  required String questionPl,
  required String correct,
  required String category,
  required String explanationPl,
  String ansA = '',
  String ansB = '',
  String ansC = '',
}) {
  return '$lp;$id;$questionPl;;;;$correct;;B;;;;;$ansA;$ansB;$ansC;;;;;;;;;;;$category;$explanationPl';
}

Future<(QuestionRepository, ProgressRepository, SharedPreferences)>
    _createTestRepos() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();

  final header = List<String>.filled(28, 'col').join(';');
  final rows = <String>[
    header,
    _buildCsvRow(
      lp: 1,
      id: 101,
      questionPl:
          'Czy tramwaj na skrzyżowaniu bez sygnalizacji świetlnej ma pierwszeństwo przed pojazdem z prawej strony?',
      correct: 'Tak',
      category: 'Pierwszeństwo na skrzyżowaniach',
      explanationPl: 'Tramwaj na skrzyżowaniu równorzędnym ma pierwszeństwo.',
    ),
    _buildCsvRow(
      lp: 2,
      id: 102,
      questionPl:
          'Czy na skrzyżowaniu z działającą sygnalizacją świetlną tramwaj musi stosować się do sygnałów S-1?',
      correct: 'Tak',
      category: 'Sygnalizacja świetlna',
      explanationPl: 'Tramwaj podlega sygnalizacji świetlnej na równi z innymi.',
    ),
    _buildCsvRow(
      lp: 3,
      id: 103,
      questionPl:
          'Czy motorniczy tramwaju skręcającego na zielonym świetle ma pierwszeństwo przed jadącym na wprost?',
      correct: 'Nie',
      category: 'Pierwszeństwo na skrzyżowaniach',
      explanationPl: 'Tramwaj skręcający na sygnalizacji musi ustąpić jadącym na wprost.',
    ),
    _buildCsvRow(
      lp: 4,
      id: 104,
      questionPl:
          'Czy pojazd kołowy skręcający na zielonym świetle ustępuje tramwajowi opuszczającemu skrzyżowanie?',
      correct: 'Tak',
      category: 'Pierwszeństwo na skrzyżowaniach',
      explanationPl: 'Pojazd skręcający ustępuje tramwajowi jadącemu na wprost.',
    ),
    _buildCsvRow(
      lp: 5,
      id: 105,
      questionPl:
          'Czy zbliżając się do torowiska tramwajowego oznaczonego znakiem A-21 należy zachować szczególną ostrożność?',
      correct: 'Tak',
      category: 'Znaki ostrzegawcze',
      explanationPl: 'Znak A-21 ostrzega o przejeździe tramwajowym.',
    ),
    _buildCsvRow(
      lp: 6,
      id: 201,
      questionPl:
          'Jaka jest maksymalna dopuszczalna prędkość w strefie zamieszkania (znak D-40)?',
      correct: 'A',
      category: 'Prędkość',
      explanationPl: 'W strefie zamieszkania limit wynosi 20 km/h.',
      ansA: '20 km/h',
      ansB: '30 km/h',
      ansC: '50 km/h',
    ),
    _buildCsvRow(
      lp: 7,
      id: 202,
      questionPl:
          'Czy samochód osobowy z przyczepą na autostradzie może jechać 100 km/h?',
      correct: 'Nie',
      category: 'Prędkość',
      explanationPl: 'Pojazd z przyczepą na autostradzie ma limit 80 km/h.',
    ),
  ];

  final csv = rows.join('\n');
  final questionRepo = QuestionRepository.detached();
  await questionRepo.initializeFromCsvStrings(
    mainCsv: csv,
    thematicCsvs: List<String>.filled(22, header),
  );

  final progressRepo = ProgressRepository.detached();
  await progressRepo.ensureInitialized(prefs: prefs);

  return (questionRepo, progressRepo, prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskAiMistakeClinicService', () {
    test('zwraca pustą listę luk przy braku błędów w ProgressRepository',
        () async {
      final (qRepo, pRepo, prefs) = await _createTestRepos();
      final service = OskAiMistakeClinicService.withDependencies(
        progressRepository: pRepo,
        questionRepository: qRepo,
        prefs: prefs,
      );
      await service.ensureInitialized(licenseCode: 'B', prefs: prefs);

      final report = service.diagnoseGaps(licenseCode: 'B');
      expect(report.totalMistakesAnalyzed, 0);
      expect(report.gapCards, isEmpty);
      expect(report.projectedWordBonusPoints, 0);
    });

    test(
        'grupuje błędy w Karty Diagnostyczne Luk Wiedzy z 2-zdaniową zasadą i 5 pytaniami',
        () async {
      final (qRepo, pRepo, prefs) = await _createTestRepos();

      // 3 błędy z tramwajów (waga 4) oraz 1 błąd z prędkości (waga 1)
      await pRepo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 101,
        isCorrect: false,
      );
      await pRepo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 101,
        isCorrect: false,
      );
      await pRepo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 102,
        isCorrect: false,
      );
      await pRepo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 103,
        isCorrect: false,
      );
      await pRepo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 201,
        isCorrect: false,
      );

      final service = OskAiMistakeClinicService.withDependencies(
        progressRepository: pRepo,
        questionRepository: qRepo,
        prefs: prefs,
      );
      await service.ensureInitialized(licenseCode: 'B', prefs: prefs);

      final report = service.diagnoseGaps(licenseCode: 'B');

      expect(report.totalMistakesAnalyzed, 5);
      expect(report.gapCards.length, 2);

      final topGap = report.gapCards.first;
      expect(topGap.rank, 1);
      expect(topGap.topic, OskKnowledgeGapTopic.tramPriority);
      expect(topGap.headline, contains('Wykryto lukę #1:'));
      expect(topGap.twoSentenceRule, isNotEmpty);
      expect(topGap.signCodes, isNotEmpty);
      expect(topGap.verificationQuestions.length, 5);
      expect(topGap.isCured, isFalse);

      // Oznaczenie luki jako wyleczonej utrwala odznakę (+4 pkt WORD)
      await service.markGapCured(gapId: topGap.id, licenseCode: 'B');
      final updatedReport = service.diagnoseGaps(licenseCode: 'B');
      expect(updatedReport.gapCards.first.isCured, isTrue);
      expect(updatedReport.projectedWordBonusPoints, 4);
    });
  });

  group('OskAiMistakeClinicScreen & integracje', () {
    testWidgets(
        'przeprowadza kursanta przez pełną 3-minutową Terapię Naprawczą (Krok 1 -> Krok 2 -> Odznaka WORD)',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final (qRepo, pRepo, prefs) = await tester.runAsync(() async {
        final repos = await _createTestRepos();
        await repos.$2.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: 101,
          isCorrect: false,
        );
        await repos.$2.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: 102,
          isCorrect: false,
        );
        return repos;
      }) as (QuestionRepository, ProgressRepository, SharedPreferences);

      final clinicService = OskAiMistakeClinicService.withDependencies(
        progressRepository: pRepo,
        questionRepository: qRepo,
        prefs: prefs,
      );
      await tester.runAsync(
        () => clinicService.ensureInitialized(licenseCode: 'B', prefs: prefs),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskAiMistakeClinicScreen(
              clinicService: clinicService,
              progressRepository: pRepo,
              questionRepository: qRepo,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Widok diagnozy: karta luki + oficjalne tarcze SVG
      expect(find.byKey(const Key('clinic_gap_card_tram_priority')), findsOneWidget);
      expect(find.byType(RoadSignBadge), findsWidgets);

      // Uruchomienie 3-minutowej Terapii Naprawczej
      await tester.tap(
        find.byKey(const Key('clinic_start_therapy_tram_priority')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Krok 1: Zasada prawna w 2 zdaniach + znaki SVG
      expect(find.byKey(const Key('clinic_step_1_view')), findsOneWidget);
      expect(find.byKey(const Key('clinic_two_sentence_rule')), findsOneWidget);
      expect(find.byType(RoadSignBadge), findsWidgets);

      await tester.tap(find.byKey(const Key('clinic_to_step_2_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Krok 2: 5 pytań weryfikacyjnych
      expect(find.byKey(const Key('clinic_step_2_view')), findsOneWidget);
      final gap = clinicService.diagnoseGaps(licenseCode: 'B').gapCards.first;
      for (int i = 0; i < gap.verificationQuestions.length; i++) {
        final q = gap.verificationQuestions[i];
        await tester.tap(
          find.byKey(Key('clinic_quiz_option_${q.correctAnswer}')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byKey(const Key('clinic_quiz_next_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
      }

      // Krok 3: Odznaka wyeliminowanej luki (+4 pkt WORD)
      expect(find.byKey(const Key('clinic_step_3_view')), findsOneWidget);
      expect(
        find.textContaining('Luka wiedzy wyeliminowana (+4 pkt do prognozowanego wyniku w WORD)'),
        findsOneWidget,
      );
      expect(clinicService.getCuredGapIds('B'), contains('tram_priority'));
    });

    testWidgets('ReviewCenterScreen zawiera wejście do Kliniki Błędów AI',
        (tester) async {
      final prefs = await tester.runAsync(() async {
        final (qRepo, pRepo, prefs) = await _createTestRepos();
        final header = List<String>.filled(28, 'col').join(';');
        await QuestionRepository.instance.initializeFromCsvStrings(
          mainCsv: header,
          thematicCsvs: List<String>.filled(22, header),
        );
        await ProgressRepository.instance.ensureInitialized(prefs: prefs);
        expect(qRepo.isInitialized, isTrue);
        expect(pRepo.isInitialized, isTrue);
        return prefs;
      }) as SharedPreferences;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ReviewCenterScreen(initialTabIndex: 1),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byKey(const Key('review_open_mistake_clinic_button')),
        findsOneWidget,
      );
    });
  });
}
