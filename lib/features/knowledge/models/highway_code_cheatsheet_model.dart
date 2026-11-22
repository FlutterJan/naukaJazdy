import 'package:flutter/material.dart';

/// Profil pojazdu w interaktywnej tabeli limitów prędkości (Art. 20 PoRD 2026).
enum SpeedVehicleProfile {
  passengerCarB(
    labelPl: 'Samochód osobowy, motocykl, ciężarowy do 3,5 t',
    shortLabelPl: 'Kat. B / A (≤ 3,5 t)',
    legalNotePl:
        'Dotyczy samochodów osobowych, motocykli oraz samochodów ciężarowych o DMC do 3,5 t bez przyczepy (Art. 20 ust. 1–1a PoRD).',
    icon: Icons.directions_car_rounded,
  ),
  withTrailer(
    labelPl: 'Zespół pojazdów z przyczepą',
    shortLabelPl: 'Z przyczepą',
    legalNotePl:
        'Zespół pojazdów (np. auto osobowe z przyczepą): poza obszarem zabudowanym na jednojezdniowej max 70 km/h, na pozostałych drogach max 80 km/h (Art. 20 ust. 3 pkt 1 PoRD).',
    icon: Icons.rv_hookup_rounded,
  ),
  truckC(
    labelPl: 'Samochód ciężarowy > 3,5 t i autobus',
    shortLabelPl: 'Ciężarowy > 3,5 t / Autobus',
    legalNotePl:
        'Samochód ciężarowy o DMC powyżej 3,5 t oraz standardowy autobus (Art. 20 ust. 3 pkt 2 PoRD): 70 km/h na jednojezdniowej, 80 km/h na dwujezdniowej, S i A.',
    icon: Icons.local_shipping_rounded,
  ),
  busD(
    labelPl: 'Autobus (Kat. D) — standard i 100 km/h',
    shortLabelPl: 'Autobus (Kat. D)',
    legalNotePl:
        'Standardowy autobus: 70 / 80 km/h. Autobus spełniający dodatkowe warunki techniczne (Art. 20 ust. 4 PoRD) na S i A może jechać 100 km/h.',
    icon: Icons.directions_bus_rounded,
  ),
  bus100(
    labelPl: 'Autobus spełniający dodatkowe warunki techniczne',
    shortLabelPl: 'Autobus 100 km/h',
    legalNotePl:
        'Autobus z wpisem „100” w dowodzie rejestracyjnym (Art. 20 ust. 4 PoRD): na autostradzie i drodze ekspresowej do 100 km/h, na zwykłej jednojezdniowej 70 km/h.',
    icon: Icons.airport_shuttle_rounded,
  ),
  tractorT(
    labelPl: 'Ciągnik rolniczy (Kat. T)',
    shortLabelPl: 'Ciągnik (30 km/h)',
    legalNotePl:
        'Ciągnik rolniczy (również z przyczepą): maksymalnie 30 km/h w obszarze zabudowanym i poza nim (Art. 20 ust. 6 pkt 1 PoRD). Zakaz wjazdu na S i A!',
    icon: Icons.agriculture_rounded,
  ),
  slowMovingVehicle(
    labelPl: 'Pojazd wolnobieżny',
    shortLabelPl: 'Wolnobieżny (25 km/h)',
    legalNotePl:
        'Pojazd silnikowy, którego konstrukcja ogranicza prędkość jazdy do 25 km/h (z wyłączeniem ciągnika rolniczego, Art. 2 pkt 34 PoRD). W strefie zamieszkania max 20 km/h.',
    icon: Icons.construction_rounded,
  ),
  electricScooterUto(
    labelPl: 'Hulajnoga elektryczna i UTO',
    shortLabelPl: 'Hulajnoga / UTO (20 km/h)',
    legalNotePl:
        'Hulajnoga elektryczna i urządzenie transportu osobistego (Art. 20 ust. 6 pkt 4 PoRD): maksymalnie 20 km/h na drodze dla rowerów i jezdni (gdy limit ≤ 30 km/h); na chodniku z prędkością pieszego.',
    icon: Icons.electric_scooter_rounded,
  );

  final String labelPl;
  final String shortLabelPl;
  final String legalNotePl;
  final IconData icon;

  const SpeedVehicleProfile({
    required this.labelPl,
    required this.shortLabelPl,
    required this.legalNotePl,
    required this.icon,
  });
}

