import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('ProfileScreen 3-Section Organization (PROMPT 24)', () {
    Future<SharedPreferences> initPrefs({
      String themeMode = 'light',
    }) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
        'themeMode': themeMode,
      });
      return SharedPreferences.getInstance();
    }

    Widget buildRouterApp({
      required SharedPreferences prefs,
      required List<String> pushedRoutes,
      ThemeMode themeMode = ThemeMode.light,
    }) {
      final router = GoRouter(
        initialLocation: '/profile',
        routes: <RouteBase>[
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          for (final routePath in <String>[
            '/paywall',
            '/profile/statistics',
            '/exam/history',
            '/osk/car-pass',
            '/osk/training-card',
            '/osk/booking',
            '/osk/pkk-guide',
            '/osk/device-sync',
            '/osk/kiosk',
            '/osk-admin',
            '/dla-szkol-jazdy',
          ])
            GoRoute(
              path: routePath,
              builder: (context, state) {
                pushedRoutes.add(routePath);
                return Scaffold(
                  body: Center(
                    child: Text('MOCK:$routePath'),
                  ),
                );
              },
            ),
        ],
      );

      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: router,
        ),
      );
    }

    Future<void> scrollAndTap(
      WidgetTester tester,
      Finder finder, {
      bool settleAfterTap = true,
    }) async {
      await tester.scrollUntilVisible(
        finder,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(finder, findsOneWidget);
      await tester.tap(finder);
      if (settleAfterTap) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
    }

    testWidgets(
      'organizes ProfileScreen into 3 sections on mobile 375x812 in Light Mode without overflow',
      (tester) async {
        final prefs = await initPrefs(themeMode: 'light');
        final pushedRoutes = <String>[];

        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildRouterApp(
            prefs: prefs,
            pushedRoutes: pushedRoutes,
            themeMode: ThemeMode.light,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // Sekcja 1 i Teczka Kursanta OSK widoczne na górze.
        final sec1Finder =
            find.byKey(const Key('profile_section_student_osk'));
        final folderCardFinder =
            find.byKey(const Key('profile_student_osk_folder_card'));
        expect(sec1Finder, findsOneWidget);
        expect(folderCardFinder, findsOneWidget);
        expect(find.text('Teczka Kursanta OSK i Formalności'), findsOneWidget);

        // Weryfikacja koloru karty w Daylight Precision (Light Mode #FFFFFF).
        final Container folderContainer = tester.widget<Container>(
          find
              .descendant(
                of: folderCardFinder,
                matching: find.byType(Container),
              )
              .first,
        );
        final BoxDecoration? folderDecoration =
            folderContainer.decoration as BoxDecoration?;
        expect(folderDecoration?.color, AppColors.lightCard);

        final ScrollableState scrollable =
            tester.state<ScrollableState>(find.byType(Scrollable).first);
        final double sec1ScrollOffset = scrollable.position.pixels;

        // Przewiń do Sekcji 2 (Wygląd, Język i Dostępność).
        final sec2Finder =
            find.byKey(const Key('profile_section_appearance_accessibility'));
        await tester.scrollUntilVisible(
          sec2Finder,
          260,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(sec2Finder, findsOneWidget);
        expect(find.text('Wygląd, Język i Dostępność'), findsOneWidget);
        final double sec2ScrollOffset = scrollable.position.pixels;
        expect(sec2ScrollOffset, greaterThan(sec1ScrollOffset));

        // Przewiń do Sekcji 3 (Strefa Instruktora i Szkoły OSK).
        final sec3Finder =
            find.byKey(const Key('profile_section_instructor_osk'));
        await tester.scrollUntilVisible(
          sec3Finder,
          260,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(sec3Finder, findsOneWidget);
        final double sec3ScrollOffset = scrollable.position.pixels;
        expect(sec3ScrollOffset, greaterThan(sec2ScrollOffset));

        final instructorCardFinder =
            find.byKey(const Key('profile_instructor_zone_card'));
        await tester.scrollUntilVisible(
          instructorCardFinder,
          260,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(instructorCardFinder, findsOneWidget);
        expect(
          find.text('Strefa Wykładowcy i Szkoły Jazdy (OSK)'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'navigates to all 5 student OSK folder routes and 4 instructor zone routes cleanly on desktop 1440x900',
      (tester) async {
        final prefs = await initPrefs(themeMode: 'dark');
        final pushedRoutes = <String>[];

        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        Future<void> mountProfile() async {
          await tester.pumpWidget(
            buildRouterApp(
              prefs: prefs,
              pushedRoutes: pushedRoutes,
              themeMode: ThemeMode.dark,
            ),
          );
          await tester.pumpAndSettle();
        }

        // 1. Teczka Kursanta OSK -> 5 wymaganych tras
        final studentRoutes = <({Key key, String route})>[
          (
            key: const Key('profile_open_car_pass_qr'),
            route: '/osk/car-pass',
          ),
          (
            key: const Key('profile_open_training_card'),
            route: '/osk/training-card',
          ),
          (
            key: const Key('profile_open_booking_schedule'),
            route: '/osk/booking',
          ),
          (
            key: const Key('profile_open_pkk_guide'),
            route: '/osk/pkk-guide',
          ),
          (
            key: const Key('profile_open_device_sync'),
            route: '/osk/device-sync',
          ),
        ];

        for (final entry in studentRoutes) {
          pushedRoutes.clear();
          await mountProfile();
          await scrollAndTap(tester, find.byKey(entry.key));
          expect(pushedRoutes, contains(entry.route));
          expect(find.text('MOCK:${entry.route}'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        // 2. Strefa Wykładowcy i Szkoły Jazdy (OSK) -> 3 trasy GoRouter
        final instructorRoutes = <({Key key, String route})>[
          (
            key: const Key('profile_open_osk_kiosk'),
            route: '/osk/kiosk',
          ),
          (
            key: const Key('profile_open_osk_admin'),
            route: '/osk-admin',
          ),
          (
            key: const Key('profile_open_b2b_landing'),
            route: '/dla-szkol-jazdy',
          ),
        ];

        for (final entry in instructorRoutes) {
          pushedRoutes.clear();
          await mountProfile();
          await scrollAndTap(tester, find.byKey(entry.key));
          expect(pushedRoutes, contains(entry.route));
          expect(find.text('MOCK:${entry.route}'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        // 3. Tablica Wykładowcy / Rzutnik 16:9 -> ClassroomBoardScreen
        await mountProfile();
        await scrollAndTap(
          tester,
          find.byKey(const Key('profile_open_classroom_board')),
          settleAfterTap: false,
        );
        expect(find.byType(ClassroomBoardScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'keeps legacy regression keys intact across all 3 sections',
      (tester) async {
        final prefs = await initPrefs(themeMode: 'light');
        final pushedRoutes = <String>[];

        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildRouterApp(
            prefs: prefs,
            pushedRoutes: pushedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        final requiredKeys = <Key>[
          const Key('profile_student_osk_folder_card'),
          const Key('profile_statistics_tile'),
          const Key('profile_exam_history_tile'),
          const Key('profile_streak_card'),
          const Key('profile_achievements_card'),
          const Key('profile_notifications_section_card'),
          const Key('profile_backup_section_card'),
          const Key('profile_legal_section_card'),
          const Key('profile_diagnostics_section_card'),
          const Key('profile_instructor_zone_card'),
        ];

        for (final key in requiredKeys) {
          final finder = find.byKey(key);
          await tester.scrollUntilVisible(
            finder,
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(finder, findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  });
}
