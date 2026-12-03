import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/daylight_segmented_tabs.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  Future<SharedPreferences> prepareRepositories(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'kategoriaIndex': LicenseCategory.b.legacyIndex,
      'jezykIndex': AppLanguage.pl.legacyIndex,
    });
    late SharedPreferences prefs;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      await RoadSignRepository.instance.ensureInitialized();
    });
    return prefs;
  }

  Future<void> pumpKnowledgeHub(
    WidgetTester tester, {
    required SharedPreferences prefs,
    required Size surfaceSize,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    tester.view.physicalSize = surfaceSize;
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
          themeMode: themeMode,
          home: const RoadSignsHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('RoadSignsHomeScreen 3-segment DaylightSegmentedTabs UX', () {
    testWidgets(
      'renders 3 tabs above Tab 0 search field, isolates cards per tab and shows 10 categories by default on mobile (375x812)',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpKnowledgeHub(
          tester,
          prefs: prefs,
          surfaceSize: const Size(375, 812),
        );

        final searchFinder =
            find.byKey(const Key('signs_global_search_field'));
        final tabsFinder =
            find.byKey(const Key('knowledge_hub_segmented_tabs'));
        expect(searchFinder, findsOneWidget);
        expect(tabsFinder, findsOneWidget);
        expect(find.byType(DaylightSegmentedTabs), findsOneWidget);

        // Pole wyszukiwarki znajduje się wewnątrz zakładki 0 (Znaki), bezpośrednio pod paskiem segmentowym.
        expect(
          tester.getTopLeft(searchFinder).dy,
          greaterThan(tester.getBottomLeft(tabsFinder).dy - 1),
        );

        // 3 wymagane zakładki z odpowiednimi kluczami i etykietami.
        expect(find.byKey(const Key('knowledge_tab_signs')), findsOneWidget);
        expect(
          find.byKey(const Key('knowledge_tab_simulators')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_tab_practical')),
          findsOneWidget,
        );
        expect(find.text('Znaki'), findsOneWidget);
        expect(find.text('418'), findsOneWidget);

        // Tab 0 (domyślny): widoczny katalog 10 kategorii znaków + moduły znakowe.
        expect(find.byKey(const Key('signs_quiz_button')), findsOneWidget);
        expect(
          find.byKey(const Key('knowledge_twin_signs_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_classroom_board_button')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('sign_cat_warning')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('sign_cat_prohibition')),
          findsOneWidget,
        );

        // Karty z zakładek 1 i 2 nie zaśmiecają domyślnego widoku znaków.
        expect(
          find.byKey(const Key('knowledge_broken_priority_simulator_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('knowledge_intersections_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('knowledge_cheatsheet_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('knowledge_practical_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('knowledge_lights_button')), findsNothing);
        expect(
          find.byKey(const Key('knowledge_lessons_button')),
          findsNothing,
        );

        // Przełączenie na Tab 1: Symulatory & Ściąga.
        await tester.tap(find.byKey(const Key('knowledge_tab_simulators')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('signs_global_search_field')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('knowledge_broken_priority_simulator_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_intersections_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_cheatsheet_button')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('sign_cat_warning')), findsNothing);
        expect(
          find.byKey(const Key('knowledge_practical_button')),
          findsNothing,
        );

        // Przełączenie na Tab 2: Plac WORD & Auto.
        await tester.tap(find.byKey(const Key('knowledge_tab_practical')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('signs_global_search_field')),
          findsNothing,
        );

        expect(
          find.byKey(const Key('knowledge_practical_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('knowledge_lights_button')), findsOneWidget);
        expect(
          find.byKey(const Key('knowledge_lessons_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_broken_priority_simulator_button')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('sign_cat_warning')), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'search inside Tab 0 (Znaki) filters signs immediately, restores categories on clear, and hides on Tab 1 & Tab 2',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpKnowledgeHub(
          tester,
          prefs: prefs,
          surfaceSize: const Size(375, 812),
        );

        // Wyszukiwanie B-36 w zakładce 0 (Znaki).
        await tester.enterText(
          find.byKey(const Key('signs_global_search_field')),
          'B-36',
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('signs_global_search_field')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sign_search_row_B-36')),
          findsOneWidget,
        );
        expect(find.text('Zakaz zatrzymywania się'), findsOneWidget);
        expect(find.byKey(const ValueKey('sign_cat_warning')), findsNothing);

        // Wyczyszczenie wyszukiwarki przywraca siatkę 10 kategorii w zakładce 0.
        await tester
            .tap(find.byKey(const Key('signs_global_search_clear_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('sign_cat_warning')), findsOneWidget);

        // Wyszukanie A-7 i przełączenie na Tab 1 ukrywa wyszukiwarkę i czyści filtr.
        await tester.enterText(
          find.byKey(const Key('signs_global_search_field')),
          'A-7',
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('sign_search_row_A-7')),
          findsOneWidget,
        );
        expect(find.text('Ustąp pierwszeństwa'), findsOneWidget);

        await tester.tap(find.byKey(const Key('knowledge_tab_simulators')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('signs_global_search_field')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('knowledge_cheatsheet_button')),
          findsOneWidget,
        );

        // Powrót na Tab 0 przywraca czysty katalog znaków z wyszukiwarką.
        await tester.tap(find.byKey(const Key('knowledge_tab_signs')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('signs_global_search_field')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('sign_cat_warning')), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly in Dark Mode and Desktop 1440x900 across all 3 segments without overflow',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpKnowledgeHub(
          tester,
          prefs: prefs,
          surfaceSize: const Size(1440, 900),
          themeMode: ThemeMode.dark,
        );

        expect(
          find.byKey(const Key('knowledge_hub_segmented_tabs')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('sign_cat_warning')), findsOneWidget);

        await tester.tap(find.byKey(const Key('knowledge_tab_simulators')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('knowledge_broken_priority_simulator_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('knowledge_tab_practical')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('knowledge_practical_button')),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PROMPT 17: Tab 0 shows compact training strip, all 10 categories with PNG previews & counts above the fold on mobile (375x812)',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpKnowledgeHub(
          tester,
          prefs: prefs,
          surfaceSize: const Size(375, 812),
        );

        final trainingRowFinder =
            find.byKey(const Key('knowledge_signs_training_row'));
        final gridFinder = find.byKey(const Key('signs_categories_grid'));
        expect(trainingRowFinder, findsOneWidget);
        expect(gridFinder, findsOneWidget);

        // Wiersz treningowy zawiera wymagany tekst i klucze akcji.
        expect(find.text('Quiz ze znaków drogowych'), findsOneWidget);
        expect(find.byKey(const Key('signs_quiz_button')), findsOneWidget);
        expect(
          find.byKey(const Key('knowledge_twin_signs_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('knowledge_classroom_board_button')),
          findsOneWidget,
        );

        // Siatka 10 kategorii bezpośrednio pod kompaktowym wierszem treningu.
        expect(
          tester.getTopLeft(gridFinder).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(trainingRowFinder).dy),
        );

        // Wszystkie 10 kategorii obecne z autentycznymi tarczami RoadSignBadge (PNG 1:1) i licznikiem.
        expect(
          find.descendant(of: gridFinder, matching: find.byType(RoadSignBadge)),
          findsNWidgets(10),
        );
        for (final meta in roadSignCategoriesMeta) {
          final catFinder = find.byKey(ValueKey('sign_cat_${meta.id}'));
          expect(catFinder, findsOneWidget);
          final count =
              RoadSignRepository.instance.getSignsForCategory(meta.id).length;
          expect(
            find.descendant(
              of: catFinder,
              matching: find.text('$count znaków'),
            ),
            findsOneWidget,
          );
          // Kategoria widoczna bezpośrednio na pierwszym ekranie 375x812 (bottom <= 812).
          expect(tester.getBottomLeft(catFinder).dy, lessThanOrEqualTo(812.0));
        }

        // Układ 2-kolumnowy na mobile: pierwsza i druga kategoria w tym samym wierszu.
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('sign_cat_mandatory'))).dy,
          closeTo(
            tester
                .getTopLeft(find.byKey(const ValueKey('sign_cat_prohibition')))
                .dy,
            1.0,
          ),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('sign_cat_horizontal'))).dy,
          greaterThan(
            tester
                    .getBottomLeft(
                      find.byKey(const ValueKey('sign_cat_mandatory')),
                    )
                    .dy -
                1.0,
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PROMPT 17: Tab 0 adapts category grid to 3 columns on tablet (768x1024) and 5 columns + single training row on desktop (1440x900)',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);

        // Tablet 768x1024 -> 3 kolumny w siatce + 1 poziomy wiersz treningu.
        await pumpKnowledgeHub(
          tester,
          prefs: prefs,
          surfaceSize: const Size(768, 1024),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('sign_cat_mandatory'))).dy,
          closeTo(
            tester
                .getTopLeft(find.byKey(const ValueKey('sign_cat_horizontal')))
                .dy,
            1.0,
          ),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('sign_cat_additional'))).dy,
          greaterThan(
            tester
                .getBottomLeft(find.byKey(const ValueKey('sign_cat_mandatory')))
                .dy,
          ),
        );
        expect(tester.takeException(), isNull);

        // Desktop 1440x900 -> 5 kolumn w siatce i 3 karty treningowe w 1 rzędzie.
        await pumpKnowledgeHub(
          tester,
          prefs: prefs,
          surfaceSize: const Size(1440, 900),
        );
        expect(
          tester.getTopLeft(find.byKey(const Key('signs_quiz_button'))).dy,
          closeTo(
            tester
                .getTopLeft(
                  find.byKey(const Key('knowledge_classroom_board_button')),
                )
                .dy,
            1.0,
          ),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('sign_cat_mandatory'))).dy,
          closeTo(
            tester
                .getTopLeft(
                  find.byKey(const ValueKey('sign_cat_traffic_lights')),
                )
                .dy,
            1.0,
          ),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('sign_cat_information'))).dy,
          greaterThan(
            tester
                .getBottomLeft(find.byKey(const ValueKey('sign_cat_mandatory')))
                .dy,
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
