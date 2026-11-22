import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:nauka_jazdy/features/practical/widgets/osk_practical_skills_checklist_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('OskPracticalSkillsChecklist unit tests', () {
    test('zawiera dokładnie 20 obowiązkowych zadań w 4 kategoriach', () {
      const List<OskPracticalSkillItem> skills =
          OskPracticalSkillsChecklist.mandatorySkills;
      expect(skills.length, 20);
      expect(
        skills.map((OskPracticalSkillItem s) => s.number).toList(),
        List<int>.generate(20, (int i) => i + 1),
      );

      expect(
        skills
            .where((OskPracticalSkillItem s) =>
                s.category == OskPracticalSkillCategory.maneuveringYard)
            .length,
        3,
      );
      expect(
        skills
            .where((OskPracticalSkillItem s) =>
                s.category == OskPracticalSkillCategory.parking)
            .length,
        4,
      );
      expect(
        skills
            .where((OskPracticalSkillItem s) =>
                s.category == OskPracticalSkillCategory.intersectionsAndCity)
            .length,
        6,
      );
      expect(
        skills
            .where((OskPracticalSkillItem s) =>
                s.category == OskPracticalSkillCategory.dynamicsAndHighSpeed)
            .length,
        7,
      );
      expect(
        skills.last.titlePl,
        'Egzamin Wewnętrzny Praktyczny OSK (Plac + Miasto)',
      );
    });

    test('poprawnie wylicza procent gotowości WORD oraz listę manewrów do przećwiczenia',
        () {
      OskPracticalSkillsChecklist checklist =
          OskPracticalSkillsChecklist.empty();
      expect(checklist.readinessPercent, 0);
      expect(checklist.readinessLabel, 'Gotowość praktyczna do WORD: 0%');
      expect(checklist.skillsNeedingPractice.length, 20);
      expect(checklist.isInternalPracticalExamPassed, isFalse);

      // Ustawiamy 10 pierwszych zadań na ocenę 3 -> 30/60 = 50%
      for (int i = 0; i < 10; i++) {
        checklist = checklist.copyWithSkillLevel(
          OskPracticalSkillsChecklist.mandatorySkills[i].id,
          3,
        );
      }
      expect(checklist.readinessPercent, 50);
      expect(checklist.readinessLabel, 'Gotowość praktyczna do WORD: 50%');
      expect(checklist.masteredCount, 10);
      expect(checklist.skillsNeedingPractice.length, 10);

      // Zadanie 11 na ocenę 2, zadanie 12 na ocenę 1 -> najniższe oceny pierwsze
      checklist = checklist.copyWithSkillLevel(
        OskPracticalSkillsChecklist.mandatorySkills[10].id,
        2,
      );
      checklist = checklist.copyWithSkillLevel(
        OskPracticalSkillsChecklist.mandatorySkills[11].id,
        1,
      );
      final List<OskPracticalSkillItem> pending =
          checklist.skillsNeedingPractice;
      expect(pending.first.number, 13); // ocena 0
      expect(pending[8].number, 12); // ocena 1
      expect(pending[9].number, 11); // ocena 2

      // Ustawiamy wszystkie 20 zadań na 3 -> 100%
      for (final OskPracticalSkillItem skill
          in OskPracticalSkillsChecklist.mandatorySkills) {
        checklist = checklist.copyWithSkillLevel(skill.id, 3);
      }
      expect(checklist.readinessPercent, 100);
      expect(checklist.skillsNeedingPractice, isEmpty);
      expect(checklist.isInternalPracticalExamPassed, isTrue);
    });

    test('serializacja JSON zachowuje oceny i notatkę instruktora', () {
      final DateTime now = DateTime.utc(2026, 11, 22, 12, 0);
      final OskPracticalSkillsChecklist original =
          OskPracticalSkillsChecklist.empty()
              .copyWithSkillLevel('skill_01_fluids_lights', 3, now: now)
              .copyWithSkillLevel('skill_06_parallel_parking', 1, now: now)
              .copyWithNote('Poćwiczyć parkowanie równoległe', now: now);

      final OskPracticalSkillsChecklist restored =
          OskPracticalSkillsChecklist.fromJson(original.toJson());
      expect(restored.levelValueFor('skill_01_fluids_lights'), 3);
      expect(restored.levelValueFor('skill_06_parallel_parking'), 1);
      expect(restored.instructorNote, 'Poćwiczyć parkowanie równoległe');
      expect(restored.updatedAt, now);
    });
  });

  group('OskPracticalLessonsChecklistService persistence tests', () {
    test('zapisuje i odtwarza oceny kursantów w SharedPreferences', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final OskPracticalLessonsChecklistService service1 =
          OskPracticalLessonsChecklistService.detached();
      service1.syncFromPrefs(prefs);

      await service1.setSkillLevel('skill_02_arc_drive', 3);
      await service1.setSkillLevel(
        'skill_09_broken_priority_t6a',
        2,
        studentId: 'student_42',
      );

      final OskPracticalLessonsChecklistService service2 =
          OskPracticalLessonsChecklistService.detached();
      service2.syncFromPrefs(prefs);

      expect(service2.checklistFor().levelValueFor('skill_02_arc_drive'), 3);
      expect(
        service2
            .checklistFor(studentId: 'student_42')
            .levelValueFor('skill_09_broken_priority_t6a'),
        2,
      );
    });
  });

  group('OskPracticalSkillsChecklistCard widget tests', () {
    testWidgets(
      'wyświetla 20 zadań, aktualizuje procent gotowości WORD po kliknięciu oceny i filtruje kategorie',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskPracticalLessonsChecklistService service =
            OskPracticalLessonsChecklistService.detached();
        service.syncFromPrefs(prefs);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: OskPracticalSkillsChecklistCard(
                  service: service,
                  initiallyExpanded: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Gotowość praktyczna do WORD: 0%'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('osk_skill_row_1')), findsOneWidget);
        expect(find.byKey(const Key('osk_skill_row_20')), findsOneWidget);

        // Klikamy ocenę 3 dla zadania 1 (3 / 60 = 5%)
        await tester.ensureVisible(
          find.byKey(const Key('osk_skill_1_level_3')),
        );
        await tester.tap(find.byKey(const Key('osk_skill_1_level_3')));
        await tester.pumpAndSettle();

        expect(
          find.text('Gotowość praktyczna do WORD: 5%'),
          findsOneWidget,
        );
        expect(
          service.checklistFor().levelValueFor('skill_01_fluids_lights'),
          3,
        );

        // Filtrujemy tylko kategorię "Manewry parkowania" (zadania 4-7)
        await tester.ensureVisible(
          find.byKey(const Key('osk_skills_filter_parking')),
        );
        await tester.tap(find.byKey(const Key('osk_skills_filter_parking')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('osk_skill_row_1')), findsNothing);
        expect(find.byKey(const Key('osk_skill_row_4')), findsOneWidget);
        expect(find.byKey(const Key('osk_skill_row_7')), findsOneWidget);
        expect(find.byKey(const Key('osk_skill_row_8')), findsNothing);
      },
    );
  });
}
