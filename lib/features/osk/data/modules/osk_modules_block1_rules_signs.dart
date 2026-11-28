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
    relatedThematicCategoryIndices: <int>[7, 12, 6],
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
        relatedSignCodes: <String>['C-13', 'C-16', 'P-4'],
        wordTrapWarningPl:
            'Na drodze oznaczonej znakiem C-13/16 (droga dla pieszych i rowerów) z poziomą kreską rowerzysta ma swój wydzielony pas, ale przy znaku bez rozdzielenia kierunków (kreska pozioma) musi ustępować pierwszeństwa pieszym!',
        legalBasisPl:
            'Art. 2 pkt 1, 4a, 5, 6, 7, 8 oraz art. 33 ust. 5 i art. 33a PoRD',
        mnemonicTipPl:
            'Jezdnia = pojazdy. Pobocze = awaria lub pieszy/rower, nigdy pas szybkiej jazdy. Chodnik (droga dla pieszych) = pieszy jest królem.',
        practicalExamplePl:
            'Na egzaminie WORD nie zjeżdżaj prawymi kołami na utwardzone pobocze, by „puścić” szybsze auto z tyłu — jazda samochodem po poboczu wzdłuż drogi to błąd egzaminacyjny.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Rower na chodniku: opieka nad dzieckiem <= 10 lat, chodnik >= 2 m przy drodze > 50 km/h (brak DDR) lub skrajna pogoda',
            rightLabelPl:
                'Jazda samochodem osobowym wzdłuż po poboczu lub wyprzedzanie poboczem',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Ruszenie spod sygnalizatora na zielonym świetle = kontynuacja jazdy (nie włączasz się do ruchu)',
            rightLabelPl:
                'Wyjazd z posesji, stacji, drogi gruntowej, D-41/D-47/D-53 lub zajezdni = włączanie się do ruchu (ustępujesz każdemu)',
            leftGood: true,
            rightGood: true,
          ),
        ],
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
        relatedSignCodes: <String>['D-3', 'D-7', 'D-9', 'P-1'],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Szczególna ostrożność przed D-6, skrzyżowaniem i przy zmianie pasa + reakcja na błąd innego kierowcy',
            rightLabelPl:
                'Ślepe egzekwowanie pierwszeństwa („mam D-1, więc nie zwalniam mimo zagrożenia”)',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Zielone światło S-1 + znak B-20 STOP: jedziesz płynnie bez zatrzymywania przed znakiem STOP',
            rightLabelPl:
                'Żółte migające (awaria świateł) + znak B-20 STOP: obowiązkowe pełne zatrzymanie przed linią P-12',
            leftGood: true,
            rightGood: true,
          ),
        ],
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
          'Pamiętaj też o zasadzie ograniczonego zaufania (art. 4) oraz ruchu prawostronnym (art. 16): na każdej drodze wielopasmowej po zakończeniu wyprzedzania wracasz na prawy pas ruchu, a przed każdym manewrem sprawdzasz lusterka i martwe pole.',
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Osoba pchająca rower / dziecko <= 10 lat na rowerze z opiekunem / UWR = PIESZY',
            rightLabelPl:
                'Dorosły na rowerze lub e-hulajnodze = KIERUJĄCY (ale nie kierowca pojazdu silnikowego)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Policjant stoi do Ciebie bokiem i daje sygnał zezwalający na wjazd, mimo że sygnalizator S-1 nadaje światło czerwone i stoi znak B-20 STOP. Co robisz?',
          optionsPl: <String>[
            'Wjeżdżam na skrzyżowanie z zachowaniem ostrożności, bo polecenia kierującego ruchem stoją najwyżej w hierarchii art. 5 PoRD.',
            'Zatrzymuję się przed czerwonym światłem i czekam na zmianę sygnału S-1.',
            'Zatrzymuję się obowiązkowo przed znakiem B-20 STOP.',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Polecenia i sygnały osoby kierującej ruchem (szczebel 1 z art. 5 PoRD) mają pierwszeństwo zarówno przed sygnałami świetlnymi, jak i przed znakami drogowymi.',
        ),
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
    relatedThematicCategoryIndices: <int>[3, 14, 12],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Zatrzymanie w korku lub na światłach z włączonym silnikiem (wynika z ruchu)',
            rightLabelPl:
                'Postój > 1 minuty w obszarze zabudowanym z pracującym silnikiem lub trąbienie bez zagrożenia',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'D-40: max 20 km/h, pieszy idzie całą szerokością drogi i ma pierwszeństwo, dziecko < 7 lat bez opieki',
            rightLabelPl:
                'Wymuszanie zjazdu pieszego na bok lub jazda 30–40 km/h w strefie zamieszkania',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Postój w D-40 wyłącznie na wyznaczonych stanowiskach (D-18 / P-18) + gotowość na nieoznakowane progi',
            rightLabelPl:
                'Parkowanie przy krawężniku w D-40 poza wyznaczonym miejscem („bo nie było znaku B-36”)',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'W strefie ruchu (D-52): zapięte pasy, włączone światła, zasada prawej ręki na alejkach bez znaków',
            rightLabelPl:
                'Traktowanie parkingu z D-52 jak prywatnego placu bez obowiązku pasów czy zakazu telefonu',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Na drodze wewnętrznej (D-46): bezwzględne stosowanie się do znaków i unikanie zagrożenia osób',
            rightLabelPl:
                'Ignorowanie znaku B-36 lub miejsca dla niepełnosprawnych (T-29) na drodze wewnętrznej',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Kolejność przy wyjeździe z D-41/D-47/D-53: 1. Piesi na chodniku -> 2. Rowery na DDR -> 3. Pojazdy na jezdni',
            rightLabelPl:
                'Stosowanie zasady prawej ręki przy wyjeździe z parkingu (D-53) lub osiedla (D-41) bez znaku A-7',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
          'Na egzaminie teoretycznym i praktycznym WORD zawsze zaczynaj od odczytania znaku wjazdowego i wyjazdowego: wyjazd z D-41, D-53 i D-47 jest zawsze włączaniem się do ruchu (art. 17 PoRD), co wymaga bezwzględnego ustąpienia pierwszeństwa wszystkim uczestnikom ruchu na drodze publicznej.',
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
        visualDiagramId: 'zones_speed_hierarchy',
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
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czym różni się strefa ruchu (D-52) od strefy zamieszkania (D-40)?',
          optionsPl: <String>[
            'W strefie ruchu D-52 obowiązują standardowe przepisy jak na drodze publicznej (np. 50 km/h w mieście), a w D-40 limit wynosi 20 km/h i pieszy ma pierwszeństwo na całej drodze.',
            'W obu strefach obowiązuje limit 20 km/h i zakaz parkowania poza wyznaczonymi miejscami.',
            'Wyjazd ze strefy ruchu D-53 tworzy skrzyżowanie równorzędne z drogą publiczną.',
          ],
          correctOptionIndex: 0,
          explanationPl:
              'Strefa ruchu (D-52) rozciąga pełne przepisy PoRD na drogę wewnętrzną, natomiast strefa zamieszkania (D-40) wprowadza limit 20 km/h, pierwszeństwo pieszego na całej drodze oraz parkowanie wyłącznie w wyznaczonych miejscach.',
        ),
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
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Przyspieszenie do 90 km/h dopiero za białą przekreśloną tablicą D-43',
            rightLabelPl:
                'Przyspieszenie powyżej 50 km/h tuż za zieloną przekreśloną tablicą E-18a przed D-43',
            leftGood: true,
            rightGood: false,
          ),
        ],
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
        'Uprawnione służby (art. 6 PoRD), 6 postaw policjanta, sygnalizatory S-1..S-7, strzałka warunkowa S-2, tramwaje SB, przejazdy i awaria świateł',
    legalHoursCount: 2,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[5, 6],
    topicKeywordsPl: <String>[
      'policjant',
      'kierujący ruchem',
      'sygnalizacja świetlna',
      'strzałka warunkowa',
      'S-1',
      'S-2',
      'S-3',
      'S-4',
      'S-5',
      'S-6',
      'S-7',
      'SB',
      'żółte migające',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m03_s01',
        titlePl: 'Kto ma prawo kierować ruchem w Polsce? (art. 6 PoRD)',
        bodyParagraphsPl: <String>[
          'Polecenia i sygnały dawane przez osobę kierującą ruchem stoją na samym szczycie hierarchii norm (art. 5 PoRD) — są ważniejsze niż sygnalizacja świetlna i znaki drogowe. Dlatego musisz dokładnie wiedzieć, kto w Polsce ma ustawowe prawo wydawać takie polecenia.',
          'Zgodnie z art. 6 ust. 1 Prawa o ruchu drogowym polecenia i sygnały może dawać: policjant, żołnierz Żandarmerii Wojskowej (ŻW) lub wojskowego organu porządkowego, funkcjonariusz Straży Granicznej, inspektor Inspekcji Transportu Drogowego (ITD), umundurowany funkcjonariusz Służby Celno-Skarbowej oraz strażnik gminny (miejski).',
          'Prawo do dawania poleceń lub sygnałów w ściśle określonym zakresie mają także: pracownik kolejowy na przejeździe kolejowym, osoba działająca w imieniu zarządcy drogi lub osoba wykonująca roboty na drodze (np. kierująca ruchem wahadłowym), osoba nadzorująca bezpieczne przejście dzieci przez jezdnię (tzw. „Stopek” / Agatka), kierowca autobusu szkolnego w miejscach zatrzymania tego autobusu, a także strażak Państwowej Straży Pożarnej lub członek Ochotniczej Straży Pożarnej i ratownik górski/medyczny podczas akcji ratowniczej oraz osoba pilotująca pojazd nienormatywny.',
        ],
        keyRuleHighlightPl:
            'Każda osoba uprawniona w art. 6 PoRD (od policjanta, ŻW, SG i straży miejskiej, po pracownika robót drogowych, „Stopka”, kierowcę autobusu szkolnego i strażaka podczas akcji) musi być wyraźnie widoczna (elementy odblaskowe) i dawać czytelne sygnały.',
        relatedSignCodes: <String>['A-14', 'D-6', 'A-17'],
        wordTrapWarningPl:
            'W pytaniach WORD często pojawia się haczyk o pracownika robót drogowych lub „Stopka” przy szkole — oni również są osobami uprawnionymi do kierowania ruchem na podstawie art. 6 PoRD i musisz bezwzględnie wykonać ich polecenie zatrzymania!',
        legalBasisPl:
            'Art. 5 ust. 1 oraz art. 6 ust. 1 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Służby mundurowe (Policja, ŻW, SG, ITD, Służba Celno-Skarbowa, Straż Miejska) + 4 sytuacje specjalne: Roboty drogowe, Przejście dzieci („Stopek”), Autobus szkolny, Akcja ratownicza (Strażak).',
        practicalExamplePl:
            'Na trasie egzaminacyjnej WORD w pobliżu szkoły osoba w kamizelce odblaskowej z tarczą STOP („Stopek”) wchodzi na przejście — egzaminator wymaga pełnego zatrzymania się przed przejściem, nawet jeśli sygnalizacja nie działa lub masz pierwszeństwo z D-1.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Uprawnieni z art. 6: Policjant, ŻW, SG, ITD, Straż Miejska, pracownik robót drogowych, „Stopek”, kierowca autobusu szkolnego, strażak w akcji',
            rightLabelPl:
                'Nieuprawnieni: przypadkowy przechodzień, ochroniarz parkingu bez upoważnienia na drodze publicznej, inny kierowca machający ręką',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy pracownik wykonujący roboty drogowe (prawidłowo oznakowany w kamizelce odblaskowej i z tarczą) ma prawo kierować ruchem wahadłowym na drodze publicznej?',
          optionsPl: <String>[
            'Nie, ruchem drogowym może kierować wyłącznie policjant lub strażak.',
            'Tak — art. 6 ust. 1 PoRD wprost uprawnia osobę wykonującą roboty na drodze do dawania poleceń i sygnałów.',
            'Tak, ale tylko na drogach wewnętrznych poza obszarem zabudowanym.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 6 ust. 1 pkt 5 PoRD osoba wykonująca roboty na drodze (działająca w imieniu zarządcy drogi) jest uprawniona do dawania poleceń i sygnałów uczestnikom ruchu.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m03_s02',
        titlePl: '6 Postaw Policjanta na skrzyżowaniu (Diagram 1:1)',
        bodyParagraphsPl: <String>[
          'Kiedy policjant wchodzi na środek skrzyżowania i kieruje ruchem, jego postawa ciała zastępuje światła sygnalizatora. Najważniejsza zasada jest geometryczna i intuicyjna: ciało policjanta tworzy „ścianę” albo „korytarz”.',
          '1–2) Postawa PRZODEM lub TYŁEM do nadjeżdżającego pojazdu (niezależnie czy ręce są opuszczone, czy rozłożone poziomo w bok) oznacza BEZWZGLĘDNY ZAKAZ WJAZDU na skrzyżowanie — działa dokładnie tak jak czerwone światło. 3–4) Postawa BOKIEM do nadjeżdżającego pojazdu (ręce opuszczone wzdłuż tułowia lub wyciągnięte poziomo wzdłuż kierunku jazdy) oznacza ZEZWOLENIE NA WJAZD — działa jak światło zielone.',
          '5) RĘKA PODNIESIONA PIONOWO DO GÓRY oznacza UWAGĘ i ZMIANĘ KIERUNKU RUCHU (odpowiednik światła żółtego): zakazuje wjazdu na skrzyżowanie dla wszystkich kierunków (chyba że zatrzymanie wymagałoby gwałtownego hamowania), a pojazdy znajdujące się już na skrzyżowaniu muszą je opuścić. 6) Przywołanie konkretnego pojazdu ręką (ruch dłonią w swoją stronę) albo wskazanie kierunku tarczą lub latarką ze światłem czerwonym pozwala lub nakazuje jazdę/zatrzymanie konkretnemu kierującemu.',
        ],
        keyRuleHighlightPl:
            'Przód i tył policjanta = STÓJ (czerwone). Bok policjanta = JEDŹ (zielone). Ręka podniesiona do góry = ZMIANA / UWAGA (żółte dla wszystkich kierunków).',
        relatedSignCodes: <String>['S-1', 'A-29', 'P-14'],
        wordTrapWarningPl:
            'Gdy policjant stoi bokiem z rękami rozłożonymi poziomo, kierowcy jadący od strony jego piersi i pleców mają ZAKAZ wjazdu — wielu kursantów myli rozłożone ręce z zezwoleniem z każdej strony!',
        legalBasisPl:
            '§ 108 Rozporządzenia w sprawie znaków i sygnałów drogowych (ZSD)',
        mnemonicTipPl:
            'Wyobraź sobie policjanta jako zaporę: jego pierś i plecy to ściana (STOP), a wzdłuż jego ramion płynie rzeka aut (JEDŹ). Ręka w górę = jak żółte światło przed zmianą.',
        practicalExamplePl:
            'Na dużym skrzyżowaniu podczas awarii świateł policjant podnosi prawą rękę pionowo do góry — zatrzymujesz się przed linią P-14, nawet jeśli sekundę wcześniej stał do Ciebie bokiem.',
        visualDiagramId: 'police_gestures_6',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Bokiem do Ciebie (ręce w dół lub poziomo): możesz wjechać na skrzyżowanie (jak zielone)',
            rightLabelPl:
                'Przodem lub tyłem do Ciebie: bezwzględny zakaz wjazdu (jak czerwone)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Ręka pionowo w górę: zatrzymaj się przed skrzyżowaniem (jak żółte), chyba że gwałtowne hamowanie',
            rightLabelPl:
                'Wjeżdżanie na skrzyżowanie przy podniesionej ręce policjanta, gdy możesz bezpiecznie stanąć',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Policjant stoi na środku skrzyżowania przodem do Ciebie, a obie ręce ma wyciągnięte poziomo w boki. Co to oznacza dla Twojego kierunku jazdy?',
          optionsPl: <String>[
            'Zezwolenie na wjazd i skręt w prawo.',
            'Zakaz wjazdu na skrzyżowanie (odpowiednik czerwonego światła).',
            'Nakaz jazdy wyłącznie prosto.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Postawa przodem lub tyłem (niezależnie od tego, czy ręce są opuszczone, czy rozłożone poziomo) oznacza bezwzględny zakaz wjazdu na skrzyżowanie.',
        ),
        minimumReadSeconds: 40,
      ),
      OskLessonSlide(
        id: 'osk_m03_s03',
        titlePl: 'Skręt w lewo i ruch tramwajów przy kierowaniu ruchem przez policjanta',
        bodyParagraphsPl: <String>[
          'Częsty błąd na egzaminie teoretycznym dotyczy skrętu w lewo w obecności policjanta. Gdy policjant stoi do Ciebie BOKIEM, otwiera ruch nie tylko Tobie, lecz równocześnie pojazdom jadącym z naprzeciwka (bo do nich również stoi drugim bokiem!).',
          'Oznacza to sytuację identyczną jak przy ogólnym świetle zielonym S-1: możesz wjechać na skrzyżowanie, ale skręcając w lewo masz obowiązek ustąpić pierwszeństwa pojazdom jadącym z naprzeciwka prosto lub skręcającym w prawo, a także pieszym przechodzącym przez jezdnię drogi poprzecznej, w którą skręcasz.',
          'Wyjątkiem jest sytuacja, gdy policjant wyraźnym gestem ręki zatrzyma kierunek przeciwny i przywoła wyłącznie Twój pojazd do wykonania skrętu w lewo. Pamiętaj również o tramwajach: polecenia policjanta obowiązują motorniczego na równi z kierowcami — tramwaj musi się zatrzymać przed przodem/tyłem policjanta i podniesioną ręką, a przy otwarciu ruchu bokiem stosuje się ogólne zasady pierwszeństwa dla pojazdów szynowych na skrzyżowaniu z ruchem otwartym.',
        ],
        keyRuleHighlightPl:
            'Postawa bokiem policjanta otwiera oba przeciwne kierunki jednocześnie — skręcając w lewo, nadal ustępujesz pojazdom jadącym z naprzeciwka prosto i w prawo!',
        relatedSignCodes: <String>['S-1', 'D-6', 'A-21'],
        wordTrapWarningPl:
            'Uwaga na podchwytliwe pytanie WORD: „Policjant stoi do Ciebie bokiem. Czy skręcając w lewo masz pierwszeństwo przed pojazdem z naprzeciwka jadącym prosto?” Odpowiedź brzmi: NIE!',
        legalBasisPl:
            'Art. 5 ust. 1, art. 25 ust. 1 i art. 26 ust. 2 Ustawy PoRD oraz § 108 ZSD',
        mnemonicTipPl:
            'Bok policjanta = ogólne zielone S-1 dla Ciebie i dla naprzeciwka. Skręt w lewo zawsze wymaga puszczenia tych z naprzeciwka, chyba że policjant ręką wskaże inaczej.',
        practicalExamplePl:
            'Wjeżdżasz na skrzyżowanie przy postawie bokiem policjanta, chcąc skręcić w lewo. Zatrzymujesz się na środku skrzyżowania (zostawiając miejsce dla tych z przeciwka), przepuszczasz auta jadące z przeciwka prosto i dopiero kończysz skręt.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Policjant stoi bokiem + skręcasz w lewo: puszczasz jadących z przeciwka prosto/w prawo oraz pieszych',
            rightLabelPl:
                'Zajechanie drogi autom z przeciwka przy skręcie w lewo („bo policjant otworzył ruch”)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Policjant stoi do Ciebie bokiem z opuszczonymi rękami. Zamierzasz skręcić w lewo, a z naprzeciwka zbliża się samochód jadący prosto. Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Ty, ponieważ policjant otworzył Ci ruch.',
            'Samochód jadący z naprzeciwka prosto — ma on również otwarty ruch drugim bokiem policjanta.',
            'Ten, kto pierwszy wjedzie na środek skrzyżowania.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Postawa bokiem otwiera jednocześnie oba przeciwne kierunki jazdy, więc przy skręcie w lewo obowiązuje zasada ustąpienia pojazdom jadącym z naprzeciwka prosto lub w prawo.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m03_s04',
        titlePl: 'Sygnalizator ogólny S-1 — znaczenie wszystkich 4 kombinacji świateł',
        bodyParagraphsPl: <String>[
          'Sygnalizator ogólny S-1 jest podstawowym sygnalizatorem na polskich skrzyżowaniach. Nadaje sygnały w czterech sekwencyjnych kombinacjach, z których każda ma precyzyjne znaczenie prawne określone w § 95 Rozporządzenia w sprawie znaków i sygnałów drogowych.',
          '1) Światło ZIELONE oznacza zezwolenie na wjazd za sygnalizator (jednak nie zwalnia z zakazu wjazdu na skrzyżowanie, jeśli na nim lub za nim nie ma miejsca do kontynuowania jazdy — art. 25 ust. 4 PoRD). 2) Światło ŻÓŁTE oznacza ZAKAZ wjazdu za sygnalizator — wolno przejechać WYŁĄCZNIE wtedy, gdy w chwili zapalenia się tego sygnału pojazd znajduje się tak blisko sygnalizatora, że nie może być zatrzymany przed nim bez gwałtownego hamowania!',
          '3) Światło CZERWONE oznacza bezwzględny zakaz wjazdu za sygnalizator (zatrzymujesz się przed linią P-14, a gdy jej brak — przed sygnalizatorem). 4) Światło CZERWONE i ŻÓŁTE nadawane JEDNOCZEŚNIE również oznacza ZAKAZ wjazdu za sygnalizator — zapowiada jedynie, że za chwilę zapali się sygnał zielony. Ruszanie przed zgaśnięciem czerwonego i żółtego to wykroczenie i oblany egzamin WORD!',
        ],
        keyRuleHighlightPl:
            'Żółte światło oznacza ZAKAZ wjazdu (wyjątek: brak możliwości zatrzymania bez gwałtownego hamowania). Czerwone + żółte jednocześnie nadal oznacza ZAKAZ ruszania i wjazdu za sygnalizator!',
        relatedSignCodes: <String>['S-1', 'P-14', 'A-29'],
        wordTrapWarningPl:
            'Częsta pułapka: „Czy sygnał czerwony i żółty jednocześnie zezwala na ruszenie pojazdem i powolne zbliżanie się do środka skrzyżowania?” — NIE! Dopiero samo światło zielone zezwala na wjazd za sygnalizator.',
        legalBasisPl:
            '§ 95 ust. 1–2 Rozporządzenia w sprawie znaków i sygnałów drogowych oraz art. 25 ust. 4 PoRD',
        mnemonicTipPl:
            '4 stany S-1: Zielone = JEDŹ (gdy masz miejsce za skrzyżowaniem); Żółte = STÓJ (chyba że gwałtowne hamowanie); Czerwone = STÓJ; Czerwone+Żółte = PRZYGOTUJ BIEG, ALE STOISZ!',
        practicalExamplePl:
            'Na egzaminie WORD stoisz jako pierwszy przed linią P-14. Zapala się czerwone z żółtym — wrzucasz pierwszy bieg, ale nie puszczasz sprzęgła przed zapaleniem się samego zielonego światła.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Samo zielone światło S-1 (gdy jest miejsce za skrzyżowaniem): wjazd dozwolony',
            rightLabelPl:
                'Czerwone + żółte jednocześnie: ZAKAZ wjazdu za sygnalizator (zapowiedź zielonego)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Żółte światło, gdy hamowanie byłoby gwałtowne i groziło najechaniem z tyłu: przejazd dopuszczalny',
            rightLabelPl:
                'Przyspieszanie na żółtym z dużej odległości, by „zdążyć przed czerwonym”: wykroczenie i przerwanie egzaminu',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Stoisz przed linią zatrzymania P-14 na skrzyżowaniu z sygnalizatorem S-1. Zapala się jednocześnie światło czerwone i żółte. Co możesz zrobić?',
          optionsPl: <String>[
            'Możesz powoli wjechać za linię P-14, jeśli poprzeczne auta już stanęły.',
            'Musisz pozostać przed sygnalizatorem — sygnał nadal zabrania wjazdu, zapowiada tylko zmianę na zielone.',
            'Możesz przejechać skrzyżowanie tylko skręcając w prawo.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 95 ust. 1 pkt 4 ZSD sygnał czerwony i żółty nadawane jednocześnie oznaczają zakaz wjazdu za sygnalizator oraz informują, że za chwilę zapali się sygnał zielony.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m03_s05',
        titlePl: 'Sygnalizator S-2 z zieloną strzałką warunkową — 3 bezwzględne warunki!',
        bodyParagraphsPl: <String>[
          'Sygnalizator S-2 (czerwone światło z dodatkową zieloną strzałką skierowaną w prawo lub w lewo) daje możliwość warunkowego wykonania skrętu mimo czerwonego światła, ale wyłącznie po spełnieniu TRZECH bezwzględnych warunków ustawowych (§ 96 ZSD). Brak choćby jednego z nich to błąd krytyczny na egzaminie WORD!',
          'Warunek 1: MUSISZ zatrzymać pojazd (do pełnego 0 km/h!) przed sygnalizatorem lub linią zatrzymania P-14 — nawet jeśli widoczność jest doskonała, a na drodze nie ma ani jednego pieszego i ani jednego samochodu! Warunek 2: Musisz upewnić się, że nie spowodujesz utrudnienia ruchu pieszym i rowerzystom korzystającym z przejścia lub przejazdu.',
          'Warunek 3: Musisz ustąpić pierwszeństwa wszystkim pojazdom poruszającym się na kierunku kolizyjnym (w tym nie możesz zajechać drogi ani zablokować pasa). Pamiętaj także o regule dotyczącej zawracania: sygnał S-2 ze strzałką skierowaną w LEWO zezwala również na zawracanie z lewego skrajnego pasa ruchu (chyba że zabrania tego znak B-23 lub układ pasów)!',
        ],
        keyRuleHighlightPl:
            'S-2 = 3 warunki: 1) Pełne zatrzymanie przed sygnalizatorem/P-14 (zawsze!), 2) Ustąpienie pieszym i rowerzystom, 3) Ustąpienie pojazdom na kierunku kolizyjnym. Strzałka S-2 w lewo pozwala także zawracać (o ile brak B-23).',
        relatedSignCodes: <String>['S-2', 'P-14', 'B-23'],
        wordTrapWarningPl:
            '„Przetoczenie się” na strzałce warunkowej S-2 z prędkością 3 km/h zamiast pełnego zatrzymania kół do zera przed linią P-14 skutkuje natychmiastowym niezaliczeniem egzaminu praktycznego WORD!',
        legalBasisPl:
            '§ 96 ust. 1–3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'Strzałka S-2 to ukryty znak STOP: Najpierw ZATRZYMAJ (koła na 0!), potem PIESI/ROWERY, potem AUTA z lewej — dopiero jedziesz.',
        practicalExamplePl:
            'Podjeżdżasz do skrzyżowania, pali się czerwone + zielona strzałka S-2 w prawo. Zatrzymujesz auto całkowicie przed linią P-14 na 1–2 sekundy, patrzysz w prawo na przejście i w lewo na drogę poprzeczną, i dopiero ruszasz.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Pełne zatrzymanie przed P-14 na S-2, nawet przy zupełnie pustym skrzyżowaniu',
            rightLabelPl:
                'Powolne „przetoczenie się” na zielonej strzałce S-2 bez zatrzymania kół do 0 km/h',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Zawracanie na S-2 ze strzałką warunkową w lewo (z lewego pasa, brak B-23, po zatrzymaniu)',
            rightLabelPl:
                'Wymuszenie pierwszeństwa na aucie jadącym poprzecznie na swoim zielonym świetle',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się do sygnalizatora S-2 z zapaloną zieloną strzałką w prawo. Chodnik i jezdnia poprzeczna są całkowicie puste. Czy musisz się zatrzymać?',
          optionsPl: <String>[
            'Nie, skoro droga jest wolna, wystarczy zwolnić i upewnić się przed skrętem.',
            'Tak — zielona strzałka warunkowa S-2 wymaga bezwzględnego zatrzymania pojazdu przed sygnalizatorem (linią P-14) w każdych warunkach.',
            'Tak, ale tylko wtedy, gdy przy sygnalizatorze stoi znak B-20 STOP.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 96 ust. 3 ZSD skręcanie lub zawracanie na S-2 jest dozwolone pod warunkiem uprzedniego zatrzymania się przed sygnalizatorem i niespowodowania utrudnienia ruchu.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m03_s06',
        titlePl: 'Sygnalizator kierunkowy S-3 — gwarancja bezkolizyjności',
        bodyParagraphsPl: <String>[
          'Sygnalizator kierunkowy S-3 ma na soczewkach wyraźne czarne lub zielone strzałki wyznaczające konkretne kierunki jazdy (np. tylko w lewo, prosto, w prawo, prosto i w prawo, w lewo i w dół).',
          'Największą zaletą sygnalizatora S-3 jest GWARANCJA BEZKOLIZYJNOŚCI: kiedy pali się na nim zielona strzałka, masz pewność, że żaden inny pojazd z kierunku kolizyjnego (w tym z naprzeciwka) ani żaden pieszy na przejściu poprzecznym nie ma w tej samej chwili światła zielonego. Możesz wykonać manewr płynnie bez ustępowania pojazdom z przeciwka.',
          'UWAGA NA OGROMNĄ PUŁAPKĘ EGZAMINACYJNĄ: Czy na sygnalizatorze S-3 wskazującym wyłącznie w LEWO wolno zawrócić? BEZWZGLĘDNIE NIE! Ponieważ światło kierunkowe zezwala wyłącznie na kierunek wskazany strzałką, zawracanie na S-3 jest dozwolone TYLKO wtedy, gdy na sygnalizatorze znajduje się strzałka skierowana w lewo i w dół (zawracanie) albo gdy nie ma strzałek (czyli na S-1 lub S-2 w lewo)!',
        ],
        keyRuleHighlightPl:
            'S-3 gwarantuje ruch BEZKOLIZYJNY (nikt z przeciwka ani piesi na poprzecznym przejściu nie mają zielonego). ALE na S-3 ze strzałką wyłącznie w lewo NIE WOLNO zawracać!',
        relatedSignCodes: <String>['S-3', 'S-1', 'B-23'],
        wordTrapWarningPl:
            'To jedna z najczęstszych pułapek na teorii i praktyce WORD: na S-3 ze strzałką tylko w lewo zawrócenie jest zabronione (może kolidować z inną fazą lub ruchem pieszych/zawracających)! Zawracać na S-3 wolno tylko przy strzałce w lewo i w dół.',
        legalBasisPl:
            '§ 97 ust. 1–3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'S-3 = „3x Bezpiecznie, ale ściśle według strzałki”: jedziesz bezkolizyjnie, ale nie wymyślaj zawracania, jeśli strzałka nie zawija w dół!',
        practicalExamplePl:
            'Na szerokiej dwupasmówce w mieście pas do skrętu w lewo ma sygnalizator S-3 ze strzałką w lewo (bez zawracania). Egzaminator prosi o skręt w lewo — jedziesz śmiało bez zatrzymywania na środku, bo auta z przeciwka stoją na czerwonym.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'S-3 w lewo: skręcasz bezkolizyjnie (z naprzeciwka mają czerwone)',
            rightLabelPl:
                'Zawracanie na S-3 pokazującym strzałkę TYLKO w lewo (bez ogonka w dół)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Zawracanie na S-3 ze strzałką w lewo i w dół (dedykowana strzałka zawracania)',
            rightLabelPl:
                'Zatrzymywanie się na środku skrzyżowania na S-3 w lewo, by „przepuścić” stojących na czerwonym z przeciwka',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zajmujesz lewy pas przed skrzyżowaniem z sygnalizatorem kierunkowym S-3, na którym pali się zielona strzałka wskazująca wyłącznie w lewo. Czy możesz zawrócić?',
          optionsPl: <String>[
            'Tak, ponieważ skręt w lewo zawsze dopuszcza zawracanie, jeśli brak znaku B-23.',
            'Nie — na sygnalizatorze kierunkowym S-3 można jechać tylko w kierunku wskazanym strzałką; zawracanie wymaga strzałki w lewo i w dół.',
            'Tak, pod warunkiem zatrzymania się przed linią P-14.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 97 ust. 1 ZSD sygnał zielony na S-3 zezwala na ruch wyłącznie w kierunkach wskazanych strzałkami. Strzałka tylko w lewo zabrania zawracania.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m03_s07',
        titlePl: 'Porównanie S-1, S-2 i S-3 (Wielka Tabela Egzaminacyjna)',
        bodyParagraphsPl: <String>[
          'Rozróżnianie trzech podstawowych sygnalizatorów dla kierowców (S-1, S-2, S-3) to absolutny fundament egzaminu państwowego. Bardzo często różnią się one wyglądem o jeden mały szczegół (strzałka na soczewce vs strzałka obok czerwonego), ale konsekwencje prawne są zupełnie przeciwne.',
          'Zapamiętaj kluczową zasadę: sygnalizator S-1 (pełne koło bez strzałek) oraz S-2 (czerwone + zielona strzałka warunkowa) dopuszczają ruch KOLIZYJNY (przy S-1 w lewo ustępujesz z naprzeciwka oraz pieszym na drodze poprzecznej; przy S-2 ustępujesz wszystkim). Natomiast sygnalizator S-3 (strzałki na wszystkich trzech komorach) zapewnia ruch BEZKOLIZYJNY.',
          'Równie istotna jest kwestia zawracania z lewego skrajnego pasa (gdy brak znaku B-23): na S-1 wolno zawracać, na S-2 ze strzałką w lewo również wolno zawracać (po pełnym zatrzymaniu!), natomiast na S-3 wyłącznie wtedy, gdy strzałka na soczewce wskazuje zawracanie (w lewo i w dół).',
        ],
        keyRuleHighlightPl:
            'S-1: bez zatrzymania na zielonym, kolizyjny przy skręcie, zawracanie TAK. S-2: zatrzymanie OBOWIĄZKOWE, kolizyjny ze wszystkimi, zawracanie w lewo TAK. S-3: bez zatrzymania na zielonym, BEZKOLIZYJNY, zawracanie TYLKO gdy strzałka w lewo i w dół.',
        relatedSignCodes: <String>['S-1', 'S-2', 'S-3', 'P-14'],
        wordTrapWarningPl:
            'Kandydaci na egzaminie często mylą „zieloną strzałkę” S-2 z „zielonym kierunkowym” S-3! Różnica jest prosta: na S-2 pali się CZERWONE koło + dodatkowa strzałka obok; na S-3 świeci zielona strzałka wewnątrz głównej komory (czerwone jest zgaszone).',
        legalBasisPl:
            '§ 95, § 96 oraz § 97 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'S-1 = Ogólny (wszystko jak na zwykłym zielonym). S-2 = 2. szansa na czerwonym (STOP i ustąp!). S-3 = 3-komorowy ze strzałkami (bezkolizyjny, jedź tylko po strzałce!).',
        practicalExamplePl:
            'Na skrzyżowaniu w mieście masz przed sobą sygnalizator S-1 (zielone koło) i znak B-23 nie stoi — skręcając w lewo pamiętasz o puszczeniu pieszych na przejściu poprzecznym oraz aut z przeciwka. Dwa skrzyżowania dalej wisi S-3 w lewo — tam nikt nie ma prawa wejść ani wjechać na Twój tor.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'S-1 (zielone koło): brak obowiązku STOP, ale ruch KOLIZYJNY przy skręcie (puszczasz z przeciwka i pieszych)',
            rightLabelPl:
                'S-3 (zielona strzałka): brak obowiązku STOP, ruch BEZKOLIZYJNY (nikt inny nie ma zielonego)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'S-2 (czerwone + zielona strzałka): OBOWIĄZKOWE zatrzymanie 0 km/h i ustąpienie wszystkim',
            rightLabelPl:
                'Przejazd bez zatrzymania na S-2 lub wjazd na S-1 w lewo bez puszczenia aut z przeciwka',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Zawracanie (brak B-23): DOZWOLONE na S-1 i na S-2 w lewo (po STOP)',
            rightLabelPl:
                'Zawracanie na S-3 ze strzałką TYLKO w lewo (bez strzałki zawracania w dół)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który z poniższych sygnalizatorów gwarantuje bezkolizyjny przejazd przez skrzyżowanie zarówno względem innych pojazdów, jak i pieszych?',
          optionsPl: <String>[
            'Sygnalizator ogólny S-1 z zielonym światłem.',
            'Sygnalizator kierunkowy S-3 z zieloną strzałką.',
            'Sygnalizator S-2 z dodatkową zieloną strzałką warunkową.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Wyłącznie sygnalizator kierunkowy S-3 gwarantuje, że w trakcie nadawania sygnału zielonego na kierunku kolizyjnym nie odbywa się ruch innych pojazdów ani pieszych.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m03_s08',
        titlePl: 'Sygnalizatory dla pasów ruchu (S-4 / S-7) i odwracanie kierunku pasa',
        bodyParagraphsPl: <String>[
          'Nad poszczególnymi pasami ruchu (szczególnie w tunelach, na długich mostach, przed punktami poboru opłat oraz na ulicach o zmiennym kierunku ruchu w zależności od natężenia w godzinach szczytu) stosuje się sygnalizatory nadpasowe S-4 i S-7.',
          'Sygnalizator S-4 (zielona strzałka skierowana pionowo w dół) oznacza zezwolenie na wjazd i korzystanie z pasa ruchu, nad którym jest umieszczony. Sygnalizator S-7 (czerwony krzyż w kształcie litery X, czyli ukośne skrzyżowane ramiona) oznacza bezwzględny ZAKAZ wjazdu na ten pas ruchu — zazwyczaj pas jest wyłączony z ruchu z powodu wypadku, robót albo jedzie nim ruch z przeciwnego kierunku!',
          'Między fazą zieloną a czerwoną może pojawiać się sygnał żółty (krzyż lub strzałka skośna w dół skierowana w lewo bądź w prawo) — oznacza on, że pas zostanie za chwilę zamknięty i musisz jak najszybciej bezpiecznie zmienić pas w kierunku wskazanym przez strzałkę.',
        ],
        keyRuleHighlightPl:
            'S-4 (zielona strzałka w dół) = pas OTWARTY dla Ciebie. S-7 (czerwony krzyż X) = ZAKAZ wjazdu na ten pas (groźba zderzenia czołowego na pasie o zmiennym kierunku!).',
        relatedSignCodes: <String>['S-4', 'S-7'],
        wordTrapWarningPl:
            'Czerwony krzyż S-7 dotyczy wyłącznie konkretnego pasa ruchu, nad którym wisi — nie oznacza zamknięcia całej jezdni, jeśli sąsiednie pasy mają zieloną strzałkę S-4!',
        legalBasisPl:
            '§ 98 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'S-4 = Strzałka w dół (JEDŹ tym pasem). S-7 = Czerwony X (X = przekreślony pas, NIE WJEŻDŻAJ).',
        practicalExamplePl:
            'Wjeżdżasz do tunelu miejskiego lub na most z trzema pasami. Nad prawym i środkowym świeci zielone S-4, a nad lewym czerwony krzyż S-7 — nie wyprzedzasz lewym pasem, bo pas lewy może być w tym momencie otwarty dla kierunku przeciwnego.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'S-4 (zielona strzałka w dół): możesz jechać pasem pod sygnalizatorem',
            rightLabelPl:
                'S-7 (czerwony krzyż X): zakaz wjazdu na pas ruchu pod sygnalizatorem',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Nad lewym pasem ruchu w tunelu pali się czerwony krzyż (sygnalizator S-7), a nad prawym zielona strzałka w dół (S-4). Co to oznacza?',
          optionsPl: <String>[
            'Cały tunel jest zamknięty — musisz zawrócić przed wjazdem.',
            'Zakaz wjazdu na lewy pas ruchu; możesz korzystać z prawego pasa.',
            'Możesz wyprzedzić lewym pasem, jeśli nie widać pojazdów z przeciwka.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Sygnalizator S-7 (czerwony krzyż) zakazuje wjazdu na ten pas ruchu, nad którym jest umieszczony. Prawy pas z zieloną strzałką S-4 pozostaje otwarty.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m03_s09',
        titlePl: 'Sygnalizatory dla pieszych (S-5), rowerzystów (S-6) i wspólne',
        bodyParagraphsPl: <String>[
          'Dla niechronionych uczestników ruchu stosuje się dedykowane sygnalizatory dwukomorowe: S-5 (dla pieszych — z sylwetką pieszego) oraz S-6 (dla rowerzystów — z symbolem roweru), a na wspólnych przejściach i przejazdach także sygnalizatory z łączonym symbolem pieszego i roweru.',
          'Światło czerwone na S-5 i S-6 oznacza bezwzględny zakaz wejścia na przejście lub wjazdu na przejazd. Światło zielone ciągłe zezwala na wejście lub wjazd.',
          'KLUCZOWA ZASADA EGZAMINACYJNA dotyczy ŚWIATŁA ZIELONEGO MIGAJĄCEGO na S-5 i S-6: oznacza ono, że za chwilę zapali się światło czerwone. Pieszemu i rowerzyście NIE WOLNO już wchodzić na przejście ani wjeżdżać na przejazd, a jeśli już znajdują się na jezdni, mają obowiązek możliwie szybko dokończyć przekraczanie jezdni i opuścić przejście lub przejazd!',
        ],
        keyRuleHighlightPl:
            'Migające zielone światło na S-5 (pieszy) i S-6 (rowerzysta) oznacza: NIE WCHODŹ / NIE WJEŻDŻAJ, a jeśli już jesteś na jezdni — jak najszybciej dokończ przejście/przejazd!',
        relatedSignCodes: <String>['S-5', 'S-6', 'D-6', 'D-6a'],
        wordTrapWarningPl:
            'Na egzaminie kierowca skręcający na zielonym świetle S-1 w drogę poprzeczną ma obowiązek ustąpić pieszemu z S-5 i rowerzyście z S-6, ponieważ ich światło zielone często pali się w tej samej fazie!',
        legalBasisPl:
            '§ 99 i § 100 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'Migające zielone dla pieszego/roweru = to samo co żółte dla auta: z chodnika nie startuj, ze środka pasów zejdź sprawnie!',
        practicalExamplePl:
            'Skręcając w prawo na sygnalizatorze S-1 w mieście, zawsze spójrz w prawo przez ramię na sygnalizator S-5/S-6 oraz martwe pole — piesi i rowerzyści mogą mieć jednocześnie zielone światło na drodze poprzecznej.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Migające zielone S-5/S-6: osoba już będąca na jezdni sprawnie opuszcza przejście/przejazd',
            rightLabelPl:
                'Wchodzenie z chodnika lub wjeżdżanie rowerem na migającym zielonym sygnale S-5/S-6',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co oznacza migające zielone światło na sygnalizatorze S-5 dla pieszego stojącego jeszcze na chodniku przed przejściem?',
          optionsPl: <String>[
            'Może jeszcze wejść na przejście, jeśli przyspieszy kroku.',
            'Zakaz wejścia na przejście; wyłącznie pieszy będący już na przejściu powinien je szybko opuścić.',
            'Oznacza awarię sygnalizacji świetlnej.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 99 ust. 2 ZSD sygnał zielony migający dla pieszego oznacza, że za chwilę zapali się sygnał czerwony i pieszy ma obowiązek opuścić przejście — nie wolno już na nie wchodzić.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m03_s10',
        titlePl: 'Sygnalizacja dla tramwajów (SB / AT / BT) i światła na przejeździe kolejowym',
        bodyParagraphsPl: <String>[
          'Tramwaje korzystają z odrębnych sygnalizatorów białych (SB oraz AT/BT), by nie myliły się one kierowcom samochodów. Na klasycznym sygnalizatorze tramwajowym SB: PIONOWA biała kreska oznacza zezwolenie na jazdę (odpowiednik zielonego), natomiast POZIOMA biała kreska oznacza ZAKAZ wjazdu za sygnalizator (odpowiednik czerwonego). Dwie kropki lub skośne kreski wyznaczają jazdę w lewo lub w prawo.',
          'Dlaczego kierowca kat. B musi znać sygnalizację tramwajową? Ponieważ na wspólnych skrzyżowaniach obserwacja poziomej kreski na SB podpowiada Ci, że tramwaj właśnie stoi na swoim czerwonym — zyskujesz dodatkową pewność co do intencji motorniczego (choć nigdy nie zastępuje to obserwacji torowiska!).',
          'Na przejazdach kolejowych i tramwajowych stosuje się sygnalizację z czerwonym światłem (pojedynczym lub dwoma naprzemiennie migającymi). Zapalenie się czerwonego światła na przejeździe kolejowym oznacza BEZWZGLĘDNY ZAKAZ wjazdu na przejazd — NIE WOLNO wjeżdżać nawet wtedy, gdy rogatki (szlabany) są jeszcze w pełni podniesione albo dopiero zaczynają się podnosić (dopóki czerwone światło nie zgaśnie)!',
        ],
        keyRuleHighlightPl:
            'Tramwaj (SB): kreska PIONOWA = jedź, kreska POZIOMA = stój. Przejazd kolejowy: czerwone światło = ZAKAZ wjazdu nawet przy podniesionych szlabanach (aż do całkowitego zgaśnięcia światła!).',
        relatedSignCodes: <String>['SB', 'G-3', 'G-4', 'A-9', 'A-10'],
        wordTrapWarningPl:
            'Klasyczna pułapka WORD: szlaban na przejeździe już się podniósł do pionu, ale czerwone światła wciąż migają — ruszenie przed zgaśnięciem czerwonego światła to natychmiastowe oblanie egzaminu i bardzo wysoki mandat!',
        legalBasisPl:
            '§ 101–107 oraz § 98a Rozporządzenia w sprawie znaków i sygnałów drogowych i art. 28 ust. 3 PoRD',
        mnemonicTipPl:
            'Tramwaj SB: PIONOWA kreska = droga otwarta w przód (|), POZIOMA = szlaban przed tramwajem (—). Na przejeździe kolejowym czekasz do OSTATNIEGO mrugnięcia czerwonego!',
        practicalExamplePl:
            'Stoisz przed przejazdem kolejowym. Pociąg przejechał, półrogatki podnoszą się do góry, ale czerwone światła jeszcze migają przez 2 sekundy — trzymasz nogę na hamulcu i ruszasz dopiero po ich całkowitym zgaśnięciu.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Sygnalizator SB pionowa kreska (|): zezwolenie na jazdę tramwaju; pozioma (—): stój',
            rightLabelPl:
                'Wjazd na przejazd kolejowy, gdy szlabany się podnoszą, ale czerwone światło nadal miga',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Pociąg przejechał przez przejazd kolejowy z zaporami. Rogatki już się całkowicie podniosły, ale czerwone światła na sygnalizatorze nadal migają. Kiedy wolno Ci wjechać na przejazd?',
          optionsPl: <String>[
            'Od razu po podniesieniu rogatek.',
            'Dopiero po całkowitym zgaśnięciu czerwonych świateł sygnalizatora.',
            'Możesz wjechać, jeśli upewnisz się, że nie nadjeżdża drugi pociąg.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 28 ust. 3 pkt 1 PoRD oraz § 98a ZSD wjazd na przejazd jest zabroniony zarówno w czasie podnoszenia/opuszczania zapór, jak i przez cały czas nadawania sygnału czerwonego.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m03_s11',
        titlePl: 'Awaria sygnalizacji lub migające światło żółte',
        bodyParagraphsPl: <String>[
          'Co się dzieje, gdy na skrzyżowaniu sygnalizacja świetlna przełącza się w tryb ostrzegawczy (miga wyłącznie światło żółte) albo jest całkowicie wyłączona (wygaszona z powodu awarii zasilania lub nocnego wyłączenia)?',
          'Natychmiast działa hierarchia norm z art. 5 PoRD: skoro zniknęły polecenia policjanta i działająca sygnalizacja kierująca ruchem, automatycznie przejmują kontrolę ZNAKI DROGOWE określające pierwszeństwo! Musisz natychmiast spojrzeć na słupki przed wlotem: jeśli masz D-1 (droga z pierwszeństwem) — jedziesz przed podporządkowanymi; jeśli masz A-7 (ustąp pierwszeństwa) lub B-20 (STOP) — ustępujesz drodze z pierwszeństwem, a na B-20 obowiązkowo zatrzymujesz pojazd do zera!',
          'A co w sytuacji, gdy sygnalizacja nie działa (lub miga żółte), a przed skrzyżowaniem NIE MA żadnych znaków pierwszeństwa (ani D-1, ani A-7, ani B-20)? Wtedy schodzisz na sam dół hierarchii norm — skrzyżowanie staje się SKRZYŻOWANIEM RÓWNORZĘDNYM i stosujesz regułę prawej ręki (ustępujesz pojazdom nadjeżdżającym z prawej strony oraz pojazdom szynowym)!',
        ],
        keyRuleHighlightPl:
            'Awaria świateł lub migające żółte = NATYCHMIASTOWY powrót do znaków pierwszeństwa (D-1 / A-7 / B-20), a jeśli brak znaków -> skrzyżowanie równorzędne (reguła prawej ręki)!',
        relatedSignCodes: <String>['D-1', 'A-7', 'B-20', 'A-5'],
        wordTrapWarningPl:
            'Najgroźniejszy błąd na mieście WORD: gdy sygnalizacja działała przez cały dzień, a dziś miga żółte i pod sygnalizatorem wisi B-20 STOP — wielu kierowców przejeżdża z przyzwyczajenia bez zatrzymania, co oznacza natychmiastowe przerwanie egzaminu!',
        legalBasisPl:
            'Art. 5 ust. 1–3 oraz art. 25 ust. 1 Ustawy Prawo o ruchu drogowym; § 95 ust. 3 ZSD',
        mnemonicTipPl:
            'Piramida z art. 5 w praktyce: Zgasły światła? Spójrz na znak (D-1/A-7/B-20). Brak znaku? Prawa ręka!',
        practicalExamplePl:
            'Podczas nocnej ulewy na skrzyżowaniu egzaminacyjnym miga żółte światło. Nie szukasz w myślach „kto miał główną”, tylko natychmiast sprawdzasz kształt znaku na słupku po prawej: odwrócony trójkąt A-7 oznacza, że musisz ustąpić ulicy poprzecznej.',
        visualDiagramId: 'road_hierarchy_pyramid',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Migające żółte lub wygaszona sygnalizacja + znak D-1 / A-7 / B-20: stosujesz znaki pierwszeństwa',
            rightLabelPl:
                'Ignorowanie znaku B-20 STOP lub A-7 podczas migającego żółtego światła',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Wygaszona sygnalizacja i BRAK znaków pierwszeństwa: zasada prawej ręki (równorzędne)',
            rightLabelPl:
                'Jazda „na pamięć”, bo ulica wydaje się szersza i ważniejsza mimo braku znaku D-1',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na skrzyżowaniu z powodu awarii nie działa sygnalizacja świetlna (wszystkie komory są wygaszone). Przed Twoim wlotem stoi znak B-20 STOP. Jak musisz postąpić?',
          optionsPl: <String>[
            'Przejechać z zachowaniem szczególnej ostrożności według reguły prawej ręki.',
            'Bezwzględnie zatrzymać pojazd (znak B-20 STOP) i ustąpić pierwszeństwa pojazdom na drodze poprzecznej.',
            'Zatrzymać się tylko wtedy, gdy nadjeżdża pojazd z prawej strony.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Gdy sygnalizacja nie działa, obowiązują znaki drogowe określające pierwszeństwo (art. 5 PoRD). Znak B-20 nakazuje bezwzględne zatrzymanie i ustąpienie pierwszeństwa.',
        ),
        minimumReadSeconds: 35,
      ),
    ],
  );

  static const OskModule _module04 = OskModule(
    moduleNumber: 4,
    id: 'osk_module_04',
    titlePl: 'Znaki ostrzegawcze (A-1..A-34) i tabliczki T',
    subtitlePl:
        'Odległości ustawiania znaków, tabliczki T-1/T-2/T-3 oraz pełny przegląd znaków A-1..A-34',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[0],
    topicKeywordsPl: <String>[
      'znaki ostrzegawcze',
      'odległość',
      'tabliczka T',
      'niebezpieczeństwo',
      'zakręty',
      'przejazd kolejowy',
      'ustąp pierwszeństwa',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m04_s01',
        titlePl: 'Zasady ustawiania znaków ostrzegawczych',
        bodyParagraphsPl: <String>[
          'Znaki ostrzegawcze kategorii A (żółty trójkąt z czerwoną obwódką skierowany wierzchołkiem do góry) uprzedzają o miejscach na drodze, w których występuje lub może występować niebezpieczeństwo, i zobowiązują kierującego do zachowania szczególnej ostrożności.',
          'Odległość ustawienia znaku ostrzegawczego zależy od dopuszczalnej prędkości na danej drodze: na drogach o dopuszczalnej prędkości powyżej 60 km/h (np. poza obszarem zabudowanym, na drogach ekspresowych i autostradach) znaki ustawia się w odległości 150–300 m od miejsca niebezpiecznego. Na pozostałych drogach (głównie w obszarze zabudowanym do 50–60 km/h) ustawia się je w odległości do 100 m przed zagrożeniem.',
          'Wyjątkiem jest znak A-7 (ustąp pierwszeństwa), do którego nie stosuje się ogólnych odległości 150–300 m ani do 100 m. Znak A-7 umieszcza się tuż przed skrzyżowaniem: do 50 m na głównych drogach i w mieście oraz nawet do 25 m w strefach ruchu/zamieszkania i na pozostałych drogach podporządkowanych.',
        ],
        keyRuleHighlightPl:
            'Prędkość > 60 km/h: 150–300 m przed zagrożeniem | Pozostałe drogi: do 100 m | Wyjątek A-7: do 50 m (lub do 25 m w strefie/drodze podporządkowanej)!',
        relatedSignCodes: <String>['A-7', 'A-5', 'A-15', 'A-30'],
        wordTrapWarningPl:
            'Na egzaminie WORD często pojawia się pytanie o dokładny przedział dla dróg > 60 km/h (150–300 m, nie 100–200 m!) oraz wyjątek znaku A-7 (który nie stoi 300 m przed skrzyżowaniem, lecz do 50 m / do 25 m).',
        legalBasisPl:
            '§ 3 ust. 1–2 Rozporządzenia w sprawie znaków i sygnałów drogowych (ZSD)',
        mnemonicTipPl:
            'Szybko (>60 km/h) = daleko (150–300 m). Wolniej (≤60 km/h) = do 100 m. A-7 stoi prawie na skrzyżowaniu (do 50 m / 25 m).',
        practicalExamplePl:
          'Jadąc drogą krajową z limitem 90 km/h widzisz znak A-1 (zakręt w prawo) — oznacza to, że łuk zacznie się za 150 do 300 metrów, więc masz czas na spokojną redukcję prędkości przed wejściem w zakręt.',
        visualDiagramId: 'warning_sign_distances',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Droga > 60 km/h: znak ostrzegawczy stoi 150–300 m przed miejscem niebezpiecznym',
            rightLabelPl:
                'Pozostałe drogi (≤ 60 km/h): znak ostrzegawczy stoi do 100 m przed miejscem niebezpiecznym',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Wyjątek A-7: ustawiany blisko skrzyżowania (do 50 m, a w strefie/drodze do 25 m)',
            rightLabelPl:
                'Błędne założenie, że A-7 poza miastem stoi 150–300 m przed skrzyżowaniem',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakiej odległości od miejsca niebezpiecznego umieszcza się znaki ostrzegawcze (z wyjątkiem A-7) na drogach, na których dopuszczalna prędkość przekracza 60 km/h?',
          optionsPl: <String>[
            'Od 50 m do 100 m.',
            'Od 150 m do 300 m.',
            'Od 300 m do 500 m.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 3 ust. 1 pkt 1 ZSD na drogach o dopuszczalnej prędkości przekraczającej 60 km/h znaki ostrzegawcze umieszcza się w odległości 150–300 m od miejsca niebezpiecznego.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s02',
        titlePl: 'Tabliczki odległościowe T-1, T-2 i T-3',
        bodyParagraphsPl: <String>[
          'Gdy miejsce niebezpieczne leży w innej odległości niż standardowa lub zagrożenie rozciąga się na długim fragmencie trasy, pod znakiem ostrzegawczym umieszcza się tabliczki z grupy T.',
          'Tabliczka T-1 (np. napis „400 m” bez strzałek) podaje dokładną odległość od znaku ostrzegawczego do miejsca niebezpiecznego (np. roboty drogowe albo przejazd kolejowy zaczynają się dokładnie za 400 m). Tabliczki T-1a i T-1b wskazują odległość do miejsca niebezpiecznego położonego na drodze poprzecznej lub z boku.',
          'Tabliczka T-2 (liczba ujęta między dwie strzałki skierowane w górę, np. „↑ 2 km ↑”) oznacza DŁUGOŚĆ ODCINKA DROGI, na którym powtarza się lub występuje niebezpieczeństwo (np. niebezpieczne zakręty przez kolejne 2 km). Koniec takiego odcinka wyznacza tabliczka T-3 (czarna strzałka skierowana w dół/napis „KONIEC” pod znakiem lub przy tabliczkach T-3a dla końca miejsca postoju).',
        ],
        keyRuleHighlightPl:
            'T-1 = ZA ile metrów (dokładna odległość do miejsca) | T-2 ze strzałkami = PRZEZ jaki odcinek trwa zagrożenie | T-3 = KONIEC odcinka!',
        relatedSignCodes: <String>['T-1', 'T-2', 'T-3', 'T-1a', 'T-1b', 'T-3a'],
        wordTrapWarningPl:
            'Klasyczna pułapka testowa WORD: pytanie pokazuje A-3 + T-2 („↑ 2 km ↑”) i pyta, czy zakręty zaczną się za 2 km. BŁĄD! T-2 ze strzałkami oznacza, że niebezpieczne zakręty ciągną się PRZEZ 2 km!',
        legalBasisPl:
            '§ 3 ust. 3–4 oraz Załącznik nr 1 do Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'T-2 ma dwie strzałki w górę, które „rozciągają” odcinek — PRZEZ 2 km. T-1 nie ma strzałek — wskazuje punkt ZA 400 m.',
        practicalExamplePl:
            'Widzisz znak A-11 (nierówna droga) z tabliczką T-2 „↑ 1,5 km ↑”. Oznacza to, że wyboista nawierzchnia będzie występować na odcinku najbliższych 1500 metrów.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'T-1 („400 m”): niebezpieczeństwo zacznie się dokładnie ZA 400 m od znaku',
            rightLabelPl:
                'T-2 („↑ 2 km ↑”): niebezpieczeństwo występuje PRZEZ cały odcinek 2 km',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'T-3: oznacza koniec odcinka niebezpiecznego wskazanego wcześniej przez T-2',
            rightLabelPl:
                'Mylenie T-2 z T-1 i zakładanie, że zagrożenie dopiero się zacznie za 2 km',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Pod znakiem ostrzegawczym A-3 (niebezpieczne zakręty) umieszczono tabliczkę T-2 z napisem „↑ 3 km ↑”. Co oznacza ten zestaw znaków?',
          optionsPl: <String>[
            'Niebezpieczne zakręty rozpoczną się dokładnie za 3 km.',
            'Niebezpieczne zakręty występują na odcinku o długości 3 km.',
            'Odcinek niebezpiecznych zakrętów kończy się za 3 km.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Tabliczka T-2 (ze strzałkami po bokach liczby) wskazuje długość odcinka drogi, na którym występuje niebezpieczeństwo (tutaj przez 3 km).',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s03',
        titlePl: 'Niebezpieczne zakręty (A-1..A-4) i zakaz wyprzedzania',
        bodyParagraphsPl: <String>[
          'Znaki ostrzegające o zakrętach dzielą się na pojedyncze oraz wielokrotne: A-1 to pojedynczy niebezpieczny zakręt w prawo, a A-2 to pojedynczy niebezpieczny zakręt w lewo.',
          'Znaki A-3 i A-4 ostrzegają o dwóch lub więcej niebezpiecznych zakrętach następujących bezpośrednio po sobie: A-3 oznacza niebezpieczne zakręty, z których PIERWSZY jest w prawo, natomiast A-4 oznacza niebezpieczne zakręty, z których PIERWSZY jest w lewo.',
          'Bardzo ważna konsekwencja z art. 24 ust. 7 pkt 2 PoRD: na zakręcie oznaczonym znakami ostrzegawczymi (A-1..A-4) obowiązuje USTAWOWY ZAKAZ WYPRZEDZANIA pojazdu silnikowego jadącego po jezdni — nawet jeśli nie stoi tam znak B-25 i nie ma linii ciągłej! Wyjątkiem jest wyprzedzanie na jezdni jednokierunkowej lub na jezdni dwukierunkowej o wyznaczonych pasach ruchu pod warunkiem niewjeżdżania na część jezdni przeznaczoną dla ruchu przeciwnego.',
        ],
        keyRuleHighlightPl:
            'A-1/A-2 = 1 zakręt | A-3/A-4 = 2 lub więcej zakrętów (czytaj symbol od dołu w górę, w którą stronę idzie pierwszy łuk!) | Na zakręcie z A-1..A-4 NIE WYPRZEDZASZ!',
        relatedSignCodes: <String>['A-1', 'A-2', 'A-3', 'A-4', 'B-25'],
        wordTrapWarningPl:
            'Pułapka WORD: na drodze dwukierunkowej jednojezdniowej bez wyznaczonych pasów z przerywaną linią (lub bez linii) stoi znak A-1. Kandydaci widzą przerywaną linię i wyprzedzają — to BŁĄD! Sam znak A-1..A-4 wprowadza zakaz wyprzedzania na zakręcie.',
        legalBasisPl:
            '§ 4 ZSD oraz art. 24 ust. 7 pkt 2 i ust. 9 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'Czytaj znak od dołu (jak jedziesz autem): A-3 najpierw skręca w prawo, A-4 najpierw w lewo. Dwa załamania na strzałce = 2 lub więcej zakrętów.',
        practicalExamplePl:
            'Przed wzniesieniem i łukiem na drodze powiatowej widzisz A-3 + T-2 „↑ 1 km ↑”. Nawet jeśli przed Tobą jedzie wolny ciągnik na jezdni bez wyznaczonych pasów, nie możesz go wyprzedzać na oznaczonym zakręcie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'A-1 (1 zakręt w prawo) i A-2 (1 zakręt w lewo): pojedynczy łuk',
            rightLabelPl:
                'A-3 (pierwszy w prawo) i A-4 (pierwszy w lewo): co najmniej 2 zakręty',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Powstrzymanie się od wyprzedzania na zakręcie oznaczonym A-1..A-4 (droga jednojezdniowa bez pasów)',
            rightLabelPl:
                'Wyprzedzanie na zakręcie z A-2 tylko dlatego, że nie ma znaku B-25',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się do zakrętu oznaczonego znakiem A-4 na drodze dwukierunkowej o jednym pasie ruchu w każdym kierunku (bez wyznaczonych pasów). Co oznacza ten znak i czy wolno wyprzedzać?',
          optionsPl: <String>[
            'Ostrzega o jednym zakręcie w lewo; wolno wyprzedzać, jeśli widoczność jest dobra.',
            'Ostrzega o dwóch lub więcej zakrętach (pierwszy w lewo); wyprzedzanie na tym zakręcie jest zabronione.',
            'Ostrzega o dwóch lub więcej zakrętach (pierwszy w prawo); wyprzedzanie jest dozwolone.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'A-4 oznacza niebezpieczne zakręty — pierwszy w lewo. Zgodnie z art. 24 ust. 7 pkt 2 PoRD wyprzedzanie na zakręcie oznaczonym znakami ostrzegawczymi jest zabronione (poza wyjątkami z ust. 9).',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s04',
        titlePl: 'Skrzyżowania z ostrzeżeniem (A-5, A-6a..A-6e)',
        bodyParagraphsPl: <String>[
          'Znak A-5 (krzyżyk „X”) ostrzega o skrzyżowaniu dróg równorzędnych — żadna droga nie ma pierwszeństwa z mocy znaków, więc obowiązuje zasada prawej ręki (ustępujesz pojazdom z prawej oraz tramwajom z każdej strony).',
          'Znaki A-6a, A-6b i A-6c ostrzegają o skrzyżowaniu z drogą podporządkowaną: A-6a (po obu stronach), A-6b (po prawej stronie) i A-6c (po lewej stronie). Stosuje się je przede wszystkim poza obszarem zabudowanym, gdzie przed każdym ważnym skrzyżowaniem nie stawia się znaku D-1. Wskazują one, że to My jedziemy drogą z pierwszeństwem na tym konkretnym skrzyżowaniu!',
          'Znaki A-6d (wlot z prawej) i A-6e (wlot z lewej) oznaczają wlot DROGI JEDNOKIERUNKOWEJ na drogę z pierwszeństwem — oznaczają, że z tej podporządkowanej ulicy pojazdy mogą wyjeżdżać (lub w nią wjeżdżać zgodnie z kierunkiem strzałki), lecz Ty nadal masz pierwszeństwo przed wjeżdżającymi.',
        ],
        keyRuleHighlightPl:
            'A-5 = skrzyżowanie równorzędne (prawa ręka!) | A-6a/b/c = jedziesz z pierwszeństwem przed podporządkowaną (głównie poza miastem, nie zastępuje D-1 na całym ciągu!) | A-6d/e = wlot drogi jednokierunkowej!',
        relatedSignCodes: <String>[
          'A-5',
          'A-6a',
          'A-6b',
          'A-6c',
          'A-6d',
          'A-6e',
          'D-1',
        ],
        wordTrapWarningPl:
            'Podchwytliwe pytanie WORD: „Czy znak A-6b oznacza, że zbliżasz się do drogi z pierwszeństwem i musisz ustąpić z prawej?” NIE! Gruba pionowa kreska to Twoja droga z pierwszeństwem, a cienka poprzeczna to droga podporządkowana! Ale pamiętaj: A-6a/b/c nie działa jak D-1 na kolejnych skrzyżowaniach.',
        legalBasisPl: '§ 5 ust. 1–4 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'Gruba pionowa belka na A-6a/b/c/d/e = TWOJA droga główna. Cienka boczna = podporządkowana (w A-6d/e ze strzałką wlotu jednokierunkowego).',
        practicalExamplePl:
            'Poza obszarem zabudowanym widzisz znak A-6c (cienka kreska po lewej). Wiesz, że za 150–300 m po lewej stronie będzie wlot drogi podporządkowanej — masz pierwszeństwo, ale zachowujesz ostrożność (np. przed wyjeżdżającym ciągnikiem).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'A-5 (krzyżyk): skrzyżowanie równorzędne — ustępujesz pojazdom z prawej i tramwajom',
            rightLabelPl:
                'A-6a/b/c: ostrzega o skrzyżowaniu z drogą podporządkowaną (Ty masz pierwszeństwo)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'A-6d / A-6e: wlot drogi jednokierunkowej po prawej / po lewej stronie',
            rightLabelPl:
                'Traktowanie A-6b jako obowiązku ustąpienia pierwszeństwa pojazdom z prawej',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz poza obszarem zabudowanym i widzisz znak A-6d. O czym dokładnie informuje ten znak?',
          optionsPl: <String>[
            'O skrzyżowaniu równorzędnym z drogą po prawej stronie.',
            'O wlocie drogi jednokierunkowej z prawej strony, przy czym Ty znajdujesz się na drodze z pierwszeństwem.',
            'O konieczności ustąpienia pierwszeństwa pojazdom wyjeżdżającym z prawej strony.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak A-6d ostrzega o skrzyżowaniu z drogą jednokierunkową występującą po prawej stronie (wlot na Twoją drogę z pierwszeństwem).',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s05',
        titlePl: 'Ustąp pierwszeństwa (A-7) i Ruch okrężny (A-8)',
        bodyParagraphsPl: <String>[
          'Znak A-7 („Ustąp pierwszeństwa”) to JEDYNY znak ostrzegawczy o kształcie trójkąta odwróconego wierzchołkiem w dół. Dzięki temu unikalnemu kształtowi kierowca jadący drogą poprzeczną (nawet widząc znak od tyłu lub zasypany śniegiem) natychmiast rozpoznaje, kto ma ustąpić.',
          'A-7 zobowiązuje Cię do ustąpienia pierwszeństwa pojazdom jadącym drogą z pierwszeństwem (zarówno z lewej, jak i z prawej, oraz skręcającym w tę samą drogę). W przeciwieństwie do B-20 (STOP), znak A-7 NIE nakazuje bezwzględnego zatrzymania pojazdu — jeśli widoczność jest doskonała i droga poprzeczna jest wolna, możesz przejechać płynnie bez zatrzymywania.',
          'Znak A-8 („Skrzyżowanie o ruchu okrężnym”) ostrzega przed rondem. Sam w sobie jest tylko znakiem ostrzegawczym — pierwszeństwo na rondzie określa dopiero znak C-12 w połączeniu z A-7 (ustępujesz pojazdom na rondzie) lub sam C-12 bez A-7 (wtedy rondo jest równorzędne i ustępujesz wjeżdżającym z prawej!).',
        ],
        keyRuleHighlightPl:
            'A-7 = jedyny trójkąt „do góry nogami”, ustawiany z prawej strony, BEZ obowiązku zatrzymania gdy droga wolna | A-8 = tylko ostrzega przed rondem!',
        relatedSignCodes: <String>['A-7', 'A-8', 'B-20', 'C-12'],
        wordTrapWarningPl:
            'Częsty błąd kursantów na mieście: zatrzymują auto do zera przed znakiem A-7, mimo że obie strony drogi głównej są puste na 200 metrów. Niepotrzebne hamowanie przed pustym A-7 może zostać ocenione jako brak dynamiki lub utrudnianie ruchu!',
        legalBasisPl:
            '§ 5 ust. 5–6 ZSD oraz art. 25 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'A-7 = „A-siódemka w dół” (czubek w dół, jedziesz płynnie jeśli czysto). B-20 STOP = 8 boków i bezwzględne zero na liczniku.',
        practicalExamplePl:
            'Dojeżdżasz do ronda poza miastem: najpierw widzisz A-8 (ostrzega przed rondem za 150–300 m), a tuż przed wjazdem na rondo stoi A-7 razem z C-12 — redukujesz bieg, obserwujesz lewą stronę ronda i wjeżdżasz płynnie, jeśli jest miejsce.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'A-7 (Ustąp pierwszeństwa): płynny przejazd bez zatrzymania, gdy droga z pierwszeństwem jest wolna',
            rightLabelPl:
                'B-20 (STOP): bezwzględne zatrzymanie pojazdu zawsze, nawet przy całkowicie pustej drodze',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'A-8: ostrzeżenie przed skrzyżowaniem o ruchu okrężnym (przed samym rondem szukaj A-7 + C-12)',
            rightLabelPl:
                'Założenie, że sam znak A-8 nadaje pierwszeństwo pojazdom na rondzie',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Dojeżdżasz do skrzyżowania ze znakiem A-7. Widoczność w obie strony jest doskonała, a na drodze z pierwszeństwem nie ma żadnego pojazdu ani pieszego. Czy musisz się zatrzymać?',
          optionsPl: <String>[
            'Tak, znak A-7 wymaga bezwzględnego zatrzymania przed linią zatrzymania.',
            'Nie, przy znaku A-7 nie ma obowiązku zatrzymania pojazdu, jeśli nie zmusza to innych kierujących do zmiany kierunku lub prędkości.',
            'Tak, w obszarze zabudowanym przed każdym znakiem A-7 należy się zatrzymać.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak A-7 nakazuje ustąpienie pierwszeństwa, ale w przeciwieństwie do znaku B-20 STOP nie wymaga bezwzględnego zatrzymania pojazdu, gdy droga z pierwszeństwem jest wolna.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s06',
        titlePl: 'Przejazdy kolejowe i tramwajowe (A-9, A-10, A-21)',
        bodyParagraphsPl: <String>[
          'Rozróżnienie symboli na przejazdach kolejowych to jeden z najpewniejszych punktów na egzaminie teoretycznym. Znak A-9 przedstawia PŁOTEK (szlaban) i ostrzega przed przejazdem kolejowym wyposażonym w ZAPORY lub półzapory.',
          'Znak A-10 przedstawia LOKOMOTYWĘ (parowóz z dymem) i ostrzega przed przejazdem kolejowym BEZ ZAPÓR! Jest to miejsce o najwyższym ryzyku — brak rogatek oznacza, że to Ty musisz się upewnić (często przy znaku B-20 STOP przed krzyżem św. Andrzeja), że nie nadjeżdża pociąg.',
          'Znak A-21 przedstawia TRAMWAJ i ostrzega przed przejazdem przez tory tramwajowe w miejscu o szczególnym zagrożeniu (np. gdy torowisko przecina jezdnię poza skrzyżowaniem lub tramwaj wyjeżdża z pętli/zajezdni). Pamiętaj: tramwaj ma ogromną masę i bardzo długą drogę hamowania!',
        ],
        keyRuleHighlightPl:
            'Płotek (A-9) = przejazd Z ZAPORAMI | Lokomotywa (A-10) = przejazd BEZ ZAPÓR! | Tramwaj (A-21) = przejazd przez tory tramwajowe.',
        relatedSignCodes: <String>['A-9', 'A-10', 'A-21'],
        wordTrapWarningPl:
            'Pułapka na szybką pamięć: wielu kursantów kojarzy lokomotywę A-10 ogólnie z „pociągiem”, zapominając, że A-10 oznacza ZAWSZE przejazd BEZ zapór! Ponadto na przejeździe z A-9/A-10 obowiązuje zakaz wyprzedzania oraz zakaz omijania pojazdów oczekujących na otwarcie ruchu.',
        legalBasisPl:
            '§ 6 oraz § 9 ust. 2 Rozporządzenia w sprawie znaków i sygnałów drogowych; art. 28 PoRD',
        mnemonicTipPl:
            'A-9 ma płotek = jest szlaban (zapory). A-10 ma samą lokomotywę = brak szlabanu, sam musisz wypatrywać pociągu!',
        practicalExamplePl:
            'Na drodze podmiejskiej mijasz znak A-10 (lokomotywa) wraz ze słupkami wskaźnikowymi G-1a/b/c. Zwalniasz, wyłączasz głośne radio, uchylasz lekko szybę i rozglądasz się dokładnie w lewo i w prawo przed wjazdem na tory.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'A-9 (symbol płotka): przejazd kolejowy z zaporami lub półzaporami',
            rightLabelPl:
                'A-10 (symbol lokomotywy): przejazd kolejowy bez zapór',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'A-21 (symbol tramwaju): ostrzega o torowisku tramwajowym przecinającym drogę',
            rightLabelPl:
                'Wjazd na przejazd z A-9/A-10 bezpośrednio za poprzedzającym autem bez sprawdzenia miejsca za torami',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który znak ostrzegawczy informuje kierującego o zbliżaniu się do przejazdu kolejowego BEZ zapór?',
          optionsPl: <String>[
            'Znak A-9 (symbol płotka).',
            'Znak A-10 (symbol parowozu/lokomotywy).',
            'Znak A-21 (symbol tramwaju).',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak A-10 przedstawiający lokomotywę ostrzega przed przejazdem kolejowym bez zapór (§ 6 ust. 2 ZSD), natomiast A-9 z symbolem płotka oznacza przejazd z zaporami.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s07',
        titlePl: 'Nierówności, progi, zwężenia i pobocze (A-11..A-13, A-20, A-31)',
        bodyParagraphsPl: <String>[
          'Ta grupa znaków ostrzega przed zmianami geometrii i stanu samej nawierzchni: A-11 („Nierówna droga” — dwa garby) informuje o wybojach, koleinach lub poprzecznych uskokach, natomiast A-11a („Próg zwalniający” — jeden garb) uprzedza o wypukłym progu spowalniającym (zwykle w strefach z ograniczeniem prędkości).',
          'Znaki zwężenia jezdni: A-12a (zwężenie dwustronne), A-12b (zwężenie prawostronne — kończy się lub zwęża prawa strona) oraz A-12c (zwężenie lewostronne). Znak A-20 („Odcinek jezdni o ruchu dwukierunkowym”) ostrzega z kolei jadących jezdnią jednokierunkową, że za znakiem rozpoczyna się ruch w obu kierunkach.',
          'Znak A-13 („Ruchomy most”) ostrzega przed mostem zwodzonym lub obrotowym. Znak A-31 („Niebezpieczne pobocze”) przedstawia pojazd przechylony na prawe pobocze (lub lewe na jezdni jednokierunkowej) — oznacza miękkie, gruntowe lub oberwane pobocze, na które zjazd przy wyższej prędkości grozi ściągnięciem samochodu do rowu.',
        ],
        keyRuleHighlightPl:
            'A-11 (2 garby) = nierówna droga | A-11a (1 garb) = próg zwalniający | A-12a/b/c = zwężenie (obustronne / prawe / lewe) | A-20 = ruch dwukierunkowy | A-31 = niebezpieczne pobocze!',
        relatedSignCodes: <String>[
          'A-11',
          'A-11a',
          'A-12a',
          'A-12b',
          'A-12c',
          'A-13',
          'A-20',
          'A-31',
        ],
        wordTrapWarningPl:
            'Pułapka egzaminacyjna: A-11 (dwa pagórki) bywa mylone z A-11a (jeden pagórek — próg zwalniający). Dodatkowo przy zwężeniu A-12b (prawostronne) pierwszeństwo przy zmianie pasa mają pojazdy jadące pasem, który NIE zanika (chyba że działa jazda na suwak w warunkach zatoru!).',
        legalBasisPl: '§ 7 oraz § 13 ust. 2 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'Dwa garby = wyboje (A-11). Jeden garb = próg zwalniający (A-11a). Przechylone auto na A-31 = miękkie pobocze, nie zjeżdżaj na nie!',
        practicalExamplePl:
            'Po remoncie asfaltu na drodze wojewódzkiej krawędź jezdni jest o 10 cm wyższa od żwirowego pobocza i stoi znak A-31. Nie zjeżdżasz prawym kołem poza asfalt przy wymijaniu dużych aut — zmniejszasz prędkość na swoim pasie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'A-11 (dwa garby): ogólne nierówności nawierzchni na dłuższym odcinku',
            rightLabelPl:
                'A-11a (jeden garb): pojedynczy próg zwalniający (zwolnij mocno przed najazdem)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'A-12a (zwężenie z obu stron), A-12b (z prawej), A-12c (z lewej), A-20 (ruch dwukierunkowy)',
            rightLabelPl:
                'Zjazd na miękkie pobocze przy znaku A-31 z pełną prędkością',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co dokładnie oznacza znak ostrzegawczy A-31 (samochód przechylony na krawędzi)?',
          optionsPl: <String>[
            'Odcinek drogi o dużym bocznym wietrze.',
            'Niebezpieczne (miękkie, oberwane lub obniżone) pobocze.',
            'Zakaz wjazdu pojazdów o wysoko położonym środku ciężkości.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak A-31 ostrzega o niebezpiecznym poboczu (miękkim lub obniżonym względem jezdni), na które zjazd grozi utratą panowania nad pojazdem.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s08',
        titlePl: 'Roboty, śliska jezdnia, wiatr, kamienie i A-30 (tło żółte)',
        bodyParagraphsPl: <String>[
          'Znaki ostrzegawcze ustawiane tymczasowo w związku z robotami na drodze mają ŻÓŁTE TŁO (w przypadku znaków A-7 i A-14 żółte tło jest stałe). Oznakowanie tymczasowe w rejonie robót ma pierwszeństwo przed stałym, jeśli wskazania są sprzeczne. A-14 („Roboty na drodze”) ostrzega przed pracownikami, maszynami i zmianami organizacji ruchu.',
          'Zagrożenia nawierzchniowe i pogodowe: A-15 („Śliska jezdnia”), A-32 („Oszronienie jezdni” — śnieżynka, gołoledź zwłaszcza na mostach), A-28 („Sypki żwir” — luźne kamyki uszkadzające szyby i wydłużające hamowanie), A-25 („Spadające odłamki skalne”) oraz A-19 („Boczny wiatr” — rękaw wiatrowy na wiaduktach i wyjazdach z lasu).',
          'Pozostałe znaki specjalne: A-26 („Lotnisko” — nisko przelatujące samoloty i nagły hałas), A-27 („Nabrzeże lub brzeg rzeki” — droga kończy się wodą lub biegnie niezabezpieczonym brzegiem) oraz A-30 („Inne niebezpieczeństwo” — wykrzyknik). Pod znakiem A-30 umieszcza się tabliczkę T (np. T-8 niewidomi, T-10 bocznica kolejowa, T-11 prom, T-14 częste wypadki) wyjaśniającą rodzaj zagrożenia.',
        ],
        keyRuleHighlightPl:
            'Żółte tło znaków przy robotach = oznakowanie tymczasowe! | A-14 roboty | A-15 ślisko | A-19 wiatr | A-25 skały | A-26 lotnisko | A-27 rzeka | A-28 żwir | A-32 lód | A-30 inne (z tabliczką T)!',
        relatedSignCodes: <String>[
          'A-14',
          'A-15',
          'A-19',
          'A-25',
          'A-26',
          'A-27',
          'A-28',
          'A-30',
          'A-32',
        ],
        wordTrapWarningPl:
            'Pułapka WORD: Znak A-15 (śliska jezdnia) ostrzega o możliwości poślizgu z powodu wilgoci, błota czy liści, natomiast A-32 (śnieżynka) ostrzega konkretnie o oszronieniu/oblodzeniu. Z kolei pod A-30 (wykrzyknik) ZAWSZE czytaj tabliczkę pod spodem!',
        legalBasisPl:
            '§ 3 ust. 5, § 8, § 10–13 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'Wykrzyknik A-30 sam nic nie mówi — odpowiedź jest na białej tabliczce T pod nim! Śnieżynka A-32 = lód, poślizg auta A-15 = ślisko.',
        practicalExamplePl:
            'Przejeżdżasz przez strefę robót (A-14) w letnim deszczu, gdzie leży świeżo rozsypany żwir (A-28): zwiększasz odstęp do auta przed sobą, żeby kamyki nie pękły przedniej szyby, i nie hamujesz gwałtownie.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'A-14 + żółte tło znaków: tymczasowa organizacja ruchu przy robotach drogowych',
            rightLabelPl:
                'Ignorowanie żółtych linii i żółtych znaków, bo „na co dzień stoi tu inny znak”',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'A-15 (śliska jezdnia), A-32 (oszronienie), A-28 (sypki żwir), A-19 (boczny wiatr)',
            rightLabelPl:
                'A-30 (wykrzyknik): inne niebezpieczeństwo precyzowane tabliczką T pod znakiem',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jaki kolor tła mają tymczasowe znaki pionowe (np. zakazu lub informacyjne) ustawione na czas robót drogowych?',
          optionsPl: <String>[
            'Zawsze biały, zmienia się tylko kolor symbolu na czerwony.',
            'Żółty (oznakowanie tymczasowe na czas robót).',
            'Niebieski z pomarańczową obwódką.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znaki tymczasowe związane z robotami na drodze (poza znakami A-7 i A-14, które stale mają żółte tło) wykonuje się na żółtym tle.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s09',
        titlePl: 'Piesi, dzieci, rowerzyści i zwierzęta (A-16..A-18b, A-24)',
        bodyParagraphsPl: <String>[
          'Znak A-16 („Przejście dla pieszych”) TYLKO OSTRZEGA przed zbliżaniem się do przejścia (np. poza miastem lub w miejscu o ograniczonej widoczności). Samym przejściem dla pieszych wyznaczającym miejsce przejścia jest dopiero znak informacyjny D-6 (niebieski kwadrat) i pasy P-10!',
          'Znak A-17 („Dzieci”) oznacza miejsce szczególnie uczęszczane przez dzieci (szkoła, przedszkole, boisko) — zachowaj maksymalną czujność, bo dziecko może wybiec nagle zza zaparkowanego pojazdu. Znak A-24 („Rowerzyści”) ostrzega przed miejscem, w którym rowerzyści wjeżdżają z drogi dla rowerów na jezdnię lub przez nią przejeżdżają.',
          'Znaki A-18a (zwierzęta gospodarskie — krowa) i A-18b (zwierzęta dzikie — jeleń w skoku). Przy znaku A-18b obowiązuje kluczowa zasada ratowania życia: jeśli na drogę nagle wybiegnie sarna lub dzik, HAMUJ AWARYJNIE NA WPROST — nigdy nie wykonuj gwałtownego skrętu kierownicą na przeciwny pas ruchu (czołowe zderzenie z innym autem) ani na pobocze w drzewo!',
        ],
        keyRuleHighlightPl:
            'A-16 ostrzega przed przejściem (samo przejście to D-6!) | A-17 dzieci | A-24 rowerzyści | A-18b dzikie zwierzęta: hamuj na wprost, NIE uciekaj na przeciwny pas ani w drzewo!',
        relatedSignCodes: <String>['A-16', 'A-17', 'A-18a', 'A-18b', 'A-24', 'D-6'],
        wordTrapWarningPl:
            'Podwójna pułapka WORD: 1) Zakaz wyprzedzania i omijania dotyczy samego przejścia (D-6 / P-10), a nie odcinka już przy ostrzegawczym A-16 — ale widząc A-16 zwalniasz i przygotowujesz się do ustąpienia pieszemu! 2) Przy A-18b, gdy przebiegnie jedna sarna, z lasu prawie zawsze wyskakują kolejne.',
        legalBasisPl:
            '§ 9 ust. 1 i 3 oraz § 10 ust. 1 ZSD; art. 26–27 Ustawy Prawo o ruchu drogowym',
        mnemonicTipPl:
            'A-16 = „Uwaga, będzie zebra (D-6)!”. A-18b = „Hamuj prosto, nie w drzewo!”.',
        practicalExamplePl:
            'Jedziesz o zmierzchu leśną drogą za znakiem A-18b. Redukujesz prędkość i obserwujesz pobocza światłami mijania/drogowymi; gdy w świetle reflektorów widzisz parę błyszczących oczu na poboczu, od razu zwalniasz i ostrzegasz klaksonem.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'A-16: ostrzega przed zbliżaniem się do przejścia | D-6: wyznacza samo przejście',
            rightLabelPl:
                'Traktowanie A-16 jako samego przejścia dla pieszych',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'A-18b (dzikie zwierzęta): hamowanie awaryjne na własnym pasie ruchu',
            rightLabelPl:
                'Gwałtowny unik na przeciwległy pas ruchu lub pobocze z drzewami przed sarną',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą oznaczoną znakiem A-18b (zwierzęta dzikie). Nagle tuż przed maskę wybiega sarna, a z naprzeciwka jadą inne pojazdy. Jak powinieneś zareagować?',
          optionsPl: <String>[
            'Gwałtownie skręcić na przeciwny pas, aby ominąć zwierzę.',
            'Zjechać gwałtownie na zadrzewione pobocze.',
            'Hamować awaryjnie na wprost na własnym pasie ruchu, nie zjeżdżając na przeciwny pas ani w drzewo.',
          ],
          correctOptionIndex: 2,
          explanationPl:
              'Gwałtowny manewr ominięcia na przeciwny pas lub w drzewo kończy się zwykle tragiczniejszym zderzeniem niż uderzenie w zwierzę po maksymalnym wyhamowaniu na własnym pasie.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m04_s10',
        titlePl: 'Spadki/wzniesienia (A-22, A-23), światła (A-29) i zator/wypadek',
        bodyParagraphsPl: <String>[
          'Znaki pochylenia drogi czytasz od lewej do prawej strony: A-22 („Niebezpieczny zjazd”) pokazuje trójkąt opadający w dół, natomiast A-23 („Stromy podjazd”) pokazuje trójkąt wznoszący się w górę. Liczba w procentach (np. „10%”) oznacza spadek lub wzniesienie wynoszące 10 metrów różnicy wysokości na każde 100 metrów długości drogi!',
          'Na długim, stromym zjeździe (A-22) nigdy nie zjeżdżaj na luzie ani z wciśniętym sprzęgłem — hamuj silnikiem (redukcja na niższy bieg), aby uniknąć przegrzania hamulców i utraty skuteczności hamowania.',
          'Znak A-29 („Sygnały świetlne”) ostrzega przed miejscem, w którym ruch jest kierowany sygnalizacją świetlną (np. poza miastem lub przy zwężeniu wahadłowym). Z kolei A-33 („Zator drogowy”) ostrzega o częstym tworzeniu się korków (zachowaj odstęp i w razie nagłego zatrzymania włącz światła awaryjne jako ostatni w kolumnie), a A-34 („Wypadek drogowy”) uprzedza o miejscu wypadku na drodze.',
        ],
        keyRuleHighlightPl:
            'A-22 = zjazd w dół (hamuj silnikiem!) | A-23 = podjazd w górę | 10% = 10 m na 100 m drogi | A-29 = sygnalizacja | A-33 = zator | A-34 = wypadek!',
        relatedSignCodes: <String>['A-22', 'A-23', 'A-29', 'A-33', 'A-34'],
        wordTrapWarningPl:
            'Klasyczny błąd z tabliczek procentowych: kursanci myślą, że „10%” to kąt 10 stopni. Nie! 10% to 10 m różnicy wysokości na 100 m drogi (czyli ok. 5,7°), a w górach zjazdy 10–12% wymagają bezwzględnego hamowania silnikiem!',
        legalBasisPl:
            '§ 11 oraz § 13 ust. 3–4 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
            'Czytaj jak wykres od lewej do prawej: zjeżdżasz w dół = A-22. Wspinasz się pod górę = A-23. A-29 = trzy kolorowe kropki (światła).',
        practicalExamplePl:
            'Przed zjazdem w górach widzisz znak A-22 z opisem „10%” i tabliczką T-2 „↑ 3 km ↑”. Redukujesz bieg z 5. na 3., zdejmujesz nogę z gazu i kontrolujesz prędkość silnikiem, tylko delikatnie wspomagając się hamulcem zasadniczym.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'A-22 (zjazd w dół): hamowanie silnikiem na niższym biegu',
            rightLabelPl:
                'Zjazd ze stromego wzniesienia na luzie (biegu jałowym) i ciągłe trzymanie hamulca',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                '10% na A-22/A-23 oznacza 10 m różnicy wysokości na każde 100 m długości drogi',
            rightLabelPl:
                'A-29 (sygnalizacja świetlna), A-33 (zator drogowy), A-34 (wypadek drogowy)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Co oznacza liczba „10%” umieszczona na znaku A-22 (niebezpieczny zjazd)?',
          optionsPl: <String>[
            'Kąt nachylenia drogi wynosi 10 stopni.',
            'Spadek drogi wynosi 10 metrów różnicy wysokości na każde 100 metrów długości drogi.',
            'Należy zmniejszyć prędkość o 10% względem dopuszczalnej.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Pochylenie podawane w procentach na znakach A-22 i A-23 oznacza zmianę wysokości w metrach na odcinku 100 m drogi (10% = 10 m na 100 m).',
        ),
        minimumReadSeconds: 35,
      ),
    ],
  );

  static const OskModule _module05 = OskModule(
    moduleNumber: 5,
    id: 'osk_module_05',
    titlePl: 'Znaki zakazu (B-1..B-44) cz. 1 — ruch, skręt, wyprzedzanie, wymiary',
    subtitlePl:
        'Zakazy ruchu i wjazdu (B-1 vs B-2), pojazdy (B-3..B-14), gabaryty (B-15..B-19), B-20 STOP, skręt/zawracanie i wyprzedzanie (B-21..B-32)',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[1],
    topicKeywordsPl: <String>[
      'znaki zakazu',
      'zakaz ruchu',
      'zakaz wjazdu',
      'zakaz skrętu',
      'zakaz zawracania',
      'zakaz wyprzedzania',
      'stop',
      'masa całkowita',
      'nacisk na oś',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m05_s01',
        titlePl: 'B-1 (Zakaz ruchu w obu kierunkach) vs B-2 (Zakaz wjazdu)',
        bodyParagraphsPl: <String>[
          'Znak B-1 („Zakaz ruchu w obu kierunkach”) — białe koło z czerwoną obwódką — oznacza całkowity zakaz ruchu pojazdów (zarówno silnikowych, jak i rowerów czy pojazdów zaprzęgowych) na drodze po obu stronach. Znak ten zamyka odcinek drogi z obu końców.',
          'Znak B-2 („Zakaz wjazdu”) — czerwone koło z białym poziomym pasem — zabrania wjazdu pojazdów wyłącznie od strony, po której został umieszczony. Najczęściej stoi na wylocie ulicy jednokierunkowej (od strony przeciwnej znajduje się znak D-3).',
          'Oznacza to kluczową różnicę praktyczną: za znakiem B-2 z przeciwka legalnie wyjeżdżają pojazdy! Z kolei za znakiem B-1 ruch jest zamknięty w obu kierunkach (chyba że pod znakiem umieszczono tabliczkę wyłączającą np. „Nie dotyczy mieszkańców” lub „Nie dotyczy rowerów”).',
        ],
        keyRuleHighlightPl:
          'B-1 = zamknięte w OBIE strony (nikt nie jedzie). B-2 = zakaz wjazdu tylko z TWOJEJ strony (z przeciwka wyjeżdżają auta na jednokierunkowej!).',
        relatedSignCodes: <String>['B-1', 'B-2', 'D-3'],
        wordTrapWarningPl:
          'Na egzaminie WORD kursanci mylą B-1 z B-2 lub wjeżdżają pod B-2 przy skręcie na drogę jednokierunkową. Wjazd pod B-2 to jazda pod prąd — natychmiastowy wynik negatywny!',
        legalBasisPl:
          '§ 16 oraz § 17 ust. 1 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'B-1 jest PUSTY w środku (jak zamknięty plac — zero ruchu w obie strony). B-2 ma CZERWONĄ TARCZĘ z białą belką (szlaban przed Tobą — z przeciwka jadą!).',
        practicalExamplePl:
          'Egzaminator mówi: „Na najbliższym skrzyżowaniu proszę skręcić w lewo”. Widzisz jednak po lewej stronie znak B-2. Zamiast wjeżdżać pod prąd, informujesz egzaminatora o zakazie i pytasz o dalszy kierunek lub jedziesz prosto.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-1: zakaz ruchu w obu kierunkach (dotyczy też rowerów bez tabliczki T-22)',
            rightLabelPl:
                'B-2: zakaz wjazdu tylko z tej strony (z przeciwka ruch jest dozwolony)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Prowadzenie roweru pieszo chodnikiem mimo znaku B-1 lub B-2 (jesteś pieszym)',
            rightLabelPl:
                'Wjazd rowerem pod znak B-2 na jezdnię jednokierunkową bez tabliczki „Nie dotyczy rowerów”',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czym różni się obowiązywanie znaku B-1 od znaku B-2?',
          optionsPl: <String>[
            'B-1 dotyczy tylko samochodów ciężarowych, a B-2 wszystkich pojazdów.',
            'B-1 zamyka ruch w obu kierunkach, a B-2 zabrania wjazdu tylko od strony znaku (z przeciwka mogą jechać pojazdy).',
            'B-2 zamyka ruch w obu kierunkach, a B-1 tylko w jednym kierunku.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'B-1 to zakaz ruchu w obu kierunkach. B-2 zabrania wjazdu wyłącznie od strony ustawienia znaku — po drugiej stronie stoi najczęściej D-3 (droga jednokierunkowa).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m05_s02',
        titlePl: 'Zakazy dla konkretnych pojazdów (B-3..B-12) — pułapka B-3 vs B-4',
        bodyParagraphsPl: <String>[
          'Znak B-3 („Zakaz wjazdu pojazdów silnikowych, z wyjątkiem motocykli jednośladowych”) zabrania wjazdu samochodom osobowym, ciężarowym, autobusom oraz motocyklom z wózkiem bocznym, ale DOPUSZCZA wjazd motocykli jednośladowych (dwukołowych) oraz motorowerów i rowerów!',
          'Pozostałe znaki z tej grupy precyzyjnie wskazują wykluczone pojazdy: B-3a (zakaz wjazdu autobusów), B-4 (zakaz wjazdu motocykli — dotyczy wszystkich motocykli!), B-5 (zakaz wjazdu samochodów ciężarowych o DMC powyżej 3,5 t), B-6 (zakaz wjazdu ciągników rolniczych i pojazdów wolnobieżnych) oraz B-7 (zakaz wjazdu pojazdów silnikowych z przyczepą, z wyjątkiem przyczepy jednoosiowej lub naczepy).',
          'Dla pojazdów niezmechanizowanych i lekkich stosuje się: B-8 (zakaz wjazdu pojazdów zaprzęgowych), B-9 (zakaz wjazdu rowerów — dotyczy też hulajnóg elektrycznych i UTO na jezdni), B-10 (zakaz wjazdu motorowerów), B-11 (zakaz wjazdu wózków rowerowych i rowerów wielośladowych) oraz B-12 (zakaz wjazdu wózków ręcznych).',
        ],
        keyRuleHighlightPl:
          'PUŁAPKA B-3 vs B-4: pod B-3 motocykl JEDNOŚLADOWY może wjechać (zakaz dotyczy aut i pojazdów wielośladowych), pod B-4 nie może żaden motocykl!',
        relatedSignCodes: <String>[
          'B-3',
          'B-3a',
          'B-4',
          'B-5',
          'B-6',
          'B-7',
          'B-8',
          'B-9',
          'B-10',
          'B-11',
          'B-12',
        ],
        wordTrapWarningPl:
          'Najczęstsza pułapka WORD w tej grupie: pytanie „Czy kierujący motocyklem jednośladowym może wjechać za znak B-3 (symbol samochodu osobowego)?”. Odpowiedź: TAK! Natomiast za znak B-5 (ciężarówka) nie może wjechać żaden pojazd lub zespół o DMC > 3,5 t (chyba że na znaku wpisano inną wartość tonażu).',
        legalBasisPl:
          '§ 18 ust. 1–12 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'B-3 ma sylwetkę AUTA → blokuje auta (i 3-ślady), ale jednośladowy motocykl „prześlizgnie się” obok. B-7 ma AUTO + PRZYCZEPĘ → przyczepa 1-osiowa lub naczepa przejedzie!',
        practicalExamplePl:
          'Prowadzisz samochód osobowy z przyczepą kempingową jednoosiową i widzisz znak B-7. Ponieważ przyczepa ma tylko jedną oś, zakaz B-7 Cię nie dotyczy i możesz jechać dalej.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-3 (symbol auta): wjazd motocyklem jednośladowym jest DOZWOLONY',
            rightLabelPl:
                'B-4 (symbol motocykla): wjazd jakimkolwiek motocyklem jest ZABRONIONY',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'B-7: wolno wjechać z przyczepą jednoosiową lub naczepą',
            rightLabelPl:
                'B-5: dotyczy pojazdów ciężarowych o DMC > 3,5 t (nie dotyczy osobówek!)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy kierujący motocyklem jednośladowym może wjechać na drogę oznaczoną znakiem B-3 (zakaz wjazdu pojazdów silnikowych)?',
          optionsPl: <String>[
            'Nie, znak B-3 zakazuje ruchu wszystkich pojazdów wyposażonych w silnik.',
            'Tak, znak B-3 nie dotyczy motocykli jednośladowych.',
            'Tak, ale tylko w obszarze zabudowanym i z wyłączonym silnikiem.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 18 ust. 1 Rozporządzenia ZSD znak B-3 zabrania wjazdu pojazdów silnikowych z wyjątkiem motocykli jednośladowych.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m05_s03',
        titlePl: 'Ładunki niebezpieczne i ochrona wód (B-13, B-13a, B-14)',
        bodyParagraphsPl: <String>[
          'Trzy bardzo podobne znaki z ciężarówką chronią ludzi i środowisko przed towarami niebezpiecznymi (ADR). Znak B-13 („Zakaz wjazdu pojazdów z materiałami wybuchowymi lub łatwo zapalnymi”) przedstawia tył ciężarówki z wybuchem/płomieniem nad nią.',
          'Znak B-13a („Zakaz wjazdu pojazdów z materiałami niebezpiecznymi”) przedstawia ciężarówkę z pomarańczową tablicą/ładunkiem na skrzyni — jest najszerszy i zabrania wjazdu WSZYSTKIM pojazdom oznakowanym pomarańczowymi tablicami ostrzegawczymi ADR (np. przed długimi tunelami lub centrami miast).',
          'Znak B-14 („Zakaz wjazdu pojazdów z materiałami mogącymi skazić wodę”) przedstawia ciężarówkę-cysternę z ładunkiem nad niebieskimi falami wody. Ustawia się go w strefach ochronnych ujęć wody pitnej, przy rzekach i zbiornikach wodnych.',
        ],
        keyRuleHighlightPl:
          'B-13 = ogień/wybuch (wybuchowe/łatwo zapalne) | B-13a = pomarańczowy prostokąt ADR (wszelkie niebezpieczne) | B-14 = niebieskie fale (skażające wodę)!',
        relatedSignCodes: <String>['B-13', 'B-13a', 'B-14'],
        wordTrapWarningPl:
          'Egzaminatorzy uwielbiają zestawiać B-13 z B-13a oraz B-14: pamiętaj, że B-13 dotyczy wyłącznie materiałów wybuchowych lub łatwo zapalnych, natomiast B-13a obejmuje WSZYSTKIE materiały niebezpieczne wymagające oznakowania pojazdu.',
        legalBasisPl:
          '§ 19 ust. 1–3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'Patrz na ikonę: PŁOMIEŃ = B-13 (wybuchowe/zapalne). POMARAŃCZOWA SKRZYNIA = B-13a (każdy ADR). NIEBIESKIE FALE = B-14 (woda!).',
        practicalExamplePl:
          'Przed wjazdem do tunelu miejskiego stoi znak B-13a. Zwykły samochód osobowy przewożący jedną małą butlę turystyczną na własny użytek (nieoznakowany tablicami ADR) może wjechać, ale cysterna z paliwem lub gazem oznakowana pomarańczową tablicą musi wybrać objazd.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-13 (płomień): zakaz dla materiałów wybuchowych i łatwo zapalnych',
            rightLabelPl:
                'B-13a (pomarańczowa skrzynia): zakaz dla WSZYSTKICH towarów niebezpiecznych ADR',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'B-14 (niebieskie fale): zakaz dla substancji mogących skazić wodę',
            rightLabelPl:
                'Pojazd nieoznakowany tablicami ADR wjeżdżający za B-13a (np. osobówka)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który znak zakazuje wjazdu pojazdom przewożącym materiały mogące skazić wodę (np. w strefie ujęć wody pitnej)?',
          optionsPl: <String>[
            'B-13 (ciężarówka z symbolem wybuchu/płomienia).',
            'B-13a (ciężarówka z pomarańczowym prostokątem).',
            'B-14 (ciężarówka nad niebieskimi falami wody).',
          ],
          correctOptionIndex: 2,
          explanationPl:
              'Znak B-14 przedstawia pojazd z ładunkiem nad niebieskimi falami i zakazuje wjazdu pojazdów z materiałami mogącymi skazić wodę.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m05_s04',
        titlePl: 'Masy i wymiary (B-15..B-19) — gigantyczna pułapka RMC vs DMC!',
        bodyParagraphsPl: <String>[
          'Znaki ograniczeń gabarytowych i masowych określają maksymalne parametry pojazdu (wraz z ładunkiem), który może wjechać na dany odcinek: B-15 (zakaz wjazdu pojazdów o szerokości ponad X m — strzałki po bokach), B-16 (wysokość ponad X m — strzałki góra/dół, np. przed niskim wiaduktem), B-17 (długość pojazdu lub zespołu pojazdów ponad X m — ciężarówka ze strzałką pod spodem).',
          'Znak B-18 („Zakaz wjazdu pojazdów o rzeczywistej masie całkowitej ponad X t”) dotyczy RZECZYWISTEJ MASY CAŁKOWITEJ (RMC), czyli tego, ile pojazd waży w danej chwili z ładunkiem i pasażerami — a NIE dopuszczalnej masy całkowitej (DMC) wpisanej w dowodzie rejestracyjnym!',
          'Znak B-19 („Zakaz wjazdu pojazdów o nacisku pojedynczej osi napędowej większym niż X t”) chroni nawierzchnię drogi (np. mostów i dróg lokalnych) przed zniszczeniem przez zbyt duży nacisk jednej osi na asfalt.',
        ],
        keyRuleHighlightPl:
          'PUŁAPKA #1 WORD: B-18 dotyczy RZECZYWISTEJ masy całkowitej (RMC), a nie DMC z dowodu! Pusty bus o DMC 3,5 t ważący aktualnie 2,2 t MOŻE wjechać za znak B-18 „2,5 t”!',
        relatedSignCodes: <String>['B-15', 'B-16', 'B-17', 'B-18', 'B-19'],
        wordTrapWarningPl:
          'Kandydaci niemal zawsze mylą DMC z RMC na znaku B-18. Zapamiętaj: B-5 (symbol ciężarówki) odnosi się do DMC (3,5 t), natomiast B-18 (liczba np. „5 t” w kółku) odnosi się wyłącznie do RZECZYWISTEJ masy całkowitej w chwili przejazdu!',
        legalBasisPl:
          '§ 20 ust. 1–5 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'Strzałki BOKI = B-15 (szerokość). Strzałki GÓRA/DÓŁ = B-16 (wysokość). Ciężarówka + długa strzałka = B-17 (długość). Sama liczba „t” = B-18 (Rzeczywista Masa!). Koło na osi = B-19 (nacisk osi).',
        practicalExamplePl:
          'Jedziesz autem dostawczym o DMC 3,5 t, które na pusto waży 2,1 t. Przed małym mostkiem stoi znak B-18 „2,5 t”. Możesz bezpiecznie przejechać, bo Twoja rzeczywista masa całkowita (2,1 t) nie przekracza 2,5 t.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-18 „3,5 t”: sprawdza RZECZYWISTĄ masę całkowitą (RMC) na wadze w danej chwili',
            rightLabelPl:
                'B-5 (ciężarówka): odnosi się do DOPUSZCZALNEJ masy całkowitej (DMC > 3,5 t)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Przejazd pustym pojazdem (RMC 2,2 t, DMC 3,5 t) za znak B-18 „3 t”',
            rightLabelPl:
                'Wjazd autem wyższym niż wskazane na B-16 (np. kamperem 3,2 m pod wiadukt B-16 „3,0 m”)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Przed mostem stoi znak B-18 z napisem „2,5 t”. Czy możesz wjechać samochodem o DMC 3,5 t, którego rzeczywista masa w tej chwili wynosi 2,0 t?',
          optionsPl: <String>[
            'Nie, ponieważ o możliwości wjazdu decyduje DMC wpisana w dowodzie rejestracyjnym.',
            'Tak, ponieważ znak B-18 dotyczy rzeczywistej masy całkowitej (RMC), która wynosi 2,0 t.',
            'Tak, ale tylko z prędkością do 20 km/h.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak B-18 zakazuje wjazdu pojazdom o rzeczywistej masie całkowitej większej niż wskazana na znaku. Przy RMC 2,0 t i limicie 2,5 t wjazd jest dozwolony.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m05_s05',
        titlePl: 'Znak B-20 STOP (ośmiokąt) — 3 żelazne reguły zatrzymania',
        bodyParagraphsPl: <String>[
          'Znak B-20 („STOP”) ma jako jedyny w Polsce kształt ośmiokąta, aby kierowca rozpoznał go nawet z tyłu lub gdy znak jest całkowicie zasypany śniegiem. Nakazuje on BEZWZGLĘDNE zatrzymanie pojazdu przed wjazdem na skrzyżowanie (lub przejazd kolejowy) oraz ustąpienie pierwszeństwa kierującym poruszającym się drogą z pierwszeństwem.',
          'Żelazne reguły zatrzymania przy B-20: 1) Koła pojazdu muszą stanąć do pełnego ZERA (0 km/h) — tzw. „toczenie się na jedynce” oznacza oblany egzamin! 2) Zatrzymujesz się w miejscu wyznaczonym linią bezwzględnego zatrzymania P-12 (gruba ciągła linia w poprzek pasa), a gdy jej nie ma — w takim miejscu, z którego masz dobrą widoczność na drogę z pierwszeństwem (przed krawędzią jezdni poprzecznej).',
          '3) Jeśli przed Tobą zatrzymało się inne auto na linii P-12 i ruszyło, TY również musisz zatrzymać się na linii P-12 lub w miejscu z dobrą widocznością — zatrzymanie 10 metrów wcześniej „w kolejce” za innym autem NIE zalicza znaku B-20!',
        ],
        keyRuleHighlightPl:
          'B-20 STOP: 1) Koła do 0 km/h! 2) Zatrzymanie na linii P-12 (a gdy jej brak — przed krawędzią jezdni w miejscu dobrej widoczności). 3) Każdy pojazd zatrzymuje się osobno!',
        relatedSignCodes: <String>['B-20', 'P-12', 'A-7'],
        wordTrapWarningPl:
          'Dwie klasyczne „jedynki” na egzaminie praktycznym: 1) „Przetoczenie się” przez STOP bez pełnego wyhamowania do 0 km/h; 2) Zatrzymanie się w odległości kilku metrów przed linią P-12 za poprzedzającym autem i wjazd na skrzyżowanie bez ponownego zatrzymania na P-12.',
        legalBasisPl:
          '§ 21 ust. 1–2 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'OŚMIOKĄT = 8 liter w słowie „ZATRZYMAJ” lub 8 sekund spokoju. Pamiętaj: P-12 to Twoja meta przed startem na skrzyżowanie.',
        practicalExamplePl:
          'Dojeżdżasz do skrzyżowania z B-20, przed Tobą stoi już jedno auto na linii P-12. Gdy poprzednik rusza, podjeżdżasz do linii P-12, zatrzymujesz koła na 0 km/h, rozglądasz się w lewo-prawo-lewo i dopiero gdy droga jest wolna, wjeżdżasz.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Pełne zatrzymanie do 0 km/h na linii P-12 (lub przed krawędzią z dobrą widocznością)',
            rightLabelPl:
                'Zwolnienie do 3 km/h i „przetoczenie się” na 1. biegu, gdy droga wydaje się pusta',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Ponowne zatrzymanie w wyznaczonym miejscu, nawet jeśli stałeś wcześniej w kolejce 10 m przed P-12',
            rightLabelPl:
                'Brak zatrzymania na P-12, bo zatrzymałeś się 10 m wcześniej za poprzednim autem',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakim miejscu należy zatrzymać pojazd przed znakiem B-20 (STOP), jeśli na jezdni nie wyznaczono linii zatrzymania P-12?',
          optionsPl: <String>[
            'Dokładnie na wysokości słupka ze znakiem B-20, niezależnie od widoczności.',
            'W miejscu zapewniającym dobrą widoczność drogi z pierwszeństwem, przed wjazdem na skrzyżowanie.',
            'W dowolnym miejscu w odległości do 15 m przed skrzyżowaniem.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Gdy brak linii P-12, zatrzymujesz się w miejscu, z którego masz dobrą widoczność drogi z pierwszeństwem (przed krawędzią jezdni poprzecznej).',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m05_s06',
        titlePl: 'Zakaz skrętu (B-21/B-22) vs Zakaz zawracania (B-23/B-24)',
        bodyParagraphsPl: <String>[
          'Znak B-21 („Zakaz skręcania w lewo”) zabrania skręcania w lewo ORAZ ZAWRACANIA na najbliższym skrzyżowaniu! Dlaczego? Ponieważ manewr zawracania na skrzyżowaniu jest w istocie podwójnym skrętem w lewo — skoro pierwszy skręt w lewo jest zakazany, zawracanie również jest niemożliwe.',
          'Znak B-23 („Zakaz zawracania”) zabrania WYŁĄCZNIE zawracania (aż do najbliższego skrzyżowania włącznie), ale NIE ZABRANIA skrętu w lewo! Skręcając w lewo pod znakiem B-23, jedziesz w inną drogę, zamiast wracać po własnych śladach.',
          'Znak B-22 („Zakaz skręcania w prawo”) zabrania skrętu w prawo na najbliższym skrzyżowaniu. Znak B-24 („Koniec zakazu zawracania”) odwołuje zakaz B-23 jeszcze przed najbliższym skrzyżowaniem.',
        ],
        keyRuleHighlightPl:
          'B-21 (zakaz w lewo) = ZABRANIA TEŻ zawracania! B-23 (zakaz zawracania) = POZWALA skręcić w lewo!',
        relatedSignCodes: <String>['B-21', 'B-22', 'B-23', 'B-24'],
        wordTrapWarningPl:
          'Klasyczna pułapka teoretyczna i praktyczna: „Czy za znakiem B-23 wolno skręcić w lewo?”. TAK! Z kolei znak B-21 zabrania zarówno skrętu w lewo, jak i zawracania na najbliższym skrzyżowaniu (chyba że dotyczy wyznaczonego pasa ruchu lub ma tabliczkę).',
        legalBasisPl:
          '§ 22 ust. 1–4 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'B-21 (strzałka w lewo) blokuje CAŁĄ lewą stronę (i skręt, i nawrót). B-23 (U-turn) blokuje tylko POWRÓT do tyłu — skręt w lewo w bok jest otwarty!',
        practicalExamplePl:
          'Przed skrzyżowaniem stoi znak B-23 (zakaz zawracania). Egzaminator prosi o skręt w lewo. Możesz go wykonać całkowicie legalnie, bo B-23 nie zakazuje skręcania w lewo.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-21 (zakaz skręcania w lewo): zabrania skrętu w lewo ORAZ zawracania',
            rightLabelPl:
                'B-23 (zakaz zawracania): zabrania zawracania, ale DOZWALA skręt w lewo',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Skręt w lewo na skrzyżowaniu za znakiem B-23 (zakaz zawracania)',
            rightLabelPl:
                'Zawracanie na skrzyżowaniu za znakiem B-21 (zakaz skręcania w lewo)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Które z poniższych stwierdzeń prawidłowo opisuje działanie znaków B-21 i B-23?',
          optionsPl: <String>[
            'B-21 zabrania tylko skrętu w lewo (zawracać wolno), a B-23 zabrania i zawracania, i skrętu w lewo.',
            'B-21 zabrania zarówno skrętu w lewo, jak i zawracania; B-23 zabrania zawracania, ale pozwala skręcić w lewo.',
            'Oba znaki zakazują dokładnie tego samego.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'B-21 zabrania skrętu w lewo oraz zawracania na najbliższym skrzyżowaniu. B-23 zakazuje tylko zawracania — skręt w lewo pozostaje dozwolony.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m05_s07',
        titlePl: 'Zakaz wyprzedzania (B-25 i B-26) — kogo dokładnie dotyczy?',
        bodyParagraphsPl: <String>[
          'Znak B-25 („Zakaz wyprzedzania”) zabrania kierującym pojazdami silnikowymi wyprzedzania pojazdów silnikowych WIELOŚLADOWYCH. Dwa kluczowe wnioski: 1) Za znakiem B-25 WOLNO wyprzedzać pojazdy jednośladowe (motocykl jednośladowy, motorower, rower) oraz pojazdy niesilnikowe (np. furmankę), jeśli zrobisz to bezpiecznie i bez najeżdżania na linię ciągłą!',
          '2) Znak B-25 jest skierowany do kierujących pojazdami silnikowymi. Rowerzysta jadący za znakiem B-25 może wyprzedzić inny pojazd (np. traktor czy korek), o ile nie łamie innych przepisów.',
          'Znak B-26 („Zakaz wyprzedzania przez samochody ciężarowe”) dotyczy wyłącznie kierujących samochodami ciężarowymi o DMC przekraczającej 3,5 t, ciągnikami samochodowymi oraz pojazdami specjalnymi o DMC > 3,5 t — zabrania im wyprzedzania pojazdów silnikowych wielośladowych. Kierowca samochodu osobowego (kat. B) może pod znakiem B-26 wyprzedzać bez ograniczeń wynikających z tego znaku!',
        ],
        keyRuleHighlightPl:
          'B-25: zakaz wyprzedzania pojazdów silnikowych WIELOŚLADOWYCH (jednoślad: motocykl bez kosza, motorower, rower — WOLNO wyprzedzić!). B-26: dotyczy tylko ciężarówek > 3,5 t!',
        relatedSignCodes: <String>['B-25', 'B-26'],
        wordTrapWarningPl:
          'Absolutny hit egzaminacyjny: „Czy za znakiem B-25 wolno wyprzedzić motocykl jednośladowy lub rowerzystę?”. TAK! Motocykl jednośladowy nie jest pojazdem wielośladowym, a rower nie jest pojazdem silnikowym.',
        legalBasisPl:
          '§ 23 ust. 1–2 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'B-25 ma DWA AUTA (czyli zakaz wyprzedzania „czterokołowców” / wielośladowych przez auta). Motocykl jednośladowy i rower mają po jednym śladzie — mijasz je legalnie!',
        practicalExamplePl:
          'Jedziesz samochodem osobowym poza miastem, mijasz znak B-25 i doganiasz wolno jadący motocykl jednośladowy. Jeśli masz przerywaną linię i dobrą widoczność, możesz go bezpiecznie wyprzedzić.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-25: osobówką WOLNO wyprzedzić rower, motorower, motocykl jednośladowy i zaprzęg',
            rightLabelPl:
                'B-25: osobówką NIE WOLNO wyprzedzić innego auta, ciągnika rolniczego ani motocykla z wózkiem',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'B-26: kierowca auta osobowego (DMC <= 3,5 t) może wyprzedzać inne auta',
            rightLabelPl:
                'B-26: kierowca ciężarówki (DMC > 3,5 t) nie może wyprzedzić pojazdu silnikowego wielośladowego',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który pojazd możesz legalnie wyprzedzić samochodem osobowym na odcinku oznaczonym znakiem B-25 (zakaz wyprzedzania)?',
          optionsPl: <String>[
            'Wolno jadący ciągnik rolniczy.',
            'Motocykl jednośladowy (bez przyczepy bocznej).',
            'Samochód ciężarowy jadący 30 km/h.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak B-25 zakazuje wyprzedzania pojazdów silnikowych wielośladowych. Ciągnik i ciężarówka są wielośladowe, natomiast motocykl jednośladowy można wyprzedzić.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m05_s08',
        titlePl: 'Odwołanie zakazów wyprzedzania (B-27, B-28) i koniec zakazów (B-42)',
        bodyParagraphsPl: <String>[
          'Znak B-27 („Koniec zakazu wyprzedzania”) odwołuje zakaz wprowadzony znakiem B-25, natomiast B-28 („Koniec zakazu wyprzedzania przez samochody ciężarowe”) odwołuje zakaz wprowadzony znakiem B-26.',
          'Znak B-42 („Koniec zakazów”) — białe koło z ukośnym czarnym pasem bez żadnych symboli — odwołuje jednocześnie zakazy wyrażone znakami: B-23 (zakaz zawracania), B-25 (zakaz wyprzedzania), B-26 (zakaz wyprzedzania przez ciężarówki), B-29 (zakaz używania sygnałów dźwiękowych) oraz B-33 (ograniczenie prędkości).',
          'Ważne: znak B-42 NIE odwołuje zakazów zatrzymywania się i postoju (B-35, B-36, B-37, B-38) ani zakazów strefowych (B-39, B-43)! Wszystkie te zakazy (podobnie jak B-25/B-26) odwołuje również najbliższe skrzyżowanie, chyba że droga przed i za skrzyżowaniem jest tylko łącznicą lub drogą wewnętrzną.',
        ],
        keyRuleHighlightPl:
          'B-27 kończy B-25 | B-28 kończy B-26 | B-42 kończy B-23, B-25, B-26, B-29 i B-33 (NIE kończy B-35/B-36 ani stref B-39/B-43)!',
        relatedSignCodes: <String>['B-27', 'B-28', 'B-42', 'B-25', 'B-26'],
        visualDiagramId: 'prohibition_cancel_intersection',
        wordTrapWarningPl:
          'Uważaj na podchwytliwe pytanie: „Czy znak B-42 odwołuje zakaz zatrzymywania się B-36 albo strefę ograniczonej prędkości B-43?”. NIE! B-42 odwołuje wyłącznie zakazy B-23, B-25, B-26, B-29 i B-33.',
        legalBasisPl:
          '§ 23 ust. 3–4, § 32 ust. 1–2 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'B-42 to „czysta gumka do ruchu” (prędkość, wyprzedzanie, zawracanie, klakson) — ale nie tyka parkowania (B-35/36) ani całych stref (B-39/43)!',
        practicalExamplePl:
          'Poza obszarem zabudowanym mijasz kolejno B-33 „70” oraz B-25. Po kilometrze stoi sam znak B-42. Od tego znaku możesz znowu wyprzedzać wieloślady i jechać z prędkością dopuszczalną dla danej drogi (np. 90 km/h).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-42 odwołuje: B-23, B-25, B-26, B-29 oraz B-33',
            rightLabelPl:
                'B-42 NIE odwołuje: B-35, B-36, B-37, B-38 ani stref B-39, B-43',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'B-27 kończy B-25, a B-28 kończy wyłącznie B-26',
            rightLabelPl:
                'Najbliższe skrzyżowanie odwołuje indywidualne zakazy B-25, B-26, B-29, B-33',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Którego z wymienionych zakazów NIE odwołuje znak B-42 (koniec zakazów)?',
          optionsPl: <String>[
            'Zakazu wyprzedzania (B-25).',
            'Ograniczenia prędkości (B-33).',
            'Zakazu zatrzymywania się (B-36).',
          ],
          correctOptionIndex: 2,
          explanationPl:
              'Znak B-42 odwołuje zakazy B-23, B-25, B-26, B-29 i B-33. Nie odwołuje zakazów postoju i zatrzymywania się (B-35..B-38).',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m05_s09',
        titlePl: 'Sygnały dźwiękowe (B-29/B-30) i pierwszeństwo na zwężeniu (B-31 vs D-5)',
        bodyParagraphsPl: <String>[
          'Znak B-29 („Zakaz używania sygnałów dźwiękowych”) zabrania używania klaksonu, CHYBA ŻE jest to konieczne w celu ostrzeżenia przed bezpośrednim niebezpieczeństwem (np. pieszy wychodzący wprost pod koła lub auto cofające na Ciebie). Zakaz ten odwołuje znak B-30 („Koniec zakazu używania sygnałów dźwiękowych”), znak B-42 lub najbliższe skrzyżowanie.',
          'Znak B-31 („Pierwszeństwo dla nadjeżdżających z przeciwka”) to okrągły znak zakazu z dwiema strzałkami: CZERWONA strzałka skierowana w górę (w Twoją stronę jazdy) i CZARNA strzałka skierowana w dół (z przeciwka). Oznacza to zakaz wjazdu na zwężony odcinek jezdni, jeżeli zmusiłoby to kierujących jadących z przeciwnego kierunku do zatrzymania się.',
          'Jego przeciwieństwem po drugiej stronie zwężenia jest znak D-5 („Pierwszeństwo na zwężonym odcinku jezdni”) — niebieski kwadrat z białą strzałką do góry (masz pierwszeństwo) i czerwoną strzałką w dół (jadący z przeciwka mają zakaz).',
        ],
        keyRuleHighlightPl:
          'B-31 (okrągły): Twoja strzałka do góry jest CZERWONA → STOISZ i ustępujesz! D-5 (kwadrat): Twoja strzałka do góry jest BIAŁA → JEDZIESZ pierwszy!',
        relatedSignCodes: <String>['B-29', 'B-30', 'B-31', 'D-5'],
        wordTrapWarningPl:
          'Na egzaminie często mylone są B-31 i D-5: kursanci patrzą tylko na „dwie strzałki”. Pamiętaj: okrągły znak B-31 = zakaz/ustąpienie (Twoja strzałka czerwona = stop); niebieski kwadrat D-5 = informacja o Twoim pierwszeństwie (Twoja strzałka biała).',
        legalBasisPl:
          '§ 24 oraz § 25 Rozporządzenia w sprawie znaków i sygnałów drogowych; art. 29 ust. 2 PoRD',
        mnemonicTipPl:
          'Twoja strzałka ZAWSZE wskazuje W GÓRĘ. Jeśli jest CZERWONA (jak światło czerwone) = ustępujesz (B-31). Jeśli jest BIAŁA na niebieskim tle = masz zielone światło (D-5)!',
        practicalExamplePl:
          'Przed wąskim mostkiem bez sygnalizacji widzisz znak B-31, a z przeciwka nadjeżdża samochód osobowy. Zatrzymujesz się przed zwężeniem i przepuszczasz pojazd z przeciwnego kierunku, dopiero potem wjeżdżasz na most.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-31 (okrągły, czerwona strzałka w górę): musisz ustąpić jadącym z przeciwka',
            rightLabelPl:
                'D-5 (niebieski kwadrat, biała strzałka w górę): masz pierwszeństwo na zwężeniu',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Użycie klaksonu za znakiem B-29 w celu ostrzeżenia przed bezpośrednim niebezpieczeństwem',
            rightLabelPl:
                'Trąbienie za znakiem B-29 „na powitanie” znajomego lub przy ruszaniu na zielonym',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Dojeżdżasz do zwężonego odcinka drogi oznaczonego znakiem B-31 (okrągły znak z czerwoną strzałką skierowaną w górę). Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Kierujący wjeżdżający z Twojej strony, ponieważ jedziesz pod znak okrągły.',
            'Kierujący nadjeżdżający z przeciwnego kierunku.',
            'Ten pojazd, który ma większą masę całkowitą.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak B-31 daje pierwszeństwo pojazdom nadjeżdżającym z przeciwka — nie możesz wjechać na zwężenie, jeśli zmusiłoby to je do zatrzymania.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m05_s10',
        titlePl: 'Zatrzymywanie do kontroli (B-32) i łańcuchy przeciwpoślizgowe (C-18 / art. 60)',
        bodyParagraphsPl: <String>[
          'Znak B-32 („Stój – kontrola celna”) to białe koło z czerwoną obwódką, poziomym czarnym pasem i odpowiednim napisem określającym przyczynę zatrzymania, np.: „Stój – kontrola celna”, „Kontrola graniczna”, „Policja”, „Inspekcja Drogowa” lub „Pobór opłat” (na bramkach autostradowych). Zobowiązuje on do bezwzględnego zatrzymania pojazdu i kontynuowania jazdy dopiero po zezwoleniu osoby uprawnionej (lub podniesieniu szlabanu/zapaleniu zielonego światła).',
          'W Polsce NIE istnieje znak zakazu „B” zakazujący wjazdu z łańcuchami przeciwpoślizgowymi — zamiast tego w górach stosuje się znak nakazu C-18 („Nakaz używania łańcuchów przeciwpoślizgowych” na co najmniej dwóch kołach napędowych) oraz C-19 („Koniec nakazu używania łańcuchów przeciwpoślizgowych”).',
          'Jednak zgodnie z art. 60 ust. 2 pkt 5 oraz ust. 3 PoRD obowiązuje ustawowy ZAKAZ używania łańcuchów przeciwpoślizgowych na drodze NIEPOKRYTEJ ŚNIEGIEM (niszczą asfalt!) oraz całkowity zakaz używania opon z umieszczonymi w nich na trwałe elementami przeciwślizgowymi (tzw. opon z kolcami)!',
        ],
        keyRuleHighlightPl:
          'B-32 = bezwzględne STOP do kontroli/opłaty (ruszasz dopiero po zgodzie!). Łańcuchy: C-18 nakazuje na śniegu, ale art. 60 PoRD ZABRANIA jazdy w łańcuchach po czarnym asfalcie oraz na oponach z kolcami!',
        relatedSignCodes: <String>['B-32', 'C-18', 'C-19'],
        wordTrapWarningPl:
          'Pułapka na egzaminie teoretycznym: „Czy w Polsce wolno używać opon z kolcami w okresie zimowym?”. NIE! Art. 60 ust. 2 pkt 5 PoRD zabrania używania opon z elementami przeciwślizgowymi na trwałe (kolcami), a łańcuchy (C-18) wolno zakładać wyłącznie na drogach pokrytych śniegiem!',
        legalBasisPl:
          '§ 26 oraz § 39 Rozporządzenia ZSD; art. 60 ust. 2 pkt 5 i ust. 3 Prawa o ruchu drogowym',
        mnemonicTipPl:
          'B-32 ma CZARNY SZLABAN przez środek (stój do kontroli/bramki!). C-18 (niebieski) = białe koło w łańcuchu na śniegu; na gołym asfalcie łańcuch zdjęty!',
        practicalExamplePl:
          'Zimą wjeżdżasz w góry za znak C-18 na ośnieżoną drogę — zakładasz łańcuchy na koła napędowe. Gdy po kilku kilometrach asfalt jest już czarny i odśnieżony lub mijasz znak C-19, zatrzymujesz się w bezpiecznym miejscu i zdejmujesz łańcuchy.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-32: zatrzymanie i ruszenie dopiero po sygnale funkcjonariusza / podniesieniu zapory',
            rightLabelPl:
                'Przejechanie bez zatrzymania obok znaku B-32 „Kontrola graniczna / Pobór opłat”',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Jazda z łańcuchami przeciwpoślizgowymi na drodze pokrytej śniegiem (np. za C-18)',
            rightLabelPl:
                'Jazda w łańcuchach po suchym/mokrym asfalcie bez śniegu lub na oponach z kolcami',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Kiedy zgodnie z Prawem o ruchu drogowym dozwolone jest używanie łańcuchów przeciwpoślizgowych na oponach?',
          optionsPl: <String>[
            'Przez całą zimę (od listopada do marca), niezależnie od stanu nawierzchni.',
            'Wyłącznie na drodze pokrytej śniegiem.',
            'Tylko w samochodach ciężarowych powyżej 3,5 t.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 60 ust. 3 pkt 1 PoRD używanie łańcuchów przeciwpoślizgowych na oponach jest dozwolone tylko na drodze pokrytej śniegiem.',
        ),
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module06 = OskModule(
    moduleNumber: 6,
    id: 'osk_module_06',
    titlePl: 'Znaki zakazu (B) cz. 2 — prędkość, postój i odwoływanie zakazów',
    subtitlePl:
        'Ograniczenia prędkości (B-33, B-43), zatrzymanie i postój (B-35..B-39, T-25a..c, T-26) oraz twarde reguły odwoływania zakazów',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[1, 10],
    topicKeywordsPl: <String>[
      'odwoływanie zakazów',
      'prędkość',
      'zakaz postoju',
      'zakaz zatrzymywania',
      'B-33',
      'B-34',
      'B-35',
      'B-36',
      'B-37',
      'B-38',
      'B-39',
      'B-41',
      'B-42',
      'B-43',
      'B-44',
      'T-25a',
      'T-25c',
      'D-42',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m06_s01',
        titlePl:
            'Ograniczenie prędkości (B-33) i podnoszenie limitu w mieście (np. B-33 70)',
        bodyParagraphsPl: <String>[
          'Znak B-33 („Ograniczenie prędkości”) zabrania przekraczania prędkości określonej liczbą kilometrów na godzinę umieszczoną na znaku. Zakaz obowiązuje dokładnie od miejsca ustawienia znaku (a nie dopiero za nim!) i dotyczy całej jezdni w danym kierunku jazdy.',
          'W obszarze zabudowanym (D-42) ustawowy limit wynosi 50 km/h przez całą dobę, ale zarządca drogi może podnieść go znakiem B-33 (np. B-33 „70” na miejskiej arterii dwujezdniowej) albo obniżyć (np. B-33 „30” lub „40”). Uwaga: zgodnie z § 27 ust. 1a Rozporządzenia ZSD znak B-33 określający dopuszczalną prędkość większą niż 50 km/h umieszczony na obszarze zabudowanym dotyczy wyłącznie samochodu osobowego, motocykla oraz samochodu ciężarowego o dmc nieprzekraczającej 3,5 t!',
          'Ograniczenie wyrażone znakiem B-33 kończy się w miejscu ustawienia znaku B-34 („Koniec ograniczenia prędkości”), znaku B-42 („Koniec zakazów”), innego znaku B-33 wskazującego nową wartość albo na najbliższym skrzyżowaniu (z wyjątkiem sytuacji szczególnych omówionych na slajdach 7–8).',
        ],
        keyRuleHighlightPl:
          'B-33 obowiązuje od miejsca ustawienia znaku! W obszarze zabudowanym znak B-33 > 50 km/h (np. 70) podnosi limit TYLKO dla aut osobowych, motocykli i ciężarówek do 3,5 t dmc — ciężarówki > 3,5 t i autobusy nadal jadą maks. 50 km/h (chyba że inny przepis mówi inaczej).',
        relatedSignCodes: <String>['B-33', 'B-34', 'B-42', 'D-42'],
        wordTrapWarningPl:
          'Pułapka WORD: Jedziesz samochodem osobowym z przyczepą po obszarze zabudowanym i mijasz B-33 „70”. Czy możesz jechać 70 km/h? TAK — ponieważ § 27 ust. 1a wymienia „samochód osobowy, motocykl i ciężarowy do 3,5 t dmc” (nie wyklucza lekkiej przyczepy, choć zespół > 3,5 t ma inne zasady poza zabudowanym). Z kolei kierowca ciężarówki > 3,5 t za znakiem B-33 „70” w mieście nadal ma limit 50 km/h!',
        legalBasisPl:
          '§ 27 ust. 1–1a oraz § 32 ust. 2 Rozporządzenia ZSD; art. 20 ust. 1 Prawa o ruchu drogowym',
        mnemonicTipPl:
          'B-33 „70” w mieście = prezent dla osobówki, motocykla i busa do 3,5 t; kolos > 3,5 t zostaje na 50 km/h!',
        practicalExamplePl:
          'Na trzypasmowej alei w mieście stoisz przed znakiem B-33 „70”. Po minięciu go rozpędzasz auto osobowe do 70 km/h, ale gdy tylko wjeżdżasz na kolejne skrzyżowanie bez powtórzonego znaku B-33 „70” (i bez podniesienia na D-42), limit automatycznie wraca do ustawowych 50 km/h!',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Samochód osobowy, motocykl lub ciężarowy <= 3,5 t za B-33 „70” w mieście: jedzie do 70 km/h',
            rightLabelPl:
                'Samochód ciężarowy > 3,5 t lub autobus za B-33 „70” w mieście: jedzie 70 km/h (błąd, limit 50 km/h!)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Zwolnienie do 40 km/h PRZED linią ustawienia znaku B-33 „40”',
            rightLabelPl:
                'Rozpoczęcie hamowania dopiero po minięciu znaku B-33 „40”',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz w obszarze zabudowanym samochodem ciężarowym o dmc 7,5 t i mijasz znak B-33 „70”. Jaka jest Twoja maksymalna dopuszczalna prędkość?',
          optionsPl: <String>[
            '70 km/h, ponieważ znak B-33 podnosi limit dla wszystkich pojazdów.',
            '50 km/h, ponieważ B-33 > 50 km/h w zabudowanym dotyczy tylko aut osobowych, motocykli i ciężarówek do 3,5 t.',
            '60 km/h w nocy i 50 km/h w dzień.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 27 ust. 1a Rozporządzenia ZSD znak B-33 określający prędkość większą niż 50 km/h na obszarze zabudowanym dotyczy wyłącznie samochodu osobowego, motocykla i ciężarowego o dmc do 3,5 t.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s02',
        titlePl: 'Strefa ograniczonej prędkości (B-43 i B-44, np. Tempo 30)',
        bodyParagraphsPl: <String>[
          'Znak B-43 („Strefa ograniczonej prędkości”) to duży prostokątny znak z wpisaną tarczą B-33 (najczęściej „30”, rzadziej „20” lub „40”). Oznacza wjazd do całej strefy (np. dzielnicy mieszkaniowej lub centrum miasta), w której obowiązuje zakaz przekraczania prędkości określonej na znaku.',
          'Fundamentalna różnica między B-33 a B-43 dotyczy odwoływania zakazu: zwykły znak B-33 przestaje obowiązywać za najbliższym skrzyżowaniem, natomiast strefy B-43 NIE odwołuje żadne skrzyżowanie wewnątrz strefy! Możesz minąć pięć lub dziesięć skrzyżowań — ograniczenie nadal trwa.',
          'Strefa B-43 kończy się dopiero w miejscu ustawienia znaku B-44 („Koniec strefy ograniczonej prędkości” — szary przekreślony znak w prostokącie). Dodatkowo wewnątrz stref „Tempo 30” często wyznacza się skrzyżowania równorzędne oraz progi zwalniające (A-11a), które nie muszą być osobno poprzedzane znakami ostrzegawczymi, jeśli próg ma odpowiednie oznakowanie lub wynika ze strefy.',
        ],
        keyRuleHighlightPl:
          'Złota zasada WORD: Skrzyżowanie NIE odwołuje strefy ograniczonej prędkości B-43! Strefę kończy WYŁĄCZNIE znak B-44 (lub wjazd w strefę zamieszkania D-40 z limitem 20 km/h).',
        relatedSignCodes: <String>['B-43', 'B-44', 'B-33', 'D-40'],
        wordTrapWarningPl:
          'Najczęstszy błąd kursantów na placu i w mieście: wjeżdżasz w strefę B-43 „30”, skręcasz w prawo na pierwszym skrzyżowaniu i przyspieszasz do 50 km/h — natychmiastowy wynik negatywny egzaminu praktycznego za przekroczenie prędkości o 20 km/h!',
        legalBasisPl:
          '§ 31 ust. 1–2 oraz § 32 ust. 1–2 Rozporządzenia ZSD',
        mnemonicTipPl:
          'B-43 w BIAŁEJ RAMIE = „Brama do strefy”: dopóki nie wyjedziesz przez szarą bramę B-44, skrzyżowania nic nie kasują!',
        practicalExamplePl:
          'Wjeżdżasz w osiedlową strefę Tempo 30 (B-43). Przejeżdżasz przez trzy skrzyżowania równorzędne. Na każdym z nich nadal masz limit 30 km/h i ustępujesz pojazdom z prawej strony. Dopiero po minięciu przekreślonego B-44 wracasz do 50 km/h.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-33 „30” (okrągły): obowiązuje do najbliższego skrzyżowania lub znaku B-34/B-42',
            rightLabelPl:
                'B-43 „30” (prostokątna strefa): skrzyżowania wewnątrz NIE odwołują zakazu — trwa aż do B-44',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Utrzymanie 30 km/h za skrzyżowaniem wewnątrz strefy B-43',
            rightLabelPl:
                'Przyspieszenie do 50 km/h po przejechaniu skrzyżowania przed znakiem B-44',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Wjechałeś do strefy ograniczonej prędkości B-43 „30”, a następnie przejechałeś przez dwa skrzyżowania. Jaka prędkość dopuszczalna obowiązuje Cię za drugim skrzyżowaniem?',
          optionsPl: <String>[
            '50 km/h, ponieważ skrzyżowanie odwołuje każde ograniczenie prędkości.',
            '30 km/h, ponieważ strefę B-43 odwołuje dopiero znak B-44.',
            '20 km/h, ponieważ w strefie zawsze obowiązuje limit jak w strefie zamieszkania.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znaki strefowe (B-43, B-39) nie są odwoływane przez skrzyżowania — ograniczenie trwa aż do znaku końca strefy B-44.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s03',
        titlePl:
            'B-35 (Zakaz postoju) vs B-36 (Zakaz zatrzymywania się) + chodnik i pobocze',
        bodyParagraphsPl: <String>[
          'Rozróżnienie zatrzymania od postoju jest fundamentem egzaminu teoretycznego: ZATRZYMANIE (art. 2 pkt 29 PoRD) to unieruchomienie pojazdu niewynikające z warunków lub przepisów ruchu drogowego, trwające nie dłużej niż 1 minutę, oraz każde unieruchomienie wynikające z tych warunków lub przepisów (np. korek, czerwone światło, ustąpienie pierwszeństwa). POSTÓJ (art. 2 pkt 30 PoRD) to unieruchomienie niewynikające z warunków lub przepisów ruchu, trwające dłużej niż 1 minutę.',
          'Znak B-35 („Zakaz postoju” — jedna skośna czerwona linia na niebieskim tle) zabrania postoju pojazdu (> 1 min), ale DOPUSZCZA zatrzymanie trwające do 1 minuty (np. szybkie wysadzenie pasażera lub rozładunek w 40 sekund). Znak B-36 („Zakaz zatrzymywania się” — czerwony krzyż X na niebieskim tle) zabrania jakiegokolwiek zatrzymania niewynikającego z warunków ruchu — nawet na 5 sekund!',
          'Kluczowa zasada z § 28 ust. 2 Rozporządzenia ZSD: zakazy wyrażone znakami B-35 i B-36 dotyczą TEJ STRONY DROGI, po której znaki te się znajdują! Obejmują więc jednocześnie jezdnię, pobocze ORAZ chodnik (drogę dla pieszych), chyba że pod znakiem umieszczono tabliczkę dopuszczającą postój lub zatrzymanie (np. T-30 wskazującą parkowanie na chodniku) albo miejsce jest wyznaczone znakami poziomymi.',
        ],
        keyRuleHighlightPl:
          'B-35 (1 kreska) = zakaz > 1 min (do 1 min wolno!). B-36 (X) = zakaz nawet na 1 sekundę! Oba znaki dotyczą CAŁEJ strony drogi (jezdni, pobocza i chodnika), po której stoją!',
        relatedSignCodes: <String>['B-35', 'B-36'],
        wordTrapWarningPl:
          'Pułapka WORD: „Czy za znakiem B-36 wolno zatrzymać samochód na chodniku na 30 sekund, aby wysadzić pasażera?” NIE! Znak B-36 obejmuje także pobocze i chodnik po tej stronie drogi, a 30 sekund to już niedozwolone zatrzymanie.',
        legalBasisPl:
          'Art. 2 pkt 29–30 Prawa o ruchu drogowym; § 28 ust. 1–2 Rozporządzenia ZSD',
        mnemonicTipPl:
          'Jeden ukośnik B-35 = 1 minuta wolna (postój zabroniony). Krzyż X na B-36 = przekreślone WSZYSTKO, nawet na sekundę — na jezdni, poboczu i chodniku!',
        practicalExamplePl:
          'Na ulicy przed dworcem stoi znak B-35. Możesz podjechać pod krawężnik, zatrzymać się na 45 sekund, wysadzić pasażera z walizką i odjechać. Gdyby jednak stał tam znak B-36, nawet 10-sekundowy postój na światłach awaryjnych po prawej stronie (także na chodniku) jest wykroczeniem.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-35: zatrzymanie do 1 min (np. wysadzenie pasażera) jest dozwolone',
            rightLabelPl:
                'B-36: zatrzymanie choćby na 5 sekund jest całkowicie zabronione',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Zatrzymanie przed znakiem B-36 na czerwonym świetle lub w korku (warunki ruchu)',
            rightLabelPl:
                'Wjazd na chodnik za znakiem B-35 lub B-36 w celu postoju bez tabliczki dopuszczającej',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy zakaz wyrażony znakiem B-36 („Zakaz zatrzymywania się”) ustawionym po prawej stronie drogi dotyczy również chodnika po tej stronie?',
          optionsPl: <String>[
            'Nie, znak B-36 dotyczy wyłącznie jezdni.',
            'Tak, dotyczy tej strony drogi, po której stoi — czyli jezdni, pobocza i chodnika (chyba że tabliczka stanowi inaczej).',
            'Dotyczy chodnika tylko wtedy, gdy ma on mniej niż 1,5 m szerokości.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 28 ust. 2 Rozporządzenia ZSD zakaz wyrażony znakiem B-35 lub B-36 dotyczy tej strony drogi, po której znak się znajduje, z wyjątkiem miejsc, gdzie za pomocą tabliczki dopuszczono postój lub zatrzymanie.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s04',
        titlePl: 'Tabliczki T-25a, T-25b, T-25c i T-26 pod znakami zakazu postoju',
        bodyParagraphsPl: <String>[
          'Aby precyzyjnie wskazać odcinek obowiązywania zakazu postoju (B-35) lub zatrzymywania się (B-36), pod tarczą znaku umieszcza się białe tabliczki z czarnymi strzałkami: T-25a, T-25b, T-25c oraz T-26.',
          'Tabliczka T-25a ma strzałkę skierowaną w GÓRĘ — oznacza POCZĄTEK zakazu (zakaz zaczyna się od tego znaku). Tabliczka T-25b ma dwie strzałki: w GÓRĘ i w DÓŁ — oznacza KONTYNUACJĘ zakazu (zakaz obowiązuje zarówno przed znakiem, jak i za nim). Tabliczka T-25c ma strzałkę skierowaną w DÓŁ — oznacza KONIEC zakazu (za tym znakiem wolno się zatrzymać lub zaparkować, o ile nie ma innych zakazów).',
          'Tabliczka T-26 ma dwie lub jedną strzałkę skierowaną w BOK (poziomo) i jest stosowana na placach lub w zatokach: oznacza, że zakaz dotyczy wyłącznie strony placu/drogi wskazanej strzałką (np. wzdłuż wyznaczonej ściany placu), a nie pozostałych jego części.',
        ],
        keyRuleHighlightPl:
          'Strzałka w GÓRĘ (T-25a) = początek; Góra + Dół (T-25b) = kontynuacja; Strzałka w DÓŁ (T-25c) = KONIEC zakazu! Strzałka w BOK (T-26) = po stronie placu.',
        relatedSignCodes: <String>[
          'T-25a',
          'T-25b',
          'T-25c',
          'T-26',
          'B-35',
          'B-36',
        ],
        wordTrapWarningPl:
          'Pułapka WORD na zdjęciach z trasy: kursanci widzą znak B-36 ze strzałką w dół (T-25c) i boją się zaparkować ZA tym znakiem! Tymczasem T-25c oznacza KONIEC zakazu — zakaz obowiązywał PRZED tym znakiem, a za nim jest już odwołany!',
        legalBasisPl: '§ 28 ust. 3–4 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'Czytaj z perspektywy jazdy przed siebie: strzałka W GÓRĘ = jedziesz w zakaz (początek); strzałka W DÓŁ = opuszczasz zakaz pod nogi (koniec)!',
        practicalExamplePl:
          'Jedziesz wzdłuż długiej ulicy: najpierw mijasz B-36 + T-25a (początek), po 150 m przed wyjazdem widzisz B-36 + T-25b (nadal trwa), a na końcu zatoki B-36 + T-25c (koniec — od tego miejsca możesz zaparkować).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Parkowanie ZA znakiem B-36 z tabliczką T-25c (strzałka w dół = koniec zakazu)',
            rightLabelPl:
                'Parkowanie PRZED znakiem B-36 z tabliczką T-25c lub ZA znakiem B-36 z T-25a',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'T-25b (strzałka góra-dół): zakaz obowiązuje zarówno przed, jak i za znakiem',
            rightLabelPl:
                'T-26 (strzałka w bok): zakaz obowiązuje po stronie placu wskazanej strzałką',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Mijasz znak B-36 („Zakaz zatrzymywania się”) z umieszczoną pod nim tabliczką T-25c (czarna strzałka skierowana w dół). Co to oznacza dla miejsca bezpośrednio ZA tym znakiem?',
          optionsPl: <String>[
            'Początek zakazu zatrzymywania się — od tego miejsca nie wolno stawać.',
            'Koniec zakazu zatrzymywania się — za tym znakiem zakaz B-36 przestaje obowiązywać.',
            'Zakaz obowiązuje wyłącznie po drugiej stronie jezdni.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Tabliczka T-25c (strzałka w dół) umieszczona pod znakiem B-35 lub B-36 oznacza miejsce, w którym zakaz się kończy.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s05',
        titlePl:
            'Dni nieparzyste (B-37) i parzyste (B-38) + Strefa ograniczonego postoju (B-39/B-40)',
        bodyParagraphsPl: <String>[
          'Znaki B-37 („Zakaz postoju w dni nieparzyste” — jedna biała pionowa kreska „I”) i B-38 („Zakaz postoju w dni parzyste” — dwie białe pionowe kreski „II”) stosuje się na wąskich ulicach, aby umożliwić naprzemienne sprzątanie lub odśnieżanie obu stron jezdni.',
          'Kluczowa reguła egzaminacyjna (§ 29 ust. 2 Rozporządzenia ZSD): zakazy wyrażone znakami B-37 i B-38 NIE obowiązują od godziny 21:00 do godziny 24:00! Te 3 godziny wieczorem są ustawowo przeznaczone na spokojne przeparkowanie samochodu z jednej strony ulicy na drugą przed zmianą daty o północy.',
          'Znak B-39 („Strefa ograniczonego postoju”) oznacza wjazd do strefy (często w centrach miast), w której zabroniony jest postój pojazdów na wszystkich drogach w strefie, z wyjątkiem miejsc wyznaczonych do postoju (np. znakami D-18 lub P-18). Tak jak w przypadku B-43, skrzyżowania wewnątrz strefy NIE odwołują B-39 — strefę kończy dopiero znak B-40 („Koniec strefy ograniczonego postoju”).',
        ],
        keyRuleHighlightPl:
          'B-37 (I = nieparzyste) i B-38 (II = parzyste) NIE obowiązują od 21:00 do 24:00! Z kolei strefę B-39 kończy WYŁĄCZNIE znak B-40 (skrzyżowania wewnątrz jej nie odwołują).',
        relatedSignCodes: <String>['B-37', 'B-38', 'B-39', 'B-40'],
        wordTrapWarningPl:
          'Pułapka WORD: Jest 15 maja (dzień nieparzysty), godzina 21:30. Czy możesz zaparkować po stronie ze znakiem B-37? TAK! Od 21:00 do 24:00 zakazy B-37 i B-38 nie obowiązują. Druga pułapka: czy B-37 zabrania zatrzymania na 30 sekund w dzień nieparzysty o 14:00? NIE — to zakaz POSTOJU (> 1 min), a nie zatrzymania!',
        legalBasisPl: '§ 29 ust. 1–2 oraz § 30 ust. 1–2 Rozporządzenia ZSD',
        mnemonicTipPl:
          'I kreska = 1 (nieparzyste: B-37); II kreski = 2 (parzyste: B-38). Okno na przeparkowanie: 21:00–24:00 „Cisza nocna na zmianę strony”!',
        practicalExamplePl:
          'Mieszkasz przy ulicy z B-37 po prawej i B-38 po lewej. Wieczorem 10-go dnia miesiąca (parzysty) o 21:15 przestawiasz auto ze strony lewej na prawą (gdzie B-37 obowiązuje w dni nieparzyste, czyli od 00:00, ale między 21:00 a 24:00 nie ma zakazu po żadnej stronie).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Postój za znakiem B-37 w dzień nieparzysty między 21:00 a 24:00',
            rightLabelPl:
                'Postój za znakiem B-37 w dzień nieparzysty np. o godzinie 10:00 lub 01:00',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Strefa B-39: postój dozwolony tylko na wyznaczonych miejscach aż do znaku B-40',
            rightLabelPl:
                'Parkowanie poza wyznaczonym miejscem za pierwszym skrzyżowaniem w strefie B-39',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'W jakich godzinach NIE obowiązują zakazy postoju wyrażone znakami B-37 (dni nieparzyste) oraz B-38 (dni parzyste)?',
          optionsPl: <String>[
            'Od godziny 20:00 do 06:00 rano.',
            'Od godziny 21:00 do 24:00.',
            'Obowiązują bez przerwy przez całą dobę, bez żadnych wyjątków godzinowych.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 29 ust. 2 Rozporządzenia ZSD zakazy wyrażone znakami B-37 i B-38 nie obowiązują w godzinach od 21:00 do 24:00.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s06',
        titlePl:
            'Zasada ogólna odwoływania zakazów przez skrzyżowanie (Diagram)',
        bodyParagraphsPl: <String>[
          'Zgodnie z § 32 ust. 2 Rozporządzenia w sprawie znaków i sygnałów drogowych, jeżeli zakaz wyrażony znakami: B-25 (zakaz wyprzedzania), B-26 (zakaz wyprzedzania przez ciężarówki), B-29 (zakaz używania sygnałów dźwiękowych), B-33 (ograniczenie prędkości), B-35 (zakaz postoju), B-36 (zakaz zatrzymywania się), B-37 oraz B-38 nie jest uprzednio odwołany znakiem oznaczającym koniec zakazu, to OBOWIĄZUJE ON DO NAJBLIŻSZEGO SKRZYŻOWANIA.',
          'Dlaczego prawo działa właśnie tak? Ponieważ kierowcy wjeżdżający na naszą drogę z drogi poprzecznej na skrzyżowaniu nie widzieli znaku zakazu stojącego przed skrzyżowaniem! Gdyby skrzyżowanie nie odwoływało tych 8 zakazów, uczestnicy ruchu na tym samym odcinku drogi mieliby różne nakazy i limity.',
          'Pamiętaj o stronie obowiązywania: B-25, B-26, B-29 i B-33 dotyczą wszystkich pojazdów jadących w danym kierunku na całej jezdni, natomiast B-35, B-36, B-37 i B-38 dotyczą wyłącznie tej strony drogi (jezdni, pobocza i chodnika), po której stoją.',
        ],
        keyRuleHighlightPl:
          'Lista „Wielkiej Ósemki” odwoływanej przez skrzyżowanie (§ 32 ust. 2): B-25, B-26, B-29, B-33, B-35, B-36, B-37, B-38.',
        relatedSignCodes: <String>[
          'B-25',
          'B-26',
          'B-29',
          'B-33',
          'B-35',
          'B-36',
          'B-37',
          'B-38',
        ],
        wordTrapWarningPl:
          'Uwaga! Znak B-23 („Zakaz zawracania”) również często pojawia się w pytaniach — zgodnie z § 22 ust. 4 zakaz zawracania obowiązuje od miejsca ustawienia znaku do najbliższego skrzyżowania włącznie (nie wolno zawrócić na tym najbliższym skrzyżowaniu!). Z kolei B-21/B-22 dotyczą tylko najbliższego skrzyżowania.',
        legalBasisPl:
          '§ 32 ust. 1–2 oraz § 22 ust. 4 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          '„Ósemka znika na krzyżówce”: wyprzedzanie (B-25/26), klakson (B-29), prędkość (B-33) i cztery zakazy stania (B-35/36/37/38) — po przejechaniu skrzyżowania zaczynają życie od nowa!',
        practicalExamplePl:
          'Mijasz znak B-33 „40” oraz B-25 (zakaz wyprzedzania). Przejeżdżasz przez skrzyżowanie dróg twardych — za nim nie ma już ani B-33, ani B-25. Wracasz do prędkości wynikającej z rodzaju drogi (np. 50 km/h w zabudowanym) i znów wolno wyprzedzać, jeśli nie ma innych zakazów.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-25, B-26, B-29, B-33: obowiązują całą jezdnię w danym kierunku do skrzyżowania',
            rightLabelPl:
                'B-35, B-36, B-37, B-38: obowiązują stronę drogi (jezdnia+pobocze+chodnik) do skrzyżowania',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Znak B-23 (zakaz zawracania): obowiązuje do najbliższego skrzyżowania WŁĄCZNIE',
            rightLabelPl:
                'Zawrócenie na najbliższym skrzyżowaniu za znakiem B-23 (wykroczenie!)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        visualDiagramId: 'prohibition_cancel_intersection',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Który z wymienionych znaków przestaje obowiązywać automatycznie za najbliższym skrzyżowaniem (jeśli nie stoi pod D-42/E-17a)?',
          optionsPl: <String>[
            'B-43 (Strefa ograniczonej prędkości).',
            'B-33 (Ograniczenie prędkości) oraz B-25 (Zakaz wyprzedzania).',
            'B-39 (Strefa ograniczonego postoju).',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zwykłe znaki B-33 i B-25 należą do grupy z § 32 ust. 2 odwoływanej przez najbliższe skrzyżowanie, w przeciwieństwie do znaków strefowych B-43 i B-39.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s07',
        titlePl: 'Kiedy skrzyżowanie NIE odwołuje zakazu? (5 Pułapek WORD!)',
        bodyParagraphsPl: <String>[
          'Egzaminatorzy WORD uwielbiają sytuacje, w których kierowca mija poprzeczną drogę i błędnie zakłada, że zakaz przestał obowiązywać. Oto 5 twardych wyjątków ustawowych:',
          '1) Znaki strefowe: B-39 (strefa ograniczonego postoju), B-43 (strefa ograniczonej prędkości), D-40 (strefa zamieszkania), D-52 (strefa ruchu) oraz D-42 (obszar zabudowany) — żadne skrzyżowanie wewnątrz strefy ich nie odwołuje! Potrzebny jest znak końca strefy (B-40, B-44, D-41, D-53, D-43).\n2) Zakaz umieszczony pod tarczą D-42 lub E-17a („miejscowość”) — obowiązuje na całym obszarze zabudowanym / w całej miejscowości aż do wyjazdu.\n3) Połączenie z drogą gruntową, drogą wewnętrzną (wyjazd z osiedla, parkingu, stacji paliw) lub zjazdem do posesji — zgodnie z art. 2 pkt 10 PoRD NIE JEST skrzyżowaniem, więc nie odwołuje żadnego zakazu!',
          '4) Droga dwujezdniowa z pasem rozdziału: zgodnie z § 32 ust. 3 Rozporządzenia ZSD skrzyżowanie na drodze dwujezdniowej, na którym wlot drogi poprzecznej znajduje się TYLKO Z LEWEJ STRONY i nie ma połączenia z naszą prawą jezdnią (np. wjazd na pas rozdziału lub zawrotka tylko z przeciwnej jezdni), NIE odwołuje zakazu!\n5) Węzeł / pas włączenia lub przejazd kolejowy / tramwajowy — przejazd kolejowy czy przecięcie z torowiskiem również nie są skrzyżowaniem w rozumieniu przepisów o odwoływaniu zakazów.',
        ],
        keyRuleHighlightPl:
          '5 razy NIE dla odwołania: (1) Strefy B-39/B-43/D-40/D-52/D-42, (2) Zakaz pod D-42/E-17a, (3) Droga gruntowa / wewnętrzna / posesja, (4) Droga dwujezdniowa z wlotem tylko z lewej strony bez połączenia z prawą jezdnią, (5) Przejazd kolejowy!',
        relatedSignCodes: <String>[
          'B-33',
          'B-39',
          'B-43',
          'D-40',
          'D-42',
          'E-17a',
        ],
        wordTrapWarningPl:
          'Pułapka WORD nr 1 na filmach egzaminacyjnych: jedziesz drogą asfaltową za B-33 „40”, z prawej strony dochodzi droga gruntowa (szutrowa/polna). Czy ograniczenie 40 km/h się skończyło? NIE — połączenie drogi twardej z gruntową nie jest skrzyżowaniem!',
        legalBasisPl:
          'Art. 2 pkt 10 Prawa o ruchu drogowym; § 32 ust. 2–3 Rozporządzenia ZSD',
        mnemonicTipPl:
          'Nie każda przecinka to skrzyżowanie: gruntówka, brama posesji, strefa i lewy wlot za barierką dwujezdniówki NIGDY nie kasują zakazu!',
        practicalExamplePl:
          'Jedziesz dwujezdniową trasą z pasem zieleni pośrodku za znakiem B-33 „70”. Z lewej strony widzisz wlot ulicy do przeciwnej jezdni, oddzielony ciągłym pasem zieleni od Twojej jezdni. Nadal masz limit 70 km/h — to skrzyżowanie bez połączenia z Twoją jezdnią nie odwołało znaku.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Połączenie dwóch dróg o nawierzchni twardej (asfalt + kostka) = skrzyżowanie (odwołuje B-33)',
            rightLabelPl:
                'Połączenie drogi twardej z gruntową lub wewnętrzną = NIE jest skrzyżowaniem (B-33 trwa)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Droga dwujezdniowa: wlot tylko z lewej bez połączenia z naszą jezdnią = zakaz trwa',
            rightLabelPl:
                'Przejazd kolejowy na odcinku z B-25/B-33 = nie jest skrzyżowaniem (zakaz trwa)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        visualDiagramId: 'prohibition_cancel_intersection',
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą dwujezdniową (rozdzieloną pasem zieleni) za znakiem B-33 „60”. Mijasz miejsce, gdzie droga poprzeczna dochodzi tylko z lewej strony i nie ma połączenia z Twoją prawą jezdnią. Czy zakaz 60 km/h przestał obowiązywać?',
          optionsPl: <String>[
            'Tak, każde skrzyżowanie na drodze dwujezdniowej odwołuje B-33.',
            'Nie, zgodnie z § 32 ust. 3 skrzyżowanie na drodze dwujezdniowej z wlotem tylko z lewej strony i bez połączenia z prawą jezdnią nie odwołuje zakazu.',
            'Tak, pod warunkiem że wlot ma sygnalizację świetlną.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Paragraf 32 ust. 3 Rozporządzenia ZSD wyraźnie wyłącza odwołanie zakazu przez skrzyżowanie na drodze dwujezdniowej, na którym wlot drogi poprzecznej znajduje się tylko z lewej strony i nie ma połączenia z prawą jezdnią.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s08',
        titlePl: 'Zakazy umieszczone razem ze znakiem D-42 lub E-17a na jednym słupku',
        bodyParagraphsPl: <String>[
          'To jedna z najsłynniejszych pułapek teoretycznych i praktycznych w Polsce: wjeżdżasz do miasta i na jednym słupku pod białą tablicą D-42 („Obszar zabudowany”) albo pod zieloną tablicą E-17a („Miejscowość”) wisi znak zakazu — najczęściej B-33 „40” (albo B-29, B-35, B-36).',
          'Co to oznacza? Zgodnie z § 32 ust. 2 Rozporządzenia ZSD, zakaz umieszczony pod znakiem D-42 lub E-17a obowiązuje NA CAŁYM OBSZARZE ZABUDOWANYM lub W CAŁEJ MIEJSCOWOŚCI — aż do znaku wyjazdu D-43 lub E-18a (z wyjątkiem odcinka, na którym zakaz został zmieniony lub odwołany innym znakiem).',
          'W praktyce oznacza to, że przejechanie przez 1, 5 czy 10 kolejnych skrzyżowań wewnątrz tej miejscowości NIE odwołuje ograniczenia 40 km/h! Jeśli pod D-42 było B-33 „40”, to nawet 2 kilometry dalej, za kilkoma skrzyżowaniami, nadal obowiązuje Cię 40 km/h (chyba że na danym odcinku stoi inny znak B-33, np. „50” lub „30”).',
        ],
        keyRuleHighlightPl:
          'D-42 + B-33 „40” (albo E-17a + B-33 „40”) na jednym słupku = 40 km/h w CAŁYM mieście aż do D-43/E-18a! Skrzyżowania wewnątrz NIE odwołują tego zakazu!',
        relatedSignCodes: <String>['D-42', 'D-43', 'E-17a', 'E-18a', 'B-33'],
        wordTrapWarningPl:
          'Klasyczne pytanie WORD za 3 punkty: „Wjeżdżasz za znak D-42 z umieszczonym pod nim B-33 40 km/h. Po przejechaniu pierwszego skrzyżowania w tym mieście z jaką maksymalną prędkością możesz jechać?” Poprawna odpowiedź: 40 km/h (NIE 50 km/h!).',
        legalBasisPl:
          '§ 15 ust. 3 oraz § 32 ust. 2 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'Znak pod D-42 lub E-17a „żeni się z całym miastem” — skrzyżowanie rozwodu nie daje, dopiero tablica wyjazdu D-43 / E-18a!',
        practicalExamplePl:
          'Wjeżdżasz do małego miasteczka, gdzie na wlocie stoi D-42, a bezpośrednio pod nim B-33 „40”. Na kolejnym skrzyżowaniu skręcasz w boczną ulicę. Mimo że nie ma tam znaku B-33, nadal obowiązuje Cię 40 km/h aż do wyjazdu za znak D-43.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'D-42 + B-33 „40” na jednym słupku: 40 km/h na całym obszarze zabudowanym aż do D-43',
            rightLabelPl:
                'Samodzielny znak B-33 „40” ustawiony 100 m ZA znakiem D-42: obowiązuje tylko do najbliższego skrzyżowania',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'Jazda 40 km/h po minięciu skrzyżowań w mieście oznakowanym D-42 + B-33 „40”',
            rightLabelPl:
                'Przyspieszenie do 50 km/h za pierwszym skrzyżowaniem za parą D-42 + B-33 „40”',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na wjeździe do miejscowości pod znakiem D-42 („Obszar zabudowany”) umieszczono znak B-33 „40”. Przejechałeś już dwa skrzyżowania w tej miejscowości. Jaki limit prędkości nadal Cię obowiązuje?',
          optionsPl: <String>[
            '50 km/h, bo pierwsze skrzyżowanie odwołało B-33.',
            '40 km/h, bo zakaz pod D-42 obowiązuje na całym obszarze zabudowanym aż do D-43 (o ile nie zmieniono go innym znakiem).',
            '70 km/h w nocy i 50 km/h w dzień.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 32 ust. 2 Rozporządzenia ZSD zakaz umieszczony pod znakiem D-42 lub E-17a obowiązuje na całym obszarze zabudowanym lub w całej miejscowości i nie jest odwoływany przez skrzyżowania.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s09',
        titlePl:
            'Znaki odwołujące zakazy: B-34, B-41 oraz B-42 („Koniec zakazów”)',
        bodyParagraphsPl: <String>[
          'Zamiast czekać na najbliższe skrzyżowanie, zarządca drogi może wcześniej odwołać zakaz odpowiednim szarym znakiem przekreślonym pięcioma czarnymi ukośnymi liniami (lub jedną/kilkoma w zależności od wzoru):',
          '• B-34 („Koniec ograniczenia prędkości”) — odwołuje ograniczenie prędkości wprowadzone wcześniej znakiem B-33.\n• B-41 („Koniec zakazu wyprzedzania przez samochody ciężarowe”) — odwołuje zakaz B-26 (dla ciężarówek > 3,5 t dmc).\n• B-28 („Koniec zakazu wyprzedzania”) — odwołuje zakaz B-25; B-30 („Koniec zakazu używania sygnałów dźwiękowych”) — odwołuje B-29.',
          '• B-42 („Koniec zakazów”) — biały okrągły znak przekreślony czarnym pasem (bez symbolu w środku). UWAGA EGZAMINACYJNA: B-42 odwołuje WYŁĄCZNIE zakazy wyrażone znakami: B-23 (zakaz zawracania), B-25 (zakaz wyprzedzania), B-26 (zakaz wyprzedzania przez ciężarówki), B-29 (zakaz sygnałów dźwiękowych) oraz B-33 (ograniczenie prędkości)! Znak B-42 NIE odwołuje zakazu postoju B-35, zakazu zatrzymywania się B-36, B-37, B-38 ani żadnych stref (B-39, B-43)!',
        ],
        keyRuleHighlightPl:
          'B-42 („Koniec zakazów”) odwołuje TYLKO 5 znaków: B-23, B-25, B-26, B-29 i B-33! NIE odwołuje B-35, B-36 (zakazów zatrzymywania/postoju) ani stref B-39/B-43!',
        relatedSignCodes: <String>[
          'B-34',
          'B-41',
          'B-42',
          'B-28',
          'B-30',
          'B-35',
          'B-36',
        ],
        wordTrapWarningPl:
          'Pułapka WORD: Na drodze stoi B-36 (zakaz zatrzymywania się) i B-33 „40”. Za 200 m stoi znak B-42 („Koniec zakazów”). Czy za B-42 możesz się już zatrzymać? NIE! B-42 odwołał wyłącznie B-33 „40”, natomiast B-36 trwa dalej aż do najbliższego skrzyżowania lub tabliczki T-25c!',
        legalBasisPl:
          '§ 23 ust. 3, § 24 ust. 2, § 27 ust. 2, § 32 ust. 1 Rozporządzenia ZSD',
        mnemonicTipPl:
          'B-42 to „Koniec zakazów JAZDY” (prędkość, wyprzedzanie, zawracanie, klakson) — ale NIE „zakazów STANIA” (B-35/B-36 zostają nietknięte)!',
        practicalExamplePl:
          'Przed remontem ustawiono B-33 „40”, B-25 oraz B-36 (żeby nie blokować pasa). Za zwężeniem stoi sam znak B-42. Możesz przyspieszyć i wyprzedzać, ale nadal nie wolno Ci się zatrzymać po tej stronie aż do najbliższego skrzyżowania.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'B-42 odwołuje: B-23 (zawracanie), B-25/B-26 (wyprzedzanie), B-29 (klakson), B-33 (prędkość)',
            rightLabelPl:
                'B-42 NIE odwołuje: B-35, B-36, B-37, B-38 (zatrzymanie/postój) ani stref B-39, B-43',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'B-34 kończy wyłącznie B-33; B-41 kończy wyłącznie B-26',
            rightLabelPl:
                'Za znakiem B-34 wracasz do prędkości dopuszczalnej wynikającej z rodzaju drogi (np. 50/90/120/140)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Przed Tobą stoją kolejno znaki B-33 „40” oraz B-36 („Zakaz zatrzymywania się”). Po 300 metrach mijasz znak B-42 („Koniec zakazów”). Co się zmieniło za znakiem B-42?',
          optionsPl: <String>[
            'Przestały obowiązywać oba znaki: możesz przyspieszyć i zatrzymać się na poboczu.',
            'Przestał obowiązywać wyłącznie znak B-33 „40”, natomiast zakaz zatrzymywania się (B-36) trwa nadal aż do skrzyżowania lub T-25c.',
            'Przestał obowiązywać wyłącznie znak B-36, a B-33 „40” trwa nadal.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak B-42 odwołuje wyłącznie zakazy wyrażone znakami B-23, B-25, B-26, B-29 i B-33. Nie odwołuje zakazu zatrzymywania się (B-36) ani postoju (B-35).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m06_s10',
        titlePl: 'Wielki Check-List Znaków B + 2 mikro-pytania podsumowujące',
        bodyParagraphsPl: <String>[
          'Podsumowanie całej rodziny znaków zakazu B (Moduły 05 i 06) przed testem kontrolnym:\n• B-1 vs B-2: B-1 zakazuje w obu kierunkach, B-2 zakazuje wjazdu tylko z naszej strony (droga jednokierunkowa).\n• Skręty i zawracanie: B-21/B-22 dotyczą TYLKO najbliższego skrzyżowania (B-21 zakazuje też zawracania!); B-23 zakazuje zawracania do najbliższego skrzyżowania WŁĄCZNIE.\n• Prędkość: B-33 obowiązuje od miejsca ustawienia znaku do skrzyżowania/B-34/B-42; w zabudowanym B-33 > 50 km/h dotyczy tylko osobówek, motocykli i ciężarówek <= 3,5 t; strefa B-43 trwa aż do B-44.',
          '• Zatrzymanie i postój: B-35 (> 1 min), B-36 (nawet 1 s) dotyczą jezdni, pobocza i chodnika po stronie ustawienia znaku. Tabliczki: T-25a (góra = początek), T-25b (góra-dół = kontynuacja), T-25c (dół = koniec), T-26 (bok = po stronie placu). B-37/B-38 nie obowiązują w godz. 21:00–24:00.\n• Odwoływanie: skrzyżowanie odwołuje 8 znaków (B-25, B-26, B-29, B-33, B-35, B-36, B-37, B-38), CHYBA ŻE to strefa (B-39/B-43/D-40/D-52/D-42), znak pod D-42/E-17a, droga gruntowa/wewnętrzna lub wlot z lewej na drodze dwujezdniowej bez połączenia z naszą jezdnią. B-42 NIE odwołuje B-35 ani B-36!',
          'Mikro-pytanie rozgrzewkowe nr 1 (sprawdź się przed kliknięciem poniżej):\n„Jedziesz w mieście i mijasz D-42 + B-33 40 na jednym słupku, a za pierwszym skrzyżowaniem widzisz znak B-42. Czy za znakiem B-42 możesz jechać 50 km/h?” — Odpowiedź: TAK, ponieważ § 32 ust. 2 mówi, że zakaz pod D-42 obowiązuje na całym obszarze zabudowanym, Z WYJĄTKIEM odcinka, na którym został zmieniony lub odwołany innym znakiem (a B-42 odwołuje B-33!). Mikro-pytanie nr 2 rozwiąż poniżej.',
        ],
        keyRuleHighlightPl:
          'Check-list przed WORD: B-35 > 1 min | B-36 = 0 s (też chodnik!) | T-25c = koniec | B-37/38 wolne 21:00–24:00 | Strefy B-39/B-43 nie kasuje skrzyżowanie | B-42 nie kasuje B-35/B-36!',
        relatedSignCodes: <String>[
          'B-1',
          'B-2',
          'B-21',
          'B-23',
          'B-25',
          'B-33',
          'B-35',
          'B-36',
          'B-42',
          'B-43',
        ],
        wordTrapWarningPl:
          'Ostatnie ostrzeżenie przed testem modułu: na egzaminie państwowym dokładnie czytaj, czy pytanie dotyczy postoju (> 1 min), czy zatrzymania (<= 1 min), oraz czy na obrazku widać zwykły znak B-33, czy prostokątną strefę B-43 albo tarczę pod D-42!',
        legalBasisPl:
          '§§ 15–32 Rozporządzenia w sprawie znaków i sygnałów drogowych; art. 2 Prawa o ruchu drogowym',
        mnemonicTipPl:
          'Zanim odpowiesz w teście na pytanie ze znakiem B, zadaj 3 pytania: (1) Czy to strefa lub znak pod D-42? (2) Czy B-35/B-36 obejmuje chodnik? (3) Czy mijane połączenie to na pewno skrzyżowanie dróg twardych?',
        practicalExamplePl:
          'W 5 minut powtórki na parkingu przed egzaminem WORD weryfikujesz cały blok znaków zakazu: od B-1 i zakazu zawracania B-23, przez B-33 > 50 km/h w mieście, aż po tabliczki T-25a/b/c i wyjątki odwoływania na drodze dwujezdniowej.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl:
                'Skrzyżowanie dróg twardych: odwołuje B-25, B-26, B-29, B-33, B-35, B-36, B-37, B-38',
            rightLabelPl:
                'Droga gruntowa/wewnętrzna, strefa B-39/B-43, znak pod D-42/E-17a: NIE odwołuje zakazu',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl:
                'B-42 kończy B-23, B-25, B-26, B-29, B-33 (zakazy ruchu/prędkości)',
            rightLabelPl:
                'B-42 NIE kończy B-35, B-36, B-37, B-38 (zakazy zatrzymywania i postoju)',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Mikro-pytanie podsumowujące nr 2: Parkujesz w mieście po prawej stronie na chodniku tuż za znakiem B-35 z tabliczką T-25a (strzałka w górę) na czas 10 minut. Czy postępujesz prawidłowo?',
          optionsPl: <String>[
            'Tak, ponieważ B-35 dotyczy tylko jezdni, a nie chodnika.',
            'Nie, ponieważ B-35 z T-25a rozpoczyna zakaz postoju (> 1 min) po tej stronie drogi — obejmuje jezdnię, pobocze oraz chodnik.',
            'Tak, pod warunkiem że zostawisz 1,5 m przejścia dla pieszych.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak B-35 zakazuje postoju powyżej 1 minuty po tej stronie drogi, po której stoi (obejmuje jezdnię, pobocze i chodnik), a tabliczka T-25a oznacza początek obowiązywania tego zakazu.',
        ),
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module07 = OskModule(
    moduleNumber: 7,
    id: 'osk_module_07',
    titlePl: 'Znaki nakazu (C-1..C-19) i znaki informacyjne (D-1..D-53)',
    subtitlePl:
        'Obowiązki kierujących na znakach nakazu, C-13/C-16 (pozioma vs pionowa), pierwszeństwo D-1/D-2, jednokierunkowe D-3, buspasy oraz drogi S i A',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[2, 3],
    topicKeywordsPl: <String>[
      'znaki nakazu',
      'znaki informacyjne',
      'C-1',
      'C-2',
      'C-5',
      'C-12',
      'C-13',
      'C-16',
      'D-1',
      'D-3',
      'D-6',
      'D-7',
      'D-9',
      'D-12',
      'D-14',
      'D-37',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m07_s01',
        titlePl: 'Znaki nakazu kierunku jazdy (C-1..C-11) — różnica C-1 vs C-2 i zakaz zawracania na C-5',
        bodyParagraphsPl: <String>[
          'Znaki nakazu kierunku jazdy (od C-1 do C-8) są okrągłe z niebieskim tłem i białą strzałką — zobowiązują kierującego do jazdy wyłącznie w kierunku lub kierunkach wskazanych na tarczy.',
          'Kluczowa różnica dotyczy miejsca ustawienia: C-1 („nakaz jazdy w prawo przed znakiem”) oraz C-3 („w lewo przed znakiem”) stoją przed miejscem, w którym trzeba skręcić (np. przed przeszkodą lub wjazdem), natomiast C-2 („nakaz jazdy w prawo za znakiem”) i C-4 („w lewo za znakiem”) umieszczone przed lub na skrzyżowaniu nakazują skręt na samym skrzyżowaniu.',
          'Znak C-5 („nakaz jazdy prosto”) bezwzględnie zabrania skręcania w lewo, w prawo oraz ZABRANIA zawracania na skrzyżowaniu. Również znaki C-6 („prosto lub w prawo”), C-7 („prosto lub w lewo”) i C-8 („w prawo lub w lewo”) zezwalają wyłącznie na kierunki wskazane strzałkami — nie dopuszczają zawracania.',
        ],
        keyRuleHighlightPl:
          'C-1 działa przed znakiem, C-2 za znakiem (na skrzyżowaniu), a C-5 (nakaz jazdy prosto) oraz C-7 zakazują zawracania!',
        relatedSignCodes: <String>['C-1', 'C-2', 'C-4', 'C-5', 'C-6', 'C-7', 'C-8'],
        wordTrapWarningPl:
          'Klasyczna pułapka WORD: kursanci mylą znak nakazu C-7 (prosto lub w lewo) ze strzałką kierunkową P-8b / F-10. Znak C-7 NIE pozwala zawrócić, ponieważ nakazuje wyłącznie jazdę prosto lub skręt w lewo!',
        legalBasisPl:
          '§ 35 ust. 1–6 Rozporządzenia w sprawie znaków i sygnałów drogowych (Dz.U. 2019 poz. 2310)',
        mnemonicTipPl:
          'Nieparzyste C-1/C-3 mają strzałkę złamaną przed skrzyżowaniem (skręt od razu), parzyste C-2/C-4 stoją na skrzyżowaniu (skręt za znakiem). Na C-5 jedziesz jak po szynach — zero skrętu i zero zawracania.',
        practicalExamplePl:
          'Na egzaminie w mieście przy wlocie z C-5 egzaminator prosi czasem o wybór pierwszego bezpiecznego miejsca do zawrócenia — nie wolno zawrócić na tym skrzyżowaniu, trzeba przejechać prosto i znaleźć kolejny dopuszczony odcinek.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'C-1 / C-3: skręt przed znakiem lub wjazdem na skrzyżowanie',
            rightLabelPl: 'C-2 / C-4: skręt za znakiem na najbliższym skrzyżowaniu',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'C-5 (nakaz jazdy prosto): jedziesz wyłącznie prosto',
            rightLabelPl: 'Zawracanie na skrzyżowaniu ze znakiem C-5 lub C-7: ZABRONIONE',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Dojeżdżasz do skrzyżowania, przed którym stoi znak C-5 (nakaz jazdy prosto). Czy wolno Ci na tym skrzyżowaniu zawrócić?',
          optionsPl: <String>[
            'Tak, ponieważ C-5 nie jest znakiem zakazu zawracania B-23.',
            'Nie, znak C-5 zobowiązuje wyłącznie do jazdy na wprost i zabrania zarówno skręcania, jak i zawracania.',
            'Tak, pod warunkiem że nie ma tam podwójnej linii ciągłej P-4.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak C-5 nakazuje jazdę wyłącznie prosto na najbliższym skrzyżowaniu, co wyklucza zarówno skręt w prawo lub w lewo, jak i manewr zawracania.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m07_s02',
        titlePl: 'Ruch okrężny C-12 oraz nakaz omijania przeszkody (C-9, C-10, C-11)',
        bodyParagraphsPl: <String>[
          'Znak C-12 („ruch okrężny”) oznacza, że na skrzyżowaniu ruch odbywa się dookoła wyspy lub placu w kierunku wskazanym na znaku (w Polsce przeciwnie do ruchu wskazówek zegara). Jeśli przed rondem stoi wyłącznie C-12 (bez A-7), rondo jest równorzędne i pierwszeństwo mają pojazdy wjeżdżające z prawej strony; z tablicą A-7 pierwszeństwo mają jadący po rondzie.',
          'Przy wjeździe na rondo ze znakiem C-12 NIE włączamy lewego kierunkowskazu — wjazd na rondo oznacza kontynuację jazdy wzdłuż obwiedni (nie zmieniasz kierunku jazdy w lewo). Kierunkowskaz PRAWY włączasz dopiero bezpośrednio przed zjazdem z ronda, gdy mijasz poprzedni zjazd!',
          'Znaki C-9 („nakaz jazdy z prawej strony znaku”), C-10 („nakaz jazdy z lewej strony znaku”) i C-11 („nakaz jazdy z prawej lub z lewej strony znaku”) ustawia się na wysepkach, azylach dla pieszych lub przy robotach drogowych, wskazując dopuszczoną stronę ominięcia przeszkody.',
        ],
        keyRuleHighlightPl:
          'Wjeżdżając na rondo C-12 NIE włączasz lewego kierunkowskazu — włączasz PRAWY kierunkowskaz dopiero przy opuszczaniu ronda!',
        relatedSignCodes: <String>['C-12', 'A-7', 'C-9', 'C-10', 'C-11'],
        wordTrapWarningPl:
          'Częsty błąd egzaminacyjny na WORD: włączenie lewego kierunkowskazu przy wjeździe na rondo lub brak prawego kierunkowskazu przy zjeździe. Wyjątkiem włączania lewego kierunku na rondzie jest jedynie zmiana pasa z prawego na lewy już na rondzie wielopasmowym.',
        legalBasisPl:
          '§ 35 ust. 7 i § 36 Rozporządzenia ZSD; art. 22 ust. 5 i art. 25 ust. 1 PoRD',
        mnemonicTipPl:
          'Rondo C-12 to jak zwinięta w koło ulica z bocznymi zjazdami w prawo: wjeżdżasz bez migania, a migasz w prawo tylko wtedy, gdy zjeżdżasz!',
        practicalExamplePl:
          'Jeśli na rondzie chcesz pojechać w lewo (trzeci zjazd), wjeżdżasz na rondo bez kierunkowskazu, objeżdżasz wyspę i dopiero po minięciu drugiego zjazdu włączasz prawy kierunkowskaz, sygnalizując opuszczenie skrzyżowania.',
        visualDiagramId: 'roundabout_types',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Wjazd na C-12: bez kierunkowskazu; zjazd z C-12: PRAWY kierunkowskaz',
            rightLabelPl: 'Włączanie lewego kierunkowskazu przy samym wjeździe na rondo C-12: BŁĄD',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'C-9: omiń wysepkę z prawej; C-10: z lewej; C-11: z obu stron',
            rightLabelPl: 'Omijanie wysepki z C-9 po jej lewej stronie pod prąd: wykroczenie',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się do skrzyżowania o ruchu okrężnym oznaczonego znakami A-7 i C-12 i zamierzasz je opuścić trzecim zjazdem (skręcić w lewo). Jak używasz kierunkowskazów?',
          optionsPl: <String>[
            'Włączasz lewy kierunkowskaz przed wjazdem na rondo, a przed trzecim zjazdem zmieniasz go na prawy.',
            'Wjeżdżasz na rondo bez kierunkowskazu, a prawy kierunkowskaz włączasz dopiero po minięciu drugiego zjazdu, przed zjazdem z ronda.',
            'Nie używasz kierunkowskazów w ogóle, ponieważ na rondzie jedzie się w jednym kierunku.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Wjazd na skrzyżowanie o ruchu okrężnym C-12 nie wymaga włączania lewego kierunkowskazu; kierujący sygnalizuje prawym kierunkowskazem dopiero zamiar opuszczenia ronda.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m07_s03',
        titlePl: 'Droga dla rowerów (C-13), pieszych (C-16) oraz C-13/C-16 (kreska pozioma vs pionowa)',
        bodyParagraphsPl: <String>[
          'Znak C-13 oznacza drogę przeznaczoną dla kierujących rowerami (a także hulajnogami elektrycznymi i UTO), którzy mają obowiązek z niej korzystać, jeżeli jest wyznaczona dla kierunku ich jazdy. Znak C-16 oznacza drogę przeznaczoną dla pieszych (zakończenia to odpowiednio C-13a i C-16a).',
          'Gdy na jednej niebieskiej tarczy znajdują się oba symbole (C-13/C-16) oddzielone KRESKĄ POZIOMĄ, ruch pieszych i rowerów odbywa się wspólnie na całej szerokości tej drogi. W takiej sytuacji PIESZY ma pierwszeństwo, a rowerzysta musi ustępować mu miejsca i zachować szczególną ostrożność.',
          'Gdy symbole na tarczy C-13/C-16 oddzielone są KRESKĄ PIONOWĄ, oznacza to rozdzielenie na dwa odrębne pasy — dla pieszych i dla rowerów — dokładnie po tej stronie, po której widnieją symbole na znaku. Każdy uczestnik musi trzymać się swojej części i nie wkraczać na pas drugiego.',
        ],
        keyRuleHighlightPl:
          'C-13/C-16 kreska POZIOMA = ruch wspólny (pieszy ma pierwszeństwo!); kreska PIONOWA = dwa osobne pasy po stronach ze znaku!',
        relatedSignCodes: <String>['C-13', 'C-13a', 'C-16', 'C-16a'],
        wordTrapWarningPl:
          'Na egzaminie WORD bardzo często pytają o pierwszeństwo na C-13/C-16: przy kresce poziomej rowerzysta ZAWSZE ustępuje pieszemu. Przy kresce pionowej pieszy na części rowerowej narusza przepisy, a rowerzysta porusza się wydzieloną ścieżką.',
        legalBasisPl:
          '§ 37 i § 40 Rozporządzenia ZSD; art. 33 ust. 1–5 PoRD',
        mnemonicTipPl:
          'Kreska POZIOMA to wspólna „półka” (dzielimy jedną przestrzeń — słabszy pieszy rządzi). Kreska PIONOWA to „mur/ściana” między pasami (każdy po swojej stronie muru).',
        practicalExamplePl:
          'Skręcając w drogę poprzeczną na egzaminie, zwracaj uwagę czy obok jezdni biegnie C-13/C-16 — rowerzysta jadący na wprost przez przejazd rowerowy na tym ciągu ma pierwszeństwo przed pojazdem skręcającym.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Kreska POZIOMA na C-13/C-16: wspólna droga, pieszy ma pierwszeństwo',
            rightLabelPl: 'Kreska PIONOWA na C-13/C-16: rozdzielone pasy wg stron na znaku',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Rowerzysta korzysta z C-13 wyznaczonej dla jego kierunku jazdy',
            rightLabelPl: 'Jazda rowerem po jezdni obok wyznaczonej drogi C-13: wykroczenie',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Rowerzysta jedzie drogą oznaczoną tarczą łączoną C-13/C-16 z kreską POZIOMĄ rozdzielającą symbol roweru i pieszego. Kto ma pierwszeństwo?',
          optionsPl: <String>[
            'Rowerzysta, ponieważ porusza się pojazdem i jest szybszy.',
            'Pieszy — przy kresce poziomej ruch odbywa się wspólnie, a rowerzysta ma obowiązek ustępować pierwszeństwa pieszym.',
            'Zależy od tego, czy symbol roweru jest u góry, czy u dołu tarczy.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Kreska pozioma na znaku łączonym C-13/C-16 oznacza wspólną drogę dla pieszych i rowerzystów; w takim ruchu mieszanym pierwszeństwo zawsze przysługuje pieszemu.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m07_s04',
        titlePl: 'Prędkość minimalna (C-14), łańcuchy (C-18) i towary niebezpieczne (C-17)',
        bodyParagraphsPl: <String>[
          'Znak C-14 („prędkość minimalna”) nakazuje kierującemu jazdę z prędkością nie mniejszą niż określona na znaku (np. 40 lub 50 km/h), chyba że zmuszają do zwolnienia warunki ruchu (zator, zła pogoda) lub inne przepisy. Znak C-15 oznacza koniec nakazu zachowania prędkości minimalnej.',
          'Znak C-18 („nakaz używania łańcuchów przeciwśniegowych”) zobowiązuje kierującego pojazdem silnikowym do założenia łańcuchów na co najmniej dwa koła napędowe. Pod znakiem może znajdować się tabliczka ograniczająca nakaz do wybranych kategorii pojazdów (np. powyżej 3,5 t) lub tylko na czas występowania śniegu. Koniec nakazu wyznacza C-19.',
          'Znak C-17 („nakazany kierunek jazdy dla pojazdów z towarami niebezpiecznymi”) dotyczy kierujących pojazdami przewożącymi towary niebezpieczne wymagające oznakowania tablicami barwy pomarańczowej — kieruje je na wyznaczoną trasę omijającą np. centra miast lub tunele.',
        ],
        keyRuleHighlightPl:
          'C-14 = minimalna prędkość (zakaz jazdy wolniej, jeśli nic Cię nie blokuje); C-18 = łańcuchy na min. 2 koła napędowe; C-17 = kierunek dla ADR.',
        relatedSignCodes: <String>['C-14', 'C-15', 'C-17', 'C-18', 'C-19'],
        wordTrapWarningPl:
          'Pułapka na C-14: pojazd, który konstrukcyjnie nie może rozwinąć prędkości wskazanej na C-14 (np. ciągnik rolniczy lub pojazd wolnobieżny przy C-14 „50”), w ogóle nie ma prawa wjechać na ten odcinek drogi!',
        legalBasisPl:
          '§§ 38, 41 i 42 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'Niebieska tarcza z liczbą (C-14) to „MINIMUM” (musisz tyle jechać), czerwona obwódka z liczbą (B-33) to „MAKSIMUM” (nie wolno szybciej).',
        practicalExamplePl:
          'W terenach górskich na stromych podjazdach przed zimowymi przełęczami spotkasz C-18 — bez łańcuchów na osi napędowej w warunkach zaśnieżenia nie wolno kontynuować jazdy za znakiem.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'C-14: niebieskie tło = prędkość MINIMALNA (odwołuje C-15)',
            rightLabelPl: 'B-33: biała tarcza z czerwoną obwódką = prędkość MAKSYMALNA',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'C-18: łańcuchy na co najmniej dwóch kołach napędowych (koniec: C-19)',
            rightLabelPl: 'Wjazd z C-18 bez łańcuchów na ośnieżoną drogę lub C-14 pojazdem wolnobieżnym: ZAKAZ',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz ciągnikiem rolniczym rozwijającym maksymalnie 30 km/h i napotykasz znak C-14 z liczbą „50”. Czy możesz wjechać na ten odcinek drogi?',
          optionsPl: <String>[
            'Tak, pod warunkiem że włączysz żółte światło ostrzegawcze i pojedziesz przy prawej krawędzi.',
            'Nie — na odcinek oznaczony znakiem C-14 nie mogą wjeżdżać pojazdy, które ze względów konstrukcyjnych nie są w stanie osiągnąć wskazanej prędkości minimalnej.',
            'Tak, ponieważ C-14 nie dotyczy pojazdów rolniczych.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak C-14 zobowiązuje do jazdy co najmniej z podaną prędkością, dlatego wyklucza wjazd pojazdów niezdolnych konstrukcyjnie do jej osiągnięcia.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m07_s05',
        titlePl: 'Droga z pierwszeństwem (D-1 i D-2) + Tabliczki T-6a / T-6b (łamane pierwszeństwo)',
        bodyParagraphsPl: <String>[
          'Znak D-1 („droga z pierwszeństwem”) to żółty romb w białej obwódce, który informuje o poruszaniu się drogą główną z pierwszeństwem przed wszystkimi wlotami podporządkowanymi aż do znaku D-2 („koniec drogi z pierwszeństwem”).',
          'Pod znakiem D-1 może znajdować się tabliczka T-6a lub T-6b, która pokazuje rzeczywisty przebieg drogi z pierwszeństwem na skrzyżowaniu (tzw. łamane pierwszeństwo). Gruba czarna linia zawsze oznacza drogę z pierwszeństwem, natomiast cieńsze linie to wloty dróg podporządkowanych — ich układ i grubość odzwierciedlają kierunek oraz kategorię krzyżujących się dróg.',
          'Kiedy włączasz kierunkowskaz na drodze z łamanym pierwszeństwem? ZAWSZE wtedy, gdy ZMIENIASZ kierunek jazdy (skręcasz w lewo lub w prawo) — zarówno wtedy, gdy jedziesz dalej drogą główną zakręcającą w bok, jak i wtedy, gdy zjeżdżasz z niej w boczną drogę! Gdy jedziesz geometrycznie prosto (nawet opuszczając łamaną drogę z pierwszeństwem w podporządkowaną), kierunkowskazu nie włączasz.',
        ],
        keyRuleHighlightPl:
          'Kierunkowskaz włączasz ZAWSZE przy zmianie kierunku jazdy (skręcie) — niezależnie od tego, czy podążasz za grubą linią T-6a, czy z niej zjeżdżasz!',
        relatedSignCodes: <String>['D-1', 'D-2', 'T-6a', 'T-6b', 'A-7'],
        wordTrapWarningPl:
          'Najczęstszy błąd przed skrętem z D-1+T-6a: „Przecież jadę z pierwszeństwem, więc nie muszę migać!”. Błąd! Pierwszeństwo dotyczy kolejności przejazdu, a kierunkowskaz informuje innych o skręcie — brak migacza przy łamanym pierwszeństwie to natychmiastowy błąd na egzaminie.',
        legalBasisPl:
          '§ 43 Rozporządzenia ZSD; art. 22 ust. 5 i art. 25 PoRD',
        mnemonicTipPl:
          'Znak D-1 mówi KTO JEDZIE PIERWSZY, a kierownica mówi CZY MIGASZ. Kręcisz kierownicą na skrzyżowaniu = włączasz kierunkowskaz.',
        practicalExamplePl:
          'Na skrzyżowaniu z D-1 i T-6a (gruba linia skręca w lewo) kierowca jadący z przeciwka drogą podporządkowaną na wprost ma pierwszeństwo przed nikim — musisz jednak włączyć lewy kierunkowskaz, by wiedział, że nie jedziesz prosto.',
        visualDiagramId: 'broken_priority_t6',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Skręcasz po grubej linii T-6a w lewo/prawo: WŁĄCZASZ kierunkowskaz',
            rightLabelPl: 'Jedziesz geometrycznie prosto z łamanej głównej w podporządkowaną: BEZ kierunkowskazu',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'D-1: początek / kontynuacja drogi z pierwszeństwem (kończy D-2)',
            rightLabelPl: 'Brak kierunkowskazu przy skręcie z pierwszeństwem na T-6a: błąd WORD',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą z pierwszeństwem oznaczoną D-1 z tabliczką T-6a (gruba linia skręca w prawo), ale na skrzyżowaniu jedziesz prosto w drogę podporządkowaną. Czy włączasz kierunkowskaz?',
          optionsPl: <String>[
            'Tak, lewy kierunkowskaz, ponieważ opuszczasz drogę z pierwszeństwem.',
            'Nie — jedziesz na wprost i nie zmieniasz kierunku jazdy.',
            'Tak, prawy kierunkowskaz przed wjazdem na skrzyżowanie.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Kierunkowskaz sygnalizuje zmianę kierunku jazdy lub pasa ruchu (art. 22 ust. 5 PoRD). Jadąc prosto nie zmieniasz kierunku jazdy, nawet jeśli opuszczasz łamany przebieg drogi głównej.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m07_s06',
        titlePl: 'Droga jednokierunkowa (D-3) i Droga bez przejazdu (D-4a / D-4b)',
        bodyParagraphsPl: <String>[
          'Znak D-3 („droga jednokierunkowa”) informuje, że ruch pojazdów na danej jezdni odbywa się tylko w jednym kierunku. Wyjątkiem mogą być rowerzyści, jeśli pod znakiem (lub na wlocie przeciwnym pod B-2) umieszczono tabliczkę T-22 „Nie dotyczy rowerów” albo wyznaczono kontrapas.',
          'Co wolno, a czego nie wolno na D-3? Wolno parkować (zatrzymywać się i mieć postój) zarówno przy PRAWEJ, jak i przy LEWEJ krawędzi jezdni — i to zarówno w obszarze zabudowanym, jak i POZA obszarem zabudowanym! Do skrętu w lewo z drogi jednokierunkowej ustawiasz się przy LEWEJ krawędzi jezdni (art. 22 ust. 2 pkt 2 PoRD).',
          'Na drodze jednokierunkowej ZABRONIONE jest zawracanie (wymagałoby jazdy pod prąd!), natomiast wolno cofać (o ile nie zagraża to bezpieczeństwu i nie ma odrębnego zakazu). Znaki D-4a („droga bez przejazdu”) i D-4b („wjazd na drogę bez przejazdu”) informują o ślepej ulicy — nie zakazują wjazdu, a skrzyżowanie z drogą bez przejazdu nadal podlega zwykłym regułom pierwszeństwa!',
        ],
        keyRuleHighlightPl:
          'Na D-3: skręt w lewo od LEWEJ krawędzi, parkowanie przy LEWEJ krawędzi dozwolone w zabudowanym i poza nim, ZAKAZ zawracania!',
        relatedSignCodes: <String>['D-3', 'D-4a', 'D-4b', 'B-2'],
        wordTrapWarningPl:
          'Pułapka WORD nr 1: „Czy z drogi bez przejazdu D-4a wyjeżdżający ma obowiązek ustąpić wszystkim?” NIE! Znak D-4a nie odbiera pierwszeństwa — na skrzyżowaniu równorzędnym pojazd wyjeżdżający z D-4a z Twojej prawej strony nadal ma pierwszeństwo!',
        legalBasisPl:
          '§ 44 Rozporządzenia ZSD; art. 22 ust. 2 pkt 2, art. 25 ust. 1 i art. 46 ust. 2 PoRD',
        mnemonicTipPl:
          'D-3 daje Ci lewą stronę jezdni na własność: skręcasz w lewo od lewej krawędzi i parkujesz po lewej stronie nawet poza miastem — tylko NIGDY nie zawracaj!',
        practicalExamplePl:
          'Gdy egzaminator mówi „na najbliższym skrzyżowaniu skręcimy w lewo”, upewnij się czy nie stoisz na drodze ze znakiem D-3 — ustawienie się na środku zamiast przy lewej krawędzi utrudni przejazd innym i skutkuje błędem manewru.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'D-3: parkowanie po lewej stronie (w i poza zabudowanym) oraz skręt w lewo od lewej krawędzi',
            rightLabelPl: 'Zawracanie na drodze jednokierunkowej D-3: ZABRONIONE (jazda pod prąd)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'D-4a (ślepa ulica): na równorzędnym skrzyżowaniu obowiązuje zasada prawej ręki',
            rightLabelPl: 'Traktowanie D-4a jak drogi wewnętrznej / wyjazdu z bramy: BŁĄD',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą jednokierunkową (D-3) poza obszarem zabudowanym i chcesz zaparkować przy lewej krawędzi jezdni (brak znaków B-35/B-36). Czy wolno Ci to zrobić?',
          optionsPl: <String>[
            'Nie — poza obszarem zabudowanym parkowanie przy lewej krawędzi jest zawsze zabronione.',
            'Tak — na drodze jednokierunkowej wolno zatrzymać i zaparkować pojazd przy lewej krawędzi jezdni zarówno w obszarze zabudowanym, jak i poza nim.',
            'Tak, ale tylko na czas krótszy niż 1 minuta.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 46 ust. 2 PoRD zakaz zatrzymywania i postoju po lewej stronie poza obszarem zabudowanym dotyczy jezdni dwukierunkowych; na jezdni jednokierunkowej (D-3) postój po lewej stronie jest dozwolony.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m07_s07',
        titlePl: 'Przejście dla pieszych (D-6), przejazd rowerowy (D-6a) i łączone (D-6b)',
        bodyParagraphsPl: <String>[
          'Znak D-6 oznacza przejście dla pieszych, D-6a — przejazd dla rowerzystów, a D-6b — przejście dla pieszych i przejazd dla rowerzystów obok siebie (na jezdni wyznacza je odpowiednio P-10 i P-11).',
          'Kierujący pojazdem zbliżający się do przejścia dla pieszych (D-6 / D-6b) ma obowiązek zachować szczególną ostrożność, zmniejszyć prędkość tak, aby nie narazić pieszego na niebezpieczeństwo, i USTĄPIĆ PIERWSZEŃSTWA pieszemu znajdującemu się na przejściu albo WCHODZĄCEMU na to przejście (art. 26 ust. 1 PoRD). Zasada ta dotyczy także tramwaju względem pieszego już na przejściu, lecz przed pieszym dopiero wchodzącym tramwaj ma pierwszeństwo!',
          'Na przejściu dla pieszych (D-6), przejeździe dla rowerzystów (D-6a) oraz BEZPOŚREDNIO PRZED NIMI obowiązuje bezwzględny ZAKAZ WYPRZEDZANIA — z jedynym wyjątkiem przejścia/przejazdu o ruchu kierowanym (działająca sygnalizacja świetlna lub policjant). Zabronione jest także omijanie pojazdu, który zatrzymał się w celu ustąpienia pieszemu!',
        ],
        keyRuleHighlightPl:
          'Przed D-6 / D-6b ustępujesz pieszemu już WCHODZĄCEMU na pasy i masz bezwzględny ZAKAZ wyprzedzania (wyjątek: ruch kierowany)!',
        relatedSignCodes: <String>['D-6', 'D-6a', 'D-6b'],
        wordTrapWarningPl:
          'Na wielopasmowej jezdni w mieście: jeśli auto na sąsiednim pasie zwalnia lub zatrzymuje się przed D-6, NIGDY go nie wyprzedzaj ani nie omijaj — to najcięższe wykroczenie egzaminacyjne (natychmiastowy wynik negatywny + mandat 1500 zł / 15 pkt karnych)!',
        legalBasisPl:
          '§ 47 Rozporządzenia ZSD; art. 13 ust. 1a i art. 26 ust. 1–3 PoRD',
        mnemonicTipPl:
          'Widzisz niebieski kwadrat D-6/D-6a/D-6b: noga z gazu, wzrok na chodnik po obu stronach i zero wyprzedzania, dopóki nie ma działających świateł!',
        practicalExamplePl:
          'Na 2-pasmowej alei w mieście przed przejściem D-6 z wyłączoną sygnalizacją (miga żółte) jedziesz prawym pasem, a lewy pas jedzie wolniej — wyprzedzenie auta na lewym pasie przed pasami to przerwanie egzaminu.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Samochód przed D-6: ustępuje pieszemu na przejściu i WCHODZĄCEMU',
            rightLabelPl: 'Wyprzedzanie na D-6 / D-6a / D-6b bez sygnalizacji: ZAKAZ (15 pkt)',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Ruch kierowany (zielone światło / policjant): wyprzedzanie na D-6 dopuszczalne',
            rightLabelPl: 'Omijanie auta stojącego przed D-6 w celu przepuszczenia pieszego: ZAKAZ',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz drogą dwupasmową i zbliżasz się do przejścia dla pieszych D-6 bez sygnalizacji świetlnej. Na lewym pasie nieco przed Tobą wolno toczy się inny samochód. Czy możesz go wyprzedzić przed przejściem?',
          optionsPl: <String>[
            'Tak, ponieważ na jezdni z dwoma pasami w jednym kierunku zakaz nie obowiązuje.',
            'Nie — na przejściu dla pieszych i bezpośrednio przed nim wyprzedzanie jest zabronione (wyjątkiem jest wyłącznie ruch kierowany).',
            'Tak, pod warunkiem że na chodniku nie widać żadnego pieszego.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 26 ust. 3 pkt 1 PoRD kierującemu zabrania się wyprzedzania pojazdu na przejściu dla pieszych i bezpośrednio przed nim, z wyjątkiem przejścia, na którym ruch jest kierowany.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m07_s08',
        titlePl: 'Przystanki (D-15, D-16, D-17), Parkingi (D-18, D-18a, D-18b, P+R) i TAXI (D-19/20)',
        bodyParagraphsPl: <String>[
          'Znaki D-15 (przystanek autobusowy), D-16 (trolejbusowy) i D-17 (tramwajowy) oznaczają miejsca zatrzymywania pojazdów komunikacji zbiorowej. W obszarze zabudowanym kierujący zbliżający się do oznaczonego przystanku autobusowego lub trolejbusowego ma obowiązek zmniejszyć prędkość (a w razie potrzeby zatrzymać się), aby umożliwić autobusowi włączenie się do ruchu z przystanku lub zatoki, gdy sygnalizuje to lewym kierunkowskazem (art. 18 PoRD).',
          'W odległości mniejszej niż 15 metrów od słupka lub tablicy oznaczającej przystanek (a przy przystanku z zatoką — na całej jej długości) obowiązuje ZAKAZ zatrzymywania się. Zakaz zatrzymywania i postoju innych pojazdów niż taksówki obowiązuje także na postoju taksówek między znakami D-19 („postój taksówek”) a D-20 („koniec postoju taksówek”) — albo w odległości do 20 m przed D-19, jeśli brak D-20.',
          'Znak D-18 oznacza ogólnodostępny parking, D-18a — parking z miejscem zastrzeżonym (np. dla osoby z niepełnosprawnością lub instytucji), a D-18b — parking zadaszony. W miastach spotkasz też parkingi typu P+R („Parkuj i Jedź”), zachęcające do pozostawienia auta i przesiadki na komunikację publiczną.',
        ],
        keyRuleHighlightPl:
          'W obszarze zabudowanym ułatwiasz wyjazd autobusowi z D-15; na postoju TAXI (D-19..D-20) nie wolno zatrzymać się nawet na 5 sekund!',
        relatedSignCodes: <String>['D-15', 'D-16', 'D-17', 'D-18', 'D-18a', 'D-18b', 'D-19', 'D-20'],
        wordTrapWarningPl:
          'Pułapka WORD: „Czy wolno zatrzymać się na postoju taksówek D-19 na 10 sekund, żeby wysadzić pasażera?” NIE! Art. 49 ust. 1 pkt 11 PoRD zabrania zarówno postoju, jak i zatrzymania pojazdu innego niż taksówka na odcinku D-19..D-20.',
        legalBasisPl:
          '§§ 51–53 Rozporządzenia ZSD; art. 18 i art. 49 ust. 1 pkt 9 i 11 PoRD',
        mnemonicTipPl:
          'Przystanek D-15 = 15 metrów zakazu zatrzymania i pomoc autobusowi w mieście. Postój TAXI D-19 = zero zatrzymywania dla zwykłych aut!',
        practicalExamplePl:
          'Gdy w mieście przed Tobą autobus stojący w zatoce z D-15 włącza lewy kierunkowskaz, zdejmujesz nogę z gazu i umożliwiasz mu bezpieczne wjechanie na Twój pas — wymuszenie lub przyspieszenie przed nim to błąd egzaminacyjny.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'D-15 w obszarze zabudowanym: ułatwiasz wyjazd autobusowi z przystanku/zatoki',
            rightLabelPl: 'Zatrzymanie w odległości < 15 m od słupka przystanku lub w zatoce: ZAKAZ',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'D-18: parking otwarty; D-18a: zastrzeżony; D-18b: zadaszony',
            rightLabelPl: 'Zatrzymanie auta osobowego między D-19 a D-20 (TAXI): ZAKAZ',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy na odcinku oznaczonym znakami D-19 (postój taksówek) i D-20 (koniec postoju taksówek) wolno Ci zatrzymać prywatny samochód na 20 sekund, aby wysadzić pasażera?',
          optionsPl: <String>[
            'Tak, ponieważ jest to tylko zatrzymanie do 1 minuty, a nie postój.',
            'Nie — na postoju taksówek obowiązuje ustawowy zakaz zarówno postoju, jak i zatrzymywania pojazdów innych niż taksówki.',
            'Tak, pod warunkiem że w tym momencie na postoju nie stoi żadna taksówka.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 49 ust. 1 pkt 11 PoRD zabrania się zatrzymania pojazdu na postoju taksówek (z wyjątkiem taksówek).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m07_s09',
        titlePl: 'Pasy ruchu (D-11, D-12 BUS, D-13, D-14 koniec pasa ruchu) i jazda na suwak',
        bodyParagraphsPl: <String>[
          'Znak D-11 („początek pasa ruchu dla autobusów”) oraz D-12 („pas ruchu dla autobusów”, tzw. buspas) wskazują pas przeznaczony dla autobusów i trolejbusów komunikacji publicznej. Kto jeszcze może legalnie jechać buspasem? Pojazdy uprzywilejowane podczas akcji, pojazdy elektryczne (EV) oraz napędzane wodorem w ustawowym okresie uprawnienia, a także inne pojazdy (np. TAXI, motocykle, MTON lub pojazdy z min. 2–3 pasażerami) WYŁĄCZNIE wtedy, gdy odpowiedni napis lub symbol widnieje na tabliczkach pod D-11/D-12 lub na samym pasie.',
          'Znak D-13 oznacza początek pasa ruchu powolnego (dla pojazdów nieosiągających określonej prędkości na wzniesieniu), natomiast D-14 oznacza KONIEC PASA RUCHU (po prawej lub po lewej stronie).',
          'Kiedy przy znaku D-14 działa obowiązkowa JAZDA NA SUWAK (art. 22 ust. 4a PoRD)? Wyłącznie w warunkach ZNACZNEGO ZMNIEJSZENIA PRĘDKOŚCI (korek/zator)! Wówczas jadący pasem kontynuowanym ma obowiązek umożliwić wjazd na ten pas jednemu pojazdowi z pasa kończącego się (bezpośrednio przed końcem pasa, na przemian 1:1). Gdy ruch jest płynny, kierowca z pasa zanikającego ustępuje pierwszeństwa jadącym pasem sąsiednim!',
        ],
        keyRuleHighlightPl:
          'Buspas D-12: autobusy + EV (ustawowo) + dopisane na tabliczkach (np. TAXI, motocykle). Suwak przy D-14 działa TYLKO w korku!',
        relatedSignCodes: <String>['D-11', 'D-12', 'D-13', 'D-13a', 'D-14'],
        wordTrapWarningPl:
          'Pułapka z jazdą na suwak: wjeżdżając pasem zanikającym przy D-14 przy PŁYNNYM ruchu (bez korka), NIE masz pierwszeństwa z tytułu suwaka — zmieniasz pas na ogólnych zasadach i musisz ustąpić pojazdom na sąsiednim pasie!',
        legalBasisPl:
          '§§ 49–50 Rozporządzenia ZSD; art. 22 ust. 4 i 4a oraz art. 148a PoRD',
        mnemonicTipPl:
          'Suwak jak zamek błyskawiczny w kurtce: działa tylko wtedy, gdy oba rzędy aut stoją lub pełzają blisko siebie w korku — 1 z głównego, 1 z kończącego się.',
        practicalExamplePl:
          'W mieście pod znakiem D-12 widnieje napis „BUS” oraz dopisek „TAXI, DOP” — motocyklista bez dodatkowego dopisku „Motocykle” nie może korzystać z tego buspasa, natomiast kierowca auta elektrycznego (EV) na zielonych tablicach może.',
        visualDiagramId: 'zipper_merge_suwak',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'D-14 w korku (znaczne zmniejszenie prędkości): obowiązkowy suwak 1:1',
            rightLabelPl: 'D-14 przy płynnym ruchu: pas zanikający ustępuje jadącym pasem głównym',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'D-12: autobusy, EV (w ustawowym okresie), pojazdy dopisane (TAXI/motocykle)',
            rightLabelPl: 'Jazda zwykłym autem spalinowym po buspasie D-12 (chyba że skręt): wykroczenie',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Jedziesz w warunkach znacznego zmniejszenia prędkości (korek) lewym pasem, który właśnie się kończy (znak D-14). Jak przebiega zmiana pasa?',
          optionsPl: <String>[
            'Musisz czekać, aż wszyscy na prawym pasie przejadą, bo kończy się Twój pas.',
            'Obowiązuje jazda na suwak — kierujący pasem prawym tuż przed końcem Twojego pasa ma obowiązek umożliwić Ci zmianę pasa (po jednym pojeździe na zmianę).',
            'Wjeżdżasz 300 m wcześniej, bo na samym końcu pasa tracisz pierwszeństwo.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 22 ust. 4a PoRD w warunkach znacznego zmniejszenia prędkości na jezdni z więcej niż jednym pasem ruchu w tym samym kierunku, gdy nie można kontynuować jazdy pasem, kierujący sąsiednim pasem musi umożliwić wjazd jednemu pojazdowi bezpośrednio przed końcem zanikającego pasa.',
        ),
        minimumReadSeconds: 35,
      ),
      OskLessonSlide(
        id: 'osk_m07_s10',
        titlePl: 'Autostrada (D-9 / D-10) vs Droga ekspresowa (D-7 / D-8) — kluczowe różnice',
        bodyParagraphsPl: <String>[
          'Znak D-9 oznacza początek autostrady (koniec: D-10), a D-7 — początek drogi ekspresowej (koniec: D-8). Oba typy dróg charakteryzują się brakiem skrzyżowań kolizyjnych w jednym poziomie (wyłącznie węzły bezkolizyjne) oraz zakazem ruchu pieszych, rowerów, motorowerów, ciągników rolniczych, pojazdów zaprzęgowych i wolnobieżnych.',
          'Najważniejsza różnica w prędkości dla samochodów osobowych, motocykli i ciężarowych do 3,5 t: na autostradzie (D-9) limit wynosi 140 km/h, na drodze ekspresowej DWUJEZDNIOWEJ (D-7) — 120 km/h, natomiast na drodze ekspresowej JEDNOJEZDNIOWEJ — 100 km/h! (Dla aut > 3,5 t i zespołów pojazdów limit wynosi 80 km/h na obu drogach).',
          'Różnica techniczno-prawna dotyczy m.in. holowania i prędkości minimalnej: na autostradę nie wolno wjechać pojazdem, który nie może rozwinąć min. 40 km/h, a HOLOWANIE na autostradzie jest ZABRONIONE z wyjątkiem holowania przez pojazdy przeznaczone do pomocy drogowej (laweta/holownik) do najbliższego wyjazdu lub MOP! Na obu drogach obowiązuje zakaz cofania, zawracania i zatrzymywania poza wyznaczonymi miejscami.',
        ],
        keyRuleHighlightPl:
          'Autostrada D-9 = 140 km/h i zakaz zwykłego holowania; Ekspresowa D-7 = 120 km/h (dwujezdniowa) / 100 km/h (jednojezdniowa)!',
        relatedSignCodes: <String>['D-7', 'D-8', 'D-9', 'D-10'],
        wordTrapWarningPl:
          'Wielka pułapka WORD: pytanie ze zdjęciem znaku D-7 na drodze z JEDNĄ jezdnią (po 1 pasie w każdą stronę). Wtedy dopuszczalna prędkość samochodu osobowego to 100 km/h, a NIE 120 km/h!',
        legalBasisPl:
          '§ 48 Rozporządzenia ZSD; art. 2 pkt 3–4, art. 20 ust. 1 i art. 31 ust. 2 PoRD',
        mnemonicTipPl:
          'Zapamiętaj schodki prędkości osobówki: Autostrada 140 → Ekspresowa 2 jezdnie 120 → Ekspresowa 1 jezdnia 100. Na A (D-9) zwykła linka holownicza jest zakazana!',
        practicalExamplePl:
          'Gdy auto zepsuje się na autostradzie D-9, nie wolno wzywać znajomego z linką holowniczą — musisz wystawić trójkąt 100 m za pojazdem i wezwać uprawniony pojazd pomocy drogowej.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'D-9 Autostrada: 140 km/h (auto <= 3,5 t); brak zwykłego holowania',
            rightLabelPl: 'D-7 Ekspresowa: 120 km/h (2 jezdnie) / 100 km/h (1 jezdnia)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Brak skrzyżowań kolizyjnych i zakaz dla rowerów/ciągników na D-7 i D-9',
            rightLabelPl: 'Zawracanie, cofanie lub zwykłe holowanie przez osobówkę na D-9: ZAKAZ',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Wjeżdżasz samochodem osobowym na drogę oznaczoną znakiem D-7 (droga ekspresowa), która ma jedną jezdnię (po jednym pasie w każdym kierunku). Jaka jest dopuszczalna prędkość?',
          optionsPl: <String>[
            '120 km/h, ponieważ na każdej drodze ekspresowej limit jest taki sam.',
            '100 km/h — limit 120 km/h dotyczy wyłącznie drogi ekspresowej dwujezdniowej.',
            '90 km/h jak na zwykłej drodze poza obszarem zabudowanym.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z art. 20 ust. 1 PoRD dopuszczalna prędkość samochodu osobowego na drodze ekspresowej jednojezdniowej wynosi 100 km/h, a na dwujezdniowej 120 km/h.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m07_s11',
        titlePl: 'Tunel (D-37 / D-38), Strefa płatnego parkowania (D-44 / D-45) i Zmiany (D-48 / D-49)',
        bodyParagraphsPl: <String>[
          'Znak D-37 oznacza wjazd do tunelu, a D-38 jego koniec. W tunelu masz obowiązek włączyć ŚWIATŁA MIJANIA (nie wystarczą światła do jazdy dziennej!), obowiązuje zakaz zawracania, cofania i zatrzymywania się. W tunelu o długości ponad 500 m poza obszarem zabudowanym zachowujesz podczas jazdy odstęp min. 50 m (dla aut <= 3,5 t) lub 80 m (dla > 3,5 t), a podczas zatrzymania w korku — minimum 5 metrów od pojazdu przed Tobą!',
          'Znaki D-44 („strefa płatnego parkowania”) i D-45 („koniec strefy płatnego parkowania”) oznaczają obszar, w którym za postój pojazdu w wyznaczonych miejscach i określonych godzinach trzeba wnieść opłatę (parkomat lub aplikacja mobilna).',
          'Znak D-48 („zmiana pierwszeństwa”) uprzedza o wprowadzeniu nowej organizacji ruchu i zmianie pierwszeństwa na najbliższym skrzyżowaniu (nie jedź „na pamięć”!). Znak D-49 („pobór opłat”) informuje o zbliżaniu się do miejsca, w którym za przejazd drogą pobierana jest opłata (np. bramki autostradowe lub system elektroniczny).',
        ],
        keyRuleHighlightPl:
          'W tunelu D-37 włączasz światła MIJANIA i w korku trzymasz min. 5 m odstępu; D-44 = płatny postój; D-48 = zmiana pierwszeństwa!',
        relatedSignCodes: <String>['D-37', 'D-38', 'D-44', 'D-45', 'D-48', 'D-49'],
        wordTrapWarningPl:
          'Pułapka tunelowa na WORD: wjeżdżając do dobrze oświetlonego tunelu w słoneczny dzień na światłach do jazdy dziennej (DRL) popełniasz wykroczenie — w tunelu ZAWSZE muszą świecić światła mijania (art. 51 ust. 1–2 PoRD)!',
        legalBasisPl:
          '§§ 55–58 Rozporządzenia ZSD; art. 19 ust. 4, art. 47a i art. 51 PoRD',
        mnemonicTipPl:
          'Tunel D-37 = „Mijania + 5 metrów w korku”. D-48 = „Uwaga, tu zmieniono pierwszeństwo — nie jedź na pamięć!”.',
        practicalExamplePl:
          'Jeśli wjeżdżasz do tunelu na trasie szybkiego ruchu i ruch przed Tobą staje w korku, zatrzymaj się tak, aby widzieć tylne opony auta przed sobą plus zapas — zachowasz wymagane 5 m na wypadek ewakuacji lub przejazdu służb.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Tunel D-37: światła MIJANIA, w korku min. 5 m odstępu, zakaz cofania',
            rightLabelPl: 'Jazda w tunelu na samych światłach do jazdy dziennej (DRL): WYKROCZENIE',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'D-44/D-45: strefa płatnego parkowania; D-48: zmiana pierwszeństwa; D-49: opłaty',
            rightLabelPl: 'Przejazd pod D-48 „na pamięć” według starej organizacji ruchu: ZAGROŻENIE',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się w słoneczne południe do tunelu oznaczonego znakiem D-37 (ponad 500 m, poza obszarem zabudowanym) i w środku zatrzymujesz się w korku. Jakie światła musisz mieć włączone i jaki odstęp zachować?',
          optionsPl: <String>[
            'Wystarczą światła do jazdy dziennej, a odstęp może wynosić 1 metr.',
            'Musisz włączyć światła mijania i zachować co najmniej 5 metrów odstępu od pojazdu przed Tobą.',
            'Musisz włączyć światła drogowe oraz awaryjne.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'W tunelu zawsze wymagane są światła mijania (art. 51 PoRD), a podczas zatrzymania wynikającego z warunków lub przepisów ruchu w tunelu powyżej 500 m poza obszarem zabudowanym odstęp wynosi co najmniej 5 m (art. 47a PoRD).',
        ),
        minimumReadSeconds: 30,
      ),
    ],
  );

  static const OskModule _module08 = OskModule(
    moduleNumber: 8,
    id: 'osk_module_08',
    titlePl: 'Znaki kierunku (E), uzupełniające (F), dodatkowe (G), T i poziome (P)',
    subtitlePl:
        'Kolory tablic E, pasy F-10/F-11, słupki G-1..G-4, tabliczki T oraz znaki poziome P-1..P-25 i żółte tymczasowe',
    legalHoursCount: 1,
    block: OskModuleBlock.rulesAndSigns,
    relatedThematicCategoryIndices: <int>[4, 3],
    topicKeywordsPl: <String>[
      'znaki kierunku',
      'znaki uzupełniające',
      'znaki dodatkowe',
      'tabliczki T',
      'znaki poziome',
      'P-4',
      'P-8',
      'P-21',
      'G-1a',
      'żółte znaki',
    ],
    slides: <OskLessonSlide>[
      OskLessonSlide(
        id: 'osk_m08_s01',
        titlePl: 'Kolory tablic kierunkowych (E-1..E-22) — szybkie czytanie drogi',
        bodyParagraphsPl: <String>[
          'Znaki kierunku i miejscowości (grupa E) prowadzą kierowcę do celu jeszcze przed skrzyżowaniem lub węzłem. Sama barwa tła tablicy E-1, E-2 lub drogowskazów E-3/E-4 informuje Cię natychmiast, jakiego rodzaju drogą będziesz jechać.',
          'Tło NIEBIESKIE oznacza autostradę (A), tło ZIELONE — drogę krajową lub ekspresową (S), a tło BIAŁE — drogi lokalne, ulice, dzielnice miast oraz obiekty użyteczności publicznej (np. dworzec, szpital).',
          'Tło ŻÓŁTE z czarnymi napisami wyznacza objazd tymczasowy, natomiast tło BRĄZOWE kieruje do obiektów turystycznych, zabytków i szlaków turystycznych (E-22a..c). Dodatkowo numery dróg na tabliczkach E-15 mają własne kolory: czerwone tło dla dróg krajowych i ekspresowych (E-15a, E-15d), żółte dla wojewódzkich (E-15b) oraz niebieskie dla autostrad (E-15c).',
        ],
        keyRuleHighlightPl:
          'Niebieskie = autostrada, zielone = droga krajowa/ekspresowa, białe = lokalne/dzielnice, żółte = objazd tymczasowy, brązowe = szlak turystyczny.',
        relatedSignCodes: <String>[
          'E-1',
          'E-2a',
          'E-3',
          'E-13',
          'E-15a',
          'E-15c',
          'E-17a',
          'E-22a',
        ],
        wordTrapWarningPl:
          'Na egzaminie WORD kursanci mylą żółte tło tablicy objazdowej z żółtym znakiem E-15b (numer drogi wojewódzkiej). Pełna żółta tablica kierunkowa ze strzałką oznacza tymczasowy objazd, a mała żółta ramka z liczbą to numer drogi wojewódzkiej.',
        legalBasisPl:
          '§ 63–69 Rozporządzenia w sprawie znaków i sygnałów drogowych (Dz.U. 2019 poz. 2310 ze zm.)',
        mnemonicTipPl:
          'Niebo = Autostrada (niebieskie), Zieleń lasu = Ekspresówka/Krajowa, Biel = Blisko (lokalne), Żółć = Żółty objazd, Brąz = Zabytki.',
        practicalExamplePl:
          'Widząc przed rondem zieloną tablicę E-1 z dopiskiem „S7” i białą strzałkę na „Centrum”, wiesz już z daleka, którym pasem zjechać na trasę szybkiego ruchu, a którym w miasto.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Niebieska tablica E: kierunek na autostradę (np. A1, A2, A4)',
            rightLabelPl: 'Zielona tablica E: droga krajowa lub ekspresowa (np. S8, DK7)',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Żółta tablica E: objazd tymczasowy na czas robót',
            rightLabelPl: 'Brązowa tablica E: zabytek lub szlak turystyczny (nie jest objazdem!)',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Przed skrzyżowaniem widzisz dużą żółtą tablicę kierunkową z czarnym napisem nazwy miejscowości i strzałką w prawo. Co ona oznacza?',
          optionsPl: <String>[
            'Kierunek na autostradę płatną.',
            'Tymczasowy objazd wyznaczony np. z powodu robót drogowych.',
            'Szlak turystyczny o znaczeniu wojewódzkim.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Żółte tło tablic kierunkowych E z czarnym napisem zawsze oznacza wyznaczony objazd tymczasowy (§ 63–64 RZiSD).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s02',
        titlePl: 'Znaki uzupełniające (F-1..F-22) — pasy F-10/F-11 oraz F-15, F-18, F-21',
        bodyParagraphsPl: <String>[
          'Znaki F-10 (tablica przed skrzyżowaniem) oraz F-11 (umieszczane bezpośrednio nad pasami) wskazują dozwolone kierunki jazdy z poszczególnych pasów ruchu. Umieszczona na takim znaku miniatura znaku zakazu (np. B-5) dotyczy wyłącznie wybranego pasa.',
          'Kluczowa zasada egzaminacyjna: ze skrajnego lewego pasa ruchu oznaczonego znakiem F-10/F-11 (oraz strzałką P-8b) ze strzałką w lewo WOLNO RÓWNIEŻ ZAWRÓCIĆ! Zawracanie ze skrajnego lewego pasa jest zabronione tylko wtedy, gdy przed skrzyżowaniem stoi znak B-23 („zakaz zawracania”) albo ruch reguluje sygnalizator kierunkowy S-3 z samą strzałką w lewo (bez strzałki w dół do zawracania).',
          'Pozostałe ważne znaki grupy F to: F-15 (niesymetryczny podział jezdni — np. dwa pasy pod górę i jeden w dół), F-18 (przeciwny kierunek dla określonych pojazdów — np. kontrapas autobusowy lub rowerowy) oraz F-21 (ruch skierowany na sąsiednią jezdnię podczas remontu).',
        ],
        keyRuleHighlightPl:
          'Skrajny lewy pas ze strzałką w lewo (F-10/F-11 + P-8b) pozwala też ZAWRÓCIĆ — chyba że stoi B-23 lub sygnalizator S-3 wyłącznie w lewo.',
        relatedSignCodes: <String>[
          'F-10',
          'F-11',
          'F-15',
          'F-18',
          'F-21',
          'B-23',
          'S-3',
          'P-8b',
        ],
        wordTrapWarningPl:
          'Klasyczna pułapka WORD: dwa pasy do skrętu w lewo obok siebie! Zawracać wolno TYLKO ze skrajnego lewego pasa — nigdy z drugiego pasa od lewej (środkowego).',
        legalBasisPl:
          '§ 72 ust. 1, § 75–77 oraz § 87 ust. 3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'F-10 = przed skrzyżowaniem (10 m wcześniej), F-11 = nad głową (11-ka wisi na bramownicy). Skrajny lewy: lewo = lewo + zawracanie (bez B-23 i S-3 w lewo).',
        practicalExamplePl:
          'Na egzaminie praktycznym egzaminator mówi: „Na najbliższym skrzyżowaniu proszę zawrócić”. Widzisz F-10 z lewą strzałką na skrajnym lewym pasie i sygnalizator ogólny S-1 — zajmujesz skrajny lewy pas i zawracasz bez obaw.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Skrajny lewy pas (F-10/P-8b w lewo) + sygnalizator ogólny S-1: WOLNO zawrócić',
            rightLabelPl: 'Skrajny lewy pas + sygnalizator kierunkowy S-3 tylko w lewo (lub B-23): ZAKAZ zawracania',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'F-18: przeciwny kierunek dla autobusów/rowerów (uważaj na ruch z naprzeciwka!)',
            rightLabelPl: 'Wjazd na pas z F-18 samochodem osobowym „bo jest pusty”: ZABRONIONE',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Zbliżasz się do skrzyżowania z sygnalizatorem ogólnym S-1 (pełne zielone). Nad skrajnym lewym pasem wisi znak F-11 ze strzałką wyłącznie w lewo, a przed skrzyżowaniem nie ma znaku B-23. Czy wolno Ci zawrócić z tego pasa?',
          optionsPl: <String>[
            'Nie, bo strzałka na F-11 wskazuje tylko kierunek w lewo.',
            'Tak, ze skrajnego lewego pasa ze strzałką w lewo wolno także zawrócić, jeśli nie zabrania tego B-23 ani S-3.',
            'Tak, pod warunkiem że zawrócisz również z pasa sąsiedniego.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 72 ust. 1 i § 87 ust. 3 RZiSD strzałka w lewo na skrajnym lewym pasie zezwala również na zawracanie, chyba że zabrania tego znak B-23 lub sygnalizator kierunkowy S-3 w lewo.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s03',
        titlePl: 'Znaki dodatkowe przed przejazdami kolejowymi (G-1a..f, G-2, G-3, G-4)',
        bodyParagraphsPl: <String>[
          'Słupki wskaźnikowe G-1 uprzedzają o zbliżaniu się do przejazdu kolejowego. Liczba czerwonych pasków odlicza drogę do torów: 3 paski (G-1a/d) stoją pod znakiem ostrzegawczym (zwykle ~300 m, w 3/3 odległości), 2 paski (G-1b/e) w ~200 m (2/3 odległości), a 1 pasek (G-1c/f) w ~100 m (1/3 odległości).',
          'Jak rozpoznać, po której stronie jezdni stoi słupek? Paski na słupkach G-1 są ZAWSZE pochylone w dół w stronę jezdni! Słupki G-1a/b/c stoją po prawej stronie jezdni (paski schodzą z prawej góry na lewy dół), a G-1d/e/f po lewej stronie (z lewej góry na prawy dół).',
          'Bezpośrednio przed torami stoją krzyże św. Andrzeja: G-3 przed przejazdem jednotorowym oraz G-4 przed przejazdem wielotorowym. Znak G-2 („sieć pod napięciem”) ostrzega przed górnym przewodem trakcyjnym pod wysokim napięciem.',
        ],
        keyRuleHighlightPl:
          '3 kreski (~300 m) → 2 kreski (~200 m) → 1 kreska (~100 m); paski na słupkach G-1 zawsze pochylają się w dół ku jezdni.',
        relatedSignCodes: <String>[
          'G-1a',
          'G-1b',
          'G-1c',
          'G-1d',
          'G-2',
          'G-3',
          'G-4',
          'A-9',
        ],
        wordTrapWarningPl:
          'Wielu kursantów myśli, że G-3 i G-4 oznaczają bezwzględny obowiązek zatrzymania. Nie! Krzyż św. Andrzeja oznacza miejsce zatrzymania TYLKO wtedy, gdy zbliża się pociąg lub świeci czerwone światło — chyba że obok stoi znak B-20 (STOP).',
        legalBasisPl:
          '§ 78–80 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          '3-2-1 odliczanie do torów (300-200-100 m). Paski jak daszek spływają do asfaltu. G-4 ma „podwójne” dolne ramiona = wiele torów.',
        practicalExamplePl:
          'Poza obszarem zabudowanym mijasz A-10 z G-1a (3 kreski) — zaczynasz redukować prędkość, a przy G-1c (1 kreska) wyłączasz radio i rozglądasz się przed G-4 (przejazd wielotorowy).',
        visualDiagramId: 'warning_sign_distances',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'G-1a/b/c (paski pochylone w lewo w dół): prawa strona jezdni',
            rightLabelPl: 'G-1d/e/f (paski pochylone w prawo w dół): lewa strona jezdni',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'G-3 (pojedynczy krzyż św. Andrzeja): przejazd jednotorowy',
            rightLabelPl: 'G-4 (podwójny dolny krzyż): przejazd wielotorowy — uwaga na drugi pociąg!',
            leftGood: true,
            rightGood: true,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Mijasz słupek wskaźnikowy G-1c z jednym czerwonym paskiem pochylonym w dół ku jezdni (po prawej stronie). W jakiej przybliżonej odległości od przejazdu kolejowego się znajdujesz?',
          optionsPl: <String>[
            'Około 300 metrów (3/3 odległości).',
            'Około 100 metrów (1/3 odległości od znaku ostrzegawczego).',
            'Bezpośrednio przed samymi rogatkami (5 metrów).',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Słupek G-1c (z jedną kreską) ustawia się w 1/3 odległości między znakiem ostrzegawczym (G-1a) a przejazdem, czyli w przybliżeniu około 100 m przed przejazdem (§ 78 RZiSD).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s04',
        titlePl: 'Najważniejsze Tabliczki do znaków (T-1..T-34) — małe, ale decydujące',
        bodyParagraphsPl: <String>[
          'Tabliczki T nigdy nie stoją samodzielnie — doprecyzowują znak główny. T-1 podaje dokładną odległość do miejsca niebezpiecznego (np. „200 m”), natomiast T-2 ze strzałkami po bokach oznacza długość odcinka (np. „↑ 3 km ↑”), na którym zakaz lub niebezpieczeństwo trwa.',
          'Tabliczki T-6a..T-6d pokazują łamany przebieg drogi z pierwszeństwem (gruba linia = droga z pierwszeństwem, cienkie = podporządkowane). Tabliczka T-24 pod B-35/B-36 ostrzega o usunięciu pojazdu na koszt właściciela (odholowanie z art. 130a PoRD).',
          'Tabliczka T-27 („Agatka” — dziecko z lizakiem) pod D-6 oznacza przejście szczególnie uczęszczane przez dzieci. T-29 pod D-18/D-18a wskazuje miejsce dla pojazdu uprawnionej osoby niepełnosprawnej, a T-30 (od T-30a do T-30i — 9 wariantów!) określa dokładny sposób parkowania na chodniku lub krawędzi jezdni (pamiętaj o limicie DMC do 2,5 t na chodniku!).',
        ],
        keyRuleHighlightPl:
          'T-6a..d = łamane pierwszeństwo, T-24 = odholowanie na koszt właściciela, T-27 = dzieci („Agatka”), T-29 = niepełnosprawni, T-30 = 9 sposobów parkowania.',
        relatedSignCodes: <String>[
          'T-1',
          'T-2',
          'T-6a',
          'T-6c',
          'T-24',
          'T-27',
          'T-29',
          'T-30',
        ],
        wordTrapWarningPl:
          'Tabliczka T-30 nakazująca wjazd na chodnik (np. T-30a cały pojazd na chodniku, T-30b kołami jednego boku) dotyczy wyłącznie pojazdów o dopuszczalnej masie całkowitej (DMC) nieprzekraczającej 2,5 t!',
        legalBasisPl:
          '§ 2 ust. 2–4 Rozporządzenia w sprawie znaków i sygnałów drogowych oraz art. 47 i art. 130a PoRD',
        mnemonicTipPl:
          'T-24 = „24h laweta” (odholowanie). T-27 = Agatka z lizakiem. T-29 = wózek inwalidzki. T-30 = 9 obrazków jak postawić auto na chodniku.',
        practicalExamplePl:
          'Parkujesz pod urzędem, gdzie pod D-18 wisi T-30d (prostopadle, kołami przedniej osi na chodniku). Ustawiasz auto dokładnie tak jak na rysunku, zostawiając min. 1,5 m dla pieszych.',
        visualDiagramId: 'broken_priority_t6',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'T-1 (sama liczba): odległość DO początku miejsca/zakazu',
            rightLabelPl: 'T-2 (strzałki po bokach): DŁUGOŚĆ odcinka obowiązywania',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'T-24 pod B-36: auto zostanie odholowane na koszt właściciela',
            rightLabelPl: 'Parkowanie na miejscu z T-29 bez karty parkingowej: wysoki mandat + holowanie',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Pod znakiem zakazu zatrzymywania się B-36 umieszczono tabliczkę T-24 z symbolem pojazdu na lawecie. Co to oznacza dla kierowcy?',
          optionsPl: <String>[
            'Zakaz dotyczy wyłącznie samochodów pomocy drogowej.',
            'Pojazd pozostawiony w miejscu zabronionym zostanie usunięty (odholowany) na koszt właściciela.',
            'Zakaz obowiązuje tylko w dni robocze w godzinach 8:00–16:00.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Tabliczka T-24 oznacza, że pojazd pozostawiony w miejscu objętym zakazem zostanie usunięty z drogi na koszt właściciela (art. 130a PoRD).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s05',
        titlePl: 'Linie wzdłużne (P-1, P-2, P-3, P-4) — kiedy wolno przekroczyć oś jezdni',
        bodyParagraphsPl: <String>[
          'Linia pojedyncza przerywana (P-1a długa, P-1b krótka, P-1c..e) rozdziela pasy ruchu i zezwala na jej przekraczanie przy zmianie pasa lub wyprzedzaniu, pod warunkiem zachowania bezpiecznych warunków.',
          'Linia pojedyncza ciągła (P-2) oddziela pasy o tym samym kierunku (lub rzadziej przeciwnym) i ZABRANIA przejeżdżania przez nią oraz najeżdżania na nią. Linia jednostronnie przekraczalna (P-3a/b) składa się z linii ciągłej i przerywanej — wolno ją przekraczać WYŁĄCZNIE od strony linii przerywanej (można też wrócić na swój pas po zakończeniu wyprzedzania rozpoczętego od strony przerywanej).',
          'Linia podwójna ciągła (P-4) rozdziela pasy ruchu o kierunkach przeciwnych. Obowiązuje BEZWZGLĘDNY zakaz przejeżdżania przez nią oraz najeżdżania na nią — dotyczy to także skrętu w lewo na posesję, stację paliw czy zawracania!',
        ],
        keyRuleHighlightPl:
          'P-4 (podwójna ciągła) = absolutny zakaz przejeżdżania i najeżdżania, nawet przy skręcie w lewo na posesję; P-3 wolno przekraczać tylko od strony przerywanej.',
        relatedSignCodes: <String>['P-1', 'P-2', 'P-3', 'P-4'],
        wordTrapWarningPl:
          'Najczęstszy błąd na egzaminie praktycznym: „Skręcę w lewo na stację benzynową przez P-4, bo z naprzeciwka nic nie jedzie”. Przecięcie lub najechanie kołem na P-4 to natychmiastowe przerwanie egzaminu!',
        legalBasisPl:
          '§ 86 ust. 1–4 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'P-2 i P-4 = ściana z betonu (nie dotykasz nawet kołem). P-3 = jednokierunkowa furtka: przechodzisz tylko tam, gdzie są przerwy.',
        practicalExamplePl:
          'Wyprzedzasz traktor, mając po swojej stronie przerywaną część linii P-3. Gdy kończysz manewr i przed Tobą jest już ciągła po Twojej stronie — wracasz bezpiecznie na swój pas (prawo zezwala na powrót po manewrze rozpoczętym od strony przerywanej).',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'P-3 od strony przerywanej: WOLNO przekroczyć i wrócić po wyprzedzeniu',
            rightLabelPl: 'P-3 od strony ciągłej: ZAKAZ przekraczania i najeżdżania',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'P-1 (przerywana): zmiana pasa, wyprzedzanie i skręt w lewo dozwolone',
            rightLabelPl: 'P-4 (podwójna ciągła): ZAKAZ wyprzedzania z przekroczeniem osi, zawracania i skrętu w lewo',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Chcesz skręcić w lewo na prywatną posesję, ale na środku jezdni namalowana jest linia podwójna ciągła P-4. Czy wolno Ci przez nią przejechać, jeśli nikt nie jedzie z naprzeciwka?',
          optionsPl: <String>[
            'Tak, pod warunkiem że nie utrudnisz ruchu innym pojazdom.',
            'Nie, przez linię P-4 nie wolno przejeżdżać ani na nią najeżdżać w żadnej sytuacji (nawet skręcając na posesję).',
            'Tak, ale tylko w obszarze zabudowanym.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Linia podwójna ciągła P-4 bezwzględnie zabrania przejeżdżania przez nią i najeżdżania na nią (§ 86 ust. 4 RZiSD). Aby dojechać do posesji, należy zawrócić w najbliższym dozwolonym miejscu.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s06',
        titlePl: 'Linie krawędziowe (P-7a, P-7b) i powierzchnia wyłączona z ruchu (P-21)',
        bodyParagraphsPl: <String>[
          'Linie krawędziowe wyznaczają zewnętrzną krawędź jezdni. Linia krawędziowa przerywana (P-7a) pozwala na jej przekraczanie — np. przy zjeździe na pobocze, na drogę gruntową lub na posesję.',
          'Linia krawędziowa ciągła (P-7b) oddziela jezdnię od pobocza i zabrania wjazdu na pobocze kierującemu pojazdem samochodowym. Tym samym zakazuje m.in. zjeżdżania na pobocze, aby przepuścić szybsze auto podczas wyprzedzania (wyjątek: awaria pojazdu lub omijanie przeszkody).',
          'Powierzchnia wyłączona z ruchu (P-21 — zakreskowana ukośnymi pasami w obwódce z linii ciągłej) jest strefą całkowicie niedostępną dla ruchu. NIE WOLNO na nią wjeżdżać, przejeżdżać po niej ani zatrzymywać się na niej nawet na 10 sekund!',
        ],
        keyRuleHighlightPl:
          'P-21 (powierzchnia wyłączona z ruchu) = zakaz wjazdu, przejazdu i zatrzymania nawet na 1 sekundę; P-7b zabrania wjazdu autem na pobocze.',
        relatedSignCodes: <String>['P-7a', 'P-7b', 'P-21'],
        wordTrapWarningPl:
          'Na egzaminie WORD kursanci często „ścinają” róg P-21 przy zmianie pasa przed rozwidleniem lub zatrzymują się na P-21 na chwilę, by wysadzić pasażera. Każdy kontakt koła z P-21 to wykroczenie i błąd na egzaminie!',
        legalBasisPl:
          '§ 86 ust. 5–6 oraz § 90 ust. 5 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'P-21 = „21 gramów świętości” — skośne zebry w ramce to wyspa z betonu, nie dotykasz jej ani w ruchu, ani na postoju.',
        practicalExamplePl:
          'Przed zjazdem z drogi dwupasmowej widzisz szeroki klin P-21 oddzielający pasy. Jeśli przegapiłeś zjazd przed początkiem P-21, jedziesz dalej prosto i szukasz kolejnego zjazdu — nigdy nie przeskakujesz przez P-21.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'P-7a (krawędziowa przerywana): wolno zjechać na pobocze lub w posesję',
            rightLabelPl: 'P-7b (krawędziowa ciągła): zakaz wjazdu pojazdem samochodowym na pobocze',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Jazda obok P-21 po wyznaczonym pasie ruchu: PRAWIDŁOWO',
            rightLabelPl: 'Zatrzymanie na 10 s lub ścięcie narożnika P-21: ZABRONIONE',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Czy wolno zatrzymać samochód na 10 sekund na powierzchni wyłączonej z ruchu (P-21), aby wysadzić pasażera, jeśli nie utrudnia to ruchu innym pojazdom?',
          optionsPl: <String>[
            'Tak, postój do 1 minuty jest na P-21 dozwolony.',
            'Nie, na powierzchnię wyłączoną z ruchu P-21 nie wolno wjeżdżać ani się na niej zatrzymywać.',
            'Tak, pod warunkiem włączenia świateł awaryjnych.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Znak P-21 (powierzchnia wyłączona z ruchu) wyłącza tę część drogi z ruchu i zabrania wjazdu na nią oraz zatrzymywania się na niej (§ 90 ust. 5 RZiSD).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s07',
        titlePl: 'Strzałki kierunkowe (P-8a..i) i strzałki naprowadzające (P-9a/b)',
        bodyParagraphsPl: <String>[
          'Strzałki kierunkowe (P-8a wprost, P-8b w lewo, P-8c zawracanie, P-8d w prawo oraz kombinowane P-8e..i) nakazują jazdę z danego pasa ruchu WYŁĄCZNIE we wskazanych kierunkach. Z pasa oznaczonego np. P-8d (w prawo) nie wolno pojechać prosto, nawet jeśli na skrzyżowaniu zmieniłeś zdanie.',
          'Wyjątek znamy już ze slajdu 2: ze skrajnego lewego pasa ze strzałką P-8b (w lewo) wolno także zawrócić, chyba że zabrania tego znak B-23 lub sygnalizator kierunkowy S-3 wyłącznie w lewo.',
          'Strzałki naprowadzające (P-9a w prawo, P-9b w lewo) mają charakterystyczny zakrzywiony grot i NIE służą do skrętu na skrzyżowaniu! Uprzedzają o konieczności opuszczenia pasa ruchu (bo pas się kończy, przechodzi w pas do skrętu lub włącza się w sąsiedni pas).',
        ],
        keyRuleHighlightPl:
          'P-8 = jedziesz tylko w kierunku strzałki; P-9a/b (naprowadzające) = natychmiast opuść ten pas ruchu, bo zaraz się kończy lub zmienia przeznaczenie.',
        relatedSignCodes: <String>[
          'P-8a',
          'P-8b',
          'P-8c',
          'P-9',
        ],
        wordTrapWarningPl:
          'Jeśli wjedziesz na pas oznaczony strzałką P-8d (w prawo), bo chciałeś jechać prosto — na egzaminie WORD MUSISZ skręcić w prawo! Jazda prosto z pasa do skrętu to niezastosowanie się do znaku i błąd przerywający egzamin.',
        legalBasisPl:
          '§ 87 ust. 1–4 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'P-8 = prosta strzałka = kierunek jazdy na skrzyżowaniu. P-9 = wygięty łuk = „zjeżdżaj z tego pasa na sąsiedni!”.',
        practicalExamplePl:
          'Jedziesz lewym pasem poza miastem i widzisz na asfalcie wygięte strzałki P-9a skierowane w prawo. To znak, że lewy pas kończy się przed zwężeniem — włączasz prawy kierunkowskaz i wracasz na prawy pas.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'P-8a/b/d..i: strzałki kierunkowe określają dozwolone kierunki na skrzyżowaniu',
            rightLabelPl: 'P-9a/b: strzałki naprowadzające uprzedzają o konieczności opuszczenia pasa',
            leftGood: true,
            rightGood: true,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Pomyłka pasa (jesteś na P-8d w prawo): jedziesz w prawo zgodnie ze strzałką',
            rightLabelPl: 'Jazda na wprost z pasa ze strzałką P-8d: WYKROCZENIE',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na pasie ruchu, którym jedziesz, namalowane są zakrzywione strzałki naprowadzające P-9a (skierowane w prawo). Co musisz zrobić?',
          optionsPl: <String>[
            'Skręcić w prawo na najbliższym skrzyżowaniu.',
            'Zjechać z tego pasa na pas sąsiedni po prawej stronie, ponieważ ten pas wkrótce się kończy.',
            'Zatrzymać się i ustąpić pierwszeństwa pojazdom z prawej strony.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Strzałka naprowadzająca P-9a uprzedza kierujących o konieczności opuszczenia pasa ruchu, na którym jest umieszczona, i zjazdu na sąsiedni pas po prawej stronie (§ 87 ust. 4 RZiSD).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s08',
        titlePl: 'Linie zatrzymania (P-12 STOP, P-13 trójkąty, P-14 przed sygnalizatorem)',
        bodyParagraphsPl: <String>[
          'Rozróżnienie trzech poprzecznych linii zatrzymania jest podstawą bezpiecznego dojazdu do skrzyżowania. Linia bezwzględnego zatrzymania P-12 to szeroka linia ciągła (często z napisem STOP na jezdni) — wymaga ZAWSZE zatrzymania pojazdu do zera przed linią, nawet przy pustej drodze.',
          'Linia warunkowego zatrzymania złożona z trójkątów (P-13) występuje ze znakiem A-7 („ustąp pierwszeństwa”). Wyznacza miejsce, w którym należy się zatrzymać, JEŚLI nadjeżdża pojazd z pierwszeństwem — gdy droga jest wolna, przejeżdżasz płynnie bez zatrzymania.',
          'Linia warunkowego zatrzymania złożona z prostokątów (P-14) wyznacza miejsce zatrzymania przed sygnalizatorem świetlnym, przejściem dla pieszych P-10 lub przejazdem kolejowym. Zatrzymujesz się przed nią tylko wtedy, gdy wymaga tego sygnał (np. czerwone światło) lub obecność pieszego.',
        ],
        keyRuleHighlightPl:
          'P-12 (ciągła) = ZAWSZE STOP; P-13 (trójkąty) = zatrzymaj się, gdy ustępujesz pierwszeństwa; P-14 (prostokąty) = zatrzymaj się przed światłami/przejściem, gdy tego wymagają.',
        relatedSignCodes: <String>['P-12', 'P-13', 'P-14', 'B-20', 'A-7'],
        wordTrapWarningPl:
          'Jeśli na skrzyżowaniu z B-20 (STOP) jest namalowana linia P-12, musisz zatrzymać się PRZED linią P-12 (a nie dopiero przy krawędzi jezdni!). Jeżeli z miejsca przed P-12 nic nie widać, zatrzymujesz się pierwszy raz przed P-12, a potem podjeżdżasz i stajesz drugi raz w punkcie widoczności.',
        legalBasisPl:
          '§ 89 ust. 1–3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'P-12 ciągła jak mur = STOP zawsze. P-13 trójkąty jak znak A-7 = ustąp. P-14 prostokąty jak sygnalizator = czekaj na zielone.',
        practicalExamplePl:
          'Dojeżdżasz do sygnalizatora na zielonym świetle i widzisz przed nim linię z prostokątów P-14. Nie stajesz przed P-14 — jedziesz płynnie dalej. Gdy zapala się żółte lub czerwone, stajesz tak, aby przedni zderzak nie przekroczył P-14.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'P-12 (ciągła linia STOP): bezwzględne zatrzymanie kół przed linią',
            rightLabelPl: 'Przejechanie P-12 bez zatrzymania przy pustej drodze: OBLANY EGZAMIN',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'P-13 (trójkąty) / P-14 (prostokąty): stajesz warunkowo (gdy wymaga sytuacja)',
            rightLabelPl: 'Zatrzymywanie się na pustej drodze przed P-13 lub P-14 na zielonym: błąd płynności',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Dojeżdżasz do skrzyżowania ze znakiem A-7 i linią złożoną z trójkątów (P-13). Masz dobrą widoczność i z żadnej strony nie nadjeżdża żaden pojazd. Jak powinieneś postąpić?',
          optionsPl: <String>[
            'Bezwzględnie zatrzymać pojazd przed linią P-13.',
            'Zwolnić, upewnić się, że droga z pierwszeństwem jest wolna, i przejechać płynnie bez zatrzymania.',
            'Zatrzymać się dopiero na środku skrzyżowania.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Linia P-13 oznacza miejsce warunkowego zatrzymania w celu ustąpienia pierwszeństwa. Jeśli nie ma komu ustępować i widoczność jest pełna, nie ma obowiązku zatrzymania pojazdu (§ 89 ust. 2 RZiSD).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s09',
        titlePl: 'Przejścia (P-10), przejazdy (P-11), przystanki (P-17), koperty (P-20) i progi (P-25)',
        bodyParagraphsPl: <String>[
          'P-10 to przejście dla pieszych („zebra”), a P-11 to przejazd dla rowerzystów. Pamiętaj o absolutnym zakazie wyprzedzania na przejściu P-10, przejeździe P-11 oraz bezpośrednio przed nimi (chyba że ruch jest kierowany!).',
          'Żółty zygzak P-17 wyznacza linię przystankową — na całej jej długości obowiązuje zakaz zatrzymywania się wszelkich pojazdów poza pojazdami transportu publicznego (autobusami/trolejbusami).',
          'Stanowiska postojowe wyznaczają znaki P-18 (pojedyncze miejsca), P-19 (pas postojowy) oraz P-20 („koperta” — zastrzeżone stanowisko postojowe; z symbolem P-24 jest zarezerwowane dla osoby niepełnosprawnej). Znak P-25 (białe lub biało-czerwone trójkąty na jezdni) ostrzega bezpośrednio o progu zwalniającym.',
        ],
        keyRuleHighlightPl:
          'P-17 (zygzak) = zakaz zatrzymania na przystanku; P-20 = „koperta” (zastrzeżone miejsce); P-10/P-11 = zakaz wyprzedzania na i bezpośrednio przed!',
        relatedSignCodes: <String>[
          'P-10',
          'P-11',
          'P-17',
          'P-18',
          'P-20',
          'P-24',
          'P-25',
        ],
        wordTrapWarningPl:
          'Jeżeli przy przystanku NIE ma żółtego zygzaka P-17, zakaz zatrzymywania obowiązuje w odległości do 15 m od słupka lub tablicy przystanku. Jeśli JEST linia P-17, zakaz obowiązuje dokładnie na całej długości zygzaka (często więcej niż 15 m!).',
        legalBasisPl:
          '§ 88, § 90 ust. 1–4 i § 90a Rozporządzenia w sprawie znaków i sygnałów drogowych oraz art. 49 PoRD',
        mnemonicTipPl:
          'P-17 = żółty zygzak jak błyskawica („nie stój na przystanku”). P-20 = koperta z listem tylko dla adresata. P-25 = garby na asfalcie (próg).',
        practicalExamplePl:
          'Szukasz miejsca parkingowego pod przychodnią i widzisz wolną niebieską kopertę P-20 + P-24. Bez ważnej karty parkingowej osoby niepełnosprawnej nie wolno Ci tam nawet na minutę stanąć.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Linia P-17 (zygzak): zakaz zatrzymywania na całej długości linii',
            rightLabelPl: 'Zatrzymanie na P-17 „na 5 sekund, żeby kogoś wysadzić”: MANDAT',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'P-18: ogólnodostępne stanowisko postojowe',
            rightLabelPl: 'P-20 (koperta) / P-24: miejsce zastrzeżone — parkowanie bez uprawnień zabronione',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Wzdłuż zatoki autobusowej namalowano żółtą linię zygzakowatą P-17 o długości 25 metrów. Na jakim odcinku obowiązuje zakaz zatrzymywania się innych pojazdów?',
          optionsPl: <String>[
            'Tylko w odległości 15 m od słupka przystanku.',
            'Na całej długości linii P-17 (wszystkie 25 metrów).',
            'Zakaz nie obowiązuje w godzinach nocnych.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Linia przystankowa P-17 wyznacza miejsce przystanku i zakaz zatrzymywania się obowiązuje na całej jej długości (§ 90 ust. 1 RZiSD i art. 49 ust. 1 pkt 9 PoRD).',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s10',
        titlePl: 'Żółte znaki poziome tymczasowe — zawsze nad białymi!',
        bodyParagraphsPl: <String>[
          'Podczas robót drogowych, przebudów lub dużych wydarzeń zarządca drogi wyznacza tymczasową organizację ruchu za pomocą żółtych znaków poziomych (linie, strzałki kierunkowe, powierzchnie wyłączone).',
          'Twarda zasada z § 85 ust. 3 Rozporządzenia w sprawie znaków i sygnałów drogowych: jeżeli na drodze umieszczono znaki poziome barwy ŻÓŁTEJ, mają one pierwszeństwo przed znakami barwy BIAŁEJ.',
          'Oznacza to, że gdy żółta linia kieruje Twój pas przez starą białą linię ciągłą (nawet przez białą P-4!), jedziesz dokładnie po torze wyznaczonym przez żółte linie i ignorujesz stare białe oznakowanie.',
        ],
        keyRuleHighlightPl:
          'Żółte znaki poziome są ZAWSZE nadrzędne nad białymi znakami poziomymi — prowadzą ruch w trakcie robót drogowych.',
        relatedSignCodes: <String>['P-1', 'P-4', 'P-8a', 'P-21', 'A-14'],
        wordTrapWarningPl:
          'Częsta pułapka na mieście: na jezdni widać jednocześnie stare białe pasy i nowe żółte. Kierowca, który z przyzwyczajenia pojedzie po białych liniach, zajeżdża drogę sąsiedniemu pojazdowi i powoduje kolizję!',
        legalBasisPl:
          '§ 85 ust. 3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        mnemonicTipPl:
          'Żółty jak kask drogowca — w strefie remontu żółty kolor rządzi na asfalcie, biały idzie na urlop.',
        practicalExamplePl:
          'Na przebudowywanym skrzyżowaniu żółta linia ciągła prowadzi Cię lekko w lewo, przecinając starą białą P-4. Jedziesz pewnie wzdłuż żółtej linii, nie zważając na biały ślad pod kołami.',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Strefa robót z żółtymi liniami: jedziesz wyłącznie według żółtych linii',
            rightLabelPl: 'Jazda według starych białych linii mimo żółtych: KOLIZJA / BŁĄD',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Żółta ciągła linia tymczasowa: zakaz przekraczania identyczny jak przy białej P-2/P-4',
            rightLabelPl: 'Przekraczanie żółtej ciągłej „bo to tylko remont”: ZABRONIONE',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Na remontowanym odcinku drogi dwupasmowej jednocześnie widoczne są białe linie pasów ruchu oraz tymczasowe linie barwy żółtej kierujące ruch na sąsiedni pas przez białą linię podwójną ciągłą. Których linii musisz przestrzegać?',
          optionsPl: <String>[
            'Białych, ponieważ biała linia podwójna ciągła jest zawsze nadrzędna.',
            'Żółtych, ponieważ tymczasowe znaki poziome barwy żółtej mają pierwszeństwo przed białymi.',
            'Żadnych — w strefie robót kierowca wybiera tor jazdy dowolnie.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Zgodnie z § 85 ust. 3 RZiSD znaki poziome barwy żółtej mają zawsze pierwszeństwo przed znakami barwy białej.',
        ),
        minimumReadSeconds: 30,
      ),
      OskLessonSlide(
        id: 'osk_m08_s11',
        titlePl: 'Podsumowanie Bloku I (Przepisy i Znaki) + Praktyczny Check przed Blokiem II',
        bodyParagraphsPl: <String>[
          'Ukończyłeś właśnie cały Blok I kursu teoretycznego OSK (Moduły 01–08)! Znasz już definicje i hierarchię norm PoRD (art. 2–5), strefy (D-40/42/52), postawy policjanta i sygnalizację (S-1..S-7) oraz pełny alfabet polskich znaków drogowych: A, B, C, D, E, F, G, T oraz P.',
          'Zanim przejdziesz do Bloku II (Pierwszeństwo i Manewry), utrwal 3-sekundowy nawyk skanowania każdego skrzyżowania na trasie WORD: 1) Policjant lub sygnalizator (S), 2) Znaki pionowe + tabliczki (A/B/C/D/F + T), 3) Znaki poziome (żółte przed białymi!).',
          'Pamiętaj o trzech złotych bezpiecznikach Bloku I: skrzyżowanie odwołuje zakazy prędkości/wyprzedzania/zatrzymania (chyba że znak był strefowy lub z T-2), ze skrajnego lewego P-8b/F-10 wolno zawracać (bez B-23 i S-3 w lewo), a na P-21 i przez P-4 nie przejeżdżamy nigdy.',
        ],
        keyRuleHighlightPl:
          'Nawyk WORD przed każdym skrzyżowaniem: 1. Kierujący/Światła → 2. Znaki pionowe + Tabliczki T → 3. Znaki poziome (żółte przed białymi).',
        relatedSignCodes: <String>[
          'D-1',
          'A-7',
          'B-20',
          'T-6a',
          'F-10',
          'G-1a',
          'P-4',
          'P-21',
        ],
        wordTrapWarningPl:
          'Największa pułapka przy przejściu z teorii znaków do manewrów: patrzenie wyłącznie na sygnalizator lub wyłącznie na asfalt. Zawsze czytaj cały „zestaw” naraz — np. F-10 + S-3 + P-12!',
        legalBasisPl:
          'Art. 5 Ustawy Prawo o ruchu drogowym oraz Rozporządzenie w sprawie znaków i sygnałów drogowych (stan prawny 2026)',
        mnemonicTipPl:
          'Alfabet Przepustki do Auta: A-Ostrzega, B-Zabrania, C-Nakazuje, D-Informuje, E-Kieruje, F-Uzupełnia, G-Kolej, T-Doprecyzowuje, P-Maluje asfalt.',
        practicalExamplePl:
          'Wjeżdżasz na nieznane rondo w mieście WORD: już 50 m przed nim skanujesz niebieską tablicę E-1, pasy na F-10, znaki C-12 + A-7 na słupku oraz linie P-13 i strzałki P-8 na asfalcie. Jesteś gotowy na Blok II!',
        visualDiagramId: 'road_hierarchy_pyramid',
        comparisonRows: <OskSlideComparisonRow>[
          OskSlideComparisonRow(
            leftLabelPl: 'Czytasz znaki w hierarchii: Policjant → Światła → Pionowe+T → Poziome (żółte > białe)',
            rightLabelPl: 'Jazda „na pamięć” lub patrzenie tylko na jeden znak bez tabliczki T: RYZYKO BŁĘDU',
            leftGood: true,
            rightGood: false,
          ),
          OskSlideComparisonRow(
            leftLabelPl: 'Blok I ukończony: gotowość na skrzyżowania, pierwszeństwo i manewry w Bloku II',
            rightLabelPl: 'Pominięcie powtórki znaków E/F/G/T/P przed testem: utrata punktów na detalach',
            leftGood: true,
            rightGood: false,
          ),
        ],
        inlineCheck: OskSlideInlineCheck(
          questionPl:
              'Wjeżdżasz na remontowane skrzyżowanie: sygnalizator S-1 świeci na zielono, ale na środku stoi policjant z podniesioną prawą ręką w górę. Na asfalcie są żółte linie i biała P-4. Kto lub co ma najwyższy priorytet?',
          optionsPl: <String>[
            'Sygnalizator S-1 z zielonym światłem.',
            'Policjant kierujący ruchem (podniesiona ręka oznacza nakaz zatrzymania przed skrzyżowaniem).',
            'Żółte znaki poziome tymczasowe.',
          ],
          correctOptionIndex: 1,
          explanationPl:
              'Hierarchia norm z art. 5 PoRD jest bezwzględna: 1. Kierujący ruchem (policjant) → 2. Sygnały świetlne → 3. Znaki drogowe → 4. Normy ogólne.',
        ),
        minimumReadSeconds: 30,
      ),
    ],
  );
}
