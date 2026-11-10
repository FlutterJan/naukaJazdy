import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Najpopularniejsze modele samochodów egzaminacyjnych na kat. B w polskich WORD-ach.
enum ExamCarModel {
  hyundaiI20(
    id: 'hyundai_i20',
    displayName: 'Hyundai i20',
    engineSubtitle: '1.2 MPI / 1.0 T-GDi • najczęstsze auto w WORD',
  ),
  toyotaYaris(
    id: 'toyota_yaris',
    displayName: 'Toyota Yaris',
    engineSubtitle: '1.5 VVT-i / Hybrid • bardzo popularna w miastach wojewódzkich',
  ),
  skodaFabia(
    id: 'skoda_fabia',
    displayName: 'Skoda Fabia',
    engineSubtitle: '1.0 MPI / TSI • charakterystyczny kulisty zbiorniczek G12/G13',
  ),
  suzukiSwift(
    id: 'suzuki_swift',
    displayName: 'Suzuki Swift',
    engineSubtitle: '1.2 DualJet • zwarty przód z dobrze widocznym bagnetem',
  ),
  kiaRio(
    id: 'kia_rio',
    displayName: 'Kia Rio',
    engineSubtitle: '1.2 / 1.4 DPI • układ bliźniaczy konstrukcyjnie z Hyundaiem i20',
  );

  final String id;
  final String displayName;
  final String engineSubtitle;

  const ExamCarModel({
    required this.id,
    required this.displayName,
    required this.engineSubtitle,
  });
}

/// 5 obowiązkowych elementów pod maską / w komorze silnika z Zadania 1 na placu WORD.
enum EngineBayHotspotId {
  washerFluid(
    number: 1,
    title: 'Płyn do spryskiwaczy',
    shortTitle: 'Spryskiwacze',
    accentColor: Color(0xFF0EA5E9),
    icon: Icons.water_drop_rounded,
  ),
  coolant(
    number: 2,
    title: 'Płyn chłodniczy (MIN / MAX)',
    shortTitle: 'Chłodniczy',
    accentColor: Color(0xFFEC4899),
    icon: Icons.thermostat_rounded,
  ),
  brakeFluid(
    number: 3,
    title: 'Płyn hamulcowy',
    shortTitle: 'Hamulcowy',
    accentColor: Color(0xFFF59E0B),
    icon: Icons.warning_amber_rounded,
  ),
  engineOil(
    number: 4,
    title: 'Poziom oleju silnikowego (bagnet + wlew)',
    shortTitle: 'Olej (bagnet)',
    accentColor: Color(0xFFEAB308),
    icon: Icons.oil_barrel_rounded,
  ),
  horn(
    number: 5,
    title: 'Sygnał dźwiękowy (klakson)',
    shortTitle: 'Klakson',
    accentColor: Color(0xFF8B5CF6),
    icon: Icons.campaign_rounded,
  );

  final int number;
  final String title;
  final String shortTitle;
  final Color accentColor;
  final IconData icon;

  const EngineBayHotspotId({
    required this.number,
    required this.title,
    required this.shortTitle,
    required this.accentColor,
    required this.icon,
  });
}

/// Punkt dotykowy (Hotspot) w komorze silnika konkretnego modelu auta egzaminacyjnego.
@immutable
class EngineBayHotspotSpec {
  final EngineBayHotspotId id;

  /// Położenie na schemacie Canvas (0..1): góra=podszybie, dół=pas przedni,
  /// lewa=strona pasażera, prawa=strona kierowcy (patrząc od przodu auta).
  final Offset normalizedPos;
  final String locationHint;
  final String whatToSayToExaminer;
  final List<String> checkSteps;

  const EngineBayHotspotSpec({
    required this.id,
    required this.normalizedPos,
    required this.locationHint,
    required this.whatToSayToExaminer,
    required this.checkSteps,
  });
}

