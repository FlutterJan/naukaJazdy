import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/gratulacje.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/mainPage.dart';
import 'package:nauka_jazdy/question.dart';
import 'package:nauka_jazdy/testy.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'kategoriaIndex': 0,
      'jezykIndex': 0,
    });
  });

  group('Settings modal, Testy count & Navigator.pop fixes', () {
    testWidgets('tapping license pill opens settings sheet and switches category and language without opening Question',
        (tester) async {
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: MainPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Otwórz modal ustawień z pigułki kategorii na MainPage (= DashboardScreen)
      await tester.tap(find.text('Kat. A'));
      await tester.pumpAndSettle();

      expect(find.text('Kategoria'), findsOneWidget);
      expect(find.text('Język'), findsOneWidget);

      // Wybór kategorii B (zamiast otwierania Question) zmienia kategorię na B
      await tester.tap(find.text('Kat. B'));
      await tester.pumpAndSettle();

      expect(find.byType(Question), findsNothing);
      expect(find.text('Kat. B'), findsWidgets);

      // Wybór języka ENG zmienia PL -> ENG i natychmiast odświeża ekran w tle
      await tester.tap(find.text('ENG'));
      await tester.pumpAndSettle();

      expect(find.byType(Question), findsNothing);
      expect(T.aktualnyJezyk, 1);
      expect(find.text('Hi, Driver!'), findsOneWidget);
    });

    testWidgets(
        'Testy renders random WORD exam hero mode and all 40 training sets matching MainPage',
        (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: Testy()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Symulacja Egzaminu Państwowego WORD (Losowy Arkusz)'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Zestawy Treningowe 1–40'),
        250,
        maxScrolls: 60,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Zestawy Treningowe 1–40'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Zestaw 1'),
        250,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Zestaw 1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Zestaw 40'),
        400,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Zestaw 40'), findsOneWidget);
    });

    testWidgets('Kategorie and Koniec back buttons pop cleanly via Navigator.pop',
        (tester) async {
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const Kategorie()),
                      ),
                      child: const Text('Go Kategorie'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const Koniec()),
                      ),
                      child: const Text('Go Koniec'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // Kategorie -> pop
      await tester.tap(find.text('Go Kategorie'));
      await tester.pumpAndSettle();
      expect(find.byType(Kategorie), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(Kategorie), findsNothing);
      expect(find.text('Go Kategorie'), findsOneWidget);

      // Koniec -> pop
      await tester.tap(find.text('Go Koniec'));
      await tester.pumpAndSettle();
      expect(find.byType(Koniec), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(Koniec), findsNothing);
      expect(find.text('Go Koniec'), findsOneWidget);
    });
  });
}
