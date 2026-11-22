import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Pojedynczy znak w grupie porównawczej „Bliźniacze Znaki WORD”.
@immutable
class TwinSignEntry {
  /// Oficjalny kod znaku (np. `B-35`, `C-13/16`).
  final String code;

  /// Kod przekazywany do `RoadSignBadge` / `PolishOfficialSignCanvas`
  /// (np. `C-13/16` dla poziomej kreski, `C-13/16-V` dla pionowej).
  final String canvasCode;

  /// Krótka nazwa znaku po polsku zgodna z Rozporządzeniem.
  final String titlePl;

  /// Kategoria znaku (`A`, `B`, `C`, `D`, `G`, `P`, `S`).
  final String category;

  /// Co wolno przy tym znaku.
  final String allowedPl;

  /// Czego kategorycznie nie wolno przy tym znaku.
  final String forbiddenPl;

  /// Kluczowa różnica egzaminacyjna względem bliźniaczego znaku.
  final String keyDifferencePl;

  const TwinSignEntry({
    required this.code,
    String? canvasCode,
    required this.titlePl,
    required this.category,
    required this.allowedPl,
    required this.forbiddenPl,
    required this.keyDifferencePl,
  }) : canvasCode = canvasCode ?? code;
}

/// Scenariusz pojedynkowy (Duel Quiz na 8 sekund) przypisany do grupy bliźniaczych znaków.
@immutable
class TwinSignDuelScenario {
  final String id;
  final String groupId;
  final String situationPl;
  final String correctCode;
  final String explanationPl;
  final List<String> candidateCodes;

  const TwinSignDuelScenario({
    required this.id,
    required this.groupId,
    required this.situationPl,
    required this.correctCode,
    required this.explanationPl,
    required this.candidateCodes,
  });
}

/// Grupa (para, trójka lub czwórka) znaków najczęściej mylonych na egzaminie WORD.
@immutable
class TwinSignGroup {
  final String id;
  final int indexNumber;
  final String titlePl;
  final String wordTrapSummaryPl;
  final List<TwinSignEntry> entries;
  final List<TwinSignDuelScenario> scenarios;

  const TwinSignGroup({
    required this.id,
    required this.indexNumber,
    required this.titlePl,
    required this.wordTrapSummaryPl,
    required this.entries,
    required this.scenarios,
  });

  /// Wyszukuje wpis po kodzie lub `canvasCode`.
  TwinSignEntry? findEntry(String code) {
    for (final entry in entries) {
      if (entry.code == code || entry.canvasCode == code) {
        return entry;
      }
    }
    return null;
  }
}

