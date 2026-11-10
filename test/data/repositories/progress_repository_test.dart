import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProgressRepository', () {
    test('tracks per-license status, mistakeCount, and unique answered count', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = ProgressRepository.detached();
      await repo.ensureInitialized();

      // Początkowy stan to unseen.
      expect(
        repo.getQuestionProgress('B', 100).status,
        QuestionStatus.unseen,
      );

      // Błędna odpowiedź w kat. B zwiększa mistakeCount i ustawia wrong.
      final t1 = DateTime(2026, 11, 10, 15, 0);
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 100,
        isCorrect: false,
        answeredAt: t1,
      );

      final afterWrong = repo.getQuestionProgress('B', 100);
      expect(afterWrong.status, QuestionStatus.wrong);
      expect(afterWrong.mistakeCount, 1);
      expect(afterWrong.lastAnsweredAt, t1);

      // Kat. A pozostaje niezależna (unseen).
      expect(repo.getQuestionProgress('A', 100).status, QuestionStatus.unseen);

      // Ponowna (tym razem poprawna) odpowiedź na to samo pytanie w B:
      // zmienia status na correct, zachowuje mistakeCount = 1,
      // a liczba unikalnych pytań nadal wynosi 1 (brak nieskończonej inkrementacji).
      final t2 = DateTime(2026, 11, 10, 15, 5);
      await repo.recordQuestionAnswer(
        licenseCode: 'B',
        questionId: 100,
        isCorrect: true,
        answeredAt: t2,
      );

      final afterCorrect = repo.getQuestionProgress('B', 100);
      expect(afterCorrect.status, QuestionStatus.correct);
      expect(afterCorrect.mistakeCount, 1);
      expect(afterCorrect.lastAnsweredAt, t2);

      expect(repo.getAnsweredCountForQuestions('B', [100, 100, 101, 102]), 1);
      expect(repo.getAnsweredCountForQuestions('A', [100, 101, 102]), 0);
    });

    test('saves and reads last_index_cat_X_lic_Y independently per license', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = ProgressRepository.detached();
      await repo.ensureInitialized();

      await repo.saveLastQuestionIndex(3, 1, 17); // dział 3, kat. B
      await repo.saveLastQuestionIndex(3, 0, 5); // dział 3, kat. A

      expect(repo.getLastQuestionIndex(3, 1), 17);
      expect(repo.getLastQuestionIndex(3, 0), 5);
      expect(repo.getLastQuestionIndex(4, 1), 0);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('last_index_cat_3_lic_1'), 17);
      expect(prefs.getInt('last_index_cat_3_lic_0'), 5);
    });

    test('migrates legacy SharedPreferences keys and syncs favorites cleanly', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'kategoriaIndex': 1,
        'progress_category_2_1': 14,
        'saved_question_indices': <String>['99'],
        'ListaZadan': <String>['100'],
        '100': <String>['100', 'true', 'true'],
      });

      final repo = ProgressRepository.detached();
      await repo.ensureInitialized();

      expect(repo.selectedLicenseIndex, 1);
      expect(repo.selectedLicenseCode, 'B');
      expect(repo.getLastQuestionIndex(2, 1), 14);

      expect(repo.isQuestionFavorite(99, licenseCode: 'B'), isTrue);
      expect(repo.isQuestionFavorite(100, licenseCode: 'B'), isTrue);
      expect(repo.getFavoriteQuestionIds(), [99, 100]);

      await repo.setFavorite(
        licenseCode: 'B',
        questionId: 99,
        isFavorite: false,
        updateAllLicensesOnRemove: true,
      );
      expect(repo.isQuestionFavorite(99, licenseCode: 'B'), isFalse);
      expect(repo.getFavoriteQuestionIds(), [100]);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('last_index_cat_2_lic_1'), 14);
      expect(prefs.getStringList('saved_question_indices'), ['100']);
    });

    test('Riverpod providers expose ProgressRepository singleton', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final repo = await container.read(progressRepositoryInitProvider.future);
      expect(identical(repo, ProgressRepository.instance), isTrue);
      expect(repo.isInitialized, isTrue);
    });
  });
}

