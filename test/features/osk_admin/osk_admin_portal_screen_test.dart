import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpAdminPortal(
  WidgetTester tester, {
  Size surfaceSize = const Size(1440, 900),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OskAdminPortalScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('OskAdminPortalScreen', () {
    testWidgets(
      'wyświetla ekran logowania, waliduje błędny PIN i loguje poprawnym PIN-em',
      (WidgetTester tester) async {
        await _pumpAdminPortal(tester);

        expect(find.byKey(const Key('osk_admin_login_button')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_admin_live_demo_button')),
          findsOneWidget,
        );

        // Błędny PIN (za krótki) -> komunikat walidacji
        await tester.enterText(
          find.byKey(const Key('osk_admin_pin_field')),
          '12',
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('osk_admin_auth_error')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_admin_authenticated_view')),
          findsNothing,
        );

        // Poprawny PIN dla OSK-EXPERT-WAW
        await tester.enterText(
          find.byKey(const Key('osk_admin_pin_field')),
          OskAdminStateService.defaultDemoPin,
        );
        await tester.tap(find.byKey(const Key('osk_admin_login_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_admin_authenticated_view')),
          findsOneWidget,
        );
        expect(find.text('OSK Expert Warszawa Centrum'), findsOneWidget);
      },
    );

    testWidgets(
      'tryb 1-Click Live Demo ładuje 25 kursantów, 6 kart KPI i 6 zakładek',
      (WidgetTester tester) async {
        await _pumpAdminPortal(tester);

        await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
        await tester.pumpAndSettle();

        // Górny pasek administracyjny
        expect(find.byKey(const Key('osk_admin_school_name')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_demo_badge')), findsOneWidget);
        expect(find.textContaining('00421464P'), findsOneWidget);
        expect(find.text('Kursanci: 25'), findsOneWidget);
        expect(find.text('Wolne kody: 18'), findsOneWidget);

        // 6 kart KPI
        expect(find.byKey(const Key('osk_kpi_total_students')), findsOneWidget);
        expect(find.byKey(const Key('osk_kpi_ready_for_car')), findsOneWidget);
        expect(find.byKey(const Key('osk_kpi_in_progress')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_kpi_needs_intervention')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_kpi_avg_exam_score')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_kpi_predicted_pass_rate')),
          findsOneWidget,
        );

        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_total_students')),
            matching: find.text('25'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_ready_for_car')),
            matching: find.text('8'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_in_progress')),
            matching: find.text('10'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_needs_intervention')),
            matching: find.text('7'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_avg_exam_score')),
            matching: find.textContaining('/ 74 pkt'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('osk_kpi_predicted_pass_rate')),
            matching: find.textContaining('%'),
          ),
          findsOneWidget,
        );

        // 6 zakładek roboczych
        expect(find.byKey(const Key('osk_admin_tab_students')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_vouchers')), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_tab_groups')), findsOneWidget);
        expect(
          find.byKey(const Key('osk_admin_tab_analytics')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_admin_tab_documents')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_admin_tab_branding')), findsOneWidget);

        // Filtrowanie po kliknięciu KPI "Wymagają interwencji"
        await tester.tap(find.byKey(const Key('osk_kpi_needs_intervention')));
        await tester.pumpAndSettle();

        expect(find.text('Mateusz Grabowski'), findsOneWidget);
        expect(find.text('Zuzanna Kowalczyk'), findsNothing);

        // Przełączenie na zakładkę Kody Dostępu i generowanie paczki kodów
        await tester.tap(
          find.byKey(const Key('osk_admin_generate_codes_button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('osk_admin_confirm_generate_codes')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wolne kody: 23'), findsOneWidget);

        // Przełączenie na zakładkę Analityka i Branding
        await tester.tap(find.byKey(const Key('osk_admin_tab_analytics')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Wąskie gardło: Moduł 7'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('osk_admin_tab_branding')));
        await tester.pumpAndSettle();
        expect(
          find.text('Zapisz branding White-Label'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'górny pasek posiada ThemeQuickTogglePill przełączający motyw Jasny ↔ Ciemny',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final ProviderContainer container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(container.dispose);

        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (BuildContext context, WidgetRef ref, Widget? _) {
                final ThemeMode mode = ref.watch(
                  appSettingsProvider.select((s) => s.themeMode),
                );
                return MaterialApp(
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: mode,
                  home: const OskAdminPortalScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_admin_auth_theme_toggle')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
        await tester.pumpAndSettle();

        final Finder togglePill =
            find.byKey(const Key('theme_quick_toggle_pill'));
        expect(togglePill, findsOneWidget);
        expect(
          container.read(appSettingsProvider).themeMode,
          ThemeMode.light,
        );

        await tester.tap(togglePill);
        await tester.pumpAndSettle();
        expect(
          container.read(appSettingsProvider).themeMode,
          ThemeMode.dark,
        );

        await tester.tap(togglePill);
        await tester.pumpAndSettle();
        expect(
          container.read(appSettingsProvider).themeMode,
          ThemeMode.light,
        );
      },
    );
  });
}
