import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/screens/exam_center_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/listyTestow.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/testQuestion.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('WordExamGenerator', () {
    test(
      'generates statutory 32-question (20 basic + 12 specialized, 74 pts) sheets for all categories A, B, C, D, T',
      () async {
        await QuestionRepository.instance.ensureInitialized();
        final generator = WordExamGenerator.instance;

        for (final category in LicenseCategory.values) {
          final sheet = await generator.generateExam(
            category: category,
            random: math.Random(100 + category.legacyIndex),
          );

          expect(sheet.category, category);
          expect(sheet.totalQuestions, 32);
          expect(sheet.basicQuestions, hasLength(20));
          expect(sheet.specializedQuestions, hasLength(12));
          expect(sheet.questions, hasLength(32));
          expect(sheet.questionIds.toSet(), hasLength(32));
          expect(sheet.basicMaxPoints, 46);
          expect(sheet.specializedMaxPoints, 28);
          expect(sheet.maxPoints, 74);
          expect(sheet.passingScore, 68);
          expect(sheet.isStatutoryCompliant, isTrue);

          // Pierwsze 20 pytań to część podstawowa (Tak/Nie: 10×3, 6×2, 4×1).
          expect(sheet.basicPointDistribution, equals({3: 10, 2: 6, 1: 4}));
          for (int i = 0; i < 20; i++) {
            expect(sheet.questions[i].isYesNo, isTrue);
          }

          // Kolejne 12 pytań to część specjalistyczna (A/B/C: 6×3, 4×2, 2×1).
          expect(
            sheet.specializedPointDistribution,
            equals({3: 6, 2: 4, 1: 2}),
          );
          for (int i = 20; i < 32; i++) {
            expect(sheet.questions[i].isYesNo, isFalse);
          }

          // Wszystkie wiersze `lp` mapują się z powrotem na tę samą kategorię.
          for (final rowIndex in sheet.rowIndices) {
            final q = QuestionRepository.instance.getQuestionByCsvRow(rowIndex);
            expect(q, isNotNull);
            expect(
              q!.licenseCategories.map((c) => c.trim().toUpperCase()),
              contains(category.code),
            );
          }

          // Kolejność punktów w części podstawowej jest wymieszana jak w WORD.
          final basicPointsSequence =
              sheet.basicQuestions.map((q) => q.points).toSet();
          expect(basicPointsSequence, equals(<int>{1, 2, 3}));
        }
      },
    );

    test('is reproducible per seed and draws distinct sets across seeds', () async {
      await QuestionRepository.instance.ensureInitialized();
      final generator = WordExamGenerator.instance;

      final sheetA1 = await generator.generateExam(
        category: LicenseCategory.b,
        random: math.Random(7),
      );
      final sheetA2 = await generator.generateExam(
        category: LicenseCategory.b,
        random: math.Random(7),
      );
      final sheetB = await generator.generateExam(
        category: LicenseCategory.b,
        random: math.Random(99),
      );

      expect(sheetA1.questionIds, equals(sheetA2.questionIds));
      expect(sheetA1.questionIds, isNot(equals(sheetB.questionIds)));
    });

    test(
      'excludeQuestionIds avoids previous sheet while strictly preserving point quotas when pool is tight',
      () async {
        await QuestionRepository.instance.ensureInitialized();
        final generator = WordExamGenerator.instance;

        // Kategoria A ma tylko 9 pytań specjalistycznych za 2 pkt (potrzebne 4).
        // Po wykluczeniu wszystkich 9 pytań za 2 pkt generator musi bezpiecznie
        // dopełnić brakujące sloty z tej samej wagi 2 pkt zamiast łamać rozkład 6/4/2.
        final categoryAQuestions =
            QuestionRepository.instance.getAllQuestionsForLicense('A');
        final allSpec2PtIds = categoryAQuestions
            .where((q) => !q.isYesNo && q.points == 2)
            .map((q) => q.id)
            .toSet();
        expect(allSpec2PtIds.length, greaterThanOrEqualTo(4));

        final firstSheet = await generator.generateExam(
          category: LicenseCategory.a,
          random: math.Random(1),
        );
        final secondSheet = await generator.generateExam(
          category: LicenseCategory.a,
          excludeQuestionIds: {
            ...firstSheet.questionIds,
            ...allSpec2PtIds,
          },
          random: math.Random(2),
        );

        expect(secondSheet.isStatutoryCompliant, isTrue);
        expect(secondSheet.maxPoints, 74);
        expect(secondSheet.specializedPointDistribution[2], 4);
      },
    );

    test('filters mixed pool by category and evaluates statutory passing threshold 68/74', () {
      expect(WordExamGenerator.isPassingScore(67), isFalse);
      expect(WordExamGenerator.isPassingScore(68), isTrue);
      expect(WordExamGenerator.isPassingScore(74), isTrue);

      QuestionModel buildQuestion({
        required int id,
        required bool yesNo,
        required int points,
        required List<String> categories,
      }) {
        return QuestionModel(
          lp: id,
          id: id,
          questionText: {'pl': 'Pytanie $id'},
          answers: yesNo ? const {} : const {'pl': ['A1', 'B1', 'C1']},
          correctAnswer: yesNo ? 'Tak' : 'A',
          mediaFileName: '',
          mediaType: MediaType.none,
          licenseCategories: categories,
          points: points,
          thematicCategory: 'Test',
          explanationPl: 'Wyjaśnienie',
        );
      }

      final mixedPool = <QuestionModel>[
        for (int i = 1; i <= 10; i++)
          buildQuestion(id: i, yesNo: true, points: 3, categories: ['T']),
        for (int i = 11; i <= 16; i++)
          buildQuestion(id: i, yesNo: true, points: 2, categories: ['T']),
        for (int i = 17; i <= 20; i++)
          buildQuestion(id: i, yesNo: true, points: 1, categories: ['T']),
        for (int i = 21; i <= 26; i++)
          buildQuestion(id: i, yesNo: false, points: 3, categories: ['T']),
        for (int i = 27; i <= 30; i++)
          buildQuestion(id: i, yesNo: false, points: 2, categories: ['T']),
        for (int i = 31; i <= 32; i++)
          buildQuestion(id: i, yesNo: false, points: 1, categories: ['T']),
        // Szum z kategorii B, który musi zostać odfiltrowany przy generowaniu T.
        for (int i = 100; i <= 140; i++)
          buildQuestion(id: i, yesNo: true, points: 3, categories: ['B']),
      ];

      final sheet = WordExamGenerator.instance.generateFromPool(
        mixedPool,
        category: LicenseCategory.t,
        random: math.Random(12),
      );

      expect(sheet.isStatutoryCompliant, isTrue);
      expect(sheet.questionIds.every((id) => id <= 32), isTrue);
    });

    test(
      'generates Szybki Sprint (10 questions = 6 basic + 4 specialized, 25 pts, pass 23/25 >= 92%) for all categories A, B, C, D, T',
      () async {
        await QuestionRepository.instance.ensureInitialized();
        final generator = WordExamGenerator.instance;

        expect(
          WordExamGenerator.isPercentagePassing(score: 67, maxPoints: 74),
          isFalse,
        );
        expect(
          WordExamGenerator.isPercentagePassing(score: 68, maxPoints: 74),
          isTrue,
        );
        expect(
          WordExamGenerator.isPercentagePassing(score: 22, maxPoints: 25),
          isFalse,
        );
        expect(
          WordExamGenerator.isPercentagePassing(score: 23, maxPoints: 25),
          isTrue,
        );

        for (final category in LicenseCategory.values) {
          final sheet = await generator.generateSprintExam(
            category: category,
            random: math.Random(200 + category.legacyIndex),
          );

          expect(sheet.format, ExamFormat.sprint);
          expect(sheet.totalQuestions, 10);
          expect(sheet.basicQuestions, hasLength(6));
          expect(sheet.specializedQuestions, hasLength(4));
          expect(sheet.questionIds.toSet(), hasLength(10));
          expect(sheet.maxPoints, 25);
          expect(sheet.passingScore, 23);
          expect(sheet.isSprintCompliant, isTrue);

          for (int i = 0; i < 6; i++) {
            expect(sheet.questions[i].isYesNo, isTrue);
          }
          for (int i = 6; i < 10; i++) {
            expect(sheet.questions[i].isYesNo, isFalse);
          }
        }
      },
    );

    test('generates Sudden Death shuffled question deck scoped to license category',
        () async {
      await QuestionRepository.instance.ensureInitialized();
      final generator = WordExamGenerator.instance;

      final indicesA = await generator.generateSuddenDeathRowIndices(
        category: LicenseCategory.a,
        random: math.Random(1),
      );
      final indicesA2 = await generator.generateSuddenDeathRowIndices(
        category: LicenseCategory.a,
        random: math.Random(2),
      );
      final expectedCount =
          QuestionRepository.instance.getAllQuestionsForLicense('A').length;

      expect(indicesA, hasLength(expectedCount));
      expect(indicesA.toSet(), hasLength(expectedCount));
      expect(indicesA, isNot(equals(indicesA2)));
    });
  });

  group('ExamCenterScreen (Testy)', () {
    testWidgets(
      'displays primary random WORD exam mode alongside Zestawy Treningowe 1-40 and launches both flows',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_completed': true,
          'kategoriaIndex': LicenseCategory.c.legacyIndex,
          'jezykIndex': AppLanguage.pl.legacyIndex,
          'test_result_kat_${LicenseCategory.c.legacyIndex}_index_-1':
              jsonEncode({'score': 71, 'maxPoints': 74}),
          'test_result_kat_${LicenseCategory.c.legacyIndex}_index_0':
              jsonEncode({'score': 69, 'maxPoints': 74}),
          'test_result_kat_${LicenseCategory.c.legacyIndex}_index_1':
              jsonEncode({'score': 62, 'maxPoints': 74}),
        });

        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              appRouterProvider.overrideWith(
                (ref) => createAppRouter(ref, initialLocation: '/exam'),
              ),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ExamCenterScreen), findsOneWidget);

        // Główny tryb losowy WORD + ostatni zapisany wynik losowy.
        expect(
          find.text('Symulacja Egzaminu Państwowego WORD (Losowy Arkusz)'),
          findsOneWidget,
        );
        expect(find.text('TRYB GŁÓWNY • KAT. C'), findsOneWidget);
        expect(find.text('20 Tak/Nie (10×3, 6×2, 4×1 pkt)'), findsOneWidget);
        expect(find.text('12 A/B/C (6×3, 4×2, 2×1 pkt)'), findsOneWidget);
        expect(
          find.text('Ostatni losowy wynik: 71 / 74 pkt • Zdany'),
          findsOneWidget,
        );

        // Przełącznik trybów przed startem egzaminu.
        expect(
          find.text('Tryb Państwowy (Czysty WORD)'),
          findsOneWidget,
        );
        expect(find.text('Tryb Treningowy Egzaminu'), findsOneWidget);

        // Sekcja 40 predefiniowanych arkuszy treningowych z lib/listyTestow.dart.
        await tester.scrollUntilVisible(
          find.byKey(const Key('training_sets_section_header')),
          300,
          maxScrolls: 60,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Zestawy Treningowe 1–40'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('training_set_card_0')),
          300,
          maxScrolls: 60,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Zestaw 1'), findsOneWidget);
        expect(find.text('69 / 74 pkt'), findsOneWidget);
        expect(find.text('Zdany'), findsOneWidget);
        expect(find.text('Zestaw 2'), findsOneWidget);
        expect(find.text('62 / 74 pkt'), findsOneWidget);
        expect(find.text('Do poprawy'), findsOneWidget);

        // Uruchomienie predefiniowanego Zestawu 1 (z tabelaC[0]).
        await tester.tap(find.byKey(const Key('training_set_card_0')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final setQuestion =
            tester.widget<TestQuestion>(find.byType(TestQuestion));
        expect(setQuestion.indexTestu, 0);
        expect(setQuestion.examMode, ExamSimulationMode.officialWord);
        expect(
          setQuestion.kategoriaPrawaJazdy,
          LicenseCategory.c.legacyIndex,
        );
        expect(setQuestion.index, equals(listy().tabelaC[0]));

        Navigator.of(tester.element(find.byType(TestQuestion))).pop();
        await tester.pumpAndSettle();

        // Przełączenie na Tryb Treningowy Egzaminu przed uruchomieniem losowego WORD.
        await tester.scrollUntilVisible(
          find.byKey(const Key('exam_mode_training_option')),
          -250,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('exam_mode_training_option')));
        await tester.pumpAndSettle();

        // Uruchomienie głównego trybu losowego WORD dla kategorii C.
        await tester.scrollUntilVisible(
          find.byKey(const Key('word_random_exam_start_button')),
          200,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('word_random_exam_start_button')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final randomQuestion =
            tester.widget<TestQuestion>(find.byType(TestQuestion));
        expect(randomQuestion.indexTestu, -1);
        expect(randomQuestion.examMode, ExamSimulationMode.training);
        expect(
          randomQuestion.kategoriaPrawaJazdy,
          LicenseCategory.c.legacyIndex,
        );
        expect(randomQuestion.index, hasLength(32));
        expect(randomQuestion.index.toSet(), hasLength(32));

        int basic3 = 0, basic2 = 0, basic1 = 0;
        int spec3 = 0, spec2 = 0, spec1 = 0;
        for (int i = 0; i < randomQuestion.index.length; i++) {
          final q = QuestionRepository.instance
              .getQuestionByCsvRow(randomQuestion.index[i]);
          expect(q, isNotNull);
          expect(q!.licenseCategories, contains('C'));
          if (i < 20) {
            expect(q.isYesNo, isTrue);
            if (q.points == 3) basic3++;
            if (q.points == 2) basic2++;
            if (q.points == 1) basic1++;
          } else {
            expect(q.isYesNo, isFalse);
            if (q.points == 3) spec3++;
            if (q.points == 2) spec2++;
            if (q.points == 1) spec1++;
          }
        }
        expect([basic3, basic2, basic1], equals([10, 6, 4]));
        expect([spec3, spec2, spec1], equals([6, 4, 2]));

        Navigator.of(tester.element(find.byType(TestQuestion))).pop();
        await tester.pumpAndSettle();
      },
    );
  });
}
