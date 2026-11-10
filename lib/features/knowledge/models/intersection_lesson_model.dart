import 'package:flutter/material.dart';

/// Typ układu skrzyżowania rysowanego na schemacie Canvas.
enum IntersectionLayoutType {
  fourWay,
  roundaboutSingleLane,
  roundaboutDualLane,
}

/// Kierunek nadjazdu lub orientacja elementu na schemacie (`N`=góra, `E`=prawo, `S`=dół, `W`=lewo).
enum CompassSide {
  north,
  east,
  south,
  west,
}

/// Kształt toru jazdy rysowanego strzałką na jezdni.
enum VehicleManeuver {
  straight,
  turnLeft,
  turnRight,
  roundaboutEnterAndGo,
  roundaboutOuterCircle,
  roundaboutInnerExit,
}

/// Rodzaj pojazdu biorącego udział w sytuacji drogowej.
enum IntersectionVehicleKind {
  car,
  tram,
}

/// Definicja pojazdu (`A`, `B`, `C`) umieszczanego na schemacie skrzyżowania.
@immutable
class IntersectionVehicleSpec {
  /// Identyfikator (`'A'`, `'B'` lub `'C'`).
  final String id;

  /// Czytelna etykieta wyświetlana pod schematem (np. `"Samochód A • Jedzie prosto"`).
  final String shortLabel;

  /// Kierunek wlotu lub położenia.
  final CompassSide approach;

  /// Planowany manewr i kierunek toru jazdy.
  final VehicleManeuver maneuver;

  /// Typ pojazdu (samochód osobowy lub tramwaj).
  final IntersectionVehicleKind kind;

  /// Wyróżniający kolor nadwozia i odznaki.
  final Color color;

  /// Opcjonalne niestandardowe położenie znormalizowane (0..1) dla rond.
  final Offset? customNormalizedPos;

  /// Opcjonalny kąt obrotu (w radianach) dla pojazdów na obwiedni ronda.
  final double? customHeadingRadians;

  /// Czy pojazd stoi na wewnętrznym pasie ronda (Karta 8).
  final bool onInnerRoundaboutLane;

  const IntersectionVehicleSpec({
    required this.id,
    required this.shortLabel,
    required this.approach,
    required this.maneuver,
    this.kind = IntersectionVehicleKind.car,
    required this.color,
    this.customNormalizedPos,
    this.customHeadingRadians,
    this.onInnerRoundaboutLane = false,
  });
}

/// Stan sygnalizacji świetlnej lub znaku drogowego ustawionego przy wlocie.
enum ApproachSignalType {
  none,
  greenLight,
  redLight,
  tramGoBar,
}

/// Typ znaku drogowego ustawionego przy wlocie skrzyżowania.
enum ApproachSignType {
  none,
  d1Priority,
  a7Yield,
  d1BrokenSouthEast,
  a7BrokenFromSouthEast,
  c12RoundaboutOnly,
  c12AndA7Roundabout,
}

/// Oznakowanie pojedynczego wlotu skrzyżowania.
@immutable
class ApproachControlSpec {
  final CompassSide side;
  final ApproachSignalType signal;
  final ApproachSignType sign;

  const ApproachControlSpec({
    required this.side,
    this.signal = ApproachSignalType.none,
    this.sign = ApproachSignType.none,
  });
}

/// Kierunek postawy policjanta na środku skrzyżowania.
enum PoliceOfficerStance {
  none,
  /// Policjant stoi bokiem do Zachodu/Wschodu (ręce otwierają ruch W <-> E, zamykają N <-> S).
  openEastWestCloseNorthSouth,
}

/// Karta lekcyjna modułu „Wykłady o Skrzyżowaniach i Pierwszeństwie”.
@immutable
class IntersectionLessonCard {
  final int index;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final String keyRuleSummary;
  final String detailedExplanation;
  final IntersectionLayoutType layoutType;
  final PoliceOfficerStance policeStance;
  final bool hasTramTracks;
  final CompassSide? tramEntrySide;
  final CompassSide? tramExitSide;
  final List<ApproachControlSpec> controls;
  final List<IntersectionVehicleSpec> vehicles;

  /// Właściwa kolejność przejazdu (`1 -> 2 -> 3`), np. `['A', 'C', 'B']`.
  final List<String> correctOrder;

  const IntersectionLessonCard({
    required this.index,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.keyRuleSummary,
    required this.detailedExplanation,
    required this.layoutType,
    this.policeStance = PoliceOfficerStance.none,
    this.hasTramTracks = false,
    this.tramEntrySide,
    this.tramExitSide,
    this.controls = const <ApproachControlSpec>[],
    required this.vehicles,
    required this.correctOrder,
  });
}

