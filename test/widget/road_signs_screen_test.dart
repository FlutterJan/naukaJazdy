import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_list_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Widget tests: RoadSignsHomeScreen & offline JSON', () {
    testWidgets(
        'loads offline road signs from assets/road_signs_pl.json, filters A-1 and B-20 cleanly and never shows network error',
        (tester) async {
      T.aktualnyJezyk = 0;
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await RoadSignRepository.instance.ensureInitialized();
      });

      expect(RoadSignRepository.instance.isInitialized, isTrue);
      expect(RoadSignRepository.instance.allSigns.length, greaterThan(200));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RoadSignsHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Brak znaków lub problem z połączeniem.'),
        findsNothing,
      );

      // Wyszukiwarka filtruje znaki po kodzie A-1 i B-20.
      await tester.enterText(find.byKey(const Key('signs_global_search_field')), 'A-1');
      await tester.pumpAndSettle();
      expect(find.text('A-1'), findsWidgets);
      expect(
        find.text('Brak znaków lub problem z połączeniem.'),
        findsNothing,
      );

      await tester.enterText(find.byKey(const Key('signs_global_search_field')), 'B-20');
      await tester.pumpAndSettle();
      expect(find.text('B-20'), findsWidgets);
      expect(
        find.text('Brak znaków lub problem z połączeniem.'),
        findsNothing,
      );

      // Otwieramy również ekran listy konkretnej kategorii ("Ostrzegawcze") i sprawdzamy brak błędu sieci.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RoadSignsListScreen(
              categoryId: 'warning',
              name: 'Znaki ostrzegawcze',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Brak znaków lub problem z połączeniem.'),
        findsNothing,
      );
      expect(find.text('A-1'), findsWidgets);
    });
  });
}
