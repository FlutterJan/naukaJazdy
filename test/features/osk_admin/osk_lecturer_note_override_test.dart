import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_lecturer_note_widgets.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_lecturer_note_override_service.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

Widget _wrapWithApp(Widget child, {SharedPreferences? prefs}) {
  return ProviderScope(
    overrides: [
      if (prefs != null) sharedPreferencesProvider.overrideWithValue(prefs),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskLecturerNoteOverrideService — Unit Tests', () {
    test('zawiera dokładnie 25 wzorcowych wskazówek eksperta OSK', () {
      const List<OskLecturerNoteOverride> presets = [];
      expect(presets, isEmpty);
      final List<OskLecturerNoteOverride> builtIn =
          OskLecturerNoteOverrideService.presetExpertNotes;
      expect(builtIn.length, 25);

      final Set<int> uniqueIds = <int>{};
      for (final OskLecturerNoteOverride note in builtIn) {
        expect(note.questionId, greaterThan(0));
        expect(note.noteText.trim(), isNotEmpty);
        expect(note.authorName.trim(), isNotEmpty);
        expect(note.isPreset, isTrue);
        expect(uniqueIds.add(note.questionId), isTrue);
      }
    });

    test('dodaje, nadpisuje, izoluje szkoły i utrwala notatki w SharedPreferences',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final OskLecturerNoteOverrideService service =
          OskLecturerNoteOverrideService.detached(prefs: prefs);

      // Preset jest zwracany dla pytania #99
      final OskLecturerNoteOverride? preset99 = service.getNoteForQuestion(
        questionId: 99,
        schoolId: 'AUTOSTART',
        schoolName: 'OSK Auto-Start',
      );
      expect(preset99, isNotNull);
      expect(preset99!.isPreset, isTrue);
      expect(preset99.schoolName, 'OSK Auto-Start');

      // Dodanie własnej notatki wykładowcy dla AUTOSTART nadpisuje preset
      const String wroclawNote =
          'Uwaga! Takie samo skrzyżowanie z łamanym pierwszeństwem mamy we Wrocławiu przy ul. Bardzkiej obok WORD-u!';
      await service.upsertNote(
        schoolId: 'AUTOSTART',
        schoolName: 'OSK Auto-Start',
        questionId: 99,
        noteText: wroclawNote,
        authorName: 'mgr inż. Piotr Nowak',
        cityWordHint: 'WORD Wrocław – ul. Bardzka',
      );

      final OskLecturerNoteOverride? custom99 = service.getNoteForQuestion(
        questionId: 99,
        schoolId: 'AUTOSTART',
      );
      expect(custom99, isNotNull);
      expect(custom99!.isPreset, isFalse);
      expect(custom99.noteText, wroclawNote);
      expect(custom99.cityWordHint, 'WORD Wrocław – ul. Bardzka');

      // Inna szkoła nadal widzi preset (pełna izolacja schoolId)
      final OskLecturerNoteOverride? otherSchool99 = service.getNoteForQuestion(
        questionId: 99,
        schoolId: 'EXPERT',
        schoolName: 'OSK Expert',
      );
      expect(otherSchool99, isNotNull);
      expect(otherSchool99!.isPreset, isTrue);
      expect(otherSchool99.schoolName, 'OSK Expert');

      // Ponowne wczytanie z SharedPreferences zachowuje własną notatkę
      final OskLecturerNoteOverrideService reloaded =
          OskLecturerNoteOverrideService.detached(prefs: prefs);
      final OskLecturerNoteOverride? persisted99 = reloaded.getNoteForQuestion(
        questionId: 99,
        schoolId: 'AUTOSTART',
      );
      expect(persisted99, isNotNull);
      expect(persisted99!.isPreset, isFalse);
      expect(persisted99.noteText, wroclawNote);

      // Usunięcie własnej notatki przywraca wzorcowy preset
      final bool deleted = await reloaded.deleteNote(
        schoolId: 'AUTOSTART',
        questionId: 99,
      );
      expect(deleted, isTrue);
      final OskLecturerNoteOverride? afterDelete = reloaded.getNoteForQuestion(
        questionId: 99,
        schoolId: 'AUTOSTART',
      );
      expect(afterDelete!.isPreset, isTrue);
    });

    test('odrzuca pustą treść notatki oraz wspiera export/import JSON', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskLecturerNoteOverrideService service =
          OskLecturerNoteOverrideService.detached(prefs: prefs);

      await expectLater(
        () => service.upsertNote(
          schoolId: 'AUTOSTART',
          schoolName: 'OSK Auto-Start',
          questionId: 1234,
          noteText: '   ',
          authorName: 'Instruktor',
        ),
        throwsArgumentError,
      );

      await service.upsertNote(
        schoolId: 'AUTOSTART',
        schoolName: 'OSK Auto-Start',
        questionId: 1234,
        noteText: 'Sprawdź lewe lusterko przed zmianą pasa przy zjeździe z ronda.',
        authorName: 'Jan Kowalski',
      );

      final String exported = service.exportJson(schoolId: 'AUTOSTART');
      final OskLecturerNoteOverrideService second =
          OskLecturerNoteOverrideService.detached();
      final int importedCount = await second.importJson(exported);
      expect(importedCount, 1);
      expect(
        second
            .getNoteForQuestion(questionId: 1234, schoolId: 'AUTOSTART')
            ?.noteText,
        'Sprawdź lewe lusterko przed zmianą pasa przy zjeździe z ronda.',
      );
    });

    test('synchronizuje wskazówki wykładowcy w czasie rzeczywistym przez gateway', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final _FakeLecturerNotesRemoteGateway gateway =
          _FakeLecturerNotesRemoteGateway();
      final OskLecturerNoteOverrideService service =
          OskLecturerNoteOverrideService.detached(
        prefs: prefs,
        remoteGateway: gateway,
      );

      service.bindSchool(
        schoolId: 'SCH_NOTES_1',
        schoolName: 'OSK Centrum',
        authorUid: 'lecturer_1',
      );

      gateway.emit(<OskLecturerNoteOverride>[
        OskLecturerNoteOverride(
          id: 'SCH_NOTES_1::99',
          schoolId: 'SCH_NOTES_1',
          schoolName: 'OSK Centrum',
          questionId: 99,
          noteText: 'Wskazówka z Firestore dla S-2.',
          authorName: 'Wykładowca OSK',
          isPreset: false,
          updatedAt: DateTime.now().toUtc(),
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      final OskLecturerNoteOverride? synced = service.getNoteForQuestion(
        questionId: 99,
        schoolId: 'SCH_NOTES_1',
        includePresets: false,
      );
      expect(synced?.noteText, 'Wskazówka z Firestore dla S-2.');

      await service.upsertNote(
        schoolId: 'SCH_NOTES_1',
        schoolName: 'OSK Centrum',
        questionId: 120,
        noteText: 'Nowa wskazówka wysłana do Firestore.',
        authorName: 'Wykładowca OSK',
      );
      expect(gateway.upsertedCalls, contains('SCH_NOTES_1/120'));
      service.dispose();
    });
  });

  group('OskLecturerNoteWidgets & Admin Integration — Widget Tests', () {
    testWidgets(
        'wyświetla złotą kartę wskazówki OSK nad standardowym wyjaśnieniem oraz pozwala dodać notatkę',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskLecturerNoteOverrideService service =
          OskLecturerNoteOverrideService.detached(prefs: prefs);

      await tester.pumpWidget(
        _wrapWithApp(
          prefs: prefs,
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                OskAddLecturerNoteButton(
                  questionId: 9999,
                  service: service,
                  schoolIdOverride: 'AUTOSTART',
                  schoolNameOverride: 'OSK Auto-Start Szkolenie Kierowców',
                  authorNameOverride: 'mgr inż. Piotr Nowak',
                ),
                OskLecturerNoteGoldCard(
                  questionId: 9999,
                  isVisible: true,
                  service: service,
                  schoolIdOverride: 'AUTOSTART',
                  schoolNameOverride: 'OSK Auto-Start Szkolenie Kierowców',
                ),
                const ExamExplanationCard(
                  isVisible: true,
                  isCorrect: true,
                  points: 3,
                  correctAnswerLabel: 'Tak',
                  explanationPl:
                      'Standardowe wyjaśnienie na podstawie Prawa o ruchu drogowym.',
                  languageCode: 'pl',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Początkowo dla pytania #9999 nie ma notatki
      expect(
        find.byKey(const Key('osk_lecturer_note_gold_card_9999')),
        findsNothing,
      );
      expect(
        find.text('➕ Dodaj wskazówkę wykładowcy OSK do tego pytania'),
        findsOneWidget,
      );

      // Kliknięcie przycisku otwiera dialog dodawania wskazówki
      await tester.tap(
        find.byKey(const Key('osk_add_lecturer_note_btn_9999')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('osk_lecturer_note_text_field')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('osk_lecturer_note_text_field')),
        'Uwaga! Takie samo skrzyżowanie mamy we Wrocławiu przy ul. Bardzkiej obok WORD-u!',
      );
      await tester.tap(find.byKey(const Key('osk_lecturer_note_save_btn')));
      await tester.pumpAndSettle();

      // Złota karta pojawia się i jest umieszczona nad ExamExplanationCard
      final Finder goldCard =
          find.byKey(const Key('osk_lecturer_note_gold_card_9999'));
      final Finder standardCard = find.byType(ExamExplanationCard);
      expect(goldCard, findsOneWidget);
      expect(standardCard, findsOneWidget);
      expect(
        tester.getTopLeft(goldCard).dy,
        lessThan(tester.getTopLeft(standardCard).dy),
      );
      expect(
        find.text(
          '👨‍🏫 Wskazówka Wykładowcy z Twojej Szkoły Jazdy (OSK Auto-Start Szkolenie Kierowców):',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Uwaga! Takie samo skrzyżowanie mamy we Wrocławiu przy ul. Bardzkiej obok WORD-u!',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'zakładka Wskazówki Wykładowcy w Panelu OSK otwiera się i pozwala dodać notatkę',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const OskAdminPortalScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
            school: OskAdminTestFixtures.testSchoolProfile,
            students: OskAdminTestFixtures.buildDemo25Students(),
            instructors: OskAdminTestFixtures.testInstructors,
          );
      await tester.pumpAndSettle();

      final Finder lecturerTab =
          find.byKey(const Key('osk_admin_tab_lecturer_notes'));
      expect(lecturerTab, findsOneWidget);
      await tester.ensureVisible(lecturerTab);
      await tester.tap(lecturerTab);
      await tester.pumpAndSettle();

      expect(
        find.text('👨‍🏫 Wskazówki Wykładowcy OSK do Pytań Ministerstwa'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('osk_admin_lecturer_search_field')),
        findsOneWidget,
      );
    });
  });
}

class _FakeLecturerNotesRemoteGateway implements OskLecturerNotesRemoteGateway {
  final StreamController<List<OskLecturerNoteOverride>> _controller =
      StreamController<List<OskLecturerNoteOverride>>.broadcast();
  final List<String> upsertedCalls = <String>[];

  void emit(List<OskLecturerNoteOverride> items) {
    _controller.add(items);
  }

  @override
  Stream<List<OskLecturerNoteOverride>> watchNotes({
    required String schoolId,
    required String schoolKey,
    required String schoolName,
  }) =>
      _controller.stream;

  @override
  Future<void> upsertNote({
    required String schoolId,
    required int questionId,
    required String noteText,
    required String authorName,
    String? authorUid,
  }) async {
    upsertedCalls.add('$schoolId/$questionId');
  }

  @override
  Future<void> deleteNote({
    required String schoolId,
    required int questionId,
  }) async {}
}
