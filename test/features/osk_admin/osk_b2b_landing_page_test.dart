import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/platform_remote_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_b2b_landing_page_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<({ProviderContainer container, GoRouter router, SharedPreferences prefs})>
      pumpLandingViaRouter(
    WidgetTester tester, {
    Size surfaceSize = const Size(1440, 900),
    bool onboardingCompleted = false,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': onboardingCompleted,
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final routerProvider = Provider<GoRouter>(
      (ref) => createAppRouter(ref, initialLocation: '/dla-szkol-jazdy'),
    );

    final ProviderContainer container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final GoRouter router = container.read(routerProvider);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container: container, router: router, prefs: prefs);
  }

  group('OskB2bLandingPageScreen (/dla-szkol-jazdy)', () {
    testWidgets(
      'navigates directly to /dla-szkol-jazdy without login or student onboarding on desktop 16:9',
      (WidgetTester tester) async {
        await pumpLandingViaRouter(
          tester,
          surfaceSize: const Size(1440, 900),
          onboardingCompleted: false,
        );

        expect(find.byType(OskB2bLandingPageScreen), findsOneWidget);
        expect(find.byKey(const Key('b2b_landing_page_screen')), findsOneWidget);
        expect(
          find.text(
            'Platforma Szkoleniowa dla Ośrodków Szkolenia Kierowców (OSK)',
          ),
          findsOneWidget,
        );

        // Górny pasek nawigacji B2B
        expect(find.byKey(const Key('b2b_landing_nav_features')), findsOneWidget);
        expect(
          find.byKey(const Key('b2b_landing_nav_calculator')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('b2b_landing_nav_protocols')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('b2b_landing_nav_pricing')), findsOneWidget);
        expect(find.byKey(const Key('b2b_landing_login_button')), findsOneWidget);
        expect(
          find.byKey(const Key('b2b_landing_live_demo_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('theme_quick_toggle_pill')), findsOneWidget);

        // Podgląd 3 ekranów (Laptop 16:9, iPhone, Android)
        expect(
          find.byKey(const Key('b2b_landing_device_preview_laptop')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('b2b_landing_device_preview_iphone')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('b2b_landing_device_preview_android')),
          findsOneWidget,
        );

        // 4 problemy właściciela OSK
        expect(
          find.textContaining('Koniec z tłumaczeniem teorii w aucie'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Wyższe miejsce szkoły w oficjalnym rankingu zdawalności Starostwa',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Gotowe Protokoły Egzaminu Wewnętrznego A4 i Teczka Kontrolna dla Starostwa',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'O 50–70% niższy koszt kodów dla kursantów',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'shows live demo button only when enable_b2b_demo_preview Remote Config flag is true',
      (WidgetTester tester) async {
        PlatformRemoteConfigService.instance.configureForTesting(
          enableB2bDemoPreview: true,
        );
        addTearDown(PlatformRemoteConfigService.instance.resetForTesting);

        await pumpLandingViaRouter(
          tester,
          surfaceSize: const Size(1440, 900),
          onboardingCompleted: false,
        );

        expect(
          find.byKey(const Key('b2b_landing_live_demo_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders cleanly on mobile viewport (390x844) without overflow',
      (WidgetTester tester) async {
        await pumpLandingViaRouter(
          tester,
          surfaceSize: const Size(390, 844),
          onboardingCompleted: false,
        );

        expect(find.byType(OskB2bLandingPageScreen), findsOneWidget);
        expect(find.byKey(const Key('theme_quick_toggle_pill')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'toggles theme mode via ThemeQuickTogglePill in top navigation bar',
      (WidgetTester tester) async {
        final (:container, :router, :prefs) = await pumpLandingViaRouter(
          tester,
          surfaceSize: const Size(1440, 900),
          onboardingCompleted: false,
        );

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
      },
    );

    testWidgets(
      'validates form and generates 10 free PRO starter codes for OSK',
      (WidgetTester tester) async {
        final (:container, :router, :prefs) = await pumpLandingViaRouter(
          tester,
          surfaceSize: const Size(1440, 900),
          onboardingCompleted: false,
        );

        final Finder submitButton =
            find.byKey(const Key('b2b_landing_submit_free_codes_button'));
        await tester.ensureVisible(submitButton);
        await tester.pumpAndSettle();

        // Najpierw puste wysłanie -> walidacja
        await tester.tap(submitButton);
        await tester.pumpAndSettle();
        expect(
          find.text('Podaj nazwę szkoły jazdy (min. 3 znaki).'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('b2b_landing_generated_codes_card')),
          findsNothing,
        );

        // Wypełnienie poprawnych danych OSK
        await tester.enterText(
          find.byKey(const Key('b2b_landing_school_name_input')),
          'OSK Rondo Kraków',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_landing_owner_name_input')),
          'Marek Kowalski',
        );
        await tester.enterText(
          find.byKey(const Key('b2b_landing_contact_input')),
          'biuro@oskrondo.pl',
        );

        await tester.ensureVisible(submitButton);
        await tester.pumpAndSettle();
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        // Powinna pojawić się karta z 10 wygenerowanymi kodami
        final Finder generatedCard =
            find.byKey(const Key('b2b_landing_generated_codes_card'));
        expect(generatedCard, findsOneWidget);
        expect(
          find.byKey(const Key('b2b_landing_copy_all_codes_button')),
          findsOneWidget,
        );

        // Weryfikujemy w SharedPreferences zapis zgłoszenia oraz ważność 10 kodów
        final String? savedJson =
            prefs.getString('osk_b2b_free_starter_leads_v1');
        expect(savedJson, isNotNull);
        expect(savedJson, contains('OSK Rondo Kraków'));

        // Każdy z 10 kodów ma prefiks OSK- i jest poprawny kryptograficznie
        final RegExp codePattern = RegExp(r'OSK-[A-Z0-9]+-B90-[A-Z0-9]{8}');
        final List<Match> matches =
            codePattern.allMatches(savedJson!).toList(growable: false);
        expect(matches.length, 10);
        for (final Match m in matches) {
          final OskVoucherValidationResult parsed =
              OskVoucherService.instance.validateCodeOffline(m.group(0)!);
          expect(parsed.isValid, isTrue);
          expect(parsed.payload?.durationDays, 90);
        }
      },
    );
  });
}
