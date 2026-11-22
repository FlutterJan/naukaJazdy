import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Poziom trudności w Laboratorium 30 Skrzyżowań Egzaminacyjnych WORD.
enum IntersectionLabDifficulty {
  level1Equal(
    level: 1,
    title: 'Poziom 1: Równorzędne (A-5)',
    shortTitle: '1. Równorzędne',
    description: 'Zasada prawej ręki, skręt w lewo oraz tramwaj na równorzędnym.',
  ),
  level2Signs(
    level: 2,
    title: 'Poziom 2: Znaki D-1, A-7, B-20',
    shortTitle: '2. Znaki D-1/A-7',
    description: 'Droga z pierwszeństwem, ustąp pierwszeństwa i STOP.',
  ),
  level3BrokenPriority(
    level: 3,
    title: 'Poziom 3: Łamane pierwszeństwo',
    shortTitle: '3. Łamane T-6a/c',
    description: 'Tabliczki T-6a i T-6c – po dwa pojazdy na głównej i podporządkowanej.',
  ),
  level4TrafficLights(
    level: 4,
    title: 'Poziom 4: Sygnalizacja S-1/S-2/S-3',
    shortTitle: '4. Sygnalizacja',
    description: 'Sygnalizatory S-1, S-2, S-3 oraz pułapka znaków pod działającą sygnalizacją.',
  ),
  level5Special(
    level: 5,
    title: 'Poziom 5: Policjant, Uprzywilejowany, Rondo',
    shortTitle: '5. Specjalne i Rondo',
    description: 'Kierujący ruchem, karetka na sygnale oraz C-12 + A-7 z tramwajem.',
  );

  final int level;
  final String title;
  final String shortTitle;
  final String description;

  const IntersectionLabDifficulty({
    required this.level,
    required this.title,
    required this.shortTitle,
    required this.description,
  });
}

/// Kierunek wlotu uczestnika ruchu na skrzyżowanie.
enum LabApproach { north, east, south, west }

/// Kierunek manewru uczestnika ruchu.
enum LabManeuver { straight, left, right }

/// Typ uczestnika ruchu na makiecie 2D.
enum LabVehicleType {
  car('Samochód osobowy'),
  tram('Tramwaj'),
  emergency('Pojazd uprzywilejowany'),
  cyclist('Rowerzysta');

  final String labelPl;
  const LabVehicleType(this.labelPl);
}

/// Stan sygnalizatora na wlocie skrzyżowania.
enum LabSignalAspect {
  none,
  green,
  red,
  redWithGreenArrowRight, // S-2 warunkowa strzałka w prawo
  greenArrowLeft, // S-3 bezkolizyjny w lewo
  flashingYellow, // Sygnalizacja wyłączona (obowiązują znaki!)
}

/// Postawa policjanta kierującego ruchem na środku skrzyżowania.
enum LabPolicePose {
  none,
  /// Policjant stoi bokiem do osi Wschód-Zachód (jadą E i W), przodem/tyłem do N-S (stoją N i S).
  allowEastWest,
  /// Policjant stoi bokiem do osi Północ-Południe (jadą N i S), przodem/tyłem do E-W (stoją E i W).
  allowNorthSouth,
}

/// Specyfikacja oznakowania pojedynczego wlotu.
@immutable
class LabApproachControl {
  final LabApproach approach;
  final List<String> signCodes;
  final LabSignalAspect signal;

  const LabApproachControl({
    required this.approach,
    this.signCodes = const <String>[],
    this.signal = LabSignalAspect.none,
  });
}

/// Uczestnik ruchu na skrzyżowaniu (A, B, C lub D).
@immutable
class LabVehicle {
  final String id; // 'A', 'B', 'C', 'D'
  final LabVehicleType type;
  final LabApproach approach;
  final LabManeuver maneuver;
  final Color color;
  /// Poprawna pozycja w kolejności przejazdu (1..N).
  final int correctOrder;
  /// Krótki opis sytuacji tego pojazdu (np. "Tramwaj z lewej (wlot Zachód)").
  final String roleHint;
  /// Czy pojazd znajduje się już na obwiedni ronda (C-12).
  final bool alreadyOnRoundabout;
  /// Opcjonalna ręczna ścieżka znormalizowana (0..1); jeśli null, liczona z approach/maneuver.
  final List<Offset>? customPath;

  const LabVehicle({
    required this.id,
    required this.type,
    required this.approach,
    required this.maneuver,
    required this.color,
    required this.correctOrder,
    required this.roleHint,
    this.alreadyOnRoundabout = false,
    this.customPath,
  });

  /// Pozycja startowa na planszy 0..1.
  Offset get startPosition {
    if (customPath != null && customPath!.isNotEmpty) {
      return customPath!.first;
    }
    if (alreadyOnRoundabout) {
      switch (approach) {
        case LabApproach.south:
          return const Offset(0.54, 0.68);
        case LabApproach.east:
          return const Offset(0.68, 0.46);
        case LabApproach.north:
          return const Offset(0.46, 0.32);
        case LabApproach.west:
          return const Offset(0.32, 0.54);
      }
    }
    final bool isTram = type == LabVehicleType.tram;
    switch (approach) {
      case LabApproach.south:
        return Offset(isTram ? 0.525 : 0.575, 0.85);
      case LabApproach.north:
        return Offset(isTram ? 0.475 : 0.425, 0.15);
      case LabApproach.east:
        return Offset(0.85, isTram ? 0.475 : 0.425);
      case LabApproach.west:
        return Offset(0.15, isTram ? 0.525 : 0.575);
    }
  }

  /// Kąt początkowy pojazdu w radianach (0 = prawo).
  double get initialAngle {
    if (alreadyOnRoundabout) {
      switch (approach) {
        case LabApproach.south:
          return 0.0; // jedzie w prawo po dolnym łuku ronda
        case LabApproach.east:
          return -math.pi / 2; // jedzie w górę po prawym łuku
        case LabApproach.north:
          return math.pi; // jedzie w lewo po górnym łuku
        case LabApproach.west:
          return math.pi / 2; // jedzie w dół po lewym łuku
      }
    }
    switch (approach) {
      case LabApproach.south:
        return -math.pi / 2;
      case LabApproach.north:
        return math.pi / 2;
      case LabApproach.east:
        return math.pi;
      case LabApproach.west:
        return 0.0;
    }
  }

