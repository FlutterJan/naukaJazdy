import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_admin_student_detail_drawer.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/practical/models/osk_practical_skills_checklist.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

class _FakeStudentDetailRemoteGateway
    implements OskStudentDetailRemoteGateway {
  final OskStudentDetailRemoteData data;
  String? lastSchoolId;
  String? lastStudentId;

  _FakeStudentDetailRemoteGateway(this.data);

  @override
  Future<OskStudentDetailRemoteData> fetchStudentDetail({
    required String schoolId,
    required String studentId,
  }) async {
    lastSchoolId = schoolId;
    lastStudentId = studentId;
    return data;
  }
}

class _FakeChecklistRemoteGateway
    implements OskPracticalChecklistRemoteGateway {
  OskPracticalSkillsChecklist? stored;
  String? lastSavedSchoolId;
  String? lastSavedStudentId;

  _FakeChecklistRemoteGateway();

  @override
  Future<OskPracticalSkillsChecklist?> fetchChecklist({
    required String schoolId,
    required String studentId,
  }) async {
    return stored;
  }

  @override
  Future<void> saveChecklist({
    required String schoolId,
    required String studentId,
    required OskPracticalSkillsChecklist checklist,
    required double totalHoursCompleted,
    required String instructorUid,
  }) async {
    lastSavedSchoolId = schoolId;
    lastSavedStudentId = studentId;
    stored = checklist;
  }
}

