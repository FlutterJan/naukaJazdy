import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Grupa kolorystyczna kontrolki na desce rozdzielczej samochodu egzaminacyjnego WORD.
enum OskWarningLightColorGroup {
  red(
    label: 'Czerwone (STOP)',
    shortTag: 'ZAKAZ JAZDY',
    description: 'Zakaz dalszej jazdy — natychmiast zatrzymaj pojazd w bezpiecznym miejscu.',
    accentColor: Color(0xFFEF4444),
  ),
  yellowAmber(
    label: 'Żółte / Pomarańczowe',
    shortTag: 'OSTROŻNOŚĆ',
    description: 'Informacyjno-ostrzegawcze — zachowaj ostrożność i skontroluj w serwisie.',
    accentColor: Color(0xFFF59E0B),
  ),
  greenBlue(
    label: 'Zielone i Niebieskie',
    shortTag: 'INFORMACJA',
    description: 'Informacyjne — sygnalizacja włączonych świateł zewnętrznych i asystentów.',
    accentColor: Color(0xFF22C55E),
  );

  final String label;
  final String shortTag;
  final String description;
  final Color accentColor;

  const OskWarningLightColorGroup({
    required this.label,
    required this.shortTag,
    required this.description,
    required this.accentColor,
  });
}

/// Identyfikator symbolu wektorowego rysowanego przez [OskDashboardWarningLightPainter].
enum OskWarningLightSymbol {
  // Czerwone (1–10)
  oilPressure,
  coolantTemp,
  brakeSystem,
  parkingBrake,
  batteryCharging,
  seatbelt,
  openDoor,
  airbag,
  powerSteeringRed,
  masterStop,

  // Żółte / Pomarańczowe (11–24)
  rearFogLight,
  abs,
  espAsr,
  checkEngine,
  tpms,
  glowPlugs,
  dpfFilter,
  lowFuel,
  washerFluid,
  brakePads,
  bulbFailure,
  iceWarning,
  startStopAmber,
  powerSteeringAmber,

  // Zielone i Niebieskie (25–32)
  positionLights,
  lowBeam,
  drlLights,
  frontFogLights,
  turnLeft,
  turnRight,
  cruiseControl,
  highBeam,
}

/// Model pojedynczej kontrolki deski rozdzielczej w symulatorze WORD.
@immutable
class OskDashboardWarningLight {
  final int number;
  final String id;
  final String name;
  final OskWarningLightColorGroup group;
  final OskWarningLightSymbol symbol;
  final Color activeColor;
  final String meaning;
  final String wordExamRule;
  final bool canContinueDriving;
  final String examTrap;
  final String quizCorrectAction;
  final List<String> quizDistractors;

  const OskDashboardWarningLight({
    required this.number,
    required this.id,
    required this.name,
    required this.group,
    required this.symbol,
    required this.activeColor,
    required this.meaning,
    required this.wordExamRule,
    required this.canContinueDriving,
    required this.examTrap,
    required this.quizCorrectAction,
    required this.quizDistractors,
  });
}

/// Pytanie w trybie Szybkiego Egzaminu z Kontrolek (10 pytań).
@immutable
class OskWarningLightQuizQuestion {
  final OskDashboardWarningLight light;
  final List<String> options;
  final int correctOptionIndex;

  const OskWarningLightQuizQuestion({
    required this.light,
    required this.options,
    required this.correctOptionIndex,
  });
}

const Color _redLed = Color(0xFFEF4444);
const Color _amberLed = Color(0xFFF59E0B);
const Color _greenLed = Color(0xFF22C55E);
const Color _blueLed = Color(0xFF3B82F6);

