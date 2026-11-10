import 'package:flutter/material.dart';

/// Grupa kolorystyczna kontrolki na desce rozdzielczej wg zasad WORD.
enum DashboardLightGroup {
  red(
    title: 'Czerwone — Ostrzegawcze',
    subtitle: 'Zakaz dalszej jazdy / natychmiastowe bezpieczne zatrzymanie',
    color: Color(0xFFEF4444),
    badgeText: 'STOP / Zagrożenie',
  ),
  yellowAmber(
    title: 'Żółte / Pomarańczowe — Ostrzegawczo-informacyjne',
    subtitle: 'Awaria systemu, rezerwa paliwa lub światło przeciwmgłowe tylne',
    color: Color(0xFFF59E0B),
    badgeText: 'Uwaga / Serwis',
  ),
  greenBlue(
    title: 'Zielone i Niebieskie — Informacyjne',
    subtitle: 'Sygnalizacja włączonych świateł zewnętrznych (drogowe = niebieska!)',
    color: Color(0xFF10B981),
    badgeText: 'Światła aktywne',
  );

  final String title;
  final String subtitle;
  final Color color;
  final String badgeText;

  const DashboardLightGroup({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.badgeText,
  });
}

/// Identyfikator symbolu wektorowego (lub zasobu PNG) rysowanego dla kontrolki.
enum DashboardLightSymbol {
  oilPressure,
  brakeSystem,
  batteryCharging,
  coolantTemp,
  airbag,
  seatbelt,
  checkEngine,
  abs,
  esp,
  lowFuel,
  tpms,
  glowPlugs,
  rearFogLight,
  lowBeam,
  positionLights,
  highBeam,
  indicators,
  frontFogLights,
}

/// Model pojedynczej kontrolki samochodowej na zestawie wskaźników.
@immutable
class DashboardLightItem {
  final String id;
  final DashboardLightGroup group;
  final DashboardLightSymbol symbol;
  final Color iconColor;
  final String name;
  final String shortMeaning;
  final String meaning;
  final String whatToDo;
  final String wordExamTip;
  final bool useAssetKontrolki;

  const DashboardLightItem({
    required this.id,
    required this.group,
    required this.symbol,
    required this.iconColor,
    required this.name,
    required this.shortMeaning,
    required this.meaning,
    required this.whatToDo,
    required this.wordExamTip,
    this.useAssetKontrolki = false,
  });
}

const Color _redColor = Color(0xFFEF4444);
const Color _amberColor = Color(0xFFF59E0B);
const Color _greenColor = Color(0xFF22C55E);
const Color _blueColor = Color(0xFF3B82F6);

