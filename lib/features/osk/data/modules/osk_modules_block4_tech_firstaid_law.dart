import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Blok IV Kursu Teoretycznego OSK (Moduły 20–22, łącznie 6 godzin lekcyjnych):
/// Budowa pojazdu i ADAS/EV, pierwsza pomoc przedmedyczna (ERC 2026) oraz prawo i egzamin WORD.
abstract final class OskModulesBlock4TechFirstAidLaw {
  static const int expectedModulesCount = 3;
  static const int expectedTotalLegalHours = 6;

  static const List<OskModule> modules = <OskModule>[
    _module20,
    _module21,
    _module22,
  ];

  static const OskModule _module20 = OskModule(
    moduleNumber: 20,
    id: 'osk_module_20',
    titlePl: 'Budowa pojazdu, Zadanie 1 WORD, ADAS/EV i Eco-Driving',
    subtitlePl:
        'Płyny i kontrola opon (1,6 mm), systemy ABS/ESP/ASR, nowoczesne ADAS, auta elektryczne (EV)/hybrydy i Eco-Driving',
    legalHoursCount: 2,
    block: OskModuleBlock.vehicleAndTech,
    relatedThematicCategoryIndices: <int>[17, 18, 20],
    topicKeywordsPl: <String>[
      'budowa pojazdu',
      'Zadanie 1',
      'opony',
      'ABS',
      'ESP',
      'ADAS',
      'elektryczne',
      'eco-driving',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m20_s01',
        titlePl: 'Obsługa codzienna na placu WORD i nowoczesne systemy',
        bodyParagraphsPl: <String>[
          'W ramach Zadania 1 na placu manewrowym WORD osoba egzaminowana wskazuje i omawia poziom płynów eksploatacyjnych (olej, chłodniczy, hamulcowy, spryskiwaczy), sygnał dźwiękowy oraz 9 rodzajów świateł zewnętrznych.',
          'Minimalna dopuszczalna głębokość rzeźby bieżnika opony w samochodzie osobowym wynosi 1,6 mm, a obowiązkowym wyposażeniem jest gaśnica ABC oraz trójkąt ostrzegawczy.',
        ],
        keyRuleHighlightPl:
            'System ABS zapobiega blokowaniu kół podczas gwałtownego hamowania, zachowując sterowność pojazdu — na śliskiej nawierzchni może jednak wydłużyć drogę hamowania.',
        relatedSignCodes: <String>['A-15'],
        wordTrapWarningPl:
            'Hamowanie silnikiem przy zdjętej nodze z pedału gazu i zapiętym biegu powoduje zerowe zużycie paliwa (0,0 l/100 km) w nowoczesnych silnikach.',
        legalBasisPl: 'Rozporządzenie w sprawie warunków technicznych pojazdów',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module21 = OskModule(
    moduleNumber: 21,
    id: 'osk_module_21',
    titlePl: 'Pierwsza pomoc przedmedyczna (ERC 2026) i wypadek (art. 44)',
    subtitlePl:
        'Ocena oddechu 10 s, RKO dorośli (30:2) vs dzieci/niemowlęta (5 wdechów), AED krok po kroku, krwotoki i wstrząs',
    legalHoursCount: 2,
    block: OskModuleBlock.rescueAndLaw,
    relatedThematicCategoryIndices: <int>[19],
    topicKeywordsPl: <String>[
      'pierwsza pomoc',
      'RKO',
      'AED',
      '30:2',
      'wypadek',
      'art. 44',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m21_s01',
        titlePl: 'Algorytm BLS/RKO 30:2, AED i obowiązki na miejscu wypadku',
        bodyParagraphsPl: <String>[
          'Po zabezpieczeniu miejsca zdarzenia i ocenie przytomności udrażniamy drogi oddechowe i oceniamy oddech przez maksymalnie 10 sekund.',
          'U osoby dorosłej rozpoczynamy resuscytację od 30 uciśnięć środka klatki piersiowej na głębokość 5–6 cm (tempo 100–120/min) na przemian z 2 oddechami ratowniczymi.',
        ],
        keyRuleHighlightPl:
            'U dzieci i niemowląt resuscytację rozpoczynamy od 5 wstępnych oddechów ratowniczych, a dopiero potem przechodzimy do uciśnięć i oddechów.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
            'W razie wypadku z osobami rannymi lub zabitymi (art. 44 PoRD) nie wolno przemieszczać pojazdów przed przybyciem Policji, chyba że jest to konieczne do ratowania życia.',
        legalBasisPl: 'Art. 44 PoRD oraz Wytyczne ERC 2026',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module22 = OskModule(
    moduleNumber: 22,
    id: 'osk_module_22',
    titlePl: 'Dokumenty, badania (3-2-1), alkohol, punkty karne i egzamin WORD',
    subtitlePl:
        'OC/AC, progi 0,2‰ i 0,5‰, punkty karne (20 vs 24), recydywa, zatrzymanie prawa jazdy i przebieg egzaminu WORD',
    legalHoursCount: 2,
    block: OskModuleBlock.rescueAndLaw,
    relatedThematicCategoryIndices: <int>[21],
    topicKeywordsPl: <String>[
      'dokumenty',
      'alkohol',
      'punkty karne',
      'badania techniczne',
      'recydywa',
      'egzamin WORD',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m22_s01',
        titlePl: 'Progi trzeźwości, punkty karne i badania techniczne 3-2-1',
        bodyParagraphsPl: <String>[
          'Stan po użyciu alkoholu (wykroczenie) wynosi od 0,2‰ do 0,5‰ we krwi, a stan nietrzeźwości (przestępstwo) powyżej 0,5‰.',
          'Limit punktów karnych wynosi 20 punktów w pierwszym roku od uzyskania prawa jazdy oraz 24 punkty dla pozostałych kierowców.',
        ],
        keyRuleHighlightPl:
            'Pierwsze okresowe badanie techniczne nowego samochodu osobowego wykonuje się przed upływem 3 lat, kolejne przed upływem 2 lat, a następne corocznie (zasada 3-2-1).',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
            'Egzamin teoretyczny w WORD trwa 25 minut, składa się z 32 pytań (20 podstawowych + 12 specjalistycznych) i wymaga uzyskania minimum 68 na 74 punkty.',
        legalBasisPl: 'Art. 81, art. 135 PoRD oraz Ustawa o kierujących pojazdami',
        minimumReadSeconds: 30,
      ),
    ],
  );
}
