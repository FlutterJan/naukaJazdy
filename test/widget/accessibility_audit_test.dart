import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_results_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/exam/widgets/shareable_result_card.dart';
import 'package:nauka_jazdy/features/knowledge/dashboard_lights_screen.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/profile/statistics_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_list_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/shared/widgets/progress_bar.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('Accessibility (a11y Apple HIG & WCAG 2.1 AA)', () {
    testWidgets(
        'AppCard, answer buttons, road signs tiles and progress indicators expose Semantics traits',
        (tester) async {
      final SemanticsHandle semanticsHandle = tester.ensureSemantics();
      try {

      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
        AppSettingsNotifier.keyLicenseIndex: 1,
        'onboarding_completed': true,
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
      });

      // 1. AppCard & YesNoAnswerBar & AbcAnswerList Semantics (Study mode + Exam mode).
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  AppCard(
                    key: const Key('a11y_test_card'),
                    semanticLabel: 'Karta testowa',
                    semanticValue: 'Wartość testowa',
                    semanticSelected: true,
                    onTap: () {},
                    child: const Text('Treść karty'),
                  ),
                  YesNoAnswerBar(
                    selectedValue: 1,
                    correctAnswer: 'Tak',
                    mode: AnswerMode.study,
                    onSelected: (_) {},
                  ),
                  AbcAnswerList(
                    options: const ['Opcja A', 'Opcja B', 'Opcja C'],
                    selectedValue: 2,
                    correctAnswer: 'B',
                    mode: AnswerMode.exam,
                    onSelected: (_) {},
                  ),
                  const ProgressBar(progress: 0.55),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardNode = tester.getSemantics(find.byKey(const Key('a11y_test_card')));
      expect(cardNode.label, contains('Karta testowa'));
      expect(cardNode.value, contains('Wartość testowa'));

      final yesNode = tester.getSemantics(find.byKey(const ValueKey('yes_no_option_2')));
      expect(yesNode.label, 'Tak');
      expect(yesNode.value, 'Poprawna odpowiedź');

      final noNode = tester.getSemantics(find.byKey(const ValueKey('yes_no_option_1')));
      expect(noNode.label, 'Nie');
      expect(noNode.value, 'Wybrano, błędna odpowiedź');

      final abcSemanticsB = tester.getSemantics(find.text('Opcja B'));
      expect(abcSemanticsB.label, contains('B. Opcja B'));
      expect(abcSemanticsB.value, 'Wybrano');

      final progressBarNode = tester.getSemantics(find.byType(ProgressBar));
      expect(progressBarNode.label, '55%');

      // 2. RoadSignsHomeScreen category tiles Semantics.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RoadSignsHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Znaki nakazu'), findsOneWidget);

      // 3. DashboardScreen readiness gauge + DailyGoalAndStreakCard Semantics.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final gaugeNode = tester.getSemantics(
        find.byKey(const Key('dashboard_open_statistics_gauge')),
      );
      expect(gaugeNode.label, 'Szansa na zdanie egzaminu');
      expect(gaugeNode.hint, 'Otwórz szczegółowe statystyki');

      final goalRingNode = tester.getSemantics(
        find.byKey(const Key('dashboard_daily_goal_ring')),
      );
      expect(goalRingNode.label, 'Dzienny cel');

      // 4. StatisticsScreen & ExamResultsScreen circular gauges Semantics.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const StatisticsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final statsGaugeNode = tester.getSemantics(
        find.byKey(const Key('stats_readiness_gauge')),
      );
      expect(statsGaugeNode.label, 'Prawdopodobieństwo zdania egzaminu w WORD');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExamResultsScreen(
              score: 70,
              totalQuestions: 32,
              elapsedDuration: Duration(minutes: 6),
              kategoriaPrawaJazdy: 1,
              examFormat: ExamFormat.fullWord,
              results: <Map<String, dynamic>>[],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final examRingNode = tester.getSemantics(
        find.byKey(const Key('exam_result_ring_chart')),
      );
      expect(examRingNode.label, 'Wynik egzaminu');
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets(
        'all audited IconButtons and AppBackButtons have >= 44x44 pt hit targets and tooltips',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
        AppSettingsNotifier.keyLicenseIndex: 1,
        AppSettingsNotifier.keyExamDate: DateTime(2026, 12, 1).toIso8601String(),
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
      });

      void verifyIconTargetsAndTooltips(String screenName) {
        final iconButtons = tester.widgetList<IconButton>(find.byType(IconButton));
        for (final btn in iconButtons) {
          expect(
            btn.tooltip,
            allOf(isNotNull, isNotEmpty),
            reason: 'IconButton on $screenName missing tooltip',
          );
        }
        final elements = find.byType(IconButton).evaluate();
        for (final el in elements) {
          final size = el.size!;
          expect(
            size.width,
            greaterThanOrEqualTo(44.0),
            reason: 'IconButton width < 44pt on $screenName',
          );
          expect(
            size.height,
            greaterThanOrEqualTo(44.0),
            reason: 'IconButton height < 44pt on $screenName',
          );
        }
        for (final el in find.byType(AppBackButton).evaluate()) {
          final size = el.size!;
          expect(size.width, greaterThanOrEqualTo(44.0));
          expect(size.height, greaterThanOrEqualTo(44.0));
        }
      }

      for (final entry in <(String, Widget)>[
        ('PaywallScreen', const PaywallScreen()),
        ('StatisticsScreen', const StatisticsScreen()),
        ('ProfileScreen', const ProfileScreen()),
        ('RoadSignsHomeScreen', const RoadSignsHomeScreen()),
        (
          'RoadSignsListScreen',
          const RoadSignsListScreen(
            categoryId: 'warning',
            name: 'Znaki ostrzegawcze',
          ),
        ),
        ('DashboardLightsScreen', const DashboardLightsScreen()),
        ('QuestionSearchScreen', const QuestionSearchScreen()),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: entry.$2,
            ),
          ),
        );
        await tester.pumpAndSettle();
        verifyIconTargetsAndTooltips(entry.$1);
      }
    });

    testWidgets(
        'primary screens preserve system boldText and render without RenderFlex overflow at TextScaler 1.8 on 375x812',
        (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
        AppSettingsNotifier.keyLicenseIndex: 1,
        'onboarding_completed': true,
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
      });

      // Weryfikacja, że MyApp nie nadpisuje systemowego boldText.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MediaQuery(
            data: MediaQueryData(
              size: Size(375, 812),
              textScaler: TextScaler.linear(1.8),
              boldText: true,
            ),
            child: MyApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ctx = tester.element(find.byType(DashboardScreen));
      expect(MediaQuery.boldTextOf(ctx), isTrue);

      final screens = <Widget>[
        const DashboardScreen(),
        const RoadSignsHomeScreen(),
        const ExamHubScreen(),
        const PaywallScreen(),
        const StatisticsScreen(),
        const ProfileScreen(),
        const ExamResultsScreen(
          score: 74,
          totalQuestions: 32,
          elapsedDuration: Duration(minutes: 6, seconds: 15),
          kategoriaPrawaJazdy: 1,
          examFormat: ExamFormat.fullWord,
          results: <Map<String, dynamic>>[],
        ),
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                YesNoAnswerBar(
                  selectedValue: 2,
                  correctAnswer: 'Tak',
                  mode: AnswerMode.study,
                  onSelected: (_) {},
                ),
                const SizedBox(height: 12),
                AbcAnswerList(
                  options: const [
                    'Bardzo długa odpowiedź testowa A do powiększonego tekstu',
                    'Bardzo długa odpowiedź testowa B do powiększonego tekstu',
                    'Bardzo długa odpowiedź testowa C do powiększonego tekstu',
                  ],
                  selectedValue: 1,
                  correctAnswer: 'A',
                  mode: AnswerMode.study,
                  onSelected: (_) {},
                ),
                const SizedBox(height: 12),
                const ShareableResultCard(
                  score: 74,
                  passed: true,
                  licenseCode: 'B',
                  durationLabel: '6m 15s',
                  readinessPercent: 94,
                ),
              ],
            ),
          ),
        ),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.8),
                  boldText: true,
                ),
                child: child ?? const SizedBox.shrink(),
              ),
              home: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }
    });
  });
}
