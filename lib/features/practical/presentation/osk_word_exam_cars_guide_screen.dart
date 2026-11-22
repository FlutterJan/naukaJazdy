import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/widgets/engine_bay_interactive_diagram.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';

/// Zakładki tematyczne dla karty wybranego modelu auta egzaminacyjnego WORD.
enum WordCarGuideTab {
  engineBay(
    label: 'Komora silnika 1:1',
    shortLabel: 'Pod maską',
    icon: Icons.build_circle_outlined,
  ),
  lightsAndHood(
    label: '9 świateł i maska',
    shortLabel: 'Światła & Maska',
    icon: Icons.lightbulb_outline_rounded,
  ),
  gearboxAndArch(
    label: 'Sprzęgło, R i łuk',
    shortLabel: 'Biegi & Łuk',
    icon: Icons.settings_input_component_rounded,
  );

  final String label;
  final String shortLabel;
  final IconData icon;

  const WordCarGuideTab({
    required this.label,
    required this.shortLabel,
    required this.icon,
  });
}

/// Typ sterowania światłami w kabinie.
enum LightSwitchStyle {
  steeringColumnStalk(
    badge: 'Lewa manetka z pierścieniem',
    description:
        'Wszystkie światła mijania, pozycyjne i tylne przeciwmgłowe włącza się obrotowym pierścieniem na lewej manetce przy kierownicy.',
  ),
  dashboardRotaryDial(
    badge: 'Pokrętło na desce (po lewej)',
    description:
        'Światła pozycyjne i mijania włącza się pokrętłem na desce rozdzielczej po lewej stronie kierownicy; tylne przeciwmgłowe uruchamia się przez wyciągnięcie pokrętła do siebie.',
  );

  final String badge;
  final String description;

  const LightSwitchStyle({
    required this.badge,
    required this.description,
  });
}

/// Opis pojedynczego elementu pod maską (4 zbiorniki + bagnet oleju) z kolorem nakrętki.
@immutable
class WordCarEngineFluidSpec {
  final EngineBayHotspotId hotspotId;
  final String positionLabel;
  final String capColorLabel;
  final Color capColor;
  final String modelSpecificNote;

  const WordCarEngineFluidSpec({
    required this.hotspotId,
    required this.positionLabel,
    required this.capColorLabel,
    required this.capColor,
    required this.modelSpecificNote,
  });
}

/// Instrukcja włączenia jednego z 9 obowiązkowych świateł zewnętrznych WORD.
@immutable
class WordCarLightInstruction {
  final int number;
  final String name;
  final String howToTurnOn;
  final String examinerCheckTip;
  final bool requiresIgnitionOn;

  const WordCarLightInstruction({
    required this.number,
    required this.name,
    required this.howToTurnOn,
    required this.examinerCheckTip,
    this.requiresIgnitionOn = true,
  });
}

/// Pełny profil samochodu egzaminacyjnego WORD w Polsce.
@immutable
class WordExamCarProfile {
  final ExamCarModel carModel;
  final String fullTitle;
  final String generationYears;
  final String engineSpec;
  final String popularitySummary;
  final List<String> wordCities;
  final String hoodLeverLocation;
  final String hoodLatchDirection;
  final String hoodPropRodNote;
  final LightSwitchStyle lightSwitchStyle;
  final List<WordCarEngineFluidSpec> engineFluids;
  final List<WordCarLightInstruction> nineLights;
  final String reverseGearMethod;
  final String reverseGearBadge;
  final String clutchCharacteristics;
  final String dimensionsLabel;
  final String turningRadiusLabel;
  final String archManeuverTips;

  const WordExamCarProfile({
    required this.carModel,
    required this.fullTitle,
    required this.generationYears,
    required this.engineSpec,
    required this.popularitySummary,
    required this.wordCities,
    required this.hoodLeverLocation,
    required this.hoodLatchDirection,
    required this.hoodPropRodNote,
    required this.lightSwitchStyle,
    required this.engineFluids,
    required this.nineLights,
    required this.reverseGearMethod,
    required this.reverseGearBadge,
    required this.clutchCharacteristics,
    required this.dimensionsLabel,
    required this.turningRadiusLabel,
    required this.archManeuverTips,
  });
}

