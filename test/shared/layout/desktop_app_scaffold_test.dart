import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/shared/layout/desktop_app_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Widget> buildHarness({
    required SharedPreferences prefs,
    required DesktopNavDestination activeDestination,
    required ValueChanged<DesktopNavDestination> onDestinationSelected,
    double? theoryProgressOverride = 0.42,
  }) async {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: DesktopAppScaffold(
          activeDestination: activeDestination,
          onDestinationSelected: onDestinationSelected,
          theoryProgressOverride: theoryProgressOverride,
          mobileBottomNavigationBar: NavigationBar(
            key: const Key('test_mobile_navigation_bar'),
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            destinations: const [
              NavigationDestination(
                icon: Icon(CupertinoIcons.house),
                label: 'Start',
              ),
              NavigationDestination(
                icon: Icon(CupertinoIcons.book),
                label: 'Nauka',
              ),
            ],
          ),
          body: const Center(
            child: Text('Obszar roboczy'),
          ),
        ),
      ),
    );
  }

  group('DesktopAppScaffold', () {
    testWidgets(
      'automatycznie przełącza między układem mobilnym (390x844) a laptopowym (1440x900)',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        DesktopNavDestination selected = DesktopNavDestination.dashboard;

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          await buildHarness(
            prefs: prefs,
            activeDestination: selected,
            onDestinationSelected: (dest) => selected = dest,
          ),
        );
        await tester.pumpAndSettle();

        // Ekran mobilny 390x844 -> NavigationBar widoczny, brak DesktopSidebar
        expect(find.byKey(const Key('test_mobile_navigation_bar')), findsOneWidget);
        expect(find.byKey(const Key('desktop_sidebar')), findsNothing);
        expect(find.text('Obszar roboczy'), findsOneWidget);

        // Zmiana rozmiaru na laptopowy 1440x900 -> DesktopSidebar (272 px) widoczny, brak NavigationBar
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('desktop_sidebar')), findsOneWidget);
        expect(find.byKey(const Key('test_mobile_navigation_bar')), findsNothing);

        final Size sidebarSize = tester.getSize(
          find.byKey(const Key('desktop_sidebar')),
        );
        expect(sidebarSize.width, 272.0);
        expect(sidebarSize.height, 900.0);

        // Powrót do rozmiaru mobilnego 390x844
        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('test_mobile_navigation_bar')), findsOneWidget);
        expect(find.byKey(const Key('desktop_sidebar')), findsNothing);
      },
    );

    testWidgets(
      'renderuje wszystkie sekcje Sidebaru i obsługuje zmianę kategorii, języka, menu oraz kodu OSK na 1440x900',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        DesktopNavDestination? lastSelected;

        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          await buildHarness(
            prefs: prefs,
            activeDestination: DesktopNavDestination.dashboard,
            onDestinationSelected: (dest) => lastSelected = dest,
            theoryProgressOverride: 0.65,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Nagłówek + Co-Branding OSK
        expect(find.text('Nauka Jazdy'), findsOneWidget);
        expect(find.text('Tryb Kursanta OSK'), findsOneWidget);
        expect(find.text('Wpisz kod ze szkoły jazdy'), findsOneWidget);

        // 2. Szybki przełącznik Kategorii (A|B|C|D|T) i języków (PL|EN|DE|UA)
        for (final code in ['A', 'B', 'C', 'D', 'T']) {
          expect(find.byKey(Key('desktop_license_$code')), findsOneWidget);
        }
        for (final lang in ['PL', 'EN', 'DE', 'UA']) {
          expect(find.byKey(Key('desktop_lang_$lang')), findsOneWidget);
        }

        // Kliknięcie kategorii C i języka EN
        await tester.tap(find.byKey(const Key('desktop_license_C')));
        await tester.pumpAndSettle();
        expect(prefs.getInt(AppSettingsKeys.licenseIndex), LicenseCategory.c.legacyIndex);

        await tester.tap(find.byKey(const Key('desktop_lang_EN')));
        await tester.pumpAndSettle();
        expect(prefs.getInt(AppSettingsKeys.languageIndex), AppLanguage.en.legacyIndex);

        // 3. Główne pozycje menu (7 pozycji)
        expect(find.byKey(const Key('desktop_nav_dashboard')), findsOneWidget);
        expect(find.byKey(const Key('desktop_nav_osk_course')), findsOneWidget);
        expect(find.byKey(const Key('desktop_nav_learn')), findsOneWidget);
        expect(find.byKey(const Key('desktop_nav_exam')), findsOneWidget);
        expect(find.byKey(const Key('desktop_nav_signs')), findsOneWidget);
        expect(find.byKey(const Key('desktop_nav_review')), findsOneWidget);
        expect(find.byKey(const Key('desktop_nav_profile')), findsOneWidget);

        await tester.tap(find.byKey(const Key('desktop_nav_exam')));
        await tester.pump();
        expect(lastSelected, DesktopNavDestination.exam);

        // 4. Mini-widżet „Status Przepustki do Auta”
        expect(find.byKey(const Key('desktop_pass_to_car_widget')), findsOneWidget);
        expect(find.text('Status Przepustki do Auta'), findsOneWidget);
        expect(find.text('65%'), findsOneWidget);
        expect(find.textContaining('T/N'), findsOneWidget);

        // 5. Dialog wpisania kodu OSK
        await tester.tap(find.byKey(const Key('desktop_osk_code_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('osk_code_text_field')),
          'osk-waw-2026',
        );
        await tester.tap(find.byKey(const Key('osk_code_save_button')));
        await tester.pumpAndSettle();

        expect(find.text('OSK Partner: OSK-WAW-2026'), findsOneWidget);
        expect(prefs.getString('osk_partner_code'), 'OSK-WAW-2026');
      },
    );
  });
}