/// Wiersz limitu prędkości dla konkretnego rodzaju drogi i profilu pojazdu.
@immutable
class RoadSpeedLimitEntry {
  final String roadTypePl;
  final String roadSubtitlePl;
  final int speedLimitKmh;
  final int? specialTechLimitKmh;
  final bool isWarningTrap;

  const RoadSpeedLimitEntry({
    required this.roadTypePl,
    required this.roadSubtitlePl,
    required this.speedLimitKmh,
    this.specialTechLimitKmh,
    this.isWarningTrap = false,
  });

  String get formattedLimit => specialTechLimitKmh != null
      ? '$speedLimitKmh km/h ($specialTechLimitKmh*)'
      : '$speedLimitKmh km/h';
}

/// Zwraca ustawowe limity prędkości w Polsce dla wybranego profilu pojazdu.
List<RoadSpeedLimitEntry> speedLimitsForProfile(SpeedVehicleProfile profile) {
  return switch (profile) {
    SpeedVehicleProfile.passengerCarB => const <RoadSpeedLimitEntry>[
        RoadSpeedLimitEntry(
          roadTypePl: 'Strefa zamieszkania (D-40)',
          roadSubtitlePl: 'Bezwzględne pierwszeństwo pieszych na całej szerokości',
          speedLimitKmh: 20,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Obszar zabudowany (D-42)',
          roadSubtitlePl: 'Jednolity limit przez całą dobę (dzień i noc)',
          speedLimitKmh: 50,
          isWarningTrap: true,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga jednojezdniowa dwukierunkowa',
          roadSubtitlePl: 'Poza obszarem zabudowanym',
          speedLimitKmh: 90,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga dwujezdniowa (min. 2 pasy)',
          roadSubtitlePl: 'Co najmniej 2 pasy przeznaczone dla każdego kierunku',
          speedLimitKmh: 100,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga ekspresowa jednojezdniowa',
          roadSubtitlePl: 'Oznaczona znakiem D-7 (jedna jezdnia)',
          speedLimitKmh: 100,
          isWarningTrap: true,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga ekspresowa dwujezdniowa',
          roadSubtitlePl: 'Oznaczona znakiem D-7 (dwie jezdnie)',
          speedLimitKmh: 120,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Autostrada (D-9)',
          roadSubtitlePl: 'Najwyższy limit ustawowy w Polsce',
          speedLimitKmh: 140,
        ),
      ],
    SpeedVehicleProfile.withTrailer => const <RoadSpeedLimitEntry>[
        RoadSpeedLimitEntry(
          roadTypePl: 'Strefa zamieszkania (D-40)',
          roadSubtitlePl: 'Zespół pojazdów w strefie zamieszkania',
          speedLimitKmh: 20,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Obszar zabudowany (D-42)',
          roadSubtitlePl: 'Obowiązuje przez całą dobę',
          speedLimitKmh: 50,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga jednojezdniowa dwukierunkowa',
          roadSubtitlePl: 'Pułapka WORD: 70 km/h (nie 80 km/h!)',
          speedLimitKmh: 70,
          isWarningTrap: true,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga dwujezdniowa (min. 2 pasy)',
          roadSubtitlePl: 'Poza obszarem zabudowanym',
          speedLimitKmh: 80,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga ekspresowa (1- i 2-jezdniowa)',
          roadSubtitlePl: 'Dla zespołu pojazdów obowiązuje jednolity limit',
          speedLimitKmh: 80,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Autostrada (D-9)',
          roadSubtitlePl: 'Z przyczepą maksymalnie 80 km/h',
          speedLimitKmh: 80,
        ),
      ],
    SpeedVehicleProfile.truckC => const <RoadSpeedLimitEntry>[
        RoadSpeedLimitEntry(
          roadTypePl: 'Strefa zamieszkania (D-40)',
          roadSubtitlePl: 'Pieszy ma bezwzględne pierwszeństwo',
          speedLimitKmh: 20,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Obszar zabudowany (D-42)',
          roadSubtitlePl: 'Całą dobę bez zmian nocnych',
          speedLimitKmh: 50,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga jednojezdniowa dwukierunkowa',
          roadSubtitlePl: 'Pojazd ciężarowy o DMC > 3,5 t',
          speedLimitKmh: 70,
          isWarningTrap: true,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga dwujezdniowa (min. 2 pasy)',
          roadSubtitlePl: 'Co najmniej 2 pasy w każdym kierunku',
          speedLimitKmh: 80,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga ekspresowa (1- i 2-jezdniowa)',
          roadSubtitlePl: 'Pojazd ciężarowy > 3,5 t',
          speedLimitKmh: 80,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Autostrada (D-9)',
          roadSubtitlePl: 'Pojazd ciężarowy > 3,5 t',
          speedLimitKmh: 80,
        ),
      ],
    SpeedVehicleProfile.busD => const <RoadSpeedLimitEntry>[
        RoadSpeedLimitEntry(
          roadTypePl: 'Strefa zamieszkania (D-40)',
          roadSubtitlePl: 'Obowiązuje wszystkich kierujących',
          speedLimitKmh: 20,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Obszar zabudowany (D-42)',
          roadSubtitlePl: 'Ułatwiaj autobusom wyjazd z zatok (Art. 18)',
          speedLimitKmh: 50,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga jednojezdniowa dwukierunkowa',
          roadSubtitlePl: 'Każdy autobus poza obszarem zabudowanym',
          speedLimitKmh: 70,
          isWarningTrap: true,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga dwujezdniowa (min. 2 pasy)',
          roadSubtitlePl: 'Zwykła droga dwujezdniowa',
          speedLimitKmh: 80,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga ekspresowa (1- i 2-jezdniowa)',
          roadSubtitlePl: '*100 km/h autobus z dodatkowymi warunkami tech.',
          speedLimitKmh: 80,
          specialTechLimitKmh: 100,
          isWarningTrap: true,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Autostrada (D-9)',
          roadSubtitlePl: '*100 km/h autobus z wpisem „100” w dowodzie',
          speedLimitKmh: 80,
          specialTechLimitKmh: 100,
          isWarningTrap: true,
        ),
      ],
    SpeedVehicleProfile.bus100 => const <RoadSpeedLimitEntry>[
        RoadSpeedLimitEntry(
          roadTypePl: 'Strefa zamieszkania (D-40)',
          roadSubtitlePl: 'Obowiązuje wszystkich kierujących',
          speedLimitKmh: 20,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Obszar zabudowany (D-42)',
          roadSubtitlePl: 'Jednolity limit przez całą dobę',
          speedLimitKmh: 50,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga jednojezdniowa dwukierunkowa',
          roadSubtitlePl: 'Poza obszarem zabudowanym',
          speedLimitKmh: 70,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga dwujezdniowa (min. 2 pasy)',
          roadSubtitlePl: 'Zwykła droga dwujezdniowa',
          speedLimitKmh: 80,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga ekspresowa (1- i 2-jezdniowa)',
          roadSubtitlePl: 'Autobus spełniający dodatkowe warunki techniczne (Art. 20 ust. 4)',
          speedLimitKmh: 100,
          isWarningTrap: true,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Autostrada (D-9)',
          roadSubtitlePl: 'Autobus z wpisem „100” w dowodzie rejestracyjnym',
          speedLimitKmh: 100,
          isWarningTrap: true,
        ),
      ],
    SpeedVehicleProfile.tractorT => const <RoadSpeedLimitEntry>[
        RoadSpeedLimitEntry(
          roadTypePl: 'Strefa zamieszkania (D-40)',
          roadSubtitlePl: 'Bezwzględne pierwszeństwo pieszych',
          speedLimitKmh: 20,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Obszar zabudowany (D-42)',
          roadSubtitlePl: 'Ciągnik rolniczy (również z przyczepą)',
          speedLimitKmh: 30,
          isWarningTrap: true,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Poza obszarem zabudowanym (zwykła droga)',
          roadSubtitlePl: 'Zakaz wjazdu na drogi ekspresowe (D-7) i autostrady (D-9)',
          speedLimitKmh: 30,
          isWarningTrap: true,
        ),
      ],
    SpeedVehicleProfile.slowMovingVehicle => const <RoadSpeedLimitEntry>[
        RoadSpeedLimitEntry(
          roadTypePl: 'Strefa zamieszkania (D-40)',
          roadSubtitlePl: 'Bezwzględne pierwszeństwo pieszych',
          speedLimitKmh: 20,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Obszar zabudowany i poza nim',
          roadSubtitlePl: 'Konstrukcyjne ograniczenie prędkości (Art. 2 pkt 34 PoRD); zakaz wjazdu na S i A',
          speedLimitKmh: 25,
          isWarningTrap: true,
        ),
      ],
    SpeedVehicleProfile.electricScooterUto => const <RoadSpeedLimitEntry>[
        RoadSpeedLimitEntry(
          roadTypePl: 'Strefa zamieszkania (D-40)',
          roadSubtitlePl: 'Bezwzględne pierwszeństwo pieszych',
          speedLimitKmh: 20,
        ),
        RoadSpeedLimitEntry(
          roadTypePl: 'Droga dla rowerów / pas dla rowerów / jezdnia (limit ≤ 30 km/h)',
          roadSubtitlePl: 'Ustawowy limit prędkości dla hulajnogi elektrycznej i UTO',
          speedLimitKmh: 20,
          isWarningTrap: true,
        ),
      ],
  };
}