/// Katalog 5 najpopularniejszych samochodów egzaminacyjnych WORD w Polsce.
const List<WordExamCarProfile> wordExamCarProfiles = <WordExamCarProfile>[
  WordExamCarProfile(
    carModel: ExamCarModel.toyotaYaris,
    fullTitle: 'Toyota Yaris IV',
    generationYears: '2020–2026 (XP210)',
    engineSpec: '1.5 VVT-i 125 KM (6MT) / 1.5 Hybrid (e-CVT)',
    popularitySummary:
        'Nowoczesny lider przetargów w największych aglomeracjach — bardzo zwrotny, z precyzyjną kamerą i charakterystycznym pierścieniem na lewej manetce.',
    wordCities: <String>[
      'Warszawa (Bemowo / Odlewnicza)',
      'Kraków',
      'Wrocław',
      'Poznań',
      'Łódź',
      'Gdańsk',
      'Białystok',
      'Toruń',
      'Płock',
    ],
    hoodLeverLocation:
        'Pod lewą krawędzią deski rozdzielczej (poniżej panelu przycisków, nad lewą stopą kierowcy) — pociągnij uchwyt z ikoną otwartej maski do siebie.',
    hoodLatchDirection:
        'Wsuń palce pod przednią krawędź maski lekko na prawo od logo Toyoty (patrząc od przodu) i przesuń metalową zapadkę w LEWO.',
    hoodPropRodNote:
        'Tyczka podtrzymująca znajduje się wzdłuż przedniego pasa po prawej stronie (strona kierowcy) — zaczep ją w wyznaczony otwór w masce ze strzałką.',
    lightSwitchStyle: LightSwitchStyle.steeringColumnStalk,
    engineFluids: <WordCarEngineFluidSpec>[
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.washerFluid,
        positionLabel: 'Prawa dół (przód od str. kierowcy)',
        capColorLabel: 'Niebieski korek z ikoną szyby',
        capColor: Color(0xFF0EA5E9),
        modelSpecificNote:
            'W Yarisie IV zbiorniczek spryskiwaczy jest z przodu po prawej stronie (odwrotnie niż w Hyundaiu i20 i Kii Rio!).',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.coolant,
        positionLabel: 'Środek-góra / przy podszybiu',
        capColorLabel: 'Czarny korek ciśnieniowy, różowy płyn SLLC',
        capColor: Color(0xFFEC4899),
        modelSpecificNote:
            'Zbiorniczek wyrównawczy ma wyraźną podziałkę FULL / LOW z przodu ścianki. W wersji Hybrid są dwa układy chłodzenia (sprawdź główny przy silniku).',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.brakeFluid,
        positionLabel: 'Prawa góra (podszybie, str. kierowcy)',
        capColorLabel: 'Czarny/żółtawy korek DOT4',
        capColor: Color(0xFFF59E0B),
        modelSpecificNote:
            'Półprzezroczysty zbiorniczek tuż za akumulatorem / obudową filtra pod podszybiem po stronie kierowcy.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.engineOil,
        positionLabel: 'Środek przód (żółte oczko bagnetu)',
        capColorLabel: 'Żółty uchwyt bagnetu + czarny korek wlewu',
        capColor: Color(0xFFEAB308),
        modelSpecificNote:
            'Bagnet z wyraźnym żółtym oczkiem wystaje z przodu bloku silnika; wlew oleju znajduje się na pokrywie zaworów.',
      ),
    ],
    nineLights: <WordCarLightInstruction>[
      WordCarLightInstruction(
        number: 1,
        name: 'Światła pozycyjne (postojowe)',
        howToTurnOn:
            'Obróć końcówkę lewej manetki o jedną pozycję z AUTO/OFF na ikonę dwóch żarówek skierowanych w boki.',
        examinerCheckTip: 'Sprawdź oba przednie pozycyjne LED oraz tylne lampy czerwone.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 2,
        name: 'Światła mijania',
        howToTurnOn:
            'Obróć końcówkę lewej manetki dalej — na ikonę reflektora z ukośnymi promieniami w dół (zielona kontrolka).',
        examinerCheckTip: 'Na placu nie polegaj na trybie AUTO — ustaw mijania ręcznie.',
      ),
      WordCarLightInstruction(
        number: 3,
        name: 'Światła drogowe (długie)',
        howToTurnOn:
            'Przy włączonych światłach mijania popchnij całą lewą manetkę OD SIEBIE (w stronę deski). Zapali się niebieska kontrolka.',
        examinerCheckTip: 'Pociągnięcie do siebie daje tylko krótki sygnał świetlny.',
      ),
      WordCarLightInstruction(
        number: 4,
        name: 'Kierunkowskazy (lewy i prawy)',
        howToTurnOn:
            'Przesuń lewą manetkę w dół (lewy) lub w górę (prawy) poza wyczuwalny opór.',
        examinerCheckTip: 'Sprawdź kierunkowskazy z przodu, w lusterkach bocznych i z tyłu.',
      ),
      WordCarLightInstruction(
        number: 5,
        name: 'Światła awaryjne',
        howToTurnOn:
            'Naciśnij duży czerwony przycisk z trójkątem na środku konsoli centralnej (ponad ekranem/nawiewami).',
        examinerCheckTip: 'Działają również przy wyłączonym zapłonie.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 6,
        name: 'Światła hamowania (STOP)',
        howToTurnOn:
            'Wciśnij pedał hamulca roboczego (przy włączonym zapłonie). Poproś egzaminatora o potwierdzenie z tyłu auta.',
        examinerCheckTip: 'Sprawdź lewe, prawe oraz trzecie światło STOP na górze klapy.',
      ),
      WordCarLightInstruction(
        number: 7,
        name: 'Światło cofania',
        howToTurnOn:
            'Włącz zapłon, wciśnij sprzęgło i wrzuć bieg wsteczny R (pierścień do góry -> lewo i przód).',
        examinerCheckTip: 'W Yarisie IV zapala się białe światło cofania w tylnej lampie/zderzaku.',
      ),
      WordCarLightInstruction(
        number: 8,
        name: 'Oświetlenie tablicy rejestracyjnej',
        howToTurnOn:
            'Włącza się automatycznie razem ze światłami pozycyjnymi lub mijania.',
        examinerCheckTip: 'Pochyl się nad tylną tablicą i wskaż dwie lampki LED nad rejestracją.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 9,
        name: 'Światło przeciwmgłowe tylne',
        howToTurnOn:
            'Przy włączonych światłach mijania przekręć WEWNĘTRZNY pierścień na lewej manetce do góry (wraca sprężyście, na zegarach zapala się pomarańczowa ikona).',
        examinerCheckTip: 'Ponowny obrót pierścienia do góry wyłącza światło przeciwmgłowe.',
      ),
    ],
    reverseGearMethod:
        'W wersji 6-biegowej: unieś palcami pierścień pod gałką zmiany biegów do góry, przesuń lewarek maksymalnie w LEWO i pchnij DO PRZODU (obok jedynki). W wersji Hybrid (e-CVT): wciśnij hamulec i przesuń wybierak na R.',
    reverseGearBadge: 'Pierścień do góry → lewo i przód (6MT)',
    clutchCharacteristics:
        'Sprzęgło ma lekki, miękki skok i bierze stosunkowo wysoko (ok. 60–70% zakresu). Układ iMT/asystent ruszania lekko podnosi obroty przy puszczaniu sprzęgła, co zmniejsza ryzyko zgaśnięcia na łuku.',
    dimensionsLabel: '3940 × 1745 mm (z lusterkami ~1980 mm) • rozstaw osi 2560 mm',
    turningRadiusLabel: 'Średnica zawracania 9,8 m (bardzo zwrotna)',
    archManeuverTips:
        'Krótkie zwisy i świetna zwrotność ułatwiają korektę w rękawie. Uwaga na gruby tylny słupek C — przy jeździe do tyłu opieraj się głównie na prawym i lewym lusterku bocznym oraz szybie tylnej.',
  ),
  WordExamCarProfile(
    carModel: ExamCarModel.hyundaiI20,
    fullTitle: 'Hyundai i20 III',
    generationYears: '2020–2026 (BC3)',
    engineSpec: '1.2 MPI 84 KM (5MT) / 1.0 T-GDi 100 KM (6MT)',
    popularitySummary:
        'Najbardziej rozpowszechnione auto egzaminacyjne w Polsce. Wyposażone w intuicyjną lewą manetkę i klasyczną komorę silnika z bardzo czytelnymi zbiornikami.',
    wordCities: <String>[
      'Warszawa',
      'Katowice',
      'Gliwice',
      'Bielsko-Biała',
      'Lublin',
      'Rzeszów',
      'Kielce',
      'Radom',
      'Tarnów',
      'Olsztyn',
    ],
    hoodLeverLocation:
        'Na lewej ściance przy nodze kierowcy (pod deską rozdzielczą, nad progiem) — pociągnij płaską dźwignię do siebie.',
    hoodLatchDirection:
        'Wsuń dłoń pod środek przedniej krawędzi maski nad znaczkiem Hyundaia i przesuń plastikowy język zapadki w LEWO.',
    hoodPropRodNote:
        'Tyczka podtrzymująca spoczywa wzdłuż przedniego pasa; włóż jej zagięty koniec w gniazdo z naklejką na spodzie maski.',
    lightSwitchStyle: LightSwitchStyle.steeringColumnStalk,
    engineFluids: <WordCarEngineFluidSpec>[
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.washerFluid,
        positionLabel: 'Lewa dół (przód od str. pasażera)',
        capColorLabel: 'Niebieski korek z symbolem spryskiwacza',
        capColor: Color(0xFF0EA5E9),
        modelSpecificNote:
            'Wlew spryskiwaczy znajduje się od razu po lewej z przodu po otwarciu maski — jeden z najlepiej widocznych elementów w i20.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.coolant,
        positionLabel: 'Lewa środek (za zbiornikiem spryskiwaczy)',
        capColorLabel: 'Czarny korek ciśnieniowy, zielony/różowy płyn',
        capColor: Color(0xFFEC4899),
        modelSpecificNote:
            'Biały zbiorniczek wyrównawczy zamontowany po lewej stronie silnika (od strony pasażera), z dobrze widocznymi napisami F (Full) i L (Low).',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.brakeFluid,
        positionLabel: 'Prawa góra (podszybie, str. kierowcy)',
        capColorLabel: 'Czarny/biały korek DOT4',
        capColor: Color(0xFFF59E0B),
        modelSpecificNote:
            'Mały okrągły zbiorniczek głębiej pod podszybiem po stronie kierowcy, nad pompą hamulcową.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.engineOil,
        positionLabel: 'Środek przód (żółte oczko bagnetu)',
        capColorLabel: 'Żółty uchwyt bagnetu + czarny korek na pokrywie',
        capColor: Color(0xFFEAB308),
        modelSpecificNote:
            'Bagnet oleju z żółtym oczkiem znajduje się z przodu silnika lekko na lewo od osi auta; wlew oleju ma wyraźny symbol oliwiarki.',
      ),
    ],
    nineLights: <WordCarLightInstruction>[
      WordCarLightInstruction(
        number: 1,
        name: 'Światła pozycyjne (postojowe)',
        howToTurnOn:
            'Przekręć zewnętrzny pierścień lewej manetki na ikonę dwóch żarówek (pierwsza pozycja powyżej OFF / AUTO).',
        examinerCheckTip: 'Sprawdź przednie LED-y pozycyjne i tylne lampy pozycyjne.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 2,
        name: 'Światła mijania',
        howToTurnOn:
            'Przekręć zewnętrzny pierścień lewej manetki na samą górę (ikona reflektora z liniami w dół).',
        examinerCheckTip: 'Na egzaminie nie zostawiaj manetki na AUTO w słoneczny dzień.',
      ),
      WordCarLightInstruction(
        number: 3,
        name: 'Światła drogowe (długie)',
        howToTurnOn:
            'Przy włączonych mijania odepchnij lewą manetkę od siebie w kierunku liczników.',
        examinerCheckTip: 'Niebieska kontrolka na zegarach potwierdza tryb stały.',
      ),
      WordCarLightInstruction(
        number: 4,
        name: 'Kierunkowskazy (lewy i prawy)',
        howToTurnOn:
            'Lewa manetka w dół (lewy) lub w górę (prawy).',
        examinerCheckTip: 'Upewnij się, że mrugają przód, bok (lusterko) i tył.',
      ),
      WordCarLightInstruction(
        number: 5,
        name: 'Światła awaryjne',
        howToTurnOn:
            'Przycisk z czerwonym trójkątem pośrodku deski rozdzielczej pod ekranem multimediów.',
        examinerCheckTip: 'Działają niezależnie od stacyjki.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 6,
        name: 'Światła hamowania (STOP)',
        howToTurnOn:
            'Wciśnij mocno pedał hamulca przy przekręconym zapłonie.',
        examinerCheckTip: 'Poproś egzaminatora o potwierdzenie lub obserwuj odbicie.',
      ),
      WordCarLightInstruction(
        number: 7,
        name: 'Światło cofania',
        howToTurnOn:
            'Włącz zapłon, wciśnij sprzęgło i wrzuć bieg R (w 6MT pierścień do góry -> lewo i przód; w 5MT 1.2 MPI -> do końca w prawo i do tyłu).',
        examinerCheckTip: 'Białe światło zapala się z tyłu na dole zderzaka / w klapie.',
      ),
      WordCarLightInstruction(
        number: 8,
        name: 'Oświetlenie tablicy rejestracyjnej',
        howToTurnOn:
            'Zapala się automatycznie wraz ze światłami pozycyjnymi i mijania.',
        examinerCheckTip: 'Wskaż dwie lampki nad tylną tablicą rejestracyjną.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 9,
        name: 'Światło przeciwmgłowe tylne',
        howToTurnOn:
            'Przy włączonych mijania przekręć WEWNĘTRZNY pierścień na lewej manetce do góry (ikona reflektora z falowaną linią w prawo).',
        examinerCheckTip: 'W niektórych egzemplarzach pierścień wraca sam, a kontrolka świeci na pomarańczowo.',
      ),
    ],
    reverseGearMethod:
        'Uwaga na dwie wersje w WORD: w 6-biegowej (1.0 T-GDi) unieś pierścień pod gałką do góry → w lewo i do przodu. W popularnej 5-biegowej (1.2 MPI 84 KM) brak pierścienia — wrzucasz R maksymalnie w PRAWO i DO TYŁU (po całkowitym zatrzymaniu!).',
    reverseGearBadge: '5MT: prawo i tył • 6MT: pierścień → lewo i przód',
    clutchCharacteristics:
        'Bardzo przewidywalne, liniowe sprzęgło biorące mniej więcej w połowie skoku pedału. Wersja 1.2 MPI nie wybacza gwałtownego puszczenia na niskich obrotach — dodaj lekko gazu (ok. 1300–1500 obr./min) przy ruszaniu na górce.',
    dimensionsLabel: '4040 × 1775 mm (z lusterkami ~2020 mm) • rozstaw osi 2580 mm',
    turningRadiusLabel: 'Średnica zawracania 10,4 m',
    archManeuverTips:
        'Wyraźnie zaznaczona linia boczna w lusterkach ułatwia ocenę odległości od białej linii łuku. Z przodu maska opada dość stromo — nie dojeżdżaj zbyt blisko przednich pachołków.',
  ),
  WordExamCarProfile(
    carModel: ExamCarModel.suzukiSwift,
    fullTitle: 'Suzuki Swift Hybrid',
    generationYears: '2017–2026 (A2L / ZC83S)',
    engineSpec: '1.2 DualJet Mild Hybrid (5MT)',
    popularitySummary:
        'Bardzo lekki i niezwykle zwrotny król placów manewrowych na Pomorzu, Kujawach i Zachodzie Polski. Prosty, czytelny układ pod maską i klasyczne 5 biegów.',
    wordCities: <String>[
      'Gdańsk (PORD)',
      'Gdynia (PORD)',
      'Bydgoszcz',
      'Szczecin',
      'Koszalin',
      'Słupsk',
      'Elbląg',
      'Gorzów Wielkopolski',
      'Zielona Góra',
    ],
    hoodLeverLocation:
        'Pod lewą stroną deski rozdzielczej (na lewo od kolumny kierownicy, na wysokości kolana) — pociągnij uchwyt z symbolem maski.',
    hoodLatchDirection:
        'Wsuń palce pod przednią krawędź maski nad literą „S” i pchnij dźwigienkę zapadki w PRAWO (lub lekko do góry i w prawo zależnie od rocznika).',
    hoodPropRodNote:
        'Tyczka podtrzymująca znajduje się przy przednim pasie po lewej stronie — wsuń jej koniec w otwór na spodzie maski oznaczony strzałką.',
    lightSwitchStyle: LightSwitchStyle.steeringColumnStalk,
    engineFluids: <WordCarEngineFluidSpec>[
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.washerFluid,
        positionLabel: 'Lewa środek (str. pasażera, za reflektorem)',
        capColorLabel: 'Niebieski/czarny korek z ikoną szyby',
        capColor: Color(0xFF0EA5E9),
        modelSpecificNote:
            'Szyjka wlewu płynu do spryskiwaczy wystaje po lewej stronie komory silnika (patrząc od przodu auta).',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.coolant,
        positionLabel: 'Środek-dół (przy chłodnicy)',
        capColorLabel: 'Czarny/biały korek, niebiesko-zielony płyn',
        capColor: Color(0xFFEC4899),
        modelSpecificNote:
            'Zbiorniczek wyrównawczy jest tuż za wentylatorem chłodnicy w przedniej części komory — podziałka FULL / LOW na boku zbiornika.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.brakeFluid,
        positionLabel: 'Prawa góra (podszybie, str. kierowcy)',
        capColorLabel: 'Czarny korek z żółtą etykietą DOT4',
        capColor: Color(0xFFF59E0B),
        modelSpecificNote:
            'Dobrze widoczny biały zbiorniczek przy grodzi czołowej po stronie kierowcy.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.engineOil,
        positionLabel: 'Środek przód (żółte oczko bagnetu)',
        capColorLabel: 'Żółty uchwyt bagnetu + czarny korek na pokrywie',
        capColor: Color(0xFFEAB308),
        modelSpecificNote:
            'Silnik 1.2 DualJet ma bardzo kompaktową pokrywę — żółty uchwyt bagnetu stoi pionowo z przodu silnika i jest trudny do przeoczenia.',
      ),
    ],
    nineLights: <WordCarLightInstruction>[
      WordCarLightInstruction(
        number: 1,
        name: 'Światła pozycyjne (postojowe)',
        howToTurnOn:
            'Obróć końcówkę lewej manetki na pozycję środkową (ikona dwóch żarówek).',
        examinerCheckTip: 'Sprawdź białe pozycje z przodu i czerwone klosze z tyłu.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 2,
        name: 'Światła mijania',
        howToTurnOn:
            'Obróć końcówkę lewej manetki w górę na symbol reflektora mijania.',
        examinerCheckTip: 'W trybie AUTO za dnia świecą tylko LED dzienne — na placu włącz mijania ręcznie.',
      ),
      WordCarLightInstruction(
        number: 3,
        name: 'Światła drogowe (długie)',
        howToTurnOn:
            'Przy włączonych mijania odepchnij lewą manetkę od siebie (niebieska kontrolka).',
        examinerCheckTip: 'Pamiętaj o wyłączeniu przed zakończeniem sprawdzenia.',
      ),
      WordCarLightInstruction(
        number: 4,
        name: 'Kierunkowskazy (lewy i prawy)',
        howToTurnOn:
            'Przesuń lewą manetkę w dół (lewy) lub w górę (prawy).',
        examinerCheckTip: 'Zadbaj o włączony zapłon podczas sprawdzania.',
      ),
      WordCarLightInstruction(
        number: 5,
        name: 'Światła awaryjne',
        howToTurnOn:
            'Czerwony przycisk z trójkątem pomiędzy nawiewami na środku deski.',
        examinerCheckTip: 'Można włączyć bez kluczyka w stacyjce.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 6,
        name: 'Światła hamowania (STOP)',
        howToTurnOn:
            'Wciśnij pedał hamulca przy włączonym zapłonie.',
        examinerCheckTip: 'Poproś egzaminatora o weryfikację z tyłu pojazdu.',
      ),
      WordCarLightInstruction(
        number: 7,
        name: 'Światło cofania',
        howToTurnOn:
            'Wciśnij sprzęgło, zatrzymaj auto w 100% i wrzuć R maksymalnie w PRAWO i DO TYŁU.',
        examinerCheckTip: 'W Swifcie z tyłu zapala się pojedyncze białe światło cofania.',
      ),
      WordCarLightInstruction(
        number: 8,
        name: 'Oświetlenie tablicy rejestracyjnej',
        howToTurnOn:
            'Włącza się razem ze światłami pozycyjnymi / mijania.',
        examinerCheckTip: 'Sprawdź podświetlenie nad tylną tablicą w zderzaku/klapie.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 9,
        name: 'Światło przeciwmgłowe tylne',
        howToTurnOn:
            'Przy włączonych mijania przekręć WEWNĘTRZNY pierścień lewej manetki w górę na ikonę tylnego przeciwmgłowego (pomarańczowa kontrolka).',
        examinerCheckTip: 'Sprawdź, czy tylne przeciwmgłowe na dole zderzaka świeci na czerwono.',
      ),
    ],
    reverseGearMethod:
        'Klasyczna 5-biegowa skrzynia bez pierścienia i bez wciskania gałki: przesuń lewarek maksymalnie w PRAWO i pociągnij DO TYŁU. Uwaga: auto musi stać całkowicie w miejscu i sprzęgło musi być w podłodze, inaczej skrzynia może zgrzytnąć!',
    reverseGearBadge: 'Do końca w prawo i do tyłu (5MT)',
    clutchCharacteristics:
        'Bardzo krótkie, lekkie sprzęgło z szybkim punktem brania tuż za połową. Układ Mild Hybrid (ISG) delikatnie wspiera silnik przy ruszaniu, dzięki czemu Swift bardzo płynnie rusza na samym półsprzęgle.',
    dimensionsLabel: '3845 × 1735 mm (z lusterkami ~1960 mm) • rozstaw osi 2450 mm',
    turningRadiusLabel: 'Średnica zawracania 9,6 m (najmniejsza w zestawieniu!)',
    archManeuverTips:
        'Najkrótsze i najwęższe auto spośród wszystkich 5 modeli WORD — w rękawie masz najwięcej zapasu miejsca po obu stronach! Uważaj jedynie na klamki tylnych drzwi schowane w słupku C (nie myl ich z linią nadwozia w lusterku).',
  ),
  WordExamCarProfile(
    carModel: ExamCarModel.skodaFabia,
    fullTitle: 'Skoda Fabia IV',
    generationYears: '2021–2026 (PJ)',
    engineSpec: '1.0 MPI 80 KM (5MT) / 1.0 TSI 95–115 KM (5MT/6MT)',
    popularitySummary:
        'Jedyne auto w wielkiej piątce z pokrętłem świateł na desce zamiast manetki oraz wciskaną gałką biegu wstecznego (standard grupy VW).',
    wordCities: <String>[
      'Wrocław',
      'Opole',
      'Kalisz',
      'Konin',
      'Leszno',
      'Częstochowa',
      'Piotrków Trybunalski',
      'Siedlce',
      'Łomża',
    ],
    hoodLeverLocation:
        'Na lewym słupku pod deską rozdzielczą (tuż nad progiem) — aby wygodnie pociągnąć dźwignię w Fabii, najlepiej lekko uchylić drzwi kierowcy!',
    hoodLatchDirection:
        'Wsuń dłoń pod środek przedniej krawędzi maski (nad atrapą chłodnicy) i pociągnij plastikowy język zapadki DO GÓRY (lub lekko w lewo-górę).',
    hoodPropRodNote:
        'Tyczka maski jest zamocowana na przednim pasie; wstaw ją w wycięcie pod maską oznaczone gniazdem.',
    lightSwitchStyle: LightSwitchStyle.dashboardRotaryDial,
    engineFluids: <WordCarEngineFluidSpec>[
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.washerFluid,
        positionLabel: 'Lewa góra (przy błotniku od str. pasażera)',
        capColorLabel: 'Niebieski płaski korek z sitkiem i ikoną szyby',
        capColor: Color(0xFF0EA5E9),
        modelSpecificNote:
            'W Fabii IV wlew płynu spryskiwaczy umieszczony jest w lewej górnej części komory (bliżej podszybia/błotnika), z charakterystycznym niebieskim wieczkiem.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.coolant,
        positionLabel: 'Prawa środek (kulisty zbiorniczek G12evo)',
        capColorLabel: 'Czarny/niebieski korek na kuli, różowy płyn',
        capColor: Color(0xFFEC4899),
        modelSpecificNote:
            'Znak rozpoznawczy Skody i grupy VW: półprzezroczysty KULISTY zbiorniczek wyrównawczy po prawej stronie (od str. kierowcy) z wyraźną podziałką MIN/MAX.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.brakeFluid,
        positionLabel: 'Prawa góra (głęboko przy podszybiu)',
        capColorLabel: 'Czarny korek z żółtym symbolem DOT4',
        capColor: Color(0xFFF59E0B),
        modelSpecificNote:
            'Schowany głębiej pod podszybiem po stronie kierowcy, za kulistym zbiorniczkiem płynu chłodniczego.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.engineOil,
        positionLabel: 'Środek przód (pomarańczowo-żółte oczko)',
        capColorLabel: 'Żółty/pomarańczowy uchwyt bagnetu + czarny korek',
        capColor: Color(0xFFEAB308),
        modelSpecificNote:
            'Bagnet oleju wystaje z przodu trzycylindrowego silnika 1.0, a wlew oleju znajduje się na górnej części pokrywy.',
      ),
    ],
    nineLights: <WordCarLightInstruction>[
      WordCarLightInstruction(
        number: 1,
        name: 'Światła pozycyjne (postojowe)',
        howToTurnOn:
            'Przekręć POKRĘTŁO na desce po lewej stronie kierownicy o 1 pozycję w prawo (z „0”/AUTO na ikonę dwóch żarówek).',
        examinerCheckTip: 'Pokrętło znajduje się na desce przy lewym kolanie — nie na manetce!',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 2,
        name: 'Światła mijania',
        howToTurnOn:
            'Przekręć POKRĘTŁO na desce maksymalnie w prawo na symbol reflektora mijania.',
        examinerCheckTip: 'W dzień pozycja AUTO nie włącza tylnych pozycyjnych ani mijania — użyj ręcznej pozycji mijania.',
      ),
      WordCarLightInstruction(
        number: 3,
        name: 'Światła drogowe (długie)',
        howToTurnOn:
            'Przy pokrętle ustawionym na światła mijania popchnij LEWĄ MANETKĘ przy kierownicy OD SIEBIE.',
        examinerCheckTip: 'Drogowe i kierunkowskazy obsługuje się lewą manetką, mimo że mijania są na pokrętle.',
      ),
      WordCarLightInstruction(
        number: 4,
        name: 'Kierunkowskazy (lewy i prawy)',
        howToTurnOn:
            'Przesuń lewą manetkę w dół (lewy) lub w górę (prawy).',
        examinerCheckTip: 'Sprawdź przód, lusterka boczne oraz tył pojazdu.',
      ),
      WordCarLightInstruction(
        number: 5,
        name: 'Światła awaryjne',
        howToTurnOn:
            'Czerwony przycisk z trójkątem na konsoli środkowej pod ekranem.',
        examinerCheckTip: 'Działa również bez włączonego zapłonu.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 6,
        name: 'Światła hamowania (STOP)',
        howToTurnOn:
            'Wciśnij pedał hamulca roboczego przy włączonym zapłonie.',
        examinerCheckTip: 'Poproś egzaminatora o sprawdzenie z tyłu.',
      ),
      WordCarLightInstruction(
        number: 7,
        name: 'Światło cofania',
        howToTurnOn:
            'Włącz zapłon, wciśnij sprzęgło, WCIŚNIJ gałkę biegów w dół -> przesuń w lewo i do przodu.',
        examinerCheckTip: 'Zapala się białe światło cofania z tyłu.',
      ),
      WordCarLightInstruction(
        number: 8,
        name: 'Oświetlenie tablicy rejestracyjnej',
        howToTurnOn:
            'Włącza się automatycznie po przekręceniu pokrętła na pozycyjne lub mijania.',
        examinerCheckTip: 'Wskaż dwie lampki nad tylną tablicą.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 9,
        name: 'Światło przeciwmgłowe tylne',
        howToTurnOn:
            'Ustaw pokrętło na desce na światła mijania, a następnie WYCIĄGNIJ pokrętło do siebie o 1 (lub 2, jeśli są przednie) ząbki!',
        examinerCheckTip: 'To najczęstsza pułapka u kursantów przesiadających się z Yarisa/i20 — szukają pierścienia na manetce zamiast wyciągnąć pokrętło!',
      ),
    ],
    reverseGearMethod:
        'Typowy mechanizm grupy Volkswagen/Skoda: na luzie chwyć gałkę, WCIŚNIJ ją pionowo W DÓŁ do wyczucia oporu, przesuń maksymalnie w LEWO i pchnij DO PRZODU (obok jedynki).',
    reverseGearBadge: 'Wciśnij gałkę w dół → lewo i przód',
    clutchCharacteristics:
        'Sprzęgło o nieco dłuższym skoku, biorące dość nisko i wyraźnie sprężyste. Silnik 1.0 MPI wymaga delikatnego dodania gazu przed puszczeniem sprzęgła przy ruszaniu pod górkę.',
    dimensionsLabel: '4108 × 1780 mm (z lusterkami ~1954 mm) • rozstaw osi 2564 mm',
    turningRadiusLabel: 'Średnica zawracania 10,7 m',
    archManeuverTips:
        'Fabia IV jest najdłuższym autem z tej piątki (ponad 4,1 m), więc na końcu rękawa zostaje mniej zapasu przed tyczkami niż w Swifcie czy Yarisie. Wykorzystuj szeroką tylną szybę i nisko poprowadzoną linię okien.',
  ),
  WordExamCarProfile(
    carModel: ExamCarModel.kiaRio,
    fullTitle: 'Kia Rio IV',
    generationYears: '2017–2025 (YB)',
    engineSpec: '1.2 DPI 84 KM (5MT) / 1.0 T-GDi 100 KM (6MT)',
    popularitySummary:
        'Konstrukcyjna bliźniaczka Hyundaia i20 — niemal identyczne położenie płynów pod maską i manetki świateł, bardzo ceniona za dobrą widoczność do tyłu.',
    wordCities: <String>[
      'Kraków',
      'Nowy Sącz',
      'Rzeszów',
      'Krosno',
      'Przemyśl',
      'Lublin',
      'Chełm',
      'Biała Podlaska',
      'Legnica',
      'Wałbrzych',
    ],
    hoodLeverLocation:
        'Lewa dolna część deski rozdzielczej nad lewym progiem — pociągnij uchwyt do siebie do wyraźnego kliknięcia zamka.',
    hoodLatchDirection:
        'Wsuń palce pod przednią krawędź maski tuż nad logo Kia i przesuń dźwigienkę zapadki w LEWO.',
    hoodPropRodNote:
        'Tyczka podtrzymująca znajduje się wzdłuż przedniego pasa — zaczep ją w gniazdo w masce.',
    lightSwitchStyle: LightSwitchStyle.steeringColumnStalk,
    engineFluids: <WordCarEngineFluidSpec>[
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.washerFluid,
        positionLabel: 'Lewa dół (przód od str. pasażera)',
        capColorLabel: 'Niebieski korek z ikoną szyby',
        capColor: Color(0xFF0EA5E9),
        modelSpecificNote:
            'Identycznie jak w Hyundaiu i20: bardzo wygodny wlew tuż przy przednim lewym narożniku (od strony pasażera).',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.coolant,
        positionLabel: 'Lewa środek (za zbiornikiem spryskiwaczy)',
        capColorLabel: 'Czarny korek ciśnieniowy, zielony/różowy płyn',
        capColor: Color(0xFFEC4899),
        modelSpecificNote:
            'Biały zbiorniczek wyrównawczy umieszczony z lewej strony silnika z podziałką F (Full) i L (Low).',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.brakeFluid,
        positionLabel: 'Prawa góra (podszybie, str. kierowcy)',
        capColorLabel: 'Czarny korek DOT4',
        capColor: Color(0xFFF59E0B),
        modelSpecificNote:
            'Zbiorniczek z podziałką MIN/MAX w głębi komory po stronie kierowcy, przy grodzi podszybia.',
      ),
      WordCarEngineFluidSpec(
        hotspotId: EngineBayHotspotId.engineOil,
        positionLabel: 'Środek przód (żółte oczko bagnetu)',
        capColorLabel: 'Żółty uchwyt bagnetu + czarny korek na pokrywie',
        capColor: Color(0xFFEAB308),
        modelSpecificNote:
            'Żółty pierścień bagnetu oleju jest łatwo dostępny z przodu bloku silnika; wlew oleju na górze pokrywy zaworów.',
      ),
    ],
    nineLights: <WordCarLightInstruction>[
      WordCarLightInstruction(
        number: 1,
        name: 'Światła pozycyjne (postojowe)',
        howToTurnOn:
            'Obróć końcówkę lewej manetki o jedną pozycję na ikonę dwóch żarówek.',
        examinerCheckTip: 'Sprawdź światła z przodu i z tyłu pojazdu.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 2,
        name: 'Światła mijania',
        howToTurnOn:
            'Obróć końcówkę lewej manetki na samą górę (ikona reflektora z promieniami w dół).',
        examinerCheckTip: 'Upewnij się, że nie zostawiłeś przełącznika na AUTO.',
      ),
      WordCarLightInstruction(
        number: 3,
        name: 'Światła drogowe (długie)',
        howToTurnOn:
            'Przy włączonych mijania popchnij lewą manetkę od siebie (zapala się niebieska kontrolka).',
        examinerCheckTip: 'Krótki ruch do siebie to tylko mignięcie.',
      ),
      WordCarLightInstruction(
        number: 4,
        name: 'Kierunkowskazy (lewy i prawy)',
        howToTurnOn:
            'Lewa manetka w dół (lewy) lub w górę (prawy).',
        examinerCheckTip: 'Weryfikuj działanie przodu, boków i tyłu.',
      ),
      WordCarLightInstruction(
        number: 5,
        name: 'Światła awaryjne',
        howToTurnOn:
            'Przycisk z czerwonym trójkątem na środku konsoli poniżej ekranu.',
        examinerCheckTip: 'Działa przy wyłączonym zapłonie.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 6,
        name: 'Światła hamowania (STOP)',
        howToTurnOn:
            'Wciśnij pedał hamulca roboczego przy włączonym zapłonie.',
        examinerCheckTip: 'Egzaminator potwierdza z tyłu działanie wszystkich 3 lamp STOP.',
      ),
      WordCarLightInstruction(
        number: 7,
        name: 'Światło cofania',
        howToTurnOn:
            'Wciśnij sprzęgło przy włączonym zapłonie i wrzuć bieg R (5MT: w prawo i do tyłu; 6MT: pierścień do góry -> lewo i przód).',
        examinerCheckTip: 'Sprawdź białe światło w tylnym zderzaku/klapie.',
      ),
      WordCarLightInstruction(
        number: 8,
        name: 'Oświetlenie tablicy rejestracyjnej',
        howToTurnOn:
            'Włącza się samoczynnie ze światłami pozycyjnymi lub mijania.',
        examinerCheckTip: 'Wskaż dwie lampki nad tylną tablicą rejestracyjną.',
        requiresIgnitionOn: false,
      ),
      WordCarLightInstruction(
        number: 9,
        name: 'Światło przeciwmgłowe tylne',
        howToTurnOn:
            'Przy włączonych mijania przekręć WEWNĘTRZNY pierścień lewej manetki do góry (pomarańczowa kontrolka na zegarach).',
        examinerCheckTip: 'Nie zapomnij go wyłączyć po prezentacji.',
      ),
    ],
    reverseGearMethod:
        'Zależnie od wersji silnikowej w WORD: w 5-biegowej 1.2 DPI przesuń gałkę maksymalnie w PRAWO i DO TYŁU; w 6-biegowej 1.0 T-GDi unieś pierścień pod gałką do góry → w lewo i do przodu.',
    reverseGearBadge: '5MT: prawo i tył • 6MT: pierścień → lewo i przód',
    clutchCharacteristics:
        'Sprzęgło lekkie, biorące równomiernie w środkowej fazie skoku. Bardzo łatwe do wyczucia na placu manewrowym i przy ruszaniu na wzniesieniu.',
    dimensionsLabel: '4065 × 1725 mm (z lusterkami ~1995 mm) • rozstaw osi 2580 mm',
    turningRadiusLabel: 'Średnica zawracania 10,2 m',
    archManeuverTips:
        'Węższe nadwozie (1725 mm) i duża, prosta tylna szyba sprawiają, że w Kii Rio IV bardzo łatwo ocenić odległość od linii podczas cofania po łuku.',
  ),
];

