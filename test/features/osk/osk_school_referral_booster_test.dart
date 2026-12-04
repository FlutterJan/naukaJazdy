import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_referral_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_review_booster_card.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    OskSchoolReferralService.instance.resetForTesting();
  });

  const OskSchoolBrandingModel testBranding = OskSchoolBrandingModel(
    schoolId: 'AUTOSTART',
    schoolName: 'OSK Auto-Start Wrocław',
    city: 'Wrocław',
    phoneNumber: '+48 71 780 42 10',
    websiteUrl: 'https://osk-autostart.pl',
    googleMapsReviewUrl: 'https://g.page/r/osk-autostart-wroclaw/review',
    referralBonusText:
        'Poleć nasz OSK znajomemu – otrzymasz 1 godzinę jazdy doszkalającej przed WORD gratis!',
  );

  test('OskSchoolBrandingModel zachowuje googleMapsReviewUrl i referralBonusText w JSON oraz tokenie vouchera', () {
    final Map<String, Object?> json = testBranding.toJson();
    final OskSchoolBrandingModel fromJson =
        OskSchoolBrandingModel.fromJson(json);
    expect(fromJson.googleMapsReviewUrl, testBranding.googleMapsReviewUrl);
    expect(fromJson.referralBonusText, testBranding.referralBonusText);

    final String token = testBranding.encodeVoucherMetadataToken();
    final OskSchoolBrandingModel? decoded =
        OskSchoolBrandingModel.tryDecodeVoucherMetadataToken(token);
    expect(decoded, isNotNull);
    expect(decoded!.googleMapsReviewUrl, testBranding.googleMapsReviewUrl);
    expect(decoded.referralBonusText, testBranding.referralBonusText);
  });

  test('OskSchoolReviewBoosterCard.shouldDisplay reaguje na wynik >= 68/74 lub 15 modułów', () {
    expect(
      OskSchoolReviewBoosterCard.shouldDisplay(
        internalExamScore: 67,
        passedModulesCount: 14,
        hasPassedInternalExam: false,
      ),
      isFalse,
    );
    expect(
      OskSchoolReviewBoosterCard.shouldDisplay(
        internalExamScore: 68,
        passedModulesCount: 10,
      ),
      isTrue,
    );
    expect(
      OskSchoolReviewBoosterCard.shouldDisplay(
        passedModulesCount: 15,
      ),
      isTrue,
    );
    expect(
      OskSchoolReviewBoosterCard.shouldDisplay(
        hasPassedInternalExam: true,
      ),
      isTrue,
    );
  });

  testWidgets('Karta OskSchoolReviewBoosterCard zbiera kliknięcie 5★ Google Maps oraz generuje polecenie z kodem kursanta', (WidgetTester tester) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final OskSchoolReferralService service =
        OskSchoolReferralService.detached(prefs: prefs);

    Uri? launchedUri;
    String? sharedMessage;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: OskSchoolReviewBoosterCard(
                branding: testBranding,
                studentName: 'Jan Kowalski',
                pkkNumber: '12345678901234567890',
                internalExamScore: 71,
                passedModulesCount: 15,
                hasPassedInternalExam: true,
                referralService: service,
                onLaunchUrl: (Uri uri) async {
                  launchedUri = uri;
                  return true;
                },
                onShareMessage: (String message) async {
                  sharedMessage = message;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('osk_school_review_booster_card')),
      findsOneWidget,
    );
    expect(
      find.textContaining('⭐ Oceń swoją szkołę jazdy OSK Auto-Start Wrocław na 5 gwiazdek'),
      findsOneWidget,
    );
    expect(
      find.textContaining('📲 Wyślij znajomemu zaproszenie na kurs w OSK Auto-Start Wrocław'),
      findsOneWidget,
    );
    expect(
      find.textContaining('1 godzinę jazdy doszkalającej przed WORD gratis'),
      findsOneWidget,
    );

    // 1. Kliknięcie przycisku oceny 5★ Google Maps
    await tester.tap(find.byKey(const Key('osk_review_booster_rate_button')));
    await tester.pumpAndSettle();

    expect(
      launchedUri.toString(),
      'https://g.page/r/osk-autostart-wroclaw/review',
    );
    expect(service.statsForSchool('AUTOSTART').reviewClicksCount, 1);

    ScaffoldMessenger.of(
      tester.element(find.byKey(const Key('osk_school_review_booster_card'))),
    ).clearSnackBars();
    await tester.pumpAndSettle();

    // 2. Kliknięcie przycisku polecenia szkoły znajomemu
    final Finder referralBtn =
        find.byKey(const Key('osk_review_booster_referral_button'));
    await tester.ensureVisible(referralBtn);
    await tester.tap(referralBtn);
    await tester.pumpAndSettle();

    expect(sharedMessage, isNotNull);
    expect(sharedMessage, contains('POLEC-AUTOSTAR-'));
    expect(sharedMessage, contains('OSK Auto-Start Wrocław'));
    expect(service.statsForSchool('AUTOSTART').referralsGeneratedCount, 1);
    expect(
      find.byKey(const Key('osk_review_booster_referral_preview')),
      findsOneWidget,
    );
  });

  testWidgets('Panel Administracyjny OSK wyświetla licznik kliknięć 5★ i wygenerowanych poleceń', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final OskSchoolBrandingModel demoBranding = testBranding.copyWith(
      schoolId: OskAdminTestFixtures.testSchoolCode,
    );
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await OskSchoolReferralService.instance.loadFromPrefs(prefs);
    await OskSchoolReferralService.instance.recordReviewClick(
      branding: demoBranding,
      urlLauncher: (_) async => true,
    );
    await OskSchoolReferralService.instance.recordReviewClick(
      branding: demoBranding,
      urlLauncher: (_) async => true,
    );
    await OskSchoolReferralService.instance.generateAndRecordReferral(
      branding: demoBranding,
      studentName: 'Anna Nowak',
    );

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

    // Zasilenie stanu testowego Panelu OSK danymi z test/helpers
    container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
          school: OskAdminTestFixtures.testSchoolProfile,
          students: OskAdminTestFixtures.buildDemo25Students(),
          instructors: OskAdminTestFixtures.testInstructors,
        );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('osk_admin_marketing_stats_card')),
      findsOneWidget,
    );
    expect(
      find.text('2 kliknięć w wizytówkę'),
      findsOneWidget,
    );
    expect(
      find.text('1 zaproszeń kursantów'),
      findsOneWidget,
    );
  });
}
