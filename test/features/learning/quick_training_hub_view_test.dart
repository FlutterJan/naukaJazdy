import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/widgets/quick_training_hub_view.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  Future<void> pumpQuickTrainingHub(
    WidgetTester tester, {
    required Size surfaceSize,
    String licenseCode = 'B',
    ThemeMode themeMode = ThemeMode.light,
    bool disableAnimations = false,
    VoidCallback? onOpenTraps,
    QuickTrainingRouteNavigator? onNavigate,
  }) async {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: surfaceSize,
          disableAnimations: disableAnimations,
        ),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: Scaffold(
            body: QuickTrainingHubView(
              licenseCode: licenseCode,
              onOpenTraps: onOpenTraps,
              onNavigate: onNavigate,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('QuickTrainingHubView', () {
    testWidgets(
      'renders Section A (4 intensive tools) and Section B (4 specialist modules) on mobile 375x812 in Light Mode without overflow',
      (WidgetTester tester) async {
        await pumpQuickTrainingHub(
          tester,
          surfaceSize: const Size(375, 812),
          themeMode: ThemeMode.light,
        );

        expect(
          find.byKey(const Key('learn_quick_training_view')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('quick_training_section_intensive')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('quick_training_section_specialist')),
          findsOneWidget,
        );

        // Sekcja A: nagłówek + 4 karty
        expect(find.text('Intensywny Trening Egzaminacyjny'), findsOneWidget);
        expect(
          find.text('Szybkie Fiszki Egzaminacyjne PoRD 2026'),
          findsOneWidget,
        );
        expect(
          find.text('Top 100 Pułapek Egzaminacyjnych WORD'),
          findsOneWidget,
        );
        expect(
          find.text('Klinika Błędów AI — Terapia Naprawcza 3 min'),
          findsOneWidget,
        );
        expect(
          find.text('Zaawansowana Wyszukiwarka 3 549 Pytań'),
          findsOneWidget,
        );

        // Sekcja B: nagłówek + 4 karty
        expect(
          find.text('Moduły Specjalistyczne Kategorii i Obcokrajowców'),
          findsOneWidget,
        );
        expect(
          find.text('Moduł Motocyklowy Kat. A / A1 / A2 / AM'),
          findsOneWidget,
        );
        expect(
          find.text('Moduł Zawodowy Kat. C / C+E / D (Tachograf & Ładunki)'),
          findsOneWidget,
        );
        expect(
          find.text('Moduł Przyczep i Ciągników Kat. T / B+E'),
          findsOneWidget,
        );
        expect(
          find.text('Słownik Pojęć i Tryb Dwujęzyczny PL ↔ UA/EN/DE'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'navigates all 8 cards to their exact routes via callbacks and GoRouter',
      (WidgetTester tester) async {
        final List<String> visitedRoutes = <String>[];
        bool trapsCallbackInvoked = false;

        await pumpQuickTrainingHub(
          tester,
          surfaceSize: const Size(1280, 900),
          onOpenTraps: () {
            trapsCallbackInvoked = true;
          },
          onNavigate: (String route, WidgetBuilder _) async {
            visitedRoutes.add(route);
          },
        );

        final List<(Key, String?)> cardsToTap = <(Key, String?)>[
          (const Key('learn_quick_flashcards_card'), '/learn/flashcards'),
          (const Key('learn_quick_traps_card'), null),
          (const Key('learn_quick_mistake_clinic_card'), '/osk/mistake-clinic'),
          (const Key('learn_quick_search_card'), '/learn/search'),
          (const Key('learn_quick_motorcycle_card'), '/osk/motorcycle'),
          (const Key('learn_quick_truck_bus_card'), '/osk/truck-bus'),
          (const Key('learn_quick_tractor_card'), '/osk/tractor-trailer'),
          (const Key('learn_quick_glossary_card'), '/osk/glossary'),
        ];

        for (final (Key key, String? expectedRoute) in cardsToTap) {
          final Finder card = find.byKey(key);
          await tester.ensureVisible(card);
          await tester.tap(card);
          await tester.pumpAndSettle();
          if (expectedRoute != null) {
            expect(visitedRoutes.last, expectedRoute);
          }
        }

        expect(trapsCallbackInvoked, isTrue);
        expect(visitedRoutes, const <String>[
          '/learn/flashcards',
          '/osk/mistake-clinic',
          '/learn/search',
          '/osk/motorcycle',
          '/osk/truck-bus',
          '/osk/tractor-trailer',
          '/osk/glossary',
        ]);

        // Weryfikacja domyślnej nawigacji GoRouter (w tym /learn/traps) bez callbacków.
        final List<String> routerPushes = <String>[];
        final GoRouter router = GoRouter(
          initialLocation: '/learn',
          routes: [
            GoRoute(
              path: '/learn',
              builder: (_, __) => const Scaffold(
                body: QuickTrainingHubView(licenseCode: 'B'),
              ),
              routes: [
                GoRoute(
                  path: 'traps',
                  builder: (_, __) {
                    routerPushes.add('/learn/traps');
                    return const Scaffold(body: Text('Traps route'));
                  },
                ),
              ],
            ),
            GoRoute(
              path: '/osk/glossary',
              builder: (_, __) {
                routerPushes.add('/osk/glossary');
                return const Scaffold(body: Text('Glossary route'));
              },
            ),
          ],
        );

        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('learn_quick_traps_card')));
        await tester.pumpAndSettle();
        expect(find.text('Traps route'), findsOneWidget);

        router.pop();
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('learn_quick_glossary_card')),
        );
        await tester.tap(find.byKey(const Key('learn_quick_glossary_card')));
        await tester.pumpAndSettle();
        expect(find.text('Glossary route'), findsOneWidget);
        expect(routerPushes, const <String>['/learn/traps', '/osk/glossary']);
      },
    );

    testWidgets(
      'supports Dark OLED theme, desktop 1440x900 2-column grid, reduceMotion, and highlights active specialist category',
      (WidgetTester tester) async {
        await pumpQuickTrainingHub(
          tester,
          surfaceSize: const Size(1440, 900),
          licenseCode: 'A',
          themeMode: ThemeMode.dark,
          disableAnimations: true,
        );

        // Na desktopie dwie karty w pierwszym wierszu mają tę samą oś Y (układ 2x2).
        final Offset flashcardsTopLeft = tester.getTopLeft(
          find.byKey(const Key('learn_quick_flashcards_card')),
        );
        final Offset trapsTopLeft = tester.getTopLeft(
          find.byKey(const Key('learn_quick_traps_card')),
        );
        expect(flashcardsTopLeft.dy, equals(trapsTopLeft.dy));
        expect(trapsTopLeft.dx, greaterThan(flashcardsTopLeft.dx));

        // Karta motocyklowa dla kat. A ma wyróżnione obramowanie oraz pressedScale = 1.0 przy reduceMotion.
        final AppCard motorcycleCard = tester.widget<AppCard>(
          find.byKey(const Key('learn_quick_motorcycle_card')),
        );
        expect(motorcycleCard.pressedScale, 1.0);
        expect(
          motorcycleCard.borderColor,
          AppColors.proPurple.withValues(alpha: 0.55),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'integrates inside Kategorie Segment 2 (Szybki Trening)',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'kategoriaIndex': LicenseCategory.b.legacyIndex,
          'jezykIndex': AppLanguage.pl.legacyIndex,
        });
        late SharedPreferences prefs;
        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          await OskCourseRepository.instance.ensureInitialized(prefs: prefs);
        });

        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: ThemeMode.light,
              home: const Kategorie(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('learn_tab_quick_training')));
        await tester.pumpAndSettle();

        expect(find.byType(QuickTrainingHubView), findsOneWidget);
        expect(
          find.byKey(const Key('quick_training_section_intensive')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('quick_training_section_specialist')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
