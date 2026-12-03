import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/saved/review_center_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('ReviewCenterScreen Daylight Precision UX (PROMPT 23)', () {
    Future<
        ({
          SharedPreferences prefs,
          QuestionModel q3Pkt,
          QuestionModel q2Pkt,
          QuestionModel q1Pkt,
        })> bootstrapReviewData(WidgetTester tester, DateTime today) async {
      late SharedPreferences prefs;
      late QuestionModel q3Pkt;
      late QuestionModel q2Pkt;
      late QuestionModel q1Pkt;

      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
        'ulubione_podpowiedzi': <String>[
          'Znak D-1 oznacza drogę z pierwszeństwem.',
        ],
      });

      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();

        final questionsB = QuestionRepository.instance
            .getAllQuestionsForLicense('B')
            .where((q) => q.mediaType == MediaType.none)
            .toList(growable: false);

        q3Pkt = questionsB.firstWhere((q) => q.points == 3);
        q2Pkt = questionsB.firstWhere((q) => q.points == 2);
        q1Pkt = questionsB.firstWhere((q) => q.points == 1);

        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: q3Pkt.id,
          isCorrect: false,
          answeredAt: today,
        );
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: q2Pkt.id,
          isCorrect: false,
          answeredAt: today,
        );
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: q1Pkt.id,
          isCorrect: false,
          answeredAt: today,
        );
        await ProgressRepository.instance.setFavorite(
          licenseCode: 'B',
          questionId: q3Pkt.id,
          isFavorite: true,
          explanationHint: 'Znak D-1 oznacza drogę z pierwszeństwem.',
        );
      });

      return (prefs: prefs, q3Pkt: q3Pkt, q2Pkt: q2Pkt, q1Pkt: q1Pkt);
    }

    testWidgets(
      'displays single top SM-2 CTA, 4 Daylight Precision tabs, white cards, and distinct 3/2/1 pkt badges on mobile 375x812',
      (tester) async {
        final today = DateTime(2026, 11, 23, 12, 0);
        final data = await bootstrapReviewData(tester, today);

        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(data.prefs),
              reviewClockProvider.overrideWithValue(today),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReviewCenterScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // 1. Wyraźny pojedynczy przycisk CTA na górze.
        expect(find.byKey(const Key('review_start_sm2_button')), findsOneWidget);
        expect(
          find.text('Rozpocznij inteligentną powtórkę na dziś (3 pytań)'),
          findsOneWidget,
        );

        // 2. Bezpośredni skrót do Kliniki Błędów AI na górnym podsumowaniu.
        expect(
          find.byKey(const Key('review_center_open_mistake_clinic_btn')),
          findsOneWidget,
        );

        // 3. Etykiety 4 zakładek zgodne z Daylight Precision 2.0.
        expect(
          find.descendant(
            of: find.byKey(const Key('review_tab_sm2')),
            matching: find.text('Smart SM-2'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('review_tab_mistakes')),
            matching: find.text('Moje Błędy'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('review_tab_favorites')),
            matching: find.text('Zapisane'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('review_tab_hints')),
            matching: find.text('Wskazówki'),
          ),
          findsOneWidget,
        );

        // 4. Białe karty (#FFFFFF) i wyraźne odznaki punktowe 3 pkt / 2 pkt / 1 pkt.
        final cardFinder = find.byKey(Key('sm2_question_card_${data.q3Pkt.id}'));
        expect(cardFinder, findsOneWidget);
        final Container cardSurface = tester
            .widgetList<Container>(
              find.descendant(
                of: cardFinder,
                matching: find.byType(Container),
              ),
            )
            .firstWhere((c) {
          final d = c.decoration;
          return d is BoxDecoration && d.color == AppColors.lightCard;
        });
        expect(
          (cardSurface.decoration as BoxDecoration).color,
          equals(const Color(0xFFFFFFFF)),
        );

        expect(
          find.byKey(Key('review_question_points_badge_${data.q3Pkt.id}')),
          findsOneWidget,
        );
        expect(find.text('3 pkt'), findsOneWidget);
        expect(find.text('2 pkt'), findsOneWidget);
        expect(find.text('1 pkt'), findsOneWidget);

        // 5. Przełączenie na zakładkę „Moje Błędy” i weryfikacja przycisku Kliniki Błędów AI.
        final mistakesTabInk = find
            .ancestor(
              of: find.byKey(const Key('review_tab_mistakes')),
              matching: find.byType(InkWell),
            )
            .first;
        await tester.tap(mistakesTabInk);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('review_open_mistake_clinic_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('review_center_open_mistake_clinic_btn')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'navigates to /osk/mistake-clinic via top summary shortcut and Moje Błędy shortcut on desktop 1440x900',
      (tester) async {
        final today = DateTime(2026, 11, 23, 12, 0);
        final data = await bootstrapReviewData(tester, today);
        int clinicVisits = 0;

        final router = GoRouter(
          initialLocation: '/saved',
          routes: [
            GoRoute(
              path: '/saved',
              builder: (_, __) => const ReviewCenterScreen(),
            ),
            GoRoute(
              path: '/osk/mistake-clinic',
              builder: (_, __) {
                clinicVisits++;
                return Scaffold(
                  body: Center(
                    child: Text('Klinika AI Mock #$clinicVisits'),
                  ),
                );
              },
            ),
          ],
        );

        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(data.prefs),
              reviewClockProvider.overrideWithValue(today),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: ThemeMode.light,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Kliknięcie górnego skrótu do Kliniki Błędów AI -> /osk/mistake-clinic.
        await tester.tap(
          find.byKey(const Key('review_center_open_mistake_clinic_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Klinika AI Mock #1'), findsOneWidget);

        router.pop();
        await tester.pumpAndSettle();

        // Przejście do zakładki „Moje Błędy” i kliknięcie skrótu wewnątrz zakładki.
        final mistakesTabInk = find
            .ancestor(
              of: find.byKey(const Key('review_tab_mistakes')),
              matching: find.byType(InkWell),
            )
            .first;
        await tester.tap(mistakesTabInk);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('review_open_mistake_clinic_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Klinika AI Mock #2'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'works cleanly in OLED Dark Theme and starts SM-2 session from top CTA',
      (tester) async {
        final today = DateTime(2026, 11, 23, 12, 0);
        final data = await bootstrapReviewData(tester, today);

        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(data.prefs),
              reviewClockProvider.overrideWithValue(today),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const ReviewCenterScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('review_start_sm2_button')));
        await tester.pumpAndSettle();

        expect(find.byType(ReviewQuestionSessionScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ReviewQuestionSessionScreen requeues skipped question and shows summary card after completion',
      (tester) async {
        final today = DateTime(2026, 11, 23, 12, 0);
        final data = await bootstrapReviewData(tester, today);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(data.prefs),
              reviewClockProvider.overrideWithValue(today),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ReviewQuestionSessionScreen(
                sessionTitle: 'Sesja testowa SM-2',
                questions: [data.q3Pkt, data.q2Pkt],
                licenseCode: 'B',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pytanie 1 / 2'), findsOneWidget);

        // Pominięcie 1. pytania wsuwa je na koniec sesji (2 -> 3 pytania w kolejce).
        await tester.tap(find.byKey(const Key('saved_solver_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Pytanie 2 / 3'), findsOneWidget);

        // Odpowiedź na pytanie 2 i przejście do powracającego pytania 3.
        final String q2AnswerKey =
            data.q2Pkt.isYesNo ? 'yes_no_option_2' : 'abc_option_1';
        await tester.ensureVisible(find.byKey(Key(q2AnswerKey)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(q2AnswerKey)));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('saved_solver_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Pytanie 3 / 3'), findsOneWidget);

        await tester.tap(find.byKey(const Key('saved_solver_next_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('review_session_summary_card')),
          findsOneWidget,
        );
      },
    );
  });
}