const List<String> _washerSteps = <String>[
  'Wskaż palcem zbiornik z niebieskim korkiem i ikoną szyby ze spryskiwaczem.',
  'Oceniasz poziom wzrokowo przez ściankę lub po otwarciu korka (powinien być widoczny w szyjce).',
  'W razie braku uzupełnij odpowiednim płynem (letnim lub zimowym).',
];

const List<String> _coolantSteps = <String>[
  'Wskaż półprzezroczysty zbiorniczek wyrównawczy układu chłodzenia (różowy, zielony lub niebieski płyn).',
  'Pokaż podziałkę MIN i MAX na ściance — poziom na zimnym silniku musi mieścić się między nimi.',
  'Powiedz, że korka NIE odkręcamy na gorącym silniku (ryzyko poparzenia parą pod ciśnieniem!).',
];

const List<String> _brakeSteps = <String>[
  'Wskaż mały zbiorniczek z podziałką MIN/MAX w okolicy podszybia po stronie kierowcy.',
  'Sprawdź wzrokowo czy płyn znajduje się między MIN a MAX.',
  'Dodaj, że nagły ubytek płynu hamulcowego oznacza konieczność pilnej kontroli szczelności w serwisie.',
];

const List<String> _oilSteps = <String>[
  'Wskaż wlew oleju (korek z symbolem oliwiarki) oraz kolorowy uchwyt bagnetu (miarki poziomu).',
  'Wyjaśnij procedurę na równym podłożu przy zimnym/wyłączonym silniku: wyjmij bagnet, wytrzyj szmatką, wsuń do oporu i wyciągnij ponownie.',
  'Prawidłowy ślad oleju musi znajdować się pomiędzy oznaczeniami MIN a MAX na końcu bagnetu.',
];

const List<String> _hornSteps = <String>[
  'Wskaż sygnał dźwiękowy (umiejscowiony za przednią atrapą chłodnicy oraz włącznik na środku kierownicy).',
  'Aby sprawdzić działanie podczas egzaminu, wsiądź do auta i przy włączonym zapłonie krótko naciśnij środek kierownicy.',
];

