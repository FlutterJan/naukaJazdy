import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_admin_student_detail_drawer.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    await QuestionRepository.instance.ensureInitialized();
    await RoadSignRepository.instance.ensureInitialized();
  });

  setUp(() async {
    await prefs.clear();
    GamificationService.instance.resetCache();
  });

  Widget wrapWithApp(Widget child) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: child,
      ),
    );
  }

  group('WordExamGenerator - ExamDifficultyMode.hardcoreWordStress', () {
    test('zachowuje w 100% oficjalną strukturę państwową (32 pyt. / 74 pkt, próg 68)',
        () {
      final generator = WordExamGenerator(random: math.Random(17));
      final sheet = generator.generateExamSync(
        category: LicenseCategory.b,
        difficultyMode: ExamDifficultyMode.hardcoreWordStress,
        prefs: prefs,
      );

      expect(sheet.difficultyMode, ExamDifficultyMode.hardcoreWordStress);
      expect(sheet.format, ExamFormat.fullWord);
      expect(sheet.isStatutoryCompliant, isTrue);
      expect(sheet.totalQuestions, 32);
      expect(sheet.basicQuestions.length, 20);
      expect(sheet.specializedQuestions.length, 12);
      expect(sheet.maxPoints, 74);
      expect(sheet.passingScore, 68);
      expect(sheet.basicPointDistribution, <int, int>{3: 10, 2: 6, 1: 4});
      expect(sheet.specializedPointDistribution, <int, int>{3: 6, 2: 4, 1: 2});
    });

    test(
        'priorytetyzuje błędy/ostatnią sekundę, a następnie Top 100 Pułapek WORD oraz skrzyżowania/tramwaje',
        () {
      final List<QuestionModel> pool =
          QuestionRepository.instance.getAllQuestionsForLicense('B');
      final QuestionModel basic3Mistake = pool.firstWhere(
        (q) => q.isYesNo && q.points == 3,
      );
      final QuestionModel spec3LastSecond = pool.firstWhere(
        (q) => !q.isYesNo && q.points == 3,
      );
      final Set<int> mistakeOrLastSecond = <int>{
        basic3Mistake.id,
        spec3LastSecond.id,
      };
      final Set<int> topTraps = selectTop100ExamTraps(pool)
          .map((e) => e.question.id)
          .toSet();

      final generator = WordExamGenerator(random: math.Random(99));
      final sheet = generator.generateFromPool(
        pool,
        category: LicenseCategory.b,
        difficultyMode: ExamDifficultyMode.hardcoreWordStress,
        mistakeOrLastSecondIds: mistakeOrLastSecond,
        top100TrapIds: topTraps,
      );

      expect(sheet.isStatutoryCompliant, isTrue);
      final Set<int> selectedIds = sheet.questionIds.toSet();
      expect(selectedIds.contains(basic3Mistake.id), isTrue);
      expect(selectedIds.contains(spec3LastSecond.id), isTrue);

      final int highPriorityOrTrapCount = sheet.questions.where((q) {
        return mistakeOrLastSecond.contains(q.id) ||
            topTraps.contains(q.id) ||
            WordExamGenerator.isIntersectionOrTramQuestion(q);
      }).length;
      expect(highPriorityOrTrapCount, greaterThanOrEqualTo(18));
    });

    test('WordExamStressStore zapisuje odpowiedzi z ostatniej sekundy i wyniki',
        () async {
      await WordExamStressStore.recordLastSecondAnswer(
        prefs,
        licenseCode: 'B',
        questionId: 404,
      );
      await WordExamStressStore.saveHardcoreStressResult(
        prefs,
        licenseIndex: LicenseCategory.b.legacyIndex,
        score: 70,
        maxPoints: 74,
      );

      expect(
        WordExamStressStore.readLastSecondQuestionIds(prefs, 'B'),
        contains(404),
      );
      final last = WordExamStressStore.readHardcoreStressLastResult(
        prefs,
        LicenseCategory.b.legacyIndex,
      );
      expect(last?.score, 70);
      expect(last?.maxPoints, 74);
      expect(
        WordExamStressStore.readHardcoreStressBestScore(
          prefs,
          LicenseCategory.b.legacyIndex,
        ),
        70,
      );
    });
  });

  group('Odznaka Odporny na Stres WORD i Panel OSK', () {
    test('odblokowanie odznaki pojawia się w GamificationService.buildSnapshot',
        () async {
      final bool unlocked = await GamificationService.instance
          .unlockWordStressResistantBadge(prefs: prefs);
      expect(unlocked, isTrue);
      expect(
        GamificationService.instance.isWordStressResistantUnlocked,
        isTrue,
      );

      final snapshot = GamificationService.instance.buildSnapshot(
        licenseCategory: LicenseCategory.b,
        dailyGoal: DailyStudyGoal.regular,
        prefs: prefs,
      );
      final badge = snapshot.achievements.firstWhere(
        (b) => b.id == AchievementId.wordStressResistant,
      );
      expect(badge.isUnlocked, isTrue);
      expect(badge.titleKey, 'Odporny na Stres WORD');
    });

    testWidgets(
        'OskAdminStudentDetailDrawer pokazuje odznakę 🛡️ Odporny na Stres WORD dla instruktora',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final student = OskAdminStudentRecord(
        id: 'stu_stress_1',
        fullName: 'Jan Kowalski',
        pkkNumber: '12345678901234567890',
        phone: '+48 600 100 200',
        email: 'jan@example.com',
        languageCode: 'PL',
        category: 'B',
        groupName: 'Grupa A',
        completedModules: 15,
        studyHoursCompleted: 30.0,
        internalExamScore: 71,
        internalExamAttempts: 1,
        lastActivityDaysAgo: 0,
        weakestTopic: 'Skrzyżowania',
        assignedInstructor: 'Marek Nowak',
        enrolledAt: DateTime(2026, 10, 1),
        wordStressResistantBadge: true,
      );

      const school = OskAdminSchoolProfile(
        schoolCode: 'OSK-DEMO-1',
        schoolName: 'OSK Wzorcowy',
        registryNumber: '00123456',
        city: 'Warszawa',
        address: 'ul. Marszałkowska 1',
        leadInstructorName: 'Marek Nowak',
        wordCenterName: 'WORD Warszawa Odlewnicza',
      );

      await tester.pumpWidget(
        wrapWithApp(
          Scaffold(
            body: OskAdminStudentDetailDrawer(
              student: student,
              school: school,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_student_word_stress_badge')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Odporny na Stres WORD'),
        findsOneWidget,
      );
    });
  });

  group('ExamHubScreen & ExamQuestionScreen - Hardcore WORD Stress UI', () {
    testWidgets('ExamHubScreen wyświetla kartę Trybu Stresu Egzaminacyjnego WORD',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithApp(const ExamHubScreen()));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('exam_hub_hardcore_stress_card')),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Tryb stresu egzaminacyjnego WORD (Najtrudniejszy zestaw 32 pytań)',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('exam_hub_hardcore_stress_start_button')),
        findsOneWidget,
      );
    });

    testWidgets(
        'ExamQuestionScreen blokuje podgląd odpowiedzi, tyka w ostatnich 5s i pozwala wyciszyć',
        (WidgetTester tester) async {
      final List<QuestionModel> pool =
          QuestionRepository.instance.getAllQuestionsForLicense('B');
      final QuestionModel basicTextQuestion = pool.firstWhere(
        (q) => q.isYesNo && q.mediaType == MediaType.none,
      );

      int tickSounds = 0;

      await tester.pumpWidget(
        wrapWithApp(
          ExamQuestionScreen(
            kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
            index: <int>[basicTextQuestion.lp],
            akutlanyIndexPyt: 0,
            indexTestu: -1,
            currentScore: 0,
            examMode: ExamSimulationMode.training,
            examFormat: ExamFormat.fullWord,
            difficultyMode: ExamDifficultyMode.hardcoreWordStress,
            tickDuration: const Duration(milliseconds: 50),
            onStressTickSound: () => tickSounds++,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.byKey(const Key('hardcore_stress_mode_badge')),
        findsOneWidget,
      );
      expect(find.text('Tryb Treningowy'), findsNothing);
      expect(find.text('Sprawdź odpowiedź'), findsNothing);

      // Przejście przez fazę czytania (15 tików po 50 ms) do fazy odpowiedzi (15 s -> spadek do <= 5 s).
      await tester.pump(const Duration(milliseconds: 50 * 26));
      await tester.pump();

      expect(
        find.byKey(const Key('hardcore_stress_critical_warning')),
        findsOneWidget,
      );
      expect(tickSounds, greaterThan(0));

      final int soundsBeforeMute = tickSounds;
      await tester.tap(find.byKey(const Key('hardcore_stress_mute_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tickSounds, soundsBeforeMute);
    });

    testWidgets(
        'respektuje disableAnimations na zegarze w ostatnich 5s oraz używa poprawnego TweenAnimationBuilder',
        (WidgetTester tester) async {
      final List<QuestionModel> pool =
          QuestionRepository.instance.getAllQuestionsForLicense('B');
      final QuestionModel basicTextQuestion = pool.firstWhere(
        (q) => q.isYesNo && q.mediaType == MediaType.none,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: wrapWithApp(
            ExamQuestionScreen(
              kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
              index: <int>[basicTextQuestion.lp],
              akutlanyIndexPyt: 0,
              indexTestu: -1,
              currentScore: 0,
              examMode: ExamSimulationMode.training,
              examFormat: ExamFormat.fullWord,
              difficultyMode: ExamDifficultyMode.hardcoreWordStress,
              tickDuration: const Duration(milliseconds: 50),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Przejście do ostatnich <= 5s w fazie odpowiedzi.
      await tester.pump(const Duration(milliseconds: 50 * 26));
      await tester.pump();

      final Finder pulseFinder =
          find.byKey(const Key('exam_timer_pulse_container'));
      expect(pulseFinder, findsOneWidget);
      final Opacity capsuleOpacity = tester.widget<Opacity>(
        find.descendant(of: pulseFinder, matching: find.byType(Opacity)).first,
      );
      expect(capsuleOpacity.opacity, 1.0);

      final Finder warningFinder =
          find.byKey(const Key('hardcore_stress_critical_warning'));
      expect(warningFinder, findsOneWidget);
      final Opacity warningOpacity = tester.widget<Opacity>(
        find.ancestor(of: warningFinder, matching: find.byType(Opacity)).first,
      );
      expect(warningOpacity.opacity, 1.0);

      final Finder progressBar =
          find.byKey(const Key('exam_timer_progress_bar'));
      expect(progressBar, findsOneWidget);

      final TweenAnimationBuilder<double> progressTween =
          tester.widget<TweenAnimationBuilder<double>>(
        find
            .ancestor(
              of: progressBar,
              matching: find.byType(TweenAnimationBuilder<double>),
            )
            .first,
      );
      expect(progressTween.duration, Duration.zero);
      expect(progressTween.curve, Curves.easeOutCubic);
      expect(progressTween.tween.begin, isNull);

      final TweenAnimationBuilder<Color?> colorTween =
          tester.widget<TweenAnimationBuilder<Color?>>(
        find
            .ancestor(
              of: progressBar,
              matching: find.byType(TweenAnimationBuilder<Color?>),
            )
            .first,
      );
      expect(colorTween.duration, Duration.zero);
      expect(colorTween.curve, Curves.easeOutCubic);
      expect(colorTween.tween.begin, isNull);
    });
  });
}
