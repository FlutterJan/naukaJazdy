import 'package:flutter/material.dart';

/// Profil pojazdu w interaktywnej tabeli limitów prędkości (Art. 20 PoRD).
enum SpeedVehicleProfile {
  passengerCarB(
    labelPl: 'Samochód osobowy (Kat. B)',
    shortLabelPl: 'Kat. B (osobowy)',
    legalNotePl:
        'Dotyczy samochodów osobowych, motocykli oraz aut ciężarowych o DMC do 3,5 t bez przyczepy.',
    icon: Icons.directions_car_rounded,
  ),
  withTrailer(
    labelPl: 'Z przyczepą',
    shortLabelPl: 'Z przyczepą',
    legalNotePl:
        'Zespół pojazdów (np. auto osobowe z przyczepą): poza obszarem zabudowanym na jednojezdniowej max 70 km/h, na pozostałych drogach max 80 km/h.',
    icon: Icons.rv_hookup_rounded,
  ),
  truckC(
    labelPl: 'Ciężarowy (Kat. C)',
    shortLabelPl: 'Ciężarowy (Kat. C)',
    legalNotePl:
        'Samochód ciężarowy o DMC powyżej 3,5 t (Art. 20 ust. 3 pkt 2 PoRD). Pamiętaj o zakazie wyprzedzania na autostradach i ekspresówkach!',
    icon: Icons.local_shipping_rounded,
  ),
  busD(
    labelPl: 'Autobus (Kat. D)',
    shortLabelPl: 'Autobus (Kat. D)',
    legalNotePl:
        'Standardowy autobus: 70 / 80 km/h. Autobus spełniający dodatkowe warunki techniczne (Art. 20 ust. 4 PoRD) na S i A może jechać 100 km/h.',
    icon: Icons.directions_bus_rounded,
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
        'niż 10 m przed i za nimi. Na drodze jednokierunkowej zakaz dotyczy tylko odcinka PRZED przejściem!',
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
