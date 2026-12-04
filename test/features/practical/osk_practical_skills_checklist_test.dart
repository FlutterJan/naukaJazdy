import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:nauka_jazdy/features/practical/widgets/osk_practical_skills_checklist_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeChecklistRemoteGateway
    implements OskPracticalChecklistRemoteGateway {
  OskPracticalSkillsChecklist? remoteChecklist;
  final List<({String schoolId, String studentId, double hours, String uid})>
      saves =
      <({String schoolId, String studentId, double hours, String uid})>[];

  _FakeChecklistRemoteGateway({this.remoteChecklist});

  @override
  Future<OskPracticalSkillsChecklist?> fetchChecklist({
    required String schoolId,
    required String studentId,
  }) async {
    return remoteChecklist;
  }

  @override
  Future<void> saveChecklist({
    required String schoolId,
    required String studentId,
    required OskPracticalSkillsChecklist checklist,
    required double totalHoursCompleted,
    required String instructorUid,
  }) async {
    remoteChecklist = checklist;
    saves.add((
      schoolId: schoolId,
      studentId: studentId,
      hours: totalHoursCompleted,
      uid: instructorUid,
    ));
  }
}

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

  group('OskPracticalLessonsChecklistService Firestore Zero-Demo tests', () {
    test('checklistForAdminStudent zwraca domyślnie 0 dla wszystkich 20 zadań',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskPracticalLessonsChecklistService service =
          OskPracticalLessonsChecklistService.detached();
      service.syncFromPrefs(prefs);

      final OskPracticalSkillsChecklist checklist =
          service.checklistForAdminStudent(studentId: 'fresh_student');
      expect(checklist.readinessPercent, 0);
      expect(checklist.unpracticedCount, 20);
    });

    test('loadFromRemote i setSkillLevel synchronizują się z gatewayem Firestore',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final OskPracticalSkillsChecklist seededRemote =
          OskPracticalSkillsChecklist.empty()
              .copyWithSkillLevel('skill_03_hill_start', 2);
      final _FakeChecklistRemoteGateway gateway =
          _FakeChecklistRemoteGateway(remoteChecklist: seededRemote);

      final OskPracticalLessonsChecklistService service =
          OskPracticalLessonsChecklistService.detached(remoteGateway: gateway);
      service.syncFromPrefs(prefs);

      final OskPracticalSkillsChecklist loaded = await service.loadFromRemote(
        schoolId: 'OSK-TEST',
        studentId: 'stu_1',
      );
      expect(loaded.levelValueFor('skill_03_hill_start'), 2);

      await service.setSkillLevel(
        'skill_04_perpendicular_parking',
        3,
        studentId: 'stu_1',
        schoolId: 'OSK-TEST',
        totalHoursCompleted: 14.0,
        instructorUid: 'inst_uid_1',
      );

      expect(gateway.saves.length, 1);
      expect(gateway.saves.single.schoolId, 'OSK-TEST');
      expect(gateway.saves.single.studentId, 'stu_1');
      expect(gateway.saves.single.hours, 14.0);
      expect(gateway.saves.single.uid, 'inst_uid_1');
      expect(
        gateway.remoteChecklist
            ?.levelValueFor('skill_04_perpendicular_parking'),
        3,
      );
    });

    test('parseChecklistFromFirestore bezpiecznie odczytuje oceny i notatkę',
        () {
      final OskPracticalSkillsChecklist parsed =
          FirestoreOskPracticalChecklistRemoteGateway
              .parseChecklistFromFirestore(<String, dynamic>{
        'studentId': 'stu_1',
        'ratings': <String, dynamic>{
          'skill_01_fluids_lights': 3,
          'skill_02_arc_drive': 2,
          'skill_20_internal_practical_exam': 1,
        },
        'notesByTask': <String, dynamic>{
          'general': 'Dobra obserwacja lusterek',
        },
      });

      expect(parsed.levelValueFor('skill_01_fluids_lights'), 3);
      expect(parsed.levelValueFor('skill_02_arc_drive'), 2);
      expect(parsed.levelValueFor('skill_20_internal_practical_exam'), 1);
      expect(parsed.levelValueFor('skill_05_angled_parking'), 0);
      expect(parsed.instructorNote, 'Dobra obserwacja lusterek');
    });
  });
}
