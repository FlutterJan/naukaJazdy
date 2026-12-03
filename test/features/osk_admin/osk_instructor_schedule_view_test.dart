import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpAdminPortalOnScheduleTab(
  WidgetTester tester, {
  Size surfaceSize = const Size(1440, 900),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  DrivingLessonsRepository.instance.syncFromPrefs(prefs);
  OskPracticalLessonsChecklistService.instance.resetCache();
  OskPracticalLessonsChecklistService.instance.syncFromPrefs(prefs);

  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OskAdminPortalScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  // Wejście w Live Demo i przejście na zakładkę Grafik Jazd & Instruktorzy
  await tester.tap(find.byKey(const Key('osk_admin_live_demo_button')));
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('osk_admin_tab_schedule')));
  await tester.pumpAndSettle();
}

void main() {
  group('OskInstructorScheduleView', () {
    testWidgets(
      'wyświetla zakładkę Grafik Jazd & Instruktorzy, dane kursantów, pojazdy i uwagę AI oraz wystawia wolne terminy na tydzień',
      (WidgetTester tester) async {
        await _pumpAdminPortalOnScheduleTab(tester);

        expect(
          find.text('Grafik Jazd & Instruktorzy Szkoły'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Uwaga na tej jeździe: kursant miał błędy na rondach i strzałce S-2',
          ),
          findsWidgets,
        );
        expect(find.textContaining('Hyundai i20 (DW 4829X)'), findsWidgets);

        // Wystawienie wolnych terminów jednym kliknięciem
        final Finder publishBtn = find.byKey(
          const Key('osk_schedule_publish_week_button'),
        );
        await tester.ensureVisible(publishBtn);
        await tester.pumpAndSettle();
        await tester.tap(publishBtn);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Wystawiono '),
          findsWidgets,
        );

        // Przełączenie na kalendarz tygodniowy
        final Finder weekMode = find.byKey(const Key('osk_schedule_mode_week'));
        await tester.ensureVisible(weekMode);
        await tester.pumpAndSettle();
        await tester.tap(weekMode);
        await tester.pumpAndSettle();

        expect(find.textContaining('bloków)'), findsWidgets);
      },
    );

    testWidgets(
      'potwierdza odbycie 2h jazdy, aktualizuje licznik X/30h oraz dopisuje jazdę do Elektronicznej Karty Zajęć i listy 20 zadań WORD',
      (WidgetTester tester) async {
        await _pumpAdminPortalOnScheduleTab(tester);

        // Kliknięcie przycisku potwierdzenia pierwszej zarezerwowanej jazdy (slot_1)
        final Finder confirmBtn = find.byKey(
          const Key('osk_schedule_confirm_drive_slot_1'),
        );
        expect(confirmBtn, findsOneWidget);
        await tester.ensureVisible(confirmBtn);
        await tester.pumpAndSettle();
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_confirm_drive_dialog')),
          findsOneWidget,
        );

        // Wpisanie przebiegu 42 km, ocena 5 gwiazdek, zaznaczenie dodatkowego manewru WORD i notatki
        await tester.enterText(
          find.byKey(const Key('osk_confirm_drive_km_field')),
          '42',
        );
        await tester.tap(find.byKey(const Key('osk_confirm_drive_star_5')));
        await tester.tap(
          find.byKey(
            const Key('osk_confirm_drive_skill_skill_06_parallel_parking'),
          ),
        );
        await tester.enterText(
          find.byKey(const Key('osk_confirm_drive_note_field')),
          'Świetny postęp na rondach, na kolejnej jeździe trasa WORD.',
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('osk_confirm_drive_submit_button')),
        );
        await tester.pumpAndSettle();

        // Modal zamknięty, karta slotu pokazuje podpisane 42 km i ocenę 5/5 ★
        expect(
          find.byKey(const Key('osk_confirm_drive_dialog')),
          findsNothing,
        );
        expect(
          find.textContaining('Podpisano w Karcie Zajęć • 42 km • Ocena: 5/5 ★'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('osk_schedule_student_hours_slot_1')),
              )
              .data,
          '2 / 30 h',
        );

        // Weryfikacja automatycznego dopisania do DrivingLessonsRepository (Karta Zajęć)
        final DrivingLessonsRepository lessonsRepo =
            DrivingLessonsRepository.instance;
        expect(lessonsRepo.entries.length, 1);
        expect(lessonsRepo.entries.first.durationHours, 2.0);
        expect(lessonsRepo.entries.first.rating, 5);
        expect(lessonsRepo.entries.first.note, contains('42 km'));
        expect(
          lessonsRepo.entries.first.note,
          contains('Świetny postęp na rondach'),
        );
      },
    );
  });
}
