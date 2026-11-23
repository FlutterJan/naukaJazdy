import 'package:flutter/material.dart';

/// Zakładki główne modułu specjalistycznego Kat. A / A1 / A2 / AM.
enum MotorcycleModuleSection {
  categories(
    id: 'categories',
    shortLabel: '1. Kategorie',
    title: 'Uprawnienia AM, A1, A2, A',
    icon: Icons.badge_outlined,
  ),
  inspection(
    id: 'inspection',
    shortLabel: '2. Obsługa WORD',
    title: 'Kontrola, strój i 5 m do tyłu',
    icon: Icons.build_circle_outlined,
  ),
  maneuvers(
    id: 'maneuvers',
    shortLabel: '3. Plac manewrowy',
    title: 'Zadania na placu WORD',
    icon: Icons.alt_route_rounded,
  ),
  physics(
    id: 'physics',
    shortLabel: '4. Fizyka i bezpieczeństwo',
    title: 'Przeciwskręt, shimmy, szyk, pasażer',
    icon: Icons.science_outlined,
  );

  final String id;
  final String shortLabel;
  final String title;
  final IconData icon;

  const MotorcycleModuleSection({
    required this.id,
    required this.shortLabel,
    required this.title,
    required this.icon,
  });
}

/// Zadania na placu manewrowym WORD dla kategorii motocyklowych.
enum MotorcycleWordManeuver {
  slowSlalom(
    id: 'slow_slalom',
    title: 'Slalom wolny („Bramki” i „Ósemka”)',
    badge: 'Zadanie 2',
    speedRule: '5 przejazdów po ósemce + 2× przejazd przez bramki',
    gearRule: '1. bieg • półsprzęgło i lekki tylny hamulec',
    description:
        'Przejazd po torze w kształcie ósemki w wyznaczonym prostokącie '
        '(5-krotne powtórzenie) oraz dwukrotny przejazd przez bramki (slalom wolny '
        'między pachołkami) przy niskiej prędkości, bez podpierania się nogą i bez '
        'potrącenia pachołków/tyczek.',
    keyTips: [
      'Wykonaj pełne 5 przejazdów po ósemce i 2 przejazdy przez bramki bez najechania na linię ograniczającą.',
      'Patrz daleko w kierunek wyjścia z zakrętu — motocykl podąża za wzrokiem, nigdy pod przednie koło.',
      'Stabilizuj motocykl lekkim przytrzymaniem tylnego hamulca nożnego i stałymi obrotami silnika na półsprzęgle.',
      'Podparcie nogą, potrącenie pachołka lub opuszczenie wyznaczonego pola kończy próbę negatywnie.',
    ],
  ),
  fastSlalom(
    id: 'fast_slalom',
    title: 'Slalom szybki (min. 30 km/h)',
    badge: 'Zadanie 3',
    speedRule: 'Średnia prędkość przejazdu min. 30 km/h',
    gearRule: 'Obowiązkowo na min. 2. biegu (2. lub 3. bieg)!',
    description:
        'Dynamiczny slalom między 5 pachołkami (dwukrotny przejazd) ze średnią '
        'prędkością co najmniej 30 km/h mierzoną na odcinku pomiarowym, wykonany '
        'obowiązkowo na minimum 2. biegu (2. lub 3. biegu).',
    keyTips: [
      'Przejazd na 1. biegu lub ze średnią prędkością poniżej 30 km/h oznacza niezaliczenie próby.',
      'Rozpędź motocykl i wrzuć 2. bieg jeszcze przed linią rozpoczęcia pomiaru.',
      'Wykorzystuj rytmiczny przeciwskręt i pracę bioder, utrzymując równy napęd bez gwałtownego zamykania gazu.',
    ],
  ),
  obstacleAvoidance(
    id: 'obstacle',
    title: 'Ominięcie przeszkody (min. 50 km/h)',
    badge: 'Zadanie 4',
    speedRule: 'Prędkość min. 50 km/h przed linią początku manewru!',
    gearRule: 'Kat. A/A1/A2: min. 50 km/h (radar WORD) • szybki przeciwskręt',
    description:
        'Rozpędzenie motocykla do prędkości min. 50 km/h jeszcze przed linią '
        'początku manewru (bezwzględny warunek pomiaru radarem WORD dla Kat. A/A1/A2), '
        'a następnie ominięcie przeszkody z wyznaczonej strony (próba z prawej i z lewej) '
        'oraz powrót na wyjściowy pas ruchu.',
    keyTips: [
      'Prędkość min. 50 km/h musi być osiągnięta PRZED linią początku manewru — niedobór prędkości unieważnia/nie zalicza próby.',
      'Użyj zdecydowanego przeciwskrętu: pchnięcie prawej manetki pochyla motocykl w prawo, lewej — w lewo.',
      'Nie hamuj w trakcie omijania przeszkody i nie blokuj wzroku na przeszkodzie — patrz w lukę obok niej.',
    ],
  ),
  hillStart(
    id: 'hill_start',
    title: 'Ruszanie na wzniesieniu',
    badge: 'Zadanie 5',
    speedRule: 'Stoczenie maks. 0,2 m • brak zgaśnięcia silnika',
    gearRule: '1. bieg • zatrzymanie i ruszenie z tylnym hamulcem nożnym',
    description:
        'Zatrzymanie motocykla na wzniesieniu i płynne ruszenie do przodu bez '
        'cofnięcia się o więcej niż 0,2 m oraz bez zgaśnięcia silnika.',
    keyTips: [
      'Utrzymuj motocykl nieruchomo wyłącznie tylnym hamulcem nożnym — prawa dłoń swobodnie operuje gazem.',
      'Znajdź punkt brania sprzęgła (lekkie przysiadanie tyłu) zanim odpuścisz tylny hamulec.',
      'Zgaśnięcie silnika lub stoczenie powyżej 20 cm na wzniesieniu jest błędem.',
    ],
  ),
  brakingTasks(
    id: 'hill_braking',
    title: 'Hamowanie w wyznaczonym miejscu i awaryjne',
    badge: 'Zadania 6 & 7',
    speedRule: 'Hamowanie awaryjne z min. 50 km/h (mokre/suche)',
    gearRule: 'Progresywnie: 70–80% przód + 20–30% tył • sprzęgło przed stopem',
    description:
        'Dwa oddzielne zadania WORD: (1) Hamowanie do zatrzymania w wyznaczonym '
        'miejscu (precyzyjne zatrzymanie przednią osią w polu) oraz (2) Hamowanie '
        'awaryjne z prędkości min. 50 km/h (na suchej lub mokrej nawierzchni) bez '
        'utraty stateczności pojazdu.',
    keyTips: [
      'Przy hamowaniu do zatrzymania w wyznaczonym miejscu zatrzymaj pojazd płynnie w polu — przekroczenie linii lub podparcie przed stopem to błąd.',
      'Podczas hamowania awaryjnego z min. 50 km/h najpierw wyprostuj motocykl, a potem progresywnie dociążaj przód (70–80% siły) i wspomagaj tyłem (20–30%).',
      'Wciśnij sprzęgło tuż przed pełnym zatrzymaniem, aby silnik nie zgasł i nie szarpnął tylnym kołem.',
      'Na mokrej nawierzchni wydłuża się droga hamowania — unikaj gwałtownego szarpnięcia klamki przed dociążeniem widelca.',
    ],
  );