const Color _colorVehicleA = Color(0xFFEF4444);
const Color _colorVehicleB = Color(0xFF2563EB);
const Color _colorVehicleC = Color(0xFF10B981);

/// 8 interaktywnych kart wykładowych o hierarchii i pierwszeństwie przejazdu na WORD.
const List<IntersectionLessonCard> intersectionLessons = <IntersectionLessonCard>[
  // KARTA 1: Hierarchia ważności (Policjant > Światła > Znaki > Prawa ręka)
  IntersectionLessonCard(
    index: 1,
    badgeLabel: 'Hierarchia 1/4',
    title: 'Policjant ważniejszy niż światła i znaki',
    subtitle: '1. Policjant > 2. Sygnalizacja > 3. Znaki > 4. Prawa ręka',
    keyRuleSummary:
        'Polecenia osoby kierującej ruchem zawsze uchylają zarówno sygnalizację świetlną, '
        'jak i znaki drogowe. Gdy policjant stoi bokiem z wyciągniętymi lub opuszczonymi '
        'ramionami w osi Zachód–Wschód, kierunek ten jest OTWARTY mimo czerwonego światła.',
    detailedExplanation:
        '1. Pojazd A (Zachód → prosto) ma czerwone światło i znak A-7, ale policjant '
        'otwiera oś W–E, więc A jedzie jako pierwszy przed skręcającym w lewo C.\n'
        '2. Pojazd C (Wschód → skręca w lewo) też jest na osi otwartej przez policjanta, '
        'ale skręcając w lewo ustępuje jadącemu prosto A.\n'
        '3. Pojazd B (Południe) mimo zielonego światła i znaku D-1 stoi naprzeciw przodu '
        'policjanta — ma bezwzględny zakaz wjazdu na skrzyżowanie!',
    layoutType: IntersectionLayoutType.fourWay,
    policeStance: PoliceOfficerStance.openEastWestCloseNorthSouth,
    controls: <ApproachControlSpec>[
      ApproachControlSpec(
        side: CompassSide.west,
        signal: ApproachSignalType.redLight,
        sign: ApproachSignType.a7Yield,
      ),
      ApproachControlSpec(
        side: CompassSide.east,
        signal: ApproachSignalType.redLight,
        sign: ApproachSignType.a7Yield,
      ),
      ApproachControlSpec(
        side: CompassSide.south,
        signal: ApproachSignalType.greenLight,
        sign: ApproachSignType.d1Priority,
      ),
    ],
    vehicles: <IntersectionVehicleSpec>[
      IntersectionVehicleSpec(
        id: 'A',
        shortLabel: 'Auto A • Prosto (czerwone S-1 + A-7)',
        approach: CompassSide.west,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleA,
      ),
      IntersectionVehicleSpec(
        id: 'B',
        shortLabel: 'Auto B • Prosto (zielone S-1 + D-1)',
        approach: CompassSide.south,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleB,
      ),
      IntersectionVehicleSpec(
        id: 'C',
        shortLabel: 'Auto C • W lewo (czerwone S-1)',
        approach: CompassSide.east,
        maneuver: VehicleManeuver.turnLeft,
        color: _colorVehicleC,
      ),
    ],
    correctOrder: <String>['A', 'C', 'B'],
  ),

  // KARTA 2: Sygnalizacja świetlna > Znaki drogowe
  IntersectionLessonCard(
    index: 2,
    badgeLabel: 'Hierarchia 2/4',
    title: 'Sygnalizacja świetlna wyłącza znaki D-1 i A-7',
    subtitle: 'Działające światła unieważniają znaki pierwszeństwa',
    keyRuleSummary:
        'Gdy sygnalizacja S-1 działa (brak policjanta), znaki D-1, A-7 i B-20 są NIEAKTYWNE! '
        'Między pojazdami na zielonym świetle obowiązują ogólne zasady (prosto przed skrętem w lewo). '
        'Znaki pierwszeństwa ożywają dopiero po awarii świateł lub w trybie żółtym migającym.',
    detailedExplanation:
        '1. Pojazd A (Zachód → prosto) ma zielone światło; jego znak A-7 nie obowiązuje przy '
        'sprawnej sygnalizacji. Jadąc prosto ma pierwszeństwo przed skręcającym z naprzeciwka C.\n'
        '2. Pojazd C (Wschód → skręca w lewo) również ma zielone światło, ale znak D-1 śpi — '
        'musi przepuścić jadącego prosto A.\n'
        '3. Pojazd B (Południe) stoi na czerwonym świetle S-1 (jego D-1 też nie działa!).',
    layoutType: IntersectionLayoutType.fourWay,
    controls: <ApproachControlSpec>[
      ApproachControlSpec(
        side: CompassSide.west,
        signal: ApproachSignalType.greenLight,
        sign: ApproachSignType.a7Yield,
      ),
      ApproachControlSpec(
        side: CompassSide.east,
        signal: ApproachSignalType.greenLight,
        sign: ApproachSignType.d1Priority,
      ),
      ApproachControlSpec(
        side: CompassSide.south,
        signal: ApproachSignalType.redLight,
        sign: ApproachSignType.d1Priority,
      ),
    ],
    vehicles: <IntersectionVehicleSpec>[
      IntersectionVehicleSpec(
        id: 'A',
        shortLabel: 'Auto A • Prosto (zielone S-1 + A-7)',
        approach: CompassSide.west,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleA,
      ),
      IntersectionVehicleSpec(
        id: 'B',
        shortLabel: 'Auto B • Prosto (czerwone S-1 + D-1)',
        approach: CompassSide.south,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleB,
      ),
      IntersectionVehicleSpec(
        id: 'C',
        shortLabel: 'Auto C • W lewo (zielone S-1 + D-1)',
        approach: CompassSide.east,
        maneuver: VehicleManeuver.turnLeft,
        color: _colorVehicleC,
      ),
    ],
    correctOrder: <String>['A', 'C', 'B'],
  ),

  // KARTA 3: Skrzyżowanie równorzędne (Zasada prawej ręki)
  IntersectionLessonCard(
    index: 3,
    badgeLabel: 'Równorzędne',
    title: 'Skrzyżowanie równorzędne: zasada prawej ręki',
    subtitle: 'Brak świateł i znaków pierwszeństwa — ustąp nadjeżdżającym z prawej',
    keyRuleSummary:
        'Na skrzyżowaniu bez znaków określających pierwszeństwo (albo po ostrzegawczym A-5) '
        'każdy kierujący ustępuje pojazdowi nadjeżdżającemu z jego prawej strony. '
        'Jako pierwszy rusza ten, kto ma prawy wlot wolny!',
    detailedExplanation:
        '1. Pojazd B (Południe → prosto) po swojej prawej stronie (Wschód) nie ma żadnego pojazdu '
        '— przejeżdża jako PIERWSZY.\n'
        '2. Pojazd A (Zachód → prosto) ustępował pojazdowi B (miał go z prawej). Po odjeździe B '
        'jego prawa strona staje się pusta — A jedzie DRUGI.\n'
        '3. Pojazd C (Północ → prosto) ma po swojej prawej stronie pojazd A — jedzie TRZECI.',
    layoutType: IntersectionLayoutType.fourWay,
    vehicles: <IntersectionVehicleSpec>[
      IntersectionVehicleSpec(
        id: 'A',
        shortLabel: 'Auto A • Z Zachodu jedzie prosto',
        approach: CompassSide.west,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleA,
      ),
      IntersectionVehicleSpec(
        id: 'B',
        shortLabel: 'Auto B • Z Południa jedzie prosto',
        approach: CompassSide.south,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleB,
      ),
      IntersectionVehicleSpec(
        id: 'C',
        shortLabel: 'Auto C • Z Północy jedzie prosto',
        approach: CompassSide.north,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleC,
      ),
    ],
    correctOrder: <String>['B', 'A', 'C'],
  ),

  // KARTA 4: Skrzyżowanie równorzędne + wyjątek dla tramwaju
  IntersectionLessonCard(
    index: 4,
    badgeLabel: 'Wyjątek szynowy',
    title: 'Równorzędne + WYJĄTEK dla tramwaju!',
    subtitle: 'Na równorzędnym pojazd szynowy jedzie przed samochodami z prawej',
    keyRuleSummary:
        'Art. 25 ust. 2 PoRD: na skrzyżowaniu równorzędnym (bez znaków i świateł) pojazd '
        'szynowy (tramwaj) ma pierwszeństwo przed wszystkimi pojazdami kołowymi, NAWET '
        'nadjeżdżającymi z jego prawej strony i nawet gdy tramwaj skręca!',
    detailedExplanation:
        '1. Tramwaj A (Zachód → skręca w lewo) mimo iż ma samochód B po swojej prawej stronie, '
        'na skrzyżowaniu równorzędnym ma przywilej pojazdu szynowego — jedzie PIERWSZY!\n'
        '2. Auto B (Południe → prosto) po przejeździe tramwaju nie ma nikogo z prawej strony '
        'i jedzie prosto — wjeżdża jako DRUGI.\n'
        '3. Auto C (Północ → skręca w lewo) ustępuje tramwajowi oraz jadącemu prosto z naprzeciwka B — jedzie TRZECI.',
    layoutType: IntersectionLayoutType.fourWay,
    hasTramTracks: true,
    tramEntrySide: CompassSide.west,
    tramExitSide: CompassSide.north,
    vehicles: <IntersectionVehicleSpec>[
      IntersectionVehicleSpec(
        id: 'A',
        shortLabel: 'Tramwaj A • Skręca w lewo z Zachodu',
        approach: CompassSide.west,
        maneuver: VehicleManeuver.turnLeft,
        kind: IntersectionVehicleKind.tram,
        color: _colorVehicleA,
      ),
      IntersectionVehicleSpec(
        id: 'B',
        shortLabel: 'Auto B • Z Południa jedzie prosto',
        approach: CompassSide.south,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleB,
      ),
      IntersectionVehicleSpec(
        id: 'C',
        shortLabel: 'Auto C • Z Północy skręca w lewo',
        approach: CompassSide.north,
        maneuver: VehicleManeuver.turnLeft,
        color: _colorVehicleC,
      ),
    ],
    correctOrder: <String>['A', 'B', 'C'],
  ),

  // KARTA 5: Łamane pierwszeństwo (D-1 + T-6a vs A-7 + T-6c)
  IntersectionLessonCard(
    index: 5,
    badgeLabel: 'Tabliczka T-6a',
    title: 'Łamane pierwszeństwo przejazdu (D-1 + T-6a)',
    subtitle: 'Dwaj kierowcy na grubej linii D-1? Rozstrzyga prawa ręka!',
    keyRuleSummary:
        'Tabliczka T-6a wskazuje grubą linią rzeczywisty przebieg drogi z pierwszeństwem '
        '(tutaj Południe ↔ Wschód). Pojazdy na podporządkowanych wlotach (T-6c + A-7) czekają '
        'na końcu. Między dwoma pojazdami na drodze głównej wraca zasada prawej ręki!',
    detailedExplanation:
        '1. Auto B (Wschód → prosto na Zachód) wjeżdża z drogi z pierwszeństwem (D-1 + T-6a). '
        'Po prawej (Północ) nie ma nikogo, a C jest po lewej — B jedzie PIERWSZY.\n'
        '2. Auto C (Południe → skręca w lewo na Zachód) również stoi na drodze z pierwszeństwem, '
        'lecz po swojej prawej stronie ma auto B (też na D-1) — po przejeździe B jedzie DRUGI.\n'
        '3. Auto A (Zachód) stoi przed A-7 + T-6c (droga podporządkowana) — jedzie TRZECI.',
    layoutType: IntersectionLayoutType.fourWay,
    controls: <ApproachControlSpec>[
      ApproachControlSpec(
        side: CompassSide.south,
        sign: ApproachSignType.d1BrokenSouthEast,
      ),
      ApproachControlSpec(
        side: CompassSide.east,
        sign: ApproachSignType.d1BrokenSouthEast,
      ),
      ApproachControlSpec(
        side: CompassSide.west,
        sign: ApproachSignType.a7BrokenFromSouthEast,
      ),
    ],
    vehicles: <IntersectionVehicleSpec>[
      IntersectionVehicleSpec(
        id: 'A',
        shortLabel: 'Auto A • Prosto (znak A-7 + T-6c)',
        approach: CompassSide.west,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleA,
      ),
      IntersectionVehicleSpec(
        id: 'B',
        shortLabel: 'Auto B • Prosto ze Wschodu (D-1 + T-6a)',
        approach: CompassSide.east,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleB,
      ),
      IntersectionVehicleSpec(
        id: 'C',
        shortLabel: 'Auto C • W lewo z Południa (D-1 + T-6a)',
        approach: CompassSide.south,
        maneuver: VehicleManeuver.turnLeft,
        color: _colorVehicleC,
      ),
    ],
    correctOrder: <String>['B', 'C', 'A'],
  ),

  // KARTA 6: Tramwaj a samochód przy sygnalizacji świetlnej
  IntersectionLessonCard(
    index: 6,
    badgeLabel: 'Tramwaj + Światła',
    title: 'Kiedy tramwaj USTĘPUJE samochodowi!',
    subtitle: 'Przy sygnalizacji świetlnej skręcający tramwaj ustępuje jadącemu prosto',
    keyRuleSummary:
        'Uwaga na najczęstszą pułapkę WORD! Przy działającej sygnalizacji świetlnej tramwaj '
        'NIE ma automatycznego pierwszeństwa jak na skrzyżowaniu równorzędnym. Jeśli tramwaj '
        'skręca (np. w lewo) na wspólnej fazie zielonej, ustępuje samochodowi jadącemu prosto z naprzeciwka!',
    detailedExplanation:
        '1. Auto B (Południe → prosto) ma zielone światło S-1 i jedzie na wprost — nie skręca, '
        'więc ma pierwszeństwo przed skręcającym w lewo tramwajem — jedzie PIERWSZY!\n'
        '2. Tramwaj A (Północ → skręca w lewo) ma zezwalający sygnał pionowy ST, ale skręcając '
        'przecina tor jadącego prosto auta B — ustępuje mu i jedzie DRUGI.\n'
        '3. Auto C (Zachód) zatrzymuje się przed czerwonym światłem S-1 — ruszy TRZECIE.',
    layoutType: IntersectionLayoutType.fourWay,
    hasTramTracks: true,
    tramEntrySide: CompassSide.north,
    tramExitSide: CompassSide.east,
    controls: <ApproachControlSpec>[
      ApproachControlSpec(
        side: CompassSide.south,
        signal: ApproachSignalType.greenLight,
      ),
      ApproachControlSpec(
        side: CompassSide.north,
        signal: ApproachSignalType.tramGoBar,
      ),
      ApproachControlSpec(
        side: CompassSide.west,
        signal: ApproachSignalType.redLight,
      ),
    ],
    vehicles: <IntersectionVehicleSpec>[
      IntersectionVehicleSpec(
        id: 'A',
        shortLabel: 'Tramwaj A • Skręca w lewo (sygnał ST)',
        approach: CompassSide.north,
        maneuver: VehicleManeuver.turnLeft,
        kind: IntersectionVehicleKind.tram,
        color: _colorVehicleA,
      ),
      IntersectionVehicleSpec(
        id: 'B',
        shortLabel: 'Auto B • Z Południa prosto (zielone S-1)',
        approach: CompassSide.south,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleB,
      ),
      IntersectionVehicleSpec(
        id: 'C',
        shortLabel: 'Auto C • Czeka na czerwonym S-1',
        approach: CompassSide.west,
        maneuver: VehicleManeuver.straight,
        color: _colorVehicleC,
      ),
    ],
    correctOrder: <String>['B', 'A', 'C'],
  ),

  // KARTA 7: Rondo klasyczne C-12 + A-7
  IntersectionLessonCard(
    index: 7,
    badgeLabel: 'Rondo z A-7',
    title: 'Rondo standardowe: C-12 + A-7 przed wjazdem',
    subtitle: 'Znak A-7 daje pierwszeństwo pojazdom będącym już na rondzie',
    keyRuleSummary:
        'Gdy przed wlotami ronda stoją razem C-12 (ruch okrężny) oraz A-7 (ustąp pierwszeństwa), '
        'każdy pojazd wjeżdżający na rondo musi ustąpić pojazdom poruszającym się już po obwiedni. '
        'Pamiętaj: kierunkowskaz prawy włączasz dopiero przy zjeździe z ronda!',
    detailedExplanation:
        '1. Auto A jest już na obwiedni ronda i nadjeżdża z lewej strony obu wlotów — ma '
        'bezwzględne pierwszeństwo przed wjeżdżającymi B i C (jedzie PIERWSZE).\n'
        '2. Auto B na wlocie Południowym (C-12 + A-7) po przejeździe A wjeżdża na obwiednię '
        'i zbliża się do wlotu Wschodniego — jedzie DRUGIE.\n'
        '3. Auto C na wlocie Wschodnim (C-12 + A-7) ustępuje najpierw A, a następnie już '
        'znajdującemu się na rondzie pojazdowi B — wjeżdża TRZECIE.',
    layoutType: IntersectionLayoutType.roundaboutSingleLane,
    controls: <ApproachControlSpec>[
      ApproachControlSpec(
        side: CompassSide.south,
        sign: ApproachSignType.c12AndA7Roundabout,
      ),
      ApproachControlSpec(
        side: CompassSide.east,
        sign: ApproachSignType.c12AndA7Roundabout,
      ),
    ],
    vehicles: <IntersectionVehicleSpec>[
      IntersectionVehicleSpec(
        id: 'A',
        shortLabel: 'Auto A • Już jedzie po obwiedni ronda',
        approach: CompassSide.west,
        maneuver: VehicleManeuver.roundaboutOuterCircle,
        color: _colorVehicleA,
        customNormalizedPos: Offset(0.28, 0.58),
        customHeadingRadians: 1.22,
      ),
      IntersectionVehicleSpec(
        id: 'B',
        shortLabel: 'Auto B • Wjazd z Południa (C-12 + A-7)',
        approach: CompassSide.south,
        maneuver: VehicleManeuver.roundaboutEnterAndGo,
        color: _colorVehicleB,
        customNormalizedPos: Offset(0.56, 0.86),
      ),
      IntersectionVehicleSpec(
        id: 'C',
        shortLabel: 'Auto C • Wjazd ze Wschodu (C-12 + A-7)',
        approach: CompassSide.east,
        maneuver: VehicleManeuver.roundaboutEnterAndGo,
        color: _colorVehicleC,
        customNormalizedPos: Offset(0.86, 0.44),
      ),
    ],
    correctOrder: <String>['A', 'B', 'C'],
  ),

  // KARTA 8: Rondo TYLKO z C-12 (bez znaku A-7 — zasada prawej ręki!)
  IntersectionLessonCard(
    index: 8,
    badgeLabel: 'Rondo bez A-7!',
    title: 'Pułapka: Rondo z samym C-12 (bez znaku A-7)',
    subtitle: 'Brak A-7 oznacza rondo równorzędne — wjeżdżający ma pierwszeństwo!',
    keyRuleSummary:
        'Jeśli przed wlotem stoi WYŁĄCZNIE niebieski znak C-12 BEZ trójkąta A-7, skrzyżowanie '
        'jest RÓWNORZĘDNE! Kierujący jadący już po rondzie ma wjeżdżającego po swojej PRAWEJ '
        'stronie i musi mu ustąpić. Dodatkowo zjazd z pasa wewnętrznego ustępuje pasowi zewnętrznemu.',
    detailedExplanation:
        '1. Auto A wjeżdża z Południa przed samym C-12 (brak A-7) — ponieważ ma wolną prawą '
        'stronę i jest z prawej strony względem aut na rondzie, wjeżdża PIERWSZE!\n'
        '2. Auto B na pasie zewnętrznym ronda przepuszcza wjeżdżające A, lecz nie zmienia pasa, '
        'więc ma pierwszeństwo przed zmieniającym pas C — jedzie DRUGIE.\n'
        '3. Auto C z pasa wewnętrznego chce zjechać w prawo — przy zmianie pasa ustępuje '
        'pojazdowi B na pasie zewnętrznym (Art. 22 ust. 4) — zjeżdża TRZECIE.',
    layoutType: IntersectionLayoutType.roundaboutDualLane,
    controls: <ApproachControlSpec>[
      ApproachControlSpec(
        side: CompassSide.south,
        sign: ApproachSignType.c12RoundaboutOnly,
      ),
    ],
    vehicles: <IntersectionVehicleSpec>[
      IntersectionVehicleSpec(
        id: 'A',
        shortLabel: 'Auto A • Wjazd z Południa (tylko C-12)',
        approach: CompassSide.south,
        maneuver: VehicleManeuver.roundaboutEnterAndGo,
        color: _colorVehicleA,
        customNormalizedPos: Offset(0.56, 0.87),
      ),
      IntersectionVehicleSpec(
        id: 'B',
        shortLabel: 'Auto B • Pas zewnętrzny na rondzie',
        approach: CompassSide.west,
        maneuver: VehicleManeuver.roundaboutOuterCircle,
        color: _colorVehicleB,
        customNormalizedPos: Offset(0.225, 0.58),
        customHeadingRadians: 1.28,
      ),
      IntersectionVehicleSpec(
        id: 'C',
        shortLabel: 'Auto C • Zjazd z pasa wewnętrznego ronda',
        approach: CompassSide.north,
        maneuver: VehicleManeuver.roundaboutInnerExit,
        color: _colorVehicleC,
        customNormalizedPos: Offset(0.35, 0.59),
        customHeadingRadians: 1.03,
        onInnerRoundaboutLane: true,
      ),
    ],
    correctOrder: <String>['A', 'B', 'C'],
  ),
];