/// Pełny katalog 18 kluczowych kontrolek egzaminacyjnych podzielony na 3 grupy kolorystyczne.
const List<DashboardLightItem> wordDashboardLights = <DashboardLightItem>[
  // 🔴 CZERWONE (Ostrzegawcze – zakaz dalszej jazdy / natychmiastowe zatrzymanie)
  DashboardLightItem(
    id: 'oil_pressure',
    group: DashboardLightGroup.red,
    symbol: DashboardLightSymbol.oilPressure,
    iconColor: _redColor,
    name: 'Ciśnienie oleju silnikowego',
    shortMeaning: 'Krytycznie niskie ciśnienie lub brak oleju w silniku',
    meaning:
        'Zapalenie się czerwonej oliwiarki przy uruchomionym silniku oznacza zbyt niskie ciśnienie '
        'lub brak smarowania w silniku.',
    whatToDo:
        'Natychmiast bezpiecznie zjedź na pobocze i WYŁĄCZ SILNIK. Każda kolejna sekunda pracy bez '
        'smarowania grozi całkowitym zatarciem silnika. Po kilku minutach sprawdź poziom oleju bagnetem.',
    wordExamTip:
        'Na testach WORD odpowiedź brzmi zawsze: ZAKAZ dalszej jazdy — musisz unieruchomić silnik od razu!',
  ),
  DashboardLightItem(
    id: 'brake_system',
    group: DashboardLightGroup.red,
    symbol: DashboardLightSymbol.brakeSystem,
    iconColor: _redColor,
    name: 'Układ hamulcowy / Hamulec ręczny',
    shortMeaning: 'Zaciągnięty hamulec postojowy lub awaria hamulców / niski płyn',
    meaning:
        'Informuje o zaciągniętym hamulcu ręcznym (postojowym), zbyt niskim poziomie płynu '
        'hamulcowego albo poważnej usterce układu hamulcowego.',
    whatToDo:
        'Upewnij się, że dźwignia hamulca ręcznego jest opuszczona do końca. Jeśli kontrolka świeci dalej '
        'podczas jazdy, natychmiast ostrożnie się zatrzymaj (używając hamulca ze szczególną uwagą) — nie jedź dalej!',
    wordExamTip:
        'Pamiętaj przed ruszeniem na łuk w WORD: zgaśnięcie tej kontrolki potwierdza pełne zwolnienie ręcznego!',
  ),
  DashboardLightItem(
    id: 'battery_charging',
    group: DashboardLightGroup.red,
    symbol: DashboardLightSymbol.batteryCharging,
    iconColor: _redColor,
    name: 'Ładowanie akumulatora',
    shortMeaning: 'Brak ładowania przez alternator — rozładowywanie akumulatora',
    meaning:
        'Oznacza awarię ładowania akumulatora (np. uszkodzony alternator lub zerwany pasek napędowy). '
        'Samochód pobiera energię wyłącznie z zapasu akumulatora.',
    whatToDo:
        'Wyłącz zbędne odbiorniki prądu (klimatyzację, ogrzewanie szyb, radio), jak najszybciej '
        'zjedź w bezpieczne miejsce i skontroluj auto w serwisie zanim silnik i wspomaganie zgasną.',
    wordExamTip:
        'Czasem oznacza też zerwanie paska wielorowkowego napędzającego pompę wody — kontroluj temperaturę silnika!',
  ),
  DashboardLightItem(
    id: 'coolant_temp',
    group: DashboardLightGroup.red,
    symbol: DashboardLightSymbol.coolantTemp,
    iconColor: _redColor,
    name: 'Temperatura płynu chłodniczego',
    shortMeaning: 'Przegrzanie silnika lub zbyt mało płynu chłodzącego',
    meaning:
        'Płyn chłodniczy osiągnął zbyt wysoką temperaturę lub jego poziom spadł poniżej bezpiecznego '
        'minimum (ryzyko uszkodzenia głowicy/silnika).',
    whatToDo:
        'Natychmiast bezpiecznie się zatrzymaj, wyłącz silnik i pozwól mu ostygnąć. '
        'NIGDY nie odkręcaj korka zbiorniczka wyrównawczego na gorącym silniku (ryzyko ciężkiego poparzenia parą!).',
    wordExamTip:
        'Czerwona kontrolka temperatury = natychmiastowy stop (jak ciśnienie oleju), nigdy nie otwieraj gorącego korka!',
  ),
  DashboardLightItem(
    id: 'airbag',
    group: DashboardLightGroup.red,
    symbol: DashboardLightSymbol.airbag,
    iconColor: _redColor,
    name: 'Poduszki powietrzne (Airbag / SRS)',
    shortMeaning: 'Awaria poduszek powietrznych lub napinaczy pasów',
    meaning:
        'System bezpieczeństwa biernego SRS wykrył usterkę (poduszki lub napinacze pasów mogą nie '
        'zadziałać w razie kolizji) albo poduszka pasażera została wyłączona.',
    whatToDo:
        'Zachowaj wzmożoną ostrożność i jak najszybciej udaj się do serwisu diagnostycznego. '
        'Jeśli przewozisz dziecko w foteliku tyłem do kierunku jazdy z przodu, poduszka pasażera MUSI być wyłączona.',
    wordExamTip:
        'Kontrolka powinna zapalić się po włączeniu zapłonu i zgasnąć po teście systemu w ciągu kilku sekund.',
  ),
  DashboardLightItem(
    id: 'seatbelt',
    group: DashboardLightGroup.red,
    symbol: DashboardLightSymbol.seatbelt,
    iconColor: _redColor,
    name: 'Niezapięte pasy bezpieczeństwa',
    shortMeaning: 'Kierowca lub pasażer na fotelu nie ma zapiętego pasa',
    meaning:
        'Informuje o braku zapięcia pasa bezpieczeństwa przez kierowcę lub pasażera zajmującego fotel '
        '(często połączona z głośnym brzęczykiem).',
    whatToDo:
        'Zatrzymaj pojazd lub jeszcze przed ruszeniem sprawdź klamry wszystkich pasażerów i zapnij pasy '
        '(pas biodrowy nisko na miednicy, barkowy przez środek obojczyka).',
    wordExamTip:
        'Jazda bez pasów to wykroczenie (5 pkt karnych) i błąd na egzaminie praktycznym!',
  ),

  // 🟡 ŻÓŁTE / POMARAŃCZOWE (Informacyjno-ostrzegawcze – awaria systemu)
  DashboardLightItem(
    id: 'check_engine',
    group: DashboardLightGroup.yellowAmber,
    symbol: DashboardLightSymbol.checkEngine,
    iconColor: _amberColor,
    name: 'Check Engine (Układ silnika)',
    shortMeaning: 'Usterka sterowania silnika, wtrysku lub układu wydechowego',
    meaning:
        'Komputer silnika wykrył błąd w układzie zasilania, zapłonu lub oczyszczania spalin. '
        'Świecenie ciągłe oznacza usterkę dopuszczającą ostrożny dojazd; MIGANIE oznacza ciężką awarię!',
    whatToDo:
        'Gdy świeci światłem ciągłym — unikaj dużego obciążenia silnika i udaj się do serwisu. '
        'Gdy kontrolka Check Engine MIGA — natychmiast zmniejsz prędkość / zatrzymaj pojazd, by nie zniszczyć katalizatora!',
    wordExamTip:
        'Kluczowa różnica na WORD: kontrolka żółta ciągła = jedź do serwisu; migająca = przerwij jazdę!',
  ),
  DashboardLightItem(
    id: 'abs',
    group: DashboardLightGroup.yellowAmber,
    symbol: DashboardLightSymbol.abs,
    iconColor: _amberColor,
    name: 'Awaria układu ABS',
    shortMeaning: 'System zapobiegający blokowaniu kół podczas hamowania nie działa',
    meaning:
        'Układ ABS uległ usterce i nie będzie zapobiegał blokowaniu się kół przy gwałtownym hamowaniu. '
        'Zwykły układ hamulcowy nadal działa.',
    whatToDo:
        'Możesz kontynuować jazdę z zachowaniem szczególnej ostrożności: jedź wolniej, zwiększ odstęp '
        'od poprzedzających aut i unikaj gwałtownego blokowania kół. Udaj się do warsztatu.',
    wordExamTip:
        'Jeśli ABS świeci RAZEM z czerwoną kontrolką hamulców — zatrzymaj pojazd natychmiast!',
  ),
  DashboardLightItem(
    id: 'esp_asr',
    group: DashboardLightGroup.yellowAmber,
    symbol: DashboardLightSymbol.esp,
    iconColor: _amberColor,
    name: 'ESP / ASR (Stabilizacja toru jazdy)',
    shortMeaning: 'Miga: system działa na poślizgu | Świeci stale: układ wyłączony / awaria',
    meaning:
        'System kontroli trakcji i stabilizacji toru jazdy. Gdy MIGA podczas jazdy — właśnie ratuje auto '
        'przed poślizgiem; gdy ŚWIECI STALE — jest wyłączony lub niesprawny.',
    whatToDo:
        'Kiedy miga: natychmiast zdejmij nogę z gazu, nie wykonuj gwałtownych ruchów kierownicą i zwolnij na '
        'śliskiej nawierzchni. Kiedy świeci stale: sprawdź przycisk ESP OFF albo udaj się do serwisu.',
    wordExamTip:
        'Rozróżniaj miganie (aktywna interwencja w poślizgu!) od świecenia ciągłego (wyłączenie/usterka).',
    useAssetKontrolki: true,
  ),
  DashboardLightItem(
    id: 'low_fuel',
    group: DashboardLightGroup.yellowAmber,
    symbol: DashboardLightSymbol.lowFuel,
    iconColor: _amberColor,
    name: 'Niski poziom paliwa (Rezerwa)',
    shortMeaning: 'Została rezerwa paliwa — konieczność szybkiego tankowania',
    meaning:
        'Ilość paliwa w zbiorniku spadła do poziomu rezerwy (zwykle ok. 50–80 km zasięgu zależnie od stylu jazdy).',
    whatToDo:
        'Zatankuj pojazd na najbliższej stacji paliw. Nie dopuść do całkowitego wyczerpania paliwa '
        '(ryzyko zapowietrzenia silnika, uszkodzenia pompy oraz stanięcia na pasie ruchu).',
    wordExamTip:
        'Mała strzałka przy ikonie dystrybutora w większości aut wskazuje stronę, po której jest klapka wlewu!',
  ),
  DashboardLightItem(
    id: 'tpms',
    group: DashboardLightGroup.yellowAmber,
    symbol: DashboardLightSymbol.tpms,
    iconColor: _amberColor,
    name: 'Ciśnienie w oponach (TPMS)',
    shortMeaning: 'Zbyt niskie ciśnienie w oponie lub awaria czujnika TPMS',
    meaning:
        'System monitorowania ciśnienia wykrył ubytek powietrza w co najmniej jednym kole (np. przebicie opony) '
        'lub błąd komunikacji z czujnikiem.',
    whatToDo:
        'Zjedź w bezpieczne miejsce i wzrokowo oceń opony. Jeśli żadna nie jest widocznie przebita, '
        'jedź powoli do najbliższej stacji z kompresorem i wyrównaj ciśnienie zgodnie z tabliczką na aucie.',
    wordExamTip:
        'Jazda ze zbyt niskim ciśnieniem wydłuża drogę hamowania, pogarsza przyczepność i grozi rozerwaniem opony!',
  ),
  DashboardLightItem(
    id: 'glow_plugs',
    group: DashboardLightGroup.yellowAmber,
    symbol: DashboardLightSymbol.glowPlugs,
    iconColor: _amberColor,
    name: 'Świece żarowe (Diesel)',
    shortMeaning: 'Podgrzewanie komór przed rozruchem lub usterka w czasie jazdy',
    meaning:
        'W silniku wysokoprężnym (Diesel) sygnalizuje trwające podgrzewanie świec żarowych przed rozruchem. '
        'Jeśli mruga w czasie jazdy — oznacza awarię elektroniki sterującej silnikiem.',
    whatToDo:
        'Przed uruchomieniem zimnego silnika przekręć zapłon i poczekaj aż kontrolka ZGAŚNIE. '
        'Gdy zaczyna migać podczas jazdy — jedź ostrożnie do serwisu na diagnostykę.',
    wordExamTip:
        'W autach benzynowych (jak większość Hyundai i20 / Yaris w WORD) ta kontrolka nie występuje lub nie zapala się przy rozruchu.',
  ),
  DashboardLightItem(
    id: 'rear_fog',
    group: DashboardLightGroup.yellowAmber,
    symbol: DashboardLightSymbol.rearFogLight,
    iconColor: _amberColor,
    name: 'Tylne światło przeciwmgłowe',
    shortMeaning: 'Włączone mocne światło przeciwmgłowe z tyłu (przejrzystość < 50 m)',
    meaning:
        'Sygnalizuje włączenie tylnego światła przeciwmgłowego (jedyne ze świateł sygnalizowane na '
        'pomarańczowo, bo jego błędne użycie oślepia kierowców jadących za Tobą!).',
    whatToDo:
        'Włączaj TYLKO przy ograniczeniu widoczności przez mgłę lub opady poniżej 50 metrów! '
        'Gdy widoczność przekroczy 50 m — natychmiast wyłącz światło przeciwmgłowe.',
    wordExamTip:
        'Pytanie z Zadania 1 WORD! Pamiętaj: aby je włączyć na manetce, najpierw musisz włączyć światła mijania (lub drogowe).',
  ),

  // 🟢🔵 ZIELONE I NIEBIESKIE (Informacyjne – światła zewnętrzne)
  DashboardLightItem(
    id: 'low_beam',
    group: DashboardLightGroup.greenBlue,
    symbol: DashboardLightSymbol.lowBeam,
    iconColor: _greenColor,
    name: 'Światła mijania („krótkie”)',
    shortMeaning: 'Włączone główne światła do jazdy w dzień, w nocy i w tunelu',
    meaning:
        'Informuje o włączeniu świateł mijania, czyli podstawowych świateł do jazdy w nocy, w tunelach, '
        'podczas deszczu/mgły oraz w dzień (zamiast dziennych).',
    whatToDo:
        'Upewnij się, że kontrolka świeci po zmroku, w tunelu i przy zmniejszonej przejrzystości powietrza — '
        'same światła dzienne (DRL) nie oświetlają wówczas tyłu pojazdu!',
    wordExamTip:
        'Podstawowe światło wymagane na placu manewrowym i egzaminie w mieście.',
  ),
  DashboardLightItem(
    id: 'position_lights',
    group: DashboardLightGroup.greenBlue,
    symbol: DashboardLightSymbol.positionLights,
    iconColor: _greenColor,
    name: 'Światła pozycyjne',
    shortMeaning: 'Włączone światła pozycyjne (wyłącznie na postój!)',
    meaning:
        'Sygnalizuje aktywne światła pozycyjne (przednie białe, tylne czerwone i podświetlenie tablicy '
        'rejestracyjnej) używane przy zatrzymaniu pojazdu poza oświetloną drogą.',
    whatToDo:
        'NIE ruszaj do jazdy wyłącznie na światłach pozycyjnych — przed jazdą przekręć manetkę na '
        'światła mijania (lub upewnij się co do świateł dziennych w dobrych warunkach za dnia).',
    wordExamTip:
        'Pułapka egzaminacyjna: jazda na samych światłach pozycyjnych jest ZABRONIONA!',
  ),
  DashboardLightItem(
    id: 'high_beam',
    group: DashboardLightGroup.greenBlue,
    symbol: DashboardLightSymbol.highBeam,
    iconColor: _blueColor,
    name: 'Światła drogowe („długie” — NIEBIESKA)',
    shortMeaning: 'Włączone dalekosiężne światła drogowe — przełącz przed autami!',
    meaning:
        'Jedyna niebieska kontrolka na desce rozdzielczej — ostrzega, że świecą najmocniejsze światła '
        'drogowe o długiej wiązce światła.',
    whatToDo:
        'Natychmiast przełącz na światła mijania, gdy nadjeżdża pojazd z naprzeciwka, zbliżasz się '
        'do pojazdu przed Tobą lub wjeżdżasz na oświetloną drogę (np. w obszarze zabudowanym), by nie oślepiać innych.',
    wordExamTip:
        'W Zadaniu 1 na placu: pchasz lewą manetkę od siebie przy włączonych światłach mijania, aż zapali się ta niebieska ikona.',
  ),
  DashboardLightItem(
    id: 'indicators',
    group: DashboardLightGroup.greenBlue,
    symbol: DashboardLightSymbol.indicators,
    iconColor: _greenColor,
    name: 'Kierunkowskazy (lewy / prawy)',
    shortMeaning: 'Aktywny kierunkowskaz lub światła awaryjne (gdy migają oba)',
    meaning:
        'Migająca zielona strzałka pokazuje kierunek sygnalizowanego manewru. Gdy migają obie strzałki '
        'jednocześnie — włączone są światła awaryjne.',
    whatToDo:
        'Po zakończeniu skrętu lub zmiany pasa sprawdź, czy kontrolka przestała migać. Jeśli miga '
        'dwukrotnie szybciej niż zwykle, spaliła się jedna z żarówek kierunkowskazu po tej stronie.',
    wordExamTip:
        'Przy tabliczkach T-6a (łamane pierwszeństwo) na skrzyżowaniu zawsze sygnalizujesz zmianę kierunku!',
  ),
  DashboardLightItem(
    id: 'front_fog',
    group: DashboardLightGroup.greenBlue,
    symbol: DashboardLightSymbol.frontFogLights,
    iconColor: _greenColor,
    name: 'Przednie światła przeciwmgłowe',
    shortMeaning: 'Włączone przednie reflektory przeciwmgłowe',
    meaning:
        'Sygnalizuje włączenie przednich świateł przeciwmgłowych, doświetlających pobocze nisko nad jezdnią.',
    whatToDo:
        'Wolno używać ich tylko przy zmniejszonej przejrzystości powietrza (mgła, śnieg, ulewa) ORAZ '
        'od zmierzchu do świtu na drodze krętej oznaczonej znakami A-3/A-4 z tabliczką T-5. Po poprawie pogody wyłącz.',
    wordExamTip:
        'Pamiętaj: na drodze krętej z T-5 w nocy można ich używać nawet przy dobrej pogodzie!',
  ),
];

/// Filtruje katalog kontrolek po grupie kolorystycznej i frazie wyszukiwania.
List<DashboardLightItem> filterDashboardLights({
  DashboardLightGroup? groupFilter,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  return wordDashboardLights.where((item) {
    if (groupFilter != null && item.group != groupFilter) {
      return false;
    }
    if (q.isEmpty) return true;
    return item.name.toLowerCase().contains(q) ||
        item.shortMeaning.toLowerCase().contains(q) ||
        item.meaning.toLowerCase().contains(q) ||
        item.whatToDo.toLowerCase().contains(q);
  }).toList(growable: false);
}