/// Kompletny katalog 32 kontrolek ostrzegawczych i informacyjnych samochodu egzaminacyjnego WORD.
const List<OskDashboardWarningLight> oskDashboardWarningLights32 = <OskDashboardWarningLight>[
  // ==================== 🔴 CZERWONE (1–10) ====================
  OskDashboardWarningLight(
    number: 1,
    id: 'oil_pressure',
    name: 'Niskie ciśnienie oleju silnikowego',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.oilPressure,
    activeColor: _redLed,
    meaning:
        'Czerwona oliwiarka zapalona przy pracującym silniku oznacza krytycznie niskie ciśnienie lub brak smarowania w układzie olejowym.',
    wordExamRule:
        'NIE WOLNO kontynuować jazdy. Natychmiast bezpiecznie zatrzymaj pojazd na poboczu i wyłącz silnik, aby uniknąć jego zatarcia.',
    canContinueDriving: false,
    examTrap:
        'Pytania WORD podsuwają odpowiedź „dojedź spokojnie do najbliższej stacji paliw” — to BŁĄD! Silnik bez ciśnienia oleju zaciera się w kilkanaście sekund.',
    quizCorrectAction: 'Natychmiast bezpiecznie zatrzymać pojazd i wyłączyć silnik.',
    quizDistractors: [
      'Kontynuować jazdę z małą prędkością do najbliższego serwisu.',
      'Dodać gazu, aby zwiększyć ciśnienie w pompie oleju.',
      'Zignorować kontrolkę, jeśli temperatura silnika jest w normie.',
    ],
  ),
  OskDashboardWarningLight(
    number: 2,
    id: 'coolant_temp',
    name: 'Zbyt wysoka temperatura / brak płynu chłodzącego',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.coolantTemp,
    activeColor: _redLed,
    meaning:
        'Czerwony termometr zanurzony w falach oznacza przegrzanie silnika lub krytycznie niski poziom płynu chłodzącego.',
    wordExamRule:
        'NIE WOLNO kontynuować jazdy. Zatrzymaj się bezpiecznie i wyłącz silnik. Nie odkręcaj korka zbiorniczka wyrównawczego na gorącym silniku (grozi poparzeniem!).',
    canContinueDriving: false,
    examTrap:
        'WORD często pyta, czy można od razu odkręcić korek chłodnicy/zbiorniczka — NIGDY na gorącym silniku z powodu wysokiego ciśnienia pary.',
    quizCorrectAction: 'Bezpiecznie zatrzymać pojazd, wyłączyć silnik i odczekać aż ostygnie.',
    quizDistractors: [
      'Natychmiast odkręcić korek zbiorniczka płynu i dolać zimnej wody.',
      'Jechać dalej na wysokich obrotach, aby pęd powietrza schłodził silnik.',
      'Wyłączyć światła mijania, by odciążyć układ chłodzenia.',
    ],
  ),
  OskDashboardWarningLight(
    number: 3,
    id: 'brake_system',
    name: 'Awaria układu hamulcowego / niski płyn (!)',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.brakeSystem,
    activeColor: _redLed,
    meaning:
        'Czerwone kółko z wykrzyknikiem (!) informuje o krytycznie niskim poziomie płynu hamulcowego lub poważnej usterce układu hamulcowego.',
    wordExamRule:
        'NIE WOLNO kontynuować jazdy (chyba że świeci wyłącznie z powodu zaciągniętego hamulca ręcznego przed ruszeniem). W czasie jazdy oznacza utratę skuteczności hamowania.',
    canContinueDriving: false,
    examTrap:
        'Kursanci mylą symbol (!) z kontrolką zużycia klocków (żółta) albo z ABS (żółta). Czerwone (!) w trakcie jazdy to bezwzględny zakaz jazdy.',
    quizCorrectAction: 'Natychmiast bezpiecznie zatrzymać pojazd i nie kontynuować jazdy.',
    quizDistractors: [
      'Kontynuować jazdę, hamując wyłącznie silnikiem aż do domu.',
      'Zignorować, ponieważ system ABS przejmuje pełne hamowanie.',
      'Dolać płynu do spryskiwaczy i ruszyć dalej.',
    ],
  ),
  OskDashboardWarningLight(
    number: 4,
    id: 'parking_brake',
    name: 'Zaciągnięty hamulec postojowy (P)',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.parkingBrake,
    activeColor: _redLed,
    meaning:
        'Litera (P) w czerwonym okręgu oznacza aktywny (zaciągnięty) hamulec postojowy / awaryjny lub usterkę elektrycznego hamulca EPB.',
    wordExamRule:
        'Przed ruszeniem na placu manewrowym WORD musisz całkowicie zwolnić hamulec postojowy. Jazda na zaciągniętym hamulcu grozi przegrzaniem hamulców i oblaniem zadania.',
    canContinueDriving: false,
    examTrap:
        'Na placu manewrowym w stresie kursanci ruszają z lekko zaciągniętym ręcznym — kontrolka (P) świeci wtedy na czerwono, a auto stawia opór.',
    quizCorrectAction: 'Zwolnić hamulec postojowy przed ruszeniem; jeśli świeci w czasie jazdy mimo zwolnienia — zatrzymać się.',
    quizDistractors: [
      'Zwiększyć obroty silnika, aby hamulec sam się odblokował podczas jazdy.',
      'Kontynuować egzamin — kontrolka zgaśnie po przekroczeniu 50 km/h.',
      'Włączyć światła awaryjne i jechać dalej normalnym tempem.',
    ],
  ),
  OskDashboardWarningLight(
    number: 5,
    id: 'battery_charging',
    name: 'Brak ładowania akumulatora / awaria alternatora',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.batteryCharging,
    activeColor: _redLed,
    meaning:
        'Czerwony akumulator [- +] oznacza brak ładowania akumulatora przez alternator (np. zerwany pasek napędowy lub uszkodzony alternator).',
    wordExamRule:
        'NIE WOLNO kontynuować dalszej jazdy. Auto pobiera prąd wyłącznie z akumulatora — w każdej chwili może zgasnąć silnik, zniknąć wspomaganie i światła.',
    canContinueDriving: false,
    examTrap:
        'Haczyk WORD: zerwany pasek alternatora w wielu autach napędza też pompę wody — dalsza jazda powoduje błyskawiczne przegrzanie silnika.',
    quizCorrectAction: 'Zjechać w bezpieczne miejsce, wyłączyć odbiorniki prądu i unieruchomić pojazd.',
    quizDistractors: [
      'Włączyć światła drogowe, aby szybciej naładować akumulator.',
      'Jechać dalej, ponieważ naładowany akumulator wystarczy na kilka dni jazdy.',
      'Wyłączyć silnik podczas jazdy z górki i toczyć się na luzie.',
    ],
  ),
  OskDashboardWarningLight(
    number: 6,
    id: 'seatbelt',
    name: 'Niezapięte pasy bezpieczeństwa',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.seatbelt,
    activeColor: _redLed,
    meaning:
        'Sylwetka osoby z pasem oznacza, że kierowca lub pasażer nie ma zapiętego pasa bezpieczeństwa.',
    wordExamRule:
        'Na egzaminie WORD masz bezwzględny obowiązek zapiąć pasy PRZED ruszeniem (nawet na placu manewrowym przy zadaniu nr 2 „jazda pasem ruchu”).',
    canContinueDriving: false,
    examTrap:
        'Wielu kursantów myśli, że na placu manewrowym pasy nie są wymagane — błąd! Brak zapiętych pasów może skutkować przerwaniem egzaminu.',
    quizCorrectAction: 'Natychmiast zatrzymać pojazd w bezpiecznym miejscu i zapiąć pasy bezpieczeństwa.',
    quizDistractors: [
      'Na placu manewrowym i w terenie zabudowanym jazda bez pasów jest dozwolona.',
      'Wystarczy przełożyć pas za plecami, aby uciszyć sygnał dźwiękowy.',
      'Zapiąć pas dopiero po wyjechaniu z placu manewrowego na miasto.',
    ],
  ),
  OskDashboardWarningLight(
    number: 7,
    id: 'open_door',
    name: 'Niedomknięte drzwi lub pokrywa silnika/bagażnika',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.openDoor,
    activeColor: _redLed,
    meaning:
        'Ikona samochodu z otwartymi drzwiami (lub maską/klapą) sygnalizuje brak pełnego zatrzaśnięcia zamka.',
    wordExamRule:
        'NIE WOLNO ruszać ani kontynuować jazdy z niedomkniętymi drzwiami lub pokrywą silnika. Zatrzymaj się bezpiecznie i dokładnie domknij drzwi/klapę.',
    canContinueDriving: false,
    examTrap:
        'Po sprawdzeniu płynów pod maską w Zadaniu 1 WORD upewnij się, że pokrywa silnika jest zatrzaśnięta i kontrolka zgasła!',
    quizCorrectAction: 'Zatrzymać się w bezpiecznym miejscu i dokładnie domknąć drzwi lub pokrywę.',
    quizDistractors: [
      'Kontynuować jazdę do końca egzaminu i domknąć drzwi po zaparkowaniu.',
      'Przytrzymać drzwi ręką podczas skrętu.',
      'Zwiększyć prędkość, aby pęd powietrza docisnął pokrywę silnika.',
    ],
  ),
  OskDashboardWarningLight(
    number: 8,
    id: 'airbag',
    name: 'Awaria poduszki powietrznej Airbag / SRS',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.airbag,
    activeColor: _redLed,
    meaning:
        'Pasażer z okręgiem przed sobą oznacza usterkę systemu poduszek powietrznych lub napinaczy pasów (SRS).',
    wordExamRule:
        'Poduszki mogą nie zadziałać w razie zderzenia albo wystrzelić samoczynnie. Należy przerwać jazdę i skonsultować usterkę w serwisie; auto nie spełnia wymogów bezpieczeństwa.',
    canContinueDriving: false,
    examTrap:
        'Czerwona kontrolka SRS po teście zapłonu musi zgasnąć. Jeśli świeci ciągle lub miga — układ bezpieczeństwa biernego jest niesprawny.',
    quizCorrectAction: 'Zaprzestać dalszej jazdy w ramach bezpiecznej eksploatacji i usunąć usterkę w serwisie.',
    quizDistractors: [
      'Oznacza to, że poduszka powietrzna właśnie się uzbroiła do jazdy.',
      'Dotyczy wyłącznie klimatyzacji i nawiewu na szybę.',
      'Jest to normalna kontrolka informująca o zapiętych pasach.',
    ],
  ),
  OskDashboardWarningLight(
    number: 9,
    id: 'power_steering_red',
    name: 'Awaria układu wspomagania kierownicy',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.powerSteeringRed,
    activeColor: _redLed,
    meaning:
        'Czerwona kierownica z wykrzyknikiem (!) oznacza całkowitą utratę wspomagania układu kierowniczego lub awarię kolumny kierowniczej.',
    wordExamRule:
        'NIE WOLNO kontynuować jazdy. Kierownica stawia bardzo duży opór, szczególnie przy małych prędkościach i manewrach, co grozi utratą panowania nad pojazdem.',
    canContinueDriving: false,
    examTrap:
        'Uwaga na kolor! Żółta kierownica z (!) to ograniczone wspomaganie (można ostrożnie dojechać do serwisu), a CZERWONA kierownica z (!) to całkowita awaria i zakaz jazdy.',
    quizCorrectAction: 'Bezpiecznie zatrzymać pojazd i nie kontynuować jazdy z niesprawnym układem kierowniczym.',
    quizDistractors: [
      'Kontynuować jazdę z dużą prędkością, bo wtedy kierownica kręci się lżej.',
      'Wyłączyć silnik podczas jazdy, aby zresetować komputer wspomagania.',
      'Jest to jedynie przypomnienie o ustawieniu zbieżności kół.',
    ],
  ),
  OskDashboardWarningLight(
    number: 10,
    id: 'master_stop',
    name: 'Krytyczna usterka pojazdu (STOP)',
    group: OskWarningLightColorGroup.red,
    symbol: OskWarningLightSymbol.masterStop,
    activeColor: _redLed,
    meaning:
        'Czerwona kontrolka STOP (często towarzyszy jej inna kontrolka awarii) oznacza poważne zagrożenie bezpieczeństwa lub uszkodzenie podzespołu.',
    wordExamRule:
        'Bezwzględny zakaz dalszej jazdy. Natychmiast zatrzymaj pojazd w bezpiecznym miejscu i wyłącz silnik.',
    canContinueDriving: false,
    examTrap:
        'W autach francuskich/wielu modelach egzaminacyjnych kontrolka STOP zapala się razem z usterką ciśnienia oleju lub hamulców.',
    quizCorrectAction: 'Natychmiast bezpiecznie zatrzymać pojazd i wyłączyć silnik.',
    quizDistractors: [
      'Zatrzymać się wyłącznie przed znakiem B-20 STOP.',
      'Jechać dalej, jeśli nie słychać nietypowych odgłosów z silnika.',
      'Zresetować licznik przebiegu dziennego i kontynuować jazdę.',
    ],
  ),

  // ==================== 🟡 ŻÓŁTE / POMARAŃCZOWE (11–24) ====================
  OskDashboardWarningLight(
    number: 11,
    id: 'rear_fog_light',
    name: 'Światło przeciwmgłowe tylne',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.rearFogLight,
    activeColor: _amberLed,
    meaning:
        'Pomarańczowa/żółta ikona reflektora z POZIOMYMI kreskami skierowanymi w PRAWO przeciętymi falą oznacza włączone tylne światło przeciwmgłowe.',
    wordExamRule:
        'Wolno używać WYŁĄCZNIE przy zmniejszonej przejrzystości powietrza ograniczającej widoczność poniżej 50 metrów. Gdy widoczność się poprawi — musisz je natychmiast wyłączyć!',
    canContinueDriving: true,
    examTrap:
        'Klasyczny haczyk WORD: tylne światło przeciwmgłowe ma kolor POMARAŃCZOWY/ŻÓŁTY i kreski w PRAWO; przednie ma kolor ZIELONY i skośne kreski w LEWO!',
    quizCorrectAction: 'Sprawdzić widoczność — wyłączyć natychmiast, jeśli widoczność przekracza 50 metrów.',
    quizDistractors: [
      'Zostawić włączone przez cały czas w nocy, aby poprawić widoczność auta.',
      'Zatrzymać się natychmiast — to awaria tylnego oświetlenia.',
      'Włączać zawsze podczas zwykłego deszczu niezależnie od widoczności.',
    ],
  ),
  OskDashboardWarningLight(
    number: 12,
    id: 'abs',
    name: 'Awaria systemu ABS',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.abs,
    activeColor: _amberLed,
    meaning:
        'Żółty napis ABS oznacza usterkę systemu zapobiegającego blokowaniu kół podczas hamowania.',
    wordExamRule:
        'Hamulce zasadnicze nadal działają, więc można ostrożnie kontynuować jazdę do serwisu, pamiętając o możliwości zablokowania kół przy ostrym hamowaniu (szczególnie na śliskim).',
    canContinueDriving: true,
    examTrap:
        'Jeśli ABS świeci sam na żółto — można ostrożnie jechać. Jeśli świeci RAZEM z czerwoną kontrolką hamulców (!) — ZAKAZ JAZDY!',
    quizCorrectAction: 'Zachować szczególną ostrożność (koła mogą się blokować przy hamowaniu) i udać się do serwisu.',
    quizDistractors: [
      'Pojazd nie ma żadnych hamulców — natychmiast wyskoczyć z auta.',
      'System ABS jest właśnie aktywny i pomaga skręcać.',
      'Zwiększyć prędkość, aby osuszyć tarcze hamulcowe.',
    ],
  ),
  OskDashboardWarningLight(
    number: 13,
    id: 'esp_asr',
    name: 'System stabilizacji toru jazdy ESP / ASR',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.espAsr,
    activeColor: _amberLed,
    meaning:
        'Ikona samochodu na śliskich śladach: MIGANIE podczas jazdy oznacza aktywną interwencję układu ESP/ASR (poślizg!); ŚWIECENIE CIĄGŁE oznacza usterkę lub wyłączenie systemu.',
    wordExamRule:
        'Gdy miga — zdejmij nogę z gazu i dostosuj prędkość do śliskiej nawierzchni. Gdy świeci stale — jedź ostrożnie i sprawdź system w serwisie.',
    canContinueDriving: true,
    examTrap:
        'WORD pyta o różnicę między miganiem a świeceniem ciągłym: miganie = system właśnie ratuje Cię z poślizgu, nie jest zepsuty!',
    quizCorrectAction: 'Dostosować prędkość do warunków (zwolnić na śliskim), a przy stałym świeceniu skontrolować system w serwisie.',
    quizDistractors: [
      'Natychmiast wyłączyć silnik na środku skrzyżowania.',
      'Dodać gazu na zakręcie, żeby wyłączyć kontrolę trakcji.',
      'Kontrolka informuje o włączonych wycieraczkach automatycznych.',
    ],
  ),
  OskDashboardWarningLight(
    number: 14,
    id: 'check_engine',
    name: 'Check Engine (układ sterowania silnikiem)',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.checkEngine,
    activeColor: _amberLed,
    meaning:
        'Żółty zarys silnika sygnalizuje usterkę układu wtryskowego, zapłonowego lub systemu oczyszczania spalin.',
    wordExamRule:
        'Jeśli świeci stale i silnik pracuje normalnie — możesz ostrożnie kontynuować jazdę do serwisu. Jeśli MIGA i silnik szarpie — ogranicz obciążenie lub zatrzymaj się, by nie zniszczyć katalizatora.',
    canContinueDriving: true,
    examTrap:
        'Częsta pułapka: Check Engine może zapalić się nawet od niedokręconego korka wlewu paliwa lub usterki sondy lambda — w przeciwieństwie do oliwiarki nie oznacza braku oleju.',
    quizCorrectAction: 'Zachować ostrożność, unikać wysokich obrotów i udać się do serwisu na diagnostykę.',
    quizDistractors: [
      'Natychmiast dolać oleju silnikowego pod sam korek.',
      'Jest to normalna kontrolka informująca o włączonym silniku.',
      'Oznacza przegrzanie płynu hamulcowego.',
    ],
  ),
  OskDashboardWarningLight(
    number: 15,
    id: 'tpms',
    name: 'Niskie ciśnienie w oponach (TPMS)',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.tpms,
    activeColor: _amberLed,
    meaning:
        'Przekrój opony z wykrzyknikiem informuje o spadku ciśnienia powietrza w co najmniej jednym kole lub przebiciu opony.',
    wordExamRule:
        'Zwolnij, zatrzymaj się w bezpiecznym miejscu i sprawdź wizualnie koła. Jeśli opona nie jest na feldze, dojedź ostrożnie do kompresora i uzupełnij ciśnienie.',
    canContinueDriving: true,
    examTrap:
        'Zbyt niskie ciśnienie wydłuża drogę hamowania, pogarsza sterowność i zwiększa zużycie paliwa — częste pytanie z Eco-Drivingu i bezpieczeństwa.',
    quizCorrectAction: 'Zwolnić, bezpiecznie skontrolować opony i jak najszybciej uzupełnić ciśnienie.',
    quizDistractors: [
      'Kontynuować jazdę autostradową 140 km/h, aż opony się rozgrzeją.',
      'Spuścić powietrze z pozostałych kół dla wyrównania poziomu.',
      'Oznacza to zużycie wycieraczek przedniej szyby.',
    ],
  ),
  OskDashboardWarningLight(
    number: 16,
    id: 'glow_plugs',
    name: 'Świece żarowe (silnik Diesla)',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.glowPlugs,
    activeColor: _amberLed,
    meaning:
        'Żółta spirala oznacza podgrzewanie komór spalania świecami żarowymi przed rozruchem silnika wysokoprężnego (Diesla).',
    wordExamRule:
        'Przed uruchomieniem rozrusznika poczekaj, aż spirala ZGAŚNIE. Jeśli kontrolka miga w trakcie jazdy, oznacza usterkę elektroniki silnika.',
    canContinueDriving: true,
    examTrap:
        'W pytaniach WORD pojawia się jako „spirala” — przed startem silnika Diesla należy odczekać do jej zgaśnięcia przed przekręceniem kluczyka na rozruch.',
    quizCorrectAction: 'Przed rozruchem odczekać do zgaśnięcia kontrolki; jeśli miga w czasie jazdy — skontrolować w serwisie.',
    quizDistractors: [
      'Natychmiast włączyć ogrzewanie tylnej szyby.',
      'Oznacza włączone światła przeciwmgłowe przednie.',
      'Zakaz jazdy — w silniku zapaliła się instalacja elektryczna.',
    ],
  ),
  OskDashboardWarningLight(
    number: 17,
    id: 'dpf_filter',
    name: 'Filtr cząstek stałych (DPF / GPF)',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.dpfFilter,
    activeColor: _amberLed,
    meaning:
        'Prostokąt z kropkami (sadza) i wydechem oznacza zapełnienie filtra cząstek stałych i konieczność jego wypalenia (regeneracji).',
    wordExamRule:
        'Można kontynuować jazdę — zaleca się przejazd przez ok. 15–20 minut ze stałą prędkością poza miastem (zgodnie z instrukcją pojazdu), aby dopalić sadzę.',
    canContinueDriving: true,
    examTrap:
        'Zgaszenie silnika w trakcie aktywnej regeneracji DPF przerywa proces i przy kolejnym starcie może doprowadzić do trybu awaryjnego.',
    quizCorrectAction: 'Kontynuować płynną jazdę (najlepiej poza miastem) w celu wypalenia filtra lub odwiedzić serwis.',
    quizDistractors: [
      'Natychmiast wyłączyć silnik i dolać płynu do spryskiwaczy.',
      'Oznacza to wyciek paliwa z baku.',
      'Zakaz dalszej jazdy — grozi natychmiastowym zatarciem hamulców.',
    ],
  ),
  OskDashboardWarningLight(
    number: 18,
    id: 'low_fuel',
    name: 'Rezerwa paliwa',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.lowFuel,
    activeColor: _amberLed,
    meaning:
        'Ikona dystrybutora paliwa oznacza niski poziom paliwa w zbiorniku (zwykle zapas na ok. 50–80 km).',
    wordExamRule:
        'Można kontynuować jazdę do najbliższej stacji paliw. Pamiętaj o trójkącie przy ikonie — często wskazuje on stronę pojazdu, po której znajduje się wlew paliwa.',
    canContinueDriving: true,
    examTrap:
        'Na egzaminie na autostradzie lub ekspresówce zabraknięcie paliwa i zatrzymanie na pasie awaryjnym z własnej winy stwarza poważne zagrożenie.',
    quizCorrectAction: 'Kontynuować ostrożnie jazdę i zatankować pojazd na najbliższej stacji paliw.',
    quizDistractors: [
      'Natychmiast zatrzymać pojazd na pasie ruchu i wezwać lawetę.',
      'Dodać wody do zbiornika paliwa, aby zwiększyć zasięg.',
      'Oznacza to włączone ogrzewanie fotela kierowcy.',
    ],
  ),
  OskDashboardWarningLight(
    number: 19,
    id: 'washer_fluid',
    name: 'Niski poziom płynu do spryskiwaczy',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.washerFluid,
    activeColor: _amberLed,
    meaning:
        'Ikona przedniej szyby z dwoma strumieniami płynu oznacza kończący się płyn w zbiorniczku spryskiwaczy.',
    wordExamRule:
        'Można kontynuować jazdę, ale należy jak najszybciej uzupełnić płyn (brudna szyba bez spryskiwacza ogranicza widoczność i może skutkować mandatem lub przerwaniem egzaminu).',
    canContinueDriving: true,
    examTrap:
        'W Zadaniu 1 WORD kursanci mylą symbol spryskiwaczy (szyba z łukiem i strumieniem) z wycieraczkami lub z kontrolką płynu chłodzącego (termometr w falach!).',
    quizCorrectAction: 'Można kontynuować jazdę i przy najbliższej okazji uzupełnić płyn do spryskiwaczy.',
    quizDistractors: [
      'Natychmiast wyłączyć silnik — grozi zatarciem pompy wody.',
      'Jest to kontrolka niskiego poziomu płynu chłodniczego.',
      'Zabrania się włączania wycieraczek do czasu wizyty w serwisie.',
    ],
  ),
  OskDashboardWarningLight(
    number: 20,
    id: 'brake_pads',
    name: 'Zużycie klocków hamulcowych',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.brakePads,
    activeColor: _amberLed,
    meaning:
        'Żółte kółko z przerywanymi łukami po bokach oznacza osiągnięcie granicznego zużycia okładzin klocków hamulcowych.',
    wordExamRule:
        'Można ostrożnie kontynuować jazdę, jednak należy niezwłocznie udać się do warsztatu w celu wymiany klocków, zanim uszkodzą tarcze hamulcowe.',
    canContinueDriving: true,
    examTrap:
        'Odróżniaj: przerywane łuki po bokach koła (żółte) = zużyte klocki; ciągłe łuki + (!) w środku (czerwone) = awaria układu hamulcowego / brak płynu!',
    quizCorrectAction: 'Ostrożnie dojechać i jak najszybciej wymienić klocki hamulcowe w serwisie.',
    quizDistractors: [
      'Natychmiast odciąć zasilanie hamulców.',
      'Oznacza to załączony hamulec postojowy.',
      'Jest to kontrolka zużycia bieżnika opon.',
    ],
  ),
  OskDashboardWarningLight(
    number: 21,
    id: 'bulb_failure',
    name: 'Przepalona żarówka oświetlenia zewnętrznego',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.bulbFailure,
    activeColor: _amberLed,
    meaning:
        'Żółta żarówka z wykrzyknikiem (!) informuje o przepaleniu żarówki światła zewnętrznego (np. mijania, stopu, pozycyjnego lub kierunkowskazu).',
    wordExamRule:
        'Sprawdź na bezpiecznym postoju, które światło nie działa. Jazda bez sprawnego światła mijania lub stopu jest wykroczeniem i uniemożliwia zdanie egzaminu WORD.',
    canContinueDriving: true,
    examTrap:
        'Jeśli przepaliła się żarówka światła mijania w dzień (gdy sprawne są DRL) lub stopu — na egzaminie w Zadaniu 1 musisz wiedzieć, jak sprawdzić i rozpoznać brak światła!',
    quizCorrectAction: 'Bezpiecznie zatrzymać się, sprawdzić które światło nie działa i wymienić żarówkę.',
    quizDistractors: [
      'Włączyć światła drogowe zamiast mijania i kontynuować jazdę w mieście.',
      'Kontrolka oznacza maksymalne rozświetlenie zegarów w kabinie.',
      'Zignorować całkowicie — oświetlenie zewnętrzne nie podlega kontroli.',
    ],
  ),
  OskDashboardWarningLight(
    number: 22,
    id: 'ice_warning',
    name: 'Ostrzeżenie o niskiej temperaturze / oblodzeniu',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.iceWarning,
    activeColor: _amberLed,
    meaning:
        'Płatek śniegu (zwykle zapala się przy temperaturze zewnętrznej <= +4°C) ostrzega o możliwym oblodzeniu nawierzchni (gołoledzi).',
    wordExamRule:
        'Można kontynuować jazdę — zachowaj szczególną ostrożność na mostach, wiaduktach i w lasach, zwiększ odstęp i unikaj gwałtownych manewrów.',
    canContinueDriving: true,
    examTrap:
        'To NIE jest kontrolka włączonej klimatyzacji! Płatek śniegu na zegarach ostrzega przed śliską nawierzchnią przy temperaturze około 0..+4°C.',
    quizCorrectAction: 'Zwolnić, zwiększyć odstęp i zachować ostrożność ze względu na możliwe oblodzenie jezdni.',
    quizDistractors: [
      'Włączyć maksymalne chłodzenie klimatyzacji w kabinie.',
      'Natychmiast zatrzymać pojazd z powodu awarii chłodnicy.',
      'Kontrolka oznacza włączone podgrzewanie tylnej szyby.',
    ],
  ),
  OskDashboardWarningLight(
    number: 23,
    id: 'start_stop_amber',
    name: 'System Start-Stop niedostępny / usterka',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.startStopAmber,
    activeColor: _amberLed,
    meaning:
        'Żółte lub przekreślone (A) w strzałce oznacza, że system automatycznego wyłączania silnika Start-Stop jest wyłączony, niedostępny lub wymaga serwisu.',
    wordExamRule:
        'Można bezpiecznie kontynuować jazdę. Czasowo system nie gasi silnika na postoju np. z powodu słabego akumulatora, niskiej temperatury lub niezapiętych pasów.',
    canContinueDriving: true,
    examTrap:
        'Na egzaminie WORD nie panikuj, gdy Start-Stop sam zgasi lub nie zgasi auta na światłach — żółte (A) nie jest zakazem jazdy.',
    quizCorrectAction: 'Kontynuować jazdę normalnie; przy stałej usterce sprawdzić stan akumulatora w serwisie.',
    quizDistractors: [
      'Natychmiast wyłączyć silnik przyciskiem START podczas jazdy.',
      'Oznacza to automatyczną blokadę skrzyni biegów.',
      'Zakaz wjazdu na skrzyżowanie o ruchu okrężnym.',
    ],
  ),
  OskDashboardWarningLight(
    number: 24,
    id: 'power_steering_amber',
    name: 'Ograniczone wspomaganie kierownicy',
    group: OskWarningLightColorGroup.yellowAmber,
    symbol: OskWarningLightSymbol.powerSteeringAmber,
    activeColor: _amberLed,
    meaning:
        'Żółta kierownica z wykrzyknikiem (!) informuje o częściowym ograniczeniu siły wspomagania kierownicy lub potrzebie kalibracji czujnika kąta skrętu.',
    wordExamRule:
        'Można ostrożnie dojechać do serwisu, pamiętając o większej sile potrzebnej do kręcenia kierownicą (w przeciwieństwie do czerwonej kierownicy oznaczającej całkowity zakaz jazdy).',
    canContinueDriving: true,
    examTrap:
        'WORD sprawdza rozróżnienie kolorów: żółta kierownica = jedź ostrożnie do serwisu; czerwona kierownica = natychmiast zatrzymaj pojazd.',
    quizCorrectAction: 'Zachować ostrożność (kierownica może pracować ciężej) i udać się do serwisu.',
    quizDistractors: [
      'Włączyć tempomat, aby auto samo utrzymywało tor jazdy.',
      'Zwolnić pasy bezpieczeństwa na czas skręcania.',
      'Kontrolka oznacza aktywny tryb sportowy zawieszenia.',
    ],
  ),

  // ==================== 🟢🔵 ZIELONE I NIEBIESKIE (25–32) ====================
  OskDashboardWarningLight(
    number: 25,
    id: 'position_lights',
    name: 'Światła pozycyjne',
    group: OskWarningLightColorGroup.greenBlue,
    symbol: OskWarningLightSymbol.positionLights,
    activeColor: _greenLed,
    meaning:
        'Dwa zielone reflektory skierowane w przeciwne strony oznaczają włączone światła pozycyjne (przód i tył + podświetlenie tablicy rejestracyjnej).',
    wordExamRule:
        'Na światłach pozycyjnych NIE WOLNO jeździć! Służą one wyłącznie do oznaczania pojazdu podczas postoju w warunkach niedostatecznej widoczności.',
    canContinueDriving: true,
    examTrap:
        'Największy błąd na placu WORD: kursant przekręca manetkę o jeden klik, widzi zieloną ikonkę dwóch żarówek i myśli, że ma światła mijania — a to tylko pozycyjne!',
    quizCorrectAction: 'Upewnić się, że włączone są również światła mijania (lub dzienne w dzień) przed ruszeniem.',
    quizDistractors: [
      'Można na nich jechać w nocy po terenie zabudowanym.',
      'Zastępują światła drogowe na autostradzie.',
      'Są to światła ostrzegawcze używane wyłącznie przy holowaniu.',
    ],
  ),
  OskDashboardWarningLight(
    number: 26,
    id: 'low_beam',
    name: 'Światła mijania',
    group: OskWarningLightColorGroup.greenBlue,
    symbol: OskWarningLightSymbol.lowBeam,
    activeColor: _greenLed,
    meaning:
        'Zielony reflektor ze SKOŚNYMI kreskami skierowanymi w dół (w lewo) oznacza włączone podstawowe światła mijania.',
    wordExamRule:
        'Obowiązkowe przez całą dobę (w dzień dopuszczalne dzienne przy normalnej przejrzystości). Na egzaminie WORD w Zadaniu 1 musisz je włączyć i wskazać na zewnątrz auta.',
    canContinueDriving: true,
    examTrap:
        'Uwaga: w wielu autach po włączeniu świateł mijania w dzień kontrolka nie świeci osobno, jeśli świeci już zielona ikona świateł pozycyjnych (zależnie od modelu, np. Toyota/Hyundai).',
    quizCorrectAction: 'Kontynuować bezpiecznie jazdę — włączone jest prawidłowe oświetlenie do jazdy.',
    quizDistractors: [
      'Wyłączyć je natychmiast po zmierzchu, aby nie oślepiać innych.',
      'Są to światła przeciwmgłowe tylne.',
      'Używać wyłącznie w tunelach dłuższych niż 500 m.',
    ],
  ),
  OskDashboardWarningLight(
    number: 27,
    id: 'drl_lights',
    name: 'Światła do jazdy dziennej (DRL)',
    group: OskWarningLightColorGroup.greenBlue,
    symbol: OskWarningLightSymbol.drlLights,
    activeColor: _greenLed,
    meaning:
        'Zielony symbol słońca / reflektora DRL oznacza włączone przednie światła do jazdy dziennej.',
    wordExamRule:
        'Dozwolone wyłącznie od świtu do zmierzchu w warunkach NORMALNEJ przejrzystości powietrza. W tunelu, w nocy, we mgle lub podczas ulewy musisz przełączyć na światła mijania!',
    canContinueDriving: true,
    examTrap:
        'Na światłach DRL NIE świecą tylne światła pozycyjne! Wjazd na DRL w mgłę lub do tunelu na egzaminie WORD oznacza błąd.',
    quizCorrectAction: 'Używać w dzień przy dobrej widoczności; w tunelu, mgle lub po zmierzchu przełączyć na światła mijania.',
    quizDistractors: [
      'Światła DRL zapalają również tylne lampy pozycyjne i przeciwmgłowe.',
      'Można na nich jeździć w nocy na oświetlonych ulicach w mieście.',
      'Są zakazane poza obszarem zabudowanym.',
    ],
  ),
  OskDashboardWarningLight(
    number: 28,
    id: 'front_fog_lights',
    name: 'Światła przeciwmgłowe przednie',
    group: OskWarningLightColorGroup.greenBlue,
    symbol: OskWarningLightSymbol.frontFogLights,
    activeColor: _greenLed,
    meaning:
        'Zielony reflektor ze skośnymi kreskami w dół przeciętymi pionową falą oznacza włączone przednie światła przeciwmgłowe.',
    wordExamRule:
        'Można ich używać w warunkach zmniejszonej przejrzystości powietrza (mgła, ulewa, śnieżyca) oraz od zmierzchu do świtu na drodze krętej oznaczonej odpowiednim znakiem.',
    canContinueDriving: true,
    examTrap:
        'Nie myl z tylnym przeciwmgłowym! Przednie jest ZIELONE (skośne kreski w lewo + fala), a tylne jest POMARAŃCZOWE (poziome kreski w prawo + fala).',
    quizCorrectAction: 'Używać wyłącznie przy zmniejszonej przejrzystości powietrza lub nocą na drodze krętej z odpowiednim znakiem.',
    quizDistractors: [
      'Używać zawsze w słoneczny dzień zamiast świateł dziennych.',
      'Można ich używać tylko przy widoczności poniżej 10 metrów.',
      'Zastępują one kierunkowskazy podczas zmiany pasa.',
    ],
  ),
  OskDashboardWarningLight(
    number: 29,
    id: 'turn_left',
    name: 'Kierunkowskaz lewy',
    group: OskWarningLightColorGroup.greenBlue,
    symbol: OskWarningLightSymbol.turnLeft,
    activeColor: _greenLed,
    meaning:
        'Migająca zielona strzałka w lewo sygnalizuje włączony lewy kierunkowskaz (lub razem z prawą — światła awaryjne).',
    wordExamRule:
        'Sygnalizuj zawczasu i wyraźnie każdy manewr zmiany kierunku jazdy lub pasa ruchu (także omijanie i ruszanie z pobocza). Jeśli miga 2x szybciej — przepaliła się żarówka!',
    canContinueDriving: true,
    examTrap:
        'Haczyk egzaminacyjny: bardzo szybkie miganie strzałki i szybkie tykanie przekaźnika oznacza przepaloną żarówkę kierunkowskazu z tej strony!',
    quizCorrectAction: 'Upewnić się, że sygnalizowany jest zamierzony manewr w lewo (i wyłączyć po jego zakończeniu).',
    quizDistractors: [
      'Oznacza to nakaz skrętu w lewo na najbliższym skrzyżowaniu.',
      'Jeśli miga szybko, oznacza to tryb szybkiego wyprzedzania.',
      'Należy go zostawić włączony przez cały czas jazdy po rondzie w prawo.',
    ],
  ),
  OskDashboardWarningLight(
    number: 30,
    id: 'turn_right',
    name: 'Kierunkowskaz prawy (i światła awaryjne)',
    group: OskWarningLightColorGroup.greenBlue,
    symbol: OskWarningLightSymbol.turnRight,
    activeColor: _greenLed,
    meaning:
        'Migająca zielona strzałka w prawo oznacza włączony prawy kierunkowskaz. Gdy obie strzałki migają jednocześnie — włączone są światła awaryjne.',
    wordExamRule:
        'Prawy kierunkowskaz włączasz przy zjeździe z ronda (zawsze!) oraz przy zjeżdżaniu na pobocze lub parkowaniu. Światła awaryjne służą wyłącznie do sygnalizowania awarii/zagrożenia.',
    canContinueDriving: true,
    examTrap:
        'W Zadaniu 1 WORD światła awaryjne musisz włączyć, gdy egzaminator poprosi o pokazanie kierunkowskazów lub świateł awaryjnych.',
    quizCorrectAction: 'Wyłączyć kierunkowskaz po zakończeniu manewru; jeśli migają oba — upewnić się, czy użycie awaryjnych jest uzasadnione.',
    quizDistractors: [
      'Światła awaryjne wolno włączać jako podziękowanie podczas jazdy na egzaminie.',
      'Prawy kierunkowskaz włącza się przed wjazdem na rondo przy jeździe w lewo.',
      'Oznacza awarię prawego koła.',
    ],
  ),
  OskDashboardWarningLight(
    number: 31,
    id: 'cruise_control',
    name: 'Tempomat aktywny (Cruise Control)',
    group: OskWarningLightColorGroup.greenBlue,
    symbol: OskWarningLightSymbol.cruiseControl,
    activeColor: _greenLed,
    meaning:
        'Zielony prędkościomierz ze strzałką oznacza aktywowany tempomat utrzymujący zadaną prędkość jazdy.',
    wordExamRule:
        'Na egzaminie praktycznym WORD nie korzysta się z tempomatu w mieście. Tempomat wyłącza się natychmiast po naciśnięciu pedału hamulca (lub sprzęgła).',
    canContinueDriving: true,
    examTrap:
        'Pamiętaj o wyłączeniu tempomatu przed zjazdem z drogi szybkiego ruchu i na śliskiej nawierzchni (aquaplaning/oblodzenie), by nie stracić kontroli.',
    quizCorrectAction: 'Pamiętać, że naciśnięcie hamulca natychmiast dezaktywuje tempomat i przywraca pełną kontrolę nad prędkością.',
    quizDistractors: [
      'Auto samo zatrzyma się przed każdym znakiem STOP i czerwonym światłem.',
      'Jest to ostrzeżenie o przekroczeniu dozwolonej prędkości o 50 km/h.',
      'Nie wolno dotykać pedału hamulca, gdy ta kontrolka świeci.',
    ],
  ),
  OskDashboardWarningLight(
    number: 32,
    id: 'high_beam',
    name: 'Światła drogowe („długie”)',
    group: OskWarningLightColorGroup.greenBlue,
    symbol: OskWarningLightSymbol.highBeam,
    activeColor: _blueLed,
    meaning:
        'NIEBIESKI reflektor z POZIOMYMI kreskami skierowanymi w lewo oznacza włączone światła drogowe (potocznie „długie”).',
    wordExamRule:
        'Wolno używać od zmierzchu do świtu na NIEOŚWIETLONYCH drogach, pod warunkiem że NIE OŚLEPIASZ innych kierujących (nadjeżdżających z przeciwka lub jadących przed Tobą) ani pieszych.',
    canContinueDriving: true,
    examTrap:
        'To JEDYNA NIEBIESKA kontrolka na desce rozdzielczej! Jeśli zapali się w mieście lub za innym pojazdem — natychmiast przełącz na mijania, bo oślepiasz innych!',
    quizCorrectAction: 'Natychmiast przełączyć na światła mijania, jeśli istnieje ryzyko oślepienia innego uczestnika ruchu lub droga jest oświetlona.',
    quizDistractors: [
      'Zostawić włączone w mieście nocą dla lepszego oświetlenia przejść dla pieszych.',
      'Niebieski kolor oznacza włączoną klimatyzację lub niską temperaturę płynu.',
      'Używać razem ze światłami przeciwmgłowymi przednimi w gęstej mgle.',
    ],
  ),
];

/// Generuje 10-pytaniowy Szybki Egzamin z Kontrolek z losową kolejnością pytań i odpowiedzi.
List<OskWarningLightQuizQuestion> buildOskWarningLightQuizQuestions({
  int count = 10,
  int? seed,
}) {
  final random = seed == null ? math.Random() : math.Random(seed);
  // Priorytetyzujemy równomierny przekrój kolorów: najpierw mieszamy całość.
  final pool = List<OskDashboardWarningLight>.from(oskDashboardWarningLights32)
    ..shuffle(random);
  final selected = pool.take(math.min(count, pool.length)).toList(growable: false);

  return selected.map((light) {
    final options = <String>[
      light.quizCorrectAction,
      ...light.quizDistractors,
    ]..shuffle(random);
    final correctIndex = options.indexOf(light.quizCorrectAction);
    return OskWarningLightQuizQuestion(
      light: light,
      options: List<String>.unmodifiable(options),
      correctOptionIndex: correctIndex,
    );
  }).toList(growable: false);
}