  final String id;
  final String title;
  final String badge;
  final String speedRule;
  final String gearRule;
  final String description;
  final List<String> keyTips;

  const MotorcycleWordManeuver({
    required this.id,
    required this.title,
    required this.badge,
    required this.speedRule,
    required this.gearRule,
    required this.description,
    required this.keyTips,
  });
}

/// Dane prawne kategorii motocyklowych w Polsce (stan prawny 2026).
@immutable
class MotorcycleCategorySpec {
  final String code;
  final int minAge;
  final String ageNote;
  final String maxCapacity;
  final String maxPower;
  final String powerToWeight;
  final String vehiclesAllowed;
  final String wordExamNote;

  const MotorcycleCategorySpec({
    required this.code,
    required this.minAge,
    required this.ageNote,
    required this.maxCapacity,
    required this.maxPower,
    required this.powerToWeight,
    required this.vehiclesAllowed,
    required this.wordExamNote,
  });
}

/// Element kontrolno-obsługowy motocykla na placu WORD.
@immutable
class MotorcycleInspectionItem {
  final String id;
  final String title;
  final String specValue;
  final String details;
  final bool isMotorcycleSpecific;

  const MotorcycleInspectionItem({
    required this.id,
    required this.title,
    required this.specValue,
    required this.details,
    required this.isMotorcycleSpecific,
  });
}

