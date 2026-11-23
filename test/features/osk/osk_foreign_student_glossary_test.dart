import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_legal_glossary_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_foreign_student_bilingual_helper.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTtsBackend implements QuestionTtsBackend {
  String? lastSpokenText;
  String? lastLocaleTag;
  int speakCallCount = 0;

  @override
  Future<bool> speak(
    String text, {
    required String localeTag,
    VoidCallback? onCompleted,
    VoidCallback? onCancelled,
    VoidCallback? onError,
  }) async {
    lastSpokenText = text;
    lastLocaleTag = localeTag;
    speakCallCount++;
    return true;
  }

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskForeignStudentBilingualHelper — testy jednostkowe', () {
    test('zawiera ponad 140 unikalnych pojęć (min. 25 w każdej z 4 sekcji)', () {
      const List<OskGlossaryTerm> all =
          OskForeignStudentBilingualHelper.glossaryTerms;
      expect(all.length, greaterThan(140));

      final Set<String> ids = all.map((OskGlossaryTerm t) => t.id).toSet();
      expect(ids.length, all.length);

      for (final OskGlossarySection section in OskGlossarySection.values) {
        final List<OskGlossaryTerm> inSection =
            OskForeignStudentBilingualHelper.termsForSection(section);
        expect(
          inSection.length,
          greaterThanOrEqualTo(25),
          reason: 'Sekcja ${section.id} powinna mieć co najmniej 25 haseł',
        );
      }

      for (final OskGlossaryTerm term in all) {
        expect(term.polishTerm.trim(), isNotEmpty);
        expect(term.phoneticHint.trim(), isNotEmpty);
        expect(term.translationUk.trim(), isNotEmpty);
        expect(term.translationEn.trim(), isNotEmpty);
        expect(term.translationDe.trim(), isNotEmpty);
        expect(term.examContextPl.trim(), isNotEmpty);
        expect(term.examContextUk.trim(), isNotEmpty);
        expect(term.examContextEn.trim(), isNotEmpty);
        expect(term.examContextDe.trim(), isNotEmpty);
      }
    });

    test('wyszukiwarka filtruje po polsku, w 3 językach obcych i kodach znaków',
        () {
      final List<OskGlossaryTerm> bagnet =
          OskForeignStudentBilingualHelper.searchTerms('bagnet');
      expect(bagnet.any((OskGlossaryTerm t) => t.id == 'hood_04'), isTrue);

      final List<OskGlossaryTerm> parallel =
          OskForeignStudentBilingualHelper.searchTerms('parallel parking');
      expect(parallel.any((OskGlossaryTerm t) => t.id == 'cmd_10'), isTrue);

      final List<OskGlossaryTerm> german =
          OskForeignStudentBilingualHelper.searchTerms('Rechts-vor-Links');
      expect(german.any((OskGlossaryTerm t) => t.id == 'code_01'), isTrue);

      final List<OskGlossaryTerm> ukrainian =
          OskForeignStudentBilingualHelper.searchTerms('Акумуляторна');
      expect(ukrainian.any((OskGlossaryTerm t) => t.id == 'hood_06'), isTrue);

      final List<OskGlossaryTerm> signCode =
          OskForeignStudentBilingualHelper.searchTerms('T-22');
      expect(signCode.isNotEmpty, isTrue);
    });

    test('buildSlideAssistance generuje podpowiedzi PL + UA/EN/DE i komendę',
        () {
      const OskLessonSlide slide = OskLessonSlide(
        id: 'test_slide_1',
        titlePl: 'Skrzyżowanie równorzędne i droga z pierwszeństwem',
        bodyParagraphsPl: <String>[
          'Na skrzyżowaniu równorzędnym ustępujesz pojazdom z prawej strony.',
        ],
        keyRuleHighlightPl:
            'Droga z pierwszeństwem daje pierwszeństwo przejazdu na skrzyżowaniu.',
        wordTrapWarningPl:
            'Uważaj na zatrzymanie i postój w strefie zamieszkania.',
        relatedSignCodes: <String>['A-5', 'D-40'],
        minimumReadSeconds: 10,
      );

      for (final AppLanguage lang
          in OskForeignStudentBilingualHelper.foreignLanguages) {
        final OskBilingualSlideAssistance assistance =
            OskForeignStudentBilingualHelper.buildSlideAssistance(
          slide: slide,
          targetLanguage: lang,
        );
        expect(assistance.targetLanguage, lang);
        expect(assistance.translatedTitle, isNotEmpty);
        expect(assistance.translatedKeyRule, isNotEmpty);
        expect(assistance.translatedWordTrap, isNotEmpty);
        expect(assistance.matchedTerms, isNotEmpty);
        expect(assistance.featuredExaminerCommand.polishTerm, isNotEmpty);
      }
    });

    test('speakPolishCommand zawsze odtwarza komendę w języku pl-PL', () async {
      final _FakeTtsBackend backend = _FakeTtsBackend();
      final QuestionTtsService tts = QuestionTtsService.withBackend(backend);

      final bool started =
          await OskForeignStudentBilingualHelper.speakPolishCommand(
        'Proszę przygotować pojazd do jazdy.',
        ttsService: tts,
        utteranceKey: 'test_cmd',
      );

      expect(started, isTrue);
      expect(backend.lastLocaleTag, 'pl-PL');
      expect(backend.lastSpokenText, 'Proszę przygotować pojazd do jazdy.');
    });
  });

  group('OskLegalGlossaryScreen — testy widżetowe', () {
    testWidgets(
      'wyświetla 4 sekcje, przełącza języki, filtruje i odtwarza polską wymowę TTS',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final _FakeTtsBackend backend = _FakeTtsBackend();
        final QuestionTtsService tts = QuestionTtsService.withBackend(backend);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: OskLegalGlossaryScreen(
                initialForeignLanguage: AppLanguage.uk,
                ttsService: tts,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('osk_legal_glossary_screen')), findsOneWidget);
        expect(find.text('Nie dotyczy…'), findsOneWidget);
        final int plateCount = OskForeignStudentBilingualHelper.termsForSection(
          OskGlossarySection.signPlates,
        ).length;
        expect(find.text('$plateCount / $plateCount'), findsOneWidget);

        // Przełączenie języka na Angielski (EN)
        await tester.tap(find.byKey(const Key('osk_glossary_lang_en')));
        await tester.pumpAndSettle();
        expect(
          find.text('Does not apply to… (exemption from the sign)'),
          findsOneWidget,
        );

        // Odsłuchanie polskiej wymowy pierwszej tabliczki
        await tester.tap(find.byKey(const Key('osk_glossary_tts_plate_01')));
        await tester.pump();
        expect(backend.speakCallCount, 1);
        expect(backend.lastLocaleTag, 'pl-PL');
        expect(backend.lastSpokenText, 'Nie dotyczy…');

        // Przełączenie na sekcję 4: Pod maską i światła
        await tester.tap(
          find.byKey(const Key('osk_glossary_section_under_hood_elements')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Zbiornik płynu chłodniczego'), findsOneWidget);

        // Wyszukiwanie po haśle
        await tester.enterText(
          find.byKey(const Key('osk_glossary_search_input')),
          'Akumulator',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('osk_glossary_term_hood_06')),
          findsOneWidget,
        );
        final int hoodCount = OskForeignStudentBilingualHelper.termsForSection(
          OskGlossarySection.underHoodElements,
        ).length;
        expect(find.text('1 / $hoodCount'), findsOneWidget);
      },
    );
  });

  group('OskLecturePlayerScreen — integracja Trybu Dwujęzycznego', () {
    testWidgets(
      'przełącznik Tryb Dwujęzyczny wyświetla panel PL + język obcy i TTS komendy',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCourseRepository repo = OskCourseRepository.detached();
        await repo.ensureInitialized(prefs: prefs);
        final OskStudyTimerService timer =
            OskStudyTimerService(repository: repo);
        final _FakeTtsBackend backend = _FakeTtsBackend();
        final QuestionTtsService tts = QuestionTtsService.withBackend(backend);

        const OskModule module = OskModule(
          moduleNumber: 2,
          id: 'osk_module_02',
          titlePl: 'Znaki drogowe i tabliczki',
          subtitlePl: 'Tabliczki T-* oraz pierwszeństwo',
          legalHoursCount: 2,
          slides: <OskLessonSlide>[
            OskLessonSlide(
              id: 'm02_s01',
              titlePl: 'Droga z pierwszeństwem i tabliczki T-*',
              bodyParagraphsPl: <String>[
                'Tabliczki pod znakami precyzują kogo dotyczy dany zakaz.',
              ],
              keyRuleHighlightPl:
                  'Zwracaj uwagę na napisy Nie dotyczy na tabliczkach.',
              wordTrapWarningPl:
                  'Na egzaminie WORD skręcając pod zieloną strzałką zawsze zatrzymaj się do zera.',
              relatedSignCodes: <String>['T-22', 'S-2'],
              minimumReadSeconds: 10,
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: OskLecturePlayerScreen(
                module: module,
                repository: repo,
                timerService: timer,
                ttsService: tts,
                autoStartTimer: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder toggleFinder =
            find.byKey(const Key('osk_lecture_bilingual_toggle'));
        expect(toggleFinder, findsOneWidget);
        expect(
          find.byKey(const Key('osk_lecture_bilingual_panel')),
          findsNothing,
        );

        // Włącz tryb dwujęzyczny
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_lecture_bilingual_panel')),
          findsOneWidget,
        );

        // Przełącz język w panelu na Niemiecki (DE)
        final Finder deChip =
            find.byKey(const Key('osk_lecture_bilingual_lang_de'));
        await tester.ensureVisible(deChip);
        await tester.tap(deChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('PL ↔ 🇩🇪 DE'), findsOneWidget);

        // Odsłuchaj polską wymowę komendy egzaminatora
        final Finder cmdTtsButton =
            find.byKey(const Key('osk_lecture_bilingual_command_tts_button'));
        await tester.ensureVisible(cmdTtsButton);
        await tester.tap(cmdTtsButton);
        await tester.pump();
        expect(backend.speakCallCount, 1);
        expect(backend.lastLocaleTag, 'pl-PL');
        expect(backend.lastSpokenText, isNotEmpty);

        timer.dispose();
      },
    );
  });
}