/// Oblicza ustawowy minimalny odstęp na autostradzie (A) i drodze ekspresowej (S)
/// w metrach: połowa wartości prędkości w km/h (Art. 19 ust. 3a PoRD).
double calculateSafeFollowingDistanceMeters(int speedKmh) {
  if (speedKmh <= 0) return 0;
  return speedKmh / 2.0;
}

/// Prędkość pojazdu przeliczona na metry na sekundę (`v / 3.6`).
double calculateMetersPerSecond(int speedKmh) {
  if (speedKmh <= 0) return 0;
  return speedKmh / 3.6;
}

/// Kategoria karty wymiarów, mas i terminów.
@immutable
class CheatsheetMetricFact {
  final String categoryLabel;
  final String valueHighlight;
  final String title;
  final String description;
  final bool isWordTrap;

  const CheatsheetMetricFact({
    required this.categoryLabel,
    required this.valueHighlight,
    required this.title,
    required this.description,
    this.isWordTrap = false,
  });
}

/// Zestaw kluczowych liczb na egzamin WORD: masy, badania 3-2-1, opony i parkowanie.
const List<CheatsheetMetricFact> wordKeyDimensionsAndDates =
    <CheatsheetMetricFact>[
  CheatsheetMetricFact(
    categoryLabel: 'Masy (Kat. B)',
    valueHighlight: '3,5 t',
    title: 'Maksymalna DMC pojazdu na kategorię B',
    description:
        'Z przyczepą lekką (do 750 kg) dopuszczalna masa zespołu wzrasta do 4,25 t. '
        'Przy cięższej przyczepie suma DMC nie może przekroczyć 3,5 t (lub 4,25 t z kodem B96).',
    isWordTrap: true,
  ),
  CheatsheetMetricFact(
    categoryLabel: 'Badania techniczne',
    valueHighlight: '3 - 2 - 1',
    title: 'Terminy przeglądów nowego auta (osobowe do 3,5 t)',
    description:
        'Pierwsze badanie przed upływem 3 lat od 1. rejestracji, kolejne przed upływem '
        '2 lat, a następne już co 1 rok. Wyjątek: auto z instalacją LPG, TAXI lub nauka jazdy -> co 1 rok!',
    isWordTrap: true,
  ),
  CheatsheetMetricFact(
    categoryLabel: 'Ogumienie',
    valueHighlight: '1,6 mm',
    title: 'Minimalna dopuszczalna głębokość rzeźby bieżnika',
    description:
        'Jeśli na oponie umieszczono wskaźniki zużycia (TWI), bieżnik nie może spaść poniżej TWI '
        '(lub 1,6 mm w rowkach głównych). Zimą eksperci zalecają min. 4 mm.',
  ),
  CheatsheetMetricFact(
    categoryLabel: 'Parkowanie (Art. 49)',
    valueHighlight: '10 m',
    title: 'Odstęp od przejścia dla pieszych, przejazdu rowerowego i skrzyżowania',
    description:
        'Zabrania się zatrzymania na skrzyżowaniu/przejściu/przejeździe kolejowym oraz bliżej '
        'niż 10 m przed i za nimi. Na drodze dwukierunkowej o 1 pasie ruchu (oraz jednokierunkowej) '
        'zakaz dotyczy tylko odcinka 10 m PRZED przejściem/przejazdem — za nimi zatrzymanie jest dozwolone!',
    isWordTrap: true,
  ),
  CheatsheetMetricFact(
    categoryLabel: 'Parkowanie (Art. 49)',
    valueHighlight: '15 m',
    title: 'Odstęp od słupka lub tablicy znaku przystanku (D-15/D-16/D-17)',
    description:
        'Zabrania się zatrzymywania w odległości mniejszej niż 15 m od tabliczki przystanku '
        '(przed i za nią), a przy zatoce lub linii P-17 — na całej jej długości.',
    isWordTrap: true,
  ),
  CheatsheetMetricFact(
    categoryLabel: 'Chodnik / Jezdnia',
    valueHighlight: '1,5 m / 3 m',
    title: 'Wolna szerokość dla pieszych na chodniku oraz pasa przejazdu',
    description:
        'Parkując kołami na chodniku (pojazd <= 2,5 t DMC) zostaw minimum 1,5 m dla pieszych. '
        'Przy linii ciągłej na jezdni musi zostać minimum 3 m wolnego pasa przejazdu.',
  ),
  CheatsheetMetricFact(
    categoryLabel: 'Wyprzedzanie',
    valueHighlight: '1,0 m',
    title: 'Minimalny odstęp przy wyprzedzaniu roweru, hulajnogi i pieszych',
    description:
        'Wyprzedzając rowerzystę, UTO, hulajnogę elektryczną lub kolumnę pieszych zawsze '
        'zachowaj odstęp boczny nie mniejszy niż 1 metr.',
  ),
  CheatsheetMetricFact(
    categoryLabel: 'Alkohol',
    valueHighlight: '< 0,2 ‰',
    title: 'Limit zawartości alkoholu we krwi w Polsce',
    description:
        '0,2–0,5 ‰ (0,1–0,25 mg/l w wydychanym powietrzu) to wykroczenie (stan po użyciu). '
        'Powyżej 0,5 ‰ to już przestępstwo (stan nietrzeźwości).',
  ),
];

