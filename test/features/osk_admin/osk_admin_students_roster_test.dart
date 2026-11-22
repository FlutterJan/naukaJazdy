import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpAuthenticatedLiveDemoPortal(
  WidgetTester tester, {
  Size surfaceSize = const Size(1440, 960),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OskAdminPortalScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
  await tester.pumpAndSettle();
}

void main() {
  group('OskAdminStudentsRosterView', () {
    testWidgets(
      'filtruje kursantów pigułkami i wyszukuje na żywo po nazwisku, PKK oraz kodzie dostępu',
      (WidgetTester tester) async {
        await _pumpAuthenticatedLiveDemoPortal(tester);

        expect(
          find.byKey(const Key('osk_admin_students_roster_view')),
          findsOneWidget,
        );

        // 1. Filtr: Kursanci obcojęzyczni (UA/EN/DE)
        final Finder foreignChip = find.byKey(const Key('osk_roster_chip_foreign'));
        await Scrollable.ensureVisible(tester.element(foreignChip), alignment: 0.4);
        await tester.pumpAndSettle();
        await tester.tap(foreignChip);
        await tester.pumpAndSettle();

        expect(find.text('Dmytro Shevchenko'), findsOneWidget);
        expect(find.text('Zuzanna Kowalczyk'), findsNothing);

        // 2. Filtr: Brak aktywności > 7 dni
        final Finder inactiveChip = find.byKey(const Key('osk_roster_chip_inactive'));
        await Scrollable.ensureVisible(tester.element(inactiveChip), alignment: 0.4);
        await tester.pumpAndSettle();
        await tester.tap(inactiveChip);
        await tester.pumpAndSettle();

        expect(find.text('Mateusz Grabowski'), findsOneWidget);
        expect(find.text('Zuzanna Kowalczyk'), findsNothing);

        // 3. Filtr: Dopuszczony do jazd (Teoria zdana)
        final Finder theoryChip = find.byKey(
          const Key('osk_roster_chip_theory_passed'),
        );
        await Scrollable.ensureVisible(tester.element(theoryChip), alignment: 0.4);
        await tester.pumpAndSettle();
        await tester.tap(theoryChip);
        await tester.pumpAndSettle();

        expect(find.text('Zuzanna Kowalczyk'), findsOneWidget);
        expect(find.textContaining('🟢 MOŻE WSIĄŚĆ DO AUTA'), findsWidgets);

        // 4. Powrót do Wszyscy (25)
        final Finder allChip = find.byKey(const Key('osk_roster_chip_all'));
        await Scrollable.ensureVisible(tester.element(allChip), alignment: 0.4);
        await tester.pumpAndSettle();
        await tester.tap(allChip);
        await tester.pumpAndSettle();

        // Wyszukiwanie po nazwisku
        final Finder searchField = find.byKey(
          const Key('osk_admin_students_search_field'),
        );
        await tester.enterText(searchField, 'Kowalczyk');
        await tester.pumpAndSettle();

        expect(find.text('Zuzanna Kowalczyk'), findsOneWidget);
        expect(find.text('Mateusz Grabowski'), findsNothing);

        // Wyszukiwanie po numerze PKK (Taras Melnyk: 0261109201928374655)
        await tester.enterText(searchField, '0261109201928374655');
        await tester.pumpAndSettle();

        expect(find.text('Taras Melnyk'), findsOneWidget);
        expect(find.text('Zuzanna Kowalczyk'), findsNothing);

        // Wyszukiwanie po kodzie dostępu
        await tester.enterText(searchField, 'OSK-EXP-B30-001K');
        await tester.pumpAndSettle();

        expect(find.text('Zuzanna Kowalczyk'), findsOneWidget);
        expect(find.text('Taras Melnyk'), findsNothing);
      },
    );

    testWidgets(
      'dodaje nowego kursanta ręcznie przez formularz biura OSK i przypisuje mu kod',
      (WidgetTester tester) async {
        await _pumpAuthenticatedLiveDemoPortal(tester);

        await tester.ensureVisible(
          find.byKey(const Key('osk_roster_add_student_button')),
        );
        await tester.tap(
          find.byKey(const Key('osk_roster_add_student_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_roster_add_student_dialog')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('osk_add_student_name_field')),
          'Krzysztof Testowy',
        );
        await tester.enterText(
          find.byKey(const Key('osk_add_student_pkk_field')),
          '0261107778889990001',
        );
        await tester.enterText(
          find.byKey(const Key('osk_add_student_code_field')),
          'OSK-EXP-B30-NOWY',
        );

        await tester.tap(
          find.byKey(const Key('osk_add_student_submit_button')),
        );
        await tester.pumpAndSettle();

        // Licznik kursantów wzrósł z 25 do 26
        expect(find.text('Kursanci: 26'), findsOneWidget);
        expect(find.text('Krzysztof Testowy'), findsOneWidget);
        expect(find.textContaining('OSK-EXP-B30-NOWY'), findsWidgets);
        expect(find.textContaining('🟠 WYMAGA TEORII'), findsWidgets);

        // Wyszukanie nowo dodanego kursanta po jego przypisanym kodzie
        await tester.enterText(
          find.byKey(const Key('osk_admin_students_search_field')),
          'OSK-EXP-B30-NOWY',
        );
        await tester.pumpAndSettle();

        expect(find.text('Krzysztof Testowy'), findsOneWidget);
      },
    );
  });
}
