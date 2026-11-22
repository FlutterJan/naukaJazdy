import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/signs/models/twin_signs_catalog.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/features/signs/widgets/twin_signs_duel_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapWithApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('katalog wordTwinSignsCatalog zawiera 25 par/trójek i spójne scenariusze', () {
    expect(wordTwinSignsCatalog.length, 25);

    final Set<String> allCodes = <String>{};
    for (final group in wordTwinSignsCatalog) {
      expect(group.entries.length, greaterThanOrEqualTo(2));
      expect(group.scenarios, isNotEmpty);
      for (final entry in group.entries) {
        allCodes.add(entry.canvasCode);
        expect(entry.allowedPl.trim(), isNotEmpty);
        expect(entry.forbiddenPl.trim(), isNotEmpty);
      }
      for (final scenario in group.scenarios) {
        expect(scenario.candidateCodes, contains(scenario.correctCode));
        expect(scenario.situationPl.trim(), isNotEmpty);
        expect(scenario.explanationPl.trim(), isNotEmpty);
      }
    }

    for (final requiredCode in const <String>[
      'B-35',
      'B-36',
      'A-6a',
      'A-6b',
      'A-6c',
      'A-5',
      'D-40',
      'D-42',
      'D-52',
      'C-13/16',
      'C-13/16-V',
      'B-21',
      'B-23',
      'D-6',
      'D-6b',
      'A-16',
      'P-12',
      'P-13',
      'P-14',
      'G-1a',
      'G-1b',
      'G-1c',
      'G-3',
      'G-4',
    ]) {
      expect(
        allCodes,
        contains(requiredCode),
        reason: 'Brak obowiązkowego znaku $requiredCode w katalogu 25 par',
      );
    }
  });

  testWidgets('Porównanie 1:1 wyświetla obie tarcze, tabelę różnic i nawiguje do kolejnej pary',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrapWithApp(
        const RoadSignQuizScreen(
          initialMode: RoadSignQuizMode.twinSigns,
          initialTwinSubMode: TwinSignsSubMode.compare,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1 / 25'), findsOneWidget);
    expect(find.text('B-35'), findsWidgets);
    expect(find.text('B-36'), findsWidgets);
    expect(find.byKey(const Key('twin_diff_table_card')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('twin_next_pair_button')));
    await tester.tap(find.byKey(const Key('twin_next_pair_button')));
    await tester.pump();

    expect(find.text('2 / 25'), findsOneWidget);
    expect(find.text('A-6a'), findsWidgets);
    expect(find.text('A-5'), findsWidgets);
  });

  testWidgets('Pojedynek WORD (8 s) pozwala wskazać właściwy znak i pokazuje wynik',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrapWithApp(
        const RoadSignQuizScreen(
          initialMode: RoadSignQuizMode.twinSigns,
          initialTwinSubMode: TwinSignsSubMode.duel,
          twinDuelQuestionCount: 2,
          twinDuelSecondsPerQuestion: 8,
          randomSeed: 42,
        ),
      ),
    );
    await tester.pump();

    // Timer startuje z 8 s.
    expect(
      find.descendant(
        of: find.byKey(const Key('twin_duel_timer_chip')),
        matching: find.text('8 s'),
      ),
      findsOneWidget,
    );

    // Wybierz pierwszą opcję z deterministycznej listy (seed=42 -> sprawdzamy odpowiedź).
    final firstOption = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('twin_duel_option_'),
    );
    expect(firstOption, findsAtLeastNWidgets(2));

    await tester.tap(firstOption.first);
    await tester.pump();

    expect(find.byKey(const Key('twin_duel_next_button')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('twin_duel_next_button')));
    await tester.tap(find.byKey(const Key('twin_duel_next_button')));
    await tester.pump();

    // Drugie pytanie -> poczekaj 8 sekund na timeout (test timera 8 s).
    await tester.pump(const Duration(seconds: 8));
    await tester.pump();

    expect(find.textContaining('Czas minął (8 s)'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('twin_duel_next_button')));
    await tester.tap(find.byKey(const Key('twin_duel_next_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('twin_duel_restart_button')), findsOneWidget);
  });

  testWidgets('RoadSignsHomeScreen posiada wejście do Bliźniaczych Znaków WORD',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrapWithApp(const RoadSignsHomeScreen()));
    await tester.pump();

    final twinCard = find.byKey(const Key('knowledge_twin_signs_button'));
    expect(twinCard, findsOneWidget);

    await tester.ensureVisible(twinCard);
    await tester.tap(twinCard);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('twin_diff_table_card')), findsOneWidget);
  });
}