/// Zagadnienie z zakresu fizyki jazdy, techniki i bezpieczeństwa motocyklisty.
@immutable
class MotorcycleSafetyTopic {
  final String id;
  final String title;
  final String badge;
  final String summary;
  final List<String> rules;
  final IconData icon;

  const MotorcycleSafetyTopic({
    required this.id,
    required this.title,
    required this.badge,
    required this.summary,
    required this.rules,
    required this.icon,
  });
}

/// Pytanie do interaktywnego mini-quizu wyłącznie dla Kat. A.
@immutable
class MotorcycleCategoryAQuizQuestion {
  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String legalOrWordBasis;

  const MotorcycleCategoryAQuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.legalOrWordBasis,
  });
}

/// Katalog merytoryczny modułu motocyklowego zgodny z PoRD 2026 i WORD.
class MotorcycleModuleCatalog {
  const MotorcycleModuleCatalog._();

  static const List<MotorcycleCategorySpec> categories = [
    MotorcycleCategorySpec(
      code: 'AM',
      minAge: 14,
      ageNote: 'od 14 lat (wymagana zgoda rodzica/opiekuna do 18 r.ż.)',
      maxCapacity: 'do 50 cm³ (spalinowy)',
      maxPower: 'do 4 kW (elektryczny)',
      powerToWeight: 'Prędkość maks. 45 km/h',
      vehiclesAllowed:
          'Motorower (2- lub 3-kołowy do 50 cm³ i 45 km/h) oraz czterokołowiec lekki (masa własna do 350 kg, Vmax 45 km/h).',
      wordExamNote:
          'Egzamin praktyczny odbywa się motorowerem; obowiązują zasady ruchu jak dla pojazdów silnikowych (zakaz jazdy po ścieżkach rowerowych!).',
    ),
    MotorcycleCategorySpec(
      code: 'A1',
      minAge: 16,
      ageNote: 'od 16 lat (zgoda rodzica do 18 r.ż.)',
      maxCapacity: 'do 125 cm³',
      maxPower: 'do 11 kW (15 KM)',
      powerToWeight: 'maks. 0,1 kW/kg',
      vehiclesAllowed:
          'Motocykl do 125 cm³, 11 kW i 0,1 kW/kg, motocykl trójkołowy o mocy do 15 kW oraz pojazdy z kat. AM.',
      wordExamNote:
          'Posiadacz kat. B od min. 3 lat może prowadzić w Polsce motocykle kat. A1 (125 cm³, 11 kW, 0,1 kW/kg), ale na kat. A1 potrzebny jest osobny egzamin na wyższe kategorie.',
    ),
    MotorcycleCategorySpec(
      code: 'A2',
      minAge: 18,
      ageNote: 'od 18 lat',
      maxCapacity: 'bez limitu cm³',
      maxPower: 'do 35 kW (47,6 KM)',
      powerToWeight: 'maks. 0,2 kW/kg',
      vehiclesAllowed:
          'Motocykl o mocy do 35 kW i 0,2 kW/kg, który NIE może powstać z motocykla o mocy ponad dwukrotnie większej (> 70 kW)! + trójkołowce do 15 kW + AM i A1.',
      wordExamNote:
          'Częsta pułapka WORD: motocykl fabrycznie 75 kW zdławiony do 35 kW NIE spełnia wymogów kat. A2 (ponad 2× większa moc bazowa).',
    ),
    MotorcycleCategorySpec(
      code: 'A',
      minAge: 24,
      ageNote: 'od 20 lat (z kat. A2 od min. 2 lat) lub od 24 lat bezpośrednio',
      maxCapacity: 'bez limitu cm³',
      maxPower: 'bez limitu kW',
      powerToWeight: 'bez limitu kW/kg',
      vehiclesAllowed:
          'Każdy motocykl, motocykl trójkołowy o mocy powyżej 15 kW (po ukończeniu 21 lat) oraz pojazdy z kat. AM, A1 i A2.',
      wordExamNote:
          'Ścieżka przyspieszona w wieku 20 lat wymaga posiadania dokumentu kat. A2 przez pełne 24 miesiące przed egzaminem.',
    ),
  ];

