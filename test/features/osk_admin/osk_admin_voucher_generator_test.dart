import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_voucher_generator_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

void main() {
  group('OskAdminVoucherGenerator — testy jednostkowe', () {
    test(
      'generuje 100 unikalnych i podpisanych kryptograficznie kodów PRO przechodzących OskVoucherService',
      () {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        final OskInstructorAuthController controller =
            container.read(oskAdminStateProvider.notifier);
        controller.seedDemoStateForTesting(
          school: OskAdminTestFixtures.testSchoolProfile,
        );

        final List<OskAdminVoucherRecord> created =
            controller.generateStudentVouchers(
          count: 100,
          category: 'B',
          durationDays: 180,
          groupName: 'Kurs Czerwiec 2026',
        );

        expect(created.length, 100);
        final Set<String> uniqueCodes =
            created.map((OskAdminVoucherRecord r) => r.code).toSet();
        expect(uniqueCodes.length, 100);

        for (final OskAdminVoucherRecord record in created) {
          expect(record.code, startsWith('OSK-TESTWA-B180-'));
          expect(record.status, OskAdminVoucherStatus.free);
          expect(record.groupName, 'Kurs Czerwiec 2026');
          final OskVoucherValidationResult validation =
              OskVoucherService.instance.validateCodeOffline(record.code);
          expect(
            validation.isValid,
            isTrue,
            reason: 'Kod ${record.code} musi przejść walidację HMAC-SHA256',
          );
          expect(validation.payload?.durationDays, 180);
        }
      },
    );

    test(
      'buduje gotową wiadomość SMS/WhatsApp, eksport CSV oraz arkusz A4 HTML',
      () {
        final OskAdminVoucherRecord record = OskAdminVoucherRecord(
          code: 'OSK-EXPERT-B90-AAAA1234',
          category: 'B',
          durationDays: 90,
          groupName: 'Kurs Czerwiec 2026',
          status: OskAdminVoucherStatus.free,
          createdAt: DateTime(2026, 6, 1),
        );

        final String sms = record.buildSmsWhatsAppMessage('OSK Auto-Start');
        expect(
          sms,
          contains(
            'Witaj w OSK Auto-Start! Twój kod dostępu do aplikacji Nauka Jazdy PRO (E-wykłady, Testy WORD 2026 i AI Instruktor) to: OSK-EXPERT-B90-AAAA1234',
          ),
        );

        final String csv = OskAdminVoucherGeneratorView.buildCsvExport(
          <OskAdminVoucherRecord>[record],
        );
        expect(csv, contains('"Kod","Status","Kategoria"'));
        expect(csv, contains('OSK-EXPERT-B90-AAAA1234'));
        expect(csv, contains('Kurs Czerwiec 2026'));

        final String html = OskAdminVoucherGeneratorView.buildPrintableA4Html(
          school: OskAdminTestFixtures.testSchoolProfile,
          records: <OskAdminVoucherRecord>[record],
        );
        expect(html, contains('@page { size: A4;'));
        expect(html, contains('OSK-EXPERT-B90-AAAA1234'));
      },
    );

    test(
      'issueStudentVoucherBatch woła Cloud Function issueOskVoucherBatch i aktualizuje pulę kodów',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        FirebaseBootstrap.setAvailabilityOverrideForTesting(true);
        addTearDown(FirebaseBootstrap.resetForTesting);

        final FirebaseFunctionsOskVoucherCloudAdapter cloudAdapter =
            FirebaseFunctionsOskVoucherCloudAdapter(
          callOverride: (String fn, Map<String, dynamic> params) async {
            expect(fn, 'issueOskVoucherBatch');
            expect(params['schoolId'], 'TESTWAW');
            expect(params['count'], 2);
            expect(params['licenseCategory'], 'A');
            expect(params['durationDays'], 180);
            expect(params['batchLabel'], 'Grupa A1');
            return <String, dynamic>{
              'schoolId': 'TESTWAW',
              'batchId': 'batch_srv_1',
              'count': 2,
              'remainingAvailableVouchers': 18,
              'codes': <Map<String, dynamic>>[
                <String, dynamic>{
                  'voucherId': 'v_1',
                  'code': 'TEST-1111-2222-3333',
                  'licenseCategory': 'A',
                  'durationDays': 180,
                  'expiresAtIso': '2027-06-15T12:00:00.000Z',
                },
                <String, dynamic>{
                  'voucherId': 'v_2',
                  'code': 'TEST-4444-5555-6666',
                  'licenseCategory': 'A',
                  'durationDays': 180,
                  'expiresAtIso': '2027-06-15T12:00:00.000Z',
                },
              ],
            };
          },
        );
        final OskVoucherService voucherService = OskVoucherService.instance
          ..configure(prefs: prefs, cloudAdapter: cloudAdapter);
        addTearDown(voucherService.resetCloudAdapterForTesting);

        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        final OskInstructorAuthController controller =
            container.read(oskAdminStateProvider.notifier);
        controller.state = OskAdminState(
          isAuthenticated: true,
          isDemoMode: false,
          isDemoSession: false,
          activeBranchId: 'TESTWAW',
          school: OskAdminTestFixtures.testSchoolProfile.copyWith(
            availableVouchersCount: 20,
          ),
        );

        final List<OskAdminVoucherRecord> created =
            await controller.issueStudentVoucherBatch(
          count: 2,
          category: 'A',
          durationDays: 180,
          groupName: 'Grupa A1',
          voucherService: voucherService,
        );

        expect(created.length, 2);
        expect(created.first.code, 'TEST-1111-2222-3333');
        expect(created.first.groupName, 'Grupa A1');
        expect(
          container.read(oskAdminStateProvider).school.availableVouchersCount,
          18,
        );
      },
    );
  });

  group('OskAdminVoucherGeneratorView — testy widżetowe', () {
    late String? lastClipboardText;

    setUp(() {
      lastClipboardText = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final Map<Object?, Object?>? args =
                methodCall.arguments as Map<Object?, Object?>?;
            lastClipboardText = args?['text'] as String?;
          }
          return null;
        },
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    Widget buildTestHost() {
      return ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SizedBox(
              width: 1280,
              height: 900,
              child: Consumer(
                builder: (BuildContext context, WidgetRef ref, Widget? _) {
                  final OskAdminState adminState =
                      ref.watch(oskAdminStateProvider);
                  if (!adminState.isAuthenticated) {
                    return Center(
                      child: ElevatedButton(
                        key: const Key('test_boot_demo'),
                        onPressed: () {
                          ref
                              .read(oskAdminStateProvider.notifier)
                              .seedDemoStateForTesting(
                                school: OskAdminTestFixtures.testSchoolProfile,
                                voucherRecords:
                                    OskAdminTestFixtures.buildTestVoucherRecords(
                                  OskAdminTestFixtures.testSchoolCode,
                                  students:
                                      OskAdminTestFixtures.buildDemo25Students(),
                                ),
                              );
                        },
                        child: const Text('Start Demo'),
                      ),
                    );
                  }
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: OskAdminVoucherGeneratorView(
                      adminState: adminState,
                      onGenerateBatch: ({
                        required int count,
                        required String category,
                        required int durationDays,
                        String? groupName,
                      }) {
                        ref
                            .read(oskAdminStateProvider.notifier)
                            .generateStudentVouchers(
                              count: count,
                              category: category,
                              durationDays: durationDays,
                              groupName: groupName,
                            );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'generuje paczkę 10 kodów Kat. A 180 dni z grupą, filtruje statusy, kopiuje SMS, CSV i otwiera druk QR A4',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestHost());
        await tester.tap(find.byKey(const Key('test_boot_demo')));
        await tester.pumpAndSettle();

        // Wybór 10 szt., Kat. A, 180 dni – Rozszerzony, Grupa: Kurs Czerwiec 2026
        await tester.tap(find.byKey(const Key('voucher_count_chip_10')));
        await tester.tap(find.byKey(const Key('voucher_category_chip_A')));
        await tester.tap(find.byKey(const Key('voucher_duration_chip_180')));
        await tester.enterText(
          find.byKey(const Key('voucher_group_field')),
          'Kurs Czerwiec 2026',
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('voucher_generate_batch_button')),
        );
        await tester.pumpAndSettle();

        // Sprawdź czy pojawiły się nowe kody Kat. A / 180 dni i grupa
        final Finder generatedRows = find.byWidgetPredicate(
          (Widget w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>)
                  .value
                  .startsWith('voucher_row_OSK-TESTWA-A180-'),
        );
        expect(generatedRows, findsNWidgets(10));
        expect(find.text('Kurs Czerwiec 2026'), findsAtLeastNWidgets(10));

        // Filtrowanie: Aktywne (w użyciu) -> brak kodów A180
        await tester.ensureVisible(find.byKey(const Key('voucher_filter_active')));
        await tester.tap(find.byKey(const Key('voucher_filter_active')));
        await tester.pumpAndSettle();
        expect(generatedRows, findsNothing);
        expect(find.text('Zuzanna Kowalczyk'), findsOneWidget);

        // Filtrowanie: Wygasłe
        await tester.ensureVisible(find.byKey(const Key('voucher_filter_expired')));
        await tester.tap(find.byKey(const Key('voucher_filter_expired')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Archiwum'), findsOneWidget);

        // Filtrowanie: Wolne (do rozdania kursantom)
        await tester.ensureVisible(find.byKey(const Key('voucher_filter_free')));
        await tester.tap(find.byKey(const Key('voucher_filter_free')));
        await tester.pumpAndSettle();
        expect(generatedRows, findsNWidgets(10));

        // Kopiowanie wiadomości SMS/WhatsApp dla pierwszego wolnego kodu
        final Finder firstSmsButton = find
            .text('Skopiuj kod i wiadomość SMS/WhatsApp dla kursanta')
            .first;
        await tester.ensureVisible(firstSmsButton);
        await tester.tap(firstSmsButton);
        await tester.pumpAndSettle();

        expect(lastClipboardText, isNotNull);
        expect(
          lastClipboardText,
          contains('Twój kod dostępu do aplikacji Nauka Jazdy PRO'),
        );
        expect(lastClipboardText, contains('OSK-TESTWA-'));

        // Eksport CSV do schowka
        final Finder csvButton =
            find.byKey(const Key('voucher_export_csv_button'));
        await tester.ensureVisible(csvButton);
        await tester.tap(csvButton);
        await tester.pumpAndSettle();
        expect(lastClipboardText, contains('"Kod","Status","Kategoria"'));

        // Otwarcie podglądu druku kart A4 z kodami QR
        final Finder qrPrintButton =
            find.byKey(const Key('voucher_print_qr_a4_button'));
        await tester.ensureVisible(qrPrintButton);
        await tester.tap(qrPrintButton);
        await tester.pumpAndSettle();

        expect(find.textContaining('Karty A4 z Kodami QR'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('voucher_copy_a4_html_button')),
        );
        await tester.pumpAndSettle();
        expect(lastClipboardText, contains('<!DOCTYPE html>'));
      },
    );
  });
}
