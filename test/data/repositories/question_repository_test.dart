import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QuestionRepository', () {
    test('loads and parses all CSV assets once via Isolate.run with O(1) lookups', () async {
      final repository = QuestionRepository.instance;

      // Równoległe wywołania powinny współdzielić pojedyncze ładowanie.
      await Future.wait([
        repository.ensureInitialized(),
        repository.ensureInitialized(),
      ]);

      expect(repository.isInitialized, isTrue);
      expect(repository.totalQuestionsCount, 3549);

      final q99 = repository.getQuestionById(99);
      expect(q99, isNotNull);
      expect(q99!.id, 99);
      expect(q99.isYesNo, isTrue);
      expect(q99.correctAnswer, 'Tak');
      expect(q99.mediaType, MediaType.video);
      expect(q99.mediaFileName, 'AK_D05_06_org');
      expect(q99.points, 3);

      // Pytanie 290 ma pełne tłumaczenie UA po uzupełnieniu w PROMPT 81.
      final q290 = repository.getQuestionById(290);
      expect(q290, isNotNull);
      expect(q290!.isYesNo, isFalse);
      expect(q290.getQuestion('uk'), isNotEmpty);
      expect(q290.getQuestion('uk'), isNot(equals(q290.getQuestion('pl'))));
      expect(q290.getAnswers('uk'), hasLength(3));
      expect(q290.getAnswers('pl'), hasLength(3));

      expect(repository.getQuestionById(-999), isNull);

      final allB = repository.getAllQuestionsForLicense('b');
      expect(allB, hasLength(2052));

      final cat0B = repository.getQuestionsForThematicCategory(0, 'B');
      expect(cat0B, hasLength(124));

      expect(repository.getQuestionsForThematicCategory(-1, 'B'), isEmpty);
      expect(repository.getQuestionsForThematicCategory(99, 'B'), isEmpty);
    });

    test('Riverpod providers expose initialized QuestionRepository singleton', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final repo = await container.read(questionRepositoryInitProvider.future);
      expect(identical(repo, QuestionRepository.instance), isTrue);
      expect(repo.isInitialized, isTrue);
    });
  });
}

