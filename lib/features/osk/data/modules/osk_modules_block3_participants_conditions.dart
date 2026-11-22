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
        'Pierwszeństwo na przejściach (D-6), przejazdach rowerowych (D-6a/b), śluza rowerowa i odstęp min. 1 m',
    legalHoursCount: 1,
    block: OskModuleBlock.maneuversAndSafety,
    relatedThematicCategoryIndices: <int>[12, 13],
    topicKeywordsPl: <String>[
      'pieszy',
      'rowerzysta',
      'hulajnoga',
      'UTO',
      'przejście dla pieszych',
      '1 m',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m15_s01',
        titlePl: 'Ochrona pieszych, rowerzystów i użytkowników hulajnóg',
        bodyParagraphsPl: <String>[
          'Kierujący pojazdem zbliżający się do przejścia dla pieszych musi zachować szczególną ostrożność, zmniejszyć prędkość i ustąpić pierwszeństwa pieszemu znajdującemu się na przejściu albo wchodzącemu na nie.',
          'Wyprzedzając rower, hulajnogę elektryczną lub UTO, należy zachować boczny odstęp wynoszący co najmniej 1 metr.',
        ],
        keyRuleHighlightPl:
            'Skręcając w drogę poprzeczną, kierujący jest obowiązany ustąpić pierwszeństwa pieszemu przechodzącemu na skrzyżowaniu przez jezdnię drogi, na którą wjeżdża (nawet bez wyznaczonego przejścia).',
        relatedSignCodes: <String>['D-6', 'D-6a', 'D-6b', 'C-13'],
        wordTrapWarningPl:
            'Pieszemu wchodzącemu na przejście przysługuje pierwszeństwo przed pojazdem samochodowym, ale nie przed tramwajem.',
        legalBasisPl: 'Art. 26 i art. 27 Ustawy Prawo o ruchu drogowym',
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