/// Pozycja w aktualnym taryfikatorze mandatów i punktów karnych 2026.
@immutable
class TrafficFineEntry {
  final String category;
  final String offense;
  final String finePln;
  final String recidivismPln;
  final String penaltyPoints;
  final bool isHighSeverity;

  const TrafficFineEntry({
    required this.category,
    required this.offense,
    required this.finePln,
    required this.recidivismPln,
    required this.penaltyPoints,
    this.isHighSeverity = false,
  });
}

/// Taryfikator przekroczeń prędkości (obowiązujący w 2026 r. wraz z recydywą 2x).
const List<TrafficFineEntry> speedTariffEntries2026 = <TrafficFineEntry>[
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie do 10 km/h',
    finePln: '50 zł',
    recidivismPln: '—',
    penaltyPoints: '1 pkt',
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie o 11–15 km/h',
    finePln: '100 zł',
    recidivismPln: '—',
    penaltyPoints: '2 pkt',
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie o 16–20 km/h',
    finePln: '200 zł',
    recidivismPln: '—',
    penaltyPoints: '3 pkt',
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie o 21–25 km/h',
    finePln: '300 zł',
    recidivismPln: '—',
    penaltyPoints: '5 pkt',
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie o 26–30 km/h',
    finePln: '400 zł',
    recidivismPln: '—',
    penaltyPoints: '7 pkt',
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie o 31–40 km/h',
    finePln: '800 zł',
    recidivismPln: '1 600 zł',
    penaltyPoints: '9 pkt',
    isHighSeverity: true,
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie o 41–50 km/h',
    finePln: '1 000 zł',
    recidivismPln: '2 000 zł',
    penaltyPoints: '11 pkt',
    isHighSeverity: true,
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie o 51–60 km/h (utrata PJ na 3 mies.*)',
    finePln: '1 500 zł',
    recidivismPln: '3 000 zł',
    penaltyPoints: '13 pkt',
    isHighSeverity: true,
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie o 61–70 km/h (utrata PJ na 3 mies.*)',
    finePln: '2 000 zł',
    recidivismPln: '4 000 zł',
    penaltyPoints: '14 pkt',
    isHighSeverity: true,
  ),
  TrafficFineEntry(
    category: 'Prędkość',
    offense: 'Przekroczenie powyżej 70 km/h (utrata PJ na 3 mies.*)',
    finePln: '2 500 zł',
    recidivismPln: '5 000 zł',
    penaltyPoints: '15 pkt',
    isHighSeverity: true,
  ),
];

