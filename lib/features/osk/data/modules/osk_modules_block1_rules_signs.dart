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
        'Pełna matryca praw i obowiązków w strefach D-42/D-43, D-40/D-41, D-52/D-53 oraz na drogach wewnętrznych (D-46/D-47)',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[0, 1],
    topicKeywordsPl: <String>[
      'obszar zabudowany',
      'strefa zamieszkania',
      'strefa ruchu',
      'droga wewnętrzna',
      'D-42',
      'D-40',
      'D-52',
      'E-17a',
      'włączanie się do ruchu',
      '20 km/h',
      '50 km/h',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m02_s01',
        titlePl: 'Obszar zabudowany (D-42 / D-43) — prędkość 50 km/h 24/7',
        bodyParagraphsPl: <String>[
          'Znak D-42 „obszar zabudowany” (biała tablica z czarną sylwetką budynków) wyznacza początek obszaru zabudowanego, a D-43 (przekreślony czerwoną linią) jego koniec. Od 1 czerwca 2021 roku w Polsce obowiązuje jednolity limit prędkości 50 km/h przez całą dobę (24/7) — zniesiono dawny przywilej jazdy 60 km/h w godzinach 23:00–5:00.',
          'Wyjątki od limitu 50 km/h wprowadza wyłącznie znak zakazu B-33 „ograniczenie prędkości” (lub znak strefowy B-43). Znak B-33 umieszczony na tym samym słupku pod znakiem D-42 (albo zaraz za wjazdem) może zarówno podwyższyć dopuszczalną prędkość (np. do 70 km/h na dwujezdniowej arterii wylotowej), jak i ją obniżyć (np. do 30 lub 40 km/h).',
          'Uwaga na odwołanie: podniesiony limit ze znaku B-33 (np. 70 km/h) obowiązuje tylko do odwołania znakiem B-34, B-42 albo do najbliższego skrzyżowania — za skrzyżowaniem bez ponownego znaku B-33 wraca ustawowe 50 km/h. Dopuszczalna prędkość w obszarze zabudowanym dotyczy zarówno samochodów osobowych, motocykli, jak i zespołów pojazdów czy autobusów, o ile znak nie wskazuje inaczej.',
        ],
        keyRuleHighlightPl:
            'W obszarze zabudowanym (D-42) obowiązuje limit 50 km/h przez całą dobę (24/7) — chyba że znak B-33 lub B-43 stanowi inaczej.',
        relatedSignCodes: <String>['D-42', 'D-43', 'B-33'],
        wordTrapWarningPl:
            'Stare podręczniki i nieaktualne notatki wspominają o 60 km/h w nocy (23:00–5:00) — na egzaminie WORD w 2026 r. odpowiedź „60 km/h w nocy” jest ZAWSZE błędna!',
        legalBasisPl:
            'Art. 20 ust. 1 Ustawy Prawo o ruchu drogowym (nowelizacja od 1.06.2021 r.) oraz § 58 ust. 3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'Białe domki D-42 = 50 km/h dzień i noc, bez żadnych wyjątków godzinowych.',
        practicalExamplePl:
            'Wjeżdżasz do miasta o godzinie 01:30 w nocy obok znaku D-42. Na egzaminie teoretycznym pada pytanie, czy możesz jechać 60 km/h — poprawna odpowiedź to NIE (obowiązuje 50 km/h).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'D-42 bez znaku B-33: maksymalnie 50 km/h (00:00–24:00)',
            rightLabelPl: 'D-42 + B-33 „70”: jedziesz 70 km/h tylko do najbliższego skrzyżowania lub B-34',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Jazda 60 km/h w nocy po 23:00 w obszarze zabudowanym (przepis uchylony)',
            rightLabelPl: 'Jazda max 50 km/h w nocy lub zgodnie z B-33',
            leftGood: false,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz samochodem osobowym o godzinie 2:00 w nocy przez obszar zabudowany oznaczony znakiem D-42 (brak znaku B-33). Jaka jest dopuszczalna prędkość?',
          optionsPl: <String>[
            '60 km/h, ponieważ jest między 23:00 a 5:00.',
            '50 km/h przez całą dobę.',
            '70 km/h, jeśli jezdnia ma dwa pasy ruchu.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Od 1 czerwca 2021 r. w obszarze zabudowanym obowiązuje limit 50 km/h przez całą dobę, niezależnie od pory dnia i liczby pasów, o ile znak B-33 nie podwyższa limitu.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m02_s02',
        titlePl: 'Zakazy specjalne i przywileje w obszarze zabudowanym',
        bodyParagraphsPl: <String>[
          'Znak D-42 uruchamia nie tylko limit 50 km/h, ale też szereg szczególnych obowiązków i zakazów. Po pierwsze (art. 29 ust. 2 pkt 1 PoRD): w obszarze zabudowanym ZABRANIA SIĘ używania sygnału dźwiękowego (klaksonu), chyba że jest to konieczne w związku z bezpośrednim niebezpieczeństwem.',
          'Po drugie (art. 60 ust. 2 pkt 3 PoRD): zabrania się pozostawiania pracującego silnika podczas postoju na obszarze zabudowanym (czyli powyżej 1 minuty, np. podczas odśnieżania auta na parkingu lub czekania na pasażera; nie dotyczy to jednak pojazdu wykonującego czynności na drodze, np. śmieciarki lub służb).',
          'Po trzecie (art. 24 ust. 7 i art. 46 ust. 3 PoRD): na skrzyżowaniu obowiązuje zakaz wyprzedzania (z wyjątkiem skrzyżowania o ruchu okrężnym lub na którym ruch jest kierowany), a w obszarze zabudowanym na drodze dwukierunkowej o małym ruchu wolno wyjątkowo zatrzymać i zaparkować pojazd przy lewej krawędzi jezdni (z zachowaniem innych zakazów z art. 49). Ponadto w nocy na drodze dostatecznie oświetlonej kierujący nie może używać świateł drogowych.',
        ],
        keyRuleHighlightPl:
            'W obszarze zabudowanym obowiązuje zakaz używania klaksonu (poza bezpośrednim zagrożeniem) oraz zakaz postoju z włączonym silnikiem powyżej 1 minuty.',
        relatedSignCodes: <String>['D-42', 'B-25', 'D-43'],
        wordTrapWarningPl:
            'Kierowca często myli zatrzymanie (do 1 minuty lub wynikające z warunków ruchu — np. korek/światła) z postojem (>1 minuty nie wynikającym z warunków ruchu). W korku nie musisz gasić silnika!',
        legalBasisPl:
            'Art. 24 ust. 7, art. 29 ust. 2 pkt 1, art. 46 ust. 3 oraz art. 60 ust. 2 pkt 3 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'D-42 = Cisza (bez klaksonu) + Czyste powietrze (nie grzej silnika na postoju >1 min) + Lewy brzeg na małym ruchu.',
        practicalExamplePl:
            'Stoisz pod blokiem w obszarze zabudowanym i czekasz 5 minut na znajomego przy włączonym silniku, żeby działała klimatyzacja. Policja ma prawo nałożyć mandat za postój z pracującym silnikiem w obszarze zabudowanym.',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy wolno użyć sygnału dźwiękowego (klaksonu) w obszarze zabudowanym?',
          optionsPl: <String>[
            'Gdy pojazd przed Tobą zbyt wolno rusza na zielonym świetle.',
            'Wyłącznie wtedy, gdy jest to konieczne w związku z bezpośrednim niebezpieczeństwem.',
            'Zawsze przed wyprzedzaniem innego pojazdu na drodze dwupasmowej.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 29 ust. 2 pkt 1 PoRD zakazuje używania sygnału dźwiękowego w obszarze zabudowanym, z jedynym wyjątkiem bezpośredniego niebezpieczeństwa.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m02_s03',
        titlePl: 'Pułapka D-42 vs E-17a (zielona tablica z nazwą miejscowości)',
        bodyParagraphsPl: <String>[
          'To jedna z najczęstszych pułapek na egzaminach państwowych WORD i w pierwszych dniach jazdy po zdaniu prawa jazdy. Zielona tablica z białym napisem nazwy miejscowości (znak E-17a „miejscowość”) oraz jej koniec (E-18a) mają wyłącznie charakter geograficzno-informacyjny.',
          'Znak E-17a NIE oznacza obszaru zabudowanego! Jeśli miniesz wyłącznie zieloną tablicę E-17a na drodze jednojezdniowej poza miastem i nie stoi tam biała tablica D-42 z budynkami, dopuszczalna prędkość dla samochodu osobowego nadal wynosi 90 km/h (a na drodze dwujezdniowej o co najmniej dwóch pasach w każdym kierunku 100 km/h).',
          'Dopiero biała tablica D-42 z czarnym zarysem zabudowań zmienia reżim prawny: obniża limit prędkości do 50 km/h, zakazuje używania klaksonu, zakazuje postoju z pracującym silnikiem i zmienia zasady ustawiania trójkąta ostrzegawczego (0–1 m zamiast 30–50 m). Bardzo często E-17a stoi na początku wsi, a D-42 pojawia się dopiero kilkaset metrów dalej przy pierwszych domach.',
        ],
        keyRuleHighlightPl:
            'Zielona tablica E-17a (nazwa miejscowości) NIE zmienia przepisów ruchu drogowego i NIE obniża prędkości do 50 km/h — robi to wyłącznie biała tablica D-42.',
        relatedSignCodes: <String>['D-42', 'D-43', 'E-17a', 'E-18a'],
        wordTrapWarningPl:
            'W pytaniu WORD widzisz zdjęcie z zieloną tablicą „Kowalewo” (E-17a) i pytanie: „Czy za tym znakiem obowiązuje prędkość 50 km/h?”. Odpowiedź brzmi NIE!',
        legalBasisPl:
            'Art. 20 ust. 1 i 3 PoRD oraz § 58 ust. 3 i § 64 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'Zielona E-17a = tylko geografia (gdzie jesteś). Biała z domkami D-42 = prawo (50 km/h, brak klaksonu).',
        practicalExamplePl:
            'Jedziesz drogą krajową, mijasz zieloną tablicę E-17a z nazwą wsi, ale biały znak D-42 stoi dopiero 400 m dalej przed szkołą. Do znaku D-42 nadal obowiązuje limit właściwy dla drogi poza obszarem zabudowanym (90 km/h).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'D-42 (biała tablica z domkami): limit 50 km/h 24/7',
            rightLabelPl: 'E-17a (zielona z nazwą): limit nadal 90 km/h (lub wg typu drogi)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'D-42: zakaz klaksonu i postoju z pracującym silnikiem >1 min',
            rightLabelPl: 'E-17a: brak zakazu klaksonu i postoju z pracującym silnikiem',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'D-42: trójkąt ostrzegawczy za pojazdem (0–1 m)',
            rightLabelPl: 'E-17a (poza D-42): trójkąt ostrzegawczy 30–50 m za pojazdem',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Zwolnienie z 90 do 50 km/h na widok samej zielonej tablicy E-17a (błąd oceny)',
            rightLabelPl: 'Reagowanie obniżeniem do 50 km/h na znak D-42 lub B-33',
            leftGood: false,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Mijasz wyłącznie zieloną tablicę E-17a z nazwą miejscowości na drodze jednojezdniowej dwukierunkowej. Jaka jest dopuszczalna prędkość dla samochodu osobowego?',
          optionsPl: <String>[
            '50 km/h.',
            '90 km/h.',
            '60 km/h.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak E-17a informuje wyłącznie o wjeździe do miejscowości i nie wyznacza obszaru zabudowanego. Na drodze jednojezdniowej dwukierunkowej poza D-42 obowiązuje 90 km/h.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m02_s04',
        titlePl: 'Strefa zamieszkania (D-40 / D-41) — 5 żelaznych zasad',
        bodyParagraphsPl: <String>[
          'Strefa zamieszkania (niebieski znak D-40 z domkiem, pieszym i samochodem; koniec D-41) to obszar o najwyższym poziomie ochrony pieszych. Obowiązuje w niej 5 żelaznych zasad, które musi znać każdy kandydat na kierowcę.',
          'Zasada 1: Maksymalna dopuszczalna prędkość pojazdu to 20 km/h (niezależnie od pory dnia i szerokości ulicy). Zasada 2: Pieszy może korzystać z całej szerokości drogi (nie musi iść chodnikiem ani poboczem) i ma bezwzględne pierwszeństwo przed pojazdem (kierujący nie może mu utrudniać ruchu).',
          'Zasada 3: Dziecko w wieku poniżej 7 lat może korzystać z drogi w strefie zamieszkania bez opieki osoby starszej (poza strefą zamieszkania wymaga opieki osoby co najmniej 10-letniej — art. 43 ust. 1 i 3 PoRD). Zasada 4: Parkowanie wyłącznie w miejscach wyznaczonych. Zasada 5: Progi zwalniające nie muszą być oznaczane znakami.',
        ],
        keyRuleHighlightPl:
            'W strefie zamieszkania (D-40): max 20 km/h, pieszy ma pierwszeństwo na całej szerokości drogi, a dziecko poniżej 7 lat może poruszać się samo bez opieki.',
        relatedSignCodes: <String>['D-40', 'D-41'],
        wordTrapWarningPl:
            'W strefie zamieszkania pieszy ma pierwszeństwo przed pojazdem nie tylko na przejściu dla pieszych, lecz na CAŁEJ szerokości drogi — trąbienie na pieszego idącego środkiem jezdni w D-40 jest wykroczeniem!',
        legalBasisPl:
            'Art. 2 pkt 16, art. 11 ust. 5, art. 20 ust. 2 oraz art. 43 ust. 3 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'D-40 to „królestwo pieszego”: 20 km/h, cała droga dla pieszego, dzieci <7 lat same, parking tylko w liniach, progi bez znaku.',
        practicalExamplePl:
            'Na egzaminie praktycznym wjeżdżasz w osiedlową uliczkę ze znakiem D-40. Egzaminator natychmiast patrzy na prędkościomierz — przekroczenie 20 km/h lub nieustąpienie osobie idącej jezdnią kończy egzamin wynikiem negatywnym.',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Które stwierdzenie dotyczące strefy zamieszkania (D-40) jest prawdziwe?',
          optionsPl: <String>[
            'Pieszy może iść tylko chodnikiem, jeśli chodnik jest wybudowany.',
            'Dziecko w wieku do 7 lat może korzystać z drogi bez opieki starszej osoby.',
            'Dopuszczalna prędkość wynosi 30 km/h.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 43 ust. 3 PoRD zakaz samodzielnego korzystania z drogi przez dziecko do lat 7 nie dotyczy strefy zamieszkania. Prędkość maksymalna to 20 km/h, a pieszy może korzystać z całej szerokości drogi.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m02_s05',
        titlePl: 'Parkowanie i progi zwalniające w strefie zamieszkania',
        bodyParagraphsPl: <String>[
          'W strefie zamieszkania (D-40) obowiązuje bezwzględny zakaz postoju pojazdów w innym miejscu niż wyznaczone w tym celu (art. 49 ust. 2 pkt 4 PoRD). Nie ma znaczenia, że przy krawężniku nie stoi żaden znak zakazu B-35 ani B-36 — sam znak D-40 zakazuje parkowania poza wyznaczonymi zatokami lub kopertami!',
          'Druga pułapka dotyczy infrastruktury: w strefie zamieszkania urządzenia wymuszające powolną jazdę (progi zwalniające) mogą być umieszczone BEZ znaków ostrzegawczych A-11a „próg zwalniający” i bez oznakowania poziomego P-25. Kierujący ma obowiązek stale obserwować nawierzchnię przy prędkości do 20 km/h.',
          'Trzecia zasada: skrzyżowania wewnątrz strefy zamieszkania są domyślnie skrzyżowaniami równorzędnymi (obowiązuje zasada prawej ręki), chyba że znaki pierwszeństwa stanowią inaczej. Pamiętaj też, że w strefie zamieszkania nie wolno włączać świateł drogowych oraz używać klaksonu poza bezpośrednim niebezpieczeństwem (strefa zamieszkania leży z reguły w obszarze zabudowanym lub rządzi się rygorem ostrożności wobec pieszych).',
        ],
        keyRuleHighlightPl:
            'W strefie zamieszkania wolno parkować WYŁĄCZNIE w miejscach wyznaczonych (nawet bez znaku B-36), a progi zwalniające nie muszą być poprzedzone znakiem A-11a.',
        relatedSignCodes: <String>['D-40', 'B-36', 'A-11a'],
        wordTrapWarningPl:
            'Najczęstszy błąd kursantów na zadaniu „parkowanie” lub w testach: „Nie było znaku zakazu B-36, więc zaparkowałem przy krawężniku w strefie zamieszkania”. To wykroczenie i mandat + 1 punkt karny!',
        legalBasisPl:
            'Art. 49 ust. 2 pkt 4 PoRD oraz pkt 8.1 załącznika nr 4 do Rozporządzenia w sprawie szczegółowych warunków technicznych dla znaków i sygnałów drogowych',
        mnemonicTipPl:
            'W D-40 brak B-36 NIE oznacza pozwolenia na parkowanie — bez wyznaczonego miejsca nie stajesz na postój!',
        practicalExamplePl:
            'Egzaminator prosi o wykonanie parkowania na osiedlu za znakiem D-40. Jeśli staniesz na skraju jezdni bez wymalowanych linii lub tablicy P-18/D-18, zamiast w wyznaczonej zatoce, zadanie zostanie ocenione negatywnie.',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W strefie zamieszkania (D-40) przy jezdni nie ma znaku zakazu zatrzymywania się (B-36) ani postoju (B-35), ale nie ma też wyznaczonych miejsc parkingowych. Czy możesz tam zaparkować na 10 minut?',
          optionsPl: <String>[
            'Tak, pod warunkiem pozostawienia 1,5 m dla pieszych.',
            'Nie — w strefie zamieszkania postój jest dozwolony wyłącznie w miejscach wyznaczonych.',
            'Tak, ale tylko w godzinach nocnych.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 49 ust. 2 pkt 4 PoRD zabrania postoju w strefie zamieszkania w innym miejscu niż wyznaczone w tym celu, nawet przy braku znaków B-35/B-36.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m02_s06',
        titlePl: 'Strefa ruchu (D-52 / D-53) — po co powstała i co w niej obowiązuje?',
        bodyParagraphsPl: <String>[
          'Znak D-52 „strefa ruchu” (biała tablica z czarnym napisem „STREFA RUCHU” i symbolem autka) stawia się na drogach wewnętrznych — najczęściej na dużych parkingach galerii handlowych, hipermarketów, szpitali oraz zamkniętych osiedli. Znak D-53 oznacza koniec strefy ruchu.',
          'Po co powstała strefa ruchu? Przed jej wprowadzeniem na prywatnych parkingach policja i straż miejska miały związane ręce w sprawach drobnych wykroczeń (np. parkowanie na miejscu dla niepełnosprawnych bez uprawnień, jazda bez pasów, rozmowa przez telefon).',
          'W strefie ruchu (D-52) obowiązują WSZYSTKIE przepisy Ustawy Prawo o ruchu drogowym — dokładnie tak samo, jak na drodze publicznej! Oznacza to obowiązek zapinania pasów bezpieczeństwa, zakaz trzymania telefonu w ręku podczas jazdy, obowiązek włączania świateł, zasady pierwszeństwa (np. równorzędne alejki na parkingu = prawa ręka), pełną kontrolę trzeźwości oraz pełne prawo policji i straży miejskiej do wystawiania mandatów i nakładania punktów karnych.',
        ],
        keyRuleHighlightPl:
            'W strefie ruchu (D-52) na drodze wewnętrznej obowiązują WSZYSTKIE przepisy Prawa o ruchu drogowym oraz pełny taryfikator mandatów i punktów karnych.',
        relatedSignCodes: <String>['D-52', 'D-53', 'D-46'],
        wordTrapWarningPl:
            'Nie myl strefy ruchu (D-52) ze strefą zamieszkania (D-40)! W strefie ruchu NIE obowiązuje limit 20 km/h (chyba że stoi B-33) i pieszy NIE ma pierwszeństwa na całej szerokości drogi jak w D-40.',
        legalBasisPl:
            'Art. 1 ust. 1 pkt 1, art. 2 pkt 16a oraz art. 17 ust. 1 pkt 1 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'D-52 „STREFA RUCHU” = pełne Prawo o ruchu drogowym na prywatnym terenie (pasy, telefon, światła, mandaty).',
        practicalExamplePl:
            'Na parkingu pod galerią handlową ze znakiem D-52 jedziesz bez zapiętych pasów lub rozmawiasz przez telefon trzymany w dłoni — patrol policji może ukarać Cię dokładnie takim samym mandatem i punktami karnymi jak w centrum miasta.',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy na parkingu przed centrum handlowym oznaczonym znakiem D-52 „strefa ruchu” musisz mieć zapięte pasy bezpieczeństwa i włączone światła?',
          optionsPl: <String>[
            'Nie, bo to teren prywatny poza drogą publiczną.',
            'Tak, ponieważ w strefie ruchu obowiązują wszystkie przepisy PoRD.',
            'Tylko wtedy, gdy prędkość przekracza 20 km/h.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 1 ust. 1 pkt 1 PoRD przepisy ustawy stosuje się w pełnym zakresie w strefach ruchu (D-52), w tym obowiązek pasów, świateł i zakaz korzystania z telefonu w ręku.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m02_s07',
        titlePl: 'Zwykła droga wewnętrzna (znak D-46 / D-47 bez D-52)',
        bodyParagraphsPl: <String>[
          'Znak D-46 „droga wewnętrzna” (biała tablica z napisem „DROGA WEWNĘTRZNA”) oraz D-47 „koniec drogi wewnętrznej” oznaczają drogę niepubliczną (np. parking przy małym sklepie, dojazd do firmy, prywatną ulicę osiedlową), na której zarządca NIE ustanowił strefy ruchu (brak D-52) ani strefy zamieszkania (brak D-40).',
          'Jakie przepisy obowiązują na takiej zwykłej drodze wewnętrznej? Zgodnie z art. 1 ust. 2 Ustawy Prawo o ruchu drogowym stosuje się tam wyłącznie przepisy w zakresie: 1) koniecznym dla uniknięcia zagrożenia bezpieczeństwa osób, oraz 2) wynikającym ze znaków i sygnałów drogowych ustawionych na tej drodze.',
          'W praktyce oznacza to, że jeśli na zwykłej drodze wewnętrznej (bez D-52) stoi znak B-36 „zakaz zatrzymywania się” lub wyznaczone miejsce dla osoby z niepełnosprawnością (P-24 / D-18a z T-29), musisz ich przestrzegać i policja może ukarać za niestosowanie się do znaków. Jednak bez D-52 na zwykłej drodze wewnętrznej nie ma pełnego reżimu PoRD dla wykroczeń porządkowych (np. brak pasa na prywatnym placu nie jest objęty art. 39, o ile nie stwarza zagrożenia bezpieczeństwa osób). Uwaga: jazda w stanie nietrzeźwości jest przestępstwem lub wykroczeniem wszędzie w ruchu lądowym!',
        ],
        keyRuleHighlightPl:
            'Na zwykłej drodze wewnętrznej (D-46 bez D-52) obowiązują zasady wynikające ze znaków i sygnałów drogowych oraz bezwzględny nakaz unikania zagrożenia bezpieczeństwa osób.',
        relatedSignCodes: <String>['D-46', 'D-47', 'D-52'],
        wordTrapWarningPl:
            'Pułapka WORD: „Na drodze wewnętrznej bez znaku D-52 nie obowiązują żadne przepisy”. FAŁSZ! Obowiązują znaki i sygnały drogowe oraz obowiązek unikania zagrożenia bezpieczeństwa osób (art. 1 ust. 2 PoRD).',
        legalBasisPl:
            'Art. 1 ust. 2 Ustawy Prawo o ruchu drogowym oraz § 58 ust. 5 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'D-46 bez D-52 = 2 reguły: (1) słuchaj znaków na słupkach, (2) nie stwarzaj zagrożenia bezpieczeństwa osób.',
        practicalExamplePl:
            'Wjeżdżasz na prywatny parking firmy oznaczony tylko D-46. Jeśli stoi tam znak B-1 lub B-36, musisz się do niego zastosować, a podczas cofania musisz uważać na bezpieczeństwo ludzi (art. 1 ust. 2 PoRD).',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jakie przepisy PoRD obowiązują na drodze wewnętrznej (D-46), na której NIE ustanowiono strefy ruchu (D-52)?',
          optionsPl: <String>[
            'Żadne, ponieważ jest to teren prywatny.',
            'Przepisy w zakresie koniecznym do uniknięcia zagrożenia bezpieczeństwa osób oraz wynikające ze znaków i sygnałów drogowych.',
            'Wyłącznie zakaz używania klaksonu.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Art. 1 ust. 2 PoRD jasno stanowi, że poza drogami publicznymi, strefami zamieszkania i strefami ruchu przepisy ustawy stosuje się w zakresie unikania zagrożenia bezpieczeństwa osób oraz wynikającym ze znaków i sygnałów drogowych.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m02_s08',
        titlePl: 'Wyjazd z D-41, D-47, D-53 — zawsze włączenie się do ruchu!',
        bodyParagraphsPl: <String>[
          'Niezależnie od tego, czy wyjeżdżasz ze strefy zamieszkania (D-41), ze strefy ruchu (D-53), czy ze zwykłej drogi wewnętrznej (D-47) na drogę publiczną — zgodnie z art. 17 ust. 1 PoRD ZAWSZE WŁĄCZASZ SIĘ DO RUCHU!',
          'Włączanie się do ruchu nakłada na kierującego obowiązek zachowania szczególnej ostrożności oraz ustąpienia pierwszeństwa innemu pojazdowi lub uczestnikowi ruchu. Co najważniejsze na trasie WORD: wyjazd z drogi wewnętrznej lub strefy NIE jest skrzyżowaniem! Nie obowiązuje tu zasada prawej ręki wobec aut na drodze poprzecznej — ustępujesz wszystkim.',
          'Zapamiętaj dokładną kolejność ustępowania podczas wyjazdu przez chodnik i drogę dla rowerów: 1) najpierw pieszym idącym po chodniku/drodze dla pieszych, 2) rowerzystom i użytkownikom hulajnóg na drodze dla rowerów (lub przejeździe), 3) wszystkim pojazdom poruszającym się po jezdni drogi publicznej (zarówno z lewej, jak i z prawej strony). Wyjazd ze strefy (D-41, D-47, D-53) nie odwołuje również wcześniejszych zakazów na drodze głównej dla jadących tą drogą.',
        ],
        keyRuleHighlightPl:
            'Wyjazd ze strefy zamieszkania (D-41), strefy ruchu (D-53) lub drogi wewnętrznej (D-47) na drogę publiczną to ZAWSZE włączanie się do ruchu — ustępujesz pieszym, rowerzystom i wszystkim pojazdom!',
        relatedSignCodes: <String>['D-41', 'D-47', 'D-53', 'A-7'],
        wordTrapWarningPl:
            'Na skrzyżowaniu z wyjazdem z parkingu galerii (D-53) lub osiedla (D-41) nie ma znaku A-7, a kierowcy często sądzą, że skoro jadący z lewej strony nie ma pierwszeństwa, to obowiązuje prawa ręka. BŁĄD — wyjeżdżając z D-41/D-47/D-53 ustępujesz WSZYSTKIM!',
        legalBasisPl:
            'Art. 17 ust. 1 pkt 1–2 oraz ust. 2 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            '41, 47, 53 = wyjazd ze strefy = włączenie się do ruchu = puszczasz KAŻDEGO (pieszy → rower → auto z lewej i prawej).',
        practicalExamplePl:
            'Wyjeżdżasz z parkingu hipermarketu za znakiem D-53 i skręcasz w prawo. Brak znaku A-7 nie zwalnia Cię z ustąpienia pieszym na chodniku, rowerom na ścieżce oraz samochodom nadjeżdżającym z lewej strony.',
        visualDiagramId: 'prohibition_cancel_intersection',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Wyjeżdżasz ze strefy zamieszkania (mijasz znak D-41) na drogę publiczną, na której nie ma żadnych znaków pierwszeństwa. Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Ty, przed pojazdami nadjeżdżającymi z Twojej lewej strony (zasada prawej ręki).',
            'Wszystkie pojazdy i inni uczestnicy ruchu na drodze publicznej, ponieważ włączasz się do ruchu.',
            'Tylko pojazdy szynowe.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Wyjazd ze strefy zamieszkania (D-41), strefy ruchu (D-53) oraz drogi wewnętrznej (D-47) jest włączaniem się do ruchu (art. 17 PoRD). Nie jest to skrzyżowanie równorzędne.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m02_s09',
        titlePl: 'Wielka Tabela Porównawcza 4 Stref (D-42, D-40, D-52, D-46)',
        bodyParagraphsPl: <String>[
          'Zestawienie wszystkich czterech stref w jednym miejscu pozwala błyskawicznie porównać limity prędkości, prawa pieszych, zasady parkowania, uprawnienia policji do nakładania mandatów oraz status prawny wyjazdu.',
          'Zwróć szczególną uwagę na kontrast między strefą zamieszkania (D-40) a strefą ruchu (D-52): obie mogą znajdować się na terenie osiedla lub parkingu, ale D-40 daje pieszym pełną szerokość drogi i limit 20 km/h, podczas gdy D-52 przenosi na teren prywatny zwykłe reguły drogi publicznej.',
        ],
        keyRuleHighlightPl:
            'Prędkość: D-42 = 50 km/h | D-40 = 20 km/h | D-52 = wg drogi/znaków (50 w mieście) | D-46 = znaki + bezpieczeństwo. Wyjazd z D-41, D-53 i D-47 = zawsze włączenie się do ruchu.',
        relatedSignCodes: <String>['D-42', 'D-40', 'D-52', 'D-46'],
        wordTrapWarningPl:
            'Na egzaminie często łączy się dwie cechy z różnych stref (np. „w strefie ruchu D-52 obowiązuje 20 km/h” albo „w obszarze zabudowanym pieszy ma pierwszeństwo na całej jezdni”). Zawsze weryfikuj dokładnie znak!',
        legalBasisPl:
            'Art. 1, art. 11, art. 17, art. 20 oraz art. 49 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'D-42 (Miasto: 50) • D-40 (Pieszy Król: 20 + linie) • D-52 (Pełne PoRD na parkingu) • D-46 (Znaki + Bezpieczeństwo).',
        practicalExamplePl:
            'Przed każdym egzaminem wewnętrznym w OSK przejrzyj poniższą tabelę — pokrywa ona 100% pytań porównawczych z działu stref ruchu.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'D-42 Obszar zabudowany: max 50 km/h 24/7 | Pieszy: pierwszeństwo na przejściu i wchodząc',
            rightLabelPl:
                'D-40 Strefa zamieszkania: max 20 km/h | Pieszy: pierwszeństwo na CAŁEJ szerokości drogi',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'D-52 Strefa ruchu: prędkość wg PoRD/znaków | Parkowanie: jak na drodze publicznej | Pełne mandaty',
            rightLabelPl:
                'D-46 Droga wewnętrzna (bez D-52): tylko znaki + unikanie zagrożenia | Wyjazd z D-41/D-53/D-47: włączenie do ruchu',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Parkowanie D-40: WYŁĄCZNIE wyznaczone miejsca (nawet bez znaku B-36)',
            rightLabelPl:
                'Parkowanie D-42: zgodnie z art. 46–49 (można przy krawędzi, jeśli brak zakazów)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Wyjazd z D-42 (mijasz D-43): NIE jest włączeniem do ruchu (jedziesz dalej drogą publiczną)',
            rightLabelPl:
                'Wyjazd z D-41, D-53, D-47 na drogę publiczną: ZAWSZE włączenie się do ruchu (ustępujesz wszystkim)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m02_s10',
        titlePl: 'Najczęstsze scenariusze WORD ze stref ruchu i zamieszkania',
        bodyParagraphsPl: <String>[
          'Scenariusz 1 (Wyjazd z zatoki WORD lub parkingu galerii za D-53): Nawet jeśli nikt nie stoi z tabliczką A-7, wyjazd za znakiem D-53 na jezdnię ulicy miejskiej jest włączaniem się do ruchu. Nie wymuszaj pierwszeństwa na autach nadjeżdżających z lewej strony ani na rowerzystach na drodze dla rowerów.',
          'Scenariusz 2 (Osiedle egzaminacyjne ze znakiem D-40): Egzaminator kieruje Cię w strefę zamieszkania i prosi o zaparkowanie „w dowolnym bezpiecznym miejscu”. Uwaga — w D-40 nie ma „dowolnego” miejsca! Musisz szukać wyłącznie wyznaczonych stanowisk (linie na asfalcie lub znak D-18) i pilnować licznika poniżej 20 km/h oraz progów bez znaków A-11a.',
          'Scenariusz 3 (Droga wylotowa z miasta: D-43 vs E-18a): Mijasz zieloną tablicę z przekreśloną nazwą miejscowości (E-18a), ale biała tablica D-43 stoi dopiero za 300 metrów. Do znaku D-43 nadal jedziesz maksymalnie 50 km/h! Przyspieszenie do 90 km/h przed D-43 to natychmiastowe przekroczenie prędkości o 40 km/h na egzaminie.',
        ],
        keyRuleHighlightPl:
            'Na trasie WORD zawsze rozróżniaj D-42/D-43 od E-17a/E-18a, w D-40 jedź max 20 km/h i parkuj tylko w wyznaczonych miejscach, a wyjeżdżając z D-41/D-47/D-53 ustąp wszystkim.',
        relatedSignCodes: <String>['D-40', 'D-41', 'D-42', 'D-43', 'D-52', 'D-53', 'E-17a', 'E-18a'],
        wordTrapWarningPl:
            'Przekroczenie 20 km/h w strefie zamieszkania lub przyspieszenie do 90 km/h po minięciu samej zielonej tablicy E-18a przed znakiem D-43 to jedne z najszybszych przyczyn przerwania egzaminu praktycznego WORD.',
        legalBasisPl:
            'Art. 17, art. 20 oraz art. 49 Ustawy PoRD i Załącznik nr 2 Rozporządzenia w sprawie egzaminowania osób ubiegających się o uprawnienia do kierowania pojazdami',
        mnemonicTipPl:
            '3 złote nawyki w mieście WORD: 1) Szukaj białej D-42/D-43, nie zielonej E-17a; 2) W D-40: 20 km/h i linie; 3) Wyjazd ze strefy = puszczasz wszystkich.',
        practicalExamplePl:
            'Gdy egzaminator mówi „proszę wyjechać z placu/parkingu w lewo”, zanim ruszysz, spójrz na słupek przy wyjeździe — znak D-41, D-47 lub D-53 przypomni Ci o pełnym ustąpieniu pieszym, rowerom i pojazdom z obu kierunków.',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Wyjeżdżasz z miasta i mijasz przekreśloną zieloną tablicę miejscowości E-18a, ale biały przekreślony znak obszaru zabudowanego D-43 stoi dopiero 300 metrów dalej. Kiedy możesz przyspieszyć do 90 km/h?',
          optionsPl: <String>[
            'Od razu za zieloną tablicą E-18a.',
            'Dopiero po minięciu znaku D-43 „koniec obszaru zabudowanego”.',
            'Wystarczy minąć ostatni budynek mieszkalny.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Dopóki nie miniesz białej przekreślonej tablicy D-43, nadal znajdujesz się w obszarze zabudowanym i obowiązuje limit 50 km/h (lub inny wskazany znakiem B-33).',
        ),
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
