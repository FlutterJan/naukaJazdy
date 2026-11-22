import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Blok I Kursu Teoretycznego OSK (Moduły 01–08, łącznie 10 godzin lekcyjnych):
/// Fundamenty Prawa o ruchu drogowym, hierarchia norm, strefy i znaki drogowe.
abstract final class OskModulesBlock1RulesSigns {
  static const int expectedModulesCount = 8;
  static const int expectedTotalLegalHours = 10;

  static const List<OskModule> modules = <OskModule>[
    _module01,
    _module02,
    _module03,
    _module04,
    _module05,
    _module06,
    _module07,
    _module08,
  ];

  static const OskModule _module01 = OskModule(
    moduleNumber: 1,
    id: 'osk_module_01',
    titlePl: 'Podstawowe pojęcia PoRD, drogi, skrzyżowania i hierarchia',
    subtitlePl:
        'Uczestnik ruchu, pieszy, budowa drogi, skrzyżowania vs wyjazdy, zasada ostrożności i hierarchia norm (art. 2–5 PoRD)',
    legalHoursCount: 2,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[0, 1],
    topicKeywordsPl: <String>[
      'uczestnik ruchu',
      'kierujący',
      'skrzyżowanie',
      'droga twarda',
      'hierarchia',
      'ostrożność',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m01_s01',
        titlePl: 'Fundamenty PoRD i hierarchia norm na drodze',
        bodyParagraphsPl: <String>[
          'Ustawa Prawo o ruchu drogowym definiuje pojęcia uczestnika ruchu, kierującego oraz kierowcy, a także rozgranicza skrzyżowania od wyjazdów z dróg gruntowych i wewnętrznych.',
          'Art. 5 PoRD ustanawia 4-stopniową hierarchię ważności: polecenia osoby kierującej ruchem, sygnały świetlne, znaki drogowe oraz ogólne zasady kodeksowe.',
        ],
        keyRuleHighlightPl:
            'Polecenia policjanta lub osoby uprawnionej do kierowania ruchem mają pierwszeństwo przed sygnalizacją świetlną, znakami drogowymi i zasadą prawej ręki.',
        relatedSignCodes: <String>['D-1', 'A-7', 'B-20'],
        wordTrapWarningPl:
            'Połączenie drogi twardej z drogą gruntową lub wyjazdem z posesji nie jest skrzyżowaniem w rozumieniu art. 2 pkt 10 PoRD.',
        legalBasisPl: 'Art. 2–5 Ustawy Prawo o ruchu drogowym',
        visualDiagramId: 'road_hierarchy_pyramid',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module02 = OskModule(
    moduleNumber: 2,
    id: 'osk_module_02',
    titlePl: 'Obszar zabudowany, strefa zamieszkania, strefa ruchu i droga wewnętrzna',
    subtitlePl:
        'Zasady poruszania się i parkowania w strefach D-42/D-43, D-40/D-41, D-52/D-53 oraz na drogach wewnętrznych',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[0, 1],
    topicKeywordsPl: <String>[
      'obszar zabudowany',
      'strefa zamieszkania',
      'strefa ruchu',
      'droga wewnętrzna',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m02_s01',
        titlePl: 'Cztery strefy ruchu drogowego w Polsce',
        bodyParagraphsPl: <String>[
          'W obszarze zabudowanym (D-42) obowiązuje ograniczenie prędkości do 50 km/h przez całą dobę, natomiast w strefie zamieszkania (D-40) limit wynosi 20 km/h, a pieszy ma bezwzględne pierwszeństwo.',
          'Wyjazd ze strefy zamieszkania, strefy ruchu oraz drogi wewnętrznej na drogę publiczną jest zawsze włączaniem się do ruchu.',
        ],
        keyRuleHighlightPl:
            'W strefie zamieszkania parkowanie dozwolone jest wyłącznie w miejscach wyznaczonych.',
        relatedSignCodes: <String>['D-42', 'D-43', 'D-40', 'D-41', 'D-52', 'D-53'],
        wordTrapWarningPl:
            'Zielona tablica z nazwą miejscowości (E-17a) nie oznacza początku obszaru zabudowanego i nie obniża dopuszczalnej prędkości do 50 km/h.',
        legalBasisPl: 'Art. 17 i art. 20 Ustawy Prawo o ruchu drogowym',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module03 = OskModule(
    moduleNumber: 3,
    id: 'osk_module_03',
    titlePl: 'Kierujący ruchem i sygnalizacja świetlna (S-1..S-7)',
    subtitlePl:
        '6 postaw policjanta kierującego ruchem, uprawnione służby oraz rodzaje sygnalizatorów drogowych i tramwajowych',
    legalHoursCount: 2,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[8],
    topicKeywordsPl: <String>[
      'policjant',
      'kierujący ruchem',
      'sygnalizacja świetlna',
      'strzałka warunkowa',
      'S-1',
      'S-2',
      'S-3',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m03_s01',
        titlePl: 'Gesty osoby kierującej ruchem i sygnalizatory S-1..S-7',
        bodyParagraphsPl: <String>[
          'Postawa przodem lub tyłem do nadjeżdżającego pojazdu oznacza zakaz wjazdu na skrzyżowanie, a postawa bokiem zezwala na ruch.',
          'Sygnalizator S-2 z zieloną strzałką wymaga obowiązkowego zatrzymania pojazdu przed sygnalizatorem i ustąpienia pierwszeństwa pieszym oraz pojazdom na drodze poprzecznej.',
        ],
        keyRuleHighlightPl:
            'Sygnalizator kierunkowy S-3 gwarantuje bezkolizyjny przejazd we wskazanym kierunku — nie wolno na nim zawracać, jeśli strzałka wskazuje wyłącznie w lewo.',
        relatedSignCodes: <String>['S-1', 'S-2', 'S-3'],
        wordTrapWarningPl:
            'Podniesiona ręka policjanta oznacza zakaz wjazdu na skrzyżowanie dla wszystkich kierunków (jak żółte światło) i nakaz opuszczenia skrzyżowania przez tych, którzy już na nie wjechali.',
        legalBasisPl: '§ 95–108 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        visualDiagramId: 'police_gestures_6',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module04 = OskModule(
    moduleNumber: 4,
    id: 'osk_module_04',
    titlePl: 'Znaki ostrzegawcze (A-1..A-34) i tabliczki T',
    subtitlePl:
        'Odległości ustawiania znaków ostrzegawczych, zagrożenia na drodze i tabliczki T-1/T-2/T-3',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[2],
    topicKeywordsPl: <String>[
      'znaki ostrzegawcze',
      'odległość',
      'tabliczka T',
      'niebezpieczeństwo',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m04_s01',
        titlePl: 'Zasady ustawiania znaków ostrzegawczych kategorii A',
        bodyParagraphsPl: <String>[
          'Na drogach o dopuszczalnej prędkości powyżej 60 km/h znaki ostrzegawcze ustawia się w odległości 150–300 m od miejsca niebezpiecznego.',
          'Na pozostałych drogach znaki ostrzegawcze umieszcza się w odległości do 100 m przed zagrożeniem.',
        ],
        keyRuleHighlightPl:
            'Znak A-7 (ustąp pierwszeństwa) w obszarze zabudowanym umieszcza się w odległości do 50 m od skrzyżowania, a poza nim do 150 m.',
        relatedSignCodes: <String>['A-7', 'A-5', 'A-15', 'A-30'],
        wordTrapWarningPl:
            'Tabliczka T-1 podaje dokładną odległość do miejsca niebezpiecznego, natomiast T-2 ze strzałkami oznacza długość odcinka drogi, na którym występuje niebezpieczeństwo.',
        legalBasisPl: '§ 3–14 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        visualDiagramId: 'warning_sign_distances',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module05 = OskModule(
    moduleNumber: 5,
    id: 'osk_module_05',
    titlePl: 'Znaki zakazu (B-1..B-44) cz. 1 — ruch, skręt, wyprzedzanie, wymiary',
    subtitlePl:
        'Zakazy ruchu i wjazdu (B-1 vs B-2), zakazy skrętu i zawracania, zakazy wyprzedzania oraz ograniczenia gabarytów',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[3],
    topicKeywordsPl: <String>[
      'znaki zakazu',
      'zakaz wjazdu',
      'zakaz skrętu',
      'zakaz wyprzedzania',
      'masa',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m05_s01',
        titlePl: 'Kluczowe zakazy wjazdu, skrętu i wyprzedzania',
        bodyParagraphsPl: <String>[
          'Znak B-1 zakazuje ruchu w obu kierunkach, natomiast B-2 zakazuje wjazdu wyłącznie od strony umieszczenia znaku.',
          'Znak B-21 (zakaz skręcania w lewo) zabrania również zawracania na najbliższym skrzyżowaniu, podczas gdy B-23 (zakaz zawracania) nie zabrania skrętu w lewo.',
        ],
        keyRuleHighlightPl:
            'Znak B-25 (zakaz wyprzedzania) zabrania wyprzedzania pojazdów silnikowych wielośladowych — nie dotyczy jednośladów (rower, motorower, motocykl jednośladowy).',
        relatedSignCodes: <String>['B-1', 'B-2', 'B-21', 'B-23', 'B-25'],
        wordTrapWarningPl:
            'Znak B-20 STOP wymaga zatrzymania pojazdu w wyznaczonym miejscu lub przed krawędzią jezdni drogi z pierwszeństwem.',
        legalBasisPl: '§ 15–26 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module06 = OskModule(
    moduleNumber: 6,
    id: 'osk_module_06',
    titlePl: 'Znaki zakazu (B) cz. 2 — prędkość, postój i odwoływanie zakazów',
    subtitlePl:
        'Ograniczenia prędkości (B-33, B-43), zatrzymanie i postój (B-35..B-39) oraz twarde reguły odwoływania zakazów',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[3],
    topicKeywordsPl: <String>[
      'odwoływanie zakazów',
      'prędkość',
      'zakaz postoju',
      'zakaz zatrzymywania',
      'B-33',
      'B-35',
      'B-36',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m06_s01',
        titlePl: 'Zakazy postoju B-35/B-36 oraz odwoływanie zakazów',
        bodyParagraphsPl: <String>[
          'Znak B-35 zabrania postoju pojazdu trwającego ponad 1 minutę, natomiast B-36 zabrania nawet 1 sekundy zatrzymania niewynikającego z warunków ruchu.',
          'Zakazy wyrażone znakami B-25, B-26, B-29, B-33, B-35, B-36, B-37 i B-38 obowiązują do najbliższego skrzyżowania, chyba że zostaną wcześniej odwołane.',
        ],
        keyRuleHighlightPl:
            'Skrzyżowanie NIE odwołuje znaków strefowych (np. B-43 strefa ograniczonej prędkości) ani zakazu umieszczonego pod znakiem D-42 (obszar zabudowany).',
        relatedSignCodes: <String>['B-33', 'B-35', 'B-36', 'B-43'],
        wordTrapWarningPl:
            'Połączenie z drogą wewnętrzną lub gruntową nie jest skrzyżowaniem, więc nie odwołuje znaku B-33 ani B-36.',
        legalBasisPl: '§ 27–32 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        visualDiagramId: 'prohibition_cancel_intersection',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module07 = OskModule(
    moduleNumber: 7,
    id: 'osk_module_07',
    titlePl: 'Znaki nakazu (C-1..C-19) i znaki informacyjne (D-1..D-53)',
    subtitlePl:
        'Obowiązki kierujących na znakach nakazu, C-13/C-16, pierwszeństwo D-1/D-2, drogi jednokierunkowe i buspasy',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[4, 5],
    topicKeywordsPl: <String>[
      'znaki nakazu',
      'znaki informacyjne',
      'C-12',
      'C-13',
      'D-1',
      'D-3',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m07_s01',
        titlePl: 'Znaki nakazu kategorii C i informacyjne kategorii D',
        bodyParagraphsPl: <String>[
          'Znaki nakazu C zobowiązują kierującego do jazdy w określonym kierunku, po wyznaczonej stronie przeszkody lub z minimalną prędkością.',
          'Znaki informacyjne D określają status drogi (droga z pierwszeństwem D-1, droga jednokierunkowa D-3, droga bez przejazdu D-4a) oraz miejsca dla uczestników ruchu.',
        ],
        keyRuleHighlightPl:
            'Na znaku C-13/C-16 kreska pozioma oznacza wspólną drogę dla pieszych i rowerzystów, a kreska pionowa rozdzielenie ruchu po odpowiednich stronach.',
        relatedSignCodes: <String>['C-12', 'C-13', 'D-1', 'D-3'],
        wordTrapWarningPl:
            'Znak D-3 (droga jednokierunkowa) nie zwalnia z zakazu zawracania — zawracanie na drodze jednokierunkowej wymagałoby jazdy pod prąd.',
        legalBasisPl: '§ 35–58 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module08 = OskModule(
    moduleNumber: 8,
    id: 'osk_module_08',
    titlePl: 'Znaki kierunku (E), uzupełniające (F), dodatkowe (G), T i poziome (P)',
    subtitlePl:
        'Drogowskazy, znaki przed przejazdami kolejowymi, tabliczki T oraz linie i strzałki poziome P-1..P-25',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[5],
    topicKeywordsPl: <String>[
      'znaki poziome',
      'P-4',
      'P-21',
      'żółte znaki',
      'tabliczki T',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m08_s01',
        titlePl: 'Znaki poziome na jezdni oraz tymczasowe oznakowanie żółte',
        bodyParagraphsPl: <String>[
          'Linia podwójna ciągła P-4 rozdziela pasy ruchu o kierunkach przeciwnych i zabrania przejeżdżania przez nią oraz najeżdżania na nią.',
          'Powierzchnia wyłączona z ruchu (P-21) zabrania wjazdu oraz zatrzymywania się na niej.',
        ],
        keyRuleHighlightPl:
            'Żółte znaki poziome mają pierwszeństwo przed białymi w trakcie robót drogowych i czasowej organizacji ruchu.',
        relatedSignCodes: <String>['P-4', 'P-21', 'G-1a'],
        wordTrapWarningPl:
            'Linia krawędziowa ciągła P-7b nie zakazuje bezwzględnie wjazdu na pobocze, ale zabrania jej przekraczania w celu wyprzedzania.',
        legalBasisPl: '§ 85–94 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        minimumReadSeconds: 30,
      ),
    ],
  );
}
