import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/dashboard/widgets/desktop_bento_dashboard.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _initTestRepositories({
  Map<String, Object> initialPrefs = const <String, Object>{},
}) async {
  T.aktualnyJezyk = 0;
  SharedPreferences.setMockInitialValues(<String, Object>{
    'onboarding_completed': true,
    'kategoriaIndex': LicenseCategory.b.legacyIndex,
    'jezykIndex': AppLanguage.pl.legacyIndex,
    ...initialPrefs,
  });

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await QuestionRepository.instance.ensureInitialized();
  await ProgressRepository.instance.ensureInitialized();
  await RoadSignRepository.instance.ensureInitialized();
  await OskCourseRepository.instance.ensureInitialized();
  return prefs;
}

Widget _buildRouterApp({
  required SharedPreferences prefs,
  ThemeData? theme,
}) {
  final GoRouter router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/profile/statistics',
        builder: (_, __) => const Scaffold(body: Text('STATISTICS_SCREEN')),
      ),
      GoRoute(
        path: '/learn/category/:categoryId',
        builder: (_, __) => const Scaffold(body: Text('CATEGORY_SCREEN')),
      ),
      GoRoute(
        path: '/learn/traps',
        builder: (_, __) => const Scaffold(body: Text('TRAPS_SCREEN')),
      ),
      GoRoute(
        path: '/learn/saved',
        builder: (_, __) => const Scaffold(body: Text('SAVED_SCREEN')),
      ),
      GoRoute(
        path: '/learn/search',
        builder: (_, __) => const Scaffold(body: Text('SEARCH_SCREEN')),
      ),
      GoRoute(
        path: '/learn/flashcards',
        builder: (_, __) => const Scaffold(body: Text('FLASHCARDS_SCREEN')),
      ),
      GoRoute(
        path: '/learn',
        builder: (_, __) => const Scaffold(body: Text('LEARN_SCREEN')),
      ),
      GoRoute(
        path: '/exam',
        builder: (_, __) => const Scaffold(body: Text('EXAM_SCREEN')),
      ),
      GoRoute(
        path: '/knowledge',
        builder: (_, __) => const Scaffold(body: Text('KNOWLEDGE_SCREEN')),
      ),
      GoRoute(
        path: '/osk/course',
        builder: (_, __) => const Scaffold(body: Text('OSK_COURSE_SCREEN')),
      ),
      GoRoute(
        path: '/paywall',
        builder: (_, __) => const Scaffold(body: Text('PAYWALL_SCREEN')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
    child: MaterialApp.router(
      theme: theme ?? AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GlobalCommandPaletteDialog.resetShowingStateForTest();
  });

  group('Mobile Dashboard Bento 2x2 Clarity (PROMPT 08)', () {
    testWidgets(
      'prezentuje czystą siatkę Bento 2x2 pod kartą Hero bez zdublowanej karty _RandomWordExamCard',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories(
            initialPrefs: <String, Object>{
              'test_result_kat_1_index_0':
                  jsonEncode({'score': 70, 'maxPoints': 74}),
              'last_test_score_kat_1': 70,
            },
          );
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(393, 852);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_buildRouterApp(prefs: prefs));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('unified_hero_next_step_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('mobile_dashboard_bento_grid')),
          findsOneWidget,
        );

        // Usunięta zdublowana karta _RandomWordExamCard
        expect(
          find.text('Losowy Egzamin Państwowy WORD (32 pytania)'),
          findsNothing,
        );

        // 4 główne filary w układzie 2x2
        final Finder learnTile =
            find.byKey(const Key('dashboard_bento_tile_learn'));
        final Finder examTile =
            find.byKey(const Key('dashboard_bento_tile_exam'));
        final Finder savedTile =
            find.byKey(const Key('dashboard_bento_tile_saved'));
        final Finder signsTile =
            find.byKey(const Key('dashboard_bento_tile_signs'));

        expect(learnTile, findsOneWidget);
        expect(examTile, findsOneWidget);
        expect(savedTile, findsOneWidget);
        expect(signsTile, findsOneWidget);

        expect(find.text('Nauka działami'), findsOneWidget);
        expect(find.textContaining('pytań'), findsWidgets);
        expect(
          find.descendant(
            of: learnTile,
            matching: find.byType(LinearProgressIndicator),
          ),
          findsOneWidget,
        );

        expect(find.text('Symulacja Egzaminu'), findsOneWidget);
        expect(find.text('Zdanych: 1/40'), findsOneWidget);
        expect(find.text('Ostatni: 70 / 74 pkt'), findsOneWidget);

        expect(find.text('Powtórka Błędów i Zapisane'), findsOneWidget);
        expect(find.textContaining('do powtórki'), findsOneWidget);

        expect(find.text('Znaki Drogowe i Przepisy'), findsOneWidget);
        expect(find.text('418 znaków 1:1'), findsOneWidget);

        // Weryfikacja geometrii siatki 2x2 (położenie pod Hero i równe szerokości)
        final Rect heroRect = tester.getRect(
          find.byKey(const Key('unified_hero_next_step_card')),
        );
        final Rect learnRect = tester.getRect(learnTile);
        final Rect examRect = tester.getRect(examTile);
        final Rect savedRect = tester.getRect(savedTile);
        final Rect signsRect = tester.getRect(signsTile);

        expect(learnRect.top, greaterThan(heroRect.bottom));
        expect(learnRect.top, closeTo(examRect.top, 1.0));
        expect(savedRect.top, closeTo(signsRect.top, 1.0));
        expect(savedRect.top, greaterThan(learnRect.bottom));
        expect(learnRect.width, closeTo(examRect.width, 1.0));
        expect(savedRect.width, closeTo(signsRect.width, 1.0));
        expect(examRect.left, greaterThan(learnRect.right));
        expect(signsRect.left, greaterThan(savedRect.right));

        // Czyste białe karty #FFFFFF w Jasnym Motywie
        final Container tileContainer = tester.widget<Container>(
          find
              .descendant(
                of: learnTile,
                matching: find.byType(Container),
              )
              .first,
        );
        final BoxDecoration? decoration =
            tileContainer.decoration as BoxDecoration?;
        expect(decoration?.color, AppColors.lightCard);
      },
    );

    testWidgets(
      'MobileOskCourseBanner integruje przycisk dashboard_osk_voucher_button ("Kod OSK") wewnątrz karty i nawiguje poprawnie',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories(
            initialPrefs: <String, Object>{
              AppSettingsKeys.userJourneyMode:
                  AppUserJourneyMode.oskSchoolStudent.name,
            },
          );
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(393, 852);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_buildRouterApp(prefs: prefs));
        await tester.pumpAndSettle();

        final Finder bannerFinder =
            find.byKey(const Key('mobile_osk_course_banner'));
        final Finder voucherBtnFinder =
            find.byKey(const Key('dashboard_osk_voucher_button'));

        expect(bannerFinder, findsOneWidget);
        expect(find.byType(MobileOskCourseBanner), findsOneWidget);
        expect(
          find.text('Twój Kurs OSK – Przepustka do Auta'),
          findsOneWidget,
        );

        // Przycisk vouchera znajduje się WEWNĄTRZ karty MobileOskCourseBanner
        expect(
          find.descendant(of: bannerFinder, matching: voucherBtnFinder),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: voucherBtnFinder,
            matching: find.text('Kod OSK'),
          ),
          findsOneWidget,
        );
        expect(find.text('Aktywuj kod ze szkoły jazdy OSK'), findsNothing);

        // Brak luźnego TextButton poza kartą
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is TextButton &&
                w.key == const Key('dashboard_osk_voucher_button'),
          ),
          findsNothing,
        );

        // Kliknięcie "Kod OSK" otwiera OskVoucherRedeemSheet zamiast /osk/course
        await tester.ensureVisible(voucherBtnFinder);
        await tester.pumpAndSettle();
        await tester.tap(voucherBtnFinder);
        await tester.pumpAndSettle();

        expect(find.byType(OskVoucherRedeemSheet), findsOneWidget);
        expect(find.text('OSK_COURSE_SCREEN'), findsNothing);

        Navigator.of(tester.element(find.byType(OskVoucherRedeemSheet))).pop();
        await tester.pumpAndSettle();

        // Kliknięcie samej karty MobileOskCourseBanner otwiera /osk/course
        final Finder bannerTitleFinder =
            find.text('Twój Kurs OSK – Przepustka do Auta');
        await tester.ensureVisible(bannerTitleFinder);
        await tester.pumpAndSettle();
        await tester.tap(bannerTitleFinder);
        await tester.pumpAndSettle();
        expect(find.text('OSK_COURSE_SCREEN'), findsOneWidget);
      },
    );

    testWidgets(
      'każdy z 4 kafelków Bento 2x2 nawiguje do właściwej ścieżki aplikacji',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories();
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(393, 852);
        addTearDown(tester.view.reset);

        final List<(Key, String)> routes = <(Key, String)>[
          (const Key('dashboard_bento_tile_learn'), 'LEARN_SCREEN'),
          (const Key('dashboard_bento_tile_exam'), 'EXAM_SCREEN'),
          (const Key('dashboard_bento_tile_saved'), 'SAVED_SCREEN'),
          (const Key('dashboard_bento_tile_signs'), 'KNOWLEDGE_SCREEN'),
        ];

        for (final (Key tileKey, String expectedScreen) in routes) {
          await tester.pumpWidget(_buildRouterApp(prefs: prefs));
          await tester.pumpAndSettle();

          final Finder tileFinder = find.byKey(tileKey);
          await tester.ensureVisible(tileFinder);
          await tester.pumpAndSettle();
          await tester.tap(tileFinder);
          await tester.pumpAndSettle();

          expect(find.text(expectedScreen), findsOneWidget);
        }
      },
    );

    testWidgets(
      'renderuje się bez przepełnienia na 375x667 w Jasnym i Ciemnym Motywie oraz z większym tekstem',
      (WidgetTester tester) async {
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await _initTestRepositories(
            initialPrefs: <String, Object>{
              AppSettingsKeys.userJourneyMode:
                  AppUserJourneyMode.oskSchoolStudent.name,
            },
          );
        });

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(375, 667);
        addTearDown(tester.view.reset);

        for (final ThemeData theme in <ThemeData>[
          AppTheme.lightTheme,
          AppTheme.darkTheme,
        ]) {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(375, 667),
                disableAnimations: true,
              ),
              child: _buildRouterApp(prefs: prefs, theme: theme),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('mobile_dashboard_bento_grid')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('dashboard_osk_voucher_button')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }

        // Test dostępności z dużym skalowaniem tekstu (fallback do 1 kolumny)
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(375, 667),
              textScaler: TextScaler.linear(1.5),
            ),
            child: _buildRouterApp(prefs: prefs, theme: AppTheme.lightTheme),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('dashboard_bento_tile_signs')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
