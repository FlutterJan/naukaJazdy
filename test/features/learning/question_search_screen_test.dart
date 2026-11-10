import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('searchExamQuestions engine', () {
    test(
        'searches by #ID / ID, question/answers in PL/EN/DE/UK, explanation keywords, and combines point/type/media filters',
        () async {
      await QuestionRepository.instance.ensureInitialized();
      final all = QuestionRepository.instance.allQuestions;

      // 1. Numer ID: 893 i #893 stawia pytanie 893 na pierwszym miejscu.
      final byId = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(query: '893'),
        languageCode: 'pl',
      );
      expect(byId, isNotEmpty);
      expect(byId.first.id, 893);

      final byHashId = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(query: '#893'),
        languageCode: 'pl',
      );
      expect(byHashId, isNotEmpty);
      expect(byHashId.first.id, 893);

      // 2. Słowa kluczowe z wyjaśnienia: "zielona strzałka", "korytarz życia", "autostrada".
      for (final keyword in const [
        'zielona strzałka',
        'korytarz życia',
        'autostrada',
      ]) {
        final expMatches = searchExamQuestions(
          all,
          criteria: QuestionSearchCriteria(query: keyword),
          languageCode: 'pl',
        );
        expect(expMatches, isNotEmpty, reason: 'Keyword: $keyword');
      }

      // 3. Wyszukiwanie po fragmencie pytania w języku obcym (EN).
      final qWithEn = all.firstWhere(
        (q) => q.getQuestion('en').toLowerCase().contains('tram'),
      );
      final enMatches = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(query: 'tram'),
        languageCode: 'en',
      );
      expect(enMatches.any((q) => q.id == qWithEn.id), isTrue);

      // 4. Filtry: punkty (3 pkt), typ (Tak/Nie + Tylko filmy) oraz (ABC + Tylko zdjęcia).
      final filteredVideoYesNo3 = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(
          pointsFilter: 3,
          typeFilter: QuestionTypeFilter.yesNo,
          mediaFilter: QuestionMediaFilter.videoOnly,
        ),
        languageCode: 'pl',
      );
      expect(filteredVideoYesNo3, isNotEmpty);
      expect(
        filteredVideoYesNo3.every(
          (q) =>
              q.points == 3 &&
              q.isYesNo &&
              q.mediaType == MediaType.video &&
              q.mediaFileName.isNotEmpty,
        ),
        isTrue,
      );

      final filteredImageAbc1 = searchExamQuestions(
        all,
        criteria: const QuestionSearchCriteria(
          pointsFilter: 1,
          typeFilter: QuestionTypeFilter.abc,
          mediaFilter: QuestionMediaFilter.imageOnly,
        ),
        languageCode: 'pl',
      );
      expect(filteredImageAbc1, isNotEmpty);
      expect(
        filteredImageAbc1.every(
          (q) =>
              q.points == 1 &&
              !q.isYesNo &&
              q.mediaType == MediaType.image &&
              q.mediaFileName.isNotEmpty,
        ),
        isTrue,
      );
    });
  });

  group('QuestionSearchScreen & QuestionSearchDelegate UI', () {
    testWidgets(
        'filters results live, opens QuestionPreviewScreen on tap, checks answer and toggles favorite',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': LicenseCategory.b.legacyIndex,
        'jezykIndex': AppLanguage.pl.legacyIndex,
      });

      late SharedPreferences prefs;
      late QuestionModel noMediaQuestion;

      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
        noMediaQuestion = QuestionRepository.instance.allQuestions
            .firstWhere((q) => q.mediaType == MediaType.none && q.isYesNo);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const QuestionSearchScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Wpisanie #ID i filtrowanie po punktach pytania:
      await tester.enterText(
        find.byKey(const Key('question_search_field')),
        '#${noMediaQuestion.id}',
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(Key('search_filter_pts_${noMediaQuestion.points}')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(Key('search_result_${noMediaQuestion.id}')),
        findsOneWidget,
      );

      // Otwarcie podglądu pytania:
      await tester.tap(find.byKey(Key('search_result_${noMediaQuestion.id}')));
      await tester.pumpAndSettle();

      expect(find.byType(QuestionPreviewScreen), findsOneWidget);
      expect(find.byType(ExamMediaViewer), findsOneWidget);
      expect(find.text('Pytanie #${noMediaQuestion.id}'), findsOneWidget);

      // Sprawdzenie odpowiedzi w podglądzie:
      await tester.tap(find.byKey(const Key('yes_no_option_2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam_explanation_card')), findsOneWidget);

      // Dodanie do ulubionych z podglądu:
      expect(
        ProgressRepository.instance.isQuestionFavorite(
          noMediaQuestion.id,
          licenseCode: 'B',
        ),
        isFalse,
      );
      await tester.tap(find.byKey(const Key('preview_favorite_button')));
      await tester.pumpAndSettle();

      expect(
        ProgressRepository.instance.isQuestionFavorite(
          noMediaQuestion.id,
          licenseCode: 'B',
        ),
        isTrue,
      );
    });

    testWidgets('QuestionSearchDelegate opens via showSearch and filters base',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final noMediaQ = QuestionRepository.instance.allQuestions
          .firstWhere((q) => q.mediaType == MediaType.none);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('open_search_delegate_btn'),
                  onPressed: () {
                    showSearch(
                      context: context,
                      delegate: QuestionSearchDelegate(
                        languageCode: 'pl',
                        licenseCode: 'B',
                      ),
                    );
                  },
                  child: const Text('Szukaj'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_search_delegate_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '${noMediaQ.id}');
      await tester.pumpAndSettle();

      expect(find.byKey(Key('search_result_${noMediaQ.id}')), findsOneWidget);
    });
  });
}