  static const List<MotorcycleInspectionItem> inspectionItems = [
    MotorcycleInspectionItem(
      id: 'chain',
      title: '1. Stan łańcucha napędowego (Dodatkowe względem Kat. B!)',
      specValue: 'Luz 20–30 mm',
      details:
          'Sprawdź zwis (luz) łańcucha w połowie odległości między zębatką przednią a tylną — '
          'prawidłowy luz wynosi zazwyczaj 20–30 mm (wg instrukcji pojazdu). Oceń czystość, '
          'nasmarowanie oraz stan zębów zębatki (brak ostrych „rekinich” zębów).',
      isMotorcycleSpecific: true,
    ),
    MotorcycleInspectionItem(
      id: 'walk_back',
      title: '2. Przemieszczenie motocykla o 5 m do tyłu i podpórka',
      specValue: '5 m do tyłu • wyłączony silnik',
      details:
          'Obowiązkowe zadanie na placu WORD: zejdź z motocykla z wyłączonym silnikiem, '
          'przetocz go bezpiecznie o 5 metrów do tyłu w wyznaczonym stanowisku bez utraty równowagi, '
          'a następnie stabilnie postaw go na podpórce (bocznej lub centralnej).',
      isMotorcycleSpecific: true,
    ),
    MotorcycleInspectionItem(
      id: 'exam_outfit',
      title: '3. Obowiązkowy strój egzaminacyjny kursanta w WORD',
      specValue: 'Kask + kurtka + długie spodnie + buty za kostkę + rękawice',
      details:
          'Egzaminator nie dopuści Cię do egzaminu praktycznego bez pełnego stroju: '
          '(1) kask ochronny z homologacją (zapięty!), (2) kurtka z długim rękawem, '
          '(3) długie spodnie, (4) pełne buty zakrywające kostkę (wiązane/zapinane), '
          '(5) rękawice zakrywające całą dłoń (niedopuszczalne rękawiczki bez palców).',
      isMotorcycleSpecific: true,
    ),
    MotorcycleInspectionItem(
      id: 'fluids',
      title: '4. Płyny eksploatacyjne (olej, hamulcowy, chłodniczy)',
      specValue: 'Poziom MIN–MAX',
      details:
          'Sprawdź poziom oleju silnikowego (w okienku kontrolnym przy wyprostowanym motocyklu), '
          'poziom płynu hamulcowego w zbiorniczku przy prawej manetce oraz z tyłu, a także '
          'płyn chłodniczy w zbiorniku wyrównawczym (jeśli układ jest chłodzony cieczą).',
      isMotorcycleSpecific: false,
    ),
    MotorcycleInspectionItem(
      id: 'tires',
      title: '5. Ogumienie, koła i układ hamulcowy',
      specValue: 'Bieżnik min. 1,6 mm',
      details:
          'Oceń głębokość bieżnika obu opon (min. 1,6 mm wg PoRD), brak pęknięć, ciał obcych, '
          'wybrzuszeń oraz prawidłowe ciśnienie i brak luzów na klockach/tarczach.',
      isMotorcycleSpecific: false,
    ),
    MotorcycleInspectionItem(
      id: 'lights_gear',
      title: '6. Oświetlenie i sygnał dźwiękowy',
      specValue: 'Światła mijania 24h + oba światła STOP',
      details:
          'Sprawdź światła pozycyjne, mijania (obowiązkowe przez całą dobę), drogowe, kierunkowskazy, '
          'światło STOP (osobno z klamki przedniej i dźwigni nożnej!) oraz sygnał dźwiękowy.',
      isMotorcycleSpecific: false,
    ),
  ];

