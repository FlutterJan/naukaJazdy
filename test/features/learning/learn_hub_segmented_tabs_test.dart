import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/kategorie.dart';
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
      await QuestionRepository.instance.ensureInitialized();
      await ProgressRepository.instance.ensureInitialized();
      await OskCourseRepository.instance.ensureInitialized(prefs: prefs);
    });
    return prefs;
  }

  Future<void> pumpLearnHub(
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
          home: const Kategorie(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Learn Hub 3-segment tabs in Kategorie', () {
    testWidgets(
      'renders DaylightSegmentedTabs with 3 tabs and switches between 22 categories, OSK Course and Quick Training on mobile (375x812)',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpLearnHub(
          tester,
          prefs: prefs,
          surfaceSize: const Size(375, 812),
        );

        // 1. Przełącznik segmentowy obecny z 3 zakładkami
        expect(
          find.byKey(const Key('learn_hub_segmented_tabs')),
          findsOneWidget,
        );
        expect(find.byType(DaylightSegmentedTabs), findsOneWidget);
        expect(find.byKey(const Key('learn_tab_categories')), findsOneWidget);
        expect(find.byKey(const Key('learn_tab_osk_course')), findsOneWidget);
        expect(
          find.byKey(const Key('learn_tab_quick_training')),
          findsOneWidget,
        );

        // Segment 0 domyślny: lista 22 działów tematycznych
        expect(find.byKey(const Key('category_search_field')), findsOneWidget);
        expect(find.text('Wszystkie (22)'), findsOneWidget);
        expect(find.text('Znaki ostrzegawcze'), findsOneWidget);
        expect(find.byType(OskCourseRoadmapScreen), findsNothing);

        // 2. Przełączenie na Segment 1: Kurs OSK (30h) osadzony bezpośrednio w /learn
        await tester.tap(find.byKey(const Key('learn_tab_osk_course')));
        await tester.pumpAndSettle();

        expect(find.byType(OskCourseRoadmapScreen), findsOneWidget);
        expect(
          find.byKey(const Key('osk_course_roadmap_screen')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_roadmap_scroll')), findsOneWidget);
        // Brak zdublowanego AppBara z osadzonego ekranu
        expect(find.byType(AppBar), findsOneWidget);

        // 3. Przełączenie na Segment 2: Szybki Trening
        await tester.tap(find.byKey(const Key('learn_tab_quick_training')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('learn_quick_training_view')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_quick_flashcards_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_quick_traps_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_quick_mistake_clinic_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_quick_search_card')),
          findsOneWidget,
        );
        expect(find.byType(OskCourseRoadmapScreen), findsNothing);

        // 4. Powrót do Segmentu 0: Działy Pytań
        await tester.tap(find.byKey(const Key('learn_tab_categories')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('category_search_field')), findsOneWidget);
        expect(find.text('Znaki ostrzegawcze'), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly in Dark Mode and Desktop 1440x900 without overflow across all 3 segments',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpLearnHub(
          tester,
          prefs: prefs,
          surfaceSize: const Size(1440, 900),
          themeMode: ThemeMode.dark,
        );

        expect(
          find.byKey(const Key('learn_hub_segmented_tabs')),
          findsOneWidget,
        );
        expect(find.text('Znaki ostrzegawcze'), findsOneWidget);

        await tester.tap(find.byKey(const Key('learn_tab_osk_course')));
        await tester.pumpAndSettle();
        expect(find.byType(OskCourseRoadmapScreen), findsOneWidget);

        await tester.tap(find.byKey(const Key('learn_tab_quick_training')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('learn_quick_motorcycle_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_quick_truck_bus_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_quick_tractor_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_quick_glossary_card')),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });
}
