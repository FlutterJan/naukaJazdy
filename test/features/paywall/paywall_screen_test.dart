import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/exam/exam_results_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> setupPrefs({
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppSettingsNotifier.keyLanguageIndex: 0,
      AppSettingsNotifier.keyThemeMode: themeMode.name,
    });
    return SharedPreferences.getInstance();
  }

  Widget wrapScreen({
    required SharedPreferences prefs,
    required Widget child,
    ThemeData? theme,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: child,
      ),
    );
  }

  group('PaywallScreen PRO App Store UX & Guideline 3.1.2', () {
    testWidgets(
        'renders headline, social proof, 3 pricing plans and full Free vs PRO comparison table',
        (tester) async {
      final prefs = await setupPrefs();
      T.aktualnyJezyk = 0;

      await tester.pumpWidget(
        wrapScreen(
          prefs: prefs,
          child: const PaywallScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Nagłówek + Social Proof
      expect(
        find.text('Zdaj teorię w WORD za pierwszym razem'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Pełna oficjalna baza Ministerstwa Infrastruktury 2026 + Twój osobisty AI Instruktor w cenie połowy kawy',
        ),
        findsOneWidget,
      );
      expect(find.text('4.9 ★ w App Store'), findsOneWidget);
      expect(find.text('+12 400 kursantów'), findsOneWidget);
      expect(find.text('96% zdaje za 1. razem'), findsOneWidget);

      // 2. Plany cenowe + domyślnie wyróżniony Kwartalny Bestseller
      expect(find.text('7,99 PLN / mies.'), findsOneWidget);
      expect(
        find.text('Anuluj w dowolnym momencie w App Store'),
        findsOneWidget,
      );
      expect(find.text('19,99 PLN / 3 mies.'), findsOneWidget);
      expect(
        find.text('Najczęściej wybierany – Bestseller'),
        findsOneWidget,
      );
      expect(
        find.text('tylko 6,66 PLN/mies. – wystarczy na cały kurs!'),
        findsOneWidget,
      );
      expect(find.text('Dostęp na rok / Bezterminowy'), findsOneWidget);
      expect(find.text('29,99 PLN'), findsOneWidget);
      expect(find.text('Jednorazowo'), findsOneWidget);
      expect(
        find.text('Aktywuj PRO • 19,99 PLN / 3 mies.'),
        findsOneWidget,
      );

      // 3. Tabela korzyści Free vs PRO
      final table = find.byKey(const Key('paywall_comparison_table'));
      await tester.scrollUntilVisible(table, 300);
      expect(table, findsOneWidget);

      expect(
        find.text('Wszystkie 22 działy tematyczne i 3700+ oficjalnych pytań'),
        findsOneWidget,
      );
      expect(find.text('3 działy'), findsOneWidget);
      expect(find.text('22 działy'), findsOneWidget);
      expect(
        find.text('Nielimitowane symulacje egzaminu WORD'),
        findsOneWidget,
      );
      expect(find.text('1 dziennie'), findsOneWidget);
      expect(find.text('Bez limitu'), findsOneWidget);
      expect(find.text('AI Instruktor 24/7'), findsOneWidget);
      expect(
        find.text('Algorytm Gwarancji Zdania (SM-2) + Top 100 Pułapek WORD'),
        findsOneWidget,
      );
      expect(find.text('Tryb Offline'), findsNothing);
      expect(find.text('Pakiet Praktyczny WORD'), findsNothing);
    });

    testWidgets(
        'switches pricing plans, triggers purchase/restore callbacks, updates auto-renewal disclosure and opens EULA & Privacy Policy sheets',
        (tester) async {
      final prefs = await setupPrefs(themeMode: ThemeMode.dark);
      T.aktualnyJezyk = 0;

      PaywallPlan? purchasedPlan;
      int restoreCalls = 0;

      await tester.pumpWidget(
        wrapScreen(
          prefs: prefs,
          theme: AppTheme.darkTheme,
          child: PaywallScreen(
            onPurchaseRequested: (_, plan) async {
              purchasedPlan = plan;
            },
            onRestoreRequested: (_) async {
              restoreCalls++;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Domyślnie subskrypcja kwartalna -> informacja o automatycznym odnawianiu Apple 3.1.2.
      final disclosureFinder =
          find.byKey(const Key('paywall_renewal_disclosure'));
      await tester.scrollUntilVisible(disclosureFinder, 300);
      expect(
        tester.widget<Text>(disclosureFinder).data,
        contains('Subskrypcja odnawia się automatycznie'),
      );

      // Przełączenie na plan Miesięczny (7,99 PLN / mies.) i zakup.
      await tester.ensureVisible(
        find.byKey(const Key('paywall_plan_monthly')),
      );
      await tester.tap(find.byKey(const Key('paywall_plan_monthly')));
      await tester.pumpAndSettle();

      expect(
        find.text('Aktywuj PRO • 7,99 PLN / mies.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const Key('paywall_purchase_cta')));
      await tester.tap(find.byKey(const Key('paywall_purchase_cta')));
      await tester.pumpAndSettle();
      expect(purchasedPlan, PaywallPlan.monthly);

      // Przełączenie na plan Jednorazowy (29,99 PLN) -> informacja o braku odnawiania.
      await tester.ensureVisible(
        find.byKey(const Key('paywall_plan_lifetime')),
      );
      await tester.tap(find.byKey(const Key('paywall_plan_lifetime')));
      await tester.pumpAndSettle();

      expect(find.text('Aktywuj PRO • 29,99 PLN'), findsOneWidget);
      await tester.ensureVisible(disclosureFinder);
      expect(
        tester.widget<Text>(disclosureFinder).data,
        contains('Jednorazowy zakup'),
      );

      // Kliknięcie "Przywróć zakupy (Restore Purchases)".
      await tester.ensureVisible(find.byKey(const Key('paywall_restore_button')));
      await tester.tap(find.byKey(const Key('paywall_restore_button')));
      await tester.pumpAndSettle();
      expect(restoreCalls, 1);

      // Linki do Regulaminu (EULA) oraz Polityki Prywatności.
      await tester.ensureVisible(find.byKey(const Key('paywall_terms_link')));
      await tester.tap(find.byKey(const Key('paywall_terms_link')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Apple Standard EULA'), findsOneWidget);
      await tester.tap(find.text('Zamknij').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('paywall_privacy_link')));
      await tester.tap(find.byKey(const Key('paywall_privacy_link')));
      await tester.pumpAndSettle();
      expect(find.textContaining('braku sprzedaży danych osobowych'), findsOneWidget);
      await tester.tap(find.text('Zamknij').last);
      await tester.pumpAndSettle();
    });

    testWidgets(
        'renders cleanly without overflow on narrow 360x760 mobile screen and exposes close icon',
        (tester) async {
      final prefs = await setupPrefs();
      T.aktualnyJezyk = 0;
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapScreen(
          prefs: prefs,
          child: const PaywallScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('paywall_restore_button')),
        250,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'selects PaywallPlan.quarterly by default and renders cleanly on 375x812 in light and dark mode',
        (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final ThemeMode mode in <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        final prefs = await setupPrefs(themeMode: mode);
        T.aktualnyJezyk = 0;

        await tester.pumpWidget(
          wrapScreen(
            prefs: prefs,
            theme: mode == ThemeMode.dark
                ? AppTheme.darkTheme
                : AppTheme.lightTheme,
            child: const PaywallScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final Semantics quarterlySemantics = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.byKey(const Key('paywall_plan_quarterly')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        final Semantics monthlySemantics = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.byKey(const Key('paywall_plan_monthly')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        final Semantics lifetimeSemantics = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.byKey(const Key('paywall_plan_lifetime')),
                matching: find.byType(Semantics),
              )
              .first,
        );

        expect(quarterlySemantics.properties.selected, isTrue);
        expect(monthlySemantics.properties.selected, isFalse);
        expect(lifetimeSemantics.properties.selected, isFalse);
        expect(
          find.text('Aktywuj PRO • 19,99 PLN / 3 mies.'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('paywall_comparison_table')),
          250,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('paywall_restore_button')),
          250,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('Freemium Funnel Guarantees (Prompt 12)', () {
    test(
        'refundUnusedDailyExam refunds only when answeredCount < 5 and keeps consumption when >= 5',
        () async {
      final prefs = await setupPrefs();
      final container = ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SizedBox.shrink(),
      );
      expect(container, isNotNull);

      final sub = SubscriptionService.instance;
      sub.configure(
        prefs: prefs,
        clock: () => DateTime(2026, 12, 3, 12, 0),
      );
      await sub.resetFreeTierLimitsForDebug();

      expect(await sub.tryConsumeDailyExam(), isTrue);
      expect(sub.state.remainingFreeExamsToday, 0);

      // Przerwanie przed 5 odpowiedziami -> zwraca szansę.
      expect(await sub.refundUnusedDailyExam(answeredCount: 2), isTrue);
      expect(sub.state.remainingFreeExamsToday, 1);

      // Kolejny start i 5 odpowiedzi -> brak zwrotu.
      expect(await sub.tryConsumeDailyExam(), isTrue);
      expect(await sub.refundUnusedDailyExam(answeredCount: 5), isFalse);
      expect(sub.state.remainingFreeExamsToday, 0);
    });

    testWidgets(
        'ExamResultsScreen shows soft PRO upsell card with worst category for free users and hides it for PRO',
        (tester) async {
      final prefs = await setupPrefs();
      T.aktualnyJezyk = 0;

      final List<Map<String, dynamic>> sampleResults = <Map<String, dynamic>>[
        <String, dynamic>{
          'questionId': 1,
          'isCorrect': false,
          'pointsPossible': 3,
          'thematicCategory': 'Pierwszeństwo przejazdu',
        },
        <String, dynamic>{
          'questionId': 2,
          'isCorrect': true,
          'pointsPossible': 2,
          'thematicCategory': 'Znaki ostrzegawcze',
        },
      ];

      await SubscriptionService.instance.resetFreeTierLimitsForDebug();

      await tester.pumpWidget(
        wrapScreen(
          prefs: prefs,
          child: ExamResultsScreen(
            score: 65,
            totalQuestions: 2,
            results: sampleResults,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final upsellCard = find.byKey(const Key('exam_results_pro_upsell_card'));
      await tester.scrollUntilVisible(
        upsellCard,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(upsellCard, findsOneWidget);
      expect(
        find.textContaining('Pierwszeństwo przejazdu'),
        findsWidgets,
      );
      expect(
        find.textContaining('odblokuj pełne 22 działy i Top 100 Pułapek'),
        findsOneWidget,
      );

      // Po aktywacji PRO karta upsell nie jest wyświetlana.
      await SubscriptionService.instance.setSimulatedProUser(true);
      await tester.pumpAndSettle();
      expect(upsellCard, findsNothing);
      await SubscriptionService.instance.resetFreeTierLimitsForDebug();
    });
  });
}
