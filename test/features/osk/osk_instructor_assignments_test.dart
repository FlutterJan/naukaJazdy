import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_assigned_homework_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    OskInstructorAssignmentsService.instance.resetForTesting();
    await OskInstructorAssignmentsService.instance.init(prefs);
  });

  group('OskInstructorAssignmentsService — logika zadań domowych', () {
    test('udostępnia 5 gotowych szablonów z poprawną liczbą pytań', () {
      const List<OskHomeworkTemplate> templates =
          OskInstructorAssignmentsService.templates;
      expect(templates, hasLength(5));
      expect(
        templates[0].title,
        'Skrzyżowania z pierwszeństwem łamanym i ronda (20 pytań)',
      );
      expect(templates[0].questionCount, 20);
      expect(
        templates[1].title,
        'Sygnalizacja świetlna S-1, S-2, S-3 i kierujący ruchem (20 pytań)',
      );
      expect(templates[1].questionCount, 20);
      expect(
        templates[2].title,
        'Znaki zakazu zatrzymywania B-35/B-36 i manewry w mieście (20 pytań)',
      );
      expect(templates[2].questionCount, 20);
      expect(
        templates[3].title,
        'Zmiana pasa ruchu, wyprzedzanie i prędkości (20 pytań)',
      );
      expect(templates[3].questionCount, 20);
      expect(
        templates[4].title,
        'Czynności pod maską i światła przed egzaminem na placu (15 pytań)',
      );
      expect(templates[4].questionCount, 15);
    });

    test(
      'zlecenie zadania i rozwiązanie 19/20 ustawia status ✅ Wykonano (Wynik: 19/20 – 95%)',
      () async {
        final OskInstructorAssignmentsService service =
            OskInstructorAssignmentsService.instance;

        final OskInstructorAssignment created = service.assignFromTemplate(
          studentId: 'stu_01',
          studentName: 'Kacper Wiśniewski',
          instructorName: 'Piotr Nowak',
          template: OskInstructorAssignmentsService.templates.first,
          now: DateTime(2026, 11, 22, 14, 0),
        );

        expect(created.status, OskAssignmentStatus.pending);
        expect(created.solveButtonLabel, 'Rozwiąż zadanie teraz (0/20)');
        expect(created.adminStatusLabel, '📚 Oczekuje (0/20)');

        for (int i = 1; i <= 20; i++) {
          service.recordQuestionAnswer(
            assignmentId: created.id,
            questionId: 1000 + i,
            isCorrect: i != 7, // 19 poprawnych, 1 błąd
            now: DateTime(2026, 11, 22, 16, 30),
          );
        }

        final OskInstructorAssignment? updated =
            service.getLatestAssignmentForStudent('stu_01');
        expect(updated, isNotNull);
        expect(updated!.isCompleted, isTrue);
        expect(updated.status, OskAssignmentStatus.completed);
        expect(updated.correctCount, 19);
        expect(updated.scorePercent, 95);
        expect(updated.adminStatusLabel, '✅ Wykonano (Wynik: 19/20 – 95%)');

        // Weryfikacja trwałości przez JSON / SharedPreferences.
        final OskInstructorAssignment roundTrip =
            OskInstructorAssignment.fromJson(updated.toJson());
        expect(roundTrip.adminStatusLabel, '✅ Wykonano (Wynik: 19/20 – 95%)');
      },
    );

    test('assignCustomTopic pozwala zlecić dowolny dział tematyczny', () {
      final OskInstructorAssignmentsService service =
          OskInstructorAssignmentsService.instance;

      final OskInstructorAssignment custom = service.assignCustomTopic(
        studentId: 'stu_02',
        studentName: 'Anna Kowalska',
        instructorName: 'Piotr Nowak',
        title: 'Pierwszeństwo przejazdu (15 pytań)',
        categoryIndices: const <int>[8],
        questionCount: 15,
        instructorNote: 'Powtórz skrzyżowania równorzędne.',
      );

      expect(custom.categoryIndices, const <int>[8]);
      expect(custom.targetQuestionCount, 15);
      expect(custom.solveButtonLabel, 'Rozwiąż zadanie teraz (0/15)');
    });

    test('Zero-Demo: domyślny instruktor to Instruktor OSK i real-time gateway synchronizuje zadania', () async {
      final _FakeAssignmentsRemoteGateway gateway =
          _FakeAssignmentsRemoteGateway();
      final OskInstructorAssignmentsService isolated =
          OskInstructorAssignmentsService.forTesting(remoteGateway: gateway);

      final OskInstructorAssignment localDefault = isolated.assignCustomTopic(
        studentId: 'stu_zero',
        studentName: 'Kursant',
        title: 'Powtórka znaków',
        categoryIndices: const <int>[2],
      );
      expect(localDefault.instructorName, 'Instruktor OSK');

      isolated.bindStudentAssignments(
        schoolId: 'SCH_1',
        studentId: 'stu_zero',
      );
      gateway.emit(<OskInstructorAssignment>[
        OskInstructorAssignment(
          id: 'hw_remote_1',
          studentId: 'stu_zero',
          studentName: 'Kursant',
          instructorName: 'Instruktor OSK',
          title: 'Zdalne zadanie z Firestore',
          instructorNote: 'Przerób przed jazdą.',
          categoryIndices: const <int>[8],
          targetQuestionCount: 10,
          assignedAt: DateTime.now(),
          dueAt: DateTime.now().add(const Duration(days: 1)),
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(isolated.assignments.length, 1);
      expect(isolated.assignments.first.id, 'hw_remote_1');

      isolated.completeAssignment(
        assignmentId: 'hw_remote_1',
        correctCount: 9,
        answeredCount: 10,
      );
      expect(gateway.updatedIds, <String>['SCH_1/hw_remote_1']);
      isolated.dispose();
    });
  });

  group('OskAssignedHomeworkCard & integracja UI', () {
    testWidgets(
      'wyświetla kartę zadania na górze, reaguje na kliknięcie i aktualizuje wynik do 95%',
      (WidgetTester tester) async {
        final OskInstructorAssignmentsService service =
            OskInstructorAssignmentsService.instance;

        final OskInstructorAssignment assignment = service.assignFromTemplate(
          studentId: 'stu_01',
          studentName: 'Kacper Wiśniewski',
          instructorName: 'Piotr Nowak',
          template: OskInstructorAssignmentsService.templates.first,
          customNote:
              'Po 4. jeździe: zwróć uwagę na ronda i strzałkę warunkową S-2.',
          now: DateTime(2026, 11, 22, 14, 0),
          dueAt: DateTime(2026, 11, 23, 18, 0),
        );

        OskInstructorAssignment? tappedAssignment;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: OskAssignedHomeworkCard(
                  service: service,
                  studentId: 'stu_01',
                  onSolveTap: (OskInstructorAssignment a) {
                    tappedAssignment = a;
                  },
                ),
              ),
            ),
          ),
        );

        expect(
          find.text('🎯 Zadanie od Twojego Instruktora (Piotr Nowak)'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Skrzyżowania z pierwszeństwem łamanym i ronda (20 pytań)',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('23.11.2026, 18:00'), findsOneWidget);
        expect(
          find.textContaining('strzałkę warunkową S-2'),
          findsOneWidget,
        );
        expect(find.text('Rozwiąż zadanie teraz (0/20)'), findsOneWidget);

        await tester.tap(find.byKey(const Key('osk_homework_solve_button')));
        await tester.pump();
        expect(tappedAssignment?.id, assignment.id);

        // Symulacja rozwiązania 19/20 pytań.
        service.completeAssignment(
          assignmentId: assignment.id,
          correctCount: 19,
          answeredCount: 20,
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_homework_completed_badge')),
          findsOneWidget,
        );
        expect(
          find.text('✅ Wykonano (Wynik: 19/20 – 95%)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'OskCourseRoadmapScreen renderuje OskAssignedHomeworkCard na górze ekranu',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        OskInstructorAssignmentsService.instance.assignFromTemplate(
          studentId: 'stu_roadmap',
          studentName: 'Marek Zieliński',
          instructorName: 'Piotr Nowak',
          template: OskInstructorAssignmentsService.templates[1],
        );

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCourseRepository repo = OskCourseRepository.instance;
        await repo.ensureInitialized(prefs: prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: OskCourseRoadmapScreen(
                repository: repo,
                curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
                topTrapsMasteredOverride: 10,
                unresolvedMistakesOverride: 2,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_assigned_homework_card')),
          findsOneWidget,
        );
        expect(
          find.text('🎯 Zadanie od Twojego Instruktora (Piotr Nowak)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'showOskAssignHomeworkDialog pozwala wybrać szablon i wysłać zadanie',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final OskInstructorAssignmentsService service =
            OskInstructorAssignmentsService.instance;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (BuildContext context) {
                return Scaffold(
                  body: Center(
                    child: FilledButton(
                      onPressed: () {
                        showOskAssignHomeworkDialog(
                          context: context,
                          studentId: 'stu_dialog',
                          studentName: 'Julia Mazur',
                          instructorName: 'Piotr Nowak',
                          service: service,
                        );
                      },
                      child: const Text('Otwórz dialog'),
                    ),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Otwórz dialog'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const Key('osk_homework_template_tpl_traffic_signals'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('osk_send_task_confirm')));
        await tester.pumpAndSettle();

        final OskInstructorAssignment? saved =
            service.getLatestAssignmentForStudent('stu_dialog');
        expect(saved, isNotNull);
        expect(
          saved!.title,
          'Sygnalizacja świetlna S-1, S-2, S-3 i kierujący ruchem (20 pytań)',
        );
        expect(saved.instructorName, 'Piotr Nowak');
      },
    );
  });
}

class _FakeAssignmentsRemoteGateway implements OskAssignmentsRemoteGateway {
  final StreamController<List<OskInstructorAssignment>> _controller =
      StreamController<List<OskInstructorAssignment>>.broadcast();
  final List<String> updatedIds = <String>[];

  void emit(List<OskInstructorAssignment> items) {
    _controller.add(items);
  }

  @override
  Stream<List<OskInstructorAssignment>> watchStudentAssignments({
    required String schoolId,
    required String studentId,
  }) =>
      _controller.stream;

  @override
  Future<void> createAssignment({
    required String schoolId,
    required OskInstructorAssignment assignment,
    String? assignedByUid,
  }) async {}

  @override
  Future<void> updateAssignmentProgress({
    required String schoolId,
    required OskInstructorAssignment assignment,
  }) async {
    updatedIds.add('$schoolId/${assignment.id}');
  }
}
