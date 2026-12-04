import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_exam_protocol_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_b2b_sales_pitch_demo_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_voucher_print_preview_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> pumpSalesPitchScreen(
    WidgetTester tester, {
    Size surfaceSize = const Size(1440, 960),
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OskB2bSalesPitchDemoScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('OskB2bSavingsQuote unit calculations', () {
    test('calculates exact default savings for 45 students at 25 PLN', () {
      final OskB2bSavingsQuote quote = OskB2bSavingsQuote.calculate(
        monthlyStudents: 45,
        competitorTier: OskCompetitorTier.traditionalWithBook,
        pricingPlan: OskOurPricingPlan.schoolSubscription,
      );

      expect(quote.competitorAnnualCostPln, 13500);
      expect(quote.ourAnnualCostPln, 1788);
      expect(quote.annualSavingsPln, 11712);
      expect(quote.formattedCompetitorAnnual, '13 500 zł / rok');
      expect(quote.formattedOurAnnual, '1 788 zł / rok');
      expect(
        quote.formattedSavingsHeadline,
        '+11 712 zł zostaje w kieszeni OSK każdego roku!',
      );
    });

    test('calculates code package pricing for small school (10 students)', () {
      final OskB2bSavingsQuote quote = OskB2bSavingsQuote.calculate(
        monthlyStudents: 10,
        competitorTier: OskCompetitorTier.standardOnlineCodes,
        pricingPlan: OskOurPricingPlan.codePackage,
      );

      expect(quote.competitorAnnualCostPln, 2160);
      expect(quote.ourAnnualCostPln, 1188);
      expect(quote.annualSavingsPln, 972);
    });
  });

  group('OskB2bSalesPitchDemoScreen widget tests', () {
    testWidgets(
      'displays hero banner, comparison rows and recalculates savings live on slider and provider switch',
      (WidgetTester tester) async {
        await pumpSalesPitchScreen(tester);

        expect(
          find.text(
            'Zastąp przestarzałe płyty i drogie kody nowoczesną Platformą OSK z AI Instruktorem (Laptop + iPhone + Android)',
          ),
          findsOneWidget,
        );

        // Domyślna kalkulacja: 45 kursantów, 25 zł/os., Abonament 149 zł/mies.
        expect(find.text('45 kursantów / mies.'), findsOneWidget);
        expect(find.text('13 500 zł / rok'), findsOneWidget);
        expect(find.text('1 788 zł / rok'), findsOneWidget);
        expect(
          find.text('+11 712 zł zostaje w kieszeni OSK każdego roku!'),
          findsOneWidget,
        );

        // Przełączenie obecnego dostawcy na Standardowe kody online ~18 zł/os.
        final Finder onlineChip = find.byKey(
          const Key('b2b_competitor_standardOnlineCodes'),
        );
        await tester.ensureVisible(onlineChip);
        await tester.tap(onlineChip);
        await tester.pumpAndSettle();

        expect(find.text('9 720 zł / rok'), findsOneWidget);
        expect(
          find.text('+7 932 zł zostaje w kieszeni OSK każdego roku!'),
          findsOneWidget,
        );

        // Zmiana wartości suwaka na 100 kursantów / mies.
        final Slider slider = tester.widget<Slider>(
          find.byKey(const Key('b2b_students_slider')),
        );
        slider.onChanged?.call(100);
        await tester.pumpAndSettle();

        expect(find.text('100 kursantów / mies.'), findsOneWidget);
        expect(find.text('21 600 zł / rok'), findsOneWidget);
        expect(
          find.text('+19 812 zł zostaje w kieszeni OSK każdego roku!'),
          findsOneWidget,
        );

        // Przycisk + zwiększa liczbę kursantów do 101
        final Finder incrementButton = find.byKey(
          const Key('b2b_students_increment_button'),
        );
        await tester.ensureVisible(incrementButton);
        await tester.tap(incrementButton);
        await tester.pumpAndSettle();
        expect(find.text('101 kursantów / mies.'), findsOneWidget);

        // Weryfikacja obecności kluczowych pozycji tabeli porównawczej
        expect(
          find.text('AI Instruktor 24/7 tłumaczący skrzyżowania'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Oficjalne Znaki 1:1 SVG + Tablica Wykładowcy na rzutnik',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'CTA #1 opens OskAdminPortalScreen with Firebase Auth sign-in/registration form',
      (WidgetTester tester) async {
        final ProviderContainer container = await pumpSalesPitchScreen(tester);

        final Finder liveDemoCta = find.byKey(const Key('b2b_cta_live_demo'));
        await tester.ensureVisible(liveDemoCta);
        await tester.tap(liveDemoCta);
        await tester.pumpAndSettle();

        final OskAdminState adminState = container.read(oskAdminStateProvider);
        expect(adminState.isDemoMode, isFalse);
        expect(adminState.students, isEmpty);
        expect(find.byType(OskAdminPortalScreen), findsOneWidget);
        expect(find.byKey(const Key('osk_admin_email_field')), findsOneWidget);
      },
    );

    testWidgets(
      'CTA #2 opens trial package creator and generates 10 free PRO codes',
      (WidgetTester tester) async {
        await pumpSalesPitchScreen(tester);

        final Finder trialCta =
            find.byKey(const Key('b2b_cta_free_trial_codes'));
        await tester.ensureVisible(trialCta);
        await tester.tap(trialCta);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('b2b_trial_package_dialog')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('b2b_trial_school_name_input')),
          'OSK Alfa Warszawa',
        );
        await tester.tap(
          find.byKey(const Key('b2b_trial_generate_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('b2b_trial_generated_codes_list')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Wygenerowano 10 darmowych kodów PRO'),
          findsOneWidget,
        );
        expect(find.textContaining('10. OSK-'), findsOneWidget);
      },
    );

    testWidgets(
      'CTA #3 opens sample protocol A4 and QR cards preview',
      (WidgetTester tester) async {
        await pumpSalesPitchScreen(tester);

        final Finder sampleCta =
            find.byKey(const Key('b2b_cta_sample_protocol_qr'));
        await tester.ensureVisible(sampleCta);
        await tester.tap(sampleCta);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('b2b_sample_protocol_option')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('b2b_sample_qr_cards_option')),
          findsOneWidget,
        );

        // Otwarcie przykładowego Protokołu A4
        await tester.tap(find.byKey(const Key('b2b_sample_protocol_option')));
        await tester.pumpAndSettle();
        expect(find.byType(OskExamProtocolScreen), findsOneWidget);

        // Powrót i otwarcie arkusza kart QR A4
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(sampleCta);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('b2b_sample_qr_cards_option')));
        await tester.pumpAndSettle();
        expect(find.byType(OskVoucherPrintPreviewScreen), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly on mobile viewport without overflow',
      (WidgetTester tester) async {
        await pumpSalesPitchScreen(
          tester,
          surfaceSize: const Size(412, 892),
        );

        expect(find.byKey(const Key('b2b_hero_banner')), findsOneWidget);
        expect(find.byKey(const Key('b2b_calculator_card')), findsOneWidget);
        expect(
          find.byKey(const Key('b2b_comparison_section')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('b2b_cta_section')), findsOneWidget);
        // Sprawdź brak wyjątków renderowania (flutter test automatycznie failuje na RenderFlex overflow)
      },
    );
  });
}
