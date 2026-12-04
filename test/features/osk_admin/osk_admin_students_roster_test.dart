import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_bulk_import_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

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

  final ProviderContainer container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OskAdminPortalScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
        school: OskAdminTestFixtures.testSchoolProfile,
        students: OskAdminTestFixtures.buildDemo25Students(),
        instructors: OskAdminTestFixtures.testInstructors,
      );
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
        await tester.enterText(searchField, 'OSK-B30-001K');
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

    testWidgets(
      'masowy import CSV/PKK waliduje 19-cyfrowy PKK oraz duplikat PKK i importuje wyłącznie poprawne rekordy',
      (WidgetTester tester) async {
        await _pumpAuthenticatedLiveDemoPortal(tester);

        final Finder bulkButton = find.byKey(
          const Key('osk_admin_bulk_import_button'),
        );
        await tester.ensureVisible(bulkButton);
        await tester.tap(bulkButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_bulk_import_dialog')),
          findsOneWidget,
        );

        const String mixedCsv =
            'Imię i Nazwisko;PKK;Kategoria;Kontakt;Grupa\n'
            'Alicja Masowa;02611088899911122233;B;501 222 333;B-2026/11 Dzienna\n'
            'Błędny Dziewiętnastocyfrowy;0261108889991112223;B;502333444;B-2026/11 Dzienna\n'
            'Duplikat Tarasa;0261109201928374655;B;503444555;B-2026/11 Dzienna';

        await tester.enterText(
          find.byKey(const Key('osk_bulk_import_text_field')),
          mixedCsv,
        );
        await tester.pumpAndSettle();

        expect(find.text('Poprawne: 1'), findsOneWidget);
        expect(find.text('Błędne: 1'), findsOneWidget);
        expect(find.text('Duplikaty PKK: 1'), findsOneWidget);
        expect(
          find.textContaining('wymagane dokładnie 20 cyfr'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Duplikat numeru PKK'),
          findsWidgets,
        );

        await tester.tap(
          find.byKey(const Key('osk_bulk_import_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kursanci: 26'), findsOneWidget);
        expect(find.text('Alicja Masowa'), findsOneWidget);
        expect(find.text('Błędny Dziewiętnastocyfrowy'), findsNothing);
        expect(find.text('Duplikat Tarasa'), findsNothing);
      },
    );
  });

  group('OskAdminBulkImportService', () {
    test('parsuje poprawny CSV (;) oraz TSV z Excela (\\t) z zachowaniem wiodącego zera PKK', () {
      const String tsvFromExcel =
          'Imię i Nazwisko\tPKK\tKategoria\tKontakt\tGrupa\n'
          'Janina Wzorcowa\t0261 1088-8999 1112 2233\tKat. B\tjanina@osk.pl\tB-2026/11 Dzienna\n'
          'Marek Dwudziestocyfrowy\t02611088899911122244\tA\t600 700 800\tA-2026/11';

      final BulkStudentImportReport report =
          OskAdminBulkImportService.parseAndValidate(
        rawText: tsvFromExcel,
        existingStudents: const <OskAdminStudentRecord>[],
      );

      expect(report.detectedDelimiter, '\t');
      expect(report.hasHeaderRow, isTrue);
      expect(report.validRows.length, 2);
      expect(report.invalidRows, isEmpty);
      expect(report.duplicatePkkRows, isEmpty);
      expect(report.validRows[0].pkkNumber, '02611088899911122233');
      expect(report.validRows[0].category, 'B');
      expect(report.validRows[0].email, 'janina@osk.pl');
      expect(report.validRows[1].pkkNumber, '02611088899911122244');
      expect(report.validRows[1].category, 'A');
      expect(report.validRows[1].phone, '600 700 800');
    });

    test('odrzuca błędny 19-cyfrowy PKK i duplikaty PKK (z listy OSK oraz wewnątrz pliku)', () {
      final List<OskAdminStudentRecord> existing =
          OskAdminTestFixtures.buildDemo25Students();

      const String csvWithBomAndErrors =
          '\uFEFFImię i Nazwisko,PKK,Kategoria,Kontakt,Grupa\n'
          'Poprawny Kursant,02611055566677788899,B,500111222,B-2026/11\n'
          'Za Krótki PKK,0261105556667778889,B,500111333,B-2026/11\n'
          'Duplikat W Pliku,02611055566677788899,B,500111444,B-2026/11\n'
          'Duplikat Z Listy,0261109201928374655,B,500111555,B-2026/11';

      final BulkStudentImportReport report =
          OskAdminBulkImportService.parseBytes(
        Uint8List.fromList(utf8.encode(csvWithBomAndErrors)),
        existingStudents: existing,
      );

      expect(report.detectedDelimiter, ',');
      expect(report.validRows.length, 1);
      expect(report.validRows.first.fullName, 'Poprawny Kursant');
      expect(report.invalidRows.length, 1);
      expect(report.invalidRows.first.fullName, 'Za Krótki PKK');
      expect(report.invalidRows.first.errorReason, contains('20 cyfr'));
      expect(report.duplicatePkkRows.length, 2);
      expect(
        report.duplicatePkkRows.map((BulkStudentImportRow r) => r.fullName),
        containsAll(<String>['Duplikat W Pliku', 'Duplikat Z Listy']),
      );
    });
  });
}
