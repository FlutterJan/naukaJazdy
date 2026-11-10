import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/profile/widgets/offline_media_panel.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _EmptyOkHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bytes = List<int>.filled(64, 1);
    return http.StreamedResponse(
      Stream<List<int>>.value(bytes),
      200,
      contentLength: bytes.length,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('SubscriptionNotifier & Billing Abstraction', () {
    test(
        'enforces daily free exam limit with midnight rollover and unlimited access after simulated PRO purchase',
        () async {
      DateTime fakeNow = DateTime(2026, 11, 10, 14, 0);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          subscriptionClockProvider.overrideWithValue(() => fakeNow),
          subscriptionBillingGatewayProvider.overrideWithValue(
            SimulatedSubscriptionBillingGateway(prefs: prefs),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subNotifier = container.read(subscriptionProvider.notifier);
      var state = container.read(subscriptionProvider);

      expect(state.isProUser, isFalse);
      expect(state.activePlan, isNull);
      expect(state.remainingFreeExamsToday, 1);

      // 1. egzamin w dniu 2026-11-10 -> dozwolony, 2. zablokowany.
      expect(await subNotifier.tryConsumeDailyExam(), isTrue);
      state = container.read(subscriptionProvider);
      expect(state.remainingFreeExamsToday, 0);
      expect(await subNotifier.tryConsumeDailyExam(), isFalse);

      // Kolejny dzień kalendarzowy -> licznik automatycznie wraca do 1.
      fakeNow = DateTime(2026, 11, 11, 8, 5);
      expect(await subNotifier.tryConsumeDailyExam(), isTrue);
      expect(await subNotifier.tryConsumeDailyExam(), isFalse);

      // Symulowany zakup planu PRO odblokowuje nielimitowane egzaminy i trwałość w prefs.
      final purchase = await subNotifier.purchasePlan(PaywallPlan.quarterly);
      expect(purchase.isSuccess, isTrue);
      expect(purchase.isSimulated, isTrue);

      state = container.read(subscriptionProvider);
      expect(state.isProUser, isTrue);
      expect(state.activePlan, PaywallPlan.quarterly);
      expect(await subNotifier.tryConsumeDailyExam(), isTrue);
      expect(await subNotifier.tryConsumeDailyExam(), isTrue);

      // Reset deweloperski przywraca Free, a Restore Purchases odzyskuje wcześniejszy symulowany zakup.
      await subNotifier.setSimulatedProUser(false);
      expect(container.read(subscriptionProvider).isProUser, isFalse);
      final restore = await subNotifier.restorePurchases();
      expect(restore.restored, isTrue);
      expect(container.read(subscriptionProvider).isProUser, isTrue);
      expect(
        container.read(subscriptionProvider).activePlan,
        PaywallPlan.quarterly,
      );

      // Pełny reset deweloperski czyści też historię symulowanych zakupów i limity.
      await subNotifier.resetFreeTierLimitsForDebug();
      final resetState = container.read(subscriptionProvider);
      expect(resetState.isProUser, isFalse);
      expect(resetState.remainingFreeExamsToday, 1);
      final restoreAfterClear = await subNotifier.restorePurchases();
      expect(restoreAfterClear.restored, isFalse);
    });

    test(
        'enforces 3 free trials per feature (AI, Traps, Offline) and 5 free preview questions in categories 4-22',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);

      // Działy 1-3 (indeksy 0-2) nigdy nie mają kłódki.
      expect(container.read(subscriptionProvider).isCategoryLocked(0), isFalse);
      expect(container.read(subscriptionProvider).isCategoryLocked(1), isFalse);
      expect(container.read(subscriptionProvider).isCategoryLocked(2), isFalse);
      expect(container.read(subscriptionProvider).isCategoryLocked(3), isTrue);

      // Dział 4 (index 3) pozwala na 5 unikalnych pytań próbnych.
      for (int qId = 100; qId < 104; qId++) {
        final canContinue =
            await notifier.recordLockedCategoryQuestionAnswered(
          categoryIndex: 3,
          questionId: qId,
        );
        expect(canContinue, isTrue);
      }
      // Ponowne kliknięcie w to samo pytanie nie zużywa kolejnej puli.
      expect(
        await notifier.recordLockedCategoryQuestionAnswered(
          categoryIndex: 3,
          questionId: 100,
        ),
        isTrue,
      );
      expect(
        container
            .read(subscriptionProvider)
            .remainingPreviewQuestionsForCategory(3),
        1,
      );

      // 5. pytanie wyczerpuje limit darmowego podglądu.
      final afterFifth = await notifier.recordLockedCategoryQuestionAnswered(
        categoryIndex: 3,
        questionId: 104,
      );
      expect(afterFifth, isFalse);
      expect(container.read(subscriptionProvider).canOpenCategory(3), isFalse);

      // 3 próby na każdą funkcję PRO.
      for (final feature in ProTrialFeature.values) {
        expect(
          container.read(subscriptionProvider).remainingTrialsFor(feature),
          3,
        );
        expect(await notifier.tryConsumeFeatureTrial(feature), isTrue);
        expect(await notifier.tryConsumeFeatureTrial(feature), isTrue);
        expect(await notifier.tryConsumeFeatureTrial(feature), isTrue);
        expect(await notifier.tryConsumeFeatureTrial(feature), isFalse);
      }
    });

    test('StoreKitRevenueCatGatewayAdapter provides offerings scaffold',
        () async {
      const adapter = StoreKitRevenueCatGatewayAdapter();
      expect(adapter.isSimulationMode, isFalse);
      final offers = await adapter.fetchOfferings();
      expect(offers, hasLength(3));
      final res = await adapter.purchase(PaywallPlan.monthly);
      expect(res.isSuccess, isFalse);
    });
  });

  group('Soft Paywall Triggers in UI flows', () {
    testWidgets(
        'Kategorie shows lock on categories 4-22, unlocks after simulated Paywall purchase, and opens Paywall after 5 preview questions',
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

      // Przechodzimy do zakładki Nauka (Kategorie).
      final navBar = find.byType(NavigationBar);
      await tester.tap(find.descendant(of: navBar, matching: find.text('Nauka')));
      await tester.pumpAndSettle();
      expect(find.byType(Kategorie), findsOneWidget);

      // Działy 1-3 bez kłódki; dział 4 (index 3) z elegancką kłódką PRO i etykietą 5/5 pytań.
      expect(find.byKey(const Key('category_pro_lock_0')), findsNothing);
      expect(find.byKey(const Key('category_pro_lock_2')), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('category_card_3')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('category_pro_lock_3')), findsOneWidget);
      expect(find.byKey(const Key('category_pro_preview_3')), findsOneWidget);

      // Symulujemy wyczerpanie 5 darmowych pytań w dziale 4 -> kliknięcie otwiera PaywallScreen.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Kategorie)),
      );
      for (int id = 1; id <= 5; id++) {
        await container
            .read(subscriptionProvider.notifier)
            .recordLockedCategoryQuestionAnswered(
              categoryIndex: 3,
              questionId: id,
            );
      }
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_card_3')));
      await tester.pumpAndSettle();

      expect(find.byType(PaywallScreen), findsOneWidget);
      expect(
        find.byKey(const Key('paywall_trigger_reason_banner')),
        findsOneWidget,
      );

      // Symulacja zakupu w PaywallScreen odblokowuje kłódki na liście działów.
      await tester.ensureVisible(find.byKey(const Key('paywall_purchase_cta')));
      await tester.tap(find.byKey(const Key('paywall_purchase_cta')));
      await tester.pumpAndSettle();

      expect(find.byType(Kategorie), findsOneWidget);
      expect(find.byKey(const Key('category_pro_lock_3')), findsNothing);
    });

    testWidgets(
        'ExamHubScreen allows 1st daily state exam free and opens PaywallScreen on 2nd attempt',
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

      final navBar = find.byType(NavigationBar);
      await tester.tap(find.descendant(of: navBar, matching: find.text('Testy')));
      await tester.pumpAndSettle();
      expect(find.byType(ExamHubScreen), findsOneWidget);
      expect(find.text('Darmowy egzamin dzisiaj: 1/1'), findsOneWidget);

      // 1. egzamin państwowy dzisiaj -> uruchamia symulator.
      await tester.tap(find.byKey(const Key('word_random_exam_start_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ExamQuestionScreen), findsOneWidget);

      // Wychodzimy z egzaminu (lub wracamy) -> licznik 0/1, 2. próba otwiera PaywallScreen.
      final navigator = Navigator.of(
        tester.element(find.byType(ExamQuestionScreen)),
      );
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('Darmowy egzamin dzisiaj: 0/1'), findsOneWidget);

      await tester.tap(find.byKey(const Key('word_random_exam_start_button')));
      await tester.pumpAndSettle();
      expect(find.byType(PaywallScreen), findsOneWidget);
      expect(
        find.text('Aktywuj PRO • 7,99 PLN / mies.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'AI Instructor grants 3 free trials before presenting PaywallScreen at 7,99 PLN/mies.',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      late QuestionModel noMediaQuestion;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        noMediaQuestion = QuestionRepository.instance.allQuestions.firstWhere(
          (q) => q.mediaType == MediaType.none,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: QuestionScreen(
              kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
              index: const <int>[],
              questionIds: <int>[noMediaQuestion.id],
              akutlanyIndexPyt: 0,
              indexKategorii: 0,
              aiInstructorService: const OfflineRuleBasedAiInstructorService(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (int attempt = 1; attempt <= 3; attempt++) {
        await tester.ensureVisible(find.text('✨ Zapytaj AI Instruktora'));
        await tester.tap(find.text('✨ Zapytaj AI Instruktora'));
        await tester.pumpAndSettle();
        expect(find.byType(AiInstructorSheet), findsOneWidget);
        await tester.tap(find.byTooltip('Zamknij'));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('✨ Zapytaj AI Instruktora'));
      await tester.pumpAndSettle();
      expect(find.byType(PaywallScreen), findsOneWidget);
      expect(find.text('Aktywuj PRO • 7,99 PLN / mies.'), findsOneWidget);
    });

    testWidgets(
        'Top 100 Traps grants 3 free trials before presenting PaywallScreen at 7,99 PLN/mies.',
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

      for (int attempt = 1; attempt <= 3; attempt++) {
        await tester.ensureVisible(
          find.byKey(const Key('dashboard_exam_traps_card')),
        );
        await tester.tap(find.byKey(const Key('dashboard_exam_traps_card')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(ExamTrapsScreen), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(DashboardScreen), findsOneWidget);
      }

      await tester.ensureVisible(
        find.byKey(const Key('dashboard_exam_traps_card')),
      );
      await tester.tap(find.byKey(const Key('dashboard_exam_traps_card')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PaywallScreen), findsOneWidget);
      expect(find.text('Aktywuj PRO • 7,99 PLN / mies.'), findsOneWidget);
    });

    testWidgets(
        'Offline Download grants 3 free trials before presenting PaywallScreen at 7,99 PLN/mies.',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      final Directory tempDir = Directory.systemTemp.createTempSync(
        'nj_sub_offline_gate_',
      );
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      late OfflineMediaManager manager;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        manager = OfflineMediaManager.detached(
          directoryResolver: () async => tempDir,
          prefs: prefs,
          clientFactory: _EmptyOkHttpClient.new,
          questionsProvider: (_) => const <QuestionModel>[],
        );
        await manager.initialize();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: OfflineMediaPanel(
                  selectedCategory: LicenseCategory.b,
                  managerOverride: manager,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Limit próbny: 3/3'), findsOneWidget);

      final panelContainer = ProviderScope.containerOf(
        tester.element(find.byType(OfflineMediaPanel)),
      );
      // Zużywamy 2 próby oraz 3. kliknięciem przycisku.
      await panelContainer
          .read(subscriptionProvider.notifier)
          .tryConsumeFeatureTrial(ProTrialFeature.offlineDownload);
      await panelContainer
          .read(subscriptionProvider.notifier)
          .tryConsumeFeatureTrial(ProTrialFeature.offlineDownload);
      await tester.pumpAndSettle();
      expect(find.text('Limit próbny: 1/3'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('offline_download_B')));
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('offline_download_B')));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Limit próbny: 0/3'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('offline_download_A')));
      await tester.tap(find.byKey(const Key('offline_download_A')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(PaywallScreen), findsOneWidget);
      expect(find.text('Aktywuj PRO • 7,99 PLN / mies.'), findsOneWidget);

      manager.dispose();
    });
  });
}
