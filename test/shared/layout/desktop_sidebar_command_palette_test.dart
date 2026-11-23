import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/shared/layout/desktop_app_scaffold.dart';
import 'package:nauka_jazdy/shared/widgets/theme_quick_toggle_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GlobalCommandPaletteDialog.resetShowingStateForTest();
  });

  group('DesktopSidebar Command Palette & Navigation Parity', () {
    testWidgets(
      'renderuje przycisk wyszukiwania nad pozycjami nawigacyjnymi i otwiera GlobalCommandPaletteDialog',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              home: DesktopAppScaffold(
                activeDestination: DesktopNavDestination.dashboard,
                onDestinationSelected: (_) {},
                theoryProgressOverride: 0.5,
                body: const Center(child: Text('Ekran roboczy')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder searchBtnFinder =
            find.byKey(const Key('desktop_sidebar_search_cmd_k_btn'));
        final Finder compatBtnFinder =
            find.byKey(const Key('desktop_sidebar_command_palette_button'));
        final Finder firstNavFinder =
            find.byKey(const Key('desktop_nav_dashboard'));

        expect(searchBtnFinder, findsOneWidget);
        expect(compatBtnFinder, findsOneWidget);
        expect(firstNavFinder, findsOneWidget);
        expect(
          find.text('Szukaj znaku, pytania, funkcji...'),
          findsOneWidget,
        );
        expect(find.text('⌘K'), findsOneWidget);

        // Przycisk wyszukiwania musi znajdować się nad listą pozycji nawigacyjnych.
        final double searchBottom = tester.getBottomLeft(searchBtnFinder).dy;
        final double firstNavTop = tester.getTopLeft(firstNavFinder).dy;
        expect(searchBottom, lessThanOrEqualTo(firstNavTop));

        // Przełącznik motywu ☀️/🌙 obecny i działający w DesktopSidebar.
        final Finder themeToggle =
            find.byKey(const Key('desktop_theme_quick_toggle_pill'));
        expect(themeToggle, findsOneWidget);
        expect(find.byType(ThemeQuickTogglePill), findsOneWidget);

        // Kliknięcie przycisku wyszukiwania otwiera GlobalCommandPaletteDialog.
        await tester.tap(searchBtnFinder);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.macOS,
      }),
    );

    testWidgets(
      'CallbackShortcuts w DesktopAppScaffold otwiera paletę przez Cmd+K oraz Ctrl+K z dowolnego ekranu',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: DesktopAppScaffold(
                activeDestination: DesktopNavDestination.exam,
                onDestinationSelected: (_) {},
                theoryProgressOverride: 0.7,
                body: const Center(child: Text('Dowolny ekran roboczy')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Cmd+K (meta + K)
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsNothing,
        );

        // Ctrl+K (control + K)
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'NavigationBar (mobile) i DesktopSidebar (desktop) współdzielą spójne etykiety i ikony w Light i Dark Mode',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'onboarding_completed': true,
          'kategoriaIndex': 1,
          'jezykIndex': 0,
          'themeModeIndex': 1, // ThemeMode.light
        });
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          final String rawSigns =
              File('assets/road_signs_pl.json').readAsStringSync();
          RoadSignRepository.instance.parseFromJsonString(rawSigns);
        });

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                final router = ref.watch(appRouterProvider);
                final themeMode = ref.watch(
                  appSettingsProvider.select((s) => s.themeMode),
                );
                return MaterialApp.router(
                  routerConfig: router,
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: themeMode,
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Mobile NavigationBar: 5 spójnych pozycji
        final Finder navBar = find.byType(NavigationBar);
        expect(navBar, findsOneWidget);
        for (final spec in kAppPrimaryShellNavSpecs) {
          expect(
            find.descendant(of: navBar, matching: find.text(spec.labelKey)),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: navBar,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Icon &&
                    (w.icon == spec.icon || w.icon == spec.selectedIcon),
              ),
            ),
            findsOneWidget,
          );
        }

        // Przełączenie na widok desktopowy 1440x900 -> DesktopSidebar z tymi samymi etykietami i ikonami
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        await tester.pumpAndSettle();

        final Finder sidebar = find.byKey(const Key('desktop_sidebar'));
        expect(sidebar, findsOneWidget);
        expect(navBar, findsNothing);

        for (final spec in kAppPrimaryShellNavSpecs) {
          final Finder navTile = find.byKey(spec.desktopKey);
          expect(navTile, findsOneWidget);
          expect(
            find.descendant(of: navTile, matching: find.text(spec.labelKey)),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: navTile,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Icon &&
                    (w.icon == spec.icon || w.icon == spec.selectedIcon),
              ),
            ),
            findsOneWidget,
          );
        }

        // Przełącznik motywu ☀️/🌙 w DesktopSidebar przełącza Light -> Dark bez błędów
        await tester.tap(
          find.byKey(const Key('desktop_theme_quick_toggle_pill')),
        );
        await tester.pumpAndSettle();
        expect(
          Theme.of(tester.element(sidebar)).brightness,
          Brightness.dark,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
