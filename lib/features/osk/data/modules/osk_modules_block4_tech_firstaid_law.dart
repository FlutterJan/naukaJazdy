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
    relatedThematicCategoryIndices: <int>[17, 18, 20],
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
        'Ocena oddechu 10 s, RKO dorośli (30:2) vs dzieci/niemowlęta (5 wdechów), AED krok po kroku, krwotoki i wstrząs',
    legalHoursCount: 2,
    block: OskModuleBlock.rescueAndLaw,
    relatedThematicCategoryIndices: <int>[19],
    topicKeywordsPl: <String>[
      'pierwsza pomoc',
      'RKO',
      'AED',
      '30:2',
      'wypadek',
      'art. 44',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m21_s01',
        titlePl: 'Algorytm BLS/RKO 30:2, AED i obowiązki na miejscu wypadku',
        bodyParagraphsPl: <String>[
          'Po zabezpieczeniu miejsca zdarzenia i ocenie przytomności udrażniamy drogi oddechowe i oceniamy oddech przez maksymalnie 10 sekund.',
          'U osoby dorosłej rozpoczynamy resuscytację od 30 uciśnięć środka klatki piersiowej na głębokość 5–6 cm (tempo 100–120/min) na przemian z 2 oddechami ratowniczymi.',
        ],
        keyRuleHighlightPl:
            'U dzieci i niemowląt resuscytację rozpoczynamy od 5 wstępnych oddechów ratowniczych, a dopiero potem przechodzimy do uciśnięć i oddechów.',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
            'W razie wypadku z osobami rannymi lub zabitymi (art. 44 PoRD) nie wolno przemieszczać pojazdów przed przybyciem Policji, chyba że jest to konieczne do ratowania życia.',
        legalBasisPl: 'Art. 44 PoRD oraz Wytyczne ERC 2026',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module22 = OskModule(
    moduleNumber: 22,
    id: 'osk_module_22',
    titlePl: 'Dokumenty, badania (3-2-1), alkohol, punkty karne i egzamin WORD',
    subtitlePl:
        'OC/AC, progi 0,2‰ i 0,5‰, punkty karne (20 vs 24), recydywa, zatrzymanie prawa jazdy i przebieg egzaminu WORD',
    legalHoursCount: 2,
    block: OskModuleBlock.rescueAndLaw,
    relatedThematicCategoryIndices: <int>[21],
    topicKeywordsPl: <String>[
      'dokumenty',
      'alkohol',
      'punkty karne',
      'badania techniczne',
      'recydywa',
      'egzamin WORD',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m22_s01',
        titlePl: 'Progi trzeźwości, punkty karne i badania techniczne 3-2-1',
        bodyParagraphsPl: <String>[
          'Stan po użyciu alkoholu (wykroczenie) wynosi od 0,2‰ do 0,5‰ we krwi, a stan nietrzeźwości (przestępstwo) powyżej 0,5‰.',
          'Limit punktów karnych wynosi 20 punktów w pierwszym roku od uzyskania prawa jazdy oraz 24 punkty dla pozostałych kierowców.',
        ],
        keyRuleHighlightPl:
            'Pierwsze okresowe badanie techniczne nowego samochodu osobowego wykonuje się przed upływem 3 lat, kolejne przed upływem 2 lat, a następne corocznie (zasada 3-2-1).',
        relatedSignCodes: <String>[],
        wordTrapWarningPl:
            'Egzamin teoretyczny w WORD trwa 25 minut, składa się z 32 pytań (20 podstawowych + 12 specjalistycznych) i wymaga uzyskania minimum 68 na 74 punkty.',
        legalBasisPl: 'Art. 81, art. 135 PoRD oraz Ustawa o kierujących pojazdami',
        minimumReadSeconds: 30,
      ),
    ],
  );
}
