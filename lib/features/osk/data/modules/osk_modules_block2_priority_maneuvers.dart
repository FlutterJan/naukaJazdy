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
    titlePl: 'Pierwszeństwo na skrzyżowaniach cz. 1 — równorzędne i włączanie',
    subtitlePl:
        'Skrzyżowania równorzędne (A-5), skręt w lewo, tramwaj na równorzędnym, zakaz zajeżdżania i włączanie się do ruchu',
    legalHoursCount: 2,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[6, 7],
    topicKeywordsPl: <String>[
      'skrzyżowanie równorzędne',
      'prawa ręka',
      'skręt w lewo',
      'włączanie się do ruchu',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m09_s01',
        titlePl: 'Zasada prawej ręki i pierwszeństwo na równorzędnym',
        bodyParagraphsPl: <String>[
          'Na skrzyżowaniu równorzędnym kierujący pojazdem jest obowiązany ustąpić pierwszeństwa pojazdowi nadjeżdżającemu z prawej strony.',
          'Pojazd szynowy (tramwaj) na skrzyżowaniu równorzędnym ma pierwszeństwo przed pojazdami kołowymi, nawet gdy nadjeżdża z lewej strony.',
        ],
        keyRuleHighlightPl:
            'Skręcając w lewo na skrzyżowaniu, ustępujesz pierwszeństwa pojazdom jadącym z kierunku przeciwnego na wprost lub skręcającym w prawo.',
        relatedSignCodes: <String>['A-5'],
        wordTrapWarningPl:
            'Art. 25 ust. 4 PoRD zabrania wjazdu na skrzyżowanie, jeśli na nim lub za nim nie ma miejsca do kontynuowania jazdy.',
        legalBasisPl: 'Art. 25 Ustawy Prawo o ruchu drogowym',
        minimumReadSeconds: 30,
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
