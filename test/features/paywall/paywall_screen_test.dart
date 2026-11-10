import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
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
      expect(find.text('Tryb Offline'), findsOneWidget);
      expect(find.text('Pakiet Praktyczny WORD'), findsOneWidget);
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
  });
}
