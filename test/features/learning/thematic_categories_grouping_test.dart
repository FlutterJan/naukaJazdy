import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/kategorie.dart';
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

      final cat0 = QuestionRepository.instance
          .getQuestionsForThematicCategory(0, 'B');
      await ProgressRepository.instance.resetCategoryProgress(
        thematicIndex: 0,
        licenseIndex: LicenseCategory.b.legacyIndex,
        questionIds: cat0.map((q) => q.id),
      );
      // 3 poprawne + 1 błędna = 4 opracowane, 75% poprawnych.
      for (int i = 0; i < 3; i++) {
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: cat0[i].id,
          isCorrect: true,
        );
      }
      await ProgressRepository.instance.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: cat0[3].id,
        isCorrect: false,
      );
    });
    return prefs;
  }

  Future<void> pumpCategoriesScreen(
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

  group('Thematic categories grouping and group filter pills in Kategorie', () {
    testWidgets(
      'displays 4 horizontal group filter pills, filters 22 categories into 3 logical ranges, and shows number, progress & accuracy on cards',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpCategoriesScreen(
          tester,
          prefs: prefs,
          surfaceSize: const Size(375, 812),
        );

        // 1. Pasek 4 pigułek filtrujących grupy tematyczne
        expect(
          find.byKey(const Key('learn_category_group_filter_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_category_group_filter_all')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_category_group_filter_signs')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_category_group_filter_traffic')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_category_group_filter_vehicle_law')),
          findsOneWidget,
        );

        // 2. Kafelek działu 01 pokazuje numer 01, tytuł, "opracowano X / Y pytań" i procent poprawnych
        final cat0Card = find.byKey(const ValueKey('category_card_0'));
        expect(cat0Card, findsOneWidget);
        expect(
          find.descendant(
            of: cat0Card,
            matching: find.byKey(const Key('category_number_0')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: cat0Card, matching: find.text('01')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: cat0Card,
            matching: find.text('Znaki ostrzegawcze'),
          ),
          findsOneWidget,
        );
        final cat0Total = QuestionRepository.instance
            .getQuestionsForThematicCategory(0, 'B')
            .length;
        expect(
          find.descendant(
            of: cat0Card,
            matching: find.text('opracowano 4 / $cat0Total pytań'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: cat0Card,
            matching: find.text('75% poprawnych'),
          ),
          findsOneWidget,
        );

        // 3. Filtr: Znaki i Sygnały (Działy 1–7 -> indeksy 0..6)
        final signsPill =
            find.byKey(const Key('learn_category_group_filter_signs'));
        await tester.ensureVisible(signsPill);
        await tester.tap(signsPill);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('learn_category_section_header_signs')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('learn_category_section_header_traffic')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('category_card_0')), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('category_card_6')),
          250,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.byKey(const ValueKey('category_card_6')), findsOneWidget);
        expect(find.byKey(const ValueKey('category_card_7')), findsNothing);

        // 4. Filtr: Pierwszeństwo i Manewry (Działy 8–15 -> indeksy 7..14)
        final trafficPill =
            find.byKey(const Key('learn_category_group_filter_traffic'));
        await tester.ensureVisible(trafficPill);
        await tester.tap(trafficPill);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('learn_category_section_header_traffic')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('category_card_7')), findsOneWidget);
        expect(find.byKey(const ValueKey('category_card_0')), findsNothing);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('category_card_14')),
          250,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.byKey(const ValueKey('category_card_14')), findsOneWidget);
        expect(find.byKey(const ValueKey('category_card_15')), findsNothing);

        // 5. Filtr: Pojazd, Ratownictwo i Prawo (Działy 16–22 -> indeksy 15..21)
        final vehicleLawPill =
            find.byKey(const Key('learn_category_group_filter_vehicle_law'));
        await tester.ensureVisible(vehicleLawPill);
        await tester.tap(vehicleLawPill);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('learn_category_section_header_vehicle_law')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('category_card_15')), findsOneWidget);
        expect(find.byKey(const ValueKey('category_card_14')), findsNothing);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('category_card_21')),
          250,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.byKey(const ValueKey('category_card_21')), findsOneWidget);
        expect(find.text('22'), findsWidgets);

        // 6. Wyszukiwanie po numerze i nazwie działu w ramach wybranej grupy + powrót do Wszystkie
        await tester.enterText(
          find.byKey(const Key('category_search_field')),
          'Pierwsza pomoc',
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('category_card_20')), findsOneWidget);
        expect(find.byKey(const ValueKey('category_card_15')), findsNothing);

        // Wyszukiwanie działu spoza aktywnej grupy -> pusty stan + reset filtrów
        await tester.enterText(
          find.byKey(const Key('category_search_field')),
          'Znaki ostrzegawcze',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Brak działów spełniających kryteria'),
          findsOneWidget,
        );
        await tester.tap(find.text('Wyczyść filtry'));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('category_card_0')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders all 3 thematic sections without overflow on Desktop 1440x900 in Dark Mode',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpCategoriesScreen(
          tester,
          prefs: prefs,
          surfaceSize: const Size(1440, 900),
          themeMode: ThemeMode.dark,
        );

        expect(
          find.byKey(const Key('learn_category_section_header_signs')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('learn_category_section_header_traffic')),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        expect(
          find.byKey(const Key('learn_category_section_header_traffic')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('learn_category_section_header_vehicle_law')),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        expect(
          find.byKey(const Key('learn_category_section_header_vehicle_law')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'mobile layout (375x812) keeps 4 status chips in one row and leaves ample space for categories',
      (WidgetTester tester) async {
        final prefs = await prepareRepositories(tester);
        await pumpCategoriesScreen(
          tester,
          prefs: prefs,
          surfaceSize: const Size(375, 812),
        );

        expect(
          find.byKey(const Key('learn_category_status_filter_bar')),
          findsOneWidget,
        );

        final Rect allRect = tester.getRect(find.text('Wszystkie (22)'));
        final Rect inProgRect = tester.getRect(find.text('W trakcie'));
        final Rect unfinRect = tester.getRect(find.text('Nieukończone'));
        final Rect masteredRect = tester.getRect(find.text('Opanowane (100%)'));

        expect((allRect.center.dy - inProgRect.center.dy).abs(), lessThanOrEqualTo(4.0));
        expect((inProgRect.center.dy - unfinRect.center.dy).abs(), lessThanOrEqualTo(4.0));
        expect((unfinRect.center.dy - masteredRect.center.dy).abs(), lessThanOrEqualTo(4.0));

        final Offset listTopLeft = tester.getTopLeft(
          find.byKey(const ValueKey('categories_list_all_0')),
        );
        expect(listTopLeft.dy, lessThan(300.0));

        final Offset cat0TopLeft =
            tester.getTopLeft(find.byKey(const ValueKey('category_card_0')));
        expect(cat0TopLeft.dy, lessThan(480.0));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
