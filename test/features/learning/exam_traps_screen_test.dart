import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('Top 100 Pułapek Egzaminacyjnych WORD', () {
    test(
        'selectTop100ExamTraps selects exactly 100 3-point questions covering all 4 trap pillars',
        () async {
      await QuestionRepository.instance.ensureInitialized();

      for (final license in const ['A', 'B', 'C', 'D', 'T']) {
        final questions =
            QuestionRepository.instance.getAllQuestionsForLicense(license);
        final traps = selectTop100ExamTraps(questions);

        expect(traps, hasLength(100), reason: 'License $license trap count');
        expect(traps.map((e) => e.question.id).toSet(), hasLength(100));
        expect(
          traps.every((e) => e.question.points == 3 || e.question.points == 2),
          isTrue,
        );
        expect(traps.every((e) => e.trapReason.trim().isNotEmpty), isTrue);

        final types = traps.map((e) => e.trapType).toSet();
        expect(types, contains(ExamTrapType.tramAndBrokenPriority));
        expect(types, contains(ExamTrapType.policeAndSignals));
        expect(types, contains(ExamTrapType.doubleNegationYesNo));
        if (license == 'B') {
          expect(types, contains(ExamTrapType.prohibitionWithPlate));
        }
      }
    });

    testWidgets(
        'ExamTrapSolverScreen displays ⚠️ Pułapka WORD (3 pkt) badge and highlights trap explanation after answer',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late List<ExamTrapEntry> noMediaTraps;
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        final bQuestions = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .where((q) => q.mediaType == MediaType.none && q.points == 3);
        noMediaTraps = selectTop100ExamTraps(bQuestions, limit: 10);
      });

      final targetEntry = noMediaTraps.first;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ExamTrapSolverScreen(
            entries: noMediaTraps,
            initialIndex: 0,
            licenseCode: 'B',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(Key('exam_trap_badge_${targetEntry.question.id}')),
        findsOneWidget,
      );
      expect(find.text('⚠️ Pułapka WORD (3 pkt)'), findsOneWidget);
      expect(find.byKey(const Key('exam_trap_highlight_box')), findsNothing);

      final String tapKey =
          targetEntry.question.isYesNo ? 'yes_no_option_2' : 'abc_option_1';
      await tester.ensureVisible(find.byKey(Key(tapKey)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(tapKey)));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('exam_trap_highlight_box')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam_trap_highlight_box')), findsOneWidget);
      expect(find.text('Na czym polega podchwytliwość:'), findsOneWidget);
      expect(find.text(targetEntry.trapReason), findsOneWidget);
    });

    testWidgets(
        'DashboardScreen and Kategorie (Nauka) both open ExamTrapsScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Wejście z DashboardScreen
      await tester.ensureVisible(
        find.byKey(const Key('dashboard_exam_traps_card')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_exam_traps_card')));
      await tester.pumpAndSettle();

      expect(find.byType(ExamTrapsScreen), findsOneWidget);
      expect(find.text('Top 100 Pułapek WORD'), findsOneWidget);
      expect(find.text('Rozpocznij trening pułapek (100)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);

      // 2. Wejście z zakładki Nauka (Kategorie)
      final navBar = find.byType(NavigationBar);
      await tester.tap(find.descendant(of: navBar, matching: find.text('Nauka')));
      await tester.pumpAndSettle();
      expect(find.byType(Kategorie), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('kategorie_exam_traps_banner')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('kategorie_exam_traps_banner')));
      await tester.pumpAndSettle();

      expect(find.byType(ExamTrapsScreen), findsOneWidget);
    });
  });
}