  /// Wylicza punkty toru jazdy w układzie 0..1.
  List<Offset> resolvePath({required bool isRoundabout}) {
    if (customPath != null && customPath!.length >= 2) {
      return customPath!;
    }
    if (isRoundabout) {
      return _resolveRoundaboutPath();
    }
    final Offset start = startPosition;
    switch (approach) {
      case LabApproach.south:
        switch (maneuver) {
          case LabManeuver.straight:
            return <Offset>[start, Offset(start.dx, 0.10)];
          case LabManeuver.right:
            return <Offset>[
              start,
              Offset(start.dx, 0.575),
              const Offset(0.90, 0.575),
            ];
          case LabManeuver.left:
            return <Offset>[
              start,
              const Offset(0.575, 0.425),
              const Offset(0.10, 0.425),
            ];
        }
      case LabApproach.north:
        switch (maneuver) {
          case LabManeuver.straight:
            return <Offset>[start, Offset(start.dx, 0.90)];
          case LabManeuver.right:
            return <Offset>[
              start,
              Offset(start.dx, 0.425),
              const Offset(0.10, 0.425),
            ];
          case LabManeuver.left:
            return <Offset>[
              start,
              const Offset(0.425, 0.575),
              const Offset(0.90, 0.575),
            ];
        }
      case LabApproach.east:
        switch (maneuver) {
          case LabManeuver.straight:
            return <Offset>[start, Offset(0.10, start.dy)];
          case LabManeuver.right:
            return <Offset>[
              start,
              Offset(0.575, start.dy),
              const Offset(0.575, 0.10),
            ];
          case LabManeuver.left:
            return <Offset>[
              start,
              const Offset(0.425, 0.425),
              const Offset(0.425, 0.90),
            ];
        }
      case LabApproach.west:
        switch (maneuver) {
          case LabManeuver.straight:
            return <Offset>[start, Offset(0.90, start.dy)];
          case LabManeuver.right:
            return <Offset>[
              start,
              Offset(0.425, start.dy),
              const Offset(0.425, 0.90),
            ];
          case LabManeuver.left:
            return <Offset>[
              start,
              const Offset(0.575, 0.575),
              const Offset(0.575, 0.10),
            ];
        }
    }
  }

  List<Offset> _resolveRoundaboutPath() {
    final Offset start = startPosition;
    if (alreadyOnRoundabout) {
      if (approach == LabApproach.south && maneuver == LabManeuver.right) {
        return <Offset>[start, const Offset(0.68, 0.56), const Offset(0.90, 0.56)];
      }
      if (approach == LabApproach.west && maneuver == LabManeuver.straight) {
        return <Offset>[
          start,
          const Offset(0.48, 0.68),
          const Offset(0.68, 0.54),
          const Offset(0.68, 0.44),
          const Offset(0.56, 0.10),
        ];
      }
      return <Offset>[start, const Offset(0.68, 0.50), const Offset(0.56, 0.10)];
    }
    // Wjazd z South
    if (approach == LabApproach.south) {
      if (maneuver == LabManeuver.right) {
        return <Offset>[start, const Offset(0.66, 0.64), const Offset(0.90, 0.57)];
      }
      return <Offset>[
        start,
        const Offset(0.68, 0.55),
        const Offset(0.64, 0.34),
        const Offset(0.56, 0.10),
      ];
    }
    // Wjazd z East
    if (approach == LabApproach.east) {
      return <Offset>[
        start,
        const Offset(0.64, 0.32),
        const Offset(0.36, 0.34),
        const Offset(0.10, 0.43),
      ];
    }
    // Wjazd z West
    if (approach == LabApproach.west) {
      return <Offset>[
        start,
        const Offset(0.36, 0.66),
        const Offset(0.64, 0.64),
        const Offset(0.90, 0.57),
      ];
    }
    // Wjazd z North
    return <Offset>[
      start,
      const Offset(0.34, 0.46),
      const Offset(0.38, 0.66),
      const Offset(0.43, 0.90),
    ];
  }
}

/// Pełny scenariusz skrzyżowania WORD 2D.
@immutable
class LabIntersectionScenario {
  final int number; // 1..30
  final String id;
  final IntersectionLabDifficulty difficulty;
  final String title;
  final String shortTrapTag;
  final bool isRoundabout;
  final bool hasTramTrackNorthSouth;
  final bool hasTramTrackEastWest;
  final LabPolicePose policePose;
  /// Punkty znormalizowane wyróżniające przebieg drogi z pierwszeństwem (łamanym lub prostym).
  final List<Offset>? priorityHighlightPolyline;
  final List<LabApproachControl> controls;
  final List<LabVehicle> vehicles;
  final String legalExplanation;
  final String legalBasis;

  const LabIntersectionScenario({
    required this.number,
    required this.id,
    required this.difficulty,
    required this.title,
    required this.shortTrapTag,
    required this.vehicles,
    required this.legalExplanation,
    required this.legalBasis,
    this.isRoundabout = false,
    this.hasTramTrackNorthSouth = false,
    this.hasTramTrackEastWest = false,
    this.policePose = LabPolicePose.none,
    this.priorityHighlightPolyline,
    this.controls = const <LabApproachControl>[],
  });

  /// Zwraca poprawną kolejność identyfikatorów pojazdów, np. ['B', 'A', 'C'].
  List<String> get expectedOrderIds {
    final List<LabVehicle> sorted = List<LabVehicle>.from(vehicles)
      ..sort((a, b) => a.correctOrder.compareTo(b.correctOrder));
    return sorted.map((v) => v.id).toList(growable: false);
  }
}

/// Kompletny katalog 30 scenariuszy skrzyżowań WORD (5 poziomów × 6 scenariuszy).
class OskIntersectionLabCatalog {
  OskIntersectionLabCatalog._();

  static const Color _carBlue = Color(0xFF2563EB);
  static const Color _carEmerald = Color(0xFF10B981);
  static const Color _carAmber = Color(0xFFF59E0B);
  static const Color _carViolet = Color(0xFF8B5CF6);
  static const Color _tramRed = Color(0xFFDC2626);
  static const Color _emergencyWhiteBlue = Color(0xFF0284C7);
  static const Color _cyclistTeal = Color(0xFF0D9488);

