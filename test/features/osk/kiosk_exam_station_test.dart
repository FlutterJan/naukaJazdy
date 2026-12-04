import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/presentation/kiosk_exam_station_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async {
        if (call.method == 'getTemporaryDirectory' ||
            call.method == 'getApplicationSupportDirectory' ||
            call.method == 'getApplicationDocumentsDirectory') {
          return Directory.systemTemp.path;
        }
        return null;
      },
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    T.aktualnyJezyk = 0;
  });

  Widget buildTestApp({
    required SharedPreferences prefs,
    Future<WordExamSheet> Function(LicenseCategory category)? examSheetLoader,
    DateTime Function()? nowProvider,
    OskSchoolPinVerifier? pinVerifier,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: KioskExamStationScreen(
          sharedPreferencesOverride: prefs,
          examSheetLoader: examSheetLoader,
          nowProvider: nowProvider,
          pinVerifier: pinVerifier,
        ),
      ),
    );
  }

  group('KioskExamStationScreen (Tryb Stanowiska OSK)', () {
    testWidgets(
      'bez skonfigurowanego PIN-u szkoły wyświetla czytelny komunikat (brak domyślnego PIN-u 1234)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(buildTestApp(prefs: prefs));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('kiosk_instructor_panel_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('kiosk_pin_dialog')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('kiosk_pin_input_field')),
          '1234',
        );
        await tester.tap(find.byKey(const Key('kiosk_pin_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('PIN szkoły nie został jeszcze ustawiony'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'waliduje dane kursanta, weryfikuje PIN przez verifySchoolPin i zapisuje wynik egzaminu do rejestru stanowiska',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late SharedPreferences prefs;
        late QuestionModel basicTextQuestion;

        await tester.runAsync(() async {
          prefs = await SharedPreferences.getInstance();
          await KioskExamRegistryStore.saveConfig(
            const KioskStationConfig(
              schoolId: 'school_test_kiosk',
              oskName: 'OSK Test Kiosk',
              isLocked: true,
            ),
            prefs: prefs,
          );
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          final List<QuestionModel> questions =
              QuestionRepository.instance.getAllQuestionsForLicense('C');
          basicTextQuestion = questions.firstWhere(
            (q) => q.isYesNo && q.mediaType == MediaType.none,
            orElse: () => questions.firstWhere((q) => q.isYesNo),
          );
        });

        final DateTime fixedNow = DateTime(2026, 11, 22, 12, 30);
        final List<({String schoolId, String pin})> verifiedCalls =
            <({String schoolId, String pin})>[];

        await tester.pumpWidget(
          buildTestApp(
            prefs: prefs,
            nowProvider: () => fixedNow,
            pinVerifier: ({required String schoolId, required String pin}) async {
              verifiedCalls.add((schoolId: schoolId, pin: pin));
              if (pin == '4829') {
                return const OskSchoolPinVerificationResult(isValid: true);
              }
              return const OskSchoolPinVerificationResult(
                isValid: false,
                remainingAttempts: 4,
                errorMessagePl: 'Nieprawidłowy PIN instruktora. Pozostało prób: 4.',
              );
            },
            examSheetLoader: (LicenseCategory category) async {
              return WordExamSheet(
                category: category,
                basicQuestions: <QuestionModel>[basicTextQuestion],
                specializedQuestions: const <QuestionModel>[],
                generatedAt: fixedNow,
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        // 1. Stanowisko domyślnie zablokowane dla kursantów.
        expect(find.text('ZABLOKOWANE'), findsOneWidget);
        expect(
          find.text('Witamy na Stanowisku Egzaminacyjnym'),
          findsOneWidget,
        );

        // 2. Próba startu bez wpisania imienia i nazwiska pokazuje błąd walidacji.
        await tester.tap(find.byKey(const Key('kiosk_start_exam_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Wpisz imię i nazwisko kursanta (min. 3 znaki).'),
          findsOneWidget,
        );

        // 3. Próba wejścia do Panelu Instruktora wymaga PIN-u; błędny PIN odrzucany.
        await tester.tap(find.byKey(const Key('kiosk_instructor_panel_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('kiosk_pin_dialog')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('kiosk_pin_input_field')),
          '9999',
        );
        await tester.tap(find.byKey(const Key('kiosk_pin_submit_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Nieprawidłowy PIN instruktora. Pozostało prób: 4.'),
          findsOneWidget,
        );

        // Poprawny PIN szkoły 4829 zweryfikowany przez verifySchoolPin odblokowuje Panel Instruktora.
        await tester.enterText(
          find.byKey(const Key('kiosk_pin_input_field')),
          '4829',
        );
        await tester.tap(find.byKey(const Key('kiosk_pin_submit_button')));
        await tester.pumpAndSettle();
        expect(verifiedCalls.last.schoolId, 'school_test_kiosk');
        expect(verifiedCalls.last.pin, '4829');
        expect(
          find.text('Panel Instruktora i Rejestr Egzaminów Biura OSK'),
          findsOneWidget,
        );

        // Zablokowanie stanowiska z powrotem dla kursantów.
        await tester.tap(find.byKey(const Key('kiosk_lock_station_button')));
        await tester.pumpAndSettle();
        expect(find.text('ZABLOKOWANE'), findsOneWidget);

        // 4. Kursant wpisuje dane, wybiera kategorię C i rozpoczyna egzamin.
        await tester.enterText(
          find.byKey(const Key('kiosk_student_name_field')),
          'Anna Nowak',
        );
        await tester.enterText(
          find.byKey(const Key('kiosk_student_pkk_field')),
          'PKK-2026-0042',
        );
        await tester.tap(find.byKey(const Key('kiosk_category_C')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('kiosk_start_exam_button')));
        await tester.pump(const Duration(milliseconds: 350));

        // 5. Udzielenie odpowiedzi na pytanie i zakończenie egzaminu.
        await tester.tap(find.byKey(const Key('yes_no_option_2')));
        await tester.pump(const Duration(milliseconds: 250));

        final Finder confirmBtn =
            find.byKey(const Key('exam_confirm_answer_button'));
        if (confirmBtn.evaluate().isNotEmpty) {
          await tester.tap(confirmBtn.first);
          await tester.pump(const Duration(milliseconds: 250));
        }
        final Finder nextBtn = find.byKey(const Key('exam_next_button'));
        if (nextBtn.evaluate().isNotEmpty) {
          await tester.tap(nextBtn.first);
        }
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        // 6. Ekran wyniku stanowiska Kiosk + automatyczny zapis do rejestru.
        expect(
          find.byKey(const Key('kiosk_result_status_text')),
          findsOneWidget,
        );
        expect(find.text('Anna Nowak'), findsOneWidget);
        expect(find.text('PKK-2026-0042'), findsOneWidget);

        final List<KioskExamRecord> savedRecords =
            await KioskExamRegistryStore.loadRecords(prefs: prefs);
        expect(savedRecords.length, 1);
        expect(savedRecords.first.studentName, 'Anna Nowak');
        expect(savedRecords.first.studentPkkOrCode, 'PKK-2026-0042');
        expect(savedRecords.first.licenseCategoryCode, 'C');

        // 7. Podgląd Protokołu Egzaminu Wewnętrznego.
        await tester.tap(
          find.byKey(const Key('kiosk_generate_protocol_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('kiosk_protocol_dialog')), findsOneWidget);
        expect(
          find.textContaining('PROTOKÓŁ WEWNĘTRZNEGO EGZAMINU TEORETYCZNEGO'),
          findsOneWidget,
        );
        await tester.tap(find.text('Zamknij'));
        await tester.pumpAndSettle();

        // 8. Przygotowanie stanowiska dla kolejnego kursanta czyści formularz.
        await tester.tap(find.byKey(const Key('kiosk_next_student_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Witamy na Stanowisku Egzaminacyjnym'),
          findsOneWidget,
        );
        final TextFormField nameField = tester.widget<TextFormField>(
          find.byKey(const Key('kiosk_student_name_field')),
        );
        expect(nameField.controller?.text, isEmpty);

        // 9. Weryfikacja wpisu w Rejestrze po ponownym odblokowaniu PIN-em.
        await tester.tap(find.byKey(const Key('kiosk_instructor_panel_button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('kiosk_pin_input_field')),
          '4829',
        );
        await tester.tap(find.byKey(const Key('kiosk_pin_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('kiosk_registry_list')), findsOneWidget);
        expect(find.text('Anna Nowak'), findsOneWidget);
      },
    );
  });
}
