import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/models/ai_instructor_models.dart';
import 'package:nauka_jazdy/features/ai_instructor/services/ai_instructor_service.dart';
import 'package:nauka_jazdy/features/ai_instructor/services/offline_word_knowledge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

class _TrickyAuditCase {
  final String label;
  final AiQuestionContext context;
  final List<String> expectedSubstrings;
  final List<String> expectedSignCodes;
  final String expectedLawFragment;

  const _TrickyAuditCase({
    required this.label,
    required this.context,
    required this.expectedSubstrings,
    this.expectedSignCodes = const <String>[],
    required this.expectedLawFragment,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OfflineRuleBasedAiInstructorService service;

  setUpAll(() async {
    T.aktualnyJezyk = 0;
    await RoadSignRepository.instance.ensureInitialized();
    service = OfflineRuleBasedAiInstructorService(
      signRepository: RoadSignRepository.instance,
    );
  });

  group('PoRD 2026 Audit of OfflineWordKnowledge', () {
    test('contains no outdated 60 km/h night speed limit and confirms 2026 rules', () {
      final speedTopic = OfflineWordKnowledge.wordRuleTopics
          .firstWhere((t) => t.id == 'speed_distance');
      expect(speedTopic.simpleExplanation.pl, contains('50 km/h'));
      expect(speedTopic.simpleExplanation.pl, isNot(contains('60 km/h')));
      expect(
        speedTopic.examTraps.pl.toLowerCase(),
        contains('nie obowiązuje już limit 60 km/h w nocy'),
      );

      final penaltyTopic = OfflineWordKnowledge.wordRuleTopics
          .firstWhere((t) => t.id == 'penalty_points_recidivism');
      expect(penaltyTopic.simpleExplanation.pl, contains('15 punktów karnych'));
      expect(penaltyTopic.simpleExplanation.pl, contains('1 roku od dnia opłacenia grzywny'));
      expect(penaltyTopic.simpleExplanation.pl, contains('20 pkt'));
      expect(penaltyTopic.simpleExplanation.pl, contains('2×'));
    });

    test('covers 25 trickiest WORD questions across all major sections with 4-step structure', () async {
      final List<_TrickyAuditCase> cases = <_TrickyAuditCase>[
        const _TrickyAuditCase(
          label: '1. Policjant przodem mimo zielonego światła',
          context: AiQuestionContext(
            questionId: 1,
            questionText: 'Czy możesz wjechać na skrzyżowanie, gdy pali się zielone światło, ale policjant stoi do Ciebie przodem?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 3,
            thematicCategory: 'Osoby uprawnione do kierowania ruchem',
            explanationPl: 'Nie. Polecenia policjanta są ważniejsze od sygnalizacji świetlnej.',
            questionTextPl: 'Czy możesz wjechać na skrzyżowanie, gdy pali się zielone światło, ale policjant stoi do Ciebie przodem?',
          ),
          expectedSubstrings: <String>['Art. 5', 'STOP'],
          expectedLawFragment: 'Art. 5',
        ),
        const _TrickyAuditCase(
          label: '2. Zielona strzałka warunkowa S-2 bez zatrzymania',
          context: AiQuestionContext(
            questionId: 2,
            questionText: 'Czy na sygnalizatorze S-2 z zieloną strzałką możesz skręcić w prawo bez zatrzymania, gdy nikogo nie ma?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 3,
            thematicCategory: 'Sygnalizacja świetlna',
            explanationPl: 'Nie. Przed sygnalizatorem S-2 należy obowiązkowo zatrzymać pojazd.',
            questionTextPl: 'Czy na sygnalizatorze S-2 z zieloną strzałką możesz skręcić w prawo bez zatrzymania, gdy nikogo nie ma?',
          ),
          expectedSubstrings: <String>['S-2', 'zatrzym'],
          expectedSignCodes: <String>['S-2'],
          expectedLawFragment: '§ 96',
        ),
        const _TrickyAuditCase(
          label: '3. Sygnalizator S-3 w lewo a zakaz zawracania',
          context: AiQuestionContext(
            questionId: 3,
            questionText: 'Czy na skrzyżowaniu z sygnalizatorem kierunkowym S-3 nadającym strzałkę w lewo wolno zawrócić?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 3,
            thematicCategory: 'Sygnalizacja świetlna',
            explanationPl: 'Nie. Sygnalizator S-3 w lewo zabrania zawracania.',
            questionTextPl: 'Czy na skrzyżowaniu z sygnalizatorem kierunkowym S-3 nadającym strzałkę w lewo wolno zawrócić?',
          ),
          expectedSubstrings: <String>['S-3', 'zawrac', '§ 97'],
          expectedSignCodes: <String>['S-3'],
          expectedLawFragment: '§ 95–108',
        ),
        const _TrickyAuditCase(
          label: '4. Tramwaj z lewej na skrzyżowaniu równorzędnym',
          context: AiQuestionContext(
            questionId: 4,
            questionText: 'Czy na skrzyżowaniu równorzędnym bez znaków ustępujesz pierwszeństwa tramwajowi nadjeżdżającemu z lewej strony?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Tak',
            points: 3,
            thematicCategory: 'Pierwszeństwo przejazdu',
            explanationPl: 'Tak. Na skrzyżowaniu równorzędnym tramwaj ma pierwszeństwo niezależnie od kierunku.',
            questionTextPl: 'Czy na skrzyżowaniu równorzędnym bez znaków ustępujesz pierwszeństwa tramwajowi nadjeżdżającemu z lewej strony?',
          ),
          expectedSubstrings: <String>['tramwaj', 'równorzędnym'],
          expectedLawFragment: 'Art. 25',
        ),
        const _TrickyAuditCase(
          label: '5. Tramwaj wyjeżdżający z pętli/zajezdni',
          context: AiQuestionContext(
            questionId: 5,
            questionText: 'Czy tramwaj wyjeżdżający z zajezdni na jezdnię ma pierwszeństwo przed samochodami?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 3,
            thematicCategory: 'Pierwszeństwo przejazdu',
            explanationPl: 'Nie. Wyjazd z pętli lub zajezdni to włączanie się do ruchu.',
            questionTextPl: 'Czy tramwaj wyjeżdżający z zajezdni na jezdnię ma pierwszeństwo przed samochodami?',
          ),
          expectedSubstrings: <String>['Art. 17', 'zajezdni'],
          expectedLawFragment: 'Art. 17',
        ),
        const _TrickyAuditCase(
          label: '6. Kierunkowskaz na łamanym pierwszeństwie T-6a',
          context: AiQuestionContext(
            questionId: 6,
            questionText: 'Czy jadąc drogą z pierwszeństwem przebiegającą w lewo zgodnie z tabliczką T-6a, musisz włączyć lewy kierunkowskaz?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Tak',
            points: 2,
            thematicCategory: 'Pierwszeństwo przejazdu',
            explanationPl: 'Tak. Zmiana kierunku jazdy wymaga użycia kierunkowskazu nawet na drodze z pierwszeństwem.',
            questionTextPl: 'Czy jadąc drogą z pierwszeństwem przebiegającą w lewo zgodnie z tabliczką T-6a, musisz włączyć lewy kierunkowskaz?',
          ),
          expectedSubstrings: <String>['T-6a', 'kierunkowskaz'],
          expectedSignCodes: <String>['T-6a'],
          expectedLawFragment: 'Art. 25',
        ),
        const _TrickyAuditCase(
          label: '7. Rondo z samym znakiem C-12 bez A-7',
          context: AiQuestionContext(
            questionId: 7,
            questionText: 'Czy na rondzie oznaczonym wyłącznie znakiem C-12 (bez znaku A-7) wjeżdżający z prawej ma pierwszeństwo?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Tak',
            points: 3,
            thematicCategory: 'Pierwszeństwo przejazdu',
            explanationPl: 'Tak. Sam znak C-12 bez A-7 oznacza skrzyżowanie równorzędne z zasadą prawej ręki.',
            questionTextPl: 'Czy na rondzie oznaczonym wyłącznie znakiem C-12 (bez znaku A-7) wjeżdżający z prawej ma pierwszeństwo?',
          ),
          expectedSubstrings: <String>['C-12', 'praw'],
          expectedSignCodes: <String>['C-12'],
          expectedLawFragment: '§ 36',
        ),
        const _TrickyAuditCase(
          label: '8. Wyjazd ze strefy zamieszkania D-41 (auto z lewej)',
          context: AiQuestionContext(
            questionId: 8,
            questionText: 'Wyjeżdżasz ze strefy zamieszkania oznaczonej znakiem D-41. Czy musisz ustąpić pojazdowi nadjeżdżającemu z lewej strony?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Tak',
            points: 3,
            thematicCategory: 'Włączanie się do ruchu',
            explanationPl: 'Tak. Wyjazd ze strefy zamieszkania jest włączaniem się do ruchu.',
            questionTextPl: 'Wyjeżdżasz ze strefy zamieszkania oznaczonej znakiem D-41. Czy musisz ustąpić pojazdowi nadjeżdżającemu z lewej strony?',
          ),
          expectedSubstrings: <String>['D-41', 'włącz'],
          expectedSignCodes: <String>['D-41'],
          expectedLawFragment: 'Art. 17',
        ),
        const _TrickyAuditCase(
          label: '9. Wyprzedzanie na przejściu z sygnalizacją świetlną',
          context: AiQuestionContext(
            questionId: 9,
            questionText: 'Czy na przejściu dla pieszych z działającą sygnalizacją świetlną wolno wyprzedzić inny pojazd?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Tak',
            points: 3,
            thematicCategory: 'Ochrona pieszych i rowerzystów',
            explanationPl: 'Tak. Zakaz wyprzedzania na przejściu nie dotyczy przejść o ruchu kierowanym sygnalizacją.',
            questionTextPl: 'Czy na przejściu dla pieszych z działającą sygnalizacją świetlną wolno wyprzedzić inny pojazd?',
          ),
          expectedSubstrings: <String>['sygnalizacją', 'Art. 26'],
          expectedLawFragment: 'Art. 26',
        ),
        const _TrickyAuditCase(
          label: '10. Prędkość w obszarze zabudowanym w nocy (50 km/h 24/7)',
          context: AiQuestionContext(
            questionId: 10,
            questionText: 'Jaka jest dopuszczalna prędkość samochodu osobowego na obszarze zabudowanym o godzinie 2:00 w nocy, jeśli znaki nie stanowią inaczej?',
            isYesNo: false,
            answerOptions: <String>['50 km/h', '60 km/h', '70 km/h'],
            correctAnswer: '50 km/h',
            points: 2,
            thematicCategory: 'Prędkość i hamowanie',
            explanationPl: '50 km/h obowiązuje na obszarze zabudowanym przez całą dobę (brak wyższego limitu w nocy).',
            questionTextPl: 'Jaka jest dopuszczalna prędkość samochodu osobowego na obszarze zabudowanym o godzinie 2:00 w nocy, jeśli znaki nie stanowią inaczej?',
            optionsPl: <String>['50 km/h', '60 km/h', '70 km/h'],
          ),
          expectedSubstrings: <String>['50 km/h', 'Art. 20'],
          expectedLawFragment: 'Art. 19–21',
        ),
        const _TrickyAuditCase(
          label: '11. Bezpieczny odstęp na autostradzie przy 140 km/h',
          context: AiQuestionContext(
            questionId: 11,
            questionText: 'Jaki minimalny odstęp od poprzedzającego pojazdu musisz zachować na autostradzie jadąc z prędkością 140 km/h?',
            isYesNo: false,
            answerOptions: <String>['50 m', '70 m', '100 m'],
            correctAnswer: '70 m',
            points: 2,
            thematicCategory: 'Prędkość i hamowanie',
            explanationPl: 'Minimalny odstęp w metrach wynosi połowę prędkości: 140 / 2 = 70 m.',
            questionTextPl: 'Jaki minimalny odstęp od poprzedzającego pojazdu musisz zachować na autostradzie jadąc z prędkością 140 km/h?',
            optionsPl: <String>['50 m', '70 m', '100 m'],
          ),
          expectedSubstrings: <String>['70 m', 'Art. 19'],
          expectedLawFragment: 'Art. 19',
        ),
        const _TrickyAuditCase(
          label: '12. Zakaz skrętu w lewo B-21 a zawracanie',
          context: AiQuestionContext(
            questionId: 12,
            questionText: 'Czy za znakiem B-21 "zakaz skręcania w lewo" wolno zawrócić na najbliższym skrzyżowaniu?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 2,
            thematicCategory: 'Znaki zakazu',
            explanationPl: 'Nie. Znak B-21 zabrania zarówno skręcania w lewo, jak i zawracania.',
            questionTextPl: 'Czy za znakiem B-21 "zakaz skręcania w lewo" wolno zawrócić na najbliższym skrzyżowaniu?',
          ),
          expectedSubstrings: <String>['B-21', 'zawrac'],
          expectedSignCodes: <String>['B-21'],
          expectedLawFragment: 'Rozporządzenia',
        ),
        const _TrickyAuditCase(
          label: '13. Zakaz zawracania B-23 a skręt w lewo',
          context: AiQuestionContext(
            questionId: 13,
            questionText: 'Czy znak B-23 "zakaz zawracania" zabrania skręcenia w lewo na skrzyżowaniu?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 2,
            thematicCategory: 'Znaki zakazu',
            explanationPl: 'Nie. Znak B-23 zabrania tylko zawracania, skręt w lewo jest dozwolony.',
            questionTextPl: 'Czy znak B-23 "zakaz zawracania" zabrania skręcenia w lewo na skrzyżowaniu?',
          ),
          expectedSubstrings: <String>['B-23', 'w lewo'],
          expectedSignCodes: <String>['B-23'],
          expectedLawFragment: 'Rozporządzenia',
        ),
        const _TrickyAuditCase(
          label: '14. Wyprzedzanie motocykla jednośladowego pod B-25',
          context: AiQuestionContext(
            questionId: 14,
            questionText: 'Czy za znakiem B-25 "zakaz wyprzedzania" wolno wyprzedzić rower lub motocykl jednośladowy bez przekraczania linii P-4?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Tak',
            points: 2,
            thematicCategory: 'Manewry na drodze',
            explanationPl: 'Tak. Znak B-25 dotyczy wyłącznie pojazdów silnikowych wielośladowych.',
            questionTextPl: 'Czy za znakiem B-25 "zakaz wyprzedzania" wolno wyprzedzić rower lub motocykl jednośladowy bez przekraczania linii P-4?',
          ),
          expectedSubstrings: <String>['B-25', 'rower', 'Art. 24'],
          expectedSignCodes: <String>['B-25', 'P-4'],
          expectedLawFragment: '§ 23',
        ),
        const _TrickyAuditCase(
          label: '15. Parkowanie na chodniku (DMC 2,5 t i 1,5 m)',
          context: AiQuestionContext(
            questionId: 15,
            questionText: 'Jaka minimalna szerokość chodnika musi pozostać dla pieszych przy parkowaniu samochodu osobowego o DMC do 2,5 t?',
            isYesNo: false,
            answerOptions: <String>['1,0 m', '1,5 m', '2,0 m'],
            correctAnswer: '1,5 m',
            points: 2,
            thematicCategory: 'Zatrzymanie i postój',
            explanationPl: 'Dla pieszych należy pozostawić co najmniej 1,5 m szerokości chodnika.',
            questionTextPl: 'Jaka minimalna szerokość chodnika musi pozostać dla pieszych przy parkowaniu samochodu osobowego o DMC do 2,5 t?',
            optionsPl: <String>['1,0 m', '1,5 m', '2,0 m'],
          ),
          expectedSubstrings: <String>['1,5 m', 'Art. 47'],
          expectedLawFragment: 'Art. 47',
        ),
        const _TrickyAuditCase(
          label: '16. Zatrzymanie na poboczu z linią ciągłą P-7b',
          context: AiQuestionContext(
            questionId: 16,
            questionText: 'Czy wolno zjechać przez krawędziową linię ciągłą P-7b, aby zaparkować na poboczu?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 2,
            thematicCategory: 'Zatrzymanie i postój',
            explanationPl: 'Nie. Linia krawędziowa ciągła P-7b zabrania wjazdu na pobocze.',
            questionTextPl: 'Czy wolno zjechać przez krawędziową linię ciągłą P-7b, aby zaparkować na poboczu?',
          ),
          expectedSubstrings: <String>['P-7b', 'pobocz'],
          expectedSignCodes: <String>['P-7b'],
          expectedLawFragment: 'Art. 46',
        ),
        const _TrickyAuditCase(
          label: '17. Korytarz życia na drodze 3-pasmowej',
          context: AiQuestionContext(
            questionId: 17,
            questionText: 'W którą stronę zjeżdżają kierowcy na środkowym i prawym pasie autostrady, tworząc korytarz życia?',
            isYesNo: false,
            answerOptions: <String>['W lewo', 'W prawo', 'Stoją na środku'],
            correctAnswer: 'W prawo',
            points: 3,
            thematicCategory: 'Jazda na drogach specjalnych',
            explanationPl: 'Lewy pas zjeżdża w lewo, wszystkie pozostałe pasy w prawo.',
            questionTextPl: 'W którą stronę zjeżdżają kierowcy na środkowym i prawym pasie autostrady, tworząc korytarz życia?',
            optionsPl: <String>['W lewo', 'W prawo', 'Stoją na środku'],
          ),
          expectedSubstrings: <String>['W prawo', 'korytarz'],
          expectedLawFragment: 'Art. 9',
        ),
        const _TrickyAuditCase(
          label: '18. Tylne światło przeciwmgłowe (<50 m)',
          context: AiQuestionContext(
            questionId: 18,
            questionText: 'Kiedy wolno włączyć tylne światło przeciwmgłowe w samochodzie osobowym?',
            isYesNo: false,
            answerOptions: <String>[
              'Przy widoczności poniżej 100 m',
              'Przy widoczności poniżej 50 m',
              'Zawsze w deszczu',
            ],
            correctAnswer: 'Przy widoczności poniżej 50 m',
            points: 2,
            thematicCategory: 'Używanie świateł i sygnałów dźwiękowych',
            explanationPl: 'Tylne światło przeciwmgłowe wolno używać wyłącznie przy widoczności poniżej 50 m.',
            questionTextPl: 'Kiedy wolno włączyć tylne światło przeciwmgłowe w samochodzie osobowym?',
            optionsPl: <String>[
              'Przy widoczności poniżej 100 m',
              'Przy widoczności poniżej 50 m',
              'Zawsze w deszczu',
            ],
          ),
          expectedSubstrings: <String>['50 m', 'Art. 30'],
          expectedLawFragment: 'Art. 30',
        ),
        const _TrickyAuditCase(
          label: '19. Przejazd kolejowy z podnoszącą się rogatką i czerwonym światłem',
          context: AiQuestionContext(
            questionId: 19,
            questionText: 'Czy możesz wjechać na przejazd kolejowy, gdy zapory się podnoszą, ale czerwone światło wciąż miga?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 3,
            thematicCategory: 'Przejazdy kolejowe i tramwajowe',
            explanationPl: 'Nie. Dopóki świeci czerwone światło lub zapory nie są całkowicie otwarte, wjazd jest zabroniony.',
            questionTextPl: 'Czy możesz wjechać na przejazd kolejowy, gdy zapory się podnoszą, ale czerwone światło wciąż miga?',
          ),
          expectedSubstrings: <String>['czerwone', 'Art. 28'],
          expectedLawFragment: 'Art. 28',
        ),
        const _TrickyAuditCase(
          label: '20. Światła awaryjne podczas holowania',
          context: AiQuestionContext(
            questionId: 20,
            questionText: 'Czy podczas holowania samochód holowany powinien mieć włączone światła awaryjne?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 2,
            thematicCategory: 'Holowanie i awarie',
            explanationPl: 'Nie. Światła awaryjne zasłaniają kierunkowskazy; w pojeździe holowanym włącza się światła pozycyjne.',
            questionTextPl: 'Czy podczas holowania samochód holowany powinien mieć włączone światła awaryjne?',
          ),
          expectedSubstrings: <String>['awaryjnych', 'Art. 31'],
          expectedLawFragment: 'Art. 31',
        ),
        const _TrickyAuditCase(
          label: '21. Prędkość a pole widzenia kierowcy',
          context: AiQuestionContext(
            questionId: 21,
            questionText: 'Czy wraz ze wzrostem prędkości pole widzenia kierowcy się poszerza?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 2,
            thematicCategory: 'Czynniki stanu psychofizycznego kierowcy',
            explanationPl: 'Nie. Wraz ze wzrostem prędkości pole widzenia kierowcy ulega zawężeniu (widzenie tunelowe).',
            questionTextPl: 'Czy wraz ze wzrostem prędkości pole widzenia kierowcy się poszerza?',
          ),
          expectedSubstrings: <String>['zawęż', 'tunelowe'],
          expectedLawFragment: 'Art. 45',
        ),
        const _TrickyAuditCase(
          label: '22. Zdejmowanie kasku motocykliście po wypadku',
          context: AiQuestionContext(
            questionId: 22,
            questionText: 'Czy poszkodowanemu motocykliście należy zdjąć kask, jeśli jest przytomny i swobodnie oddycha?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 3,
            thematicCategory: 'Pierwsza pomoc w razie wypadku',
            explanationPl: 'Nie. Kask zdejmujemy tylko wtedy, gdy poszkodowany jest nieprzytomny i nie oddycha lub ma niedrożne drogi oddechowe.',
            questionTextPl: 'Czy poszkodowanemu motocykliście należy zdjąć kask, jeśli jest przytomny i swobodnie oddycha?',
          ),
          expectedSubstrings: <String>['kask', 'Art. 44'],
          expectedLawFragment: 'Art. 44',
        ),
        const _TrickyAuditCase(
          label: '23. Apteczka vs gaśnica i trójkąt w aucie prywatnym',
          context: AiQuestionContext(
            questionId: 23,
            questionText: 'Czy apteczka pierwszej pomocy jest obowiązkowym wyposażeniem prywatnego samochodu osobowego w Polsce?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 1,
            thematicCategory: 'Wyposażenie pojazdu i dokumenty',
            explanationPl: 'Nie. Obowiązkowe są gaśnica i trójkąt ostrzegawczy; apteczka jest zalecana.',
            questionTextPl: 'Czy apteczka pierwszej pomocy jest obowiązkowym wyposażeniem prywatnego samochodu osobowego w Polsce?',
          ),
          expectedSubstrings: <String>['gaśnic', 'trójkąt'],
          expectedLawFragment: 'Art. 66',
        ),
        const _TrickyAuditCase(
          label: '24. Punkty karne — ważność 1 rok od opłacenia grzywny (PoRD 2026)',
          context: AiQuestionContext(
            questionId: 24,
            questionText: 'Od kiedy liczy się 1-roczny okres usunięcia punktów karnych za mandat w Polsce?',
            isYesNo: false,
            answerOptions: <String>[
              'Od dnia popełnienia wykroczenia',
              'Od dnia opłacenia grzywny',
              'Od końca roku kalendarzowego',
            ],
            correctAnswer: 'Od dnia opłacenia grzywny',
            points: 2,
            thematicCategory: 'Kary, punkty karne i recydywa',
            explanationPl: 'Punkty karne kasują się po 1 roku od dnia opłacenia grzywny.',
            questionTextPl: 'Od kiedy liczy się 1-roczny okres usunięcia punktów karnych za mandat w Polsce?',
            optionsPl: <String>[
              'Od dnia popełnienia wykroczenia',
              'Od dnia opłacenia grzywny',
              'Od końca roku kalendarzowego',
            ],
          ),
          expectedSubstrings: <String>['15 pkt', '1 roku od'],
          expectedLawFragment: 'Art. 98',
        ),
        const _TrickyAuditCase(
          label: '25. Pojazd uprzywilejowany — niebieskie światła bez syreny',
          context: AiQuestionContext(
            questionId: 25,
            questionText: 'Czy radiowóz jadący wyłącznie z włączonymi niebieskimi światłami błyskowymi (bez sygnału dźwiękowego) jest pojazdem uprzywilejowanym?',
            isYesNo: true,
            answerOptions: <String>['Tak', 'Nie'],
            correctAnswer: 'Nie',
            points: 3,
            thematicCategory: 'Pojazdy uprzywilejowane i kolumny',
            explanationPl: 'Nie. Pojazd uprzywilejowany musi wysyłać jednocześnie sygnały świetlne niebieskie i dźwiękowe.',
            questionTextPl: 'Czy radiowóz jadący wyłącznie z włączonymi niebieskimi światłami błyskowymi (bez sygnału dźwiękowego) jest pojazdem uprzywilejowanym?',
          ),
          expectedSubstrings: <String>['jednocześnie', 'Art. 53'],
          expectedLawFragment: 'Art. 53',
        ),
      ];

      expect(cases.length, 25);

      for (final auditCase in cases) {
        final reply = await service.ask(
          context: auditCase.context,
          userMessage: AiQuickPrompt.simpleExplanation.keyPl,
          quickPrompt: AiQuickPrompt.simpleExplanation,
        );

        // Weryfikacja 4-Krokowej Struktury Eksperckiej:
        expect(reply.text, contains('1. 🎯'), reason: auditCase.label);
        expect(reply.text, contains('2. 🛑'), reason: auditCase.label);
        expect(reply.text, contains('3. ⚖️'), reason: auditCase.label);
        expect(reply.text, contains('4. 🚗'), reason: auditCase.label);

        expect(
          reply.text,
          contains('Poprawna odpowiedź: ${auditCase.context.correctAnswerDisplay}'),
          reason: auditCase.label,
        );
        expect(
          reply.citedLaw,
          contains(auditCase.expectedLawFragment),
          reason: '${auditCase.label} -> citedLaw: ${reply.citedLaw}',
        );

        for (final code in auditCase.expectedSignCodes) {
          expect(
            reply.detectedSignCodes.map((c) => c.toUpperCase()),
            contains(code.toUpperCase()),
            reason: '${auditCase.label} -> missing sign $code',
          );
          expect(
            reply.text.toUpperCase(),
            contains(code.toUpperCase()),
            reason: '${auditCase.label} -> sign $code missing in text',
          );
        }

        for (final fragment in auditCase.expectedSubstrings) {
          expect(
            reply.text.toLowerCase(),
            contains(fragment.toLowerCase()),
            reason: '${auditCase.label} -> missing "$fragment"',
          );
        }
      }
    });
  });

  group('CloudProxyAiInstructorService — proxy & offline fallback', () {
    tearDown(FirebaseBootstrap.resetForTesting);

    const AiQuestionContext sampleCtx = AiQuestionContext(
      questionId: 10,
      questionText: 'Czy znak A-7 nakazuje ustąpić pierwszeństwa?',
      isYesNo: true,
      answerOptions: <String>['Tak', 'Nie'],
      correctAnswer: 'Tak',
      points: 3,
      thematicCategory: 'Pierwszeństwo przejazdu',
      explanationPl: 'Znak A-7 nakazuje ustąpienie pierwszeństwa.',
      questionTextPl: 'Czy znak A-7 nakazuje ustąpić pierwszeństwa?',
    );

    test('automatycznie przełącza na fallback offline gdy Firebase niedostępny lub sieć zawiedzie', () async {
      FirebaseBootstrap.setAvailabilityOverrideForTesting(false);
      final CloudProxyAiInstructorService offlineProxy =
          CloudProxyAiInstructorService(fallbackService: service);

      final AiInstructorReply offlineReply = await offlineProxy.ask(
        context: sampleCtx,
        userMessage: AiQuickPrompt.simpleExplanation.keyPl,
        quickPrompt: AiQuickPrompt.simpleExplanation,
      );
      expect(offlineReply.source, AiResponseSource.offlineRuleEngine);
      expect(offlineReply.text, contains('Poprawna odpowiedź: Tak'));

      // Błąd sieci / limitu zapytań również uruchamia fallback bez crasha.
      final CloudProxyAiInstructorService failingProxy =
          CloudProxyAiInstructorService(
        fallbackService: service,
        callOverride: (String fn, Map<String, dynamic> params) async {
          expect(fn, 'askAiInstructor');
          throw Exception('resource-exhausted');
        },
      );
      final AiInstructorReply fallbackReply = await failingProxy.ask(
        context: sampleCtx,
        userMessage: 'Dlaczego?',
      );
      expect(fallbackReply.source, AiResponseSource.offlineRuleEngine);
      expect(fallbackReply.detectedSignCodes, contains('A-7'));
    });

    test('zwraca odpowiedź geminiOnline z poprawnym cytowaniem znaków i prawa', () async {
      final CloudProxyAiInstructorService workingProxy =
          CloudProxyAiInstructorService(
        fallbackService: service,
        callOverride: (String fn, Map<String, dynamic> params) async {
          expect(fn, 'askAiInstructor');
          return <String, dynamic>{
            'text': 'Zgodnie z **Art. 25 PRD** i znakiem **A-7** ustępujesz pierwszeństwa.',
          };
        },
      );

      final AiInstructorReply onlineReply = await workingProxy.ask(
        context: sampleCtx,
        userMessage: 'Jaki artykuł o tym mówi?',
        quickPrompt: AiQuickPrompt.trafficCodeArticle,
      );
      expect(onlineReply.source, AiResponseSource.geminiOnline);
      expect(onlineReply.detectedSignCodes, contains('A-7'));
      expect(onlineReply.citedLaw, contains('Art. 25'));
    });
  });
}