/// Najważniejsze wykroczenia pozaszybkościowe w taryfikatorze 2026.
const List<TrafficFineEntry> keyOffenseTariffEntries2026 = <TrafficFineEntry>[
  TrafficFineEntry(
    category: 'Piesi',
    offense: 'Nieustąpienie pierwszeństwa pieszemu / wyprzedzanie na przejściu lub bezpośrednio przed nim',
    finePln: '1 500 zł',
    recidivismPln: '3 000 zł',
    penaltyPoints: '15 pkt',
    isHighSeverity: true,
  ),
  TrafficFineEntry(
    category: 'Kolej',
    offense: 'Wjazd na przejazd kolejowy na czerwonym świetle, przy opuszczanych rogatkach lub bez miejsca zjazdu',
    finePln: '2 000 zł',
    recidivismPln: '4 000 zł',
    penaltyPoints: '15 pkt',
    isHighSeverity: true,
  ),
  TrafficFineEntry(
    category: 'Światła / Kierujący',
    offense: 'Przejazd na czerwonym świetle (S-1) lub niestosowanie się do poleceń policjanta',
    finePln: '500 zł',
    recidivismPln: '—',
    penaltyPoints: '15 pkt',
    isHighSeverity: true,
  ),
  TrafficFineEntry(
    category: 'Telefon',
    offense: 'Korzystanie z telefonu trzymanego w ręku podczas jazdy',
    finePln: '500 zł',
    recidivismPln: '—',
    penaltyPoints: '12 pkt',
    isHighSeverity: true,
  ),
  TrafficFineEntry(
    category: 'Odstęp',
    offense: 'Niezachowanie wymaganego odstępu na autostradzie lub drodze ekspresowej (połowa prędkości)',
    finePln: '300–500 zł',
    recidivismPln: '—',
    penaltyPoints: '5 pkt',
  ),
  TrafficFineEntry(
    category: 'Światła',
    offense: 'Jazda bez wymaganych świateł od zmierzchu do świtu (w dzień: 100 zł / 2 pkt)',
    finePln: '300 zł',
    recidivismPln: '—',
    penaltyPoints: '6 pkt',
  ),
];

