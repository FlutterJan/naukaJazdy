import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/knowledge/dashboard_lights_screen.dart';
import 'package:nauka_jazdy/features/knowledge/models/dashboard_light_model.dart';

void main() {
  group('DashboardLights catalog & filtering', () {
    test('groups all 18 WORD dashboard lights across 3 color groups cleanly', () {
      expect(wordDashboardLights, hasLength(18));

      final red = filterDashboardLights(groupFilter: DashboardLightGroup.red);
      final yellow =
          filterDashboardLights(groupFilter: DashboardLightGroup.yellowAmber);
      final greenBlue =
          filterDashboardLights(groupFilter: DashboardLightGroup.greenBlue);

      expect(red, hasLength(6));
      expect(yellow, hasLength(7));
      expect(greenBlue, hasLength(5));

      expect(
        yellow.any((e) => e.id == 'esp_asr' && e.useAssetKontrolki),
        isTrue,
      );
      expect(
        greenBlue.any((e) => e.id == 'high_beam' && e.name.contains('NIEBIESKA')),
        isTrue,
      );

      final searchOil = filterDashboardLights(query: 'oleju');
      expect(searchOil, isNotEmpty);
      expect(searchOil.first.id, 'oil_pressure');
    });
  });

  group('DashboardLightsScreen UI & Modals', () {
    testWidgets(
        'renders all 3 color groups, utilizes kontrolki.png, filters and opens detail ModalBottomSheet',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const DashboardLightsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kontrolki na Desce Rozdzielczej'), findsOneWidget);
      expect(find.text('Czerwone — Ostrzegawcze'), findsOneWidget);
      expect(find.text('Żółte / Pomarańczowe — Ostrzegawczo-informacyjne'),
          findsOneWidget);

      // Filtracja do grupy czerwonej (6 kontrolek)
      await tester.tap(find.byKey(const Key('lights_group_red')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dashboard_light_oil_pressure')),
          findsOneWidget);
      expect(find.byKey(const Key('dashboard_light_check_engine')),
          findsNothing);

      // Kliknięcie kontrolki „Ciśnienie oleju silnikowego” otwiera wyjaśnienie
      await tester.tap(find.byKey(const Key('dashboard_light_oil_pressure')));
      await tester.pumpAndSettle();

      expect(find.text('Co oznacza?'), findsOneWidget);
      expect(find.text('Co należy zrobić podczas jazdy?'), findsOneWidget);
      expect(find.text('Wskazówka na egzamin WORD'), findsOneWidget);
      expect(find.textContaining('WYŁĄCZ SILNIK'), findsOneWidget);

      // Zamknięcie modala i sprawdzenie grupy Zielone/Niebieskie
      Navigator.of(tester.element(find.text('Co oznacza?'))).pop();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('lights_group_greenBlue')));
      await tester.tap(find.byKey(const Key('lights_group_greenBlue')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('dashboard_light_high_beam')),
        findsOneWidget,
      );

      // Wyszukiwarka na grupie Wszystkie
      await tester.ensureVisible(find.byKey(const Key('lights_group_all')));
      await tester.tap(find.byKey(const Key('lights_group_all')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('dashboard_lights_search_field')),
        'Check Engine',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dashboard_light_check_engine')),
          findsOneWidget);
      expect(
        find.byKey(const Key('dashboard_light_oil_pressure')),
        findsNothing,
      );
    });

    testWidgets('renders cleanly in OLED Dark Mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const DashboardLightsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kontrolki na Desce Rozdzielczej'), findsOneWidget);
      expect(
        find.byKey(const Key('dashboard_light_esp_asr')),
        findsOneWidget,
      );
    });
  });
}

