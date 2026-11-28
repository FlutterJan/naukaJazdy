import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Blok IV Kursu Teoretycznego OSK (Moduły 20–22, łącznie 6 godzin lekcyjnych):
/// Budowa pojazdu i ADAS/EV, pierwsza pomoc przedmedyczna (ERC 2026) oraz prawo i egzamin WORD.
abstract final class OskModulesBlock4TechFirstAidLaw {
  static const int expectedModulesCount = 3;
  static const int expectedTotalLegalHours = 6;

  static const List<OskModule> modules = <OskModule>[
    _module20,
    _module21,
    _module22,
  ];

  static const OskModule _module20 = OskModule(
    moduleNumber: 20,
    id: 'osk_module_20',
    titlePl: 'Budowa pojazdu, Zadanie 1 WORD, ADAS, EV i Eco-Driving',
    subtitlePl:
        'Pozycja i martwe pole, płyny i 9 świateł WORD, opony (1,6 mm), ABS/ESP, systemy GSR2/ADAS, auta EV/hybrydy i Eco-Driving',
    legalHoursCount: 2,
    block: OskModuleBlock.vehicleAndTech,
    relatedThematicCategoryIndices: <int>[15, 17],
    topicKeywordsPl: <String>[
      'budowa pojazdu',
      'Zadanie 1',
      'olej',
      'płyn chłodniczy',
      'światła',
      'opony',
      'gaśnica',
      'ABS',
      'ESP',
      'ADAS',
      'elektryczne',
      'eco-driving',
      'kontrolki',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m20_s01',
        titlePl: 'Pozycja za kierownicą, zagłówek, lusterka i martwe pole',
        bodyParagraphsPl: <String>[
          'Prawidłowe przygotowanie do jazdy na egzaminie państwowym WORD zaczyna się od ustawienia fotela: przy maksymalnym wciśnięciu pedału sprzęgła (lub hamulca w automacie) kolano musi pozostać lekko ugięte, aby w razie zderzenia nie doszło do urazu stawu biodrowego i kolanowego oraz by zachować pełną siłę nacisku podczas hamowania awaryjnego.',
          'Oparcie fotela ustawiamy niemal pionowo tak, aby po oparciu łopatek nadgarstki swobodnie spoczywały na górnej krawędzi koła kierownicy przy lekko ugiętych łokciach. Górna krawędź zagłówka powinna znajdować się na wysokości czubka głowy (minimum na wysokości oczu), a odległość tyłu głowy od zagłówka nie powinna przekraczać 2–4 cm, co chroni kręgi szyjne przed urazem biczowym.',
          'Lusterka boczne ustawiamy tak, aby w ich wewnętrznej krawędzi widzieć zaledwie wąski pasek (ok. 10–15%) boku własnego pojazdu i klamki tylnych drzwi, a horyzont dzielił lustro w połowie. Lusterko wewnętrzne powinno obejmować całą tylną szybę. Mimo prawidłowego ustawienia lusterek wokół pojazdu pozostają tzw. martwe pola po bokach i z tyłu — dlatego przed każdą zmianą pasa ruchu, wyprzedzaniem czy włączeniem się do ruchu obowiązkowe jest krótkie spojrzenie przez ramię (kontrola martwego pola).',
        ],
        keyRuleHighlightPl:
          'Kolejność przygotowania na placu WORD: Fotel → Zagłówek → Lusterka → Pasy bezpieczeństwa → Uruchomienie silnika (lub najpierw sprawdzenie świateł/klaksonu na zapłonie). Przed każdym manewrem bocznym skontroluj martwe pole spojrzeniem przez ramię.',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Ustawienie fotela zbyt daleko od kierownicy lub jazda z wyprostowanymi rękami uniemożliwia szybkie wykonanie kontry w poślizgu i powoduje złamanie kości nóg przy zderzeniu czołowym. Zbyt niski zagłówek przy uderzeniu w tył auta działa jak dźwignia łamiąca kręgosłup szyjny.',
        legalBasisPl:
            'Rozporządzenie ws. egzaminowania osób ubiegających się o uprawnienia do kierowania pojazdami (Zadanie 1: przygotowanie do jazdy)',
        mnemonicTipPl:
            'Reguła „Nadgarstka i Czubka Głowy”: nadgarstek na godzinie 12:00 kierownicy przy opartych plecach, a zagłówek równo z czubkiem głowy — nigdy poniżej potylicy.',
        practicalExamplePl:
            'Na egzaminie w WORD po zajęciu miejsca w aucie nie zapinaj od razu pasa przed regulacją fotela i lusterek — najpierw wyreguluj fotel, zagłówek i wszystkie trzy lusterka, a na końcu zapnij pas i sprawdź, czy nie jest skręcony.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Prawidłowo: lekko ugięte kolano przy pełnym wciśnięciu sprzęgła, nadgarstek na górze kierownicy',
            rightLabelPl: 'Błąd: wyprostowane nogi i ręce, półleżąca pozycja oparcia fotela',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zagłówek: górna krawędź na wysokości czubka głowy (odstęp 2–4 cm)',
            rightLabelPl: 'Błąd: zagłówek opuszczony na wysokość karku lub szyi',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Lusterka boczne: widać 10–15% boku auta + szeroki pas sąsiedniego pasa',
            rightLabelPl: 'Błąd: połowa lusterka zajęta przez karoserię własnego auta (powiększa martwe pole)',
          ),
        ],
        visualDiagramId: 'blind_spot_mirrors',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jak powinna być ustawiona górna krawędź zagłówka w samochodzie osobowym, aby skutecznie chronić kręgosłup szyjny?',
          optionsPl: <String>[
            'Na wysokości karku, aby podpierać szyję',
            'Na wysokości czubka głowy (minimum na poziomie oczu)',
            'Jak najniżej, aby nie ograniczać widoczności do tyłu',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Górna krawędź zagłówka powinna być zrównana z czubkiem głowy (minimum na wysokości oczu), blisko potylicy — tylko wtedy przy uderzeniu w tył pojazdu głowa nie odchyli się gwałtownie do tyłu.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m20_s02',
        titlePl: 'Zadanie 1 WORD — Czynności pod maską i sygnał dźwiękowy',
        bodyParagraphsPl: <String>[
          'W pierwszej części Zadania 1 na placu manewrowym WORD system losuje 1 element spośród płynów i sygnału dźwiękowego oraz 1 rodzaj świateł zewnętrznych. Osoba egzaminowana musi otworzyć pokrywę silnika (dźwignia w kabinie + zapadka pod krawędzią maski), podeprzeć ją bezpiecznie i wskazać wylosowany zbiornik lub wskaźnik oraz wyjaśnić sposób sprawdzenia jego poziomu.',
          'Poziom oleju silnikowego sprawdzamy za pomocą bagnetu (miarki) wyłącznie na płaskim, równym podłożu oraz na zimnym silniku (lub minimum 10–15 minut po jego wyłączeniu, aby olej spłynął do miski olejowej). Bagnet wyjmujemy, wycieramy czystą szmatką, wkładamy ponownie do oporu, wyciągamy i odczytujemy poziom — musi mieścić się pomiędzy znakami MIN a MAX.',
          'Poziom płynu chłodniczego odczytujemy na zbiorniczku wyrównawczym (między MIN a MAX) wyłącznie na ZIMNYM silniku — odkręcenie korka na gorącym silniku grozi gwałtownym wyrzutem wrzątku pod ciśnieniem i ciężkim poparzeniem! Poziom płynu hamulcowego sprawdzamy wzrokowo na półprzezroczystym zbiorniczku (między MIN a MAX; spadek poziomu oznacza zużycie klocków lub nieszczelność). Poziom płynu do spryskiwaczy sprawdzamy wzrokowo lub przez otwór wlewu (często niebieski korek z symbolem szyby; zimą stosujemy płyn niezamarzający). Sygnał dźwiękowy (klakson) sprawdzamy przez krótkie naciśnięcie środka kierownicy — w wielu autach wymaga włączenia zapłonu.',
        ],
        keyRuleHighlightPl:
            '5 obowiązkowych punktów pod maską i w kabinie na WORD: 1) Olej silnikowy (płasko, zimny silnik, bagnet MIN–MAX), 2) Płyn chłodniczy (zbiorniczek MIN–MAX, kontrola i odkręcanie TYLKO na zimnym silniku), 3) Płyn hamulcowy (zbiorniczek MIN–MAX), 4) Płyn do spryskiwaczy (uzupełniany do pełna), 5) Sygnał dźwiękowy.',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Częsta pułapka egzaminacyjna: „Czy poziom oleju można sprawdzić tuż po zatrzymaniu rozgrzanego silnika na pochyłości?” NIE — auto musi stać poziomo, a silnik powinien być zimny (lub po 10–15 min postoju). Otwarcie korka płynu chłodniczego na gorącym silniku jest skrajnie niebezpieczne.',
        legalBasisPl:
            'Załącznik nr 2 do Rozporządzenia ws. egzaminowania osób ubiegających się o uprawnienia do kierowania pojazdami (Zadanie 1, poz. 1)',
        mnemonicTipPl:
            'Zapamiętaj „O-Ch-H-S + Klakson”: Olej (bagnet), Chłodniczy (zimny!), Hamulcowy (MIN–MAX), Spryskiwacze (niebieski korek) i Klakson.',
        practicalExamplePl:
            'W samochodach egzaminacyjnych WORD (np. Hyundai i20, Toyota Yaris, Kia Rio, Suzuki Swift) korek spryskiwaczy ma niebieski kolor i ikonę spryskiwanej szyby, bagnet oleju ma żółty lub pomarańczowy uchwyt, a zbiornik płynu hamulcowego znajduje się na podszybiu przed kierowcą.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Olej silnikowy: auto na płaskim podłożu, zimny silnik, odczyt na wytartym bagnecie między MIN a MAX',
            rightLabelPl: 'Błąd: pomiar na górce, na pracującym silniku lub bez uprzedniego wytarcia bagnetu',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Płyn chłodniczy: odczyt na zbiorniczku wyrównawczym (MIN–MAX), korek otwieramy TYLKO na zimnym silniku',
            rightLabelPl: 'Błąd: odkręcanie korka na gorącym silniku — ryzyko poparzenia parą i wrzątkiem',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Płyn hamulcowy: zbiorniczek MIN–MAX (ubytek sugeruje wyciek lub zużyte klocki hamulcowe)',
            rightLabelPl: 'Błąd: ignorowanie niskiego poziomu płynu hamulcowego lub kontrolki układu hamulcowego',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakich warunkach należy sprawdzać poziom płynu chłodniczego w zbiorniczku wyrównawczym oraz otwierać jego korek?',
          optionsPl: <String>[
            'Na gorącym i uruchomionym silniku, aby ciśnienie było najwyższe',
            'Wyłącznie na zimnym silniku, sprawdzając poziom między oznaczeniami MIN i MAX',
            'Poziom sprawdza się tylko za pomocą bagnetu pomiarowego',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Układ chłodzenia pracuje pod wysokim ciśnieniem i w wysokiej temperaturze. Poziom sprawdzamy na zimnym silniku między MIN a MAX, a korka nigdy nie wolno odkręcać na gorącym silniku.',
        ),
        minimumReadSeconds: 55,
      ),
      OskLessonSlide(
        id: 'osk_m20_s03',
        titlePl: 'Zadanie 1 WORD — Wszystkie 9 świateł zewnętrznych',
        bodyParagraphsPl: <String>[
          'Druga część losowania w Zadaniu 1 na placu manewrowym WORD dotyczy sprawdzenia działania świateł zewnętrznych. Egzaminator może poprosić o włączenie i wskazanie działania dowolnego z 9 rodzajów świateł: pozycyjnych, mijania, drogowych (długich), przeciwmgłowych przednich (jeśli pojazd jest w nie wyposażony), przeciwmgłowych tylnych, kierunkowskazów, awaryjnych, hamowania (STOP) oraz cofania.',
          'Większość świateł (pozycyjne, mijania, drogowe, przeciwmgłowe, kierunkowskazy, awaryjne) kierowca włącza w kabinie (na zapłonie lub uruchomionym silniku), a następnie wysiada z pojazdu i obchodzi auto, sprawdzając wzrokowo, czy świecą wszystkie klosze (oraz podświetlenie tylnej tablicy rejestracyjnej przy światłach pozycyjnych/mijania).',
          'Wyjątek stanowią dwa rodzaje świateł, których nie da się sprawdzić samodzielnie z zewnątrz bez pomocy drugiej osoby: światła hamowania (STOP) oraz światła cofania (wymagające włączenia zapłonu i wrzucenia biegu wstecznego R bez puszczania sprzęgła lub z zaciągniętym hamulcem ręcznym). Na egzaminie w przypadku wylosowania świateł STOP lub cofania należy grzecznie poprosić egzaminatora o pomoc — np. o sprawdzenie z tyłu pojazdu, gdy naciśniesz pedał hamulca lub włączysz bieg wsteczny (albo na odwrót, zgodnie z poleceniem egzaminatora).',
        ],
        keyRuleHighlightPl:
            '9 świateł na placu WORD: Pozycyjne, Mijania, Drogowe, Przeciwmgłowe przednie, Przeciwmgłowe tylne, Kierunkowskazy, Awaryjne, STOP oraz Cofania. Do sprawdzenia świateł STOP i cofania poproś o pomoc egzaminatora (lub wykorzystaj odbicie w szybie/ścianie).',
        relatedSignCodes: <String>['D-42'],
        wordTrapWarningPl:
            'Najczęstsze błędy na WORD: brak włączenia zapłonu przed sprawdzeniem kierunkowskazów/mijania/STOP/cofania (awaryjne i pozycyjne działają bez zapłonu!) oraz próba sprawdzenia świateł przeciwmgłowych tylnych bez uprzedniego włączenia świateł mijania lub pozycyjnych.',
        legalBasisPl:
            'Załącznik nr 2 do Rozporządzenia ws. egzaminowania osób ubiegających się o uprawnienia (Zadanie 1, poz. 2) oraz § 12 Rozporządzenia ws. warunków technicznych pojazdów',
        mnemonicTipPl:
            'Podział 2 + 7: „Awaryjne i Pozycyjne” działają bez kluczyka; pozostałe 7 świateł potrzebuje zapłonu, a „STOP i Cofania” potrzebują pary oczu egzaminatora z tyłu auta.',
        practicalExamplePl:
            'Gdy wylosujesz światła hamowania (STOP), przekręć kluczyk na zapłon (nie musisz uruchamiać silnika), wciśnij pedał hamulca i powiedz: „Proszę o sprawdzenie świateł STOP z tyłu pojazdu — powinny zaświecić się trzy czerwone światła (lewe, prawe i trzecie środkowe)”.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Pozycyjne i awaryjne: działają również przy wyłączonym zapłonie; sprawdzasz obchodząc pojazd',
            rightLabelPl: 'Błąd: zapomnienie o sprawdzeniu podświetlenia tylnej tablicy rejestracyjnej przy pozycyjnych/mijania',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'STOP i cofania: włączony zapłon + pomoc egzaminatora (lub weryfikacja odbicia z tyłu)',
            rightLabelPl: 'Błąd: opuszczenie pojazdu na włączonym biegu wstecznym przy uruchomionym silniku!',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Przeciwmgłowe tylne: włączają się dopiero po włączeniu świateł mijania (lub przednich przeciwmgłowych)',
            rightLabelPl: 'Błąd: kręcenie pierścieniem przeciwmgłowych na pozycji „0” lub bez zapłonu',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jaki sposób podczas Zadania 1 na egzaminie WORD najprawidłowo sprawdzisz działanie świateł hamowania (STOP) oraz światła cofania?',
          optionsPl: <String>[
            'Włączając silnik, wrzucając bieg wsteczny i wysiadając z auta, aby zobaczyć je z tyłu',
            'Włączając zapłon, wciskając hamulec (lub wrzucając bieg R) i prosząc egzaminatora o potwierdzenie z tyłu pojazdu',
            'Światła STOP i cofania sprawdza się wyłącznie na komputerze diagnostycznym',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Przy włączonym zapłonie (bez konieczności uruchamiania silnika) wciskasz pedał hamulca lub włączasz bieg wsteczny i prosisz egzaminatora o ocenę działania świateł z tyłu pojazdu.',
        ),
        minimumReadSeconds: 55,
      ),
      OskLessonSlide(
        id: 'osk_m20_s04',
        titlePl: 'Ogumienie i koła — bieżnik 1,6 mm, ciśnienie i zasady montażu',
        bodyParagraphsPl: <String>[
          'Opony są jedynym elementem łączącym samochód z nawierzchnią — powierzchnia styku czterech kół z asfaltem odpowiada wielkości zaledwie czterech pocztówek. Zgodnie z polskim prawem (Rozporządzenie w sprawie warunków technicznych pojazdów) minimalna dopuszczalna głębokość rzeźby bieżnika w samochodzie osobowym wynosi 1,6 mm (wskazuje ją wskaźnik TWI w rowkach bieżnika).',
          'W praktyce egzaminacyjnej i eksperckiej przyjmuje się znacznie wyższe progi bezpieczeństwa: dla opon letnich zalecana minimalna głębokość bieżnika to 3 mm, a dla opon zimowych 4 mm — poniżej tych wartości drastycznie rośnie ryzyko aquaplaningu (utraty przyczepności na filmie wodnym) oraz wydłuża się droga hamowania na śniegu i błocie pośniegowym.',
          'Bezwzględnie zabronione jest stosowanie na jednej osi opon o różnej rzeźbie bieżnika lub różnej konstrukcji (np. z jednej strony opony letniej, a z drugiej zimowej lub innego rozmiaru/bieżnika). Ciśnienie w oponach kontrolujemy zawsze na zimnych oponach (przed dłuższą jazdą) zgodnie z tabliczką znamionową producenta (najczęściej na słupku B po stronie kierowcy lub klapce wlewu paliwa). Po każdej wymianie koła należy dokręcić śruby/nakrętki kluczem dynamometrycznym oraz skontrolować dokręcenie po przejechaniu ok. 50–100 km.',
        ],
        keyRuleHighlightPl:
            'Ustawowe minimum bieżnika w Polsce: 1,6 mm (wskaźnik TWI). Zalecenia bezpieczne: 3 mm latem, 4 mm zimą. Na jednej osi muszą być opony o identycznej rzeźbie bieżnika i konstrukcji. Ciśnienie mierzymy na zimnych oponach.',
        relatedSignCodes: <String>['A-15'],
        wordTrapWarningPl:
            'Pułapka WORD: Czy w Polsce jazda na oponach zimowych jest ustawowo obowiązkowa w okresie zimowym? NIE — polskie prawo nie nakazuje prawnie wymiany opon na zimowe, ale opony letnie poniżej 7°C twardnieją i wydłużają drogę hamowania. Zawsze natomiast zabronione są opony z bieżnikiem < 1,6 mm, uszkodzeniami kordu lub różne opony na jednej osi.',
        legalBasisPl:
            '§ 11 ust. 7 pkt 4 Rozporządzenia Ministra Infrastruktury w sprawie warunków technicznych pojazdów',
        mnemonicTipPl:
            '„1,6 – 3 – 4 na jednej osi dwie takie same”: 1,6 mm prawo (TWI), 3 mm lato, 4 mm zima; na jednej osi identyczny bieżnik.',
        practicalExamplePl:
            'Gdy na drodze stoi znak A-15 („Oszroniona/śliska jezdnia”) i pada ulewny deszcz, opona o bieżniku 1,7 mm teoretycznie spełnia przepis, ale już przy 80 km/h nie odprowadzi wody spod czoła opony i wpadnie w aquaplaning — dlatego wymieniamy opony przy 3 mm (lato) / 4 mm (zima).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Minimalny ustawowy bieżnik: 1,6 mm (TWI); zalecany: 3 mm lato / 4 mm zima',
            rightLabelPl: 'Zabronione: bieżnik poniżej 1,6 mm, pęknięcia boczne, wybrzuszenia lub widoczny kord',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Na jednej osi (np. lewe i prawe przednie koło): identyczna konstrukcja i rzeźba bieżnika',
            rightLabelPl: 'Zabronione: różne opony (np. letnia i zimowa lub dwa różne bieżniki) na tej samej osi',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Ciśnienie mierzymy na zimnych oponach wg tabliczki na słupku B lub klapce wlewu paliwa',
            rightLabelPl: 'Błąd: upuszczanie powietrza z rozgrzanych opon tuż po szybkiej jeździe autostradą',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaka jest minimalna dopuszczalna przez polskie prawo głębokość rzeźby bieżnika opon w samochodzie osobowym?',
          optionsPl: <String>[
            '1,6 mm',
            '3,0 mm',
            '4,0 mm',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Ustawowe minimum w Polsce to 1,6 mm (znacznik TWI). Wartości 3 mm (lato) i 4 mm (zima) to wartości zalecane ze względów bezpieczeństwa, nie wymóg ustawowy.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m20_s05',
        titlePl: 'Obowiązkowe wyposażenie samochodu osobowego w Polsce',
        bodyParagraphsPl: <String>[
          'Zgodnie z § 11 Rozporządzenia w sprawie warunków technicznych pojazdów, każdy samochód osobowy poruszający się po polskich drogach musi być obowiązkowo wyposażony wyłącznie w dwa elementy: sprawną gaśnicę samochodową (typu ABC, minimum 1 kg środka gaśniczego) oraz trójkąt ostrzegawczy z homologacją (znak E).',
          'Gaśnica musi być umieszczona w miejscu łatwo dostępnym w razie potrzeby jej użycia — najlepiej w kabinie pojazdu (pod fotelem pasażera lub w dedykowanym uchwycie), a nie przygnieciona bagażem pod podłogą bagażnika. Należy regularnie kontrolować termin ważności legalizacji/przeglądu gaśnicy (zwykle co rok) oraz ciśnienie na manometrze, choć na przeglądzie technicznym i przy kontroli policji wymagana jest sprawna gaśnica.',
          'Bardzo ważna pułapka egzaminacyjna: apteczka pierwszej pomocy oraz kamizelka odblaskowa w samochodzie osobowym (kat. B) w Polsce NIE są prawnie obowiązkowe — są natomiast gorąco zalecane dla własnego bezpieczeństwa! Wyjątek stanowią taksówki, autobusy, pojazdy nauki jazdy (L) oraz wyjazdy za granicę — w wielu krajach UE (np. Niemcy, Czechy, Słowacja, Austria) posiadanie apteczki i kamizelek dla kierowcy/pasażerów jest już bezwzględnie obowiązkowe.',
        ],
        keyRuleHighlightPl:
            'W Polsce w prywatnym samochodzie osobowym obowiązkowe są TYLKO 2 rzeczy: 1) Gaśnica ABC (sprawna, w łatwo dostępnym miejscu) i 2) Trójkąt ostrzegawczy ze znakiem homologacji. Apteczka i kamizelka w prywatnym aucie są w PL zalecane, ale nieobowiązkowe!',
        relatedSignCodes: <String>['D-42'],
        wordTrapWarningPl:
            'Klasyczna pułapka testowa WORD: „Czy w samochodzie osobowym musisz posiadać apteczkę pierwszej pomocy oraz kamizelkę odblaskową?” W polskim prawie dla prywatnego auta osobowego odpowiedź brzmi NIE (są zalecane, nieobowiązkowe). Obowiązkowe są wyłącznie gaśnica i trójkąt ostrzegawczy!',
        legalBasisPl:
            '§ 11 ust. 1 pkt 13–14 Rozporządzenia ws. warunków technicznych pojazdów oraz zakresu ich niezbędnego wyposażenia',
        mnemonicTipPl:
            'Polska „Dwójka Obowiązkowa”: Gaśnica + Trójkąt (GT). Apteczka i Kamizelka (AK) to obowiązek w aucie OSK („L”), taksówce i w krajach UE (Niemcy, Czechy, Austria).',
        practicalExamplePl:
            'Podczas kontroli drogowej w Polsce policjant sprawdza gaśnicę i trójkąt. Jeśli po awarii na autostradzie wysiadasz po zmroku poza obszarem zabudowanym, musisz mieć na sobie element odblaskowy (kamizelkę) jako pieszy (art. 11 ust. 4a PoRD), dlatego zawsze warto wozić kamizelkę w schowku drzwi!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Obowiązkowe w PL (auto osobowe): gaśnica (łatwo dostępna) + trójkąt ostrzegawczy z homologacją',
            rightLabelPl: 'Błąd: schowanie gaśnicy głęboko pod kołem zapasowym i bagażami',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zalecane w PL, obowiązkowe w wielu krajach UE: apteczka (DIN 13164) i kamizelki odblaskowe',
            rightLabelPl: 'Mit egzaminacyjny: twierdzenie, że w PL prywatne auto osobowe dostanie mandat za brak apteczki',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Które elementy wyposażenia są w Polsce prawnie obowiązkowe w prywatnym samochodzie osobowym (kat. B)?',
          optionsPl: <String>[
            'Gaśnica, trójkąt ostrzegawczy, apteczka i kamizelka odblaskowa',
            'Wyłącznie gaśnica (umieszczona w łatwo dostępnym miejscu) oraz trójkąt ostrzegawczy',
            'Gaśnica, apteczka oraz zapasowe koło dojazdowe',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Polskie przepisy wymagają w samochodzie osobowym wyłącznie sprawnej gaśnicy w łatwo dostępnym miejscu oraz trójkąta ostrzegawczego z homologacją. Apteczka i kamizelka są zalecane, ale nieobowiązkowe (inaczej niż np. w Niemczech czy w pojazdach „L”/taxi).',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m20_s06',
        titlePl: 'Układy wspomagania hamowania i trakcji: ABS, EBD, BAS, ASR, ESP',
        bodyParagraphsPl: <String>[
          'Nowoczesny samochód wyposażony jest w zestaw elektronicznych systemów bezpieczeństwa czynnego, które pomagają kierowcy utrzymać kontrolę nad pojazdem w sytuacjach granicznych. Podstawą jest ABS (Anti-lock Braking System) — układ zapobiegający blokowaniu się kół podczas gwałtownego hamowania. Dzięki pulsacyjnemu modulowaniu ciśnienia hamulcowego kierowca zachowuje możliwość omijania przeszkody kierownicą w trakcie pełnego hamowania (odczuwalne jako charakterystyczne drgania pedału hamulca).',
          'Uzupełnieniem ABS są: EBD (Electronic Brakeforce Distribution — elektroniczny rozdział siły hamowania między przednią i tylną oś oraz koła lewe/prawe zależnie od obciążenia) oraz BAS / HBA (Brake Assist System — asystent hamowania awaryjnego, który rozpoznaje gwałtowne, lecz zbyt słabe naciśnięcie pedału przez kierowcę i automatycznie podnosi ciśnienie do maksimum).',
          'System ASR (TCS — kontrola trakcji) zapobiega buksowaniu kół napędowych podczas ruszania i przyspieszania na śliskiej nawierzchni, przyhamowując buksujące koło lub zmniejszając moment obrotowy silnika. Najważniejszym systemem stabilizującym tor jazdy jest ESP / ESC (Electronic Stability Program) — wykrywa uślizg boczny i za pomocą przyhamowania pojedynczych kół oraz korekty mocy silnika przeciwdziała podsterowności i nadsterowności. Uwaga na mit: żaden z tych systemów NIE łamie praw fizyki! Na śniegu, żwirze lub lodzie ABS może wręcz wydłużyć drogę hamowania, a przy zbyt wysokiej prędkości w zakręcie ESP nie uratuje przed wypadnięciem z drogi.',
        ],
        keyRuleHighlightPl:
            'ABS = zachowuje sterowność przy hamowaniu (nie blokuje kół). EBD = rozdziela siłę hamowania. BAS = dobija ciśnienie w hamowaniu awaryjnym. ASR = zapobiega buksowaniu przy ruszaniu. ESP (ESC) = stabilizuje tor jazdy w zakręcie. Żaden system nie oszuka fizyki!',
        relatedSignCodes: <String>['A-15'],
        wordTrapWarningPl:
            'Pułapka WORD: „Czy system ABS zawsze skraca drogę hamowania?” NIE! Na luźnym śniegu, błocie lub żwirze zablokowane koło (bez ABS) tworzy przed sobą klin z materiału, co skraca drogę zatrzymania. Głównym zadaniem ABS jest ZACHOWANIE STEROWNOŚCI (możliwości ominięcia przeszkody) podczas hamowania awaryjnego!',
        legalBasisPl:
            'Rozporządzenie (UE) 2019/2144 (GSR2) oraz wymagania homologacyjne układów hamulcowych i stabilizacji toru jazdy',
        mnemonicTipPl:
            'ABS = „A Będziesz Sterował” (hamowanie + skręt). ASR = „Anty-Ślizg Ruszania”. ESP = „Elegancko Stabilizuje Poślizg” (zakręt).',
        practicalExamplePl:
            'Podczas hamowania awaryjnego w aucie z ABS wciśnij sprzęgło i pedał hamulca do oporu z całą siłą — nie „pompuj” pedału jak w starych autach bez ABS! Drżenie pedału i głośny terkot to normalny objaw pracy pompy ABS.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Z ABS: wciskasz hamulec do oporu i możesz jednocześnie omijać przeszkodę kierownicą',
            rightLabelPl: 'Błąd z ABS: pulsacyjne naciskanie („pompowanie”) hamulca — wydłuża drogę zatrzymania',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'ESP (ESC): przyhamowuje pojedyncze koła, korygując uślizg boczny w zakręcie',
            rightLabelPl: 'Mit: ESP pozwala pokonać zakręt z każdą prędkością niezależnie od przyczepności opon',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaki jest główny cel działania układu ABS w trakcie gwałtownego hamowania?',
          optionsPl: <String>[
            'Skrócenie drogi hamowania w każdych warunkach, szczególnie na głębokim śniegu',
            'Zapobieganie blokowaniu kół, co pozwala zachować sterowność pojazdu i ominąć przeszkodę',
            'Zapobieganie buksowaniu kół napędowych podczas ruszania na lodzie',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'ABS zapobiega blokowaniu kół podczas hamowania, dzięki czemu kierowca zachowuje sterowność i może ominąć przeszkodę. Na sypkim śniegu lub żwirze ABS może nawet wydłużyć drogę hamowania (tam za ruszanie odpowiada ASR).',
        ),
        minimumReadSeconds: 55,
      ),
      OskLessonSlide(
        id: 'osk_m20_s07',
        titlePl: 'Podsterowność vs Nadsterowność — dokładna reakcja kierowcy',
        bodyParagraphsPl: <String>[
          'W zakręcie pokonywanym ze zbyt dużą prędkością lub na śliskiej nawierzchni pojazd może utracić przyczepność na jednej z osi. Wyróżniamy dwa podstawowe rodzaje poślizgu: podsterowność (uślizg przedniej osi — przód auta „wyjeżdża” na zewnątrz zakrętu mimo skręconych kół, typowy dla aut z napędem na przód) oraz nadsterowność (uślizg tylnej osi — tył auta wyprzedza przód i obraca pojazd do wnętrza zakrętu, częstszy w autach tylnonapędowych lub przy nagłym odjęciu gazu w łuku).',
          'Prawidłowa reakcja na PODSTEROWNOŚĆ (przód ucieka na zewnątrz zakrętu): 1) Zdejmij nogę z gazu (nie hamuj gwałtownie, bo zablokujesz lub odciążysz możliwość skrętu!), 2) Delikatnie wyprostuj koła na ułamek sekundy, aby przednie opony odzyskały przyczepność i toczenie, 3) Gdy auto odzyska sterowność, płynnie ponownie skręć w kierunek zakrętu. Gwałtowne dokręcanie kierownicy jeszcze bardziej w stronę zakrętu tylko pogłębia uślizg!',
          'Prawidłowa reakcja na NADSTEROWNOŚĆ (tył ucieka na zewnątrz zakrętu): 1) Wciśnij sprzęgło (odłącz napęd, jeśli nie ma głębokiego gazu w autach RWD dla wyjścia), 2) Wykonaj szybką, ale precyzyjną KONTRĘ kierownicą — skręć koła w stronę, w którą ucieka tył pojazdu (np. tył ucieka w prawo → kręcisz kierownicą w prawo, patrząc cały czas tam, gdzie chcesz jechać!), 3) Gdy auto zacznie wracać na tor jazdy, natychmiast odkręć kontrę, aby uniknąć tzw. „ryby” (poślizgu w drugą stronę).',
        ],
        keyRuleHighlightPl:
            'PODSTEROWNOŚĆ (przód ucieka na zewnątrz): zdejmij gaz + lekko odkręć kierownicę (wyprostuj koła), by odzyskać przyczepność. NADSTEROWNOŚĆ (tył ucieka): wciśnij sprzęgło + KONTRA w stronę uciekającego tyłu + szybkie wyprostowanie po odzyskaniu toru.',
        relatedSignCodes: <String>['A-1', 'A-15'],
        wordTrapWarningPl:
            'Naturalny, ale błędny odruch kierowcy w podsterowności to jeszcze mocniejsze dokręcenie kierownicy w zakręt oraz wciśnięcie hamulca w panice — to zrywa resztki przyczepności przednich kół i powoduje wypadnięcie auta prosto z drogi!',
        legalBasisPl:
            'Zasady techniki kierowania pojazdem i wychodzenia z poślizgu (program szkolenia ODTJ / kat. B)',
        mnemonicTipPl:
            '„Przód ucieka → odpuść gaz i wyprostuj; Tył ucieka → KONTRA w stronę tyłu i patrz w cel jazdy!”.',
        practicalExamplePl:
            'Jedziesz zimą w prawym łuku i mimo skrętu kierownicą w prawo auto jedzie prosto w kierunku pobocza (podsterowność). Odpuść gaz, lekko wyprostuj kierownicę, poczuj chwyt przednich kół i płynnie wróć na swój pas.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Podsterowność (uślizg przodu): ujęcie gazu + lekkie wyprostowanie kół, aż odzyskają przyczepność',
            rightLabelPl: 'Błąd: mocniejsze skręcanie kierownicy w zakręt i gwałtowne wciśnięcie hamulca',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Nadsterowność (uślizg tyłu): kontra kierownicą w kierunku zarzucania tyłu + wciśnięcie sprzęgła',
            rightLabelPl: 'Błąd: patrzenie na przeszkodę zamiast na drogę i spóźnione odkręcenie kontry („ryba”)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Podczas jazdy w zakręcie tylna oś samochodu zaczyna uciekać na zewnątrz zakrętu (poślizg nadsterowny). Co należy zrobić?',
          optionsPl: <String>[
            'Skręcić kierownicą jeszcze mocniej w stronę wnętrza zakrętu i gwałtownie zahamować',
            'Wykonać szybką kontrę kierownicą w stronę, w którą zarzuca tył pojazdu, i wcisnąć sprzęgło',
            'Zaciągnąć hamulec ręczny, aby wyrównać prędkość obu osi',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'W poślizgu nadsterownym (zarzucanie tyłu) wykonujemy kontrę kierownicą w stronę uciekającego tyłu (np. tył leci w prawo -> kierownica w prawo), wciskamy sprzęgło i odkręcamy kontrę w chwili wyprostowania auta.',
        ),
        minimumReadSeconds: 55,
      ),
      OskLessonSlide(
        id: 'osk_m20_s08',
        titlePl: 'Nowoczesne systemy ADAS w autach 2024–2026 (obowiązkowe GSR2)',
        bodyParagraphsPl: <String>[
          'Od lipca 2024 roku wszystkie nowe samochody rejestrowane w Unii Europejskiej muszą spełniać rygorystyczne rozporządzenie bezpieczeństwa GSR2 (General Safety Regulation 2). Zestaw elektronicznych asystentów kierowcy nazywamy systemami ADAS (Advanced Driver Assistance Systems).',
          'Kluczowe systemy ADAS, o które pyta współczesny egzamin: 1) AEB (Autonomous Emergency Braking) — autonomiczne hamowanie awaryjne wykrywające samochody, pieszych i rowerzystów przed pojazdem; 2) LKA / LDW (Lane Keeping Assist / Lane Departure Warning) — ostrzeganie o niezamierzonym opuszczeniu pasa ruchu i aktywne utrzymanie auta w pasie (koryguje tor kierownicą, jeśli nie włączysz kierunkowskazu!); 3) ISA (Intelligent Speed Assistance) — inteligentny asystent prędkości czytający znaki B-33 i mapy GPS, ostrzegający dźwiękowo/wizualnie o przekroczeniu limitu.',
          'Ponadto w nowych pojazdach montowane są: 4) ACC (Adaptive Cruise Control) — aktywny tempomat utrzymujący nie tylko zadaną prędkość, ale też bezpieczny odstęp za poprzedzającym pojazdem; 5) DDAW / ADDW — system monitorowania zmęczenia i rozproszenia uwagi kierowcy; 6) BSM / BLIS — monitorowanie martwego pola w lusterkach; 7) eCall — obowiązkowy od 2018 r. system automatycznego powiadamiania służb ratunkowych 112 w razie poważnego wypadku (odpalenia poduszek powietrznych), wysyłający dokładne współrzędne GPS i otwierający połączenie głosowe z operatorem.',
        ],
        keyRuleHighlightPl:
            'Obowiązkowe systemy GSR2 (2024–2026): AEB (automatyczne hamowanie przed przeszkodą/pieszym), LKA/LDW (utrzymanie pasa ruchu), ISA (inteligentny asystent limitu prędkości), DDAW (wykrywanie senności), EDR („czarna skrzynka”) oraz eCall (automatyczne 112 przy wypadku).',
        relatedSignCodes: <String>['B-33', 'D-6'],
        wordTrapWarningPl:
            'Systemy ADAS wspomagają kierowcę, ale NIE czynią samochodu autonomicznym i nie zdejmują odpowiedzialności prawnej z kierującego! W ulewnym deszczu, śnieżycy lub przy zabrudzonych radarach/kamerach systemy AEB, LKA czy ISA mogą działać błędnie lub całkowicie się wyłączyć.',
        legalBasisPl:
            'Rozporządzenie Parlamentu Europejskiego i Rady (UE) 2019/2144 (GSR2)',
        mnemonicTipPl:
            'Skróty GSR2: AEB = Awaryjne Hamowanie; LKA = Linia/Pas; ISA = Inteligentna Prędkość; ACC = Aktywny Tempomat; eCall = 112 po wypadku.',
        practicalExamplePl:
            'Jeśli w nowym aucie zmienisz pas ruchu bez kierunkowskazu, system LKA szarpnie lekko kierownicą z powrotem na stary pas — użycie kierunkowskazu informuje system, że manewr jest zamierzony.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'AEB / LKA / ISA / ACC: aktywnie wspierają hamowanie, pas ruchu, limit prędkości i odstęp',
            rightLabelPl: 'Błąd: zaufanie systemom ADAS w 100% i puszczenie kierownicy lub jazda bez obserwacji drogi',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'eCall: automatycznie dzwoni na 112 po wypadku i wysyła pozycję GPS (można też wywołać przyciskiem SOS)',
            rightLabelPl: 'Błąd: wciskanie przycisku SOS dla żartu lub w błahej stłuczce bez zagrożenia',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Za co odpowiada system eCall obowiązkowy w nowych samochodach w Unii Europejskiej?',
          optionsPl: <String>[
            'Za automatyczne utrzymywanie zadanego odstępu od poprzedzającego pojazdu na autostradzie',
            'Za automatyczne połączenie z numerem alarmowym 112 i przesłanie lokalizacji GPS w razie poważnego wypadku',
            'Za automatyczne ostrzeganie pieszych dźwiękiem podczas wolnej jazdy autem elektrycznym',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'System eCall w razie poważnego wypadku (np. aktywacji poduszek powietrznych) automatycznie nawiązuje połączenie z numerem 112 i przesyła współrzędne GPS pojazdu.',
        ),
        minimumReadSeconds: 55,
      ),
      OskLessonSlide(
        id: 'osk_m20_s09',
        titlePl: 'Bezpieczeństwo bierne, układ kierowniczy i zawieszenie',
        bodyParagraphsPl: <String>[
          'O ile systemy ABS, ESP i ADAS to bezpieczeństwo czynne (mają zapobiec kolizji), o tyle bezpieczeństwo bierne ma zminimalizować skutki zderzenia, gdy już do niego dojdzie. Należą do niego: strefy kontrolowanego zgniotu (pochłaniające energię uderzenia z przodu i tyłu), sztywna klatka bezpieczeństwa kabiny, pasy bezpieczeństwa z napinaczami pirotechnicznymi, zagłówki oraz poduszki powietrzne (Airbag) i kurtyny.',
          'Ważna zasada z układów mechanicznych: współczesne samochody mają hydrauliczne lub elektryczne wspomaganie kierownicy, które działa dopiero po uruchomieniu silnika (lub włączeniu zapłonu w EV). Podczas holowania pojazdu z wyłączonym silnikiem wspomaganie kierownicy oraz wspomaganie hamulców (serwo) NIE działają — kierownica i pedał hamulca stawiają bardzo duży opór, dlatego na holu należy zachować szczególną ostrożność i używać sztywnego holu przy niesprawnym układzie hamulcowym.',
          'Stan zawieszenia, zwłaszcza zużytych amortyzatorów, ma bezpośredni wpływ na bezpieczeństwo: uszkodzone amortyzatory powodują odrywanie się kół od nierówności asfaltu, co drastycznie wydłuża drogę hamowania, zakłóca pracę systemów ABS/ESP i grozi utratą panowania nad pojazdem w zakręcie. Dopuszczalny luz na kole kierownicy nie może przekraczać normy (w praktyce brak wyczuwalnego „pustego skoku” przy skręcie kół).',
        ],
        keyRuleHighlightPl:
            'Zużyte amortyzatory wydłużają drogę hamowania i zaburzają pracę ABS/ESP. Przy wyłączonym silniku (np. podczas holowania) NIE działa wspomaganie kierownicy ani serwo hamulców — pedał i kierownica stają się bardzo ciężkie!',
        relatedSignCodes: <String>['A-11', 'A-30'],
        wordTrapWarningPl:
            'Poduszka powietrzna (Airbag) jest systemem UZUPEŁNIAJĄCYM dla pasów bezpieczeństwa (SRS), a nie ich zamiennikiem! Uderzenie poduszki rozwijającej się z prędkością ok. 300 km/h w osobę bez zapiętych pasów może być śmiertelne.',
        legalBasisPl:
            '§ 11 i § 14 Rozporządzenia ws. warunków technicznych pojazdów',
        mnemonicTipPl:
            '„Czynne = Chroni przed stłuczką (ABS/ESP/ADAS). Bierne = Broni w trakcie stłuczki (Strefy zgniotu, Pasy, Zagłówek, Airbag)”.',
        practicalExamplePl:
            'Jeśli podczas jazdy zgaśnie silnik (awaria), nie wyjmuj kluczyka ze stacyjki w czasie toczenia się auta! Wyjęcie kluczyka zablokuje mechanicznie kierownicę, co uniemożliwi skręcanie przy zjeździe na pobocze.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Bezpieczeństwo bierne: zapięte pasy + napinacze + Airbag + prawidłowy zagłówek + strefy zgniotu',
            rightLabelPl: 'Błąd: jazda z wpiętą zaślepką pasa „dla spokoju” (Airbag bez pasa grozi ciężkim urazem)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Sprawne amortyzatory: utrzymują stały docisk opony do asfaltu (krótka droga hamowania)',
            rightLabelPl: 'Skutek zużytych amortyzatorów: podskakiwanie kół na wybojach, wydłużona droga hamowania i fałszywe reakcje ABS',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaki wpływ na bezpieczeństwo jazdy mają zużyte amortyzatory w samochodzie osobowym?',
          optionsPl: <String>[
            'Nie mają wpływu na hamowanie, powodują jedynie głośniejszą pracę silnika',
            'Wydłużają drogę hamowania i pogarszają przyczepność kół na nierównościach oraz działanie ABS/ESP',
            'Zmniejszają jedynie prędkość maksymalną pojazdu na autostradzie',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zużyte amortyzatory nie tłumią drgań zawieszenia, przez co koła tracą kontakt z nawierzchnią na nierównościach — wydłuża to drogę hamowania i zakłóca pracę systemów ABS/ESP.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m20_s10',
        titlePl: 'Samochody elektryczne (EV) i hybrydowe (HEV / PHEV)',
        bodyParagraphsPl: <String>[
          'Samochody elektryczne (BEV — zasilane wyłącznie z baterii) oraz wodorowe w Polsce wyróżniają się zielonymi tablicami rejestracyjnymi. Zgodnie z Ustawą o elektromobilności i paliwach alternatywnych kierowcy aut elektrycznych (BEV) korzystają w Polsce z dwóch kluczowych przywilejów: mogą bezpłatnie parkować w strefach płatnego parkowania (na drogach publicznych) oraz poruszać się po wyznaczonych pasach dla autobusów (buspasach, znak D-11/D-12), przy czym przywilej jazdy po buspasach obowiązuje ustawowo do 1 stycznia 2028 r. (z możliwością ograniczenia liczby pasażerów przez zarządcę drogi). Uwaga: klasyczne hybrydy HEV ani hybrydy plug-in (PHEV) NIE mają zielonych tablic i NIE mają prawa do jazdy po buspasach ani darmowego parkowania!',
          'Pojazdy elektryczne i hybrydowe poruszające się w trybie elektrycznym są niemal bezgłośne przy niskich prędkościach, co stanowi zagrożenie dla pieszych i osób niewidomych. Dlatego wszystkie nowe auta EV/hybrydowe w UE muszą posiadać system AVAS (Acoustic Vehicle Alerting System) — generator sztucznego dźwięku ostrzegawczego działający automatycznie od 0 do min. 20 km/h oraz podczas cofania.',
          'Charakterystyczną cechą EV i hybryd jest rekuperacja (hamowanie odzyskowe): po zdjęciu nogi z pedału przyspieszenia silnik elektryczny działa jak prądnica, zamieniając energię kinetyczną na prąd ładujący baterię i hamując auto (często bez użycia klocków). W razie pożaru pojazdu elektrycznego z uszkodzeniem baterii trakcyjnej (wysokie napięcie, pomarańczowe przewody!) absolutnie NIE wolno gasić baterii małą gaśnicą samochodową ani dotykać uszkodzonych przewodów — należy natychmiast oddalić się na bezpieczną odległość i wezwać Straż Pożarną (112/998), informując dyspozytora, że płonie auto elektryczne (wymaga ogromnych ilości wody do długotrwałego chłodzenia ogniw i grozi ponownym zapłonem).',
        ],
        keyRuleHighlightPl:
            'Zielone tablice, darmowe parkowanie w SPP i buspasy dotyczą TYLKO aut w pełni elektrycznych (BEV) i wodorowych — NIE dotyczą hybryd HEV/PHEV! System AVAS emituje dźwięk do 20 km/h dla pieszych. Rekuperacja odzyskuje energię podczas zwalniania.',
        relatedSignCodes: <String>['D-11', 'D-12', 'D-44'],
        wordTrapWarningPl:
            'Najczęstsza pułapka testowa 2026: „Czy samochodem hybrydowym typu plug-in (PHEV) można legalnie jechać po buspasie i nie płacić za parkowanie w strefie płatnego parkowania?” NIE! Te przywileje przysługują w Polsce wyłącznie pojazdom całkowicie elektrycznym (EV/BEV) i wodorowym.',
        legalBasisPl:
            'Art. 148a PoRD oraz Ustawa o elektromobilności i paliwach alternatywnych; Rozporządzenie (UE) 540/2014 (AVAS)',
        mnemonicTipPl:
            '„Zielona tablica = pełny prąd (BEV) = Buspas + Parking 0 zł. Hybryda (HEV/PHEV) ma białą tablicę = brak buspasa”.',
        practicalExamplePl:
            'Wyjeżdżając samochodem elektrycznym lub hybrydą z parkingu podziemnego czy strefy zamieszkania (D-40), pamiętaj, że mimo włączonego systemu AVAS piesi mogą Cię nie usłyszeć w hałasie miasta — zachowaj szczególną ostrożność.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Auto w pełni elektryczne (BEV, zielone tablice): buspas + bezpłatne parkowanie na drogach publicznych',
            rightLabelPl: 'Hybryda (HEV / PHEV, białe tablice): BRAK prawa do jazdy po buspasie i BRAK zwolnienia z opłat parkingowych',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Pożar baterii EV: ewakuacja, zachowanie dystansu i wezwanie 112 z informacją „pojazd elektryczny”',
            rightLabelPl: 'Błąd śmiertelny: próba gaszenia płonącej baterii trakcyjnej 1-kilogramową gaśnicą proszkową lub rozcinanie pomarańczowych kabli',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Do czego służy obowiązkowy system AVAS w samochodach elektrycznych i hybrydowych?',
          optionsPl: <String>[
            'Do automatycznego ładowania akumulatora podczas zjazdu ze wzniesienia',
            'Do emitowania dźwięku ostrzegawczego dla pieszych podczas cichej jazdy z niską prędkością (do ok. 20 km/h) i cofania',
            'Do automatycznego wezwania pomocy drogowej w razie rozładowania baterii',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'AVAS (Acoustic Vehicle Alerting System) generuje dźwięk przy niskich prędkościach (od 0 do co najmniej 20 km/h oraz na biegu wstecznym), aby piesi i osoby niewidome słyszeli nadjeżdżający bezgłośny pojazd.',
        ),
        minimumReadSeconds: 60,
      ),
      OskLessonSlide(
        id: 'osk_m20_s11',
        titlePl: 'Eco-Driving — jazda ekonomiczna, ekologiczna i bezpieczna',
        bodyParagraphsPl: <String>[
          'Eco-Driving to nowoczesny styl jazdy łączący niskie zużycie paliwa/energii, mniejszą emisję spalin (CO₂ i NOₓ) oraz większe bezpieczeństwo dzięki płynności i przewidywaniu sytuacji na drodze. W Polsce zasady jazdy ekologicznej są weryfikowane również na egzaminie praktycznym WORD (ocena płynności, hamowania silnikiem i doboru biegów)!',
          'Pięć złotych reguł Eco-Drivingu: 1) Hamowanie silnikiem — dojeżdżając do czerwonego światła lub zjeżdżając ze wzniesienia, zdejmujemy nogę z gazu bez wciskania sprzęgła i bez wrzucania „luzu” (biegu jałowego). W nowoczesnych silnikach z wtryskiem paliwa komputer całkowicie odcina dopływ paliwa, a spalanie spada do 0,0 l/100 km (na „luzie” silnik spala paliwo na utrzymanie obrotów i pozbawiasz się kontroli napędu!); 2) Dynamiczne rozpędzanie i szybkie przejście na wyższy bieg (zwykle w okolicach 2000–2500 obr./min w benzynie lub 1800–2000 obr./min w dieslu) oraz jazda na najwyższym możliwym biegu bez „duszenia” silnika.',
          '3) Przewidywanie i płynność — obserwacja ruchu daleko przed sobą pozwala unikać zbędnego przyspieszania tuż przed czerwonym światłem; 4) Prawidłowe ciśnienie w oponach (zbyt niskie ciśnienie zwiększa opory toczenia i zużycie paliwa nawet o 5–10%); 5) Aerodynamika i masa — zdemontuj pusty bagażnik dachowy lub uchwyt na rowery (opór powietrza rośnie z kwadratem prędkości i potrafi podnieść spalanie na autostradzie o 20–30%), usuń zbędny balast z bagażnika i nie rozgrzewaj silnika na postoju przed jazdą (ruszaj łagodnie od razu po uruchomieniu).',
        ],
        keyRuleHighlightPl:
            'Hamowanie silnikiem (zapięty bieg, noga z gazu) = 0,0 l/100 km spalania! Jazda na „luzie” zwiększa spalanie i jest niebezpieczna. Zdemontuj nieużywany bagażnik dachowy, utrzymuj prawidłowe ciśnienie w oponach i ruszaj bez rozgrzewania silnika na postoju.',
        relatedSignCodes: <String>['D-42'],
        wordTrapWarningPl:
            'Częsty mit kursantów: „Dojeżdżając do skrzyżowania na luzie oszczędzam paliwo”. FAŁSZ! Na biegu jałowym („luzie”) silnik musi spalać paliwo, aby nie zgasnąć. Oszczędzasz wyłącznie wtedy, gdy hamujesz silnikiem na zapiętym biegu (redukując biegi w miarę spadku obrotów, a sprzęgło wciskając dopiero tuż przed zatrzymaniem).',
        legalBasisPl:
            'Kryteria oceny zadania egzaminacyjnego w ruchu drogowym — technika kierowania i jazda energooszczędna (Rozporządzenie ws. egzaminowania)',
        mnemonicTipPl:
            '„Luz kosztuje, Bieg zwalnia za 0,0 l/100 km”. Zwalniaj biegiem, przyspieszaj sprawnie, patrz daleko do przodu!',
        practicalExamplePl:
            'Na egzaminie praktycznym WORD widzisz z odległości 200 m czerwone światło. Zamiast rozpędzać się do końca i hamować ostro przed linią zatrzymania (lub toczyć na luzie), zdejmij nogę z gazu na 4. lub 3. biegu, wykorzystaj hamowanie silnikiem i zredukuj płynnie przed samym skrzyżowaniem.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Hamowanie silnikiem na biegu (bez gazu): spalanie 0,0 l/100 km i pełna kontrola nad autem',
            rightLabelPl: 'Jazda na „luzie” (biegu jałowym): silnik spala paliwo, auto gorzej wytraca prędkość i traci stabilność',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Rozgrzewanie silnika przez łagodną jazdę zaraz po odpaleniu + brak zbędnego bagażnika dachowego',
            rightLabelPl: 'Grzanie silnika na postoju przez 5 minut (zwiększa zużycie i emisję; mandat w obszarze zabudowanym > 1 min!)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jakie jest zużycie paliwa w nowoczesnym samochodzie osobowym podczas zjazdu ze wzniesienia na włączonym biegu bez naciskania pedału gazu (hamowanie silnikiem)?',
          optionsPl: <String>[
            'Większe niż na biegu jałowym, ponieważ koła napędzają silnik',
            'Zerowe (0,0 l/100 km), ponieważ układ wtryskowy odcina dopływ paliwa',
            'Identyczne jak podczas postoju na biegu jałowym',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Podczas hamowania silnikiem (koła napędzają wał korbowy przy zdjętej nodze z gazu) sterownik silnika całkowicie odcina wtrysk paliwa — spalanie wynosi 0,0 l/100 km.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m20_s12',
        titlePl: 'Kontrolki deski rozdzielczej — kolory i Wirtualny Kokpit WORD',
        bodyParagraphsPl: <String>[
          'Zestaw wskaźników przed kierowcą komunikuje stan układów pojazdu za pomocą znormalizowanych kolorów kontrolek, które działają według logiki sygnalizacji świetlnej. Rozpoznanie koloru pozwala w ułamku sekundy podjąć właściwą decyzję bez paniki.',
          '1) KOLOR CZERWONY (ALARM / STOP!): Oznacza poważną awarię zagrażającą bezpieczeństwu jazdy lub zniszczeniu silnika albo aktywne zagrożenie (np. niskie ciśnienie oleju, przegrzanie płynu chłodniczego, awaria układu hamulcowego / zaciągnięty hamulec postojowy, brak ładowania akumulatora, otwarte drzwi, niezapięte pasy). W trakcie jazdy czerwona kontrolka awarii wymaga natychmiastowego, bezpiecznego zatrzymania pojazdu i wyłączenia silnika (oraz wezwania pomocy lub usunięcia przyczyny).',
          '2) KOLOR ŻÓŁTY / POMARAŃCZOWY (UWAGA / OSTRZEŻENIE): Informuje o usterce niewymagającej natychmiastowego zatrzymania w miejscu niebezpiecznym, ale wymagającej pilnej diagnostyki w serwisie lub reakcji kierowcy (np. Check Engine, usterka ABS/ESP, niskie ciśnienie w oponach TPMS, rezerwa paliwa, włączone tylne światło przeciwmgłowe, awaria poduszki Airbag, filtr DPF). Możesz ostrożnie dojechać do bezpiecznego miejsca lub warsztatu. 3) KOLOR ZIELONY / NIEBIESKI / BIAŁY (INFORMACJA): Sygnalizuje prawidłowo działające funkcje (np. zielone: światła mijania, pozycyjne, kierunkowskazy, tempomat; niebieska: światła drogowe/długie — uwaga, aby nie oślepiać innych!). Przećwicz wszystkie 32 kontrolki w naszym interaktywnym symulatorze Wirtualny Kokpit WORD (`/osk/dashboard-lights`).',
        ],
        keyRuleHighlightPl:
            'Czerwona kontrolka podczas jazdy = NATYCHMIAST bezpiecznie zatrzymaj auto i wyłącz silnik! Żółta/pomarańczowa = UWAGA, usterka lub ostrzeżenie (jedź ostrożnie do serwisu/stacji). Zielona = informacja o włączonej funkcji. Niebieska = światła drogowe (długie).',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Na egzaminie często pojawia się pytanie o niebieską kontrolkę na desce rozdzielczej — oznacza ona wyłącznie włączone światła drogowe (długie), nigdy „zimny silnik” w sensie awarii (choć w niektórych autach niebieski termometr informuje o niedogrzanym silniku przed zgaśnięciem). Z kolei pomarańczowa ikona ze sprężynką w dieslu to świece żarowe — przed rozruchem poczekaj, aż zgaśnie!',
        legalBasisPl:
            'Norma ISO 2575 (symbole i kolory wskaźników w pojazdach samochodowych) oraz § 11 Rozporządzenia ws. warunków technicznych',
        mnemonicTipPl:
            'Jak sygnalizator drogowy: Czerwony = STÓJ natychmiast; Żółty = UWAGA, jedź ostrożnie do serwisu; Zielony/Niebieski = JEDŹ, funkcja włączona.',
        practicalExamplePl:
            'Jeśli w trakcie jazdy autostradą zapali się czerwona kontrolka ciśnienia oleju (konewka z kroplą), nie czekaj 20 km do zjazdu — natychmiast włącz kierunkowskaz, zjedź na pas awaryjny, zgaś silnik, wystaw trójkąt 100 m za autem i załóż kamizelkę. Przejdź także do Wirtualnego Kokpitu WORD (`/osk/dashboard-lights`), aby zdać test 32 kontrolek na 100%!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Czerwona kontrolka awarii (np. olej, temperatura, hamulce): natychmiastowe zatrzymanie i wyłączenie silnika',
            rightLabelPl: 'Błąd: kontynuowanie jazdy z czerwoną kontrolką ciśnienia oleju — prowadzi do zatarcia silnika w kilkadziesiąt sekund',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Żółta kontrolka (np. Check Engine, TPMS, rezerwa): zachowaj ostrożność i udaj się na stację/do serwisu',
            rightLabelPl: 'Błąd: mylenie żółtej kontrolki tylnego światła przeciwmgłowego z przednimi światłami (zielona)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co powinien zrobić kierowca, gdy podczas jazdy zapali się czerwona kontrolka ciśnienia oleju silnikowego?',
          optionsPl: <String>[
            'Spokojnie dojechać do najbliższego warsztatu oddalonego o kilkadziesiąt kilometrów',
            'Jak najszybciej bezpiecznie zatrzymać pojazd i wyłączyć silnik, aby uniknąć jego zatarcia',
            'Dolać płynu chłodniczego do zbiorniczka wyrównawczego na pracującym silniku',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Czerwona kontrolka ciśnienia oleju oznacza krytyczny brak smarowania. Dalsza jazda grozi natychmiastowym zatarciem silnika — należy bezpiecznie zjechać na pobocze i niezwłocznie zgasić silnik.',
        ),
        minimumReadSeconds: 50,
      ),
    ],
  );

  static const OskModule _module21 = OskModule(
    moduleNumber: 21,
    id: 'osk_module_21',
    titlePl: 'Pierwsza pomoc przedmedyczna (ERC 2026) i wypadek (art. 44)',
    subtitlePl:
        'Ocena oddechu 10 s, RKO dorośli (30:2) vs dzieci/niemowlęta (5 wdechów), AED krok po kroku, chwyt Rauteka, krwotoki i apteczka',
    legalHoursCount: 2,
    block: OskModuleBlock.rescueAndLaw,
    relatedThematicCategoryIndices: <int>[20, 19],
    topicKeywordsPl: <String>[
      'pierwsza pomoc',
      'RKO',
      'AED',
      '30:2',
      'wypadek',
      'kolizja',
      'art. 44',
      'art. 162 KK',
      'oddech agonalny',
      'chwyt Rauteka',
      'pozycja bezpieczna',
      'krwotok',
      'zadławienie',
      'apteczka',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m21_s01',
        titlePl: 'Obowiązek udzielenia pomocy (art. 162 KK i art. 44 PoRD)',
        bodyParagraphsPl: <String>[
          'Każdy uczestnik ruchu drogowego oraz każdy świadek zdarzenia ma bezwzględny prawny obowiązek udzielenia pomocy osobie znajdującej się w położeniu grożącym bezpośrednim niebezpieczeństwem utraty życia albo ciężkiego uszczerbku na zdrowiu (art. 162 § 1 Kodeksu karnego). Za nieudzielenie pomocy, gdy można jej udzielić bez narażenia siebie lub innej osoby na takie niebezpieczeństwo, grozi kara pozbawienia wolności do 3 lat.',
          'Zgodnie z art. 44 Prawa o ruchu drogowym kluczowe jest rozróżnienie między kolizją drogową a wypadkiem drogowym. W przypadku kolizji (są wyłącznie straty materialne, nikt nie został ranny ani zabity) kierujący jest obowiązany niezwłocznie usunąć pojazd z miejsca zdarzenia, aby nie powodować zagrożenia ani tamowania ruchu, a następnie podać swoje dane personalne oraz dane polisy OC na żądanie drugiego uczestnika (wzywanie Policji nie jest obowiązkowe, chyba że sprawca uciekł lub jest podejrzenie nietrzeźwości).',
          'W przypadku wypadku drogowego (są osoby ranne lub zabite) obowiązuje zupełnie inna procedura: należy natychmiast zatrzymać pojazd, nie powodując przy tym zagrożenia bezpieczeństwa ruchu, przedsięwziąć niezbędne środki w celu zapewnienia bezpieczeństwa w miejscu wypadku, udzielić pierwszej pomocy ofiarom i wezwać zespół ratownictwa medycznego (112/999) oraz Policję. Absolutnie NIE wolno przestawiać ani usuwać pojazdów oraz zacierać śladów przed przyjazdem Policji, chyba że przemieszczenie pojazdu jest niezbędne do ratowania życia lub zdrowia poszkodowanych.',
        ],
        keyRuleHighlightPl:
          'Nieudzielenie pomocy to przestępstwo z art. 162 KK (kara do 3 lat więzienia). Kolizja (nikt nie ranny) = usuń pojazdy z jezdni! Wypadek (są ranni lub zabici) = NIE przestawiaj pojazdów i wezwij Policję oraz Pogotowie!',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Częsta pułapka na egzaminie WORD: pytanie o to, czy po zderzeniu pojazdów zawsze należy usunąć je z jezdni. NIE — usuwasz je wyłącznie przy kolizji (brak rannych). Jeśli ktokolwiek odniósł obrażenia (wypadek), pojazdy muszą pozostać na miejscu do przyjazdu Policji!',
        legalBasisPl:
            'Art. 162 § 1 Kodeksu karnego (Dz.U. 1997 nr 88 poz. 553 ze zm.) oraz Art. 44 ust. 1–2 Prawa o ruchu drogowym (stan prawny 2026)',
        mnemonicTipPl:
            'Reguła „K-U / W-Z”: Kolizja = Usuń auta z drogi; Wypadek = Zostaw auta i Zabezpiecz ślady dla Policji.',
        practicalExamplePl:
            'Na skrzyżowaniu dwa auta otarły się zderzakami — nikt nie narzeka na ból, brak rannych. To kolizja: zjeżdżacie na pobliski parking lub zatokę, spisujecie oświadczenie sprawcy i nie blokujecie pasa ruchu.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Kolizja (brak rannych i zabitych): usuń pojazdy niezwłocznie z jezdni',
            rightLabelPl: 'Wypadek (są ranni lub zabici): NIE przestawiaj pojazdów przed przyjazdem Policji',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Kolizja: wezwanie Policji tylko przy sporze, ucieczce lub podejrzeniu alkoholu',
            rightLabelPl: 'Wypadek: obowiązkowe wezwanie Policji i Pogotowia (112 / 999) + udzielenie pomocy',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Udzielenie pomocy bez narażenia własnego życia: obowiązek ustawowy (art. 162 KK)',
            rightLabelPl: 'Obojętne ominięcie miejsca wypadku z rannymi: przestępstwo zagrożone karą do 3 lat więzienia',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jesteś uczestnikiem zdarzenia drogowego, w którym jedna osoba doznała złamania ręki i krwawi. Jak powinieneś postąpić z pojazdami na jezdni?',
          optionsPl: <String>[
            'Natychmiast przestawić oba pojazdy na pobocze, aby nie tamować ruchu',
            'Nie przestawiać pojazdów (chyba że trzeba ratować życie), zabezpieczyć miejsce, udzielić pomocy i wezwać Policję oraz Pogotowie',
            'Spisać oświadczenie i odjechać, bo nie doszło do śmierci uczestnika',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Skoro jest osoba ranna, zdarzenie jest wypadkiem drogowym (art. 44 ust. 2 PoRD). Pojazdów nie wolno przemieszczać przed przyjazdem Policji, chyba że jest to konieczne do ratowania życia lub zdrowia.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m21_s02',
        titlePl: 'Bezpieczeństwo własne ratownika i zabezpieczenie miejsca wypadku',
        bodyParagraphsPl: <String>[
          'Złota zasada ratownictwa według wytycznych ERC 2026 brzmi: „Martwy ratownik nikomu nie pomoże”. Zanim podejdziesz do rozbitego pojazdu, oceń zagrożenia (nadjeżdżający ruch, pożar, wyciek paliwa, zerwane przewody elektryczne, agresywny teren). Zatrzymaj własny pojazd w bezpiecznym miejscu (przed miejscem wypadku, aby stanowił tarczę ochronną), włącz światła awaryjne i załóż kamizelkę odblaskową jeszcze przed wyjściem z samochodu.',
          'Kolejnym krokiem jest prawidłowe ustawienie trójkąta ostrzegawczego zgodnie z art. 50 PoRD: na autostradzie i drodze ekspresowej dokładnie 100 m za pojazdem; poza obszarem zabudowanym na pozostałych drogach w odległości 30–50 m za pojazdem; w obszarze zabudowanym bezpośrednio za pojazdem lub na nim na wysokości nie większej niż 1 m. Poproś innego świadka o kierowanie ruchem lub dawanie sygnałów ostrożnościowych z bezpiecznego pobocza.',
          'Po podejściu do rozbitego pojazdu z zachowaniem ostrożności (zawsze zwracaj uwagę na nieodpalone poduszki powietrzne i napinacze pasów) zaciągnij hamulec ręczny (postojowy), wrzuć bieg lub tryb P oraz wyłącz zapłon i wyjmij kluczyk (w autach bezkluczykowych wyłącz przycisk Start/Stop i odsuń kluczyk poza strefę kabiny). Jeśli to bezpieczne i masz dostęp, możesz odłączyć klemę minusową akumulatora 12 V; w autach elektrycznych (EV) nigdy nie przecinaj pomarańczowych przewodów wysokiego napięcia.',
        ],
        keyRuleHighlightPl:
          'Kolejność bezpieczeństwa: 1. Własne auto z awaryjnymi przed miejscem wypadku → 2. Kamizelka odblaskowa → 3. Trójkąt ostrzegawczy (100 m / 30–50 m / do 1 m) → 4. W rozbitym aucie zaciągnij ręczny i wyłącz zapłon.',
        relatedSignCodes: <String>['D-9', 'D-7', 'A-30'],
        wordTrapWarningPl:
            'Na egzaminie WORD pamiętaj o dokładnych odległościach trójkąta: na autostradzie i drodze ekspresowej jest to ZAWSZE 100 m (a nie 50 m czy 150 m!), a poza obszarem zabudowanym 30–50 m.',
        legalBasisPl:
            'Art. 44 ust. 2 oraz Art. 50 ust. 1–2 Prawa o ruchu drogowym; Wytyczne ERC 2026 (rozdział Bezpieczeństwo miejsca zdarzenia)',
        mnemonicTipPl:
            'Pamiętaj o sekwencji „K-A-T-Z”: Kamizelka, Awaryjne, Trójkąt, Zapłon (wyłączony) + zaciągnięty ręczny w wraku.',
        practicalExamplePl:
            'Widzisz wypadek na drodze ekspresowej S7. Zatrzymujesz się 20 metrów przed wrakiem na pasie awaryjnym, skręcasz koła w stronę barierek, włączasz awaryjne, zakładasz kamizelkę w kabinie i idziesz poboczem za barierką ustawić trójkąt na 100. metrze.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Autostrada (D-9) i droga ekspresowa (D-7): trójkąt 100 m za pojazdem',
            rightLabelPl: 'Błąd: ustawienie trójkąta tuż za autem na pasie awaryjnym drogi ekspresowej',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Poza obszarem zabudowanym: trójkąt 30–50 m • Obszar zabudowany: za autem lub na nim (<= 1 m)',
            rightLabelPl: 'Błąd: wyjście z auta na jezdnię po zmroku bez kamizelki odblaskowej',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Rozbity pojazd: zaciągnięty hamulec ręczny + wyłączony zapłon',
            rightLabelPl: 'Błąd: zostawienie włączonego silnika (ryzyko pożaru rozlanego paliwa) lub auta na luzie',
          ),
        ],
        visualDiagramId: 'breakdown_triangle_distances',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakiej odległości za miejscem wypadku na drodze ekspresowej należy ustawić ostrzegawczy trójkąt odblaskowy?',
          optionsPl: <String>[
            '30–50 metrów',
            '100 metrów',
            'Bezpośrednio za pojazdem (do 1 metra)',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 50 PoRD na autostradzie i drodze ekspresowej trójkąt ostrzegawczy ustawia się w odległości 100 m za pojazdem.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m21_s03',
        titlePl: 'Skuteczne wezwanie pomocy pod 112 / 999 — 5 kluczowych informacji',
        bodyParagraphsPl: <String>[
          'W Polsce numerem alarmowym integrującym wszystkie służby jest 112, a bezpośrednim numerem do Państwowego Ratownictwa Medycznego jest 999. Jeśli w pobliżu są inni świadkowie, wskaż konkretną osobę (np. „Pan w czerwonej kurtce, proszę zadzwonić pod 112 i powiedzieć, że mamy nieprzytomnego nieoddychającego, i wrócić z potwierdzeniem”) — rozproszona odpowiedzialność w tłumie często prowadzi do tego, że nikt nie dzwoni.',
          'Rozmowa z dyspozytorem musi być krótka, konkretna i oparta na 5 kluczowych informacjach: (1) GDZIE doszło do zdarzenia (miejscowość, ulica/nr drogi, kilometr ze słupka pikietażowego na autostradzie lub charakterystyczny punkt, kierunek jazdy), (2) CO się stało (zderzenie czołowe, potrącenie pieszego, dachowanie, czy występuje pożar lub wyciek paliwa), (3) ILU jest poszkodowanych, (4) W JAKIM są stanie (czy są przytomni, czy oddychają, czy są zakleszczeni, czy występują masywne krwotoki), (5) TWOJE dane (imię, nazwisko i numer telefonu, z którego dzwonisz).',
          'Najważniejsza zasada komunikacji z dyspozytorem: NIGDY nie rozłączaj się pierwszy! Dyspozytor może potrzebować doprecyzowania lokalizacji lub może prowadzić Cię przez tzw. resuscytację wspomaganą przez dyspozytora (DA-CPR), dyktując rytm uciśnięć przez tryb głośnomówiący telefonu.',
        ],
        keyRuleHighlightPl:
          '5 informacji pod 112/999: 1. Gdzie? 2. Co się stało? 3. Ilu poszkodowanych? 4. W jakim są stanie? 5. Twoje dane i numer — i NIGDY nie rozłączaj się pierwszy!',
        relatedSignCodes: <String>['D-42', 'D-9'],
        wordTrapWarningPl:
            'Jeśli jesteś sam i poszkodowany dorosły nie oddycha, najpierw wzywasz pomoc pod 112/999 (najlepiej w trybie głośnomówiącym podczas rozpoczynania uciśnięć), aby zespół ratownictwa i AED były już w drodze.',
        legalBasisPl:
            'Ustawa o systemie powiadamiania ratunkowego (nr 112) oraz Wytyczne ERC 2026 (Łańcuch przeżycia: wczesne rozpoznanie i wezwanie pomocy)',
        mnemonicTipPl:
            'Pięć palców dłoni: 1. Gdzie, 2. Co, 3. Ilu, 4. Stan, 5. Kto dzwoni + złota zasada: „Dyspozytor odkłada słuchawkę pierwszy”.',
        practicalExamplePl:
            'Na drodze krajowej nr 7 odczytujesz biało-czerwony słupek kilometrowy przy jezdni (np. „DK7, kilometr 342, pas w kierunku Krakowa”). Podajesz to dyspozytorowi jako pierwszą informację, włączasz tryb głośnomówiący i kładziesz telefon przy głowie poszkodowanego.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Wskazanie konkretnej osoby z tłumu do telefonu pod 112 + tryb głośnomówiący',
            rightLabelPl: 'Błąd: rzucenie w powietrze „Niech ktoś zadzwoni!” (nikt nie czuje się wyznaczony)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Podanie pikietażu (nr drogi, km, kierunek) i stanu oddechu poszkodowanych',
            rightLabelPl: 'Błąd: krzyk „Przyjedźcie szybko, był wypadek!” i rozłączenie się bez podania miejsca',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Która zasada obowiązuje podczas rozmowy telefonicznej z dyspozytorem numeru alarmowego 112 lub 999?',
          optionsPl: <String>[
            'Po podaniu miejsca zdarzenia należy jak najszybciej samemu się rozłączyć, aby nie blokować linii',
            'Nigdy nie rozłączaj się pierwszy — poczekaj, aż dyspozytor potwierdzi przyjęcie zgłoszenia i zakończy rozmowę',
            'Nie wolno podawać swojego imienia i nazwiska ze względu na RODO',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Nigdy nie rozłączaj się pierwszy — dyspozytor może dopytać o szczegóły dojazdu lub instruować Cię w trybie głośnomówiącym, jak prowadzić RKO.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m21_s04',
        titlePl: 'Ocena przytomności i oddechu (max 10 sekund) — Wzrok, Słuch, Czucie',
        bodyParagraphsPl: <String>[
          'Po zapewnieniu bezpieczeństwa podchodzisz do poszkodowanego i oceniasz przytomność: głośno pytasz „Halo, czy wszystko w porządku? Czy mnie Pan/Pani słyszy?” oraz delikatnie potrząsasz za oba barki. Jeśli poszkodowany nie reaguje, głośno wołasz o pomoc do osób w pobliżu i przystępujesz do oceny oddechu.',
          'Aby ocenić oddech prawidłowo, ułóż poszkodowanego na plecach (jeśli to konieczne i bezpieczne) i udrożnij drogi oddechowe metodą czoło–żuchwa: jedną dłoń połóż na czole poszkodowanego, a dwoma palcami drugiej ręki (wskazującym i środkowym) unieś żuchwę do góry, delikatnie odchylając głowę do tyłu (uwalnia to zapadnięty język zamykający gardło).',
          'Następnie pochyl się nad twarzą poszkodowanego i przez MAKSYMALNIE 10 SEKUND oceniaj oddech wszystkimi trzema zmysłami jednocześnie (zasada Wzrok–Słuch–Czucie): WZROKIEM obserwujesz unoszenie i opadanie klatki piersiowej, SŁUCHEM nasłuchujesz szmeru wydychanego powietrza przy ustach, a CZUCIEM wyczuwasz powiew ciepłego powietrza na swoim policzku. W ciągu 10 sekund musisz stwierdzić co najmniej 2 prawidłowe, miarowe oddechy. Uwaga na oddech agonalny (pojedyncze, powolne, głośne westchnienia lub „łapanie powietrza jak ryba”) — występuje u ok. 40% osób w pierwszych minutach nagłego zatrzymania krążenia i oznacza BRAK prawidłowego oddechu: natychmiast rozpocznij RKO!',
        ],
        keyRuleHighlightPl:
          'Udrożnij drogi oddechowe (ręka na czole, 2 palce pod żuchwą) i oceniaj oddech przez MAX 10 SEKUND (Wzrok, Słuch, Czucie), szukając min. 2 prawidłowych oddechów. Oddech agonalny = BRAK oddechu → rozpocznij RKO!',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Najczęstsza pułapka egzaminacyjna ERC: poszkodowany nie reaguje i wydaje pojedyncze, charczące westchnienia raz na kilkanaście sekund (oddech agonalny). NIE wolno kłaść go w pozycji bocznej! To objaw zatrzymania krążenia — traktujesz to jako brak oddechu i od razu zaczynasz RKO!',
        legalBasisPl:
            'Wytyczne Europejskiej Rady Resuscytacji (ERC 2026) — Podstawowe zabiegi resuscytacyjne (BLS)',
        mnemonicTipPl:
            '„10 sekund, 3 zmysły, min. 2 oddechy”: Wzrok (klatka), Słuch (szmer), Czucie (policzek). Jedno westchnienie w 10 s to nie oddech!',
        practicalExamplePl:
            'Kierowca leży na asfalcie obok auta, nie reaguje na głos i potrząsanie za barki. Odchylasz mu głowę za czoło i żuchwę, liczysz głośno do 10 s — klatka unosi się raz z dziwnym chrapnięciem, potem cisza. Rozpoznajesz oddech agonalny, wzywasz 112 i natychmiast zaczynasz uciśnięcia klatki.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Prawidłowy oddech: min. 2 równe, spokojne oddechy w ciągu 10 sekund',
            rightLabelPl: 'Oddech agonalny: pojedyncze, nieregularne westchnienia lub cisza = BRAK oddechu',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Udrożnienie dróg oddechowych: ręka na czole + 2 palce pod częścią kostną żuchwy',
            rightLabelPl: 'Błąd: ocenianie oddechu bez odchylenia głowy (zapadnięty język blokuje oddech)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Podczas 10-sekundowej oceny oddechu u nieprzytomnego dorosłego słyszysz tylko jedno pojedyncze, głośne westchnienie (oddech agonalny). Co robisz?',
          optionsPl: <String>[
            'Układam poszkodowanego w pozycji bezpiecznej bocznej, ponieważ oddycha',
            'Traktuję to jako brak prawidłowego oddechu, wzywam 112/AED i natychmiast rozpoczynam RKO (30:2)',
            'Czekam kolejną minutę, aby sprawdzić, czy oddech przyspieszy',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Pojedyncze westchnienia (oddech agonalny) świadczą o nagłym zatrzymaniu krążenia. Zgodnie z wytycznymi ERC traktujemy je jako brak oddechu i natychmiast podejmujemy RKO.',
        ),
        minimumReadSeconds: 55,
      ),
      OskLessonSlide(
        id: 'osk_m21_s05',
        titlePl: 'Algorytm RKO u osoby dorosłej (30 : 2, 100–120/min, 5–6 cm)',
        bodyParagraphsPl: <String>[
          'Gdy nieprzytomny dorosły nie oddycha prawidłowo, natychmiast przystępujesz do resuscytacji krążeniowo-oddechowej (RKO). Poszkodowany musi leżeć na twardym, równym podłożu (na wznak). Klękasz z boku klatki piersiowej, kładziesz nadgarstek jednej dłoni na samym środku klatki piersiowej (dolna połowa mostka), drugą dłoń kładziesz na wierzchu i splatasz palce, odrywając je od żeber.',
          'Wykonujesz 30 uciśnięć klatki piersiowej z wyprostowanymi łokciami i barkami ustawionymi pionowo nad mostkiem (uciskasz ciężarem własnego tułowia, nie siłą samych rąk). Parametry ERC 2026 dla dorosłego to: tempo 100–120 uciśnięć na minutę oraz głębokość 5–6 cm (nie głębiej niż 6 cm). Po każdym uciśnięciu musisz zapewnić pełną relaksację (powrót) klatki piersiowej, ale nie odrywaj rąk od mostka.',
          'Po 30 uciśnięciach ponownie udrażniasz drogi oddechowe (czoło–żuchwa), zaciskasz skrzydełka nosa palcami ręki na czole i wykonujesz 2 wdechy ratownicze (każdy trwający ok. 1 sekundy, obserwując uniesienie się klatki piersiowej — łączna przerwa na 2 wdechy nie powinna przekraczać 10 sekund). Ważne: jeśli nie masz maseczki ochronnej, poszkodowany ma masywny krwotok z ust lub nie potrafisz albo nie chcesz wykonywać wdechów ratowniczych — NIE przerywaj pomocy, tylko prowadź ciągłe uciśnięcia klatki piersiowej bez przerw w tempie 100–120/min (Hands-Only CPR)!',
        ],
        keyRuleHighlightPl:
          'RKO dorosły: 30 uciśnięć (środek klatki, wyprostowane łokcie, głębokość 5–6 cm, tempo 100–120/min, pełna relaksacja) : 2 wdechy. Brak chęci/możliwości wdechów = ciągłe uciśnięcia klatki bez przerw!',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'W RKO u osoby dorosłej nie sprawdzamy tętna na tętnicy szyjnej (laik często wyczuwa własne tętno lub traci cenny czas) i nie przerywamy uciśnięć do przyjazdu karetki, użycia AED albo wyraźnych oznak powrotu funkcji życiowych.',
        legalBasisPl:
            'Wytyczne Europejskiej Rady Resuscytacji (ERC 2026) — Algorytm BLS u dorosłych',
        mnemonicTipPl:
            'Rytm 100–120/min to tempo przeboju „Stayin’ Alive” Bee Gees (prawie 2 uciśnięcia na sekundę). Głębokość 5–6 cm = mniej więcej wysokość pudełka zapałek.',
        practicalExamplePl:
            'Podczas wypadku poszkodowany ma uraz żuchwy i krew w ustach. Nie wykonujesz wdechów usta–usta — zakładasz rękawiczki i prowadzisz nieprzerwanie same uciśnięcia środka klatki piersiowej w tempie 100–120/min aż do przyjazdu zespołu ratownictwa.',
        visualDiagramId: 'first_aid_erc_2026_chain',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Stosunek uciśnięć do wdechów u dorosłego: 30 : 2',
            rightLabelPl: 'Jeśli nie możesz/nie chcesz robić wdechów: ciągłe uciśnięcia klatki bez przerw',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Głębokość 5–6 cm • Tempo 100–120/min • Pełna relaksacja klatki',
            rightLabelPl: 'Błąd: uginanie łokci, zbyt płytkie uciskanie lub opieranie się ciężarem na klatce',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jakie są prawidłowe parametry uciśnięć klatki piersiowej podczas RKO u osoby dorosłej według wytycznych ERC?',
          optionsPl: <String>[
            'Głębokość 2–3 cm, tempo 60–80/min, stosunek 15:2',
            'Głębokość 5–6 cm, tempo 100–120/min, stosunek 30:2 z pełną relaksacją klatki',
            'Głębokość powyżej 8 cm, tempo 150/min, bez przerw na relaksację',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'U dorosłego uciskamy środek klatki piersiowej na głębokość 5–6 cm w tempie 100–120/min w stosunku 30 uciśnięć do 2 oddechów ratowniczych, pozwalając klatce na pełny powrót.',
        ),
        minimumReadSeconds: 55,
      ),
      OskLessonSlide(
        id: 'osk_m21_s06',
        titlePl: 'Defibrylator AED — jak używać w 4 prostych krokach',
        bodyParagraphsPl: <String>[
          'Automatyczny Defibrylator Zewnętrzny (AED) to urządzenie ratujące życie przy migotaniu komór — może go użyć każdy świadek zdarzenia bez wykształcenia medycznego, ponieważ aparat sam analizuje rytm serca i nigdy nie wyzwoli wstrząsu u osoby, która go nie potrzebuje. AED znajdziesz m.in. na stacjach paliw, MOP-ach przy autostradach, dworcach, w galeriach i szkołach.',
          'Obsługa AED zamyka się w 4 prostych krokach: KROK 1: Włącz AED (przyciskiem ON lub otwierając pokrywę) — natychmiast zacznie wydawać wyraźne komendy głosowe po polsku i pokazywać rysunki. KROK 2: Odsłoń i osusz klatkę piersiową poszkodowanego (w razie potrzeby zetrzyj wodę/pot ręcznikiem, nie naklejaj elektrody bezpośrednio na mokrą skórę ani plaster z lekiem). Przyklej dwie samoprzylepne elektrody dokładnie według rysunków: jedną pod prawym obojczykiem (po prawej stronie mostka), a drugą na lewym boku klatki piersiowej poniżej pachy.',
          'KROK 3: Podczas gdy AED mówi „Analiza rytmu serca, nie dotykać pacjenta” oraz przed naciśnięciem migającego przycisku wyładowania (lub przed automatycznym wstrząsem), głośno krzyknij „Wszyscy odsunąć się!” i upewnij się wzrokiem, że NIKT nie dotyka poszkodowanego ani metalowych elementów stykających się z nim. KROK 4: Natychmiast po wyładowaniu (albo komunikacie „Wyładowanie niezalecane”) NIE trać ani sekundy i wróć do RKO 30:2 — elektrody pozostają przyklejone na klatce, a AED co 2 minuty samo ponowi analizę.',
        ],
        keyRuleHighlightPl:
          'AED w 4 krokach: 1. Włącz AED (mówi po polsku!) → 2. Przyklej elektrody na gołą, suchą klatkę (prawy obojczyk + lewy bok pod pachą) → 3. Odsuń wszystkich przy analizie i wyładowaniu → 4. Natychmiast wróć do RKO 30:2!',
        relatedSignCodes: <String>['D-21'],
        wordTrapWarningPl:
            'Po wyładowaniu AED nie sprawdzaj od razu oddechu i nie odklejaj elektrod! Zgodnie z ERC natychmiast wznawiasz uciśnięcia klatki (RKO 30:2), słuchając kolejnych poleceń defibrylatora.',
        legalBasisPl:
            'Wytyczne Europejskiej Rady Resuscytacji (ERC 2026) — Wczesna defibrylacja AED',
        mnemonicTipPl:
            'Elektrody przyklejasz „na skos serca”: Prawy Obojczyk (góra) ↔ Lewa Pacha (dół). Włączasz urządzenie jako pierwsze i słuchasz jego głosu.',
        practicalExamplePl:
            'Na MOP-ie przy autostradzie A2 jeden świadek uciska klatkę, a drugi przynosi AED. Pierwszy nie przerywa RKO, dopóki drugi nie włączy AED, nie osuszy klatki i nie przyklei elektrod — przerywamy dotyk dopiero na komendę „Nie dotykać pacjenta”.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Elektrody na gołą, suchą skórę: pod prawym obojczykiem i na lewym boku pod pachą',
            rightLabelPl: 'Błąd: klejenie elektrod na ubranie lub na mokrą klatkę piersiową',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Podczas analizy i wyładowania: absolutny zakaz dotykania poszkodowanego',
            rightLabelPl: 'Błąd: trzymanie rąk na klatce w trakcie analizy rytmu (zakłóca odczyt AED)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Po wyładowaniu: natychmiastowy powrót do RKO 30:2',
            rightLabelPl: 'Błąd: wyłączenie AED lub odklejenie elektrod po pierwszym wstrząsie',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co należy zrobić natychmiast po tym, jak defibrylator AED wykona wyładowanie elektryczne?',
          optionsPl: <String>[
            'Odkleić elektrody i ułożyć poszkodowanego w pozycji bezpiecznej',
            'Natychmiast wznowić RKO (30 uciśnięć : 2 wdechy), pozostawiając elektrody na klatce',
            'Odczekać 2 minuty bez dotykania poszkodowanego, aż serce samo podejmie pracę',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Natychmiast po wyładowaniu należy bez zwłoki kontynuować RKO (30:2) przez kolejne 2 minuty do następnej analizy AED.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m21_s07',
        titlePl: 'RKO u dziecka i niemowlęcia — kluczowa różnica na egzaminie!',
        bodyParagraphsPl: <String>[
          'U osób dorosłych przyczyną nagłego zatrzymania krążenia są najczęściej problemy sercowe. U dzieci (od 1. roku życia do pokwitania) oraz niemowląt (do 1. roku życia) zatrzymanie krążenia jest niemal zawsze wtórne — jego główną przyczyną jest NIEDOTLENIENIE (np. zachłyśnięcie, zakrztuszenie, podtopienie, uraz). Dlatego algorytm pediatryczny ma jedną krytyczną różnicę na samym początku.',
          'Jeśli nieprzytomne dziecko lub niemowlę nie oddycha prawidłowo, resuscytację ZAWSZE rozpoczynasz od 5 WSTĘPNYCH ODDECHÓW RATOWNICZYCH (każdy po ok. 1 sekundzie, u niemowlęcia obejmując swoimi ustami jednocześnie usta i nos dziecka!). Dopiero po tych 5 oddechach, jeśli nie ma oznak życia, przechodzisz do uciśnięć klatki piersiowej i wdechów w stosunku 30 : 2 (dla osób przeszkolonych w pediatrycznym BLS lub zespołów dwuosobowych obowiązuje stosunek 15 : 2).',
          'Technika uciśnięć zależy od wieku: u niemowlęcia (do 1 roku) uciskasz środek klatki piersiowej DWOMA PALCAMI jednej ręki (lub dwoma kciukami, obejmując klatkę dłońmi), a u starszego dziecka jedną ręką (lub dwiema u większego dziecka). Głębokość uciśnięć zawsze wynosi 1/3 wysokości (wymiaru przednio-tylnego) klatki piersiowej (ok. 4 cm u niemowlęcia i ok. 5 cm u dziecka) w tempie 100–120/min. Jeśli jesteś sam z dzieckiem i nie masz telefonu pod ręką, prowadź RKO przez 1 minutę, zanim pójdziesz wezwać pomoc (chyba że zadzwonisz w trybie głośnomówiącym od razu).',
        ],
        keyRuleHighlightPl:
          'KLUCZOWA RÓŻNICA NA EGZAMINIE: RKO dziecka i niemowlęcia zaczynasz od 5 oddechów ratowniczych (bo przyczyną jest niedotlenienie!), potem 30:2 (lub 15:2 dla przeszkolonych). U niemowlęcia uciskasz 2 palcami na głębokość 1/3 klatki!',
        relatedSignCodes: <String>['A-17'],
        wordTrapWarningPl:
            'Częsty błąd kursantów na egzaminie: zaznaczanie „30 uciśnięć na start” również dla dziecka/niemowlęcia. Zapamiętaj raz na zawsze: DOROSŁY = start 30 uciśnięć; DZIECKO / NIEMOWLĘ = start 5 oddechów ratowniczych!',
        legalBasisPl:
            'Wytyczne Europejskiej Rady Resuscytacji (ERC 2026) — Pediatryczne podstawowe zabiegi resuscytacyjne (PBLS)',
        mnemonicTipPl:
            '„Dziecko = 5 na start (bo brak tlenu), 1/3 głębokości, 2 palce u niemowlaka”.',
        practicalExamplePl:
            'Po wyciągnięciu nieprzytomnego, nieoddychającego 8-miesięcznego niemowlęcia z fotelika samochodowego kładziesz je na twardym podłożu, delikatnie odchylasz główkę do pozycji neutralnej i wykonujesz 5 spokojnych oddechów obejmując usta i nos, a następnie uciskasz 2 palcami na głębokość 1/3 klatki.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Dorosły: start od 30 uciśnięć klatki piersiowej (głębokość 5–6 cm, dwie dłonie)',
            rightLabelPl: 'Dziecko / Niemowlę: start od 5 oddechów ratowniczych (przyczyna: niedotlenienie!)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Niemowlę (< 1 roku): 2 palce (lub 2 kciuki), głębokość 1/3 klatki (ok. 4 cm)',
            rightLabelPl: 'Dziecko (> 1 roku): 1 lub 2 ręce, głębokość 1/3 klatki (ok. 5 cm), 30:2 lub 15:2',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Od czego należy rozpocząć resuscytację krążeniowo-oddechową u nieprzytomnego i nieoddychającego dziecka lub niemowlęcia?',
          optionsPl: <String>[
            'Od 30 uciśnięć klatki piersiowej obiema rękami',
            'Od 5 wstępnych oddechów ratowniczych, a następnie naprzemiennych uciśnięć (na głębokość 1/3 klatki) i oddechów',
            'Od ułożenia w pozycji bezpiecznej i czekania 5 minut',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'U dzieci i niemowląt zatrzymanie krążenia wynika najczęściej z niedotlenienia, dlatego według wytycznych ERC RKO zaczynamy od 5 oddechów ratowniczych.',
        ),
        minimumReadSeconds: 55,
      ),
      OskLessonSlide(
        id: 'osk_m21_s08',
        titlePl: 'Pozycja bezpieczna ustalona (boczna)',
        bodyParagraphsPl: <String>[
          'Pozycję bezpieczną ustaloną (boczną) stosujemy WYŁĄCZNIE wtedy, gdy poszkodowany jest NIEPRZYTOMNY, ale PRAWIDŁOWO i miarowo ODDYCHA. Jeśli poszkodowany nie oddycha lub ma jedynie pojedyncze westchnienia (oddech agonalny), pozycja boczna jest błędem zagrażającym życiu — wtedy natychmiast wykonujesz RKO na plecach.',
          'Głównym celem pozycji bezpiecznej jest ochrona drożności dróg oddechowych: u nieprzytomnego leżącego na plecach zwiotczały język zapada się na tylną ścianę gardła, a ślina, krew lub treść żołądkowa mogą doprowadzić do śmiertelnego zachłyśnięcia. Ułożenie na boku z lekko odchyloną głową skierowaną ku podłożu pozwala na swobodny odpływ płynów z jamy ustnej.',
          'Jak ją wykonać poprawnie: zdejmij okulary i wyjmij twarde przedmioty z kieszeni poszkodowanego; bliższą rękę zegnij pod kątem prostym w łokciu dłonią do góry; dalszą rękę przełóż grzbietem dłoni pod przeciwległy policzek i przytrzymaj; zegnij dalszą nogę w kolanie i pociągnij za kolano, obracając poszkodowanego na bok w swoją stronę. Odchyl lekko głowę do tyłu, aby drogi oddechowe były drożne, i KONTROLUJ ODDECH CO 1 MINUTĘ aż do przyjazdu karetki! Jeśli istnieje poważne podejrzenie urazu kręgosłupa, obracamy poszkodowanego na bok tylko wtedy, gdy wymiotuje lub krwawi z ust i grozi mu uduszenie (najlepiej w kilka osób, utrzymując oś głowa–szyja–tułów).',
        ],
        keyRuleHighlightPl:
          'Pozycja bezpieczna (boczna): TYLKO gdy poszkodowany jest NIEPRZYTOMNY, ale PRAWIDŁOWO ODDYCHA! Chroni przed zapadaniem języka i zachłyśnięciem — sprawdzaj oddech co 1 minutę!',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Nigdy nie układaj w pozycji bezpiecznej osoby z oddechem agonalnym ani osoby przytomnej. Po ułożeniu na boku nie zostawiaj poszkodowanego samego — co minutę sprawdzaj, czy nadal prawidłowo oddycha!',
        legalBasisPl:
            'Wytyczne Europejskiej Rady Resuscytacji (ERC 2026) — Postępowanie z nieprzytomnym oddychającym',
        mnemonicTipPl:
            '„Nieprzytomny + Oddycha = Bok + Kontrola co 60 sekund”.',
        practicalExamplePl:
            'Kierowca wyszedł z kolizji, ale zemdlał na poboczu — nie reaguje na głos, jednak w ciągu 10 sekund wyczuwasz na policzku 3 równe, spokojne oddechy. Układasz go w pozycji bezpiecznej bocznej, okrywasz folią NRC i co minutę pochylasz się, by sprawdzić oddech.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Nieprzytomny + prawidłowy oddech: pozycja bezpieczna boczna + kontrola co 1 min',
            rightLabelPl: 'Nieprzytomny + brak oddechu (lub agonalny): na plecy i natychmiastowe RKO!',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Głowa w pozycji bocznej lekko odchylona w dół — płyny wypływają na zewnątrz',
            rightLabelPl: 'Błąd: głowa zwinięta do klatki piersiowej (zatyka drogi oddechowe)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy należy ułożyć poszkodowanego w pozycji bezpiecznej ustalonej (bocznej)?',
          optionsPl: <String>[
            'Zawsze u każdego nieprzytomnego, nawet jeśli nie oddycha',
            'Tylko wtedy, gdy poszkodowany jest nieprzytomny, ale prawidłowo oddycha (i sprawdzamy oddech co 1 minutę)',
            'Wyłącznie wtedy, gdy poszkodowany jest przytomny i skarży się na ból głowy',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Pozycja bezpieczna boczna służy ochronie dróg oddechowych u osoby nieprzytomnej, która prawidłowo oddycha. Oddech należy w niej kontrolować co minutę.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m21_s09',
        titlePl: 'Ewakuacja z pojazdu — Chwyt Rauteka',
        bodyParagraphsPl: <String>[
          'Zasadą naczelną w ratownictwie drogowym jest NIEwyciąganie poszkodowanego z pojazdu bez wyraźnej potrzeby — niekontrolowane przemieszczenie może pogłębić ukryty uraz kręgosłupa lub miednicy. Jeśli poszkodowany jest przytomny lub nieprzytomny, ale oddycha, a w aucie nie ma zagrożenia, stabilizuj mu głowę i czekaj na straż pożarną oraz zespół ratownictwa medycznego.',
          'Kiedy WOLNO (a wręcz trzeba) ewakuować poszkodowanego z pojazdu? TYLKO w sytuacji bezpośredniego zagrożenia życia: (1) pożar lub silne zadymienie auta, (2) pojazd tonie w wodzie lub osuwa się ze skarpy, (3) groźba wjechania innych pojazdów bez możliwości zabezpieczenia, (4) poszkodowany NIE oddycha i konieczne jest natychmiastowe rozpoczęcie RKO na twardym podłożu poza autem.',
          'Bezpieczną ewakuację w pojedynkę wykonujesz Chwytem Rauteka: najpierw upewnij się, że stopy poszkodowanego nie są zakleszczone między pedałami, i odepnij lub przetnij pas bezpieczeństwa. Obróć delikatnie poszkodowanego plecami do siebie (do otwartych drzwi), przełóż obie swoje ręce pod jego pachami do przodu, chwyć dłońmi za jego zgięte w łokciu przedramię (kciuki razem z pozostałymi palcami od góry, aby nie uciskać brzucha!), oprzyj jego głowę o swój bark dla stabilizacji i płynnie wysuń go z fotela na bezpieczną odległość od wraku.',
        ],
        keyRuleHighlightPl:
          'Ewakuacja z pojazdu (Chwyt Rauteka) TYLKO przy bezpośrednim zagrożeniu życia: pożar, woda/osunięcie lub brak oddechu wymagający RKO! Zawsze sprawdź nogi pod pedałami i odepnij pas przed wyciąganiem.',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Pułapka WORD: „Czy z rozbitego auta zawsze należy jak najszybciej wyciągnąć wszystkich poszkodowanych?” — NIE! Wyciągasz ich wyłącznie wtedy, gdy pozostanie w pojeździe grozi śmiercią (pożar, woda, konieczność RKO).',
        legalBasisPl:
            'Wytyczne ratownictwa drogowego i pierwszej pomocy przedmedycznej (ERC 2026)',
        mnemonicTipPl:
            '„3 powody na Rauteka”: Ogień, Woda, Brak oddechu (RKO). Chwytasz za przedramię pod pachami, nigdy za ubranie czy szyję!',
        practicalExamplePl:
            'Spod maski rozbitego samochodu wydobywa się gęsty dym i pojawiają się płomienie, a kierowca jest nieprzytomny. Sprawdzasz stopy przy pedałach, odpinasz pas, zakładasz ręce pod jego pachami na przedramię (Chwyt Rauteka) i odciągasz go 20 metrów od płonącego auta.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Pożar, woda, brak oddechu (RKO): natychmiastowa ewakuacja Chwytem Rauteka',
            rightLabelPl: 'Brak zagrożenia + poszkodowany oddycha: zostaw w aucie, stabilizuj głowę do przyjazdu służb',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Chwyt Rauteka: ręce pod pachami za zgięte przedramię poszkodowanego + głowa oparta o bark ratownika',
            rightLabelPl: 'Błąd: ciągnięcie za nogi, za głowę lub bez sprawdzenia, czy stopy nie utknęły pod pedałami',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W której sytuacji wolno ewakuować poszkodowanego z rozbitego samochodu za pomocą Chwytu Rauteka?',
          optionsPl: <String>[
            'Zawsze, u każdego poszkodowanego zaraz po kolizji, aby usiadł na krawężniku',
            'Wyłącznie w sytuacji bezpośredniego zagrożenia życia (np. pożar, zatopienie, konieczność natychmiastowego RKO)',
            'Tylko wtedy, gdy przyjedzie laweta pomocy drogowej',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Bez bezpośredniego zagrożenia życia nie wyciągamy poszkodowanych z wraku ze względu na ryzyko urazu kręgosłupa. Wyjątkiem jest pożar, woda, groźba wybuchu lub konieczność wykonania RKO.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m21_s10',
        titlePl: 'Motocyklista po wypadku — zdejmowanie kasku',
        bodyParagraphsPl: <String>[
          'Postępowanie z motocyklistą po wypadku budzi na egzaminach najwięcej wątpliwości, tymczasem zasada jest bardzo klarowna. Jeśli motocyklista jest PRZYTOMNY albo jest nieprzytomny, ale PRAWIDŁOWO ODDYCHA — NIE ZDEJMUJ MU KASKU! Kask w takiej sytuacji stanowi naturalną ochronę i stabilizację głowy. Możesz jedynie ostrożnie rozsunąć lub podnieść szybkę (wizjer), aby ułatwić dopływ powietrza i komunikację.',
          'Kiedy MUSISZ zdjąć kask motocykliście? Wtedy, gdy poszkodowany jest nieprzytomny i NIE ODDYCHA (konieczne jest udrożnienie dróg oddechowych i RKO), gdy WYMIOTUJE, krztusi się lub ma silny krwotok z jamy ustnej grożący uduszeniem. Wówczas ratowanie życia i drożności dróg oddechowych ma absolutny priorytet.',
          'Zdejmowanie kasku najlepiej wykonać WE DWIE OSOBY, aby nie zginać ani nie skręcać kręgosłupa szyjnego: Osoba 1 klęka za głową motocyklisty i obiema dłońmi stabilizuje szyję i kask od dołu; Osoba 2 rozpina lub przecina pasek pod brodą, przejmuje stabilizację żuchwy i karku (wsuwając palce pod kask przy potylicy i żuchwie), a następnie Osoba 1 powoli zsuwa kask do tyłu, lekko rozchylając jego boki i uważając na nos (w kasku integralnym najpierw trzeba go lekko obrócić do tyłu, by minąć nos, a potem prosto zdjąć). Po zdjęciu kasku Osoba 2 cały czas utrzymuje głowę w osi kręgosłupa.',
        ],
        keyRuleHighlightPl:
          'Motocyklista: NIE zdejmuj kasku, jeśli jest przytomny lub oddycha (uchyl tylko szybkę!). ZDEJMIJ kask (we 2 osoby, stabilizując szyję!), jeśli nie oddycha, wymiotuje lub dusi się krwią!',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Na egzaminie WORD pamiętaj: samo rozbicie motocykla NIE jest powodem do natychmiastowego zdjęcia kasku! Zdejmujesz go wyłącznie przy braku oddechu (RKO) lub wymiotach/krwotoku zagrażającym uduszeniem.',
        legalBasisPl:
            'Wytyczne Europejskiej Rady Resuscytacji (ERC 2026) oraz procedury ratownictwa drogowego',
        mnemonicTipPl:
            '„Oddycha = kask zostaje (uchyl wizjer); Nie oddycha lub wymiotuje = kask schodzi w 2 osoby”.',
        practicalExamplePl:
            'Po zderzeniu z autem motocyklista leży na jezdni i nie reaguje. Podnosisz szybkę kasku, sprawdzasz oddech — brak oddechu. Wołasz drugiego kierowcę: jedna osoba trzyma stabilnie szyję i żuchwę od spodu, druga rozpina pasek i powoli zsuwa kask w osi ciała, po czym zaczynacie RKO.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Motocyklista przytomny lub nieprzytomny, ale oddychający: NIE zdejmuj kasku (otwórz wizjer)',
            rightLabelPl: 'Błąd: szarpanie kasku z głowy przytomnego motocyklisty na poboczu',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Motocyklista nie oddycha lub wymiotuje: ZDEJMIJ kask we dwie osoby ze stabilizacją szyi',
            rightLabelPl: 'Błąd: próba prowadzenia RKO lub czyszczenia ust przez zamknięty kask integralny',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy należy zdjąć kask motocykliście poszkodowanemu w wypadku drogowym?',
          optionsPl: <String>[
            'Zawsze natychmiast po wypadku, niezależnie od jego stanu',
            'Wyłącznie wtedy, gdy poszkodowany nie oddycha, wymiotuje lub ma krwotok zagrażający drożności dróg oddechowych — najlepiej we dwie osoby ze stabilizacją szyi',
            'Nigdy nie wolno zdejmować kasku aż do przyjazdu karetki, nawet gdy motocyklista nie oddycha',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Jeśli motocyklista jest przytomny lub oddycha, kask pozostawiamy. Zdejmujemy go we dwie osoby (stabilizując szyję) wtedy, gdy nie oddycha (RKO) lub wymiotuje/dusi się.',
        ),
        minimumReadSeconds: 50,
      ),
      OskLessonSlide(
        id: 'osk_m21_s11',
        titlePl: 'Masywne krwotoki, oparzenia, wstrząs i zadławienia',
        bodyParagraphsPl: <String>[
          'MASYWNY KRWOTOK: Włóż rękawiczki, połóż jałową gazę bezpośrednio na ranę i zastosuj silny, bezpośredni ucisk (w razie przesiąkania dokładaj kolejne warstwy gazy, nie zdejmując pierwszej!), a następnie załóż opatrunek uciskowy. Opaskę zaciskową (stazę) zakładamy wyłącznie na kończynę w krwotoku zagrażającym życiu, którego nie da się opanować uciskiem bezpośrednim — zapisz dokładną godzinę założenia.',
          'OPARZENIA I WSTRZĄS: Oparzone miejsce natychmiast chłodź czystą, chłodną lub letnią wodą przez ok. 15–20 minut (nigdy lodem ani śniegiem!), zdejmij biżuterię/zegarek przed narastaniem obrzęku, ale NIE zrywaj wtopionego ubrania, NIE przekłuwaj pęcherzy i NIE smaruj oparzeń maściami, masłem czy białkiem! W przypadku WSTRZĄSU (blada, zimna, spocona skóra, szybkie tętno, niepokój) ułóż poszkodowanego na wznak z nogami uniesionymi ok. 30 cm (o ile brak urazu kręgosłupa, miednicy lub nóg), chroń przed wychłodzeniem folią NRC i NIE podawaj nic do picia ani jedzenia.',
          'ZADŁAWIENIE (wg ERC 2026): Jeśli poszkodowany kaszle głośno i może mówić (niedrożność częściowa) — zachęcaj go wyłącznie do dalszego kaszlu i nie uderzaj w plecy. Jeśli nie może mówić, kaszleć ani nabrać powietrza (niedrożność całkowita): stań z boku, pochyl go mocno do przodu i wykonaj do 5 energicznych uderzeń nadgarstkiem między łopatki. Jeśli to nie pomoże, wykonaj do 5 uciśnięć nadbrzusza (chwyt Heimlicha — pięść nad pępkiem pod mostkiem, ruch do siebie i w górę; u kobiet w zaawansowanej ciąży i osób bardzo otyłych zamiast nadbrzusza wykonuj uciśnięcia środka klatki piersiowej). Cykl 5 uderzeń -> 5 uciśnięć powtarzasz do skutku lub utraty przytomności (wtedy zaczynasz RKO!).',
        ],
        keyRuleHighlightPl:
          'Krwotok: mocny ucisk bezpośredni (+ dokładaj gazy) • Oparzenie: chłodna woda 15–20 min (zero maści i lodu!) • Wstrząs: pozycja przeciwwstrząsowa + ciepło (bez picia!) • Ciężkie zadławienie: 5 uderzeń między łopatki → 5 uciśnięć nadbrzusza!',
        relatedSignCodes: <String>['A-30'],
        wordTrapWarningPl:
            'Uważaj na dwa klasyczne mity egzaminacyjne: 1) Przy łagodnym zadławieniu z efektywnym kaszlem NIE wolno klepać po plecach (może to przemieścić ciało obce głębiej) — zachęcaj do kaszlu! 2) Przy wstrząsie hipowolemicznym lub krwotoku poszkodowanemu NIE wolno podawać wody do picia!',
        legalBasisPl:
            'Wytyczne Europejskiej Rady Resuscytacji (ERC 2026) — Postępowanie w zadławieniu i urazach',
        mnemonicTipPl:
            'Zadławienie całkowite: „5 w plecy, 5 w brzuch” (między łopatki -> nadbrzusze). Oparzenie: „Woda tak, tłuszcz i lód nigdy”.',
        practicalExamplePl:
            'Pasażer krztusi się kawałkiem jabłka, łapie się za szyję i nie może wydobyć głosu. Pochylasz go do przodu, uderzasz 5 razy między łopatki; jabłko nie wypada, więc stajesz za nim, zaciskasz pięść nad pępkiem i wykonujesz energiczne uciśnięcia nadbrzusza — po trzecim uciśnięciu kawałek wypada.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zadławienie ciężkie (brak głosu/kaszlu): 5 uderzeń między łopatki → 5 uciśnięć nadbrzusza',
            rightLabelPl: 'Zadławienie lekkie (efektywny kaszel): zachęcaj wyłącznie do kaszlu!',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Oparzenie: chłodzenie wodą 15–20 min + jałowy, nieprzywierający opatrunek',
            rightLabelPl: 'Błąd: smarowanie maścią/tłuszczem, obkładanie lodem, przekłuwanie pęcherzy',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Krwotok: bezpośredni ucisk + dokładanie kolejnych warstw opatrunku',
            rightLabelPl: 'Błąd: zrywanie przesiąkniętego pierwszego opatrunku (zrywa tworzący się skrzep)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaka jest prawidłowa kolejność działań przy ciężkim zadławieniu u przytomnego dorosłego (nie może mówić ani kaszleć)?',
          optionsPl: <String>[
            'Natychmiast podać szklankę wody do popicia',
            'Wykonać do 5 uderzeń między łopatki, a w razie braku efektu do 5 uciśnięć nadbrzusza (naprzemiennie)',
            'Położyć poszkodowanego na plecach i rozpocząć 30 uciśnięć klatki piersiowej',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Przy ciężkiej niedrożności dróg oddechowych wykonujemy naprzemiennie 5 uderzeń między łopatki i 5 uciśnięć nadbrzusza aż do usunięcia ciała obcego lub utraty przytomności.',
        ),
        minimumReadSeconds: 60,
      ),
      OskLessonSlide(
        id: 'osk_m21_s12',
        titlePl: 'Co powinno znaleźć się w dobrej apteczce samochodowej',
        bodyParagraphsPl: <String>[
          'W Polsce posiadanie apteczki w zwykłym samochodzie osobowym jest gorąco zalecane (obowiązkowa jest m.in. w autobusach, taksówkach i pojazdach nauki jazdy), natomiast podczas wyjazdów zagranicznych (np. do Niemiec, Czech, Austrii czy na Słowację) jest ona bezwzględnie wymagana przez prawo (standard DIN 13164). Apteczkę przechowuj w łatwo dostępnym miejscu w kabinie lub przy wejściu do bagażnika — nigdy pod ciężkimi walizkami!',
          'Dobra, praktyczna apteczka samochodowa powinna zawierać przede wszystkim: (1) kilka par rękawiczek jednorazowych nitrylowych (ochrona własna przed krwią i zakażeniami), (2) maseczkę lub chustę z zastawką do bezpiecznego prowadzenia oddechów RKO, (3) folię termiczną NRC (ratunkową, srebrno-złotą) chroniącą przed wychłodzeniem (srebrną stroną do ciała) lub przegrzaniem (złotą stroną do ciała), (4) opatrunki jałowe różnej wielkości, bandaże dziane i elastyczne, chustę trójkątną do unieruchomienia kończyny, plastry z opatrunkiem i przylepiec, (5) bezpieczne nożyczki ratownicze z zaokrąglonymi końcami (do rozcięcia ubrania i pasów) oraz ampułki soli fizjologicznej do przemycia oczu/rany.',
          'Czego NIE wolno trzymać w apteczce samochodowej i czego nie podajemy poszkodowanym? W apteczce NIE powinno być żadnych leków (tabletek przeciwbólowych, kropli nasercowych itp.) — w nagrzanym latem lub przemarzniętym zimą aucie leki tracą właściwości, a podanie ich osobie po wypadku może wywołać wstrząs uczuleniowy lub utrudnić diagnozę w szpitalu. Unikaj też zwykłej waty i ligniny — ich włókna przyklejają się do otwartych ran.',
        ],
        keyRuleHighlightPl:
          'W dobrej apteczce: rękawiczki nitrylowe, maseczka do RKO, folia NRC srebrno-złota (srebrnym do ciała = grzeje!), jałowe opatrunki, bandaże, chusta trójkątna i nożyczki. BRAK leków i BRAK waty!',
        relatedSignCodes: <String>['D-21'],
        wordTrapWarningPl:
            'Pytanie z egzaminu WORD: czy w apteczce samochodowej powinny znajdować się leki przeciwbólowe lub woda utleniona/wata? NIE — pierwsza pomoc przedmedyczna nie obejmuje podawania leków, a waty nie wolno przykładać bezpośrednio do rany!',
        legalBasisPl:
            'Rozporządzenie w sprawie warunków technicznych pojazdów (wyposażenie taxi/nauki jazdy/autobusów) oraz norma DIN 13164',
        mnemonicTipPl:
            'Folia NRC: „Srebro grzeje w środku” (srebrną stroną do ciała poszkodowanego zatrzymujesz ciepło i chronisz przed wychłodzeniem/wstrząsem).',
        practicalExamplePl:
            'Kompletujesz wyposażenie przed pierwszym wyjazdem własnym autem: kupujesz apteczkę DIN 13164, dokładasz dwie pary mocniejszych rękawiczek nitrylowych w swoim rozmiarze oraz maseczkę RKO i kładziesz całość w kieszeni fotela pasażera.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Obowiązkowe w apteczce: rękawiczki, maseczka RKO, folia NRC, opatrunki jałowe, nożyczki',
            rightLabelPl: 'Zakazane / zbędne w apteczce: leki doustne, maści, zwykła wata i lignina',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Folia NRC srebrną stroną do ciała: zatrzymuje ciepło (ochrona przed wychłodzeniem)',
            rightLabelPl: 'Folia NRC złotą stroną do ciała (srebrną na zewnątrz): odbija promienie słoneczne',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który zestaw przedmiotów stanowi prawidłowe i kompletne wyposażenie apteczki samochodowej do udzielania pierwszej pomocy?',
          optionsPl: <String>[
            'Tabletki przeciwbólowe, wata opatrunkowa, spirytus salicylowy i syrop na kaszel',
            'Rękawiczki jednorazowe, maseczka do RKO, folia termiczna NRC, opatrunki jałowe, bandaże, chusta trójkątna i nożyczki (bez leków)',
            'Wyłącznie trójkąt ostrzegawczy i gaśnica samochodowa',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Apteczka samochodowa zawiera środki ochrony osobistej i opatrunkowe (rękawiczki, maseczka RKO, folia NRC, gazy jałowe, bandaże, nożyczki), natomiast nie przechowuje się w niej leków ani waty.',
        ),
        minimumReadSeconds: 45,
      ),
    ],
  );

  static const OskModule _module22 = OskModule(
    moduleNumber: 22,
    id: 'osk_module_22',
    titlePl: 'Dokumenty, badania (3-2-1), alkohol, punkty karne i egzamin WORD',
    subtitlePl:
        'Dokumenty w PL i za granicą, OC/AC/UFG, badania 3-2-1, progi 0,2‰ i 0,5‰, punkty 20/24, recydywa, art. 135 i egzamin WORD od kuchni',
    legalHoursCount: 2,
    block: OskModuleBlock.rescueAndLaw,
    relatedThematicCategoryIndices: <int>[16, 18],
    topicKeywordsPl: <String>[
      'dokumenty',
      'mObywatel',
      'CEPiK',
      'OC',
      'UFG',
      'badania techniczne',
      'alkohol',
      'punkty karne',
      'recydywa',
      'zatrzymanie prawa jazdy',
      'egzamin WORD',
      'odwołanie',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m22_s01',
        titlePl: 'Dokumenty kierowcy w Polsce vs za granicą (CEPiK i mObywatel)',
        bodyParagraphsPl: <String>[
          'Od 5 grudnia 2020 r. (oraz wcześniejszego zniesienia obowiązku wożenia dowodu rejestracyjnego i polisy OC w 2018 r.) w Polsce kierujący pojazdem zarejestrowanym w RP nie ma obowiązku posiadania przy sobie fizycznego blankietu prawa jazdy, dowodu rejestracyjnego ani potwierdzenia polisy OC. Podczas kontroli drogowej Policja weryfikuje uprawnienia do kierowania i dane pojazdu bezpośrednio w systemie CEPiK (Centralna Ewidencja Pojazdów i Kierowców), a sam kierowca może potwierdzić tożsamość i uprawnienia również w aplikacji mObywatel.',
          'Zasada „bez plastiku” kończy się dokładnie na granicy Rzeczypospolitej Polskiej. Wyjeżdżając samochodem za granicę (nawet do państw Unii Europejskiej i strefy Schengen, np. Niemiec, Czech czy Chorwacji), kierowca MUSI mieć przy sobie fizyczny dokument prawa jazdy (plastik), fizyczny dowód rejestracyjny pojazdu z ważnym wpisem badania technicznego oraz dokument potwierdzający zawarcie ubezpieczenia OC.',
          'Dodatkowo przed wyjazdem poza obszar Europejskiego Obszaru Gospodarczego i Szwajcarii należy sprawdzić, czy dane państwo honoruje polską polisę OC w ramach tzw. Zielonej Karty (System Zielonej Karty). W krajach spoza porozumienia o wzajemnym uznawaniu ubezpieczeń na podstawie tablic rejestracyjnych (np. Turcja, Albania, Maroko, Tunezja, Macedonia Północna) wymagany jest fizyczny certyfikat Zielonej Karty wydany przez ubezpieczyciela lub wykupienie lokalnego ubezpieczenia granicznego.',
        ],
        keyRuleHighlightPl:
            'W Polsce: brak obowiązku wożenia plastiku prawa jazdy, dowodu rejestracyjnego i OC (dane w CEPiK / mObywatel). Za granicą: ZAWSZE fizyczne prawo jazdy, dowód rejestracyjny i OC (oraz Zielona Karta w krajach spoza porozumienia)!',
        relatedSignCodes: <String>['D-42'],
        wordTrapWarningPl:
            'Pułapka WORD: mObywatel (mPrawo jazdy) działa WYŁĄCZNIE na terytorium Polski! W Niemczech, Czechach czy na Słowacji brak fizycznego plastiku prawa jazdy i dowodu rejestracyjnego traktowany jest jak jazda bez dokumentów i grozi wysokim mandatem.',
        legalBasisPl:
            'Art. 38 i art. 129b–129d ustawy Prawo o ruchu drogowym (CEPiK 2.0)',
        mnemonicTipPl:
            '„W kraju CEPiK i telefon, za granicą zawsze plastik i papier” — przed przekroczeniem granicy sprawdź portfel, schowek i ważność Zielonej Karty.',
        practicalExamplePl:
            'Jedziesz ze znajomymi na weekend do Pragi. Choć w Polsce od roku jeździsz wyłącznie z aplikacją mObywatel, przed wyjazdem do Czech zabierasz z domu plastikowe prawo jazdy, dowód rejestracyjny oraz wydruk polisy OC.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'W Polsce: dane sprawdzane w CEPiK, wystarcza aplikacja mObywatel / brak obowiązku wożenia plastiku',
            rightLabelPl: 'Za granicą: obowiązkowy fizyczny plastik prawa jazdy, dowód rejestracyjny i polisa OC',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Kraje UE / EOG + Wielka Brytania, Szwajcaria: wystarczy polska polisa OC (tablice PL)',
            rightLabelPl: 'Kraje spoza porozumienia (np. Turcja, Albania, Maroko): wymagana Zielona Karta',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy jadąc samochodem zarejestrowanym w Polsce na urlop do Niemiec lub Czech, wystarczy okazać dokumenty wyłącznie w aplikacji mObywatel?',
          optionsPl: <String>[
            'Tak, aplikacja mObywatel jest ważna w całej Unii Europejskiej',
            'Nie — za granicą kierowca ma obowiązek posiadać fizyczne prawo jazdy, fizyczny dowód rejestracyjny oraz polisę OC',
            'Tak, pod warunkiem posiadania ważnego paszportu',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zwolnienie z obowiązku posiadania przy sobie dokumentów oraz aplikacja mObywatel obowiązują wyłącznie na terytorium Polski. Za granicą wymagane są fizyczne dokumenty.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m22_s02',
        titlePl: 'Obowiązkowe ubezpieczenie OC posiadacza pojazdu mechanicznego',
        bodyParagraphsPl: <String>[
          'Każdy posiadacz pojazdu mechanicznego zarejestrowanego w Polsce ma ustawowy obowiązek zawarcia umowy ubezpieczenia odpowiedzialności cywilnej (OC) — najpóźniej w dniu rejestracji pojazdu, a w przypadku pojazdu kupionego z polisą zbywcy musi zadbać o jej ciągłość. Polisa OC chroni poszkodowanych: jeżeli spowodujesz kolizję lub wypadek, Twój ubezpieczyciel wypłaci odszkodowanie za szkody na osobach i mieniu wyrządzone innym uczestnikom ruchu.',
          'Ubezpieczenie OC nie naprawia Twojego własnego samochodu, jeśli to Ty jesteś sprawcą zdarzenia! Od ochrony własnego pojazdu (np. po zderzeniu z winy kierowcy, kradzieży, gradobiciu czy wandalizmie) służy dobrowolne ubezpieczenie Autocasco (AC). Z kolei dobrowolne ubezpieczenie NNW (Następstw Nieszczęśliwych Wypadków) zapewnia wypłatę świadczenia w razie trwałego uszczerbku na zdrowiu lub śmierci kierowcy i pasażerów ubezpieczonego auta.',
          'Brak ciągłości obowiązkowego OC — nawet przez jeden dzień (np. przy nieopłaceniu kolejnej polisy po wygaśnięciu umowy z poprzednim właścicielem, która NIE przedłuża się automatycznie!) — skutkuje drakońskimi karami nakładanymi przez Ubezpieczeniowy Fundusz Gwarancyjny (UFG). Wysokość opłaty karnej dla samochodu osobowego zależy od płacy minimalnej i rośnie wraz z długością przerwy: do 3 dni (40% pełnej opłaty), od 4 do 14 dni (100%) oraz powyżej 14 dni (200% płacy minimalnej — w 2026 r. to blisko 10 000 zł!).',
        ],
        keyRuleHighlightPl:
            'OC jest obowiązkowe (pokrywa szkody wyrządzone INNYM). AC (własne auto) i NNW (zdrowie pasażerów/kierowcy) są dobrowolne. Nawet 1 dzień przerwy w OC oznacza automatyczną karę z UFG!',
        relatedSignCodes: <String>['D-42'],
        wordTrapWarningPl:
            'Pułapka życiowa i egzaminacyjna: polisa OC kupiona wraz z używanym autem po poprzednim właścicielu NIE przedłuża się automatycznie na kolejny rok! Jeśli zapomnisz wykupić własnej polisy w dniu wygaśnięcia starej, UFG wykryje przerwę w systemie CEPiK bez kontroli drogowej.',
        legalBasisPl:
            'Ustawa z dnia 22 maja 2003 r. o ubezpieczeniach obowiązkowych, UFG i PBUK',
        mnemonicTipPl:
            'OC = „Odpowiadam Cudzym” (płaci poszkodowanym), AC = „Auto Chronione” (płaci za moje auto), NNW = „Na Nasze Wypadki” (zdrowie ludzi w aucie).',
        practicalExamplePl:
            'Kupujesz pierwsze auto używane z ważnym OC zbywcy do 15 maja. Zapisujesz tę datę w kalendarzu z 2-tygodniowym wyprzedzeniem, bo po 15 maja stara polisa wygaśnie sama, a 16 maja bez nowej polisy wpadniesz w karę UFG.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'OC (Obowiązkowe): chroni poszkodowanych (szkody wyrządzone innym osobom i pojazdom)',
            rightLabelPl: 'AC (Dobrowolne): chroni Twój własny pojazd (szkoda z Twojej winy, kradzież, żywioły)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Polisa zawarta przez Ciebie: co do zasady przedłuża się automatycznie (gdy opłacona w całości)',
            rightLabelPl: 'Polisa zbywcy (po zakupie auta): wygasa z końcem okresu i NIE przedłuża się automatycznie',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co pokrywa obowiązkowe ubezpieczenie OC posiadacza pojazdu mechanicznego w razie kolizji spowodowanej przez Ciebie?',
          optionsPl: <String>[
            'Naprawę Twojego samochodu oraz naprawę samochodu poszkodowanego',
            'Wyłącznie szkody na osobach i mieniu wyrządzone innym uczestnikom zdarzenia (nie naprawia Twojego auta)',
            'Wyłącznie kradzież pojazdu i wybicie szyb na parkingu',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Ubezpieczenie OC pokrywa szkody wyrządzone osobom trzecim. Do naprawy własnego pojazdu sprawcy służy dobrowolne ubezpieczenie AC.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m22_s03',
        titlePl: 'Okresowe badania techniczne pojazdu — zasada „3 – 2 – 1” i wyjątki',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 81 ustawy Prawo o ruchu drogowym standardowy samochód osobowy (do 3,5 t DMC) fabrycznie nowy podlega okresowym badaniom technicznym na Stacji Kontroli Pojazdów (SKP) w cyklu „3 – 2 – 1”. Oznacza to, że pierwsze badanie wykonuje się przed upływem 3 lat od dnia pierwszej rejestracji, drugie badanie przed upływem 2 lat od dnia przeprowadzenia pierwszego badania, a każde kolejne już corocznie (co 1 rok).',
          'Od reguły „3 – 2 – 1” ustawa przewiduje ważne wyjątki, które bardzo często pojawiają się na egzaminie teoretycznym w WORD! Badanie techniczne MUSI być przeprowadzane corocznie (co 1 rok od samego początku, nawet w nowym aucie!) dla: pojazdów przystosowanych do zasilania gazem (LPG/CNG), samochodów używanych jako TAXI, pojazdów nauki jazdy („L”), pojazdów uprzywilejowanych oraz pojazdów marki „SAM”.',
          'Podczas badania diagnosta sprawdza m.in. układ hamulcowy, kierowniczy, zawieszenie, oświetlenie, ogumienie (min. 1,6 mm bieżnika), emisję spalin, obecność tabliczki znamionowej oraz obowiązkowe wyposażenie (gaśnica z aktualną homologacją/legalizacją oraz trójkąt ostrzegawczy). Jazda pojazdem bez ważnego badania technicznego grozi zatrzymaniem dowodu rejestracyjnego (elektronicznie w CEPiK) i wysokim mandatem!',
        ],
        keyRuleHighlightPl:
            'Nowe auto osobowe: 3 – 2 – 1 (przed upływem 3 lat -> przed upływem 2 lat -> potem co 1 rok). Wyjątek 1 rok od nowości: instalacja LPG, TAXI, nauka jazdy („L”), pojazd uprzywilejowany!',
        relatedSignCodes: <String>['D-42'],
        wordTrapWarningPl:
            'Klasyczna pułapka WORD: „Czy 2-letni samochód osobowy z fabryczną instalacją LPG wymaga już corocznego badania technicznego?” TAK! Montaż instalacji gazowej (LPG) wyłącza zasadę 3-2-1 i wymusza coroczne badanie na SKP.',
        legalBasisPl:
            'Art. 81 ust. 5–7 ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Odliczanie jak przed startem rakiety: „3 – 2 – 1 – rok!”. Ale jeśli auto ma gaz (LPG), kogut (TAXI/uprzywilejowany) albo „L”, startuje od razu od 1 roku!',
        practicalExamplePl:
            'Kupujesz nowy samochód z salonu 10 marca 2026 r. — pierwsze badanie zrobisz najpóźniej 10 marca 2029 r. Jeśli jednak po miesiącu zamontujesz w nim instalację LPG, na pierwsze badanie musisz pojechać już po 1 roku!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Zwykłe nowe auto osobowe (benzyna / diesel / EV): pierwsze badanie przed upływem 3 lat, potem 2 lata, potem co 1 rok',
            rightLabelPl: 'Auto z instalacją LPG, TAXI, nauka jazdy (L), uprzywilejowane: badanie techniczne CO 1 ROK od początku',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Przyczepa lekka (DMC do 750 kg): bezterminowe badanie techniczne (brak przeglądów okresowych)',
            rightLabelPl: 'Przyczepa ciężarowa (DMC > 750 kg): cykl 3 – 2 – 1 (jak samochód osobowy)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy należy przeprowadzić pierwsze okresowe badanie techniczne fabrycznie nowego samochodu osobowego bez instalacji LPG (niebędącego TAXI ani nauką jazdy)?',
          optionsPl: <String>[
            'Przed upływem 1 roku od dnia pierwszej rejestracji',
            'Przed upływem 3 lat od dnia pierwszej rejestracji (następne po 2 latach, kolejne co 1 rok)',
            'Po upływie 5 lat od daty produkcji pojazdu',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Dla zwykłego nowego samochodu osobowego obowiązuje zasada 3-2-1: pierwsze badanie przed upływem 3 lat od pierwszej rejestracji, drugie przed upływem 2 lat od pierwszego, a następne corocznie.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m22_s04',
        titlePl: 'Alkohol i środki odurzające (0,2‰ vs 0,5‰ i konfiskata pojazdu)',
        bodyParagraphsPl: <String>[
          'Polskie prawo wyznacza dwie niezwykle ostre granice zawartości alkoholu w organizmie kierującego. Poziom poniżej 0,2‰ we krwi (lub poniżej 0,1 mg/dm³ w wydychanym powietrzu) nie stanowi naruszenia prawa w ruchu drogowym — wyjątkiem są jednak kierujący wykonujący transport drogowy lub będący w pracy (tam obowiązuje zero tolerancji).',
          'Zawartość alkoholu od 0,2‰ do 0,5‰ we krwi (od 0,1 do 0,25 mg/dm³ w wydychanym powietrzu) to STAN PO UŻYCIU ALKOHOLU (art. 87 Kodeksu wykroczeń). Jest to WYKROCZENIE, za które sąd obligatoryjnie orzeka zakaz prowadzenia pojazdów na okres od 6 miesięcy do 3 lat (ponad rok = konieczność ponownego zdawania egzaminu!), areszt albo wysoką grzywnę.',
          'Zawartość alkoholu POWYŻEJ 0,5‰ we krwi (powyżej 0,25 mg/dm³ w wydychanym powietrzu) — oraz kierowanie pod wpływem środka odurzającego — to STAN NIETRZEŹWOŚCI (art. 178a Kodeksu karnego). Jest to PRZESTĘPSTWO zagrożone karą pozbawienia wolności do 3 lat, zakazem prowadzenia pojazdów na minimum 3 lata (do 15 lat lub dożywotnio!), świadczeniem pieniężnym min. 5000 zł oraz przepadkiem pojazdu (konfiskatą auta lub jego równowartości) przy stężeniu co najmniej 1,5‰ (lub przy recydywie / spowodowaniu wypadku w stanie nietrzeźwości)!',
        ],
        keyRuleHighlightPl:
            'Poniżej 0,2‰ = dopuszczalne w PL | 0,2‰ – 0,5‰ = stan po użyciu (WYKROCZENIE, zakaz 6 mies.–3 lata) | > 0,5‰ = stan nietrzeźwości (PRZESTĘPSTWO z art. 178a KK, do 3 lat więzienia + konfiskata pojazdu od >= 1,5‰)!',
        relatedSignCodes: <String>['D-42'],
        wordTrapWarningPl:
            'Pułapka WORD na granicy progów: wynik dokładnie 0,50‰ we krwi to jeszcze wykroczenie (stan po użyciu alkoholu: 0,2–0,5‰ włącznie). Przestępstwo (stan nietrzeźwości) zaczyna się POWYŻEJ 0,5‰ (np. 0,51‰)!',
        legalBasisPl:
            'Art. 46 ust. 2–3 ustawy o wychowaniu w trzeźwości, art. 87 KW oraz art. 178a i art. 44b KK',
        mnemonicTipPl:
            '„0,2 – wykroczenie start, 0,5 – przestępstwo i sąd, 1,5 – auto zabiera rząd!”',
        practicalExamplePl:
            'Po wieczornym spotkaniu ze znajomymi budzisz się rano i czujesz się dobrze, ale nie masz pewności. Zamiast ryzykować jazdę „na wczorajszym”, podchodzisz pieszo na najbliższy komisariat Policji lub używasz skalibrowanego alkomatu, pamiętając, że organizm spala średnio tylko ok. 0,1–0,15‰ alkoholu na godzinę.',
        visualDiagramId: 'alcohol_points_thresholds_2026',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: '0,2‰ – 0,5‰ (0,10–0,25 mg/l): Stan po użyciu alkoholu — WYKROCZENIE (zakaz 6 mies.–3 lata)',
            rightLabelPl: 'Powyżej 0,5‰ (> 0,25 mg/l): Stan nietrzeźwości — PRZESTĘPSTWO (art. 178a KK, do 3 lat więzienia)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Stężenie >= 1,5‰ lub wypadek po pijanemu: obligatoryjna konfiskata pojazdu / równowartości',
            rightLabelPl: 'Jazda na rowerze po alkoholu: brak utraty prawa jazdy kat. B, ale wysoki mandat (1000 / 2500 zł)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Badanie alkomatem wykazało u kierowcy 0,6‰ alkoholu we krwi. Jak kwalifikuje to polskie prawo?',
          optionsPl: <String>[
            'Jako wykroczenie — stan po użyciu alkoholu',
            'Jako przestępstwo (art. 178a KK) — stan nietrzeźwości, zagrożone karą do 3 lat więzienia i zakazem prowadzenia min. na 3 lata',
            'Jako wynik dopuszczalny, jeśli kierowca jedzie poniżej 50 km/h',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Próg przestępstwa (stanu nietrzeźwości) to zawartość alkoholu we krwi powyżej 0,5‰. Wynik 0,6‰ jest przestępstwem z art. 178a Kodeksu karnego.',
        ),
        minimumReadSeconds: 60,
      ),
      OskLessonSlide(
        id: 'osk_m22_s05',
        titlePl: 'Punkty karne i okres próbny młodego kierowcy (20 pkt vs 24 pkt)',
        bodyParagraphsPl: <String>[
          'Każdy świeżo upieczony kierowca w okresie pierwszego roku od dnia wydania po raz pierwszy prawa jazdy podlega niższemu limitowi punktów karnych wynoszącemu dokładnie 20 punktów. Przekroczenie 20 punktów w pierwszym roku skutkuje całkowitym cofnięciem uprawnień do kierowania pojazdami (decyzja starosty) — kierowca musi ponownie zapisać się na kurs w OSK i zdać od zera egzaminy w WORD! Co więcej, młody kierowca w pierwszym roku NIE może wziąć udziału w płatnym kursie redukującym punkty karne w WORD.',
          'Po upływie pierwszego roku od uzyskania prawa jazdy limit rośnie do 24 punktów karnych. Przekroczenie 24 punktów nie powoduje od razu całkowitego unieważnienia kursu w OSK, lecz skutkuje zatrzymaniem prawa jazdy i skierowaniem kierowcy na badanie psychologiczne oraz egzamin sprawdzający kwalifikacje (teoria + praktyka w WORD).',
          'Od września 2023 r. (stan prawny 2026) punkty karne kasują się po upływie 1 roku — ALE uwaga na kluczowy warunek: rok liczy się od dnia UISZCZENIA GRZYWNY (opłacenia mandatu) lub uprawomocnienia się wyroku sądu, a nie od dnia popełnienia wykroczenia! Kierowcy ze stażem dłuższym niż 1 rok mogą raz na 6 miesięcy odbyć stacjonarny kurs reedukacyjny w WORD, który redukuje 6 najstarszych punktów karnych.',
        ],
        keyRuleHighlightPl:
            'Pierwszy rok od otrzymania prawa jazdy: limit 20 pkt (przekroczenie = cofnięcie uprawnień, brak kursu redukującego!). Po roku: limit 24 pkt. Punkty kasują się po 1 ROKU od opłacenia mandatu!',
        relatedSignCodes: <String>['D-42', 'B-33'],
        wordTrapWarningPl:
            'Pułapka WORD: „Od kiedy biegnie roczny termin wykasowania punktów karnych?” Nie od dnia wykroczenia ani przyjęcia mandatu, lecz od dnia OPŁACENIA grzywny (uiszczenia mandatu)! Jeśli zwlekasz z zapłatą mandatu, punkty wiszą dłużej.',
        legalBasisPl:
            'Art. 98, art. 135 i art. 140 ustawy o kierujących pojazdami oraz ustawa PoRD',
        mnemonicTipPl:
            '„Pierwszy rok = 20 pkt i zero taryfy ulgowej; po roku = 24 pkt; licznik kasowania rusza dopiero po przelewie za mandat!”',
        practicalExamplePl:
            'Kierowca 4 miesiące po zdaniu egzaminu otrzymuje 12 pkt za nieustąpienie pieszemu i 10 pkt za prędkość (razem 22 pkt). Ponieważ w pierwszym roku limit to 20 pkt, starosta cofa mu uprawnienia — musi ponownie przejść pełny kurs i egzamin.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: '1. rok posiadania prawa jazdy: limit 20 punktów karnych, brak możliwości kursu redukującego',
            rightLabelPl: 'Powyżej 1 roku: limit 24 punkty karne, możliwość redukcji 6 pkt raz na 6 miesięcy w WORD',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Przekroczenie 20 pkt w 1. roku: całkowite cofnięcie uprawnień (nowy kurs OSK + WORD)',
            rightLabelPl: 'Kasowanie punktów: po 1 roku od uiszczenia grzywny (opłacenia mandatu)',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaki jest maksymalny limit punktów karnych dla kierowcy w pierwszym roku od uzyskania po raz pierwszy prawa jazdy i od kiedy liczy się 1 rok ważności punktów?',
          optionsPl: <String>[
            '24 punkty; ważność punktów liczy się od dnia popełnienia wykroczenia',
            '20 punktów; punkty kasują się po 1 roku od dnia uiszczenia grzywny (opłacenia mandatu)',
            '20 punktów; punkty kasują się po 2 latach od zatrzymania przez Policję',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'W pierwszym roku limit wynosi 20 punktów karnych (bez możliwości kursu redukującego), a roczny okres do ich usunięcia biegnie od daty opłacenia mandatu.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m22_s06',
        titlePl: 'Recydywa drogowa i taryfikator mandatów za prędkość 2026',
        bodyParagraphsPl: <String>[
          'System kar w Polsce przewiduje surowy mechanizm tzw. RECYDYWY DROGOWEJ. Jeżeli kierowca w ciągu 2 lat od popełnienia określonego ciężkiego wykroczenia ponownie dopuści się wykroczenia z tej samej grupy katalogowej, wysokość mandatu karnego ulega PODWOJENIU (dwukrotny wzrost kary pieniężnej)!',
          'Katalog wykroczeń objętych recydywą obejmuje najniebezpieczniejsze zachowania na drodze: przekroczenie dopuszczalnej prędkości o więcej niż 30 km/h, nieustąpienie pierwszeństwa pieszemu, omijanie pojazdu jadącego w tym samym kierunku, który zatrzymał się przed przejściem dla pieszych (D-6), wyprzedzanie na przejściu dla pieszych lub bezpośrednio przed nim, przejazd na czerwonym świetle oraz omijanie opuszczonych zapór na przejeździe kolejowym.',
          'W taryfikatorze mandatów za prędkość podstawowe stawki przy przekroczeniu powyżej 30 km/h zaczynają się od 800 zł (31–40 km/h), 1000 zł (41–50 km/h), 1500 zł (51–60 km/h), 2000 zł (61–70 km/h) aż do 2500 zł (ponad 70 km/h). W warunkach recydywy w ciągu 2 lat kwoty te podwajają się odpowiednio do: 1600 zł, 2000 zł, 3000 zł, 4000 zł i aż 5000 zł!',
        ],
        keyRuleHighlightPl:
            'Recydywa drogowa (powtórzenie w ciągu 2 LAT ciężkiego wykroczenia: prędkość >30 km/h, czerwone światło, omijanie przed D-6, wyprzedzanie na przejściu) = mandat DWUKROTNIE wyższy (nawet do 5000 zł)!',
        relatedSignCodes: <String>['B-33', 'D-6', 'S-1'],
        wordTrapWarningPl:
            'Uwaga na „omijanie przed przejściem” (D-6) oraz wyprzedzanie na przejściu — to jedne z najwyżej punktowanych (15 pkt karnych!) i objętych recydywą wykroczeń. W warunkach recydywy taki mandat rośnie z 1500 zł do 3000 zł.',
        legalBasisPl:
            'Art. 38 § 2 Kodeksu wykroczeń oraz Rozporządzenie w sprawie wysokości grzywien (Taryfikator 2026)',
        mnemonicTipPl:
            '„30+ km/h, pasy D-6, czerwone S-1 — powtórzysz w 2 lata, płacisz 2× tyle do 5000 zł!”',
        practicalExamplePl:
            'Kierowca przekracza prędkość o 35 km/h w styczniu 2025 r. (800 zł, 9 pkt). W listopadzie 2026 r. przekracza prędkość o 55 km/h — w ramach 2-letniej recydywy zamiast 1500 zł płaci podwójny mandat 3000 zł (plus 13 pkt i utrata prawa jazdy na 3 mies., jeśli było to w obszarze zabudowanym).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Prędkość +31 do +40 km/h: 800 zł (pierwszy raz)',
            rightLabelPl: 'Recydywa w ciągu 2 lat: 1600 zł (2× wyższy mandat)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Prędkość > +70 km/h: 2500 zł + 15 pkt karnych',
            rightLabelPl: 'Recydywa > +70 km/h w ciągu 2 lat: aż 5000 zł + 15 pkt karnych',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakim czasie powtórzenie ciężkiego wykroczenia (np. przekroczenia prędkości o > 30 km/h lub wyprzedzania na przejściu) powoduje podwojenie mandatu (recydywę do 5000 zł)?',
          optionsPl: <String>[
            'W ciągu 6 miesięcy od poprzedniego wykroczenia',
            'W ciągu 2 lat od popełnienia poprzedniego wykroczenia z tej samej grupy',
            'W ciągu 5 lat od otrzymania prawa jazdy',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Recydywa drogowa obowiązuje przez 2 lata od dnia popełnienia poprzedniego wykroczenia objętego katalogiem ciężkich naruszeń, podwajając grzywnę nawet do 5000 zł.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m22_s07',
        titlePl: 'Kiedy Policja zatrzymuje prawo jazdy na 3 miesiące (Art. 135 PoRD)?',
        bodyParagraphsPl: <String>[
          'Zgodnie z art. 135 ustawy Prawo o ruchu drogowym Policjant ma obowiązek zatrzymać prawo jazdy (w formie elektronicznej adnotacji w CEPiK) na okres 3 miesięcy w dwóch jednoznacznych sytuacjach: po pierwsze — gdy kierujący przekroczył dopuszczalną prędkość o więcej niż 50 km/h na obszarze zabudowanym (D-42); po drugie — gdy kierujący przewozi samochodem osobowym liczbę osób przekraczającą liczbę miejsc określoną w dowodzie rejestracyjnym o więcej niż 2 osoby.',
          'Zatrzymanie prawa jazdy za przewóz nadmiernej liczby pasażerów dotyczy sytuacji, gdy w pojeździe jedzie przynajmniej o 3 osoby za dużo względem wpisu w dowodzie rejestracyjnym (np. w aucie 5-osobowym jedzie 8 osób lub więcej). Wyjątkiem jest przekroczenie liczby miejsc w komunikacji miejskiej lub pojazdach przewożących dzieci/osoby w szczególnych przypadkach ustawowych.',
          'Co dzieje się, jeśli kierowca zlekceważy 3-miesięczny zakaz i mimo zatrzymanego prawa jazdy wsiądzie za kierownicę? Podczas kontroli okres zatrzymania automatycznie ulega przedłużeniu do 6 miesięcy! Jeżeli zostanie złapany za kierownicą po raz kolejny w okresie przedłużenia (do 6 miesięcy), starosta wydaje decyzję o CAŁKOWITYM COFNIĘCIU uprawnień do kierowania pojazdami.',
        ],
        keyRuleHighlightPl:
            'Zatrzymanie prawa jazdy na 3 miesiące (art. 135 PoRD): 1) prędkość > +50 km/h w obszarze zabudowanym (D-42) LUB 2) przewóz osób o > 2 osoby więcej niż w dowodzie rejestracyjnym (np. >= 8 w aucie 5-osobowym)!',
        relatedSignCodes: <String>['D-42', 'B-33'],
        wordTrapWarningPl:
            'Pułapka egzaminacyjna WORD: „Jedziesz autem 5-osobowym w 7 osób (o 2 osoby za dużo) — czy Policja zatrzyma Ci prawo jazdy na 3 miesiące?” NIE! Ustawa mówi „o więcej niż 2 osoby” — czyli 6 lub 7 osób w 5-osobowym aucie to mandat i punkty, ale zatrzymanie prawa jazdy na 3 miesiące następuje dopiero od 8 osób (przekroczenie o 3 lub więcej)!',
        legalBasisPl:
            'Art. 135 ust. 1 pkt 2 oraz art. 102 ust. 1d–1e ustawy o kierujących pojazdami / PoRD',
        mnemonicTipPl:
            '„Ponad 50 w zabudowanym lub ponad +2 pasażerów (czyli od +3!) = 3 miesiące bez prawka”.',
        practicalExamplePl:
            'Na szerokiej dwupasmówce w mieście za znakiem D-42 obowiązuje 50 km/h. Kierowca jedzie 101 km/h (+51 km/h) — traci prawo jazdy na 3 miesiące już na miejscu kontroli (elektronicznie w CEPiK) i otrzymuje mandat 1500 zł oraz 13 pkt karnych.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Przekroczenie > +50 km/h w obszarze zabudowanym (np. 101 km/h przy 50): zatrzymanie prawa jazdy na 3 mies.',
            rightLabelPl: 'Przekroczenie > +50 km/h na autostradzie lub ekspresowej (poza zabudowanym): wysoki mandat/punkty, ale bez 3-mies. zatrzymania z art. 135',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Auto 5-osobowe, jedzie 7 osób (+2 ponad limit): mandat i punkty, brak zatrzymania z art. 135',
            rightLabelPl: 'Auto 5-osobowe, jedzie 8 osób (+3, czyli > 2 ponad limit): zatrzymanie prawa jazdy na 3 mies.',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W której z poniższych sytuacji Policja zatrzyma prawo jazdy na 3 miesiące na podstawie art. 135 PoRD?',
          optionsPl: <String>[
            'Przekroczenie prędkości o 45 km/h w obszarze zabudowanym lub przewóz 6 osób w aucie 5-osobowym',
            'Przekroczenie prędkości o ponad 50 km/h w obszarze zabudowanym lub przewóz osób o więcej niż 2 osoby ponad liczbę miejsc w dowodzie',
            'Przekroczenie prędkości o 55 km/h na autostradzie poza obszarem zabudowanym',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 135 PoRD nakazuje zatrzymanie prawa jazdy na 3 miesiące za jazdę o ponad 50 km/h za szybko w obszarze zabudowanym albo przewóz liczby osób przekraczającej miejsca w dowodzie o więcej niż 2 (od +3 osób).',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m22_s08',
        titlePl: 'Przebieg Egzaminu Państwowego Teoretycznego w WORD',
        bodyParagraphsPl: <String>[
          'Egzamin państwowy teoretyczny w Wojewódzkim Ośrodku Ruchu Drogowego (WORD) trwa maksymalnie 25 minut i odbywa się na indywidualnym stanowisku komputerowym. Składa się dokładnie z 32 pytań losowanych z oficjalnej bazy Ministerstwa Infrastruktury, podzielonych na dwie części: podstawową oraz specjalistyczną (dla danej kategorii, np. B).',
          'Część podstawowa zawiera 20 pytań z odpowiedziami TAK lub NIE: najpierw masz 20 sekund na przeczytanie treści i obejrzenie zdjęcia/filmu (film odtwarza się raz, a na jego końcu zatrzymuje się stop-klatka), a następnie dokładnie 15 sekund na zaznaczenie odpowiedzi. Część specjalistyczna zawiera 12 pytań jednokrotnego wyboru (A, B lub C), na każde z nich masz łącznie 50 sekund (czas na przeczytanie i zaznaczenie odpowiedzi).',
          'Kluczowa zasada techniczna egzaminu WORD: NIE MA możliwości cofnięcia się do poprzedniego pytania ani poprawy już zatwierdzonej odpowiedzi! Pytania mają różne wagi punktowe: za 3 punkty (wysokie znaczenie dla bezpieczeństwa), 2 punkty (średnie) oraz 1 punkt (niskie). Maksymalna liczba punktów wynosi 74, a próg zdania to minimum 68 punktów (dozwolone jest więc stracenie najwyżej 6 punktów).',
        ],
        keyRuleHighlightPl:
            'Egzamin teoretyczny WORD: 20 pytań podstawowych (20s + 15s, TAK/NIE) + 12 specjalistycznych (50s, A/B/C), brak możliwości cofania się do poprzednich pytań, czas max 25 min, zalicza 68 / 74 pkt!',
        relatedSignCodes: <String>['D-1', 'A-7', 'B-20'],
        wordTrapWarningPl:
            'Najczęstszy błąd techniczny na komputerze w WORD: kliknięcie „Następne pytanie” zanim dokładnie doczytasz treść lub wyczekanie końca 20 sekund bez zaznaczenia w części podstawowej. Gdy minie czas na odpowiedź, system automatycznie przypisuje 0 punktów i przechodzi dalej.',
        legalBasisPl:
            'Rozporządzenie Ministra Infrastruktury w sprawie egzaminowania osób ubiegających się o uprawnienia do kierowania pojazdami',
        mnemonicTipPl:
            '„20 + 12 = 32 pytania | 20s + 15s na TAK/NIE | 50s na ABC | 68 z 74 daje wynik pozytywny!”',
        practicalExamplePl:
            'Na egzaminie w WORD widzisz w części podstawowej film z przejściem dla pieszych. Przez pierwsze 20 sekund uważnie obserwujesz pobocze i znaki (film leci raz!), a gdy pojawi się zegar 15 sekund, spokojnie klikasz TAK lub NIE i potwierdzasz przyciskiem „Następne pytanie”.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Część podstawowa: 20 pytań TAK/NIE (20 s na zapoznanie + 15 s na odpowiedź)',
            rightLabelPl: 'Część specjalistyczna: 12 pytań A/B/C (50 s łącznie na przeczytanie i odpowiedź)',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Maksymalny wynik: 74 punkty • Czas całkowity: 25 minut',
            rightLabelPl: 'Próg zdania: minimum 68 punktów • Brak możliwości powrotu do poprzedniego pytania',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaka jest struktura oraz minimalny próg punktowy zaliczający państwowy egzamin teoretyczny w WORD (kat. B)?',
          optionsPl: <String>[
            '30 pytań (po 60 s każde), brak możliwości cofania, zalicza 60/70 pkt',
            '20 pytań podstawowych (20 s + 15 s) + 12 specjalistycznych (50 s), brak możliwości cofania, zalicza 68/74 pkt',
            '32 pytania z możliwością powrotu i poprawy odpowiedzi na końcu egzaminu, zalicza 65/74 pkt',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Egzamin teoretyczny w WORD składa się z 20 pytań podstawowych (20s+15s) i 12 specjalistycznych (50s), nie pozwala wracać do poprzednich pytań i wymaga min. 68 na 74 pkt.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m22_s09',
        titlePl: 'Egzamin Praktyczny w WORD (Plac + 17 zadań w mieście + Tabela nr 1)',
        bodyParagraphsPl: <String>[
          'Egzamin praktyczny kat. B rozpoczyna się na placu manewrowym od Zadania 1: sprawdzenia stanu technicznego (2 losowane elementy: 1 płyn/sygnał + 1 światło, czas 5 min) oraz prawidłowego przygotowania się do jazdy (fotel, zagłówek, lusterka, pasy, drzwi). Następnie wykonujesz jazdę pasem ruchu do przodu i do tyłu („łuk” — płynnie, bez zatrzymania na pasie, z zatrzymaniem przed linią końcową) oraz ruszanie z miejsca do przodu na wzniesieniu z użyciem hamulca ręcznego (auto nie może zjechać do tyłu więcej niż 0,2 m i silnik nie może zgasnąć).',
          'Kiedy na placu masz prawo powtórzyć zadanie, a kiedy egzamin kończy się od razu? Drobny błąd techniczny (np. jednokrotne zgaśnięcie silnika, zbyt wczesne zatrzymanie przed końcem łuku, niepewne ruszenie na górce) daje prawo do JEDNEJ próby poprawkowej. Natomiast błędy krytyczne z Tabeli nr 1 — takie jak najechanie kołem na linię ograniczającą pas, potrącenie pachołka lub tyczki, wyjazd poza pas czy stworzenie zagrożenia — powodują NATYCHMIASTOWE przerwanie egzaminu z wynikiem negatywnym!',
          'Część w ruchu drogowym obejmuje realizację minimum 17 obowiązkowych zadań (m.in. skrzyżowania równorzędne, z sygnalizacją, z łamanym pierwszeństwem, rondo, przejazd kolejowy/tramwajowy, wyprzedzanie, 1 z 3 rodzajów parkowania, zawracanie, hamowanie do zatrzymania w wyznaczonym miejscu). Egzamin w mieście trwa minimum 40 minut, ale egzaminator może go skrócić po upływie 25 minut, jeśli wszystkie wymagane zadania zostały już wykonane poprawnie! Egzaminator przerywa jazdę w mieście natychmiast przy błędach z Tabeli nr 1 (m.in. wymuszenie pierwszeństwa, przejazd na czerwonym świetle S-1, przekroczenie ciągłej linii P-4, nieustąpienie pieszemu na pasach D-6, przekroczenie prędkości o >20 km/h).',
        ],
        keyRuleHighlightPl:
            'Plac: 1 drobny błąd (np. zgaśnięcie silnika) = 1 powtórka; potrącenie pachołka / najechanie na linię = KONIEC. Miasto: min. 40 min (możliwe skrócenie po 25 min po zaliczeniu 17 zadań). Tabela nr 1 (wymuszenie, czerwone, P-4) = natychmiastowe przerwanie!',
        relatedSignCodes: <String>['P-4', 'S-1', 'D-6', 'B-20'],
        wordTrapWarningPl:
            'Pamiętaj: na egzaminie w mieście drobne potknięcie (np. brak kierunkowskazu przy zmianie pasa lub zgaśnięcie silnika na światłach) nie przerywa automatycznie egzaminu — wynik negatywny daje dopiero powtórzenie tego samego błędu (dwukrotnie) ALBO pojedyncze naruszenie z Tabeli nr 1!',
        legalBasisPl:
            'Rozporządzenie Ministra Infrastruktury w sprawie egzaminowania osób ubiegających się o uprawnienia (Tabela nr 1 i nr 2)',
        mnemonicTipPl:
            '„Plac: raz poprawisz zgaśnięcie, pachołek kończy podejście! Miasto: 25 minut to najkrótsza droga do prawka, gdy zaliczysz komplet zadań i unikniesz Tabeli nr 1!”',
        practicalExamplePl:
            'Na placu podczas ruszania na łuku silnik gaśnie Ci przy puszczaniu sprzęgła. Zachowujesz spokój — masz pełne prawo do drugiej próby! Odpalasz silnik, płynnie ruszasz i bezbłędnie przejeżdżasz łuk, po czym wyjeżdżasz na miasto.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Plac manewrowy (1 powtórka dozwolona): zgaśnięcie silnika, zatrzymanie przed strefą końcową, zjechanie < 0,2 m',
            rightLabelPl: 'Plac manewrowy (NATYCHMIASTOWY koniec): potrącenie pachołka/tyczki, najechanie na linię ograniczającą pas',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Miasto (czas jazdy): standardowo min. 40 min; skrócenie możliwe po 25 min (po wykonaniu wszystkich zadań)',
            rightLabelPl: 'Tabela nr 1 (przerwanie w mieście): wymuszenie pierwszeństwa, czerwone światło S-1, ciągła P-4, nieustąpienie pieszemu',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Po jakim minimalnym czasie jazdy w mieście egzaminator może zakończyć egzamin praktyczny kat. B z wynikiem pozytywnym, jeżeli wszystkie wymagane zadania zostały zaliczone?',
          optionsPl: <String>[
            'Po upływie 15 minut jazdy',
            'Po upływie 25 minut jazdy (standardowo egzamin trwa co najmniej 40 minut)',
            'Wyłącznie po pełnych 60 minutach jazdy',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Choć standardowy minimalny czas jazdy w ruchu drogowym wynosi 40 minut, przepisy pozwalają egzaminatorowi zakończyć egzamin wcześniej — po upływie 25 minut — jeśli wykonano już wszystkie zadania z arkusza.',
        ),
        minimumReadSeconds: 60,
      ),
      OskLessonSlide(
        id: 'osk_m22_s10',
        titlePl: 'Jak opanować stres na egzaminie w WORD i złożyć odwołanie',
        bodyParagraphsPl: <String>[
          'Stres na egzaminie państwowym jest całkowicie naturalny — nie chodzi o to, by go wyeliminować do zera, lecz by nie przejął kontroli nad uwagą. Przed wejściem do auta zastosuj prostą technikę oddechową (4 sekundy wdech nosem – 6 sekund spokojny wydech ustami) i skupiaj się wyłącznie na najbliższym poleceniu egzaminatora, a nie na końcowym wyniku. Jeśli usłyszysz komendę, której nie zrozumiałeś (np. „na najbliższym skrzyżowaniu w lewo”), masz pełne prawo zapytać: „Czy chodzi o to skrzyżowanie za światłami?”.',
          'Po zakończeniu egzaminu egzaminator ma obowiązek rzetelnie poinformować Cię o wyniku, a w razie wyniku negatywnego — szczegółowo omówić przyczynę i wskazać konkretne zadania oraz błędy wpisane do arkusza przebiegu egzaminu. Cały przebieg egzaminu praktycznego (od wejścia na plac aż po powrót do WORD) jest rejestrowany przez kamery i mikrofon wewnątrz pojazdu egzaminacyjnego.',
          'Jeżeli uważasz, że egzamin został przeprowadzony niezgodnie z przepisami (np. egzaminator niesłusznie przerwał jazdę, wydał niejednoznaczne lub spóźnione polecenie albo błędnie ocenił sytuację drogową), masz prawo złożyć pisemną skargę — wniosek o unieważnienie egzaminu. Wniosek składa się do Marszałka Województwa za pośrednictwem dyrektora WORD w terminie 14 dni od dnia egzaminu. Podstawą rozstrzygnięcia jest wtedy zapis wideo i audio z kamery w aucie egzaminacyjnym!',
        ],
        keyRuleHighlightPl:
            'Cały egzamin praktyczny jest nagrywany (wideo + audio). W razie niesłusznego przerwania jazdy złóż pisemny wniosek o unieważnienie egzaminu do Marszałka Województwa (przez dyrektora WORD w ciągu 14 dni)!',
        relatedSignCodes: <String>['D-42'],
        wordTrapWarningPl:
            'Ważne: egzaminator nie ma obowiązku informować Cię o każdym drobnym błędzie w trakcie samej jazdy (żeby nie rozpraszać uwagi), ale przy wyniku negatywnym MUSI wskazać konkretny błąd i podstawę w arkuszu. Po egzaminie możesz też obejrzeć nagranie w WORD.',
        legalBasisPl:
            'Art. 67–72 ustawy o kierujących pojazdami (nadzór Marszałka Województwa i rejestracja przebiegu egzaminu)',
        mnemonicTipPl:
            '„Wdech 4s, wydech 6s, patrz przed siebie — a gdy trzeba bronić racji: nagranie wideo + 14 dni do Marszałka Województwa!”',
        practicalExamplePl:
            'Na skrzyżowaniu egzaminator gwałtownie hamuje i przerywa egzamin za rzekome wymuszenie pierwszeństwa, choć pojazd z prawej strony stał na wyjeździe z drogi wewnętrznej. Zachowujesz spokój, nie wdajesz się w kłótnię w aucie, a po powrocie do ośrodka składasz wniosek o wgląd w nagranie i unieważnienie egzaminu do Marszałka Województwa.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'W trakcie jazdy: spokojny oddech, pytanie o niejasne polecenie, brak kłótni z egzaminatorem',
            rightLabelPl: 'Po egzaminie: pełne prawo do omówienia arkusza błędów i obejrzenia nagrania z auta',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Organ rozpatrujący odwołanie (unieważnienie egzaminu): Marszałek Województwa',
            rightLabelPl: 'Termin i tryb złożenia skargi: 14 dni od egzaminu za pośrednictwem dyrektora WORD',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Do jakiego organu (za pośrednictwem dyrektora WORD) składa się wniosek o unieważnienie egzaminu państwowego na podstawie nagrania wideo z pojazdu?',
          optionsPl: <String>[
            'Do Komendanta Głównego Policji w terminie 3 dni',
            'Do Marszałka Województwa w terminie 14 dni od dnia przeprowadzenia egzaminu',
            'Wyłącznie do instruktora prowadzącego w OSK',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Nadzór nad przeprowadzaniem egzaminów w WORD sprawuje Marszałek Województwa. Skargę (wniosek o unieważnienie egzaminu) składa się do Marszałka za pośrednictwem dyrektora WORD w terminie 14 dni.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m22_s11',
        titlePl: 'Gratulacje! Jesteś gotowy do Testu Modułu 22 i Egzaminu Wewnętrznego OSK',
        bodyParagraphsPl: <String>[
          'Gratulacje — właśnie ukończyłeś ostatni z 22 modułów teoretycznego kursu OSK (pełne 30 godzin lekcyjnych)! Przeszedłeś kompletną ścieżkę: od podstawowych pojęć PoRD, hierarchii norm i wszystkich grup znaków drogowych, przez pierwszeństwo, manewry, pieszych, rowerzystów, autostrady i światła, aż po budowę pojazdu, pierwszą pomoc ERC 2026 oraz prawo karne i zasady egzaminu w WORD.',
          'Co dzieje się teraz? Najpierw rozwiąż Test Zaliczeniowy Modułu 22 (12 pytań sprawdzających z tego modułu). Po zaliczeniu wszystkich 22 modułów odblokujesz Oficjalny Egzamin Wewnętrzny OSK (dokładnie w rygorze WORD: 20 pytań podstawowych + 12 specjalistycznych, próg 68/74 pkt), który stanowi „Przepustkę do Auta” oraz podstawę do wygenerowania protokołu ukończenia części teoretycznej.',
          'Po zdaniu Egzaminu Wewnętrznego OSK (oraz odbyciu 30 godzin jazd praktycznych zakończonych wewnętrznym egzaminem praktycznym) Twój Ośrodek Szkolenia Kierowców aktualizuje Twój Profil Kandydata na Kierowcę (PKK). Z zaktualizowanym numerem PKK zapisujesz się na egzamin państwowy w wybranym WORD — a dzięki opanowanym pułapkom, znakom i zasadom z tego kursu idziesz tam w pełni przygotowany po zdanie za pierwszym razem!',
        ],
        keyRuleHighlightPl:
            'Kolejne kroki po Module 22: 1) Test Zaliczeniowy Modułu 22 -> 2) Egzamin Wewnętrzny OSK (68/74 pkt) -> 3) Aktualizacja PKK („Przepustka do Auta”) i zapis na egzamin państwowy w WORD!',
        relatedSignCodes: <String>['D-42', 'D-1'],
        wordTrapWarningPl:
            'Przed podejściem do Egzaminu Wewnętrznego OSK zajrzyj jeszcze do sekcji „Top 100 Pułapek WORD” oraz „Moje Błędy” — przejrzenie najtrudniejszych pytań 3-punktowych przed samym egzaminem podnosi zdawalność za 1. razem o ponad 25%.',
        legalBasisPl:
            'Art. 23 i art. 27 ustawy o kierujących pojazdami (ukończenie szkolenia i egzamin wewnętrzny OSK)',
        mnemonicTipPl:
            '„22 Moduły -> Test Modułu 22 -> Egzamin Wewnętrzny OSK (68/74) -> PKK -> WORD za 1. razem!”',
        practicalExamplePl:
            'Zaliczasz test końcowy Modułu 22, następnie zdajesz Egzamin Wewnętrzny OSK wynikiem 72/74 pkt. Twój instruktor odblokowuje w systemie wpis ukończenia teorii i umawiacie się na pierwszą jazdę szkoleniową autem OSK!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Ukończone 22 moduły (30h teorii) + Testy Modułowe: otwierają Egzamin Wewnętrzny OSK',
            rightLabelPl: 'Zdany Egzamin Wewnętrzny OSK (min. 68/74 pkt): wpis w PKK i pełna gotowość do WORD',
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Egzamin Wewnętrzny OSK: identyczny zegar i zasady punktacji (3/2/1 pkt) jak w WORD',
            rightLabelPl: 'Protokół A4 OSK: dokumentuje Twój wynik i pozwala instruktorowi dopuścić Cię do jazd',
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaki wynik z Egzaminu Wewnętrznego OSK (w standardzie państwowym WORD) potwierdza pozytywne ukończenie szkolenia teoretycznego przed wpisem do PKK?',
          optionsPl: <String>[
            'Minimum 55 punktów na 74 możliwe',
            'Minimum 68 punktów na 74 możliwe (identycznie jak na egzaminie państwowym w WORD)',
            'Wystarczy sama obecność na wykładach bez egzaminu wewnętrznego',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Egzamin wewnętrzny teoretyczny w OSK odbywa się na zasadach egzaminu państwowego: składa się z 32 pytań (max 74 pkt), a do jego zaliczenia wymagane jest uzyskanie minimum 68 punktów.',
        ),
        minimumReadSeconds: 30,
      ),
    ],
  );
}
