import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/quick_actions_service.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/saved/review_center_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeQuickActionsGateway implements QuickActionsGateway {
  QuickActionHandler? registeredHandler;
  int initializeCalls = 0;
  int setShortcutItemsCalls = 0;
  int clearCalls = 0;
  List<ShortcutItem> lastItems = const <ShortcutItem>[];
  String? queuedColdLaunchShortcut;

  @override
  Future<void> initialize(QuickActionHandler handler) async {
    initializeCalls++;
    registeredHandler = handler;
    final String? coldShortcut = queuedColdLaunchShortcut;
    if (coldShortcut != null) {
      queuedColdLaunchShortcut = null;
      handler(coldShortcut);
    }
  }

  @override
  Future<void> setShortcutItems(List<ShortcutItem> items) async {
    setShortcutItemsCalls++;
    lastItems = List<ShortcutItem>.unmodifiable(items);
  }

  @override
  Future<void> clearShortcutItems() async {
    clearCalls++;
    lastItems = const <ShortcutItem>[];
  }

  void emitShortcut(String type) {
    registeredHandler?.call(type);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    QuickActionsService.resetForTest();
    AppLogger.instance.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
      'kategoriaIndex': 1,
      'jezykIndex': 0,
    });
  });

  tearDown(() {
    QuickActionsService.resetForTest();
  });

  Future<SharedPreferences> initAppRepositories(WidgetTester tester) async {
    late SharedPreferences prefs;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      await QuestionRepository.instance.ensureInitialized();
      await ProgressRepository.instance.ensureInitialized();
      await RoadSignRepository.instance.ensureInitialized();
    });
    return prefs;
  }

  group('QuickActionsService unit tests', () {
    test('registers 3 localized shortcuts and updates when language changes',
        () async {
      final gateway = _FakeQuickActionsGateway();
      final service = QuickActionsService.detached(
        gateway: gateway,
        prepareDependencies: (_) async {},
      );

      await service.initialize(language: AppLanguage.pl);

      expect(service.isInitialized, isTrue);
      expect(gateway.initializeCalls, 1);
      expect(gateway.setShortcutItemsCalls, 1);
      expect(gateway.lastItems, hasLength(3));
      expect(gateway.lastItems.map((e) => e.type).toList(), <String>[
        QuickActionsService.actionQuickExam,
        QuickActionsService.actionReviewMistakes,
        QuickActionsService.actionRoadSigns,
      ]);
      expect(gateway.lastItems[0].localizedTitle, 'Szybki Egzamin WORD');
      expect(gateway.lastItems[1].localizedTitle, 'Powtórka Błędów');
      expect(gateway.lastItems[2].localizedTitle, 'Znaki Drogowe');
      expect(gateway.lastItems[0].icon, QuickActionsService.iconQuickExam);
      expect(gateway.lastItems[1].icon, QuickActionsService.iconReviewMistakes);
      expect(gateway.lastItems[2].icon, QuickActionsService.iconRoadSigns);

      // Brak nadmiarowych wywołań przy identycznym języku.
      await service.syncShortcutItems(language: AppLanguage.pl);
      expect(gateway.setShortcutItemsCalls, 1);

      // Zmiana na angielski, niemiecki i ukraiński aktualizuje etykiety.
      await service.syncShortcutItems(language: AppLanguage.en);
      expect(gateway.setShortcutItemsCalls, 2);
      expect(gateway.lastItems[0].localizedTitle, 'Quick WORD Exam');
      expect(gateway.lastItems[1].localizedTitle, 'Mistake Review');
      expect(gateway.lastItems[2].localizedTitle, 'Road Signs');

      await service.syncShortcutItems(language: AppLanguage.de);
      expect(gateway.lastItems[0].localizedTitle, 'Schnelle WORD-Prüfung');

      await service.syncShortcutItems(language: AppLanguage.uk);
      expect(gateway.lastItems[2].localizedTitle, 'Дорожні знаки');
    });

    test('queues cold-start shortcut until route handler attaches and dispatches',
        () async {
      final gateway = _FakeQuickActionsGateway()
        ..queuedColdLaunchShortcut = QuickActionsService.actionQuickExam;
      final List<String> preparedTypes = <String>[];
      final List<String> routedPaths = <String>[];

      final service = QuickActionsService.detached(
        gateway: gateway,
        prepareDependencies: (type) async {
          preparedTypes.add(type);
        },
      );

      await service.initialize(language: AppLanguage.pl);
      await pumpEventQueue();

      expect(service.pendingShortcutType, QuickActionsService.actionQuickExam);
      expect(service.pendingLaunchRoute, QuickActionsService.routeQuickExam);
      expect(routedPaths, isEmpty);

      service.setRouteHandler(routedPaths.add);
      final bool dispatched = await service.dispatchPendingShortcut();

      expect(dispatched, isTrue);
      expect(service.pendingShortcutType, isNull);
      expect(preparedTypes, contains(QuickActionsService.actionQuickExam));
      expect(routedPaths, <String>[QuickActionsService.routeQuickExam]);

      // Drugie wywołanie nie ponawia skonsumowanego skrótu.
      expect(await service.dispatchPendingShortcut(), isFalse);
    });

    test('dispatches warm-resume shortcut immediately and ignores unknown types',
        () async {
      final gateway = _FakeQuickActionsGateway();
      final List<String> routedPaths = <String>[];
      final service = QuickActionsService.detached(
        gateway: gateway,
        prepareDependencies: (_) async {},
      );

      await service.initialize(language: AppLanguage.pl);
      service.setRouteHandler(routedPaths.add);

      gateway.emitShortcut('unknown_shortcut');
      await pumpEventQueue();
      expect(routedPaths, isEmpty);

      gateway.emitShortcut(QuickActionsService.actionRoadSigns);
      await pumpEventQueue();
      expect(routedPaths, <String>[QuickActionsService.routeRoadSigns]);
    });

    test(
        'awaits asynchronous repository preparation before invoking route handler',
        () async {
      final gateway = _FakeQuickActionsGateway()
        ..queuedColdLaunchShortcut = QuickActionsService.actionQuickExam;
      final Completer<void> prepareCompleter = Completer<void>();
      final List<String> routedPaths = <String>[];

      final service = QuickActionsService.detached(
        gateway: gateway,
        areDependenciesReady: (_) => false,
        prepareDependencies: (_) => prepareCompleter.future,
      );

      await service.initialize(language: AppLanguage.pl);
      service.setRouteHandler(routedPaths.add);

      final Future<bool> pendingFuture = service.dispatchPendingShortcut();
      await pumpEventQueue();
      expect(routedPaths, isEmpty);

      prepareCompleter.complete();
      expect(await pendingFuture, isTrue);
      expect(routedPaths, <String>[QuickActionsService.routeQuickExam]);
    });

    test('validates supported quick action routes accurately', () {
      expect(
        QuickActionsService.isSupportedRoute('/exam/simulation/-1'),
        isTrue,
      );
      expect(
        QuickActionsService.isSupportedRoute(
          '/learn/saved/review-session?tab=mistakes',
        ),
        isTrue,
      );
      expect(
        QuickActionsService.isSupportedRoute('/learn/saved?tab=mistakes'),
        isTrue,
      );
      expect(QuickActionsService.isSupportedRoute('/knowledge'), isTrue);
      expect(QuickActionsService.isSupportedRoute('/paywall'), isFalse);
      expect(
        QuickActionsService.isSupportedRoute('/exam/simulation/5'),
        isFalse,
      );
    });
  });

  group('QuickActions + GoRouter end-to-end navigation', () {
    testWidgets(
        'cold start via Szybki Egzamin WORD launches straight into new WORD exam simulation',
        (tester) async {
      final prefs = await initAppRepositories(tester);
      final gateway = _FakeQuickActionsGateway()
        ..queuedColdLaunchShortcut = QuickActionsService.actionQuickExam;
      QuickActionsService.configureForTest(gateway: gateway);

      await tester.runAsync(() async {
        await QuickActionsService.instance.initialize(language: AppLanguage.pl);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ExamQuestionScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
    });

    testWidgets(
        'cold start via Powtórka Błędów opens ReviewQuestionSessionScreen directly when mistakes exist',
        (tester) async {
      final prefs = await initAppRepositories(tester);
      await tester.runAsync(() async {
        final questions =
            QuestionRepository.instance.getAllQuestionsForLicense('B');
        expect(questions, isNotEmpty);
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: questions.first.id,
          isCorrect: false,
        );
      });

      final gateway = _FakeQuickActionsGateway()
        ..queuedColdLaunchShortcut = QuickActionsService.actionReviewMistakes;
      QuickActionsService.configureForTest(gateway: gateway);

      await tester.runAsync(() async {
        await QuickActionsService.instance.initialize(language: AppLanguage.pl);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(ReviewQuestionSessionScreen), findsOneWidget);
      expect(find.text('Moje Błędy'), findsOneWidget);

      // Powrót z sesji powtórkowej cofa do Centrum Powtórek na zakładce Moje Błędy.
      await tester.tap(find.byIcon(Icons.arrow_back_ios).first);
      await tester.pumpAndSettle();
      expect(find.byType(ReviewCenterScreen), findsOneWidget);
      expect(
        find.byKey(const Key('review_start_mistakes_button')),
        findsOneWidget,
      );
    });

    testWidgets(
        'cold start via Powtórka Błędów without any recorded mistakes lands on Mistakes tab gracefully',
        (tester) async {
      final prefs = await initAppRepositories(tester);
      await tester.runAsync(() async {
        await ProgressRepository.instance.clearAllProgress(prefs: prefs);
      });

      final gateway = _FakeQuickActionsGateway()
        ..queuedColdLaunchShortcut = QuickActionsService.actionReviewMistakes;
      QuickActionsService.configureForTest(gateway: gateway);

      await tester.runAsync(() async {
        await QuickActionsService.instance.initialize(language: AppLanguage.pl);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(ReviewQuestionSessionScreen), findsNothing);
      expect(find.byType(ReviewCenterScreen), findsOneWidget);
      expect(
        find.byKey(const Key('review_start_mistakes_button')),
        findsOneWidget,
      );
      expect(find.text('Brak błędnych pytań'), findsOneWidget);
    });

    testWidgets(
        'cold start via Znaki Drogowe opens offline road signs catalog immediately',
        (tester) async {
      final prefs = await initAppRepositories(tester);
      final gateway = _FakeQuickActionsGateway()
        ..queuedColdLaunchShortcut = QuickActionsService.actionRoadSigns;
      QuickActionsService.configureForTest(gateway: gateway);

      await tester.runAsync(() async {
        await QuickActionsService.instance.initialize(language: AppLanguage.pl);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(RoadSignsHomeScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
    });

    testWidgets(
        'cold start via Powtórka Błędów falls back to SM-2 due session when mistakes are empty',
        (tester) async {
      final prefs = await initAppRepositories(tester);
      await tester.runAsync(() async {
        await ProgressRepository.instance.clearAllProgress(prefs: prefs);
        final questions =
            QuestionRepository.instance.getAllQuestionsForLicense('B');
        expect(questions, isNotEmpty);
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: questions.first.id,
          isCorrect: true,
          answeredAt: DateTime.now().subtract(const Duration(days: 2)),
        );
      });

      final gateway = _FakeQuickActionsGateway()
        ..queuedColdLaunchShortcut = QuickActionsService.actionReviewMistakes;
      QuickActionsService.configureForTest(gateway: gateway);

      await tester.runAsync(() async {
        await QuickActionsService.instance.initialize(language: AppLanguage.pl);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(ReviewQuestionSessionScreen), findsOneWidget);
      expect(find.text('Smart SM-2 na dziś'), findsOneWidget);
    });

    testWidgets(
        'warm resume from background navigates to Road Signs, Mistakes Review and new WORD Exam',
        (tester) async {
      final prefs = await initAppRepositories(tester);
      await tester.runAsync(() async {
        final questions =
            QuestionRepository.instance.getAllQuestionsForLicense('B');
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: questions.first.id,
          isCorrect: false,
        );
      });

      final gateway = _FakeQuickActionsGateway();
      QuickActionsService.configureForTest(gateway: gateway);
      await tester.runAsync(() async {
        await QuickActionsService.instance.initialize(language: AppLanguage.pl);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);

      // 1. Wybudzenie z tła -> Znaki Drogowe
      gateway.emitShortcut(QuickActionsService.actionRoadSigns);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignsHomeScreen), findsOneWidget);

      // 2. Wybudzenie z tła -> Powtórka Błędów
      gateway.emitShortcut(QuickActionsService.actionReviewMistakes);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(ReviewQuestionSessionScreen), findsOneWidget);

      // 3. Wybudzenie z tła -> Szybki Egzamin WORD
      gateway.emitShortcut(QuickActionsService.actionQuickExam);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ExamQuestionScreen), findsOneWidget);

      // 4. Ponowne wywołanie skrótu Szybki Egzamin WORD z otwartego egzaminu tworzy świeżą sesję.
      final State firstExamState = tester.state(find.byType(ExamQuestionScreen));
      gateway.emitShortcut(QuickActionsService.actionQuickExam);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ExamQuestionScreen), findsOneWidget);
      final State secondExamState =
          tester.state(find.byType(ExamQuestionScreen));
      expect(identical(firstExamState, secondExamState), isFalse);
    });
  });
}
