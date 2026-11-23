import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/navigation/global_command_palette_dialog.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/layout/desktop_app_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RoadSignRepository signRepo;

  setUpAll(() {
    final String rawJson =
        File('assets/road_signs_pl.json').readAsStringSync();
    signRepo = RoadSignRepository.detached()..parseFromJsonString(rawJson);
  });

  setUp(() {
    GlobalCommandPaletteDialog.resetShowingStateForTest();
  });

  group('GlobalCommandPaletteIndex', () {
    test('indeksuje 25+ funkcji, 418 znaków, 22 moduły OSK oraz skok do /learn/search', () {
      expect(
        GlobalCommandPaletteIndex.builtInFeatures.length,
        greaterThanOrEqualTo(25),
      );
      expect(signRepo.allSigns.length, 418);
      expect(OskCourseCurriculumCatalog.allModules.length, 22);

      final index = GlobalCommandPaletteIndex(
        roadSignRepository: signRepo,
      );

      final emptyResult = index.search('');
      expect(emptyResult.sections.length, 1);
      expect(emptyResult.sections.first.headerTitle, 'Polecane skróty');
      expect(emptyResult.flatItems.length, 6);

      final b36 = index.search('B-36');
      expect(
        b36.flatItems.any((i) => i.roadSign?.code == 'B-36'),
        isTrue,
      );

      final u1a = index.search('U-1a');
      expect(
        u1a.flatItems.any((i) => i.roadSign?.code == 'U-1a'),
        isTrue,
      );

      final module10 = index.search('Moduł 10');
      expect(
        module10.flatItems.any((i) => i.oskModule?.moduleNumber == 10),
        isTrue,
      );

      final rko = index.search('RKO AED');
      expect(
        rko.flatItems.any((i) => i.route == '/osk/first-aid'),
        isTrue,
      );

      final questionJump = index.search('6852');
      expect(
        questionJump.flatItems.any(
          (i) =>
              i.group == CommandPaletteGroup.questionSearch &&
              i.route == '/learn/search?q=6852',
        ),
        isTrue,
      );
    });
  });

  group('GlobalCommandPaletteDialog widget', () {
    Future<void> openPalette(
      WidgetTester tester, {
      ThemeData? theme,
      Size surfaceSize = const Size(1440, 900),
      ValueChanged<CommandPaletteItem>? onItemSelected,
    }) async {
      await tester.binding.setSurfaceSize(surfaceSize);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: theme ?? AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  key: const Key('open_palette_btn'),
                  onPressed: () {
                    GlobalCommandPaletteDialog.show(
                      context,
                      roadSignRepository: signRepo,
                      onItemSelected: onItemSelected,
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open_palette_btn')));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'otwiera modal z natychmiastowym fokusem, pokazuje 6 polecanych skrótów i przeszukuje 4 grupy',
      (tester) async {
        await openPalette(tester);

        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );
        final inputFinder = find.byKey(const Key('global_command_palette_input'));
        expect(inputFinder, findsOneWidget);

        final TextField textField = tester.widget<TextField>(inputFinder);
        expect(textField.focusNode?.hasFocus, isTrue);

        expect(find.text('POLECANE SKRÓTY'), findsOneWidget);
        expect(find.text('6 wyników'), findsOneWidget);

        // Wyszukiwanie znaku drogowego z miniaturą RoadSignBadge(size: 36, showCodeLabel: false)
        await tester.enterText(inputFinder, 'B-20');
        await tester.pumpAndSettle();

        expect(find.text('ZNAKI DROGOWE'), findsOneWidget);
        final badgeFinder = find.byWidgetPredicate(
          (w) =>
              w is RoadSignBadge &&
              w.code == 'B-20' &&
              w.size == 36 &&
              w.showCodeLabel == false,
        );
        expect(badgeFinder, findsOneWidget);

        // Wyszukiwanie numeru ID pytania -> skok do Wyszukiwarki Pytań (/learn/search)
        await tester.enterText(inputFinder, '891');
        await tester.pumpAndSettle();
        expect(find.text('WYSZUKIWARKA PYTAŃ'), findsOneWidget);
        expect(
          find.text('Szukaj pytania #891 w bazie WORD'),
          findsOneWidget,
        );

        // Wyszukiwanie modułu OSK
        await tester.enterText(inputFinder, 'Moduł 10');
        await tester.pumpAndSettle();
        expect(find.text('WYKŁADY KURSU OSK'), findsOneWidget);
        expect(find.textContaining('Moduł 10:'), findsOneWidget);

        // Wyszukiwanie funkcji
        await tester.enterText(inputFinder, 'Łuk');
        await tester.pumpAndSettle();
        expect(find.text('FUNKCJE I SYMULATORY'), findsOneWidget);
        expect(
          find.textContaining('Symulator Placu Manewrowego / Łuk 2D'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'obsługuje nawigację strzałkami góra/dół, zatwierdzanie Enter oraz zamykanie Esc',
      (tester) async {
        CommandPaletteItem? selected;
        await openPalette(
          tester,
          onItemSelected: (item) => selected = item,
        );

        // W stanie pustym mamy 6 polecanych skrótów:
        // [0] Egzamin Państwowy WORD, [1] Symulator Placu / Łuk 2D, [2] RKO/AED
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pump();

        // Po Down, Down, Up zaznaczony jest indeks [1]: Symulator Placu / Łuk 2D
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(selected, isNotNull);
        expect(selected!.id, 'feature_yard_simulator');
        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsNothing,
        );

        // Ponowne otwarcie i zamknięcie klawiszem Escape
        selected = null;
        await tester.tap(find.byKey(const Key('open_palette_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(selected, isNull);
        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'otwiera się skrótem Ctrl+K oraz Cmd+K z GlobalCommandPaletteShortcutScope',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) => GlobalCommandPaletteShortcutScope(
                child: Scaffold(
                  body: Focus(
                    autofocus: true,
                    child: Center(
                      child: Builder(
                        builder: (_) => const Text('Ekran główny'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Ctrl+K
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsNothing,
        );

        // Cmd+K
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renderuje się bez błędów przepełnienia w Dark Mode i na wąskim ekranie mobilnym 375x667',
      (tester) async {
        await openPalette(
          tester,
          theme: AppTheme.darkTheme,
          surfaceSize: const Size(375, 667),
        );
        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'przycisk w DesktopSidebar otwiera GlobalCommandPaletteDialog',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: DesktopAppScaffold(
                activeDestination: DesktopNavDestination.dashboard,
                onDestinationSelected: (_) {},
                theoryProgressOverride: 0.5,
                body: const Center(child: Text('Body')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sidebarBtn =
            find.byKey(const Key('desktop_sidebar_command_palette_button'));
        expect(sidebarBtn, findsOneWidget);
        await tester.tap(sidebarBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('global_command_palette_modal')),
          findsOneWidget,
        );
      },
    );
  });
}
