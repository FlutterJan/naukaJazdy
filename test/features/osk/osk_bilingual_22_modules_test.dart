import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_foreign_student_bilingual_helper.dart';
import 'package:nauka_jazdy/features/osk/services/osk_study_timer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SilentTtsBackend implements QuestionTtsBackend {
  @override
  Future<bool> speak(
    String text, {
    required String localeTag,
    VoidCallback? onCompleted,
    VoidCallback? onCancelled,
    VoidCallback? onError,
  }) async =>
      true;

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OskForeignStudentBilingualHelper — 22 moduły OSK (PL + UA/EN/DE)', () {
    test('słownik przekracza 140 haseł i wszystkie mają pełne 4 języki', () {
      const List<OskGlossaryTerm> terms =
          OskForeignStudentBilingualHelper.glossaryTerms;
      expect(terms.length, greaterThan(140));

      final Set<String> uniqueIds = terms.map((OskGlossaryTerm t) => t.id).toSet();
      expect(uniqueIds.length, terms.length);

      for (final OskGlossaryTerm term in terms) {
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

    test(
      'zawiera wszystkie kluczowe nowe pojęcia 22 modułów (suwak, korytarz życia, ADAS, EV, AED, tachograf, recydywa)',
      () {
        const List<String> requiredKeywords = <String>[
          'suwak',
          'korytarz życia',
          'ADAS',
          'EV',
          'AED',
          'tachograf',
          'recydywa',
        ];

        for (final String keyword in requiredKeywords) {
          final List<OskGlossaryTerm> matches =
              OskForeignStudentBilingualHelper.searchTerms(keyword);
          expect(
            matches,
            isNotEmpty,
            reason: 'Brak hasła w słowniku dla słowa kluczowego: $keyword',
          );
          for (final AppLanguage lang
              in OskForeignStudentBilingualHelper.foreignLanguages) {
            expect(matches.first.translationFor(lang), isNotEmpty);
            expect(matches.first.examContextFor(lang), isNotEmpty);
          }
        }
      },
    );

    test(
      'buildSlideAssistance tłumaczy legalBasisPl i mnemonicTipPl oraz dopasowuje pojęcia z 22 modułów',
      () {
        const OskLessonSlide slide = OskLessonSlide(
          id: 'mod_22_test_slide',
          titlePl: 'Jazda na suwak, korytarz życia i recydywa drogowa',
          bodyParagraphsPl: <String>[
            'W korku przed zwężeniem stosujemy jazdę na suwak oraz tworzymy korytarz życia.',
            'Ponowne naruszenie przepisów w ciągu 2 lat uruchamia recydywę.',
          ],
          keyRuleHighlightPl:
              'Korytarz życia oraz jazda na suwak są w Polsce obowiązkowe.',
          wordTrapWarningPl:
              'Recydywa oznacza podwójny mandat za wybrane wykroczenia.',
          legalBasisPl:
              'Art. 9 ust. 2 i art. 22 ust. 4a ustawy Prawo o ruchu drogowym',
          mnemonicTipPl:
              'Korytarz życia: lewy pas w lewo, reszta pasów w prawo — jak otwarcie bramy dla karetki.',
          relatedSignCodes: <String>['D-54'],
          minimumReadSeconds: 10,
        );

        for (final AppLanguage lang
            in OskForeignStudentBilingualHelper.foreignLanguages) {
          final OskBilingualSlideAssistance assistance =
              OskForeignStudentBilingualHelper.buildSlideAssistance(
            slide: slide,
            targetLanguage: lang,
          );

          expect(assistance.translatedTitle, isNotEmpty);
          expect(assistance.translatedKeyRule, isNotEmpty);
          expect(assistance.translatedWordTrap, isNotEmpty);
          expect(assistance.translatedLegalBasis, isNotNull);
          expect(assistance.translatedLegalBasis, isNotEmpty);
          expect(assistance.translatedMnemonicTip, isNotNull);
          expect(assistance.translatedMnemonicTip, isNotEmpty);
          expect(assistance.matchedTerms, isNotEmpty);
        }

        final OskBilingualSlideAssistance ukAssist =
            OskForeignStudentBilingualHelper.buildSlideAssistance(
          slide: slide,
          targetLanguage: AppLanguage.uk,
        );
        expect(ukAssist.translatedLegalBasis, contains('Правова підстава:'));
        expect(ukAssist.translatedMnemonicTip, contains('Як запам’ятати:'));

        final OskBilingualSlideAssistance enAssist =
            OskForeignStudentBilingualHelper.buildSlideAssistance(
          slide: slide,
          targetLanguage: AppLanguage.en,
        );
        expect(enAssist.translatedLegalBasis, contains('Legal basis:'));
        expect(enAssist.translatedMnemonicTip, contains('Memory tip:'));

        final OskBilingualSlideAssistance deAssist =
            OskForeignStudentBilingualHelper.buildSlideAssistance(
          slide: slide,
          targetLanguage: AppLanguage.de,
        );
        expect(deAssist.translatedLegalBasis, contains('Rechtsgrundlage:'));
        expect(deAssist.translatedMnemonicTip, contains('Eselsbrücke:'));
      },
    );

    test('wspiera slajdy z katalogu 22 modułów bez wyjątków', () {
      const List<OskModule> allModules = OskCourseCurriculumCatalog.allModules;
      expect(allModules.length, 22);

      for (final OskModule module in allModules) {
        final OskLessonSlide firstSlide = module.slides.first;
        for (final AppLanguage lang
            in OskForeignStudentBilingualHelper.foreignLanguages) {
          final OskBilingualSlideAssistance assistance =
              OskForeignStudentBilingualHelper.buildSlideAssistance(
            slide: firstSlide,
            targetLanguage: lang,
          );
          expect(assistance.translatedTitle, isNotEmpty);
          expect(assistance.translatedKeyRule, isNotEmpty);
          expect(assistance.translatedWordTrap, isNotEmpty);
        }
      }
    });
  });

  group('OskLecturePlayerScreen — dwujęzyczne legalBasisPl i mnemonicTipPl', () {
    testWidgets(
      'wyświetla przetłumaczone legalBasisPl i mnemonicTipPl oraz reaguje na zmianę języka UA/EN/DE',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final OskCourseRepository repo = OskCourseRepository.detached();
        await repo.ensureInitialized(prefs: prefs);
        final OskStudyTimerService timer =
            OskStudyTimerService(repository: repo);

        const OskModule testModule = OskModule(
          moduleNumber: 22,
          id: 'osk_module_22',
          titlePl: 'Nowe technologie ADAS, EV i recydywa',
          subtitlePl: 'Podsumowanie zmian 2026',
          legalHoursCount: 1,
          slides: <OskLessonSlide>[
            OskLessonSlide(
              id: 'slide_22_1',
              titlePl: 'Jazda na suwak i korytarz życia',
              bodyParagraphsPl: <String>[
                'Kierowcy stosują jazdę na suwak oraz korytarz życia.',
              ],
              keyRuleHighlightPl:
                  'Jazda na suwak obowiązuje przy znacznym zmniejszeniu prędkości.',
              wordTrapWarningPl:
                  'Nie blokuj pasa ratunkowego — korytarz życia tworzymy zawczasu.',
              legalBasisPl:
                  'Art. 9 ust. 2 ustawy Prawo o ruchu drogowym',
              mnemonicTipPl:
                  'Suwak zapina się naprzemiennie: jedno auto z lewej, jedno z prawej.',
              relatedSignCodes: <String>['D-54'],
              minimumReadSeconds: 5,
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
                module: testModule,
                repository: repo,
                ttsService: QuestionTtsService.withBackend(_SilentTtsBackend()),
                timerService: timer,
                autoStartTimer: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Włącz tryb dwujęzyczny (domyślnie PL -> przełączamy na panel dwujęzyczny).
        final Finder toggleFinder =
            find.byKey(const Key('osk_lecture_bilingual_toggle'));
        await tester.ensureVisible(toggleFinder);
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_lecture_bilingual_panel')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_lecture_bilingual_legal_basis')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_lecture_bilingual_mnemonic_tip')),
          findsOneWidget,
        );

        // Domyślnie wybrany UA
        expect(find.textContaining('Правова підстава:'), findsOneWidget);
        expect(find.textContaining('Як запам’ятати:'), findsOneWidget);

        // Przełącz na EN
        final Finder enChip =
            find.byKey(const Key('osk_lecture_bilingual_lang_en'));
        await tester.ensureVisible(enChip);
        await tester.tap(enChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('Legal basis:'), findsOneWidget);
        expect(find.textContaining('Memory tip:'), findsOneWidget);

        // Przełącz na DE
        final Finder deChip =
            find.byKey(const Key('osk_lecture_bilingual_lang_de'));
        await tester.ensureVisible(deChip);
        await tester.tap(deChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('Rechtsgrundlage:'), findsOneWidget);
        expect(find.textContaining('Eselsbrücke:'), findsOneWidget);
      },
    );
  });
}
