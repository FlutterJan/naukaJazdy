import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Widget tests: DashboardScreen', () {
    testWidgets(
        'renders main dashboard, switches A/B/C/D/T license categories and navigates to learn & exam sections',
        (tester) async {
      T.aktualnyJezyk = 0;
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Poprawne renderowanie pulpitu głównego.
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text('Kat. B'), findsOneWidget);
      expect(find.text('Nauka działami'), findsOneWidget);
      expect(find.text('Symulacja Egzaminu'), findsOneWidget);

      // 2. Przełącznik kategorii prawa jazdy (A, B, C, D, T).
      for (final nextCat in const <LicenseCategory>[
        LicenseCategory.a,
        LicenseCategory.c,
        LicenseCategory.d,
        LicenseCategory.t,
        LicenseCategory.b,
      ]) {
        final currentCode = ProviderScope.containerOf(
          tester.element(find.byType(DashboardScreen)),
        ).read(appSettingsProvider).licenseCategory.code;

        await tester.tap(find.text('Kat. $currentCode'));
        await tester.pumpAndSettle();

        for (final option in LicenseCategory.values) {
          expect(find.text('Kat. ${option.code}'), findsWidgets);
        }

        await tester.tap(find.text('Kat. ${nextCat.code}').last);
        await tester.pumpAndSettle();

        // Zamykamy bottom sheet kliknięciem poza nim i weryfikujemy zmianę kategorii.
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(
          ProviderScope.containerOf(
            tester.element(find.byType(DashboardScreen)),
          ).read(appSettingsProvider).licenseCategory,
          nextCat,
        );
        expect(find.text('Kat. ${nextCat.code}'), findsOneWidget);
      }

      // 3. Nawigacja do działów nauki.
      await tester.ensureVisible(find.text('Nauka działami'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nauka działami'));
      await tester.pumpAndSettle();
      expect(find.byType(Kategorie), findsOneWidget);

      // Powrót do Dashboard przez NavigationBar.
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);

      // 4. Nawigacja do centrum egzaminu.
      await tester.ensureVisible(find.text('Symulacja Egzaminu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Symulacja Egzaminu'));
      await tester.pumpAndSettle();
      expect(find.byType(ExamHubScreen), findsOneWidget);
    });
  });
}
