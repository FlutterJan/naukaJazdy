import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/shared/layout/desktop_app_scaffold.dart';
import 'package:nauka_jazdy/shared/widgets/theme_quick_toggle_pill.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeQuickTogglePill', () {
    testWidgets(
      'domyślnie startuje w ThemeMode.light, wyświetla słońce/księżyc z poprawnymi kolorami, tooltipem i haptyką',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        HapticService.syncEnabled(true);

        final List<MethodCall> platformCalls = <MethodCall>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (MethodCall call) async {
            platformCalls.add(call);
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          );
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                final themeMode = ref.watch(
                  appSettingsProvider.select((s) => s.themeMode),
                );
                return MaterialApp(
                  themeMode: themeMode,
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  home: const Scaffold(
                    body: Center(
                      child: ThemeQuickTogglePill(),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pillFinder = find.byKey(const Key('theme_quick_toggle_pill'));
        expect(pillFinder, findsOneWidget);

        // Tooltip zgodny z T.t(...)
        final tooltip = tester.widget<Tooltip>(
          find.descendant(
            of: pillFinder,
            matching: find.byType(Tooltip),
          ),
        );
        expect(tooltip.message, T.t('Przełącz motyw jasny / ciemny'));

        // Stan jasny: ikona słońca w kolorze AppColors.warning na tle colors.card z obrysem colors.border
        final Icon lightIcon = tester.widget<Icon>(
          find.descendant(
            of: pillFinder,
            matching: find.byIcon(Icons.light_mode_rounded),
          ),
        );
        expect(lightIcon.color, AppColors.warning);

        final AnimatedContainer lightContainer =
            tester.widget<AnimatedContainer>(
          find.descendant(
            of: pillFinder,
            matching: find.byType(AnimatedContainer),
          ),
        );
        final BoxDecoration lightDecoration =
            lightContainer.decoration! as BoxDecoration;
        expect(lightDecoration.color, AppColors.lightCard);
        expect(lightDecoration.border, isA<Border>());
        expect(
          (lightDecoration.border! as Border).top.color,
          AppColors.lightBorder,
        );

        // Kliknięcie przełącza na ThemeMode.dark i wywołuje HapticService.selectionClick()
        await tester.tap(pillFinder);
        await tester.pumpAndSettle();

        expect(prefs.getString(AppSettingsKeys.themeMode), 'dark');
        expect(
          platformCalls.any(
            (c) =>
                c.method == 'HapticFeedback.vibrate' &&
                c.arguments == 'HapticFeedbackType.selectionClick',
          ),
          isTrue,
        );

        // Stan ciemny: ikona księżyca w kolorze AppColors.secondary
        final Icon darkIcon = tester.widget<Icon>(
          find.descendant(
            of: pillFinder,
            matching: find.byIcon(Icons.dark_mode_rounded),
          ),
        );
        expect(darkIcon.color, AppColors.secondary);

        // Ponowne kliknięcie wraca do ThemeMode.light
        await tester.tap(pillFinder);
        await tester.pumpAndSettle();

        expect(prefs.getString(AppSettingsKeys.themeMode), 'light');
        expect(
          find.descendant(
            of: pillFinder,
            matching: find.byIcon(Icons.light_mode_rounded),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'jest zintegrowany w _DashboardTopBar (DashboardScreen) i przełącza motyw aplikacji',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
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
                final themeMode = ref.watch(
                  appSettingsProvider.select((s) => s.themeMode),
                );
                return MaterialApp(
                  themeMode: themeMode,
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  home: const DashboardScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pillFinder = find.byKey(const Key('theme_quick_toggle_pill'));
        expect(pillFinder, findsOneWidget);
        expect(
          Theme.of(tester.element(find.byType(DashboardScreen))).brightness,
          Brightness.light,
        );

        await tester.tap(pillFinder);
        await tester.pumpAndSettle();

        expect(
          Theme.of(tester.element(find.byType(DashboardScreen))).brightness,
          Brightness.dark,
        );
        expect(prefs.getString(AppSettingsKeys.themeMode), 'dark');
      },
    );

    testWidgets(
      'jest zintegrowany w DesktopSidebar (DesktopAppScaffold 1440x900) bez przepełnienia',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                final themeMode = ref.watch(
                  appSettingsProvider.select((s) => s.themeMode),
                );
                return MaterialApp(
                  themeMode: themeMode,
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  home: DesktopAppScaffold(
                    activeDestination: DesktopNavDestination.dashboard,
                    onDestinationSelected: (_) {},
                    theoryProgressOverride: 0.5,
                    body: const Center(child: Text('Body')),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sidebarToggleFinder =
            find.byKey(const Key('desktop_theme_quick_toggle_pill'));
        expect(sidebarToggleFinder, findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('desktop_sidebar')),
            matching: find.byType(ThemeQuickTogglePill),
          ),
          findsOneWidget,
        );

        await tester.tap(sidebarToggleFinder);
        await tester.pumpAndSettle();

        expect(prefs.getString(AppSettingsKeys.themeMode), 'dark');
        expect(
          Theme.of(tester.element(find.byKey(const Key('desktop_sidebar'))))
              .brightness,
          Brightness.dark,
        );
      },
    );
  });
}
