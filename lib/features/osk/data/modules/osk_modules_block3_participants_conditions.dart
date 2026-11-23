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
        'Kategorie przejazdów, słupki G-1a/b/c, utknięcie między rogatkami, art. 18 (autobus) oraz korytarz życia',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[14],
    topicKeywordsPl: <String>[
      'przejazd kolejowy',
      'G-1a',
      'tramwaj',
      'autobus',
      'uprzywilejowany',
      'korytarz życia',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m16_s01',
        titlePl: 'Przejazdy kolejowe, autobus z przystanku i korytarz życia',
        bodyParagraphsPl: <String>[
          'Słupki wskaźnikowe G-1a, G-1b i G-1c informują o zbliżaniu się do przejazdu kolejowego odpowiednio w odległości około 300 m, 200 m i 100 m.',
          'W obszarze zabudowanym kierujący musi ułatwić włączenie się do ruchu autobusowi sygnalizującemu zamiar wyjazdu z zatoki lub przystanku.',
        ],
        keyRuleHighlightPl:
            'W warunkach zatoru na drodze wielopasmowej pojazdy na lewym pasie zjeżdżają maksymalnie do lewej krawędzi, a na pozostałych pasach do prawej — tworząc korytarz życia.',
        relatedSignCodes: <String>['G-1a', 'G-3', 'G-4'],
        wordTrapWarningPl:
            'Jeśli pojazd utknie między opuszczonymi rogatkami na przejeździe kolejowym, należy wyłamać rogatkę pojazdem i jak najszybciej opuścić torowisko.',
        legalBasisPl: 'Art. 9, art. 18 i art. 28 Ustawy Prawo o ruchu drogowym',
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