/// Zasada ustawiania trójkąta ostrzegawczego i świateł awaryjnych (Art. 50 PoRD).
@immutable
class WarningTriangleRuleEntry {
  final String roadZonePl;
  final String distanceLabel;
  final int? minDistanceMeters;
  final int? maxDistanceMeters;
  final bool hazardLightsRequired;
  final String hazardLightsNotePl;
  final String legalBasis;

  const WarningTriangleRuleEntry({
    required this.roadZonePl,
    required this.distanceLabel,
    this.minDistanceMeters,
    this.maxDistanceMeters,
    required this.hazardLightsRequired,
    required this.hazardLightsNotePl,
    required this.legalBasis,
  });
}

/// Tabela odległości ustawiania trójkąta ostrzegawczego i świateł awaryjnych 2026 (Art. 50 PoRD).
const List<WarningTriangleRuleEntry> warningTriangleAndHazardRules2026 =
    <WarningTriangleRuleEntry>[
  WarningTriangleRuleEntry(
    roadZonePl: 'Autostrada (D-9) i droga ekspresowa (D-7)',
    distanceLabel: '100 m za pojazdem',
    minDistanceMeters: 100,
    maxDistanceMeters: 100,
    hazardLightsRequired: true,
    hazardLightsNotePl:
        'Zawsze włączone światła awaryjne (w razie ich braku lub awarii — światła pozycyjne).',
    legalBasis: 'Art. 50 ust. 2 pkt 1 PoRD',
  ),
  WarningTriangleRuleEntry(
    roadZonePl: 'Poza obszarem zabudowanym (pozostałe drogi)',
    distanceLabel: '30–50 m za pojazdem',
    minDistanceMeters: 30,
    maxDistanceMeters: 50,
    hazardLightsRequired: true,
    hazardLightsNotePl:
        'Światła awaryjne (a gdy pojazd nie jest w nie wyposażony — światła pozycyjne) przy postoju w miejscu zabronionym lub niewidocznym.',
    legalBasis: 'Art. 50 ust. 2 pkt 2 lit. a PoRD',
  ),
  WarningTriangleRuleEntry(
    roadZonePl: 'Obszar zabudowany (D-42)',
    distanceLabel: 'Za pojazdem lub na nim (wysokość ≤ 1 m)',
    minDistanceMeters: 0,
    maxDistanceMeters: 1,
    hazardLightsRequired: true,
    hazardLightsNotePl:
        'Światła awaryjne (lub pozycyjne) wymagane w miejscu zabronionym; trójkąt za pojazdem lub na pojeździe na wysokości nie większej niż 1 m.',
    legalBasis: 'Art. 50 ust. 2 pkt 2 lit. b PoRD',
  ),
];

/// Zasada zakazu zatrzymywania i postoju (Art. 49 PoRD).
@immutable
class StoppingProhibitionRuleEntry {
  final String locationPl;
  final String distanceOrWidthLabel;
  final double numericValueMeters;
  final String exceptionOrDetailPl;
  final String legalBasis;

