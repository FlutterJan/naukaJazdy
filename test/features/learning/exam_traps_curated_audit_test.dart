import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('PROMPT 86: Kuratorowany Audyt Top 100 Pułapek WORD', () {
    test(
        'selectTop100ExamTraps dobiera 100 pytań 3- i 2-pkt obejmujących wszystkie 8 WordTrapCategory dla A/B/C/D/T',
        () async {
      await QuestionRepository.instance.ensureInitialized();

      for (final license in const ['A', 'B', 'C', 'D', 'T']) {
        final questions =
            QuestionRepository.instance.getAllQuestionsForLicense(license);
        final traps = selectTop100ExamTraps(questions);

        expect(traps, hasLength(100), reason: 'Licencja $license');
        expect(traps.map((e) => e.question.id).toSet(), hasLength(100));
        expect(
          traps.every((e) => e.question.points == 3 || e.question.points == 2),
          isTrue,
          reason: 'Wszystkie pułapki muszą mieć 3 lub 2 pkt ($license)',
        );
        expect(
          traps.every((e) => e.trapReason.trim().length >= 40),
          isTrue,
          reason: 'Każda pułapka ma pełne merytoryczne omówienie ($license)',
        );

        final categories = traps.map((e) => e.wordTrapCategory).toSet();
        expect(
          categories,
          containsAll(WordTrapCategory.values),
          reason: 'Wszystkie 8 kategorii WORD muszą być pokryte ($license)',
        );

        final hardest32 = selectHardest32ExamTraps(traps);
        expect(hardest32, hasLength(32));
        expect(hardest32.map((e) => e.question.id).toSet(), hasLength(32));
        expect(
          hardest32.map((e) => e.wordTrapCategory).toSet(),
          containsAll(WordTrapCategory.values),
        );
      }
    });

    testWidgets(
        'ExamTrapsScreen wspiera 8 filtrów WordTrapCategory, licznik Opanowane Pułapki z bramką OSK i tryb Egzamin 32 pytań',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final bQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense('B');
      final traps = selectTop100ExamTraps(bQuestions);

      // Zapisujemy 3 opanowane pułapki w ProgressRepository.
      await tester.runAsync(() async {
        for (int i = 0; i < 3; i++) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: traps[i].question.id,
            isCorrect: true,
          );
        }
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExamTrapsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Licznik opanowanych pułapek i status bramki Przepustka do Auta.
      expect(
        find.byKey(const Key('exam_traps_mastered_counter')),
        findsOneWidget,
      );
      expect(find.text('Opanowane Pułapki: 3 / 100'), findsOneWidget);
      expect(find.byKey(const Key('exam_traps_osk_gate_badge')), findsOneWidget);

      // 2. Wszystkie 8 filtrów kategorii WordTrapCategory.
      expect(find.byKey(const Key('trap_filter_all')), findsOneWidget);
      for (final category in WordTrapCategory.values) {
        expect(
          find.byKey(Key('trap_filter_${category.name}')),
          findsOneWidget,
        );
      }

      // Kliknięcie filtra Zielona strzałka S-2 zawęża listę pułapek.
      final s2Count = traps
          .where((e) => e.wordTrapCategory == WordTrapCategory.greenArrowS2Stop)
          .length;
      await tester.ensureVisible(
        find.byKey(Key('trap_filter_${WordTrapCategory.greenArrowS2Stop.name}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(Key('trap_filter_${WordTrapCategory.greenArrowS2Stop.name}')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Rozpocznij trening pułapek ($s2Count)'),
        findsOneWidget,
      );

      // Powrót do "Wszystkie".
      await tester.ensureVisible(find.byKey(const Key('trap_filter_all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trap_filter_all')));
      await tester.pumpAndSettle();

      // 3. Tryb „🔥 Egzamin z Samych Pułapek (32 najtrudniejsze pytania)”.
      await tester.ensureVisible(
        find.byKey(const Key('exam_traps_32_exam_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('🔥 Egzamin z Samych Pułapek (32 najtrudniejsze pytania)'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('exam_traps_32_exam_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('exam_trap_32_challenge_screen')),
        findsOneWidget,
      );
      expect(find.text('🔥 Egzamin z Pułapek (1 / 32)'), findsOneWidget);
    });

    testWidgets(
        'OskCourseRoadmapScreen (Przepustka do Auta) używa wspólnego licznika Top 100 Pułapek',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final bQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense('B');
      final traps = selectTop100ExamTraps(bQuestions);

      await tester.runAsync(() async {
        for (int i = 0; i < 4; i++) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: traps[i].question.id,
            isCorrect: true,
          );
        }
      });

      final repo = OskCourseRepository.instance;
      await tester.runAsync(() async {
        await repo.ensureInitialized();
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskCourseRoadmapScreen(
              repository: repo,
              progressRepository: ProgressRepository.instance,
              questionRepository: QuestionRepository.instance,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_traps_progress_text')),
        findsOneWidget,
      );
      expect(find.text('4 / 100 (wymagane min. 80)'), findsOneWidget);
    });

    testWidgets(
        'ExamTrapsScreen filtr Nieopanowane, dynamiczne 2 pkt na ExamTrapBadge, podsumowanie sesji i dialog potwierdzenia w Egzaminie 32',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final bQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense('B');
      final traps = selectTop100ExamTraps(bQuestions);

      await tester.runAsync(() async {
        for (int i = 0; i < 3; i++) {
          await ProgressRepository.instance.recordQuestionAnswer(
            licenseCode: 'B',
            questionId: traps[i].question.id,
            isCorrect: true,
          );
        }
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExamTrapsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final int expectedUnmastered = traps
          .where(
            (e) =>
                ProgressRepository.instance
                    .getQuestionProgress('B', e.question.id)
                    .status !=
                QuestionStatus.correct,
          )
          .length;

      // Filtr Nieopanowane.
      expect(find.byKey(const Key('trap_filter_unmastered')), findsOneWidget);
      expect(find.text('Nieopanowane ($expectedUnmastered)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('trap_filter_unmastered')));
      await tester.pumpAndSettle();
      expect(
        find.text('Rozpocznij trening pułapek ($expectedUnmastered)'),
        findsOneWidget,
      );

      // Dynamiczna punktacja (2 pkt) i podsumowanie sesji w ExamTrapSolverScreen.
      final twoPointTrap = traps.firstWhere(
        (e) => e.question.points == 2 && e.question.mediaType.name == 'none',
        orElse: () => traps.firstWhere((e) => e.question.points == 2),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: ExamTrapSolverScreen(
              entries: [twoPointTrap],
              initialIndex: 0,
              licenseCode: 'B',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('⚠️ Pułapka WORD (2 pkt)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trap_solver_next_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trap_solver_summary_card')), findsOneWidget);

      // Dialog potwierdzenia przed zakończeniem w ExamTrap32ChallengeScreen.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: ExamTrap32ChallengeScreen(
              entries: [twoPointTrap],
              licenseCode: 'B',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('trap_32_next_or_finish_btn')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('trap_32_confirm_finish_dialog')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('trap_32_confirm_finish_btn')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('trap_32_exam_result_card')),
        findsOneWidget,
      );
    });
  });
}