/// Zwraca listę 5 punktów dotykowych z pozycjami dopasowanymi do danego modelu auta.
List<EngineBayHotspotSpec> hotspotsForCarModel(ExamCarModel car) {
  return switch (car) {
    ExamCarModel.hyundaiI20 => const <EngineBayHotspotSpec>[
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.washerFluid,
          normalizedPos: Offset(0.18, 0.68),
          locationHint: 'Przód po lewej stronie (patrząc od przodu) — charakterystyczny niebieski korek przy zbiorniczku.',
          whatToSayToExaminer:
              '„Wskazuję wlew płynu do spryskiwaczy — poziom sprawdzamy wzrokowo po otwarciu korka lub obserwując zbiornik.”',
          checkSteps: _washerSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.coolant,
          normalizedPos: Offset(0.24, 0.42),
          locationHint: 'Lewa strona komory silnika przy chłodnicy — półprzezroczysty zbiorniczek wyrównawczy z ciemnym korkiem.',
          whatToSayToExaminer:
              '„Oto zbiorniczek płynu chłodniczego. Prawidłowy poziom na zimnym silniku mieści się pomiędzy znakami MIN i MAX.”',
          checkSteps: _coolantSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.brakeFluid,
          normalizedPos: Offset(0.82, 0.24),
          locationHint: 'Górna prawa część pod podszybiem (strona kierowcy) — jasny zbiorniczek z żółto-czarnym korkiem.',
          whatToSayToExaminer:
              '„Płyn hamulcowy — stan kontrolujemy wzrokowo na ściance zbiorniczka pomiędzy kreską MIN i MAX.”',
          checkSteps: _brakeSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.engineOil,
          normalizedPos: Offset(0.50, 0.56),
          locationHint: 'Centralnie na bloku silnika: żółty/pomarańczowy bagnet z przodu oraz korek wlewu oleju na górze pokrywy.',
          whatToSayToExaminer:
              '„Poziom oleju sprawdzamy na równym podłożu po wyjęciu, przetarciu i ponownym włożeniu bagnetu — ślad musi być między MIN a MAX.”',
          checkSteps: _oilSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.horn,
          normalizedPos: Offset(0.50, 0.87),
          locationHint: 'Przetwornik za atrapą chłodnicy z przodu pojazdu; aktywacja krótkim naciśnięciem środka kierownicy.',
          whatToSayToExaminer:
              '„Sygnał dźwiękowy znajduje się za przednim zderzakiem/atrapą, a sprawdzamy go przyciskiem z symbolem trąbki na kierownicy.”',
          checkSteps: _hornSteps,
        ),
      ],
    ExamCarModel.toyotaYaris => const <EngineBayHotspotSpec>[
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.washerFluid,
          normalizedPos: Offset(0.20, 0.72),
          locationHint: 'Przedni lewy róg przy reflektorze (patrząc od przodu) — biała szyjka z niebieskim korkiem.',
          whatToSayToExaminer:
              '„Wskazuję wlew płynu do spryskiwaczy — kontrolujemy zaglądając do wnętrza po uniesieniu niebieskiego korka.”',
          checkSteps: _washerSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.coolant,
          normalizedPos: Offset(0.68, 0.48),
          locationHint: 'Po prawej stronie silnika w pobliżu chłodnicy — zbiornik z czytelnymi oznaczeniami FULL / LOW (MAX / MIN).',
          whatToSayToExaminer:
              '„Zbiorniczek płynu chłodniczego (w Yarisie opisany często jako FULL i LOW) — poziom powinien być między kreskami.”',
          checkSteps: _coolantSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.brakeFluid,
          normalizedPos: Offset(0.79, 0.22),
          locationHint: 'Głęboko przy podszybiu po stronie kierowcy (prawa góra komory) — zbiorniczek nad serwem hamulcowym.',
          whatToSayToExaminer:
              '„Zbiornik płynu hamulcowego przy podszybiu — stan musi mieścić się w granicach MIN–MAX.”',
          checkSteps: _brakeSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.engineOil,
          normalizedPos: Offset(0.45, 0.50),
          locationHint: 'Przód bloku silnika (pomarańczowy lub żółty bagnet) oraz czarny korek wlewu na pokrywie zaworów.',
          whatToSayToExaminer:
              '„Bagnet oleju i wlew: na zimnym silniku wycieramy bagnet, wkładamy z powrotem i odczytujemy poziom między MIN a MAX.”',
          checkSteps: _oilSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.horn,
          normalizedPos: Offset(0.50, 0.87),
          locationHint: 'W przedniej części za grilem oraz przycisk klaksonu w kierownicy przy włączonym zapłonie.',
          whatToSayToExaminer:
              '„Sprawdzenie sygnału dźwiękowego polega na krótkim naciśnięciu środka kierownicy w kabinie.”',
          checkSteps: _hornSteps,
        ),
      ],
    ExamCarModel.skodaFabia => const <EngineBayHotspotSpec>[
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.washerFluid,
          normalizedPos: Offset(0.80, 0.68),
          locationHint: 'Po prawej stronie przy przednim nadkolu (strona kierowcy) — niebieska nakrętka z lejkiem/sitkiem.',
          whatToSayToExaminer:
              '„W Skodzie Fabii wlew spryskiwaczy z niebieskim korkiem jest po prawej stronie przy błotniku — sprawdzamy pod korkiem.”',
          checkSteps: _washerSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.coolant,
          normalizedPos: Offset(0.22, 0.34),
          locationHint: 'Charakterystyczny półprzezroczysty kulisty zbiorniczek po lewej stronie komory z różowym płynem G12/G13.',
          whatToSayToExaminer:
              '„Okrągły zbiorniczek płynu chłodniczego po lewej stronie — różowy płyn powinien znajdować się w wyznaczonym zakresie MIN–MAX.”',
          checkSteps: _coolantSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.brakeFluid,
          normalizedPos: Offset(0.76, 0.22),
          locationHint: 'Tylna prawa część pod podszybiem (obok zbiornika płynu spryskiwaczy / za akumulatorem).',
          whatToSayToExaminer:
              '„Płyn hamulcowy przy podszybiu po stronie kierowcy — kontrola między znacznikiem MIN a MAX.”',
          checkSteps: _brakeSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.engineOil,
          normalizedPos: Offset(0.49, 0.56),
          locationHint: 'Środek silnika: pomarańczowa/żółta miarka bagnetu z przodu oraz korek wlewu na pokrywie.',
          whatToSayToExaminer:
              '„Wyjmujemy i wycieramy bagnet, wkładamy ponownie do oporu i sprawdzamy ślad oleju między MIN a MAX.”',
          checkSteps: _oilSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.horn,
          normalizedPos: Offset(0.50, 0.87),
          locationHint: 'Za atrapą przedniego zderzaka; test z kabiny po włączeniu zapłonu na kierownicy.',
          whatToSayToExaminer:
              '„Sygnał dźwiękowy sprawdzamy z miejsca kierowcy przez naciśnięcie środkowej poduszki kierownicy.”',
          checkSteps: _hornSteps,
        ),
      ],
    ExamCarModel.suzukiSwift => const <EngineBayHotspotSpec>[
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.washerFluid,
          normalizedPos: Offset(0.81, 0.68),
          locationHint: 'Przedni prawy narożnik komory silnika (patrząc od przodu) — biała rurka wlewowa z niebieskim korkiem.',
          whatToSayToExaminer:
              '„W Swiftcie korek płynu do spryskiwaczy znajduje się z przodu po prawej stronie przy reflektorze.”',
          checkSteps: _washerSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.coolant,
          normalizedPos: Offset(0.22, 0.62),
          locationHint: 'Przednia lewa strona przy chłodnicy — smukły zbiornik wyrównawczy z kreskami LOW i FULL.',
          whatToSayToExaminer:
              '„Zbiorniczek wyrównawczy płynu chłodniczego po lewej z przodu — poziom musi być pomiędzy LOW (MIN) a FULL (MAX).”',
          checkSteps: _coolantSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.brakeFluid,
          normalizedPos: Offset(0.78, 0.24),
          locationHint: 'Pod podszybiem po stronie kierowcy, bezpośrednio za obudową filtra / obok akumulatora.',
          whatToSayToExaminer:
              '„Zbiorniczek płynu hamulcowego przy podszybiu — kontrolujemy poziom między kreskami MIN i MAX.”',
          checkSteps: _brakeSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.engineOil,
          normalizedPos: Offset(0.46, 0.48),
          locationHint: 'Wyraźny żółty pierścień bagnetu z boku/przodu bloku oraz czarny korek wlewu na górze silnika.',
          whatToSayToExaminer:
              '„Wskaźnik oleju z żółtym uchem oraz wlew na pokrywie — po przetarciu i ponownym włożeniu stan między dwiema kropkami/MIN-MAX.”',
          checkSteps: _oilSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.horn,
          normalizedPos: Offset(0.50, 0.87),
          locationHint: 'Za przednią kratką zderzaka; sprawdzenie na kierownicy w kabinie po przekręceniu kluczyka.',
          whatToSayToExaminer:
              '„Sprawdzam sygnał dźwiękowy naciskając środek kierownicy po włączeniu zapłonu.”',
          checkSteps: _hornSteps,
        ),
      ],
    ExamCarModel.kiaRio => const <EngineBayHotspotSpec>[
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.washerFluid,
          normalizedPos: Offset(0.18, 0.66),
          locationHint: 'Przedni lewy sektor komory (patrząc od przodu) — biała rurka wlewowa z niebieskim korkiem.',
          whatToSayToExaminer:
              '„Wlew płynu do spryskiwaczy po lewej stronie z przodu — sprawdzamy stan pod korkiem lub na wskaźniku bagnetowym korka.”',
          checkSteps: _washerSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.coolant,
          normalizedPos: Offset(0.28, 0.38),
          locationHint: 'Lewa strona komory przy zbiorniczku wyrównawczym (półprzezroczysty z poziomami F / L — Full/Low).',
          whatToSayToExaminer:
              '„Zbiornik płynu chłodniczego po lewej stronie — poziom na zimnym silniku ma mieścić się między L (MIN) a F (MAX).”',
          checkSteps: _coolantSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.brakeFluid,
          normalizedPos: Offset(0.81, 0.24),
          locationHint: 'Podszybie po prawej (strona kierowcy) — zbiornik płynu DOT-4 nad pompą hamulcową.',
          whatToSayToExaminer:
              '„Płyn hamulcowy przy podszybiu po stronie kierowcy — poziom musi zawierać się między MIN a MAX.”',
          checkSteps: _brakeSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.engineOil,
          normalizedPos: Offset(0.51, 0.56),
          locationHint: 'Centralnie z przodu silnika żółta/pomarańczowa pętla bagnetu oraz wlew z ikoną oliwiarki powyżej.',
          whatToSayToExaminer:
              '„Poziom oleju sprawdzamy wycierając bagnet i wkładając go ponownie — ślad oleju między F i L (MAX/MIN).”',
          checkSteps: _oilSteps,
        ),
        EngineBayHotspotSpec(
          id: EngineBayHotspotId.horn,
          normalizedPos: Offset(0.50, 0.87),
          locationHint: 'Za przednim pasem zderzaka; sprawdzenie na kierownicy przy włączonym zapłonie.',
          whatToSayToExaminer:
              '„Sygnał dźwiękowy sprawdzam naciskając środek kierownicy w kabinie.”',
          checkSteps: _hornSteps,
        ),
      ],
  };
}