/// Kuratorowany katalog 25 par/trójek bliźniaczych znaków WORD (stan prawny 2026).
const List<TwinSignGroup> wordTwinSignsCatalog = <TwinSignGroup>[
  // 1. B-35 vs B-36
  TwinSignGroup(
    id: 'b35_vs_b36',
    indexNumber: 1,
    titlePl: 'B-35 vs B-36: Postój czy zatrzymanie?',
    wordTrapSummaryPl:
        'Na WORD kursanci mylą „zatrzymanie” (nawet 1 sekunda!) z „postojem” (powyżej 1 minuty). Oba zakazy dotyczą strony drogi, po której stoją (również chodnika, jeśli brak tabliczki).',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-35',
        titlePl: 'Zakaz postoju',
        category: 'B',
        allowedPl:
            'Wolno zatrzymać pojazd na czas do 1 minuty (np. wysadzić pasażera lub rozładować bagaż), a także dłużej z przyczyn technicznych lub warunków ruchu.',
        forbiddenPl:
            'Kategorycznie nie wolno pozostawić pojazdu unieruchomionego dłużej niż 1 minutę (poza warunkami ruchu).',
        keyDifferencePl: 'Jedna ukośna kreska = zakaz tylko postoju (> 1 min).',
      ),
      TwinSignEntry(
        code: 'B-36',
        titlePl: 'Zakaz zatrzymywania się',
        category: 'B',
        allowedPl:
            'Wolno stanąć wyłącznie wtedy, gdy wynika to z warunków lub przepisów ruchu drogowego (np. korek, czerwone światło, pieszy na przejściu).',
        forbiddenPl:
            'Kategorycznie nie wolno zatrzymać się nawet na 1 sekundę w celu wysadzenia pasażera, odebrania telefonu czy załadunku.',
        keyDifferencePl: 'Krzyż (X) = zakaz zatrzymania nawet na 1 sekundę.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_b35_1',
        groupId: 'b35_vs_b36',
        situationPl:
            'Kierujący zatrzymuje auto na 40 sekund, aby wysadzić pasażera z walizką. Który znak na to POZWALA?',
        correctCode: 'B-35',
        explanationPl:
            'B-35 (Zakaz postoju) dopuszcza unieruchomienie pojazdu do 1 minuty. B-36 zakazuje nawet 1-sekundowego zatrzymania.',
        candidateCodes: <String>['B-35', 'B-36'],
      ),
      TwinSignDuelScenario(
        id: 'duel_b36_2',
        groupId: 'b35_vs_b36',
        situationPl:
            'Kierujący nie może zatrzymać auta nawet na chwilę przed bramą szkoły, aby dziecko wysiadło. Który znak tam stoi?',
        correctCode: 'B-36',
        explanationPl:
            'B-36 (Zakaz zatrzymywania się) zabrania każdego dobrowolnego unieruchomienia pojazdu, nawet poniżej 1 minuty.',
        candidateCodes: <String>['B-35', 'B-36'],
      ),
    ],
  ),

  // 2. A-6a vs A-6b vs A-6c vs A-5
  TwinSignGroup(
    id: 'a6_vs_a5',
    indexNumber: 2,
    titlePl: 'A-6a / A-6b / A-6c vs A-5: Pierwszeństwo czy równorzędne?',
    wordTrapSummaryPl:
        'Gruba pionowa kreska z cieńszą poprzeczną (A-6a/b/c) daje Ci pierwszeństwo! Znak A-5 (krzyżyk X) oznacza skrzyżowanie równorzędne — obowiązuje reguła prawej ręki.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'A-6a',
        titlePl: 'Skrzyżowanie z drogą podporządkowaną występującą po obu stronach',
        category: 'A',
        allowedPl:
            'Masz pierwszeństwo przed pojazdami nadjeżdżającymi zarówno z lewej, jak i z prawej drogi podporządkowanej.',
        forbiddenPl:
            'Nie wolno wyprzedzać na tym skrzyżowaniu (poza wyjątkiem o ruchu kierowanym) ani zakładać, że droga za nim nadal ma pierwszeństwo bez D-1.',
        keyDifferencePl: 'Gruba linia pionowa + poprzeczna po obu stronach.',
      ),
      TwinSignEntry(
        code: 'A-6b',
        titlePl: 'Skrzyżowanie z drogą podporządkowaną występującą po prawej stronie',
        category: 'A',
        allowedPl:
            'Masz pierwszeństwo przed pojazdem z prawej strony; znak ostrzega wyłącznie przed wlotem z prawej.',
        forbiddenPl:
            'Nie myl z A-5! Tu masz pierwszeństwo z prawej strony, mimo że wlot jest po prawej.',
        keyDifferencePl: 'Cieńsza kreska tylko po prawej stronie.',
      ),
      TwinSignEntry(
        code: 'A-6c',
        titlePl: 'Skrzyżowanie z drogą podporządkowaną występującą po lewej stronie',
        category: 'A',
        allowedPl:
            'Masz pierwszeństwo przed pojazdem nadjeżdżającym z lewej drogi podporządkowanej.',
        forbiddenPl:
            'Nie traktuj tego skrzyżowania jak równorzędnego i nie ustępuj bez powodu z lewej.',
        keyDifferencePl: 'Cieńsza kreska tylko po lewej stronie.',
      ),
      TwinSignEntry(
        code: 'A-5',
        titlePl: 'Skrzyżowanie dróg',
        category: 'A',
        allowedPl:
            'Jedziesz pierwszy przed pojazdem z lewej strony, jeśli sam nie skręcasz w lewo przed jadącym z przeciwka.',
        forbiddenPl:
            'Kategorycznie nie wolno wymusić pierwszeństwa na pojeździe nadjeżdżającym z prawej strony (reguła prawej ręki)!',
        keyDifferencePl: 'Znak X = skrzyżowanie równorzędne (ustąp z prawej!).',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_a5_1',
        groupId: 'a6_vs_a5',
        situationPl:
            'Zbliżasz się do skrzyżowania, na którym MUSISZ ustąpić pierwszeństwa pojazdowi nadjeżdżającemu z prawej strony. Który znak to oznacza?',
        correctCode: 'A-5',
        explanationPl:
            'A-5 oznacza skrzyżowanie równorzędne (reguła prawej ręki). Znaki A-6a/b/c dają pierwszeństwo kierującemu.',
        candidateCodes: <String>['A-6a', 'A-6b', 'A-5'],
      ),
      TwinSignDuelScenario(
        id: 'duel_a6b_2',
        groupId: 'a6_vs_a5',
        situationPl:
            'Jedziesz drogą główną i masz pierwszeństwo przed drogą podporządkowaną dochodzącą wyłącznie z prawej strony. Wskaż znak:',
        correctCode: 'A-6b',
        explanationPl:
            'A-6b ostrzega o skrzyżowaniu z drogą podporządkowaną wyłącznie po prawej stronie.',
        candidateCodes: <String>['A-6a', 'A-6b', 'A-6c'],
      ),
    ],
  ),

  // 3. D-40 vs D-42 vs D-52
  TwinSignGroup(
    id: 'd40_d42_d52',
    indexNumber: 3,
    titlePl: 'D-40 vs D-42 vs D-52: Strefy i limity prędkości',
    wordTrapSummaryPl:
        'W D-40 (Strefa zamieszkania) jedziesz max 20 km/h, pieszy ma pierwszeństwo wszędzie, a progi nie muszą mieć znaków! W D-42 (Obszar zabudowany) limit to 50 km/h. D-52 to Strefa ruchu na drogach wewnętrznych.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'D-40',
        titlePl: 'Strefa zamieszkania',
        category: 'D',
        allowedPl:
            'Jazda max 20 km/h, parkowanie wyłącznie w miejscach wyznaczonych; dzieci do lat 7 mogą poruszać się bez opieki.',
        forbiddenPl:
            'Nie wolno parkować poza wyznaczonymi miejscami, wyprzedzać pieszych na całej szerokości jezdni ani wyjeżdżać ze strefy bez ustąpienia wszystkim (włączanie się do ruchu).',
        keyDifferencePl: '20 km/h + pieszy ma bezwzględne pierwszeństwo wszędzie.',
      ),
      TwinSignEntry(
        code: 'D-42',
        titlePl: 'Obszar zabudowany',
        category: 'D',
        allowedPl:
            'Prędkość dopuszczalna 50 km/h przez całą dobę (od 2021 r. brak limitu 60 km/h w nocy!).',
        forbiddenPl:
            'Nie wolno przekraczać 50 km/h ani używać sygnałów dźwiękowych bez bezpośredniego niebezpieczeństwa.',
        keyDifferencePl: 'Biała tablica z sylwetką zabudowy = 50 km/h.',
      ),
      TwinSignEntry(
        code: 'D-52',
        titlePl: 'Strefa ruchu',
        category: 'D',
        allowedPl:
            'Obowiązują wszystkie ogólne przepisy PoRD (znaki, pasy, światła, mandaty) na drogach wewnętrznych (np. parking marketu).',
        forbiddenPl:
            'Wyjeżdżając ze strefy ruchu na drogę publiczną, nie masz pierwszeństwa — włączasz się do ruchu!',
        keyDifferencePl: 'Napis „STREFA RUCHU” — pełne przepisy PoRD na terenie prywatnym.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_d40_1',
        groupId: 'd40_d42_d52',
        situationPl:
            'Pieszy idzie środkiem jezdni, progi zwalniające nie są oznakowane, a Ty możesz jechać maksymalnie 20 km/h. Który znak minąłeś?',
        correctCode: 'D-40',
        explanationPl:
            'To kluczowe zasady Strefy zamieszkania (D-40): max 20 km/h, pierwszeństwo pieszych na całej szerokości i brak obowiązku oznakowania progów.',
        candidateCodes: <String>['D-40', 'D-42', 'D-52'],
      ),
      TwinSignDuelScenario(
        id: 'duel_d42_2',
        groupId: 'd40_d42_d52',
        situationPl:
            'Wjeżdżasz do miejscowości o godz. 23:30. Od tego znaku obowiązuje limit 50 km/h przez całą dobę. Wskaż ten znak:',
        correctCode: 'D-42',
        explanationPl:
            'D-42 (Obszar zabudowany) wprowadza limit 50 km/h przez 24 godziny na dobę.',
        candidateCodes: <String>['D-40', 'D-42', 'D-52'],
      ),
    ],
  ),

  // 4. C-13/16 pozioma vs C-13/16 pionowa
  TwinSignGroup(
    id: 'c13_16_h_vs_v',
    indexNumber: 4,
    titlePl: 'C-13/16 kreska pozioma vs pionowa: Wspólna czy rozdzielona?',
    wordTrapSummaryPl:
        'Pozioma kreska oznacza WSPÓLNĄ drogę dla pieszych i rowerów (rowerzysta musi ustępować pieszym!). Pionowa kreska oznacza ODDZIELNE pasy obok siebie — każdy porusza się wyłącznie po swojej stronie.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'C-13/16 (pozioma)',
        canvasCode: 'C-13/16',
        titlePl: 'Droga dla pieszych i rowerów (wspólna — kreska pozioma)',
        category: 'C',
        allowedPl:
            'Piesi i rowerzyści korzystają ze wspólnej nawierzchni na całej jej szerokości.',
        forbiddenPl:
            'Rowerzysta NIE może wymuszać pierwszeństwa ani dzwonkiem zmuszać pieszych do zejścia — ma obowiązek ustąpić miejsca pieszym.',
        keyDifferencePl: 'Kreska POZIOMA = wspólna przestrzeń, pieszy ma pierwszeństwo.',
      ),
      TwinSignEntry(
        code: 'C-13/16 (pionowa)',
        canvasCode: 'C-13/16-V',
        titlePl: 'Droga dla pieszych i droga dla rowerów (oddzielne pasy — kreska pionowa)',
        category: 'C',
        allowedPl:
            'Ruch pieszych odbywa się po stronie wskazanej symbolem pieszego, a rowerzystów po stronie roweru.',
        forbiddenPl:
            'Kategorycznie nie wolno pieszemu wchodzić na stronę roweru ani rowerzyście jechać stroną dla pieszych!',
        keyDifferencePl: 'Kreska PIONOWA = osobne pasy po lewej i prawej stronie.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_c1316_h',
        groupId: 'c13_16_h_vs_v',
        situationPl:
            'Rowerzysta i pieszy korzystają ze WSPÓLNEJ drogi, na której rowerzysta musi ustąpić pieszemu. Który znak to nakazuje?',
        correctCode: 'C-13/16',
        explanationPl:
            'Znak C-13/16 z poziomą linią rozdzielającą oznacza wspólną drogę dla pieszych i rowerów.',
        candidateCodes: <String>['C-13/16', 'C-13/16-V'],
      ),
      TwinSignDuelScenario(
        id: 'duel_c1316_v',
        groupId: 'c13_16_h_vs_v',
        situationPl:
            'Piesi mają wyznaczony pas wyłącznie po lewej stronie, a rowerzyści wyłącznie po prawej. Który znak stoi przed taką drogą?',
        correctCode: 'C-13/16-V',
        explanationPl:
            'Pionowa linia na znaku C-13/16 oznacza rozdzielone drogi — każda grupa ma własny pas.',
        candidateCodes: <String>['C-13/16', 'C-13/16-V'],
      ),
    ],
  ),

  // 5. B-21 vs B-23
  TwinSignGroup(
    id: 'b21_vs_b23',
    indexNumber: 5,
    titlePl: 'B-21 vs B-23: Skręt w lewo a zawracanie!',
    wordTrapSummaryPl:
        'Klasyczna pułapka WORD! B-21 (Zakaz skręcania w lewo) ZAKAZUJE również zawracania! Natomiast B-23 (Zakaz zawracania) POZWALA skręcić w lewo.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-21',
        titlePl: 'Zakaz skręcania w lewo',
        category: 'B',
        allowedPl: 'Wolno jechać prosto lub skręcić w prawo (jeśli inne znaki nie zabraniają).',
        forbiddenPl:
            'Kategorycznie nie wolno skręcić w lewo ANI ZAWRÓCIĆ na najbliższym skrzyżowaniu!',
        keyDifferencePl: 'Zakaz skrętu w lewo = zakaz skrętu w lewo ORAZ zawracania.',
      ),
      TwinSignEntry(
        code: 'B-23',
        titlePl: 'Zakaz zawracania',
        category: 'B',
        allowedPl:
            'Wolno skręcić w lewo na skrzyżowaniu oraz jechać prosto lub w prawo.',
        forbiddenPl:
            'Kategorycznie nie wolno zawrócić aż do najbliższego skrzyżowania włącznie.',
        keyDifferencePl: 'Zakaz zawracania = nadal WOLNO skręcić w lewo!',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_b21_1',
        groupId: 'b21_vs_b23',
        situationPl:
            'Na skrzyżowaniu chcesz SKRĘCIĆ W LEWO (nie zawracać). Który z tych dwóch znaków Ci na to POZWALA?',
        correctCode: 'B-23',
        explanationPl:
            'B-23 zabrania tylko zawracania, więc skręt w lewo jest dozwolony. B-21 zakazuje obu manewrów.',
        candidateCodes: <String>['B-21', 'B-23'],
      ),
      TwinSignDuelScenario(
        id: 'duel_b23_2',
        groupId: 'b21_vs_b23',
        situationPl:
            'Znak zakazuje zarówno skrętu w lewo, jak i zawracania na najbliższym skrzyżowaniu. Który to znak?',
        correctCode: 'B-21',
        explanationPl:
            'Zgodnie z Rozporządzeniem B-21 zabrania skręcania w lewo oraz zawracania na najbliższym skrzyżowaniu.',
        candidateCodes: <String>['B-21', 'B-23'],
      ),
    ],
  ),

  // 6. D-6 vs D-6b vs A-16
  TwinSignGroup(
    id: 'd6_d6b_a16',
    indexNumber: 6,
    titlePl: 'D-6 vs D-6b vs A-16: Miejsce przejścia czy ostrzeżenie?',
    wordTrapSummaryPl:
        'Niebieski kwadrat (D-6 / D-6b) oznacza DOKŁADNE miejsce przejścia/przejazdu — tam ustępujesz pieszemu! Żółty trójkąt A-16 tylko ostrzega wcześniej (np. 150–300 m przed).',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'D-6',
        titlePl: 'Przejście dla pieszych',
        category: 'D',
        allowedPl:
            'Przejazd możliwy po upewnieniu się, że żaden pieszy nie wchodzi ani nie znajduje się na przejściu.',
        forbiddenPl:
            'Nie wolno wyprzedzać na przejściu i bezpośrednio przed nim ani omijać pojazdu, który zatrzymał się przed zebrą.',
        keyDifferencePl: 'Niebieski kwadrat = dokładne miejsce przejścia (tylko piesi).',
      ),
      TwinSignEntry(
        code: 'D-6b',
        titlePl: 'Przejście dla pieszych i przejazd dla rowerzystów',
        category: 'D',
        allowedPl:
            'Przejazd po ustąpieniu pierwszeństwa pieszym na przejściu oraz rowerzystom na przejeździe.',
        forbiddenPl:
            'Nie wolno wyprzedzać na przejściu/przejeździe ani wjeżdżać przed rozpędzonego rowerzystę na przejeździe.',
        keyDifferencePl: 'Dwa piktogramy (pieszy + rower) w niebieskim kwadracie.',
      ),
      TwinSignEntry(
        code: 'A-16',
        titlePl: 'Przejście dla pieszych (znak ostrzegawczy)',
        category: 'A',
        allowedPl: 'Informuje o zbliżaniu się do przejścia — zmniejsz prędkość i zachowaj szczególną ostrożność.',
        forbiddenPl: 'Nie wyprzedzaj innych pojazdów na odcinku do samego przejścia, jeśli ogranicza to widoczność.',
        keyDifferencePl: 'Żółty trójkąt = tylko ostrzeżenie przed przejściem.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_d6b_1',
        groupId: 'd6_d6b_a16',
        situationPl:
            'Wyznacza dokładne miejsce, w którym przez jezdnię przechodzą piesi ORAZ przejeżdżają rowerzyści po wyznaczonym przejeździe. Wskaż znak:',
        correctCode: 'D-6b',
        explanationPl:
            'D-6b oznacza jednocześnie przejście dla pieszych i przejazd dla rowerzystów.',
        candidateCodes: <String>['D-6', 'D-6b', 'A-16'],
      ),
      TwinSignDuelScenario(
        id: 'duel_a16_2',
        groupId: 'd6_d6b_a16',
        situationPl:
            'Stoi przed przejściem (np. poza obszarem zabudowanym) i dopiero OSTRZEGA, że dalej znajduje się zebra. Który to znak?',
        correctCode: 'A-16',
        explanationPl:
            'A-16 to trójkątny znak ostrzegawczy, który uprzedza o zbliżaniu się do przejścia dla pieszych.',
        candidateCodes: <String>['D-6', 'D-6b', 'A-16'],
      ),
    ],
  ),

  // 7. P-12 vs P-13 vs P-14
  TwinSignGroup(
    id: 'p12_p13_p14',
    indexNumber: 7,
    titlePl: 'P-12 vs P-13 vs P-14: Linie zatrzymania na jezdni',
    wordTrapSummaryPl:
        'P-12 (ciągła) = STOP, zatrzymanie BEZWZGLĘDNE zawsze! P-13 (trójkąty) = zatrzymanie warunkowe przed A-7. P-14 (prostokąty) = zatrzymanie warunkowe przed sygnalizatorem lub przejazdem.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'P-12',
        titlePl: 'Linia bezwzględnego zatrzymania – stop',
        category: 'P',
        allowedPl: 'Ruszysz dalej dopiero po całkowitym zatrzymaniu kół przed linią P-12 i upewnieniu się, że droga jest wolna.',
        forbiddenPl: 'Kategorycznie nie wolno przejechać przez P-12 „na toczących się kołach” bez pełnego zatrzymania (oblany egzamin!).',
        keyDifferencePl: 'Gruba linia ciągła w poprzek pasa = bezwzględne STOP.',
      ),
      TwinSignEntry(
        code: 'P-13',
        titlePl: 'Linia warunkowego zatrzymania złożona z trójkątów',
        category: 'P',
        allowedPl: 'Możesz przejechać bez zatrzymania, jeśli na drodze z pierwszeństwem nie ma pojazdów, którym musisz ustąpić.',
        forbiddenPl: 'Gdy ustępujesz pierwszeństwa, nie zatrzymuj się za linią trójkątów (na przejściu lub kolizyjnie).',
        keyDifferencePl: 'Trójkąty (jak A-7) = warunkowe przed drogą z pierwszeństwem.',
      ),
      TwinSignEntry(
        code: 'P-14',
        titlePl: 'Linia warunkowego zatrzymania złożona z prostokątów',
        category: 'P',
        allowedPl: 'Przy zielonym świetle przejeżdżasz płynnie bez zatrzymywania się.',
        forbiddenPl: 'Przy świetle czerwonym lub żółtym nie wolno przekroczyć linii prostokątów przed sygnalizatorem.',
        keyDifferencePl: 'Prostokąty = zatrzymanie przed sygnalizatorem lub przejazdem.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_p12_1',
        groupId: 'p12_p13_p14',
        situationPl:
            'Droga poprzeczna jest zupełnie pusta, ale na jezdni widnieje ta linia (w parze ze znakiem B-20). Musisz zatrzymać się całkowicie. Która to linia?',
        correctCode: 'P-12',
        explanationPl:
            'P-12 to linia bezwzględnego zatrzymania – stop. Nawet przy pustej drodze koła muszą stanąć w miejscu.',
        candidateCodes: <String>['P-12', 'P-13', 'P-14'],
      ),
      TwinSignDuelScenario(
        id: 'duel_p13_2',
        groupId: 'p12_p13_p14',
        situationPl:
            'Wskazuje miejsce ewentualnego zatrzymania przed skrzyżowaniem z drogą z pierwszeństwem (towarzyszy znakowi A-7). Który to znak poziomy?',
        correctCode: 'P-13',
        explanationPl:
            'P-13 (linia z trójkątów) wyznacza miejsce warunkowego zatrzymania przy znaku A-7.',
        candidateCodes: <String>['P-12', 'P-13', 'P-14'],
      ),
    ],
  ),

  // 8. G-1a vs G-1b vs G-1c
  TwinSignGroup(
    id: 'g1_a_b_c',
    indexNumber: 8,
    titlePl: 'G-1a vs G-1b vs G-1c: Słupki wskaźnikowe (300 / 200 / 100 m)',
    wordTrapSummaryPl:
        'Odliczanie jak 3-2-1 przed przejazdem kolejowym po PRAWEJ stronie drogi: 3 pasy = 300 m (około 2/3 odległości), 2 pasy = 200 m (1/3 odległości), 1 pas = 100 m (bezpośrednio przed przejazdem).',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'G-1a',
        titlePl: 'Słupek wskaźnikowy z trzema kreskami',
        category: 'G',
        allowedPl: 'Informuje o około 2/3 odległości od znaku ostrzegawczego A-9/A-10 do przejazdu (ok. 300 m).',
        forbiddenPl: 'Nie myl liczby kresek z liczbą torów! Kreski oznaczają odległość, nie tory.',
        keyDifferencePl: '3 czerwone pasy = ok. 300 m (pierwszy słupek).',
      ),
      TwinSignEntry(
        code: 'G-1b',
        titlePl: 'Słupek wskaźnikowy z dwiema kreskami',
        category: 'G',
        allowedPl: 'Informuje o 2/3 drogi pozostałej po A-9/A-10 — ok. 200 m do przejazdu.',
        forbiddenPl: 'Już na wysokości G-1b nie rozpoczynaj wyprzedzania przed przejazdem kolejowym!',
        keyDifferencePl: '2 czerwone pasy = ok. 200 m (środkowy słupek).',
      ),
      TwinSignEntry(
        code: 'G-1c',
        titlePl: 'Słupek wskaźnikowy z jedną kreską',
        category: 'G',
        allowedPl: 'Oznacza bezpośrednią bliskość przejazdu kolejowego (ok. 100 m lub 1/3 odległości).',
        forbiddenPl: 'Kategorycznie nie wyprzedzaj ani nie przyspieszaj przed rogatkami.',
        keyDifferencePl: '1 czerwony pas = ok. 100 m (ostatni słupek).',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_g1b_1',
        groupId: 'g1_a_b_c',
        situationPl:
            'Po prawej stronie jezdni mijasz słupek wskazujący ok. 200 m do przejazdu kolejowego. Ile ma czerwonych kresek?',
        correctCode: 'G-1b',
        explanationPl:
            'G-1b ma 2 ukośne czerwone pasy i ustawia się go w 2/3 odległości (ok. 200 m przed przejazdem).',
        candidateCodes: <String>['G-1a', 'G-1b', 'G-1c'],
      ),
    ],
  ),

  // 9. G-3 vs G-4
  TwinSignGroup(
    id: 'g3_vs_g4',
    indexNumber: 9,
    titlePl: 'G-3 vs G-4: Krzyż św. Andrzeja jednotorowy vs wielotorowy',
    wordTrapSummaryPl:
        'Krzyż św. Andrzeja wyznacza miejsce ZATRZYMANIA przed przejazdem kolejowym bez zapór. Pojedynczy krzyż (G-3) = 1 tor. Podwójne dolne ramię (G-4) = 2 lub więcej torów (poczekaj, czy zza pociągu nie jedzie drugi!).',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'G-3',
        titlePl: 'Krzyż św. Andrzeja przed przejazdem kolejowym jednotorowym',
        category: 'G',
        allowedPl: 'Przejeżdżasz po upewnieniu się, że nie nadjeżdża pojazd szynowy po jednym torze.',
        forbiddenPl: 'Nie wjeżdżaj na przejazd, jeśli za nim nie ma miejsca na opuszczenie torowiska.',
        keyDifferencePl: 'Pojedynczy krzyż X = tylko 1 tor.',
      ),
      TwinSignEntry(
        code: 'G-4',
        titlePl: 'Krzyż św. Andrzeja przed przejazdem kolejowym wielotorowym',
        category: 'G',
        allowedPl: 'Przejeżdżasz dopiero po przejechaniu pociągu I upewnieniu się, że po sąsiednim torze nie jedzie kolejny!',
        forbiddenPl: 'Kategorycznie nie ruszaj natychmiast po minięciu pierwszego pociągu na ślepo.',
        keyDifferencePl: 'Dodatkowa dolna „jodełka” (V) = 2 lub więcej torów!',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_g4_1',
        groupId: 'g3_vs_g4',
        situationPl:
            'Przejazd bez rogatek ma dwa równoległe tory — po przejechaniu pierwszego pociągu musisz uważać na drugi z przeciwka. Który znak tam stoi?',
        correctCode: 'G-4',
        explanationPl:
            'G-4 ma dodatkowe dolne ramiona w kształcie litery V, oznaczające przejazd wielotorowy.',
        candidateCodes: <String>['G-3', 'G-4'],
      ),
    ],
  ),

  // 10. B-1 vs B-2
  TwinSignGroup(
    id: 'b1_vs_b2',
    indexNumber: 10,
    titlePl: 'B-1 vs B-2: Zakaz ruchu czy zakaz wjazdu?',
    wordTrapSummaryPl:
        'B-1 (biały środek) oznacza zakaz ruchu W OBU KIERUNKACH — nikt tędy nie jeździ. B-2 (czerwone koło z białym prostokątem) to „zakaz wjazdu” od Twojej strony — z przeciwka mogą wyjeżdżać auta (droga jednokierunkowa)!',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-1',
        titlePl: 'Zakaz ruchu w obu kierunkach',
        category: 'B',
        allowedPl: 'Mogą wejść piesi; wjazd pojazdów tylko z odpowiednią tabliczką wyłączającą (np. „Nie dotyczy mieszkańców”).',
        forbiddenPl: 'Nie wolno wjechać z żadnego końca ulicy — ruch pojazdów jest zamknięty obustronnie.',
        keyDifferencePl: 'Białe koło w czerwonej obwódce = zakaz w obie strony.',
      ),
      TwinSignEntry(
        code: 'B-2',
        titlePl: 'Zakaz wjazdu',
        category: 'B',
        allowedPl: 'Z naprzeciwka legalnie poruszają się pojazdy (zazwyczaj droga jednokierunkowa).',
        forbiddenPl: 'Kategorycznie nie wolno wjechać od strony tego znaku (grozi jazdą pod prąd i mandatem!).',
        keyDifferencePl: 'Czerwony dysk z poziomą białą belką = „pod prąd”.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_b2_1',
        groupId: 'b1_vs_b2',
        situationPl:
            'Stoisz na wlocie ulicy, z której wyjeżdżają samochody, ale Ty nie możesz w nią wjechać, bo pojechałbyś pod prąd. Który znak widzisz?',
        correctCode: 'B-2',
        explanationPl:
            'B-2 (Zakaz wjazdu) zakazuje wjazdu tylko od strony, po której jest ustawiony; ruch w przeciwnym kierunku jest dozwolony.',
        candidateCodes: <String>['B-1', 'B-2'],
      ),
    ],
  ),

  // 11. B-25 vs B-26
  TwinSignGroup(
    id: 'b25_vs_b26',
    indexNumber: 11,
    titlePl: 'B-25 vs B-26: Zakaz wyprzedzania (wszyscy vs ciężarowe)',
    wordTrapSummaryPl:
        'Przy B-25 osobowe i ciężarowe nie mogą wyprzedzać pojazdów silnikowych wielośladowych. Przy B-26 zakaz dotyczy TYLKO ciężarówek > 3,5 t — osobówką możesz wyprzedzać!',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-25',
        titlePl: 'Zakaz wyprzedzania',
        category: 'B',
        allowedPl: 'Osobówką wolno wyprzedzić jednoślad (rower, motocykl bez wózka) lub pojazd zaprzęgowy.',
        forbiddenPl: 'Kategorycznie nie wolno wyprzedzać żadnego pojazdu silnikowego wielośladowego (np. samochodu osobowego, traktora).',
        keyDifferencePl: 'Dwa czarne/czerwone auta osobowe = zakaz dla WSZYSTKICH.',
      ),
      TwinSignEntry(
        code: 'B-26',
        titlePl: 'Zakaz wyprzedzania przez samochody ciężarowe',
        category: 'B',
        allowedPl: 'Samochodem osobowym (kat. B do 3,5 t) WOLNO wyprzedzać wszystkie pojazdy!',
        forbiddenPl: 'Zakaz obowiązuje wyłącznie kierowców ciężarówek o DMC powyżej 3,5 tony.',
        keyDifferencePl: 'Czerwona ciężarówka po lewej = zakaz tylko dla ciężarowych >3,5 t.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_b26_1',
        groupId: 'b25_vs_b26',
        situationPl:
            'Jedziesz samochodem osobowym (kat. B) za wolnym ciągnikiem siodłowym. Który znak POZWALA Ci bezpiecznie go wyprzedzić?',
        correctCode: 'B-26',
        explanationPl:
            'B-26 zabrania wyprzedzania wyłącznie samochodom ciężarowym o DMC > 3,5 t. Kierujący autem osobowym może wyprzedzać.',
        candidateCodes: <String>['B-25', 'B-26'],
      ),
    ],
  ),

  // 12. B-20 vs A-7
  TwinSignGroup(
    id: 'b20_vs_a7',
    indexNumber: 12,
    titlePl: 'B-20 vs A-7: Bezwzględne STOP czy warunkowe ustąpienie?',
    wordTrapSummaryPl:
        'Oba znaki odbierają pierwszeństwo, ale przy B-20 koła muszą stanąć w 100% na zero, nawet gdy widoczność wynosi 2 km! Przy A-7 zwalniasz i jeśli nic nie jedzie — przejeżdżasz płynnie.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-20',
        titlePl: 'STOP',
        category: 'B',
        allowedPl: 'Dalsza jazda dopiero po pełnym zatrzymaniu przed P-12 lub krawędzią jezdni i upewnieniu się, że droga jest wolna.',
        forbiddenPl: 'Nie wolno „dotoczyć się” na półsprzęgle bez zatrzymania kół (natychmiastowy wynik negatywny na WORD!).',
        keyDifferencePl: 'Ośmiokąt STOP = zatrzymanie BEZWZGLĘDNE zawsze.',
      ),
      TwinSignEntry(
        code: 'A-7',
        titlePl: 'Ustąp pierwszeństwa',
        category: 'A',
        allowedPl: 'Jeśli masz pełną widoczność i droga z pierwszeństwem jest pusta, możesz przejechać płynnie bez zatrzymywania.',
        forbiddenPl: 'Nie wolno zmusić kierującego na drodze z pierwszeństwem do zmiany prędkości lub toru jazdy.',
        keyDifferencePl: 'Odwrócony trójkąt = zatrzymanie tylko w razie potrzeby.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_a7_1',
        groupId: 'b20_vs_a7',
        situationPl:
            'Widoczność jest idealna, a na drodze poprzecznej nie ma żadnego auta. Który znak pozwala Ci przejechać płynnie bez zatrzymania kół?',
        correctCode: 'A-7',
        explanationPl:
            'A-7 wymaga ustąpienia pierwszeństwa (zatrzymania tylko wtedy, gdy ktoś jedzie). Przy B-20 zatrzymanie jest zawsze obowiązkowe.',
        candidateCodes: <String>['B-20', 'A-7'],
      ),
    ],
  ),

  // 13. D-1 vs D-2
  TwinSignGroup(
    id: 'd1_vs_d2',
    indexNumber: 13,
    titlePl: 'D-1 vs D-2: Początek i koniec drogi z pierwszeństwem',
    wordTrapSummaryPl:
        'Żółty romb D-1 daje pierwszeństwo na skrzyżowaniach aż do odwołania znakiem D-2 (przekreślony romb). Po minięciu D-2 musisz szukać innych znaków (np. A-7) lub stosować regułę prawej ręki!',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'D-1',
        titlePl: 'Droga z pierwszeństwem',
        category: 'D',
        allowedPl: 'Masz pierwszeństwo na wszystkich kolejnych skrzyżowaniach aż do znaku D-2, A-7 lub B-20.',
        forbiddenPl: 'W obszarze zabudowanym D-1 stoi przed każdym skrzyżowaniem — nie myl z sytuacją, gdy znak został zasłonięty.',
        keyDifferencePl: 'Czysty żółty romb = masz pierwszeństwo.',
      ),
      TwinSignEntry(
        code: 'D-2',
        titlePl: 'Koniec drogi z pierwszeństwem',
        category: 'D',
        allowedPl: 'Ostrzega, że przywilej pierwszeństwa z D-1 wygasa.',
        forbiddenPl: 'Nie zakładaj po D-2, że na następnym skrzyżowaniu nadal jedziesz pierwszy!',
        keyDifferencePl: 'Czarna przekreślająca linia = koniec pierwszeństwa.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_d2_1',
        groupId: 'd1_vs_d2',
        situationPl:
            'Od tego miejsca Twoja droga traci status drogi z pierwszeństwem i musisz uważać na kolejne skrzyżowania. Który znak to oznacza?',
        correctCode: 'D-2',
        explanationPl:
            'D-2 (przekreślony żółty romb) odwołuje znak D-1 i kończy drogę z pierwszeństwem.',
        candidateCodes: <String>['D-1', 'D-2'],
      ),
    ],
  ),

  // 14. C-2 vs D-3 (prawy skręt vs jednokierunkowa)
  TwinSignGroup(
    id: 'c2_vs_d3',
    indexNumber: 14,
    titlePl: 'C-2 vs D-3: Nakaz w prawo vs Droga jednokierunkowa',
    wordTrapSummaryPl:
        'Niebieskie koło C-2 nakazuje skręt w prawo (nie możesz jechać prosto ani w lewo). Niebieski prostokąt D-3 informuje, że jedziesz jednokierunkową — na końcu możesz skręcić także w lewo przy lewej krawędzi!',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'C-2',
        titlePl: 'Nakaz jazdy w prawo za znakiem',
        category: 'C',
        allowedPl: 'Wolno jechać wyłącznie w prawo za tym znakiem (w lewo i prosto zakazane).',
        forbiddenPl: 'Kategorycznie nie wolno jechać prosto ani skręcać w lewo.',
        keyDifferencePl: 'OKRĄGŁY kształt = nakaz skrętu w prawo.',
      ),
      TwinSignEntry(
        code: 'D-3',
        titlePl: 'Droga jednokierunkowa',
        category: 'D',
        allowedPl: 'Ruch tylko w jednym kierunku; na skrzyżowaniu skręcając w lewo, zbliżasz się do LEWEJ krawędzi jezdni!',
        forbiddenPl: 'Nie wolno cofać w poprzek ruchu (poza krótkim manewrem parkowania) ani zawracać na jednokierunkowej!',
        keyDifferencePl: 'PROSTOKĄTNY kształt = droga jednokierunkowa (brak nakazu skrętu).',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_c2_1',
        groupId: 'c2_vs_d3',
        situationPl:
            'Na tym skrzyżowaniu MUSISZ skręcić w prawo — nie wolno jechać prosto ani w lewo. Który znak to nakazuje?',
        correctCode: 'C-2',
        explanationPl:
            'C-2 to okrągły znak nakazu jazdy w prawo za znakiem.',
        candidateCodes: <String>['C-2', 'D-3'],
      ),
    ],
  ),

  // 15. C-5 vs D-3
  TwinSignGroup(
    id: 'c5_vs_d3',
    indexNumber: 15,
    titlePl: 'C-5 vs D-3: Nakaz jazdy prosto vs Droga jednokierunkowa',
    wordTrapSummaryPl:
        'Oba znaki są niebieskie i mają białą strzałkę skierowaną w górę! Okrągły C-5 ZABRANIA skrętu w lewo, w prawo i zawracania na skrzyżowaniu. Prostokątny D-3 informuje o ruchu w jedną stronę.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'C-5',
        titlePl: 'Nakaz jazdy prosto',
        category: 'C',
        allowedPl: 'Na najbliższym skrzyżowaniu wolno jechać WYŁĄCZNIE prosto.',
        forbiddenPl: 'Nie wolno skręcić w prawo, w lewo ani zawrócić na najbliższym skrzyżowaniu.',
        keyDifferencePl: 'Niebieskie KOŁO = na skrzyżowaniu tylko prosto.',
      ),
      TwinSignEntry(
        code: 'D-3',
        titlePl: 'Droga jednokierunkowa',
        category: 'D',
        allowedPl: 'Na końcu tej ulicy możesz skręcić w lewo, w prawo lub jechać prosto (chyba że inny znak zabrania).',
        forbiddenPl: 'Kategorycznie nie wolno zawracać na ulicy jednokierunkowej (jazda pod prąd!).',
        keyDifferencePl: 'Niebieski PROSTOKĄT = ulica jednokierunkowa, nie zakaz skrętu.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_c5_1',
        groupId: 'c5_vs_d3',
        situationPl:
            'Zbliżasz się do skrzyżowania, na którym nie wolno Ci skręcić ani w prawo, ani w lewo — musisz jechać prosto. Który znak tam stoi?',
        correctCode: 'C-5',
        explanationPl:
            'Okrągły znak C-5 nakazuje jazdę wyłącznie prosto na najbliższym skrzyżowaniu.',
        candidateCodes: <String>['C-5', 'D-3'],
      ),
    ],
  ),

  // 16. B-3 vs B-4
  TwinSignGroup(
    id: 'b3_vs_b4',
    indexNumber: 16,
    titlePl: 'B-3 vs B-4: Samochód w kółku vs Motocykl w kółku',
    wordTrapSummaryPl:
        'B-3 (symbol samochodu) zakazuje wjazdu WSZYSTKICH pojazdów silnikowych (w tym ciągników, ciężarówek, quadów), Z WYJĄTKIEM motocykli jednośladowych! B-4 zakazuje wyłącznie motocykli.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-3',
        titlePl: 'Zakaz wjazdu pojazdów silnikowych, z wyjątkiem motocykli jednośladowych',
        category: 'B',
        allowedPl: 'Wolno wjechać motocyklem jednośladowym, motorowerem oraz rowerem.',
        forbiddenPl: 'Zakazany wjazd autem osobowym, ciężarowym, autobusem, motocyklem z wózkiem i quadem.',
        keyDifferencePl: 'Symbol auta = zakaz dla aut, ale motocykl jednośladowy wjedzie!',
      ),
      TwinSignEntry(
        code: 'B-4',
        titlePl: 'Zakaz wjazdu motocykli',
        category: 'B',
        allowedPl: 'Samochód osobowy (kat. B), rower oraz motorower mogą wjechać bez przeszkód.',
        forbiddenPl: 'Zakazany wjazd motocykli (zarówno jednośladowych, jak i z przyczepą boczną).',
        keyDifferencePl: 'Symbol motocykla = zakaz TYLKO dla motocykli.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_b3_1',
        groupId: 'b3_vs_b4',
        situationPl:
            'Jedziesz motocyklem jednośladowym (bez wózka bocznego). Który z tych dwóch znaków POZWALA Ci wjechać w tę ulicę?',
        correctCode: 'B-3',
        explanationPl:
            'B-3 zakazuje wjazdu pojazdów silnikowych Z WYJĄTKIEM motocykli jednośladowych.',
        candidateCodes: <String>['B-3', 'B-4'],
      ),
    ],
  ),

  // 17. B-18 vs B-19
  TwinSignGroup(
    id: 'b18_vs_b19',
    indexNumber: 17,
    titlePl: 'B-18 vs B-19: Masa całkowita pojazdu czy nacisk na oś?',
    wordTrapSummaryPl:
        'B-18 dotyczy RZECZYWISTEJ masy całkowitej całego pojazdu (ważne przy kat. B i C!). B-19 dotyczy wyłącznie nacisku pojedynczej osi (strzałka wskazuje oś/koło).',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-18',
        titlePl: 'Zakaz wjazdu pojazdów o rzeczywistej masie całkowitej ponad ... t',
        category: 'B',
        allowedPl: 'Wjedziesz, jeśli rzeczywista masa w danej chwili (pojazd + ładunek) nie przekracza wartości na znaku (nawet gdy DMC w dowodzie jest wyższe!).',
        forbiddenPl: 'Nie wjeżdżaj na most lub drogę, jeśli realna waga pojazdu przekracza limit ze znaku.',
        keyDifferencePl: 'Sama liczba (np. 7t) = rzeczywista masa CAŁEGO pojazdu.',
      ),
      TwinSignEntry(
        code: 'B-19',
        titlePl: 'Zakaz wjazdu pojazdów o nacisku osi większym niż ... t',
        category: 'B',
        allowedPl: 'Wjedziesz pojazdem cięższym łącznie, o ile nacisk żadnej osi na jezdnię nie przekracza limitu.',
        forbiddenPl: 'Nie przekraczaj dopuszczalnego nacisku pojedynczej osi na nawierzchnię.',
        keyDifferencePl: 'Strzałka naciskająca na oś/koło = nacisk POJEDYNCZEJ osi.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_b18_1',
        groupId: 'b18_vs_b19',
        situationPl:
            'Dotyczy łącznej RZECZYWISTEJ masy całego pojazdu z ładunkiem w momencie przejazdu (np. przed starym mostem). Wskaż ten znak:',
        correctCode: 'B-18',
        explanationPl:
            'B-18 ogranicza rzeczywistą masę całkowitą całego pojazdu (bez symbolu osi).',
        candidateCodes: <String>['B-18', 'B-19'],
      ),
    ],
  ),

  // 18. D-18 vs D-18a vs D-18b
  TwinSignGroup(
    id: 'd18_variants',
    indexNumber: 18,
    titlePl: 'D-18 vs D-18a vs D-18b: Rodzaje parkingu',
    wordTrapSummaryPl:
        'D-18 to zwykły parking ogólnodostępny. D-18a z białą „kopertą” oznacza miejsce zastrzeżone (np. dla inwalidy z kartą lub służb — nie stój tam bez uprawnień!). D-18b ma daszek — parking zadaszony.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'D-18',
        titlePl: 'Parking',
        category: 'D',
        allowedPl: 'Parkowanie dozwolone dla wszystkich pojazdów (z uwzględnieniem tabliczek T-30).',
        forbiddenPl: 'Nie parkuj w poprzek wyznaczonych linii lub poza stanowiskami.',
        keyDifferencePl: 'Samo „P” = parking ogólnodostępny.',
      ),
      TwinSignEntry(
        code: 'D-18a',
        titlePl: 'Parking – miejsce zastrzeżone',
        category: 'D',
        allowedPl: 'Postój wyłącznie dla uprawnionych podmiotów (np. osoby z niepełnosprawnością z kartą parkingową, jeśli jest tabliczka T-29).',
        forbiddenPl: 'Kategorycznie nie wolno stawać bez uprawnienia (wysoki mandat 800–1200 zł i 6 pkt karnych przy T-29!).',
        keyDifferencePl: '„P” + koperta = miejsce zastrzeżone.',
      ),
      TwinSignEntry(
        code: 'D-18b',
        titlePl: 'Parking zadaszony',
        category: 'D',
        allowedPl: 'Parking pod dachem (np. garaż wielopoziomowy, wiata).',
        forbiddenPl: 'Zwróć uwagę na ograniczenie wysokości oraz ewentualny zakaz dla aut z LPG.',
        keyDifferencePl: '„P” + daszek = parking zadaszony.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_d18a_1',
        groupId: 'd18_variants',
        situationPl:
            'Na parkingu wyznaczono stanowisko wyłącznie dla konkretnego użytkownika lub pojazdu uprawnionego (np. z kartą parkingową). Wskaż znak:',
        correctCode: 'D-18a',
        explanationPl:
            'D-18a (z symbolem koperty) oznacza miejsce zastrzeżone dla uprawnionych pojazdów.',
        candidateCodes: <String>['D-18', 'D-18a', 'D-18b'],
      ),
    ],
  ),

  // 19. P-2 vs P-4
  TwinSignGroup(
    id: 'p2_vs_p4',
    indexNumber: 19,
    titlePl: 'P-2 vs P-4: Linia pojedyncza ciągła a podwójna ciągła',
    wordTrapSummaryPl:
        'Zarówno P-2, jak i P-4 ZABRANIAJĄ przejeżdżania i najeżdżania na linię! Różnica: P-2 oddziela pasy w TYM SAMYM kierunku (lub krawędź), a P-4 rozdziela pasy ruchu w PRZECIWNYCH kierunkach.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'P-2',
        titlePl: 'Linia pojedyncza ciągła',
        category: 'P',
        allowedPl: 'Można wyprzedzić bez najeżdżania na linię (np. rowerzystę przy zachowaniu odstępu 1 m na szerokim pasie).',
        forbiddenPl: 'Kategorycznie nie wolno najeżdżać na linię P-2 ani jej przekraczać (np. przed skrzyżowaniem przy zmianie pasa).',
        keyDifferencePl: 'Jedna ciągła = oddziela pasy w tym samym kierunku.',
      ),
      TwinSignEntry(
        code: 'P-4',
        titlePl: 'Linia podwójna ciągła',
        category: 'P',
        allowedPl: 'Wyprzedzanie wolno wykonać wyłącznie bez jakiegokolwiek najechania kołem na P-4.',
        forbiddenPl: 'Zakaz przejeżdżania, najeżdżania oraz zawracania przez linię P-4 (mandat i 5 pkt karnych).',
        keyDifferencePl: 'Dwie ciągłe = rozdziela kierunki PRZECIWNE.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_p4_1',
        groupId: 'p2_vs_p4',
        situationPl:
            'Rozdziela pasy ruchu o PRZECIWNYCH kierunkach jazdy i bezwzględnie zakazuje najeżdżania na nią. Wskaż ten znak poziomy:',
        correctCode: 'P-4',
        explanationPl:
            'P-4 (linia podwójna ciągła) rozdziela przeciwne kierunki ruchu i zakazuje jej przekraczania.',
        candidateCodes: <String>['P-2', 'P-4'],
      ),
    ],
  ),

  // 20. S-1 vs S-2 vs S-3
  TwinSignGroup(
    id: 's1_s2_s3',
    indexNumber: 20,
    titlePl: 'S-1 vs S-2 vs S-3: Zielone, Zielona Strzałka czy Kierunkowy?',
    wordTrapSummaryPl:
        'Najczęstszy powód oblania jazdy w mieście! Przy S-2 (zielona strzałka przy czerwonym) MUSISZ zatrzymać się przed sygnalizatorem/P-14 i ustąpić pieszym oraz jadącym z lewej! Przy S-3 (strzałka w kółku) jedziesz BEZKOLIZYJNIE.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'S-1',
        titlePl: 'Sygnalizator ogólny',
        category: 'S',
        allowedPl: 'Zielone światło pozwala na wjazd, ale przy skręcie musisz ustąpić pieszym na pasach i pojazdom z przeciwka (przy skręcie w lewo).',
        forbiddenPl: 'Nie wjeżdżaj na skrzyżowanie, jeśli po drugiej stronie nie ma miejsca do zjechania.',
        keyDifferencePl: 'Pełne koło bez strzałki = ruch kolizyjny przy skręcie!',
      ),
      TwinSignEntry(
        code: 'S-2',
        titlePl: 'Sygnalizator z sygnałem dopuszczającym skręcanie (zielona strzałka)',
        category: 'S',
        allowedPl: 'Skręt w prawo (lub w lewo z jednokierunkowej) na czerwonym świetle, DOPIERO po zatrzymaniu się i ustąpieniu wszystkim.',
        forbiddenPl: 'Kategorycznie nie wolno przejechać na zieloną strzałkę bez zatrzymania pojazdu (natychmiastowy koniec egzaminu!).',
        keyDifferencePl: 'Zielona strzałka obok czerwonego = OBOWIĄZKOWE STOP + ustąpienie.',
      ),
      TwinSignEntry(
        code: 'S-3',
        titlePl: 'Sygnalizator kierunkowy',
        category: 'S',
        allowedPl: 'Zielona strzałka wewnątrz soczewki daje przejazd BEZKOLIZYJNY (brak kolizji z pieszymi i autami z przeciwka).',
        forbiddenPl: 'Nie wolno zawracać na S-3 w lewo, jeśli na soczewce nie ma osobnej strzałki do zawracania!',
        keyDifferencePl: 'Strzałka WEWNĄTRZ głównej soczewki = jazda bezkolizyjna.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_s2_1',
        groupId: 's1_s2_s3',
        situationPl:
            'Pali się czerwone światło i mała strzałka w prawo. Musisz zatrzymać się przed sygnalizatorem, ustąpić pieszym i dopiero skręcić. Który to sygnalizator?',
        correctCode: 'S-2',
        explanationPl:
            'S-2 to sygnalizator z sygnałem warunkowego skrętu — wymaga bezwzględnego zatrzymania przed sygnalizatorem i ustąpienia pierwszeństwa.',
        candidateCodes: <String>['S-1', 'S-2', 'S-3'],
      ),
      TwinSignDuelScenario(
        id: 'duel_s3_2',
        groupId: 's1_s2_s3',
        situationPl:
            'Daje Ci pewność, że podczas skrętu w wyznaczonym kierunku nie masz kolizji z pieszymi ani z pojazdami z przeciwka. Wskaż sygnalizator:',
        correctCode: 'S-3',
        explanationPl:
            'S-3 (sygnalizator kierunkowy ze strzałką w soczewce) gwarantuje bezkolizyjny przejazd w wskazanym kierunku.',
        candidateCodes: <String>['S-1', 'S-2', 'S-3'],
      ),
    ],
  ),

  // 21. A-1 vs A-3
  TwinSignGroup(
    id: 'a1_vs_a3',
    indexNumber: 21,
    titlePl: 'A-1 vs A-3: Jeden zakręt czy seria niebezpiecznych zakrętów?',
    wordTrapSummaryPl:
        'A-1 ostrzega przed JEDNYM niebezpiecznym zakrętem w prawo. A-3 ostrzega przed DWOMA lub WIĘCEJ zakrętami (pierwszy w prawo) — nie wyprzedzaj po wyjściu z pierwszego łuku!',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'A-1',
        titlePl: 'Niebezpieczny zakręt w prawo',
        category: 'A',
        allowedPl: 'Zredukuj prędkość przed łukiem i utrzymuj się blisko prawej krawędzi jezdni.',
        forbiddenPl: 'Nie ścinaj zakrętu i nie wyprzedzaj przed wierzchołkiem łuku bez widoczności.',
        keyDifferencePl: 'Pojedyncza strzałka zgięta w prawo = 1 zakręt.',
      ),
      TwinSignEntry(
        code: 'A-3',
        titlePl: 'Niebezpieczne zakręty – pierwszy w prawo',
        category: 'A',
        allowedPl: 'Spodziewaj się co najmniej dwóch zakrętów następujących po sobie (z tabliczką T-4/T-5 może być więcej).',
        forbiddenPl: 'Nie przyspieszaj gwałtownie zaraz po wyjściu z pierwszego łuku — zaraz za nim jest drugi!',
        keyDifferencePl: 'Zygzak (eska) = min. 2 zakręty, pierwszy w prawo.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_a3_1',
        groupId: 'a1_vs_a3',
        situationPl:
            'Ostrzega przed co najmniej dwoma następującymi po sobie niebezpiecznymi zakrętami, z których pierwszy prowadzi w prawo. Wskaż znak:',
        correctCode: 'A-3',
        explanationPl:
            'A-3 oznacza niebezpieczne zakręty (minimum dwa), przy czym pierwszy skręca w prawo.',
        candidateCodes: <String>['A-1', 'A-3'],
      ),
    ],
  ),

  // 22. A-12a vs A-12b vs A-12c
  TwinSignGroup(
    id: 'a12_a_b_c',
    indexNumber: 22,
    titlePl: 'A-12a vs A-12b vs A-12c: Z której strony zwężenie jezdni?',
    wordTrapSummaryPl:
        'Kursanci często mylą zwężenie z prawej i z lewej! Sprawdź, która linia na znaku się łamie: prosta strona oznacza brak zwężenia, załamana wskazuje stronę, z której ubywa miejsca.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'A-12a',
        titlePl: 'Zwężenie jezdni – dwustronne',
        category: 'A',
        allowedPl: 'Jezdnia zwęża się symetrycznie z obu stron.',
        forbiddenPl: 'Nie wyprzedzaj na zwężeniu ani nie wymuszaj na pojeździe z przeciwka, jeśli nie mieścicie się obok siebie.',
        keyDifferencePl: 'Obie linie schodzą się do środka.',
      ),
      TwinSignEntry(
        code: 'A-12b',
        titlePl: 'Zwężenie jezdni – prawostronne',
        category: 'A',
        allowedPl: 'Prawy pas się kończy — kierujący z prawego pasa zmienia pas w lewo (pamiętaj o suwaku lub ustąpieniu przy zmianie pasa!).',
        forbiddenPl: 'Nie zajeżdżaj drogi pojazdom jadącym lewym pasem na wprost.',
        keyDifferencePl: 'Prawa linia łamie się do środka, lewa jest prosta.',
      ),
      TwinSignEntry(
        code: 'A-12c',
        titlePl: 'Zwężenie jezdni – lewostronne',
        category: 'A',
        allowedPl: 'Lewy pas się zwęża — jadący lewym pasem włączają się na prawy pas.',
        forbiddenPl: 'Nie blokuj płynnej jazdy „na suwak”, gdy oba pasy są zajęte przed zwężeniem.',
        keyDifferencePl: 'Lewa linia łamie się do środka, prawa jest prosta.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_a12b_1',
        groupId: 'a12_a_b_c',
        situationPl:
            'Prawy pas jezdni kończy się zwężeniem i musisz zmienić pas w lewo. Który znak ostrzega o zwężeniu z prawej strony?',
        correctCode: 'A-12b',
        explanationPl:
            'Na znaku A-12b załamana jest prawa krawędź — oznacza to zwężenie jezdni prawostronne.',
        candidateCodes: <String>['A-12a', 'A-12b', 'A-12c'],
      ),
    ],
  ),

  // 23. D-7 vs D-9
  TwinSignGroup(
    id: 'd7_vs_d9',
    indexNumber: 23,
    titlePl: 'D-7 vs D-9: Droga ekspresowa czy autostrada?',
    wordTrapSummaryPl:
        'D-7 (jedno auto na tle wiaduktu) = Droga ekspresowa (120 km/h dwujezdniowa / 100 km/h jednojezdniowa). D-9 (dwie jezdnie z wiaduktem) = Autostrada (140 km/h!). Na obu zakaz cofania, zawracania i zatrzymywania!',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'D-7',
        titlePl: 'Droga ekspresowa',
        category: 'D',
        allowedPl: 'Dla auta osobowego: 120 km/h (dwujezdniowa) lub 100 km/h (jednojezdniowa).',
        forbiddenPl: 'Zakaz ruchu pieszych, rowerów, motorowerów, ciągników, a także cofania i zawracania.',
        keyDifferencePl: 'Sylwetka auta z przodu = Droga ekspresowa (120 / 100 km/h).',
      ),
      TwinSignEntry(
        code: 'D-9',
        titlePl: 'Autostrada',
        category: 'D',
        allowedPl: 'Dla auta osobowego: maksymalnie 140 km/h; holowanie tylko do najbliższego zjazdu lub MOP (pojazdami pomocy drogowej).',
        forbiddenPl: 'Zakaz wjazdu pojazdów nieosiągających 40 km/h oraz zakaz holowania zwykłym autem osobowym na lince!',
        keyDifferencePl: 'Dwie jezdnie z wiaduktem = Autostrada (140 km/h, zakaz holowania na lince).',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_d9_1',
        groupId: 'd7_vs_d9',
        situationPl:
            'Obowiązuje tu limit 140 km/h dla aut osobowych i KATEGORYCZNY zakaz holowania uszkodzonego pojazdu przez inne auto osobowe. Który to znak?',
        correctCode: 'D-9',
        explanationPl:
            'D-9 (Autostrada) wyznacza limit 140 km/h i zabrania holowania przez pojazdy inne niż przeznaczone do holowania (do najbliższego wyjazdu/MOP).',
        candidateCodes: <String>['D-7', 'D-9'],
      ),
    ],
  ),

  // 24. B-9 vs B-10
  TwinSignGroup(
    id: 'b9_vs_b10',
    indexNumber: 24,
    titlePl: 'B-9 vs B-10: Zakaz wjazdu rowerów czy motorowerów?',
    wordTrapSummaryPl:
        'B-9 (czysty rower) dotyczy wyłącznie rowerów (nie zabrania motorowerów ani pieszych!). B-10 (rowerzysta w kasku / silnik) zakazuje wjazdu motorowerów (pojemność do 50 cm³ / 4 kW, max 45 km/h).',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-9',
        titlePl: 'Zakaz wjazdu rowerów',
        category: 'B',
        allowedPl: 'Motorowery, motocykle i samochody mogą wjechać, o ile inne znaki nie zabraniają.',
        forbiddenPl: 'Zakaz jazdy rowerem zarówno po jezdni, jak i po poboczu drogi oznaczonej B-9.',
        keyDifferencePl: 'Sam rower bez silnika = zakaz tylko dla rowerów.',
      ),
      TwinSignEntry(
        code: 'B-10',
        titlePl: 'Zakaz wjazdu motorowerów',
        category: 'B',
        allowedPl: 'Rowerzyści mogą wjechać (chyba że stoi też B-9).',
        forbiddenPl: 'Zakaz wjazdu motorowerów (pojazdów jednośladowych lub dwuśladowych z silnikiem do 50 cm³ / 4 kW).',
        keyDifferencePl: 'Kierujący w kasku na jednośladzie = zakaz dla motorowerów.',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_b10_1',
        groupId: 'b9_vs_b10',
        situationPl:
            'Zakazuje wjazdu jednośladom z silnikiem spalinowym do 50 cm³ (do 45 km/h), ale rowerzysta może tędy przejechać. Wskaż znak:',
        correctCode: 'B-10',
        explanationPl:
            'B-10 dotyczy wyłącznie motorowerów — nie zabrania ruchu rowerów.',
        candidateCodes: <String>['B-9', 'B-10'],
      ),
    ],
  ),

  // 25. B-31 vs D-5
  TwinSignGroup(
    id: 'b31_vs_d5',
    indexNumber: 25,
    titlePl: 'B-31 vs D-5: Kto ma pierwszeństwo na zwężonym odcinku?',
    wordTrapSummaryPl:
        'Na obu znakach są dwie strzałki — ale w B-31 (okrągły zakaz) Twoja strzałka jest CZERWONA = USTĘPUJESZ nadjeżdżającym z przeciwka! W D-5 (niebieski kwadrat) Twoja strzałka jest BIAŁA = MASZ PIERWSZEŃSTWO.',
    entries: <TwinSignEntry>[
      TwinSignEntry(
        code: 'B-31',
        titlePl: 'Pierwszeństwo dla nadjeżdżających z przeciwka',
        category: 'B',
        allowedPl: 'Wjeżdżasz na zwężenie dopiero wtedy, gdy nie zmusisz pojazdu z przeciwka do zatrzymania lub zwolnienia.',
        forbiddenPl: 'Kategorycznie nie wjeżdżaj na wąski odcinek, jeśli z naprzeciwka jedzie już pojazd.',
        keyDifferencePl: 'Okrągły znak z CZERWONĄ strzałką po prawej = ustępujesz!',
      ),
      TwinSignEntry(
        code: 'D-5',
        titlePl: 'Pierwszeństwo na zwężonym odcinku jezdni',
        category: 'D',
        allowedPl: 'Masz pierwszeństwo przed nadjeżdżającymi z przeciwka (ale zachowaj ostrożność, jeśli ktoś już wjechał na zwężenie).',
        forbiddenPl: 'Nie wymuszaj przejazdu siłą, jeśli pojazd z przeciwka znajduje się już w środku zwężenia.',
        keyDifferencePl: 'Niebieski kwadrat z BIAŁĄ strzałką po prawej = masz pierwszeństwo!',
      ),
    ],
    scenarios: <TwinSignDuelScenario>[
      TwinSignDuelScenario(
        id: 'duel_b31_1',
        groupId: 'b31_vs_d5',
        situationPl:
            'Przed wąskim mostkiem musisz ZATRZYMAĆ SIĘ i przepuścić samochód jadący z naprzeciwka. Który znak stoi po Twojej stronie?',
        correctCode: 'B-31',
        explanationPl:
            'B-31 (czerwona strzałka po Twojej stronie) daje pierwszeństwo nadjeżdżającym z przeciwka.',
        candidateCodes: <String>['B-31', 'D-5'],
      ),
      TwinSignDuelScenario(
        id: 'duel_d5_2',
        groupId: 'b31_vs_d5',
        situationPl:
            'To Ty masz PIERWSZEŃSTWO na zwężonym odcinku jezdni przed pojazdami jadącymi z naprzeciwka. Wskaż znak:',
        correctCode: 'D-5',
        explanationPl:
            'D-5 (niebieski kwadrat z dużą białą strzałką) przyznaje pierwszeństwo kierującemu przed nadjeżdżającymi z przeciwka.',
        candidateCodes: <String>['B-31', 'D-5'],
      ),
    ],
  ),
];

/// Buduje listę pytań pojedynkowych (Duel Quiz) z katalogu 25 par/trójek bliźniaczych znaków.
List<TwinSignDuelScenario> buildTwinSignDuelScenarios({
  int count = 12,
  int? randomSeed,
  bool shuffle = false,
}) {
  final all = <TwinSignDuelScenario>[
    for (final group in wordTwinSignsCatalog) ...group.scenarios,
  ];
  if (shuffle || randomSeed != null) {
    all.shuffle(randomSeed != null ? math.Random(randomSeed) : math.Random());
  }
  if (count >= all.length) {
    return List<TwinSignDuelScenario>.unmodifiable(all);
  }
  return List<TwinSignDuelScenario>.unmodifiable(all.take(count));
}
