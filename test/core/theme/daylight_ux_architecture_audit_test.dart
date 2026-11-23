import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/shared/layout/desktop_app_scaffold.dart';
import 'package:nauka_jazdy/shared/widgets/daylight_segmented_tabs.dart';
import 'package:nauka_jazdy/shared/widgets/theme_quick_toggle_pill.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Oblicza współczynnik kontrastu luminancji WCAG 2.1 w skali 1..21.
double _wcagContrastRatio(Color foreground, Color background) {
  final double l1 = foreground.computeLuminance();
  final double l2 = background.computeLuminance();
  final double lighter = math.max(l1, l2);
  final double darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

GoRouter _buildAuditRouter(Widget child, {String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (_, __) => child,
      ),
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => child,
      ),
      GoRoute(
        path: '/learn',
        builder: (_, __) => child,
      ),
      GoRoute(
        path: '/knowledge',
        builder: (_, __) => child,
      ),
      GoRoute(
        path: '/exam',
        builder: (_, __) => child,
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => child,
      ),
      GoRoute(
        path: '/:rest(.*)',
        builder: (_, state) => Scaffold(
          body: Center(child: Text('ROUTE:${state.uri.toString()}')),
        ),
      ),
    ],
  );
}

Future<void> _runWithZeroOverflowGuard({
  required WidgetTester tester,
  required Size viewportSize,
  required SharedPreferences prefs,
  required String label,
  required Widget child,
  String initialLocation = '/',
  Future<void> Function(WidgetTester tester)? verify,
}) async {
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final List<FlutterErrorDetails> capturedErrors = <FlutterErrorDetails>[];
  final FlutterExceptionHandler? originalOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    capturedErrors.add(details);
  };

  try {
    final GoRouter router = _buildAuditRouter(
      child,
      initialLocation: initialLocation,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            final ThemeMode themeMode = ref.watch(
              appSettingsProvider.select((s) => s.themeMode),
            );
            return MaterialApp.router(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeMode,
              routerConfig: router,
            );
          },
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    if (verify != null) {
      await verify(tester);
    }

    final Object? pendingException = tester.takeException();
    expect(
      pendingException,
      isNull,
      reason: '[$label @ ${viewportSize.width.toInt()}x${viewportSize.height.toInt()}] '
          'Nieoczekiwany wyjątek: $pendingException',
    );

    final List<String> overflowOrFlutterErrors = capturedErrors
        .map((e) => e.exceptionAsString())
        .where(
          (msg) =>
              msg.contains('RenderFlex overflowed') || msg.isNotEmpty,
        )
        .toList(growable: false);
    expect(
      overflowOrFlutterErrors,
      isEmpty,
      reason: '[$label @ ${viewportSize.width.toInt()}x${viewportSize.height.toInt()}] '
          'Wykryto błędy layoutu / RenderFlex overflow: '
          '${overflowOrFlutterErrors.join(' | ')}',
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  } finally {
    FlutterError.onError = originalOnError;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const Size mobileViewport = Size(375, 812);
  const Size desktopViewport = Size(1440, 900);

  late SharedPreferences prefs;

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async {
        if (call.method == 'getTemporaryDirectory' ||
            call.method == 'getApplicationSupportDirectory' ||
            call.method == 'getApplicationDocumentsDirectory') {
          return Directory.systemTemp.path;
        }
        return null;
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (MethodCall call) async => 1,
    );

    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
      'kategoriaIndex': LicenseCategory.b.legacyIndex,
      'jezykIndex': AppLanguage.pl.legacyIndex,
    });
    prefs = await SharedPreferences.getInstance();
    T.aktualnyJezyk = 0;

    await QuestionRepository.instance.ensureInitialized();
    await ProgressRepository.instance.ensureInitialized();
    await RoadSignRepository.instance.ensureInitialized();
    await ExamHistoryRepository.instance.ensureInitialized();
    await OskCourseRepository.instance.ensureInitialized(prefs: prefs);
    await DrivingLessonsRepository.instance.ensureInitialized(prefs: prefs);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
      'kategoriaIndex': LicenseCategory.b.legacyIndex,
      'jezykIndex': AppLanguage.pl.legacyIndex,
    });
    prefs = await SharedPreferences.getInstance();
    T.aktualnyJezyk = 0;
    GlobalCommandPaletteDialog.resetShowingStateForTest();
  });

  group('PROMPT 29 — Strażnik domyślnego ThemeMode.light i kontrastu WCAG', () {
    test('AppSettingsState i SharedPreferences domyślnie startują w ThemeMode.light', () {
      const AppSettingsState defaultState = AppSettingsState();
      expect(defaultState.themeMode, ThemeMode.light);

      final AppSettingsState fromEmptyPrefs =
          AppSettingsState.fromSharedPreferences(prefs);
      expect(fromEmptyPrefs.themeMode, ThemeMode.light);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(appSettingsProvider).themeMode, ThemeMode.light);
    });

    test('Kontrast luminancji WCAG w Daylight Precision spełnia progi AAA (>= 15.0) i AA (>= 4.5)', () {
      expect(AppColors.lightTextPrimary, const Color(0xFF0F172A));
      expect(AppColors.lightTextSecondary, const Color(0xFF64748B));
      expect(AppColors.lightCard, const Color(0xFFFFFFFF));

      final double primaryVsCard = _wcagContrastRatio(
        AppColors.lightTextPrimary,
        AppColors.lightCard,
      );
      final double secondaryVsCard = _wcagContrastRatio(
        AppColors.lightTextSecondary,
        AppColors.lightCard,
      );

      expect(
        primaryVsCard,
        greaterThanOrEqualTo(15.0),
        reason: 'Kontrast #0F172A na #FFFFFF musi spełniać WCAG AAA (>= 15.0), '
            'wynik: ${primaryVsCard.toStringAsFixed(2)}',
      );
      expect(
        secondaryVsCard,
        greaterThanOrEqualTo(4.5),
        reason: 'Kontrast #64748B na #FFFFFF musi spełniać WCAG AA (>= 4.5), '
            'wynik: ${secondaryVsCard.toStringAsFixed(2)}',
      );

      expect(AppTheme.lightTheme.brightness, Brightness.light);
      expect(
        AppTheme.lightTheme.scaffoldBackgroundColor,
        AppColors.lightBackground,
      );
    });
  });

  group('PROMPT 29 — Zero RenderFlex overflow na 375x812 i 1440x900 w AppTheme.lightTheme', () {
    final List<({String name, String route, Widget widget})> auditedScreens =
        <({String name, String route, Widget widget})>[
      (
        name: 'DashboardScreen',
        route: '/dashboard',
        widget: const DashboardScreen(),
      ),
      (
        name: 'Kategorie (/learn)',
        route: '/learn',
        widget: const Kategorie(),
      ),
      (
        name: 'RoadSignsHomeScreen (/knowledge)',
        route: '/knowledge',
        widget: const RoadSignsHomeScreen(),
      ),
      (
        name: 'ExamHubScreen (/exam)',
        route: '/exam',
        widget: const ExamHubScreen(),
      ),
      (
        name: 'ProfileScreen (/profile)',
        route: '/profile',
        widget: const ProfileScreen(),
      ),
    ];

    for (final screen in auditedScreens) {
      testWidgets(
        '${screen.name} renderuje się w AppTheme.lightTheme na mobile 375x812 bez RenderFlex overflow',
        (WidgetTester tester) async {
          await _runWithZeroOverflowGuard(
            tester: tester,
            viewportSize: mobileViewport,
            prefs: prefs,
            label: screen.name,
            initialLocation: screen.route,
            child: screen.widget,
            verify: (tester) async {
              final BuildContext ctx =
                  tester.element(find.byWidget(screen.widget));
              expect(Theme.of(ctx).brightness, Brightness.light);
            },
          );
        },
      );

      testWidgets(
        '${screen.name} renderuje się w AppTheme.lightTheme na desktopie 1440x900 bez RenderFlex overflow',
        (WidgetTester tester) async {
          await _runWithZeroOverflowGuard(
            tester: tester,
            viewportSize: desktopViewport,
            prefs: prefs,
            label: screen.name,
            initialLocation: screen.route,
            child: screen.widget,
            verify: (tester) async {
              final BuildContext ctx =
                  tester.element(find.byWidget(screen.widget));
              expect(Theme.of(ctx).brightness, Brightness.light);
            },
          );
        },
      );
    }
  });

  group('PROMPT 29 — Nawigacja 3-segmentowa DaylightSegmentedTabs (/learn i /knowledge)', () {
    for (final Size viewport in const <Size>[mobileViewport, desktopViewport]) {
      final String vpLabel =
          '${viewport.width.toInt()}x${viewport.height.toInt()}';

      testWidgets(
        '/learn (Kategorie) ma 3-segmentowy DaylightSegmentedTabs i przełącza widoki bez overflow ($vpLabel)',
        (WidgetTester tester) async {
          await _runWithZeroOverflowGuard(
            tester: tester,
            viewportSize: viewport,
            prefs: prefs,
            label: 'Kategorie DaylightSegmentedTabs',
            initialLocation: '/learn',
            child: const Kategorie(),
            verify: (tester) async {
              expect(
                find.byKey(const Key('learn_hub_segmented_tabs')),
                findsOneWidget,
              );
              expect(find.byType(DaylightSegmentedTabs), findsOneWidget);
              expect(
                find.byKey(const Key('learn_tab_categories')),
                findsOneWidget,
              );
              expect(
                find.byKey(const Key('learn_tab_osk_course')),
                findsOneWidget,
              );
              expect(
                find.byKey(const Key('learn_tab_quick_training')),
                findsOneWidget,
              );

              // Segment 0: 22 działy pytań
              expect(
                find.byKey(const Key('category_search_field')),
                findsOneWidget,
              );

              // Segment 1: Kurs OSK (22 Wykłady / 30h)
              await tester.tap(find.byKey(const Key('learn_tab_osk_course')));
              await tester.pumpAndSettle();
              expect(find.byType(OskCourseRoadmapScreen), findsOneWidget);
              expect(
                find.byKey(const Key('osk_course_roadmap_screen')),
                findsOneWidget,
              );

              // Segment 2: Szybki Trening
              await tester
                  .tap(find.byKey(const Key('learn_tab_quick_training')));
              await tester.pumpAndSettle();
              expect(
                find.byKey(const Key('learn_quick_training_view')),
                findsOneWidget,
              );
            },
          );
        },
      );

      testWidgets(
        '/knowledge (RoadSignsHomeScreen) ma 3-segmentowy DaylightSegmentedTabs (Znaki, Symulatory & Ściąga, Plac WORD & Auto) bez overflow ($vpLabel)',
        (WidgetTester tester) async {
          await _runWithZeroOverflowGuard(
            tester: tester,
            viewportSize: viewport,
            prefs: prefs,
            label: 'RoadSignsHomeScreen DaylightSegmentedTabs',
            initialLocation: '/knowledge',
            child: const RoadSignsHomeScreen(),
            verify: (tester) async {
              expect(
                find.byKey(const Key('knowledge_hub_segmented_tabs')),
                findsOneWidget,
              );
              expect(find.byType(DaylightSegmentedTabs), findsOneWidget);
              expect(
                find.byKey(const Key('knowledge_tab_signs')),
                findsOneWidget,
              );
              expect(
                find.byKey(const Key('knowledge_tab_simulators')),
                findsOneWidget,
              );
              expect(
                find.byKey(const Key('knowledge_tab_practical')),
                findsOneWidget,
              );
              expect(find.text('Znaki'), findsOneWidget);
              expect(find.text('Symulatory & Ściąga'), findsOneWidget);
              expect(find.text('Plac WORD & Auto'), findsOneWidget);

              // Segment 0: Znaki
              expect(
                find.byKey(const ValueKey('sign_cat_warning')),
                findsOneWidget,
              );

              // Segment 1: Symulatory & Ściąga
              await tester
                  .tap(find.byKey(const Key('knowledge_tab_simulators')));
              await tester.pumpAndSettle();
              expect(
                find.byKey(
                  const Key('knowledge_broken_priority_simulator_button'),
                ),
                findsOneWidget,
              );

              // Segment 2: Plac WORD & Auto
              await tester
                  .tap(find.byKey(const Key('knowledge_tab_practical')));
              await tester.pumpAndSettle();
              expect(
                find.byKey(const Key('knowledge_practical_button')),
                findsOneWidget,
              );
            },
          );
        },
      );
    }
  });

  group('PROMPT 29 — Obecność i działanie ThemeQuickTogglePill i GlobalCommandPaletteDialog', () {
    testWidgets(
      'Mobile DashboardScreen (375x812) udostępnia ThemeQuickTogglePill i otwiera GlobalCommandPaletteDialog',
      (WidgetTester tester) async {
        await _runWithZeroOverflowGuard(
          tester: tester,
          viewportSize: mobileViewport,
          prefs: prefs,
          label: 'Mobile Dashboard Theme & Palette',
          initialLocation: '/dashboard',
          child: const DashboardScreen(),
          verify: (tester) async {
            final Finder toggleFinder =
                find.byKey(const Key('theme_quick_toggle_pill'));
            expect(toggleFinder, findsOneWidget);
            expect(find.byType(ThemeQuickTogglePill), findsOneWidget);
            expect(
              Theme.of(tester.element(find.byType(DashboardScreen))).brightness,
              Brightness.light,
            );

            await tester.tap(toggleFinder);
            await tester.pumpAndSettle();
            expect(prefs.getString(AppSettingsKeys.themeMode), 'dark');
            expect(
              Theme.of(tester.element(find.byType(DashboardScreen))).brightness,
              Brightness.dark,
            );

            // Powrót do domyślnego motywu jasnego
            await tester.tap(toggleFinder);
            await tester.pumpAndSettle();
            expect(prefs.getString(AppSettingsKeys.themeMode), 'light');

            // Otwarcie GlobalCommandPaletteDialog z TopBaru Dashboardu
            final Finder searchBtn =
                find.byKey(const Key('dashboard_global_search_button'));
            expect(searchBtn, findsOneWidget);
            await tester.tap(searchBtn);
            await tester.pumpAndSettle();

            expect(
              find.byKey(const Key('global_command_palette_modal')),
              findsOneWidget,
            );
            expect(
              find.byKey(const Key('global_command_palette_input')),
              findsOneWidget,
            );

            await tester.enterText(
              find.byKey(const Key('global_command_palette_input')),
              'B-36',
            );
            await tester.pumpAndSettle();
            expect(find.textContaining('B-36'), findsWidgets);

            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            await tester.pumpAndSettle();
            expect(
              find.byKey(const Key('global_command_palette_modal')),
              findsNothing,
            );
          },
        );
      },
    );

    testWidgets(
      'DesktopAppScaffold (1440x900) integruje ThemeQuickTogglePill i GlobalCommandPaletteDialog (przycisk + Ctrl/Cmd+K)',
      (WidgetTester tester) async {
        await _runWithZeroOverflowGuard(
          tester: tester,
          viewportSize: desktopViewport,
          prefs: prefs,
          label: 'DesktopAppScaffold Theme & Palette',
          initialLocation: '/dashboard',
          child: DesktopAppScaffold(
            activeDestination: DesktopNavDestination.dashboard,
            onDestinationSelected: (_) {},
            theoryProgressOverride: 0.5,
            body: const DashboardScreen(),
          ),
          verify: (tester) async {
            final Finder sidebarToggle =
                find.byKey(const Key('desktop_theme_quick_toggle_pill'));
            expect(sidebarToggle, findsOneWidget);
            expect(
              find.descendant(
                of: find.byKey(const Key('desktop_sidebar')),
                matching: find.byType(ThemeQuickTogglePill),
              ),
              findsOneWidget,
            );

            await tester.tap(sidebarToggle);
            await tester.pumpAndSettle();
            expect(prefs.getString(AppSettingsKeys.themeMode), 'dark');

            await tester.tap(sidebarToggle);
            await tester.pumpAndSettle();
            expect(prefs.getString(AppSettingsKeys.themeMode), 'light');

            // Otwarcie GlobalCommandPaletteDialog przyciskiem w DesktopSidebar
            final Finder sidebarSearchBtn =
                find.byKey(const Key('desktop_sidebar_search_cmd_k_btn'));
            expect(sidebarSearchBtn, findsOneWidget);
            await tester.tap(sidebarSearchBtn);
            await tester.pumpAndSettle();

            expect(
              find.byKey(const Key('global_command_palette_modal')),
              findsOneWidget,
            );
            expect(find.byType(GlobalCommandPaletteDialog), findsOneWidget);

            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            await tester.pumpAndSettle();
            expect(
              find.byKey(const Key('global_command_palette_modal')),
              findsNothing,
            );

            // Otwarcie GlobalCommandPaletteDialog skrótem Ctrl+K
            await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
            await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK);
            await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
            await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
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
          },
        );
      },
    );
  });
}