  static const List<MotorcycleSafetyTopic> advancedSafetyTopics = [
    MotorcycleSafetyTopic(
      id: 'shimmy',
      title: 'Zjawisko shimmy (drgania kierownicy)',
      badge: 'Dynamika jazdy',
      summary:
          'Gwałtowne, oscylacyjne drgania przedniego koła i kierownicy wokół osi skrętu '
          '(najczęściej przy 40–80 km/h, po wjechaniu na nierówność lub przy zużytym łożysku główki ramy / źle wyważonym kole / przeładowanym kufrze).',
      rules: [
        'NIE ściskaj kurczowo kierownicy i NIE szarp jej — usztywnienie rąk wzmacnia oscylację.',
        'Odejmij płynnie gaz (lub lekko dociąż tył motocykla / delikatnie muśnij tylny hamulec), aby uspokoić przód.',
        'Rozluźnij ramiona, trzymaj zbiornik kolanami i pozwól geometrii widelca samoczynnie ustabilizować tor jazdy.',
      ],
      icon: Icons.vibration_rounded,
    ),
    MotorcycleSafetyTopic(
      id: 'highside_lowside',
      title: 'Highside vs Lowside oraz hamowanie w złożeniu',
      badge: 'Krytyczne sytuacje',
      summary:
          'W zakręcie opona wykorzystuje przyczepność głównie na przeniesienie siły odśrodkowej. '
          'Gwałtowne hamowanie w złożeniu powoduje prostowanie motocykla lub uślizg koła.',
      rules: [
        'Lowside: utrata przyczepności przedniego lub tylnego koła w złożeniu — motocykl kładzie się na bok i sunie po wewnętrznej stronie zakrętu.',
        'Highside: tylne koło wpada w uślizg, po czym gwałtownie odzyskuje przyczepność (np. po nagłym odpuszczeniu gazu) i katapultuje kierowcę nad motocyklem — dużo groźniejszy!',
        'Hamowanie na zakręcie: najpierw WYPROSTUJ motocykl do pionu, a dopiero potem wykonaj maksymalne hamowanie (70–80% przód + 20–30% tył).',
      ],
      icon: Icons.warning_amber_rounded,
    ),
    MotorcycleSafetyTopic(
      id: 'group_riding',
      title: 'Jazda w grupie (szyk zakładkowy)',
      badge: 'Technika grupowa',
      summary:
          'Kolumna motocykli porusza się na jednym pasie ruchu w szyku zakładkowym (zygzakiem), '
          'co skraca długość kolumny i jednocześnie zapewnia każdemu kierującemu drogę ucieczki i dobrą widoczność.',
      rules: [
        'Prowadzący jedzie przy lewej części pasa, drugi motocyklista przy prawej, trzeci znów przy lewej (nigdy równolegle obok siebie w szyku).',
        'Zachowuj min. 1 s odstępu od motocykla obok na zakładce oraz min. 2 s od motocykla jadącego bezpośrednio na tym samym torze.',
        'Na krętych odcinkach lub przy wyprzedzaniu przechodzimy z zakładki na szyk pojedynczy (gęsiego).',
      ],
      icon: Icons.groups_rounded,
    ),
    MotorcycleSafetyTopic(
      id: 'passenger_and_child',
      title: 'Przewóz pasażera, kask (Art. 40) i dziecko do 7 lat (40 km/h!)',
      badge: 'PoRD 2026',
      summary:
          'Pasażer zmienia środek ciężkości i wydłuża drogę hamowania. Obowiązkowy kask z homologacją '
          'dotyczy kierowcy i pasażera, a przewóz małego dziecka wiąże się z twardym limitem prędkości.',
      rules: [
        'Pasażer: stopy zawsze na podnóżkach, chwyt za biodra/pas kierowcy lub fabryczne uchwyty, synchronizacja w pochyleniu (patrzy przez ramię kierowcy po wewnętrznej stronie zakrętu, nie prostuje się wbrew złożeniu!).',
        'Przed jazdą z pasażerem zwiększ napięcie wstępne tylnego amortyzatora i skoryguj wysokość reflektora mijania.',
        'Kask ochronny z homologacją (Art. 40 PoRD): obowiązkowy dla kierującego i pasażera motocykla, motoroweru i czterokołowca bez zamkniętego nadwozia i pasów.',
        'Dziecko do 7 lat na motocyklu (Art. 20 ust. 6 pkt 3 PoRD): maksymalna dopuszczalna prędkość motocykla (i z przyczepą) wynosi 40 km/h!',
      ],
      icon: Icons.airline_seat_recline_normal_rounded,
    ),
  ];