  const StoppingProhibitionRuleEntry({
    required this.locationPl,
    required this.distanceOrWidthLabel,
    required this.numericValueMeters,
    required this.exceptionOrDetailPl,
    required this.legalBasis,
  });
}

/// Tabela wymiarów i odległości zakazów zatrzymywania 2026 (Art. 49 PoRD).
const List<StoppingProhibitionRuleEntry> stoppingProhibitionRules2026 =
    <StoppingProhibitionRuleEntry>[
  StoppingProhibitionRuleEntry(
    locationPl: 'Skrzyżowanie, przejazd kolejowy i tramwajowy',
    distanceOrWidthLabel: '10 m przed i za',
    numericValueMeters: 10.0,
    exceptionOrDetailPl:
        'Zakaz zatrzymywania na skrzyżowaniu/przejeździe oraz w odległości mniejszej niż 10 m przed i za nimi.',
    legalBasis: 'Art. 49 ust. 1 pkt 1 PoRD',
  ),
  StoppingProhibitionRuleEntry(
    locationPl: 'Przejście dla pieszych i przejazd dla rowerzystów',
    distanceOrWidthLabel: '10 m przed (i 10 m za przy ≥ 2 pasach)',
    numericValueMeters: 10.0,
    exceptionOrDetailPl:
        'Na drodze dwukierunkowej o 1 pasie ruchu (lub jednokierunkowej): zakaz 10 m przed przejściem/przejazdem, a za nim zatrzymanie jest dozwolone.',
    legalBasis: 'Art. 49 ust. 1 pkt 2 PoRD',
  ),
  StoppingProhibitionRuleEntry(
    locationPl: 'Przystanek komunikacji publicznej (D-15 / D-16 / D-17)',
    distanceOrWidthLabel: '15 m od słupka/tablicy lub cała zatoka',
    numericValueMeters: 15.0,
    exceptionOrDetailPl:
        'Zakaz zatrzymywania bliżej niż 15 m od słupka/tablicy przystanku, a przy zatoce (lub linii P-17) — na całej jej długości.',
    legalBasis: 'Art. 49 ust. 1 pkt 9 PoRD',
  ),
  StoppingProhibitionRuleEntry(
    locationPl: 'Parkowanie na chodniku (pojazd o DMC ≤ 2,5 t)',
    distanceOrWidthLabel: 'min. 1,5 m wolnego chodnika',
    numericValueMeters: 1.5,
    exceptionOrDetailPl:
        'Szerokość chodnika pozostawiona dla pieszych nie może być mniejsza niż 1,5 m i nie może utrudniać im ruchu.',
    legalBasis: 'Art. 47 ust. 1 pkt 2 PoRD',
  ),
];

/// Próg zawartości alkoholu w organizmie kierowcy w Polsce (2026).
@immutable
class AlcoholLimitEntry {
  final String stateNamePl;
  final String bloodPromilleRange;
  final String breathMgPerLRange;
  final String legalClassificationPl;
  final String sanctionSummaryPl;

  const AlcoholLimitEntry({
    required this.stateNamePl,
    required this.bloodPromilleRange,
    required this.breathMgPerLRange,
    required this.legalClassificationPl,
    required this.sanctionSummaryPl,
  });
}

/// Tabela limitów alkoholu w Polsce 2026.
const List<AlcoholLimitEntry> alcoholLimits2026 = <AlcoholLimitEntry>[
  AlcoholLimitEntry(
    stateNamePl: 'Stan trzeźwości',
    bloodPromilleRange: '< 0,2 ‰',
    breathMgPerLRange: '< 0,1 mg/l',
    legalClassificationPl: 'Dozwolone prowadzenie pojazdu',
    sanctionSummaryPl: 'Brak sankcji — kierujący może prowadzić pojazd.',
  ),
  AlcoholLimitEntry(
    stateNamePl: 'Stan po użyciu alkoholu',
    bloodPromilleRange: '0,2 ‰ – 0,5 ‰',
    breathMgPerLRange: '0,1 – 0,25 mg/l',
    legalClassificationPl: 'Wykroczenie (Art. 87 § 1 KW)',
    sanctionSummaryPl:
        'Grzywna min. 2 500 zł lub areszt, zakaz prowadzenia pojazdów od 6 mies. do 3 lat, 15 pkt karnych.',
  ),
  AlcoholLimitEntry(
    stateNamePl: 'Stan nietrzeźwości',
    bloodPromilleRange: '> 0,5 ‰',
    breathMgPerLRange: '> 0,25 mg/l',
    legalClassificationPl: 'Przestępstwo (Art. 178a § 1 KK)',
    sanctionSummaryPl:
        'Kara pozbawienia wolności do 3 lat, zakaz prowadzenia min. 3 lata, świadczenie min. 5 000 zł, 15 pkt karnych (≥ 1,5 ‰: przepadek pojazdu).',
  ),
];

