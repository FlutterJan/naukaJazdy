import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Blok III Kursu Teoretycznego OSK (Moduły 15–19, łącznie 5 godzin lekcyjnych):
/// Uczestnicy ruchu, przejazdy kolejowe i tramwaje, drogi szybkiego ruchu, światła oraz przewozy.
abstract final class OskModulesBlock3ParticipantsConditions {
  static const int expectedModulesCount = 5;
  static const int expectedTotalLegalHours = 5;

  static const List<OskModule> modules = <OskModule>[
    _module15,
    _module16,
    _module17,
    _module18,
    _module19,
  ];

  static const OskModule _module15 = OskModule(
    moduleNumber: 15,
    id: 'osk_module_15',
    titlePl: 'Piesi, rowerzyści, hulajnogi elektryczne, UTO i UWR',
    subtitlePl:
        'Pierwszeństwo na przejściach (D-6), pułapka tramwajowa, przejazdy D-6a, odstęp 1 m oraz przepisy e-hulajnóg, UTO i UWR 2026',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[12, 13],
    topicKeywordsPl: <String>[
      'pieszy',
      'rowerzysta',
      'hulajnoga',
      'UTO',
      'UWR',
      'przejście dla pieszych',
      'przejazd dla rowerzystów',
      'śluza',
      'odblask',
      '1 m',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m15_s01',
        titlePl: 'Pieszy wchodzący vs znajdujący się na przejściu (art. 13 i 26)',
        bodyParagraphsPl: <String>[
          'Kierujący pojazdem zbliżający się do przejścia dla pieszych (D-6, P-10) ma obowiązek zachować szczególną ostrożność, zmniejszyć prędkość tak, aby nie narazić pieszego na niebezpieczeństwo, i ustąpić pierwszeństwa pieszemu znajdującemu się na przejściu albo wchodzącemu na to przejście.',
          'Kierowcy bezwzględnie zabrania się wyprzedzania pojazdu na przejściu dla pieszych i bezpośrednio przed nim, a także omijania pojazdu, który jechał w tym samym kierunku, lecz zatrzymał się w celu ustąpienia pierwszeństwa pieszemu.',
          'Pieszy również ma obowiązki: nie wolno mu wchodzić na jezdnię lub torowisko bezpośrednio przed jadący pojazd (w tym na przejściu dla pieszych!) ani spoza przeszkody ograniczającej widoczność. Obowiązuje go bezwzględny zakaz korzystania z telefonu lub innego urządzenia elektronicznego rozpraszającego uwagę podczas wchodzenia i przechodzenia przez jezdnię, drogę dla rowerów lub torowisko.',
        ],
        keyRuleHighlightPl:
            'Kierowca zwalnia przed D-6 i ustępuje pieszemu wchodzącemu oraz znajdującemu się na pasach. Pieszy nie może patrzeć w telefon podczas wchodzenia i przechodzenia ani wchodzić bezpośrednio przed jadący pojazd.',
        relatedSignCodes: <String>['D-6', 'A-16', 'B-25'],
        wordTrapWarningPl:
            'Pułapka WORD: pierwszeństwo pieszego wchodzącego nie zwalnia go z zakazu wchodzenia bezpośrednio pod nadjeżdżający pojazd ani z zakazu używania smartfona na pasach (mandat 300 zł).',
        legalBasisPl: 'Art. 13 ust. 1a, art. 14 pkt 1 i 8 oraz art. 26 ust. 1 i 3 PoRD',
        mnemonicTipPl:
            'Na pasach D-6: Kierowca = Noga z gazu i oczy na chodnik; Pieszy = Telefon do kieszeni!',
        practicalExamplePl:
            'Na egzaminie WORD przed znakiem D-6 obserwuj krawężnik z obu stron: jeśli pieszy zwalnia lub zatrzymuje się przed pasami, nie przyspieszaj — bądź gotowy do płynnego zatrzymania.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Pieszy wchodzi lub jest na przejściu — kierowca ustępuje',
            rightLabelPl: 'Omijanie auta stojącego przed D-6 — ZABRONIONE',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Obserwacja drogi przez pieszego bez telefonu',
            rightLabelPl: 'Pisanie/czytanie na telefonie na pasach (art. 14 pkt 8)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy pieszy na oznakowanym przejściu dla pieszych może korzystać z telefonu komórkowego podczas przechodzenia przez jezdnię?',
          optionsPl: <String>[
            'Nie — obowiązuje bezwzględny zakaz korzystania z telefonu ograniczającego obserwację podczas wchodzenia i przechodzenia',
            'Tak, pod warunkiem że ma pierwszeństwo przed samochodami',
            'Tak, zakaz dotyczy wyłącznie przejść bez sygnalizacji świetlnej',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 14 pkt 8 PoRD zakazuje pieszemu korzystania z telefonu lub innego urządzenia elektronicznego w sposób ograniczający możliwość obserwacji sytuacji podczas wchodzenia na jezdnię, drogę dla rowerów lub torowisko oraz podczas przechodzenia przez nie.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m15_s02',
        titlePl: 'Pieszy a TRAMWAJ — śmiertelna pułapka egzaminacyjna!',
        bodyParagraphsPl: <String>[
          'To jedno z najczęściej mylonych pytań na egzaminie państwowym WORD: ustawa Prawo o ruchu drogowym wyraźnie wyłącza tramwaj z obowiązku ustępowania pieszemu dopiero wchodzącemu na przejście.',
          'Pieszy wchodzący na przejście dla pieszych NIE ma pierwszeństwa przed tramwajem! Pieszy uzyskuje pierwszeństwo przed tramwajem dopiero wtedy, gdy już znajduje się na przejściu (wszedł na torowisko/przejście).',
          'Powód jest czysto fizyczny: skład tramwajowy waży kilkadziesiąt ton, porusza się na stalowych kołach po stalowych szynach i ma wielokrotnie dłuższą drogę hamowania niż samochód osobowy. Na wysepce przystankowej lub przed torami bez świateł pieszy ma obowiązek przepuścić zbliżający się tramwaj.',
        ],
        keyRuleHighlightPl:
            'Pieszy WCHODZĄCY na przejście ma pierwszeństwo przed samochodem, ale NIE MA pierwszeństwa przed tramwajem! Ma je przed tramwajem dopiero wtedy, gdy już ZNAJDUJE SIĘ na przejściu.',
        relatedSignCodes: <String>['D-6', 'A-21', 'A-16'],
        wordTrapWarningPl:
            'Klasyk WORD za 3 pkt: na zdjęciu pieszy stoi przy krawężniku przed torowiskiem i patrzy na zbliżający się tramwaj — czy ma pierwszeństwo przed tramwajem? NIE!',
        legalBasisPl: 'Art. 13 ust. 1a oraz art. 26 ust. 1 zdanie drugie PoRD',
        mnemonicTipPl:
            'Auto = ustępuje WCHODZĄCEMU. Tramwaj = ma pierwszeństwo przed WCHODZĄCYM (ustępuje tylko temu, kto JUŻ JEST na pasach).',
        practicalExamplePl:
            'Na skrzyżowaniach z torowiskiem (np. przy wysepce tramwajowej) jako pieszy zawsze czekasz, aż tramwaj przejedzie, a jako kierowca pamiętasz, że nie każdy pieszy przed torami ma bezwzględne pierwszeństwo.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Samochód vs pieszy wchodzący: kierowca musi ustąpić',
            rightLabelPl: 'Tramwaj vs pieszy wchodzący: pieszy NIE ma pierwszeństwa',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Pieszy JUŻ znajdujący się na przejściu: tramwaj ustępuje',
            rightLabelPl: 'Wbiegnięcie pod nadjeżdżający tramwaj',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy pieszy ma pierwszeństwo przed nadjeżdżającym tramwajem na przejściu bez sygnalizacji świetlnej?',
          optionsPl: <String>[
            'Dopiero wtedy, gdy już znajduje się na przejściu (nie w chwili wchodzenia)',
            'Zawsze, już w chwili zbliżania się i wchodzenia na przejście',
            'Nigdy — tramwaj zawsze ma pierwszeństwo przed pieszym',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 13 ust. 1a i art. 26 ust. 1 PoRD pieszy wchodzący na przejście ma pierwszeństwo przed pojazdami z wyłączeniem tramwaju; przed tramwajem ma je dopiero, gdy znajduje się na przejściu.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m15_s03',
        titlePl: 'Gdzie pieszy idzie poza obszarem zabudowanym i po zmroku?',
        bodyParagraphsPl: <String>[
          'Pieszy jest obowiązany korzystać z drogi dla pieszych (chodnika) lub drogi dla pieszych i rowerów, a w razie ich braku — z pobocza. Jeżeli nie ma pobocza lub czasowo nie można z niego korzystać, pieszy może korzystać z jezdni, pod warunkiem zajmowania miejsca jak najbliżej jej krawędzi i ustępowania miejsca nadjeżdżającemu pojazdowi.',
          'Idąc po poboczu lub jezdni, pieszy ma obowiązek iść LEWĄ stroną drogi (jednego za drugim, czyli gęsiego, jeśli idą w grupie poza wyjątkami). Dzięki temu widzi nadjeżdżające z przeciwka pojazdy i może zareagować w razie zagrożenia.',
          'Każdy pieszy poruszający się po drodze po zmierzchu poza obszarem zabudowanym jest obowiązany używać elementów odblaskowych w sposób widoczny dla innych uczestników ruchu — chyba że porusza się po drodze przeznaczonej wyłącznie dla pieszych lub po chodniku.',
        ],
        keyRuleHighlightPl:
            'Pieszy poza chodnikiem idzie LEWĄ stroną drogi (twarzą do aut!), a po zmierzchu poza obszarem zabudowanym (D-43) ma obowiązek nosić widoczny element odblaskowy.',
        relatedSignCodes: <String>['D-43', 'C-16', 'D-40'],
        wordTrapWarningPl:
            'Pułapka: czy pieszy idący po zmroku poza obszarem zabudowanym musi mieć odblask, gdy idzie po chodniku? NIE — wyjątek dotyczy drogi dla pieszych (chodnika) oraz strefy zamieszkania (D-40), choć dla bezpieczeństwa warto go mieć zawsze.',
        legalBasisPl: 'Art. 11 ust. 1–4a Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Pieszy na poboczu = LEWA strona (widzisz reflektory). Kolumna > 10 pieszych = PRAWA strona (jak pojazd).',
        practicalExamplePl:
            'Po zmroku pieszy w ciemnym ubraniu bez odblasku jest widoczny w światłach mijania dopiero z ok. 20–30 m (zbyt późno przy 90 km/h!), natomiast z odblaskiem już z 130–150 m.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Pieszy na poboczu/jezdni: idzie LEWĄ stroną gęsiego',
            rightLabelPl: 'Pieszy idący prawą stroną tyłem do ruchu',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Po zmierzchu poza D-42 na poboczu: obowiązkowy odblask',
            rightLabelPl: 'Brak odblasku poza obszarem zabudowanym po zmierzchu',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Którą stroną drogi powinien iść pieszy po poboczu poza obszarem zabudowanym i co musi posiadać po zmierzchu?',
          optionsPl: <String>[
            'Lewą stroną drogi oraz obowiązkowo widoczny element odblaskowy',
            'Prawą stroną drogi, bez obowiązku noszenia odblasków',
            'Dowolną stroną drogi, byle z włączoną latarką w telefonie',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 11 ust. 2 i 4a PoRD nakazuje pieszemu poruszanie się lewą stroną drogi (by widzieć nadjeżdżające pojazdy) oraz używanie widocznych elementów odblaskowych po zmierzchu poza obszarem zabudowanym.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m15_s04',
        titlePl: 'Rowerzysta na drodze i przejeździe (art. 27 i 33 PoRD)',
        bodyParagraphsPl: <String>[
          'Kierujący pojazdem zbliżający się do przejazdu dla rowerzystów (D-6a, P-11) ma obowiązek zachować szczególną ostrożność i ustąpić pierwszeństwa kierującemu rowerem, hulajnogą elektryczną lub UTO znajdującemu się na tym przejeździe.',
          'Podczas skręcania w drogę poprzeczną kierujący pojazdem jest obowiązany zachować szczególną ostrożność i ustąpić pierwszeństwa rowerzyście jadącemu na wprost po jezdni, pasie ruchu dla rowerów, drodze dla rowerów lub innej części drogi, którą zamierza opuścić.',
          'Wyprzedzając rower, wózek rowerowy, hulajnogę elektryczną, UTO lub kolumnę pieszych, kierujący ma bezwzględny obowiązek zachować bezpieczny odstęp boczny wynoszący minimum 1 metr.',
        ],
        keyRuleHighlightPl:
            'Minimum 1 metr odstępu przy wyprzedzaniu rowerzysty! Przy skręcie w drogę poprzeczną zawsze ustępujesz rowerzyście jadącemu na wprost po drodze dla rowerów lub jezdni.',
        relatedSignCodes: <String>['D-6a', 'D-6b', 'C-13'],
        wordTrapWarningPl:
            'Uwaga na „martwe pole” przy skręcie w prawo! Egzaminator WORD natychmiast przerywa egzamin, jeśli nie spojrzysz w prawe lusterko i przez ramię przed przecięciem drogi dla rowerów.',
        legalBasisPl: 'Art. 24 ust. 2 oraz art. 27 ust. 1 i 1a PoRD',
        mnemonicTipPl:
            'Skręt w prawo + ścieżka rowerowa = „Lusterko + Martwe pole + Rowerzysta ma pierwszeństwo!”. Odstęp wyprzedzania = min. 1 m.',
        practicalExamplePl:
            'Jeśli na wąskiej jezdni (np. przy linii podwójnej ciągłej P-4) nie możesz zachować minimum 1 m odstępu od rowerzysty, jedziesz za nim aż do bezpiecznego poszerzenia drogi.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Wyprzedzanie roweru w odstępie >= 1 metr',
            rightLabelPl: 'Mijanie roweru „na lusterko” (< 1 m)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Skręt w prawo: przepuszczasz rower jadący na wprost',
            rightLabelPl: 'Zajazd drogi rowerzyście jadącemu po D-6a / C-13',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaki minimalny odstęp boczny musisz zachować, wyprzedzając rowerzystę, hulajnogę elektryczną lub UTO?',
          optionsPl: <String>[
            'Co najmniej 1 metr',
            'Co najmniej 0,5 metra w obszarze zabudowanym',
            'Co najmniej 1,5 metra w każdym przypadku',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 24 ust. 2 PoRD stanowi, że przy wyprzedzaniu roweru, wózka rowerowego, motoroweru, motocykla, hulajnogi elektrycznej, UTO lub kolumny pieszych odstęp nie może być mniejszy niż 1 m.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m15_s05',
        titlePl: 'Śluza rowerowa, kontrapas i „przeprowadzanie po pasach D-6”',
        bodyParagraphsPl: <String>[
          'Śluza dla rowerów (oznaczona znakami poziomymi P-22 oraz linią zatrzymania P-14) to część jezdni na wlocie skrzyżowania przed linią zatrzymania samochodów. Pozwala rowerzystom bezpiecznie ustawić się przed autami (np. do skrętu w lewo) i ruszyć jako pierwszym na zielonym świetle. Kierowcy nie wolno wjeżdżać na śluzę w celu oczekiwania na zmianę świateł.',
          'Kontrapas rowerowy (oraz kontraruch oznakowany tabliczką T-22 „Nie dotyczy rowerów” pod znakami D-3 / B-2) umożliwia rowerzystom legalną jazdę pod prąd na ulicy jednokierunkowej. Wyjeżdżając z bramy lub parkując, musisz patrzeć w obie strony!',
          'Rowerzysta NIE może przejeżdżać rowerem wzdłuż po przejściu dla pieszych (D-6)! Aby legalnie przekroczyć jezdnię po pasach dla pieszych, musi zsiąść z roweru i go przeprowadzić — staje się wtedy pieszym. Jeśli jedzie po D-6 bez przejazdu D-6a, popełnia wykroczenie i traci ochronę pierwszeństwa.',
        ],
        keyRuleHighlightPl:
            'Po samych pasach D-6 rowerzysta MUSI przeprowadzić rower (przejeżdżanie jest zabronione!). Przejechać może wyłącznie po przejeździe dla rowerzystów D-6a / D-6b.',
        relatedSignCodes: <String>['D-6', 'D-6a', 'D-3', 'T-22'],
        wordTrapWarningPl:
            'Pułapka na drodze jednokierunkowej (D-3): jeśli pod B-2 od drugiej strony wisi tabliczka T-22 z symbolem roweru, z naprzeciwka legalnie nadjeżdżają rowerzyści!',
        legalBasisPl: 'Art. 2 pkt 5b, art. 26 ust. 3 pkt 3 oraz art. 33 PoRD',
        mnemonicTipPl:
            'D-6 (tylko pieszy) = zsiadasz i prowadzisz. D-6a (rower) = przejeżdżasz na siodełku. D-3 + T-22 = uważaj na rower z przeciwka!',
        practicalExamplePl:
            'Stojąc przed sygnalizatorem ze śluzą rowerową, zatrzymaj auto przed pierwszą linią zatrzymania P-14 (przed polem z namalowanym rowerem), aby nie blokować śluzy.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Przeprowadzanie roweru przez przejście D-6',
            rightLabelPl: 'Przejeżdżanie rowerem wzdłuż po pasach D-6',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zatrzymanie auta przed śluzą dla rowerów',
            rightLabelPl: 'Zajęcie śluzy rowerowej przez samochód na czerwonym',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy rowerzysta może przejechać na rowerze wzdłuż po oznakowanym przejściu dla pieszych (D-6), na którym nie wyznaczono przejazdu dla rowerzystów?',
          optionsPl: <String>[
            'Nie — musi zsiąść z roweru i go przeprowadzić',
            'Tak, pod warunkiem że jedzie z prędkością pieszego',
            'Tak, ale tylko w obszarze zabudowanym',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 26 ust. 3 pkt 3 PoRD zabrania jazdy wzdłuż po przejściu dla pieszych. Rowerzysta ma obowiązek zsiąść z roweru i przeprowadzić go jako pieszy.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m15_s06',
        titlePl: 'Kiedy rowerzysta może jechać chodnikiem? (3 ustawowe wyjątki)',
        bodyParagraphsPl: <String>[
          'Co do zasady rowerzysta ma obowiązek korzystać z drogi dla rowerów, pasa ruchu dla rowerów lub drogi dla pieszych i rowerów (C-13/C-16), a gdy ich brakuje — z pobocza lub jezdni. Jazda rowerem po chodniku (drodze dla pieszych) jest zakazana poza trzema ścisłymi wyjątkami z art. 33 ust. 5 PoRD.',
          'Trzy ustawowe wyjątki zezwalające rowerzyście na jazdę chodnikiem: 1) Gdy opiekuje się osobą w wieku do lat 10 kierującą rowerem; 2) Gdy szerokość chodnika wzdłuż drogi, po której ruch pojazdów jest dozwolony z prędkością większą niż 50 km/h, wynosi co najmniej 2 metry i brakuje drogi/pasa dla rowerów; 3) Gdy warunki pogodowe zagrażają bezpieczeństwu rowerzysty na jezdni (śnieg, silny wiatr, ulewa, gołoledź, gęsta mgła).',
          'Korzystając wyjątkowo z drogi dla pieszych, rowerzysta jest obowiązany jechać z prędkością zbliżoną do prędkości pieszego, zachować szczególną ostrożność, ustępować pierwszeństwa pieszemu i nie utrudniać jego ruchu.',
        ],
        keyRuleHighlightPl:
            '3 wyjątki jazdy rowerem po chodniku: 1) Opieka nad dzieckiem <= 10 lat; 2) Chodnik >= 2 m przy drodze z limitem > 50 km/h (bez DDR); 3) Zła pogoda (śnieg, ulewa, gołoledź, mgła).',
        relatedSignCodes: <String>['C-13', 'C-16', 'B-9'],
        wordTrapWarningPl:
            'Pułapka: w mieście z limitem 50 km/h (zwykły obszar zabudowany) szeroki chodnik (>= 2 m) NIE daje prawa do jazdy rowerem po chodniku! Wymagany jest limit > 50 km/h (np. 60 lub 70 km/h).',
        legalBasisPl: 'Art. 33 ust. 5 i 6 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '3 wyjątki chodnikowe: „Dziecko 10” | „2 m + ponad 50 km/h” | „Pogoda pod psem”. Zawsze ustępujesz pieszemu!',
        practicalExamplePl:
            'Widząc rowerzystę na chodniku przy ulicy z ograniczeniem 70 km/h (bez ścieżki rowerowej), nie trąb — korzysta z ustawowego wyjątku, a przy wjeździe na posesję to Ty ustępujesz mu miejsca.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Chodnik >= 2 m przy drodze z limitem 70 km/h (brak DDR)',
            rightLabelPl: 'Chodnik >= 2 m w mieście przy limicie 50 km/h i dobrej pogodzie',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Jazda rowerem po chodniku z prędkością pieszego i ustępowaniem',
            rightLabelPl: 'Szybka jazda slalomem między pieszymi na chodniku',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy dorosły rowerzysta jadący sam w słoneczny dzień może legalnie jechać po chodniku (przy braku drogi dla rowerów)?',
          optionsPl: <String>[
            'Gdy chodnik ma co najmniej 2 m szerokości, a dopuszczalna prędkość na jezdni przekracza 50 km/h',
            'Zawsze, gdy chodnik ma co najmniej 1,5 m szerokości',
            'Zawsze w obszarze zabudowanym, jeśli na jezdni jest duży ruch',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 33 ust. 5 pkt 2 PoRD chodnik musi mieć szerokość co najmniej 2 m, musi brakować drogi/pasa dla rowerów, a dopuszczalna prędkość na jezdni musi być większa niż 50 km/h.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m15_s07',
        titlePl: 'Hulajnoga elektryczna — przepisy 2026 (art. 33a i 33d)',
        bodyParagraphsPl: <String>[
          'Prędkość maksymalna hulajnogi elektrycznej wynosi 20 km/h. Kierujący hulajnogą elektryczną ma obowiązek korzystać z drogi dla rowerów, drogi dla pieszych i rowerów lub pasa ruchu dla rowerów.',
          'Jeśli brakuje drogi lub pasa dla rowerów, hulajnoga elektryczna może poruszać się po jezdni WYŁĄCZNIE wtedy, gdy dopuszczalna prędkość na tej jezdni nie przekracza 30 km/h (<= 30 km/h). Gdy na jezdni obowiązuje limit powyżej 30 km/h (np. 50 km/h) i nie ma ścieżki rowerowej, hulajnoga jedzie wyjątkowo po chodniku — ale z prędkością zbliżoną do prędkości pieszego (~6 km/h), ustępując pierwszeństwa pieszym.',
          'Na hulajnodze elektrycznej obowiązuje bezwzględny zakaz przewożenia innej osoby (pasażera), zwierzęcia lub ładunku, a także zakaz jazdy po użyciu alkoholu, ciągnięcia innych pojazdów oraz jazdy bez trzymania co najmniej jednej ręki na kierownicy. Osoby w wieku 10–18 lat muszą mieć kartę rowerową lub prawo jazdy AM/A1/B1/T.',
        ],
        keyRuleHighlightPl:
            'Hulajnoga elektryczna: max 20 km/h; jezdnią TYLKO przy limicie <= 30 km/h (gdy brak DDR); chodnikiem wyjątkowo ~6 km/h i ustępując pieszym. ZERO pasażerów i zwierząt!',
        relatedSignCodes: <String>['C-13', 'B-33', 'D-40'],
        wordTrapWarningPl:
            'Pułapka WORD: na ulicy z limitem 50 km/h bez drogi dla rowerów rowerzysta jedzie jezdnią, ale hulajnoga elektryczna NIE może jechać jezdnią — musi jechać chodnikiem z prędkością pieszego!',
        legalBasisPl: 'Art. 20 ust. 6 pkt 4, art. 33a oraz art. 33d PoRD',
        mnemonicTipPl:
            'Hulajnoga = „20 / 30 / 6”: max 20 km/h na DDR, na jezdnię tylko <= 30 km/h, na chodniku ~6 km/h (jak pieszy).',
        practicalExamplePl:
            'W strefie zamieszkania (D-40, limit 20 km/h) i w strefie Tempo 30 (B-43 „30”) hulajnoga elektryczna może legalnie jechać po jezdni, jeśli nie ma wydzielonej drogi dla rowerów.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Jezdnia z limitem <= 30 km/h (brak DDR): hulajnoga jedzie jezdnią',
            rightLabelPl: 'Jezdnia z limitem 50 km/h: jazda e-hulajnogą po jezdni ZABRONIONA',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: '1 osoba na hulajnodze elektrycznej, max 20 km/h',
            rightLabelPl: 'Jazda we dwie osoby lub z psem na hulajnodze',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy kierujący hulajnogą elektryczną może poruszać się po jezdni, jeżeli brakuje drogi dla rowerów i pasa ruchu dla rowerów?',
          optionsPl: <String>[
            'Wyłącznie wtedy, gdy ruch pojazdów na tej jezdni jest dozwolony z prędkością nie większą niż 30 km/h',
            'Zawsze w obszarze zabudowanym przy limicie do 50 km/h',
            'Nigdy — hulajnoga elektryczna ma całkowity zakaz wjazdu na jezdnię',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 33a ust. 2 PoRD kierujący hulajnogą elektryczną może korzystać z jezdni tylko wtedy, gdy brakuje drogi/pasa dla rowerów, a dopuszczalna prędkość na jezdni wynosi nie więcej niż 30 km/h.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m15_s08',
        titlePl: 'UTO (monocykl, segway) vs UWR (rolki, wrotki, deskorolka)',
        bodyParagraphsPl: <String>[
          'UTO (Urządzenie Transportu Osobistego, art. 2 pkt 47b PoRD) to pojazd napędzany elektrycznie, z wyłączeniem hulajnogi elektrycznej, bez siedzenia i pedałów (np. monocykl elektryczny, segway, deskorolka elektryczna). Limit prędkości UTO to 20 km/h.',
          'Ważna różnica względem hulajnogi elektrycznej: UTO ma obowiązek jazdy po drodze dla rowerów lub drodze dla pieszych i rowerów, a gdy ich brakuje — po chodniku (z prędkością zbliżoną do pieszego ~6 km/h). UTO NIE może w ogóle poruszać się po jezdni!',
          'UWR (Urządzenie Wspomagające Ruch, art. 2 pkt 18a PoRD) to sprzęt napędzany wyłącznie siłą mięśni: rolki, wrotki, deskorolka bez napędu, hulajnoga klasyczna bez silnika. Osoba na UWR jest traktowana jak PIESZY (nie jak kierujący pojazdem!), może korzystać z chodnika, drogi dla pieszych oraz drogi dla rowerów — zawsze ustępując pieszym na chodniku i nie przekraczając bezpiecznej prędkości.',
        ],
        keyRuleHighlightPl:
            'UWR (rolki, wrotki, klasyczna deskorolka) = PIESZY (wolno po chodniku i po drodze dla rowerów!). UTO (monocykl, segway) = POJAZD max 20 km/h z zakazem wjazdu na jezdnię.',
        relatedSignCodes: <String>['C-13', 'C-16', 'D-6'],
        wordTrapWarningPl:
            'Pułapka egzaminacyjna: czy na rolkach lub zwykłej deskorolce (UWR) wolno jechać po drodze dla rowerów (C-13)? TAK! Art. 15a PoRD wyraźnie dopuszcza UWR na drodze dla rowerów.',
        legalBasisPl: 'Art. 2 pkt 18a i 47b, art. 15a oraz art. 33b PoRD',
        mnemonicTipPl:
            'UTO = prąd (monocykl/segway), zakaz jezdni, max 20 km/h. UWR = mięśnie (rolki/wrotki), status PIESZEGO + dostęp do DDR!',
        practicalExamplePl:
            'Rolkarz (UWR) przejeżdżający przez przejście dla pieszych nadal jest traktowany jak osoba poruszająca się z prędkością zbliżoną do pieszego, ale nie wolno mu wjeżdżać gwałtownie bezpośrednio przed auto.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'UWR (rolki/wrotki): jazda po chodniku i po DDR (status pieszego)',
            rightLabelPl: 'UWR jadące jezdnią obok samochodów przy istniejącym chodniku',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'UTO (monocykl/segway): DDR, a w razie braku chodnik (~6 km/h)',
            rightLabelPl: 'UTO jadące jezdnią (nawet w strefie 30 km/h — ZABRONIONE)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jak w świetle Prawa o ruchu drogowym traktowana jest osoba jadąca na rolkach lub wrotkach (UWR) i gdzie może się poruszać?',
          optionsPl: <String>[
            'Jest traktowana jak pieszy (art. 2 pkt 18a); może korzystać z chodnika, drogi dla pieszych oraz drogi dla rowerów',
            'Jest kierującym pojazdem wolnobieżnym i musi jechać wyłącznie jezdnią',
            'Może jechać wyłącznie po drodze dla rowerów, bez prawa wjazdu na chodnik',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Osoba poruszająca się przy użyciu UWR (rolki, wrotki, deskorolka bez napędu) ma zgodnie z art. 15a PoRD prawo korzystać z drogi dla pieszych, drogi dla pieszych i rowerów oraz drogi dla rowerów.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m15_s09',
        titlePl: 'Osoby z niepełnosprawnością i seniorzy (art. 26 ust. 7)',
        bodyParagraphsPl: <String>[
          'Art. 26 ust. 7 PoRD nakłada na kierowcę wyjątkowo silny obowiązek: w razie przechodzenia przez jezdnię osoby niepełnosprawnej, używającej specjalnego znaku (np. białej laski), lub osoby o widocznej ograniczonej sprawności ruchowej, kierujący jest obowiązany ZATRZYMAĆ POJAZD w celu umożliwienia jej przejścia.',
          'Ten obowiązek działa niezależnie od tego, czy przejście jest wyznaczone, czy osoba przekracza jezdnię w miejscu dozwolonym poza pasami — widząc białą laskę, kule, balkonik lub wózek inwalidzki, bezwzględnie zatrzymujesz pojazd i spokojnie czekasz na zakończenie manewru.',
          'Pamiętaj również, że osoba poruszająca się na wózku inwalidzkim (także elektrycznym) jest w rozumieniu PoRD pieszym. Wobec seniorów i dzieci stosuj zasadę ograniczonego zaufania (art. 4) — nigdy nie używaj sygnału dźwiękowego, by pospieszać wolno idącego pieszego!',
        ],
        keyRuleHighlightPl:
            'Biała laska lub widoczna niepełnosprawność ruchowa = BEZWZGLĘDNY OBOWIĄZEK ZATRZYMANIA POJAZDU (art. 26 ust. 7 PoRD)! Osoba na wózku inwalidzkim ma status pieszego.',
        relatedSignCodes: <String>['D-6', 'A-16', 'T-29'],
        wordTrapWarningPl:
            'Na egzaminie WORD samo lekkie zwolnienie przed osobą z białą laską nie wystarczy — przepis art. 26 ust. 7 wprost wymaga zatrzymania pojazdu, aby umożliwić jej bezpieczne przejście.',
        legalBasisPl: 'Art. 2 pkt 18, art. 4 oraz art. 26 ust. 7 PoRD',
        mnemonicTipPl:
            'Biała laska lub kule przy krawężniku = STOP do zera (pełne zatrzymanie, zero trąbienia).',
        practicalExamplePl:
            'Gdy osoba starsza nie zdąży zejść z przejścia przed zmianą światła na zielone dla aut, nie ruszaj — masz obowiązek pozwolić jej bezpiecznie opuścić jezdnię.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zatrzymanie pojazdu przed osobą z białą laską lub o kulach',
            rightLabelPl: 'Omijanie osoby niepełnosprawnej będącej jeszcze na jezdni',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Cierpliwe odczekanie aż senior opuści przejście',
            rightLabelPl: 'Używanie klaksonu w celu pospieszenia pieszego',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co jest obowiązany zrobić kierujący pojazdem w razie przechodzenia przez jezdnię osoby używającej białej laski lub osoby o widocznej ograniczonej sprawności ruchowej?',
          optionsPl: <String>[
            'Zatrzymać pojazd w celu umożliwienia jej przejścia',
            'Jedynie zmniejszyć prędkość i ominąć ją z lewej strony',
            'Użyć krótkiego sygnału dźwiękowego, aby ostrzec pieszego',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 26 ust. 7 PoRD nakłada bezwzględny obowiązek zatrzymania pojazdu w celu umożliwienia przejścia osobie niepełnosprawnej używającej specjalnego znaku lub o widocznej ograniczonej sprawności ruchowej.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m15_s10',
        titlePl: 'Podsumowanie praw i prędkości: piesi, rowery, e-hulajnogi, UTO i UWR',
        bodyParagraphsPl: <String>[
          'Podsumujmy najważniejsze parametry na egzamin WORD 2026: Pieszy i UWR (rolki, wrotki) idą/jadą chodnikiem lub (dla UWR) także drogą dla rowerów; pieszy poza obszarem zabudowanym idzie lewą stroną i po zmierzchu nosi odblask, a na pasach nie korzysta z telefonu i nie ma pierwszeństwa przed wchodzącym tramwajem.',
          'Rowerzysta korzysta z drogi dla rowerów (lub jezdni przy braku DDR), wyprzedzasz go w odstępie minimum 1 m, nie może przejeżdżać wzdłuż po pasach D-6, a na chodnik wjeżdża tylko w 3 ustawowych wyjątkach (opieka nad dzieckiem <= 10 lat, chodnik >= 2 m przy drodze > 50 km/h, trudna pogoda).',
          'Hulajnoga elektryczna i UTO mają limit 20 km/h (a na chodniku ~6 km/h z ustępowaniem pieszym). Hulajnoga elektryczna wjeżdża na jezdnię tylko przy limicie <= 30 km/h (gdy brak DDR) i ma zakaz przewozu pasażera oraz zwierząt, natomiast UTO w ogóle nie wjeżdża na jezdnię.',
        ],
        keyRuleHighlightPl:
            'Złote liczby Modułu 15: 1 m (odstęp wyprzedzania) | 20 km/h (limit e-hulajnogi i UTO) | <= 30 km/h (jezdnia dla e-hulajnogi) | > 50 km/h + 2 m chodnik (wyjątek roweru) | ~6 km/h (chodnik).',
        relatedSignCodes: <String>['D-6', 'D-6a', 'C-13', 'D-40'],
        wordTrapWarningPl:
            'Sprawdź przed kliknięciem odpowiedzi na teście: czy pytanie dotyczy PIESZEGO (brak pierwszeństwa przed wchodzącym tramwajem), ROWERU (wyjątek >50 km/h), HULAJNOGI (<= 30 km/h), UTO (zakaz jezdni) czy UWR (status pieszego)!',
        legalBasisPl: 'Art. 11, 13–15a, 20, 24, 26–27 oraz 33–33d PoRD (stan 2026)',
        mnemonicTipPl:
            'Tabela 2026: UWR = Pieszy+DDR | Rower = DDR lub Jezdnia | E-hulajnoga = DDR lub Jezdnia <= 30 | UTO = DDR lub Chodnik (bez jezdni!).',
        practicalExamplePl:
            'Na trasie egzaminacyjnej w strefie 30 km/h spodziewaj się e-hulajnóg na jezdni, rowerów na kontrapasach (T-22) oraz pieszych na D-6 — zachowuj 1 m odstępu i pełną obserwację lusterek.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'E-hulajnoga: DDR -> Jezdnia <= 30 km/h -> Chodnik (~6 km/h)',
            rightLabelPl: 'UTO (monocykl/segway): DDR -> Chodnik (~6 km/h), ZAKAZ jezdni',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Odstęp wyprzedzania roweru / e-hulajnogi / UTO: >= 1 m',
            rightLabelPl: 'Przejazd rowerem po D-6 lub telefon na pasach — WYKROCZENIE',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który z poniższych uczestników ruchu NIE może poruszać się po jezdni nawet wtedy, gdy brakuje drogi dla rowerów, a limit prędkości na jezdni wynosi 30 km/h?',
          optionsPl: <String>[
            'Kierujący UTO (np. monocyklem elektrycznym lub segwayem)',
            'Kierujący hulajnogą elektryczną',
            'Rowerzysta',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 33b PoRD kierujący UTO nie może poruszać się po jezdni (w razie braku drogi dla rowerów jedzie po chodniku z prędkością pieszego). Hulajnoga elektryczna może jechać po jezdni przy limicie <= 30 km/h.',
        ),
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module16 = OskModule(
    moduleNumber: 16,
    id: 'osk_module_16',
    titlePl: 'Przejazdy kolejowe, tramwaje, autobusy i pojazdy uprzywilejowane',
    subtitlePl:
        'Przejazdy A-9/A-10 i słupki G-1a/b/c, zakazy art. 28 ust. 3, wyłamanie rogatki (112), autobus art. 18/18a, pojazdy uprzywilejowane (art. 53), żółte błyski (art. 54), korytarz życia i kolumny',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[14],
    topicKeywordsPl: <String>[
      'przejazd kolejowy',
      'G-1a',
      'G-3',
      'G-4',
      'A-9',
      'A-10',
      'rogatka',
      'tramwaj',
      'autobus',
      'autobus szkolny',
      'uprzywilejowany',
      'żółte',
      'korytarz życia',
      'kolumna',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m16_s01',
        titlePl: 'Przejazdy kolejowe (A-9, A-10, G-3, G-4) i słupki G-1a/b/c',
        bodyParagraphsPl: <String>[
          'Przejazd kolejowo-drogowy z zaporami lub półzaporami poprzedza znak ostrzegawczy A-9, natomiast przejazd niestrzeżony (bez zapór i półzapór) poprzedza znak A-10. Bezpośrednio przed torem na przejazdach niestrzeżonych ustawia się krzyż św. Andrzeja: G-3 przed przejazdem jednotorowym oraz G-4 przed przejazdem wielotorowym (z dodatkowym ramieniem u dołu) — często w parze ze znakiem B-20 STOP.',
          'Zbliżanie się do przejazdu poza obszarem zabudowanym sygnalizują słupki wskaźnikowe G-1a, G-1b i G-1c po prawej stronie jezdni (paski opadają w lewo ku osi drogi) oraz G-1d, G-1e i G-1f po lewej stronie. Liczba czerwonych skośnych pasów wskazuje przybliżoną odległość: G-1a (3 pasy) = ok. 300 m, G-1b (2 pasy) = ok. 200 m, G-1c (1 pas) = ok. 100 m przed przejazdem.',
          'W Polsce przejazdy dzielimy m.in. na kategorie A (strzeżone z zaporami zamykającymi całą szerokość jezdni), B (samoczynne z półzaporami i sygnalizacją), C (tylko sygnalizacja świetlna i dźwiękowa bez rogatek) oraz D (niestrzeżone wyłącznie ze znakami A-10 i G-3/G-4). Przed wjazdem na przejazd kat. D bezwzględnie upewnij się z obu stron, czy nie nadjeżdża pociąg.',
        ],
        keyRuleHighlightPl:
            'Słupki G-1a / G-1b / G-1c oznaczają 300 / 200 / 100 m przed przejazdem. A-9 = przejazd z zaporami, A-10 = bez zapór, G-3 = 1 tor, G-4 = 2 lub więcej torów.',
        relatedSignCodes: <String>['A-9', 'A-10', 'G-1a', 'G-1b', 'G-1c', 'G-3', 'G-4', 'B-20'],
        wordTrapWarningPl:
            'Pułapka WORD: na przejeździe kat. C nie ma rogatek — jest tylko sygnalizator z czerwonymi światłami migającymi, mimo znaku A-10! Brak szlabanu nie oznacza braku sygnalizacji ani braku pociągu.',
        legalBasisPl:
            'Art. 28 ust. 1–2 PoRD oraz § 75–78 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            '3-2-1 START pociąg! 3 paski (G-1a) = 300 m, 2 paski (G-1b) = 200 m, 1 pasek (G-1c) = 100 m. Krzyż G-4 ma „podwójne nogi” = wiele torów.',
        practicalExamplePl:
            'Widzisz słupek G-1a ze znakiem A-10 na drodze zamiejskiej — redukujesz prędkość, wyłączasz głośną muzykę przed przejazdem kat. D i dokładnie sprawdzasz tory w lewo i w prawo przed znakiem G-3/G-4.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'G-1a (3 pasy) = 300 m, G-1b = 200 m, G-1c = 100 m',
            rightLabelPl: 'Mylenie G-1c (100 m) z 300 m przed przejazdem',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'G-3 = przejazd jednotorowy, G-4 = wielotorowy',
            rightLabelPl: 'Wjazd na torowisko przy B-20 bez pełnego zatrzymania',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakiej przybliżonej odległości przed przejazdem kolejowym poza obszarem zabudowanym ustawia się słupek wskaźnikowy G-1b z dwoma ukośnymi pasami?',
          optionsPl: <String>[
            'W odległości około 200 m (2/3 odległości od znaku A-9/A-10)',
            'W odległości około 300 m bezpośrednio pod znakiem A-9',
            'W odległości około 100 m przed samym krzyżem św. Andrzeja',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Słupek G-1a (3 pasy) stoi w odległości ok. 300 m, G-1b (2 pasy) w odległości ok. 200 m, a G-1c (1 pas) w odległości ok. 100 m przed przejazdem kolejowym.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m16_s02',
        titlePl: '4 Bezwarunkowe Zakazy na Przejeździe Kolejowym (art. 28 ust. 3 PoRD)',
        bodyParagraphsPl: <String>[
          'Art. 28 ust. 3 Prawa o ruchu drogowym wymienia 4 absolutne zakazy obowiązujące każdego kierującego na przejeździe kolejowym i bezpośrednio przed nim. Pierwszy zakaz: zabrania się objeżdżania opuszczonych zapór lub półzapór oraz wjeżdżania na przejazd, jeżeli opuszczanie ich zostało rozpoczęte lub podnoszenie nie zostało zakończone.',
          'Drugi zakaz: zabrania się wjeżdżania na przejazd, jeżeli po drugiej stronie przejazdu nie ma miejsca do kontynuowania jazdy (np. korek za torami) — nie wolno zatrzymać się na torowisku. Trzeci zakaz: zabrania się wyprzedzania pojazdu na przejeździe kolejowym i bezpośrednio przed nim (wyjątek z art. 24 ust. 7 pkt 3 dotyczy wyłącznie przejazdów, na których ruch jest kierowany!).',
          'Czwarty zakaz: zabrania się omijania pojazdu oczekującego na otwarcie ruchu przez przejazd, jeżeli wymagałoby to wjechania na część jezdni przeznaczoną dla przeciwnego kierunku ruchu. Pamiętaj też: nadawanie przez sygnalizator czerwonego światła migającego bezwzględnie zabrania wjazdu nawet wtedy, gdy rogatki jeszcze się nie opuszczają lub już się podnoszą!',
        ],
        keyRuleHighlightPl:
            '4 zakazy art. 28 ust. 3 PoRD: (1) objeżdżanie zapór i wjazd w trakcie ich opuszczania/podnoszenia, (2) wjazd bez miejsca za przejazdem, (3) wyprzedzanie na i przed przejazdem, (4) omijanie oczekujących aut pasem przeciwnym.',
        relatedSignCodes: <String>['A-9', 'A-10', 'B-25', 'B-20'],
        wordTrapWarningPl:
            'Najczęstszy błąd kursantów na WORD: rogatki już idą do góry, ale sygnalizator jeszcze miga na czerwono lub zapory nie osiągnęły pełnego pionu — wjazd jest wtedy surowym wykroczeniem (mandat 2000 zł i 15 pkt karnych)!',
        legalBasisPl: 'Art. 28 ust. 3 pkt 1–4 oraz art. 24 ust. 7 pkt 3 PoRD',
        mnemonicTipPl:
            'Na przejeździe czekasz aż: (1) czerwone światło ZGAŚNIE i (2) rogatka STANIE pionowo w bezruchu i (3) za torami będzie WOLNE miejsce!',
        practicalExamplePl:
            'Przed przejazdem kolejowym stoi sznur samochodów aż za tory. Zatrzymujesz się PRZED torowiskiem (przed znakiem G-3/G-4 lub linią P-14), nawet jeśli zapory są podniesione, i czekasz, aż za przejazdem zwolni się miejsce na całe Twoje auto.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Wjazd po całkowitym podniesieniu zapór i zgaśnięciu czerwonego światła',
            rightLabelPl: 'Wjazd w trakcie podnoszenia rogatek lub na migającym czerwonym',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zatrzymanie przed torami, gdy za przejazdem stoi korek',
            rightLabelPl: 'Omijanie aut przed przejazdem pasem dla przeciwnego kierunku',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zapory na przejeździe kolejowym zaczęły się już podnosić, ale nie osiągnęły jeszcze pełnego pionowego położenia. Czy możesz wjechać na przejazd?',
          optionsPl: <String>[
            'Nie — art. 28 ust. 3 pkt 1 zabrania wjazdu, dopóki podnoszenie zapór nie zostanie zakończone',
            'Tak, jeżeli z obu stron nie widać nadjeżdżającego pociągu',
            'Tak, pod warunkiem że na sygnalizatorze zgasło jedno z dwóch czerwonych świateł',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 28 ust. 3 pkt 1 PoRD bezwzględnie zabrania wjeżdżania na przejazd kolejowy, jeżeli opuszczanie zapór lub półzapór zostało rozpoczęte albo ich podnoszenie nie zostało zakończone.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m16_s03',
        titlePl: 'Auto zgasło lub rogatki zamknęły się na przejeździe — co robić?',
        bodyParagraphsPl: <String>[
          'Jeśli znalazłeś się na przejeździe kolejowym, a rogatki zamknęły się przed Tobą i za Tobą — NIGDY nie zatrzymuj się przed szlabanem! Natychmiast jedź dalej i wyłam rogatkę samochodem. Drągi rogatek są konstruowane ze specjalnych, celowo osłabionych materiałów (z bezpiecznikiem/łamliwym mocowaniem), aby pojazd mógł je bez problemu wyłamać i uciec z torów.',
          'Jeśli natomiast silnik zgasł na torowisku i nie daje się uruchomić: natychmiast każ wszystkim pasażerom wysiąść z pojazdu i oddalić się w bezpieczne miejsce (z dala od torów, najlepiej pod skosem w stronę, z której mógłby nadjechać pociąg, by nie uderzyły ich odłamki auta). Jeśli możesz bezpiecznie zepchnąć auto poza tory — zrób to, a w starszych autach bez blokady sprzęgła można zjechać samym rozrusznikiem na 1. biegu.',
          'Kluczowa procedura ratunkowa w Polsce: na obudowie napędu rogatki lub na słupku krzyża św. Andrzeja (od strony torów i drogi) znajduje się ŻÓŁTA NAKLEJKA PLK. Widnieje na niej numer alarmowy 112 oraz indywidualny, 9-cyfrowy numer identyfikacyjny (ID) przejazdu kolejowego. Połączenie z 112 i podanie ID z żółtej naklejki pozwala dyżurnemu PKP natychmiast wstrzymać ruch pociągów na tym odcinku!',
        ],
        keyRuleHighlightPl:
            'Uwięziony między rogatkami: NIE STÓJ — WYŁAM ROGATKĘ! Gdy auto jest unieruchomione: ewakuuj ludzi i dzwoń pod 112, podając ID przejazdu z żółtej naklejki na słupku rogatki lub krzyża G-3/G-4.',
        relatedSignCodes: <String>['A-9', 'G-3', 'G-4'],
        wordTrapWarningPl:
            'Śmiertelny błąd z paniki: kierowcy boją się porysować maskę albo dostać mandat za zniszczenie rogatki i stają między szlabanami przed nadjeżdżającym pociągiem. Wyłamanie rogatki ratuje życie — nie wahaj się ani sekundy!',
        legalBasisPl:
            'Art. 28 ust. 1 i art. 44 PoRD; procedura bezpieczeństwa PKP PLK (Żółta Naklejka 112)',
        mnemonicTipPl:
            'Auto jedzie = WYŁAM szlaban! Auto stoi = LUDZIE NA ZEWNĄTRZ + telefon 112 + ID z ŻÓŁTEJ NAKLEJKI!',
        practicalExamplePl:
            'W pytaniu WORD na filmie rogatka opada za autem, które utknęło przed drugim szlabanem. Prawidłowa reakcja to natychmiastowe ruszenie do przodu i wyłamanie opuszczonej rogatki, zamiast czekania na pomoc lub próby zawracania na torach.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Sprawne auto między rogatkami: wyłamanie zapory i zjazd',
            rightLabelPl: 'Zatrzymanie się przed zamkniętą zaporą na torowisku',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Unieruchomione auto: ewakuacja + 112 + ID z żółtej naklejki',
            rightLabelPl: 'Pozostanie w aucie i próba kręcenia rozrusznikiem przy nadjeżdżającym pociągu',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Twój samochód został unieruchomiony na przejeździe kolejowym i nie możesz go zepchnąć. Co w pierwszej kolejności robisz po ewakuacji pasażerów?',
          optionsPl: <String>[
            'Dzwonisz na numer alarmowy 112 i podajesz indywidualny numer ID przejazdu z żółtej naklejki na słupku rogatki lub krzyżu św. Andrzeja',
            'Biegniesz 100 m wzdłuż torów, aby machać rękami maszyniście',
            'Czekasz w pojeździe na przyjazd patrolu policji lub pomocy drogowej',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Żółta naklejka na napędzie rogatki lub krzyżu G-3/G-4 zawiera numer 112 i unikalne ID przejazdu. Podanie tego numeru operatorowi 112 umożliwia natychmiastowe wstrzymanie ruchu pociągów przez PKP PLK.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m16_s04',
        titlePl: 'Autobus komunikacji publicznej włączający się z przystanku (art. 18)',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 18 ust. 1 PoRD kierujący pojazdem, zbliżając się do oznaczonego przystanku autobusowego (lub trolejbusowego) na OBSZARZE ZABUDOWANYM, jest obowiązany zmniejszyć prędkość, a w razie potrzeby zatrzymać się, aby umożliwić kierującemu autobusem (trolejbusem) włączenie się do ruchu, jeżeli ten sygnalizuje kierunkowskazem zamiar zmiany pasa ruchu lub wjechania z zatoki na jezdnię.',
          'Zasada ta działa dwustronnie: art. 18 ust. 2 stanowi, że kierujący autobusem (trolejbusem) może wjechać na sąsiedni pas ruchu lub na jezdnię dopiero po upewnieniu się, że nie spowoduje to zagrożenia bezpieczeństwa ruchu drogowego. Kierowca autobusu nie może więc „wyrzucić” się pod koła jadącego już obok niego auta.',
          'Kluczowe ograniczenie egzaminacyjne: obowiązek z art. 18 dotyczy WYŁĄCZNIE obszaru zabudowanego (znak D-42 do D-43) oraz autobusów/trolejbusów komunikacji publicznej (oznakowany przystanek D-15). Poza obszarem zabudowanym zwykły autobus wyjeżdżający z zatoki włącza się do ruchu na zasadach ogólnych (art. 17) — tam nie masz ustawowego obowiązku mu ustępować (z wyjątkiem autobusu szkolnego z art. 18a!).',
        ],
        keyRuleHighlightPl:
            'W obszarze zabudowanym (D-42) MUSISZ ułatwić wjazd autobusowi z przystanku (D-15), gdy włączy kierunkowskaz — aż do zatrzymania. Poza obszarem zabudowanym ten obowiązek nie dotyczy zwykłych autobusów!',
        relatedSignCodes: <String>['D-15', 'D-42', 'D-43'],
        wordTrapWarningPl:
            'Klasyczna pułapka WORD: na zdjęciu autobus stoi w zatoce przystankowej przy drodze poza obszarem zabudowanym (D-43) i ma włączony lewy kierunkowskaz. Czy masz obowiązek zatrzymać się, aby umożliwić mu wjazd? NIE (art. 18 obowiązuje tylko w obszarze zabudowanym)!',
        legalBasisPl: 'Art. 18 ust. 1–2 oraz art. 17 PoRD',
        mnemonicTipPl:
            'Autobus miejski z zatoki = Art. 18 = tylko 18+ w MIEŚCIE (obszar zabudowany D-42)! Poza miastem włącza się jak zwykłe auto.',
        practicalExamplePl:
            'Podczas egzaminu w mieście widzisz autobus na przystanku D-15 z migającym lewym kierunkowskazem: płynnie zdejmujesz nogę z gazu i zatrzymujesz się przed tylną częścią autobusu, jeśli jesteś w stanie bezpiecznie go wpuścić bez gwałtownego hamowania.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Obszar zabudowany + D-15 + kierunkowskaz: zmniejsz prędkość / zatrzymaj się',
            rightLabelPl: 'Przyspieszanie i zajeżdżanie drogi autobusowi w mieście',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Poza obszarem zabudowanym: zwykły autobus włącza się wg art. 17',
            rightLabelPl: 'Wjazd autobusu pod koła bez upewnienia się (art. 18 ust. 2)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy kierujący samochodem osobowym ma ustawowy obowiązek zmniejszyć prędkość lub zatrzymać się, aby umożliwić włączenie się do ruchu autobusowi komunikacji miejskiej z zatoki?',
          optionsPl: <String>[
            'Wyłącznie w obszarze zabudowanym, gdy autobus sygnalizuje taki zamiar kierunkowskazem',
            'Zawsze i na każdej drodze, również na drodze krajowej poza obszarem zabudowanym',
            'Tylko wtedy, gdy autobus ma włączone światła awaryjne',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 18 ust. 1 PoRD nakłada obowiązek ułatwienia wjazdu autobusowi/trolejbusowi z oznaczonego przystanku wyłącznie w obszarze zabudowanym i pod warunkiem sygnalizowania manewru kierunkowskazem.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m16_s05',
        titlePl: 'Autobus szkolny (pomarańczowa tablica) i przewóz dzieci (art. 18a i 57a)',
        bodyParagraphsPl: <String>[
          'Autobus szkolny to pojazd oznaczony z przodu i z tyłu prostokątną POMARAŃCZOWĄ TABLICĄ z czarnym symbolem dzieci, wyposażony m.in. w sygnał zakazu wjazdu (wysuwany/wyświetlany znak STOP) oraz dodatkowe światła ostrzegawcze. Podlega on znacznie surowszej ochronie prawnej niż zwykły autobus miejski.',
          'Zgodnie z art. 18a ust. 1 PoRD kierujący pojazdem zbliżający się do miejsca postoju autobusu szkolnego jest obowiązany: (1) ZATRZYMAĆ SIĘ, o ile kierujący tym autobusem podał sygnał zakazu wjazdu (wyświetlany znak STOP) lub dzieci wsiadają/wysiadają w sytuacji wymagającej zatrzymania, oraz (2) zmniejszyć prędkość, a w razie potrzeby zatrzymać się, aby umożliwić temu autobusowi wjazd na jezdnię lub sąsiedni pas ruchu.',
          'UWAGA NA RÓŻNICĘ WOBEC ART. 18: przepisy art. 18a dotyczące autobusu szkolnego obowiązują ZARÓWNO w obszarze zabudowanym, JAK I POZA obszarem zabudowanym! Ponadto przy omijaniu zwykłego pojazdu oznaczonego kwadratową żółtą tablicą przewozu zorganizowanej grupy dzieci/młodzieży do lat 18 (art. 57a PoRD) w czasie wsiadania lub wysiadania dzieci należy zachować szczególną ostrożność, a w razie potrzeby zatrzymać się.',
        ],
        keyRuleHighlightPl:
            'Autobus szkolny (pomarańczowa tablica + znak STOP) chroniony jest W MIEŚCIE I POZA NIM (art. 18a)! Gdy wyświetla znak STOP lub wsiadają/wysiadają dzieci — masz obowiązek bezwzględnego zatrzymania się.',
        relatedSignCodes: <String>['B-20', 'D-15', 'A-30'],
        wordTrapWarningPl:
            'Pułapka egzaminacyjna: kursanci mylą art. 18 (autobus miejski — tylko obszar zabudowany) z art. 18a (autobus szkolny — cały kraj, miasto i poza miastem)! Gdy autobus szkolny poza miastem wyświetla STOP — stoisz bezwzględnie!',
        legalBasisPl: 'Art. 18a ust. 1–2 oraz art. 57a ust. 1–2 PoRD',
        mnemonicTipPl:
            'Pomarańczowy szkolny = STOP wszędzie (w mieście i na wsi)! Żółta kwadratowa tablica dzieci (art. 57a) = szczególna ostrożność i w razie potrzeby STOP.',
        practicalExamplePl:
            'Jedziesz drogą poza miastem i widzisz stojący na poboczu autobus z pomarańczową tablicą „dzieci” oraz wysuniętym znakiem STOP. Zatrzymujesz samochód i czekasz, aż znak STOP zostanie schowany i autobus bezpiecznie ruszy lub dzieci opuszczą jezdnię.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Autobus szkolny (art. 18a): ochrona w mieście i poza miastem',
            rightLabelPl: 'Wyprzedzanie lub omijanie autobusu szkolnego z wysuniętym znakiem STOP',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Przewóz dzieci art. 57a: szczególna ostrożność przy wsiadaniu/wysiadaniu',
            rightLabelPl: 'Traktowanie autobusu szkolnego jak zwykłego autobusu poza miastem',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Poza obszarem zabudowanym zbliżasz się do stojącego autobusu szkolnego z pomarańczową tablicą, który wyświetla sygnał STOP. Jak masz obowiązek postąpić?',
          optionsPl: <String>[
            'Bezwzględnie zatrzymać się — obowiązek z art. 18a dotyczy zarówno obszaru zabudowanego, jak i poza nim',
            'Zmniejszyć prędkość i ominąć autobus z zachowaniem 1 m odstępu, bo poza miastem art. 18 nie obowiązuje',
            'Zatrzymać się tylko wtedy, gdy na drodze jest linia podwójna ciągła',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 18a PoRD nie ogranicza ochrony autobusu szkolnego do obszaru zabudowanego — przy podaniu sygnału zakazu wjazdu (STOP) kierujący ma obowiązek zatrzymać się na każdej drodze.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m16_s06',
        titlePl: 'Pojazd uprzywilejowany (art. 53 PoRD) — KIEDY dokładnie nim jest?',
        bodyParagraphsPl: <String>[
          'Aby pojazd (karetka pogotowia, policja, straż pożarna, Służba Ochrony Państwa itp.) był w ruchu drogowym POJAZDEM UPRZYWILEJOWANYM w rozumieniu art. 53 PoRD, musi spełniać TRZY warunki jednocześnie: (1) wysyłać sygnały świetlne w postaci NIEBIESKICH świateł błyskowych (w kolumnie na początku/końcu także niebieskie i czerwone), (2) wysyłać sygnały dźwiękowe o ZMIENNYM TONIE oraz (3) mieć włączone światła mijania lub drogowe.',
          'UWAGA NA PUŁAPKĘ EGZAMINACYJNĄ: jeżeli karetka lub radiowóz jedzie wyłącznie z włączonymi NIEBIESKIMI światłami błyskowymi, ale BEZ sygnałów dźwiękowych o zmiennym tonie — NIE jest w tej chwili pojazdem uprzywilejowanym! (Wyjątek ustawowy dotyczy wyłącznie środkowych pojazdów w kolumnie pojazdów uprzywilejowanych, gdzie syrenę ma pojazd otwierający i zamykający kolumnę).',
          'Każdy uczestnik ruchu (art. 9 ust. 1) jest obowiązany ułatwić przejazd pojazdu uprzywilejowanego, w szczególności przez niezwłoczne usunięcie się z jego drogi, a w razie potrzeby zatrzymanie się. Kierujący pojazdem uprzywilejowanym może nie stosować się do przepisów o ruchu pojazdów, zatrzymaniu, postoju oraz znaków i sygnałów — pod warunkiem zachowania szczególnej ostrożności (nie zwalnia go to jednak z odpowiedzialności za bezpieczeństwo!).',
        ],
        keyRuleHighlightPl:
            'Pojazd uprzywilejowany = NIEBIESKIE światła błyskowe + SYGNAŁ DŹWIĘKOWY o zmiennym tonie + światła mijania/drogowe JEDNOCZEŚNIE! Sama niebieska lampa bez syreny (poza kolumną) NIE daje statusu uprzywilejowanego.',
        relatedSignCodes: <String>['A-30', 'D-3', 'B-25'],
        wordTrapWarningPl:
            'Klasyk WORD za 3 pkt: na filmie jedzie radiowóz na samych niebieskich „kogutach”, ale bez dźwięku syreny — czy jest pojazdem uprzywilejowanym? NIE! Oba sygnały (niebieski błysk + zmienny dźwięk) muszą działać jednocześnie!',
        legalBasisPl: 'Art. 2 pkt 38, art. 9 ust. 1 oraz art. 53 ust. 1–2 PoRD',
        mnemonicTipPl:
            'Uprzywilejowany = 3 w 1: NIEBIESKIE światło + DŹWIĘK zmienny + MIJANIA/DROGOWE. Brak dźwięku = brak przywileju!',
        practicalExamplePl:
            'Na egzaminie widzisz w lusterku karetkę z niebieskim błyskiem i syreną zbliżającą się do skrzyżowania: nie hamuj gwałtownie na środku pasa blokując przejazd, lecz zjedź maksymalnie do prawej krawędzi (lub zgodnie z korytarzem życia) i zatrzymaj się, przepuszczając ją.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Niebieskie błyski + syrena o zmiennym tonie + mijania/drogowe = UPRZYWILEJOWANY',
            rightLabelPl: 'Same niebieskie błyski bez sygnału dźwiękowego (pojedyncze auto)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Niezwłoczne usunięcie się z drogi i ewentualne zatrzymanie',
            rightLabelPl: 'Wyprzedzanie pojazdu uprzywilejowanego na obszarze zabudowanym (zakaz art. 24 ust. 11)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy pojedynczy radiowóz policji jest pojazdem uprzywilejowanym w rozumieniu ustawy Prawo o ruchu drogowym?',
          optionsPl: <String>[
            'Gdy wysyła jednocześnie niebieskie światła błyskowe i sygnały dźwiękowe o zmiennym tonie oraz ma włączone światła mijania lub drogowe',
            'Zawsze, gdy ma włączone same niebieskie światła błyskowe na dachu',
            'Wystarczy, że używa sygnałów dźwiękowych oraz świateł awaryjnych',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 53 ust. 1 PoRD wymaga jednoczesnego spełnienia trzech warunków: niebieskich świateł błyskowych, sygnałów dźwiękowych o zmiennym tonie oraz włączonych świateł mijania lub drogowych.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m16_s07',
        titlePl: 'Pojazd z żółtymi sygnałami błyskowymi (art. 54 PoRD)',
        bodyParagraphsPl: <String>[
          'Pojazd wykonujący na drodze prace porządkowe, remontowe lub modernizacyjne (np. pługopiaskarka, zamiatarka, śmieciarka, pojazd służby drogowej), pojazd pomocy drogowej (holownik) oraz pojazd pilotujący przejazd nienormatywny wysyła ŻÓŁTE SYGNAŁY BŁYSKOWE.',
          'Zapamiętaj raz na zawsze: pojazd wysyłający żółte sygnały błyskowe NIE JEST POJAZDEM UPRZYWILEJOWANYM! Nie daje mu to prawa przejazdu na czerwonym świetle ani pierwszeństwa na skrzyżowaniu przed innymi pojazdami.',
          'Inni uczestnicy ruchu NIE mają ustawowego obowiązku ustępowania mu pierwszeństwa (poza ogólnymi zasadami znaków), ale mają obowiązek zachować SZCZEGÓLNĄ OSTROŻNOŚĆ podczas jego wymijania i omijania. Z kolei pojazd wykonujący prace na drodze (np. pług lub kosiarka) może wyjątkowo nie stosować się do zakazów poruszania się po pasie rozdzielającym, chodniku czy wjazdu pod zakaz — o ile wykonuje tam prace i zachowuje szczególną ostrożność.',
        ],
        keyRuleHighlightPl:
            'Żółte światła błyskowe (pomoc drogowa, śmieciarka, pług, pilot) = NIE JEST pojazdem uprzywilejowanym! Nie musisz mu ustępować pierwszeństwa, ale zachowujesz szczególną ostrożność.',
        relatedSignCodes: <String>['A-30', 'A-14', 'B-25'],
        wordTrapWarningPl:
            'Pułapka WORD za 3 pkt: na skrzyżowaniu równorzędnym z lewej strony nadjeżdża pługopiaskarka lub pomoc drogowa z włączonym żółtym „kogutem”. Czy musisz jej ustąpić? NIE — obowiązuje zasada prawej ręki, bo żółty błysk nie czyni pojazdu uprzywilejowanym!',
        legalBasisPl: 'Art. 54 ust. 1–4 PoRD',
        mnemonicTipPl:
            'NIEBIESKI (+ syrena) = UPRZYWILEJOWANY (ustępujesz!). ŻÓŁTY = ROBOCZY / POMOC (NIE jest uprzywilejowany, tylko szczególna ostrożność!).',
        practicalExamplePl:
            'Podczas jazdy w zimie omijasz pługopiaskarkę z żółtym kogutem, zachowując szczególną ostrożność i większy odstęp boczny ze względu na szeroki lemiesz oraz rozrzucaną sól.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Żółty błysk (art. 54): szczególna ostrożność przy omijaniu/wymijaniu',
            rightLabelPl: 'Traktowanie pomocy drogowej lub śmieciarki jako pojazdu uprzywilejowanego',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Niebieski błysk + syrena (art. 53): obowiązek ustąpienia drogi',
            rightLabelPl: 'Wymuszanie pierwszeństwa przez pojazd z żółtym światłem na skrzyżowaniu',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy pojazd pomocy drogowej z włączonymi żółtymi sygnałami błyskowymi jest pojazdem uprzywilejowanym?',
          optionsPl: <String>[
            'Nie — żółte sygnały błyskowe ostrzegają o utrudnieniu i nakazują szczególną ostrożność, ale nie dają statusu uprzywilejowanego',
            'Tak, pod warunkiem że holuje inny pojazd',
            'Tak, ale tylko na autostradach i drogach ekspresowych',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 54 PoRD żółte sygnały błyskowe nie nadają statusu pojazdu uprzywilejowanego (ten wymaga niebieskich świateł i syreny z art. 53).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m16_s08',
        titlePl: 'Korytarz życia (art. 9 ust. 2 PoRD) — zasada 2 vs 3 i więcej pasów',
        bodyParagraphsPl: <String>[
          'W warunkach zwiększonego natężenia ruchu utrudniającego swobodny przejazd pojazdu uprzywilejowanego (korek/zator) każdy kierujący ma obowiązek utworzyć KORYTARZ ŻYCIA (art. 9 ust. 2 PoRD). Kierunek zjazdu zależy od liczby pasów ruchu w tym samym kierunku:',
          '1) Na jezdni o DWÓCH pasach ruchu w tym samym kierunku: kierujący na lewym pasie zjeżdża maksymalnie do LEWEJ krawędzi jezdni, a kierujący na prawym pasie zjeżdża maksymalnie do PRAWEJ krawędzi jezdni. 2) Na jezdni o TRZECH lub WIĘCEJ pasach ruchu w tym samym kierunku: TYLKO kierujący ze skrajnego lewego pasa zjeżdżają w LEWO, a kierujący ze WSZYSTKICH pozostałych pasów (środkowego i prawego) zjeżdżają maksymalnie w PRAWO!',
          'Art. 9 ust. 3 PoRD wprowadza ponadto BEZWZGLĘDNY ZAKAZ jazdy za pojazdem uprzywilejowanym w utworzonym korytarzu życia (chyba że kierujący pojazdem ratowniczym lub zarządca drogi wyda wyraźne polecenie inaczej). Za jazdę korytarzem życia lub blokowanie przejazdu grozi wysoki mandat i punkty karne!',
        ],
        keyRuleHighlightPl:
            'Korytarz życia: na 2 pasach lewy w lewo, prawy w prawo. Na 3+ pasach TYLKO skrajny lewy w lewo, WSZYSTKIE pozostałe w prawo! Bezwzględny zakaz jazdy za karetką w korytarzu życia!',
        relatedSignCodes: <String>['D-3', 'A-30'],
        wordTrapWarningPl:
            'Pułapka WORD na 3 pasach: środkowy pas ZAWSZE zjeżdża w PRAWO (nigdy w lewo!), aby korytarz powstał zawsze między skrajnym lewym a środkowym pasem. Zobacz na schemacie poniżej!',
        legalBasisPl: 'Art. 9 ust. 2–3 PoRD',
        mnemonicTipPl:
            'Zasada prawej ręki na dłoni: KCIUK (lewy pas) odchylasz w LEWO, a wszystkie 4 pozostałe PALCE (inne pasy) w PRAWO — przerwa między kciukiem a palcami to KORYTARZ ŻYCIA!',
        practicalExamplePl:
            'Stojąc w korku na autostradzie lub 3-pasmowej arterii w mieście, już w momencie zatrzymywania zostaw lekko skręcone koła ku odpowiedniej krawędzi (lewy pas w lewo, reszta w prawo), aby nie blokować przejazdu karetce nawet zanim usłyszysz syrenę.',
        visualDiagramId: 'emergency_corridor',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: '3+ pasy: skrajny lewy -> LEWO; środkowy i prawy -> PRAWO',
            rightLabelPl: 'Zjeżdżanie środkowym pasem w lewo lub blokowanie przerwy',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zjechanie na krawędź / pas awaryjny, by przepuścić karetkę',
            rightLabelPl: 'Wjazd w korytarz życia tuż za jadącą karetką (art. 9 ust. 3)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Stoisz w korku na środkowym pasie jezdni trzypasmowej (trzy pasy w jednym kierunku). W którą stronę zjeżdżasz, tworząc korytarz życia?',
          optionsPl: <String>[
            'W prawo — bo przy 3 i więcej pasach tylko skrajny lewy pas zjeżdża w lewo, a wszystkie pozostałe w prawo',
            'W lewo, razem z pasem skrajnym lewym',
            'Zostajesz na środku swojego pasa, a rozsuwają się tylko pasy zewnętrzne',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 9 ust. 2 pkt 2 PoRD na jezdni mającej więcej niż dwa pasy ruchu w jednym kierunku kierujący na lewym pasie usuwają się w lewo, a kierujący na pozostałych pasach (w tym środkowym) usuwają się w prawo.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m16_s09',
        titlePl: 'Kolumna pieszych, wojskowa i rowerzystów (art. 12 i 32 PoRD)',
        bodyParagraphsPl: <String>[
          'Kierującemu pojazdem bezwzględnie ZABRANIA SIĘ wjeżdżania między jadące w kolumnie rowery lub wózki rowerowe, a także między pojazdy kolumny wojskowej czy kolumny pojazdów uprzywilejowanych (art. 32 ust. 6 PoRD). Liczba rowerów jadących w zorganizowanej kolumnie nie może przekraczać 15, a odległość między jadącymi kolumnami rowerzystów musi wynosić co najmniej 200 m (aby samochody mogły je bezpiecznie wyprzedzać).',
          'Kolumna pieszych (art. 12 PoRD) idąca po jezdni porusza się PRAWĄ STRONĄ JEZDNI (odwrotnie niż pojedynczy pieszy poza chodnikiem, który idzie lewą stroną!). Liczba pieszych idących obok siebie w kolumnie nie może przekraczać 4 (w kolumnie wojskowej — 6, o ile nie zajmują więcej niż połowy szerokości jezdni).',
          'Dzieci w wieku do 10 lat mogą iść w kolumnie wyłącznie dwójkami pod nadzorem co najmniej jednej osoby pełnoletniej (nie dotyczy jazdy na rowerze po zmierzchu itp. bez opieki). W warunkach niedostatecznej widoczności kolumna pieszych idąca jezdnią musi być oznaczona z przodu po lewej stronie białą latarką, a z tyłu po lewej stronie czerwoną latarką (przy długości powyżej 20 m — dodatkowe białe światła z boku co max 10 m).',
        ],
        keyRuleHighlightPl:
            'ZAKAZ wjeżdżania między pojazdy kolumny (rowerowej, wojskowej, uprzywilejowanej)! Max 15 rowerów w kolumnie (odstęp 200 m). Kolumna pieszych idzie PRAWĄ stroną jezdni (max 4 obok siebie; wojskowa 6).',
        relatedSignCodes: <String>['A-30', 'B-25', 'A-24'],
        wordTrapWarningPl:
            'Pułapka WORD: pojedynczy pieszy idzie poboczem/jezdnią LEWĄ stroną, ale zorganizowana KOLUMNA PIESZYCH idzie PRAWĄ stroną jezdni (tak jak pojazdy)! Pamiętaj też, że nie wolno przecinać jadącej kolumny wojskowej ani rowerowej!',
        legalBasisPl: 'Art. 12 ust. 1–7 oraz art. 32 ust. 1–6 PoRD',
        mnemonicTipPl:
            'Kolumna rowerów = max 15 sztuk, odstęp 200 m. Kolumna pieszych = PRAWA strona jezdni, max 4 w rzędzie (dzieci do 10 lat = dwójkami).',
        practicalExamplePl:
            'Wyprzedzasz na drodze krajowej kolumnę 10 kolarzy jadących jeden za drugim — wyprzedzasz całą kolumnę jednym płynnym manewrem z zachowaniem minimum 1 m odstępu, nie wciskając się między kolarzy z naprzeciwka.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Kolumna pieszych: prawa strona jezdni (max 4 obok siebie)',
            rightLabelPl: 'Wjeżdżanie między pojazdy kolumny wojskowej lub rowerzystów',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Kolumna rowerzystów: max 15 rowerów, odstęp 200 m między kolumnami',
            rightLabelPl: 'Prowadzenie kolumny dzieci do 10 lat czwórkami po jezdni',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Którą stroną jezdni porusza się zorganizowana kolumna pieszych (powyżej 10 lat)?',
          optionsPl: <String>[
            'Prawą stroną jezdni (zgodnie z kierunkiem ruchu pojazdów)',
            'Lewą stroną jezdni, tak samo jak pojedynczy pieszy',
            'Dowolną stroną jezdni w zależności od natężenia ruchu',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 12 ust. 1 PoRD stanowi, że kolumna pieszych (z wyjątkiem pieszych w wieku do 10 lat idących po chodniku/drodze dla pieszych) porusza się po jezdni wyłącznie prawą stroną.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m16_s10',
        titlePl: 'Podsumowanie Modułu 16 i mikro-test mistrzowski WORD',
        bodyParagraphsPl: <String>[
          'Podsumowanie czterech filarów Modułu 16 przed egzaminem państwowym WORD: (1) PRZEJAZDY KOLEJOWE: słupki G-1a/b/c = 300/200/100 m, A-9 z zaporami, A-10 bez zapór, G-3/G-4 (1 lub więcej torów). 4 zakazy art. 28 ust. 3 (w tym zakaz wjazdu podczas opuszczania i podnoszenia zapór!). Gdy utkniesz między rogatkami: wyłam szlaban! Gdy auto zgaśnie: ewakuacja + 112 + ID z żółtej naklejki.',
          '(2) AUTOBUSY I TRAMWAJE: zwykły autobus miejski (art. 18) — ułatwiasz wyjazd z zatoki D-15 TYLKO w obszarze zabudowanym! Autobus szkolny z pomarańczową tablicą (art. 18a) — obowiązek zatrzymania przed znakiem STOP W MIEŚCIE I POZA NIM! (3) POJAZDY UPRZYWILEJOWANE vs ŻÓŁTE: uprzywilejowany (art. 53) = niebieskie błyski + syrena o zmiennym tonie + światła mijania/drogowe jednocześnie. Żółte błyski (art. 54) = NIE jest uprzywilejowany.',
          '(4) KORYTARZ ŻYCIA I KOLUMNY: na 2 pasach lewy w lewo, prawy w prawo; na 3+ pasach TYLKO lewy w lewo, WSZYSTKIE pozostałe w prawo. Zakaz jazdy za karetką w korytarzu życia (art. 9 ust. 3). Zakaz wjeżdżania pomiędzy rowery lub pojazdy kolumny wojskowej (max 15 rowerów, odstęp 200 m).',
        ],
        keyRuleHighlightPl:
            'Kluczowe liczby Modułu 16: 300/200/100 m (G-1a/b/c), 112 + ID (żółta naklejka), art. 18 (tylko D-42), art. 18a (wszędzie), art. 53 (niebieski+syrena), 3+ pasy (tylko lewy w lewo), 15 rowerów / 200 m.',
        relatedSignCodes: <String>['A-9', 'A-10', 'G-1a', 'G-3', 'D-15', 'D-42'],
        wordTrapWarningPl:
            'Zestaw 3 pewniaków WORD za 3 pkt każdy: (1) Brak syreny w pojedynczym radiowozie = nie jest uprzywilejowany, (2) Autobus miejski poza D-42 = brak obowiązku wpuszczania, (3) Środkowy pas w korytarzu życia = ZAWSZE w prawo!',
        legalBasisPl:
            'Art. 9, art. 12, art. 18, art. 18a, art. 28, art. 32, art. 53, art. 54 i art. 57a PoRD',
        mnemonicTipPl:
            'Szybka mantra przed testem: Kolej = wyłam szlaban + 112; Miejski = w mieście; Szkolny = wszędzie; Żółty = nieuprzywilejowany; Korytarz = kciuk w lewo, reszta w prawo!',
        practicalExamplePl:
            'Po przerobieniu Modułu 16 rozwiąż test modułowy (12 pytań z bazy Ministerstwa) — zwracaj szczególną uwagę na to, czy na zdjęciu widać znak D-42/D-43 przy autobusie oraz czy radiowóz ma włączony sygnał dźwiękowy.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Niebieski błysk + syrena (art. 53) = uprzywilejowany',
            rightLabelPl: 'Żółty błysk (art. 54) lub sam niebieski bez syreny',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Autobus szkolny STOP (art. 18a): zatrzymanie w mieście i poza nim',
            rightLabelPl: 'Jazda za karetką w korytarzu życia lub wjazd w kolumnę',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Które z poniższych stwierdzeń dotyczących przejazdów kolejowych, autobusów i korytarza życia jest w 100% prawdziwe?',
          optionsPl: <String>[
            'W korytarzu życia na jezdni 3-pasmowej tylko skrajny lewy pas zjeżdża w lewo, autobus miejski ma pierwszeństwo wyjazdu z przystanku tylko w obszarze zabudowanym, a uwięziony na przejeździe wyłamuje rogatkę',
            'W korytarzu życia na jezdni 3-pasmowej pas środkowy zjeżdża w lewo, a autobus miejski ma pierwszeństwo wyjazdu na każdej drodze',
            'Pojazd z żółtymi światłami błyskowymi jest uprzywilejowany i wolno mu jechać za karetką w korytarzu życia',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Wszystkie trzy reguły (korytarz życia: tylko skrajny lewy w lewo; art. 18: autobus miejski tylko w obszarze zabudowanym; art. 28/PKP: wyłamanie rogatki przy utknięciu) są zgodne z PoRD 2026.',
        ),
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module17 = OskModule(
    moduleNumber: 17,
    id: 'osk_module_17',
    titlePl: 'Autostrady (D-9), drogi ekspresowe (D-7), tunele i awaria',
    subtitlePl:
        'Zasady ruchu na A i S, odstęp 5 m w tunelu (D-37), ustawianie trójkąta ostrzegawczego i holowanie',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[15],
    topicKeywordsPl: <String>[
      'autostrada',
      'droga ekspresowa',
      'tunel',
      'trójkąt ostrzegawczy',
      'holowanie',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m17_s01',
        titlePl: 'Autostrady, tunele i sygnalizowanie awarii pojazdu',
        bodyParagraphsPl: <String>[
          'W tunelu (D-37) podczas zatrzymania w zatorze należy zachować odstęp co najmniej 5 metrów od poprzedzającego pojazdu.',
          'Trójkąt ostrzegawczy w razie awarii ustawia się w odległości 100 m za pojazdem na autostradzie i drodze ekspresowej, 30–50 m poza obszarem zabudowanym oraz bezpośrednio za pojazdem (do 1 m) w obszarze zabudowanym.',
        ],
        keyRuleHighlightPl:
            'Holowanie pojazdu przez inny pojazd na autostradzie jest zabronione — dozwolone jest wyłącznie usuwanie uszkodzonego pojazdu przez pojazd pomocy drogowej.',
        relatedSignCodes: <String>['D-9', 'D-7', 'D-37'],
        wordTrapWarningPl:
            'Linka holownicza przy połączeniu giętkim musi mieć długość od 4 m do 6 m i być oznaczona chorągiewką lub biało-czerwonymi pasami.',
        legalBasisPl: 'Art. 31, art. 47a i art. 50 Ustawy Prawo o ruchu drogowym',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module18 = OskModule(
    moduleNumber: 18,
    id: 'osk_module_18',
    titlePl: 'Światła zewnętrzne pojazdu i jazda w trudnych warunkach',
    subtitlePl:
        '9 rodzajów świateł zewnętrznych, światła do jazdy dziennej vs mijania, przeciwmgłowe tylne (< 50 m) i długie',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[16],
    topicKeywordsPl: <String>[
      'światła mijania',
      'światła dzienne',
      'przeciwmgłowe',
      'drogowe',
      'mgła',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m18_s01',
        titlePl: 'Obowiązkowe używanie świateł i jazda we mgle',
        bodyParagraphsPl: <String>[
          'Od zmierzchu do świtu oraz w warunkach zmniejszonej przejrzystości powietrza (mgła, opady) kierujący ma obowiązek używać świateł mijania (nie świateł do jazdy dziennej!).',
          'Tylnych świateł przeciwmgłowych wolno używać wyłącznie wtedy, gdy zmniejszona przejrzystość powietrza ogranicza widoczność na odległość mniejszą niż 50 m.',
        ],
        keyRuleHighlightPl:
            'Po poprawie widoczności powyżej 50 m kierujący ma obowiązek niezwłocznie wyłączyć tylne światło przeciwmgłowe.',
        relatedSignCodes: <String>['A-15', 'A-30'],
        wordTrapWarningPl:
            'Światła do jazdy dziennej świecą tylko z przodu pojazdu (bez tylnych pozycyjnych) i wolno ich używać wyłącznie w dzień przy normalnej przejrzystości powietrza.',
        legalBasisPl: 'Art. 30 i art. 51 Ustawy Prawo o ruchu drogowym',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module19 = OskModule(
    moduleNumber: 19,
    id: 'osk_module_19',
    titlePl: 'Przewóz osób, dzieci, ładunków oraz przyczepy (B / Kod 96 / B+E)',
    subtitlePl:
        'Foteliki (< 150 cm / 135 cm), wyłączenie poduszki powietrznej, pasy, ładunki (0,5 m / 2,0 m) oraz przyczepy',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[17, 18],
    topicKeywordsPl: <String>[
      'przewóz dzieci',
      'fotelik',
      'pasy bezpieczeństwa',
      'ładunek',
      'przyczepa',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m19_s01',
        titlePl: 'Przewóz dzieci, ładunki wystające i limity DMC przyczep',
        bodyParagraphsPl: <String>[
          'Dziecko mające mniej niż 150 cm wzrostu przewozi się w foteliku bezpieczeństwa (z przodu tyłem do kierunku jazdy wyłącznie przy wyłączonej poduszce powietrznej).',
          'Ładunek nie może wystawać z przodu pojazdu na więcej niż 0,5 m od przedniej płaszczyzny (i 1,5 m od siedzenia kierowcy) oraz z tyłu na więcej niż 2,0 m.',
        ],
        keyRuleHighlightPl:
            'Kategoria B uprawnia do kierowania pojazdem o DMC do 3,5 t wraz z przyczepą lekką (DMC do 750 kg — łącznie do 4,25 t) lub cięższą przyczepą, jeśli suma DMC zespołu nie przekracza 3,5 t.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
            'Z kodem 96 w prawie jazdy kat. B suma DMC zespołu pojazdów (auto + przyczepa inna niż lekka) może wynosić do 4,25 t.',
        legalBasisPl: 'Art. 39, art. 61 PoRD oraz art. 6 Ustawy o kierujących pojazdami',
        minimumReadSeconds: 30,
      ),
    ],
  );
}