/// Światło zewnętrzne losowane w Zadaniu 1 na placu manewrowym WORD.
@immutable
class ExternalLightCheckItem {
  final String id;
  final String name;
  final String howToTurnOn;
  final String whereToVerify;
  final String examTip;

  const ExternalLightCheckItem({
    required this.id,
    required this.name,
    required this.howToTurnOn,
    required this.whereToVerify,
    required this.examTip,
  });
}

/// Pełna lista oficjalnych świateł losowanych na egzaminie państwowym kat. B.
const List<ExternalLightCheckItem> wordExternalLights =
    <ExternalLightCheckItem>[
  ExternalLightCheckItem(
    id: 'position',
    name: 'Światła pozycyjne',
    howToTurnOn:
        'Przekręć lewą manetkę o jedną pozycję (symbol dwóch lamp zwróconych na zewnątrz; pojawia się zielona kontrolka).',
    whereToVerify:
        'Z przodu świecą słabsze światła białe, z tyłu czerwone oraz podświetlenie tablicy rejestracyjnej.',
    examTip: 'Działają także bez włączonego zapłonu (wyjątek zależny od modelu, lepiej włączyć zapłon).',
  ),
  ExternalLightCheckItem(
    id: 'low_beam',
    name: 'Światła mijania („krótkie”)',
    howToTurnOn:
        'Włącz zapłon i przekręć manetkę na drugą pozycję (symbol reflektora ze skierowanymi w dół promieniami).',
    whereToVerify:
        'Z przodu świecą główne reflektory (barwa biała). Sprawdź oba reflektory z przodu pojazdu.',
    examTip: 'Nie myl świateł mijania z dziennymi (DRL) — na egzaminie sprawdź właściwą pozycję manetki!',
  ),
  ExternalLightCheckItem(
    id: 'high_beam',
    name: 'Światła drogowe („długie”)',
    howToTurnOn:
        'Włącz zapłon oraz światła mijania, następnie popchnij lewą manetkę od siebie (zapala się NIEBIESKA kontrolka na liczniku).',
    whereToVerify:
        'Z przodu świecą mocniejsze światła drogowe (dwa źródła lub silniejsza wiązka w reflektorach). Po pokazaniu wyłącz pociągając manetkę do siebie.',
    examTip: 'Pociągnięcie manetki do siebie daje tylko „mignięcie” (flash) i zgaśnie po puszczeniu.',
  ),
  ExternalLightCheckItem(
    id: 'brake',
    name: 'Światła hamowania („STOP”)',
    howToTurnOn:
        'Włącz zapłon i naciśnij pedał hamulca roboczego (poproś egzaminatora o spojrzenie z tyłu LUB o naciśnięcie pedału, gdy Ty stoisz z tyłu auta).',
    whereToVerify:
        'Z tyłu zapalają się 3 czerwone światła (lewe, prawe i trzecie środkowe na tylnej szybie/klapie).',
    examTip: 'Zanim wysiądziesz poprosić egzaminatora o wciśnięcie hamulca, zaciągnij hamulec ręczny i wrzuć luz!',
  ),
  ExternalLightCheckItem(
    id: 'reverse',
    name: 'Światło cofania',
    howToTurnOn:
        'Włącz zapłon (bez uruchamiania silnika) i wrzuć bieg wsteczny (R) — przy skrzyni z blokadą podnieś pierścień pod gałką.',
    whereToVerify:
        'Z tyłu pojazdu świeci się białe światło cofania (najczęściej po prawej stronie w zderzaku/lampie lub po obu stronach).',
    examTip: 'Po sprawdzeniu koniecznie wrzuć z powrotem bieg jałowy (luz), zanim odpalisz silnik!',
  ),
  ExternalLightCheckItem(
    id: 'indicators',
    name: 'Kierunkowskazy (lewy i prawy)',
    howToTurnOn:
        'Włącz zapłon, przesuń lewą manetkę w dół (lewy kierunkowskaz) oraz osobno w górę (prawy kierunkowskaz).',
    whereToVerify:
        'Sprawdź pomarańczowe pulsujące światła z przodu, na boku/lusterku oraz z tyłu — osobno dla lewej i prawej strony.',
    examTip: 'Pamiętaj o pokazaniu OBU stron (lewej i prawej), chyba że egzaminator wskaże konkretną.',
  ),
  ExternalLightCheckItem(
    id: 'hazard',
    name: 'Światła awaryjne',
    howToTurnOn:
        'Wciśnij przycisk z czerwonym trójkątem na konsoli środkowej (działają nawet bez kluczyka w stacyjce).',
    whereToVerify:
        'Wszystkie kierunkowskazy (przód, boki/lusterka i tył) migają jednocześnie pomarańczowym światłem.',
    examTip: 'Wyłącz je przed rozpoczęciem jazdy po łuku!',
  ),
  ExternalLightCheckItem(
    id: 'rear_fog',
    name: 'Światło przeciwmgłowe tylne',
    howToTurnOn:
        'Włącz zapłon, światła mijania (lub drogowe), a następnie przekręć/przesuń pierścień przeciwmgłowych na manetce (zapala się ŻÓŁTA/POMARAŃCZOWA kontrolka).',
    whereToVerify:
        'Z tyłu auta (po lewej stronie lub po obu) świeci intensywne czerwone światło przeciwmgłowe.',
    examTip: 'Bez włączonych świateł mijania tylne światło przeciwmgłowe w autach egzaminacyjnych się nie zaświeci!',
  ),
];

