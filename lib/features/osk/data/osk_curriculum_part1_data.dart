import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Kompletna baza merytoryczna pierwszych 8 modułów wykładowych OSK (Moduły 01–08,
/// łącznie 16 godzin lekcyjnych = 720 minut) zgodna z polskim Prawem o ruchu drogowym
/// (stan prawny 2026) oraz Rozporządzeniem w sprawie znaków i sygnałów drogowych.
abstract final class OskCurriculumPart1Data {
  static const int expectedModulesCount = 8;
  static const int expectedTotalLegalHours = 16;

  static const List<OskModule> modules = <OskModule>[
    _module01,
    _module02,
    _module03,
    _module04,
    _module05,
    _module06,
    _module07,
    _module08,
  ];

  // ===========================================================================
  // MODUŁ 01 (2h): Podstawowe pojęcia i hierarchia na drodze
  // ===========================================================================
  static const OskModule _module01 = OskModule(
    moduleNumber: 1,
    id: 'osk_module_01',
    titlePl: 'Podstawowe pojęcia i hierarchia na drodze',
    subtitlePl:
        'Uczestnicy ruchu, rodzaje dróg i obszarów, zasada ograniczonego zaufania oraz 4-stopniowa hierarchia norm',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[0, 1],
    topicKeywordsPl: <String>[
      'obszar zabudowany',
      'strefa zamieszkania',
      'strefa ruchu',
      'droga wewnętrzna',
      'droga gruntowa',
      'ograniczonego zaufania',
      'hierarchia',
      'uczestnik ruchu',
      'włączanie się do ruchu',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m01_s01',
        titlePl: 'Uczestnik ruchu, kierujący i pieszy (art. 2 PoRD)',
        bodyParagraphsPl: <String>[
          'Uczestnikiem ruchu jest pieszy, kierujący, a także inna osoba przebywająca w pojeździe lub na pojeździe znajdującym się na drodze (np. pasażer).',
          'Kierującym jest osoba, która kieruje pojazdem lub zespołem pojazdów, a także osoba, która prowadzi kolumnę pieszych, jedzie wierzchem albo pędzi zwierzęta pojedynczo lub w stadzie.',
          'Pieszym jest nie tylko osoba idąca pieszo, ale również osoba prowadząca, ciągnąca lub pchająca rower, motorower, motocykl, hulajnogę elektryczną, UTO, wózek dziecięcy lub inwalidzki, a także dziecko w wieku do 10 lat kierujące rowerem pod opieką osoby dorosłej.',
        ],
        keyRuleHighlightPl:
            'Prowadząc rower lub hulajnogę elektryczną pieszo po przejściu D-6, jesteś pieszym i masz pierwszeństwo przed pojazdami.',
        relatedSignCodes: <String>['D-6', 'C-16'],
        wordTrapWarningPl:
            'Pułapka WORD: Dziecko do lat 10 jadące na rowerze pod opieką osoby dorosłej jest w świetle prawa PIESZYM, dlatego może korzystać z chodnika i przejścia dla pieszych!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m01_s02',
        titlePl: 'Droga, jezdnia, pas ruchu, pobocze i skrzyżowanie',
        bodyParagraphsPl: <String>[
          'Droga to wydzielony pas terenu składający się z jezdni, pobocza, chodnika (drogi dla pieszych), drogi dla pieszych i rowerów lub drogi dla rowerów, łącznie z torowiskiem pojazdów szynowych.',
          'Jezdnia to część drogi przeznaczona do ruchu pojazdów. Pas ruchu to każdy z podłużnych pasów jezdni wystarczający do ruchu jednego rzędu pojazdów wielośladowych, oznaczony lub nieoznaczony znakami drogowymi.',
          'Skrzyżowaniem jest część drogi będąca połączeniem dróg albo jezdni jednej drogi w jednym poziomie, z wyjątkiem połączenia drogi o nawierzchni twardej z drogą o nawierzchni gruntowej lub z drogą wewnętrzną.',
        ],
        keyRuleHighlightPl:
            'Połączenie drogi asfaltowej z drogą gruntową, drogą wewnętrzną, wyjazdem z posesji lub stacji paliw NIE jest skrzyżowaniem i nie odwołuje znaków zakazu!',
        relatedSignCodes: <String>['D-1', 'A-5'],
        wordTrapWarningPl:
            'Pułapka WORD: Wyjazd z drogi gruntowej lub strefy zamieszkania nie tworzy skrzyżowania — kierujący włącza się do ruchu i musi ustąpić pierwszeństwa wszystkim pojazdom oraz pieszym.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m01_s03',
        titlePl: 'Obszar zabudowany (D-42 / D-43)',
        bodyParagraphsPl: <String>[
          'Obszar zabudowany oznaczony jest znakiem D-42 (biała tablica z czarnym zarysem budynków) i kończy się znakiem D-43. Prędkość dopuszczalna w obszarze zabudowanym dla wszystkich pojazdów wynosi 50 km/h przez całą dobę (od 1 czerwca 2021 r. nie obowiązuje dawny limit 60 km/h w nocy).',
          'W obszarze zabudowanym obowiązuje bezwzględny zakaz używania sygnałów dźwiękowych, chyba że jest to konieczne w związku z bezpośrednim niebezpieczeństwem.',
          'Zabrania się również pozostawiania pracującego silnika podczas postoju na obszarze zabudowanym (ponad 1 minutę), aby ograniczyć hałas i emisję spalin.',
        ],
        keyRuleHighlightPl:
            'Limit w obszarze zabudowanym to 50 km/h przez całą dobę (00:00–24:00), o ile znaki nie stanowią inaczej.',
        relatedSignCodes: <String>['D-42', 'D-43', 'B-33'],
        wordTrapWarningPl:
            'Pułapka WORD: Nie myl znaku D-42 (obszar zabudowany) z tablicą E-17a (nazwa miejscowości na zielonym tle). Sam znak E-17a nie wprowadza limitu 50 km/h!',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m01_s04',
        titlePl: 'Strefa zamieszkania (D-40 / D-41)',
        bodyParagraphsPl: <String>[
          'Strefa zamieszkania (D-40) to obszar o szczególnych zasadach ruchu, w którym maksymalna dopuszczalna prędkość pojazdu wynosi 20 km/h.',
          'Pieszy może korzystać z całej szerokości drogi i ma bezwzględne pierwszeństwo przed każdym pojazdem. Dzieci poniżej 7. roku życia mogą korzystać z drogi bez opieki dorosłych.',
          'Postój pojazdu jest dozwolony wyłącznie w miejscach wyznaczonych w tym celu. Urządzenia wymuszające powolną jazdę (progi zwalniające) nie muszą być tu oznaczane znakiem ostrzegawczym A-11a.',
        ],
        keyRuleHighlightPl:
            'Wyjazd ze strefy zamieszkania (D-41) na drogę jest ZAWSZE włączeniem się do ruchu — musisz ustąpić pierwszeństwa wszystkim uczestnikom ruchu.',
        relatedSignCodes: <String>['D-40', 'D-41', 'A-11a'],
        wordTrapWarningPl:
            'Pułapka WORD: W strefie zamieszkania wolno parkować TYLKO w miejscach wyraźnie wyznaczonych (np. znakiem D-18 lub liniami P-18), nigdy przy krawędzi jezdni „bo nie ma znaku B-36”.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m01_s05',
        titlePl: 'Strefa ruchu (D-52 / D-53)',
        bodyParagraphsPl: <String>[
          'Strefa ruchu (D-52) to obszar obejmujący co najmniej jedną drogę wewnętrzną, na który wjazdy i wyjazdy oznaczone są odpowiednimi znakami drogowymi.',
          'Na drogach wewnętrznych leżących w strefie ruchu obowiązują wszystkie przepisy Prawa o ruchu drogowym — identycznie jak na drogach publicznych (Policja i Straż Miejska mogą nakładać mandaty i punkty karne za wykroczenia, np. brak pasów, rozmowa przez telefon, nieprawidłowe parkowanie).',
          'Wyjazd ze strefy ruchu (D-53) na drogę publiczną stanowi włączenie się do ruchu i wymaga ustąpienia pierwszeństwa pojazdom oraz pieszym na drodze publicznej.',
        ],
        keyRuleHighlightPl:
            'W strefie ruchu (D-52) obowiązują wszystkie przepisy PoRD (prędkość, pasy, pierwszeństwo), a wyjazd za D-53 jest włączeniem się do ruchu.',
        relatedSignCodes: <String>['D-52', 'D-53'],
        wordTrapWarningPl:
            'Pułapka WORD: Poza strefą zamieszkania i strefą ruchu na zwykłej drodze wewnętrznej (np. parking pod marketem bez D-52) obowiązują przepisy tylko w zakresie koniecznym do uniknięcia zagrożenia oraz znaki tam ustawione.',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m01_s06',
        titlePl: 'Zasada ograniczonego zaufania i 4-stopniowa hierarchia na drodze',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 3 i art. 4 PoRD uczestnik ruchu ma prawo liczyć, że inni uczestnicy przestrzegają przepisów, chyba że okoliczności wskazują na możliwość odmiennego ich zachowania (zasada ograniczonego zaufania — np. dziecko przy krawężniku, chwiejący się pieszy, auto na sąsiednim pasie z włączonym kierunkowskazem).',
          'Art. 5 PoRD ustala ścisłą 4-stopniową hierarchię norm na drodze (od najważniejszej do najniższej): 1. Polecenia i sygnały osoby kierującej ruchem (policjant, żołnierz ŻW, strażnik miejski, uprawniony pracownik robót drogowych) → 2. Sygnały świetlne → 3. Znaki drogowe (pionowe i poziome) → 4. Przepisy ogólne (np. reguła prawej ręki).',
          'W przypadku konfliktu między poziomami zawsze wygrywa wyższy szczebel hierarchii (np. zielone światło na S-1 unieważnia stojący pod nim znak A-7 „Ustąp pierwszeństwa” lub B-20 „STOP”).',
        ],
        keyRuleHighlightPl:
            'Hierarchia na drodze: 1. Kierujący ruchem (Policjant) → 2. Sygnalizacja świetlna → 3. Znaki drogowe → 4. Reguły ogólne (prawa ręka).',
        relatedSignCodes: <String>['S-1', 'A-7', 'D-1'],
        wordTrapWarningPl:
            'Pułapka WORD: Gdy na skrzyżowaniu działa sygnalizacja świetlna, znaki pierwszeństwa (D-1, A-7, B-20) są NIEAKTYWNE! Stosujesz się do nich dopiero, gdy sygnalizacja jest wyłączona lub miga światło żółte.',
        minimumReadSeconds: 50,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 02 (2h): Znaki ostrzegawcze (A) i zakazu (B) w praktyce egzaminacyjnej
  // ===========================================================================
  static const OskModule _module02 = OskModule(
    moduleNumber: 2,
    id: 'osk_module_02',
    titlePl: 'Znaki ostrzegawcze (A) i zakazu (B) w praktyce egzaminacyjnej',
    subtitlePl:
        'Odległości ustawiania znaków A, odwoływanie zakazów przez skrzyżowanie oraz kluczowe różnice B-35/B-36, B-21/B-23 i B-25',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[2, 3],
    topicKeywordsPl: <String>[
      'ostrzegawczy',
      'zakazu',
      'odległość',
      'odwołuje',
      'skrzyżowanie',
      'zatrzymywania',
      'postoju',
      'wyprzedzania',
      'prędkości',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m02_s01',
        titlePl: 'Zasady ustawiania znaków ostrzegawczych (A-1..A-34)',
        bodyParagraphsPl: <String>[
          'Znaki ostrzegawcze (żółte trójkąty z czerwoną obwódką, wierzchołkiem skierowane do góry — z wyjątkiem A-7) ostrzegają o miejscach niebezpiecznych i nakazują zachowanie szczególnej ostrożności.',
          'Poza obszarem zabudowanym na drogach, gdzie dopuszczalna prędkość przekracza 60 km/h, znaki A umieszcza się w odległości od 150 m do 300 m od miejsca niebezpiecznego. Na pozostałych drogach (w tym w obszarze zabudowanym) — w odległości do 100 m.',
          'Wyjątkiem jest znak A-7 („Ustąp pierwszeństwa”), który umieszcza się bezpośrednio przed skrzyżowaniem: do 50 m poza obszarem zabudowanym i do 25 m w obszarze zabudowanym. Tabliczka T-1 wskazuje dokładną odległość, a T-2 długość odcinka niebezpiecznego.',
        ],
        keyRuleHighlightPl:
            'Odległość znaków A: 150–300 m na drogach > 60 km/h poza zabudowanym; do 100 m na pozostałych; A-7 do 50 m (poza) / do 25 m (w zabudowanym).',
        relatedSignCodes: <String>['A-1', 'A-7', 'T-1', 'T-2'],
        wordTrapWarningPl:
            'Pułapka WORD: Znak A-7 jako jedyny znak ostrzegawczy ma kształt trójkąta skierowanego wierzchołkiem w dół, aby kierowca rozpoznał go nawet po zasypaniu śniegiem!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m02_s02',
        titlePl: 'Odwoływanie zakazów przez skrzyżowanie vs znaki nieodwoływane',
        bodyParagraphsPl: <String>[
          'Większość znaków zakazu (np. B-25 zakaz wyprzedzania, B-33 ograniczenie prędkości, B-35 zakaz postoju, B-36 zakaz zatrzymywania się) obowiązuje od miejsca ustawienia do najbliższego skrzyżowania (lub znaku odwołującego zakaz: B-27, B-34, B-42).',
          'UWAGA: Skrzyżowanie NIE odwołuje zakazów o charakterze strefowym: B-39 (strefa ograniczonego postoju) oraz B-43 (strefa ograniczonej prędkości) — obowiązują one na całym obszarze strefy aż do znaków końca strefy B-40 i B-44!',
          'Skrzyżowanie nie odwołuje także znaku B-33 (lub innego zakazu) umieszczonego bezpośrednio pod tablicą z nazwą miejscowości E-17a — obowiązuje on wtedy na terenie całej miejscowości aż do tablicy E-18a (koniec miejscowości), chyba że zostanie zmieniony innym znakiem.',
        ],
        keyRuleHighlightPl:
            'Skrzyżowanie odwołuje pojedyncze zakazy B-25, B-33, B-35, B-36, ale NIE odwołuje stref (B-39, B-43) ani zakazów pod tablicą E-17a!',
        relatedSignCodes: <String>['B-33', 'B-39', 'B-43', 'B-44', 'E-17a'],
        wordTrapWarningPl:
            'Pułapka WORD: Połączenie drogi publicznej z drogą gruntową lub wyjazdem z parkingu/stacji benzynowej NIE jest skrzyżowaniem — zakaz (np. B-33 lub B-36) nadal po nim obowiązuje!',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m02_s03',
        titlePl: 'Różnica B-35 (zakaz postoju) vs B-36 (zakaz zatrzymywania się)',
        bodyParagraphsPl: <String>[
          'Znak B-35 („Zakaz postoju”) z jednym ukośnym paskiem zabrania postoju pojazdu, czyli unieruchomienia trwającego ponad 1 minutę, niewynikającego z warunków lub przepisów ruchu. Pozwala jednak na zatrzymanie do 1 minuty (np. wysadzenie pasażera lub szybki rozładunek).',
          'Znak B-36 („Zakaz zatrzymywania się”) z czerwonym krzyżem (X) zabrania jakiegokolwiek unieruchomienia pojazdu niewynikającego z warunków ruchu — nawet na 1 sekundę!',
          'Oba zakazy dotyczą tej strony drogi, po której zostały ustawione (obejmują jezdnię, pobocze oraz chodnik), chyba że tabliczka T-30 wskazuje dopuszczony sposób parkowania na chodniku lub T-25a/b/c precyzuje odcinek.',
        ],
        keyRuleHighlightPl:
            'B-35 (1 pasek) = zakaz postoju (> 1 min), wolno zatrzymać się do 1 minuty. B-36 (krzyż X) = absolutny zakaz zatrzymywania się choćby na sekundę.',
        relatedSignCodes: <String>['B-35', 'B-36', 'B-37', 'B-38', 'T-25a', 'T-30'],
        wordTrapWarningPl:
            'Pułapka WORD: Znak B-37 (jedna biała kreska rzymska I) zakazuje postoju w dni NIEPARZYSTE, a B-38 (II) w dni PARZYSTE — oba nie obowiązują w godzinach 21:00–24:00 (czas na przestawienie pojazdu).',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m02_s04',
        titlePl: 'Zakazy skręcania i zawracania: B-21, B-22, B-23, B-24',
        bodyParagraphsPl: <String>[
          'Znak B-21 („Zakaz skręcania w lewo”) zabrania skręcania w lewo na najbliższym skrzyżowaniu ORAZ automatycznie zabrania zawracania na tym skrzyżowaniu.',
          'Znak B-23 („Zakaz zawracania”) zabrania kierującym wyłącznie zawracania aż do najbliższego skrzyżowania włącznie, natomiast NIE zabrania skręcania w lewo!',
          'Znak B-22 („Zakaz skręcania w prawo”) zabrania jedynie skrętu w prawo na najbliższym skrzyżowaniu. Koniec zakazu zawracania wyznacza znak B-24 lub minięcie najbliższego skrzyżowania.',
        ],
        keyRuleHighlightPl:
            'B-21 zabrania skrętu w lewo ORAZ zawracania. B-23 zabrania TYLKO zawracania — skręt w lewo przy B-23 jest dozwolony!',
        relatedSignCodes: <String>['B-21', 'B-22', 'B-23', 'B-24'],
        wordTrapWarningPl:
            'Pułapka WORD: Pytanie „Czy za znakiem B-23 możesz skręcić w lewo na najbliższym skrzyżowaniu?” — prawidłowa odpowiedź to TAK! B-23 zabrania tylko zawracania.',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m02_s05',
        titlePl: 'Zakaz wyprzedzania B-25 vs B-26 — kogo dokładnie dotyczy?',
        bodyParagraphsPl: <String>[
          'Znak B-25 („Zakaz wyprzedzania”) zabrania kierującym pojazdami silnikowymi wyprzedzania pojazdów silnikowych wielośladowych.',
          'Oznacza to, że kierujący samochodem osobowym za znakiem B-25 MOŻE wyprzedzić motocykl jednośladowy (bez wózka bocznego), rower, motorower, hulajnogę elektryczną czy pojazd zaprzęgowy — pod warunkiem, że nie stoi linia ciągła P-4 lub nie ma innych zakazów.',
          'Znak B-26 („Zakaz wyprzedzania przez samochody ciężarowe”) zabrania wyprzedzania pojazdów silnikowych wielośladowych wyłącznie kierującym samochodami ciężarowymi o DMC przekraczającej 3,5 t, ciągnikami samochodowymi oraz pojazdami specjalnymi o DMC > 3,5 t (nie dotyczy aut osobowych kat. B!).',
        ],
        keyRuleHighlightPl:
            'Za znakiem B-25 autem osobowym NIE wolno wyprzedzać aut i pojazdów wielośladowych, ale WOLNO wyprzedzić jednośladowy motocykl lub rower!',
        relatedSignCodes: <String>['B-25', 'B-26', 'B-27'],
        wordTrapWarningPl:
            'Pułapka WORD: Znak B-25 nie dotyczy roweru ani motocykla jednośladowego jako pojazdu wyprzedzanego, a także nie zabrania wyprzedzania pojazdowi niesilnikowemu (np. rowerzysta może wyprzedzić stojący w korku samochód).',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m02_s06',
        titlePl: 'B-1, B-2 oraz obowiązek zatrzymania przed B-20 (STOP)',
        bodyParagraphsPl: <String>[
          'Znak B-1 („Zakaz ruchu w obu kierunkach”) zabrania ruchu wszelkich pojazdów z obu stron (nie dotyczy pieszych). Znak B-2 („Zakaz wjazdu”) zabrania wjazdu pojazdów na drogę lub jezdnię od strony jego umieszczenia (często stosowany na wlocie „pod prąd” drogi jednokierunkowej).',
          'Znak B-20 („STOP”) oznacza bezwzględny zakaz wjazdu na skrzyżowanie bez uprzedniego zatrzymania się oraz obowiązek ustąpienia pierwszeństwa kierującym poruszającym się drogą z pierwszeństwem.',
          'Zatrzymanie przy znaku B-20 powinno nastąpić w miejscu wyznaczonym linią bezwarunkowego zatrzymania P-12, a jeśli linia P-12 nie została namalowana — w miejscu zapewniającym dobrą widoczność drogi z pierwszeństwem (nigdy na ślepo przed samym słupkiem znaku, jeśli nic stamtąd nie widać).',
        ],
        keyRuleHighlightPl:
            'Przy B-20 zatrzymujesz się do zera przed linią P-12, a gdy jej brak — w miejscu zapewniającym widoczność drogi poprzecznej.',
        relatedSignCodes: <String>['B-1', 'B-2', 'B-20', 'P-12'],
        wordTrapWarningPl:
            'Pułapka WORD: Jeśli przed Tobą zatrzymało się auto na znaku STOP i odjechało, Ty również MUSISZ zatrzymać swoje koła do pełnego zera przed linią P-12! Przejechanie „na zderzaku” oznacza oblany egzamin.',
        minimumReadSeconds: 45,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 03 (2h): Znaki nakazu (C), informacyjne (D), kierunku (E) i poziome (P)
  // ===========================================================================
  static const OskModule _module03 = OskModule(
    moduleNumber: 3,
    id: 'osk_module_03',
    titlePl: 'Znaki nakazu (C), informacyjne (D), kierunku (E) i poziome (P)',
    subtitlePl:
        'Obowiązki przy znakach C-1..C-16, linie na jezdni P-1..P-21, tabliczki T-6a/c i T-25a/b/c oraz znaki D i E',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[4, 5],
    topicKeywordsPl: <String>[
      'nakazu',
      'informacyjny',
      'poziome',
      'linia ciągła',
      'linia przerywana',
      'strzałka',
      'kierunku',
      'tabliczka',
      'jednokierunkowa',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m03_s01',
        titlePl: 'Znaki nakazu kierunku jazdy i ruchu okrężnego (C-1..C-12, C-14)',
        bodyParagraphsPl: <String>[
          'Znaki nakazu C-1..C-8 (niebieskie koła z białą strzałką) zobowiązują kierującego do jazdy wyłącznie we wskazanym kierunku: przed znakiem (C-1) lub za znakiem (C-2..C-8). Znak C-2 („Nakaz jazdy w prawo za znakiem”) zabrania jazdy na wprost, w lewo i zawracania.',
          'Znaki C-9, C-10 i C-11 nakazują omijanie wysepki lub przeszkody odpowiednio z prawej, lewej lub z obu stron. Znak C-12 („Ruch okrężny”) nakazuje jazdę dookoła wyspy w kierunku wskazanym strzałkami.',
          'Znak C-14 („Prędkość minimalna”) nakazuje jazdę z prędkością nie mniejszą niż podana na znaku, chyba że warunki ruchu lub bezpieczeństwa wymagają jej zmniejszenia (koniec wyznacza C-15).',
        ],
        keyRuleHighlightPl:
            'Znak C-12 sam w sobie nakazuje ruch okrężny, ale NIE oznacza pierwszeństwa dla jadących po rondzie — pierwszeństwo reguluje dopiero A-7!',
        relatedSignCodes: <String>['C-1', 'C-2', 'C-5', 'C-9', 'C-12', 'C-14'],
        wordTrapWarningPl:
            'Pułapka WORD: Nie myl C-5 („Nakaz jazdy prosto” — okrągły, dotyczy całego skrzyżowania) z D-3 („Droga jednokierunkowa” — kwadratowy, dopuszcza skręt na skrzyżowaniu jeśli nie ma innych zakazów).',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m03_s02',
        titlePl: 'Drogi dla rowerów i pieszych (C-13, C-16, C-13/C-16)',
        bodyParagraphsPl: <String>[
          'Znak C-13 oznacza drogę dla rowerów — kierujący rowerem (oraz hulajnogą elektryczną i UTO) ma obowiązek korzystać z tej drogi, jeżeli jest ona wyznaczona dla kierunku, w którym się porusza. Zabrania się tam ruchu pieszych i pojazdów samochodowych.',
          'Znak C-16 oznacza drogę dla pieszych (chodnik). Jeżeli na jednej tarczy występują symbole C-13 i C-16 oddzielone kreską PIONOWĄ, rowerzyści i piesi mają osobne pasy po wskazanej stronie.',
          'Jeżeli symbole na tarczy C-13/C-16 oddzielone są kreską POZIOMĄ, droga jest wspólna dla pieszych i rowerzystów, a rowerzysta ma obowiązek ustępować pierwszeństwa pieszym!',
        ],
        keyRuleHighlightPl:
            'Kreska PIONOWA na znaku C-13/C-16 = oddzielne drogi obok siebie; kreska POZIOMA = wspólna droga (pieszy ma pierwszeństwo przed rowerem).',
        relatedSignCodes: <String>['C-13', 'C-16'],
        wordTrapWarningPl:
            'Pułapka WORD: Wjeżdżając na teren posesji przez drogę dla rowerów (C-13), kierujący samochodem musi ustąpić pierwszeństwa rowerzyście jadącemu tą drogą.',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m03_s03',
        titlePl: 'Linie na jezdni: P-1, P-2, P-3 i podwójna ciągła P-4',
        bodyParagraphsPl: <String>[
          'Znak poziomy P-1 (linia pojedyncza przerywana) rozdziela pasy ruchu o tym samym lub przeciwnym kierunku — wolno ją przekraczać przy zmianie pasa lub wyprzedzaniu.',
          'Znak P-2 (linia pojedyncza ciągła) i P-4 (linia podwójna ciągła) oznaczają bezwzględny zakaz przejeżdżania przez te linie oraz najeżdżania na nie.',
          'Znak P-3 (linia jednostronnie przekraczalna) składa się z linii ciągłej i przerywanej obok siebie: wolno ją przekraczać wyłącznie od strony linii przerywanej (przy powrocie na swój pas po wyprzedzaniu można przejechać z powrotem od strony ciągłej, jeśli manewr rozpoczęto prawidłowo).',
        ],
        keyRuleHighlightPl:
            'Linia P-4 (podwójna ciągła) zabrania najeżdżania i przejeżdżania nawet podczas wyprzedzania powolnego roweru lub traktora!',
        relatedSignCodes: <String>['P-1', 'P-2', 'P-3', 'P-4'],
        wordTrapWarningPl:
            'Pułapka WORD: Podczas wyprzedzania roweru musisz zachować min. 1 metr odstępu — jeżeli szerokość pasa nie pozwala na 1 m bez najechania na P-4, NIE WOLNO Ci wyprzedzić rowerzysty!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m03_s04',
        titlePl: 'Strzałki kierunkowe P-8, linie zatrzymania P-12/P-13 i P-21',
        bodyParagraphsPl: <String>[
          'Strzałki kierunkowe P-8a (na wprost), P-8b (w lewo lub w prawo), P-8c (w dwóch kierunkach) oznaczają, że z zajmowanego pasa ruchu wolno jechać wyłącznie we wskazanych kierunkach.',
          'Strzałka P-8b skierowana w lewo umieszczona na skrajnym lewym pasie zezwala również na zawracanie, chyba że stoi znak B-23 („Zakaz zawracania”) lub sygnalizator kierunkowy S-3 ma strzałkę tylko w lewo.',
          'Linia P-12 (gruba linia ciągła poprzeczna) wyznacza miejsce bezwarunkowego zatrzymania przy B-20 (STOP). Linia P-13 (rząd trójkątów) oznacza miejsce warunkowego zatrzymania przy A-7. Powierzchnia P-21 (ukośne białe pasy w obwódce) jest wyłączona z ruchu — zakaz wjazdu i zatrzymywania!',
        ],
        keyRuleHighlightPl:
            'Ze skrajnego lewego pasa ze strzałką P-8b w lewo wolno także zawracać, o ile nie zabrania tego B-23 ani sygnalizator S-3.',
        relatedSignCodes: <String>['P-8a', 'P-8b', 'P-12', 'P-13', 'P-21'],
        wordTrapWarningPl:
            'Pułapka WORD: Wjazd lub choćby muśnięcie kołem powierzchni wyłączonej z ruchu P-21 na egzaminie praktycznym skutkuje przerwaniem egzaminu lub błędem.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m03_s05',
        titlePl: 'Tabliczki do znaków: T-6a/T-6c (łamane pierwszeństwo) i T-25a/b/c',
        bodyParagraphsPl: <String>[
          'Tabliczki T-6a (umieszczana pod D-1) oraz T-6c (umieszczana pod A-7 lub B-20) przedstawiają rzeczywisty układ dróg na skrzyżowaniu: gruba linia oznacza drogę z pierwszeństwem, a cienkie linie to drogi podporządkowane.',
          'Tabliczki T-25a, T-25b i T-25c stosuje się pod znakami zakazu zatrzymywania się (B-36) lub postoju (B-35): T-25a (strzałka w górę) oznacza początek zakazu, T-25b (strzałka w obie strony) jego kontynuację, a T-25c (strzałka w dół) koniec obowiązywania zakazu.',
        ],
        keyRuleHighlightPl:
            'T-6a / T-6c: gruba linia = droga z pierwszeństwem. T-25a = początek zakazu, T-25b = kontynuacja, T-25c = koniec zakazu postoju/zatrzymywania.',
        relatedSignCodes: <String>['T-6a', 'T-6c', 'T-25a', 'T-25b', 'T-25c'],
        wordTrapWarningPl:
            'Pułapka WORD: Za znakiem B-36 z tabliczką T-25c (strzałka w dół) zakaz zatrzymywania się KOŃCZY SIĘ — w tym miejscu możesz już legalnie zaparkować!',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m03_s06',
        titlePl: 'Kluczowe znaki informacyjne (D) i kierunku miejscowości (E)',
        bodyParagraphsPl: <String>[
          'Znak D-1 oznacza drogę z pierwszeństwem (odwoływany znakiem D-2). Znak D-3 oznacza drogę jednokierunkową, na której wszystkie pasy służą do jazdy w jednym kierunku — cofanie jest dopuszczalne z zachowaniem ostrożności, ale zawracanie jest zakazane.',
          'Znak D-4a („Droga bez przejazdu”) informuje jedynie o braku dalszego przejazdu (tzw. ślepa ulica) — wjazd jest w pełni dozwolony! Znak D-51 uprzedza o automatycznej kontroli prędkości (fotoradar).',
          'Znaki E-17a i E-18a (zielone tablice z nazwą miejscowości) wskazują początek i koniec miejscowości, ale same nie zmieniają limitu prędkości (50 km/h wprowadza dopiero biały znak D-42).',
        ],
        keyRuleHighlightPl:
            'Znak D-3 (droga jednokierunkowa) NIE zabrania cofania (chyba że na moście/wiadukcie/w tunelu), ale ZABRANIA zawracania.',
        relatedSignCodes: <String>['D-1', 'D-2', 'D-3', 'D-4a', 'D-18', 'D-51', 'E-17a', 'E-18a'],
        wordTrapWarningPl:
            'Pułapka WORD: Znak D-18 (Parking) nie zezwala na pozostawienie pojazdu wbrew tabliczką określonym warunkom (np. T-30 lub T-29 dla osób niepełnosprawnych bez karty parkingowej).',
        minimumReadSeconds: 40,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 04 (2h): Skrzyżowania równorzędne i ze znakami pierwszeństwa
  // ===========================================================================
  static const OskModule _module04 = OskModule(
    moduleNumber: 4,
    id: 'osk_module_04',
    titlePl: 'Skrzyżowania równorzędne i ze znakami pierwszeństwa',
    subtitlePl:
        'Reguła prawej ręki, pierwszeństwo tramwaju, łamane pierwszeństwo D-1 + T-6a oraz ruch okrężny C-12',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[6, 7],
    topicKeywordsPl: <String>[
      'równorzędne',
      'prawa strona',
      'prawej strony',
      'pierwszeństwo',
      'łamane pierwszeństwo',
      'rondo',
      'ruch okrężny',
      'skręt w lewo',
      'tramwaj',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m04_s01',
        titlePl: 'Skrzyżowanie równorzędne i reguła prawej ręki (art. 25 PoRD)',
        bodyParagraphsPl: <String>[
          'Na skrzyżowaniu równorzędnym (brak znaków pierwszeństwa lub stoi znak ostrzegawczy A-5 „Skrzyżowanie dróg”) obowiązuje reguła prawej ręki: kierujący pojazdem zbliżającym się do skrzyżowania jest obowiązany zachować szczególną ostrożność i ustąpić pierwszeństwa pojazdowi nadjeżdżającemu z prawej strony.',
          'Jeżeli kierujący skręca w lewo, ma obowiązek ustąpić pierwszeństwa również pojazdowi jadącemu z kierunku przeciwnego na wprost lub skręcającemu w prawo (ponieważ w trakcie skrętu w lewo znajduje się on po prawej stronie pojazdu skręcającego).',
          'W sytuacji tzw. „zablokowanego skrzyżowania” (cztery pojazdy ze wszystkich wlotów) kolejność przejazdu ustala się na zasadzie uprzejmościowej i kontaktu wzrokowego.',
        ],
        keyRuleHighlightPl:
            'Na skrzyżowaniu równorzędnym (A-5): zawsze ustępujesz pojazdowi z prawej strony, a skręcając w lewo — także jadącemu z przeciwka na wprost lub w prawo.',
        relatedSignCodes: <String>['A-5'],
        wordTrapWarningPl:
            'Pułapka WORD: Znak A-5 NIE daje pierwszeństwa — wręcz przeciwnie, ostrzega o skrzyżowaniu równorzędnym, na którym musisz stosować regułę prawej ręki!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m04_s02',
        titlePl: 'Pierwszeństwo tramwaju: równorzędne vs znaki pierwszeństwa',
        bodyParagraphsPl: <String>[
          'Na skrzyżowaniu równorzędnym kierujący pojazdem szynowym (tramwajem) ma BEZWZGLĘDNE pierwszeństwo przed pojazdami kołowymi, niezależnie od tego, z której strony nadjeżdża (z lewej, z prawej czy z przeciwka).',
          'Na skrzyżowaniu ze znakami regulującymi pierwszeństwo (D-1, A-7, B-20) tramwaj PODLEGA ZNAKOM tak samo jak każdy inny pojazd! Jeśli tramwaj ma przed sobą znak A-7 lub B-20, musi ustąpić pierwszeństwa samochodom na drodze z pierwszeństwem.',
          'Wyjątek na skrzyżowaniu ze znakami: gdy dwa pojazdy znajdują się jednocześnie na drodze z pierwszeństwem (lub oba na drodze podporządkowanej) i ich tory ruchu się przecinają (np. skręt w lewo), tramwaj ma pierwszeństwo przed pojazdem kołowym nawet wtedy, gdy tramwaj skręca w lewo, a auto jedzie z przeciwka na wprost!',
        ],
        keyRuleHighlightPl:
            'Równorzędne: tramwaj ma pierwszeństwo ZAWSZE. Ze znakami: tramwaj słucha znaków (A-7/D-1), ale w tej samej grupie (np. oboje na D-1) ma pierwszeństwo przed autem!',
        relatedSignCodes: <String>['D-1', 'A-7', 'B-20', 'A-5'],
        wordTrapWarningPl:
            'Pułapka WORD: Tramwaj skręcający w lewo z drogi z pierwszeństwem (D-1) ma pierwszeństwo przed samochodem jadącym z przeciwka na wprost tą samą drogą z pierwszeństwem (art. 25 ust. 2 nie działa przeciwko tramwajowi)!',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m04_s03',
        titlePl: 'Skrzyżowanie z łamanym pierwszeństwem (D-1 + T-6a, A-7 + T-6c)',
        bodyParagraphsPl: <String>[
          'Łamane pierwszeństwo oznacza, że droga z pierwszeństwem (gruba linia na tabliczce T-6a/T-6c) zmienia swój kierunek na skrzyżowaniu (np. skręca w lewo lub w prawo).',
          'Hierarchia przejazdu: najpierw przejeżdżają pojazdy poruszające się drogą z pierwszeństwem (między sobą stosują regułę prawej ręki, a tramwaj ma pierwszeństwo), a dopiero potem pojazdy z dróg podporządkowanych (również między sobą stosujące regułę prawej ręki).',
          'Kierunkowskazy na łamanym pierwszeństwie: ZAWSZE sygnalizujesz zmianę kierunku jazdy! Jeśli jedziesz drogą z pierwszeństwem, która skręca w lewo, i jedziesz za nią w lewo — WŁĄCZASZ lewy kierunkowskaz. Jeśli zjeżdżasz z niej na wprost w drogę podporządkowaną — NIE włączasz kierunkowskazu.',
        ],
        keyRuleHighlightPl:
            'Zmieniając kierunek jazdy na skrzyżowaniu (nawet zgodnie z grubą linią na T-6a), ZAWSZE włączasz kierunkowskaz!',
        relatedSignCodes: <String>['D-1', 'T-6a', 'A-7', 'T-6c'],
        wordTrapWarningPl:
            'Pułapka WORD: Dwa pojazdy na drogach podporządkowanych (A-7 + T-6c) w relacji między sobą stosują zasadę prawej ręki i ustępowania przy skręcie w lewo.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m04_s04',
        titlePl: 'Rondo klasyczne (C-12 + A-7) vs rondo równorzędne (samo C-12)',
        bodyParagraphsPl: <String>[
          'Na większości polskich rond przed wjazdem stoją dwa znaki: C-12 („Ruch okrężny”) oraz A-7 („Ustąp pierwszeństwa”). Wtedy kierujący wjeżdżający na rondo musi ustąpić pierwszeństwa wszystkim pojazdom znajdującym się już na rondzie.',
          'Jeżeli przed rondem stoi WYŁĄCZNIE znak C-12 (bez znaku A-7 i bez sygnalizacji), rondo jest skrzyżowaniem równorzędnym! Oznacza to, że pojazd wjeżdżający na rondo z prawej strony ma pierwszeństwo przed pojazdem jadącym już po rondzie.',
          'Zasada ta dotyczy również tramwajów: na rondzie z C-12 + A-7 tramwaj wyjeżdżający z ronda przecina jezdnię i ma pierwszeństwo przed autami opuszczającymi rondo lub na nie wjeżdżającymi (wjeżdżający mają A-7, a opuszczający przecinają tor tramwaju).',
        ],
        keyRuleHighlightPl:
            'C-12 + A-7 = ustępujesz tym na rondzie. Samo C-12 (bez A-7) = rondo równorzędne: jadący po rondzie ustępuje wjeżdżającym z prawej!',
        relatedSignCodes: <String>['C-12', 'A-7'],
        wordTrapWarningPl:
            'Pułapka WORD: Na egzaminie często pojawia się grafika ronda z samym znakiem C-12 bez A-7 — pamiętaj wtedy o regule prawej ręki!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m04_s05',
        titlePl: 'Kierunkowskazy i zmiana pasa na skrzyżowaniu o ruchu okrężnym',
        bodyParagraphsPl: <String>[
          'Wjeżdżając na rondo, NIE włącza się lewego kierunkowskazu (chyba że zmieniasz pas ruchu na wielopasowym wlocie przed rondem). Jadąc dookoła wyspy, poruszasz się po swoim pasie bez zmiany kierunku.',
          'Prawy kierunkowskaz włącza się bezpośrednio przed zjazdem z ronda (po minięciu zjazdu poprzedzającego Twój zjazd). Wyjątkiem jest małe rondo, gdzie od razu skręcasz w pierwszy zjazd w prawo — wtedy prawy kierunkowskaz możesz włączyć już przed wjazdem.',
          'Na rondzie wielopasowym zmiana pasa ruchu (np. z wewnętrznego na zewnętrzny przed zjazdem) wymaga ustąpienia pierwszeństwa pojazdom jadącym po pasie zewnętrznym.',
        ],
        keyRuleHighlightPl:
            'Przed wjazdem na rondo nie włączasz lewego kierunkowskazu; prawy kierunkowskaz włączasz przy opuszczaniu ronda.',
        relatedSignCodes: <String>['C-12', 'P-8a', 'P-8b'],
        wordTrapWarningPl:
            'Pułapka WORD: Zjazd z wewnętrznego pasa ronda bezpośrednio w prawo (przecinając pas zewnętrzny) jest niebezpiecznym wymuszeniem pierwszeństwa — przed zjazdem musisz wcześniej zmienić pas na zewnętrzny (chyba że znaki P-8 pozwalają inaczej).',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m04_s06',
        titlePl: 'Zakaz wjazdu przy zatorze oraz pojazdy uprzywilejowane',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 25 ust. 4 PoRD kierującemu zabrania się wjeżdżania na skrzyżowanie, jeżeli na skrzyżowaniu lub za nim nie ma miejsca do kontynuowania jazdy (zator drogowy) — zakaz ten obowiązuje nawet wtedy, gdy sygnalizator nadaje światło zielone!',
          'Pojazdem uprzywilejowanym jest pojazd wysyłający jednocześnie sygnały świetlne (niebieskie światła błyskowe) i dźwiękowe (syrena) — wyjątkiem jest jazda w kolumnie, gdzie pojazd na początku i końcu ma niebieskie/czerwone światła.',
          'Każdy uczestnik ruchu ma obowiązek ułatwić przejazd pojazdowi uprzywilejowanemu, w szczególności niezwłocznie usunąć się z jego drogi i w razie potrzeby zatrzymać się. Pojazd uprzywilejowany ma pierwszeństwo przed wszystkimi (nawet przed tramwajem).',
        ],
        keyRuleHighlightPl:
            'Nie wolno wjechać na skrzyżowanie bez miejsca do zjazdu za nim (nawet na zielonym!). Pojazd uprzywilejowany musi mieć włączone światła niebieskie I dźwięk.',
        relatedSignCodes: <String>['S-1', 'D-1'],
        wordTrapWarningPl:
            'Pułapka WORD: Radiowóz z włączonymi TYLKO niebieskimi światłami błyskowymi (bez sygnału dźwiękowego) podczas postoju lub jazdy NIE jest pojazdem uprzywilejowanym w ruchu (chyba że tworzy kolumnę).',
        minimumReadSeconds: 40,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 05 (2h): Sygnalizacja świetlna (S-1..S-7) i gesty policjanta
  // ===========================================================================
  static const OskModule _module05 = OskModule(
    moduleNumber: 5,
    id: 'osk_module_05',
    titlePl: 'Sygnalizacja świetlna (S-1..S-7) i gesty policjanta',
    subtitlePl:
        'Sygnalizator ogólny S-1 vs kierunkowy S-3, warunkowy skręt S-2 oraz postawa i gesty osoby kierującej ruchem',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[8],
    topicKeywordsPl: <String>[
      'sygnalizator',
      'sygnalizacja',
      'światło zielone',
      'światło żółte',
      'światło czerwone',
      'strzałka warunkowa',
      'kierujący ruchem',
      'policjant',
      'postawa',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m05_s01',
        titlePl: 'Sygnalizator ogólny S-1 — znaczenie sygnałów i kolizyjny skręt',
        bodyParagraphsPl: <String>[
          'Sygnał zielony na sygnalizatorze ogólnym S-1 zezwala na wjazd za sygnalizator, ale NIE daje bezkolizyjnego przejazdu: skręcając w lewo, musisz ustąpić pierwszeństwa pojazdom jadącym z kierunku przeciwnego na wprost lub skręcającym w prawo, a skręcając w dowolną stronę — także pieszym i rowerzystom przekraczającym drogę poprzeczną.',
          'Sygnał żółty oznacza zakaz wjazdu za sygnalizator, chyba że w chwili zapalenia się tego sygnału pojazd znajduje się tak blisko sygnalizatora, że nie może być zatrzymany przed nim bez gwałtownego hamowania.',
          'Sygnał czerwony i żółty jednocześnie (przed zielonym) oznacza zakaz wjazdu za sygnalizator i zapowiada szybkie nadanie sygnału zielonego.',
        ],
        keyRuleHighlightPl:
            'Na sygnalizatorze ogólnym S-1 (pełne zielone kółko) skręt w lewo lub w prawo jest KOLIZYJNY z pieszymi i autami z przeciwka!',
        relatedSignCodes: <String>['S-1'],
        wordTrapWarningPl:
            'Pułapka WORD: Sygnał zielony na S-1 nie zezwala na wjazd za sygnalizator, jeżeli z powodu zatoru na skrzyżowaniu nie ma możliwości jego opuszczenia.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m05_s02',
        titlePl: 'Sygnalizator kierunkowy S-3 — bezkolizyjny przejazd i zawracanie',
        bodyParagraphsPl: <String>[
          'Sygnalizator kierunkowy S-3 wyświetla strzałki kierunkowe (na czarnym tle podczas zielonego lub kolorowe na czarnym tle). Nadawany sygnał zielony oznacza, że podczas jazdy we wskazanym przez strzałkę kierunku NIE występuje kolizja z innymi uczestnikami ruchu!',
          'Oznacza to, że piesi na drodze poprzecznej oraz pojazdy z przeciwka mają w tym czasie światło czerwone — możesz jechać płynnie bez zatrzymywania się przed przejściem.',
          'UWAGA na zawracanie: jeżeli na sygnalizatorze S-3 widnieje strzałka skierowana wyłącznie w lewo (bez dodatkowej strzałki w dół), ZABRANIA SIĘ zawracania! Zawracać wolno tylko wtedy, gdy na S-3 znajduje się strzałka wskazująca w lewo i w dół.',
        ],
        keyRuleHighlightPl:
            'Zielona strzałka na S-3 = ruch BEZKOLIZYJNY. Jeśli S-3 pokazuje tylko skręt w lewo (bez strzałki w dół), zawracanie jest ZABRONIONE!',
        relatedSignCodes: <String>['S-3', 'B-23'],
        wordTrapWarningPl:
            'Pułapka WORD: Zawrócenie na sygnalizatorze S-3 ze strzałką wyłącznie w lewo to jeden z najczęstszych błędów powodujących natychmiastowe oblanie egzaminu praktycznego.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m05_s03',
        titlePl: 'Warunkowy skręt na zielonej strzałce S-2 — bezwzględne STOP!',
        bodyParagraphsPl: <String>[
          'Sygnalizator S-2 (czerwone światło główne + mała zielona strzałka skierowana w prawo, rzadziej w lewo) zezwala na warunkowe skręcenie w kierunku wskazanym strzałką.',
          'Aby legalnie wykonać manewr na S-2, musisz spełnić DWA bezwzględne warunki: 1. ZATRZYMAĆ pojazd przed sygnalizatorem (pełne zatrzymanie kół do 0 km/h, identycznie jak przy znaku B-20 STOP!), 2. Ustąpić pierwszeństwa pieszym, rowerzystom i pojazdom poruszającym się po drodze poprzecznej.',
          'Jeżeli strzałka zgaśnie w trakcie dojeżdżania, nie wolno wjeżdżać za sygnalizator. Warunkowy skręt w lewo na S-2 zezwala również na zawracanie ze skrajnego lewego pasa, o ile nie ma znaku B-23.',
        ],
        keyRuleHighlightPl:
            'Zielona strzałka warunkowa S-2 wymaga BEZWZGLĘDNEGO ZATRZYMANIA przed sygnalizatorem do 0 km/h, nawet jeśli droga i chodnik są zupełnie puste!',
        relatedSignCodes: <String>['S-2', 'B-20'],
        wordTrapWarningPl:
            'Pułapka WORD: Samo zwolnienie do 2 km/h przed strzałką S-2 (tzw. „przetoczenie się”) to błąd krytyczny i wynik negatywny na egzaminie WORD!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m05_s04',
        titlePl: 'Sygnalizatory S-4, S-5, S-6, S-7 oraz SB i ST',
        bodyParagraphsPl: <String>[
          'Sygnalizator S-4 (nad pasami ruchu): zielona strzałka skierowana w dół zezwala na jazdę tym pasem, a czerwony krzyżyk oznacza zakaz wjazdu na ten pas. Sygnalizator S-7 (żółta skośna strzałka) nakazuje jak najszybsze opuszczenie pasa ruchu we wskazanym kierunku.',
          'Sygnalizator S-5 przeznaczony jest dla pieszych: sygnał zielony zezwala na wejście, natomiast sygnał zielony migający oznacza, że za chwilę zapali się czerwone — pieszy ma zakaz wchodzenia na przejście, a będący już na nim powinien je jak najszybciej opuścić.',
          'Sygnalizator S-6 dotyczy rowerzystów (oraz hulajnóg elektrycznych i UTO na przejeździe). Sygnalizatory SB (autobusowy) i ST (tramwajowy) nadają białe sygnały (kreski/kropki) przeznaczone wyłącznie dla komunikacji zbiorowej.',
        ],
        keyRuleHighlightPl:
            'Czerwony krzyżyk na S-4 bezwzględnie zamyka pas ruchu; migające zielone na S-5 zabrania pieszemu wejścia na przejście.',
        relatedSignCodes: <String>['S-4', 'S-5', 'S-6', 'S-7', 'SB', 'ST'],
        wordTrapWarningPl:
            'Pułapka WORD: Kierujący samochodem osobowym nie stosuje się do białych sygnałów na sygnalizatorze tramwajowym ST — patrzy na S-1/S-3.',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m05_s05',
        titlePl: 'Gesty policjanta: postawa bokiem vs przodem i tyłem',
        bodyParagraphsPl: <String>[
          'Polecenia osoby kierującej ruchem stoją na szczycie hierarchii (art. 5 PoRD) — unieważniają sygnalizację świetlną i wszystkie znaki pierwszeństwa.',
          'Postawa BOKIEM do nadjeżdżających pojazdów (ramiona opuszczone wzdłuż tułowia lub rozłożone poziomo) oznacza RUCH OTWARTY (odpowiednik światła zielonego) dla kierunków równoległych do linii ramion policjanta!',
          'Postawa PRZODEM lub TYŁEM do nadjeżdżających pojazdów oznacza BEZWZGLĘDNY ZAKAZ WJAZDU na skrzyżowanie (odpowiednik światła czerwonego) dla tych kierunków.',
        ],
        keyRuleHighlightPl:
            'Policjant stoi BOKIEM = jedziesz (zielone). Policjant stoi PRZODEM lub TYŁEM = stoisz (czerwone)!',
        relatedSignCodes: <String>['S-1'],
        wordTrapWarningPl:
            'Pułapka WORD: Jeśli policjant stoi bokiem (ruch otwarty), ale skręcasz w lewo, musisz ustąpić pojazdom jadącym z przeciwka na wprost — dokładnie tak jak na sygnalizatorze S-1!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m05_s06',
        titlePl: 'Ręka policjanta w górze oraz dodatkowe sygnały kierującego ruchem',
        bodyParagraphsPl: <String>[
          'Podniesienie ręki policjanta PIONOWO DO GÓRY oznacza zmianę dotychczas nadawanego sygnału (odpowiednik światła żółtego): dla nadjeżdżających oznacza zakaz wjazdu na skrzyżowanie, chyba że są tak blisko, że nie mogą się bezpiecznie zatrzymać; dla tych, którzy już są na skrzyżowaniu — nakaz opuszczenia go.',
          'Wyciągnięcie prawej ręki w przód i lewej w bok (tzw. zamknięcie dla lewoskrętu) lub przywoływanie dłonią/tarczą nakazuje wykonanie konkretnego manewru. Zatrzymanie pojazdu poza skrzyżowaniem policjant sygnalizuje tarczą do zatrzymywania pojazdów (lub latarką o czerwonym świetle w nocy).',
        ],
        keyRuleHighlightPl:
            'Ręka policjanta podniesiona pionowo w górę = odpowiednik światła żółtego (za chwilę zmiana kierunku ruchu).',
        relatedSignCodes: <String>['S-1'],
        wordTrapWarningPl:
            'Pułapka WORD: Gdy policjant zamyka ruch ręką w górze, kierowca jadący za sygnalizatorem z zielonym światłem MUSI się zatrzymać — policjant jest ważniejszy niż sygnalizator!',
        minimumReadSeconds: 40,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 06 (2h): Prędkość, hamowanie i bezpieczny odstęp
  // ===========================================================================
  static const OskModule _module06 = OskModule(
    moduleNumber: 6,
    id: 'osk_module_06',
    titlePl: 'Prędkość, hamowanie i bezpieczny odstęp',
    subtitlePl:
        'Wszystkie limity prędkości w Polsce (Kat. B, przyczepy, ciężarowe), odstęp 1/2 prędkości oraz droga reakcji i hamowania',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[9],
    topicKeywordsPl: <String>[
      'prędkość',
      'km/h',
      'odstęp',
      'hamowanie',
      'droga zatrzymania',
      'droga reakcji',
      'przyczepa',
      'ograniczenie prędkości',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m06_s01',
        titlePl: 'Limity prędkości w Polsce dla Kat. B, motocykli i aut <= 3,5 t',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 20 PoRD maksymalne dopuszczalne prędkości dla samochodu osobowego, motocykla oraz samochodu ciężarowego o DMC do 3,5 t (o ile znaki nie stanowią inaczej) wynoszą:',
          '• Strefa zamieszkania (D-40): 20 km/h • Obszar zabudowany (D-42): 50 km/h (całą dobę) • Droga jednojezdniowa dwukierunkowa poza obszarem zabudowanym: 90 km/h.',
          '• Droga dwujezdniowa o co najmniej 2 pasach w każdym kierunku ORAZ droga ekspresowa jednojezdniowa (D-7): 100 km/h • Droga ekspresowa dwujezdniowa (D-7): 120 km/h • Autostrada (D-9): 140 km/h.',
        ],
        keyRuleHighlightPl:
            'Kat. B (bez przyczepy): 20 (strefa) | 50 (zabudowany) | 90 (zwykła) | 100 (dwujezdniowa / S 1-jezd.) | 120 (S 2-jezd.) | 140 (autostrada).',
        relatedSignCodes: <String>['D-40', 'D-42', 'D-7', 'D-9'],
        wordTrapWarningPl:
            'Pułapka WORD: Droga ekspresowa JEDNOJEZDNIOWA ma limit 100 km/h, a nie 120 km/h! Z kolei zwykła droga dwujezdniowa poza miastem (z min. 2 pasami w każdą stronę) ma również 100 km/h.',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m06_s02',
        titlePl: 'Limity prędkości: pojazdy z przyczepą, ciężarowe > 3,5 t i holowanie',
        bodyParagraphsPl: <String>[
          'Zespół pojazdów (np. samochód osobowy kat. B ciągnący dowolną przyczepę, nawet lekką do 750 kg!) oraz samochód ciężarowy o DMC powyżej 3,5 t obowiązują niższe limity prędkości:',
          '• W obszarze zabudowanym: 50 km/h (w strefie zamieszkania 20 km/h) • Poza obszarem zabudowanym na drodze jednojezdniowej: 70 km/h • Na drodze dwujezdniowej (min. 2 pasy), ekspresowej i autostradzie: 80 km/h.',
          'Autobus spełniający dodatkowe warunki techniczne (tzw. „Autobus 100”) może jechać autostradą i drogą ekspresową z prędkością 100 km/h. Podczas holowania pojazdu limit wynosi 30 km/h w obszarze zabudowanym i 60 km/h poza nim.',
        ],
        keyRuleHighlightPl:
            'Samochód z przyczepą (nawet lekką!): 50 km/h w zabudowanym, 70 km/h poza zabudowanym, 80 km/h na dwujezdniowej, S i autostradzie!',
        relatedSignCodes: <String>['D-42', 'D-43', 'D-7', 'D-9'],
        wordTrapWarningPl:
            'Pułapka WORD: Podpięcie nawet małej przyczepki lekkiej do auta osobowego natychmiast obniża Twój limit prędkości na autostradzie ze 140 km/h do 80 km/h!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m06_s03',
        titlePl: 'Bezpieczny odstęp na autostradzie i drodze ekspresowej (1/2 prędkości)',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 19 ust. 3a PoRD na autostradzie (D-9) i drodze ekspresowej (D-7) kierujący pojazdem jest obowiązany zachować minimalny odstęp od pojazdu poprzedzającego, który wyrażony w metrach wynosi co najmniej POŁOWĘ wartości prędkości wyrażonej w km/h.',
          'Przykłady: jadąc 100 km/h musisz utrzymać min. 50 m odstępu; przy 120 km/h — min. 60 m; przy 140 km/h — min. 70 m! (W praktyce odpowiada to tzw. zasadzie 2 sekund lub 1,5–2 słupków pikietażowych stawianych co 100 m).',
          'Przepis ten nie obowiązuje wyłącznie podczas wykonywania manewru wyprzedzania (w momencie zmiany pasa i zbliżenia do poprzedzającego pojazdu).',
        ],
        keyRuleHighlightPl:
            'Odstęp na autostradzie i ekspresowej (w metrach) = 1/2 prędkości (w km/h): 100 km/h → 50 m; 120 km/h → 60 m; 140 km/h → 70 m.',
        relatedSignCodes: <String>['D-9', 'D-7'],
        wordTrapWarningPl:
            'Pułapka WORD: Wyjątkiem od zachowania odstępu „połowy prędkości” jest wyłącznie manewr wyprzedzania — jazda „na zderzaku” na lewym pasie w celu wymuszenia zjazdu jest karana wysokim mandatem.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m06_s04',
        titlePl: 'Czas reakcji, droga hamowania i fizyka prędkości',
        bodyParagraphsPl: <String>[
          'Całkowita droga zatrzymania pojazdu składa się z dwóch etapów: drogi przebytej w czasie reakcji kierowcy (ok. 1 sekundy u sprawnego kierowcy + czas zadziałania układu hamulcowego) oraz właściwej drogi hamowania.',
          'Przy 50 km/h pojazd pokonuje w 1 sekundę ok. 14 m, a przy 100 km/h aż ok. 28 m — zanim jeszcze naciśniesz pedał hamulca!',
          'Droga hamowania jest proporcjonalna do KWADRATU prędkości: dwukrotne zwiększenie prędkości (np. z 50 km/h do 100 km/h) wydłuża drogę hamowania aż CZTEROKROTNIE (4x), a trzykrotne zwiększenie prędkości aż 9-krotnie!',
        ],
        keyRuleHighlightPl:
            'Droga zatrzymania = droga reakcji (~1 s) + droga hamowania. 2× większa prędkość = 4× dłuższa droga hamowania!',
        relatedSignCodes: <String>['B-33', 'A-30'],
        wordTrapWarningPl:
            'Pułapka WORD: Na śliskiej nawierzchni (deszcz, lód) droga hamowania wydłuża się wielokrotnie, ale droga reakcji (zależna od prędkości i refleksu kierowcy) pozostaje taka sama w metrach dla danej prędkości.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m06_s05',
        titlePl: 'Znaki ograniczające i odwołujące prędkość (B-33, B-34, B-42, B-43)',
        bodyParagraphsPl: <String>[
          'Znak B-33 („Ograniczenie prędkości”) zabrania przekraczania podanej prędkości aż do najbliższego skrzyżowania, znaku B-34 („Koniec ograniczenia prędkości”), znaku B-42 („Koniec zakazów”) lub innego znaku B-33, D-42, D-43.',
          'Jeżeli znak B-33 jest umieszczony pod tablicą E-17a (nazwa miejscowości), ograniczenie obowiązuje na terenie całej miejscowości aż do tablicy E-18a.',
          'Znak B-43 wyznacza strefę ograniczonej prędkości (nieodwoływaną przez skrzyżowania!), która kończy się dopiero znakiem B-44.',
        ],
        keyRuleHighlightPl:
            'Znak B-42 („Koniec zakazów”) odwołuje m.in. B-33 i B-25, ale nie odwołuje stref (B-39, B-43) ani zakazu zatrzymywania B-36 (chyba że przed nim stał tylko ten zakaz — w praktyce B-42 kończy zakazy wyprzedzania, dźwiękowych i prędkości).',
        relatedSignCodes: <String>['B-33', 'B-34', 'B-42', 'B-43', 'B-44', 'E-17a', 'E-18a'],
        wordTrapWarningPl:
            'Pułapka WORD: Znak D-42 (obszar zabudowany) ustawiony za ograniczeniem B-33 (np. 70 km/h) automatycznie je unieważnia i przywraca limit 50 km/h!',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m06_s06',
        titlePl: 'Prędkość bezpieczna (art. 19 PoRD) i tamowanie ruchu',
        bodyParagraphsPl: <String>[
          'Kierujący pojazdem jest obowiązany jechać z prędkością zapewniającą panowanie nad pojazdem, z uwzględnieniem warunków, w jakich ruch się odbywa: rzeźby terenu, stanu i widoczności drogi, stanu i ładunku pojazdu, warunków atmosferycznych i natężenia ruchu.',
          'Prędkość bezpieczna często jest znacznie niższa niż limit administracyjny na znaku (np. gęsta mgła na autostradzie nie pozwala na bezpieczne 140 km/h).',
          'Z drugiej strony kierujący ma obowiązek jechać z prędkością nieutrudniającą jazdy innym kierującym (zabrania się nieuzasadnionej, nadmiernie wolnej jazdy tamującej ruch).',
        ],
        keyRuleHighlightPl:
            'Prędkość bezpieczna może być niższa niż limit na znaku B-33, ale nigdy nie może go przekraczać.',
        relatedSignCodes: <String>['B-33', 'C-14'],
        wordTrapWarningPl:
            'Pułapka WORD: Znak C-14 („Prędkość minimalna”) nakazuje jazdę co najmniej z podaną prędkością, jednak gdy warunki (korek, lód, mgła) zagrażają bezpieczeństwu, musisz zwolnić poniżej wartości z C-14.',
        minimumReadSeconds: 35,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 07 (2h): Manewry na drodze – wyprzedzanie, omijanie, wymijanie, cofanie, zawracanie
  // ===========================================================================
  static const OskModule _module07 = OskModule(
    moduleNumber: 7,
    id: 'osk_module_07',
    titlePl: 'Manewry na drodze',
    subtitlePl:
        'Wyprzedzanie (w tym z prawej strony), omijanie, wymijanie, zakazy cofania oraz zawracania',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[10, 11],
    topicKeywordsPl: <String>[
      'wyprzedzanie',
      'omijanie',
      'wymijanie',
      'cofanie',
      'zawracanie',
      'zmiana pasa',
      'z prawej strony',
      'suwak',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m07_s01',
        titlePl: 'Wyprzedzanie, omijanie i wymijanie — definicje i zasady ogólne',
        bodyParagraphsPl: <String>[
          'Wyprzedzanie to przejeżdżanie obok pojazdu lub uczestnika ruchu poruszającego się w tym samym kierunku. Przed wyprzedzaniem upewnij się, że masz odpowiednią widoczność, dostateczne miejsce, nikt za Tobą nie rozpoczął wyprzedzania i kierujący przed Tobą nie sygnalizuje zamiaru wyprzedzania lub skrętu w lewo.',
          'Omijanie to przejeżdżanie obok nieporuszającego się pojazdu, uczestnika ruchu lub przeszkody. Wymijanie to przejeżdżanie obok pojazdu lub uczestnika ruchu poruszającego się w kierunku przeciwnym.',
          'Kierujący pojazdem wyprzedzanym nie może zwiększać prędkości! Kierujący pojazdem wolnobieżnym, ciągnikiem rolniczym lub pojazdem bez silnika ma obowiązek zjechać jak najbardziej na prawo (i w razie potrzeby zatrzymać się), aby ułatwić wyprzedzanie.',
        ],
        keyRuleHighlightPl:
            'Wyprzedzanie = pojazd jedzie w tym samym kierunku. Omijanie = obiekt stoi. Wymijanie = pojazd jedzie z przeciwka.',
        relatedSignCodes: <String>['B-25', 'P-4'],
        wordTrapWarningPl:
            'Pułapka WORD: Jeśli wyprzedzany kierowca włączył lewy kierunkowskaz (chce skręcić w lewo), NIE WOLNO wyprzedzać go z lewej strony — wolno go wyprzedzić wyłącznie z prawej strony!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m07_s02',
        titlePl: 'Wyprzedzanie z prawej strony — 2 pasy w mieście vs 3 pasy poza nim',
        bodyParagraphsPl: <String>[
          'Co do zasady w Polsce wyprzedzamy z lewej strony. Wyprzedzanie z PRAWEJ strony jest dopuszczalne w ściśle określonych sytuacjach (art. 24 ust. 10 PoRD):',
          '1. Na odcinku drogi z wyznaczonymi pasami ruchu: na jezdni jednokierunkowej (zawsze) ORAZ na jezdni dwukierunkowej, jeżeli co najmniej DWA pasy ruchu na obszarze zabudowanym lub TRZY pasy ruchu poza obszarem zabudowanym przeznaczone są do jazdy w tym samym kierunku.',
          '2. Pojazd szynowy (tramwaj) wyprzedza się co do zasady z prawej strony (z lewej tylko wtedy, gdy położenie torów uniemożliwia wyprzedzanie z prawej lub na jezdni jednokierunkowej).',
        ],
        keyRuleHighlightPl:
            'Wyprzedzanie z prawej na dwukierunkowej: min. 2 pasy w jednym kierunku w obszarze zabudowanym (D-42), min. 3 pasy poza obszarem zabudowanym!',
        relatedSignCodes: <String>['D-42', 'D-43', 'P-1'],
        wordTrapWarningPl:
            'Pułapka WORD: Na 2-pasmowej autostradzie lub drodze ekspresowej poza obszarem zabudowanym (2 pasy w jednym kierunku) NIE WOLNO wyprzedzać z prawej strony! Muszą być min. 3 pasy w jednym kierunku.',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m07_s03',
        titlePl: 'Bezwzględne zakazy wyprzedzania (wzniesienie, zakręt, przejście)',
        bodyParagraphsPl: <String>[
          'Zabrania się wyprzedzania pojazdu silnikowego jadącego po jezdni (art. 24 ust. 7 PoRD): 1) przy dojeżdżaniu do wierzchołka wzniesienia, 2) na zakręcie oznaczonym znakami ostrzegawczymi (A-1, A-2, A-3, A-4), 3) na skrzyżowaniu (z wyjątkiem ronda i skrzyżowania z ruchem kierowanym).',
          'Wyjątek: zakazy przy wierzchołku wzniesienia i na zakręcie z A-1..A-4 nie obowiązują na jezdni jednokierunkowej oraz na jezdni dwukierunkowej o wyznaczonych pasach ruchu, pod warunkiem że wyprzedzający nie wjeżdża na część jezdni przeznaczoną dla przeciwnego kierunku ruchu.',
          'Ponadto obowiązuje bezwzględny zakaz wyprzedzania na przejściu dla pieszych (D-6), na przejeździe dla rowerzystów (D-6a), na przejeździe kolejowym/tramwajowym oraz bezpośrednio przed nimi (chyba że ruch na przejściu/przejeździe jest kierowany).',
        ],
        keyRuleHighlightPl:
            'Zakaz wyprzedzania: przed wierzchołkiem wzniesienia, na zakręcie z A-1..A-4, na skrzyżowaniu (poza rondem/kierowanym), na przejściu D-6 i przejeździe D-6a!',
        relatedSignCodes: <String>['A-1', 'A-2', 'A-3', 'A-4', 'D-6', 'D-6a'],
        wordTrapWarningPl:
            'Pułapka WORD: Zakaz wyprzedzania na przejściu dla pieszych D-6 i bezpośrednio przed nim dotyczy WSZYSTKICH pojazdów (nawet wyprzedzania roweru przez samochód lub samochodu przez motocykl)!',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m07_s04',
        titlePl: 'Zasady omijania i wymijania w sytuacjach krytycznych',
        bodyParagraphsPl: <String>[
          'Podczas omijania należy zachować bezpieczny odstęp od omijanego pojazdu lub przeszkody, a w razie potrzeby zmniejszyć prędkość. Jeżeli po Twojej stronie znajduje się przeszkoda lub zaparkowany pojazd, masz obowiązek ustąpić pierwszeństwa pojazdom nadjeżdżającym z przeciwka.',
          'Bezwzględnie zabrania się omijania pojazdu, który jechał w tym samym kierunku, lecz zatrzymał się w celu ustąpienia pierwszeństwa pieszemu! Zabrania się też omijania pojazdów oczekujących przed przejazdem kolejowym, gdyby wymagało to wjazdu na pas dla przeciwnego kierunku.',
          'Podczas wymijania należy zachować bezpieczny odstęp od wymijanego pojazdu, a w razie potrzeby zjechać na prawo i zmniejszyć prędkość lub zatrzymać się.',
        ],
        keyRuleHighlightPl:
            'Zakaz omijania pojazdu zatrzymanego przed przejściem dla pieszych oraz omijania kolejki przed rogatkami pasem przeciwnym.',
        relatedSignCodes: <String>['D-6', 'B-31', 'D-5'],
        wordTrapWarningPl:
            'Pułapka WORD: Jeśli na drodze dwupasmowej auto na prawym pasie zwalnia lub zatrzymuje się przed przejściem D-6, Ty na lewym pasie NIE MOŻESZ go wyprzedzić ani ominąć — musisz się zatrzymać!',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m07_s05',
        titlePl: 'Manewr cofania i miejsca bezwzględnego zakazu cofania',
        bodyParagraphsPl: <String>[
          'Przy cofaniu kierujący jest obowiązany ustąpić pierwszeństwa innemu pojazdowi lub uczestnikowi ruchu i zachować szczególną ostrożność, w szczególności sprawdzić, czy wykonywany manewr nie spowoduje zagrożenia bezpieczeństwa i czy za pojazdem nie znajduje się przeszkoda lub pieszy.',
          'Jeżeli widoczność do tyłu jest ograniczona, kierujący ma obowiązek zapewnić sobie pomoc innej osoby.',
          'Zabrania się cofania (art. 23 ust. 2 PoRD): w tunelu (D-37), na moście, na wiadukcie, na autostradzie (D-9) oraz na drodze ekspresowej (D-7)!',
        ],
        keyRuleHighlightPl:
            'Bezwzględny zakaz cofania: w tunelu (D-37), na moście, na wiadukcie, na autostradzie (D-9) i na drodze ekspresowej (D-7)!',
        relatedSignCodes: <String>['D-37', 'D-9', 'D-7'],
        wordTrapWarningPl:
            'Pułapka WORD: Cofanie na drodze jednokierunkowej (D-3) jest DOZWOLONE (np. podczas parkowania równoległego lub gdy ominęło się bramę), o ile nie odbywa się na moście, wiadukcie lub w tunelu!',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m07_s06',
        titlePl: 'Manewr zawracania — gdzie i kiedy jest zabroniony?',
        bodyParagraphsPl: <String>[
          'Zabrania się zawracania (art. 22 ust. 6 PoRD): 1) w tunelu (D-37), na moście, na wiadukcie oraz na drodze jednokierunkowej (D-3), 2) na autostradzie (D-9), 3) na drodze ekspresowej (D-7), z wyjątkiem skrzyżowania lub miejsca do tego przeznaczonego.',
          'Zawracanie jest również zabronione za znakami B-21 („Zakaz skręcania w lewo”), B-23 („Zakaz zawracania”), przez linię ciągłą P-2/P-4 oraz na sygnalizatorze kierunkowym S-3 wskazującym wyłącznie skręt w lewo.',
          'Podczas zawracania obowiązuje zasada zachowania szczególnej ostrożności i nieutrudniania ruchu innym uczestnikom.',
        ],
        keyRuleHighlightPl:
            'Zakaz zawracania: tunel, most, wiadukt, droga jednokierunkowa (D-3), autostrada (D-9), ekspresowa (D-7 — poza skrzyżowaniem) oraz B-21, B-23, P-4.',
        relatedSignCodes: <String>['D-3', 'D-37', 'B-21', 'B-23', 'S-3'],
        wordTrapWarningPl:
            'Pułapka WORD: Na drodze ekspresowej (D-7) w przeciwieństwie do autostrady występują skrzyżowania — na takim skrzyżowaniu (jeśli brak zakazów) zawracanie jest wyjątkowo dozwolone!',
        minimumReadSeconds: 45,
      ),
    ],
  );

  // ===========================================================================
  // MODUŁ 08 (2h): Piesi, rowerzyści, hulajnogi elektryczne i UTO
  // ===========================================================================
  static const OskModule _module08 = OskModule(
    moduleNumber: 8,
    id: 'osk_module_08',
    titlePl: 'Piesi, rowerzyści, hulajnogi elektryczne i UTO',
    subtitlePl:
        'Obowiązki przed przejściem D-6, pieszy wchodzący, wyprzedzanie roweru z odstępem 1 m, przejazd D-6a i przepisy dla hulajnóg',
    legalHoursCount: 2,
    relatedThematicCategoryIndices: <int>[12, 13],
    topicKeywordsPl: <String>[
      'pieszy',
      'przejście dla pieszych',
      'rower',
      'rowerzysta',
      'hulajnoga',
      'uto',
      'chodnik',
      'odstęp 1 m',
      'śluza rowerowa',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m08_s01',
        titlePl: 'Obowiązki kierującego przed przejściem D-6 i pieszy wchodzący',
        bodyParagraphsPl: <String>[
          'Kierujący pojazdem, zbliżając się do przejścia dla pieszych (D-6), jest obowiązany zachować szczególną ostrożność, ZMNIEJSZYĆ PRĘDKOŚĆ tak, aby nie narazić na niebezpieczeństwo pieszego znajdującego się na tym przejściu albo na nie wchodzącego, i ustąpić pierwszeństwa pieszemu znajdującemu się na przejściu albo wchodzącemu na to przejście (art. 26 ust. 1 PoRD).',
          'Uwaga: pierwszeństwo pieszego wchodzącego na przejście NIE dotyczy tramwaju! Pieszy ma obowiązek ustąpić pierwszeństwa tramwajowi, nawet gdy wchodzi na przejście dla pieszych (tramwaj ma znacznie dłuższą drogę hamowania).',
          'Pieszemu zabrania się wchodzenia bezpośrednio przed jadący pojazd (w tym na przejściu dla pieszych) oraz korzystania z telefonu lub innego urządzenia elektronicznego w sposób ograniczający możliwość obserwacji sytuacji na jezdni lub przejściu.',
        ],
        keyRuleHighlightPl:
            'Kierowca ma obowiązek zwolnić przed D-6 i ustąpić pieszemu zarówno będącemu NA przejściu, jak i na nie WCHODZĄCEMU (nie dotyczy tramwaju!).',
        relatedSignCodes: <String>['D-6'],
        wordTrapWarningPl:
            'Pułapka WORD: Czy na przejściu dla pieszych (bez sygnalizacji) pieszy wchodzący ma pierwszeństwo przed tramwajem? NIE — przed tramwajem pieszy ma pierwszeństwo dopiero, gdy już na przejściu się znajduje!',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m08_s02',
        titlePl: 'Zakazy w rejonie przejść dla pieszych (omijanie, wyprzedzanie, parkowanie)',
        bodyParagraphsPl: <String>[
          'Kierującemu pojazdem w rejonie przejścia dla pieszych zabrania się: 1) wyprzedzania pojazdu na przejściu i bezpośrednio przed nim (wyjątek: przejście o ruchu kierowanym), 2) omijania pojazdu, który zatrzymał się w celu ustąpienia pierwszeństwa pieszemu, 3) jazdy wzdłuż po drodze dla pieszych lub przejściu.',
          'Zabrania się również zatrzymania i postoju pojazdu na przejściu dla pieszych, na przejeździe dla rowerzystów oraz w odległości MNIEJSZEJ NIŻ 10 METRÓW przed tym przejściem lub przejazdem. Na drodze dwukierunkowej o dwóch pasach ruchu zakaz ten obowiązuje także w odległości mniejszej niż 10 m ZA przejściem lub przejazdem.',
        ],
        keyRuleHighlightPl:
            'Zakaz zatrzymywania i postoju: na przejściu D-6 i w odległości < 10 m przed nim (a na dwukierunkowej dwupasmowej także < 10 m za nim)!',
        relatedSignCodes: <String>['D-6', 'D-6a', 'B-36'],
        wordTrapWarningPl:
            'Pułapka WORD: Na drodze JEDNOKIERUNKOWEJ (lub dwukierunkowej wielopasmowej w jednym kierunku) zakaz zatrzymywania 10 m obowiązuje tylko PRZED przejściem — tuż za przejściem na jednokierunkowej nie zasłaniasz pieszego nadjeżdżającym.',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m08_s03',
        titlePl: 'Przejazd dla rowerzystów (D-6a, D-6b) i pierwszeństwo rowerzysty',
        bodyParagraphsPl: <String>[
          'Kierujący pojazdem, zbliżając się do przejazdu dla rowerzystów (D-6a lub łączony D-6b), jest obowiązany zachować szczególną ostrożność i ustąpić pierwszeństwa kierującemu rowerem, hulajnogą elektryczną lub UTO ZNAJDUJĄCEMU SIĘ na przejeździe (art. 27 ust. 1 PoRD).',
          'Kierujący pojazdem, który skręca w drogę poprzeczną, jest obowiązany zachować szczególną ostrożność i ustąpić pierwszeństwa kierującemu rowerem, hulajnogą elektryczną lub UTO jadącemu na wprost po jezdni, pasie ruchu dla rowerów, drodze dla rowerów lub innej części drogi, którą zamierza opuścić.',
          'Rowerzysta nie ma jednak prawa gwałtownie wjeżdżać na przejazd bezpośrednio przed nadjeżdżający pojazd — w odróżnieniu od pieszego, przepis o „wchodzącym” nie ma tu identycznego brzmienia.',
        ],
        keyRuleHighlightPl:
            'Skręcając w drogę poprzeczną, ZAWSZE ustępujesz rowerzyście jadącemu na wprost po drodze dla rowerów równoległej do jezdni!',
        relatedSignCodes: <String>['D-6a', 'D-6b', 'C-13'],
        wordTrapWarningPl:
            'Pułapka WORD: Gdy wyjeżdżasz z ronda (C-12) lub skręcasz w prawo na zielonym S-1 i przecinasz przejazd dla rowerzystów D-6a, rowerzysta jadący wzdłuż drogi ma przed Tobą pierwszeństwo!',
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m08_s04',
        titlePl: 'Wyprzedzanie rowerzysty i kolumny pieszych — odstęp min. 1 metra',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 24 ust. 2 PoRD kierujący pojazdem jest obowiązany przy wyprzedzaniu roweru, wózka rowerowego, motoroweru, motocykla, hulajnogi elektrycznej, urządzenia transportu osobistego (UTO), osoby poruszającej się przy użyciu urządzenia wspomagającego ruch lub kolumny pieszych zachować szczególną ostrożność, a w szczególności bezpieczny odstęp, NIE MNIEJSZY NIŻ 1 METR.',
          'Pamiętaj, że podczas wyprzedzania jednośladu nadal obowiązują znaki drogowe (np. P-4 podwójna ciągła — zakaz najeżdżania, nawet jeśli pas jest za wąski na 1 metr odstępu).',
        ],
        keyRuleHighlightPl:
            'Minimalny odstęp boczny przy wyprzedzaniu roweru, motocykla, hulajnogi elektrycznej lub kolumny pieszych wynosi 1 METR.',
        relatedSignCodes: <String>['C-13', 'P-4', 'B-25'],
        wordTrapWarningPl:
            'Pułapka WORD: Przepisy nie dopuszczają najechania na linię podwójną ciągłą P-4 nawet w celu zachowania 1 m odstępu od rowerzysty — musisz wtedy poczekać aż P-4 się skończy.',
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m08_s05',
        titlePl: 'Hulajnogi elektryczne i UTO — gdzie wolno jeździć i z jaką prędkością?',
        bodyParagraphsPl: <String>[
          'Kierujący hulajnogą elektryczną jest obowiązany korzystać z drogi dla rowerów lub pasa ruchu dla rowerów (maksymalna prędkość: 20 km/h).',
          'Jeżeli brakuje drogi dla rowerów, kierujący hulajnogą elektryczną ma obowiązek korzystać z JEZDNI, po której ruch pojazdów jest dozwolony z prędkością nie większą niż 30 km/h.',
          'Wyjątkowo wolno korzystać z drogi dla pieszych (chodnika), gdy chodnik położony jest wzdłuż jezdni o limicie powyżej 30 km/h i brakuje drogi dla rowerów — wtedy należy jechać z prędkością zbliżoną do prędkości pieszego, zachować szczególną ostrożność i ustępować mu pierwszeństwa! Na hulajnodze elektrycznej obowiązuje całkowity zakaz przewożenia innych osób, zwierząt i ładunków.',
        ],
        keyRuleHighlightPl:
            'Hulajnoga elektryczna (max 20 km/h): 1. Droga dla rowerów → 2. Jezdnia (gdy limit <= 30 km/h) → 3. Chodnik (tylko gdy na jezdni > 30 km/h i brak DDR, z prędkością pieszego).',
        relatedSignCodes: <String>['C-13', 'C-16', 'B-33'],
        wordTrapWarningPl:
            'Pułapka WORD: UTO (np. elektryczna deskorolka, monocykl) w ogóle NIE może jeździć po jezdni — korzysta z drogi dla rowerów lub wyjątkowo z chodnika z prędkością pieszego.',
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m08_s06',
        titlePl: 'Piesi poza obszarem zabudowanym, odblaski i przystanek tramwajowy',
        bodyParagraphsPl: <String>[
          'Pieszy idący po poboczu lub jezdni jest obowiązany iść LEWĄ stroną drogi (przodem do nadjeżdżających pojazdów). Pieszy poruszający się po drodze po zmierzchu poza obszarem zabudowanym ma obowiązek używać elementu odblaskowego w sposób widoczny dla innych uczestników ruchu (chyba że porusza się po chodniku lub drodze dla pieszych).',
          'Zbliżając się do przystanku tramwajowego nieznajdującego się przy chodniku lub bez wysepki dla pasażerów (znak D-17), kierujący pojazdem jest obowiązany zatrzymać się w takim miejscu i na taki czas, aby zapewnić pieszemu swobodne dojście do tramwaju lub na chodnik.',
        ],
        keyRuleHighlightPl:
            'Po zmierzchu poza obszarem zabudowanym pieszy na jezdni/poboczu MUSI mieć odblask. Na przystanku tramwajowym bez wysepki zatrzymujesz się przed wysiadającymi!',
        relatedSignCodes: <String>['D-17', 'D-43'],
        wordTrapWarningPl:
            'Pułapka WORD: Przystanek autobusowy nie wymaga zatrzymania się przed wysiadającymi z tyłu, ale kierujący w obszarze zabudowanym ma obowiązek umożliwić autobusowi włączenie się do ruchu z przystanku (art. 18 PoRD)!',
        minimumReadSeconds: 40,
      ),
    ],
  );
}
