import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_history_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/screens/custom_exam_builder_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_internal_exam_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    await QuestionRepository.instance.ensureInitialized();
    await RoadSignRepository.instance.ensureInitialized();
  });

  setUp(() async {
    await prefs.clear();
  });

  Widget buildSubject({ThemeData? theme}) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: const ExamHubScreen(),
      ),
    );
  }

  group('ExamHubScreen - Minimalizacja 3 stref (PROMPT 21)', () {
    testWidgets(
        'Strefa 1: Hero WORD 1:1 prezentuje zasady i 3-opcjowy przełącznik trybu (Oficjalny / Treningowy / Nagła Śmierć)',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('exam_hub_zone1_hero')), findsOneWidget);
      expect(find.byKey(const Key('word_random_exam_card')), findsOneWidget);
      expect(
        find.text('32 pytania • 20 podst. + 12 spec. • próg 68/74 pkt'),
        findsOneWidget,
      );

      expect(find.byKey(const Key('exam_mode_official_option')), findsOneWidget);
      expect(find.byKey(const Key('exam_mode_training_option')), findsOneWidget);
      expect(
        find.byKey(const Key('exam_mode_sudden_death_option')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('exam_mode_sudden_death_option')));
      await tester.pumpAndSettle();

      expect(
        find.text('Rozpocznij Egzamin „Nagła Śmierć"'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('word_random_exam_start_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final examScreen =
          tester.widget<ExamQuestionScreen>(find.byType(ExamQuestionScreen));
      expect(examScreen.examFormat, ExamFormat.suddenDeath);
    });

    testWidgets(
        'Strefa 2: Wyświetla 3 kafelki trybów specjalnych (Kreator Własny, Tryb Stresu WORD, Egzamin Wewnętrzny OSK) oraz Historię Egzaminów',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('exam_hub_zone2_special_modes')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('exam_hub_special_modes_row')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('exam_hub_custom_builder_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('exam_hub_hardcore_stress_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('exam_hub_osk_internal_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('exam_hub_history_card')), findsOneWidget);

      // Nawigacja do Kreatora Własnego
      await tester.tap(find.byKey(const Key('exam_hub_custom_builder_button')));
      await tester.pumpAndSettle();
      expect(find.byType(CustomExamBuilderScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(CustomExamBuilderScreen))).pop();
      await tester.pumpAndSettle();

      // Nawigacja do Oficjalnego Egzaminu Wewnętrznego OSK
      await tester.tap(find.byKey(const Key('exam_hub_osk_internal_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OskInternalExamScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(OskInternalExamScreen))).pop();
      await tester.pumpAndSettle();

      // Nawigacja do Historii Egzaminów z Strefy 2
      await tester.tap(find.byKey(const Key('exam_hub_history_open_button')));
      await tester.pumpAndSettle();
      expect(find.byType(ExamHistoryScreen), findsOneWidget);
    });

    testWidgets(
        'Strefa 3: Sekcja 40 arkuszy obsługuje zwijanie/rozwijanie i filtry (Wszystkie, Nieukończone, Zdane, Do poprawy)',
        (WidgetTester tester) async {
      await prefs.setString(
        'test_result_kat_1_index_0',
        jsonEncode(<String, int>{'score': 70, 'maxPoints': 74}),
      );
      await prefs.setString(
        'test_result_kat_1_index_1',
        jsonEncode(<String, int>{'score': 61, 'maxPoints': 74}),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('exam_hub_zone3_training_sets')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Wszystkie (40)'), findsOneWidget);
      expect(find.text('Nieukończone (38)'), findsOneWidget);
      expect(find.text('Zdane (1)'), findsOneWidget);
      expect(find.text('Do poprawy (1)'), findsOneWidget);

      // Filtr: Zdane -> tylko Zestaw 1 (index 0)
      await tester.tap(find.byKey(const Key('exam_sets_filter_passed')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('training_set_card_0')), findsOneWidget);
      expect(find.byKey(const Key('training_set_card_1')), findsNothing);

      // Filtr: Do poprawy -> tylko Zestaw 2 (index 1)
      await tester.tap(find.byKey(const Key('exam_sets_filter_failed')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('training_set_card_0')), findsNothing);
      expect(find.byKey(const Key('training_set_card_1')), findsOneWidget);

      // Filtr: Nieukończone -> brak Zestawu 1 i 2, jest Zestaw 3 (index 2)
      await tester.tap(find.byKey(const Key('exam_sets_filter_unfinished')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('training_set_card_0')), findsNothing);
      expect(find.byKey(const Key('training_set_card_1')), findsNothing);
      expect(find.byKey(const Key('training_set_card_2')), findsOneWidget);

      // Zwijanie sekcji 40 arkuszy
      await tester.scrollUntilVisible(
        find.byKey(const Key('exam_training_sets_collapse_toggle')),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('exam_training_sets_collapse_toggle')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('exam_training_sets_filter_bar')),
        findsNothing,
      );
      expect(find.byKey(const Key('training_set_card_2')), findsNothing);

      // Ponowne rozwinięcie sekcji
      await tester.tap(
        find.byKey(const Key('exam_training_sets_collapse_toggle')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('exam_training_sets_filter_bar')),
        findsOneWidget,
      );
    });

    testWidgets(
        'Brak przepełnień układu na mobile (375x812) i w ciemnym motywie OLED',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildSubject(theme: AppTheme.darkTheme));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('exam_hub_zone1_hero')), findsOneWidget);
      expect(
        find.byKey(const Key('exam_hub_zone2_special_modes')),
        findsOneWidget,
      );
    });
  });
}
