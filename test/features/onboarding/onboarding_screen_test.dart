import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/onboarding/onboarding_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_voucher_redeem_sheet.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('3-step OnboardingScreen & first-launch redirect', () {
    testWidgets(
        'launches OnboardingScreen when onboarding_completed is false, saves choices across 3 steps and opens DashboardScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': false,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Pierwsze uruchomienie -> OnboardingScreen zamiast DashboardScreen
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);

      // Krok 1: języki z flagami i kategorie z domyślną rekomendowaną Kat. B
      expect(find.text('Polski'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Deutsch'), findsOneWidget);
      expect(find.text('Українська'), findsOneWidget);
      expect(find.text('Kategoria B'), findsOneWidget);
      expect(find.text('Samochód osobowy'), findsOneWidget);
      expect(find.text('Rekomendowana'), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('onboarding_lang_en')));
      await tester.pumpAndSettle();
      expect(T.aktualnyJezyk, AppLanguage.en.legacyIndex);

      await tester.ensureVisible(find.byKey(const ValueKey('onboarding_lang_pl')));
      await tester.tap(find.byKey(const ValueKey('onboarding_lang_pl')));
      await tester.pumpAndSettle();

      // Wybierz Kat. A, potem wróć do Kat. B
      await tester.ensureVisible(
        find.byKey(const ValueKey('onboarding_license_A')),
      );
      await tester.tap(find.byKey(const ValueKey('onboarding_license_A')));
      await tester.pumpAndSettle();
      expect(prefs.getInt('kategoriaIndex'), LicenseCategory.a.legacyIndex);

      await tester.ensureVisible(
        find.byKey(const ValueKey('onboarding_license_B')),
      );
      await tester.tap(find.byKey(const ValueKey('onboarding_license_B')));
      await tester.pumpAndSettle();
      expect(prefs.getInt('kategoriaIndex'), LicenseCategory.b.legacyIndex);

      // Przejście do Kroku 2
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('Kiedy masz egzamin w WORD?'), findsOneWidget);
      expect(
        find.text('Jeszcze nie mam terminu – uczę się we własnym tempie'),
        findsOneWidget,
      );
      expect(find.text('15 min / 50 pytań dziennie'), findsOneWidget);

      // Wybierz dzienny cel 25 min / 80 pytań
      await tester.ensureVisible(
        find.byKey(const ValueKey('onboarding_goal_25')),
      );
      await tester.tap(find.byKey(const ValueKey('onboarding_goal_25')));
      await tester.pumpAndSettle();
      expect(prefs.getInt('app_daily_goal_minutes'), 25);

      // Powrót do kroku 1 przyciskiem wstecz i ponowne przejście do kroku 3
      await tester.tap(find.byKey(const Key('onboarding_back_button')));
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();

      // Krok 3: Obietnica wartości i start nauki
      expect(find.text('3 / 3'), findsOneWidget);
      expect(
        find.text(
          'Twój plan na Kat. B: 100% oficjalnej bazy Ministerstwa Infrastruktury 2026',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Cel dzienny: 25 min / 80 pytań dziennie'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('onboarding_finish_button')));
      await tester.pumpAndSettle();

      expect(prefs.getBool('onboarding_completed'), isTrue);
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('skips onboarding when onboarding_completed is already true',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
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

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(OnboardingScreen), findsNothing);
    });

    testWidgets(
        'renders B2C vs OSK journey cards (>= 64px) in Light and Dark mode and opens OskVoucherRedeemSheet',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': false,
      });

      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        await RoadSignRepository.instance.ensureInitialized();
      });

      for (final ThemeData theme in <ThemeData>[
        AppTheme.lightTheme,
        AppTheme.darkTheme,
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              theme: theme,
              home: const OnboardingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder b2cCard = find.byKey(const Key('onboarding_mode_b2c'));
        final Finder oskCard = find.byKey(const Key('onboarding_mode_osk'));
        expect(b2cCard, findsOneWidget);
        expect(oskCard, findsOneWidget);
        expect(tester.getSize(b2cCard).height, greaterThanOrEqualTo(64.0));
        expect(tester.getSize(oskCard).height, greaterThanOrEqualTo(64.0));
        expect(
          find.text('Uczę się samodzielnie (Egzamin WORD)'),
          findsOneWidget,
        );
        expect(find.text('Mam kod ze szkoły jazdy OSK'), findsOneWidget);

        // Wybór karty OSK ustawia tryb oskSchoolStudent i odsłania przycisk wpisania kodu.
        await tester.tap(oskCard);
        await tester.pumpAndSettle();
        expect(
          prefs.getString(AppSettingsKeys.userJourneyMode),
          AppUserJourneyMode.oskSchoolStudent.name,
        );

        final Finder redeemBtn =
            find.byKey(const Key('onboarding_mode_osk_redeem_button'));
        expect(redeemBtn, findsOneWidget);
        await tester.ensureVisible(redeemBtn);
        await tester.tap(redeemBtn);
        await tester.pumpAndSettle();

        expect(find.byType(OskVoucherRedeemSheet), findsOneWidget);
        Navigator.of(tester.element(find.byType(OskVoucherRedeemSheet))).pop();
        await tester.pumpAndSettle();

        // Powrót do trybu B2C ukrywa przycisk vouchera przy karcie.
        await tester.ensureVisible(b2cCard);
        await tester.tap(b2cCard);
        await tester.pumpAndSettle();
        expect(
          prefs.getString(AppSettingsKeys.userJourneyMode),
          AppUserJourneyMode.selfStudyB2c.name,
        );
        expect(redeemBtn, findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  });
}