void main() {
  const OskAdminSchoolProfile testSchool =
      OskAdminTestFixtures.testSchoolProfile;
  final OskAdminStudentRecord sampleStudent = OskAdminStudentRecord(
    id: 'STU-011',
    fullName: 'Kacper Nowakowski',
    pkkNumber: '0261109876543210112',
    phone: '+48 601 777 888',
    email: 'kacper.nowakowski@example.pl',
    languageCode: 'PL',
    category: 'B',
    groupName: 'B-2026/11 Dzienna',
    completedModules: 11,
    studyHoursCompleted: 22.5,
    internalExamScore: 63,
    internalExamAttempts: 2,
    lastActivityDaysAgo: 1,
    firstDriveTomorrow: false,
    weakestTopic: 'Pierwszeństwo na skrzyżowaniach',
    assignedInstructor: 'Marek Kowalczyk',
    enrolledAt: DateTime(2026, 11, 1),
    accessCode: 'OSK-EXP-B30-011K',
  );

  Widget wrapDrawer(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Align(
          alignment: Alignment.centerRight,
          child: child,
        ),
      ),
    );
  }

  group('OskAdminStudentDetailDrawer (Zero-Demo)', () {
    testWidgets(
      'odczytuje realne wyniki modułów z progress/snapshot oraz historię z protocols',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskPracticalLessonsChecklistService checklistService =
            OskPracticalLessonsChecklistService.detached(
          remoteGateway: _FakeChecklistRemoteGateway(),
        );
        checklistService.syncFromPrefs(prefs);

        final OskStudentDetailRemoteData remoteData =
            OskStudentDetailRemoteData.fromFirestore(
          snapshotData: const <String, dynamic>{
            'completedModuleIds': <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
            'moduleQuizBestScores': <String, int>{
              '1': 92,
              '2': 88,
            },
            'activeStudySecondsPerModule': <String, int>{
              '1': 5400,
              '2': 3600,
            },
          },
          protocolDocs: <Map<String, dynamic>>[
            <String, dynamic>{
              'protocolId': 'proto_1',
              'score': 58,
              'passed': false,
              'sha256':
                  '1111111111111111111111111111111111111111111111111111111111111111',
              'createdAt': DateTime(2026, 12, 1, 10, 15),
              'durationSeconds': 1020,
            },
            <String, dynamic>{
              'protocolId': 'proto_2',
              'score': 63,
              'passed': false,
              'sha256':
                  '2222222222222222222222222222222222222222222222222222222222222222',
              'createdAt': DateTime(2026, 12, 3, 14, 20),
              'durationSeconds': 1140,
            },
          ],
        );
        final _FakeStudentDetailRemoteGateway remoteGateway =
            _FakeStudentDetailRemoteGateway(remoteData);

        await tester.binding.setSurfaceSize(const Size(1440, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          wrapDrawer(
            OskAdminStudentDetailDrawer(
              student: sampleStudent,
              school: testSchool,
              schoolId: testSchool.schoolCode,
              remoteGateway: remoteGateway,
              checklistService: checklistService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(remoteGateway.lastSchoolId, testSchool.schoolCode);
        expect(remoteGateway.lastStudentId, sampleStudent.id);

        expect(find.byKey(const Key('osk_student_detail_drawer')), findsOneWidget);
        expect(find.text('Rentgen Wiedzy Kursanta dla Instruktora'), findsOneWidget);
        expect(find.text('Kacper Nowakowski'), findsWidgets);

        // Sekcja 1: PKK i dane kontaktowe
        expect(find.text('0261109876543210112'), findsOneWidget);
        expect(find.text('+48 601 777 888'), findsOneWidget);
        expect(find.text('Marek Kowalczyk'), findsOneWidget);
        expect(find.text('OSK-EXP-B30-011K'), findsOneWidget);
        expect(find.text('30.04.2027'), findsOneWidget);

        // Sekcja 2: Raport AI przed jazdą w mieście
        expect(
          find.text('Raport AI: Na co uważać z tym kursantem w ruchu miejskim'),
          findsOneWidget,
        );
        expect(find.text('Pierwszeństwo na skrzyżowaniach'), findsOneWidget);
        expect(
          find.textContaining('Sygnalizacja świetlna S-2'),
          findsWidgets,
        );

        // Sekcja 3: Realna historia egzaminów z `protocols`
        expect(
          find.text('Historia Egzaminów Wewnętrznych (2)'),
          findsOneWidget,
        );
        expect(find.text('63/74 pkt'), findsOneWidget);
        expect(find.text('58/74 pkt'), findsOneWidget);

        // Sekcja 4: Realne dane modułów z `progress/snapshot`
        expect(find.text('92%'), findsOneWidget);
        expect(find.text('88%'), findsOneWidget);
        expect(find.text('Czas: 90 min / 90 min'), findsOneWidget);
        for (int i = 1; i <= 22; i++) {
          expect(
            find.byKey(Key('osk_student_module_row_$i')),
            findsOneWidget,
          );
        }

        // Karta 20 zadań WORD domyślnie na 0% (brak buildSeedChecklist)
        expect(find.text('Gotowość praktyczna do WORD: 0%'), findsOneWidget);
      },
    );

    testWidgets(
      'bez dokumentów snapshot i protocols pokazuje stan 0/brak zamiast danych losowych',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskPracticalLessonsChecklistService checklistService =
            OskPracticalLessonsChecklistService.detached(
          remoteGateway: _FakeChecklistRemoteGateway(),
        );
        checklistService.syncFromPrefs(prefs);

        final OskAdminStudentRecord newStudent = sampleStudent.copyWith(
          completedModules: 0,
          studyHoursCompleted: 0.0,
          internalExamAttempts: 0,
        );
        final _FakeStudentDetailRemoteGateway emptyGateway =
            _FakeStudentDetailRemoteGateway(const OskStudentDetailRemoteData());

        await tester.binding.setSurfaceSize(const Size(1440, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          wrapDrawer(
            OskAdminStudentDetailDrawer(
              student: newStudent,
              school: testSchool,
              schoolId: testSchool.schoolCode,
              remoteGateway: emptyGateway,
              checklistService: checklistService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Historia Egzaminów Wewnętrznych (0)'),
          findsOneWidget,
        );
        expect(
          find.text('Kursant nie przystąpił jeszcze do Egzaminu Wewnętrznego OSK.'),
          findsOneWidget,
        );
        expect(find.text('Gotowość praktyczna do WORD: 0%'), findsOneWidget);
        expect(find.text('—'), findsWidgets);
      },
    );

    testWidgets(
      'wyzwala akcje instruktora, protokół A4 oraz zapisuje ocenę 20 zadań WORD do Firestore',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final _FakeChecklistRemoteGateway checklistGateway =
            _FakeChecklistRemoteGateway();
        final OskPracticalLessonsChecklistService checklistService =
            OskPracticalLessonsChecklistService.detached(
          remoteGateway: checklistGateway,
        );
        checklistService.syncFromPrefs(prefs);

        final _FakeStudentDetailRemoteGateway remoteGateway =
            _FakeStudentDetailRemoteGateway(
          OskStudentDetailRemoteData.fromFirestore(
            protocolDocs: <Map<String, dynamic>>[
              <String, dynamic>{
                'protocolId': 'proto_1',
                'score': 58,
                'passed': false,
                'sha256':
                    '1111111111111111111111111111111111111111111111111111111111111111',
                'createdAt': DateTime(2026, 12, 1, 10, 15),
                'durationSeconds': 1020,
              },
              <String, dynamic>{
                'protocolId': 'proto_2',
                'score': 63,
                'passed': false,
                'sha256':
                    '2222222222222222222222222222222222222222222222222222222222222222',
                'createdAt': DateTime(2026, 12, 3, 14, 20),
                'durationSeconds': 1140,
              },
            ],
          ),
        );

        await tester.binding.setSurfaceSize(const Size(1440, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        String? unlockedMode;
        bool approved = false;
        String? assignedTask;
        OskStudentInternalExamHistoryItem? openedAttempt;
        bool openedTrainingCard = false;

        await tester.pumpWidget(
          wrapDrawer(
            OskAdminStudentDetailDrawer(
              student: sampleStudent,
              school: testSchool,
              schoolId: testSchool.schoolCode,
              instructorUid: 'uid_inst_1',
              remoteGateway: remoteGateway,
              checklistService: checklistService,
              onUnlockInternalExam: (_, String mode) => unlockedMode = mode,
              onApproveForPracticalDrives: (_) => approved = true,
              onAssignHomework: (_, String task) => assignedTask = task,
              onOpenProtocolA4: (_, OskStudentInternalExamHistoryItem? attempt) {
                openedAttempt = attempt;
              },
              onOpenTrainingCardA4: (_) => openedTrainingCard = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Odblokuj Egzamin Wewnętrzny
        final Finder unlockBtn =
            find.byKey(const Key('osk_student_action_unlock_exam'));
        await tester.ensureVisible(unlockBtn);
        await tester.tap(unlockBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('osk_unlock_mode_stationary_button')),
        );
        await tester.pumpAndSettle();
        expect(unlockedMode, 'stacjonarny');

        // 2. Zatwierdź dopuszczenie do jazd praktycznych
        final Finder approveBtn =
            find.byKey(const Key('osk_student_action_approve_drives'));
        await tester.ensureVisible(approveBtn);
        await tester.tap(approveBtn);
        await tester.pumpAndSettle();
        expect(approved, isTrue);
        expect(
          find.text('✅ Dopuszczenie do jazd praktycznych zatwierdzone'),
          findsOneWidget,
        );

        // 3. Zleć celowaną pracę domową
        final Finder homeworkBtn =
            find.byKey(const Key('osk_student_action_assign_homework'));
        await tester.ensureVisible(homeworkBtn);
        await tester.tap(homeworkBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('osk_student_homework_submit')));
        await tester.pumpAndSettle();
        expect(assignedTask, isNotNull);
        expect(assignedTask, contains('Pierwszeństwo na skrzyżowaniach'));

        // 4. Rozwiń 20 zadań WORD i zapisz ocenę -> zapis do Firestore gateway
        final Finder toggleExpand =
            find.byKey(const Key('osk_practical_checklist_toggle_expand'));
        await tester.ensureVisible(toggleExpand);
        await tester.tap(toggleExpand);
        await tester.pumpAndSettle();

        final Finder skill1Level3 =
            find.byKey(const Key('osk_skill_1_level_3'));
        await tester.ensureVisible(skill1Level3);
        await tester.tap(skill1Level3);
        await tester.pumpAndSettle();

        expect(checklistGateway.lastSavedSchoolId, testSchool.schoolCode);
        expect(checklistGateway.lastSavedStudentId, sampleStudent.id);
        expect(
          checklistGateway.stored?.levelValueFor('skill_01_fluids_lights'),
          3,
        );

        // 5. Otwórz Protokół A4 z historii egzaminów
        final Finder protocolRowBtn =
            find.byKey(const Key('osk_student_exam_protocol_btn_2'));
        await tester.ensureVisible(protocolRowBtn);
        await tester.tap(protocolRowBtn);
        await tester.pumpAndSettle();
        expect(openedAttempt, isNotNull);
        expect(openedAttempt!.score, 63);

        // 6. Otwórz Kartę Zajęć A4 z akcji instruktora
        final Finder docsBtn =
            find.byKey(const Key('osk_student_action_open_protocol_a4'));
        await tester.ensureVisible(docsBtn);
        await tester.tap(docsBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('osk_doc_choice_training_card')),
        );
        await tester.pumpAndSettle();
        expect(openedTrainingCard, isTrue);
      },
    );
  });
}
