import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/practical/driving_lessons_tracker_screen.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    DrivingLessonsRepository.instance.resetCache();
  });

  group('DrivingLessonsRepository JSON persistence & summary', () {
    test('defaults target hours by license and persists entries as JSON',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = DrivingLessonsRepository.detached();
      await repo.ensureInitialized(
        prefs: prefs,
        defaultCategory: LicenseCategory.a,
      );
      expect(repo.targetHours, 20.0);

      await repo.setTargetHours(30.0);
      await repo.addOrUpdateEntry(
        DrivingLessonEntry(
          id: 'l1',
          date: DateTime(2026, 11, 8, 10),
          durationHours: 2.0,
          instructorName: 'Marek',
          practicedTags: const <String>['Łuk', 'Ronda'],
          note: 'Pamiętać o redukcji do 2 przed rondem przy WORD',
          rating: 4,
          isExtraLesson: false,
        ),
      );
      await repo.addOrUpdateEntry(
        DrivingLessonEntry(
          id: 'l2',
          date: DateTime(2026, 11, 9, 14),
          durationHours: 1.5,
          instructorName: 'Anna',
          practicedTags: const <String>['Parkowanie równoległe', 'Ronda'],
          note: 'Świetne parkowanie',
          rating: 5,
          isExtraLesson: true,
        ),
      );

      final rawJson = prefs.getString(DrivingLessonsRepository.storageKey);
      expect(rawJson, isNotNull);
      final decoded = jsonDecode(rawJson!) as Map<String, dynamic>;
      expect(decoded['targetHours'], 30.0);
      expect((decoded['entries'] as List<dynamic>), hasLength(2));

      // Odtworzenie w nowej instancji repozytorium z tego samego JSON
      final restored = DrivingLessonsRepository.detached();
      await restored.ensureInitialized(prefs: prefs);
      final summary = restored.computeSummary();
      expect(summary.targetHours, 30.0);
      expect(summary.courseHours, 2.0);
      expect(summary.extraHours, 1.5);
      expect(summary.totalHours, 3.5);
      expect(summary.lessonsCount, 2);
      expect(summary.averageRating, 4.5);
      expect(summary.practicedTagCounts['Ronda'], 2);
      expect(summary.practicedTagCounts['Łuk'], 1);

      await restored.deleteEntry('l1');
      expect(restored.entries, hasLength(1));
      expect(restored.computeSummary().totalHours, 1.5);
    });
  });

  group('DrivingLessonsTrackerScreen UI', () {
    testWidgets(
        'updates target hours, logs new course & extra lessons with tags/stars/note and deletes entries',
        (tester) async {
      final repo = DrivingLessonsRepository.detached();
      await repo.ensureInitialized();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DrivingLessonsTrackerScreen(repositoryOverride: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('lessons_counter_text'))).data,
        '0 / 30 h wyjeżdżonych',
      );

      // 1. Zmiana docelowej liczby godzin na 20 h (kat. A)
      await tester.tap(find.byKey(const Key('lessons_target_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('target_preset_20')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('target_save_button')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('lessons_counter_text'))).data,
        '0 / 20 h wyjeżdżonych',
      );

      // 2. Dodanie wpisu z jazdy (2 h, instruktor Marek, tagi, 4 gwiazdki, notatka)
      await tester.tap(find.byKey(const Key('lessons_add_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('lesson_instructor_field')),
        'Marek',
      );
      await tester.ensureVisible(find.byKey(const Key('lesson_tag_Łuk')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lesson_tag_Łuk')));
      await tester.tap(find.byKey(const Key('lesson_tag_Ronda')));
      await tester.tap(
        find.byKey(const Key('lesson_tag_Trasa egzaminacyjna')),
      );
      await tester.ensureVisible(find.byKey(const Key('lesson_star_4')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lesson_star_4')));
      await tester.ensureVisible(find.byKey(const Key('lesson_note_field')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('lesson_note_field')),
        'Pamiętać o redukcji do 2 przed rondem przy WORD',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('lesson_save_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lesson_save_button')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('lessons_counter_text'))).data,
        '2 / 20 h wyjeżdżonych',
      );
      expect(find.text('Instruktor: Marek'), findsOneWidget);
      expect(
        find.text('Pamiętać o redukcji do 2 przed rondem przy WORD'),
        findsOneWidget,
      );
      expect(find.text('Łuk • 1x'), findsOneWidget);
      expect(find.text('Ronda • 1x'), findsOneWidget);

      // 3. Dodanie jazdy doszkalającej (1 h) i sprawdzenie licznika + usunięcie
      await tester.tap(find.byKey(const Key('lessons_add_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lesson_extra_chip')));
      await tester.tap(find.byKey(const Key('lesson_duration_1.0')));
      await tester.ensureVisible(find.byKey(const Key('lesson_save_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lesson_save_button')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('lessons_counter_text'))).data,
        '3 / 20 h wyjeżdżonych',
      );
      expect(find.text('Doszkalające: +1 h'), findsOneWidget);
      expect(find.text('Doszkalająca'), findsOneWidget);

      // Usunięcie jazdy doszkalającej
      final extraId = repo.entries.firstWhere((e) => e.isExtraLesson).id;
      await tester.ensureVisible(find.byKey(Key('lesson_delete_$extraId')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('lesson_delete_$extraId')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('lessons_counter_text'))).data,
        '2 / 20 h wyjeżdżonych',
      );
    });

    testWidgets('renders cleanly in OLED Dark Mode', (tester) async {
      final repo = DrivingLessonsRepository.detached();
      await repo.ensureInitialized();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: DrivingLessonsTrackerScreen(repositoryOverride: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lessons_counter_text')), findsOneWidget);
    });
  });
}
