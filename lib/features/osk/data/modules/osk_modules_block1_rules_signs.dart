import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Blok I Kursu Teoretycznego OSK (Moduły 01–08, łącznie 10 godzin lekcyjnych):
/// Fundamenty Prawa o ruchu drogowym, hierarchia norm, strefy i znaki drogowe.
abstract final class OskModulesBlock1RulesSigns {
  static const int expectedModulesCount = 8;
  static const int expectedTotalLegalHours = 10;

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

  static const OskModule _module01 = OskModule(
    moduleNumber: 1,
    id: 'osk_module_01',
    titlePl: 'Podstawowe pojęcia PoRD, drogi, skrzyżowania i hierarchia',
    subtitlePl:
        'Uczestnik ruchu, pieszy, budowa drogi, skrzyżowania vs wyjazdy, zasada ostrożności i hierarchia norm (art. 2–5 PoRD)',
    legalHoursCount: 2,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[0, 1],
    topicKeywordsPl: <String>[
      'uczestnik ruchu',
      'kierujący',
      'pieszy',
      'skrzyżowanie',
      'droga twarda',
      'włączanie się do ruchu',
      'ruch prawostronny',
      'hierarchia',
      'ostrożność',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m01_s01',
        titlePl: 'Uczestnik ruchu, kierujący, kierowca i pasażer',
        bodyParagraphsPl: <String>[
          'Uczestnik ruchu to najszersze pojęcie w ustawie: jest nim pieszy, kierujący, a także inne osoby przebywające w pojeździe lub na pojeździe znajdującym się na drodze (pasażerowie).',
          'Kierujący to osoba, która kieruje pojazdem lub zespołem pojazdów, a także osoba prowadząca kolumnę pieszych, jadąca wierzchem albo pędząca zwierzęta pojedynczo lub w stadzie. Kierowca to węższa kategoria — wyłącznie osoba uprawniona do kierowania pojazdem silnikowym lub motorowerem.',
          'Z tej różnicy wynika częsty błąd egzaminacyjny: rowerzysta oraz osoba jadąca hulajnogą elektryczną są kierującymi, ale nie są kierowcami. Pasażer ma obowiązek korzystać z pasów bezpieczeństwa (chyba że zachodzą ustawowe wyjątki, np. zaświadczenie lekarskie), a kierujący odpowiada za przewożenie pasażerów zgodnie z przepisami i nie powinien rozpoczynać jazdy z osobą niezapiętą.',
        ],
        keyRuleHighlightPl:
            'Każdy kierowca jest kierującym, ale nie każdy kierujący jest kierowcą — rowerzysta to kierujący pojazdem, a nie kierowca.',
        relatedSignCodes: <String>['D-42', 'B-1'],
        wordTrapWarningPl:
            'W pytaniach WORD „kierowca” oznacza wyłącznie osobę uprawnioną do kierowania pojazdem silnikowym lub motorowerem — nie myl go z rowerzystą ani osobą prowadzącą pojazd zaprzęgowy.',
        legalBasisPl:
            'Art. 2 pkt 17, 20, 21 oraz art. 39 i 45 ust. 2 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'KierowcA = Auto / silnik + uprawnienia. KierującY = każdY, kto prowadzi pojazd (nawet rower lub zaprzęg).',
        practicalExamplePl:
            'Przed ruszeniem na placu lub na początku jazdy w mieście egzaminator WORD sprawdza, czy upewniłeś się, że wszyscy w aucie mają zapięte pasy bezpieczeństwa — niezapięty pasażer obciąża kierującego.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Kierujący: rowerzysta, użytkownik hulajnogi elektrycznej, woźnica, kierowca auta',
            rightLabelPl:
                'Kierowca: wyłącznie osoba uprawniona do jazdy pojazdem silnikowym lub motorowerem',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Pasażer w zapiętych pasach na tylnej kanapie (obowiązek ustawowy)',
            rightLabelPl:
                'Jazda z niezapiętym pasażerem bez ustawowego zwolnienia (mandat i punkty)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy pełnoletni rowerzysta jadący po jezdni jest w świetle Prawa o ruchu drogowym kierowcą?',
          optionsPl: <String>[
            'Tak, ponieważ porusza się po drodze publicznej pojazdem.',
            'Nie — jest kierującym pojazdem, ale nie kierowcą.',
            'Tak, jeśli posiada prawo jazdy kategorii B.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 2 pkt 20 i 21 PoRD rowerzysta jest kierującym (kieruje pojazdem), natomiast kierowcą jest wyłącznie osoba uprawniona do kierowania pojazdem silnikowym lub motorowerem.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m01_s02',
        titlePl: 'Kim jest PIESZY w świetle prawa? (Wielka pułapka!)',
        bodyParagraphsPl: <String>[
          'Pieszym jest nie tylko osoba idąca pieszo poza pojazdem. Ustawa zalicza do pieszych także osobę, która prowadzi (pcha) rower, motorower, motocykl, hulajnogę elektryczną, UTO, wózek dziecięcy, podręczny lub inwalidzki.',
          'Pieszym jest również osoba poruszająca się na wózku inwalidzkim oraz osoba korzystająca z urządzenia wspomagającego ruch (UWR — np. rolki, wrotki, deskorolka, hulajnoga bez silnika).',
          'Szczególny wyjątek dotyczy dzieci: dziecko w wieku do 10 lat kierujące rowerem pod opieką osoby dorosłej jest traktowane jak pieszy! Takie dziecko może jechać po drodze dla pieszych (chodniku), a opiekun idący obok także podlega zasadom ruchu pieszych.',
        ],
        keyRuleHighlightPl:
            'Osoba prowadząca (pchająca) rower, motocykl czy hulajnogę elektryczną, osoba na UWR (rolki/deskorolka) oraz dziecko do 10 lat na rowerze pod opieką dorosłego są w świetle prawa PIESZYMI.',
        relatedSignCodes: <String>['D-6', 'D-6a', 'D-6b', 'C-16'],
        wordTrapWarningPl:
            'Na przejściu dla pieszych (D-6) osoba pchająca rower ma pierwszeństwo jako pieszy, natomiast osoba JADĄCA na rowerze przez zwykłe przejście bez przejazdu D-6a popełnia wykroczenie!',
        legalBasisPl:
            'Art. 2 pkt 18, 18a oraz art. 33 ust. 5 pkt 1 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Pchasz = Pieszy. Jedziesz na rolkach (UWR) = Pieszy. Dziecko <10 lat na rowerze z dorosłym = Pieszy.',
        practicalExamplePl:
            'Podczas egzaminu WORD widzisz osobę na deskorolce zbliżającą się do przejścia dla pieszych — musisz jej ustąpić pierwszeństwa dokładnie tak samo jak pieszemu wchodzącemu na zebrę.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Pieszy (art. 2 pkt 18): osoba pchająca rower/motocykl, na wózku, na rolkach (UWR), dziecko <10 lat na rowerze z opiekunem',
            rightLabelPl:
                'Kierujący pojazdem: osoba jadąca na rowerze (powyżej 10 lat lub bez opieki), na hulajnodze elektrycznej lub UTO',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Która z poniższych osób NIE jest pieszym w rozumieniu Prawa o ruchu drogowym?',
          optionsPl: <String>[
            'Osoba pchająca zepsuty motocykl poboczem drogi.',
            'Dorosły jadący na hulajnodze elektrycznej po drodze dla pieszych.',
            '9-letnie dziecko jadące rowerem pod opieką matki.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Jadący na hulajnodze elektrycznej jest kierującym pojazdem, a nie pieszym. Osoba pchająca motocykl oraz dziecko do 10 lat na rowerze pod opieką dorosłego są pieszymi.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m01_s03',
        titlePl: 'Budowa drogi: jezdnia, pas ruchu, pobocze, droga dla pieszych i rowerów',
        bodyParagraphsPl: <String>[
          'Droga to wydzielony pas terenu składający się z jezdni, pobocza, drogi dla pieszych (dawniej chodnika), drogi dla pieszych i rowerów lub drogi dla rowerów, łącznie z torowiskiem pojazdów szynowych znajdującym się w obrębie tego pasa.',
          'Jezdnia to część drogi przeznaczona do ruchu pojazdów (może mieć jeden lub wiele pasów ruchu — wyznaczonych lub niewyznaczonych). Pobocze to część drogi przyległa do jezdni, przeznaczona dla pieszych, niektórych pojazdów zaprzęgowych, rowerów i motorowerów albo do chwilowego postoju — samochód osobowy NIE może używać pobocza do stałej jazdy ani wyprzedzania!',
          'Droga dla pieszych służy wyłącznie pieszym. Rowerzysta może wyjątkowo jechać po drodze dla pieszych tylko w 3 przypadkach: gdy opiekuje się dzieckiem do 10 lat na rowerze, gdy szerokość drogi dla pieszych wynosi co najmniej 2 m przy limicie prędkości na jezdni >50 km/h i braku drogi dla rowerów, albo podczas skrajnie złych warunków pogodowych (śnieg, silny wiatr, ulewa, gołoledź, gęsta mgła).',
        ],
        keyRuleHighlightPl:
            'Pobocze nie służy do jazdy samochodem ani wyprzedzania. Droga dla pieszych jest dla pieszych — rower i hulajnoga elektryczna mogą z niej korzystać wyłącznie w ściśle określonych ustawą wyjątkach.',
        relatedSignCodes: <String>['C-13', 'C-16', 'C-13/16', 'P-4'],
        wordTrapWarningPl:
            'Na drodze oznaczonej znakiem C-13/16 (droga dla pieszych i rowerów) z poziomą kreską rowerzysta ma swój wydzielony pas, ale przy znaku bez rozdzielenia kierunków (kreska pozioma) musi ustępować pierwszeństwa pieszym!',
        legalBasisPl:
            'Art. 2 pkt 1, 4a, 5, 6, 7, 8 oraz art. 33 ust. 5 i art. 33a PoRD',
        mnemonicTipPl:
            'Jezdnia = pojazdy. Pobocze = awaria lub pieszy/rower, nigdy pas szybkiej jazdy. Chodnik (droga dla pieszych) = pieszy jest królem.',
        practicalExamplePl:
            'Na egzaminie WORD nie zjeżdżaj prawymi kołami na utwardzone pobocze, by „puścić” szybsze auto z tyłu — jazda samochodem po poboczu wzdłuż drogi to błąd egzaminacyjny.',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy dorosły rowerzysta jadący bez dziecka może legalnie poruszać się po drodze dla pieszych (chodniku), gdy brakuje drogi dla rowerów?',
          optionsPl: <String>[
            'Zawsze, gdy na jezdni jest duży ruch samochodowy.',
            'Gdy szerokość drogi dla pieszych wynosi co najmniej 2 m, a dopuszczalna prędkość na jezdni przekracza 50 km/h (lub przy skrajnie złej pogodzie).',
            'Nigdy — dorosły rowerzysta ma bezwzględny zakaz wjazdu na drogę dla pieszych.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 33 ust. 5 pkt 2–3 PoRD dopuszcza jazdę rowerem po drodze dla pieszych przy braku DDR, gdy szerokość wynosi min. 2 m i na jezdni obowiązuje >50 km/h, albo gdy panują skrajnie trudne warunki pogodowe.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m01_s04',
        titlePl: 'Co JEST skrzyżowaniem, a co NIE jest skrzyżowaniem?',
        bodyParagraphsPl: <String>[
          'Skrzyżowanie to część drogi będąca połączeniem dróg albo jezdni jednej drogi w jednym poziomie, z wyjątkiem połączenia drogi o nawierzchni twardej z drogą o nawierzchni gruntowej lub z drogą wewnętrzną.',
          'To jedna z najważniejszych definicji w całym kodeksie, ponieważ skrzyżowanie odwołuje większość znaków zakazu (np. B-33 ograniczenie prędkości, B-25 zakaz wyprzedzania, B-35/B-36 zakaz postoju i zatrzymywania).',
          'Wyjazd z posesji, garażu, parkingu, stacji paliw, strefy zamieszkania (D-41) lub strefy ruchu (D-53) na drogę publiczną NIE tworzy skrzyżowania — więc NIE odwołuje znaków zakazu postawionych wcześniej przy tej drodze!',
        ],
        keyRuleHighlightPl:
            'Skrzyżowanie tworzy wyłącznie połączenie dróg publicznych o nawierzchni twardej. Wyjazd ze stacji paliw, posesji, parkingu, drogi gruntowej czy drogi wewnętrznej NIE jest skrzyżowaniem i NIE odwołuje znaków.',
        relatedSignCodes: <String>['B-33', 'B-25', 'A-5', 'D-47', 'D-53'],
        wordTrapWarningPl:
            'Na egzaminie WORD po minięciu znaku B-33 (np. 40 km/h) często mijasz wyjazd ze stacji paliw lub sklepu — jeśli przyspieszysz do 50 km/h myśląc, że to skrzyżowanie odwołało znak, oblejesz za przekroczenie prędkości!',
        legalBasisPl: 'Art. 2 pkt 10 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Twarda + Twarda publiczna = Skrzyżowanie (KASUJE zakaz). Gruntowa / Wewnętrzna / Stacja / Posesja = NIE skrzyżowanie (ZAKAZ TRWA).',
        practicalExamplePl:
            'Jedziesz ulicą miejską za znakiem B-33 „30 km/h”. Po prawej stronie mija Cię asfaltowy wyjazd z osiedla oznaczony znakiem D-46/D-47 („droga wewnętrzna”). Ograniczenie do 30 km/h nadal obowiązuje!',
        visualDiagramId: 'prohibition_cancel_intersection',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'JEST skrzyżowaniem: przecięcie lub połączenie dróg publicznych o nawierzchni twardej (odwołuje B-33, B-25, B-36)',
            rightLabelPl:
                'NIE jest skrzyżowaniem: połączenie z drogą gruntową, wewnętrzną (D-46), wyjazd z posesji/stacji/parkingu/D-41/D-53',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Skrzyżowanie bez znaków lub z A-5: obowiązuje reguła prawej ręki',
            rightLabelPl:
                'Wyjazd z drogi gruntowej lub wewnętrznej: wyjeżdżający zawsze włącza się do ruchu (ustępuje każdemu)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Minąłeś znak B-33 (ograniczenie prędkości do 40 km/h), a następnie przejechałeś obok wyjazdu ze stacji paliw. Jaka prędkość dopuszczalna obowiązuje Cię dalej?',
          optionsPl: <String>[
            '50 km/h, bo wyjazd ze stacji paliw jest skrzyżowaniem.',
            'Nadal 40 km/h, ponieważ wyjazd ze stacji paliw nie jest skrzyżowaniem.',
            '60 km/h w porze nocnej.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Wyjazd ze stacji paliw, parkingu lub posesji nie jest skrzyżowaniem w rozumieniu art. 2 pkt 10 PoRD, dlatego nie odwołuje znaku B-33.',
        ),
        minimumReadSeconds: 45,
      ),
      OskLessonSlide(
        id: 'osk_m01_s05',
        titlePl: 'Droga twarda vs droga gruntowa — magiczna granica 20 metrów',
        bodyParagraphsPl: <String>[
          'Droga twarda to droga z jezdnią o nawierzchni bitumicznej (asfalt), betonowej, kostkowej, klinkierowej lub brukowcowej oraz z płyt betonowych lub kamienno-betonowych, pod warunkiem że długość tej nawierzchni przekracza 20 metrów.',
          'Każda inna droga (piaszczysta, szutrowa, żwirowa, ziemna lub z utwardzonym wylotem krótszym bądź równym 20 m) jest w świetle prawa drogą gruntową!',
          'Dlaczego drogowcy często układają 5–15 m asfaltu przy samym wylocie drogi polnej lub leśnej na szosę? Po to, by błoto i kamienie nie były nanoszone na jezdnię główną. Taki krótki asfaltowy fartuch NIE czyni drogi twardą — to wciąż droga gruntowa, więc wyjazd z niej nie tworzy skrzyżowania i wymaga ustąpienia pierwszeństwa jak przy włączaniu się do ruchu.',
        ],
        keyRuleHighlightPl:
            'Droga ma status drogi twardej tylko wtedy, gdy jej utwardzona nawierzchnia (asfalt, beton, kostka, płyty) przekracza długość 20 metrów.',
        relatedSignCodes: <String>['A-5', 'A-7'],
        wordTrapWarningPl:
            'Nie daj się nabrać na zdjęciach w testach WORD: jeśli boczna droga ma tylko kilkumetrowy asfaltowy podjazd (<=20 m), a dalej przechodzi w piasek lub szuter, to nadal jest droga gruntowa!',
        legalBasisPl: 'Art. 2 pkt 2 i pkt 10 oraz art. 17 ust. 1 pkt 1 PoRD',
        mnemonicTipPl:
            'Ponad 20 metrów (>20 m) twardej nawierzchni = Droga Twarda. 20 m lub mniej = Droga Gruntowa (fartuch przeciw błotu).',
        practicalExamplePl:
            'Na drodze podmiejskiej zbliżasz się do polnej drogi, której ostatnie 10 metrów przed szosą wylano asfaltem. Nie musisz tam ustępować pierwszeństwa z prawej strony — to kierowca z drogi gruntowej włącza się do ruchu.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Asfalt / kostka / beton o długości > 20 m = droga twarda (tworzy skrzyżowanie)',
            rightLabelPl:
                'Nawierzchnia ziemna / szutrowa albo utwardzenie <= 20 m = droga gruntowa (brak skrzyżowania)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Boczna droga leśna ma przed połączeniem z jezdnią asfaltową dokładnie 15 metrów nawierzchni z kostki brukowej. Jak klasyfikuje ją PoRD?',
          optionsPl: <String>[
            'Jako drogę twardą, tworzącą skrzyżowanie równorzędne.',
            'Jako drogę gruntową, ponieważ utwardzony odcinek nie przekracza 20 metrów.',
            'Jako drogę ekspresową lokalną.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 2 pkt 2 PoRD wymaga, aby długość nawierzchni twardej przekraczała 20 m. Odcinek 15 m oznacza drogę gruntową.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m01_s06',
        titlePl: 'Włączanie się do ruchu (art. 17 PoRD) — 6 sytuacji z egzaminu WORD',
        bodyParagraphsPl: <String>[
          'Włączanie się do ruchu następuje zawsze przy rozpoczynaniu jazdy po postoju lub zatrzymaniu niewynikającym z warunków ruchu lub przepisów (np. ruszasz z zatoki parkingowej albo spod sklepu — ale uwaga: ruszenie spod czerwonego światła to kontynuacja jazdy, nie włączanie się do ruchu!).',
          'Włączasz się do ruchu także przy wjeżdżaniu na drogę z: 1) nieruchomości (posesji, garażu), 2) obiektu przydrożnego (stacji paliw, parkingu, myjni), 3) drogi gruntowej, 4) strefy zamieszkania (D-41) lub strefy ruchu (D-53) i drogi wewnętrznej (D-47), 5) pobocza, drogi dla pieszych lub pasa ruchu dla pojazdów powolnych, 6) drogi dla rowerów lub pasa ruchu dla rowerów.',
          'Dodatkowo włączaniem się do ruchu jest wjazd na jezdnię z pola albo na drogę twardą z drogi gruntowej oraz wjazd pojazdu szynowego (tramwaju) na drogę z zajezdni lub z pętli! Kierujący włączający się do ruchu ma obowiązek zachować szczególną ostrożność i ustąpić pierwszeństwa KAŻDEMU innemu pojazdowi lub uczestnikowi ruchu.',
        ],
        keyRuleHighlightPl:
            'Włączając się do ruchu, zachowujesz szczególną ostrożność i ustępujesz pierwszeństwa wszystkim pojazdom oraz uczestnikom ruchu — nawet tramwajowi wjeżdżającemu na drogę z zajezdni lub pętli zasada ta nakazuje ustąpić innym!',
        relatedSignCodes: <String>['D-41', 'D-47', 'D-53'],
        wordTrapWarningPl:
            'Na egzaminie WORD tramwaj ma zwykle pierwszeństwo na skrzyżowaniu równorzędnym, ALE gdy tramwaj wyjeżdża z zajezdni lub pętli tramwajowej, to ON włącza się do ruchu i musi ustąpić pierwszeństwa!',
        legalBasisPl: 'Art. 17 ust. 1 i 2 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '6 klasyków WORD z art. 17: Postój, Posesja/Stacja, Gruntowa, Strefa (D-41/D-53/D-47), Pobocze/Chodnik, Tramwaj z zajezdni/pętli.',
        practicalExamplePl:
            'Wyjeżdżając z placu WORD lub z zatoki przy krawężniku włączasz lewy kierunkowskaz, obserwujesz lusterka oraz martwe pole przez ramię i puszczasz wszystkie auta oraz rowerzystów jadących jezdnią.',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Która z poniższych sytuacji NIE jest włączaniem się do ruchu w rozumieniu art. 17 PoRD?',
          optionsPl: <String>[
            'Wyjazd samochodem ze strefy zamieszkania (D-41) na drogę publiczną.',
            'Ruszenie spod sygnalizatora po zmianie światła z czerwonego na zielone.',
            'Wyjazd tramwaju z zajezdni na jezdnię.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zatrzymanie przed czerwonym światłem wynika z przepisów ruchu drogowego — ponowne ruszenie nie jest włączaniem się do ruchu. Wyjazd z D-41 oraz wyjazd tramwaju z zajezdni to klasyczne włączanie się do ruchu.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m01_s07',
        titlePl: 'Ruch prawostronny (art. 16 PoRD) i zasada prawego pasa',
        bodyParagraphsPl: <String>[
          'W Polsce obowiązuje ruch prawostronny. Kierujący pojazdem jest obowiązany jechać możliwie blisko prawej krawędzi jezdni. Jeśli pasy ruchu na jezdni są wyznaczone, nie wolno zajmować więcej niż jednego pasa.',
          'Na drogach dwupasmowych i trzypasmowych — zwłaszcza poza obszarem zabudowanym, na drogach ekspresowych i autostradach — lewy pas służy do wyprzedzania, omijania lub przygotowania do skrętu w lewo. Stała jazda lewym pasem przy wolnym prawym pasie („szeryf lewego pasa”) jest wykroczeniem!',
          'Na egzaminie praktycznym WORD po zakończeniu wyprzedzania lub po skręcie na drogę wielopasmową musisz wrócić na prawy pas ruchu, gdy tylko manewr jest bezpieczny (chyba że za chwilę skręcasz w lewo lub wyprzedzasz kolejny pojazd).',
        ],
        keyRuleHighlightPl:
            'Jedź możliwie blisko prawej krawędzi jezdni i zajmuj prawy pas ruchu — lewy pas służy do wyprzedzania, omijania, skrętu w lewo lub jazdy w zatorze.',
        relatedSignCodes: <String>['D-3', 'D-7', 'D-9', 'P-1a'],
        wordTrapWarningPl:
            'Wielu kursantów po wyprzedzeniu ciężarówki na drodze dwujezdniowej zostaje na lewym pasie „bo za kilometr znowu wyprzedzę”. Egzaminator WORD wpisuje błąd za niezastosowanie się do ruchu prawostronnego.',
        legalBasisPl: 'Art. 16 ust. 1–4 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Prawy pas to Twój dom. Lewy pas to tylko gościnna wizyta na manewr.',
        practicalExamplePl:
            'Po skręcie w prawo na dwupasmową aleję od razu zajmujesz prawy pas, a jeśli zająłeś lewy podczas wyprzedzania autobusu, wracasz na prawy z prawym kierunkowskazem po uzyskaniu bezpiecznego odstępu.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Jazda prawym pasem i powrót na prawy pas po wyprzedzeniu',
            rightLabelPl:
                'Stała jazda lewym pasem przy pustym prawym („szeryf lewego pasa”)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą ekspresową o dwóch pasach ruchu w jednym kierunku. Prawy pas jest całkowicie wolny na długości 500 m. Którym pasem masz obowiązek jechać?',
          optionsPl: <String>[
            'Prawym pasem, ponieważ obowiązuje ruch prawostronny.',
            'Lewym pasem, jeśli jedziesz z maksymalną dozwoloną prędkością.',
            'Dowolnym, bo na drodze dwujezdniowej nie ma obowiązku jazdy prawym pasem.',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Zgodnie z art. 16 ust. 4 PoRD kierujący jest obowiązany jechać możliwie blisko prawej krawędzi jezdni niezależnie od rozwijanej prędkości.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m01_s08',
        titlePl: 'Zasada ostrożności, szczególnej ostrożności i ograniczonego zaufania',
        bodyParagraphsPl: <String>[
          'Art. 3 PoRD nakłada na każdego uczestnika ruchu obowiązek zachowania ostrożności (zwykłej) w każdej sekundzie przebywania na drodze, a w sytuacjach podwyższonego ryzyka — szczególnej ostrożności, czyli wzmożenia uwagi i dostosowania zachowania do szybko zmieniających się warunków.',
          'Szczególną ostrożność musisz zachować m.in. przy: włączaniu się do ruchu, zmianie pasa lub kierunku jazdy, wyprzedzaniu, omijaniu, cofaniu, zbliżaniu się do skrzyżowania, przejścia dla pieszych, przejazdu dla rowerów oraz przejazdu kolejowego.',
          'Zasada ograniczonego zaufania (art. 4 PoRD): masz prawo liczyć, że inni przestrzegają przepisów, CHYBA ŻE okoliczności wskazują na możliwość odmiennego zachowania (np. dzieci bawiące się przy jezdni, osoba starsza, osoba nietrzeźwa, auto nauki jazdy „L”, pojazd jadący zygzakiem lub zbyt szybko przed pasami).',
        ],
        keyRuleHighlightPl:
            'Ufasz innym tylko dopóty, dopóki ich zachowanie lub cechy (dziecko, senior, nietrzeźwy, auto L, brak kierunkowskazu przy skręcających kołach) nie sygnalizują zagrożenia.',
        relatedSignCodes: <String>['A-17', 'D-6', 'A-30'],
        wordTrapWarningPl:
            '„Zasada ograniczonego zaufania” nie oznacza, że nigdy nikomu nie ufasz i stajesz przed każdym zielonym światłem — oznacza, że REAGUJESZ natychmiast, gdy widzisz przesłankę, iż ktoś może złamać przepis.',
        legalBasisPl: 'Art. 3 ust. 1 oraz art. 4 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '3 poziomy czujności: Ostrożność (zawsze) -> Szczególna ostrożność (manewry/przejścia/skrzyżowania) -> Ograniczone zaufanie (gdy ktoś dziwnie jedzie lub widzisz dziecko/seniora).',
        practicalExamplePl:
            'Masz pierwszeństwo na drodze z D-1, ale widzisz auto z podporządkowanej z A-7, które w ogóle nie zwalnia przed linią zatrzymania. Natychmiast zdejmujesz nogę z gazu i szykujesz hamowanie.',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy przestaje działać domniemanie, że inny uczestnik ruchu będzie przestrzegał przepisów (zasada ograniczonego zaufania)?',
          optionsPl: <String>[
            'Nigdy — każdy odpowiada wyłącznie za siebie.',
            'Gdy okoliczności wskazują na możliwość odmiennego zachowania (np. dzieci przy drodze, nietrzeźwy, niepewne manewry innego kierowcy).',
            'Wyłącznie w nocy i w czasie opadów deszczu.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 4 PoRD stanowi, że kierujący ma prawo liczyć na przestrzeganie przepisów przez innych, chyba że okoliczności wskazują na możliwość odmiennego ich zachowania.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m01_s09',
        titlePl: '4-stopniowa hierarchia ważności na drodze (art. 5 PoRD)',
        bodyParagraphsPl: <String>[
          'Gdy na jednym skrzyżowaniu występują jednocześnie polecenia policjanta, sygnalizacja świetlna i znaki drogowe, obowiązuje ścisła 4-stopniowa piramida ważności z art. 5 PoRD. Wyższy szczebel ZAWSZE unieważnia wszystkie niższe szczeble!',
          'Szczebel 1 (najwyższy): Polecenia i sygnały dawane przez osobę kierującą ruchem (policjant, ŻW, strażnik itp.). Jeśli policjant stoi bokiem i daje znak „jedź”, wjeżdżasz nawet na czerwonym świetle i przy znaku STOP.',
          'Szczebel 2: Sygnały świetlne (np. S-1, S-3). Zielone światło znosi znak B-20 STOP i A-7 — NIE zatrzymujesz się przed znakiem STOP, gdy pali się zielone światło! Szczebel 3: Znaki drogowe (pionowe i poziome). Szczebel 4 (najniższy): Ogólne zasady ruchu (np. reguła prawej ręki), gdy brak policjanta, świateł i znaków.',
        ],
        keyRuleHighlightPl:
            'Hierarchia Art. 5 PoRD: 1. Osoba kierująca ruchem > 2. Sygnały świetlne > 3. Znaki drogowe > 4. Przepisy ogólne (prawa ręka).',
        relatedSignCodes: <String>['S-1', 'B-20', 'A-7', 'D-1'],
        wordTrapWarningPl:
            'Najczęstsza pułapka praktyczna WORD: podjeżdżasz do skrzyżowania ze znakiem B-20 STOP, ale działa sprawna sygnalizacja S-1 i świeci się ZIELONE światło. Zatrzymanie się przed znakiem STOP na zielonym świetle to błąd tamowania ruchu!',
        legalBasisPl: 'Art. 5 ust. 1–3 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Cztery P/S: 1. Policjant -> 2. Światła -> 3. Słupki (znaki) -> 4. Prawa ręka.',
        practicalExamplePl:
            'Sygnalizator S-1 gaśnie lub miga na żółto — szczebel 2 przestaje działać, więc natychmiast wracasz do szczebla 3 (czytasz znaki D-1, A-7 lub B-20 STOP).',
        visualDiagramId: 'road_hierarchy_pyramid',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się do skrzyżowania, na którym stoi znak B-20 (STOP), a sygnalizator ogólny S-1 nadaje sprawne światło zielone. Co robisz?',
          optionsPl: <String>[
            'Obowiązkowo zatrzymuję się przed znakiem STOP, a potem ruszam.',
            'Przejeżdżam bez zatrzymywania przed B-20, ponieważ sygnał świetlny ma pierwszeństwo przed znakami drogowymi.',
            'Zatrzymuję się tylko wtedy, gdy z prawej strony jedzie rowerzysta.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 5 PoRD sygnały świetlne (szczebel 2) mają pierwszeństwo przed znakami drogowymi (szczebel 3), więc zielone światło unieważnia nakaz zatrzymania wynikający z B-20.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m01_s10',
        titlePl: 'Podsumowanie Modułu 01 — Checklista Złotych Zasad przed Modułem 02',
        bodyParagraphsPl: <String>[
          'Opanowałeś absolutny fundament Prawa o ruchu drogowym (art. 2–5, 16 i 17 PoRD). Zanim przejdziesz do Modułu 02 o czterech strefach ruchu (obszar zabudowany, strefa zamieszkania, strefa ruchu, droga wewnętrzna), upewnij się, że bez wahania rozpoznajesz każdą z poniższych reguł.',
          'Checklista Złotych Zasad Modułu 01:\n• Rowerzysta i kierujący hulajnogą to kierujący, nie kierowcy.\n• Osoba pchająca rower/motocykl, osoba na UWR (rolki) i dziecko <10 lat na rowerze pod opieką dorosłego to PIESI.\n• Skrzyżowanie = wyłącznie połączenie dróg twardych (>20 m utwardzenia); wyjazd z posesji, stacji, drogi gruntowej czy wewnętrznej NIE odwołuje znaków.\n• Włączanie się do ruchu (art. 17) = zawsze szczególna ostrożność i ustąpienie wszystkim (w tym tramwaj z zajezdni/pętli!).\n• Hierarchia art. 5: 1. Policjant > 2. Światła > 3. Znaki > 4. Prawa ręka.',
        ],
        keyRuleHighlightPl:
            'Każde pytanie WORD z podstaw prawa zaczyna się od trzech pytań kontrolnych: Kto kieruje (pieszy czy pojazd)? Czy to jest skrzyżowanie? Który szczebel hierarchii z art. 5 aktualnie rządzi?',
        relatedSignCodes: <String>['D-1', 'A-7', 'B-20', 'B-33', 'D-6'],
        wordTrapWarningPl:
            'Nie myl zatrzymania wynikającego z przepisów (np. przed czerwonym światłem) z postojem/zatrzymaniem niewynikającym z ruchu — tylko ruszenie po tym drugim jest włączaniem się do ruchu!',
        legalBasisPl: 'Art. 2–5, art. 16 oraz art. 17 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '3 pytania przed każdym zadaniem WORD: 1) Pieszy czy kierujący? 2) Skrzyżowanie czy wyjazd? 3) Policjant > Światła > Znaki > Prawa ręka?',
        practicalExamplePl:
            'W Quizie Kontrolnym po Module 01 zwracaj uwagę na słowa-klucze w pytaniach: „droga gruntowa”, „strefa zamieszkania”, „pchając rower” oraz „zielone światło i znak STOP” — to klasyczne punkty za 3 pkt na egzaminie państwowym.',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module02 = OskModule(
    moduleNumber: 2,
    id: 'osk_module_02',
    titlePl: 'Obszar zabudowany, strefa zamieszkania, strefa ruchu i droga wewnętrzna',
    subtitlePl:
        'Zasady poruszania się i parkowania w strefach D-42/D-43, D-40/D-41, D-52/D-53 oraz na drogach wewnętrznych',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[0, 1],
    topicKeywordsPl: <String>[
      'obszar zabudowany',
      'strefa zamieszkania',
      'strefa ruchu',
      'droga wewnętrzna',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m02_s01',
        titlePl: 'Cztery strefy ruchu drogowego w Polsce',
        bodyParagraphsPl: <String>[
          'W obszarze zabudowanym (D-42) obowiązuje ograniczenie prędkości do 50 km/h przez całą dobę, natomiast w strefie zamieszkania (D-40) limit wynosi 20 km/h, a pieszy ma bezwzględne pierwszeństwo.',
          'Wyjazd ze strefy zamieszkania, strefy ruchu oraz drogi wewnętrznej na drogę publiczną jest zawsze włączaniem się do ruchu.',
        ],
        keyRuleHighlightPl:
            'W strefie zamieszkania parkowanie dozwolone jest wyłącznie w miejscach wyznaczonych.',
        relatedSignCodes: <String>['D-42', 'D-43', 'D-40', 'D-41', 'D-52', 'D-53'],
        wordTrapWarningPl:
            'Zielona tablica z nazwą miejscowości (E-17a) nie oznacza początku obszaru zabudowanego i nie obniża dopuszczalnej prędkości do 50 km/h.',
        legalBasisPl: 'Art. 17 i art. 20 Ustawy Prawo o ruchu drogowym',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module03 = OskModule(
    moduleNumber: 3,
    id: 'osk_module_03',
    titlePl: 'Kierujący ruchem i sygnalizacja świetlna (S-1..S-7)',
    subtitlePl:
        '6 postaw policjanta kierującego ruchem, uprawnione służby oraz rodzaje sygnalizatorów drogowych i tramwajowych',
    legalHoursCount: 2,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[8],
    topicKeywordsPl: <String>[
      'policjant',
      'kierujący ruchem',
      'sygnalizacja świetlna',
      'strzałka warunkowa',
      'S-1',
      'S-2',
      'S-3',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m03_s01',
        titlePl: 'Gesty osoby kierującej ruchem i sygnalizatory S-1..S-7',
        bodyParagraphsPl: <String>[
          'Postawa przodem lub tyłem do nadjeżdżającego pojazdu oznacza zakaz wjazdu na skrzyżowanie, a postawa bokiem zezwala na ruch.',
          'Sygnalizator S-2 z zieloną strzałką wymaga obowiązkowego zatrzymania pojazdu przed sygnalizatorem i ustąpienia pierwszeństwa pieszym oraz pojazdom na drodze poprzecznej.',
        ],
        keyRuleHighlightPl:
            'Sygnalizator kierunkowy S-3 gwarantuje bezkolizyjny przejazd we wskazanym kierunku — nie wolno na nim zawracać, jeśli strzałka wskazuje wyłącznie w lewo.',
        relatedSignCodes: <String>['S-1', 'S-2', 'S-3'],
        wordTrapWarningPl:
            'Podniesiona ręka policjanta oznacza zakaz wjazdu na skrzyżowanie dla wszystkich kierunków (jak żółte światło) i nakaz opuszczenia skrzyżowania przez tych, którzy już na nie wjechali.',
        legalBasisPl: '§ 95–108 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        visualDiagramId: 'police_gestures_6',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module04 = OskModule(
    moduleNumber: 4,
    id: 'osk_module_04',
    titlePl: 'Znaki ostrzegawcze (A-1..A-34) i tabliczki T',
    subtitlePl:
        'Odległości ustawiania znaków ostrzegawczych, zagrożenia na drodze i tabliczki T-1/T-2/T-3',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[2],
    topicKeywordsPl: <String>[
      'znaki ostrzegawcze',
      'odległość',
      'tabliczka T',
      'niebezpieczeństwo',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m04_s01',
        titlePl: 'Zasady ustawiania znaków ostrzegawczych kategorii A',
        bodyParagraphsPl: <String>[
          'Na drogach o dopuszczalnej prędkości powyżej 60 km/h znaki ostrzegawcze ustawia się w odległości 150–300 m od miejsca niebezpiecznego.',
          'Na pozostałych drogach znaki ostrzegawcze umieszcza się w odległości do 100 m przed zagrożeniem.',
        ],
        keyRuleHighlightPl:
            'Znak A-7 (ustąp pierwszeństwa) w obszarze zabudowanym umieszcza się w odległości do 50 m od skrzyżowania, a poza nim do 150 m.',
        relatedSignCodes: <String>['A-7', 'A-5', 'A-15', 'A-30'],
        wordTrapWarningPl:
            'Tabliczka T-1 podaje dokładną odległość do miejsca niebezpiecznego, natomiast T-2 ze strzałkami oznacza długość odcinka drogi, na którym występuje niebezpieczeństwo.',
        legalBasisPl: '§ 3–14 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        visualDiagramId: 'warning_sign_distances',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module05 = OskModule(
    moduleNumber: 5,
    id: 'osk_module_05',
    titlePl: 'Znaki zakazu (B-1..B-44) cz. 1 — ruch, skręt, wyprzedzanie, wymiary',
    subtitlePl:
        'Zakazy ruchu i wjazdu (B-1 vs B-2), zakazy skrętu i zawracania, zakazy wyprzedzania oraz ograniczenia gabarytów',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[3],
    topicKeywordsPl: <String>[
      'znaki zakazu',
      'zakaz wjazdu',
      'zakaz skrętu',
      'zakaz wyprzedzania',
      'masa',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m05_s01',
        titlePl: 'Kluczowe zakazy wjazdu, skrętu i wyprzedzania',
        bodyParagraphsPl: <String>[
          'Znak B-1 zakazuje ruchu w obu kierunkach, natomiast B-2 zakazuje wjazdu wyłącznie od strony umieszczenia znaku.',
          'Znak B-21 (zakaz skręcania w lewo) zabrania również zawracania na najbliższym skrzyżowaniu, podczas gdy B-23 (zakaz zawracania) nie zabrania skrętu w lewo.',
        ],
        keyRuleHighlightPl:
            'Znak B-25 (zakaz wyprzedzania) zabrania wyprzedzania pojazdów silnikowych wielośladowych — nie dotyczy jednośladów (rower, motorower, motocykl jednośladowy).',
        relatedSignCodes: <String>['B-1', 'B-2', 'B-21', 'B-23', 'B-25'],
        wordTrapWarningPl:
            'Znak B-20 STOP wymaga zatrzymania pojazdu w wyznaczonym miejscu lub przed krawędzią jezdni drogi z pierwszeństwem.',
        legalBasisPl: '§ 15–26 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module06 = OskModule(
    moduleNumber: 6,
    id: 'osk_module_06',
    titlePl: 'Znaki zakazu (B) cz. 2 — prędkość, postój i odwoływanie zakazów',
    subtitlePl:
        'Ograniczenia prędkości (B-33, B-43), zatrzymanie i postój (B-35..B-39) oraz twarde reguły odwoływania zakazów',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[3],
    topicKeywordsPl: <String>[
      'odwoływanie zakazów',
      'prędkość',
      'zakaz postoju',
      'zakaz zatrzymywania',
      'B-33',
      'B-35',
      'B-36',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m06_s01',
        titlePl: 'Zakazy postoju B-35/B-36 oraz odwoływanie zakazów',
        bodyParagraphsPl: <String>[
          'Znak B-35 zabrania postoju pojazdu trwającego ponad 1 minutę, natomiast B-36 zabrania nawet 1 sekundy zatrzymania niewynikającego z warunków ruchu.',
          'Zakazy wyrażone znakami B-25, B-26, B-29, B-33, B-35, B-36, B-37 i B-38 obowiązują do najbliższego skrzyżowania, chyba że zostaną wcześniej odwołane.',
        ],
        keyRuleHighlightPl:
            'Skrzyżowanie NIE odwołuje znaków strefowych (np. B-43 strefa ograniczonej prędkości) ani zakazu umieszczonego pod znakiem D-42 (obszar zabudowany).',
        relatedSignCodes: <String>['B-33', 'B-35', 'B-36', 'B-43'],
        wordTrapWarningPl:
            'Połączenie z drogą wewnętrzną lub gruntową nie jest skrzyżowaniem, więc nie odwołuje znaku B-33 ani B-36.',
        legalBasisPl: '§ 27–32 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        visualDiagramId: 'prohibition_cancel_intersection',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module07 = OskModule(
    moduleNumber: 7,
    id: 'osk_module_07',
    titlePl: 'Znaki nakazu (C-1..C-19) i znaki informacyjne (D-1..D-53)',
    subtitlePl:
        'Obowiązki kierujących na znakach nakazu, C-13/C-16, pierwszeństwo D-1/D-2, drogi jednokierunkowe i buspasy',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[4, 5],
    topicKeywordsPl: <String>[
      'znaki nakazu',
      'znaki informacyjne',
      'C-12',
      'C-13',
      'D-1',
      'D-3',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m07_s01',
        titlePl: 'Znaki nakazu kategorii C i informacyjne kategorii D',
        bodyParagraphsPl: <String>[
          'Znaki nakazu C zobowiązują kierującego do jazdy w określonym kierunku, po wyznaczonej stronie przeszkody lub z minimalną prędkością.',
          'Znaki informacyjne D określają status drogi (droga z pierwszeństwem D-1, droga jednokierunkowa D-3, droga bez przejazdu D-4a) oraz miejsca dla uczestników ruchu.',
        ],
        keyRuleHighlightPl:
            'Na znaku C-13/C-16 kreska pozioma oznacza wspólną drogę dla pieszych i rowerzystów, a kreska pionowa rozdzielenie ruchu po odpowiednich stronach.',
        relatedSignCodes: <String>['C-12', 'C-13', 'D-1', 'D-3'],
        wordTrapWarningPl:
            'Znak D-3 (droga jednokierunkowa) nie zwalnia z zakazu zawracania — zawracanie na drodze jednokierunkowej wymagałoby jazdy pod prąd.',
        legalBasisPl: '§ 35–58 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module08 = OskModule(
    moduleNumber: 8,
    id: 'osk_module_08',
    titlePl: 'Znaki kierunku (E), uzupełniające (F), dodatkowe (G), T i poziome (P)',
    subtitlePl:
        'Drogowskazy, znaki przed przejazdami kolejowymi, tabliczki T oraz linie i strzałki poziome P-1..P-25',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[5],
    topicKeywordsPl: <String>[
      'znaki poziome',
      'P-4',
      'P-21',
      'żółte znaki',
      'tabliczki T',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m08_s01',
        titlePl: 'Znaki poziome na jezdni oraz tymczasowe oznakowanie żółte',
        bodyParagraphsPl: <String>[
          'Linia podwójna ciągła P-4 rozdziela pasy ruchu o kierunkach przeciwnych i zabrania przejeżdżania przez nią oraz najeżdżania na nią.',
          'Powierzchnia wyłączona z ruchu (P-21) zabrania wjazdu oraz zatrzymywania się na niej.',
        ],
        keyRuleHighlightPl:
            'Żółte znaki poziome mają pierwszeństwo przed białymi w trakcie robót drogowych i czasowej organizacji ruchu.',
        relatedSignCodes: <String>['P-4', 'P-21', 'G-1a'],
        wordTrapWarningPl:
            'Linia krawędziowa ciągła P-7b nie zakazuje bezwzględnie wjazdu na pobocze, ale zabrania jej przekraczania w celu wyprzedzania.',
        legalBasisPl: '§ 85–94 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        minimumReadSeconds: 30,
      ),
    ],
  );
}
