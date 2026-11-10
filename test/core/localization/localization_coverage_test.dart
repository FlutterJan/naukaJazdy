import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/accessibility_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/ai_instructor_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/cheatsheet_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/common_and_navigation_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/feedback_and_review_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/gamification_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/intersections_and_lights_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/knowledge_and_practical_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/learning_and_exam_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/notifications_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/offline_media_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/paywall_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/practical_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/share_and_legal_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/signs_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/statistics_l10n.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/knowledge/dashboard_lights_screen.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:nauka_jazdy/features/knowledge/intersections_guide_screen.dart';
import 'package:nauka_jazdy/features/knowledge/models/dashboard_light_model.dart';
import 'package:nauka_jazdy/features/knowledge/models/highway_code_cheatsheet_model.dart';
import 'package:nauka_jazdy/features/knowledge/models/intersection_lesson_model.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/practical/driving_lessons_tracker_screen.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/profile/statistics_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final RegExp placeholderPattern = RegExp(r'\{[a-zA-Z0-9_]+\}');

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('4-Language Dictionary Integrity (PL, EN, DE, UK)', () {
    test('has zero duplicate keys across modular sub-dictionaries', () {
      // Podzbiory wewnątrz `knowledge_and_practical_l10n.dart` i niezależne moduły.
      final Map<String, Map<String, List<String>>> leafMaps =
          <String, Map<String, List<String>>>{
        'commonAndNavigationL10n': commonAndNavigationL10n,
        'learningAndExamL10n': learningAndExamL10n,
        'signsL10n': signsL10n,
        'cheatsheetL10n': cheatsheetL10n,
        'intersectionsAndLightsL10n': intersectionsAndLightsL10n,
        'practicalL10n': practicalL10n,
        'aiInstructorL10n': aiInstructorL10n,
        'statisticsL10n': statisticsL10n,
        'gamificationL10n': gamificationL10n,
        'feedbackAndReviewL10n': feedbackAndReviewL10n,
        'notificationsL10n': notificationsL10n,
        'offlineMediaL10n': offlineMediaL10n,
        'paywallL10n': paywallL10n,
        'shareAndLegalL10n': shareAndLegalL10n,
        'accessibilityL10n': accessibilityL10n,
      };

      final Map<String, String> seen = <String, String>{};
      final List<String> duplicates = <String>[];

      for (final entry in leafMaps.entries) {
        for (final key in entry.value.keys) {
          final previous = seen[key];
          if (previous != null) {
            duplicates.add('$key ($previous vs ${entry.key})');
          } else {
            seen[key] = entry.key;
          }
        }
      }

      // Weryfikujemy też klucze zdefiniowane bezpośrednio w knowledgeAndPracticalL10n.
      for (final key in knowledgeAndPracticalL10n.keys) {
        final inKnowledgeSubmap = signsL10n.containsKey(key) ||
            cheatsheetL10n.containsKey(key) ||
            intersectionsAndLightsL10n.containsKey(key) ||
            practicalL10n.containsKey(key);
        if (!inKnowledgeSubmap) {
          final previous = seen[key];
          if (previous != null) {
            duplicates.add('$key ($previous vs knowledgeAndPracticalL10n)');
          } else {
            seen[key] = 'knowledgeAndPracticalL10n';
          }
        }
      }

      expect(duplicates, isEmpty, reason: 'Duplicate l10n keys: $duplicates');
      expect(T.dictionary.length, seen.length);
    });

    test('every entry has 4 non-empty languages and matching placeholders', () {
      const Set<String> intentionalSameInOtherLang = <String>{
        'Start',
        'Quiz',
        'ABS',
        'ABC',
        'System',
        'TPMS (TPMS)',
        'Check Engine (MIL)',
        'ESP / ASR (ESC)',
        'Hyundai i20',
        'Toyota Yaris',
        'Skoda Fabia',
        'Suzuki Swift',
        'Kia Rio',
        '3 - 2 - 1',
        '< 0,2 ‰',
        '3,5 t',
        '100%',
        'PJM • {label}',
        'min. 50 m',
        'min. 80 m',
        'Zadanie 2a',
        'Zadanie 2b',
        '{hours} h',
      };

      final List<String> badLength = <String>[];
      final List<String> emptyTranslation = <String>[];
      final List<String> mismatchedPlaceholders = <String>[];
      final List<String> suspiciousSameAsPl = <String>[];

      T.dictionary.forEach((key, variants) {
        if (variants.length != 4) {
          badLength.add('$key (${variants.length})');
          return;
        }
        for (int i = 0; i < 4; i++) {
          if (variants[i].trim().isEmpty) {
            emptyTranslation.add('$key [lang=$i]');
          }
        }

        final Set<String> plPlaceholders = placeholderPattern
            .allMatches(variants[0])
            .map((m) => m.group(0)!)
            .toSet();
        for (int i = 1; i < 4; i++) {
          final Set<String> targetPlaceholders = placeholderPattern
              .allMatches(variants[i])
              .map((m) => m.group(0)!)
              .toSet();
          if (targetPlaceholders.length != plPlaceholders.length ||
              !targetPlaceholders.containsAll(plPlaceholders)) {
            mismatchedPlaceholders.add('$key [lang=$i]: $targetPlaceholders vs $plPlaceholders');
          }
        }

        // Jeżeli wpis nie zawiera celowych kodów międzynarodowych, oczekujemy tłumaczenia.
        if (!intentionalSameInOtherLang.contains(key)) {
          for (int i = 1; i < 4; i++) {
            final pl = variants[0].trim();
            final tr = variants[i].trim();
            if (pl.length > 3 &&
                !pl.startsWith('{') &&
                !RegExp(r'^[\d\s.,+\-/*%()hmk]+$').hasMatch(pl) &&
                pl == tr) {
              // Dopuszczamy pojedyncze międzynarodowe frazy techniczne / liczby w EN/DE.
              final bool numericUnitOnly = RegExp(
                r'^(min\.|max\.|\d)',
              ).hasMatch(pl);
              if (!numericUnitOnly && i == 3) {
                // Ukraiński zawsze używa cyrylicy (poza kodami).
                suspiciousSameAsPl.add('$key [lang=$i == PL: "$tr"]');
              }
            }
          }
        }
      });

      expect(badLength, isEmpty);
      expect(emptyTranslation, isEmpty);
      expect(mismatchedPlaceholders, isEmpty);
      expect(suspiciousSameAsPl, isEmpty);
    });

    test('T.tf formats placeholders across PL, EN, DE and UK', () {
      for (final lang in AppLanguage.values) {
        final formatted = T.tf(
          'Wynik końcowy: {score} / {max} pkt',
          <String, Object?>{'score': 70, 'max': 74},
          language: lang,
        );
        expect(formatted, contains('70'));
        expect(formatted, contains('74'));
        expect(formatted, isNot(contains('{score}')));
        expect(formatted, isNot(contains('{max}')));
      }
      expect(
        T.t('Wszystkie', language: AppLanguage.en),
        'All',
      );
      expect(
        T.t('Wszystkie', language: AppLanguage.de),
        'Alle',
      );
      expect(
        T.t('Wszystkie', language: AppLanguage.uk),
        'Усі',
      );
    });

    test('all domain models (signs, lights, intersections, cheatsheet, practical, lessons) resolve cleanly in T.dictionary',
        () {
      final List<String> missingModelKeys = <String>[];
      void checkKey(String key) {
        if (!T.dictionary.containsKey(key)) {
          missingModelKeys.add(key);
        }
      }

      // 1. Kategorie znaków drogowych
      for (final meta in roadSignCategoriesMeta) {
        checkKey(meta.titlePl);
        checkKey(meta.gridLabelKey);
      }
      for (final order in roadSignCategoriesOrder) {
        checkKey(order.titleKey);
      }

      // 2. Kontrolki na desce rozdzielczej
      for (final group in DashboardLightGroup.values) {
        checkKey(group.badgeText);
        checkKey(group.title);
        checkKey(group.subtitle);
      }
      for (final light in wordDashboardLights) {
        checkKey(light.name);
        checkKey(light.shortMeaning);
        checkKey(light.meaning);
        checkKey(light.whatToDo);
        checkKey(light.wordExamTip);
      }

      // 3. Wykłady o skrzyżowaniach
      for (final lesson in intersectionLessons) {
        checkKey(lesson.badgeLabel);
        checkKey(lesson.title);
        checkKey(lesson.subtitle);
        checkKey(lesson.keyRuleSummary);
        checkKey(lesson.detailedExplanation);
        for (final v in lesson.vehicles) {
          checkKey(v.shortLabel);
        }
      }

      // 4. Ściąga WORD: prędkości, wymiary, taryfikator 2026
      for (final profile in SpeedVehicleProfile.values) {
        checkKey(profile.labelPl);
        checkKey(profile.shortLabelPl);
        checkKey(profile.legalNotePl);
        for (final row in speedLimitsForProfile(profile)) {
          checkKey(row.roadTypePl);
          checkKey(row.roadSubtitlePl);
        }
      }
      for (final fact in wordKeyDimensionsAndDates) {
        checkKey(fact.categoryLabel);
        checkKey(fact.valueHighlight);
        checkKey(fact.title);
        checkKey(fact.description);
      }
      for (final fine in <TrafficFineEntry>[
        ...speedTariffEntries2026,
        ...keyOffenseTariffEntries2026,
      ]) {
        checkKey(fine.offense);
        checkKey(fine.finePln);
        if (fine.recidivismPln != '—') {
          checkKey(fine.recidivismPln);
        }
        checkKey(fine.penaltyPoints);
      }

      // 5. Egzamin praktyczny WORD + Dziennik Moich Jazd
      for (final sec in PracticalExamSection.values) {
        checkKey(sec.labelPl);
      }
      for (final id in EngineBayHotspotId.values) {
        checkKey(id.title);
        checkKey(id.shortTitle);
      }
      for (final car in ExamCarModel.values) {
        checkKey(car.engineSubtitle);
        for (final spot in hotspotsForCarModel(car)) {
          checkKey(spot.locationHint);
          checkKey(spot.whatToSayToExaminer);
          for (final step in spot.checkSteps) {
            checkKey(step);
          }
        }
      }
      for (final light in wordExternalLights) {
        checkKey(light.name);
        checkKey(light.howToTurnOn);
        checkKey(light.whereToVerify);
        checkKey(light.examTip);
      }
      for (final step in wordCockpitPrepSteps) {
        checkKey(step.title);
        checkKey(step.actionSummary);
        checkKey(step.wordTrapWarning);
      }
      for (final m in wordPlacManeuvers) {
        checkKey(m.badge);
        checkKey(m.title);
        checkKey(m.criticalFailConditions);
        checkKey(m.secondAttemptRule);
        for (final s in m.stepByStep) {
          checkKey(s);
        }
      }
      for (final tag in drivingPracticeTags) {
        checkKey(tag);
      }

      expect(
        missingModelKeys,
        isEmpty,
        reason: 'Missing model translation keys: $missingModelKeys',
      );
    });
  });

  group('Multi-Language Widget Rendering (EN, DE, UK)', () {
    Future<SharedPreferences> prepareRepos(AppLanguage language) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: language.legacyIndex,
      });
      final prefs = await SharedPreferences.getInstance();
      T.syncFromLanguage(language);
      return prefs;
    }

    Future<void> pumpLocalizedScreen(
      WidgetTester tester, {
      required SharedPreferences prefs,
      required Widget child,
    }) async {
      tester.view.physicalSize = const Size(412, 915);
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
            home: child,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
    }

    for (final lang in const [AppLanguage.en, AppLanguage.de, AppLanguage.uk]) {
      testWidgets(
          'renders all primary, knowledge, practical & question accessibility screens in ${lang.shortLabel} without overflow',
          (tester) async {
        await tester.runAsync(() async {
          await QuestionRepository.instance.ensureInitialized();
          await ProgressRepository.instance.ensureInitialized();
          await RoadSignRepository.instance.ensureInitialized();
        });
        final prefs = await prepareRepos(lang);

        // 1. DashboardScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const DashboardScreen(),
        );
        expect(
          find.text(T.t('Cześć, Kierowco!', language: lang)),
          findsOneWidget,
        );
        expect(
          find.text(T.t('Dzienny cel', language: lang)),
          findsOneWidget,
        );
        expect(
          find.text(T.t('Kalendarz tygodnia', language: lang)),
          findsOneWidget,
        );

        // 2. ProfileScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const ProfileScreen(),
        );
        final expectedProfileLangLabel =
            T.t('Język aplikacji i pytań', language: lang);
        expect(expectedProfileLangLabel, isNot('Język aplikacji i pytań'));
        await tester.scrollUntilVisible(
          find.text(expectedProfileLangLabel),
          300,
        );
        expect(find.text(expectedProfileLangLabel), findsOneWidget);

        final expectedOfflineHeader =
            T.t('Pamięć offline (Multimedia)', language: lang);
        await tester.scrollUntilVisible(
          find.text(expectedOfflineHeader),
          300,
        );
        expect(find.text(expectedOfflineHeader), findsOneWidget);

        // 3. ExamHubScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const ExamHubScreen(),
        );
        expect(
          find.text(
            T.tf(
              'Centrum Egzaminu • Kat. {code}',
              {'code': 'B'},
              language: lang,
            ),
          ),
          findsOneWidget,
        );

        // 4. RoadSignsHomeScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const RoadSignsHomeScreen(),
        );
        expect(
          find.text(T.t('Znaki drogowe', language: lang)),
          findsOneWidget,
        );

        // 5. DashboardLightsScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const DashboardLightsScreen(),
        );
        expect(
          find.text(
            T.t('Kontrolki na Desce Rozdzielczej', language: lang),
          ),
          findsOneWidget,
        );

        // 6. HighwayCodeCheatsheetScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const HighwayCodeCheatsheetScreen(),
        );
        expect(
          find.text(
            T.t(
              'Prędkości • Odstępy • Wymiary • Mandaty 2026',
              language: lang,
            ),
          ),
          findsOneWidget,
        );

        // 7. IntersectionsGuideScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const IntersectionsGuideScreen(),
        );
        expect(
          find.text(
            T.t('Skrzyżowania i Pierwszeństwo', language: lang),
          ),
          findsOneWidget,
        );

        // 8. PracticalExamScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const PracticalExamScreen(drawSeed: 1),
        );
        expect(
          find.text(T.t('Egzamin Praktyczny WORD', language: lang)),
          findsOneWidget,
        );
        expect(
          find.text(
            T.t('Symulator Losowania na Placu WORD', language: lang),
          ),
          findsOneWidget,
        );

        // 9. DrivingLessonsTrackerScreen
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const DrivingLessonsTrackerScreen(),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pumpAndSettle();
        expect(
          find.text(T.t('Dodaj jazdę', language: lang)),
          findsOneWidget,
        );

        // 10. QuestionScreen accessibility (Lektor Audio + PJM PiP)
        final QuestionModel qWithPjm = QuestionRepository.instance.allQuestions
            .firstWhere((q) => q.hasPjmVideo);
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: QuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[],
            questionIds: <int>[qWithPjm.id],
            akutlanyIndexPyt: 0,
            indexKategorii: 7,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(T.t('Odczytaj pytanie', language: lang)),
          findsOneWidget,
        );
        expect(
          find.text(T.t('Tłumaczenie PJM', language: lang)),
          findsOneWidget,
        );
        expect(
          find.text(T.t('✨ Zapytaj AI Instruktora', language: lang)),
          findsOneWidget,
        );

        // 11. AiInstructorSheet (pełny czat + 3 Quick Prompts w PL/EN/DE/UK bez przepełnień)
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: Scaffold(
            body: AiInstructorSheet(
              questionContext: AiQuestionContext.fromQuestionModel(
                qWithPjm,
                languageCode: lang.code,
                licenseCode: 'B',
              ),
              service: OfflineRuleBasedAiInstructorService(
                signRepository: RoadSignRepository.instance,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(T.t('Wirtualny AI Instruktor WORD', language: lang)),
          findsOneWidget,
        );
        for (final prompt in AiQuickPrompt.values) {
          expect(
            find.text(prompt.localizedLabel(language: lang)),
            findsOneWidget,
          );
        }

        // 12. StatisticsScreen (gotowość 0-99%, fl_chart wykresy i słabe działy bez przepełnień)
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const StatisticsScreen(),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(T.t('Statystyki i Gotowość', language: lang)),
          findsOneWidget,
        );
        expect(
          find.text(
            T.t('Prawdopodobieństwo zdania egzaminu w WORD', language: lang),
          ),
          findsOneWidget,
        );

        // 13. PaywallScreen PRO (plany, tabela Free vs PRO i elementy Apple 3.1.2)
        await pumpLocalizedScreen(
          tester,
          prefs: prefs,
          child: const PaywallScreen(),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            T.t('Zdaj teorię w WORD za pierwszym razem', language: lang),
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            T.t('Najczęściej wybierany – Bestseller', language: lang),
          ),
          findsOneWidget,
        );
        final restoreLabel =
            T.t('Przywróć zakupy (Restore Purchases)', language: lang);
        await tester.scrollUntilVisible(
          find.text(restoreLabel),
          300,
        );
        expect(find.text(restoreLabel), findsOneWidget);
      });
    }
  });
}
