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
        'Pierwszeństwo łamane (D-1+T-6a vs A-7+T-6c), B-20 STOP oraz ruch okrężny (C-12 z A-7 i bez A-7)',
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
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m10_s01',
        titlePl: 'Łamane pierwszeństwo i ruch na rondach',
        bodyParagraphsPl: <String>[
          'Gdy droga z pierwszeństwem zmienia kierunek, o kolejności między dwoma pojazdami na drodze głównej lub dwoma na podporządkowanej decyduje zasada prawej ręki.',
          'Rondo oznakowane wyłącznie znakiem C-12 (bez A-7 przed wjazdem) jest skrzyżowaniem równorzędnym — pierwszeństwo ma pojazd wjeżdżający z prawej strony.',
        ],
        keyRuleHighlightPl:
            'Na rondzie ze znakiem A-7 przed wjazdem ustępujesz pierwszeństwa pojazdom znajdującym się już na jezdni wokół wyspy.',
        relatedSignCodes: <String>['D-1', 'A-7', 'B-20', 'C-12', 'T-6a'],
        wordTrapWarningPl:
            'Opuszczając rondo (zjazd w prawo), tramwaj zjeżdżający z torowiska przecinającego jezdnię ma pierwszeństwo przed pojazdami samochodowymi.',
        legalBasisPl: 'Art. 25 PoRD oraz § 5 i § 36 Rozporządzenia ZSD',
        visualDiagramId: 'broken_priority_t6',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module11 = OskModule(
    moduleNumber: 11,
    id: 'osk_module_11',
    titlePl: 'Prędkość dopuszczalna, bezpieczna i odstęp (v/2)',
    subtitlePl:
        'Limity prędkości w Polsce, odstęp równy połowie prędkości na autostradach i ekspresowych oraz droga zatrzymania',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[9],
    topicKeywordsPl: <String>[
      'prędkość',
      'bezpieczny odstęp',
      'droga hamowania',
      'autostrada',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m11_s01',
        titlePl: 'Limity prędkości 2026 i ustawowy odstęp na A i S',
        bodyParagraphsPl: <String>[
          'Limity dla samochodu osobowego: 20 km/h strefa zamieszkania, 50 km/h obszar zabudowany, 90 km/h droga jednojezdniowa poza miastem, 100 km/h dwujezdniowa / S jednojezdniowa, 120 km/h S dwujezdniowa, 140 km/h autostrada.',
          'Na autostradzie i drodze ekspresowej minimalny bezpieczny odstęp od poprzedzającego pojazdu wynosi połowę aktualnej prędkości wyrażoną w metrach (np. 120 km/h -> 60 m).',
        ],
        keyRuleHighlightPl:
            'Przekroczenie prędkości o ponad 50 km/h w obszarze zabudowanym skutkuje zatrzymaniem prawa jazdy na 3 miesiące.',
        relatedSignCodes: <String>['B-33', 'D-42', 'D-7', 'D-9'],
        wordTrapWarningPl:
            'Podwojenie prędkości wydłuża drogę hamowania aż czterokrotnie (kwadrat prędkości).',
        legalBasisPl: 'Art. 19 i art. 20 Ustawy Prawo o ruchu drogowym',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module12 = OskModule(
    moduleNumber: 12,
    id: 'osk_module_12',
    titlePl: 'Wyprzedzanie (art. 24 PoRD) — warunki i zakazy',
    subtitlePl:
        'Wyprzedzanie z prawej strony (2 vs 3 pasy), ustawowe zakazy wyprzedzania oraz obowiązki kierującego wyprzedzanego',
    legalHoursCount: 2,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[10],
    topicKeywordsPl: <String>[
      'wyprzedzanie',
      'z prawej strony',
      'zakaz wyprzedzania',
      'art. 24',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m12_s01',
        titlePl: 'Kiedy wolno wyprzedzać z prawej strony i gdzie obowiązuje zakaz',
        bodyParagraphsPl: <String>[
          'Wyprzedzanie z prawej strony na jezdni dwukierunkowej o wyznaczonych pasach ruchu jest dozwolone przy co najmniej 2 pasach w jednym kierunku w obszarze zabudowanym oraz co najmniej 3 pasach poza obszarem zabudowanym.',
          'Kierującemu pojazdem wyprzedzanym zabrania się zwiększania prędkości w czasie wyprzedzania i bezpośrednio po nim.',
        ],
        keyRuleHighlightPl:
            'Bezwzględny zakaz wyprzedzania obowiązuje m.in. na przejściach dla pieszych, przejazdach rowerowych, przejazdach kolejowych i przed wierzchołkiem wzniesienia.',
        relatedSignCodes: <String>['B-25', 'P-4', 'D-6'],
        wordTrapWarningPl:
            'Pojazd sygnalizujący zamiar skrętu w lewo wolno wyprzedzać wyłącznie z jego prawej strony.',
        legalBasisPl: 'Art. 24 Ustawy Prawo o ruchu drogowym',
        visualDiagramId: 'overtaking_right_side',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module13 = OskModule(
    moduleNumber: 13,
    id: 'osk_module_13',
    titlePl: 'Omijanie, wymijanie, suwak, zawracanie i cofanie',
    subtitlePl:
        'Zmiana pasa ruchu, jazda na suwak (art. 22 ust. 4a), omijanie na przejściach oraz zakazy cofania i zawracania',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[10, 11],
    topicKeywordsPl: <String>[
      'omijanie',
      'wymijanie',
      'suwak',
      'zawracanie',
      'cofanie',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m13_s01',
        titlePl: 'Jazda na suwak oraz zasady omijania i cofania',
        bodyParagraphsPl: <String>[
          'Jazda na suwak obowiązuje wyłącznie w warunkach znacznego zmniejszenia prędkości (zatoru), gdy kończy się pas ruchu — pojazd na pasie kontynuowanym wpuszcza jeden pojazd z pasa zanikającego.',
          'Zabrania się omijania pojazdu, który jechał w tym samym kierunku, lecz zatrzymał się w celu ustąpienia pierwszeństwa pieszemu.',
        ],
        keyRuleHighlightPl:
            'Cofanie i zawracanie są bezwzględnie zabronione w tunelu, na moście, na wiadukcie, na autostradzie i na drodze ekspresowej.',
        relatedSignCodes: <String>['B-23', 'D-37'],
        wordTrapWarningPl:
            'Jazda na suwak nie obowiązuje przy płynnym ruchu bez zatoru — wtedy zmieniający pas ustępuje pierwszeństwa.',
        legalBasisPl: 'Art. 22, art. 23 i art. 26 Ustawy Prawo o ruchu drogowym',
        visualDiagramId: 'zipper_merge_suwak',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module14 = OskModule(
    moduleNumber: 14,
    id: 'osk_module_14',
    titlePl: 'Zatrzymanie i postój (art. 46–50 PoRD)',
    subtitlePl:
        'Ustawowe zakazy z odległościami (10 m / 15 m / 1,5 m), parkowanie na chodniku (T-30) i lewa krawędź jezdni',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[11],
    topicKeywordsPl: <String>[
      'zatrzymanie',
      'postój',
      'parkowanie',
      '10 m',
      '15 m',
      'chodnik',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m14_s01',
        titlePl: 'Odległości zakazów zatrzymania i parkowanie na chodniku',
        bodyParagraphsPl: <String>[
          'Zabrania się zatrzymania pojazdu w odległości mniejszej niż 10 m od przejazdu kolejowego, skrzyżowania, przejścia dla pieszych i przejazdu dla rowerów (przed i za, jeśli droga dwukierunkowa).',
          'W odległości mniejszej niż 15 m od słupka lub tablicy oznaczającej przystanek nie wolno zatrzymywać pojazdu.',
        ],
        keyRuleHighlightPl:
            'Parkując na chodniku samochodem o DMC do 2,5 t, musisz pozostawić pieszym co najmniej 1,5 m szerokości przejścia.',
        relatedSignCodes: <String>['B-35', 'B-36'],
        wordTrapWarningPl:
            'Na drodze dwukierunkowej o dwóch pasach ruchu w obu kierunkach nie wolno zatrzymywać się przed przejściem dla pieszych nawet 1 m bliżej niż 10 m.',
        legalBasisPl: 'Art. 46–50 Ustawy Prawo o ruchu drogowym',
        visualDiagramId: 'parking_distances_49',
        minimumReadSeconds: 30,
      ),
    ],
  );
}
