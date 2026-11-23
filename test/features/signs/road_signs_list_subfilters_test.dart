import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_list_screen.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await RoadSignRepository.instance.ensureInitialized();
    await QuestionRepository.instance.ensureInitialized();
  });

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('RoadSignsListScreen Subfilters & Daylight Detail Screen', () {
    test(
        'resolveRoadSignSubfilters returns prefix families only for multi-family categories',
        () async {
      final repo = RoadSignRepository.instance;
      await repo.ensureInitialized();

      final additionalFilters = resolveRoadSignSubfilters(
        'additional',
        repo.getSignsForCategory('additional'),
      );
      expect(
        additionalFilters.map((f) => f.id).toList(),
        <String>['all', 'G', 'U', 'KP', 'AT_BT'],
      );
      expect(additionalFilters[0].count, 59);
      expect(additionalFilters[1].count, 9);
      expect(additionalFilters[2].count, 29);
      expect(additionalFilters[3].count, 12);
      expect(additionalFilters[4].count, 9);

      final lightsFilters = resolveRoadSignSubfilters(
        'traffic_lights',
        repo.getSignsForCategory('traffic_lights'),
      );
      expect(
        lightsFilters.map((f) => f.id).toList(),
        <String>['all', 'S_GENERAL', 'S_DIR', 'SB_ST'],
      );
      expect(lightsFilters[0].count, 23);
      expect(lightsFilters[1].count, 8);
      expect(lightsFilters[2].count, 8);
      expect(lightsFilters[3].count, 7);

      expect(
        resolveRoadSignSubfilters(
          'warning',
          repo.getSignsForCategory('warning'),
        ),
        isEmpty,
      );
      expect(
        resolveRoadSignSubfilters(
          'prohibition',
          repo.getSignsForCategory('prohibition'),
        ),
        isEmpty,
      );
    });

    testWidgets(
        'RoadSignsListScreen renders ChoiceChip subfilter bar for additional and filters G, U, KP, AT/BT',
        (tester) async {
      await RoadSignRepository.instance.ensureInitialized();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoadSignsListScreen(
            categoryId: 'additional',
            name: 'Znaki dodatkowe',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('signs_subfilter_bar')), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNWidgets(5));
      expect(find.text('Wszystkie'), findsOneWidget);
      expect(find.text('Kolejowe (G)'), findsOneWidget);
      expect(find.text('Urządzenia BRD (U)'), findsOneWidget);
      expect(find.text('Policjant (KP)'), findsOneWidget);
      expect(find.text('Tramwajowe (AT/BT)'), findsOneWidget);

      // Filtr: Kolejowe (G)
      await tester.tap(find.byKey(const Key('signs_subfilter_chip_G')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sign_list_row_G-1a')), findsOneWidget);
      expect(find.byKey(const ValueKey('sign_list_row_U-1a')), findsNothing);
      expect(find.byKey(const ValueKey('sign_list_row_KP-1')), findsNothing);

      // Filtr: Urządzenia BRD (U)
      await tester.tap(find.byKey(const Key('signs_subfilter_chip_U')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sign_list_row_U-1a')), findsOneWidget);
      expect(find.byKey(const ValueKey('sign_list_row_G-1a')), findsNothing);

      // Filtr: Policjant (KP)
      await tester.ensureVisible(
        find.byKey(const Key('signs_subfilter_chip_KP')),
      );
      await tester.tap(find.byKey(const Key('signs_subfilter_chip_KP')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sign_list_row_KP-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sign_list_row_U-1a')), findsNothing);

      // Filtr: Tramwajowe (AT/BT)
      await tester.ensureVisible(
        find.byKey(const Key('signs_subfilter_chip_AT_BT')),
      );
      await tester.tap(find.byKey(const Key('signs_subfilter_chip_AT_BT')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sign_list_row_AT-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sign_list_row_KP-1')), findsNothing);
    });

    testWidgets(
        'RoadSignsListScreen renders ChoiceChip subfilter bar for traffic_lights and hides it for single-family warning',
        (tester) async {
      await RoadSignRepository.instance.ensureInitialized();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoadSignsListScreen(
            categoryId: 'traffic_lights',
            name: 'Sygnalizacja Świetlna',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('signs_subfilter_bar')), findsOneWidget);
      expect(find.text('Ogólne (S-1..S-7)'), findsOneWidget);
      expect(find.text('Kierunkowe (S-3a..h)'), findsOneWidget);
      expect(find.text('Autobusy i Tramwaje (SB/ST)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('signs_subfilter_chip_S_DIR')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sign_list_row_S-3a')), findsOneWidget);
      expect(find.byKey(const ValueKey('sign_list_row_S-1')), findsNothing);

      await tester.ensureVisible(
        find.byKey(const Key('signs_subfilter_chip_SB_ST')),
      );
      await tester.tap(find.byKey(const Key('signs_subfilter_chip_SB_ST')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sign_list_row_SB')), findsOneWidget);
      expect(find.byKey(const ValueKey('sign_list_row_S-3a')), findsNothing);

      // Kategoria z jedną rodziną prefiksów (`warning`) nie wyświetla paska podfiltrów.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoadSignsListScreen(
            categoryId: 'warning',
            name: 'Znaki ostrzegawcze',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('signs_subfilter_bar')), findsNothing);
    });

    testWidgets(
        'RoadSignDetailScreen in Light Mode exposes 148px RoadSignBadge with interactiveZoomOnTap and all 5 clear sections',
        (tester) async {
      await RoadSignRepository.instance.ensureInitialized();
      await QuestionRepository.instance.ensureInitialized();
      final g3 = RoadSignRepository.instance.getSignByCode('G-3')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: RoadSignDetailScreen(initialSign: g3),
        ),
      );
      await tester.pumpAndSettle();

      final heroBadgeFinder = find.byWidgetPredicate(
        (w) =>
            w is RoadSignBadge &&
            w.code == 'G-3' &&
            w.size == 148 &&
            w.interactiveZoomOnTap,
      );
      expect(heroBadgeFinder, findsOneWidget);

      // Wyraźne rozdzielenie wszystkich 5 sekcji.
      expect(
        find.byKey(const Key('sign_section_legal_meaning')),
        findsOneWidget,
      );
      expect(find.text('Znaczenie prawne'), findsOneWidget);

      expect(find.byKey(const Key('sign_section_word_trap')), findsOneWidget);
      expect(find.text('Pułapka WORD'), findsOneWidget);

      expect(
        find.byKey(const Key('sign_section_penalty_2026')),
        findsOneWidget,
      );
      expect(find.text('Taryfikator 2026'), findsOneWidget);
      expect(find.textContaining('2000 zł'), findsOneWidget);

      expect(
        find.byKey(const Key('sign_section_similar_signs')),
        findsOneWidget,
      );
      expect(find.text('Znaki podobne'), findsOneWidget);
      expect(find.byKey(const Key('sign_contrast_G-4')), findsOneWidget);
      expect(find.byKey(const Key('sign_contrast_A-10')), findsOneWidget);

      expect(
        find.textContaining('Powiązane pytania egzaminacyjne ('),
        findsOneWidget,
      );

      // Powiększenie 1:1 po tapnięciu tarczy.
      await tester.tap(find.byKey(const Key('road_sign_zoom_trigger_G-3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('road_sign_zoom_modal')), findsOneWidget);

      await tester.tap(find.byKey(const Key('road_sign_zoom_close_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('road_sign_zoom_modal')), findsNothing);
    });

    testWidgets('RoadSignDetailScreen renders cleanly in Dark Mode OLED',
        (tester) async {
      await RoadSignRepository.instance.ensureInitialized();
      await QuestionRepository.instance.ensureInitialized();
      final b36 = RoadSignRepository.instance.getSignByCode('B-36')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: RoadSignDetailScreen(initialSign: b36),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('sign_section_legal_meaning')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('sign_section_word_trap')), findsOneWidget);
      expect(
        find.byKey(const Key('sign_section_penalty_2026')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('sign_section_similar_signs')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('sign_contrast_B-35')), findsOneWidget);
    });
  });
}
