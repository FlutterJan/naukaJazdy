import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_school_header_banner.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    OskSchoolBrandingRegistry.instance.loadFromPrefs(prefs);
    OskVoucherService.instance.configure(prefs: prefs);
    await OskCourseRepository.instance.ensureInitialized(prefs: prefs);
    await OskCourseRepository.instance.updateStudentProfile(
      studentFullName: '',
      pkkNumber: '',
      oskSchoolName: '',
      oskAccessCode: '',
    );
  });

  group('OskSchoolBrandingModel & Registry', () {
    test('serializuje JSON, generuje inicjały i koduje token vouchera', () {
      const OskSchoolBrandingModel model = OskSchoolBrandingModel(
        schoolId: 'WROCLAWPRO',
        schoolName: 'OSK Auto-Start Szkolenie Kierowców',
        city: 'Wrocław',
        oskRegistryNumber: '00421464P',
        phoneNumber: '+48 71 780 42 10',
        email: 'biuro@osk-autostart.pl',
        websiteUrl: 'https://osk-autostart.pl',
        address: 'ul. Piłsudskiego 74, Wrocław',
        leadInstructorName: 'mgr inż. Piotr Nowak',
        accentColorHex: 0xFF10B981,
      );

      expect(model.effectiveInitials, 'AS');
      final OskSchoolBrandingModel fromJson =
          OskSchoolBrandingModel.fromJson(model.toJson());
      expect(fromJson, equals(model));

      final String token = model.encodeVoucherMetadataToken();
      final OskSchoolBrandingModel? decoded =
          OskSchoolBrandingModel.tryDecodeVoucherMetadataToken(token);
      expect(decoded, equals(model));
    });

    test('katalog zawiera profile demo i zapisuje własny branding w prefs',
        () async {
      expect(OskSchoolBrandingRegistry.demoProfiles.length, greaterThanOrEqualTo(5));

      final OskSchoolBrandingModel? autoStart =
          OskSchoolBrandingRegistry.instance.resolveBranding(
        accessCode: 'OSK-AUTOSTART-B90-ABCD',
      );
      expect(autoStart, isNotNull);
      expect(autoStart!.city, 'Wrocław');
      expect(autoStart.oskRegistryNumber, '00421464P');

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      const OskSchoolBrandingModel custom = OskSchoolBrandingModel(
        schoolId: 'ALFAJAZDA',
        schoolName: 'OSK Alfa Jazda Premium',
        city: 'Gdynia',
        oskRegistryNumber: '00991122P',
        phoneNumber: '+48 58 600 11 22',
        leadInstructorName: 'instr. Anna Kowalska',
        accentColorHex: 0xFF8B5CF6,
        logoInitials: 'AJ',
      );

      final OskSchoolBrandingRegistry detached =
          OskSchoolBrandingRegistry.detached();
      detached.loadFromPrefs(prefs);
      await detached.saveCustomBranding(custom, prefs: prefs);

      final OskSchoolBrandingRegistry reloaded =
          OskSchoolBrandingRegistry.detached();
      reloaded.loadFromPrefs(prefs);
      final OskSchoolBrandingModel? resolved = reloaded.resolveBranding(
        schoolId: 'ALFAJAZDA',
      );
      expect(resolved, isNotNull);
      expect(resolved!.schoolName, 'OSK Alfa Jazda Premium');
      expect(resolved.city, 'Gdynia');
      expect(resolved.oskRegistryNumber, '00991122P');
    });

    test('generateBrandedVoucherCode zapisuje własny branding w kodzie vouchera',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SubscriptionService subService = SubscriptionService.instance;
      subService.configure(prefs: prefs);
      final OskCourseRepository repo = OskCourseRepository.detached();
      await repo.ensureInitialized(prefs: prefs);

      const OskSchoolBrandingModel customSchool = OskSchoolBrandingModel(
        schoolId: 'SIGMAPRO',
        schoolName: 'OSK Sigma Centrum',
        city: 'Łódź',
        oskRegistryNumber: '00778899P',
        phoneNumber: '+48 42 700 12 34',
        leadInstructorName: 'mgr Marek Lis',
        accentColorHex: 0xFF0EA5E9,
        logoInitials: 'SG',
      );

      final String brandedCode = OskVoucherService.generateBrandedVoucherCode(
        branding: customSchool,
        category: LicenseCategory.b,
        durationDays: 180,
      );

      expect(brandedCode.contains('~'), isTrue);

      final OskVoucherRedemptionResult result =
          await OskVoucherService.instance.redeemVoucher(
        rawCode: brandedCode,
        studentFullName: 'Jan Testowy',
        subscriptionService: subService,
        courseRepository: repo,
        tryCloud: false,
      );

      expect(result.success, isTrue);
      expect(result.record?.payload.schoolBranding?.schoolName, 'OSK Sigma Centrum');
      expect(result.record?.payload.schoolBranding?.city, 'Łódź');
      expect(
        OskSchoolBrandingRegistry.instance
            .resolveBranding(schoolId: 'SIGMAPRO')
            ?.oskRegistryNumber,
        '00778899P',
      );
    });
  });

  group('OskSchoolHeaderBanner Widget', () {
    testWidgets('nie wyświetla się bez aktywnego kodu szkoły',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(const OskSchoolHeaderBanner()),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_school_header_banner')), findsNothing);
    });

    testWidgets(
        'wyświetla pełny Co-Branding OSK, status PRO oraz 3 szybkie akcje i dialog kontaktu',
        (WidgetTester tester) async {
      final OskSchoolBrandingModel demo =
          OskSchoolBrandingRegistry.demoProfiles.first;

      bool progressTapped = false;
      bool protocolTapped = false;

      await tester.pumpWidget(
        _wrapWithTheme(
          OskSchoolHeaderBanner(
            brandingOverride: demo,
            remainingProDaysOverride: 87,
            carProgressPercentOverride: 64,
            onProgressTap: () => progressTapped = true,
            onProtocolTap: () => protocolTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_school_header_banner')), findsOneWidget);
      expect(find.text('OSK Auto-Start Szkolenie Kierowców'), findsOneWidget);
      expect(find.text('Wrocław'), findsOneWidget);
      expect(find.text('Nr ew. OSK: 00421464P'), findsOneWidget);
      expect(
        find.text('Aktywny Pakiet Kursanta PRO (ważny jeszcze 87 dni)'),
        findsOneWidget,
      );
      expect(find.text('AS'), findsOneWidget);

      expect(
        find.text('📞 Kontakt z biurem / instruktorem OSK'),
        findsOneWidget,
      );
      expect(
        find.text('🚗 Twój postęp do wejścia do auta: 64%'),
        findsOneWidget,
      );
      expect(
        find.text('📄 Pokaż Przepustkę do Auta / Protokół'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('osk_banner_progress_btn')));
      await tester.pumpAndSettle();
      expect(progressTapped, isTrue);

      await tester.tap(find.byKey(const Key('osk_banner_protocol_btn')));
      await tester.pumpAndSettle();
      expect(protocolTapped, isTrue);

      await tester.tap(find.byKey(const Key('osk_banner_contact_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('osk_school_contact_dialog')), findsOneWidget);
      expect(find.text('mgr inż. Piotr Nowak'), findsOneWidget);
      expect(find.text('+48 71 780 42 10'), findsOneWidget);
      expect(find.text('biuro@osk-autostart.pl'), findsOneWidget);
    });

    testWidgets('wariant sidebar renderuje kompaktową kartę partnerską',
        (WidgetTester tester) async {
      final OskSchoolBrandingModel demo =
          OskSchoolBrandingRegistry.demoProfiles[1];

      await tester.pumpWidget(
        _wrapWithTheme(
          SizedBox(
            width: 260,
            child: OskSchoolHeaderBanner.sidebar(
              brandingOverride: demo,
              remainingProDaysOverride: 45,
              carProgressPercentOverride: 80,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_sidebar_branding_banner')),
        findsOneWidget,
      );
      expect(find.text('OSK Expert Prawo Jazdy'), findsOneWidget);
      expect(
        find.text('Aktywny Pakiet Kursanta PRO (ważny jeszcze 45 dni)'),
        findsOneWidget,
      );
      expect(find.text('📞 Kontakt OSK'), findsOneWidget);
      expect(find.text('📄 Protokół (80%)'), findsOneWidget);
    });
  });
}
