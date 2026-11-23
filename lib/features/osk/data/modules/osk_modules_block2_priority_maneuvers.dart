import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Blok II Kursu Teoretycznego OSK (Moduły 09–14, łącznie 9 godzin lekcyjnych):
/// Skrzyżowania, pierwszeństwo przejazdu, prędkość, manewry drogowe oraz parkowanie.
abstract final class OskModulesBlock2PriorityManeuvers {
  static const int expectedModulesCount = 6;
  static const int expectedTotalLegalHours = 9;

  static const List<OskModule> modules = <OskModule>[
    _module09,
    _module10,
    _module11,
    _module12,
    _module13,
    _module14,
  ];

  static const OskModule _module09 = OskModule(
    moduleNumber: 9,
    id: 'osk_module_09',
    titlePl: 'Pierwszeństwo na skrzyżowaniach cz. 1 — równorzędne i reguły bazowe',
    subtitlePl:
        'Reguła prawej ręki (A-5), skręt w lewo, piesi i rowerzyści, tramwaj na równorzędnym, art. 25 ust. 4 oraz włączanie do ruchu',
    legalHoursCount: 2,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[6, 7],
    topicKeywordsPl: <String>[
      'skrzyżowanie równorzędne',
      'prawa ręka',
      'skręt w lewo',
      'tramwaj',
      'art. 25',
      'włączanie się do ruchu',
      'kierunkowskaz',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m09_s01',
        titlePl: 'Złota Reguła Prawej Ręki (art. 25 ust. 1 PoRD)',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 25 ust. 1 Prawa o ruchu drogowym kierujący pojazdem, zbliżając się do skrzyżowania, jest obowiązany zachować szczególną ostrożność i ustąpić pierwszeństwa pojazdowi nadjeżdżającemu z prawej strony.',
          'Zasada prawej ręki obowiązuje zawsze na skrzyżowaniu równorzędnym (oznakowanym znakiem A-5 lub całkowicie pozbawionym znaków określających pierwszeństwo) oraz wtedy, gdy sygnalizacja świetlna jest wyłączona albo nadaje migający sygnał żółty i brak jest znaków pierwszeństwa.',
          'Co niezwykle ważne na egzaminie WORD: reguła prawej ręki działa również pomiędzy dwoma pojazdami znajdującymi się na wlotach równorzędnych skrzyżowania ze znakami łamanego pierwszeństwa (D-1 z T-6a lub A-7 z T-6c) — czyli gdy oba jadą drogą z pierwszeństwem albo oba drogą podporządkowaną.',
        ],
        keyRuleHighlightPl:
            'Prawa strona wolna = masz pierwszeństwo (z wyjątkiem pojazdu szynowego, który na równorzędnym jedzie przed Tobą nawet z lewej).',
        relatedSignCodes: <String>['A-5', 'D-1', 'A-7', 'T-6a', 'T-6c'],
        wordTrapWarningPl:
            'Droga asfaltowa i droga z kostki brukowej na skrzyżowaniu bez znaków są RÓWNORZĘDNE! Nawierzchnia utwardzona (kostka, płyty, asfalt) nie daje pierwszeństwa — decyduje prawa ręka.',
        legalBasisPl: 'Art. 25 ust. 1 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Prawa wolna — droga wolna”: zawsze najpierw spójrz w prawo, czy nikt stamtąd nie nadjeżdża.',
        practicalExamplePl:
            'Wjeżdżasz na osiedlowe skrzyżowanie bez żadnych znaków. Z prawej strony wyjeżdża inny samochód osobowy — zatrzymujesz się i przepuszczasz go, nawet jeśli jedziesz szerszą ulicą.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Skrzyżowanie równorzędne (A-5 lub brak znaków): działa prawa ręka',
            rightLabelPl: 'Znak D-1 przed skrzyżowaniem: prawa ręka nie rozstrzyga z podporządkowaną',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Dwa auta na grubej linii T-6a lub dwa na cienkiej T-6c: działa prawa ręka',
            rightLabelPl: 'Wyjazd z drogi gruntowej lub strefy zamieszkania D-40: włączanie do ruchu',
          ),
        ],
        visualDiagramId: 'broken_priority_t6',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się do skrzyżowania z wyłączoną sygnalizacją świetlną, na którym nie ma żadnych znaków pionowych pierwszeństwa. Kiedy ustępujesz pojazdowi kołowemu?',
          optionsPl: <String>[
            'Gdy nadjeżdża z prawej strony (reguła prawej ręki)',
            'Tylko gdy jedzie drogą o szerszej jezdni',
            'Wyłącznie gdy nadjeżdża z lewej strony',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Brak sygnalizacji i znaków pierwszeństwa czyni skrzyżowanie równorzędnym — obowiązuje art. 25 ust. 1 PoRD (prawa ręka).',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m09_s02',
        titlePl: 'Skręt w lewo na skrzyżowaniu równorzędnym i ze znakami',
        bodyParagraphsPl: <String>[
          'Art. 25 ust. 1 PoRD nakazuje kierującemu skręcającemu w lewo ustąpić pierwszeństwa pojazdom jadącym z kierunku przeciwnego na wprost oraz skręcającym w prawo.',
          'Zasada ta wynika bezpośrednio z reguły prawej ręki: w trakcie wykonywania skrętu w lewo ustawiasz swój pojazd bokiem do kierunku przeciwnego, więc nadjeżdżający z naprzeciwka stają się pojazdami z Twojej prawej strony.',
          'Oznacza to, że skręcając w lewo (zarówno na skrzyżowaniu równorzędnym, jak i mając zielone światło S-1 lub jadąc drogą z pierwszeństwem D-1), ustępujesz kolejno: 1. Pojazdom z prawej (na równorzędnym / tej samej randze), 2. Jadącym z naprzeciwka na wprost, 3. Jadącym z naprzeciwka skręcającym w swoje prawo.',
        ],
        keyRuleHighlightPl:
            'Skręt w lewo = ustępujesz 1) z prawej, 2) z naprzeciwka na wprost, 3) z naprzeciwka skręcającym w ich prawo.',
        relatedSignCodes: <String>['A-5', 'D-1', 'S-1'],
        wordTrapWarningPl:
            'Zielone światło na sygnalizatorze ogólnym S-1 NIE oznacza bezkolizyjnego skrętu w lewo! Nadjeżdżający z naprzeciwka też mają zielone i jadąc na wprost lub w prawo mają przed Tobą pierwszeństwo.',
        legalBasisPl: 'Art. 25 ust. 1 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Lewy czeka na prosto i w prawo z przeciwka” — dopiero bezkolizyjna strzałka S-3 zwalnia z tego obowiązku.',
        practicalExamplePl:
            'Stoisz na środku skrzyżowania na zielonym S-1 z włączonym lewym kierunkowskazem. Z naprzeciwka jedzie auto prosto i drugie skręca w swoje prawo — oba mają przed Tobą pierwszeństwo.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Sygnalizator S-3 (strzałka w lewo): skręt bezkolizyjny, naprzeciwko stoi',
            rightLabelPl: 'Sygnalizator S-1 (zielone koło): skręt kolizyjny, ustępujesz z naprzeciwka',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Naprzeciwko skręca w swoje prawo: ma pierwszeństwo przed Twoim lewoskrętem',
            rightLabelPl: 'Wymuszanie przejazdu przed autem z przeciwka jadącym na wprost: błąd WORD',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Masz zielone światło na sygnalizatorze S-1 i skręcasz w lewo. Z naprzeciwka zbliża się samochód, który sygnalizuje skręt w swoje prawo (w tę samą drogę, w którą Ty wjeżdżasz). Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Samochód z naprzeciwka skręcający w swoje prawo',
            'Ty, ponieważ masz krótszą drogę skrętu',
            'Ten, kto ma większą prędkość',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 25 ust. 1 PoRD: skręcający w lewo ustępuje zarówno jadącym z kierunku przeciwnego na wprost, jak i skręcającym w prawo.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m09_s03',
        titlePl: 'Skręt w prawo i w lewo względem pieszych i rowerzystów (art. 26 i 27)',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 26 ust. 2 PoRD kierujący pojazdem, który skręca w drogę poprzeczną, jest obowiązany ustąpić pierwszeństwa pieszemu przechodzącemu na skrzyżowaniu przez jezdnię drogi, na którą wjeżdża.',
          'Ten obowiązek działa ZAWSZE — nawet wtedy, gdy na drodze poprzecznej nie ma wyznaczonego przejścia dla pieszych (brak znaków D-6 i brak namalowanej zebry P-10)! Jeśli pieszy idzie wzdłuż Twojej ulicy i przechodzi przez drogę poprzeczną, w którą skręcasz, musisz go przepuścić.',
          'Analogicznie art. 27 ust. 1a PoRD zobowiązuje kierującego skręcającego w drogę poprzeczną do ustąpienia pierwszeństwa rowerzyście, użytkownikowi hulajnogi elektrycznej lub urządzenia transportu osobistego jadącemu na wprost po jezdni, pasie ruchu dla rowerów, drodze dla rowerów lub innej części drogi, którą zamierza opuścić.',
        ],
        keyRuleHighlightPl:
            'Skręcając w drogę poprzeczną, ZAWSZE ustępujesz pieszemu na tej drodze (nawet bez zebry!) oraz rowerzyście jadącemu na wprost.',
        relatedSignCodes: <String>['D-6', 'D-6a', 'D-6b', 'S-1'],
        wordTrapWarningPl:
            'Wielka pułapka na egzaminie: brak białych pasów P-10 na wlocie drogi poprzecznej nie daje Ci pierwszeństwa przed pieszym! Przy skręcie pieszy ma tam pierwszeństwo z mocy art. 26 ust. 2.',
        legalBasisPl: 'Art. 26 ust. 2 oraz art. 27 ust. 1a Ustawy PoRD',
        mnemonicTipPl:
            '„Skręcasz w poprzeczną = gość jest u siebie”: spójrz w martwe pole i lusterko prawe przed każdym skrętem, czy nie nadjeżdża rowerzysta ani nie idzie pieszy.',
        practicalExamplePl:
            'Na zielonym świetle S-1 skręcasz w prawo. Równolegle po drodze dla rowerów (lub pasie rowerowym) jedzie rowerzysta na wprost, a przez drogę poprzeczną bez pasów idzie pieszy — zatrzymujesz się przed ścieżką/pieszym.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Skręt w prawo/lewo: ustępujesz pieszemu przez drogę poprzeczną nawet bez P-10',
            rightLabelPl: 'Przejeżdżanie przed rowerzystą jadącym prosto pasem rowerowym przy skręcie',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Sprawdzenie prawego lusterka i przez ramię („martwe pole”) przed skrętem w prawo',
            rightLabelPl: 'Wjazd na przejazd dla rowerów i zablokowanie go w oczekiwaniu na zjazd',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Skręcasz w prawo w osiedlową drogę poprzeczną, na której nie ma namalowanego przejścia dla pieszych. Przez tę jezdnię przechodzi pieszy. Czy musisz mu ustąpić?',
          optionsPl: <String>[
            'Tak — art. 26 ust. 2 PoRD nakazuje ustąpić pieszemu zawsze przy skręcie w drogę poprzeczną',
            'Nie, jeśli nie ma znaków D-6 i P-10',
            'Tylko wtedy, gdy pieszy macha ręką',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Obowiązek ustąpienia pieszemu przy skręcie w drogę poprzeczną obowiązuje na każdym skrzyżowaniu niezależnie od obecności zebry.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m09_s04',
        titlePl: 'Tramwaj na skrzyżowaniu równorzędnym (art. 25 ust. 2)',
        bodyParagraphsPl: <String>[
          'Art. 25 ust. 2 Prawa o ruchu drogowym wprowadza żelazną zasadę uprzywilejowania pojazdów szynowych na skrzyżowaniach równorzędnych: reguła prawej ręki nie ma zastosowania do pojazdu szynowego.',
          'Oznacza to, że na skrzyżowaniu równorzędnym tramwaj ma pierwszeństwo przed wszystkimi pojazdami kołowymi BEZ WZGLĘDU NA KIERUNEK, Z KTÓREGO NADJEŻDŻA i bez względu na to, w którym kierunku sam skręca.',
          'Nawet jeśli jedziesz na wprost, a tramwaj nadjeżdża z naprzeciwka i skręca w swoje lewo (przecinając Twój tor jazdy) albo nadjeżdża z Twojej lewej strony — na skrzyżowaniu równorzędnym ZAWSZE ustępujesz tramwajowi.',
        ],
        keyRuleHighlightPl:
            'Na skrzyżowaniu równorzędnym tramwaj ma pierwszeństwo przed każdym pojazdem kołowym — z prawej, z lewej i z naprzeciwka przy skręcie w lewo.',
        relatedSignCodes: <String>['A-5', 'S-1'],
        wordTrapWarningPl:
            'Klasyczne pytanie za 3 pkt WORD: Ty jedziesz prosto, tramwaj z naprzeciwka skręca w lewo na skrzyżowaniu równorzędnym (lub przy równoczesnym zielonym świetle S-1!). W obu przypadkach tramwaj jedzie PRZED Tobą!',
        legalBasisPl: 'Art. 25 ust. 2 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Na równych prawach szyna wygrywa zawsze” — tramwaj nie podlega regule prawej ręki ani zasadzie ustępowania przy skręcie w lewo względem aut.',
        practicalExamplePl:
            'Na skrzyżowaniu z wyłączoną sygnalizacją bez znaków pierwszeństwa z Twojej lewej strony nadjeżdża tramwaj. Zatrzymujesz auto i przepuszczasz tramwaj, mimo że to Ty jesteś po jego prawej stronie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Skrzyżowanie równorzędne: tramwaj z lewej i z naprzeciwka w lewo MA pierwszeństwo',
            rightLabelPl: 'Stosowanie reguły prawej ręki wobec tramwaju na skrzyżowaniu równorzędnym',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Jednakowe zielone światło S-1 dla auta prosto i tramwaju w lewo: tramwaj pierwszy',
            rightLabelPl: 'Wymuszenie pierwszeństwa przed skręcającym tramwajem na równym sygnale S-1',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na skrzyżowaniu równorzędnym jedziesz samochodem osobowym prosto. Z naprzeciwka nadjeżdża tramwaj sygnalizujący skręt w swoje lewo. Kto przejedzie pierwszy?',
          optionsPl: <String>[
            'Tramwaj, ponieważ pojazd szynowy ma pierwszeństwo bez względu na kierunek jazdy',
            'Samochód osobowy, bo jedzie na wprost',
            'Samochód osobowy, jeśli jest po prawej stronie motorniczego',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 25 ust. 2 PoRD: na skrzyżowaniu równorzędnym pojazd szynowy ma pierwszeństwo przed pojazdami kołowymi niezależnie od kierunku, z którego nadjeżdża i w którym jedzie.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m09_s05',
        titlePl: 'Kiedy tramwaj TRACI pierwszeństwo? (4 wyjątki z WORD!)',
        bodyParagraphsPl: <String>[
          'Choć tramwaj jest uprzywilejowany na równorzędnych skrzyżowaniach, nie ma pierwszeństwa absolutnego w każdej sytuacji. Na egzaminie państwowym WORD regularnie sprawdzane są 4 sytuacje, w których tramwaj MUSI ustąpić pierwszeństwa samochodom:',
          'Wyjątek 1 — Wyjazd z zajezdni lub pętli tramwajowej (art. 17 ust. 1 pkt 2 PoRD): tramwaj wyjeżdżający z pętli lub zajezdni na drogę włącza się do ruchu i ustępuje wszystkim uczestnikom ruchu.',
          'Wyjątek 2 — Znak A-7 („Ustąp pierwszeństwa”) lub B-20 („STOP”) przed torem tramwajowym; Wyjątek 3 — Sygnał zabraniający dla tramwaju na sygnalizatorze SB (pozioma kreska = odpowiednik czerwonego światła); Wyjątek 4 — Tramwaj znajduje się na drodze podporządkowanej względem drogi z pierwszeństwem (np. przed wjazdem na rondo ze znakiem A-7).',
        ],
        keyRuleHighlightPl:
            '4 wyjątki WORD: tramwaj ustępuje, gdy 1) wyjeżdża z zajezdni/pętli, 2) ma A-7 lub B-20, 3) ma poziomą kreskę SB, 4) jest na podporządkowanej.',
        relatedSignCodes: <String>['A-7', 'B-20', 'SB', 'D-1'],
        wordTrapWarningPl:
            'Uwaga na różnicę na rondzie z A-7: tramwaj WJEŻDŻAJĄCY na rondo przed A-7 ustępuje autom na rondzie, ale tramwaj ZJEŻDŻAJĄCY z ronda przecina pasy i MA pierwszeństwo przed autami!',
        legalBasisPl: 'Art. 17 ust. 1 pkt 2, art. 5 i art. 25 PoRD; § 102 Rozp. ZSD',
        mnemonicTipPl:
            'Zapamiętaj skrót „ZPPS”: Zajezdnia/Pętla, Podporządkowana (A-7/B-20), Pozioma kreska (SB), Skrzyżowanie z D-1.',
        practicalExamplePl:
            'Jedziesz drogą z pierwszeństwem (D-1). Z bocznej ulicy ze znakiem A-7 próbuje włączyć się tramwaj — mimo że to pojazd szynowy, musi poczekać i ustąpić Ci pierwszeństwa.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Tramwaj ma A-7, B-20, poziomą kreskę SB lub wyjeżdża z pętli: TRAMWAJ USTĘPUJE',
            rightLabelPl: 'Skrzyżowanie równorzędne (A-5) lub oba wloty z równym D-1/S-1: TRAMWAJ PIERWSZY',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Pionowa kreska na sygnalizatorze SB: zezwolenie na jazdę tramwaju',
            rightLabelPl: 'Pozioma kreska na sygnalizatorze SB: bezwzględny zakaz wjazdu (STOP tramwaj)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W której z poniższych sytuacji motorniczy tramwaju ma obowiązek ustąpić pierwszeństwa kierującemu samochodem osobowym?',
          optionsPl: <String>[
            'Gdy tramwaj wyjeżdża z zajezdni tramwajowej na jezdnię',
            'Gdy tramwaj skręca w lewo na skrzyżowaniu równorzędnym',
            'Gdy tramwaj i samochód mają równocześnie zielone światło S-1/pionowe SB',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Wyjazd z zajezdni lub pętli (art. 17 PoRD) to włączanie się do ruchu — w tej sytuacji tramwaj traci pierwszeństwo i ustępuje innym pojazdom.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m09_s06',
        titlePl: 'Zakaz wjazdu na skrzyżowanie bez możliwości zjazdu (art. 25 ust. 4)',
        bodyParagraphsPl: <String>[
          'Art. 25 ust. 4 Prawa o ruchu drogowym mówi wprost: kierującemu pojazdem zabrania się wjeżdżania na skrzyżowanie, jeżeli na skrzyżowaniu lub za nim nie ma miejsca do kontynuowania jazdy.',
          'Ten zakaz jest nadrzędny nawet wobec zielonego światła S-1! Jeśli widzisz, że na pasie za skrzyżowaniem stoją samochody w korku i nie zmieścisz się za skrzyżowaniem, musisz zatrzymać się przed linią zatrzymania lub sygnalizatorem mimo zielonego światła.',
          'Wjechanie na środek skrzyżowania w takiej sytuacji kończy się tym, że po zmianie świateł blokujesz ruch poprzeczny (tzw. paraliż „gridlock”) oraz przejścia dla pieszych. Na egzaminie praktycznym WORD zablokowanie skrzyżowania to natychmiastowe przerwanie egzaminu z wynikiem negatywnym.',
        ],
        keyRuleHighlightPl:
            'Zielone światło S-1 NIE uprawnia do wjazdu na skrzyżowanie, jeśli za nim nie ma miejsca na zjazd (art. 25 ust. 4 PoRD).',
        relatedSignCodes: <String>['S-1', 'A-5', 'D-1'],
        wordTrapWarningPl:
            'Pułapka na mieście i w testach: „Czy mając zielone światło możesz wjechać na skrzyżowanie, gdy na drodze za nim utworzył się zator?” — Odpowiedź brzmi: NIE!',
        legalBasisPl: 'Art. 25 ust. 4 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Patrz na wylot, nie tylko na sygnalizator” — zanim ruszysz na zielonym, upewnij się, że za skrzyżowaniem jest miejsce na długość Twojego auta.',
        practicalExamplePl:
            'Stoisz jako pierwszy przed skrzyżowaniem, zapala się zielone S-1, ale za skrzyżowaniem sznur aut stoi aż do samego przejścia dla pieszych. Zostajesz przed sygnalizatorem i czekasz, aż zwolni się miejsce.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zatrzymanie przed sygnalizatorem mimo zielonego S-1, gdy za skrzyżowaniem jest korek',
            rightLabelPl: 'Wjazd na skrzyżowanie na zielonym i zatrzymanie się na pasach lub torowisku',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Skręt w prawo/lewo w wolny kierunek, gdy zator jest tylko na wprost',
            rightLabelPl: 'Blokowanie ruchu poprzecznego po zmianie sygnału świetlnego',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Nadawany jest sygnał zielony S-1, a Ty zamierzasz jechać prosto. Bezpośrednio za skrzyżowaniem stoją samochody i nie zmieścisz się za przejściem dla pieszych. Jak postępujesz?',
          optionsPl: <String>[
            'Nie wjeżdżam na skrzyżowanie i czekam przed linią zatrzymania',
            'Wjeżdżam na środek skrzyżowania, żeby zdążyć na zielonym',
            'Wjeżdżam na przejście dla pieszych, dopóki nie ma pieszych',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 25 ust. 4 PoRD bezwzględnie zabrania wjazdu na skrzyżowanie bez miejsca do kontynuowania jazdy za nim, nawet przy sygnale zielonym.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m09_s07',
        titlePl: 'Skrzyżowanie 4 pojazdów równorzędnych (Pat drogowy)',
        bodyParagraphsPl: <String>[
          'Co się dzieje, gdy na skrzyżowanie równorzędne (bez znaków lub ze znakiem A-5) jednocześnie nadjadą cztery pojazdy ze wszystkich czterech wlotów i żaden z nich nie ma wolnej prawej strony?',
          'W świetle ścisłej litery art. 25 ust. 1 PoRD powstaje tzw. pat drogowy: każdy z czterech kierujących ma po swojej prawej stronie inny pojazd, więc żaden nie ma formalnego pierwszeństwa przejazdu.',
          'Przepisy nie wyznaczają tu automatycznej kolejności „kto pierwszy podjechał”. Rozwiązaniem prawnym i praktycznym jest metoda uprzejmości i kontaktu wzrokowego: jeden z kierujących gestem ręki lub krótkim mignięciem świateł zrzeka się pierwszeństwa i przepuszcza pojazd z lewej (lub naprzeciwka), co natychmiast odblokowuje prawą stronę kolejnemu kierowcy.',
        ],
        keyRuleHighlightPl:
            'Przy 4 pojazdach na skrzyżowaniu równorzędnym żaden nie ma pierwszeństwa — pat rozwiązuje kontakt wzrokowy i uprzejme ustąpienie jednego kierowcy.',
        relatedSignCodes: <String>['A-5'],
        wordTrapWarningPl:
            'Uwaga na podchwytliwą pułapkę: nawet jeśli jeden z czterech kierowców dał Ci znak ręką, pamiętaj, by ruszać powoli i upewnić się, że pozostali dwaj też Cię widzą i nie ruszyli równocześnie!',
        legalBasisPl: 'Art. 3 ust. 1 i art. 25 ust. 1 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Pat = kontakt wzrokowy + jeden krok ustępstwa”: gdy jeden ruszy, pozostali trzej wracają do normalnej reguły prawej ręki.',
        practicalExamplePl:
            'Na osiedlowym skrzyżowaniu bez znaków spotykają się 4 auta ze wszystkich stron. Nawiązujesz kontakt wzrokowy z kierowcą z lewej, wskazujesz mu dłonią przejazd — gdy on opuści swój wlot, Twoja prawa strona lub kolejność innych natychmiast się odblokowuje.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: '4 pojazdy kołowe na A-5: kontakt wzrokowy i uprzejme przepuszczenie jednego',
            rightLabelPl: '3 pojazdy kołowe + 1 tramwaj: brak patu — tramwaj jedzie bezwzględnie pierwszy!',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Powolne ruszenie po wyraźnym geście i upewnieniu się, że inni stoją',
            rightLabelPl: 'Gwałtowne ruszenie „kto pierwszy ten lepszy” z użyciem klaksonu',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na skrzyżowanie równorzędne jednocześnie dojechały 4 samochody osobowe ze wszystkich 4 kierunków. Kto ma pierwszeństwo zgodnie z przepisami?',
          optionsPl: <String>[
            'Żaden z nich — kolejność ustala się przez porozumienie i uprzejmość kierujących',
            'Ten, kto ma największą pojemność silnika lub jedzie z północy',
            'Ten, kto skręca w prawo, niezależnie od sytuacji',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Gdy każdy ma pojazd z prawej strony, żaden nie ma pierwszeństwa ustawowego. Sytuację rozwiązuje kontakt wzrokowy i uprzejme zrzeczenie się pierwszeństwa przez jednego z kierowców.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m09_s08',
        titlePl: 'Włączanie się do ruchu z bramy, stacji i drogi gruntowej (art. 17)',
        bodyParagraphsPl: <String>[
          'Zanim zastosujesz jakąkolwiek regułę skrzyżowania, sprawdź, czy w ogóle jesteś na skrzyżowaniu! Zgodnie z art. 2 pkt 10 PoRD przecięcie drogi twardej z drogą gruntową (polną, leśną) lub z wyjazdem z obiektu przydrożnego NIE jest skrzyżowaniem.',
          'Art. 17 ust. 1 PoRD definiuje włączanie się do ruchu jako wyjazd na drogę z: nieruchomości (bramy, posesji), obiektu przydrożnego (stacji paliw, sklepu, parkingu), drogi niebędącej drogą publiczną (np. droga wewnętrzna), strefy zamieszkania (D-40/D-41), drogi gruntowej lub strefy ruchu po jej opuszczeniu.',
          'Kierujący włączający się do ruchu jest obowiązany zachować szczególną ostrożność oraz ustąpić pierwszeństwa KAŻDEMU innemu pojazdowi lub uczestnikowi ruchu (w tym pieszym na chodniku i rowerzystom na drodze dla rowerów), bez względu na to, czy nadjeżdża z lewej czy z prawej strony!',
        ],
        keyRuleHighlightPl:
            'Wyjazd z bramy, stacji paliw, strefy zamieszkania (D-41) lub drogi gruntowej to włączanie do ruchu — ustępujesz WSZYSTKIM z obu stron!',
        relatedSignCodes: <String>['D-40', 'D-41', 'A-7'],
        wordTrapWarningPl:
            'Klasyczna pułapka WORD: wyjazd z drogi gruntowej lub z parkingu marketu z prawej strony NIE daje prawa do reguły prawej ręki! Jadący drogą twardą ma bezwzględne pierwszeństwo.',
        legalBasisPl: 'Art. 2 pkt 10 oraz art. 17 ust. 1–2 Ustawy PoRD',
        mnemonicTipPl:
            '„Grunt, brama, strefa D-41, stacja = ustępujesz całej populacji” — włączając się do ruchu, zawsze jesteś ostatni.',
        practicalExamplePl:
            'Wyjeżdżasz ze stacji paliw lub przez znak D-41 (koniec strefy zamieszkania) na ulicę osiedlową. Nawet jeśli inne auto nadjeżdża z Twojej lewej strony, musisz się zatrzymać i je przepuścić.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Droga twarda (asfalt) + droga twarda (kostka) bez znaków: skrzyżowanie równorzędne',
            rightLabelPl: 'Droga twarda + droga gruntowa (polna) lub wyjazd z bramy: włączanie do ruchu',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Wyjazd ze strefy zamieszkania (D-41): ustępujesz wszystkim na drodze',
            rightLabelPl: 'Traktowanie wyjazdu z parkingu jako drogi z pierwszeństwem z prawej ręki',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą asfaltową. Z Twojej prawej strony na drogę wjeżdża samochód z drogi gruntowej (polnej), a przed wjazdem nie ma żadnych znaków. Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Ty (jadący drogą asfaltową), bo wyjazd z drogi gruntowej to włączanie się do ruchu',
            'Samochód z drogi gruntowej na mocy zasady prawej ręki',
            'Ten, kto pierwszy włączy kierunkowskaz',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Przecięcie drogi twardej z drogą gruntową nie jest skrzyżowaniem (art. 2 pkt 10 PoRD). Wyjeżdżający z drogi gruntowej włącza się do ruchu (art. 17) i ustępuje wszystkim.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m09_s09',
        titlePl: 'Skrzyżowanie bezkolizyjne i dwa pojazdy skręcające w lewo',
        bodyParagraphsPl: <String>[
          'Kiedy dwa pojazdy nadjeżdżają z przeciwnych kierunków i OBA skręcają w swoje lewo, ich tory jazdy co do zasady nie przecinają się. Najbezpieczniejszym i standardowym rozwiązaniem jest ominięcie się „bezkolizyjnie przed sobą” (prawymi bokami pojazdów) — każdy skręca przed pojazdem z naprzeciwka.',
          'Wyjątkiem są duże skrzyżowania z szerokim pasem dzielącym, wyspą centralną albo wyraźnie wyznaczonym oznakowaniem poziomym (np. linie prowadzące P-1c/P-1e lub przesunięta oś jezdni), gdzie geometria skrzyżowania wymusza minięcie się „za sobą” (lewymi bokami).',
          'Pamiętaj też o skrzyżowaniu bezkolizyjnym (np. węzeł autostradowy typu koniczynka z łącznicami lub sygnalizator kierunkowy S-3): mimo że Twój ruch względem aut z innych kierunków jest bezkolizyjny, na wjeździe łącznicą (pasem włączania) nadal stosujesz zasady zmiany pasa ruchu.',
        ],
        keyRuleHighlightPl:
            'Dwa auta z naprzeciwka skręcające w lewo mijają się standardowo przed sobą (prawymi bokami), chyba że wyspa lub linie prowadzą je za sobą.',
        relatedSignCodes: <String>['S-3', 'S-1', 'D-1'],
        wordTrapWarningPl:
            'Najczęstszy błąd początkujących przy skręcie w lewo: zajechanie zbyt daleko za środek skrzyżowania na małej krzyżówce, co blokuje pojazd z naprzeciwka również skręcający w lewo i tworzy korek na środku.',
        legalBasisPl: 'Art. 22 ust. 2 i art. 25 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Na małym przed sobą (prawy do prawego), przy wyspie za sobą” — obserwuj linie naprowadzające i zachowanie auta z naprzeciwka.',
        practicalExamplePl:
            'Na miejskim skrzyżowaniu bez wyspy rozdzielającej Ty i auto z naprzeciwka macie włączone lewe kierunkowskazy. Podjeżdżacie do linii środka bez przekraczania jej i skręcacie w lewo przed sobą.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Typowe skrzyżowanie bez wyspy: mijanie przed sobą (prawy bok do prawego)',
            rightLabelPl: 'Szeroki pas dzielący / wysepka / linie prowadzące: przejazd za sobą (lewy do lewego)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Sygnalizator S-3: pełna ochrona bezkolizyjna w kierunkach strzałki',
            rightLabelPl: 'Zbyt głębokie wyjechanie za środek przy mijaniu przed sobą i blokada przeciwka',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na zwykłym skrzyżowaniu bez wysepki rozdzielającej Ty i kierowca z naprzeciwka jednocześnie skręcacie w lewo. Jak co do zasady powinniście wykonać ten manewr?',
          optionsPl: <String>[
            'Bezkolizyjnie przed sobą (prawymi bokami), nie blokując sobie wzajemnie skrętu',
            'Zawsze za sobą, objeżdżając się nawzajem od tyłu',
            'Należy wysiąść i ustalić kolejność',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Na typowym skrzyżowaniu bez wysepki środkowej i bez linii wymuszających inny tor, pojazdy skręcające w lewo z naprzeciwka mijają się bezkolizyjnie przed sobą.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m09_s10',
        titlePl: 'Użycie kierunkowskazu przed i na skrzyżowaniu (art. 22 ust. 5)',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 22 ust. 5 Prawa o ruchu drogowym kierujący pojazdem jest obowiązany zawczasu i wyraźnie sygnalizować kierunkowskazem zamiar zmiany kierunku jazdy lub pasa ruchu oraz zaprzestać sygnalizowania niezwłocznie po wykonaniu manewru.',
          '„Zawczasu” oznacza odpowiednio wcześnie przed rozpoczęciem hamowania i manewru (zwykle ok. 30–50 m w mieście, przed wlotem skrzyżowania), tak aby inni kierowcy mogli dostosować prędkość — ale nie tak wcześnie, by zmylić oczekujących na wcześniejszym wlocie lub wyjeździe z bramy!',
          'Jeśli jedziesz przez skrzyżowanie na wprost (bez zmiany pasa ruchu) — NIE włączasz kierunkowskazu. Wyjątkiem jest łamane pierwszeństwo (D-1 + T-6a), gdzie o włączeniu kierunkowskazu decyduje zmiana kierunku jazdy w prawo lub w lewo, a nie przebieg grubej linii!',
        ],
        keyRuleHighlightPl:
            'Kierunkowskaz włączasz ZAWCZASU i WYRAŹNIE przed zmianą kierunku lub pasa, a wyłączasz NATYCHMIAST po zakończeniu manewru (art. 22 ust. 5).',
        relatedSignCodes: <String>['D-1', 'T-6a', 'S-3'],
        wordTrapWarningPl:
            'Błąd WORD: włączenie kierunkowskazu zbyt wcześnie (np. przed wcześniejszym zjazdem na parking lub boczną ulicą) wprowadza w błąd kierowcę czekającego na podporządkowanej i może doprowadzić do kolizji!',
        legalBasisPl: 'Art. 22 ust. 5 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Sekwencja „Lusterko → Kierunkowskaz → Hamulec → Skręt → Wyłączenie”: nigdy nie zaczynaj hamować przed włączeniem kierunkowskazu.',
        practicalExamplePl:
            'Chcesz skręcić w drugą ulicę w prawo. Mijasz pierwszy wjazd na posesję i dopiero na jego wysokości włączasz prawy kierunkowskaz przed docelowym skrzyżowaniem, a po wyprostowaniu kierownicy sprawdzasz, czy sam odbił.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Lusterko -> Kierunkowskaz zawczasu -> Hamowanie i zmiana kierunku',
            rightLabelPl: 'Najpierw gwałtowne hamowanie, a kierunkowskaz dopiero w połowie skrętu',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Wyłączenie kierunkowskazu zaraz po zakończeniu manewru',
            rightLabelPl: 'Jazda na wprost z włączonym kierunkowskazem po skręcie lub zmianie pasa',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy należy zaprzestać sygnalizowania kierunkowskazem zgodnie z art. 22 ust. 5 PoRD?',
          optionsPl: <String>[
            'Niezwłocznie po wykonaniu manewru zmiany kierunku jazdy lub pasa ruchu',
            'Dopiero 100 metrów za skrzyżowaniem',
            'Przed wjazdem na skrzyżowanie, jeszcze przed rozpoczęciem skrętu',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 22 ust. 5 PoRD wymaga zawczasu sygnalizować zamiar manewru i zaprzestać sygnalizowania niezwłocznie po jego wykonaniu.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m09_s11',
        titlePl: 'Praktyczny Algorytm 4 Pytań Kursanta przed każdym skrzyżowaniem',
        bodyParagraphsPl: <String>[
          'Aby nigdy nie zgubić się w gąszczu przepisów podczas jazdy w mieście i na egzaminie państwowym, przed każdym skrzyżowaniem wykonaj w głowie błyskawiczny Algorytm 4 Pytań:',
          'Pytanie 1 (Hierarchia art. 5): Kto tu rządzi? Sprawdź od góry: Policjant → Sygnalizacja świetlna → Znaki drogowe → Reguła prawej ręki (lub włączanie do ruchu art. 17). Pytanie 2 (Tramwaj i pierwszeństwo): Czy mam pierwszeństwo na wlocie i czy są tu tory tramwajowe? (Na równorzędnym tramwaj jedzie przed Tobą z każdej strony).',
          'Pytanie 3 (Kogo przecinam przy skręcie): Jeśli skręcasz w lewo — ustępujesz z naprzeciwka prosto i w prawo. Jeśli skręcasz w prawo lub w lewo — szukasz pieszych na drodze poprzecznej (nawet bez zebry!) i rowerzystów jadących prosto. Pytanie 4 (Wylot i sygnał): Czy za skrzyżowaniem jest miejsce na zjazd (art. 25 ust. 4) oraz czy włączyłem właściwy kierunkowskaz?',
        ],
        keyRuleHighlightPl:
            'Algorytm 4 Pytań: 1) Hierarchia (art. 5), 2) Tramwaj i ranga wlotu, 3) Kogo przecinam przy skręcie (piesi/rowery/naprzeciwko), 4) Miejsce na zjazd i kierunkowskaz.',
        relatedSignCodes: <String>['A-5', 'D-1', 'A-7', 'B-20', 'S-1'],
        wordTrapWarningPl:
            'Ponad 70% błędów kursantów na skrzyżowaniach nie wynika z nieznajomości znaków, lecz z pominięcia Pytania 3 (pieszy bez zebry / rowerzysta z prawej) lub Pytania 4 (brak miejsca za skrzyżowaniem na zielonym!).',
        legalBasisPl: 'Art. 5, art. 17, art. 22, art. 25, art. 26 i art. 27 Ustawy PoRD',
        mnemonicTipPl:
            '„1-Hierarchia, 2-Szyna, 3-Skręt/Pieszy, 4-Wylot” — 4 sekundy skanu wzrokowego przed linią zatrzymania gwarantują bezpieczny przejazd.',
        practicalExamplePl:
            'Dojeżdżasz do skrzyżowania: 1) Świeci się S-1 zielone (brak policjanta), 2) Brak torów, 3) Skręcam w prawo — patrzę w prawe lusterko i przez ramię za rowerzystą oraz na pieszych na poprzecznej, 4) Wylot jest wolny, prawy kierunkowskaz miga — jadę płynnie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Systematyczny skan 4 Pytań z wyprzedzeniem przed linią zatrzymania',
            rightLabelPl: 'Reakcja dopiero na środku skrzyżowania („jakoś to będzie”)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zawsze weryfikacja: czy to skrzyżowanie, czy wyjazd z bramy/drogi gruntowej',
            rightLabelPl: 'Mylenie hierarchii norm: patrzenie na znaki A-7/D-1 przy działającym świetle S-1',
          ),
        ],
        visualDiagramId: 'road_hierarchy_pyramid',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaka jest prawidłowa kolejność sprawdzania norm ruchu przed skrzyżowaniem (Pytanie 1 Algorytmu — Art. 5 PoRD)?',
          optionsPl: <String>[
            'Policjant → Sygnalizacja świetlna → Znaki drogowe → Reguła prawej ręki',
            'Znaki drogowe → Sygnalizacja świetlna → Policjant → Reguła prawej ręki',
            'Reguła prawej ręki → Znaki drogowe → Sygnalizacja świetlna → Policjant',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 5 PoRD najwyżej w hierarchii stoją polecenia osoby uprawnionej (policjanta), następnie sygnały świetlne, potem znaki drogowe, a na końcu normy ogólne (prawa ręka).',
        ),
        minimumReadSeconds: 45,
      ),
    ],
  );

  static const OskModule _module10 = OskModule(
    moduleNumber: 10,
    id: 'osk_module_10',
    titlePl: 'Pierwszeństwo na skrzyżowaniach cz. 2 — łamane, STOP i ronda',
    subtitlePl:
        'Pierwszeństwo łamane (D-1+T-6a vs A-7+T-6c), B-20 STOP oraz ruch okrężny (C-12 z A-7 i bez A-7, ronda turbinowe i tramwaje)',
    legalHoursCount: 2,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[6, 7],
    topicKeywordsPl: <String>[
      'łamane pierwszeństwo',
      'T-6a',
      'T-6c',
      'rondo',
      'C-12',
      'B-20',
      'rondo turbinowe',
      'tramwaj na rondzie',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m10_s01',
        titlePl: 'Jak czytać tabliczki T-6a i T-6c — łamane pierwszeństwo',
        bodyParagraphsPl: <String>[
          'Tabliczki T-6a, T-6b, T-6c i T-6d informują o rzeczywistym przebiegu drogi z pierwszeństwem przez skrzyżowanie, gdy droga główna nie biegnie na wprost, lecz zakręca w lewo lub w prawo.',
          'Zasada odczytu jest zawsze taka sama: GRUBA linia oznacza drogę z pierwszeństwem (niezależnie od tego, w którą stronę zakręca), natomiast CIENKIE linie oznaczają drogi podporządkowane.',
          'Dół tabliczki to ZAWSZE wlot, z którego nadjeżdżasz. Tabliczka T-6a jest umieszczana pod znakiem D-1 (jesteś na grubej linii — drodze głównej), a tabliczka T-6c lub T-6d pod znakiem A-7 albo B-20 (jesteś na cienkiej linii — drodze podporządkowanej).',
        ],
        keyRuleHighlightPl:
            'Gruba linia = droga z pierwszeństwem. Cienkie linie = drogi podporządkowane. Dół tabliczki = Twój wlot.',
        relatedSignCodes: <String>['D-1', 'T-6a', 'A-7', 'T-6c'],
        wordTrapWarningPl:
            'Wielu kursantów odruchowo uważa, że jadący prosto zawsze ma pierwszeństwo przed skręcającym. Na skrzyżowaniu z łamanym pierwszeństwem droga główna może skręcać w lewo, a jazda prosto oznacza zjazd na podporządkowaną!',
        legalBasisPl: '§ 5 ust. 2 i 5 oraz § 43 ust. 3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            '„Dół to ja, gruba to król” — spójrz na dół tabliczki pod znakiem: jeśli od dołu wychodzi gruba kreska, jedziesz drogą z pierwszeństwem.',
        practicalExamplePl:
            'Podjeżdżasz do skrzyżowania ze znakiem D-1 i tabliczką T-6a, gdzie gruba linia skręca od dołu w lewo. Oznacza to, że Ty oraz kierowca nadjeżdżający z lewej strony znajdujecie się na drodze głównej, a wloty z góry i z prawej są podporządkowane.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'D-1 + T-6a/T-6b: stoisz na grubej linii (droga z pierwszeństwem)',
            rightLabelPl: 'A-7/B-20 + T-6c/T-6d: stoisz na cienkiej linii (podporządkowana)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Odczyt tabliczki zawsze od jej dolnej krawędzi (Twój wlot)',
            rightLabelPl: 'Mylenie grubej linii z kierunkiem „na wprost”',
          ),
        ],
        visualDiagramId: 'broken_priority_t6',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co na tabliczce T-6a lub T-6c oznacza dolna krawędź rysunku (odcinek wychodzący z samego dołu tabliczki)?',
          optionsPl: <String>[
            'Wlot drogi, z którego aktualnie nadjeżdża kierujący widzący tę tabliczkę',
            'Zawsze kierunek północny skrzyżowania niezależnie od strony wjazdu',
            'Wyłącznie wlot drogi podporządkowanej o najmniejszym natężeniu ruchu',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Tabliczka z grupy T-6 jest zawsze orientowana względem wlotu, przed którym stoi znak — jej dolna krawędź odpowiada drodze, którą dojeżdżasz do skrzyżowania.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s02',
        titlePl: 'Pułapka #1: Dwóch kierujących na grubej linii (drodze głównej)',
        bodyParagraphsPl: <String>[
          'Co dzieje się w sytuacji, gdy obaj kierowcy nadjeżdżają z ramion oznaczonych na tabliczce T-6a/T-6b grubą linią? Obaj mają ten sam status prawny — obaj znajdują się na drodze z pierwszeństwem przejazdu.',
          'Skoro ranga obu pojazdów jest identyczna, o kolejności przejazdu między nimi decyduje ogólna reguła prawej ręki z art. 25 ust. 1 PoRD (oraz reguła ustąpienia przy skręcie w lewo z art. 25 ust. 2, gdy jadą z naprzeciwka).',
          'Najczęstszy scenariusz WORD: główna droga skręca od Twojego wlotu w prawo. Ty chcesz jechać prosto (opuszczasz grubą linię) lub w prawo, a z prawej strony — również z grubej linii — nadjeżdża drugi samochód. Ponieważ jest po Twojej prawej stronie, to ON ma pierwszeństwo przed Tobą!',
        ],
        keyRuleHighlightPl:
            'Dwóch kierujących na grubej linii ma równą rangę — rozstrzyga między nimi zasada prawej ręki (lub skrętu w lewo z naprzeciwka).',
        relatedSignCodes: <String>['D-1', 'T-6a', 'T-6b'],
        wordTrapWarningPl:
            'Jeśli Ty jedziesz prosto z grubej linii, a z prawej z grubej linii nadjeżdża pojazd skręcający w lewo po łuku drogi głównej — nie myśl, że „jadący prosto ma pierwszeństwo”! Macie tory kolizyjne i on jest z Twojej prawej strony, więc musisz mu ustąpić.',
        legalBasisPl: 'Art. 25 ust. 1 i 2 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Równi na grubej = prawa ręka” — kiedy wyeliminujesz już podporządkowanych, między pojazdami z grubej linii szukasz prawej strony.',
        practicalExamplePl:
            'Stoisz pod D-1 + T-6a (gruba linia idzie z dołu w prawo). Zamierzasz jechać prosto. Z prawej strony (po grubej linii) jedzie auto i chce jechać w lewo (kontynuując główną) albo prosto. Jest po Twojej prawej — ustępujesz mu!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Gruba linia z prawej strony → ustępujesz pojazdowi z prawej',
            rightLabelPl: 'Gruba linia z lewej strony → Ty jedziesz przed nim (jesteś z jego prawej)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Najpierw jadą pojazdy z grubej linii, potem z cienkich',
            rightLabelPl: 'Błędne zakładanie, że jadący „prosto” zawsze wygrywa na łamanym',
          ),
        ],
        visualDiagramId: 'broken_priority_t6',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Dojeżdżasz do skrzyżowania z D-1 + T-6a, gdzie droga z pierwszeństwem skręca w prawo. Chcesz jechać prosto, a z prawej strony (również z drogi głównej) nadjeżdża pojazd. Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Pojazd nadjeżdżający z prawej strony (zasada prawej ręki między równorzędnymi na głównej)',
            'Ty, ponieważ jedziesz prosto i nie zmieniasz kierunku jazdy',
            'Ten pojazd, który jako pierwszy włączy kierunkowskaz',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Obaj kierujący znajdują się na drodze z pierwszeństwem (gruba linia), więc mają jednakową rangę — obowiązuje między nimi zasada prawej ręki z art. 25 ust. 1 PoRD.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s03',
        titlePl: 'Pułapka #2: Dwóch kierujących na cienkich liniach (podporządkowanych)',
        bodyParagraphsPl: <String>[
          'Kiedy dojeżdżasz do skrzyżowania od strony cienkiej linii (znak A-7 lub B-20 z tabliczką T-6c/T-6d), Twoim pierwszym obowiązkiem jest ustąpienie pierwszeństwa wszystkim pojazdom poruszającym się po drodze głównej (grubej linii).',
          'Gdy droga główna jest wolna, ale na drugim wlocie podporządkowanym (również cienka linia) stoi inny samochód, obaj macie ten sam status drogi podporządkowanej.',
          'Między dwoma pojazdami na cienkich liniach ponownie stosujemy zasadę prawej ręki (ustępujesz pojazdowi z Twojej prawej cienkiej linii) oraz zasadę skrętu w lewo, jeśli stoicie naprzeciwko siebie i jeden z Was przecina tor ruchu drugiego jadącego prosto lub w prawo.',
        ],
        keyRuleHighlightPl:
            'Po puszczeniu pojazdów z grubej linii, kierowcy na cienkich liniach rozstrzygają kolejność między sobą zasadą prawej ręki i skrętu w lewo.',
        relatedSignCodes: <String>['A-7', 'T-6c', 'T-6d', 'B-20'],
        wordTrapWarningPl:
            'Pułapka egzaminacyjna: jeśli Ty masz znak A-7 + T-6c, a kierowca z drugiej cienkiej linii ma B-20 STOP + T-6d, to NIE daje Ci to pierwszeństwa przed nim! Oba znaki oznaczają drogę podporządkowaną o równej randze; o kolejności między Wami decyduje prawa ręka.',
        legalBasisPl: 'Art. 25 ust. 1–2 PoRD oraz § 5 ust. 5 i § 21 Rozporządzenia ZSD',
        mnemonicTipPl:
            '„Najpierw gruba, potem między cienkimi prawa ręka” — A-7 i B-20 mają tę samą rangę podporządkowania!',
        practicalExamplePl:
            'Stoisz na podporządkowanej A-7 + T-6c (gruba linia biegnie u góry i w prawo). Z lewej cienkiej linii stoi inny samochód i chce jechać prosto lub w lewo. Gdy główna jest pusta, Ty jedziesz pierwszy przed nim, bo znajdujesz się po jego prawej stronie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'A-7 i B-20 to równorzędna ranga podporządkowania',
            rightLabelPl: 'Traktowanie A-7 jako „ważniejszego” niż B-20 STOP',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Cienka z prawej jedzie przed cienką z lewej (po puszczeniu głównej)',
            rightLabelPl: 'Wymuszanie na cienkiej z prawej, bo „ja mam tylko A-7, a on STOP”',
          ),
        ],
        visualDiagramId: 'broken_priority_t6',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Stoisz na drodze podporządkowanej ze znakiem A-7 + T-6c. Z Twojej prawej strony (również z drogi podporządkowanej) wyjeżdża auto ze znakiem B-20 STOP + T-6d. Droga główna jest pusta. Kto przejeżdża pierwszy?',
          optionsPl: <String>[
            'Auto z Twojej prawej strony (po zatrzymaniu się przed B-20), bo obowiązuje Was zasada prawej ręki',
            'Ty, ponieważ znak A-7 ma wyższą rangę pierwszeństwa niż znak B-20 STOP',
            'Zawsze pojazd skręcający w lewo niezależnie od strony nadjazdu',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zarówno A-7, jak i B-20 oznaczają wlot drogi podporządkowanej. Między dwoma pojazdami na wlotach podporządkowanych obowiązuje zasada prawej ręki.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s04',
        titlePl: 'Kierunkowskazy na łamanym pierwszeństwie — błąd #1 na egzaminie!',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 22 ust. 5 PoRD kierunkowskaz służy wyłącznie do sygnalizowania ZMIANY KIERUNKU JAZDY lub pasa ruchu — nigdy nie służy do informowania, że „jedziesz drogą z pierwszeństwem”.',
          'Jeśli gruba linia drogi z pierwszeństwem skręca w lewo (lub w prawo) i Ty jedziesz zgodnie z nią (czyli fizycznie skręcasz w lewo lub w prawo na skrzyżowaniu) — MUSISZ włączyć odpowiedni kierunkowskaz!',
          'Jeśli natomiast droga z pierwszeństwem skręca w lewo, a Ty jedziesz fizycznie PROSTO (opuszczasz grubą linię i wjeżdżasz w podporządkowaną na wprost) — NIE włączasz kierunkowskazu, ponieważ nie zmieniasz kierunku jazdy!',
        ],
        keyRuleHighlightPl:
            'Jedziesz z grubą linią w lewo = WŁĄCZASZ lewy kierunkowskaz. Jedziesz prosto z grubej linii = NIE włączasz kierunkowskazu!',
        relatedSignCodes: <String>['D-1', 'T-6a', 'A-7', 'T-6c'],
        wordTrapWarningPl:
            'To najczęstsza przyczyna oblania egzaminu praktycznego w części miejskiej przy tabliczkach T-6a/T-6c: kursanci jadą prosto i włączają prawy kierunkowskaz („bo zjeżdżam z głównej”) albo skręcają po głównej w lewo bez kierunkowskazu („bo jadę główną”). Oba zachowania to błąd!',
        legalBasisPl: 'Art. 22 ust. 5 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Kierownica skręca = migacz miga; kierownica prosto = migacz śpi” — geometria toru jazdy decyduje o kierunkowskazie, nie grubość kreski na T-6!',
        practicalExamplePl:
            'Na skrzyżowaniu z D-1 + T-6a główna skręca pod kątem 90° w lewo. Jeśli jedziesz główną w lewo — włączasz lewy kierunkowskaz. Jeśli jedziesz prosto w uliczkę podporządkowaną — jedziesz bez kierunkowskazu.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Skręt zgodny z łamaną grubą linią w lewo → lewy kierunkowskaz',
            rightLabelPl: 'Skręt po grubej linii bez kierunkowskazu („bo jestem na głównej”)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Jazda prosto (opuszczenie grubej linii) → brak kierunkowskazu',
            rightLabelPl: 'Włączanie prawego kierunkowskazu przy jeździe na wprost',
          ),
        ],
        visualDiagramId: 'broken_priority_t6',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Droga z pierwszeństwem (D-1 + T-6a) skręca na skrzyżowaniu w lewo, a Ty chcesz pojechać prosto w drogę podporządkowaną. Co robisz z kierunkowskazem?',
          optionsPl: <String>[
            'Nie włączam żadnego kierunkowskazu, ponieważ nie zmieniam kierunku jazdy',
            'Włączam prawy kierunkowskaz, bo zjeżdżam z drogi z pierwszeństwem',
            'Włączam lewy kierunkowskaz, aby ostrzec jadących z podporządkowanej',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Kierunkowskaz sygnalizuje zmianę kierunku jazdy (skręt) lub pasa ruchu, a nie zmianę rangi drogi. Jadąc prosto, nie włączasz kierunkowskazu.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s05',
        titlePl: 'Rondo klasyczne (C-12 + A-7) — pierwszeństwo i kierunkowskazy',
        bodyParagraphsPl: <String>[
          'Skrzyżowanie o ruchu okrężnym oznaczone znakami C-12 („ruch okrężny”) oraz A-7 („ustąp pierwszeństwa”) przed wjazdem to najpowszechniejszy typ ronda w Polsce.',
          'Znak A-7 nakazuje ustąpić pierwszeństwa wszystkim pojazdom znajdującym się już na jezdni wokół wyspy centralnej. Wjeżdżasz dopiero wtedy, gdy nie zmusisz jadącego po rondzie do gwałtownego hamowania lub zmiany toru.',
          'Kierunkowskazy na rondzie klasycznym: podczas WJAZDU na rondo NIE włączasz lewego kierunkowskazu (jedziesz jedynym dopuszczalnym kierunkiem wokół wyspy). Podczas ZJAZDU z ronda ZAWSZE włączasz prawy kierunkowskaz — dokładnie zaraz po minięciu zjazdu poprzedzającego Twój zjazd!',
        ],
        keyRuleHighlightPl:
            'Rondo C-12 + A-7: ustępujesz pojazdom na rondzie. Wjazd = brak lewego kierunkowskazu. Zjazd = ZAWSZE prawy kierunkowskaz po minięciu poprzedniego zjazdu.',
        relatedSignCodes: <String>['C-12', 'A-7', 'P-13'],
        wordTrapWarningPl:
            'Włączenie lewego kierunkowskazu przed wjazdem na rondo (gdy zamierzasz skręcić w lewo lub zawrócić) jest na polskim egzaminie WORD błędem sygnalizowania — wjazd na rondo nie jest zmianą kierunku jazdy w lewo. Prawy kierunkowskaz włączasz dopiero przed zjazdem (chyba że zjeżdżasz pierwszym zjazdem w prawo — wtedy możesz włączyć prawy już przed wjazdem).',
        legalBasisPl: 'Art. 22 ust. 5 PoRD oraz § 36 ust. 1 i § 5 ust. 5 Rozporządzenia ZSD',
        mnemonicTipPl:
            '„Wjazd bez lewego, zjazd z prawym na czas” — prawy migacz włączasz w chwili, gdy przód auta mija poprzedni wylot, aby nie zmylić czekających na poprzednim wlocie.',
        practicalExamplePl:
            'Chcesz pojechać na rondzie prosto (2. zjazd): dojeżdżasz do A-7 + C-12 bez kierunkowskazu, ustępujesz jadącym po obwiedni, wjeżdżasz. Zaraz po minięciu 1. zjazdu włączasz prawy kierunkowskaz i płynnie opuszczasz rondo.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Wjazd na rondo bez lewego kierunkowskazu',
            rightLabelPl: 'Wjazd na rondo z włączonym lewym kierunkowskazem',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Prawy kierunkowskaz włączony zaraz po minięciu poprzedniego zjazdu',
            rightLabelPl: 'Opuszczenie ronda całkowicie bez kierunkowskazu lub za wcześnie',
          ),
        ],
        visualDiagramId: 'roundabout_types',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy należy włączyć prawy kierunkowskaz, zamierzając opuścić rondo drugim zjazdem (jazda na wprost)?',
          optionsPl: <String>[
            'Zaraz po minięciu pierwszego zjazdu (poprzedzającego Twój zjazd)',
            'Jeszcze przed wjazdem na rondo',
            'Dopiero po zjechaniu całkowicie z ronda na drogę wylotową',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Prawy kierunkowskaz włączasz niezwłocznie po minięciu zjazdu poprzedzającego ten, którym chcesz opuścić rondo — informujesz w ten sposób kierujących na wlocie i za Tobą.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s06',
        titlePl: 'Rondo bez znaku A-7 — Rondo Równorzędne (Pułapka WORD!)',
        bodyParagraphsPl: <String>[
          'Jeżeli przed wjazdem na skrzyżowanie o ruchu okrężnym stoi SAM znak C-12 (brak znaku A-7 i brak B-20), oznacza to, że rondo jest SKRZYŻOWANIEM RÓWNORZĘDNYM!',
          'Na rondzie równorzędnym (samo C-12) obowiązuje ogólna zasada prawej ręki z art. 25 ust. 1 PoRD. Oznacza to sytuację odwrotną do klasycznego ronda: pojazd WJEŻDŻAJĄCY na rondo z Twojej prawej strony MA PIERWSZEŃSTWO przed Tobą jadącym już wokół wyspy!',
          'W praktyce oznacza to, że jadąc po obwiedni takiego ronda, musisz obserwować każdy wlot po prawej stronie i w razie potrzeby zatrzymać się na rondzie, aby wpuścić wjeżdżającego.',
        ],
        keyRuleHighlightPl:
            'Samo C-12 (bez A-7) = rondo równorzędne: wjeżdżający z prawej strony ma pierwszeństwo przed jadącym już po rondzie!',
        relatedSignCodes: <String>['C-12', 'A-5'],
        wordTrapWarningPl:
            'To jedna z najpodchwytliwszych pułapek na egzaminie teoretycznym za 3 punkty: zdjęcie pokazuje rondo, ale przed wjazdem stoi tylko niebieski znak C-12 (brak żółtego trójkąta A-7). Pamiętaj: na takim rondzie jadący po rondzie ustępuje wjeżdżającym z prawej!',
        legalBasisPl: 'Art. 25 ust. 1 PoRD oraz § 36 ust. 1 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            '„Brak żółtego A-7 = prawa ręka rządzi” — zanim ruszysz na rondzie, zawsze spójrz, czy przed wjazdem wisiał żółty trójkąt A-7.',
        practicalExamplePl:
            'Przykładem historycznym i egzaminacyjnym są niektóre ronda bez A-7 (np. rondo przy ul. Wolskiej / na osiedlach): wjeżdżasz na nie śmiało z prawej, ale po wjeździe musisz pilnować kolejnych wlotów po prawej i przepuszczać wjeżdżających!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'C-12 + A-7: jadący po rondzie ma pierwszeństwo',
            rightLabelPl: 'Samo C-12 (bez A-7): wjeżdżający z prawej ma pierwszeństwo',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Sprawdzenie znaków przed wlotem przed oceną pierwszeństwa',
            rightLabelPl: 'Automatyczne zakładanie, że każde rondo działa tak samo',
          ),
        ],
        visualDiagramId: 'roundabout_types',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz już po rondzie oznaczonym przed wjazdami WYŁĄCZNIE znakiem C-12 (brak znaku A-7). Z prawej strony na rondo chce wjechać samochód osobowy. Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Samochód wjeżdżający na rondo z prawej strony (zasada prawej ręki na rondzie równorzędnym)',
            'Ty, ponieważ znajdujesz się już na obwiedni ronda',
            'Pojazd poruszający się z większą prędkością',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Brak znaku A-7 (lub B-20) przy samym C-12 oznacza skrzyżowanie równorzędne o ruchu okrężnym — wjeżdżający z prawej strony ma pierwszeństwo.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s07',
        titlePl: 'Rondo z sygnalizacją świetlną i Rondo Turbinowe',
        bodyParagraphsPl: <String>[
          'Na rondzie z sygnalizacją świetlną (S-1 lub kierunkowe S-3) w momencie działania świateł znaki pierwszeństwa A-7 nie obowiązują (hierarchia art. 5 PoRD). Uważaj na sygnalizatory powtórzone wewnątrz tarczy ronda — jeśli na kolejnym wylocie stoi czerwone światło przed linią zatrzymania P-14, musisz się zatrzymać na rondzie!',
          'Rondo turbinowe to nowoczesne skrzyżowanie o ruchu okrężnym, na którym pasy ruchu są ułożone spiralnie i oddzielone linią ciągłą (P-2) lub fizycznymi separatorami/krawężnikami.',
          'Złota zasada ronda turbinowego: NIE ZMIENIASZ PASA w trakcie jazdy po rondzie! Musisz wybrać właściwy pas PRZED wjazdem na podstawie tablic F-10 i strzałek kierunkowych P-8a/b/c na jezdni, a następnie prowadzony liniami bezkolizyjnie opuszczasz rondo właściwym zjazdem.',
        ],
        keyRuleHighlightPl:
            'Rondo turbinowe: wybierz pas PRZED wjazdem (znaki F-10 i P-8). Na samym rondzie nie zmieniasz pasa — linie ciągłe P-2 wyprowadzą Cię na właściwy zjazd.',
        relatedSignCodes: <String>['C-12', 'A-7', 'S-1', 'F-10', 'P-8a', 'P-8b'],
        wordTrapWarningPl:
            'Jeśli na rondzie turbinowym pomylisz pas przed wjazdem (np. zajmiesz prawy pas, który wyprowadza tylko na 1. zjazd), nie wolno Ci przejeżdżać przez linię ciągłą P-2 ani separatory! Musisz zjechać zgodnie ze strzałką i zawrócić w bezpiecznym miejscu.',
        legalBasisPl: 'Art. 5 i art. 22 PoRD oraz § 87 (znaki P-8) i § 90 (P-2) Rozporządzenia ZSD',
        mnemonicTipPl:
            '„Turbina kręci bez zmiany pasa — decyzja PRZED wjazdem, nie w środku” — patrz na asfalt i tablice F-10 już 100 m przed rondem.',
        practicalExamplePl:
            'Na rondzie turbinowym tablica F-10 pokazuje: prawy pas — prosto i w prawo, lewy pas — prosto i w lewo. Chcąc skręcić w lewo, zajmujesz lewy pas przed wjazdem, jedziesz po wewnętrznym pasie bez przeplatania i z prawym kierunkowskazem zjeżdżasz w lewy wylot.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Rondo turbinowe: wybór pasa PRZED wjazdem i jazda bez zmiany pasa',
            rightLabelPl: 'Przejeżdżanie przez linię ciągłą P-2 lub separatory na rondzie',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Rondo z sygnalizacją: przestrzeganie świateł także wewnątrz tarczy',
            rightLabelPl: 'Ignorowanie wewnętrznego sygnalizatora czerwonego na wylocie',
          ),
        ],
        visualDiagramId: 'roundabout_types',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Wjechałeś na rondo turbinowe prawym pasem, ale na rondzie zorientowałeś się, że ten pas wyprowadza wyłącznie w pierwszy zjazd w prawo, a Ty chcesz jechać prosto. Jak musisz postąpić?',
          optionsPl: <String>[
            'Zjechać pierwszym zjazdem zgodnie z wyznaczonym pasem (nie wolno przecinać linii ciągłej P-2)',
            'Zatrzymać się na rondzie i przeciąć linię ciągłą P-2 na pas lewy',
            'Cofnąć przed linią zatrzymania i zmienić pas na lewy',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Na rondzie turbinowym pasy są rozdzielone linią ciągłą P-2 (lub separatorami) — zmiana pasa na tarczy jest zabroniona, więc musisz zjechać zgodnie z kierunkiem pasa.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s08',
        titlePl: 'Tramwaj na rondzie (C-12 + A-7) — wielka pułapka WORD!',
        bodyParagraphsPl: <String>[
          'Zasady pierwszeństwa tramwaju na rondzie z C-12 + A-7 to absolutny klasyk egzaminacyjny, w którym trzeba bezbłędnie rozróżnić dwa przeciwne przypadki: WJAZD tramwaju na rondo oraz ZJAZD tramwaju z ronda.',
          'Przypadek 1 — Tramwaj WJEŻDŻA na rondo: jeżeli przed wjazdem stoi znak A-7 (lub B-20), obowiązuje on również motorniczego! Wjeżdżający tramwaj MUSI ustąpić pierwszeństwa samochodom znajdującym się już na rondzie.',
          'Przypadek 2 — Tramwaj ZJEŻDŻA z ronda (lub przecina obwiednię ronda, opuszczając wyspę): tramwaj opuszczający rondo MA PIERWSZEŃSTWO przed samochodami jadącymi po rondzie i przed samochodami zjeżdżającymi z ronda (o ile sygnalizacja świetlna nie stanowi inaczej)!',
        ],
        keyRuleHighlightPl:
            'Tramwaj WJEŻDŻAJĄCY przed A-7 ustępuje autom na rondzie. Tramwaj ZJEŻDŻAJĄCY z ronda MA PIERWSZEŃSTWO przed autami na rondzie i zjeżdżającymi!',
        relatedSignCodes: <String>['C-12', 'A-7'],
        wordTrapWarningPl:
            'Kierowcy jadący po rondzie często myślą: „jestem już na rondzie, więc mam pierwszeństwo przed każdym”. To śmiertelna pułapka! Jeśli zjeżdżasz z ronda lub jedziesz jego obwiednią i przecinasz tory tramwaju OPUSZCZAJĄCEGO rondo, musisz bezwzględnie ustąpić tramwajowi!',
        legalBasisPl: 'Art. 25 ust. 2 i art. 22 PoRD oraz § 36 ust. 1–2 Rozporządzenia ZSD',
        mnemonicTipPl:
            '„Wjazd na rondo = A-7 trzyma tramwaj; Zjazd z ronda = tramwaj jest królem” — zawsze sprawdź na ilustracji, czy tramwaj wjeżdża, czy już zjeżdża!',
        practicalExamplePl:
            'Jedziesz autem po 2-pasmowym rondzie w mieście (np. Rondo Starołęka / Rondo ONZ bez świateł lub przy żółtym migającym). Tramwaj zjeżdża ze środka ronda w prawo, przecinając Twój pas ruchu — zatrzymujesz się na obwiedni i przepuszczasz tramwaj.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Tramwaj ZJEŻDŻA z ronda → tramwaj ma pierwszeństwo przed autami',
            rightLabelPl: 'Tramwaj WJEŻDŻA na rondo przed A-7 → tramwaj ustępuje autom na rondzie',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Wypatrywanie torów przecinających jezdnię ronda przed każdym zjazdem',
            rightLabelPl: 'Wymuszanie na zjeżdżającym tramwaju, bo „byłem już na rondzie”',
          ),
        ],
        visualDiagramId: 'roundabout_types',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz samochodem po rondzie oznaczonym znakami C-12 + A-7 (bez sygnalizacji). Z wyspy ronda zjeżdża tramwaj i przecina Twój pas ruchu. Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Tramwaj zjeżdżający z ronda — musisz mu ustąpić',
            'Twój samochód, ponieważ znajdujesz się już na jezdni wokół wyspy',
            'Ten pojazd, który ma włączony prawy kierunkowskaz',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Tramwaj zjeżdżający z ronda (opuszczający wyspę i przecinający pasy ruchu wokół niej) ma pierwszeństwo przed kierującymi samochodami jadącymi po rondzie lub zjeżdżającymi z niego.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s09',
        titlePl: 'Rondo wielopasmowe (2 pasy) — wybór pasa i zmiana pasa przed zjazdem',
        bodyParagraphsPl: <String>[
          'Jeżeli przed rondem 2-pasmowym nie ma znaków kierunkowych (F-10, P-8), przyjmujesz czytelną i bezpieczną technikę zajmowania pasów:',
          '• W prawo (1. zjazd): przed wjazdem zajmujesz PRAWY (zewnętrzny) pas i zjeżdżasz bezpośrednio z prawego pasa.\n• Na wprost (2. zjazd): najlepiej zająć PRAWY pas (unikasz konieczności zmiany pasa na rondzie). Jeśli wjedziesz lewym pasem, przed zjazdem musisz zmienić pas na prawy.\n• W lewo (3. zjazd) lub zawracanie (4. zjazd): przed wjazdem zajmujesz LEWY (wewnętrzny) pas.',
          'Kluczowa zasada zjazdu z pasa wewnętrznego: zaraz po minięciu zjazdu poprzedzającego Twój zjazd włączasz PRAWY kierunkowskaz, sprawdzasz prawe lusterko i martwe pole, zmieniasz pas na prawy — USTĘPUJĄC pojazdom jadącym już prawym pasem (art. 22 ust. 4 PoRD!) — i zjeżdżasz z prawego pasa!',
        ],
        keyRuleHighlightPl:
            'Zmieniając pas z wewnętrznego na zewnętrzny przed zjazdem z ronda, ZAWSZE ustępujesz pojazdom jadącym prawym pasem (art. 22 ust. 4 PoRD)!',
        relatedSignCodes: <String>['C-12', 'A-7', 'F-10', 'P-8a', 'P-8b', 'P-8c'],
        wordTrapWarningPl:
            'Wielu kursantów myśli, że skoro zjeżdża z ronda z lewego pasa, to jadący prawym pasem „ma go wpuścić” albo nie ma prawa jechać dalej po rondzie. Błąd! Dopóki nie zmienisz pasa na prawy, każdy jadący prawym pasem ma przed Tobą pierwszeństwo przy zmianie pasa. Jeśli prawy pas jest zajęty, zrób dodatkowe okrążenie ronda!',
        legalBasisPl: 'Art. 22 ust. 1, 2, 4 i 5 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„W lewo z lewego, zjazd z prawego — a jak zajęty, robisz kółko!” — dodatkowe okrążenie ronda na egzaminie jest w 100% legalne, zajechanie drogi to natychmiastowe przerwanie egzaminu.',
        practicalExamplePl:
            'Skręcasz w lewo na 2-pasmowym rondzie bez P-8: wjeżdżasz na lewy pas. Mijasz 1. i 2. zjazd. Tuż za 2. zjazdem włączasz prawy kierunkowskaz, patrzysz w prawe lusterko i przez prawe ramię — gdy prawy pas jest wolny, przejeżdżasz na prawy i opuszczasz rondo 3. zjazdem.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zmiana pasa z lewego na prawy z ustąpieniem jadącym prawym pasem',
            rightLabelPl: 'Ścinanie zjazdu wprost z lewego pasa przed maską auta na prawym',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Wykonanie dodatkowego okrążenia ronda, gdy prawy pas jest zajęty',
            rightLabelPl: 'Wymuszenie pierwszeństwa przy zmianie pasa na tarczy ronda',
          ),
        ],
        visualDiagramId: 'roundabout_types',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz lewym (wewnętrznym) pasem ronda 2-pasmowego i chcesz zjechać kolejnym zjazdem. Na prawym (zewnętrznym) pasie równo z Tobą jedzie inny samochód i kontynuuje jazdę po rondzie. Co robisz?',
          optionsPl: <String>[
            'Ustępujesz mu przy zmianie pasa (przepuszczasz go lub wykonujesz dodatkowe okrążenie ronda)',
            'Włączasz prawy kierunkowskaz i wymuszasz wjazd na prawy pas, bo masz zamiar zjechać',
            'Zatrzymujesz się na lewym pasie ronda, aż prawy pas się zwolni',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 22 ust. 4 PoRD kierujący zmieniający pas ruchu ma obowiązek ustąpić pierwszeństwa pojazdowi jadącemu po pasie, na który zamierza wjechać.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s10',
        titlePl: 'B-20 STOP vs A-7 — kiedy stajesz do zera, a kiedy toczysz się powoli',
        bodyParagraphsPl: <String>[
          'Znak B-20 („STOP”) oznacza zakaz wjazdu na skrzyżowanie bez uprzedniego zatrzymania się przed drogą z pierwszeństwem oraz obowiązek ustąpienia pierwszeństwa kierującym poruszającym się tą drogą.',
          'Zatrzymanie przed B-20 musi być PEŁNE (prędkość 0 km/h — koła muszą stanąć!). Miejsce zatrzymania wyznacza linia bezwzględnego zatrzymania P-12 (ciągła poprzeczna). Jeśli linii P-12 brak — zatrzymujesz się w miejscu, z którego masz dobrą widoczność drogi z pierwszeństwem (ale przed wjazdem na jezdnię poprzeczną i bez blokowania przejścia dla pieszych).',
          'Inaczej działa znak A-7 („ustąp pierwszeństwa”, linia P-13 z trójkątów): jeżeli masz dobrą widoczność i droga z pierwszeństwem jest całkowicie pusta, NIE musisz zatrzymywać pojazdu do zera — możesz toczyć się powoli (np. na 1. lub 2. biegu) i płynnie włączyć się w przejazd.',
        ],
        keyRuleHighlightPl:
            'B-20 STOP = obowiązkowe 0 km/h (zawsze przed P-12 lub w miejscu widoczności). A-7 = toczysz się powoli i jedziesz płynnie, jeśli droga z pierwszeństwem jest wolna.',
        relatedSignCodes: <String>['B-20', 'A-7', 'P-12', 'P-13'],
        wordTrapWarningPl:
            'Podwójna pułapka B-20 na egzaminie: 1) „Toczenie się 2 km/h” zamiast pełnego zatrzymania kończy egzamin wynikiem negatywnym! 2) Gdy przed znakiem B-20 stoi korek i zatrzymałeś się jako drugi pojazd w kolejce, po podjechaniu na pierwsze miejsce przed linię P-12 MUSISZ zatrzymać się PONOWNIE!',
        legalBasisPl: '§ 21 (B-20), § 5 (A-7), § 89 (P-12 i P-13) Rozporządzenia ZSD',
        mnemonicTipPl:
            '„STOP = 0 km/h przed P-12 dla każdego auta z osobna; A-7 = płynnie, gdy czysto” — przy STOP policz w myślach „raz-dwa” po całkowitym zatrzymaniu kół.',
        practicalExamplePl:
            'Podjeżdżasz do znaku B-20 przed przejazdem kolejowym lub skrzyżowaniem. Przed Tobą stało jedno auto i odjechało. Podjeżdżasz do linii P-12, wciskasz hamulec do całkowitego zatrzymania (0 km/h), rozglądasz się w lewo-prawo-lewo i dopiero ruszasz.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'B-20 STOP: zawsze pełne zatrzymanie 0 km/h na pierwszym miejscu przed P-12',
            rightLabelPl: 'Powolne toczenie się na 1. biegu przez znak B-20 STOP',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'A-7: płynny przejazd przy pełnej widoczności i pustej drodze głównej',
            rightLabelPl: 'Zatrzymanie na środku przejścia dla pieszych zamiast przed linią P-12',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Przed znakiem B-20 STOP stał przed Tobą inny samochód, który zatrzymał się przed linią P-12 i odjechał. Podjeżdżasz do linii P-12, a droga z pierwszeństwem jest zupełnie pusta. Czy musisz się zatrzymać?',
          optionsPl: <String>[
            'Tak — każdy kierujący ma obowiązek zatrzymać się do 0 km/h przed linią P-12 (lub w miejscu widoczności)',
            'Nie — wystarczyło wcześniejsze zatrzymanie w kolejce za poprzednim pojazdem',
            'Nie — skoro droga z pierwszeństwem jest pusta, wystarczy zwolnić do 5 km/h',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Obowiązek wynikający ze znaku B-20 dotyczy każdego pojazdu z osobna po dojechaniu do linii zatrzymania P-12 (lub miejsca zapewniającego widoczność drogi z pierwszeństwem).',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m10_s11',
        titlePl: '5 Najtrudniejszych Skrzyżowań z Egzaminów WORD (Analiza krok po kroku)',
        bodyParagraphsPl: <String>[
          '1. Łamane pierwszeństwo D-1 + T-6a (gruba linia skręca w prawo), Ty jedziesz prosto, a z prawej (też z grubej linii) jedzie inne auto: NIE włączasz kierunkowskazu (bo jedziesz prosto), ale USTĘPUJESZ autu z prawej (bo obaj jesteście na grubej linii — działa prawa ręka!).',
          '2. Dwa auta na cienkich liniach (Ty masz A-7 + T-6c, pojazd z prawej ma B-20 + T-6d): po przejeździe aut z drogi głównej nie ma znaczenia, że on ma STOP, a Ty A-7 — on zatrzymuje się przed P-12 do zera, ale ma pierwszeństwo przed Tobą (jest z Twojej prawej)!',
          '3. Rondo C-12 + A-7 z torowiskiem tramwajowym: wpuszczasz tramwaj ZJEŻDŻAJĄCY z ronda (ma pierwszeństwo przed autami na rondzie i zjeżdżającymi), ale tramwaj WJEŻDŻAJĄCY przed A-7 musi ustąpić Tobie na rondzie.',
          '4. Rondo 2-pasmowe bez P-8: chcesz skręcić w lewo, zajmujesz lewy pas, mijasz 2. zjazd, włączasz prawy migacz i przed zmianą pasa na prawy USTĘPUJESZ autom jadącym prawym pasem (w razie tłoku robisz dodatkowe kółko).',
          '5. B-20 STOP pod sygnalizatorem S-1: gdy świeci S-1 zielone — B-20 nie obowiązuje (hierarchia art. 5 PoRD). Gdy sygnalizacja jest wyłączona (lub miga żółte), B-20 wraca do gry i musisz stanąć do 0 km/h! Uwaga: przy czerwonym S-1 + zielonej strzałce S-2 zawsze zatrzymujesz się przed sygnalizatorem!',
        ],
        keyRuleHighlightPl:
            '5 filarów pewności: 1) Prawa ręka na tej samej randze (gruba/cienka), 2) Migacz tylko przy skręcie, 3) Zjeżdżający tramwaj na rondzie ma pierwszeństwo, 4) Zmiana pasa na rondzie z ustąpieniem, 5) STOP = 0 km/h.',
        relatedSignCodes: <String>['D-1', 'T-6a', 'A-7', 'T-6c', 'B-20', 'C-12', 'S-1'],
        wordTrapWarningPl:
            'Każda z tych 5 sytuacji pojawia się regularnie zarówno w testach państwowych (pytania za 3 pkt), jak i na trasach egzaminu praktycznego w miastach wojewódzkich. Przerób je z naszym symulatorem 2D skrzyżowań!',
        legalBasisPl: 'Art. 5, art. 22, art. 25 PoRD oraz § 5, § 21, § 36, § 43, § 89, § 96 Rozporządzenia ZSD',
        mnemonicTipPl:
            '„Ranga → Prawa ręka → Szyna → Migacz → Zero na STOP” — pięć kroków kontrolnych na każde trudne skrzyżowanie.',
        practicalExamplePl:
            'Na egzaminie dojeżdżasz do ronda przy wyłączonych światłach (miga żółte): od razu włącza się reguła znaków A-7 + C-12 i musisz szczególnie uważać na zjeżdżający z wyspy tramwaj oraz pilnować prawego kierunkowskazu przy zjeździe.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Działające S-1 zielone unieważnia A-7 i B-20 (art. 5 PoRD)',
            rightLabelPl: 'Zatrzymywanie się na B-20 przy świecącym zielonym świetle S-1',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zielona strzałka S-2 przy czerwonym S-1 = obowiązkowy STOP przed sygnalizatorem',
            rightLabelPl: 'Przejeżdżanie warunkowo na S-2 bez pełnego zatrzymania',
          ),
        ],
        visualDiagramId: 'broken_priority_t6',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Dojeżdżasz do skrzyżowania, na którym pod sygnalizatorem S-1 znajduje się znak B-20 STOP. Sygnalizator S-1 nadaje sygnał ZIELONY. Czy musisz zatrzymać się przed linią P-12?',
          optionsPl: <String>[
            'Nie — sygnały świetlne stoją wyżej w hierarchii norm (art. 5 PoRD) niż znaki drogowe',
            'Tak — znak B-20 STOP obowiązuje zawsze, nawet przy zielonym świetle',
            'Tak — ale tylko w obszarze zabudowanym między godziną 6:00 a 22:00',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z hierarchią norm z art. 5 PoRD działająca sygnalizacja świetlna ma pierwszeństwo przed znakami drogowymi (A-7, B-20, D-1). B-20 obowiązuje dopiero przy wyłączonej sygnalizacji lub żółtym świetle migającym.',
        ),
        minimumReadSeconds: 45,
      ),
    ],
  );

  static const OskModule _module11 = OskModule(
    moduleNumber: 11,
    id: 'osk_module_11',
    titlePl: 'Prędkość dopuszczalna, bezpieczna i odstęp (v/2)',
    subtitlePl:
        'Limity prędkości w Polsce 2026, prędkość bezpieczna, odstęp v/2 na A i S oraz fizyka drogi zatrzymania',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[9],
    topicKeywordsPl: <String>[
      'prędkość',
      'bezpieczny odstęp',
      'droga hamowania',
      'autostrada',
      'strefa zamieszkania',
      'przyczepa',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m11_s01',
        titlePl: 'Prędkość bezpieczna vs prędkość dopuszczalna (art. 19 PoRD)',
        bodyParagraphsPl: <String>[
          'Prędkość dopuszczalna to wyłącznie górna granica ustalona przepisami lub znakami (np. B-33) dla idealnych warunków drogowych. Prędkość bezpieczna (art. 19 ust. 1 PoRD) to prędkość zapewniająca pełne panowanie nad pojazdem z uwzględnieniem rzeźby terenu, stanu i widoczności drogi, stanu i ładunku pojazdu, warunków atmosferycznych oraz natężenia ruchu.',
          'Możesz dostać mandat nawet wtedy, gdy nie przekraczasz limitu na znaku! Jeśli w gęstej mgle, na gołoledzi, podczas ulewy lub mijając dzieci przy drodze jedziesz 50 km/h na limicie 50 km/h i nie jesteś w stanie bezpiecznie wyhamować — naruszasz art. 19 ust. 1 PoRD (niedostosowanie prędkości do warunków ruchu).',
          'Druga strona medalu (art. 19 ust. 2 pkt 1 PoRD): kierujący ma obowiązek jechać z prędkością NIEUTRUDAJĄCĄ jazdy innym kierującym. Bezzasadnie wolna jazda (np. 30 km/h na suchej, pustej drodze przy limicie 70 km/h) tamuje ruch i na egzaminie WORD kończy się wynikiem negatywnym.',
        ],
        keyRuleHighlightPl:
            'Prędkość bezpieczna ≤ prędkość dopuszczalna. Zawsze dostosuj tempo do pogody i widoczności, ale na czystej drodze jedź płynnie i nie tamuj ruchu!',
        relatedSignCodes: <String>['B-33', 'D-42', 'A-17', 'A-32'],
        wordTrapWarningPl:
            'Pułapka WORD: w pytaniu „Czy na drodze o limicie 90 km/h zawsze możesz jechać 90 km/h?” poprawna odpowiedź to NIE — w mgle, deszczu, nocy lub na śliskiej nawierzchni musisz jechać wolniej (prędkością bezpieczną).',
        legalBasisPl: 'Art. 19 ust. 1–2 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Limit to sufit, pogoda to podłoga” — nie wolno przebić sufitu, ale nie wolno też wlec się bez powodu i tworzyć korka.',
        practicalExamplePl:
            'Podczas egzaminu na suchej drodze dwupasmowej o limicie 70 km/h kursant jedzie 35 km/h ze strachu — egzaminator przerywa/ocenia negatywnie za brak dynamiki i utrudnianie ruchu. Gdy jednak zaczyna padać gęsty śnieg, zwolnienie do 40 km/h jest wzorową decyzją.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zwolnienie do 30 km/h w gęstej mgle lub na lodzie przy limicie 50 km/h',
            rightLabelPl: 'Jazda 50 km/h po oblodzonej jezdni „bo tyle wolno ze znaku”',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Płynna jazda blisko limitu na suchej, pustej drodze z dobrą widocznością',
            rightLabelPl: 'Jazda 25 km/h bez powodu na pustej drodze poza zabudowanym',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz w obszarze zabudowanym (limit 50 km/h) podczas bardzo gęstej mgły ograniczającej widoczność do 20 m. Czy jadąc 50 km/h możesz zostać ukarany mandatem?',
          optionsPl: <String>[
            'Tak — za niedostosowanie prędkości do warunków ruchu (art. 19 ust. 1 PoRD)',
            'Nie — skoro nie przekraczasz 50 km/h, jedziesz w pełni przepisowo',
            'Nie — o ile włączysz światła przeciwmgłowe przednie i tylne',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Prędkość dopuszczalna nie zwalnia z obowiązku jazdy z prędkością bezpieczną zapewniającą panowanie nad pojazdem w panujących warunkach atmosferycznych i widoczności.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m11_s02',
        titlePl: 'Limity dla aut osobowych, motocykli i ciężarowych do 3,5 t (art. 20 PoRD)',
        bodyParagraphsPl: <String>[
          'Dla samochodu osobowego, motocykla oraz samochodu ciężarowego o dopuszczalnej masie całkowitej (DMC) nieprzekraczającej 3,5 t obowiązują w Polsce (stan prawny 2026) następujące ustawowe limity:',
          '• 20 km/h — w strefie zamieszkania (znak D-40) przez całą dobę;\n• 50 km/h — w obszarze zabudowanym (znak D-42) przez całą dobę (24h — brak podwyższenia w nocy!);\n• 90 km/h — poza obszarem zabudowanym na drodze jednojezdniowej dwukierunkowej (oraz pozostałych drogach).',
          '• 100 km/h — poza obszarem zabudowanym na drodze dwujezdniowej co najmniej o 2 pasach w każdym kierunku ORAZ na drodze ekspresowej jednojezdniowej (D-7);\n• 120 km/h — na drodze ekspresowej dwujezdniowej (D-7);\n• 140 km/h — na autostradzie (D-9).',
        ],
        keyRuleHighlightPl:
            'Osobówka / motocykl / ciężarówka ≤ 3,5 t: 20 (strefa) → 50 (zabudowany 24h) → 90 (1-jezdniowa) → 100 (2-jezdniowa / S 1-jezdniowa) → 120 (S 2-jezdniowa) → 140 (A).',
        relatedSignCodes: <String>['D-40', 'D-42', 'D-43', 'D-7', 'D-9'],
        wordTrapWarningPl:
            'Podwójna pułapka WORD: 1) W obszarze zabudowanym 50 km/h obowiązuje 24 godziny na dobę (nie 60 km/h w nocy!). 2) Droga ekspresowa JEDNOJEZDNIOWA ma limit 100 km/h (nie 120 km/h!).',
        legalBasisPl: 'Art. 20 ust. 1 i 1a Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„20 – 50 – 90 – 100 – 120 – 140”: zapamiętaj, że dwujezdniowa zwykła i ekspresowa jednojezdniowa dzielą ten sam limit 100 km/h.',
        practicalExamplePl:
            'Wyjeżdżasz z miasta za znak D-43 na drogę dwujezdniową z 2 pasami w każdym kierunku i fizycznym pasem rozdziału (zielenią/barierą): bez dodatkowych znaków B-33 wolno Ci jechać 100 km/h, a nie 90 km/h.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Obszar zabudowany (D-42): 50 km/h przez całą dobę (dzień i noc)',
            rightLabelPl: 'Jazda 60 km/h w nocy po obszarze zabudowanym bez znaku B-33',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Ekspresowa 1-jezdniowa: 100 km/h | Ekspresowa 2-jezdniowa: 120 km/h',
            rightLabelPl: 'Jazda 120 km/h na jednojezdniowej drodze ekspresowej',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kierujesz samochodem osobowym na drodze ekspresowej jednojezdniowej poza obszarem zabudowanym (brak znaków B-33). Jaka jest dopuszczalna prędkość?',
          optionsPl: <String>[
            '100 km/h',
            '120 km/h',
            '90 km/h',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Na drodze ekspresowej jednojezdniowej limit dla aut osobowych wynosi 100 km/h; 120 km/h obowiązuje wyłącznie na drodze ekspresowej dwujezdniowej.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m11_s03',
        titlePl: 'Samochód z przyczepą, ciężarowe >3,5 t i autobusy (50 / 70 / 80 km/h)',
        bodyParagraphsPl: <String>[
          'Zupełnie inne, znacznie niższe limity (art. 20 ust. 3 PoRD) obowiązują dla: zespołu pojazdów (samochód z przyczepą — KAŻDĄ, nawet lekką do 750 kg!), samochodu ciężarowego o DMC powyżej 3,5 t, autobusu oraz pojazdu przewożącego towary niebezpieczne.',
          'Limity dla tej grupy pojazdów:\n• 20 km/h — strefa zamieszkania (D-40);\n• 50 km/h — obszar zabudowany (D-42);\n• 70 km/h — poza obszarem zabudowanym na drodze jednojezdniowej (pozostałe drogi);\n• 80 km/h — na drodze dwujezdniowej o min. 2 pasach w każdym kierunku, na drodze ekspresowej oraz na autostradzie!',
          'JEDYNY WYJĄTEK (art. 20 ust. 4 PoRD): autobus spełniający dodatkowe warunki techniczne (tzw. autobus „Tempo 100”) może poruszać się po autostradzie i drodze ekspresowej z prędkością do 100 km/h.',
        ],
        keyRuleHighlightPl:
            'Z przyczepą (nawet lekką 750 kg!), ciężarówką >3,5 t lub zwykłym autobusem: 50 (zabudowany) → 70 (poza zabudowanym 1-jezdniowa) → MAX 80 km/h (nawet na autostradzie!).',
        relatedSignCodes: <String>['D-42', 'D-7', 'D-9', 'B-33', 'T-23b'],
        wordTrapWarningPl:
            'Najczęstszy błąd kursantów kat. B na egzaminie: „Ciągnę tylko małą przyczepkę bagażową z marketu (do 750 kg), więc na autostradzie mogę jechać 140 km/h”. FAŁSZ! Każda przyczepa tworzy zespół pojazdów i tnie limit na autostradzie do 80 km/h!',
        legalBasisPl: 'Art. 20 ust. 3 i ust. 4 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Przyczepa = 50 / 70 / 80, choćby była pusta i lekka! Wyjątek to autobus Tempo 100 na S i A”.',
        practicalExamplePl:
            'Jedziesz osobówką z przyczepką lekką (DMC 500 kg) trasą S7 (ekspresowa dwujezdniowa) z Warszawy do Gdańska — Twój maksymalny dozwolony limit to 80 km/h, a nie 120 km/h.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Samochód osobowy z lekką przyczepą na autostradzie: max 80 km/h',
            rightLabelPl: 'Jazda 100–140 km/h na autostradzie z lekką przyczepą 750 kg',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Autobus z homologacją Tempo 100 na autostradzie i S: 100 km/h',
            rightLabelPl: 'Zwykły autobus jadący 100 km/h po drodze jednojezdniowej poza miastem',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz samochodem osobowym ciągnącym lekką przyczepę o DMC 600 kg po autostradzie. Z jaką maksymalną prędkością wolno Ci się poruszać?',
          optionsPl: <String>[
            '80 km/h',
            '100 km/h',
            '140 km/h',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zespół pojazdów (samochód + jakakolwiek przyczepa, nawet lekka do 750 kg) ma maksymalny limit 80 km/h na drodze ekspresowej i autostradzie (art. 20 ust. 3 PoRD).',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m11_s04',
        titlePl: 'Limity szczególne: ciągnik, wolnobieżny, holowanie, hulajnoga, microcar',
        bodyParagraphsPl: <String>[
          'Poza głównymi kategoriami PoRD wprowadza ścisłe limity szczególne dla wybranych pojazdów i sytuacji:\n• Ciągnik rolniczy (również z przyczepą): max 30 km/h;\n• Pojazd wolnobieżny (np. walec, koparka, kombajn): konstrukcyjnie max 25 km/h;\n• Motocykl lub motorower przewożący dziecko w wieku do 7 lat: max 40 km/h!',
          '• Holowanie pojazdu silnikowego (art. 31 ust. 1 PoRD): max 30 km/h w obszarze zabudowanym i max 60 km/h poza obszarem zabudowanym (pamiętaj o zakazie holowania na autostradzie przez inny pojazd niż pomoc drogowa!);\n• Pojazd z urządzeniem wystającym do przodu >1,5 m od siedzenia kierowcy: 30 km/h w zabudowanym / 60 km/h poza nim.',
          '• Hulajnoga elektryczna i urządzenie transportu osobistego (UTO): max 20 km/h (a na drodze dla pieszych — prędkość zbliżona do pieszego);\n• Motorower i czterokołowiec lekki (kat. AM): max 45 km/h;\n• W strefie zamieszkania (D-40): zawsze max 20 km/h, pieszy ma pierwszeństwo przed każdym pojazdem, a osoba z niepełnosprawnością i dziecko korzystają z pełnej ochrony.',
        ],
        keyRuleHighlightPl:
            'Hulajnoga/UTO = 20 | Wolnobieżny = 25 | Ciągnik = 30 | Holowanie = 30 / 60 | Motocykl z dzieckiem <7 lat = 40 | Motorower / czterokołowiec lekki = 45 km/h.',
        relatedSignCodes: <String>['D-40', 'D-42', 'B-6', 'C-13', 'D-9'],
        wordTrapWarningPl:
            'Pułapka na egzaminie: ciągnik rolniczy ma limit 30 km/h (a nie 25 km/h jak pojazd wolnobieżny!), natomiast motocykl wiozący 6-letnie dziecko nie może przekroczyć 40 km/h nawet na autostradzie.',
        legalBasisPl: 'Art. 2 pkt 34, 42c, 46; art. 20 ust. 6; art. 31 ust. 1 PoRD',
        mnemonicTipPl:
            '„20 hulajnoga – 25 walec – 30 traktor (i holowanie w mieście) – 40 dziecko na motorze – 45 motorower”.',
        practicalExamplePl:
            'Gdy holujesz zepsute auto kolegi na lince w mieście (obszar zabudowany), nie możesz jechać 50 km/h jak reszta ruchu — Twój ustawowy limit to 30 km/h, nawet jeśli ulica jest dwupasmowa.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Holowanie na lince: 30 km/h w zabudowanym / 60 km/h poza zabudowanym',
            rightLabelPl: 'Holowanie innego auta osobowego po autostradzie na zwykłej lince',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Hulajnoga elektryczna: max 20 km/h (na chodniku tempo pieszego)',
            rightLabelPl: 'Jazda ciągnikiem rolniczym 45 km/h poza obszarem zabudowanym',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaka jest maksymalna dopuszczalna prędkość dla pojazdu holowanego i holującego podczas holowania na drodze poza obszarem zabudowanym (np. na drodze krajowej)?',
          optionsPl: <String>[
            '60 km/h',
            '30 km/h',
            '70 km/h',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 31 ust. 1 pkt 1 PoRD prędkość zespołu pojazdów podczas holowania nie może przekraczać 30 km/h na obszarze zabudowanym i 60 km/h poza tym obszarem.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m11_s05',
        titlePl: 'Znak B-33 w mieście i poza nim oraz utrata prawa jazdy (+50 km/h)',
        bodyParagraphsPl: <String>[
          'Znak B-33 („ograniczenie prędkości”) może nie tylko obniżać, lecz także PODNOSIĆ dopuszczalną prędkość (art. 21 PoRD). Jeśli w obszarze zabudowanym stoi znak B-33 z liczbą 70, samochody osobowe, motocykle i ciężarowe do 3,5 t mogą jechać 70 km/h (chyba że na skrzyżowaniu znak zostanie odwołany!).',
          'UWAGA (art. 21 ust. 2 PoRD): podwyższenie prędkości znakiem B-33 powyżej 50 km/h w obszarze zabudowanym NIE dotyczy pojazdów z przyczepą, ciężarowych >3,5 t, autobusów ani pojazdów z limitami szczególnymi — dla nich w mieście maksimum to nadal 50 km/h (a niższy B-33, np. 30, obowiązuje wszystkich!).',
          'SUROWA SANKCJA: Przekroczenie dopuszczalnej prędkości o WIĘCEJ NIŻ 50 km/h w obszarze zabudowanym (np. 101 km/h przy limicie 50, albo 121 km/h przy B-33 „70”) skutkuje natychmiastowym ZATRZYMANIEM PRAWA JAZDY NA 3 MIESIĄCE (oraz wysokim mandatem i 13–15 pkt karnymi; przy recydywie mandat podwaja się!).',
        ],
        keyRuleHighlightPl:
            'B-33 „70” w mieście podnosi limit osobówkom (nie z przyczepą!). Przekroczenie > +50 km/h w obszarze zabudowanym = utrata prawa jazdy na 3 miesiące!',
        relatedSignCodes: <String>['B-33', 'B-34', 'B-43', 'D-42'],
        wordTrapWarningPl:
            'Podchwytliwe na WORD: 1) Znak B-33 jest odwoływany przez najbliższe skrzyżowanie (chyba że jest to strefa B-43!). 2) Jeśli podczas 3-miesięcznego zatrzymania prawa jazdy wsiądziesz za kółko, okres zatrzymania wydłuża się do 6 miesięcy, a za drugim razem tracisz uprawnienia całkowicie!',
        legalBasisPl: 'Art. 21 ust. 1–2, art. 135 ust. 1 pkt 2 PoRD oraz art. 102 ust. 1 pkt 4 UoKP',
        mnemonicTipPl:
            '„+51 w zabudowanym = 3 miesiące na rowerze” — liczy się przekroczenie ponad aktualnie obowiązujący limit w obszarze zabudowanym (50 lub podniesiony przez B-33).',
        practicalExamplePl:
            'Na trzypasmowej arterii miejskiej w obszarze zabudowanym stoi B-33 (70). Jedziesz osobówką 70 km/h, mijasz skrzyżowanie, za którym nie powtórzono B-33 (70) — od tego miejsca limit automatycznie spada z powrotem do 50 km/h!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Osobówka w mieście za B-33 (70): wolno 70 km/h do najbliższego skrzyżowania',
            rightLabelPl: 'Auto z przyczepą w mieście za B-33 (70) jadące 70 km/h (nadal max 50!)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Znak B-43 (strefa ograniczonej prędkości): nie odwołuje go skrzyżowanie',
            rightLabelPl: 'Kontynuowanie 70 km/h za skrzyżowaniem bez powtórzonego znaku B-33',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W obszarze zabudowanym ustawiono znak B-33 z liczbą „70”. Jedziesz samochodem osobowym z lekką przyczepą (DMC 750 kg). Z jaką maksymalną prędkością możesz jechać za tym znakiem?',
          optionsPl: <String>[
            '50 km/h',
            '70 km/h',
            '60 km/h',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 21 ust. 2 PoRD podwyższenie prędkości znakiem B-33 powyżej 50 km/h w obszarze zabudowanym nie dotyczy zespołu pojazdów (samochodu z przyczepą) — jego limit nadal wynosi 50 km/h.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m11_s06',
        titlePl: 'Obowiązkowy odstęp v/2 na autostradzie i ekspresowej (art. 19 ust. 3a)',
        bodyParagraphsPl: <String>[
          'Na autostradzie (D-9) i drodze ekspresowej (D-7) obowiązuje sztywny, mierzalny wzór minimalnego odstępu od pojazdu jadącego przed Tobą na tym samym pasie ruchu (art. 19 ust. 3a PoRD).',
          'Minimalny odstęp w metrach musi wynosić co najmniej POŁOWĘ Twojej aktualnej prędkości wyrażonej w km/h (reguła v/2):\n• przy 140 km/h → minimum 70 metrów,\n• przy 120 km/h → minimum 60 metrów,\n• przy 100 km/h → minimum 50 metrów,\n• przy 80 km/h → minimum 40 metrów.',
          'JEDYNY USTAWOWY WYJĄTEK: przepisu tego nie stosuje się podczas manewru wyprzedzania! W praktyce na drodze odstęp ocenisz dzięki słupkom pikietażowym (stojącym dokładnie co 100 m przy krawędzi jezdni) lub metodą 2 sekund.',
        ],
        keyRuleHighlightPl:
            'Autostrada (D-9) i Ekspresowa (D-7): min. odstęp [m] = połowa prędkości [km/h] (140→70 m, 120→60 m, 100→50 m). Wyjątek: manewr wyprzedzania!',
        relatedSignCodes: <String>['D-9', 'D-7'],
        wordTrapWarningPl:
            'Pułapka WORD: jazda „na zderzaku” na autostradzie lub drodze ekspresowej (odstęp mniejszy niż v/2) to osobne wykroczenie karane mandatem i punktami karnymi! Zasada v/2 dotyczy wszystkich pojazdów, nie tylko ciężarówek.',
        legalBasisPl: 'Art. 19 ust. 3a Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„Prędkość na pół = metry przed maską” — jedziesz 120? Zostaw 60 m. Pomagają białe słupki pikietażowe co 100 m!',
        practicalExamplePl:
            'Jedziesz trasą S8 z prędkością 120 km/h za innym autem. Między wami mieści się tylko ok. 25 m (długość 5 aut) — łamiesz art. 19 ust. 3a PoRD. Zwiększ dystans do min. 60 m (ponad połowę odległości między dwoma słupkami kilometrażowymi) albo wykonaj bezpieczne wyprzedzanie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: '140 km/h → min. 70 m | 120 km/h → min. 60 m | 100 km/h → min. 50 m',
            rightLabelPl: 'Jazda 120 km/h w odległości 15–20 m za poprzedzającym autem bez wyprzedzania',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zbliżenie się podczas legalnego manewru wyprzedzania na A lub S',
            rightLabelPl: '„Poganianie” długimi światłami na zderzaku jadąc za kimś tym samym pasem',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą ekspresową z prędkością 120 km/h za pojazdem poruszającym się tym samym pasem i nie wyprzedzasz go. Jaki minimalny odstęp w metrach nakazuje art. 19 ust. 3a PoRD?',
          optionsPl: <String>[
            '60 metrów',
            '40 metrów',
            '120 metrów',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Minimalny odstęp w metrach na drodze ekspresowej i autostradzie wynosi połowę aktualnej prędkości w km/h: 120 / 2 = 60 m.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m11_s07',
        titlePl: 'Droga zatrzymania = Droga Reakcji + Droga Hamowania (v²)',
        bodyParagraphsPl: <String>[
          'Całkowita DROGA ZATRZYMANIA pojazdu składa się z dwóch zupełnie różnych etapów:\n1) Droga reakcji — dystans, jaki auto pokonuje od chwili zauważenia zagrożenia do momentu naciśnięcia hamulca (zależy liniowo od prędkości v oraz czasu reakcji kierowcy t_r).\n2) Droga hamowania — dystans od naciśnięcia hamulca do zatrzymania pojazdu (0 km/h).',
          'Najważniejsze prawo fizyki w ruchu drogowym: droga hamowania rośnie z KWADRATEM PRĘDKOŚCI (v²)! Oznacza to, że dwukrotny wzrost prędkości (np. z 50 km/h do 100 km/h) wydłuża drogę reakcji 2 razy, ale samą drogę hamowania wydłuża aż CZTEROKROTNIE (2² = 4)!',
          'Przykład na suchej nawierzchni (t_r = 1 s): przy 50 km/h droga reakcji to ~14 m + hamowanie ~13 m = 27 m zatrzymania. Przy 100 km/h reakcja to ~28 m + hamowanie ~52 m = aż ~80 m zatrzymania! Na mokrym asfalcie lub lodzie wartości te rosną jeszcze drastyczniej.',
        ],
        keyRuleHighlightPl:
            'Droga zatrzymania = Droga reakcji (v · t) + Droga hamowania (v²). 2× większa prędkość = 4× dłuższa droga hamowania! 3× większa prędkość = 9× dłuższa droga hamowania!',
        relatedSignCodes: <String>['B-33', 'A-32', 'D-6'],
        wordTrapWarningPl:
            'Klasyczna pułapka testowa WORD: pytanie brzmi „Ile razy wydłuży się droga HAMOWANIA, jeśli zwiększysz prędkość dwukrotnie (np. z 40 do 80 km/h)?”. Odpowiedź to zawsze CZTEROKROTNIE (nie dwukrotnie!).',
        legalBasisPl: 'Zasady fizyki ruchu pojazdów (podstawa szkolenia WORD i art. 19 PoRD)',
        mnemonicTipPl:
            '„Prędkość × 2 → Hamowanie × 4 (kwadrat!)”. Gdy w połowie drogi zatrzymania przy 100 km/h zdążyłbyś już stanąć jadąc 50 km/h, przy 100 km/h uderzasz jeszcze z prędkością ok. 70 km/h!',
        practicalExamplePl:
            'Przed przejściem dla pieszych D-6 w mieście jedziesz 50 km/h i zatrzymujesz się idealnie przed pasami (27 m). Ktoś jadący tą samą ulicą 70 km/h w tym samym punkcie wjeżdża na pasy jeszcze z prędkością ponad 50 km/h!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Prędkość × 2 (50 → 100 km/h) = droga hamowania × 4 (kwadrat prędkości)',
            rightLabelPl: 'Przekonanie, że 2× wyższa prędkość daje tylko 2× dłuższą drogę hamowania',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Droga zatrzymania = droga reakcji + droga hamowania',
            rightLabelPl: 'Utożsamianie drogi hamowania z całkowitą drogą zatrzymania',
          ),
        ],
        visualDiagramId: 'braking_reaction_components',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jeśli zwiększysz prędkość jazdy dwukrotnie (z 50 km/h do 100 km/h) na tej samej nawierzchni, to jak zmieni się droga samego hamowania?',
          optionsPl: <String>[
            'Wydłuży się czterokrotnie (4×)',
            'Wydłuży się dwukrotnie (2×)',
            'Wydłuży się ośmiokrotnie (8×)',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Energia kinetyczna i droga hamowania są wprost proporcjonalne do kwadratu prędkości (v²): dwukrotny wzrost prędkości wydłuża drogę hamowania 2² = 4 razy.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m11_s08',
        titlePl: 'Czas reakcji kierowcy (0,8–1,0 s) a telefon w dłoni (>2,0 s = 55 m na ślepo!)',
        bodyParagraphsPl: <String>[
          'Czas reakcji psychofizycznej wypoczętego, skupionego i trzeźwego kierowcy wynosi od 0,8 do 1,0 sekundy. W tym ułamku sekundy oko widzi zagrożenie, mózg podejmuje decyzję, a noga przenosi się z gazu na hamulec — samochód jedzie w tym czasie bez żadnego spowolnienia!',
          'Gdy patrzysz w ekran telefonu trzymanego w dłoni, piszesz wiadomość lub zmieniasz ustawienia nawigacji, czas reakcji wydłuża się powyżej 2,0 sekund (często 2–4 s). Przy prędkości 100 km/h (27,78 m/s) w ciągu 2 sekund pokonujesz ponad 55 metrów całkowicie NA ŚLEPO!',
          'Nawet w mieście przy 50 km/h (13,9 m/s) dwusekundowe zerknięcie na telefon oznacza niemal 28 metrów jazdy bez kontroli wzrokowej — to równowartość 6 zaparkowanych aut albo całego przejścia dla pieszych z dojazdem. Ponadto art. 45 ust. 2 pkt 1 PoRD wprost zabrania korzystania podczas jazdy z telefonu wymagającego trzymania w ręku.',
        ],
        keyRuleHighlightPl:
            'Czas reakcji = 0,8–1,0 s. Z telefonem w dłoni > 2,0 s: przy 100 km/h przejeżdżasz ponad 55 m na ślepo, zanim w ogóle dotkniesz hamulca!',
        relatedSignCodes: <String>['D-6', 'A-17', 'D-7'],
        wordTrapWarningPl:
            'Pułapka WORD: zakaz z art. 45 ust. 2 pkt 1 PoRD dotyczy trzymania telefonu w ręku podczas jazdy — również w korku lub przed czerwonym światłem (bo nadal uczestniczysz w ruchu)!',
        legalBasisPl: 'Art. 45 ust. 2 pkt 1 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '„100 km/h ≈ 28 m/s; 2 sekundy w telefonie = 55 m w ciemno” (długość ponad pół boiska piłkarskiego!).',
        practicalExamplePl:
            'Jadąc trasą ekspresową 100 km/h, spuszczasz wzrok na 2 sekundy, by przeczytać SMS-a. W tym czasie pokonujesz 55,5 m. Gdy podnosisz wzrok i widzisz korek, dopiero zaczynasz reagować.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Pełne skupienie (t_r = 0,8–1,0 s): najkrótsza możliwa droga reakcji',
            rightLabelPl: 'Zerknięcie w telefon (>2,0 s): ponad 55 m na ślepo przy 100 km/h',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zestaw głośnomówiący lub uchwyt na kokpicie bez trzymania w dłoni',
            rightLabelPl: 'Trzymanie telefonu przy uchu lub w dłoni podczas stania w korku',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz z prędkością 100 km/h (ok. 27,8 m/s) i Twój czas reakcji z powodu korzystania z telefonu wydłuża się do 2,0 sekund. Ile metrów przejedzie samochód, zanim naciśniesz hamulec?',
          optionsPl: <String>[
            'Około 55 metrów',
            'Około 20 metrów',
            'Około 12 metrów',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Przy 100 km/h pojazd pokonuje ok. 27,8 m w każdą sekundę. Przez 2,0 sekundy czasu reakcji daje to ok. 55,5 m przejechanych jeszcze przed rozpoczęciem hamowania.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m11_s09',
        titlePl: 'Jazda po łuku (siła odśrodkowa) — kiedy hamować, a kiedy przyspieszać',
        bodyParagraphsPl: <String>[
          'Podczas jazdy po łuku działa siła odśrodkowa, która rośnie proporcjonalnie do KWADRATU prędkości (v²) i odwrotnie proporcjonalnie do promienia zakrętu. Im ostrzejszy zakręt i im wyższa prędkość, tym silniej auto wypychane jest na zewnętrzną stronę łuku!',
          'ZŁOTA ZASADA TECHNIKI JAZDY: Hamuj i zredukuj bieg PRZED wejściem w zakręt, gdy koła są jeszcze ustawione na wprost! Wtedy 100% przyczepności opon pracuje wyłącznie na wytracenie prędkości.',
          'W samym łuku jedziesz ze stałą, płynną prędkością (lub lekko operujesz gazem na wyjściu z zakrętu, gdy już prostujesz kierownicę — w aucie przednionapędowym delikatne przyspieszenie stabilizuje tor jazdy). Gwałtowne hamowanie w środku zakrętu odbiera przyczepność boczną i grozi poślizgiem (podsterownością lub zarzuceniem tyłu)!',
        ],
        keyRuleHighlightPl:
            'Hamowanie i redukcja biegu PRZED zakrętem na prostych kołach. W zakręcie utrzymuj stałą prędkość, a lekko przyspieszaj dopiero przy wyjściu z łuku!',
        relatedSignCodes: <String>['A-1', 'A-2', 'A-3', 'A-4', 'A-32'],
        wordTrapWarningPl:
            'Częsty błąd na egzaminie praktycznym: wjazd w ostry zakręt na zbyt wysokim biegu i z nadmierną prędkością, a potem nerwowe hamowanie na samym łuku — grozi wynikiem negatywnym za brak panowania nad pojazdem.',
        legalBasisPl: 'Art. 19 ust. 1 PoRD oraz zasady techniki kierowania pojazdem WORD',
        mnemonicTipPl:
            '„Przed łukiem hamuj, w łuku trzymaj, na wyjściu prostuj i dodaj” — nigdy odwrotnie!',
        practicalExamplePl:
            'Przed ostrym zakrętem oznaczonym znakiem A-1 lub A-2 zdejmujesz nogę z gazu i hamujesz jeszcze na prostej, wrzucasz 2. lub 3. bieg, płynnie pokonujesz łuk i dopiero po minięciu jego szczytu lekko przyspieszasz.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zwolnienie i redukcja biegu na prostej PRZED wejściem w łuk',
            rightLabelPl: 'Gwałtowne hamowanie w połowie ostrego zakrętu przy skręconych kołach',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Płynne przejechanie łuku stałą prędkością i przyspieszenie na wyjściu',
            rightLabelPl: 'Wciśnięcie sprzęgła i jazda „na luzie” przez środek łuku',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy należy wykonać zasadnicze hamowanie oraz redukcję biegu podczas pokonywania ostrego zakrętu oznaczonego znakiem A-1?',
          optionsPl: <String>[
            'Przed wejściem w zakręt, gdy koła są jeszcze ustawione na wprost',
            'W połowie zakrętu, przy maksymalnym skręcie kierownicy',
            'Dopiero po przejechaniu połowy zakrętu na wciśniętym sprzęgle',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Hamowanie przed zakrętem pozwala wykorzystać pełną przyczepność opon na wytracenie prędkości i uniknąć utraty przyczepności bocznej wywołanej siłą odśrodkową na łuku.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m11_s10',
        titlePl: 'Wielka Tabela Limitów Prędkości 2026 do szybkiej powtórki',
        bodyParagraphsPl: <String>[
          'Zestawienie 100% najważniejszych limitów prędkości w Polsce (stan prawny 2026) na jednej planszy powtórkowej przed testem WORD:\n• 20 km/h — Strefa zamieszkania (D-40, wszystkie pojazdy) oraz hulajnoga elektryczna / UTO;\n• 25 km/h — Pojazd wolnobieżny;\n• 30 km/h — Ciągnik rolniczy (z przyczepą lub bez) oraz holowanie w obszarze zabudowanym;',
          '• 40 km/h — Motocykl / motorower z dzieckiem do 7 lat;\n• 45 km/h — Motorower i czterokołowiec lekki (kat. AM);\n• 50 km/h — Obszar zabudowany 24h (wszystkie samochody i motocykle);\n• 60 km/h — Holowanie poza obszarem zabudowanym;\n• 70 km/h — Zespół pojazdów (każda przyczepa!), ciężarówka >3,5 t, zwykły autobus na 1-jezdniowej drodze poza zabudowanym;',
          '• 80 km/h — Zespół pojazdów (każda przyczepa!), ciężarówka >3,5 t, zwykły autobus na 2-jezdniowej, ekspresowej (S) i autostradzie (A);\n• 90 km/h — Osobówka / motocykl / ciężarówka ≤3,5 t na 1-jezdniowej poza zabudowanym;\n• 100 km/h — Osobówka/≤3,5 t na 2-jezdniowej (min. 2 pasy) i ekspresowej 1-jezdniowej ORAZ autobus Tempo 100 na S i A;\n• 120 km/h — Ekspresowa 2-jezdniowa (osobówka/motocykl/≤3,5 t);\n• 140 km/h — Autostrada (osobówka/motocykl/≤3,5 t).',
        ],
        keyRuleHighlightPl:
            'Pamiętaj o 4 pewniakach WORD: 50 km/h w zabudowanym 24h | Z przyczepą max 80 km/h na A i S | Odstęp v/2 na A i S | +51 km/h w zabudowanym = prawko na 3 mies.!',
        relatedSignCodes: <String>['D-40', 'D-42', 'D-7', 'D-9', 'B-33'],
        wordTrapWarningPl:
            'Przed zaznaczeniem odpowiedzi na egzaminie zawsze sprawdź w treści pytania: 1) CZYM jedziesz (osobówka vs z przyczepą/ciężarówka >3,5 t), 2) GDZIE jedziesz (zabudowany, 1-jezdniowa, 2-jezdniowa, S 1-jezdniowa, S 2-jezdniowa, autostrada)!',
        legalBasisPl: 'Art. 19, art. 20, art. 21, art. 31 oraz art. 135 PoRD (2026)',
        mnemonicTipPl:
            '„Czym + Gdzie = Limit”: najpierw zidentyfikuj pojazd (czy ma przyczepę lub >3,5 t?), potem rodzaj jezdni (1 czy 2 jezdnie?), a na końcu sprawdź znaki B-33.',
        practicalExamplePl:
            'Pytanie z bazy WORD: „Z jaką maksymalną prędkością możesz jechać samochodem osobowym z przyczepą lekką po drodze ekspresowej dwujezdniowej?”. Krok 1: jest przyczepa! Krok 2: ekspresowa! Wynik: 80 km/h.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Osobówka/motocykl/≤3,5 t: 20 | 50 | 90 | 100 | 120 | 140 km/h',
            rightLabelPl: 'Z przyczepą (każdą!) / >3,5 t / zwykły autobus: 20 | 50 | 70 | 80 | 80 | 80 km/h',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Odstęp na A i S = połowa prędkości w metrach (wyjątek: wyprzedzanie)',
            rightLabelPl: 'Zapominanie, że 2× prędkość = 4× dłuższa droga hamowania',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który zestaw limitów dla samochodu osobowego (bez przyczepy) jest w 100% poprawny: [strefa zamieszkania / zabudowany / S 1-jezdniowa / S 2-jezdniowa / autostrada]?',
          optionsPl: <String>[
            '20 / 50 / 100 / 120 / 140 km/h',
            '20 / 50 / 120 / 120 / 140 km/h',
            '20 / 60 w nocy / 100 / 120 / 140 km/h',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Poprawne limity dla osobówki w 2026 r. to: 20 km/h w strefie zamieszkania, 50 km/h w obszarze zabudowanym (24h), 100 km/h na S jednojezdniowej, 120 km/h na S dwujezdniowej i 140 km/h na autostradzie.',
        ),
        minimumReadSeconds: 45,
      ),
    ],
  );

  static const OskModule _module12 = OskModule(
    moduleNumber: 12,
    id: 'osk_module_12',
    titlePl: 'Wyprzedzanie (art. 24 PoRD) — warunki, wyjątki i zakazy',
    subtitlePl:
        'Obowiązki przed wyprzedzaniem, jazda z prawej strony (2 vs 3 pasy), zakazy na przejściach i wzniesieniach, pojazd uprzywilejowany oraz ciężarówki na A i S',
    legalHoursCount: 2,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[10],
    topicKeywordsPl: <String>[
      'wyprzedzanie',
      'z prawej strony',
      'zakaz wyprzedzania',
      'pojazd uprzywilejowany',
      'art. 24',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m12_s01',
        titlePl: '5 obowiązków PRZED rozpoczęciem wyprzedzania (art. 24 ust. 1–2)',
        bodyParagraphsPl: <String>[
          'Wyprzedzanie to najniebezpieczniejszy manewr w ruchu drogowym, dlatego art. 24 ust. 1 PoRD nakłada na kierującego bezwzględny obowiązek sprawdzenia trzech warunków ZANIM włączy kierunkowskaz i zmieni pas ruchu:',
          '1) Odpowiednia widoczność i dostateczne miejsce do wyprzedzania bez utrudnienia komukolwiek ruchu (musisz mieć zapas drogi na powrót na swój pas);\n2) Kierujący jadący za Tobą nie rozpoczął wyprzedzania (obowiązkowe spojrzenie w lewe lusterko i przez ramię w martwe pole!);\n3) Kierujący jadący przed Tobą na tym samym pasie nie zasygnalizował zamiaru wyprzedzania innego pojazdu, zmiany kierunku jazdy lub zmiany pasa ruchu (lewy kierunkowskaz poprzedzającego auta!).',
          '4) Zasygnalizowanie manewru kierunkowskazem (art. 22 ust. 5) odpowiednio wcześnie i wyraźnie;\n5) Zachowanie bezpiecznego odstępu bocznego — przy wyprzedzaniu roweru, wózka rowerowego, motoroweru, motocykla, hulajnogi elektrycznej, UTO, osoby na UWR lub kolumny pieszych odstęp ten NIE może być mniejszy niż 1 metr!',
        ],
        keyRuleHighlightPl:
            'Zanim wyprzedzisz: 1) Widoczność i miejsce, 2) Lusterko i martwe pole (nikt z tyłu!), 3) Brak lewego kierunkowskazu z przodu, 4) Twój kierunkowskaz, 5) Bezpieczny odstęp (min. 1 m od roweru/hulajnogi/pieszych)!',
        relatedSignCodes: <String>['B-25', 'P-4', 'C-13'],
        wordTrapWarningPl:
            'Na egzaminie WORD często pojawia się pytanie: „Czy przed wyprzedzaniem musisz upewnić się, że pojazd jadący za Tobą nie rozpoczął wyprzedzania?”. TAK — nawet jeśli masz pierwszeństwo przed jadącym z przodu, kierowca za Tobą, który już zaczął manewr, ma prawo go dokończyć!',
        legalBasisPl: 'Art. 24 ust. 1 i ust. 2 PoRD (2026)',
        mnemonicTipPl:
            'Zasada „Przód – Tył – Bok (1 m)”: sprawdź lewy kierunkowskaz z przodu, lusterko/martwe pole z tyłu i zostaw 1 m z boku dla jednośladu lub kolumny pieszych.',
        practicalExamplePl:
            'Jedziesz poza obszarem zabudowanym za ciągnikiem rolniczym, a przed Tobą jedzie jeszcze jeden samochód osobowy. Jeśli ten samochód właśnie włączył lewy kierunkowskaz — NIE wolno Ci rozpocząć wyprzedzania obu pojazdów naraz!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Odstęp od roweru, hulajnogi, motocykla, kolumny pieszych: min. 1 m',
            rightLabelPl: 'Wyprzedzanie innego samochodu osobowego: „bezpieczny odstęp” (bez sztywnego 1 m w ustawie)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Sprawdzenie lewego lusterka + martwego pola przed manewrem',
            rightLabelPl: 'Zajęcie lewego pasa „na pamięć” bez upewnienia się, czy nikt za nami już nie wyprzedza',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaki minimalny odstęp boczny musisz zachować podczas wyprzedzania kierującego rowerem lub hulajnogą elektryczną?',
          optionsPl: <String>[
            'Co najmniej 1 metr',
            'Co najmniej 0,5 metra',
            'Przepisy nie określają wartości liczbowej',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 24 ust. 2 PoRD wprost nakazuje zachowanie co najmniej 1 m odstępu przy wyprzedzaniu roweru, motoroweru, motocykla, hulajnogi elektrycznej, UTO, UWR oraz kolumny pieszych.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m12_s02',
        titlePl: 'Z której strony wyprzedzamy? Wyjątek 1: Pojazd skręcający w lewo',
        bodyParagraphsPl: <String>[
          'Zasada ogólna zapisana w art. 24 ust. 3 PoRD jest prosta: kierujący pojazdem jest obowiązany przy wyprzedzaniu przejeżdżać z LEWEJ strony wyprzedzanego pojazdu.',
          'Od tej reguły ustawa przewiduje trzy ściśle określone wyjątki. Pierwszy i najważniejszy na drodze jednojezdniowej to art. 24 ust. 5 PoRD: wyprzedzanie pojazdu lub uczestnika ruchu, który sygnalizuje zamiar skręcenia w lewo, może odbywać się TYLKO z jego prawej strony!',
          'Dlaczego? Ponieważ skręcający w lewo ma obowiązek zbliżyć się do środka jezdni (lub lewej krawędzi na jednokierunkowej) i ustępuje pojazdom z przeciwka. Próba ominięcia go z lewej strony doprowadziłaby do zderzenia czołowo-bocznego. Warunek: po prawej stronie musi być wystarczająco miejsca na jezdni (nie wjeżdżaj na chodnik ani na drogę dla pieszych!).',
        ],
        keyRuleHighlightPl:
            'Pojazd sygnalizujący zamiar skrętu w LEWO wolno wyprzedzać WYŁĄCZNIE z jego PRAWEJ strony (art. 24 ust. 5 PoRD).',
        relatedSignCodes: <String>['P-4', 'D-1', 'B-25'],
        wordTrapWarningPl:
            'Pułapka WORD: jeśli pytanie brzmi „Czy pojazd sygnalizujący skręt w lewo możesz wyprzedzić z lewej strony, gdy pas przeciwny jest pusty?”, odpowiedź brzmi NIE! Przepis używa słowa „tylko z jego prawej strony”.',
        legalBasisPl: 'Art. 24 ust. 3 oraz ust. 5 PoRD (2026)',
        mnemonicTipPl:
            '„Lewy kierunek z przodu = mijasz go z prawej strony” (zostawiasz mu lewą stronę wolną na wykonanie skrętu).',
        practicalExamplePl:
            'Na drodze dwukierunkowej pojazd przed Tobą włącza lewy kierunkowskaz i zwalnia, aby skręcić w drogę gruntową lub na posesję. Jeżeli szerokość jezdni po prawej stronie na to pozwala, bezpiecznie wyprzedzasz go z prawej strony.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zasada ogólna: wyprzedzanie z lewej strony',
            rightLabelPl: 'Wyjątek 1 (skręt w lewo): wyłącznie z prawej strony',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Warunek: bezpieczne miejsce na jezdni po prawej stronie',
            rightLabelPl: 'Zakaz zjazdu na chodnik lub pas awaryjny, by wyprzedzić z prawej',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kierujący przed Tobą sygnalizuje zamiar skręcenia w lewo na skrzyżowaniu. Z której strony wolno Ci go wyprzedzić?',
          optionsPl: <String>[
            'Wyłącznie z prawej strony, o ile jest tam bezpieczne miejsce',
            'Z lewej strony, jeśli z przeciwka nic nie jedzie',
            'Z dowolnej strony, zależnie od szerokości pasa',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 24 ust. 5 PoRD wyprzedzanie pojazdu sygnalizującego zamiar skręcenia w lewo może odbywać się tylko z jego prawej strony.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m12_s03',
        titlePl: 'Wyjątek 2: Wyprzedzanie z prawej strony na jezdniach wielopasmowych',
        bodyParagraphsPl: <String>[
          'Art. 24 ust. 10 PoRD dopuszcza wyprzedzanie z prawej strony na odcinku drogi z WYZNACZONYMI pasami ruchu (linie P-1 / P-2) w dwóch przypadkach, które kursanci niezwykle często mylą na egzaminie WORD:',
          'Przypadek A — JEZDNIA JEDNOKIERUNKOWA: wystarczą 2 wyznaczone pasy ruchu (niezależnie od tego, czy droga leży w obszarze zabudowanym, czy poza nim!). Uwaga: na autostradzie (D-9) i drodze ekspresowej dwujezdniowej (D-7) każda jezdnia jest JEDNOKIERUNKOWA, więc 2 pasy w zupełności wystarczą!',
          'Przypadek B — JEZDNIA DWUKIERUNKOWA: w obszarze zabudowanym muszą być co najmniej 2 pasy ruchu przeznaczone do jazdy w tym samym kierunku; poza obszarem zabudowanym muszą być co najmniej 3 pasy ruchu przeznaczone do jazdy w tym samym kierunku!',
        ],
        keyRuleHighlightPl:
            'Wyprzedzanie z prawej na odcinku z wyznaczonymi pasami: Jezdnia 1-kierunkowa = 2 pasy (zawsze) | Jezdnia 2-kierunkowa: 2 pasy w zabudowanym, 3 pasy poza zabudowanym!',
        relatedSignCodes: <String>['D-3', 'D-7', 'D-9', 'D-42'],
        wordTrapWarningPl:
            'Największa pułapka z bazy WORD: „Jedziesz drogą dwukierunkową poza obszarem zabudowanym, która ma po 2 pasy ruchu w każdym kierunku (wyznaczone liniami). Czy wolno wyprzedzić z prawej strony?”. NIE! Bo to jezdnia dwukierunkowa poza obszarem zabudowanym — musiałaby mieć min. 3 pasy w jednym kierunku!',
        legalBasisPl: 'Art. 24 ust. 10 PoRD (2026)',
        mnemonicTipPl:
            'Reguła „1-2-3”: Jezdnia 1-kierunkowa → 2 pasy zawsze; Jezdnia 2-kierunkowa w zabudowanym → 2 pasy; Jezdnia 2-kierunkowa poza zabudowanym → 3 pasy.',
        practicalExamplePl:
            'Na 2-pasmowej autostradzie lewym pasem wlecze się maruder, a prawy pas jest pusty. Ponieważ każda jezdnia autostrady jest jednokierunkowa i ma wyznaczone pasy ruchu, masz prawo wyprzedzić go prawym pasem (zachowując szczególną ostrożność).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Jezdnia jednokierunkowa (np. 1 nitka A/S): wystarczą 2 pasy',
            rightLabelPl: 'Jezdnia dwukierunkowa poza zabudowanym: min. 3 pasy w tym kierunku',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Jezdnia dwukierunkowa w obszarze zabudowanym: min. 2 pasy w tym kierunku',
            rightLabelPl: 'Brak wyznaczonych pasów ruchu (brak linii na jezdni): zakaz wyprzedzania z prawej',
          ),
        ],
        visualDiagramId: 'overtaking_right_side',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Poza obszarem zabudowanym jedziesz drogą DWUKIERUNKOWĄ, na której wyznaczono po 2 pasy ruchu w każdym kierunku. Czy wolno Ci wyprzedzić inny pojazd z prawej strony?',
          optionsPl: <String>[
            'Nie — na jezdni dwukierunkowej poza obszarem zabudowanym potrzebne są co najmniej 3 pasy w tym samym kierunku',
            'Tak — zawsze wystarczą 2 wyznaczone pasy ruchu',
            'Tak — pod warunkiem że nie przekraczasz 90 km/h',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 24 ust. 10 pkt 2 PoRD na jezdni dwukierunkowej poza obszarem zabudowanym wymaga co najmniej 3 pasów przeznaczonych do jazdy w tym samym kierunku.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m12_s04',
        titlePl: 'Wyjątek 3: Tramwaj wyprzedza się z prawej strony! (art. 24 ust. 4)',
        bodyParagraphsPl: <String>[
          'Pojazd szynowy (tramwaj) porusza się po torach i nie ma możliwości zjechania na prawo, aby ułatwić wyprzedzanie. Dlatego art. 24 ust. 4 PoRD ustanawia trzeci wyjątek: pojazd szynowy może być wyprzedzany TYLKO z prawej strony!',
          'Od tej zasady ustawodawca przewidział dwa oczywiste odstępstwa, kiedy tramwaj wolno (a czasem trzeba) wyprzedzić z lewej strony:\n1) Położenie torów uniemożliwia wyprzedzanie z prawej strony (np. torowisko biegnie przy samej prawej krawędzi jezdni);\n2) Wyprzedzanie odbywa się na jezdni jednokierunkowej (tam wolno wyprzedzać tramwaj zarówno z prawej, jak i z lewej strony).',
          'Uwaga praktyczna: wyprzedzając tramwaj z prawej strony, uważaj na przystanki bez wysepki dla pasażerów! Jeśli tramwaj zatrzymuje się lub stoi na takim przystanku, masz bezwzględny obowiązek zatrzymać się przed nim (art. 26 ust. 6) i umożliwić pieszym bezpieczne dojście do chodnika lub wejście do wagonu.',
        ],
        keyRuleHighlightPl:
            'Tramwaj wyprzedza się TYLKO z PRAWEJ strony — chyba że tory uniemożliwiają przejazd z prawej albo jedziesz po jezdni jednokierunkowej.',
        relatedSignCodes: <String>['A-21', 'D-15', 'D-3'],
        wordTrapWarningPl:
            'Pułapka WORD: „Na jezdni jednokierunkowej zbliżasz się do tramwaju jadącego środkiem jezdni. Czy możesz go wyprzedzić z lewej strony?”. TAK! Na jezdni jednokierunkowej zakaz wyprzedzania tramwaju z lewej strony nie obowiązuje.',
        legalBasisPl: 'Art. 24 ust. 4 oraz art. 26 ust. 6 PoRD (2026)',
        mnemonicTipPl:
            '„Tramwaj ma tory, więc mijasz go z prawej” — wyjątek: tory przy prawym krawężniku lub ulica jednokierunkowa.',
        practicalExamplePl:
            'Jedziesz dwukierunkową ulicą w centrum miasta, po której środku biegną tory tramwajowe. Nadjeżdżający tramwaj jedzie wolniej od Ciebie — wyprzedzasz go wyłącznie z prawej strony, sprawdzając wcześniej, czy nie zbliżacie się do przystanku bez wysepki.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Jezdnia dwukierunkowa, tory na środku: tramwaj wyprzedzasz z prawej',
            rightLabelPl: 'Jezdnia jednokierunkowa: tramwaj wolno wyprzedzić z prawej lub z lewej',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Tory przy samej prawej krawędzi: dopuszczalne wyprzedzanie z lewej',
            rightLabelPl: 'Przystanek bez wysepki przy otwieraniu drzwi tramwaju: STOP bezwzględny',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakiej sytuacji wolno wyprzedzić tramwaj z jego lewej strony na jezdni dwukierunkowej?',
          optionsPl: <String>[
            'Gdy położenie torów uniemożliwia wyprzedzenie go z prawej strony',
            'Zawsze, gdy z przeciwka nie jedzie inny pojazd',
            'Wyłącznie wtedy, gdy tramwaj sygnalizuje skręt w prawo',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 24 ust. 4 PoRD dopuszcza wyprzedzanie pojazdu szynowego z lewej strony na jezdni dwukierunkowej wyłącznie wtedy, gdy położenie torów uniemożliwia wyprzedzanie z prawej strony.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m12_s05',
        titlePl: 'Kiedy ZABRANIA się wyprzedzania z prawej strony? (art. 24 ust. 11)',
        bodyParagraphsPl: <String>[
          'Nawet wtedy, gdy jedziesz po drodze z wyznaczonymi pasami ruchu spełniającej warunki z art. 24 ust. 10 (np. 2 pasy w mieście lub jednokierunkowa), art. 24 ust. 11 PoRD wprowadza kategoryczny ZAKAZ wyprzedzania z prawej strony w trzech miejscach o ograniczonej widoczności lub kolizyjności:',
          '1) Przy dojeżdżaniu do wierzchołka wzniesienia;\n2) Na zakręcie oznaczonym znakami ostrzegawczymi (A-1, A-2, A-3, A-4);\n3) Na skrzyżowaniu, z wyjątkiem skrzyżowania o ruchu okrężnym (rondo C-12) lub na którym ruch jest kierowany.',
          'Dlaczego prawo zabrania tam wyprzedzania z prawej? Ponieważ pojazd jadący po Twojej lewej stronie zasłania Ci widok na pobocze, pieszych, wyjeżdżających z prawej strony lub ewentualne przeszkody na prawym pasie za szczytem wzniesienia czy za łukiem drogi.',
        ],
        keyRuleHighlightPl:
            'Zakaz wyprzedzania z prawej strony (art. 24 ust. 11): 1) Dojeżdżanie do wierzchołka wzniesienia, 2) Zakręt ze znakami A-1..A-4, 3) Skrzyżowanie (poza rondem C-12 i ruchem kierowanym).',
        relatedSignCodes: <String>['A-1', 'A-2', 'A-3', 'A-4', 'C-12'],
        wordTrapWarningPl:
            'Pułapka WORD: „Jedziesz 2-pasmową jezdnią jednokierunkową w mieście i dojeżdżasz do skrzyżowania bez sygnalizacji. Czy wolno Ci wyprzedzić jadący lewym pasem samochód z prawej strony?”. NIE! Zakaz z art. 24 ust. 11 pkt 3 zabrania wyprzedzania z prawej na skrzyżowaniu bez sygnalizacji (chyba że wyprzedzany sygnalizuje skręt w lewo!).',
        legalBasisPl: 'Art. 24 ust. 11 PoRD (2026)',
        mnemonicTipPl:
            '„Szczyt – Zakręt z A – Skrzyżowanie (bez świateł/ronda)”: na tych 3 odcinkach prawa strona jest ZAMKNIĘTA do wyprzedzania.',
        practicalExamplePl:
            'Jedziesz dwupasmówką poza miastem (jezdnia jednokierunkowa). Przed Tobą stoi znak A-1 „niebezpieczny zakręt w prawo”. Choć masz 2 pasy w tym samym kierunku, na tym zakręcie nie wolno wyprzedzać z prawej strony — wyprzedź z lewej.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Skrzyżowanie bez sygnalizacji (nie rondo): zakaz wyprzedzania z prawej',
            rightLabelPl: 'Rondo (C-12) lub skrzyżowanie z działającą sygnalizacją: wolno z prawej',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zakręt oznaczony znakiem A-1..A-4: zakaz wyprzedzania z prawej',
            rightLabelPl: 'Łagodny łuk drogi bez znaku ostrzegawczego A-1..A-4: brak zakazu z ust. 11',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą o 2 wyznaczonych pasach w jednym kierunku w obszarze zabudowanym. W którym z poniższych miejsc ZABRANIA się wyprzedzania z prawej strony?',
          optionsPl: <String>[
            'Na zakręcie oznaczonym znakiem ostrzegawczym A-1 oraz przy dojeżdżaniu do wierzchołka wzniesienia',
            'Na skrzyżowaniu o ruchu okrężnym (C-12)',
            'Na skrzyżowaniu z działającą sygnalizacją świetlną',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 24 ust. 11 PoRD zabrania wyprzedzania z prawej strony przy dojeżdżaniu do wierzchołka wzniesienia, na zakręcie oznaczonym znakami ostrzegawczymi (A-1..A-4) oraz na skrzyżowaniu (poza rondem i ruchem kierowanym).',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m12_s06',
        titlePl: 'Gdzie obowiązuje całkowity zakaz wyprzedzania? (art. 24 ust. 7 i znaki)',
        bodyParagraphsPl: <String>[
          'Art. 24 ust. 7 PoRD wymienia trzy miejsca, w których co do zasady ZABRANIA się wyprzedzania pojazdu silnikowego jadącego po jezdni:\n1) Przy dojeżdżaniu do wierzchołka wzniesienia;\n2) Na zakręcie oznaczonym znakami ostrzegawczymi (A-1, A-2, A-3, A-4);\n3) Na skrzyżowaniu (z 3 wyjątkami, które poznasz na kolejnym slajdzie).',
          'WAŻNY NIUANS (art. 24 ust. 8): zakazy z pkt 1 i 2 (wierzchołek wzniesienia oraz zakręt z A-1..A-4) NIE obowiązują, jeśli wyprzedzasz z lewej strony na jezdni JEDNOKIERUNKOWEJ albo na jezdni DWUKIERUNKOWEJ z wyznaczonymi pasami ruchu, pod warunkiem że NIE wjeżdżasz na część jezdni przeznaczoną do ruchu w kierunku przeciwnym!',
          'Ponadto o zakazie decydują znaki drogowe:\n• B-25 „zakaz wyprzedzania” — zabrania wyprzedzania pojazdów silnikowych WIELOŚLADOWYCH (czyli wolno wyprzedzić motocykl jednośladowy, motorower lub rower!);\n• B-26 — zakaz wyprzedzania przez samochody ciężarowe o DMC > 3,5 t;\n• P-4 „linia podwójna ciągła” — zakaz przejeżdżania przez linię (jeśli jednak pas jest tak szeroki, że zmieścisz się bez najechania na P-4, wyprzedzanie samo w sobie nie narusza P-4, o ile nie stoi też B-25!).',
        ],
        keyRuleHighlightPl:
            'Zakaz z art. 24 ust. 7: wzniesienie, zakręt z A-1..A-4 i skrzyżowanie. Na wzniesieniu/zakręcie wolno wyprzedzać, jeśli NIE wjeżdżasz na przeciwny pas (na wyznaczonych pasach lub jezdni 1-kierunkowej)!',
        relatedSignCodes: <String>['B-25', 'B-26', 'P-4', 'A-1', 'A-2'],
        wordTrapWarningPl:
            'Pułapka WORD ze znakiem B-25: „Za znakiem B-25 jedzie przed Tobą motocykl (jednośladowy). Czy wolno Ci go wyprzedzić?”. TAK! Znak B-25 zabrania wyprzedzania wyłącznie pojazdów silnikowych WIELOŚLADOWYCH (samochodów, ciągników, quadów). Motocykl jednośladowy, motorower i rower wolno wyprzedzić!',
        legalBasisPl: 'Art. 24 ust. 7 i ust. 8 PoRD oraz § 23 Rozporządzenia ZSD (2026)',
        mnemonicTipPl:
            '„B-25 = zakaz na 4 koła, 2 koła wolno wyprzedzić!” (chyba że motocykl ma wózek boczny — wtedy staje się wielośladem!).',
        practicalExamplePl:
            'Jedziesz drogą z dwoma pasami w Twoim kierunku (oddzielonymi od przeciwnego kierunku podwójną ciągłą P-4) i widzisz znak A-2 „niebezpieczny zakręt w lewo”. Możesz wyprzedzić auto jadące prawym pasem, jadąc po lewym pasie — nie wjeżdżasz na pas przeciwny ani nie wyprzedzasz z prawej.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'B-25: zakaz wyprzedzania pojazdów silnikowych wielośladowych',
            rightLabelPl: 'Motocykl jednośladowy, rower, motorower, wóz konny: za B-25 WOLNO wyprzedzić',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Wzniesienie / zakręt z A-1..A-4 na 1-pasmowej dwukierunkowej: ZAKAZ',
            rightLabelPl: 'Wzniesienie / zakręt na jednokierunkowej (bez wjazdu na przeciwny pas): WOLNO z lewej',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Za znakiem B-25 „zakaz wyprzedzania” porusza się wolno motocykl jednośladowy (bez przyczepy bocznej). Czy wolno Ci go wyprzedzić bez naruszania linii P-4?',
          optionsPl: <String>[
            'Tak — znak B-25 dotyczy wyłącznie pojazdów silnikowych wielośladowych',
            'Nie — znak B-25 zakazuje wyprzedzania wszystkich pojazdów silnikowych, w tym motocykli',
            'Tak — ale wyłącznie na obszarze zabudowanym',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z § 23 ust. 1 Rozporządzenia w sprawie znaków i sygnałów drogowych znak B-25 zabrania wyprzedzania pojazdów silnikowych wielośladowych.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m12_s07',
        titlePl: '3 wyjątki pozwalające wyprzedzać na skrzyżowaniu (art. 24 ust. 7–8)',
        bodyParagraphsPl: <String>[
          'Co do zasady na skrzyżowaniu obowiązuje zakaz wyprzedzania pojazdu silnikowego. Art. 24 ust. 7 pkt 3 oraz ust. 8 PoRD dopuszczają jednak TRZY dokładnie opisane wyjątki egzaminacyjne:',
          '1) Skrzyżowanie o ruchu okrężnym — rondo oznaczone znakiem C-12;\n2) Skrzyżowanie o ruchu kierowanym — gdy działa sygnalizacja świetlna (S-1..S-3) albo ruchem kieruje policjant / osoba uprawniona (uwaga: gdy sygnalizacja miga na żółto lub jest wyłączona, ruch NIE jest kierowany i zakaz wraca!);\n3) Wyprzedzanie pojazdu sygnalizującego zamiar skręcenia — pod warunkiem że kierujący wyprzedzający NIE wjeżdża na część jezdni przeznaczoną do ruchu w kierunku przeciwnym (najczęściej: wyprzedzanie z prawej strony pojazdu skręcającego w lewo!).',
          'Dodatkowa uwaga WORD: zakaz z art. 24 ust. 7 dotyczy wyprzedzania „pojazdu silnikowego”. Oznacza to, że rowerzysta lub pojazd zaprzęgowy nie są objęte samym zakazem z art. 24 ust. 7 pkt 3 — pod warunkiem zachowania bezpieczeństwa i nienaruszania innych zakazów (np. linii P-4 czy przejścia D-6).',
        ],
        keyRuleHighlightPl:
            'Na skrzyżowaniu wyprzedzasz tylko w 3 przypadkach: 1) Rondo (C-12), 2) Ruch kierowany (działające światła lub policjant), 3) Pojazd sygnalizujący skręt — bez wjazdu na pas przeciwny!',
        relatedSignCodes: <String>['C-12', 'D-1', 'A-5', 'P-4'],
        wordTrapWarningPl:
            'Pułapka WORD: „Na skrzyżowaniu jest sygnalizacja świetlna, ale właśnie pulsuje światło żółte (awaria/tryb nocny). Czy możesz wyprzedzić na nim samochód?”. NIE! Migający żółty sygnał oznacza brak ruchu kierowanego — obowiązują znaki pionowe i ogólny zakaz wyprzedzania na skrzyżowaniu!',
        legalBasisPl: 'Art. 24 ust. 7 pkt 3 oraz ust. 8 PoRD (2026)',
        mnemonicTipPl:
            '„Rondo – Światła – Skręcający”: tylko ta trójka otwiera możliwość wyprzedzania na skrzyżowaniu.',
        practicalExamplePl:
            'Zbliżasz się do dużego skrzyżowania z działającą sygnalizacją świetlną (masz zielone światło S-1). Jadące prawym pasem auto porusza się wolno — możesz je wyprzedzić lewym pasem nawet w obrębie samego skrzyżowania.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Rondo (C-12) lub działająca sygnalizacja (S-1): wyprzedzanie dozwolone',
            rightLabelPl: 'Skrzyżowanie z D-1 lub równorzędne (albo żółte migające): zakaz wyprzedzania auta',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Auto sygnalizuje skręt w lewo (mijasz z prawej, na swoim pasie): dozwolone',
            rightLabelPl: 'Wjazd na pas przeciwny przy wyprzedzaniu auta na zwykłym skrzyżowaniu: ZABRONIONE',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na skrzyżowaniu dróg sygnalizacja świetlna nadaje sygnał żółty migający. Czy wolno Ci na tym skrzyżowaniu wyprzedzić jadący prosto samochód osobowy?',
          optionsPl: <String>[
            'Nie — migający żółty sygnał oznacza, że ruch nie jest kierowany',
            'Tak — bo na skrzyżowaniu stoją sygnalizatory',
            'Tak — o ile znajdujesz się na drodze z pierwszeństwem (D-1)',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Wyjątek z art. 24 ust. 7 pkt 3 dotyczy wyłącznie skrzyżowania o ruchu okrężnym lub na którym ruch jest kierowany. Żółty sygnał migający oznacza brak kierowania ruchem.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m12_s08',
        titlePl: 'Przejścia (D-6), przejazdy rowerowe (D-6a) i kolejowe (art. 26–28)',
        bodyParagraphsPl: <String>[
          'Jedne z najsurowiej karanych wykroczeń w taryfikatorze (1500 zł mandatu i 15 pkt karnych!) to wyprzedzanie w rejonie przejść dla pieszych i przejazdów:',
          '1) Przejście dla pieszych (D-6, P-10) — art. 26 ust. 3 pkt 1 PoRD: ZABRANIU podlega wyprzedzanie POJAZDU na przejściu dla pieszych i BEZPOŚREDNIO przed nim, z wyjątkiem przejścia, na którym ruch jest kierowany (działające światła lub policjant);\n2) Przejazd dla rowerzystów (D-6a, P-11) — art. 27 ust. 4 PoRD: identyczny zakaz wyprzedzania pojazdu na przejeździe i bezpośrednio przed nim, z wyjątkiem przejazdu o ruchu kierowanym;',
          '3) Przejazd kolejowy i tramwajowy (art. 28 ust. 3 pkt 3 oraz ust. 6 PoRD): BEZWZGLĘDNY zakaz wyprzedzania pojazdu na przejeździe kolejowym (i tramwajowym) oraz bezpośrednio przed nim — tutaj NIE ma wyjątku ruchu kierowanego (nawet gdy zapory są podniesione i nic nie świeci, przed przejazdem NIE wyprzedzasz!).',
        ],
        keyRuleHighlightPl:
            'Zakaz wyprzedzania KAŻDEGO pojazdu (nawet roweru!): na D-6, D-6a i bezpośrednio przed nimi (wyjątek: ruch kierowany) ORAZ na przejeździe kolejowym/tramwajowym i przed nim (BEZ wyjątków!).',
        relatedSignCodes: <String>['D-6', 'D-6a', 'G-1a', 'G-3'],
        wordTrapWarningPl:
            'Śmiertelna pułapka WORD: „Przed przejściem dla pieszych bez sygnalizacji jedzie powoli rowerzysta. Czy wolno Ci go wyprzedzić bezpośrednio przed przejściem?”. NIE! Art. 26 ust. 3 mówi o wyprzedzaniu POJAZDU (każdego, nie tylko silnikowego), więc dotyczy też roweru i hulajnogi!',
        legalBasisPl: 'Art. 26 ust. 3 pkt 1, art. 27 ust. 4, art. 28 ust. 3 pkt 3 i ust. 6 PoRD (2026)',
        mnemonicTipPl:
            '„Pieszy i Rower: światła ratują; Pociąg i Tramwaj: nawet światła nie ratują!” (przed przejazdem kolejowym zakaz jest absolutny).',
        practicalExamplePl:
            'Jedziesz dwupasmową aleją w mieście i zbliżasz się do przejścia dla pieszych bez sygnalizacji (D-6). Samochód na prawym pasie jedzie nieco wolniej — NIE przyspieszaj na lewym pasie, by go minąć tuż przed pasami! Nawet jeśli na przejściu nie ma pieszych, samo wyprzedzenie pojazdu bezpośrednio przed D-6 jest ciężkim wykroczeniem.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'D-6 / D-6a z działającą sygnalizacją świetlną: wyprzedzanie dozwolone',
            rightLabelPl: 'D-6 / D-6a bez sygnalizacji (lub żółte migające): zakaz wyprzedzania nawet roweru',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Przejazd kolejowy / tramwajowy z podniesionymi rogatkami: zakaz wyprzedzania!',
            rightLabelPl: 'Mandat za wyprzedzanie na D-6 lub przed nim: 1500 zł (recydywa 3000 zł) + 15 pkt',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się do przejazdu kolejowego z podniesionymi zaporami (rogatkami), przed którym jedzie wolno ciągnik rolniczy. Czy wolno Ci go wyprzedzić bezpośrednio przed przejazdem?',
          optionsPl: <String>[
            'Nie — na przejeździe kolejowym i bezpośrednio przed nim obowiązuje bezwzględny zakaz wyprzedzania',
            'Tak — pod warunkiem że zapory są całkowicie podniesione i nie świeci czerwone światło',
            'Tak — jeśli wyprzedzasz pojazd wolnobieżny lub ciągnik rolniczy',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 28 ust. 3 pkt 3 PoRD wprowadza bezwzględny zakaz wyprzedzania pojazdu na przejeździe kolejowym i bezpośrednio przed nim, niezależnie od stanu zapór.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m12_s09',
        titlePl: 'Zakaz wyprzedzania pojazdu uprzywilejowanego na obszarze zabudowanym!',
        bodyParagraphsPl: <String>[
          'To jeden z najbardziej podchwytliwych przepisów w całym kodeksie drogowym (art. 24 ust. 12 PoRD): ZABRANIA się wyprzedzania pojazdu uprzywilejowanego na obszarze zabudowanym!',
          'Przypomnijmy definicję: pojazd uprzywilejowany to pojazd (karetka, policja, straż pożarna) wysyłający JEDNOCZEŚNIE niebieskie sygnały świetlne i dźwiękowe (oraz pojazd jadący w kolumnie z takimi pojazdami na czele i końcu). Jeśli karetka jedzie bez sygnałów — jest zwykłym uczestnikiem ruchu.',
          'Co poza obszarem zabudowanym (poza znakiem D-42)? Poza obszarem zabudowanym wyprzedzanie pojazdu uprzywilejowanego jest DOZWOLONE! Oczywiście pod warunkiem zachowania szczególnej ostrożności i nieutrudniania mu jazdy (np. na autostradzie lub dwupasmówce, gdy wóz strażacki jedzie 90 km/h prawym pasem).',
        ],
        keyRuleHighlightPl:
            'Pojazd uprzywilejowany (niebieskie błyski + syrena): w obszarze ZABUDOWANYM = ZAKAZ wyprzedzania! POZA obszarem zabudowanym = WOLNO wyprzedzić!',
        relatedSignCodes: <String>['D-42', 'D-43', 'D-9', 'D-7'],
        wordTrapWarningPl:
            'Pułapka WORD: „W obszarze zabudowanym na drodze o 2 pasach w jednym kierunku jedzie powoli (30 km/h) karetka pogotowia na sygnałach świetlnych i dźwiękowych. Czy wolno Ci ją wyprzedzić lewym pasem?”. NIE! Art. 24 ust. 12 zakazuje tego w całym obszarze zabudowanym bez wyjątku na liczbę pasów!',
        legalBasisPl: 'Art. 24 ust. 12 oraz art. 53 PoRD (2026)',
        mnemonicTipPl:
            '„Miasto (zabudowany) = nie ścigasz się z syreną! Trasa (poza zabudowanym) = możesz wyprzedzić bezpiecznie”.',
        practicalExamplePl:
            'Jedziesz autostradą A2 poza obszarem zabudowanym 130 km/h. Na prawym pasie jedzie wóz strażacki z włączonymi sygnałami niebieskimi i dźwiękowymi z prędkością 95 km/h. Możesz go bezpiecznie wyprzedzić lewym pasem, nie zajeżdżając mu drogi.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Obszar zabudowany (D-42): ZAKAZ wyprzedzania pojazdu uprzywilejowanego',
            rightLabelPl: 'Poza obszarem zabudowanym (za D-43): WOLNO wyprzedzić pojazd uprzywilejowany',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Karetka z włączonymi niebieskimi światłami i syreną = pojazd uprzywilejowany',
            rightLabelPl: 'Radiowóz bez włączonych sygnałów = zwykły pojazd (wolno wyprzedzać)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy wolno wyprzedzić pojazd uprzywilejowany wysyłający niebieskie sygnały świetlne i dźwiękowe?',
          optionsPl: <String>[
            'Wyłącznie poza obszarem zabudowanym, z zachowaniem szczególnej ostrożności',
            'Zarówno w obszarze zabudowanym, jak i poza nim, jeśli są co najmniej 2 pasy ruchu',
            'Nigdy — wyprzedzanie pojazdu uprzywilejowanego jest zabronione na każdej drodze',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 24 ust. 12 PoRD zabrania wyprzedzania pojazdu uprzywilejowanego na obszarze zabudowanym; poza nim manewr ten jest dozwolony.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m12_s10',
        titlePl: 'Obowiązki wyprzedzanego (art. 24 ust. 6) i zakaz dla ciężarówek na A/S',
        bodyParagraphsPl: <String>[
          'Art. 24 ust. 6 PoRD chroni kierowcę wykonującego manewr wyprzedzania: kierującemu pojazdem wyprzedzanym ZABRANIA się w czasie wyprzedzania i bezpośrednio po nim zwiększania prędkości! Co więcej, kierujący pojazdem wolnobieżnym, ciągnikiem rolniczym lub pojazdem bez silnika ma obowiązek zjechać jak najbardziej na prawo, a w razie potrzeby nawet zatrzymać się w celu ułatwienia wyprzedzania.',
          'NOWELIZACJA (art. 24 ust. 13–15 PoRD, obowiązująca w 2026 r.) — tzw. zakaz „wyścigów słoni” na autostradach (D-9) i drogach ekspresowych (D-7): kierującemu pojazdem kategorii N2/N3 (ciężarówka > 3,5 t) lub zespołem pojazdów o długości ponad 7 m ZABRANIA się wyprzedzania pojazdu samochodowego na autostradzie i drodze ekspresowej o WYŁĄCZNIE DWÓCH pasach ruchu w danym kierunku!',
          'Wyjątki od zakazu dla ciężarówek na A i S:\n• Gdy pojazd wyprzedzany porusza się z prędkością ZNACZNIE MNIEJSZĄ od dopuszczalnej dla ciężarówek (tj. znacznie poniżej 80 km/h, np. zepsuty pojazd jadący 50 km/h);\n• Gdy wyprzedza się pojazdy wykonujące prace porządkowe, remontowe lub modernizacyjne wysyłające żółte sygnały błyskowe;\n• Na A/S o 3 lub więcej pasach w jednym kierunku ciężarówka może wyprzedzać, ale wyłącznie dwoma pasami położonymi najbliżej prawej krawędzi (zakaz wjazdu na skrajny lewy pas!).',
        ],
        keyRuleHighlightPl:
            'Wyprzedzany NIE może przyspieszać (art. 24 ust. 6). Ciężarówka >3,5 t (i zespół >7 m) ma ZAKAZ wyprzedzania na A i S o 2 pasach (chyba że wyprzedzany jedzie znacznie wolniej niż 80 km/h)!',
        relatedSignCodes: <String>['B-26', 'D-9', 'D-7', 'B-5'],
        wordTrapWarningPl:
            'Pułapka WORD: „Czy na 3-pasmowej autostradzie samochód ciężarowy powyżej 3,5 t może wyprzedzać z wykorzystaniem skrajnego lewego (3.) pasa ruchu?”. NIE! Na A i S o 3 lub więcej pasach ciężarówka >3,5 t oraz zespół >7 m mogą korzystać wyłącznie z dwóch pasów najbliżej prawej krawędzi jezdni (art. 24 ust. 15).',
        legalBasisPl: 'Art. 24 ust. 6 oraz ust. 13–15 PoRD (2026)',
        mnemonicTipPl:
            '„Ciężarówka na A/S: 2 pasy = zakaz wyprzedzania (poza żółwiem); 3 pasy = tylko 2 prawe pasy!”.',
        practicalExamplePl:
            'Jedziesz osobówką lewym pasem na 2-pasmowej drodze ekspresowej S7. Ciężarówka jadąca przed Tobą 79 km/h nie ma prawa wyjechać na lewy pas, aby wyprzedzić drugą ciężarówkę jadącą 77 km/h — różnica 2 km/h nie jest „prędkością znacznie mniejszą”.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Kierowca wyprzedzany: zakaz przyspieszania w trakcie i tuż po manewrze',
            rightLabelPl: 'Ciągnik / wolnobieżny / bez silnika: zjeżdża do prawej i ew. zatrzymuje się',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Ciężarówka >3,5 t na A/S (2 pasy): zakaz wyprzedzania',
            rightLabelPl: 'Wyjątek: pojazd z przodu jedzie znacznie wolniej niż dopuszczalne 80 km/h',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy kierowca samochodu ciężarowego o DMC powyżej 3,5 t może wyprzedzać na autostradzie o wyłącznie 2 pasach ruchu w jednym kierunku?',
          optionsPl: <String>[
            'Gdy pojazd wyprzedzany porusza się z prędkością znacznie mniejszą od dopuszczalnej dla pojazdów N2/N3 (lub wykonuje prace z żółtym błyskiem)',
            'Zawsze, gdy wyprzedzany jedzie wolniej o co najmniej 2 km/h',
            'Wyłącznie w godzinach nocnych od 23:00 do 05:00',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 24 ust. 13–14 PoRD dopuszcza wyprzedzanie przez N2/N3 (>3,5 t) na 2-pasmowej A/S jedynie wtedy, gdy pojazd wyprzedzany jedzie znacznie wolniej od prędkości dopuszczalnej dla tych pojazdów lub wykonuje prace drogowe.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m12_s11',
        titlePl: 'Podsumowanie pułapek wyprzedzania — Tabela TAK / NIE na WORD',
        bodyParagraphsPl: <String>[
          'Zebraliśmy 8 najczęstszych pytań-pułapek z egzaminu państwowego WORD dotyczących wyprzedzania (art. 24, 26, 27 i 28 PoRD). Przećwicz je jak tabliczkę mnożenia — każde z nich jest warte 3 lub 2 punkty w części podstawowej:',
          '• Czy wolno wyprzedzić pojazd sygnalizujący skręt w lewo z jego lewej strony? → NIE (wyłącznie z prawej, art. 24 ust. 5).\n• Czy na drodze 2-kierunkowej o 2 pasach w jednym kierunku poza obszarem zabudowanym wolno wyprzedzić z prawej strony? → NIE (potrzebne min. 3 pasy, art. 24 ust. 10).\n• Czy na 2-pasmowej autostradzie lub ekspresówce dwujezdniowej wolno osobówką wyprzedzić z prawej strony? → TAK (każda jezdnia jest jednokierunkowa, art. 24 ust. 10 pkt 1).\n• Czy wolno wyprzedzić pojazd uprzywilejowany w obszarze zabudowanym? → NIE (poza zabudowanym: TAK, art. 24 ust. 12).',
          '• Czy za znakiem B-25 wolno wyprzedzić motocykl jednośladowy? → TAK (B-25 dotyczy tylko pojazdów silnikowych wielośladowych).\n• Czy przed przejściem dla pieszych bez sygnalizacji wolno wyprzedzić rowerzystę? → NIE (zakaz obejmuje każdy pojazd, art. 26 ust. 3).\n• Czy na rondzie (C-12) wolno wyprzedzać? → TAK (art. 24 ust. 7 pkt 3).\n• Czy kierowca wyprzedzany może przyspieszać w trakcie manewru? → NIE (art. 24 ust. 6).',
        ],
        keyRuleHighlightPl:
            'Złota checklista WORD: 1-2-3 pasy z prawej | Min. 1 m od jednośladu | Zabudowany + uprzywilejowany = NIE | B-25 ≠ jednoślad | D-6 bez świateł = zero wyprzedzania!',
        relatedSignCodes: <String>['B-25', 'B-26', 'D-6', 'C-12', 'D-42'],
        wordTrapWarningPl:
            'Na egzaminie komputerowym uważnie czytaj trzy słowa kluczowe w treści pytania: „jednokierunkowa vs dwukierunkowa”, „w obszarze zabudowanym vs poza nim” oraz „pojazd vs pojazd silnikowy wielośladowy”!',
        legalBasisPl: 'Art. 24, art. 26, art. 27 oraz art. 28 PoRD (stan prawny 2026)',
        mnemonicTipPl:
            'Przed kliknięciem TAK/NIE zadaj sobie 3 szybkie pytania: 1) Czy to skrzyżowanie/przejście/przejazd? 2) Jaka to jezdnia i czy w zabudowanym? 3) Kogo wyprzedzam (auto, jednoślad, tramwaj, karetkę)?',
        practicalExamplePl:
            'Pytanie WORD: „Jedziesz w obszarze zabudowanym drogą dwukierunkową o 2 pasach w jednym kierunku i zbliżasz się do przejścia dla pieszych z działającą sygnalizacją świetlną. Czy wolno Ci wyprzedzić inny pojazd z prawej strony?”. Krok 1: 2 pasy w zabudowanym = OK. Krok 2: przejście z ruchem kierowanym = OK. Odpowiedź: TAK!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'TAK: z prawej na 1-kierunkowej (2 pasy) • na rondzie C-12 • jednoślad za B-25 • uprzywilejowany poza miastem',
            rightLabelPl: 'NIE: z prawej na 2-kier. (2 pasy) poza miastem • przed D-6/kolejowym • uprzywilejowany w mieście • przyspieszanie wyprzedzanego',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Odstęp min. 1 m od roweru, hulajnogi, motocykla i kolumny pieszych',
            rightLabelPl: 'Pojazd skręcający w lewo: wyprzedzasz WYŁĄCZNIE z prawej strony',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Która z poniższych sytuacji jest w 100% ZGODNA z przepisami PoRD (2026)?',
          optionsPl: <String>[
            'Wyprzedzenie samochodu osobowego z prawej strony na 2-pasmowej jezdni jednokierunkowej (poza skrzyżowaniem, wzniesieniem i zakrętem z A-1..A-4)',
            'Wyprzedzenie karetki jadącej na sygnałach w obszarze zabudowanym po sąsiednim pasie',
            'Wyprzedzenie rowerzysty bezpośrednio przed przejściem dla pieszych bez sygnalizacji',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Na jezdni jednokierunkowej o wyznaczonych pasach ruchu wystarczą 2 pasy do wyprzedzania z prawej strony (art. 24 ust. 10 pkt 1). Wyprzedzanie pojazdu uprzywilejowanego w zabudowanym oraz wyprzedzanie jakiegokolwiek pojazdu przed D-6 bez sygnalizacji są zabronione.',
        ),
        minimumReadSeconds: 45,
      ),
    ],
  );

  static const OskModule _module13 = OskModule(
    moduleNumber: 13,
    id: 'osk_module_13',
    titlePl: 'Omijanie, wymijanie, zmiana pasa, suwak, zawracanie i cofanie',
    subtitlePl:
        'Definicje z art. 2 PoRD, zakazy omijania (art. 26–27), zmiana pasa, jazda na suwak (art. 22 ust. 4a), kierunkowskazy oraz zakazy zawracania i cofania',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[10, 11],
    topicKeywordsPl: <String>[
      'omijanie',
      'wymijanie',
      'zmiana pasa',
      'suwak',
      'zawracanie',
      'cofanie',
      'kierunkowskaz',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m13_s01',
        titlePl: 'Wyprzedzanie vs Omijanie vs Wymijanie — definicje 1:1 z art. 2 PoRD',
        bodyParagraphsPl: <String>[
          'Na egzaminie teoretycznym WORD kursanci najczęściej mylą trzy podstawowe manewry z art. 2 Ustawy Prawo o ruchu drogowym. Różnica między nimi jest absolutnie ostra i zależy od dwóch czynników: czy drugi pojazd/uczestnik ruchu się PORUSZA oraz w jakim KIERUNKU jedzie:',
          '1) WYPRZEDZANIE (art. 2 pkt 28) — przejeżdżanie (przechodzenie) obok pojazdu lub uczestnika ruchu PORUSZAJĄCEGO SIĘ w tym samym kierunku (nawet jeśli to traktor jadący 10 km/h lub rowerzysta).\n2) OMIJANIE (art. 2 pkt 27) — przejeżdżanie (przechodzenie) obok NIERUCHOMEGO pojazdu, uczestnika ruchu lub przeszkody (np. zaparkowanego auta, pojazdu stojącego na awaryjnych, pachołków czy dziury w jezdni).',
          '3) WYMIJANIE (art. 2 pkt 26) — przejeżdżanie (przechodzenie) obok pojazdu lub uczestnika ruchu poruszającego się w PRZECIWNYM kierunku. Zgodnie z art. 23 ust. 1 pkt 1 PoRD podczas wymijania masz obowiązek zachować bezpieczny odstęp, a w razie potrzeby zjechać na prawo i zmniejszyć prędkość lub zatrzymać się.',
        ],
        keyRuleHighlightPl:
            'Ruchomy w tym samym kierunku = WYPRZEDZANIE. Nieruchomy pojazd lub przeszkoda = OMIJANIE. Ruch z przeciwka = WYMIJANIE (zachowaj bezpieczny odstęp i zjedź w prawo!).',
        relatedSignCodes: <String>['B-25', 'B-31', 'D-5'],
        wordTrapWarningPl:
            'Pułapka WORD: samochód stojący przed przejściem dla pieszych lub na przystanku autobusowym jest NIERUCHOMY — przejazd obok niego to OMIJANIE, a nie wyprzedzanie! Z kolei powoli jadący kombajn jest w ruchu — to WYPRZEDZANIE.',
        legalBasisPl: 'Art. 2 pkt 26–28 oraz art. 23 ust. 1 pkt 1 PoRD (2026)',
        mnemonicTipPl:
            '„WY-przedzasz = w ruchu przed Tobą, O-mijasz = stoi jak O-biekt, WY-mijasz = jedzie z naprzeciwka”.',
        practicalExamplePl:
            'Na wąskiej drodze osiedlowej z zaparkowanymi autami po prawej stronie widzisz samochód jadący z naprzeciwka. Najpierw OMIJASZ stojące auta, a z pojazdem z przeciwka wykonujesz WYMIJANIE, zjeżdżając w prawo w lukę między autami.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Omijanie (art. 2 pkt 27): obiekt lub pojazd NIERUCHOMY',
            rightLabelPl: 'Wyprzedzanie (art. 2 pkt 28): pojazd PORUSZAJĄCY SIĘ w tym samym kierunku',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Wymijanie (art. 2 pkt 26): pojazd z PRZECIWNEGO kierunku',
            rightLabelPl: 'Obowiązek przy wymijaniu: bezpieczny odstęp, zjazd w prawo, ew. zatrzymanie',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Przejeżdżasz obok samochodu, który zatrzymał się na jezdni z powodu awarii i włączył światła awaryjne. Jaki manewr wykonujesz?',
          optionsPl: <String>[
            'Omijanie',
            'Wyprzedzanie',
            'Wymijanie',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Pojazd unieruchomiony z powodu awarii nie porusza się — przejeżdżanie obok niego jest zgodnie z art. 2 pkt 27 PoRD omijaniem.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m13_s02',
        titlePl: 'Zakazy omijania (art. 26, 27 i 28 PoRD) — piesi, rowery, kolej i tramwaj',
        bodyParagraphsPl: <String>[
          'Omijanie wydaje się prostym manewrem, ale ustawa wprowadza kilka BEZWZGLĘDNYCH zakazów omijania, których złamanie grozi mandatem min. 1500 zł (3000 zł w recydywie), 15 punktami karnymi oraz natychmiastowym przerwaniem egzaminu praktycznego WORD:',
          '1) PIESI (art. 26 ust. 3 pkt 2): zabrania się omijania pojazdu, który jechał w tym samym kierunku, lecz zatrzymał się w celu ustąpienia pierwszeństwa pieszemu (przed przejściem D-6, ale też w każdym innym miejscu!).\n2) ROWERZYŚCI / HULAJNOGI (art. 27 ust. 1a): bezwzględny zakaz omijania pojazdu, który zatrzymał się przed przejazdem dla rowerów (D-6a, D-6b) w celu ustąpienia pierwszeństwa kierującemu rowerem, hulajnogą elektryczną lub UTO.\n3) PRZEJAZDY KOLEJOWE (art. 28 ust. 3 pkt 3): zakaz omijania pojazdów oczekujących na otwarcie ruchu przed zaporami/półzaporami lub sygnałem czerwonym.',
          '4) TRAMWAJ NA PRZYSTANKU (art. 26 ust. 6): jeżeli przystanek tramwajowy (D-15) NIE jest wyposażony w wysepkę dla pasażerów, a na przystanek wjeżdża tramwaj lub stoi na nim, masz obowiązek ZATRZYMAĆ pojazd i umożliwić pieszym swobodne dojście do tramwaju lub na chodnik. Tramwaj stojący na przystanku wolno ominąć WYŁĄCZNIE wtedy, gdy jest tam wysepka dla pasażerów (lub po całkowitym zakończeniu wsiadania/wysiadania i zejściu pieszych z jezdni)!',
        ],
        keyRuleHighlightPl:
            'NIGDY nie omijaj auta zatrzymanego przed przejściem dla pieszych (D-6), przejazdem dla rowerów (D-6a) ani przed zaporami kolejowymi! Tramwaj na przystanku ominiesz tylko przy wysepce dla pasażerów.',
        relatedSignCodes: <String>['D-6', 'D-6a', 'D-15', 'G-1a'],
        wordTrapWarningPl:
            'Pułapka WORD: zakaz omijania przed przejściem dotyczy nawet sytuacji, gdy nie widzisz jeszcze pieszego (zasłania go ciężarówka na prawym pasie)! Jeśli pojazd na sąsiednim pasie zwalnia lub stoi przed pasami — Ty też bezwzględnie hamujesz.',
        legalBasisPl: 'Art. 26 ust. 3 pkt 2, art. 26 ust. 6, art. 27 ust. 1a oraz art. 28 ust. 3 pkt 3 PoRD (2026)',
        mnemonicTipPl:
            '„Stoi sąsiad przed pasami lub rowerami? Hamuj z nim! Wysepka przy tramwaju = możesz jechać, brak wysepki = stój!”.',
        practicalExamplePl:
            'Jedziesz lewym pasem dwupasmowej ulicy w mieście. Dostawczak na prawym pasie zatrzymuje się przed znakiem D-6. Nawet jeśli na pasach nikogo nie widzisz, NIE wolno Ci go ominąć — musisz zatrzymać się przed przejściem.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Przystanek tramwajowy Z WYSEPKĄ dla pasażerów',
            rightLabelPl: 'Przystanek BEZ WYSEPKI — obowiązkowe zatrzymanie przed tramwajem!',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Pojazd stoi przed D-6 / D-6a / rogatkami kolejowymi',
            rightLabelPl: 'Bezwzględny ZAKAZ omijania (mandat 1500 zł + 15 pkt za pasy)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy wolno Ci ominąć tramwaj stojący na przystanku komunikacji publicznej?',
          optionsPl: <String>[
            'Gdy przystanek jest wyposażony w wysepkę dla pasażerów (lub po całkowitym opuszczeniu jezdni przez pieszych)',
            'Zawsze, pod warunkiem użycia sygnału dźwiękowego',
            'Zawsze, jeśli jedziesz z prędkością poniżej 20 km/h',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 26 ust. 6 PoRD na przystanku bez wysepki kierujący musi się zatrzymać, aby zapewnić pieszym bezpieczne dojście do tramwaju lub na chodnik.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m13_s03',
        titlePl: 'Zmiana pasa ruchu (art. 22 ust. 4) — kto ma pierwszeństwo?',
        bodyParagraphsPl: <String>[
          'Zasada pierwszeństwa przy zmianie pasa ruchu w ruchu płynnym (bez zatoru drogowego) jest uregulowana w art. 22 ust. 4 PoRD i składa się z dwóch bardzo ważnych części:',
          '1) Kierujący pojazdem, zmieniając zajmowany pas ruchu, jest obowiązany ustąpić pierwszeństwa pojazdowi jadącemu po pasie ruchu, na który zamierza wjechać (z wyjątkiem sytuacji jazdy na suwak z ust. 4a),\n2) Oraz pojazdowi WJEŻDŻAJĄCEMU na ten pas z PRAWEJ strony!',
          'Dlaczego druga część tego przepisu jest tak ważna na egzaminie? Wyobraź sobie drogę o 3 pasach ruchu w jednym kierunku. Samochód A jedzie lewym pasem, a samochód B prawym pasem. Oba włączają kierunkowskaz i jednocześnie chcą wjechać na pas środkowy. Pierwszeństwo ma samochód B — ten z PRAWEJ strony! Przed każdą zmianą pasa sprawdź lusterko boczne, martwe pole przez ramię i zasygnalizuj manewr kierunkowskazem (art. 22 ust. 5).',
        ],
        keyRuleHighlightPl:
            'Zmieniając pas ruchu, ustępujesz pojazdom jadącym już tym pasem ORAZ pojazdowi wjeżdżającemu na niego z PRAWEJ strony (art. 22 ust. 4 PoRD)!',
        relatedSignCodes: <String>['P-4', 'P-8a', 'D-3'],
        wordTrapWarningPl:
            'Pułapka WORD: samo włączenie kierunkowskazu NIE daje żadnego pierwszeństwa! Ponadto przy jednoczesnej zmianie pasa przez dwa auta na środkowy pas zawsze wygrywa pojazd z PRAWEJ strony (nie ma znaczenia, kto włączył kierunkowskaz wcześniej).',
        legalBasisPl: 'Art. 22 ust. 4 oraz ust. 5 PoRD (2026)',
        mnemonicTipPl:
            '„Dwa auta chcą na środek? Wygrywa PRAWA ręka” — dokładnie tak samo jak na skrzyżowaniu równorzędnym!',
        practicalExamplePl:
            'Na trzypasmowej trasie szybkiego ruchu chcesz zjechać z lewego pasa na środkowy. W prawym lusterku widzisz, że auto z prawego pasa właśnie włączyło lewy kierunkowskaz i zaczyna wjeżdżać na pas środkowy. Musisz mu ustąpić pierwszeństwa.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Pojazd jedzie już docelowym pasem',
            rightLabelPl: 'Ma pierwszeństwo przed każdym zmieniającym pas (poza suwakiem)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Dwa auta jednocześnie zmieniają pas na środkowy',
            rightLabelPl: 'Pierwszeństwo ma pojazd wjeżdżający z PRAWEJ strony',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na drodze o trzech pasach ruchu w jednym kierunku samochód z lewego pasa i samochód z prawego pasa jednocześnie zamierzają wjechać na pas środkowy. Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Kierujący pojazdem wjeżdżającym z prawego pasa',
            'Kierujący pojazdem z lewego pasa, bo jedzie szybciej',
            'Ten, kto pierwszy włączył kierunkowskaz',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 22 ust. 4 PoRD nakazuje zmieniającemu pas ustąpić pierwszeństwa nie tylko jadącemu tym pasem, ale także wjeżdżającemu na niego z prawej strony.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m13_s04',
        titlePl: 'Jazda na suwak (art. 22 ust. 4a–4b PoRD) — kiedy obowiązuje?',
        bodyParagraphsPl: <String>[
          'Jazda na suwak (zamek błyskawiczny) jest w Polsce OBOWIĄZKOWA, ale wyłącznie wtedy, gdy spełnione są DWA warunki łącznie:\n1) Występuje ZNACZNE ZMNIEJSZENIE PRĘDKOŚCI na jezdni z co najmniej dwoma pasami w tym samym kierunku (korek / zator drogowy),\n2) Na jednym z pasów NIE MA możliwości kontynuacji jazdy (zanikanie pasa ruchu lub przeszkoda na pasie).',
          'Jak działa zasada 1:1 (art. 22 ust. 4a)? Kierujący jadący pasem kontynuowanym jest obowiązany — BEZPOŚREDNIO PRZED miejscem wystąpienia przeszkody lub zanikania pasa ruchu — umożliwić jednemu pojazdowi (lub jednemu zespołowi pojazdów) zmianę pasa na sąsiedni. Uwaga: wpuszczamy dokładnie JEDNO auto przed sobą, a nie całą kolumnę!',
          'Jak działa wariant 3 → 1 (art. 22 ust. 4b)? Gdy zanikają DWA pasy (zarówno prawy, jak i lewy) i zostaje tylko pas środkowy, kierujący na pasie środkowym musi wpuścić JEDNO auto z PRAWEJ strony i JEDNO auto z LEWEJ strony przed sobą! Dlaczego dojeżdżamy do samego końca zanikającego pasa? Bo przepis mówi wyraźnie „bezpośrednio przed miejscem zanikania pasa” — wpychanie się 200 m wcześniej psuje płynność i tworzy podwójne korki.',
        ],
        keyRuleHighlightPl:
            'Suwak = KOREK + ZANIKANIE PASA (lub przeszkoda). Dojeżdżasz do samego końca pasa! Wariant 2→1: jeden pojazd przed jednym. Wariant 3→1: 1 z prawego + 1 z lewego przed jednym ze środkowego.',
        relatedSignCodes: <String>['D-14', 'A-12b', 'A-12c'],
        wordTrapWarningPl:
            'Pułapka WORD: jeśli ruch jest PŁYNNY (brak korka), jazda na suwak NIE obowiązuje — wtedy zmieniający pas ma obowiązek ustąpić pierwszeństwa na zasadach ogólnych (art. 22 ust. 4)! Ponadto na pasie rozbiegowym (włączania się do ruchu na autostradzie) suwak NIE działa.',
        legalBasisPl: 'Art. 22 ust. 4a oraz ust. 4b PoRD (2026)',
        mnemonicTipPl:
            '„Dwa warunki suwaka: Korek + Koniec pasa (lub przeszkoda). Na końcu pasa 1 za 1, a przy 3→1: Prawy + Lewy przed Środkowym!”.',
        practicalExamplePl:
            'W mieście prawy pas jest zamknięty z powodu robót drogowych i stoi korek. Kierowca jadący prawym pasem powinien dojechać do samego zwężenia i tam włączyć lewy kierunkowskaz — wtedy pojazd na lewym pasie ma prawny obowiązek go wpuścić.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Korek + koniec pasa / przeszkoda (art. 22 ust. 4a)',
            rightLabelPl: 'Obowiązkowy SUWAK na samym końcu pasa (1:1 lub 1P+1L)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Ruch płynny (bez zatoru) lub pas rozbiegowy',
            rightLabelPl: 'Brak suwaka — zmieniający pas ustępuje pierwszeństwa',
          ),
        ],
        visualDiagramId: 'zipper_merge_suwak',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na drodze o 3 pasach w jednym kierunku występują warunki zatoru, a zarówno prawy, jak i lewy pas kończą się przed zwężeniem do pasa środkowego. Kogo musi wpuścić kierujący jadący pasem środkowym?',
          optionsPl: <String>[
            'Jeden pojazd z prawej strony i jeden pojazd z lewej strony',
            'Wyłącznie jeden pojazd z prawej strony',
            'Wszystkie pojazdy z pasa lewego, a potem z prawego',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 22 ust. 4b PoRD w sytuacji zwężenia z trzech pasów do jednego (środkowego) kierujący pasem środkowym ma obowiązek umożliwić zmianę pasa jednemu pojazdowi z prawej i jednemu pojazdowi z lewej strony.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m13_s05',
        titlePl: 'Zmiana kierunku jazdy (skręt w prawo i w lewo) — pozycja na jezdni',
        bodyParagraphsPl: <String>[
          'Zanim wykonasz skręt na skrzyżowaniu, musisz ustawić samochód na właściwej części jezdni. Art. 22 ust. 2 PoRD określa precyzyjnie, do której krawędzi podjeżdżamy:',
          '1) SKRĘT W PRAWO: kierujący jest obowiązany zbliżyć się do PRAWEJ krawędzi jezdni (chyba że pasy ruchu wskazują inaczej).\n2) SKRĘT W LEWO na drodze DWUKIERUNKOWEJ: zbliżasz się do ŚRODKA jezdni (do osi jezdni, nie przekraczając jej przed skrzyżowaniem!).\n3) SKRĘT W LEWO na drodze JEDNOKIERUNKOWEJ (D-3): zbliżasz się do LEWEJ krawędzi jezdni!',
          'UWAGA NA WYJĄTKI (art. 22 ust. 3): zasady zbliżania do krawędzi nie stosuje się, jeżeli WYMIARY pojazdu uniemożliwiają wykonanie skrętu zgodnie z tymi przepisami (np. ciężarówka z naczepą lub autobus) albo gdy na jezdni wyznaczono pasy ruchu kierunkowe (P-8a/P-8b), np. dwa pasy do skrętu w lewo lub w prawo.',
        ],
        keyRuleHighlightPl:
            'W prawo → do prawej krawędzi. W lewo na dwukierunkowej → do środka (osi) jezdni. W lewo na jednokierunkowej (D-3) → bezwzględnie do LEWEJ krawędzi!',
        relatedSignCodes: <String>['D-3', 'P-8a', 'P-8b', 'C-2'],
        wordTrapWarningPl:
            'Pułapka WORD (bardzo częsty błąd na egzaminie praktycznym!): na egzaminie w mieście instruktor mówi „na najbliższym skrzyżowaniu skręcimy w lewo”. Jeśli jedziesz ulicą ze znakiem D-3 (jednokierunkowa) bez wyznaczonych pasów, a ustawisz się na środku zamiast przy LEWEJ krawędzi — oblewasz zadanie za błędną pozycję do skrętu!',
        legalBasisPl: 'Art. 22 ust. 2 oraz ust. 3 PoRD (2026)',
        mnemonicTipPl:
            '„Znak D-3 (jednokierunkowa) = nikt nie jedzie z przeciwka, więc w lewo przytulasz się do LEWEGO krawężnika!”.',
        practicalExamplePl:
            'Jedziesz jednokierunkową ulicą w centrum miasta i masz skręcić w lewo. Ponieważ nie ma linii dzielących pasy, zjeżdżasz maksymalnie do lewej krawędzi jezdni, włączasz lewy kierunkowskaz i dopiero wjeżdżasz na skrzyżowanie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Skręt w lewo na drodze DWUKIERUNKOWEJ',
            rightLabelPl: 'Zbliżasz się do ŚRODKA (osi) jezdni',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Skręt w lewo na drodze JEDNOKIERUNKOWEJ (D-3)',
            rightLabelPl: 'Zbliżasz się do LEWEJ krawędzi jezdni',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą jednokierunkową (znak D-3) o jezdni bez wyznaczonych pasów ruchu i zamierzasz skręcić w lewo. Do której części jezdni musisz się zbliżyć?',
          optionsPl: <String>[
            'Do lewej krawędzi jezdni',
            'Do środka jezdni',
            'Do prawej krawędzi jezdni, aby mieć większy promień skrętu',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 22 ust. 2 pkt 2 PoRD przed skrętem w lewo na jezdni, na której ruch odbywa się w jednym kierunku, należy zbliżyć się do lewej krawędzi jezdni.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m13_s06',
        titlePl: 'Zawracanie (art. 22 ust. 6 PoRD) — gdzie NIE wolno zawracać?',
        bodyParagraphsPl: <String>[
          'Zawracanie to manewr zmiany kierunku jazdy o 180 stopni. Art. 22 ust. 6 PoRD wymienia listę miejsc, w których zawracanie jest BEZWZGLĘDNIE ZABRONIONE z mocy samej ustawy (nawet jeśli nie stoi tam żaden znak zakazu!):',
          '1) w TUNELU (D-37),\n2) na MOŚCIE,\n3) na WIADUKCIE,\n4) na DRODZE JEDNOKIERUNKOWEJ (D-3),\n5) na AUTOSTRADZIE (D-9) i DRODZE EKSPRESOWEJ (D-7) — poza wyznaczonymi przejazdami dla służb ratowniczych i zarządcy drogi, zwykły kierowca nie ma prawa tam zawracać NIGDY!\n6) w warunkach, w których mogłoby to zagrozić bezpieczeństwu ruchu lub ruch ten utrudnić.',
          'Ponadto zawracać NIE wolno, gdy zabraniają tego znaki lub sygnalizacja: B-23 („zakaz zawracania”), B-21 („zakaz skręcania w lewo” — na najbliższym skrzyżowaniu zabrania także zawracania!), P-4 („linia podwójna ciągła”), C-5 („nakaz jazdy prosto”) oraz sygnalizator kierunkowy S-3 ze strzałką skierowaną wyłącznie w lewo (bez dodatkowej strzałki zawracania w dół)!',
        ],
        keyRuleHighlightPl:
            'Zakaz zawracania z ustawy: TUNEL, MOST, WIADUKT, JEDNOKIERUNKOWA (D-3), AUTOSTRADA i EKSPRESOWA! Zakaz ze znaków: B-23, B-21, P-4, C-5 oraz S-3 w lewo bez strzałki zawracania.',
        relatedSignCodes: <String>['B-23', 'B-21', 'P-4', 'C-5', 'S-3', 'D-3'],
        wordTrapWarningPl:
            'Pułapka WORD nr 1: znak B-21 (zakaz skrętu w lewo) ZABRANIA RÓWNIEŻ zawracania na najbliższym skrzyżowaniu (ale B-23 nie zabrania skrętu w lewo!). Pułapka nr 2: sygnalizator kierunkowy S-3 z samą strzałką w lewo ZABRANIA zawracania!',
        legalBasisPl: 'Art. 22 ust. 6 PoRD oraz § 22, § 86, § 97 Rozp. ZSD (2026)',
        mnemonicTipPl:
            '„B-21 (nie skręcaj w lewo) blokuje też zawracanie. B-23 (nie zawracaj) pozwala skręcić w lewo. S-3 bez strzałki w dół = zakaz zawracania!”.',
        practicalExamplePl:
            'Stoisz na pasie do skrętu w lewo na dużym skrzyżowaniu. Nad pasem świeci się sygnalizator S-3 z zieloną strzałką skierowaną wyłącznie w lewo (brak strzałki w lewo i w dół). W tej sytuacji możesz skręcić w lewo, ale zawrócić Ci NIE wolno!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Znak B-21 (zakaz skrętu w lewo)',
            rightLabelPl: 'Zabrania skrętu w lewo ORAZ zawracania na skrzyżowaniu',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Znak B-23 (zakaz zawracania)',
            rightLabelPl: 'Zabrania tylko zawracania — skręt w lewo jest DOZWOLONY',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który zestaw znaków lub miejsc BEZWZGLĘDNIE zabrania wykonania manewru zawracania?',
          optionsPl: <String>[
            'B-21, sygnalizator S-3 wyłącznie w lewo, droga jednokierunkowa (D-3) oraz wiadukt',
            'B-23, skrzyżowanie równorzędne oraz droga dwukierunkowa w obszarze zabudowanym',
            'Znak B-22 (zakaz skrętu w prawo) oraz linia przerywana P-1',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zarówno B-21, sygnalizator kierunkowy S-3 bez strzałki zawracania, jak i droga jednokierunkowa (D-3) oraz wiadukt (art. 22 ust. 6) bezwzględnie zabraniają zawracania.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m13_s07',
        titlePl: 'Cofanie (art. 23 ust. 1 pkt 3 PoRD) — zasady i bezwzględne zakazy',
        bodyParagraphsPl: <String>[
          'Cofanie to jazda pojazdem do tyłu, podczas której kierujący ma bardzo ograniczoną widoczność i ponosi pełną odpowiedzialność za bezpieczeństwo. Ustawa Prawo o ruchu drogowym w art. 23 ust. 1 pkt 3 wymienia pięć miejsc objętych BEZWZGLĘDNYM zakazem cofania:',
          '1) w TUNELU (D-37),\n2) na MOŚCIE,\n3) na WIADUKCIE,\n4) na AUTOSTRADZIE (D-9),\n5) na DRODZE EKSPRESOWEJ (D-7).',
          'Uwaga na kluczowy szczegół z autostrady i drogi ekspresowej: zakaz cofania obowiązuje tam ZAWSZE — nawet gdybyś o zaledwie 5 metrów minął zjazd, wjazd na MOP lub pas awaryjny! Jeśli miniesz zjazd na autostradzie lub ekspresowej, musisz jechać dalej do kolejnego węzła. Natomiast na drodze JEDNOKIERUNKOWEJ (D-3) cofanie jest DOZWOLONE (np. przy parkowaniu równoległym), pod warunkiem że nie utrudniasz ruchu i zachowujesz szczególną ostrożność.',
        ],
        keyRuleHighlightPl:
            'Bezwzględny zakaz cofania: w TUNELU, na MOŚCIE, na WIADUKCIE, na AUTOSTRADZIE i na DRODZE EKSPRESOWEJ (nawet gdy minąłeś zjazd!). Na jednokierunkowej (D-3) cofać WOLNO.',
        relatedSignCodes: <String>['D-37', 'D-9', 'D-7', 'D-3'],
        wordTrapWarningPl:
            'Pułapka WORD: „Czy na drodze jednokierunkowej wolno cofać?” — TAK! Wiele osób myli zakaz zawracania na jednokierunkowej z zakazem cofania. Na D-3 NIE wolno zawracać, ale WOLNO cofać (np. wjeżdżając tyłem na miejsce parkingowe).',
        legalBasisPl: 'Art. 23 ust. 1 pkt 3 lit. b oraz art. 22 ust. 6 PoRD (2026)',
        mnemonicTipPl:
            '„Jednokierunkowa D-3: Zawrócić NIE wolno, ale Cofnąć (np. do parkowania) WOLNO. Autostrada/Ekspresowa/Tunel/Most/Wiadukt: ani jedno, ani drugie!”.',
        practicalExamplePl:
            'Jadąc drogą ekspresową S7, zagadujesz się i mijasz zjazd na stację paliw o 15 metrów. Zatrzymanie się na pasie awaryjnym i cofanie do zjazdu to skrajne wykroczenie — musisz jechać bezpiecznie do następnego węzła.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Autostrada (D-9), Ekspresowa (D-7), Tunel, Most, Wiadukt',
            rightLabelPl: 'Zakaz COFANIA i zakaz ZAWRACANIA',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Droga jednokierunkowa (D-3)',
            rightLabelPl: 'Zakaz ZAWRACANIA, ale COFANIE jest dozwolone',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Minąłeś zjazd na drodze ekspresowej o około 20 metrów. Czy wolno Ci cofnąć pasem awaryjnym do zjazdu?',
          optionsPl: <String>[
            'Nie, cofanie na drodze ekspresowej jest bezwzględnie zabronione',
            'Tak, pod warunkiem włączenia świateł awaryjnych',
            'Tak, jeśli za Tobą nie jedzie żaden pojazd',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 23 ust. 1 pkt 3 PoRD bezwzględnie zabrania cofania w tunelu, na moście, na wiadukcie, na autostradzie i na drodze ekspresowej.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m13_s08',
        titlePl: 'Szczególna ostrożność przy cofaniu i pomoc innej osoby',
        bodyParagraphsPl: <String>[
          'Kiedy wolno Ci już rozpocząć cofanie (np. na parkingu, osiedlu lub drodze jednokierunkowej), art. 23 ust. 1 pkt 3 PoRD nakłada na Ciebie szereg bezwzględnych obowiązków:',
          '1) USTĄP PIERWSZEŃSTWA: cofając, zawsze ustępujesz pierwszeństwa każdemu innemu pojazdowi oraz uczestnikowi ruchu (pieszym, rowerzystom, dzieciom na hulajnogach).\n2) ZACHOWAJ SZCZEGÓLNĄ OSTROŻNOŚĆ i sprawdź, czy manewr nie spowoduje zagrożenia lub utrudnienia ruchu.\n3) UPEWNIJ SIĘ CO DO PRZESZKODY: musisz osobiście sprawdzić, czy za pojazdem nie znajduje się żadna przeszkoda (niski słupek, dziecko, pieszy).',
          '4) OBOWIĄZKOWA POMOC INNEJ OSOBY: w razie trudności z osobistym upewnieniem się, czy za pojazdem nie ma przeszkody (np. samochód dostawczy bez tylnej szyby, zaparowane szyby, wyjazd tyłem z wąskiej bramy na ruchliwy chodnik), kierujący jest obowiązany ZAPEWNIĆ SOBIE POMOC INNEJ OSOBY! Uwaga: kamera cofania i czujniki parkowania to tylko systemy wspomagające — nie zwalniają Cię z obserwacji przez lusterka/szyby ani z odpowiedzialności.',
        ],
        keyRuleHighlightPl:
            'Podczas cofania ZAWSZE ustępujesz pierwszeństwa innym, zachowujesz szczególną ostrożność, a przy trudnościach z oceną widoczności z tyłu masz obowiązek zapewnić sobie POMOC INNEJ OSOBY.',
        relatedSignCodes: <String>['D-40', 'D-52', 'B-1'],
        wordTrapWarningPl:
            'Pułapka WORD: pytanie „Czy podczas cofania samochodem wyposażonym w kamerę i czujniki parkowania możesz polegać wyłącznie na obrazie z kamery?”. NIE! Kamera ma martwe strefy po bokach i przekłamuje odległość — masz obowiązek obserwować otoczenie w lusterkach i przez szyby.',
        legalBasisPl: 'Art. 23 ust. 1 pkt 3 lit. a–b PoRD (2026)',
        mnemonicTipPl:
            '„Cofasz = jesteś na końcu łańcucha pierwszeństwa. Nie widzisz? Wołasz pomocnika!”.',
        practicalExamplePl:
            'Wyjeżdżasz tyłem autem dostawczym bez tylnej szyby z posesji na chodnik zasłonięty wysokim żywopłotem. Zamiast ryzykować potrącenie pieszego lub rowerzysty, prosisz pasażera o wyjście i pokierowanie manewrem.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Dobra widoczność do tyłu',
            rightLabelPl: 'Obserwacja przez szyby + lusterka + ustąpienie wszystkim uczestnikom',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Trudność z osobistym upewnieniem się (np. furgon, brama)',
            rightLabelPl: 'Ustawowy obowiązek zapewnienia sobie POMOCY INNEJ OSOBY',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co musisz zrobić przed cofaniem, jeśli z powodu konstrukcji pojazdu lub warunków masz trudności z osobistym upewnieniem się, czy za autem nie ma przeszkody?',
          optionsPl: <String>[
            'Zapewnić sobie pomoc innej osoby',
            'Włączyć światła awaryjne i bardzo wolno ruszyć',
            'Użyć dwukrotnie sygnału dźwiękowego przed ruszeniem',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 23 ust. 1 pkt 3 lit. b PoRD zobowiązuje kierującego do zapewnienia sobie pomocy innej osoby w razie trudności z osobistym upewnieniem się co do braku przeszkody za pojazdem.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m13_s09',
        titlePl: 'Kiedy włączamy kierunkowskaz, a kiedy NIE wolno wprowadzać w błąd?',
        bodyParagraphsPl: <String>[
          'Art. 22 ust. 5 PoRD nakazuje zawczasu i wyraźnie sygnalizować kierunkowskazem zamiar zmiany kierunku jazdy lub pasa ruchu oraz zaprzestać sygnalizowania niezwłocznie po wykonaniu manewru. Błędne użycie kierunkowskazu wprowadza innych w błąd i jest częstym powodem oblania egzaminu praktycznego WORD!',
          'KIEDY WŁĄCZAMY KIERUNKOWSKAZ:\n• Zmiana pasa ruchu (w tym przy jeździe na suwak i powrocie po wyprzedzaniu),\n• Skręt w prawo/lewo na skrzyżowaniu oraz zawracanie,\n• OMIJANIE przeszkody lub zaparkowanego auta, jeżeli wymaga to zmiany pasa ruchu lub wyraźnego przekroczenia osi jezdni (a następnie prawy kierunkowskaz przy powrocie na swój pas!),\n• Zjazd ze skrzyżowania o ruchu okrężnym (rondo C-12) — ZAWSZE prawy kierunkowskaz przy zjeździe!\n• Zjazd z drogi z pierwszeństwem łamanym (T-6a) lub skręt na takim skrzyżowaniu.',
          'KIEDY NIE WŁĄCZAMY KIERUNKOWSKAZU:\n• Wjazd na ŁUK DROGI / zakręt (A-1, A-2), który NIE jest skrzyżowaniem (nie zmieniasz kierunku jazdy na skrzyżowaniu ani pasa ruchu — jedziesz dalej swoją drogą!),\n• Wjazd na rondo (C-12) przy jeździe prosto lub w prawo — w Polsce wjazd na rondo to nie skręt w lewo; włączanie lewego kierunkowskazu przed rondem bywa mylące,\n• Jazda prosto przez skrzyżowanie z pierwszeństwem łamanym (nawet jeśli droga z pierwszeństwem skręca, a Ty jedziesz na wprost!).',
        ],
        keyRuleHighlightPl:
            'Wjazd na łuk drogi (bez skrzyżowania) = BEZ kierunkowskazu! Omijanie z przekroczeniem osi lub zmianą pasa = Z kierunkowskazem! Zjazd z ronda = ZAWSZE prawy kierunkowskaz!',
        relatedSignCodes: <String>['A-1', 'A-2', 'C-12', 'T-6a'],
        wordTrapWarningPl:
            'Pułapka WORD: jedziesz drogą, która ostro skręca w lewo (znak A-2), a w prawo odchodzi droga podporządkowana lub gruntowa — albo w ogóle nie ma skrzyżowania. Jeśli jedziesz głównym łukiem drogi, NIE włączaj kierunkowskazu!',
        legalBasisPl: 'Art. 22 ust. 5 PoRD (2026)',
        mnemonicTipPl:
            '„Kierunkowskaz służy do zmiany PASA lub KIERUNKU na skrzyżowaniu — nigdy nie sygnalizuj zwykłego zakrętu drogi!”.',
        practicalExamplePl:
            'Na ulicy w mieście omijasz samochód kurierski stojący przy prawym krawężniku i musisz przekroczyć przerywaną oś jezdni. Włączasz lewy kierunkowskaz przed ominięciem, a wracając na swój pas — prawy kierunkowskaz.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Omijanie z przekroczeniem osi jezdni lub zmianą pasa',
            rightLabelPl: 'Włączasz kierunkowskaz (lewy przed, prawy po ominięciu)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zwykły łuk drogi (A-1 / A-2) bez zmiany pasa',
            rightLabelPl: 'BEZ kierunkowskazu (nie wprowadzasz innych w błąd!)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się do ostrego zakrętu drogi w prawo oznaczonego znakiem ostrzegawczym A-1 (brak skrzyżowania i zmiany pasa). Czy masz obowiązek włączyć prawy kierunkowskaz?',
          optionsPl: <String>[
            'Nie, na łuku drogi nie zmienia się kierunku jazdy ani pasa ruchu',
            'Tak, przed każdym ostrym zakrętem należy użyć kierunkowskazu',
            'Tak, ale wyłącznie poza obszarem zabudowanym',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 22 ust. 5 PoRD nakazuje sygnalizować wyłącznie zamiar zmiany kierunku jazdy lub pasa ruchu — pokonywanie łuku drogi nie wymaga włączania kierunkowskazu.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m13_s10',
        titlePl: 'Podsumowanie zakazów manewrów: Tunel, Most, Wiadukt, A/S, D-3',
        bodyParagraphsPl: <String>[
          'Na koniec Modułu 13 zbierzmy w jedną tabelę egzaminacyjną wszystkie najtrudniejsze pytania o zakazy manewrów w miejscach szczególnych. Tę matrycę musisz znać na pamięć przed egzaminem teoretycznym w WORD:',
          '1) TUNEL (D-37), MOST, WIADUKT: obowiązuje bezwzględny zakaz ZAWRACANIA (art. 22 ust. 6), zakaz COFANIA (art. 23 ust. 1 pkt 3) oraz zakaz ZATRZYMANIA I POSTOJU (art. 49 ust. 1 pkt 3).\n2) Uwaga na WYPRZEDZANIE w tunelu i na moście: ustawa NIE zawiera generalnego zakazu wyprzedzania w tunelu ani na moście, jeśli w danym kierunku są co najmniej 2 pasy ruchu lub nie ma znaku B-25 / linii P-4! (Oczywiście na moście o 1 pasie w każdym kierunku widoczność lub znaki zwykle to uniemożliwiają, ale sam fakt bycia w tunelu przy 2 pasach w jednym kierunku nie zakazuje wyprzedzania!).',
          '3) AUTOSTRADA (D-9) i DROGA EKSPRESOWA (D-7): bezwzględny zakaz ZAWRACANIA, zakaz COFANIA, zakaz ZATRZYMANIA i POSTOJU poza wyznaczonymi miejscami (MOP) oraz zakaz holowania na autostradzie przez zwykły pojazd.\n4) DROGA JEDNOKIERUNKOWA (D-3): zakaz ZAWRACANIA, ale DOZWOLONE COFANIE (z zachowaniem szczególnej ostrożności i bez utrudniania ruchu).',
        ],
        keyRuleHighlightPl:
            'Tunel / Most / Wiadukt / A / S = ZERO zawracania, ZERO cofania, ZERO zatrzymania! Droga jednokierunkowa (D-3) = ZERO zawracania, ale COFAĆ WOLNO!',
        relatedSignCodes: <String>['D-37', 'D-9', 'D-7', 'D-3', 'B-23'],
        wordTrapWarningPl:
            'Pułapka WORD: „Czy w tunelu o dwóch pasach ruchu w tym samym kierunku wolno wyprzedzać, jeśli nie ma znaku B-25 ani linii ciągłej P-4?”. TAK! W tunelu nie wolno zawracać, cofać ani się zatrzymywać — ale wyprzedzanie w tunelu dwupasmowym w jednym kierunku nie jest zakazane przez art. 24 PoRD.',
        legalBasisPl: 'Art. 22 ust. 6, art. 23 ust. 1 pkt 3, art. 24, art. 45 ust. 2 oraz art. 49 ust. 1 pkt 3 PoRD (2026)',
        mnemonicTipPl:
            '„Trzy Z w tunelu, na moście, A i S: Zakaz Zawracania, Zakaz Zatrzymania i... Cofania!”.',
        practicalExamplePl:
            'Przejeżdżasz przez nowoczesny dwupasmowy tunel miejski (D-37) z linią przerywaną między pasami i brakiem znaku B-25. Wolno Ci wyprzedzić wolniejszą ciężarówkę sąsiednim pasem, ale pod żadnym pozorem nie wolno Ci w tunelu cofnąć, zawrócić ani zatrzymać się na postój.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Tunel (D-37), Most, Wiadukt, Autostrada (D-9), Ekspresowa (D-7)',
            rightLabelPl: 'ZAKAZ zawracania + ZAKAZ cofania + ZAKAZ zatrzymania',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Droga jednokierunkowa (D-3)',
            rightLabelPl: 'ZAKAZ zawracania, ale DOZWOLONE cofanie',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Wyprzedzanie w tunelu o 2 pasach w jednym kierunku (brak B-25/P-4)',
            rightLabelPl: 'DOZWOLONE (art. 24 nie zakazuje wyprzedzania w takim tunelu)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który z wymienionych manewrów jest DOZWOLONY na drodze jednokierunkowej (znak D-3), przy zachowaniu szczególnej ostrożności i nieutrudnianiu ruchu?',
          optionsPl: <String>[
            'Cofanie (np. podczas parkowania)',
            'Zawracanie na środku jezdni',
            'Jazda pod prąd na dystansie do 50 metrów',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Na drodze jednokierunkowej (D-3) art. 22 ust. 6 zabrania zawracania, natomiast art. 23 ust. 1 pkt 3 nie zabrania cofania (o ile nie powoduje ono zagrożenia ani utrudnienia ruchu).',
        ),
        minimumReadSeconds: 40,
      ),
    ],
  );

  static const OskModule _module14 = OskModule(
    moduleNumber: 14,
    id: 'osk_module_14',
    titlePl: 'Zatrzymanie i postój (art. 46–50 PoRD)',
    subtitlePl:
        'Ustawowe zakazy z metrami (10 m / 15 m / 1,5 m), parkowanie na chodniku (T-30), lewa krawędź jezdni i odholowanie pojazdu',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[11],
    topicKeywordsPl: <String>[
      'zatrzymanie',
      'postój',
      'parkowanie',
      '10 m',
      '15 m',
      '1,5 m',
      'chodnik',
      'T-30',
      'T-24',
      'B-35',
      'B-36',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m14_s01',
        titlePl: 'Zatrzymanie (<= 1 min) vs Postój (> 1 min) oraz B-35 vs B-36',
        bodyParagraphsPl: <String>[
          'ZATRZYMANIE pojazdu to unieruchomienie pojazdu niewynikające z warunków lub przepisów ruchu drogowego, trwające nie dłużej niż 1 minutę, oraz każde unieruchomienie pojazdu wynikające z tych warunków lub przepisów (art. 2 pkt 29 PoRD).',
          'POSTÓJ pojazdu to unieruchomienie pojazdu niewynikające z warunków lub przepisów ruchu drogowego, trwające dłużej niż 1 minutę (art. 2 pkt 30 PoRD).',
          'Praktyczna różnica na znakach: znak B-35 („Zakaz postoju”) pozwala na zatrzymanie trwające do 1 minuty (np. wysadzenie pasażera). Znak B-36 („Zakaz zatrzymywania się”) zabrania nawet 1-sekundowego zatrzymania z własnej woli — wolno stanąć wyłącznie z powodu warunków lub przepisów ruchu (np. korek, czerwone światło).',
        ],
        keyRuleHighlightPl:
            'B-35 = zakaz postoju (> 1 min), więc do 1 minuty wolno stanąć; B-36 = całkowity zakaz zatrzymywania się (nawet na 1 sekundę z własnej woli).',
        relatedSignCodes: <String>['B-35', 'B-36', 'B-37', 'B-38'],
        wordTrapWarningPl:
            'Unieruchomienie auta w korku lub przed czerwonym światłem pod znakiem B-36 NIE jest wykroczeniem — to zatrzymanie wynikające z warunków lub przepisów ruchu drogowego.',
        legalBasisPl:
            'Art. 2 pkt 29–30 Ustawy Prawo o ruchu drogowym; § 28 Rozporządzenia ZSD',
        mnemonicTipPl:
            'B-35 ma JEDNĄ kreskę = zakaz długiego postoju (> 1 min). B-36 ma DWIE kreski (krzyżyk X) = zakaz WSZYSTKIEGO (zero zatrzymania!).',
        practicalExamplePl:
            'Na egzaminie WORD egzaminator prosi o zatrzymanie za skrzyżowaniem, gdzie stoi B-35: możesz stanąć na 20 sekund, ale przy B-36 musisz odmówić i szukać miejsca za strefą zakazu.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'B-35: zatrzymanie <= 1 min',
            rightLabelPl: 'B-36: zatrzymanie <= 1 min',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Stanie w korku pod B-36',
            rightLabelPl: 'Wysadzenie pasażera pod B-36',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kierowca zatrzymał się pod znakiem B-35 na 45 sekund, aby pasażer wysiadł z bagażem. Czy naruszył przepisy?',
          optionsPl: <String>[
            'Nie — znak B-35 zabrania postoju (> 1 min), a zatrzymanie do 1 minuty jest dozwolone',
            'Tak — każdy postój i zatrzymanie pod B-35 są zabronione',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Znak B-35 oznacza zakaz postoju (unieruchomienia > 1 min). Zatrzymanie do 1 minuty (art. 2 pkt 29 PoRD) nie jest objęte tym zakazem, o ile nie zachodzą inne zakazy z art. 49.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m14_s02',
        titlePl: 'Zatrzymanie na jezdni, poboczu oraz lewa krawędź jezdni (art. 46)',
        bodyParagraphsPl: <String>[
          'Zatrzymanie i postój pojazdu są dozwolone tylko w miejscu i w warunkach, w których jest on z dostatecznej odległości widoczny dla innych kierujących i nie powoduje zagrożenia bezpieczeństwa ruchu lub jego utrudnienia (art. 46 ust. 1 PoRD).',
          'Kierujący pojazdem, zatrzymując pojazd na jezdni, jest obowiązany ustawić go jak najbliżej jej krawędzi oraz równolegle do niej. W czasie postoju na drodze poza obszarem zabudowanym pojazd powinien znajdować się, jeżeli to tylko możliwe, poza jezdnią (na poboczu).',
          'Wyjątki lewej krawędzi jezdni (art. 46 ust. 3 i art. 49 ust. 1 pkt 7): zatrzymanie i postój przy lewej krawędzi są dozwolone wyłącznie na obszarze zabudowanym na drodze jednokierunkowej (D-3) oraz na jezdni dwukierunkowej o małym ruchu.',
        ],
        keyRuleHighlightPl:
            'Poza obszarem zabudowanym w czasie postoju auto powinno stać na poboczu (poza jezdnią), jeśli jest dostępne. Przy lewej krawędzi wolno parkować tylko w obszarze zabudowanym na drodze jednokierunkowej (D-3) lub dwukierunkowej o małym ruchu.',
        relatedSignCodes: <String>['D-3', 'D-42', 'D-43'],
        wordTrapWarningPl:
            'Na drodze dwukierunkowej poza obszarem zabudowanym NIE wolno parkować przy lewej krawędzi jezdni ani na lewym poboczu — jest to dozwolone tylko w obszarze zabudowanym!',
        legalBasisPl:
            'Art. 46 ust. 1–3 oraz art. 49 ust. 1 pkt 7 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'LEWA krawędź = TYLKO w mieście (D-42): jednokierunkowa (D-3) LUB dwukierunkowa o małym ruchu.',
        practicalExamplePl:
            'Na osiedlowej ulicy dwukierunkowej o małym ruchu w obszarze zabudowanym wolne miejsce jest po lewej stronie — możesz tam zaparkować równolegle do lewej krawędzi.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Lewa krawędź na D-3 w mieście',
            rightLabelPl: 'Lewa krawędź poza miastem',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Postój na poboczu poza miastem',
            rightLabelPl: 'Postój na jezdni mimo wolnego pobocza',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy dopuszczalny jest postój pojazdu przy lewej krawędzi jezdni drogi dwukierunkowej?',
          optionsPl: <String>[
            'W obszarze zabudowanym na drodze o małym ruchu',
            'Na każdej drodze, również poza obszarem zabudowanym',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 49 ust. 1 pkt 7 w zw. z art. 46 PoRD postój przy lewej krawędzi jezdni jest dopuszczalny wyłącznie w obszarze zabudowanym na drodze jednokierunkowej lub na jezdni dwukierunkowej o małym ruchu.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m14_s03',
        titlePl: 'Parkowanie na chodniku (art. 47 PoRD i tabliczki T-30)',
        bodyParagraphsPl: <String>[
          'Dopuszcza się zatrzymanie lub postój na drodze dla pieszych (chodniku) kołami jednego boku lub przedniej osi pojazdu samochodowego o dopuszczalnej masie całkowitej (DMC) nieprzekraczającej 2,5 t, pod warunkiem spełnienia 3 zasad łącznie:',
          '1) Na danym odcinku jezdni nie obowiązuje zakaz zatrzymywania się lub postoju (np. B-35, B-36); 2) Szerokość chodnika pozostawionego dla pieszych jest taka, że nie utrudni im ruchu i jest nie mniejsza niż 1,5 m; 3) Pojazd umieszczony przednią osią na chodniku nie tamuje ruchu pojazdów na jezdni.',
          'Z zastrzeżeniem warunku braku utrudniania ruchu pieszych oraz pozostawienia co najmniej 1,5 m, na chodniku oznaczonym znakiem D-18 z tabliczką T-30 (np. T-30a–T-30i) dopuszcza się postój sposobem wskazanym na tabliczce (w tym całym pojazdem o DMC <= 2,5 t).',
        ],
        keyRuleHighlightPl:
            'Parkowanie na chodniku (kołami jednego boku lub przedniej osi): brak zakazu B-35/B-36, DMC pojazdu <= 2,5 t oraz minimum 1,5 m wolnego przejścia dla pieszych!',
        relatedSignCodes: <String>['D-18', 'T-30', 'B-35', 'B-36'],
        wordTrapWarningPl:
            'Uwaga na pułapkę z DMC: limit dla chodnika to 2,5 t (a NIE 3,5 t!). Ciężki SUV lub bus o DMC 3,5 t nie może wjeżdżać kołami na chodnik w trybie art. 47.',
        legalBasisPl: 'Art. 47 ust. 1–2 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Chodnikowy duet: 2,5 t (waga auta) + 1,5 m (miejsce dla pieszego) + 0 zakazów na jezdni.',
        practicalExamplePl:
            'Wąski chodnik ma 2,2 m szerokości — jeśli wjedziesz kołami prawego boku na 0,9 m, pieszym zostanie tylko 1,3 m (< 1,5 m), więc parkowanie na chodniku jest zabronione.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'DMC <= 2,5 t i >= 1,5 m chodnika',
            rightLabelPl: 'DMC 3,5 t na chodniku (art. 47)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Brak B-35/B-36 + przednia oś',
            rightLabelPl: 'Zostawienie 1,2 m dla pieszych',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaką minimalną szerokość chodnika należy pozostawić pieszym, parkując kołami jednego boku pojazdem o DMC do 2,5 t?',
          optionsPl: <String>['1,0 m', '1,5 m', '2,0 m'],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 47 ust. 1 pkt 2 PoRD wymaga, aby szerokość chodnika pozostawionego dla pieszych nie utrudniała im ruchu i wynosiła co najmniej 1,5 m.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m14_s04',
        titlePl: 'Zakazy ZATRZYMANIA z metrami: 10 m i 15 m (art. 49 ust. 1)',
        bodyParagraphsPl: <String>[
          'Zabrania się zatrzymania pojazdu na przejeździe kolejowym, na przejeździe tramwajowym, na skrzyżowaniu oraz w odległości mniejszej niż 10 m od przejazdu lub skrzyżowania (przed i za nimi!).',
          'Zabrania się zatrzymania na przejściu dla pieszych, na przejeździe dla rowerów oraz w odległości mniejszej niż 10 m przed tym przejściem lub przejazdem; na drodze dwukierunkowej o dwóch pasach ruchu zakaz ten obowiązuje także w odległości 10 m ZA tym przejściem lub przejazdem!',
          'Zabrania się zatrzymania w odległości mniejszej niż 15 m od słupka lub tablicy oznaczającej przystanek (a na przystanku z zatoką — na całej długości zatoki!) oraz w odległości mniejszej niż 15 m od punktów krańcowych wysepki, jeżeli jezdnia z prawej jej strony ma tylko jeden pas ruchu.',
        ],
        keyRuleHighlightPl:
            '10 m: przejazd kolejowy/tramwajowy, skrzyżowanie oraz przed przejściem/przejazdem (a na dwukierunkowej o 2 pasach także za nim). 15 m: od słupka/tablicy przystanku (lub cała zatoka) oraz od końców wysepki (gdy 1 pas z prawej).',
        relatedSignCodes: <String>['D-6', 'D-6a', 'D-15', 'B-36'],
        wordTrapWarningPl:
            'Pułapka WORD o przejście dla pieszych: na drodze jednokierunkowej wolno stanąć tuż ZA przejściem (zakaz dotyczy 10 m przed), ale na drodze dwukierunkowej o 2 pasach ruchu zakaz 10 m obowiązuje przed I za przejściem!',
        legalBasisPl:
            'Art. 49 ust. 1 pkt 1, 2, 9, 10 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '10 m = krzyżówki, przejazdy i zebry. 15 m = przystanki i wysepki (więcej miejsca dla autobusu!).',
        practicalExamplePl:
            'Na egzaminie parkujesz wzdłuż chodnika za skrzyżowaniem: upewnij się, że tył samochodu znajduje się co najmniej 10 m za linią skrzyżowania (ok. 2–2,5 długości auta).',
        visualDiagramId: 'parking_distances_49',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: '10 m przed i za skrzyżowaniem',
            rightLabelPl: '5 m przed skrzyżowaniem',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: '15 m od słupka przystanku / cała zatoka',
            rightLabelPl: '10 m od słupka przystanku',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakiej minimalnej odległości od słupka oznaczającego przystanek autobusowy bez zatoki wolno zatrzymać samochód?',
          optionsPl: <String>['10 m', '15 m', '20 m'],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 49 ust. 1 pkt 9 PoRD zabrania zatrzymania pojazdu w odległości mniejszej niż 15 m od słupka lub tablicy oznaczającej przystanek, a na przystanku z zatoką — na całej jej długości.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m14_s05',
        titlePl: 'Pozostałe ustawowe zakazy ZATRZYMANIA (art. 49 ust. 1 i 3)',
        bodyParagraphsPl: <String>[
          'Zabrania się zatrzymania pojazdu w tunelu (D-37), na moście lub na wiadukcie, na pasie między jezdniami, a także na autostradzie (D-9) i drodze ekspresowej (D-7) w innym miejscu niż wyznaczone w tym celu.',
          'Zabrania się zatrzymania na drodze dla rowerów, pasie ruchu dla rowerów oraz w śluzie dla rowerów (z wyjątkiem roweru), a także na powierzchni wyłączonej z ruchu (znak poziomy P-21).',
          'Zabrania się również zatrzymania: wzdłuż linii ciągłej i przy jej końcach (jeśli zmuszałoby to pojazdy wielośladowe do najeżdżania na linię), obok linii ciągłej krawędziowej (na jezdni i poboczu) oraz bliżej niż 10 m od przedniej strony znaku lub sygnału drogowego, jeśli zostałyby zasłonięte.',
        ],
        keyRuleHighlightPl:
            'Zero zatrzymania: w tunelu, na moście, na wiadukcie, na pasie między jezdniami, na drodze/pasie dla rowerów, na P-21 oraz na autostradzie i ekspresowej poza wyznaczonymi miejscami.',
        relatedSignCodes: <String>['P-21', 'D-37', 'D-9', 'D-7', 'C-13'],
        wordTrapWarningPl:
            'Kierowcy często zatrzymują się „tylko na chwilę” na pasie rowerowym lub na wyłączonym polu P-21 przed skrętem. To wykroczenie z art. 49 ust. 1 i natychmiastowy błąd na egzaminie.',
        legalBasisPl:
            'Art. 49 ust. 1 pkt 3–8, 11 oraz ust. 3 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Obiekty inżynieryjne (tunel, most, wiadukt), rowerówki i P-21 — tu koło nigdy nie staje z własnej woli.',
        practicalExamplePl:
            'Na jezdni z wymalowaną powierzchnią wyłączoną P-21 przed wysepką nie wolno ani po niej przejeżdżać, ani tym bardziej się na niej zatrzymywać.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zatrzymanie na MOP przy D-9',
            rightLabelPl: 'Zatrzymanie na pasie awaryjnym D-9 (bez awarii)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zatrzymanie > 10 m przed znakiem',
            rightLabelPl: 'Zatrzymanie na drodze dla rowerów / P-21',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy kierujący samochodem osobowym może zatrzymać się na pasie ruchu dla rowerów na 30 sekund, aby wysadzić pasażera?',
          optionsPl: <String>[
            'Tak, jeżeli nie nadjeżdża żaden rowerzysta',
            'Nie — art. 49 ust. 1 pkt 11 zabrania zatrzymania na pasie ruchu dla rowerów',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 49 ust. 1 pkt 11 PoRD wprowadza bezwzględny zakaz zatrzymania na drodze dla rowerów, pasie ruchu dla rowerów oraz w śluzie dla rowerów (niezależnie od czasu postoju).',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m14_s06',
        titlePl: 'Ustawowe zakazy POSTOJU (art. 49 ust. 2 i art. 50a PoRD)',
        bodyParagraphsPl: <String>[
          'Art. 49 ust. 2 PoRD zabrania POSTOJU (> 1 min): w miejscu utrudniającym wjazd lub wyjazd (w szczególności do i z bramy, garażu, parkingu lub wnęki postojowej), w miejscu utrudniającym dostęp do innego prawidłowo zaparkowanego pojazdu lub jego wyjazd, a także przed urządzeniem podziemnym (np. hydrantem przeciwpożarowym).',
          'Zabrania się postoju przed i za przejazdem kolejowym (po obu stronach drogi) na odcinku od przejazdu do słupka wskaźnikowego z jedną kreską (G-1c), a w strefie zamieszkania (D-40) — w każdym innym miejscu niż wyznaczone w tym celu.',
          'W obszarze zabudowanym zabrania się postoju pojazdu lub zespołu pojazdów o DMC > 16 t lub długości > 12 m poza wyznaczonymi parkingami. Ponadto pojazd pozostawiony bez tablic rejestracyjnych lub którego stan wskazuje na to, że nie jest używany (wrak / długotrwały porzucony postój > 24h w warunkach naruszenia), może zostać usunięty z drogi przez straż gminną lub Policję (art. 50a PoRD).',
        ],
        keyRuleHighlightPl:
            'W zakazie postoju (art. 49 ust. 2) wolno zatrzymać się do 1 minuty (o ile nie ma zakazu zatrzymania), ale NIE wolno parkować przy bramie/garażu, przy hydrancie, w strefie zamieszkania (D-40) poza miejscami wyznaczonymi ani przed/za przejazdem do G-1c.',
        relatedSignCodes: <String>['D-40', 'G-1c', 'B-35'],
        wordTrapWarningPl:
            'W strefie zamieszkania (D-40) nawet jeśli ulica jest szeroka i pusta, postój poza wyznaczonymi miejscami (malowane linie lub znak D-18) jest zawsze zabroniony!',
        legalBasisPl:
            'Art. 49 ust. 2 oraz art. 50a Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Brama, garaż, hydrant, D-40 poza liniami, słupek G-1c przy torach = zakaz POSTOJU (> 1 min).',
        practicalExamplePl:
            'W strefie zamieszkania możesz podjechać pod klatkę na 40 sekund, aby wysadzić osobę starszą (zatrzymanie <= 1 min), ale pozostawienie auta na 5 minut poza wyznaczonym miejscem to wykroczenie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zatrzymanie <= 1 min przed bramą (bez utrudnienia)',
            rightLabelPl: 'Postój > 1 min przed bramą / garażem / hydrantem',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Postój w D-40 na wyznaczonym miejscu',
            rightLabelPl: 'Postój w D-40 przy krawężniku poza miejscem',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Gdzie w strefie zamieszkania (znak D-40) wolno pozostawić samochód na postój dłuższy niż 1 minutę?',
          optionsPl: <String>[
            'Wszędzie przy prawej krawędzi, jeżeli zostawi się 3 m przejazdu',
            'Wyłącznie w miejscach wyznaczonych w tym celu',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 49 ust. 2 pkt 4 PoRD jednoznacznie zabrania postoju w strefie zamieszkania w innym miejscu niż wyznaczone w tym celu.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m14_s07',
        titlePl: 'Zatrzymanie w niedostatecznej widoczności i światła postojowe (art. 52)',
        bodyParagraphsPl: <String>[
          'Podczas zatrzymania lub postoju w warunkach niedostatecznej widoczności (od zmierzchu do świtu, we mgle, ulewie, śnieżycy), w miejscu niewystarczająco oświetlonym i niewyznaczonym do postoju, pojazd znajdujący się na jezdni musi mieć włączone światła pozycyjne przednie i tylne lub światła postojowe (art. 52 ust. 1 PoRD).',
          'W pojeździe niezłączonym z przyczepą oraz w zespole pojazdów o długości nieprzekraczającej 6 m i szerokości nieprzekraczającej 2 m mogą być włączone światła postojowe jedynie od strony środka jezdni (oszczędność akumulatora na obszarze zabudowanym).',
          'Jeżeli zatrzymanie poza obszarem zabudowanym w miejscu zabronionym wynika z uszkodzenia lub wypadku (art. 50 ust. 2 PoRD), kierujący jest obowiązany włączyć światła awaryjne (a gdy ich nie ma — światła pozycyjne) oraz ustawić ostrzegawczy trójkąt odblaskowy.',
        ],
        keyRuleHighlightPl:
            'Auto stojące na nieoświetlonej jezdni po zmroku musi mieć włączone światła pozycyjne lub postojowe (od strony środka jezdni w mieście dla auta <= 6 m × 2 m).',
        relatedSignCodes: <String>['D-42', 'D-43'],
        wordTrapWarningPl:
            'Światła do jazdy dziennej (DRL) świecą tylko z przodu — nie wolno używać ich do oświetlania pojazdu na postoju po zmroku!',
        legalBasisPl:
            'Art. 52 ust. 1–3 oraz art. 50 ust. 2 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Ciemna jezdnia na postoju = Pozycyjne lub Postojowe (nigdy same dzienne DRL!).',
        practicalExamplePl:
            'W niektórych autach (np. grupy VW/Skoda) po wyłączeniu zapłonu i przełączeniu dźwigni kierunkowskazu w lewo włącza się lewe światło postojowe od strony osi jezdni.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Światła pozycyjne/postojowe na ciemnej jezdni',
            rightLabelPl: 'Brak świateł na nieoświetlonej jezdni poza parkingiem',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Światła wyłączone na oświetlonym parkingu',
            rightLabelPl: 'Same światła dzienne (DRL) po zmroku na jezdni',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy samochód osobowy stojący w nocy na nieoświetlonej jezdni poza obszarem zabudowanym (poza parkingiem) musi mieć włączone światła?',
          optionsPl: <String>[
            'Tak — co najmniej światła pozycyjne przednie i tylne (lub awaryjne w razie awarii)',
            'Nie, jeśli stoi przy samej prawej krawędzi jezdni',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Art. 52 ust. 1 PoRD wymaga włączenia świateł pozycyjnych (lub postojowych w warunkach art. 52 ust. 2) podczas zatrzymania lub postoju na jezdni w warunkach niedostatecznej widoczności.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m14_s08',
        titlePl: 'Bezpieczne otwieranie drzwi: „Holenderski chwyt” (art. 45)',
        bodyParagraphsPl: <String>[
          'Art. 45 ust. 1 pkt 3 PoRD zabrania otwierania drzwi pojazdu, pozostawiania otwartych drzwi lub wysiadania bez upewnienia się, że nie spowoduje to zagrożenia bezpieczeństwa ruchu lub jego utrudnienia.',
          'Najbezpieczniejszą techniką rekomendowaną na kursach i egzaminach WORD jest tzw. „Holenderski chwyt” (ang. Dutch Reach): kierowca otwiera lewe drzwi PRAWĄ ręką (a pasażer po prawej stronie — lewą ręką).',
          'Sięgnięcie ręką dalszą od klamki wymusza naturalny skręt barków i głowy, dzięki czemu odruchowo patrzysz najpierw w lusterko boczne, a następnie przez lewe ramię w tzw. martwe pole — w porę zauważysz nadjeżdżającego rowerzystę, hulajnogę elektryczną lub inny pojazd!',
        ],
        keyRuleHighlightPl:
            'Otwieraj drzwi kierowcy PRAWĄ ręką („Holenderski chwyt”): obrót tułowia zmusza do spojrzenia w lusterko i za ramię na nadjeżdżającego rowerzystę!',
        relatedSignCodes: <String>['C-13', 'D-6a'],
        wordTrapWarningPl:
            'Otwarcie drzwi wprost pod koła rowerzysty lub jadącego auta (tzw. dooring) to pełna wina osoby otwierającej drzwi (art. 45 ust. 1 pkt 3 PoRD) i przerwanie egzaminu WORD.',
        legalBasisPl: 'Art. 45 ust. 1 pkt 3 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Lewe drzwi = PRAWA ręka! Ten prosty odruch ratuje rowerzystów i punkty na egzaminie.',
        practicalExamplePl:
            'Na końcu egzaminu praktycznego wracasz na plac lub zatrzymujesz się przy krawężniku: przed otwarciem drzwi zaciągnij hamulec postojowy, sięgnij prawą ręką do klamki i spójrz za ramię.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Otwarcie drzwi prawą ręką + spojrzenie za ramię',
            rightLabelPl: 'Szybkie otwarcie drzwi lewą ręką bez patrzenia',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Dlaczego instruktorzy uczą otwierania drzwi kierowcy prawą ręką („Holenderski chwyt”)?',
          optionsPl: <String>[
            'Wymusza to obrót tułowia i spojrzenie za ramię w martwe pole na nadjeżdżającego rowerzystę',
            'Chroni zamek drzwi przed zamarznięciem zimą',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Sięgnięcie prawą ręką do lewej klamki powoduje automatyczny obrót ciała, ułatwiając obserwację lusterka i martwego pola zgodnie z art. 45 ust. 1 pkt 3 PoRD.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m14_s09',
        titlePl: 'Odholowanie pojazdu na koszt właściciela (art. 130a + T-24 + P-20)',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 130a ust. 1 PoRD pojazd jest usuwany z drogi na koszt właściciela przez Policję lub straż gminną (miejską) m.in. w razie: 1) pozostawienia pojazdu w miejscu, gdzie jest to zabronione i utrudnia ruch lub zagraża bezpieczeństwu; 2) przekroczenia dopuszczalnych wymiarów, masy lub nacisku osi.',
          'Obligatoryjne odholowanie następuje także w razie pozostawienia pojazdu bez wymaganej karty parkingowej w miejscu przeznaczonym dla pojazdu osoby niepełnosprawnej — tzw. koperta P-20 ze znakiem D-18a i tabliczką T-29!',
          'Dodatkowo pojazd zostanie odholowany z każdego miejsca objętego znakiem zakazu (B-35 lub B-36) z tabliczką T-24 („Tabliczka wskazująca, że zaparkowany pojazd zostanie usunięty na koszt właściciela”) — nawet jeśli w danej chwili nie blokuje ruchu.',
        ],
        keyRuleHighlightPl:
            'Odholowanie na koszt właściciela (art. 130a): zakaz + utrudnienie/zagrożenie ruchu, brak karty parkingowej na kopercie P-20 z T-29 lub postój pod znakiem z tabliczką T-24!',
        relatedSignCodes: <String>['T-24', 'D-18a', 'T-29', 'P-20', 'B-36'],
        wordTrapWarningPl:
            'Tabliczka T-24 pod B-35 lub B-36 oznacza automatyczne odholowanie na koszt właściciela — nie wystarczy już sam mandat!',
        legalBasisPl:
            'Art. 130a ust. 1 Ustawy Prawo o ruchu drogowym; § 28 i § 52 Rozporządzenia ZSD',
        mnemonicTipPl:
            'T-24 (ikona lawety) = jedziesz na parking strzeżony. T-29 + P-20 = koperta tylko z ważną kartą parkingową.',
        practicalExamplePl:
            'Zaparkowanie na miejscu dla osób z niepełnosprawnością (D-18a + T-29 + P-20) bez karty parkingowej wyłożonej za przednią szybą kończy się wysokim mandatem, punktami karnymi i lawetą z art. 130a.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Koperta P-20 + T-29 z ważną kartą za szybą',
            rightLabelPl: 'Koperta P-20 + T-29 bez karty parkingowej',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Postój poza strefą B-36 + T-24',
            rightLabelPl: 'Postój pod B-36 + T-24 („na minutkę”)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co oznacza tabliczka T-24 umieszczona pod znakiem zakazu zatrzymywania się lub postoju?',
          optionsPl: <String>[
            'Zakaz obowiązuje wyłącznie przez 24 godziny w tygodniu',
            'Zaparkowany pojazd zostanie usunięty z drogi na koszt właściciela',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Tabliczka T-24 informuje, że w razie naruszenia zakazu pojazd zostanie usunięty (odholowany) na koszt właściciela na podstawie art. 130a ust. 1 pkt 5 PoRD.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m14_s10',
        titlePl: 'Ściągawka liczbowa: 1 min | 1,5 m | 2,5 t | 10 m | 15 m',
        bodyParagraphsPl: <String>[
          'Zapamiętaj 5 kluczowych liczb rozdziału o zatrzymaniu i postoju: 1 min (granica między zatrzymaniem a postojem), 1,5 m (minimum wolnego chodnika dla pieszych) oraz 2,5 t (maksymalna DMC pojazdu parkującego na chodniku wg art. 47).',
          'Odległości zakazów zatrzymania z art. 49 ust. 1: 10 m (skrzyżowania, przejazdy kolejowe i tramwajowe, przejścia dla pieszych i przejazdy rowerowe — przed, a na dwukierunkowej o 2 pasach także za; zasłonięcie znaku/sygnału) oraz 15 m (od słupka/tablicy przystanku lub cała zatoka oraz od końców wysepki przy 1 pasie z prawej).',
          'Dodatkowe progi z art. 49 ust. 2: 16 t DMC / 12 m długości (zakaz postoju w obszarze zabudowanym poza wyznaczonymi parkingami) oraz G-1c (zakaz postoju przed i za przejazdem kolejowym od torów do słupka z jedną kreską).',
        ],
        keyRuleHighlightPl:
            '1 min (zatrzymanie vs postój) • 1,5 m (piesi na chodniku) • 2,5 t (DMC na chodniku) • 10 m (skrzyżowania, przejazdy, przejścia) • 15 m (przystanki, wysepki).',
        relatedSignCodes: <String>['B-35', 'B-36', 'T-30', 'T-24', 'D-15'],
        wordTrapWarningPl:
            'Najczęstsze pomyłki na testach WORD to zamiana 2,5 t na 3,5 t (chodnik!) oraz 15 m na 10 m (przystanek!).',
        legalBasisPl:
            'Art. 2 pkt 29–30, art. 46–50, art. 52 i art. 130a Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '1 min → 1,5 m → 2,5 t → 10 m → 15 m: pięć liczb rosnąco zamyka cały rozdział parkowania!',
        practicalExamplePl:
            'Przed każdym parkowaniem na egzaminie w mieście zadaj sobie 3 szybkie pytania: czy nie ma B-35/B-36, czy mam 10 m od skrzyżowania/przejścia (15 m od przystanku) oraz czy piesi mają 1,5 m.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: '10 m: skrzyżowanie, przejazd, przejście',
            rightLabelPl: '15 m: skrzyżowanie i przejście',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: '15 m: przystanek i wysepka (1 pas)',
            rightLabelPl: '2,5 t: dowolna ciężarówka na chodniku',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który zestaw liczb poprawnie opisuje: (A) minimalną szerokość chodnika dla pieszych, (B) max DMC auta na chodniku, (C) zakaz zatrzymania od słupka przystanku?',
          optionsPl: <String>[
            'A: 1,5 m | B: 2,5 t | C: 15 m',
            'A: 1,2 m | B: 3,5 t | C: 10 m',
            'A: 1,5 m | B: 3,5 t | C: 15 m',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Poprawne wartości z art. 47 i art. 49 ust. 1 pkt 9 PoRD to: 1,5 m dla pieszych, 2,5 t DMC na chodniku oraz 15 m od słupka lub tablicy przystanku.',
        ),
        minimumReadSeconds: 40,
      ),
    ],
  );
}