/// Wynik losowania w Symulatorze Placu WORD (1 element spod maski + 1 światło).
@immutable
class WordPlacementDraw {
  final ExamCarModel car;
  final EngineBayHotspotSpec engineElement;
  final ExternalLightCheckItem lightElement;

  const WordPlacementDraw({
    required this.car,
    required this.engineElement,
    required this.lightElement,
  });
}

/// Losuje dokładnie 1 element spod maski/komory oraz 1 światło zewnętrzne,
/// dokładnie jak w Zadaniu 1 systemu egzaminacyjnego WORD.
WordPlacementDraw generateWordYardDraw(
  ExamCarModel car, {
  math.Random? random,
}) {
  final rng = random ?? math.Random();
  final hotspots = hotspotsForCarModel(car);
  final engineElement = hotspots[rng.nextInt(hotspots.length)];
  final lightElement =
      wordExternalLights[rng.nextInt(wordExternalLights.length)];
  return WordPlacementDraw(
    car: car,
    engineElement: engineElement,
    lightElement: lightElement,
  );
}

/// Krok procedury przygotowania do jazdy (Fotel -> Lusterka -> Pasy -> Drzwi).
@immutable
class CockpitPrepStep {
  final int order;
  final String title;
  final String actionSummary;
  final String wordTrapWarning;
  final IconData icon;

