import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/profile/legal/legal_screens.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
      'kategoriaIndex': 1,
      'jezykIndex': 0,
    });
  });

  Widget wrapScreen({
    required Widget child,
    SharedPreferences? prefs,
    ThemeData? theme,
  }) {
    return ProviderScope(
      overrides: [
        if (prefs != null) sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: child,
      ),
    );
  }

  group('Offline App Store Legal Screens (Guidelines 5.1.1, 3.1.2 & 2.1)', () {
    testWidgets(
        'PrivacyPolicyScreen communicates local storage, Data Not Collected & zero ATT tracking on narrow screens',
        (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapScreen(
          theme: AppTheme.darkTheme,
          child: const PrivacyPolicyScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('privacy_policy_screen')), findsOneWidget);
      expect(find.textContaining('Data Not Collected'), findsWidgets);
      expect(find.textContaining('SharedPreferences'), findsOneWidget);
      expect(find.textContaining('NSPrivacyTracking = false'), findsOneWidget);
      expect(find.textContaining('ATT'), findsWidgets);
      expect(find.textContaining('braku sprzedaży danych osobowych'), findsOneWidget);

      String? copiedUrl;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copiedUrl =
                (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.ensureVisible(find.text('Kopiuj link'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kopiuj link'));
      await tester.pumpAndSettle();
      expect(copiedUrl, PrivacyPolicyScreen.policyReferenceUrl);
      expect(find.text('Skopiowano link do schowka.'), findsOneWidget);
    });

    testWidgets(
        'TermsOfUseScreen presents 7,99 PLN/mies. subscription terms, renewal rules and Apple Standard EULA',
        (tester) async {
      await tester.pumpWidget(wrapScreen(child: const TermsOfUseScreen()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('terms_of_use_screen')), findsOneWidget);
      expect(find.text('Regulamin Usługi i Subskrypcji'), findsOneWidget);
      expect(find.textContaining('7,99 PLN / mies.'), findsWidgets);
      expect(find.textContaining('24 godziny przed końcem'), findsWidgets);
      expect(find.textContaining('Apple Standard EULA'), findsOneWidget);
      expect(
        find.textContaining('itunes/dev/stdeula/'),
        findsOneWidget,
      );
    });

    testWidgets(
        'DataSourcesDisclaimerScreen displays required bilingual PL/EN non-affiliation notice (PWPW/WORD)',
        (tester) async {
      await tester.pumpWidget(
        wrapScreen(child: const DataSourcesDisclaimerScreen()),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('data_sources_disclaimer_screen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('bilingual_disclaimer_banner')),
        findsOneWidget,
      );
      expect(
        find.text(DataSourcesDisclaimerScreen.polishDisclaimerText),
        findsOneWidget,
      );
      expect(
        find.text(DataSourcesDisclaimerScreen.englishDisclaimerText),
        findsOneWidget,
      );
      expect(find.textContaining('Ministerstwa Infrastruktury RP'), findsWidgets);
      expect(find.textContaining('PWPW'), findsWidgets);
      expect(find.textContaining('WORD'), findsWidgets);
    });

    testWidgets(
        'PaywallScreen places Terms of Use (EULA) & Privacy links directly next to purchase CTA button and opens dedicated screens',
        (tester) async {
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        wrapScreen(
          prefs: prefs,
          child: const PaywallScreen(initialPlan: PaywallPlan.monthly),
        ),
      );
      await tester.pumpAndSettle();

      final ctaFinder = find.byKey(const Key('paywall_purchase_cta'));
      final disclosureFinder =
          find.byKey(const Key('paywall_cta_price_disclosure'));
      final termsLinkFinder = find.byKey(const Key('paywall_terms_link'));
      final privacyLinkFinder = find.byKey(const Key('paywall_privacy_link'));

      expect(ctaFinder, findsOneWidget);
      expect(disclosureFinder, findsOneWidget);
      expect(
        tester.widget<Text>(disclosureFinder).data,
        '7,99 PLN / mies. • Subskrypcja odnawialna automatycznie',
      );
      expect(termsLinkFinder, findsOneWidget);
      expect(privacyLinkFinder, findsOneWidget);

      // Linki regulaminu i polityki znajdują się bezpośrednio pod CTA, przed długą tabelą porównawczą.
      final double ctaBottom = tester.getBottomLeft(ctaFinder).dy;
      final double termsTop = tester.getTopLeft(termsLinkFinder).dy;
      final double tableHeaderTop =
          tester.getTopLeft(find.text('Porównanie Free vs PRO')).dy;
      expect(termsTop, greaterThan(ctaBottom));
      expect(termsTop, lessThan(tableHeaderTop));

      // Kliknięcie linku otwiera pełny ekran Regulamin Usługi i Subskrypcji.
      await tester.ensureVisible(termsLinkFinder);
      await tester.tap(termsLinkFinder);
      await tester.pumpAndSettle();
      expect(find.byType(TermsOfUseScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('legal_close_button')));
      await tester.pumpAndSettle();
      expect(find.byType(TermsOfUseScreen), findsNothing);

      // Kliknięcie linku otwiera pełny ekran Polityki Prywatności.
      await tester.ensureVisible(privacyLinkFinder);
      await tester.tap(privacyLinkFinder);
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('legal_close_button')));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsNothing);
    });

    testWidgets(
        'ProfileScreen opens all 3 dedicated offline legal routes cleanly via GoRouter',
        (tester) async {
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Profil'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);

      // 1. Polityka Prywatności
      final privacyTile = find.byKey(const Key('profile_privacy_policy_tile'));
      await tester.scrollUntilVisible(privacyTile, 300);
      await tester.ensureVisible(privacyTile);
      await tester.pumpAndSettle();
      await tester.tap(privacyTile);
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('legal_close_button')));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsNothing);

      // 2. Regulamin Usługi i Subskrypcji (EULA)
      final termsTile = find.byKey(const Key('profile_terms_eula_tile'));
      await tester.scrollUntilVisible(termsTile, 200);
      await tester.ensureVisible(termsTile);
      await tester.pumpAndSettle();
      await tester.tap(termsTile);
      await tester.pumpAndSettle();
      expect(find.byType(TermsOfUseScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('legal_close_button')));
      await tester.pumpAndSettle();
      expect(find.byType(TermsOfUseScreen), findsNothing);

      // 3. Źródła danych i zastrzeżenie prawne
      final disclaimerTile = find.byKey(const Key('profile_disclaimer_tile'));
      await tester.scrollUntilVisible(disclaimerTile, 200);
      await tester.ensureVisible(disclaimerTile);
      await tester.pumpAndSettle();
      await tester.tap(disclaimerTile);
      await tester.pumpAndSettle();
      expect(find.byType(DataSourcesDisclaimerScreen), findsOneWidget);
      expect(
        find.text(DataSourcesDisclaimerScreen.englishDisclaimerText),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('legal_close_button')));
      await tester.pumpAndSettle();
      expect(find.byType(DataSourcesDisclaimerScreen), findsNothing);
    });
  });
}