/// Harmonogram okresowych badań technicznych pojazdów (Art. 81 PoRD 2026).
@immutable
class TechnicalInspectionEntry {
  final String vehicleCategoryPl;
  final String scheduleLabel;
  final List<int> intervalYears;
  final String legalNotePl;

  const TechnicalInspectionEntry({
    required this.vehicleCategoryPl,
    required this.scheduleLabel,
    required this.intervalYears,
    required this.legalNotePl,
  });
}

/// Tabela okresowych badań technicznych 2026 (system 3 – 2 – 1 rok i wyjątki).
const List<TechnicalInspectionEntry> technicalInspectionSchedule2026 =
    <TechnicalInspectionEntry>[
  TechnicalInspectionEntry(
    vehicleCategoryPl: 'Nowy samochód osobowy, motocykl, ciężarowy ≤ 3,5 t',
    scheduleLabel: '3 – 2 – 1 rok',
    intervalYears: <int>[3, 2, 1],
    legalNotePl:
        'Pierwsze badanie przed upływem 3 lat od 1. rejestracji, drugie przed upływem 2 lat od pierwszego, kolejne co 1 rok.',
  ),
  TechnicalInspectionEntry(
    vehicleCategoryPl: 'Auto z LPG, TAXI, nauka jazdy („L”), uprzywilejowany',
    scheduleLabel: 'Co 1 rok od początku',
    intervalYears: <int>[1, 1, 1],
    legalNotePl:
        'Wyjątek od zasady 3–2–1: coroczne badanie techniczne już od pierwszego roku eksploatacji.',
  ),
  TechnicalInspectionEntry(
    vehicleCategoryPl: 'Ciągnik rolniczy i przyczepa rolnicza',
    scheduleLabel: '3 – 2 – 2 lata',
    intervalYears: <int>[3, 2, 2],
    legalNotePl:
        'Pierwsze badanie przed upływem 3 lat od 1. rejestracji, a każde kolejne co 2 lata.',
  ),
  TechnicalInspectionEntry(
    vehicleCategoryPl: 'Przyczepa lekka (DMC ≤ 750 kg)',
    scheduleLabel: 'Bezterminowo',
    intervalYears: <int>[],
    legalNotePl:
        'Przyczepy lekkie nie podlegają okresowym badaniom technicznym.',
  ),
];

/// Limit punktów karnych w Polsce 2026 (Art. 135a / Art. 98 ustawy o kierujących).
@immutable
class PenaltyPointsLimitEntry {
  final String driverGroupPl;
  final int maxPointsLimit;
  final String consequencePl;
  final String reductionRulePl;

  const PenaltyPointsLimitEntry({
    required this.driverGroupPl,
    required this.maxPointsLimit,
    required this.consequencePl,
    required this.reductionRulePl,
  });
}

/// Tabela limitów punktów karnych 2026 (20 pkt młody kierowca / 24 pkt pozostali).
const List<PenaltyPointsLimitEntry> penaltyPointsLimits2026 =
    <PenaltyPointsLimitEntry>[
  PenaltyPointsLimitEntry(
    driverGroupPl: 'Młody kierowca (do 1 roku od 1. prawa jazdy)',
    maxPointsLimit: 20,
    consequencePl:
        'Przekroczenie 20 pkt skutkuje natychmiastowym cofnięciem uprawnień do kierowania pojazdami.',
    reductionRulePl:
        'Brak możliwości udziału w kursie reedukacyjnym w WORD zmniejszającym liczbę punktów.',
  ),
  PenaltyPointsLimitEntry(
    driverGroupPl: 'Pozostali kierowcy (staż > 1 roku)',
    maxPointsLimit: 24,
    consequencePl:
        'Przekroczenie 24 pkt oznacza skierowanie na kontrolne sprawdzenie kwalifikacji (egzamin teoretyczny i praktyczny) oraz badanie psychologiczne.',
    reductionRulePl:
        'Punkty usuwają się po 1 roku od daty opłacenia mandatu (kurs w WORD raz na 6 mies. redukuje 6 pkt).',
  ),
];