  static const List<MotorcycleCategoryAQuizQuestion> categoryAQuizQuestions = [
    MotorcycleCategoryAQuizQuestion(
      id: 'qa_1',
      question:
          'Ile powtórzeń po „ósemce” oraz przejazdów przez bramki należy wykonać na placu manewrowym WORD w zadaniu slalom wolny (Kat. A)?',
      options: [
        '3 przejazdy po ósemce i 1 przejazd przez bramki',
        '5 przejazdów po ósemce i dwukrotny przejazd przez bramki',
        '5 przejazdów po ósemce bez przejazdu przez bramki',
      ],
      correctIndex: 1,
      explanation:
          'W zadaniu „slalom wolny” egzaminowany wykonuje 5-krotny przejazd po ósemce w wyznaczonym prostokącie oraz dwukrotny przejazd przez bramki bez podparcia nogą i bez potrącenia pachołków.',
      legalOrWordBasis: 'Rozporządzenie ws. egzaminowania — Zadanie 2 (Kat. A/A1/A2)',
    ),
    MotorcycleCategoryAQuizQuestion(
      id: 'qa_2',
      question:
          'Jakie są minimalne wymagania dla slalomu szybkiego na egzaminie Kat. A w WORD?',
      options: [
        'Średnia prędkość min. 30 km/h wykonana na co najmniej 2. biegu',
        'Prędkość chwilowa min. 25 km/h na dowolnym biegu (może być 1. bieg)',
        'Średnia prędkość min. 50 km/h na 3. biegu',
      ],
      correctIndex: 0,
      explanation:
          'Slalom szybki musi zostać pokonany ze średnią prędkością min. 30 km/h oraz obowiązkowo na minimum 2. biegu (2. lub 3. bieg). Przejazd na 1. biegu przerywa próbę negatywnie.',
      legalOrWordBasis: 'Kryteria placu manewrowego WORD — Zadanie 3 (Slalom szybki)',
    ),
    MotorcycleCategoryAQuizQuestion(
      id: 'qa_3',
      question:
          'Kiedy w zadaniu „ominięcie przeszkody” (Kat. A) musi zostać osiągnięta prędkość co najmniej 50 km/h?',
      options: [
        'Dopiero po minięciu przeszkody na wyjściu z manewru',
        'W trakcie samego skrętu obok przeszkody',
        'Przed linią początku manewru (pomiar urządzeniem radarowym WORD)',
      ],
      correctIndex: 2,
      explanation:
          'Radar WORD mierzy prędkość przed linią rozpoczęcia manewru — prędkość min. 50 km/h jest bezwzględnym warunkiem ważności próby ominięcia przeszkody dla Kat. A, A1 i A2.',
      legalOrWordBasis: 'Kryteria placu manewrowego WORD — Zadanie 4',
    ),
    MotorcycleCategoryAQuizQuestion(
      id: 'qa_4',
      question:
          'Dlaczego powyżej ~25 km/h pchnięcie prawej manetki kierownicy do przodu powoduje skręt motocykla w prawo?',
      options: [
        'Ponieważ przednie koło lekko skręca w lewo, co wytrąca motocykl z równowagi i pochyla go w prawo (przeciwskręt)',
        'Ponieważ zwiększa się ciśnienie w prawej ladze zawieszenia',
        'Ponieważ tylne koło zaczyna wyprzedzać przednie po prawej stronie',
      ],
      correctIndex: 0,
      explanation:
          'To zasada przeciwskrętu: krótkie pchnięcie prawej manetki kieruje koło minimalnie w lewo, siła odśrodkowa/geometria pochyla motocykl w prawo i motocykl zacieśnia prawy zakręt.',
      legalOrWordBasis: 'Fizyka jazdy jednośladem — Przeciwskręt',
    ),
    MotorcycleCategoryAQuizQuestion(
      id: 'qa_5',
      question:
          'Jak powinien postąpić motocyklista, gdy musi gwałtownie zahamować jadąc w głębokim złożeniu na zakręcie?',
      options: [
        'Zacisnąć z całej siły przedni hamulec w pełnym złożeniu',
        'Najpierw wyprostować motocykl do pionu, a dopiero potem wykonać maksymalne hamowanie',
        'Zablokować tylne koło i położyć motocykl na bok (lowside)',
      ],
      correctIndex: 1,
      explanation:
          'W złożeniu opona zużywa przyczepność na pokonanie siły odśrodkowej. Wyprostowanie motocykla do pionu przed maksymalnym hamowaniem zapobiega uślizgowi przedniego koła i wypadnięciu z toru jazdy.',
      legalOrWordBasis: 'Technika bezpieczeństwa — Hamowanie w zakręcie',
    ),
    MotorcycleCategoryAQuizQuestion(
      id: 'qa_6',
      question:
          'Czym różni się wypadek typu „highside” od „lowside” i jak reagować na zjawisko „shimmy”?',
      options: [
        'Highside to łagodny ślizg na boku, a przy shimmy trzeba jak najmocniej ścisnąć kierownicę',
        'Highside to gwałtowne odzyskanie przyczepności tylnego koła i katapultowanie kierowcy nad motocyklem; przy shimmy należy rozluźnić ręce i odjąć gaz',
        'Lowside występuje wyłącznie podczas jazdy po autostradzie w szyku zakładkowym',
      ],
      correctIndex: 1,
      explanation:
          'Highside jest znacznie groźniejszy od lowside, bo wyrzuca kierowcę w powietrze. Przy drganiach kierownicy (shimmy) nie wolno kurczowo ściskać manetek — trzeba odjąć gaz i ustabilizować motocykl.',
      legalOrWordBasis: 'Fizyka jazdy — Shimmy, Highside vs Lowside',
    ),
    MotorcycleCategoryAQuizQuestion(
      id: 'qa_7',
      question:
          'Który zestaw odzieży jest bezwzględnie wymagany od kursanta na egzaminie praktycznym WORD na Kat. A?',
      options: [
        'Kask z homologacją, kurtka z długim rękawem, długie spodnie, pełne buty zakrywające kostkę oraz rękawice zakrywające dłoń',
        'Wyłącznie kask z homologacją i okulary ochronne',
        'Kask, krótki rękaw w upały powyżej 25°C, długie spodnie i buty sportowe przed kostkę',
      ],
      correctIndex: 0,
      explanation:
          'Rozporządzenie ws. egzaminowania wymaga pełnego stroju: zapięty kask z atestem, kurtka z długim rękawem, długie spodnie, pełne obuwie za kostkę oraz rękawice zakrywające całą dłoń.',
      legalOrWordBasis: 'Rozporządzenie ws. egzaminowania — Strój egzaminacyjny WORD',
    ),
    MotorcycleCategoryAQuizQuestion(
      id: 'qa_8',
      question:
          'Jaka maksymalna prędkość obowiązuje kierującego motocyklem podczas przewożenia dziecka w wieku do 7 lat oraz jaki szyk stosujemy w grupie?',
      options: [
        'Maks. 60 km/h poza obszarem zabudowanym; w grupie jedziemy równolegle obok siebie',
        'Maks. 40 km/h (Art. 20 ust. 6 pkt 3 PoRD); w grupie stosujemy szyk zakładkowy (zygzakiem na jednym pasie)',
        'Maks. 50 km/h; pasażer prostuje tułów w przeciwną stronę niż pochylenie motocykla',
      ],
      correctIndex: 1,
      explanation:
          'Art. 20 ust. 6 pkt 3 PoRD ogranicza prędkość motocykla przewożącego dziecko do lat 7 do 40 km/h. W grupie motocykliści poruszają się w szyku zakładkowym, a pasażer zawsze podąża za pochyleniem kierowcy.',
      legalOrWordBasis: 'Art. 20 ust. 6 pkt 3 PoRD + Zasady jazdy w grupie i z pasażerem',
    ),
  ];
}
