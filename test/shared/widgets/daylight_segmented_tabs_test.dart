import 'dart:ui' show Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/shared/widgets/daylight_segmented_tabs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const List<DaylightTabItem> sampleItems = <DaylightTabItem>[
    DaylightTabItem(
      id: 'categories',
      label: 'Działy Pytań',
      icon: Icons.grid_view_rounded,
      badgeText: '22',
      tabKey: Key('tab_categories'),
    ),
    DaylightTabItem(
      id: 'osk_course',
      label: 'Kurs OSK',
      icon: Icons.school_rounded,
      badgeText: '30h',
      tabKey: Key('tab_osk_course'),
    ),
    DaylightTabItem(
      id: 'quick_training',
      label: 'Szybki Trening',
      icon: Icons.bolt_rounded,
      tabKey: Key('tab_quick_training'),
    ),
  ];

  group('DaylightSegmentedTabs', () {
    testWidgets(
      'renderuje poprawny wygląd Daylight Precision w trybie jasnym (Light Mode)',
      (WidgetTester tester) async {
        int selectedIndex = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            themeMode: ThemeMode.light,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) {
                    return DaylightSegmentedTabs(
                      key: const Key('segmented_tabs'),
                      items: sampleItems,
                      selectedIndex: selectedIndex,
                      onChanged: (int index) =>
                          setState(() => selectedIndex = index),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder rootFinder = find.byKey(const Key('segmented_tabs'));
        final Container outerContainer = tester.widget<Container>(
          find
              .descendant(
                of: rootFinder,
                matching: find.byType(Container),
              )
              .first,
        );
        final BoxDecoration outerDecoration =
            outerContainer.decoration! as BoxDecoration;
        expect(outerDecoration.color, AppColors.lightSurfaceElevated);
        expect(outerDecoration.borderRadius, BorderRadius.circular(16));
        expect(outerContainer.padding, const EdgeInsets.all(4));
        expect(
          (outerDecoration.border! as Border).top.color,
          AppColors.lightBorder,
        );

        // Aktywna zakładka 0: białe tło, lightCardShadows, tekst w700 + primary, ikona primary
        final Finder tab0Finder = find.byKey(const Key('tab_categories'));
        final AnimatedContainer tab0Container = tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: tab0Finder,
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final BoxDecoration tab0Decoration =
            tab0Container.decoration! as BoxDecoration;
        expect(tab0Decoration.color, Colors.white);
        expect(tab0Decoration.boxShadow, AppColors.lightCardShadows);

        final Text tab0Text = tester.widget<Text>(
          find.descendant(
            of: tab0Finder,
            matching: find.text('Działy Pytań'),
          ),
        );
        expect(tab0Text.style?.fontWeight, FontWeight.w700);
        expect(tab0Text.style?.color, AppColors.primary);

        final Icon tab0Icon = tester.widget<Icon>(
          find.descendant(
            of: tab0Finder,
            matching: find.byIcon(Icons.grid_view_rounded),
          ),
        );
        expect(tab0Icon.color, AppColors.primary);

        // Badge widoczne dla zakładki 0 i 1, brak dla 2
        expect(find.text('22'), findsOneWidget);
        expect(find.text('30h'), findsOneWidget);

        // Nieaktywna zakładka 1: przezroczyste tło, textSecondary
        final Finder tab1Finder = find.byKey(const Key('tab_osk_course'));
        final AnimatedContainer tab1Container = tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: tab1Finder,
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final BoxDecoration tab1Decoration =
            tab1Container.decoration! as BoxDecoration;
        expect(tab1Decoration.color, Colors.transparent);
        expect(tab1Decoration.boxShadow, isNull);

        // Kliknięcie zakładki 1 przełącza aktywny segment
        await tester.tap(tab1Finder);
        await tester.pumpAndSettle();

        expect(selectedIndex, 1);
        final AnimatedContainer tab1ActiveContainer =
            tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: tab1Finder,
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final BoxDecoration tab1ActiveDecoration =
            tab1ActiveContainer.decoration! as BoxDecoration;
        expect(tab1ActiveDecoration.color, Colors.white);
        expect(tab1ActiveDecoration.boxShadow, AppColors.lightCardShadows);
      },
    );

    testWidgets(
      'renderuje poprawny wygląd OLED Dark w trybie ciemnym (Dark Mode)',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: DaylightSegmentedTabs(
                  key: const Key('segmented_tabs_dark'),
                  items: sampleItems,
                  selectedIndex: 1,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder rootFinder = find.byKey(const Key('segmented_tabs_dark'));
        final Container outerContainer = tester.widget<Container>(
          find
              .descendant(
                of: rootFinder,
                matching: find.byType(Container),
              )
              .first,
        );
        final BoxDecoration outerDecoration =
            outerContainer.decoration! as BoxDecoration;
        expect(outerDecoration.color, AppColors.darkSurfaceElevated);

        final Finder activeTabFinder = find.byKey(const Key('tab_osk_course'));
        final AnimatedContainer activeContainer =
            tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: activeTabFinder,
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final BoxDecoration activeDecoration =
            activeContainer.decoration! as BoxDecoration;
        expect(activeDecoration.color, AppColors.darkCard);
        expect(activeDecoration.boxShadow, isNull);
        expect(activeDecoration.border, isA<Border>());
        expect(
          (activeDecoration.border! as Border).top.color,
          AppColors.primary.withValues(alpha: 0.45),
        );
      },
    );

    testWidgets(
      'obsługuje Semantics (selected/button), stan hover myszką, klawiaturę i disableAnimations',
      (WidgetTester tester) async {
        final SemanticsHandle semanticsHandle = tester.ensureSemantics();
        try {
          int selectedIndex = 0;

          Widget buildApp({required bool disableAnimations}) {
            return MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                themeMode: ThemeMode.light,
                home: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: StatefulBuilder(
                      builder: (BuildContext context, StateSetter setState) {
                        return DaylightSegmentedTabs(
                          items: sampleItems,
                          selectedIndex: selectedIndex,
                          onChanged: (int index) =>
                              setState(() => selectedIndex = index),
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          }

          await tester.pumpWidget(buildApp(disableAnimations: false));
          await tester.pumpAndSettle();

          // Sprawdzenie flag Semantics dla aktywnej i nieaktywnej zakładki
          final SemanticsNode tab0Semantics = tester.getSemantics(
            find.byKey(const Key('tab_categories')),
          );
          expect(tab0Semantics.flagsCollection.isButton, isTrue);
          expect(tab0Semantics.flagsCollection.isSelected, Tristate.isTrue);

          final SemanticsNode tab2Semantics = tester.getSemantics(
            find.byKey(const Key('tab_quick_training')),
          );
          expect(tab2Semantics.flagsCollection.isButton, isTrue);
          expect(tab2Semantics.flagsCollection.isSelected, Tristate.isFalse);

          // Domyślna animacja ma czas > 0
          final AnimatedContainer animatedBefore =
              tester.widget<AnimatedContainer>(
            find
                .descendant(
                  of: find.byKey(const Key('tab_categories')),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          expect(animatedBefore.duration, const Duration(milliseconds: 200));

          // Test hover myszką na nieaktywnej zakładce 2
          final TestGesture mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);
          await mouse.moveTo(
            tester.getCenter(find.byKey(const Key('tab_quick_training'))),
          );
          await tester.pumpAndSettle();

          final AnimatedContainer hoveredContainer =
              tester.widget<AnimatedContainer>(
            find
                .descendant(
                  of: find.byKey(const Key('tab_quick_training')),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          final BoxDecoration hoveredDecoration =
              hoveredContainer.decoration! as BoxDecoration;
          expect(hoveredDecoration.color, isNot(Colors.transparent));

          // Nawigacja z klawiatury (Tab -> fokus -> ArrowRight -> ArrowLeft)
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
          expect(selectedIndex, 1);

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
          expect(selectedIndex, 0);

          // Sprawdzenie respektowania MediaQuery.disableAnimationsOf(context)
          await tester.pumpWidget(buildApp(disableAnimations: true));
          await tester.pump();
          final AnimatedContainer animatedDisabled =
              tester.widget<AnimatedContainer>(
            find
                .descendant(
                  of: find.byKey(const Key('tab_categories')),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          expect(animatedDisabled.duration, Duration.zero);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'renderuje się bez przepełnienia (zero overflow) na wąskim ekranie 375px i desktopie 1440px',
      (WidgetTester tester) async {
        const List<DaylightTabItem> longItems = <DaylightTabItem>[
          DaylightTabItem(
            id: 'signs',
            label: 'Znaki (418)',
            icon: Icons.traffic_rounded,
            tabKey: Key('knowledge_tab_signs'),
          ),
          DaylightTabItem(
            id: 'simulators',
            label: 'Symulatory & Ściąga',
            icon: Icons.science_rounded,
            tabKey: Key('knowledge_tab_simulators'),
          ),
          DaylightTabItem(
            id: 'practical',
            label: 'Plac WORD & Auto',
            icon: Icons.directions_car_rounded,
            tabKey: Key('knowledge_tab_practical'),
          ),
        ];

        for (final Size surfaceSize in const <Size>[
          Size(375, 812),
          Size(1440, 900),
        ]) {
          await tester.binding.setSurfaceSize(surfaceSize);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: DaylightSegmentedTabs(
                    items: longItems,
                    selectedIndex: 0,
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.binding.setSurfaceSize(null);
      },
    );
  });
}