  const CockpitPrepStep({
    required this.order,
    required this.title,
    required this.actionSummary,
    required this.wordTrapWarning,
    required this.icon,
  });
}

/// Kolejność obowiązkowa przed ruszeniem na egzaminie praktycznym kat. B.
const List<CockpitPrepStep> wordCockpitPrepSteps = <CockpitPrepStep>[
  CockpitPrepStep(
    order: 1,
    title: '1. Fotel kierowcy',
    actionSummary:
        'Ustaw odległość fotela: po wciśnięciu sprzęgła do podłogi lewa noga pozostaje lekko ugięta w kolanie. '
        'Oparcie ustaw tak, by nadgarstki wyprostowanych rąk opierały się na górnej części kierownicy.',
    wordTrapWarning:
        'Sprawdź też wysokość zagłówka — jego środek powinien wypadać na wysokości środka głowy / linii oczu!',
    icon: Icons.event_seat_rounded,
  ),
  CockpitPrepStep(
    order: 2,
    title: '2. Lusterka (wewnętrzne i boczne)',
    actionSummary:
        'W lusterku wewnętrznym ustaw pełny obraz tylnej szyby. W lusterkach bocznych powinna być widoczna '
        'tylko niewielka część własnego boku auta (ok. 1/4 szerokości lub same klamki) i szeroka droga za autem.',
    wordTrapWarning:
        'Lusterka regulujesz przy WŁĄCZONYM zapłonie (elektryczna regulacja nie działa na wyłączonej stacyjce!).',
    icon: Icons.visibility_rounded,
  ),
  CockpitPrepStep(
    order: 3,
    title: '3. Pasy bezpieczeństwa',
    actionSummary:
        'Zapnij pas z wyraźnym kliknięciem klamry. Upewnij się, że pas biodrowy biegnie nisko po kościach '
        'miednicy, a barkowy przechodzi przez środek obojczyka (nie po szyi!) i nie jest skręcony.',
    wordTrapWarning:
        'Ważne: fotel i lusterka ustawiasz ZANIM zapniesz pas lub zanim ruszysz — regulacja fotela po zapięciu bywa niewygodna.',
    icon: Icons.shield_rounded,
  ),
  CockpitPrepStep(
    order: 4,
    title: '4. Zamknięte drzwi (i klapa bagażnika)',
    actionSummary:
        'Upewnij się po kontrolce otwartych drzwi na zestawie wskaźników, że wszystkie drzwi (w tym drzwi pasażerów '
        'i pokrywa silnika po Zadaniu 1!) zostały domknięte.',
    wordTrapWarning:
        'Niedomknięta maska lub drzwi po sprawdzaniu płynów to bardzo częsty stresujący błąd — rzuć okiem na zegary przed ruszeniem!',
    icon: Icons.sensor_door_rounded,
  ),
  CockpitPrepStep(
    order: 5,
    title: '5. Światła i uruchomienie silnika',
    actionSummary:
        'Wciśnij sprzęgło i hamulec, sprawdź luz, przekręć kluczyk/naciśnij START i włącz wymagane światła mijania '
        '(albo upewnij się co do świateł do jazdy dziennej przy dobrej przejrzystości powietrza).',
    wordTrapWarning:
        'Na łuk wjeżdżaj na światłach mijania lub dziennych — nigdy bez świateł!',
    icon: Icons.key_rounded,
  ),
];

