import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/data/osk_module_pedagogy_booster_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopTtsBackend implements QuestionTtsBackend {
  @override
  Future<bool> speak(
    String text, {
    required String localeTag,
    VoidCallback? onCompleted,
    VoidCallback? onCancelled,
    VoidCallback? onError,
  }) async =>
      true;

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OSK Pedagogy 3.0 — 22 Modules Mastery, Alignment & Practical Examples',
      () {
    test(
        '1. Wszystkie 22 działy tematyczne (0..21) są w 100% pokryte i poprawnie przypięte do 22 modułów',
        () {
      const List<OskModule> modules = OskCourseCurriculumCatalog.allModules;
      expect(modules.length, 22);
      expect(dashboardThematicCategories.length, 22);

      final Set<int> coveredCategoryIndices = <int>{};
      for (final OskModule module in modules) {
        expect(
          module.relatedThematicCategoryIndices,
          isNotEmpty,
          reason:
              'Moduł ${module.moduleNumber} musi mieć powiązane działy pytań',
        );
        for (final int idx in module.relatedThematicCategoryIndices) {
          expect(idx, inInclusiveRange(0, 21));
          coveredCategoryIndices.add(idx);
        }
      }

      // Żaden z 22 działów (0..21) nie może być sierotą bez wykładu:
      expect(
        coveredCategoryIndices.length,
        22,
        reason:
            'Brakujące działy w mapowaniu modułów: ${Set<int>.from(List<int>.generate(22, (int i) => i)).difference(coveredCategoryIndices)}',
      );

      // Krytyczne weryfikacje merytoryczne (naprawa dawnego przesunięcia indeksów):
      expect(
        modules[3].relatedThematicCategoryIndices, // M04 Znaki ostrzegawcze
        contains(0),
      );
      expect(
        modules[4].relatedThematicCategoryIndices, // M05 Znaki zakazu
        contains(1),
      );
      expect(
        modules[10].relatedThematicCategoryIndices, // M11 Prędkość i hamowanie
        contains(8),
      );
      expect(
        modules[11].relatedThematicCategoryIndices, // M12 Wyprzedzanie
        contains(9),
      );
      expect(
        modules[14].relatedThematicCategoryIndices, // M15 Piesi i rowerzyści
        contains(11),
      );
      expect(
        modules[17].relatedThematicCategoryIndices, // M18 Światła zewnętrzne
        contains(13),
      );
      expect(
        modules[20].relatedThematicCategoryIndices, // M21 Pierwsza pomoc
        containsAll(<int>[19, 20]),
      );
      expect(
        modules[21].relatedThematicCategoryIndices, // M22 Dokumenty, alkohol
        containsAll(<int>[16, 18]),
      );
    });

    test(
        '2. 100% slajdów (231/231) we wszystkich 4 blokach ma inlineCheck, comparisonRows i praktyczny przykład',
        () {
      const List<OskModule> modules = OskCourseCurriculumCatalog.allModules;
      int totalSlides = 0;

      for (final OskModule module in modules) {
        for (final OskLessonSlide slide in module.slides) {
          totalSlides++;
          expect(
            slide.inlineCheck,
            isNotNull,
            reason: 'Slajd ${slide.id} nie ma mikro-pytania inlineCheck',
          );
          expect(
            slide.comparisonRows,
            isNotEmpty,
            reason:
                'Slajd ${slide.id} nie ma tabeli porównawczej Wolno vs Zabronione',
          );
          expect(
            slide.practicalExamplePl?.trim(),
            isNotEmpty,
            reason: 'Slajd ${slide.id} nie ma praktycznego przykładu',
          );
        }
      }

      expect(totalSlides, greaterThanOrEqualTo(231));
    });

    test(
        '3. Wszystkie 22 moduły mają kompletny OskModulePedagogyPack (44 scenariusze zza kierownicy + pigułki + symulatory)',
        () {
      int totalScenarios = 0;
      for (int m = 1; m <= 22; m++) {
        final OskModulePedagogyPack? pack =
            OskModulePedagogyBoosterCatalog.forModule(m);
        expect(pack, isNotNull, reason: 'Brak pakietu dydaktycznego dla M$m');
        expect(pack!.simpleMentalModelPl.length, greaterThan(80));
        expect(pack.quickFacts.length, greaterThanOrEqualTo(4));
        expect(pack.practicalScenarios.length, 2);
        expect(pack.interactiveLab.routePath.startsWith('/'), isTrue);

        for (final OskPracticalRoadScenario sc in pack.practicalScenarios) {
          totalScenarios++;
          expect(sc.cockpitSituationPl.trim(), isNotEmpty);
          expect(sc.decisionPromptPl.trim(), isNotEmpty);
          expect(sc.amateurMistakePl.trim(), isNotEmpty);
          expect(sc.proDriverStepsPl.length, greaterThanOrEqualTo(3));
          expect(sc.whyItWorksPl.trim(), isNotEmpty);
        }
      }
      expect(totalScenarios, 44);
    });

    test(
        '4. Silnik dopasowania pytań trafnie łączy pytanie ze slajdem wykładu i generuje kroki sokratejskie',
        () {
      const QuestionModel sampleRkoQuestion = QuestionModel(
        lp: 1,
        id: 9001,
        questionText: <String, String>{
          'pl':
              'Czy masz obowiązek rozpocząć RKO u osoby dorosłej w stosunku 30 uciśnięć do 2 oddechów?',
        },
        answers: <String, List<String>>{},
        correctAnswer: 'Tak',
        mediaFileName: '',
        mediaType: MediaType.none,
        points: 3,
        licenseCategories: <String>['B'],
        thematicCategory: 'Pierwsza pomoc',
        explanationPl:
            'U dorosłego stosuje się sekwencję 30 uciśnięć klatki piersiowej i 2 wdechów ratowniczych w tempie 100–120/min.',
      );

      final OskMatchedLectureReference? matched =
          OskModulePedagogyBoosterCatalog.findBestSlideForQuestion(
        sampleRkoQuestion,
        preferredThematicCategoryIndex: 20,
      );
      expect(matched, isNotNull);
      expect(matched!.module.moduleNumber, 21);

      final List<String> socratic =
          OskModulePedagogyBoosterCatalog.buildSocraticThinkingSteps(
        sampleRkoQuestion,
      );
      expect(socratic.length, greaterThanOrEqualTo(2));
      expect(socratic.join(' '), contains('masz obowiązek'));
    });

    testWidgets(
        '5. OskLecturePlayerScreen renderuje Model Myślowy na Slajdzie 1, skanowalne kroki, Pigułkę i Warsztat Praktyczny na końcu modułu',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskCourseRepository repo = OskCourseRepository.detached(
        curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
      );
      await repo.ensureInitialized(prefs: prefs);
      final OskStudyTimerService timer = OskStudyTimerService(repository: repo);
      addTearDown(timer.dispose);

      final OskModule module03 = OskCourseCurriculumCatalog.allModules[2];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskLecturePlayerScreen(
              module: module03,
              repository: repo,
              timerService: timer,
              ttsService: QuestionTtsService.withBackend(_NoopTtsBackend()),
              autoStartTimer: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Slajd 1 prezentuje prosty Model Myślowy oraz 3-krokowe skanowalne akapity:
      expect(
        find.byKey(const Key('osk_module_mental_model_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('osk_lecture_scannable_steps')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('osk_lecture_cheatsheet_chip')),
        findsOneWidget,
      );

      // Otwarcie Pigułki Modułu 1-Click:
      await tester.tap(find.byKey(const Key('osk_lecture_cheatsheet_chip')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('osk_module_cheatsheet_sheet')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Zamknij ściągę modułu'));
      await tester.pumpAndSettle();

      // Przeskocz na ostatni slajd modułu i sprawdź Warsztat Praktyczny ze scenariuszem z drogi:
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskLecturePlayerScreen(
              module: module03,
              initialSlideIndex: module03.slides.length - 1,
              repository: repo,
              timerService: timer,
              ttsService: QuestionTtsService.withBackend(_NoopTtsBackend()),
              autoStartTimer: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_module_practical_workshop_card')),
        findsOneWidget,
      );
      final Finder revealBtn =
          find.byKey(const Key('osk_reveal_scenario_solution_m03_sc1'));
      await tester.ensureVisible(revealBtn);
      await tester.tap(revealBtn);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Prawidłowy odruch kierowcy (3 kroki):'),
        findsOneWidget,
      );
    });
  });
}