  static const List<LabIntersectionScenario> scenarios = <LabIntersectionScenario>[
    // =========================================================================
    // POZIOM 1 (1–6): Skrzyżowania równorzędne (A-5)
    // =========================================================================
    LabIntersectionScenario(
      number: 1,
      id: 'lab_01_equal_3_cars_right_hand',
      difficulty: IntersectionLabDifficulty.level1Equal,
      title: 'Skrzyżowanie równorzędne: 3 auta i zasada prawej ręki',
      shortTrapTag: 'A-5 • Prawa ręka',
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-5']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • jedzie prosto (ma B po prawej)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • jedzie prosto (wolna prawa strona)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.right,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Północ • skręca w prawo (ma A/B po prawej)',
        ),
      ],
      legalExplanation:
          'Na skrzyżowaniu równorzędnym (A-5) obowiązuje zasada prawej ręki: pojazd B ma wolną prawą stronę i jedzie pierwszy. Po nim rusza A (zwalnia się prawa strona), a na końcu C.',
      legalBasis: 'Art. 25 ust. 1 ustawy Prawo o ruchu drogowym',
    ),
    LabIntersectionScenario(
      number: 2,
      id: 'lab_02_equal_left_turn_opposite',
      difficulty: IntersectionLabDifficulty.level1Equal,
      title: 'Równorzędne: skręt w lewo, prawa ręka i pojazd z naprzeciwka',
      shortTrapTag: 'A-5 • Skręt w lewo',
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-5']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • skręca w lewo (ma C po prawej i B z przeciwka)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Północ • jedzie prosto (wolna prawa strona!)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 2,
          roleHint: 'Wschód • jedzie prosto (po odjeździe B ma wolną prawą)',
        ),
      ],
      legalExplanation:
          'Pojazd B (Północ) ma wolną prawą stronę i jedzie jako pierwszy (1). Po jego przejeździe zwalnia się prawa strona dla pojazdu C ze Wschodu (2). Na końcu skręca w lewo pojazd A z Południa (3), który ustępował zarówno C z prawej, jak i B z naprzeciwka.',
      legalBasis: 'Art. 25 ust. 1 i 3 ustawy Prawo o ruchu drogowym',
    ),
    LabIntersectionScenario(
      number: 3,
      id: 'lab_03_equal_4_vehicles',
      difficulty: IntersectionLabDifficulty.level1Equal,
      title: 'Równorzędne: 4 pojazdy, jeden skręca w prawo',
      shortTrapTag: 'A-5 • 4 pojazdy',
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['A-5']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.right,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • bezkolizyjnie w prawo (otwiera skrzyżowanie)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • prosto (po odjeździe A prawa wolna)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Zachód • prosto (po odjeździe B prawa wolna)',
        ),
        LabVehicle(
          id: 'D',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carViolet,
          correctOrder: 4,
          roleHint: 'Północ • prosto (po odjeździe C prawa wolna)',
        ),
      ],
      legalExplanation:
          'Gdy na równorzędnym spotykają się 4 pojazdy, pierwszy bezkolizyjnie skręca w prawo pojazd A (Wschód). Zwalnia to prawą stronę dla B (Południe), potem dla C (Zachód), a na końcu dla D (Północ).',
      legalBasis: 'Art. 25 ust. 1 ustawy Prawo o ruchu drogowym',
    ),
    LabIntersectionScenario(
      number: 4,
      id: 'lab_04_equal_tram_from_left',
      difficulty: IntersectionLabDifficulty.level1Equal,
      title: 'Pułapka WORD: Tramwaj z lewej strony na równorzędnym',
      shortTrapTag: 'A-5 • Tramwaj z lewej',
      hasTramTrackEastWest: true,
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-5']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.tram,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _tramRed,
          correctOrder: 1,
          roleHint: 'Zachód • TRAMWAJ jedzie prosto (ma pierwszeństwo!)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 2,
          roleHint: 'Wschód • auto prosto (po tramwaju, wolna prawa)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • auto prosto (ustępuje tramwajowi A i autu B z prawej)',
        ),
      ],
      legalExplanation:
          'Klasyczna pułapka WORD! Na skrzyżowaniu równorzędnym tramwaj (A) ma pierwszeństwo przed pojazdami samochodowymi niezależnie od tego, z której strony nadjeżdża. Następnie między autami B i C działa zasada prawej ręki: B jedzie przed C.',
      legalBasis: 'Art. 25 ust. 2 ustawy Prawo o ruchu drogowym',
    ),
    LabIntersectionScenario(
      number: 5,
      id: 'lab_05_equal_tram_turning_2_cars',
      difficulty: IntersectionLabDifficulty.level1Equal,
      title: 'Równorzędne: Tramwaj skręcający w lewo i 2 samochody',
      shortTrapTag: 'A-5 • Tramwaj w lewo',
      hasTramTrackNorthSouth: true,
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-5']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.tram,
          approach: LabApproach.north,
          maneuver: LabManeuver.left,
          color: _tramRed,
          correctOrder: 1,
          roleHint: 'Północ • TRAMWAJ skręca w lewo',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 2,
          roleHint: 'Wschód • auto jedzie prosto (ma wolną prawą po tramwaju)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • auto prosto (ma B po prawej stronie)',
        ),
      ],
      legalExplanation:
          'Na skrzyżowaniu równorzędnym tramwaj (A) ma pierwszeństwo nawet wtedy, gdy skręca w lewo przed jadącym z przeciwka prosto pojazdem C! Po odjeździe tramwaju B jedzie przed C z zasady prawej ręki.',
      legalBasis: 'Art. 25 ust. 2 ustawy Prawo o ruchu drogowym',
    ),
    LabIntersectionScenario(
      number: 6,
      id: 'lab_06_equal_cyclist_and_cars',
      difficulty: IntersectionLabDifficulty.level1Equal,
      title: 'Równorzędne: Rowerzysta i dwa samochody',
      shortTrapTag: 'A-5 • Rowerzysta',
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-5']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['A-5']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.cyclist,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _cyclistTeal,
          correctOrder: 1,
          roleHint: 'Wschód • ROWERZYSTA (wolna prawa strona)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • auto prosto (ustępuje A z prawej)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Zachód • auto prosto (ustępuje B z prawej)',
        ),
      ],
      legalExplanation:
          'Rowerzysta jest pełnoprawnym kierującym pojazdem. Ponieważ nadjeżdża z prawej strony pojazdu B (i nie ma nikogo po swojej prawej), przejeżdża jako pierwszy (1), następnie B (2) i C (3).',
      legalBasis: 'Art. 2 pkt 47 oraz art. 25 ust. 1 PoRD',
    ),

    // =========================================================================
    // POZIOM 2 (7–12): Znaki D-1, A-7, B-20
    // =========================================================================
    LabIntersectionScenario(
      number: 7,
      id: 'lab_07_d1_a7_left_turn',
      difficulty: IntersectionLabDifficulty.level2Signs,
      title: 'Droga z pierwszeństwem D-1: skręt w lewo i wlot A-7',
      shortTrapTag: 'D-1 vs A-7',
      priorityHighlightPolyline: <Offset>[Offset(0.50, 0.05), Offset(0.50, 0.95)],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-7']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Północ • D-1, jedzie prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • D-1, skręca w lewo (ustępuje A z przeciwka)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Wschód • A-7 (podporządkowana)',
        ),
      ],
      legalExplanation:
          'Pojazdy A i B są na drodze z pierwszeństwem (D-1). B skręca w lewo, więc ustępuje jadącemu z przeciwka prosto A. Dopiero po nich przejeżdża C z podporządkowanej (A-7).',
      legalBasis: 'Art. 25 ust. 1 i 3 PoRD; § 5 i § 43 rozporządzenia w sprawie znaków',
    ),
    LabIntersectionScenario(
      number: 8,
      id: 'lab_08_d1_a7_b20_four_cars',
      difficulty: IntersectionLabDifficulty.level2Signs,
      title: 'D-1 przeciwko A-7 i B-20 (STOP) — 4 pojazdy',
      shortTrapTag: 'D-1 vs A-7 & B-20',
      priorityHighlightPolyline: <Offset>[Offset(0.50, 0.05), Offset(0.50, 0.95)],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-7']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['B-20']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.right,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Północ • D-1, skręca w prawo',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • D-1, skręca w lewo (po A)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Wschód • A-7, jedzie prosto',
        ),
        LabVehicle(
          id: 'D',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.left,
          color: _carViolet,
          correctOrder: 4,
          roleHint: 'Zachód • B-20 STOP, skręca w lewo (ustępuje C z przeciwka)',
        ),
      ],
      legalExplanation:
          'Na głównej D-1: A skręca w prawo (1), B w lewo (2). Na podporządkowanych (A-7 i B-20 mają równorzędną hierarchię!): D skręca w lewo, więc ustępuje jadącemu z przeciwka prosto C (3), a sam jedzie na końcu (4).',
      legalBasis: 'Art. 25 PoRD; § 21 (B-20) rozporządzenia w sprawie znaków',
    ),
    LabIntersectionScenario(
      number: 9,
      id: 'lab_09_d1_tram_vs_b20',
      difficulty: IntersectionLabDifficulty.level2Signs,
      title: 'Tramwaj na D-1 przeciwko autu na B-20 (STOP)',
      shortTrapTag: 'D-1 Tramwaj vs B-20',
      hasTramTrackNorthSouth: true,
      priorityHighlightPolyline: <Offset>[Offset(0.50, 0.05), Offset(0.50, 0.95)],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['B-20']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.tram,
          approach: LabApproach.north,
          maneuver: LabManeuver.left,
          color: _tramRed,
          correctOrder: 1,
          roleHint: 'Północ • TRAMWAJ na D-1 skręca w lewo',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • auto na D-1 jedzie prosto',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Zachód • auto na B-20 (STOP)',
        ),
      ],
      legalExplanation:
          'Oba pojazdy (tramwaj A i auto B) są na drodze z pierwszeństwem D-1. Tramwaj ma pierwszeństwo przed autem B nawet przy skręcie w lewo. Na końcu rusza C po zatrzymaniu na B-20.',
      legalBasis: 'Art. 25 ust. 2 PoRD',
    ),
    LabIntersectionScenario(
      number: 10,
      id: 'lab_10_a7_vs_b20_hierarchy',
      difficulty: IntersectionLabDifficulty.level2Signs,
      title: 'Pułapka WORD: Czy A-7 ma pierwszeństwo przed B-20 (STOP)?',
      shortTrapTag: 'A-7 vs B-20 (równa ranga!)',
      priorityHighlightPolyline: <Offset>[Offset(0.05, 0.50), Offset(0.95, 0.50)],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-7']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['B-20']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • D-1, jedzie prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • B-20 STOP, jedzie prosto',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.left,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Północ • A-7, skręca w lewo (ustępuje B z przeciwka!)',
        ),
      ],
      legalExplanation:
          'Ogromna pułapka WORD! Znak B-20 (STOP) NIE stawia kierowcy niżej niż A-7! Oba oznaczają drogę podporządkowaną. Po przejeździe A na głównej (1), między B (prosto) i C (skręt w lewo) z naprzeciwka pierwszeństwo ma B (2), a C jedzie ostatni (3).',
      legalBasis: '§ 5 i § 21 rozporządzenia w sprawie znaków i sygnałów drogowych',
    ),
    LabIntersectionScenario(
      number: 11,
      id: 'lab_11_d1_cyclist_vs_car_left',
      difficulty: IntersectionLabDifficulty.level2Signs,
      title: 'Rowerzysta prosto na D-1 vs auto skręcające w lewo',
      shortTrapTag: 'D-1 • Rowerzysta',
      priorityHighlightPolyline: <Offset>[Offset(0.05, 0.50), Offset(0.95, 0.50)],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-7']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.cyclist,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _cyclistTeal,
          correctOrder: 1,
          roleHint: 'Zachód • ROWERZYSTA na D-1 prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.left,
          color: _carAmber,
          correctOrder: 2,
          roleHint: 'Wschód • auto na D-1 skręca w lewo',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.right,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • auto na A-7',
        ),
      ],
      legalExplanation:
          'Rowerzysta A i auto B są na drodze z pierwszeństwem D-1. B skręca w lewo, więc ustępuje jadącemu z przeciwka prosto rowerzyście A (1). Następnie skręca B (2), a na końcu wyjeżdża C z podporządkowanej A-7 (3).',
      legalBasis: 'Art. 25 ust. 1 i 3 PoRD',
    ),
    LabIntersectionScenario(
      number: 12,
      id: 'lab_12_d1_ew_4_cars',
      difficulty: IntersectionLabDifficulty.level2Signs,
      title: 'D-1 na osi Wschód-Zachód — 4 pojazdy',
      shortTrapTag: 'D-1 • 4 pojazdy',
      priorityHighlightPolyline: <Offset>[Offset(0.05, 0.50), Offset(0.95, 0.50)],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-7']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-7']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • D-1, prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.left,
          color: _carEmerald,
          correctOrder: 2,
          roleHint: 'Zachód • D-1, w lewo (po A)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.right,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • A-7, skręca w prawo',
        ),
        LabVehicle(
          id: 'D',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.left,
          color: _carViolet,
          correctOrder: 4,
          roleHint: 'Północ • A-7, skręca w lewo (ustępuje C z przeciwka)',
        ),
      ],
      legalExplanation:
          'Najpierw pojazdy na głównej D-1: A jedzie prosto (1), B skręca w lewo (2). Potem podporządkowane: C skręca w prawo (3), dzięki czemu nie przecina drogi nikomu i jedzie przed D skręcającym w lewo z naprzeciwka (4).',
      legalBasis: 'Art. 25 ust. 1 i 3 PoRD',
    ),

    // =========================================================================
    // POZIOM 3 (13–18): Łamane pierwszeństwo (D-1 + T-6a, A-7 + T-6c)
    // =========================================================================
    LabIntersectionScenario(
      number: 13,
      id: 'lab_13_broken_priority_two_on_main',
      difficulty: IntersectionLabDifficulty.level3BrokenPriority,
      title: 'Łamane pierwszeństwo (D-1 + T-6a): 2 pojazdy na głównej',
      shortTrapTag: 'D-1 + T-6a • Prawa ręka',
      priorityHighlightPolyline: <Offset>[
        Offset(0.50, 0.95),
        Offset(0.50, 0.50),
        Offset(0.95, 0.50),
      ],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-7', 'T-6c']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • zjeżdża z głównej (ma B po prawej!)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.left,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • na głównej, po prawej stronie A!',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Północ • podporządkowana (A-7 + T-6c)',
        ),
      ],
      legalExplanation:
          'Między dwoma pojazdami na łamanej drodze głównej (Południe i Wschód) obowiązuje zasada prawej ręki! Pojazd B (Wschód) jest po prawej stronie A (Południe), więc B jedzie pierwszy (1) mimo że skręca w lewo! Potem A (2), a na końcu C z podporządkowanej (3).',
      legalBasis: 'Art. 25 ust. 1 PoRD; § 5 ust. 2 i T-6a/T-6c rozporządzenia',
    ),
    LabIntersectionScenario(
      number: 14,
      id: 'lab_14_broken_priority_four_vehicles',
      difficulty: IntersectionLabDifficulty.level3BrokenPriority,
      title: 'Łamane pierwszeństwo: 2 na głównej + 2 na podporządkowanej',
      shortTrapTag: 'T-6a + T-6c • 4 pojazdy',
      priorityHighlightPolyline: <Offset>[
        Offset(0.50, 0.95),
        Offset(0.50, 0.50),
        Offset(0.95, 0.50),
      ],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-7', 'T-6c']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['A-7', 'T-6c']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.left,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • na głównej (wolna prawa strona)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.right,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • na głównej (ustępuje A z prawej)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Zachód • A-7+T-6c (jest po prawej stronie D!)',
        ),
        LabVehicle(
          id: 'D',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carViolet,
          correctOrder: 4,
          roleHint: 'Północ • A-7+T-6c (ma C po swojej prawej)',
        ),
      ],
      legalExplanation:
          'Podział na dwie grupy! Najpierw droga główna: Wschód (A) jest po prawej stronie Południa (B), więc A(1) → B(2). Następnie obie drogi podporządkowane stosują zasadę prawej ręki między sobą: jadący z Północy (D) ma po prawej stronie wlot Zachód (C), więc C(3) → D(4).',
      legalBasis: 'Art. 25 ust. 1 PoRD; T-6a i T-6c',
    ),
    LabIntersectionScenario(
      number: 15,
      id: 'lab_15_broken_priority_left_turn_main',
      difficulty: IntersectionLabDifficulty.level3BrokenPriority,
      title: 'Łamane pierwszeństwo w lewo (Południe ↔ Zachód)',
      shortTrapTag: 'T-6a w lewo • 4 pojazdy',
      priorityHighlightPolyline: <Offset>[
        Offset(0.50, 0.95),
        Offset(0.50, 0.50),
        Offset(0.05, 0.50),
      ],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-7', 'T-6c']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['A-7', 'T-6c']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carBlue,
          correctOrder: 1,
          roleHint: 'Południe • na głównej (ma B po lewej!)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 2,
          roleHint: 'Zachód • zjeżdża z głównej (ma A po prawej)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 4,
          roleHint: 'Wschód • podporządkowana (ma D z Północy po prawej!)',
        ),
        LabVehicle(
          id: 'D',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carViolet,
          correctOrder: 3,
          roleHint: 'Północ • podporządkowana (wolna prawa po głównej)',
        ),
      ],
      legalExplanation:
          'Na drodze głównej A (Południe) jest po prawej stronie B (Zachód) — więc A(1) przed B(2)! Na podporządkowanych: jadący ze Wschodu C ma po swojej prawej stronie wlot Północ (D), dlatego D(3) jedzie przed C(4)!',
      legalBasis: 'Art. 25 ust. 1 PoRD; § 5 ust. 2 rozporządzenia',
    ),
    LabIntersectionScenario(
      number: 16,
      id: 'lab_16_broken_priority_tram_on_subordinate',
      difficulty: IntersectionLabDifficulty.level3BrokenPriority,
      title: 'Pułapka WORD: Tramwaj na podporządkowanej A-7 + T-6c!',
      shortTrapTag: 'Tramwaj na A-7!',
      hasTramTrackEastWest: true,
      priorityHighlightPolyline: <Offset>[
        Offset(0.50, 0.95),
        Offset(0.50, 0.50),
        Offset(0.95, 0.50),
      ],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['A-7', 'T-6c']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.left,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • auto na głównej D-1 (po prawej B)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.right,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • auto na głównej D-1',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.tram,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _tramRed,
          correctOrder: 3,
          roleHint: 'Zachód • TRAMWAJ na podporządkowanej A-7!',
        ),
      ],
      legalExplanation:
          'Wielka pułapka WORD! Tramwaj NIE ma bezwzględnego pierwszeństwa przed znakami! Skoro tramwaj C wyjeżdża z drogi podporządkowanej (A-7 + T-6c), musi ustąpić obu pojazdom na drodze głównej: najpierw A (1), potem B (2), a dopiero na końcu jedzie tramwaj C (3).',
      legalBasis: 'Art. 5 ust. 1 i art. 25 ust. 2 PoRD (hierarchia znaków nad ogólną regułą)',
    ),
    LabIntersectionScenario(
      number: 17,
      id: 'lab_17_broken_priority_leaving_main_road',
      difficulty: IntersectionLabDifficulty.level3BrokenPriority,
      title: 'Zjazd z drogi łamanej prosto — czy zwalnia pierwszeństwo?',
      shortTrapTag: 'Zjazd z łamanej D-1',
      priorityHighlightPolyline: <Offset>[
        Offset(0.50, 0.05),
        Offset(0.50, 0.50),
        Offset(0.95, 0.50),
      ],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-7', 'T-6c']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Północ • zjeżdża z D-1 prosto (jest po prawej B!)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.right,
          color: _carEmerald,
          correctOrder: 2,
          roleHint: 'Wschód • jedzie główną, ale ma A po prawej!',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • podporządkowana A-7',
        ),
      ],
      legalExplanation:
          'Kierowca A zjeżdżający z drogi głównej (prosto) nadal wjeżdża na skrzyżowanie z drogi z pierwszeństwem! Między A (Północ) i B (Wschód) działa zasada prawej ręki: A jest po prawej stronie B, więc A jedzie pierwszy (1), B drugi (2), a C z podporządkowanej ostatni (3).',
      legalBasis: 'Art. 25 ust. 1 PoRD; § 5 rozporządzenia w sprawie znaków',
    ),
    LabIntersectionScenario(
      number: 18,
      id: 'lab_18_broken_priority_cyclist_main',
      difficulty: IntersectionLabDifficulty.level3BrokenPriority,
      title: 'Łamane pierwszeństwo z rowerzystą na drodze głównej',
      shortTrapTag: 'T-6a • Rowerzysta na D-1',
      priorityHighlightPolyline: <Offset>[
        Offset(0.50, 0.95),
        Offset(0.50, 0.50),
        Offset(0.95, 0.50),
      ],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1', 'T-6a']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['A-7', 'T-6c']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.cyclist,
          approach: LabApproach.east,
          maneuver: LabManeuver.left,
          color: _cyclistTeal,
          correctOrder: 1,
          roleHint: 'Wschód • ROWERZYSTA na głównej D-1',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • auto na głównej (ustępuje A z prawej)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 3,
          roleHint: 'Zachód • auto na A-7 + T-6c',
        ),
      ],
      legalExplanation:
          'Rowerzysta A znajduje się na łamanej drodze głównej D-1 i jest po prawej stronie pojazdu B. Jedzie pierwszy (1), po nim B (2), a C z podporządkowanej A-7 rusza jako ostatni (3).',
      legalBasis: 'Art. 25 ust. 1 PoRD',
    ),

    // =========================================================================
    // POZIOM 4 (19–24): Sygnalizacja S-1, S-2, S-3 + pułapka znaków
    // =========================================================================
    LabIntersectionScenario(
      number: 19,
      id: 'lab_19_s1_overrides_signs_trap',
      difficulty: IntersectionLabDifficulty.level4TrafficLights,
      title: 'Pułapka WORD: Zielone S-1 + znak A-7 na słupie!',
      shortTrapTag: 'S-1 unieważnia A-7!',
      controls: <LabApproachControl>[
        LabApproachControl(
          approach: LabApproach.south,
          signCodes: <String>['A-7'],
          signal: LabSignalAspect.green,
        ),
        LabApproachControl(
          approach: LabApproach.north,
          signCodes: <String>['A-7'],
          signal: LabSignalAspect.green,
        ),
        LabApproachControl(
          approach: LabApproach.east,
          signCodes: <String>['D-1'],
          signal: LabSignalAspect.red,
        ),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Północ • S-1 ZIELONE (mimo A-7!), jedzie prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • S-1 ZIELONE, skręca w lewo (po A)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Wschód • S-1 CZERWONE (mimo D-1 stoi!)',
        ),
      ],
      legalExplanation:
          'Największa pułapka na egzaminie państwowym! Gdy sygnalizacja świetlna działa, znaki pierwszeństwa (D-1, A-7, B-20) NIE OBOWIĄZUJĄ! Pojazdy A i B mają zielone światło: A jedzie prosto (1), B skręca w lewo (2), a C na czerwonym czeka (3), mimo że ma znak D-1.',
      legalBasis: 'Art. 5 ust. 1 PoRD (hierarchia: policjant > sygnalizacja > znaki > reguły)',
    ),
    LabIntersectionScenario(
      number: 20,
      id: 'lab_20_s2_conditional_right_arrow',
      difficulty: IntersectionLabDifficulty.level4TrafficLights,
      title: 'Warunkowa zielona strzałka S-2 w prawo',
      shortTrapTag: 'S-2 strzałka warunkowa',
      controls: <LabApproachControl>[
        LabApproachControl(
          approach: LabApproach.west,
          signal: LabSignalAspect.green,
        ),
        LabApproachControl(
          approach: LabApproach.east,
          signal: LabSignalAspect.green,
        ),
        LabApproachControl(
          approach: LabApproach.south,
          signal: LabSignalAspect.redWithGreenArrowRight,
        ),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 1,
          roleHint: 'Zachód • S-1 ZIELONE prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.left,
          color: _carAmber,
          correctOrder: 2,
          roleHint: 'Wschód • S-1 ZIELONE w lewo (po A)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.right,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • S-2 czerwone + zielona strzałka w prawo',
        ),
      ],
      legalExplanation:
          'Sygnał S-2 (zielona strzałka przy czerwonym świetle) nakazuje zatrzymać się przed sygnalizatorem i ustąpić pierwszeństwa WSZYSTKIM uczestnikom ruchu mającym zielone światło! Zatem A(1) → B(2) → dopiero warunkowo C(3).',
      legalBasis: '§ 96 rozporządzenia w sprawie znaków i sygnałów drogowych',
    ),
    LabIntersectionScenario(
      number: 21,
      id: 'lab_21_s3_collision_free_vs_s2',
      difficulty: IntersectionLabDifficulty.level4TrafficLights,
      title: 'Sygnalizator kierunkowy S-3 w lewo vs strzałka S-2',
      shortTrapTag: 'S-3 bezkolizyjny vs S-2',
      controls: <LabApproachControl>[
        LabApproachControl(
          approach: LabApproach.south,
          signal: LabSignalAspect.greenArrowLeft,
        ),
        LabApproachControl(
          approach: LabApproach.north,
          signal: LabSignalAspect.red,
        ),
        LabApproachControl(
          approach: LabApproach.west,
          signal: LabSignalAspect.redWithGreenArrowRight,
        ),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carBlue,
          correctOrder: 1,
          roleHint: 'Południe • S-3 kierunkowy w lewo (bezkolizyjny!)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.right,
          color: _carEmerald,
          correctOrder: 2,
          roleHint: 'Zachód • S-2 warunkowa strzałka w prawo',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 3,
          roleHint: 'Północ • S-1 CZERWONE (czeka na zmianę)',
        ),
      ],
      legalExplanation:
          'Sygnalizator S-3 (strzałka w lewo) zapewnia przejazd bezkolizyjny z ruchem z naprzeciwka (C stoi na czerwonym). B na warunkowej strzałce S-2 musi ustąpić pojazdowi A. Kolejność: A(1) → B(2) → C(3).',
      legalBasis: '§ 97 rozporządzenia w sprawie znaków i sygnałów drogowych',
    ),
    LabIntersectionScenario(
      number: 22,
      id: 'lab_22_s1_tram_straight_vs_car_left',
      difficulty: IntersectionLabDifficulty.level4TrafficLights,
      title: 'Sygnalizacja S-1: Tramwaj i dwa auta na zielonym',
      shortTrapTag: 'S-1 • Tramwaj + 2 auta',
      hasTramTrackNorthSouth: true,
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.north, signal: LabSignalAspect.green),
        LabApproachControl(approach: LabApproach.south, signal: LabSignalAspect.green),
        LabApproachControl(approach: LabApproach.east, signal: LabSignalAspect.red),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.tram,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _tramRed,
          correctOrder: 1,
          roleHint: 'Północ • TRAMWAJ na S-1 zielonym jedzie prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • auto na S-1 zielonym skręca w lewo',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 3,
          roleHint: 'Wschód • S-1 CZERWONE (czeka)',
        ),
      ],
      legalExplanation:
          'Na zielonym świetle S-1 tramwaj A jedzie prosto jako pierwszy (1), auto B skręcające w lewo z naprzeciwka ustępuje mu i jedzie drugie (2), a C na czerwonym świetle rusza jako ostatnie po zmianie fazy (3).',
      legalBasis: 'Art. 25 ust. 1 i 3 PoRD; § 95 rozporządzenia',
    ),
    LabIntersectionScenario(
      number: 23,
      id: 'lab_23_s1_cyclist_vs_turning_car',
      difficulty: IntersectionLabDifficulty.level4TrafficLights,
      title: 'Zielone S-1: Rowerzysta prosto vs auto skręcające w prawo',
      shortTrapTag: 'S-1 • Rowerzysta przy skręcie',
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signal: LabSignalAspect.green),
        LabApproachControl(approach: LabApproach.east, signal: LabSignalAspect.red),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.cyclist,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _cyclistTeal,
          correctOrder: 1,
          roleHint: 'Południe • ROWERZYSTA jedzie prosto na zielonym',
          customPath: <Offset>[Offset(0.635, 0.85), Offset(0.635, 0.10)],
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.right,
          color: _carBlue,
          correctOrder: 2,
          roleHint: 'Południe • auto skręca w prawo (przecina tor rowerzysty!)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 3,
          roleHint: 'Wschód • S-1 CZERWONE (czeka)',
        ),
      ],
      legalExplanation:
          'Kierujący pojazdem skręcający w drogę poprzeczną na zielonym świetle ma obowiązek ustąpić pierwszeństwa rowerzyście jadącemu na wprost po jezdni, pasie ruchu dla rowerów lub przejeździe! A(1) → B(2) → C(3).',
      legalBasis: 'Art. 27 ust. 1a ustawy Prawo o ruchu drogowym',
    ),
    LabIntersectionScenario(
      number: 24,
      id: 'lab_24_flashing_yellow_signs_active',
      difficulty: IntersectionLabDifficulty.level4TrafficLights,
      title: 'Migające żółte światło — wracają znaki D-1 i A-7!',
      shortTrapTag: 'Żółte migające → znaki!',
      priorityHighlightPolyline: <Offset>[Offset(0.05, 0.50), Offset(0.95, 0.50)],
      controls: <LabApproachControl>[
        LabApproachControl(
          approach: LabApproach.east,
          signCodes: <String>['D-1'],
          signal: LabSignalAspect.flashingYellow,
        ),
        LabApproachControl(
          approach: LabApproach.west,
          signCodes: <String>['D-1'],
          signal: LabSignalAspect.flashingYellow,
        ),
        LabApproachControl(
          approach: LabApproach.south,
          signCodes: <String>['A-7'],
          signal: LabSignalAspect.flashingYellow,
        ),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • D-1 (żółte migające), prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.left,
          color: _carEmerald,
          correctOrder: 2,
          roleHint: 'Zachód • D-1 (żółte migające), w lewo',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • A-7 (żółte migające)',
        ),
      ],
      legalExplanation:
          'Gdy sygnalizator nadaje sygnał żółty migający (awaria / tryb nocny), sygnalizacja jest wyłączona z kierowania ruchem i znów obowiązują znaki drogowe! Dlatego na D-1 jedzie A(1), potem B(2), a C z A-7 ustępuje (3).',
      legalBasis: 'Art. 5 ust. 1 PoRD; § 95 ust. 2 rozporządzenia',
    ),

    // =========================================================================
    // POZIOM 5 (25–30): Policjant, pojazd uprzywilejowany, rondo C-12 + A-7
    // =========================================================================
    LabIntersectionScenario(
      number: 25,
      id: 'lab_25_police_overrides_red_and_a7',
      difficulty: IntersectionLabDifficulty.level5Special,
      title: 'Policjant stoi bokiem do Wschodu i Zachodu (mimo czerwonego!)',
      shortTrapTag: 'Policjant > Sygnalizacja',
      policePose: LabPolicePose.allowEastWest,
      controls: <LabApproachControl>[
        LabApproachControl(
          approach: LabApproach.east,
          signCodes: <String>['A-7'],
          signal: LabSignalAspect.red,
        ),
        LabApproachControl(
          approach: LabApproach.west,
          signCodes: <String>['A-7'],
          signal: LabSignalAspect.red,
        ),
        LabApproachControl(
          approach: LabApproach.south,
          signCodes: <String>['D-1'],
          signal: LabSignalAspect.green,
        ),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 1,
          roleHint: 'Wschód • policjant stoi BOKIEM (jedzie mimo czerwonego!)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.left,
          color: _carEmerald,
          correctOrder: 2,
          roleHint: 'Zachód • policjant BOKIEM, skręca w lewo (po A)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • policjant stoi PRZODEM (STÓJ mimo zielonego!)',
        ),
      ],
      legalExplanation:
          'Polecenia osoby kierującej ruchem (policjanta) mają najwyższą ważność — unieważniają zarówno sygnalizację świetlną, jak i znaki! Policjant stoi bokiem do A i B (zezwolenie na wjazd: A prosto 1, B w lewo 2), a przodem do C (bezwzględny zakaz wjazdu mimo zielonego i D-1!).',
      legalBasis: 'Art. 5 ust. 1 PoRD; § 108 rozporządzenia w sprawie znaków i sygnałów',
    ),
    LabIntersectionScenario(
      number: 26,
      id: 'lab_26_police_north_south_open',
      difficulty: IntersectionLabDifficulty.level5Special,
      title: 'Policjant bokiem do osi Północ-Południe + 4 pojazdy',
      shortTrapTag: 'Policjant • 4 pojazdy',
      policePose: LabPolicePose.allowNorthSouth,
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['A-7']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['A-7']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['D-1']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 1,
          roleHint: 'Południe • policjant BOKIEM, prosto',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.left,
          color: _carAmber,
          correctOrder: 2,
          roleHint: 'Północ • policjant BOKIEM, w lewo (ustępuje A)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Wschód • policjant PRZODEM (czeka na zmianę)',
        ),
        LabVehicle(
          id: 'D',
          type: LabVehicleType.car,
          approach: LabApproach.west,
          maneuver: LabManeuver.left,
          color: _carViolet,
          correctOrder: 4,
          roleHint: 'Zachód • policjant TYŁEM (czeka, a po zmianie ustępuje C)',
        ),
      ],
      legalExplanation:
          'Otwarta jest oś Północ-Południe: A jedzie prosto (1), B skręca w lewo (2). Pojazdy C i D stoją przed zamkniętym kierunkiem; po zmianie postawy policjanta C jadący prosto jedzie przed skręcającym w lewo D (3 → 4).',
      legalBasis: 'Art. 5 ust. 1 PoRD; § 108 rozporządzenia',
    ),
    LabIntersectionScenario(
      number: 27,
      id: 'lab_27_emergency_vehicle_on_b20',
      difficulty: IntersectionLabDifficulty.level5Special,
      title: 'Pojazd uprzywilejowany na sygnale wyjeżdża z B-20 (STOP)!',
      shortTrapTag: 'Uprzywilejowany na B-20',
      priorityHighlightPolyline: <Offset>[Offset(0.50, 0.05), Offset(0.50, 0.95)],
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.north, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['D-1']),
        LabApproachControl(approach: LabApproach.west, signCodes: <String>['B-20']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.emergency,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _emergencyWhiteBlue,
          correctOrder: 1,
          roleHint: 'Zachód • KARETKA na sygnałach (jedzie pierwsza!)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 2,
          roleHint: 'Północ • D-1, prosto (ustępuje karetce)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Południe • D-1, w lewo (po karetce i B)',
        ),
      ],
      legalExplanation:
          'Wszyscy uczestnicy ruchu mają obowiązek ułatwić przejazd pojazdowi uprzywilejowanemu wysyłającemu sygnały świetlne i dźwiękowe (art. 9 PoRD). Karetka (A) jedzie pierwsza nawet z podporządkowanej B-20! Potem na D-1: B(2) → C(3).',
      legalBasis: 'Art. 9 oraz art. 53 ustawy Prawo o ruchu drogowym',
    ),
    LabIntersectionScenario(
      number: 28,
      id: 'lab_28_roundabout_tram_entering',
      difficulty: IntersectionLabDifficulty.level5Special,
      title: 'Rondo C-12 + A-7: Tramwaj WJEŻDŻAJĄCY na rondo!',
      shortTrapTag: 'Rondo • Tramwaj wjeżdża',
      isRoundabout: true,
      hasTramTrackNorthSouth: true,
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['C-12', 'A-7']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['C-12', 'A-7']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.right,
          color: _carBlue,
          correctOrder: 1,
          alreadyOnRoundabout: true,
          roleHint: 'Auto A • JUŻ NA RONDZIE (na obwiedni)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.tram,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _tramRed,
          correctOrder: 2,
          roleHint: 'Południe • TRAMWAJ przed znakiem A-7 (wjeżdża na rondo)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Wschód • auto przed A-7 (ustępuje A i tramwajowi B)',
        ),
      ],
      legalExplanation:
          'Bardzo częste pytanie WORD! Tramwaj B wjeżdżający na rondo oznaczone znakami C-12 + A-7 musi ustąpić pierwszeństwa pojazdowi A, który już znajduje się na rondzie! Dopiero po A(1) wjeżdża tramwaj B(2), a na końcu auto C z wlotu Wschód (3).',
      legalBasis: '§ 5 ust. 5 i § 36 rozporządzenia w sprawie znaków i sygnałów',
    ),
    LabIntersectionScenario(
      number: 29,
      id: 'lab_29_roundabout_tram_exiting',
      difficulty: IntersectionLabDifficulty.level5Special,
      title: 'Rondo C-12 + A-7: Tramwaj ZJEŻDŻAJĄCY z ronda!',
      shortTrapTag: 'Rondo • Tramwaj zjeżdża',
      isRoundabout: true,
      hasTramTrackEastWest: true,
      controls: <LabApproachControl>[
        LabApproachControl(approach: LabApproach.south, signCodes: <String>['C-12', 'A-7']),
        LabApproachControl(approach: LabApproach.east, signCodes: <String>['C-12', 'A-7']),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.tram,
          approach: LabApproach.west,
          maneuver: LabManeuver.straight,
          color: _tramRed,
          correctOrder: 1,
          alreadyOnRoundabout: true,
          roleHint: 'TRAMWAJ A • na rondzie, ZJEŻDŻA z ronda',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 2,
          alreadyOnRoundabout: true,
          customPath: <Offset>[
            Offset(0.56, 0.68),
            Offset(0.68, 0.56),
            Offset(0.68, 0.44),
            Offset(0.56, 0.10),
          ],
          roleHint: 'Auto B • na rondzie, jedzie obwiednią (przecina tory!)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carEmerald,
          correctOrder: 3,
          roleHint: 'Wschód • auto przed A-7 (wjeżdża po przejeździe A i B)',
        ),
      ],
      legalExplanation:
          'Kiedy tramwaj jest JUŻ na rondzie i z niego zjeżdża (przecinając pas samochodowy obwiedni), ma pierwszeństwo przed autem B jadącym obwiednią ronda! Kolejność: Tramwaj A(1) → Auto B na obwiedni(2) → Auto C wjeżdżające z A-7(3).',
      legalBasis: 'Art. 25 ust. 2 PoRD oraz § 36 rozporządzenia w sprawie znaków',
    ),
    LabIntersectionScenario(
      number: 30,
      id: 'lab_30_final_police_emergency_combo',
      difficulty: IntersectionLabDifficulty.level5Special,
      title: 'Finał WORD: Policjant + Karetka na sygnale + 2 auta',
      shortTrapTag: 'Finał • Policjant & Karetka',
      policePose: LabPolicePose.allowEastWest,
      controls: <LabApproachControl>[
        LabApproachControl(
          approach: LabApproach.east,
          signCodes: <String>['A-7'],
          signal: LabSignalAspect.red,
        ),
        LabApproachControl(
          approach: LabApproach.west,
          signCodes: <String>['A-7'],
          signal: LabSignalAspect.red,
        ),
        LabApproachControl(
          approach: LabApproach.south,
          signCodes: <String>['D-1'],
          signal: LabSignalAspect.green,
        ),
        LabApproachControl(
          approach: LabApproach.north,
          signCodes: <String>['D-1'],
          signal: LabSignalAspect.green,
        ),
      ],
      vehicles: <LabVehicle>[
        LabVehicle(
          id: 'A',
          type: LabVehicleType.emergency,
          approach: LabApproach.west,
          maneuver: LabManeuver.left,
          color: _emergencyWhiteBlue,
          correctOrder: 1,
          roleHint: 'Zachód • KARETKA na sygnałach (policjant stoi bokiem)',
        ),
        LabVehicle(
          id: 'B',
          type: LabVehicleType.car,
          approach: LabApproach.east,
          maneuver: LabManeuver.straight,
          color: _carAmber,
          correctOrder: 2,
          roleHint: 'Wschód • auto (policjant stoi bokiem, ustępuje karetce)',
        ),
        LabVehicle(
          id: 'C',
          type: LabVehicleType.car,
          approach: LabApproach.north,
          maneuver: LabManeuver.straight,
          color: _carBlue,
          correctOrder: 3,
          roleHint: 'Północ • policjant przodem (czeka na otwarcie, jedzie prosto)',
        ),
        LabVehicle(
          id: 'D',
          type: LabVehicleType.car,
          approach: LabApproach.south,
          maneuver: LabManeuver.left,
          color: _carViolet,
          correctOrder: 4,
          roleHint: 'Południe • policjant tyłem (po otwarciu ustępuje C z przeciwka)',
        ),
      ],
      legalExplanation:
          'Finałowa sytuacja egzaminacyjna! Policjant otwiera oś Wschód-Zachód mimo czerwonego światła: najpierw jedzie karetka na sygnale A(1), potem auto B(2). Kierunki Północ i Południe muszą stać (mimo zielonego i D-1!), a po zmianie sygnału policjanta C jadący prosto (3) jedzie przed skręcającym w lewo D (4).',
      legalBasis: 'Art. 5 ust. 1 i art. 9 PoRD; § 108 rozporządzenia',
    ),
  ];
}