/// Dane instruktażowe dla Zadania 2: Jazda po łuku („Koperta”) i Wzniesienie („Górka”).
@immutable
class ManeuverGuideSpec {
  final String id;
  final String title;
  final String badge;
  final List<String> stepByStep;
  final String criticalFailConditions;
  final String secondAttemptRule;

  const ManeuverGuideSpec({
    required this.id,
    required this.title,
    required this.badge,
    required this.stepByStep,
    required this.criticalFailConditions,
    required this.secondAttemptRule,
  });
}

const List<ManeuverGuideSpec> wordPlacManeuvers = <ManeuverGuideSpec>[
  ManeuverGuideSpec(
    id: 'luk',
    title: 'Jazda pasem ruchu do przodu i do tyłu („Łuk / Koperta”)',
    badge: 'Zadanie 2a',
    stepByStep: <String>[
      'Uruchom silnik, zwolnij ręczny i jedź płynnie na 1. biegu (na samym półsprzęgle lub z lekkim gazem) — nie możesz się zatrzymać podczas jazdy do przodu!',
      'Zatrzymaj pojazd w wyznaczonym polu zatrzymania na końcu pasa (przód nie może wyjechać poza linię ani koła dotknąć linii ciągłych).',
      'Wrzuć bieg wsteczny (R), obserwuj tor jazdy przez TYLNĄ szybę ORAZ lusterka boczne — NIE jedź wyłącznie na kamerę cofania!',
      'Na łuku w prawo obracasz kierownicę w prawo płynnie (często w okolicach 2. tyczki/półobrotu kierownicy w zależności od auta), kontrolując odległość koła od prawej i lewej linii.',
      'Zatrzymaj pojazd w kopercie startowej po przejechaniu całego łuku do tyłu, wrzuć luz i zaciągnij hamulec ręczny.',
    ],
    criticalFailConditions:
        'NATYCHMIASTOWY BŁĄD (egzamin przerwany od razu): potrącenie pachołka lub tyczki, albo przejechanie kołem poza ciągłą linię zewnętrzną pasa!',
    secondAttemptRule:
        'DRUGA PRÓBA PRZYSŁUGUJE (bez przerywania egzaminu), jeśli: zatrzymasz się w trakcie jazdy, wyjedziesz poza wyznaczone pole zatrzymania bez przejechania linii ciągłej lub zgaśnie silnik.',
  ),
  ManeuverGuideSpec(
    id: 'gorka',
    title: 'Ruszanie z miejsca do przodu na wzniesieniu („Górka”)',
    badge: 'Zadanie 2b',
    stepByStep: <String>[
      'Wjedź na wzniesienie, zatrzymaj się w wyznaczonym miejscu, wrzuć luz i zaciągnij hamulec awaryjny (ręczny). Na znak egzaminatora przygotuj się do ruszenia.',
      'Wciśnij sprzęgło i wrzuć 1. bieg. Prawą ręką chwyć dźwignię hamulca ręcznego (wciśnij przycisk zwalniający, ale jeszcze nie opuszczaj dźwigni!).',
      'Delikatnie dodaj gazu (ok. 1500–2000 obr./min) i powoli podnoś sprzęgło do „momentu brania” — poczujesz lekkie drganie, spadek obrotów i lekkie uniesienie przodu / przysiadnięcie tyłu.',
      'Przytrzymaj lewą nogę nieruchomo w tym punkcie i płynnie opuść hamulec ręczny do samego dołu — auto spokojnie ruszy do przodu bez cofnięcia się.',
      'Uwaga na auta z Auto-Hold / elektrycznym hamulcem postojowym (w nowszych WORD-ach): pamiętaj zasady z placu ośrodka — na górce ręczny może być zwalniany klasyczną dźwignią lub automatycznie.',
    ],
    criticalFailConditions:
        'BŁĄD KRYTYCZNY: stoczenie się pojazdu do tyłu o ponad 0,2 m (20 cm) lub niebezpieczne zachowanie podczas manewru.',
    secondAttemptRule:
        'DRUGA PRÓBA PRZYSŁUGUJE, jeśli przy pierwszym ruszeniu silnik zgaśnie lub auto cofnie się delikatnie poniżej dopuszczalnego limitu (o ile nie doszło do rażącego stoczenia > 20 cm).',
  ),
];

