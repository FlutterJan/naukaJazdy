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

  group('Widget tests: PaywallScreen', () {
    testWidgets(
        'renders subscription plans including 7,99 PLN/mies., Restore Purchases button and Apple 3.1.2 links',
        (tester) async {
      T.aktualnyJezyk = 0;
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const PaywallScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Zdaj teorię w WORD za pierwszym razem'), findsOneWidget);
      expect(find.text('7,99 PLN / mies.'), findsOneWidget);
      expect(find.text('19,99 PLN / 3 mies.'), findsOneWidget);
      expect(find.text('29,99 PLN'), findsOneWidget);

      final restoreBtn = find.text('Przywróć zakupy (Restore Purchases)');
      await tester.scrollUntilVisible(restoreBtn, 250);
      expect(restoreBtn, findsOneWidget);
      expect(find.text('Regulamin (Terms of Use / EULA)'), findsOneWidget);
      expect(find.text('Polityka Prywatności'), findsOneWidget);
    });
  });
}
