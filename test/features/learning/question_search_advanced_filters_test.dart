import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await QuestionRepository.instance.ensureInitialized();
    await ProgressRepository.instance.ensureInitialized();
  });

  group('QuestionSearchScreen — zaawansowane filtry i sesja treningowa (Prompt 91)',
      () {
    test('indeks oficjalnego numeru ID (#6852, 891) oraz filtry znaku/punktów/części/statusu',
        () async {
      final all = QuestionRepository.instance.allQuestions;
      expect(all, isNotEmpty);

      // 1. Oficjalny numer ID (np. 891 lub pierwszy dostępny z bazy + #6852 jeśli istnieje).
      final q891 = QuestionRepository.instance.getByOfficialQuestionNumber(891);
      if (q891 != null) {
        final found891 = searchExamQuestions(
          all,
          criteria: const QuestionSearchCriteria(query: '891'),
          languageCode: 'pl',
        );
        expect(found891, isNotEmpty);
        expect(found891.first.id, 891);
      }

      final sampleId = all.first.id;
      final foundHash = searchExamQuestions(
        all,
        criteria: QuestionSearchCriteria(query: '#$sampleId'),
        languageCode: 'pl',
      );
      expect(foundHash.length, 1);
      expect(foundHash.first.id, sampleId);

      // 2. Filtr po kodzie znaku drogowego (A-7, B-20).
      final a7Questions = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(signCodeFilter: 'A-7'),
        languageCode: 'pl',
      );
      expect(a7Questions, isNotEmpty);

      // Kombinacja: A-7 + 3 pkt + część podstawowa (TAK/NIE).
      final a7ThreePtsYesNo = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(
          signCodeFilter: 'A-7',
          pointsFilter: 3,
          typeFilter: QuestionTypeFilter.yesNo,
        ),
        languageCode: 'pl',
      );
      for (final q in a7ThreePtsYesNo) {
        expect(q.points, 3);
        expect(q.isYesNo, isTrue);
      }

      // 3. Filtr po statusie kursanta: błędne, ulubione, nierozwiązane.
      final wrongId = all[0].id;
      final favId = all[1].id;
      final unseenId = all[2].id;

      await ProgressRepository.instance.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: wrongId,
        isCorrect: false,
      );
      await ProgressRepository.instance.setFavorite(
        licenseCode: 'B',
        questionId: favId,
        isFavorite: true,
      );

      final wrongResults = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(
          statusFilter: QuestionStudentStatusFilter.wrong,
        ),
        languageCode: 'pl',
        licenseCode: 'B',
      );
      expect(wrongResults.any((q) => q.id == wrongId), isTrue);

      final favResults = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(
          statusFilter: QuestionStudentStatusFilter.favorite,
        ),
        languageCode: 'pl',
        licenseCode: 'B',
      );
      expect(favResults.any((q) => q.id == favId), isTrue);

      final unseenResults = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(
          statusFilter: QuestionStudentStatusFilter.unseen,
        ),
        languageCode: 'pl',
        licenseCode: 'B',
      );
      expect(unseenResults.any((q) => q.id == unseenId), isTrue);
      expect(unseenResults.any((q) => q.id == wrongId), isFalse);
    });

    testWidgets(
      'renderuje wszystkie filtry wielokryterialne i uruchamia sesję treningową z wyfiltrowanych pytań',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const QuestionSearchScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Sprawdzenie widoczności filtrów wagi punktowej, części egzaminu, statusu i znaków.
        expect(find.byKey(const Key('search_filter_pts_all')), findsOneWidget);
        expect(find.byKey(const Key('search_filter_pts_3')), findsOneWidget);
        expect(find.byKey(const Key('search_filter_pts_2')), findsOneWidget);
        expect(find.byKey(const Key('search_filter_pts_1')), findsOneWidget);
        expect(
          find.byKey(const Key('search_filter_type_yesno')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('search_filter_type_abc')), findsOneWidget);
        expect(
          find.byKey(const Key('search_filter_status_wrong')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('search_filter_status_unseen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('search_filter_status_favorite')),
          findsOneWidget,
        );
        for (final sign in const ['A-7', 'B-20', 'D-40', 'T-6a', 'S-2', 'P-4']) {
          expect(find.byKey(Key('search_filter_sign_$sign')), findsOneWidget);
        }

        // Wybór znaku A-7 i 3 punktów.
        await tester.tap(find.byKey(const Key('search_filter_sign_A-7')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('search_filter_pts_3')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('search_results_count')), findsOneWidget);
        final startBtn =
            find.byKey(const Key('start_filtered_training_session_button'));
        expect(startBtn, findsOneWidget);

        // Uruchomienie sesji treningowej z wyfiltrowanych pytań.
        await tester.tap(startBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(QuestionScreen), findsOneWidget);
      },
    );
  });
}
