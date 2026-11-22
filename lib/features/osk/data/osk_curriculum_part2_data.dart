import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

export 'osk_course_curriculum_catalog.dart';

/// Kompletna baza merytoryczna pozostałych 7 modułów wykładowych OSK (Moduły 09–15,
/// łącznie 14 godzin lekcyjnych = 630 minut) zgodna z polskim Prawem o ruchu drogowym
/// (stan prawny 2026) oraz Rozporządzeniem w sprawie znaków i sygnałów drogowych.
abstract final class OskCurriculumPart2Data {
  static const int expectedModulesCount = 7;
  static const int expectedTotalLegalHours = 14;

  static const List<OskModule> modules = <OskModule>[
    _module09,
    _module10,
    _module11,
    _module12,
    _module13,
    _module14,
    _module15,
  ];

  // ===========================================================================
  // MODUŁ 09 (2h): Przejazdy kolejowe i ruch tramwajów
  // ===========================================================================
  static const OskModule _module09 = OskModule(
    moduleNumber: 9,
    id: 'osk_module_09',
    titlePl: 'Przejazdy kolejowe i ruch tramwajów',
    subtitlePl:
        'Kategorie przejazdów, słupki wskaźnikowe G-1a..c, krzyż św. Andrzeja oraz zasady pierwszeństwa tramwajów',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[14],
    topicKeywordsPl: <String>[
      'przejazd kolejowy',
      'rogatki',
      'zapory',
      'krzyż św. andrzeja',
      'słupki wskaźnikowe',
      'tramwaj',
      'torowisko',
      'pojazd szynowy',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m09_s01',
        titlePl: 'Kategorie przejazdów kolejowo-drogowych i znaki ostrzegawcze',
        bodyParagraphsPl: <String>[
          'Przejazdy kolejowo-drogowe dzielą się na kategorie w zależności od sposobu zabezpieczenia: kategoria A (kierowane rogatkami zamykającymi całą szerokość jezdni lub przez dróżnika), kategoria B (samoczynna sygnalizacja świetlna i półrogatki), kategoria C (wyłącznie samoczynna sygnalizacja świetlna bez zapór) oraz kategoria D (niestrzeżone — wyposażone jedynie w znaki drogowe G-3/G-4 i ewentualnie B-20).',
          'Przed przejazdem z zaporami ustawia się znak ostrzegawczy A-9, natomiast przed przejazdem bez zapór — znak ostrzegawczy A-10.',
          'Zbliżając się do każdego przejazdu kolejowego oraz przejeżdżając przez niego, kierujący jest obowiązany zachować szczególną ostrożność i upewnić się, że nie zbliża się pojazd szynowy.',
        ],
        keyRuleHighlightPl:
          'Znak A-9 ostrzega o przejeździe kolejowym z zaporami, a znak A-10 o przejeździe bez zapór — przed każdym masz obowiązek zachować szczególną ostrożność.',
        relatedSignCodes: <String>['A-9', 'A-10'],
        wordTrapWarningPl:
          'Pułapka WORD: Znak A-10 (z parowozem) nie oznacza tylko przejazdu bez sygnalizacji — jest stosowany przed KAŻDYM przejazdem bez zapór, w tym również wyposażonym w samoczynną sygnalizację świetlną (kategoria C).',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m09_s02',
        titlePl: 'Słupki wskaźnikowe G-1a, G-1b, G-1c i sieć trakcyjna G-2',
        bodyParagraphsPl: <String>[
          'Pod znakami A-9 lub A-10 oraz na kolejnych odcinkach przed przejazdem umieszcza się słupki wskaźnikowe G-1a, G-1b i G-1c (po prawej stronie jezdni, z trzema, dwiema i jedną czerwoną ukośną kreską) oraz odpowiednio G-1d, G-1e i G-1f po lewej stronie jezdni.',
          'Poza obszarem zabudowanym słupek G-1a (3 kreski) oznacza ok. 300 m do przejazdu (umieszczany razem z A-9/A-10), G-1b (2 kreski) ok. 200 m, a G-1c (1 kreska) ok. 100 m przed przejazdem.',
          'Znak G-2 („Sieć pod napięciem”) informuje, że nad przejazdem kolejowym zawieszona jest sieć trakcyjna pod wysokim napięciem — ma to kluczowe znaczenie dla pojazdów wysokich i przewożących wysokie ładunki.',
        ],
        keyRuleHighlightPl:
          'Słupki G-1a (3 kreski), G-1b (2 kreski), G-1c (1 kreska) odmierzają odległość do przejazdu kolejowego.',
        relatedSignCodes: <String>['G-1a', 'G-1b', 'G-1c', 'G-2'],
        wordTrapWarningPl:
          'Pułapka WORD: Ukośne czerwone pasy na słupkach G-1a/b/c opadają w stronę jezdni! Słupek z 3 kreskami stoi najdalej od torów, a z 1 kreską najbliżej torowiska.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m09_s03',
        titlePl: 'Krzyż św. Andrzeja (G-3 i G-4) i znak B-20 STOP',
        bodyParagraphsPl: <String>[
          'Bezpośrednio przed przejazdem kolejowym bez zapór (kat. C i D) lub z półzaporami (kat. B) ustawia się krzyż św. Andrzeja: znak G-3 oznacza przejazd jednotorowy, a znak G-4 oznacza przejazd wielotorowy (dwa lub więcej torów).',
          'Krzyż św. Andrzeja wyznacza miejsce zatrzymania pojazdu w związku z ruchem pociągu lub sygnałem zabraniającym wjazdu na przejazd. Jeżeli przed przejazdem stoi znak B-20 „STOP”, bezwzględnie musisz zatrzymać pojazd przed linią P-12 lub w miejscu zapewniającym widoczność torów.',
          'Po przejechaniu pociągu na przejeździe wielotorowym (G-4) zawsze sprawdź, czy po sąsiednim torze nie nadjeżdża drugi pociąg z przeciwnego kierunku.',
        ],
        keyRuleHighlightPl:
          'G-3 = przejazd kolejowy jednotorowy; G-4 = przejazd wielotorowy (sprawdź oba kierunki i wszystkie tory).',
        relatedSignCodes: <String>['G-3', 'G-4', 'B-20'],
        wordTrapWarningPl:
          'Pułapka WORD: Znak B-20 „STOP” przed przejazdem kolejowym zobowiązuje do całkowitego zatrzymania pojazdu nawet wtedy, gdy na torach nie widać żadnego pociągu!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m09_s04',
        titlePl: 'Bezwzględne zakazy na przejeździe kolejowym (art. 28 PoRD)',
        bodyParagraphsPl: <String>[
          'Kierującemu pojazdem zabrania się wjeżdżania na przejazd kolejowy, jeżeli po drugiej stronie przejazdu nie ma miejsca do kontynuowania jazdy.',
          'Zabrania się objeżdżania opuszczonych zapór lub półzapór oraz wjeżdżania na przejazd, jeżeli opuszczanie ich zostało rozpoczęte lub podnoszenie nie zostało zakończone.',
          'Zabrania się również wjeżdżania na przejazd za sygnalizator, gdy nadawane jest światło czerwone (migające naprzemiennie lub stałe) — nawet jeśli zapory zostały już podniesione!',
          'Na przejeździe kolejowym i bezpośrednio przed nim zabronione jest wyprzedzanie, a ponadto zabrania się omijania pojazdu oczekującego na otwarcie ruchu przez przejazd, jeżeli wymagałoby to wjechania na część jezdni przeznaczoną dla przeciwnego kierunku ruchu.',
        ],
        keyRuleHighlightPl:
          'Nie wjeżdżaj na przejazd, dopóki czerwone światło na sygnalizatorze nie zgaśnie i zapory nie podniosą się całkowicie do pionu.',
        relatedSignCodes: <String>['B-25', 'G-3', 'G-4'],
        wordTrapWarningPl:
          'Pułapka WORD: Nawet gdy rogatki podniosły się już do góry, a czerwone światło przy przejeździe nadal miga — wjazd na przejazd jest SUROWO ZABRONIONY i stanowi rażące wykroczenie.',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m09_s05',
        titlePl: 'Awaria pojazdu na przejeździe kolejowym — procedura ratunkowa',
        bodyParagraphsPl: <String>[
          'W razie unieruchomienia pojazdu na przejeździe kolejowym kierujący jest obowiązany niezwłocznie usunąć pojazd z przejazdu (np. na rozruszniku przy wrzuconym biegu lub wypychając go z pomocą pasażerów).',
          'Jeżeli pojazd został zamknięty między opuszczonymi rogatkami, NIE WOLNO wahać się przed ich wyłamaniem — należy staranować rogatkę (konstrukcja ma bezpiecznik ścinany, a koszt naprawy jest nieporównywalnie mniejszy niż zderzenie z pociągiem).',
          'Gdy usunięcie pojazdu jest niemożliwe, wszyscy muszą natychmiast opuścić pojazd i odejść na bezpieczną odległość (min. kilkadziesiąt metrów). Kierujący powinien ostrzec maszynistę oraz zadzwonić pod numer 112, podając indywidualny numer identyfikacyjny przejazdu z żółtej naklejki PLK na krzyżu św. Andrzeja lub napędzie rogatki.',
        ],
        keyRuleHighlightPl:
          'Jeśli utkniesz między zaporami — wyłam rogatkę pojazdem! Jeśli auto nie może ruszyć, ewakuuj pasażerów i podaj numer z żółtej naklejki PLK pod 112.',
        relatedSignCodes: <String>['A-9', 'G-3'],
        wordTrapWarningPl:
          'Pułapka WORD: W sytuacji uwięzienia między opuszczonymi rogatkami priorytetem jest wyłamanie rogatki lub natychmiastowa ewakuacja ludzi, nigdy szukanie trójkąta ostrzegawczego w bagażniku na torach.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m09_s06',
        titlePl: 'Pierwszeństwo tramwaju na skrzyżowaniu i poza nim',
        bodyParagraphsPl: <String>[
          'Na skrzyżowaniu równorzędnym (bez znaków pierwszeństwa i bez działającej sygnalizacji) tramwaj ma ZAWSZE pierwszeństwo przed pojazdem samochodowym — niezależnie od tego, czy nadjeżdża z prawej, czy z lewej strony.',
          'Na skrzyżowaniu ze znakami określającymi pierwszeństwo (D-1, A-7, B-20) kierujący tramwajem stosuje się do znaków drogowych na równi z innymi kierującymi (np. wyjeżdżając z drogi podporządkowanej z A-7, tramwaj musi ustąpić pojazdom na drodze z pierwszeństwem).',
          'Wyjątek na drodze z pierwszeństwem: gdy pojazd i tramwaj jadą tą samą drogą z pierwszeństwem z przeciwnych kierunków i tramwaj skręca w lewo (przecinając tor jazdy samochodu jadącego na wprost), tramwaj MA PIERWSZEŃSTWO przed pojazdem samochodowym (art. 25 ust. 2 PoRD nie obowiązuje dla pojazdów szynowych).',
        ],
        keyRuleHighlightPl:
          'Tramwaj na skrzyżowaniu równorzędnym ma zawsze pierwszeństwo; na drodze z pierwszeństwem jadąc z naprzeciwka i skręcając, tramwaj również ma pierwszeństwo przed autem jadącym na wprost.',
        relatedSignCodes: <String>['A-21', 'D-1', 'A-7'],
        wordTrapWarningPl:
          'Pułapka WORD: Jeśli skręcasz w lewo lub jedziesz na wprost na tym samym zielonym świetle ogólnym S-1, a tramwaj nadjeżdża z przeciwka i skręca w lewo lub w prawo — musisz ustąpić pierwszeństwa tramwajowi!',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m09_s07',
        titlePl: 'Wyjazd tramwaju z zajezdni/pętli oraz przystanek tramwajowy',
        bodyParagraphsPl: <String>[
          'Kierujący tramwajem wyjeżdżającym z zajezdni lub z pętli na drogę włącza się do ruchu (art. 17 PoRD) i jest obowiązany zachować szczególną ostrożność oraz ustąpić pierwszeństwa innym pojazdom i uczestnikom ruchu.',
          'Zbliżając się do przystanku tramwajowego (D-17) nieznajdującego się na wysepce dla pasażerów, kierujący pojazdem ma obowiązek zatrzymać pojazd w takim miejscu i na taki czas, aby zapewnić pasażerom swobodne dojście do tramwaju lub na chodnik.',
          'Jeżeli na przystanku znajduje się wysepka dla pasażerów, a tramwaj stoi na torowisku, wolno przejechać obok niego ze szczególną ostrożnością i zmniejszoną prędkością.',
        ],
        keyRuleHighlightPl:
          'Tramwaj wyjeżdżający z zajezdni lub pętli włącza się do ruchu i MUSI ustąpić pierwszeństwa wszystkim pojazdom na drodze.',
        relatedSignCodes: <String>['D-17', 'D-15', 'A-21'],
        wordTrapWarningPl:
          'Pułapka WORD: Przystanek bez wysepki wymaga bezwzględnego zatrzymania się przed wjazdem w strefę wsiadania/wysiadania pasażerów, gdy tramwaj stoi na przystanku (aż do zamknięcia drzwi i opuszczenia jezdni przez pieszych).',
        minimumReadSeconds: 45,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 10 (2h): Autostrady (D-9), drogi ekspresowe (D-7), tunele (D-37) i zatrzymanie awaryjne
  // ===========================================================================
  static const OskModule _module10 = OskModule(
    moduleNumber: 10,
    id: 'osk_module_10',
    titlePl: 'Autostrady, drogi ekspresowe, tunele i zatrzymanie awaryjne',
    subtitlePl:
        'Zasady wjazdu na D-9 i D-7, korytarz życia, zakaz holowania, trójkąt ostrzegawczy i jazda w tunelu D-37',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[15],
    topicKeywordsPl: <String>[
      'autostrada',
      'droga ekspresowa',
      'tunel',
      'korytarz życia',
      'pas awaryjny',
      'trójkąt ostrzegawczy',
      'kamizelka',
      'awaria',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m10_s01',
        titlePl: 'Autostrada (D-9) i droga ekspresowa (D-7) — kto nie może wjechać',
        bodyParagraphsPl: <String>[
          'Autostrada (oznaczona znakiem D-9, koniec D-10) to droga przeznaczona wyłącznie do ruchu pojazdów samochodowych (z wyłączeniem czterokołowców), które na równej, poziomej jezdni mogą rozwinąć prędkość co najmniej 40 km/h (w tym również w razie ciągnięcia przyczep).',
          'Na autostradę i drogę ekspresową (oznaczoną znakiem D-7, koniec D-8) NIE MOGĄ wjeżdżać: piesi, rowerzyści, motorowerzyści, kierujący hulajnogami elektrycznymi i UTO, ciągniki rolnicze, pojazdy zaprzęgowe oraz pojazdy wolnobieżne.',
          'W przypadku wejścia pieszego lub wjazdu roweru na autostradę/drogę ekspresową dochodzi do skrajnego zagrożenia życia — na drogach szybkiego ruchu nie ma chodników ani dróg dla rowerów.',
        ],
        keyRuleHighlightPl:
          'Na autostradę mogą wjechać wyłącznie pojazdy samochodowe (bez czterokołowców) rozwijające min. 40 km/h; zakaz wjazdu dla pieszych, rowerów, motorowerów i ciągników.',
        relatedSignCodes: <String>['D-9', 'D-10', 'D-7', 'D-8'],
        wordTrapWarningPl:
          'Pułapka WORD: Czterokołowiec (quad objęty prawem jazdy kat. B1/AM) NIE MOŻE wjechać na autostradę ani na drogę ekspresową, nawet jeśli osiąga prędkość ponad 40 km/h!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m10_s02',
        titlePl: 'Prędkości i zakazy manewrów na autostradzie i ekspresówce',
        bodyParagraphsPl: <String>[
          'Dopuszczalna prędkość samochodu osobowego, motocykla i ciężarowego do 3,5 t na autostradzie wynosi 140 km/h, na drodze ekspresowej dwujezdniowej 120 km/h, a na drodze ekspresowej jednojezdniowej 100 km/h.',
          'Samochód osobowy z przyczepą (zespół pojazdów) oraz pojazd > 3,5 t mogą poruszać się na autostradzie i drodze ekspresowej z maksymalną prędkością 80 km/h.',
          'Na autostradzie i drodze ekspresowej ZABRANIA SIĘ: cofania, zawracania (nawet na pasach awaryjnych czy przejazdach technicznych) oraz zatrzymywania i postoju w innych miejscach niż wyznaczone do tego celu (MOP, parking).',
        ],
        keyRuleHighlightPl:
          'Limity: Autostrada 140 km/h, S dwujezdniowa 120 km/h, S jednojezdniowa 100 km/h; z przyczepą zawsze maks. 80 km/h. Zakaz cofania i zawracania!',
        relatedSignCodes: <String>['D-9', 'D-7', 'B-33'],
        wordTrapWarningPl:
          'Pułapka WORD: Jeśli miniesz właściwy zjazd na autostradzie lub drodze ekspresowej, pod żadnym pozorem nie wolno Ci się zatrzymać na pasie awaryjnym i cofać — musisz jechać do kolejnego węzła!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m10_s03',
        titlePl: 'Korytarz życia (art. 9 ust. 2 PoRD) i jazda na suwak',
        bodyParagraphsPl: <String>[
          'W warunkach zwiększonego natężenia ruchu utrudniającego swobodny przejazd pojazdu uprzywilejowanego (korek na drodze z co najmniej dwoma pasami w tym samym kierunku), kierujący mają obowiązek utworzyć tzw. korytarz życia.',
          'Zasada tworzenia korytarza życia: kierujący poruszający się lewym skrajnym pasem ruchu zjeżdżają maksymalnie w LEWO, a kierujący poruszający się pozostałymi pasami ruchu (środkowym, prawym) zjeżdżają maksymalnie w PRAWO.',
          'Na drodze z zanikającym pasem ruchu (zwężenie) w warunkach znacznego zmniejszenia prędkości obowiązuje jazda na suwak: kierujący na pasie kontynuującym ruch ma obowiązek wpuścić bezpośrednio przed zwężeniem po jednym pojeździe z każdego zanikającego pasa.',
        ],
        keyRuleHighlightPl:
          'Korytarz życia: lewy skrajny pas zjeżdża w LEWO, wszystkie pozostałe pasy w PRAWO. Utwórz go natychmiast przy zatrzymaniu w zatorze!',
        relatedSignCodes: <String>['D-9', 'D-7'],
        wordTrapWarningPl:
          'Pułapka WORD: Korytarzem życia wolno poruszać się wyłącznie pojazdom uprzywilejowanym (oraz zarządców drogi/służb ratunkowych w akcji) — zawracanie lub jazda za karetką w korytarzu życia jest surowo karane!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m10_s04',
        titlePl: 'Zakaz holowania na autostradzie i włączanie się do ruchu',
        bodyParagraphsPl: <String>[
          'Na autostradzie ZABRANIA SIĘ holowania pojazdów przez inne zwykłe pojazdy samochodowe (np. na linie lub sztywnym holu przez znajomego).',
          'Wyjątek: na autostradzie dozwolone jest holowanie wyłącznie przez pojazdy przeznaczone do holowania (pomoc drogowa) i tylko do najbliższego wyjazdu lub miejsca obsługi podróżnych (MOP).',
          'Wjeżdżając na autostradę lub drogę ekspresową pasem włączania (rozbiegowym), należy dynamicznie przyspieszyć, zrównać prędkość z pojazdami na prawym pasie i ustąpić im pierwszeństwa przed zmianą pasa.',
        ],
        keyRuleHighlightPl:
          'Na autostradzie zwykłe pojazdy NIE MOGĄ holować — dozwolone tylko przez pojazdy pomocy drogowej do najbliższego zjazdu lub MOP.',
        relatedSignCodes: <String>['D-9', 'D-10'],
        wordTrapWarningPl:
          'Pułapka WORD: Zakaz holowania przez zwykłe samochody dotyczy AUTOSTRADY (D-9). Na drodze ekspresowej (D-7) holowanie zwykłym pojazdem z zachowaniem ogólnych zasad jest dopuszczalne!',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m10_s05',
        titlePl: 'Zatrzymanie awaryjne i ustawianie trójkąta ostrzegawczego',
        bodyParagraphsPl: <String>[
          'W razie unieruchomienia pojazdu z powodu uszkodzenia lub wypadku na autostradzie lub drodze ekspresowej należy usunąć pojazd z jezdni (na pas awaryjny lub pobocze), włączyć światła awaryjne (a jeśli nie działają — pozycyjne) i ustawić trójkąt ostrzegawczy dokładnie 100 m za pojazdem!',
          'Poza obszarem zabudowanym (na drogach zwykłych) w razie postoju na jezdni w miejscu niedozwolonym lub na poboczu, gdy pojazd jest niedostatecznie widoczny, trójkąt ostrzegawczy ustawia się w odległości 30–50 m za pojazdem.',
          'W obszarze zabudowanym trójkąt ostrzegawczy umieszcza się bezpośrednio za pojazdem lub na nim, na wysokości nie większej niż 1 m.',
        ],
        keyRuleHighlightPl:
          'Trójkąt ostrzegawczy: Autostrada / Ekspresowa = 100 m za pojazdem; poza zabudowanym = 30–50 m; w zabudowanym = tuż za pojazdem lub na nim (<= 1 m).',
        relatedSignCodes: <String>['D-9', 'D-7', 'D-42'],
        wordTrapWarningPl:
          'Pułapka WORD: Na autostradzie i drodze ekspresowej odległość 100 m dotyczy również zatrzymania na pasie awaryjnym lub poboczu (zawsze włączasz światła awaryjne + wystawiasz trójkąt na 100 m).',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m10_s06',
        titlePl: 'Jazda w tunelu (D-37 / D-38) i zasady ewakuacji',
        bodyParagraphsPl: <String>[
          'Znak D-37 oznacza wjazd do tunelu (koniec D-38). W tunelu obowiązuje bezwzględny nakaz jazdy na światłach mijania (światła do jazdy dziennej są w tunelu niedozwolone!).',
          'W tunelu zabrania się zawracania, cofania oraz zatrzymywania i postoju (chyba że wynika to z warunków lub przepisów ruchu). Podczas zatrzymania pojazdu w tunelu wynikającego z warunków ruchu (zator) należy zachować odstęp od poprzedzającego pojazdu wynoszący co najmniej 5 m!',
          'Poza obszarem zabudowanym w tunelu o długości przekraczającej 500 m kierujący ma obowiązek utrzymywać podczas jazdy odstęp od poprzedzającego pojazdu nie mniejszy niż 50 m (a dla pojazdów > 3,5 t oraz autobusów — 80 m). W razie pożaru wyłącz silnik, zostaw kluczyki w stacyjce i uciekaj do wyjścia ewakuacyjnego.',
        ],
        keyRuleHighlightPl:
          'W tunelu (D-37): włącz światła mijania, nie zawracaj, nie cofaj; przy zatrzymaniu w korku zachowaj odstęp min. 5 m!',
        relatedSignCodes: <String>['D-37', 'D-38'],
        wordTrapWarningPl:
          'Pułapka WORD: Pytanie o minimalny odstęp w tunelu przy ZATRZYMANIU (5 m) często mylone jest z odstępem podczas JAZDY poza obszarem zabudowanym w tunelu >500 m (50 m dla osobówek).',
        minimumReadSeconds: 50,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 11 (2h): Jazda w trudnych warunkach, światła zewnętrzne i holowanie
  // ===========================================================================
  static const OskModule _module11 = OskModule(
    moduleNumber: 11,
    id: 'osk_module_11',
    titlePl: 'Jazda w trudnych warunkach, światła zewnętrzne i holowanie',
    subtitlePl:
        'Kiedy używać świateł dziennych, mijania, drogowych i przeciwmgłowych (< 50 m) oraz zasady holowania',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[16],
    topicKeywordsPl: <String>[
      'światła mijania',
      'światła dzienne',
      'światła drogowe',
      'przeciwmgłowe',
      'mgła',
      'holowanie',
      'linka holownicza',
      'zmniejszona przejrzystość',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m11_s01',
        titlePl: 'Światła do jazdy dziennej a światła mijania (art. 51 PoRD)',
        bodyParagraphsPl: <String>[
          'Kierujący pojazdem jest obowiązany używać świateł mijania podczas jazdy w warunkach normalnej przejrzystości powietrza przez całą dobę.',
          'W czasie od świtu do zmierzchu w warunkach normalnej przejrzystości powietrza zamiast świateł mijania kierujący może używać świateł do jazdy dziennej (DRL).',
          'W nocy, w tunelu oraz w warunkach zmniejszonej przejrzystości powietrza (mgła, ulewny deszcz, śnieżyca, zadymienie) światła do jazdy dziennej są NIEDOZWOLONE — musisz włączyć światła mijania (bo DRL nie oświetlają tyłu pojazdu ani tablicy rejestracyjnej!).',
        ],
        keyRuleHighlightPl:
          'Światła do jazdy dziennej wolno stosować TYLKO od świtu do zmierzchu przy normalnej przejrzystości powietrza (nigdy w deszczu, mgle, nocy ani w tunelu).',
        relatedSignCodes: <String>['D-37'],
        wordTrapWarningPl:
          'Pułapka WORD: Automatyczny tryb „AUTO” często nie włącza świateł mijania w ciągu dnia podczas mgły czy deszczu — kierowca ma obowiązek ręcznie przełączyć światła na mijania!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m11_s02',
        titlePl: 'Światła drogowe („długie”) — używanie i zmiana na mijania',
        bodyParagraphsPl: <String>[
          'W czasie od zmierzchu do świtu na nieoświetlonych drogach zamiast świateł mijania lub łącznie z nimi kierujący może używać świateł drogowych, o ile nie oślepi innych kierujących albo pieszych poruszających się w kolumnie.',
          'Kierujący używający świateł drogowych jest obowiązany przełączyć je na światła mijania w razie zbliżania się: 1) pojazdu nadjeżdżającego z przeciwka (przy czym jeżeli jeden z kierujących wyłączył światła drogowe — drugi jest obowiązany uczynić to samo), 2) pojazdu poprzedzającego (oślepianie przez lusterka), 3) pojazdu szynowego lub komunikacji wodnej, jeżeli istnieje możliwość oślepienia.',
          'Używanie świateł drogowych jest zabronione na drogach oświetlonych (np. w mieście pod latarniami).',
        ],
        keyRuleHighlightPl:
          'Światła drogowe używasz tylko od zmierzchu do świtu na nieoświetlonych drogach; natychmiast zmień na mijania, gdy nadjeżdża pojazd z przeciwka lub jedziesz za innym pojazdem.',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
          'Pułapka WORD: Jeśli kierujący jadący z przeciwka mrugnie światłami lub wyłączy swoje światła drogowe, masz bezwzględny obowiązek przełączyć na światła mijania.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m11_s03',
        titlePl: 'Światła przeciwmgłowe przednie i tylne — limit 50 metrów',
        bodyParagraphsPl: <String>[
          'W warunkach zmniejszonej przejrzystości powietrza spowodowanej mgłą, opadami atmosferycznymi lub innymi przyczynami kierujący jest obowiązany włączyć światła mijania lub przeciwmgłowe przednie albo oba te światła jednocześnie.',
          'Świateł przeciwmgłowych przednich można używać również od zmierzchu do świtu w warunkach normalnej przejrzystości powietrza na drodze krętej, oznaczonej odpowiednimi znakami (np. A-3, A-4 z tabliczką T-5).',
          'Świateł przeciwmgłowych TYLNYCH kierujący może używać WYŁĄCZNIE wtedy, gdy zmniejszona przejrzystość powietrza ogranicza widoczność na odległość mniejszą niż 50 metrów! W razie poprawy widoczności kierujący ma obowiązek niezwłocznie wyłączyć tylne światło przeciwmgłowe.',
        ],
        keyRuleHighlightPl:
          'Tylne światło przeciwmgłowe włączasz TYLKO wtedy, gdy widoczność spadnie poniżej 50 metrów! Po poprawie widoczności natychmiast je wyłącz.',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
          'Pułapka WORD: Jazda z włączonym tylnym światłem przeciwmgłowym przy widoczności powyżej 50 m (np. w lekkim deszczu lub w korku w mieście) jest wykroczeniem, bo oślepia kierowców jadących z tyłu!',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m11_s04',
        titlePl: 'Jazda we mgle, deszczu, śnieżycy i na śliskiej nawierzchni',
        bodyParagraphsPl: <String>[
          'Na śliskiej nawierzchni (A-15) oraz w miejscach występowania oszronienia jezdni (A-32, np. mosty, wiadukty, tereny leśne) droga hamowania wydłuża się wielokrotnie.',
          'Poza obszarem zabudowanym w czasie mgły, podczas wyprzedzania lub omijania, kierujący jest obowiązany dawać krótkotrwałe sygnały dźwiękowe (art. 30 ust. 1 pkt 2 PoRD).',
          'Zasady bezpiecznej jazdy w trudnych warunkach: znacznie zmniejsz prędkość, zwiększ odstęp od poprzedzającego pojazdu, unikaj gwałtownego skręcania kierownicą i hamowania oraz oczyść wszystkie szyby, lusterka, dach i światła ze śniegu oraz lodu przed ruszeniem.',
        ],
        keyRuleHighlightPl:
          'Poza obszarem zabudowanym we mgle podczas wyprzedzania lub omijania dawaj krótkotrwałe sygnały dźwiękowe!',
        relatedSignCodes: <String>['A-15', 'A-32'],
        wordTrapWarningPl:
          'Pułapka WORD: Przed ruszeniem zimą musisz usunąć śnieg nie tylko z przedniej szyby, ale również z dachu, maski, świateł i tablicy rejestracyjnej (art. 66 PoRD — bezpieczeństwo i czytelność oznaczeń).',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m11_s05',
        titlePl: 'Zasady holowania pojazdu — wymogi techniczne i oznakowanie',
        bodyParagraphsPl: <String>[
          'Pojazd holujący musi mieć włączone światła mijania również w okresie dostatecznej widoczności. W pojeździe holowanym znajduje się kierujący posiadający uprawnienia do kierowania tym pojazdem.',
          'Pojazd holowany musi być oznaczony z tyłu po lewej stronie trójkątem ostrzegawczym (lub wysyłać żółte sygnały błyskowe). Podczas holowania NIE WOLNO włączać świateł awaryjnych w pojeździe holowanym (aby sygnalizować skręt kierunkowskazami)!',
          'W pojeździe holowanym na połączeniu giętkim muszą być sprawne OBA układy hamulcowe (roboczy i awaryjny/postojowy) oraz układ kierowniczy. Na połączeniu sztywnym musi być sprawny co najmniej JEDEN układ hamulcowy oraz układ kierowniczy.',
        ],
        keyRuleHighlightPl:
          'Podczas holowania w aucie holowanym NIE włączasz świateł awaryjnych — zakładasz trójkąt ostrzegawczy z tyłu po lewej stronie i używasz kierunkowskazów.',
        relatedSignCodes: <String>['D-9'],
        wordTrapWarningPl:
          'Pułapka WORD: Włączenie świateł awaryjnych podczas holowania jest bardzo częstym błędem kierowców i pewną pułapką na egzaminie WORD!',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m11_s06',
        titlePl: 'Długość holu, prędkości i zakazy holowania',
        bodyParagraphsPl: <String>[
          'Połączenie giętkie (lina holownicza) musi mieć długość od 4 m do 6 m i być wyraźnie oznakowane na przemian pasami białymi i czerwonymi albo zaopatrzone w żółtą lub czerwoną chorągiewkę.',
          'Połączenie sztywne może mieć długość do 3 m (musi wykluczać możliwość zawieszenia lub rozłączenia się podczas jazdy).',
          'Maksymalna prędkość zespołu pojazdów podczas holowania wynosi: 30 km/h w obszarze zabudowanym i 60 km/h poza obszarem zabudowanym. Zabrania się holowania: na autostradzie (poza specjalistyczną pomocą drogową), więcej niż jednego pojazdu, pojazdu z przyczepą oraz pojazdu o niesprawnym układzie kierowniczym lub hamulcowym (wtedy tylko na lawecie/motylu).',
        ],
        keyRuleHighlightPl:
          'Holowanie: lina 4–6 m, sztywny hol do 3 m; maksymalna prędkość 30 km/h w zabudowanym i 60 km/h poza obszarem zabudowanym.',
        relatedSignCodes: <String>['D-42', 'D-43'],
        wordTrapWarningPl:
          'Pułapka WORD: Jeśli w pojeździe z automatyczną skrzynią biegów lub wspomaganiem hamulców/kierownicy nie można uruchomić silnika, sprawdź instrukcję producenta — często holowanie na kołach niszczy skrzynię biegów.',
        minimumReadSeconds: 45,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 12 (2h): Budowa pojazdu, czynności kontrolno-obsługowe pod maską i światła (Zadanie 1 na placu WORD)
  // ===========================================================================
  static const OskModule _module12 = OskModule(
    moduleNumber: 12,
    id: 'osk_module_12',
    titlePl: 'Budowa pojazdu, czynności pod maską i światła (Zadanie 1 WORD)',
    subtitlePl:
        'Przebieg 1. zadania na placu manewrowym WORD: płyny pod maską, klakson, 9 rodzajów świateł, opony i wyposażenie',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[17, 18],
    topicKeywordsPl: <String>[
      'płyn chłodniczy',
      'płyn hamulcowy',
      'olej silnikowy',
      'spryskiwacze',
      'światła stop',
      'kierunkowskazy',
      'bieżnik',
      'opony',
      'sygnał dźwiękowy',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m12_s01',
        titlePl: 'Zadanie 1 na placu manewrowym WORD — zasady ogólne',
        bodyParagraphsPl: <String>[
          'Pierwszym zadaniem praktycznym na egzaminie państwowym w WORD jest sprawdzenie stanu technicznego podstawowych elementów pojazdu odpowiedzialnych bezpośrednio za bezpieczeństwo jazdy.',
          'System losuje dla zdającego 1 element z grupy płynów/sygnału dźwiękowego oraz 1 element z grupy świateł zewnętrznych. Czas na wykonanie całego zadania (wraz z przygotowaniem do jazdy: ustawieniem fotela, zagłówka, lusterek i zapięciem pasów) wynosi maksymalnie 5 minut.',
          'Po sprawdzeniu pod maską musisz prawidłowo zamknąć pokrywę silnika (opuścić ją z kilkunastu centymetrów i upewnić się, że zatrzask złapał).',
        ],
        keyRuleHighlightPl:
          'W Zadaniu 1 na placu WORD losujesz 1 element pod maską (lub klakson) oraz 1 rodzaj świateł — masz maks. 5 minut na całość z ustawieniem fotela i lusterek.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Niedomknięta maska silnika przed ruszeniem na rękaw (Zadanie 2) skutkuje natychmiastowym przerwaniem egzaminu z wynikiem negatywnym!',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m12_s02',
        titlePl: 'Poziom oleju silnikowego i płynu chłodzącego',
        bodyParagraphsPl: <String>[
          'Poziom oleju silnikowego sprawdzamy na równym, płaskim podłożu przy wyłączonym i lekko przestudzonym silniku za pomocą bagnetu (wskaźnika prętowego): wyciągamy bagnet, wycieramy go czystą szmatką, wkładamy do oporu, wyciągamy ponownie i sprawdzamy, czy ślad oleju mieści się między znakami MIN a MAX.',
          'Poziom płynu chłodzącego sprawdzamy w półprzezroczystym zbiorniczku wyrównawczym oznaczonym symbolem termometru/chłodnicy: poziom na zimnym silniku musi znajdować się pomiędzy kreskami MIN a MAX.',
          'NIGDY nie odkręcaj korka zbiorniczka wyrównawczego płynu chłodzącego na gorącym silniku — płyn pod wysokim ciśnieniem może spowodować ciężkie poparzenia!',
        ],
        keyRuleHighlightPl:
          'Olej sprawdzasz bagnetem (wytrzeć -> włożyć -> odczytać między MIN a MAX); płyn chłodzący w zbiorniczku wyrównawczym (nie otwierać na gorącym silniku!).',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Na egzaminie WORD wystarczy wskazać korek wlewu oleju, bagnet oraz wyjaśnić procedurę pomiaru między MIN a MAX — nie wolno chwytać gorących elementów wydechu ani odkręcać korka chłodnicy.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m12_s03',
        titlePl: 'Płyn hamulcowy, płyn do spryskiwaczy i sygnał dźwiękowy',
        bodyParagraphsPl: <String>[
          'Poziom płynu hamulcowego sprawdzamy w zbiorniczku z symbolem koła w nawiasach (często z żółtym/czarnym korkiem na podszybiu przed kierowcą) — prawidłowy poziom mieści się pomiędzy znakami MIN i MAX.',
          'Zbyt niski poziom płynu hamulcowego świadczy najczęściej o znacznym zużyciu klocków hamulcowych lub niebezpiecznym wycieku w układzie hamulcowym — w takim przypadku nie wolno kontynuować jazdy.',
          'Poziom płynu do spryskiwaczy sprawdzamy wzrokowo w zbiorniczku z symbolem przedniej szyby i fontanny (często niebieski korek — zbiorniczek ma być po prostu napełniony, by umożliwić oczyszczanie szyby). Sygnał dźwiękowy (klakson) sprawdzamy przez krótkie naciśnięcie środka kierownicy (w większości aut działa także bez zapłonu lub na włączonym zapłonie).',
        ],
        keyRuleHighlightPl:
          'Płyn hamulcowy (MIN–MAX) odpowiada bezpośrednio za skuteczność hamulców; jego nagły ubytek oznacza nieszczelność układu lub zużycie klocków.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Nie pomyl zbiorniczka płynu do spryskiwaczy (niebieski korek z symbolem szyby) ze zbiorniczkiem płynu chłodzącego lub płynu hamulcowego!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m12_s04',
        titlePl: 'Sprawdzenie wszystkich 9 rodzajów świateł zewnętrznych',
        bodyParagraphsPl: <String>[
          'W ramach Zadania 1 egzaminator może wylosować dowolny z 9 rodzajów świateł zewnętrznych: 1) światła pozycyjne (przód i tył), 2) światła mijania (asymetryczne — prawa strona świeci dalej), 3) światła drogowe (niebieska kontrolka na desce), 4) kierunkowskazy (lewy i prawy, także na błotnikach/lusterkach), 5) światła awaryjne.',
          'Kolejne światła (wymagające włączonego zapłonu lub biegu wstecznego): 6) światło hamowania „STOP” (egzaminator staje z tyłu lub sprawdzasz w szybie/prosisz o pomoc), 7) światło cofania (białe światło z tyłu po wrzuceniu biegu wstecznego R na włączonym zapłonie), 8) oświetlenie tylnej tablicy rejestracyjnej (włącza się razem ze światłami pozycyjnymi/mijania), 9) światło przeciwmgłowe tylne (pomarańczowa kontrolka; wymaga włączonych świateł mijania lub przednich przeciwmgłowych).',
          'Uwaga praktyczna: po sprawdzeniu wylosowanego światła pamiętaj o jego wyłączeniu (szczególnie przeciwmgłowego tylnego i drogowych) przed wyjazdem z placu!',
        ],
        keyRuleHighlightPl:
          'Na placu WORD musisz umieć włączyć i wskazać wszystkie 9 rodzajów świateł: pozycyjne, mijania, drogowe, kierunkowskazy, awaryjne, STOP, cofania, tablicy rejestracyjnej oraz przeciwmgłowe tylne.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Światła STOP oraz światło cofania w większości aut egzaminacyjnych wymagają włączonego zapłonu (przekręconego kluczyka w pozycję ON bez uruchamiania silnika).',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m12_s05',
        titlePl: 'Opony (min. 1,6 mm bieżnika), koła i układ hamulcowy',
        bodyParagraphsPl: <String>[
          'Minimalna dopuszczalna głębokość rzeźby bieżnika opony w samochodzie osobowym w Polsce wynosi 1,6 mm (oznaczona na oponie wskaźnikiem zużycia TWI w rowkach bieżnika). Dla opon zimowych zaleca się wymianę już przy ok. 4 mm.',
          'Na jednej osi pojazdu (lewe i prawe koło) muszą być zamontowane opony tej samej konstrukcji i rzeźby bieżnika. Opona nie może mieć pęknięć odsłaniających osnowę ani wybrzuszeń („guzów”).',
          'Prawidłowe ciśnienie w oponach (zgodne z tabliczką na słupku B lub klapce wlewu paliwa) wpływa na przyczepność, drogę hamowania i zużycie paliwa.',
        ],
        keyRuleHighlightPl:
          'Minimalna dopuszczalna głębokość bieżnika opony w Polsce to 1,6 mm (wskaźnik TWI).',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: 1,6 mm to minimum PRAWNE — w pytaniach o zalecaną minimalną głębokość bieżnika dla opony zimowej lub bezpieczne odprowadzanie wody podczas deszczu podaje się zwykle 3–4 mm.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m12_s06',
        titlePl: 'Obowiązkowe wyposażenie pojazdu i dokumenty',
        bodyParagraphsPl: <String>[
          'Zgodnie z Rozporządzeniem w sprawie warunków technicznych pojazdów, każdy samochód osobowy (kat. B) w Polsce musi być obowiązkowo wyposażony w dwa elementy: 1) gaśnicę typu ABC (min. 1 kg środka gaśniczego) umieszczoną w miejscu łatwo dostępnym oraz 2) trójkąt ostrzegawczy z homologacją.',
          'Apteczka pierwszej pomocy oraz kamizelka odblaskowa nie są w Polsce obowiązkowe w prywatnym samochodzie osobowym (są obowiązkowe w taksówkach, autobusach, samochodach nauki jazdy i ciężarowych przewożących osoby), ale są absolutnie niezbędne dla bezpieczeństwa — i często wymagane za granicą!',
          'Gaśnica musi być poddawana okresowej kontroli/legalizacji zgodnie z zaleceniami producenta (zwykle co rok), natomiast tablica rejestracyjna musi być czytelna i oświetlona.',
        ],
        keyRuleHighlightPl:
          'Obowiązkowe wyposażenie prywatnego auta osobowego w Polsce: sprawna gaśnica (ABC) w łatwo dostępnym miejscu + homologowany trójkąt ostrzegawczy.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: W pytaniu „Czy prywatny samochód osobowy w Polsce musi być obowiązkowo wyposażony w apteczkę?” prawidłowa odpowiedź brzmi NIE (choć jest wysoce zalecana).',
        minimumReadSeconds: 45,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 13 (2h): Pierwsza pomoc przedmedyczna i algorytm RKO (BLS)
  // ===========================================================================
  static const OskModule _module13 = OskModule(
    moduleNumber: 13,
    id: 'osk_module_13',
    titlePl: 'Pierwsza pomoc przedmedyczna i algorytm RKO (BLS)',
    subtitlePl:
        'Bezpieczeństwo ratownika, 112/999, ocena oddechu 10 s, RKO 30:2 (5–6 cm, 100–120/min), pozycja bezpieczna i krwotoki',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[19],
    topicKeywordsPl: <String>[
      'pierwsza pomoc',
      'rko',
      'oddech',
      'uciśnięcia',
      'pozycja bezpieczna',
      'krwotok',
      'opatrunek',
      '112',
      'nieprzytomny',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m13_s01',
        titlePl: 'Bezpieczeństwo ratownika i wezwanie pomocy (112 / 999)',
        bodyParagraphsPl: <String>[
          'Najważniejszą zasadą pierwszej pomocy jest bezpieczeństwo własne ratownika: zatrzymaj swoje auto w bezpiecznym miejscu (przed miejscem zdarzenia, by osłonić teren), włącz światła awaryjne, załóż kamizelkę odblaskową, ustaw trójkąt ostrzegawczy i wyłącz zapłon w uszkodzonym pojeździe.',
          'Przed dotknięciem rannego załóż jednorazowe rękawiczki ochronne (chronisz siebie przed zakażeniem krwią).',
          'Numery alarmowe: 112 (europejski numer alarmowy) lub 999 (Państwowe Ratownictwo Medyczne). Zgłoszenie powinno zawierać: dokładne miejsce zdarzenia (km drogi/miejscowość/ulica), co się stało, liczbę i stan poszkodowanych oraz dane zgłaszającego. NIGDY nie rozłączaj się pierwszy przed dyspozytorem!',
        ],
        keyRuleHighlightPl:
          'Kolejność ratownika: 1. Bezpieczeństwo własne i zabezpieczenie miejsca -> 2. Ocena stanu poszkodowanego -> 3. Wezwanie 112/999 (nie rozłączaj się pierwszy!).',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Zanim zaczniesz reanimować poszkodowanego na środku jezdni, upewnij się, że ruch został bezpiecznie zatrzymany/oznaczony — martwy ratownik nikomu nie pomoże.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m13_s02',
        titlePl: 'Ocena przytomności i oddechu przez 10 sekund (wzrok–słuch–czucie)',
        bodyParagraphsPl: <String>[
          'Aby sprawdzić przytomność, podejdź do poszkodowanego, głośno zapytaj („Halo, czy mnie słyszysz? Co się stało?”) i delikatnie potrząśnij za oba barki.',
          'Jeśli nie reaguje, głośno wołaj o pomoc w pobliżu, połóż poszkodowanego na plecach na twardym podłożu i udrożnij drogi oddechowe rękoczynem czoło–żuchwa (jedna ręka na czole, dwa palce drugiej ręki na kostnej części żuchwy, odchylając głowę do tyłu).',
          'Pochyl się nad twarzą poszkodowanego i przez dokładnie 10 sekund oceniaj oddech metodą WZROK – SŁUCH – CZUCIE (obserwuj ruchy klatki piersiowej, nasłuchuj szmeru oddechowego, wyczuwaj ruch powietrza na policzku). W ciągu 10 s powinny wystąpić co najmniej 2 prawidłowe oddechy. Pojedyncze, głośne westchnienia (oddech agonalny) traktujemy jako BRAK ODDECHU!',
        ],
        keyRuleHighlightPl:
          'Oddech sprawdzasz przez 10 sekund metodą wzrok–słuch–czucie po udrożnieniu dróg oddechowych; oddech agonalny = zatrzymanie krążenia (rozpocznij RKO!).',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Wytyczne Europejskiej Rady Resuscytacji (ERC) NIE nakazują już szukania tętna na tętnicy szyjnej przez laików — brak przytomności + brak prawidłowego oddechu przez 10 s oznacza natychmiastowe rozpoczęcie RKO.',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m13_s03',
        titlePl: 'Algorytm RKO (BLS) u dorosłych: 30 uciśnięć : 2 oddechy',
        bodyParagraphsPl: <String>[
          'Jeżeli nieprzytomny dorosły nie oddycha prawidłowo, wezwij pogotowie (112/999) i poproś inną osobę o przyniesienie defibrylatora AED, a sam natychmiast rozpocznij resuscytację krążeniowo-oddechową (RKO).',
          'Uciśnięcia klatki piersiowej: ułóż splot dłoni na środku klatki piersiowej (dolna połowa mostka), wyprostuj ramiona w łokciach i wykonuj 30 uciśnięć na głębokość 5–6 cm (nie głębiej niż 6 cm) w tempie 100–120 uciśnięć na minutę, każdorazowo pozwalając klatce piersiowej na pełny powrót (relaksację).',
          'Po 30 uciśnięciach udrożnij drogi oddechowe, zaciśnij skrzydełka nosa i wykonaj 2 oddechy ratownicze (po ok. 1 s każdy, obserwując uniesienie klatki piersiowej). Jeśli nie możesz/nie chcesz wykonywać oddechów (brak maseczki, krew na twarzy), wykonuj nieprzerwane uciśnięcia klatki piersiowej 100–120/min!',
        ],
        keyRuleHighlightPl:
          'Algorytm RKO dorosłego: 30 uciśnięć (głębokość 5–6 cm, tempo 100–120/min) : 2 oddechy ratownicze.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Zbyt wolne lub zbyt płytkie uciskanie klatki piersiowej nie zapewnia przepływu krwi do mózgu — pamiętaj dokładne liczby: 30:2, głębokość 5–6 cm, tempo 100–120/min.',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m13_s04',
        titlePl: 'RKO u dzieci (5 wdechów wstępnych) oraz kiedy przerwać RKO',
        bodyParagraphsPl: <String>[
          'U dzieci i niemowląt przyczyną zatrzymania krążenia jest najczęściej niedotlenienie, dlatego resuscytację u dziecka rozpoczynamy od 5 wdechów wstępnych (ratowniczych), a następnie prowadzimy ją w schemacie 30 uciśnięć : 2 oddechy (ratownicy przeszkoleni 15:2).',
          'Głębokość uciśnięć u dziecka powinna wynosić ok. 1/3 wymiaru przednio-tylnego klatki piersiowej (ok. 5 cm u starszego dziecka jedną lub dwiema rękami, ok. 4 cm u niemowlęcia dwoma palcami).',
          'Resuscytację prowadzimy bez przerwy aż do momentu: 1) przejęcia poszkodowanego przez zespół ratownictwa medycznego, 2) powrotu prawidłowego oddechu i oznak życia u poszkodowanego lub 3) całkowitego wyczerpania fizycznego ratownika albo pojawienia się bezpośredniego zagrożenia życia ratownika.',
        ],
        keyRuleHighlightPl:
          'U dzieci RKO rozpoczynasz od 5 oddechów ratowniczych (wstępnych); resuscytację przerywasz wyłącznie po przyjeździe karetki, powrocie oddechu lub wyczerpaniu sił.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Jeśli jesteś sam z nieprzytomnym nieoddychającym dzieckiem, najpierw wykonaj 5 wdechów wstępnych i prowadź RKO przez 1 minutę, zanim odejdziesz lub zadzwonisz na 112 (chyba że masz telefon pod ręką na głośnomówiącym).',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m13_s05',
        titlePl: 'Pozycja bezpieczna ustalona i ewakuacja z pojazdu (chwyt Rauteka)',
        bodyParagraphsPl: <String>[
          'Pozycję bezpieczną (boczną ustaloną) stosujemy wyłącznie u poszkodowanego, który jest NIEPRZYTOMNY, ale ODDYCHA PRAWIDŁOWO i nie ma u niego podejrzenia urazu kręgosłupa. Pozycja ta zapobiega zapadaniu się języka i zachłyśnięciu wymiocinami lub krwią.',
          'Jeśli poszkodowany znajduje się w rozbitym aucie i ma zachowany oddech oraz jest przytomny (lub bez zagrożenia życia), NIE wyciągamy go z pojazdu przed przyjazdem straży pożarnej i karetki, aby nie pogłębić urazu kręgosłupa.',
          'Natychmiastowa ewakuacja z pojazdu (chwytem Rauteka — wsunięcie rąk pod pachy poszkodowanego i uchwycenie za jego zdrowe przedramię) jest konieczna TYLKO w razie bezpośredniego zagrożenia życia (pożar, dym, wyciek paliwa, zagrożenie na torach) lub konieczności prowadzenia RKO poza autem.',
        ],
        keyRuleHighlightPl:
          'Pozycja bezpieczna = nieprzytomny, ale prawidłowo oddycha; poszkodowanego wyciągamy z auta chwytem Rauteka tylko przy bezpośrednim zagrożeniu życia lub do RKO.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Zranionego motocyklisty lub kierowcy bez bezpośredniego zagrożenia życia nie wolno na siłę wyciągać z samochodu — zabezpiecz głowę i czekaj na służby!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m13_s06',
        titlePl: 'Zdejmowanie kasku motocykliście oraz tamowanie krwotoków',
        bodyParagraphsPl: <String>[
          'Kask motocykliście zdejmujemy WYŁĄCZNIE wtedy, gdy poszkodowany jest nieprzytomny i nie oddycha (lub wymiotuje/ma niedrożne drogi oddechowe i brak dostępu do ust). Jeśli poszkodowany jest przytomny i oddycha — zostawiamy kask na głowie (można jedynie otworzyć szybkę/wizjer).',
          'Zdejmowanie kasku najlepiej wykonywać w dwie osoby: jedna stabilizuje głowę i szyję poszkodowanego od dołu, a druga delikatnie zsuwa kask ku górze i tyłowi.',
          'Tamowanie silnego krwotoku: nałóż jałowy opatrunek bezpośrednio na ranę i mocno uciskaj; jeśli krwotok dotyczy kończyny bez złamania, unieś ją powyżej poziomu serca. Gdy pierwsza warstwa opatrunku przesiąknie krwią, NIGDY jej nie zdejmuj — dokładaj kolejne warstwy i zaciśnij bandaż.',
        ],
        keyRuleHighlightPl:
          'Kask zdejmujesz motocykliście TYLKO przy braku oddechu lub niedrożności dróg oddechowych; przesiąkniętych krwią opatrunków nigdy nie zrywasz — dokładasz kolejne!',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Opaska uciskowa (staza taktyczna) to ostateczność stosowana tylko przy krwotokach zagrażających życiu z kończyn (np. amputacja), gdy ucisk bezpośredni nie wystarcza.',
        minimumReadSeconds: 45,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 14 (2h): Technika kierowania, fizyka jazdy (ABS/ESP) i Eco-Driving
  // ===========================================================================
  static const OskModule _module14 = OskModule(
    moduleNumber: 14,
    id: 'osk_module_14',
    titlePl: 'Technika kierowania, fizyka jazdy (ABS/ESP) i Eco-Driving',
    subtitlePl:
        'Hamowanie z ABS, podsterowność vs nadsterowność, aquaplaning, martwe pole i hamowanie silnikiem (0,0 l/100 km)',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[20],
    topicKeywordsPl: <String>[
      'abs',
      'esp',
      'podsterowność',
      'nadsterowność',
      'aquaplaning',
      'martwe pole',
      'hamowanie silnikiem',
      'eco-driving',
      'poślizg',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m14_s01',
        titlePl: 'Pozycja za kierownicą, lusterka i martwe pole',
        bodyParagraphsPl: <String>[
          'Prawidłowa pozycja za kierownicą: oparcie niemal pionowe, odległość fotela dobrana tak, aby po wciśnięciu sprzęgła do końca noga była lekko ugięta w kolanie; nadgarstki powinny swobodnie opierać się na górnej krawędzi koła kierownicy bez odrywania łopatek od oparcia.',
          'Zagłówek ustawiamy tak, aby jego górna krawędź była na wysokości czubka głowy (chroni kręgosłup szyjny przy uderzeniu w tył). Ręce trzymamy w pozycji „za piętnaście trzecia” (lub „za dziesięć druga”).',
          'Nawet najlepiej ustawione lusterka boczne nie obejmują całej przestrzeni obok samochodu — obszar niewidoczny w lusterkach to tzw. MARTWE POLE. Przed każdą zmianą pasa ruchu lub skrętem należy zerknąć przez ramię (kontrola martwego pola).',
        ],
        keyRuleHighlightPl:
          'Przed zmianą pasa ruchu zawsze spójrz w lusterko, włącz kierunkowskaz i skontroluj MARTWE POLE szybkim spojrzeniem przez ramię.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Zbyt dalekie odsunięcie fotela uniemożliwia pełne wciśnięcie hamulca podczas sytuacji awaryjnej i pogarsza kontrolę nad kierownicą przy poślizgu.',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m14_s02',
        titlePl: 'Hamowanie awaryjne z systemem ABS',
        bodyParagraphsPl: <String>[
          'System ABS (Anti-lock Braking System) zapobiega zablokowaniu się kół podczas gwałtownego hamowania. Jego głównym zadaniem jest ZACHOWANIE STEROWNOŚCI pojazdu (możliwość ominięcia przeszkody przy wciśniętym hamulcu), a nie bezwzględne skrócenie drogi hamowania na każdej nawierzchni (np. na sypkim śniegu lub żwirze droga hamowania z ABS może być nieco dłuższa).',
          'Podczas hamowania awaryjnego w samochodzie wyposażonym w ABS należy wcisnąć pedał hamulca oraz pedał sprzęgła jednocześnie DO OPORU i utrzymać nacisk aż do zatrzymania lub ominięcia przeszkody.',
          'Charakterystyczne pulsowanie (drganie) pedału hamulca i stukot oznaczają prawidłową pracę systemu ABS — w żadnym wypadku NIE WOLNO wtedy odpuszczać hamulca ani „pompować” pedałem!',
        ],
        keyRuleHighlightPl:
          'Z systemem ABS podczas hamowania awaryjnego wciskasz hamulec i sprzęgło do oporu i NIE puszczasz mimo drgań pedału — zachowujesz wtedy sterowność.',
        relatedSignCodes: <String>['A-15'],
        wordTrapWarningPl:
          'Pułapka WORD: Na egzaminie często pada pytanie, czy ABS zawsze skraca drogę hamowania — odpowiedź brzmi NIE (na sypkim śniegu/piasku koło zablokowane tworzy klin i może zatrzymać auto szybciej, ale tracisz sterowność).',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m14_s03',
        titlePl: 'Systemy ESP (ESC), ASR i asystent hamowania BAS',
        bodyParagraphsPl: <String>[
          'System ESP / ESC (Electronic Stability Program / Control) to elektroniczny układ stabilizacji toru jazdy — koryguje podsterowność i nadsterowność poprzez przyhamowanie odpowiedniego pojedynczego koła oraz redukcję mocy silnika.',
          'System ASR / TCS (kontrola trakcji) zapobiega buksowaniu (poślizgowi) kół napędowych podczas ruszania i przyspieszania na śliskiej nawierzchni.',
          'System BAS (Brake Assist System) rozpoznaje gwałtowne naciśnięcie pedału hamulca i automatycznie zwiększa ciśnienie w układzie do maksimum, skracając czas reakcji kierowcy. Pamiętaj jednak: żaden system elektroniczny nie potrafi oszukać praw fizyki przy nadmiernej prędkości!',
        ],
        keyRuleHighlightPl:
          'ESP stabilizuje tor jazdy w poślizgu bocznym, ASR zapobiega poślizgowi kół przy ruszaniu, a BAS wspiera maksymalną siłę hamowania awaryjnego.',
        relatedSignCodes: <String>['A-15'],
        wordTrapWarningPl:
          'Pułapka WORD: Migająca pomarańczowa kontrolka samochodu ze śladami poślizgu na desce rozdzielczej oznacza, że system ESP/ASR właśnie aktywnie interweniuje (jest bardzo ślisko — natychmiast zwolnij!).',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m14_s04',
        titlePl: 'Podsterowność vs nadsterowność — jak opanować poślizg',
        bodyParagraphsPl: <String>[
          'Podsterowność (charakterystyczna dla aut z napędem na przednią oś): na zakręcie przednie koła tracą przyczepność i przód samochodu „wyjeżdża” na zewnątrz łuku mimo skręconej kierownicy. Reakcja: zdejmij nogę z gazu, wciśnij sprzęgło i delikatnie zmniejsz kąt skrętu kierownicy (nie pogłębiaj skrętu!), aby odzyskać przyczepność.',
          'Nadsterowność (częsta w autach z napędem na tył lub przy gwałtownym ujęciu gazu na łuku): tylne koła tracą przyczepność i tył pojazdu „zarzuca” na zewnątrz zakrętu. Reakcja: załóż kontrę kierownicą (skręć w stronę, w którą ucieka tył auta), nie hamuj gwałtownie!',
          'Najlepszą metodą na poślizg jest właściwy dobór prędkości PRZED wejściem w zakręt.',
        ],
        keyRuleHighlightPl:
          'Podsterowność = przód ucieka na zewnątrz (odejmij gaz, lekko wyprostuj koła); Nadsterowność = tył zarzuca (szybka kontra kierownicą w stronę poślizgu).',
        relatedSignCodes: <String>['A-15'],
        wordTrapWarningPl:
          'Pułapka WORD: W poślizgu podsterownym instynktowne dokręcenie kierownicy jeszcze mocniej w zakręt tylko POGARSZA poślizg — koła muszą odzyskać przyczepność przez zmniejszenie prędkości i delikatne wyprostowanie.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m14_s05',
        titlePl: 'Zjawisko aquaplaningu (poduszki wodnej)',
        bodyParagraphsPl: <String>[
          'Aquaplaning (akwaplanacja) to zjawisko utraty przyczepności kół na mokrej nawierzchni spowodowane powstaniem klina (poduszki) wodnego między bieżnikiem opony a nawierzchnią drogi.',
          'Ryzyko aquaplaningu rośnie drastycznie wraz ze wzrostem prędkości, głębokością kałuży/kolein oraz zużyciem bieżnika opony (gdy rowki nie nadążają z odprowadzaniem wody).',
          'Właściwe postępowanie w razie aquaplaningu: NIE hamuj gwałtownie i NIE wykonuj gwałtownych ruchów kierownicą! Zdejmij nogę z pedału przyspieszenia, wciśnij sprzęgło i trzymaj kierownicę prosto, aż koła opadną i odzyskają kontakt z asfaltem.',
        ],
        keyRuleHighlightPl:
          'Podczas aquaplaningu zdejmij nogę z gazu, wciśnij sprzęgło, trzymaj kierownicę stabilnie i NIE hamuj gwałtownie!',
        relatedSignCodes: <String>['A-15'],
        wordTrapWarningPl:
          'Pułapka WORD: Podczas aquaplaningu auto jest jak łódź na wodzie — wciśnięcie hamulca lub skręcenie kół sprawi, że w chwili odzyskania przyczepności samochód gwałtownie wyrzuci z drogi.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m14_s06',
        titlePl: 'Eco-Driving — hamowanie silnikiem i ekonomiczna jazda',
        bodyParagraphsPl: <String>[
          'Eco-Driving to styl jazdy pozwalający zmniejszyć zużycie paliwa o 10–25% oraz ograniczyć emisję spalin i zużycie podzespołów (hamulców, opon).',
          'Kluczowa zasada: hamowanie silnikiem (zdjęcie nogi z gazu bez wciskania sprzęgła na włączonym biegu przy dojeżdżaniu do świateł lub na zjazdach) powoduje, że we współczesnych silnikach z wtryskiem elektronicznym zużycie paliwa wynosi dokładnie 0,0 l/100 km!',
          'Zasady zmiany biegów i eksploatacji: w silnikach benzynowych zmieniaj bieg na wyższy przy ok. 2000–2500 obr./min (w dieslu ok. 1800–2200 obr./min), nie rozgrzewaj silnika na postoju przed jazdą, utrzymuj właściwe ciśnienie w oponach, unikaj zbędnego obciążenia oraz zdemontuj pusty bagażnik dachowy.',
        ],
        keyRuleHighlightPl:
          'Hamowanie silnikiem (jazda na biegu bez gazu) = 0,0 l/100 km zużycia paliwa! Jazda na „luzie” (jałowym biegu) zużywa paliwo i pozbawia kontroli nad napędem.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Zjeżdżanie ze wzniesienia na biegu jałowym („luzie”) jest NIEEKONOMICZNE (silnik pobiera paliwo na podtrzymanie obrotów) i NIEBEZPIECZNE (przegrzewa hamulce i pozbawia auto napędu).',
        minimumReadSeconds: 45,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 15 (2h): Obowiązki kierowcy, dokumenty, badania techniczne, alkohol i punkty karne
  // ===========================================================================
  static const OskModule _module15 = OskModule(
    moduleNumber: 15,
    id: 'osk_module_15',
    titlePl: 'Obowiązki kierowcy, dokumenty, badania techniczne, alkohol i punkty karne',
    subtitlePl:
        'Progi 0,2‰ i 0,5‰, okresy badań (3->2->1), OC, młody kierowca (20 pkt vs 24 pkt) i zatrzymanie prawa jazdy',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[21],
    topicKeywordsPl: <String>[
      'prawo jazdy',
      'dowód rejestracyjny',
      'badanie techniczne',
      'polisa oc',
      'alkohol',
      'promil',
      'punkty karne',
      'zatrzymanie prawa jazdy',
      'cepik',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m15_s01',
        titlePl: 'Dokumenty kierowcy i pojazdu w Polsce oraz za granicą',
        bodyParagraphsPl: <String>[
          'Na terytorium Polski kierujący pojazdem zarejestrowanym w kraju nie ma obowiązku posiadania przy sobie fizycznego dokumentu prawa jazdy, dowodu rejestracyjnego ani potwierdzenia polisy OC — służby kontrolne weryfikują uprawnienia oraz dane pojazdu bezpośrednio w systemie CEPiK.',
          'Wyjątki: za granicą (poza Polską) masz obowiązek mieć przy sobie oryginały prawa jazdy, dowodu rejestracyjnego oraz polisy OC (i w wybranych krajach Zieloną Kartę). Dodatkowo w Polsce musisz mieć przy sobie dokument tożsamości lub aplikację mObywatel do weryfikacji tożsamości, a kierowcy z zagranicznym prawem jazdy muszą je wozić ze sobą.',
          'Właściciel pojazdu ma obowiązek zgłosić nabycie/zbycie lub rejestrację pojazdu w ustawowym terminie w wydziale komunikacji.',
        ],
        keyRuleHighlightPl:
          'W Polsce nie musisz wozić fizycznego prawa jazdy, dowodu rejestracyjnego ani polisy OC (CEPiK), ale za granicą wszystkie dokumenty są obowiązkowe.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Brak obowiązku wożenia fizycznego blankietu prawa jazdy w Polsce dotyczy wyłącznie osób, które faktycznie POSIADAJĄ uprawnienia w systemie CEPiK — jazda bez zdobytego prawa jazdy jest surowo karana!',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m15_s02',
        titlePl: 'Obowiązkowe ubezpieczenie OC i postępowanie przy kolizji/wypadku',
        bodyParagraphsPl: <String>[
          'Każdy pojazd mechaniczny zarejestrowany w Polsce musi posiadać ważne ubezpieczenie odpowiedzialności cywilnej (OC), które pokrywa szkody wyrządzone osobom trzecim (na osobie i mieniu). Brak ciągłości OC nawet przez 1 dzień skutkuje wysoką karą finansową nakładaną przez Ubezpieczeniowy Fundusz Gwarancyjny (UFG).',
          'W razie kolizji drogowej (brak rannych i zabitych) kierujący muszą niezwłocznie usunąć pojazdy z miejsca zdarzenia, aby nie tamować ruchu, a jeśli strony są zgodne — mogą spisać wspólne oświadczenie o zdarzeniu drogowym bez wzywania Policji.',
          'W razie wypadku drogowego (są ranni lub zabici) lub gdy istnieje podejrzenie nietrzeźwości albo braku OC u uczestnika: bezwzględnie NIE przestawiaj pojazdów, zabezpiecz miejsce, udziel pierwszej pomocy i wezwij Policję oraz Pogotowie Ratunkowe!',
        ],
        keyRuleHighlightPl:
          'Ubezpieczenie OC musi zachowywać ciągłość bez ani jednego dnia przerwy; w wypadku z rannymi NIE przestawiasz pojazdów i wzywasz Policję.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Polisa OC NIE chroni Twojego własnego uszkodzonego samochodu, jeśli to Ty byłeś sprawcą kolizji — od tego służy dobrowolne ubezpieczenie Autocasco (AC).',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m15_s03',
        titlePl: 'Okresowe badania techniczne pojazdu (3 -> 2 -> co 1 rok)',
        bodyParagraphsPl: <String>[
          'Nowy samochód osobowy (kat. B) przechodzi pierwsze okresowe badanie techniczne przed upływem 3 lat od dnia pierwszej rejestracji.',
          'Drugie badanie techniczne przeprowadza się przed upływem 2 lat od dnia wykonania pierwszego badania, a każde kolejne badanie techniczne — co 1 rok (schemat 3 -> 2 -> 1).',
          'Wyjątki wymagające corocznego badania technicznego (co 1 rok od samego początku, nawet w nowym aucie): pojazdy wyposażone w instalację gazową (LPG/CNG), taksówki, pojazdy do nauki jazdy (OSK), pojazdy uprzywilejowane oraz pojazdy konstrukcyjnie przystosowane do przewozu 5–9 osób wykorzystywane zarobkowo.',
        ],
        keyRuleHighlightPl:
          'Badania techniczne nowego auta osobowego: po 3 latach -> po 2 latach -> co 1 rok. Auto z instalacją gazową (LPG) = co 1 rok od początku!',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Nawet zupełnie nowy samochód wyjeżdżający z salonu z fabryczną instalacją LPG musi przechodzić badanie techniczne co 1 rok, a nie po 3 latach!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m15_s04',
        titlePl: 'Alkohol we krwi: 0,2‰ – 0,5‰ (wykroczenie) vs > 0,5‰ (przestępstwo)',
        bodyParagraphsPl: <String>[
          'Stan po użyciu alkoholu (WYKROCZENIE): stężenie alkoholu we krwi wynosi od 0,2‰ do 0,5‰ włącznie (lub od 0,10 mg do 0,25 mg alkoholu w 1 dm³ wydychanego powietrza). Grozi za to grzywna lub areszt, 15 punktów karnych oraz sądowy zakaz prowadzenia pojazdów od 6 miesięcy do 3 lat.',
          'Stan nietrzeźwości (PRZESTĘPSTWO z art. 178a Kodeksu karnego): stężenie alkoholu we krwi przekracza 0,5‰ (powyżej 0,5‰ lub > 0,25 mg/dm³ w wydychanym powietrzu). Grozi za to kara pozbawienia wolności do 3 lat, zakaz prowadzenia pojazdów na min. 3 lata oraz obowiązkowe świadczenie pieniężne min. 5000 zł na Fundusz Pomocy Pokrzywdzonym.',
          'Przy stężeniu co najmniej 1,5‰ we krwi (lub w razie wypadku >= 1,0‰ albo recydywy) sąd orzeka przepadek pojazdu mechanicznego (lub jego równowartości).',
        ],
        keyRuleHighlightPl:
          '0,2‰–0,5‰ = stan po użyciu alkoholu (wykroczenie); powyżej 0,5‰ = stan nietrzeźwości (przestępstwo!). Prowadzenie po środkach odurzających jest traktowane jak nietrzeźwość.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Dokładnie 0,5‰ (0,25 mg/dm³) to jeszcze stan po użyciu alkoholu (wykroczenie); przestępstwo zaczyna się POWYŻEJ 0,5‰ (np. 0,51‰)!',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m15_s05',
        titlePl: 'Punkty karne: 20 pkt dla młodego kierowcy vs 24 pkt',
        bodyParagraphsPl: <String>[
          'Limit punktów karnych dla młodego kierowcy — czyli osoby, która uzyskała prawo jazdy kategorii B po raz pierwszy i nie upłynął jeszcze 1 rok od dnia wydania dokumentu — wynosi 20 punktów karnych. Przekroczenie 20 punktów skutkuje decyzją o cofnięciu uprawnień (trzeba zdać kurs i egzamin od nowa!).',
          'Dla pozostałych kierowców (posiadających prawo jazdy powyżej 1 roku) limit wynosi 24 punkty karne. Przekroczenie 24 punktów skutkuje skierowaniem na kontrolne sprawdzenie kwalifikacji (egzamin państwowy) oraz badanie psychologiczne.',
          'Punkty karne za naruszenia przepisów ruchu drogowego kasują się po upływie 1 roku od dnia uiszczenia grzywny (zapłaty mandatu). Młody kierowca w pierwszym roku NIE może zredukować punktów kursem reedukacyjnym w WORD.',
        ],
        keyRuleHighlightPl:
          'Limit punktów karnych: 20 pkt dla młodego kierowcy w pierwszym roku (cofnięcie uprawnień!), 24 pkt dla pozostałych kierowców.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
          'Pułapka WORD: Roczny bieg przedawnienia punktów karnych liczy się od daty OPŁACENIA mandatu (uiszczenia grzywny), a nie od dnia popełnienia wykroczenia!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m15_s06',
        titlePl: 'Zatrzymanie prawa jazdy za prędkość (+50 km/h) i przewóz dzieci',
        bodyParagraphsPl: <String>[
          'Policjant zatrzymuje prawo jazdy za pokwitowaniem na okres 3 miesięcy, jeżeli kierujący przekroczył dopuszczalną prędkość o więcej niż 50 km/h na obszarze zabudowanym (D-42) lub przewoził osoby w liczbie przekraczającej liczbę miejsc określoną w dowodzie rejestracyjnym o więcej niż 2 osoby.',
          'Jazda w okresie 3-miesięcznego zatrzymania prawa jazdy skutkuje przedłużeniem zakazu do 6 miesięcy, a kolejne złamanie zakazu — cofnięciem uprawnień.',
          'Dziecko o wzroście poniżej 150 cm przewozi się w foteliku bezpieczeństwa lub innym urządzeniu podtrzymującym (wyjątek: m.in. na tylnym siedzeniu dziecko o wzroście min. 135 cm, jeśli ze względu na wagę/wzrost nie mieści się w foteliku, lub trzecie dziecko między dwoma fotelikami od 3 lat wzwyż).',
        ],
        keyRuleHighlightPl:
          'Przekroczenie prędkości o ponad 50 km/h w obszarze zabudowanym = zatrzymanie prawa jazdy na 3 miesiące.',
        relatedSignCodes: <String>['D-42', 'B-33'],
        wordTrapWarningPl:
          'Pułapka WORD: Przewożenie dziecka w foteliku tyłem do kierunku jazdy na przednim siedzeniu jest ZABRONIONE, jeżeli poduszka powietrzna pasażera jest aktywna (musi zostać wyłączona!).',
        minimumReadSeconds: 45,
      ),
    ],
  );
}
