import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';

void main() {
  const String csvHeader =
      'Lp.;Numer pytania;Pytanie;Odp A;Odp B;Odp C;Poprawna odp;Media;Zakres struktury;'
      'PJM pytanie;PJM odp A;PJM odp B;PJM odp C;'
      'Pytanie ENG;Odp A ENG;Odp B ENG;Odp C ENG;'
      'Pytanie DE;Odp A DE;Odp B DE;Odp C DE;'
      'Pytanie UK;Odp A UK;Odp B UK;Odp C UK;'
      'Wartosc punktowa;Kategoria tematyczna;Podpowiedz';

  const String sampleMainCsv = '$csvHeader\n'
      '1;891;Czy przed znakiem B-20 STOP należy zatrzymać pojazd?;;;;Tak;img1.jpg;A,B;;;;;'
      'Should you stop before the B-20 STOP sign?;;;;'
      'Muss man vor dem Zeichen B-20 STOP anhalten?;;;;'
      'Чи потрібно зупинятися перед знаком B-20 STOP?;;;;'
      '3;Znaki drogowe;Znak B-20 nakazuje bezwzględne zatrzymanie przed linią P-12.\n'
      '2;6852;Który pojazd ma pierwszeństwo na skrzyżowaniu z tabliczką T-6a?;'
      'Pojazd na drodze z pierwszeństwem;Pojazd z prawej strony;Tramwaj z podporządkowanej;A;img2.jpg;B,C;;;;;'
      'Which vehicle has priority at an intersection with plate T-6a?;'
      'Vehicle on priority road;Vehicle from the right;Tram from minor road;'
      'Welches Fahrzeug hat Vorfahrt an der Kreuzung mit Zusatzschild T-6a?;'
      'Fahrzeug auf Vorfahrtstraße;Fahrzeug von rechts;Straßenbahn;'
      'Який транспортний засіб має перевагу на перехресті з табличкою T-6a?;'
      'На головній дорозі;Праворуч;Трамвай;'
      '2;Pierwszeństwo przejazdu;Tabliczka T-6a wskazuje łamany przebieg drogi z pierwszeństwem D-1.\n'
      '3;9104;Jaką maksymalną prędkość dopuszcza się w strefie zamieszkania?;'
      '20 km/h;30 km/h;50 km/h;A;;A;;;;;'
      'What is the maximum speed in a residential zone?;20 km/h;30 km/h;50 km/h;'
      'Wie hoch ist die Höchstgeschwindigkeit im verkehrsberuhigten Bereich?;20 km/h;30 km/h;50 km/h;'
      'Яка максимальна швидкість у житловій зоні?;20 km/h;30 km/h;50 km/h;'
      '1;Prędkość i odstępy;Znak D-40 strefa zamieszkania ogranicza prędkość do 20 km/h.';

  group('QuestionRepository Web & Isolate initialization', () {
    test('inicjalizuje bazę w trybie Flutter Web (simulateWeb: true) bez Isolate.run', () async {
      final repo = QuestionRepository.detached();

      await repo.initializeFromCsvStrings(
        mainCsv: sampleMainCsv,
        thematicCsvs: const <String>[],
        simulateWeb: true,
      );

      expect(repo.isInitialized, isTrue);
      expect(repo.totalQuestionsCount, 3);
      expect(repo.getByOfficialQuestionNumber(891)?.points, 3);
      expect(repo.getByOfficialQuestionNumber(6852)?.isYesNo, isFalse);
    });

    test('inicjalizuje bazę w trybie natywnym (simulateWeb: false) przez Isolate.run', () async {
      final repo = QuestionRepository.detached();

      await repo.initializeFromCsvStrings(
        mainCsv: sampleMainCsv,
        thematicCsvs: const <String>[],
        simulateWeb: false,
      );

      expect(repo.isInitialized, isTrue);
      expect(repo.totalQuestionsCount, 3);
      expect(repo.getByOfficialQuestionNumber(9104)?.points, 1);
      expect(repo.getByOfficialQuestionNumber(999999), isNull);
    });
  });

  group('QuestionRepository O(1) & Full-Text Search', () {
    late QuestionRepository repo;

    setUp(() async {
      repo = QuestionRepository.detached();
      await repo.initializeFromCsvStrings(
        mainCsv: sampleMainCsv,
        thematicCsvs: const <String>[],
        simulateWeb: true,
      );
    });

    test('getByOfficialQuestionNumber zwraca pytanie w czasie O(1)', () {
      final q891 = repo.getByOfficialQuestionNumber(891);
      final q6852 = repo.getByOfficialQuestionNumber(6852);

      expect(q891, isNotNull);
      expect(q891!.id, 891);
      expect(q891.isYesNo, isTrue);

      expect(q6852, isNotNull);
      expect(q6852!.id, 6852);
      expect(q6852.isYesNo, isFalse);

      expect(repo.getByOfficialQuestionNumber(-1), isNull);
    });

    test('searchQuestions wyszukuje po treści w 4 językach, wyjaśnieniu i numerze', () {
      expect(
        repo.searchQuestions(query: 'bezwzględne zatrzymanie').map((q) => q.id),
        <int>[891],
      );
      expect(
        repo.searchQuestions(query: 'residential zone').map((q) => q.id),
        <int>[9104],
      );
      expect(
        repo.searchQuestions(query: 'Vorfahrtstraße').map((q) => q.id),
        <int>[6852],
      );
      expect(
        repo.searchQuestions(query: 'житловій зоні').map((q) => q.id),
        <int>[9104],
      );
      expect(
        repo.searchQuestions(query: '6852').map((q) => q.id),
        <int>[6852],
      );
    });

    test('searchQuestions filtruje po signCode, category, pointsWeight i isBasicPart', () {
      expect(
        repo.searchQuestions(signCode: 'b-20').map((q) => q.id),
        <int>[891],
      );
      expect(
        repo.searchQuestions(signCode: 'P-12').map((q) => q.id),
        <int>[891],
      );
      expect(
        repo.searchQuestions(signCode: 't-6a').map((q) => q.id),
        <int>[6852],
      );
      expect(
        repo.searchQuestions(signCode: 'D-40').map((q) => q.id),
        <int>[9104],
      );
      expect(
        repo.searchQuestions(
          category: LicenseCategory.b,
          pointsWeight: 2,
          isBasicPart: false,
        ).map((q) => q.id),
        <int>[6852],
      );
      expect(
        repo.searchQuestions(
          category: LicenseCategory.a,
          isBasicPart: true,
        ).map((q) => q.id),
        <int>[891],
      );
    });

    test('searchQuestions na 3549 pytaniach wykonuje się poniżej 5 ms', () async {
      final buffer = StringBuffer(csvHeader)..write('\n');
      for (int i = 1; i <= 3549; i++) {
        final officialId = 1000 + i;
        final isStop = i == 2500;
        final textPl = isStop
            ? 'Czy przed znakiem B-20 STOP obowiązuje bezwzględne zatrzymanie?'
            : 'Przykładowe pytanie egzaminacyjne numer $officialId o ruchu drogowym';
        buffer.writeln(
          '$i;$officialId;$textPl;;;;Tak;;B;;;;;'
          'Sample question $officialId;;;;'
          'Beispielfrage $officialId;;;;'
          'Приклад питання $officialId;;;;'
          '3;Zasady ruchu;Wyjaśnienie do pytania $officialId.',
        );
      }

      final largeRepo = QuestionRepository.detached();
      await largeRepo.initializeFromCsvStrings(
        mainCsv: buffer.toString(),
        thematicCsvs: const <String>[],
        simulateWeb: true,
      );
      expect(largeRepo.totalQuestionsCount, 3549);

      // Rozgrzewka JIT przed pomiarem
      largeRepo.searchQuestions(query: 'bezwzględne zatrzymanie', signCode: 'B-20');

      final sw = Stopwatch()..start();
      final hits = largeRepo.searchQuestions(
        query: 'bezwzględne zatrzymanie',
        category: LicenseCategory.b,
        pointsWeight: 3,
        isBasicPart: true,
        signCode: 'B-20',
      );
      sw.stop();

      expect(hits.map((q) => q.id), <int>[3500]);
      expect(sw.elapsedMilliseconds, lessThan(5));
    });
  });
}