/// Atlas Samochodów Egzaminacyjnych WORD w Polsce (`OskWordExamCarsGuideScreen`).
class OskWordExamCarsGuideScreen extends StatefulWidget {
  final ExamCarModel initialCar;

  const OskWordExamCarsGuideScreen({
    super.key,
    this.initialCar = ExamCarModel.toyotaYaris,
  });

  @override
  State<OskWordExamCarsGuideScreen> createState() =>
      _OskWordExamCarsGuideScreenState();
}

class _OskWordExamCarsGuideScreenState
    extends State<OskWordExamCarsGuideScreen> {
  late int _selectedCarIndex;
  WordCarGuideTab _activeTab = WordCarGuideTab.engineBay;
  late EngineBayHotspotId _selectedHotspot;
  final FocusNode _keyboardFocusNode = FocusNode(
    debugLabel: 'OskWordExamCarsGuideKeyboardFocus',
  );

  @override
  void initState() {
    super.initState();
    final idx = wordExamCarProfiles.indexWhere(
      (profile) => profile.carModel == widget.initialCar,
    );
    _selectedCarIndex = idx >= 0 ? idx : 0;
    _selectedHotspot = EngineBayHotspotId.washerFluid;
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  WordExamCarProfile get _currentProfile =>
      wordExamCarProfiles[_selectedCarIndex];

  void _selectCarIndex(int index) {
    if (index < 0 || index >= wordExamCarProfiles.length) return;
    if (index == _selectedCarIndex) return;
    HapticService.selectionClick();
    setState(() {
      _selectedCarIndex = index;
    });
  }

  void _selectTab(WordCarGuideTab tab) {
    if (_activeTab == tab) return;
    HapticService.selectionClick();
    setState(() {
      _activeTab = tab;
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight) {
      _selectCarIndex((_selectedCarIndex + 1) % wordExamCarProfiles.length);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _selectCarIndex(
        (_selectedCarIndex - 1 + wordExamCarProfiles.length) %
            wordExamCarProfiles.length,
      );
      return KeyEventResult.handled;
    }
    final digitKeys = <LogicalKeyboardKey>[
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
    ];
    final digitIndex = digitKeys.indexOf(key);
    if (digitIndex != -1) {
      _selectCarIndex(digitIndex);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);
    final profile = _currentProfile;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: const AppHeader(
          title: 'Atlas Aut WORD',
          subtitle: '5 najpopularniejszych aut egzaminacyjnych w Polsce',
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth >= 1024;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 28 : 16,
                vertical: 16,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildWhyItMattersBanner(context, colors),
                      const SizedBox(height: 16),
                      _buildCarSelectorRow(context, colors, animDuration),
                      const SizedBox(height: 16),
                      _buildCarHeaderSummary(context, colors, profile),
                      const SizedBox(height: 16),
                      if (isWide)
                        _buildDesktopWideBody(
                          context,
                          colors,
                          profile,
                          animDuration,
                        )
                      else
                        _buildMobileTabbedBody(
                          context,
                          colors,
                          profile,
                          animDuration,
                        ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWhyItMattersBanner(BuildContext context, AppColorExtension colors) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.directions_car_filled_rounded,
            color: colors.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dlaczego warto znać konkretny model przed egzaminem w WORD?',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pod maską wlew spryskiwaczy czy bagnet są po innych stronach (np. Yaris vs i20), w Skodzie Fabii światła przeciwmgłowe włącza się pokrętłem na desce zamiast pierścieniem na manetce, a bieg wsteczny R wrzuca się na 3 różne sposoby!',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarSelectorRow(
    BuildContext context,
    AppColorExtension colors,
    Duration animDuration,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < wordExamCarProfiles.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            _WordCarSelectorChip(
              key: Key('word_car_tab_${wordExamCarProfiles[i].carModel.id}'),
              index: i + 1,
              profile: wordExamCarProfiles[i],
              isSelected: i == _selectedCarIndex,
              animDuration: animDuration,
              onTap: () => _selectCarIndex(i),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCarHeaderSummary(
    BuildContext context,
    AppColorExtension colors,
    WordExamCarProfile profile,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                profile.fullTitle,
                key: const Key('selected_word_car_title'),
                style: AppTypography.headlineSmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              _InfoPill(
                label: profile.generationYears,
                backgroundColor: colors.surfaceElevated,
                textColor: colors.textSecondary,
              ),
              _InfoPill(
                label: profile.lightSwitchStyle.badge,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
                textColor: colors.primary,
                icon: Icons.tune_rounded,
              ),
              _InfoPill(
                label: profile.reverseGearBadge,
                backgroundColor: colors.warning.withValues(alpha: 0.15),
                textColor: colors.warning,
                icon: Icons.swap_horiz_rounded,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${profile.engineSpec} • ${profile.popularitySummary}',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 16, color: colors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Gdzie spotkasz ten model (WORD w Polsce):',
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final city in profile.wordCities)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    city,
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopWideBody(
    BuildContext context,
    AppColorExtension colors,
    WordExamCarProfile profile,
    Duration animDuration,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildEngineBaySection(context, colors, profile),
              const SizedBox(height: 16),
              _buildGearboxAndArchSection(context, colors, profile),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 5,
          child: _buildLightsAndHoodSection(context, colors, profile),
        ),
      ],
    );
  }

  Widget _buildMobileTabbedBody(
    BuildContext context,
    AppColorExtension colors,
    WordExamCarProfile profile,
    Duration animDuration,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              for (final tab in WordCarGuideTab.values)
                Expanded(
                  child: _SectionTabButton(
                    key: Key('word_car_section_${tab.name}'),
                    tab: tab,
                    isSelected: _activeTab == tab,
                    animDuration: animDuration,
                    onTap: () => _selectTab(tab),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: animDuration,
          child: switch (_activeTab) {
            WordCarGuideTab.engineBay => KeyedSubtree(
                key: ValueKey('engine_${profile.carModel.id}'),
                child: _buildEngineBaySection(context, colors, profile),
              ),
            WordCarGuideTab.lightsAndHood => KeyedSubtree(
                key: ValueKey('lights_${profile.carModel.id}'),
                child: _buildLightsAndHoodSection(context, colors, profile),
              ),
            WordCarGuideTab.gearboxAndArch => KeyedSubtree(
                key: ValueKey('gearbox_${profile.carModel.id}'),
                child: _buildGearboxAndArchSection(context, colors, profile),
              ),
          },
        ),
      ],
    );
  }

  Widget _buildEngineBaySection(
    BuildContext context,
    AppColorExtension colors,
    WordExamCarProfile profile,
  ) {
    final hotspots = hotspotsForCarModel(profile.carModel);
    final selectedSpec = hotspots.firstWhere(
      (h) => h.id == _selectedHotspot,
      orElse: () => hotspots.first,
    );

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.build_circle_outlined, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Schemat Komory Silnika 1:1 — ${profile.fullTitle}',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Dotknij punktu 1–5 na schemacie lub wybierz element poniżej, aby zobaczyć dokładne położenie i kolor korka.',
            style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 14),
          EngineBayInteractiveDiagram(
            carModel: profile.carModel,
            selectedHotspot: _selectedHotspot,
            onHotspotTap: (spec) {
              HapticService.selectionClick();
              setState(() {
                _selectedHotspot = spec.id;
              });
            },
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selectedSpec.id.accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selectedSpec.id.accentColor.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${selectedSpec.id.number}. ${selectedSpec.id.title}',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  selectedSpec.locationHint,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  selectedSpec.whatToSayToExaminer,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Położenie 4 zbiorników i bagnetu oleju + kolor nakrętki:',
            style: AppTypography.labelLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 10),
          for (final fluid in profile.engineFluids) ...[
            _EngineFluidCard(
              key: Key('fluid_card_${fluid.hotspotId.name}'),
              fluid: fluid,
              isSelected: _selectedHotspot == fluid.hotspotId,
              onTap: () {
                HapticService.selectionClick();
                setState(() {
                  _selectedHotspot = fluid.hotspotId;
                });
              },
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildLightsAndHoodSection(
    BuildContext context,
    AppColorExtension colors,
    WordExamCarProfile profile,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.car_repair_rounded, color: colors.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Otwieranie maski i zatrzask bezpieczeństwa',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _StepInstructionTile(
                stepNumber: '1',
                title: 'Dźwignia w kabinie',
                body: profile.hoodLeverLocation,
                accent: colors.primary,
              ),
              const SizedBox(height: 10),
              _StepInstructionTile(
                stepNumber: '2',
                title: 'Zatrzask pod przednią krawędzią maski',
                body: profile.hoodLatchDirection,
                accent: colors.warning,
              ),
              const SizedBox(height: 10),
              _StepInstructionTile(
                stepNumber: '3',
                title: 'Podpórka (tyczka) maski',
                body: profile.hoodPropRodNote,
                accent: colors.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lightbulb_outline_rounded, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Wszystkie 9 świateł zewnętrznych (${profile.fullTitle})',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: profile.lightSwitchStyle ==
                          LightSwitchStyle.dashboardRotaryDial
                      ? colors.warning.withValues(alpha: 0.14)
                      : colors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: profile.lightSwitchStyle ==
                            LightSwitchStyle.dashboardRotaryDial
                        ? colors.warning.withValues(alpha: 0.45)
                        : colors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.lightSwitchStyle.badge,
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile.lightSwitchStyle.description,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final light in profile.nineLights) ...[
                _LightInstructionRow(light: light),
                if (light.number < profile.nineLights.length)
                  Divider(height: 16, color: colors.border),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGearboxAndArchSection(
    BuildContext context,
    AppColorExtension colors,
    WordExamCarProfile profile,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.settings_input_component_rounded,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sprzęgło, bieg wsteczny (R) i wymiary na łuku',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colors.warning.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: 18,
                      color: colors.warning,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Jak wrzucić bieg wsteczny (R):',
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  profile.reverseGearMethod,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SpecDetailBlock(
            icon: Icons.speed_rounded,
            title: 'Specyfika sprzęgła i ruszania',
            body: profile.clutchCharacteristics,
          ),
          const SizedBox(height: 12),
          _SpecDetailBlock(
            icon: Icons.straighten_rounded,
            title: 'Wymiary zewnętrzne i promień skrętu',
            body:
                '${profile.dimensionsLabel}\n${profile.turningRadiusLabel}',
          ),
          const SizedBox(height: 12),
          _SpecDetailBlock(
            icon: Icons.turn_right_rounded,
            title: 'Wskazówki na łuk („rękaw”)',
            body: profile.archManeuverTips,
          ),
        ],
      ),
    );
  }
}

class _WordCarSelectorChip extends StatelessWidget {
  final int index;
  final WordExamCarProfile profile;
  final bool isSelected;
  final Duration animDuration;
  final VoidCallback onTap;

  const _WordCarSelectorChip({
    super.key,
    required this.index,
    required this.profile,
    required this.isSelected,
    required this.animDuration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${profile.fullTitle}, skrót $index',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: animDuration,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.primary
                  : colors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? colors.primary : colors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.22)
                        : colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$index',
                    style: AppTypography.labelSmall.copyWith(
                      color: isSelected ? Colors.white : colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  profile.fullTitle,
                  style: AppTypography.labelLarge.copyWith(
                    color: isSelected ? Colors.white : colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTabButton extends StatelessWidget {
  final WordCarGuideTab tab;
  final bool isSelected;
  final Duration animDuration;
  final VoidCallback onTap;

  const _SectionTabButton({
    super.key,
    required this.tab,
    required this.isSelected,
    required this.animDuration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: animDuration,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? colors.card : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                tab.icon,
                size: 16,
                color: isSelected ? colors.primary : colors.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tab.shortLabel,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: isSelected ? colors.textPrimary : colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  const _InfoPill({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: AppTypography.labelMedium.copyWith(color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _EngineFluidCard extends StatelessWidget {
  final WordCarEngineFluidSpec fluid;
  final bool isSelected;
  final VoidCallback onTap;

  const _EngineFluidCard({
    super.key,
    required this.fluid,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? fluid.capColor.withValues(alpha: 0.1)
                : colors.surfaceElevated.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? fluid.capColor : colors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: fluid.capColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${fluid.hotspotId.number}',
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fluid.hotspotId.title,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Położenie: ${fluid.positionLabel} • Korek: ${fluid.capColorLabel}',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      fluid.modelSpecificNote,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepInstructionTile extends StatelessWidget {
  final String stepNumber;
  final String title;
  final String body;
  final Color accent;

  const _StepInstructionTile({
    required this.stepNumber,
    required this.title,
    required this.body,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            stepNumber,
            style: AppTypography.labelMedium.copyWith(color: accent),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.labelLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LightInstructionRow extends StatelessWidget {
  final WordCarLightInstruction light;

  const _LightInstructionRow({required this.light});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: colors.border),
          ),
          child: Text(
            '${light.number}',
            style: AppTypography.labelSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      light.name,
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  if (light.requiresIgnitionOn)
                    Text(
                      'Zapłon ON',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.warning,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                light.howToTurnOn,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Wskazówka WORD: ${light.examinerCheckTip}',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpecDetailBlock extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _SpecDetailBlock({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceElevated.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
