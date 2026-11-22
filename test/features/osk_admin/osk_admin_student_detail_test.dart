import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_admin_student_detail_drawer.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

void main() {
  final OskAdminSchoolProfile demoSchool = OskAdminState.initial().school;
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

  group('OskAdminStudentDetailDrawer', () {
    testWidgets(
      'displays PKK summary, AI urban report, all 15 modules and exam history',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          wrapDrawer(
            OskAdminStudentDetailDrawer(
              student: sampleStudent,
              school: demoSchool,
            ),
          ),
        );
        await tester.pumpAndSettle();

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

        // Sekcja 3: Historia egzaminów wewnętrznych
        expect(
          find.text('Historia Egzaminów Wewnętrznych (2)'),
          findsOneWidget,
        );
        expect(find.text('63/74 pkt'), findsOneWidget);

        // Sekcja 4: Wykaz wszystkich 15 modułów
        for (int i = 1; i <= 15; i++) {
          expect(
            find.byKey(Key('osk_student_module_row_$i')),
            findsOneWidget,
          );
        }
      },
    );

    testWidgets(
      'triggers all 4 instructor actions and exam protocol button',
      (WidgetTester tester) async {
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
              school: demoSchool,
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

        // 4. Otwórz Protokół A4 z historii egzaminów
        final Finder protocolRowBtn =
            find.byKey(const Key('osk_student_exam_protocol_btn_2'));
        await tester.ensureVisible(protocolRowBtn);
        await tester.tap(protocolRowBtn);
        await tester.pumpAndSettle();
        expect(openedAttempt, isNotNull);
        expect(openedAttempt!.score, 63);

        // 5. Otwórz Kartę Zajęć A4 z akcji instruktora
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
