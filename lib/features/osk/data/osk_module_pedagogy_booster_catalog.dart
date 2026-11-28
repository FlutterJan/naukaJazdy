import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/services/osk_module_quiz_selector.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';

/// Pojedyncza pigułka liczbowo-zasadowa do błyskawicznego zapamiętania w module OSK.
@immutable
class OskQuickFactPill {
  final String labelPl;
  final String valuePl;

  const OskQuickFactPill({
    required this.labelPl,
    required this.valuePl,
  });
}

/// Interaktywny scenariusz decyzyjny „Zza kierownicy” łączący teorię z praktyką uliczną i WORD.
@immutable
class OskPracticalRoadScenario {
  final String id;
  final String titlePl;
  final String cockpitSituationPl;
  final String decisionPromptPl;
  final String amateurMistakePl;
  final List<String> proDriverStepsPl;
  final String whyItWorksPl;

  const OskPracticalRoadScenario({
    required this.id,
    required this.titlePl,
    required this.cockpitSituationPl,
    required this.decisionPromptPl,
    required this.amateurMistakePl,
    required this.proDriverStepsPl,
    required this.whyItWorksPl,
  });
}

/// Konfiguracja mostka z modułu wykładowego do interaktywnego symulatora 2D / trenera w aplikacji.
@immutable
class OskModuleInteractiveLabSpec {
  final String routePath;
  final String badgeLabelPl;
  final String titlePl;
  final String descriptionPl;
  final String ctaLabelPl;

  const OskModuleInteractiveLabSpec({
    required this.routePath,
    required this.badgeLabelPl,
    required this.titlePl,
    required this.descriptionPl,
    required this.ctaLabelPl,
  });
}

/// Kompletny pakiet dydaktyczny upraszczający naukę pojedynczego modułu OSK (01–22).
@immutable
class OskModulePedagogyPack {
  final int moduleNumber;
  final String simpleMentalModelPl;
  final List<OskQuickFactPill> quickFacts;
  final List<OskPracticalRoadScenario> practicalScenarios;
  final OskModuleInteractiveLabSpec interactiveLab;

  const OskModulePedagogyPack({
    required this.moduleNumber,
    required this.simpleMentalModelPl,
    required this.quickFacts,
    required this.practicalScenarios,
    required this.interactiveLab,
  });
}

/// Wynik dopasowania pytania egzaminacyjnego do konkretnego modułu i slajdu wykładu OSK.
@immutable
class OskMatchedLectureReference {
  final OskModule module;
  final int slideIndex;
  final OskLessonSlide slide;
  final OskModulePedagogyPack? pedagogyPack;

  const OskMatchedLectureReference({
    required this.module,
    required this.slideIndex,
    required this.slide,
    this.pedagogyPack,
  });
}

/// Katalog Dydaktyki Głębokiej OSK 3.0 dla wszystkich 22 modułów (M01–M22):
/// - prosty model myślowy („Zrozum moduł w 15 sekund bez żargonu prawniczego”),
/// - ściąga kluczowych liczb i reguł na 1 rzut oka,
/// - 44 interaktywne scenariusze praktyczne zza kierownicy (po 2 na każdy moduł),
/// - bezpośrednie mostki do interaktywnych symulatorów 2D oraz wyszukiwanie slajdu dla dowolnego pytania.
abstract final class OskModulePedagogyBoosterCatalog {
  static OskModulePedagogyPack? forModule(int moduleNumber) =>
      _packsByModule[moduleNumber];

  /// Znajduje najlepszy moduł i dokładny slajd wykładu OSK dla dowolnego pytania WORD (1..3549).
  static OskMatchedLectureReference? findBestSlideForQuestion(
    QuestionModel question, {
    int? preferredThematicCategoryIndex,
    QuestionSignLinkerService? signLinkerService,
    List<OskModule>? modulesOverride,
  }) {
    final List<OskModule> modules =
        modulesOverride ?? OskCourseCurriculumCatalog.allModules;
    if (modules.isEmpty) return null;

    final QuestionSignLinkerService linker =
        signLinkerService ?? QuestionSignLinkerService.instance;
    final Set<String> qSigns = linker
        .findRelatedSignsForQuestion(question)
        .map((s) => s.code.trim().toUpperCase())
        .toSet();
    final String corpus =
        '${question.getQuestion('pl')} ${question.explanationPl} ${question.getAnswers('pl').join(' ')}'
            .toLowerCase();

    OskModule bestModule = modules.first;
    int bestModuleScore = -1;

    for (final OskModule module in modules) {
      if (module.slides.isEmpty) continue;
      int score = 0;

      if (preferredThematicCategoryIndex != null &&
          module.relatedThematicCategoryIndices
              .contains(preferredThematicCategoryIndex)) {
        score += 18;
      }

      for (final String code in module.relatedSignCodes) {
        if (qSigns.contains(code)) {
          score += 14;
        }
      }

      for (final String kw in module.topicKeywordsPl) {
        final String clean = kw.trim().toLowerCase();
        if (clean.isNotEmpty && corpus.contains(clean)) {
          score += 6;
        }
      }

      if (score > bestModuleScore) {
        bestModuleScore = score;
        bestModule = module;
      }
    }

    final int bestSlideIdx = OskModuleQuizSelector.findBestMatchingSlideIndex(
      module: bestModule,
      question: question,
      signLinkerService: linker,
    );
    final int safeIdx =
        bestSlideIdx.clamp(0, bestModule.slides.length - 1);

    return OskMatchedLectureReference(
      module: bestModule,
      slideIndex: safeIdx,
      slide: bestModule.slides[safeIdx],
      pedagogyPack: forModule(bestModule.moduleNumber),
    );
  }

  /// Generuje podpowiedź sokratejską (naprowadzającą na tok myślenia bez zdradzania odpowiedzi Tak/Nie/A/B/C).
  static List<String> buildSocraticThinkingSteps(
    QuestionModel question, {
    QuestionSignLinkerService? signLinkerService,
  }) {
    final String qText = question.getQuestion('pl');
    final String lower = qText.toLowerCase();
    final QuestionSignLinkerService linker =
        signLinkerService ?? QuestionSignLinkerService.instance;
    final signs = linker.findRelatedSignsForQuestion(question);

    final List<String> steps = <String>[];

    // Krok 1: Hierarchia i znaki
    if (lower.contains('policjant') || lower.contains('kierując')) {
      if (lower.contains('ruchem')) {
        steps.add(
          '1. Sprawdź Szczebel 1 hierarchii (art. 5 PoRD): postawa kierującego ruchem unieważnia sygnalizację świetlną oraz znaki pierwszeństwa.',
        );
      }
    }
    if (steps.isEmpty && signs.isNotEmpty) {
      final String codes = signs.take(3).map((s) => s.code).join(', ');
      steps.add(
        '1. Zidentyfikuj znaki w kadrze ($codes) i sprawdź, czy nie działa nad nimi sygnalizacja świetlna (Szczebel 2 > Szczebel 3).',
      );
    } else if (steps.isEmpty) {
      steps.add(
        '1. Ustal reżim drogi w kadrze: czy jesteś w strefie D-40 (20 km/h), obszarze zabudowanym D-42 (50 km/h), czy poza nim, oraz kto z kim przecina tor jazdy.',
      );
    }

    // Krok 2: Analiza operatora logicznego pytania WORD
    if (lower.contains('masz obowiązek') || lower.contains('jesteś obowiązany')) {
      steps.add(
        '2. Uwaga na słowa „masz obowiązek”: w testach WORD oznacza to nakaz bezwzględny wynikający z przepisu, a nie tylko dobrowolną uprzejmość.',
      );
    } else if (lower.contains('zabrania się') || lower.contains('nie wolno')) {
      steps.add(
        '2. Uwaga na przeczenie w pytaniu („czy zabrania się / czy nie wolno”): przeczytaj końcówkę zdania dwa razy, by nie pomylić TAK z NIE.',
      );
    } else if (lower.contains('zawsze') || lower.contains('w każdym przypadku') || lower.contains('w każdej sytuacji')) {
      steps.add(
        '2. Czujność na kwantyfikator „zawsze / w każdej sytuacji”: w PoRD niemal każda reguła ma ściśle określony wyjątek (np. warunki ruchu, tramwaj, tabliczka T).',
      );
    } else {
      steps.add(
        '2. Rozdziel „mam prawo” (dozwolone, o ile jest bezpiecznie) od „mam pierwszeństwo” — pamiętaj o zasadzie ograniczonego zaufania (art. 4 PoRD).',
      );
    }

    // Krok 3: Wskazówka z dopasowanego slajdu wykładu (bez ujawniania Tak/Nie)
    final OskMatchedLectureReference? matched = findBestSlideForQuestion(
      question,
      signLinkerService: linker,
    );
    if (matched != null && (matched.slide.mnemonicTipPl ?? '').trim().isNotEmpty) {
      steps.add('3. Skrót pamięciowy z wykładu: ${matched.slide.mnemonicTipPl!.trim()}');
    }

    return steps;
  }

  static const Map<int, OskModulePedagogyPack> _packsByModule =
      <int, OskModulePedagogyPack>{
    1: OskModulePedagogyPack(
      moduleNumber: 1,
      simpleMentalModelPl:
          'Pomyśl o drodze jak o grze z 4 poziomami władzy: 1. Policjant bije wszystko, 2. Światła biją znaki (na zielonym NIE stajesz przed STOP!), 3. Znaki biją prawą rękę, 4. Prawa ręka działa na końcu. A skrzyżowanie tworzą tylko dwie drogi twarde (>20 m asfaltu/kostki) — wyjazd ze stacji, posesji czy polnej drogi to tylko włączanie się do ruchu!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Hierarchia Art. 5', valuePl: 'Policjant > Światła > Znaki > Prawa ręka'),
        OskQuickFactPill(labelPl: 'Droga twarda', valuePl: 'Utwardzenie > 20 m'),
        OskQuickFactPill(labelPl: 'Pieszy (wyjątki)', valuePl: 'Pchający rower/motor, UWR, dziecko <=10 l. z dorosłym'),
        OskQuickFactPill(labelPl: 'Wyjazd ze stacji/posesji', valuePl: 'NIE odwołuje zakazów!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm01_sc1',
          titlePl: 'Zielone światło S-1 a znak B-20 STOP na tym samym słupku',
          cockpitSituationPl:
              'Podjeżdżasz 40 km/h do skrzyżowania. Pali się zielone światło na sygnalizatorze S-1, a tuż pod nim wisi wielki ośmiokątny znak B-20 „STOP” i linia P-12.',
          decisionPromptPl: 'Hamujesz do zera przed znakiem STOP czy jedziesz płynnie?',
          amateurMistakePl:
              'Gwałtowne zatrzymanie przed znakiem STOP na zielonym świetle — stwarzasz ryzyko najechania na tył i otrzymujesz błąd na egzaminie WORD.',
          proDriverStepsPl: <String>[
            '1. Odczytujesz Szczebel 2 (zielone światło S-1), który unieważnia Szczebel 3 (znak B-20 STOP).',
            '2. Nie zatrzymujesz się przed linią P-12 (chyba że skręcasz i puszczasz pieszych/auta z przeciwka).',
            '3. Znak B-20 zadziała dopiero wtedy, gdy światła zgasną lub zaczną migać na żółto.',
          ],
          whyItWorksPl:
              'Znaki pierwszeństwa pod sygnalizatorami są „planem awaryjnym” na wypadek wyłączenia prądu.',
        ),
        OskPracticalRoadScenario(
          id: 'm01_sc2',
          titlePl: 'Znak 40 km/h (B-33) i wyjazd ze stacji paliw po prawej',
          cockpitSituationPl:
              'Mijasz znak ograniczenia prędkości B-33 „40”. Sto metrów dalej mijasz szeroki, wyasfaltowany wyjazd ze stacji benzynowej i parkingu marketu.',
          decisionPromptPl: 'Czy za wyjazdem ze stacji możesz przyspieszyć do 50 km/h?',
          amateurMistakePl:
              'Przyspieszenie do 50 km/h w przekonaniu, że asfaltowy wyjazd ze stacji był skrzyżowaniem odwołującym B-33.',
          proDriverStepsPl: <String>[
            '1. Rozpoznajesz wyjazd z obiektu przydrożnego — w świetle art. 2 pkt 10 PoRD to NIE jest skrzyżowanie.',
            '2. Utrzymujesz prędkość maksymalnie 40 km/h.',
            '3. Przyspieszasz dopiero za prawdziwym skrzyżowaniem dróg publicznych twardych lub znakiem B-34/B-42.',
          ],
          whyItWorksPl:
              'Gdyby każdy wjazd na posesję lub stację kasował ograniczenia, drogowcy musieliby stawiać znak B-33 co 30 metrów.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/intersection-lab',
        badgeLabelPl: 'Symulator 2D',
        titlePl: 'Laboratorium 30 Skrzyżowań WORD — sprawdź hierarchię w praktyce',
        descriptionPl:
            'Przećwicz klikalną kolejność przejazdu (1→2→3) ze światłami, znakami i ruchem równorzędnym.',
        ctaLabelPl: 'Otwórz Laboratorium Skrzyżowań 2D',
      ),
    ),
    2: OskModulePedagogyPack(
      moduleNumber: 2,
      simpleMentalModelPl:
          'Nie myl czterech białych/niebieskich tablic! Zielona tablica z nazwą wsi (E-17a) to tylko geografia — jedziesz dalej 90 km/h. Dopiero białe domki D-42 dają 50 km/h całą dobę. Niebieskie D-40 (strefa zamieszkania) to królestwo pieszego: 20 km/h i parkowanie tylko w wyznaczonych liniach. A wyjeżdżając z D-41, D-53 lub D-47 na ulicę — ZAWSZE włączasz się do ruchu i puszczasz wszystkich!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'D-42 Obszar zabudowany', valuePl: '50 km/h przez całą dobę (24/7)'),
        OskQuickFactPill(labelPl: 'D-40 Strefa zamieszkania', valuePl: '20 km/h • pieszy wszędzie • parking w liniach'),
        OskQuickFactPill(labelPl: 'E-17a (zielona nazwa)', valuePl: 'NIE zmienia limitu (nadal 90 km/h)'),
        OskQuickFactPill(labelPl: 'Wyjazd D-41 / D-53 / D-47', valuePl: 'Zawsze włączenie do ruchu!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm02_sc1',
          titlePl: 'Komenda egzaminatora w strefie zamieszkania D-40: „Proszę zaparkować”',
          cockpitSituationPl:
              'Wjeżdżasz na osiedle za niebieskim znakiem D-40. Egzaminator mówi: „Proszę zaparkować w najbliższym dozwolonym miejscu”. Krawężnik po prawej jest pusty, nie ma znaku zakazu B-36, ale nie ma też namalowanych linii P-18.',
          decisionPromptPl: 'Zatrzymujesz się na postój przy tym pustym krawężniku czy jedziesz dalej?',
          amateurMistakePl:
              'Zaparkowanie przy krawężniku („bo nie było zakazu B-36”) — natychmiastowy błąd na egzaminie WORD!',
          proDriverStepsPl: <String>[
            '1. Pilnujesz prędkości <= 20 km/h i wypatrujesz nieoznakowanych progów zwalniających.',
            '2. Ignorujesz nieoznakowany krawężnik — w D-40 postój wolno wykonać WYŁĄCZNIE na wyznaczonych stanowiskach.',
            '3. Dojeżdżasz do zatoki ze znakiem D-18 / liniami P-18 i tam wykonujesz manewr.',
          ],
          whyItWorksPl:
              'W strefie D-40 cała szerokość drogi należy do pieszych i bawiących się dzieci (<7 lat bez opieki), więc auta nie mogą zastawiać jezdni.',
        ),
        OskPracticalRoadScenario(
          id: 'm02_sc2',
          titlePl: 'Wyjazd z parkingu centrum handlowego (koniec strefy ruchu D-53)',
          cockpitSituationPl:
              'Wyjeżdżasz z galerii handlowej za znakiem D-53 na zwykłą ulicę. Przed Tobą nie stoi znak A-7, a z Twojej lewej strony nadjeżdża samochód.',
          decisionPromptPl: 'Jedziesz pierwszy (bo jesteś z jego prawej strony) czy go przepuszczasz?',
          amateurMistakePl:
              'Wyjechanie przed auto z lewej strony z myślą „nie ma A-7, więc działa prawa ręka” — wymuszenie pierwszeństwa!',
          proDriverStepsPl: <String>[
            '1. Widzisz D-53 (koniec strefy ruchu) — wiesz, że włączasz się do ruchu (art. 17 PoRD).',
            '2. Najpierw przepuszczasz pieszych na chodniku i rowerzystów na DDR.',
            '3. Ustępujesz pojazdom jadącym drogą publiczną zarówno z lewej, jak i z prawej strony.',
          ],
          whyItWorksPl:
              'Połączenie drogi wewnętrznej/strefy z drogą publiczną nie jest skrzyżowaniem, więc reguła prawej ręki tu nie istnieje.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/signs/quiz?mode=twin',
        badgeLabelPl: 'Pojedynek 8 s',
        titlePl: '25 Par Bliźniaczych Znaków (D-40 vs D-52, D-42 vs E-17a)',
        descriptionPl:
            'Utrwal różnice między mylonymi tablicami stref i miejscowości w szybkim pojedynku.',
        ctaLabelPl: 'Trenuj Bliźniacze Znaki',
      ),
    ),
    3: OskModulePedagogyPack(
      moduleNumber: 3,
      simpleMentalModelPl:
          'Trzy sygnalizatory to trzy zupełnie inne światy: S-1 (pełne koło) wpuszcza Cię na skrzyżowanie, ale przy skręcie w lewo musisz puścić jadących z przeciwka i pieszych. S-2 (czerwone + mała zielona strzałka) to ukryty znak STOP — koła muszą stanąć do 0 km/h i puszczasz każdego! S-3 (strzałka wewnątrz komory) daje 100% bezkolizyjności, ale NIE pozwala zawracać na strzałce wskazującej tylko w lewo.',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Policjant przód/tył', valuePl: 'ZAKAZ wjazdu (= czerwone)'),
        OskQuickFactPill(labelPl: 'Strzałka warunkowa S-2', valuePl: 'Pełny STOP 0 km/h przed P-14 + ustąp!'),
        OskQuickFactPill(labelPl: 'Kierunkowy S-3 w lewo', valuePl: 'Bezkolizyjny, ale ZAKAZ zawracania!'),
        OskQuickFactPill(labelPl: 'Czerwone + żółte razem', valuePl: 'Nadal ZAKAZ wjazdu (tylko przygotuj bieg)'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm03_sc1',
          titlePl: 'Puste skrzyżowanie o poranku i zielona strzałka S-2 w prawo',
          cockpitSituationPl:
              'Podjeżdżasz do sygnalizatora S-2: świeci się czerwone oraz zielona strzałka warunkowa w prawo. Widoczność idealna na 200 m — zero pieszych, zero aut.',
          decisionPromptPl: 'Przetaczasz się płynnie 5 km/h czy zatrzymujesz auto całkowicie do 0 km/h?',
          amateurMistakePl:
              'Powolne „przetoczenie się” na dwójce bez pełnego zatrzymania kół — egzaminator WORD natychmiast przerywa egzamin!',
          proDriverStepsPl: <String>[
            '1. Zatrzymujesz pojazd do pełnego 0 km/h PRZED linią zatrzymania P-14 (lub przed sygnalizatorem, gdy jej brak).',
            '2. Rozglądasz się: przejście dla pieszych/przejazd rowerowy po prawej + auta z lewej.',
            '3. Dopiero po upewnieniu się ruszasz z pierwszego biegu.',
          ],
          whyItWorksPl:
              'Sekundowe zatrzymanie wymusza pełne skupienie wzroku na przejściu dla pieszych i szybko jadących rowerzystach.',
        ),
        OskPracticalRoadScenario(
          id: 'm03_sc2',
          titlePl: 'Komenda egzaminatora „Proszę zawrócić” przed sygnalizatorem S-3',
          cockpitSituationPl:
              'Egzaminator mówi: „W najbliższym dozwolonym miejscu proszę zawrócić”. Dojeżdżasz lewym pasem do świateł i widzisz sygnalizator kierunkowy S-3 ze strzałką skierowaną wyłącznie w lewo (bez ogonka w dół).',
          decisionPromptPl: 'Zawracasz na tym skrzyżowaniu czy jedziesz w lewo i szukasz kolejnego miejsca?',
          amateurMistakePl:
              'Wykonanie zawracania na S-3 ze strzałką tylko w lewo — grozi kolizją z autami z prawej strony jadącymi na własnej zielonej strzałce S-2!',
          proDriverStepsPl: <String>[
            '1. Odczytujesz kształt strzałki na soczewce S-3: tylko w lewo = ZAKAZ zawracania.',
            '2. Wykonujesz na tym skrzyżowaniu czysty skręt w lewo (nie zawracasz!).',
            '3. Zawracasz dopiero na następnym skrzyżowaniu z sygnalizatorem ogólnym S-1 (bez B-23) lub S-3 ze strzałką w lewo i w dół.',
          ],
          whyItWorksPl:
              'Gdy Ty masz S-3 w lewo, kierowcy z ulicy po Twojej lewej stronie często dostają strzałkę warunkową S-2 w prawo — Twoje zawracanie przecięłoby ich tor!',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/intersections-broken-priority',
        badgeLabelPl: 'Symulator 2D',
        titlePl: 'Symulator Sygnalizacji i Pierwszeństwa na Skrzyżowaniach',
        descriptionPl:
            'Przetestuj warianty ze światłami, znakami D-1/A-7/B-20 i regułą prawej ręki.',
        ctaLabelPl: 'Uruchom Symulator 2D',
      ),
    ),
    4: OskModulePedagogyPack(
      moduleNumber: 4,
      simpleMentalModelPl:
          'Żółte trójkąty ostrzegawcze (A) nie stawiają się w samym miejscu zagrożenia, lecz WCZEŚNIEJ, żebyś zdążył zdjąć nogę z gazu: na drogach wolnych (<=60 km/h, np. w mieście) stoją do 100 m przed zagrożeniem, a na szybkich (>60 km/h poza miastem) 150–300 m wcześniej. Tabliczka T-1 mówi „za ile metrów zacznie się zagrożenie”, a T-2 ze strzałkami po bokach mówi „przez ile metrów/kilometrów będzie trwało”!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Odległość A (limit <=60)', valuePl: 'Do 100 m przed miejscem'),
        OskQuickFactPill(labelPl: 'Odległość A (limit >60)', valuePl: '150 – 300 m przed miejscem'),
        OskQuickFactPill(labelPl: 'T-1 vs T-2 (strzałki ↑↑)', valuePl: 'T-1 = za ile • T-2 = długość odcinka'),
        OskQuickFactPill(labelPl: 'A-6a..e vs A-5', valuePl: 'A-6 = masz pierwszeństwo! • A-5 = prawa ręka'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm04_sc1',
          titlePl: 'Znak A-3 „niebezpieczne zakręty” poza miastem i chęć wyprzedzenia',
          cockpitSituationPl:
              'Jedziesz 80 km/h poza miastem za wolniejszym autem. Mijasz żółty trójkąt A-3 (dwa zakręty) z tabliczką T-5 „droga kręta”. Pas z przeciwka na pierwszym odcinku wygląda na pusty.',
          decisionPromptPl: 'Czy wolno Ci teraz wyprzedzić samochód jadący przed Tobą?',
          amateurMistakePl:
              'Rozpoczęcie wyprzedzania na zakręcie oznaczonym znakiem ostrzegawczym A-1..A-4 na jezdni dwukierunkowej bez wyznaczonych pasów.',
          proDriverStepsPl: <String>[
            '1. Widzisz znak ostrzegawczy zakrętu (A-1..A-4) poza miastem — znak stoi 150–300 m przed pierwszym łukiem.',
            '2. Rezygnujesz z wyprzedzania (art. 24 ust. 7 pkt 2 zakazuje wyprzedzania na zakrętach oznaczonych znakami ostrzegawczymi!).',
            '3. Redukujesz prędkość PRZED wejściem w zakręt, a nie w połowie łuku.',
          ],
          whyItWorksPl:
              'Na zakręcie oznaczonym A-1..A-4 pole widzenia jest za krótkie na bezpieczne wyprzedzanie z prędkością różnicową.',
        ),
        OskPracticalRoadScenario(
          id: 'm04_sc2',
          titlePl: 'Różnica A-6d (wlot drogi jednokierunkowej) vs A-5 (równorzędne)',
          cockpitSituationPl:
              'W lesie podmiejskim mijasz żółty trójkąt A-5 z czarnym symbolem X (bez grubej linii!). Chwilę później z prawej strony z asfaltowej ulicy wysuwa się dostawczak.',
          decisionPromptPl: 'Masz pierwszeństwo czy musisz zahamować i ustąpić dostawczakowi z prawej?',
          amateurMistakePl:
              'Pomylenie znaku A-5 („skrzyżowanie dróg równorzędnych”) ze znakiem A-6a („skrzyżowanie z drogą podporządkowaną”).',
          proDriverStepsPl: <String>[
            '1. Patrzysz na grubość kresek w trójkącie: równe kreski X (A-5) = BRAK drogi z pierwszeństwem!',
            '2. Zdejmujesz nogę z gazu i przygotowujesz hamulec.',
            '3. Ustępujesz pierwszeństwa dostawczakowi nadjeżdżającemu z prawej strony.',
          ],
          whyItWorksPl:
              'Tylko gruba czarna kreska (A-6a..e lub D-1) daje pierwszeństwo — równy krzyżyk A-5 ostrzega, że pierwszeństwo ma prawa strona.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/signs/quiz',
        badgeLabelPl: 'Trener Znaków',
        titlePl: 'Quiz Rozpoznawania Znaków Ostrzegawczych i Tabliczek T',
        descriptionPl:
            'Sprawdź błyskawiczne odróżnianie A-1..A-34, A-5 vs A-6a oraz T-1 vs T-2.',
        ctaLabelPl: 'Uruchom Quiz Znaków',
      ),
    ),
    5: OskModulePedagogyPack(
      moduleNumber: 5,
      simpleMentalModelPl:
          'Okrągłe znaki z czerwoną obwódką (B) działają chirurgicznie — zakazują DOKŁADNIE tego, co jest na tarczy, ani grama więcej! B-1 (pusta biała tarcza) zamyka drogę z obu stron, B-2 (czerwona z białym paskiem) tylko od Twojej strony (za nim autami jadą na Ciebie z przeciwka!). Znak B-21 (zakaz w lewo) pozwala zawrócić? NIE — B-21 zabrania I skrętu w lewo, I zawracania! A znak B-25 (czerwone auto obok czarnego) pozwala wyprzedzić motocykl jednośladowy i rower!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'B-1 vs B-2', valuePl: 'B-1 = zakaz ruchu • B-2 = zakaz wjazdu (jednokierunkowa)'),
        OskQuickFactPill(labelPl: 'B-21 vs B-23', valuePl: 'B-21 zakazuje w lewo I zawracania! • B-23 pozwala skręcić w lewo'),
        OskQuickFactPill(labelPl: 'B-25 Zakaz wyprzedzania', valuePl: 'Wolno wyprzedzić rower i motocykl jednośladowy!'),
        OskQuickFactPill(labelPl: 'B-5 / B-18 (masa)', valuePl: 'Liczy się DMC z dowodu, a w B-18 rzeczywista masa!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm05_sc1',
          titlePl: 'Znak B-25 „zakaz wyprzedzania” a powolny motocyklista przed Tobą',
          cockpitSituationPl:
              'Jedziesz za znakiem B-25. Przed Tobą jedzie pojedynczy motocykl jednośladowy z prędkością 45 km/h, linia na środku jezdni jest przerywana (P-1), a z przeciwka pusto.',
          decisionPromptPl: 'Czy za znakiem B-25 wolno Ci wyprzedzić ten motocykl?',
          amateurMistakePl:
              'Wleczenie się kilometrami za motocyklem albo zaznaczenie „NIE” w teście WORD z przekonania, że B-25 zakazuje wyprzedzania wszystkich pojazdów silnikowych.',
          proDriverStepsPl: <String>[
            '1. Przypominasz sobie definicję § 23 ZSD: B-25 zabrania wyprzedzania wyłącznie pojazdów silnikowych WIELOŚLADOWYCH.',
            '2. Upewniasz się, że motocykl jest jednośladowy (bez bocznego wózka) i nie ma linii ciągłej P-4 ani przejścia/skrzyżowania.',
            '3. Z zachowaniem minimum 1 m odstępu bocznego i lewym kierunkowskazem bezpiecznie wyprzedzasz motocykl.',
          ],
          whyItWorksPl:
              'Jednoślad jest wąski, więc wyprzedzenie go na prostym odcinku nie wymaga tak długiego przebywania na przeciwnym pasie jak wyprzedzanie samochodu.',
        ),
        OskPracticalRoadScenario(
          id: 'm05_sc2',
          titlePl: 'Znak B-21 „zakaz skręcania w lewo” a polecenie zawrócenia',
          cockpitSituationPl:
              'Zbliżasz się do skrzyżowania z lewego pasa, ale przy wlocie widzisz znak B-21 (przekreślona strzałka w lewo). Chcesz zawrócić.',
          decisionPromptPl: 'Czy znak B-21 pozwala Ci zawrócić na tym skrzyżowaniu?',
          amateurMistakePl:
              'Zawrócenie na skrzyżowaniu ze znakiem B-21 z myślą „przecież nie skręcam w lewo, tylko zawracam”.',
          proDriverStepsPl: <String>[
            '1. Zapamiętujesz regułę jednostronną: B-21 (zakaz w lewo) zabrania ZARÓWNO skręcania w lewo, JAK I zawracania!',
            '2. Jedziesz prosto lub w prawo zgodnie z dozwolonym kierunkiem pasa.',
            '3. Odwrotnie działa B-23 (zakaz zawracania): tam nie wolno zawrócić, ale WOLNO skręcić w lewo!',
          ],
          whyItWorksPl:
              'Zawracanie zawiera w sobie fazę skrętu w lewo przez oś jezdni — skoro skręt w lewo jest tam niebezpieczny (B-21), zawracanie tym bardziej.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/signs/quiz?mode=twin',
        badgeLabelPl: 'Pojedynek 8 s',
        titlePl: 'Pojedynek Bliźniaczych Zakazów: B-1 vs B-2, B-21 vs B-23, B-25 vs B-26',
        descriptionPl:
            'Wytrenuj bezbłędny odruch odróżniania najbardziej podchwytliwych znaków zakazu WORD.',
        ctaLabelPl: 'Uruchom Pojedynek Znaków',
      ),
    ),
    6: OskModulePedagogyPack(
      moduleNumber: 6,
      simpleMentalModelPl:
          'Jedna ukośna kreska (B-35) pozwala stanąć do 1 minuty (np. wysadzić pasażera), a skrzyżowany X (B-36) przekreśla nawet 5-sekundowe zatrzymanie! Oba znaki dotyczą CAŁEJ strony drogi (jezdni ORAZ chodnika!), chyba że pod spodem wisi tabliczka. A kiedy zakaz B-33/B-25/B-36 znika? Kasuje go najbliższe prawdziwe skrzyżowanie — CHYBA ŻE prędkość była na kwadratowej tablicy strefy B-43 („STREFA 30”): strefę kasuje wyłącznie koniec strefy B-44!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'B-35 (1 kreska /)', valuePl: 'Zakaz postoju > 1 min (zatrzymanie <=1 min OK)'),
        OskQuickFactPill(labelPl: 'B-36 (dwie kreski X)', valuePl: 'Zakaz zatrzymywania nawet na 1 sekundę!'),
        OskQuickFactPill(labelPl: 'B-33 vs Strefa B-43', valuePl: 'B-33 kasuje skrzyżowanie • B-43 TYLKO znak B-44!'),
        OskQuickFactPill(labelPl: 'Strzałki T-25a / b / c', valuePl: '↑ początek • ↕ kontynuacja • ↓ odwołanie zakazu'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm06_sc1',
          titlePl: 'Strefa ograniczonej prędkości B-43 „30” i pierwsze skrzyżowanie',
          cockpitSituationPl:
              'Wjeżdżasz w dzielnicę śródmiejską za kwadratową tablicą B-43 „STREFA 30”. Po 150 metrach przejeżdżasz na wprost przez zwykłe skrzyżowanie równorzędne bez żadnych nowych znaków.',
          decisionPromptPl: 'Za tym skrzyżowaniem jedziesz dalej max 30 km/h czy przyspieszasz do 50 km/h?',
          amateurMistakePl:
              'Przyspieszenie do 50 km/h za skrzyżowaniem — pewny negatywny wynik egzaminu praktycznego WORD!',
          proDriverStepsPl: <String>[
            '1. Odróżniasz okrągły znak B-33 od kwadratowego znaku strefowego B-43.',
            '2. Skrzyżowanie wewnątrz strefy B-43 NIE odwołuje ograniczenia prędkości!',
            '3. Trzymasz maksymalnie 30 km/h aż do przekreślonej tablicy B-44 „koniec strefy”.',
          ],
          whyItWorksPl:
              'Znaki strefowe (B-43, B-39, D-40) wymyślono właśnie po to, by nie stawiać zakazów na każdym skrzyżowaniu osiedla.',
        ),
        OskPracticalRoadScenario(
          id: 'm06_sc2',
          titlePl: 'Wysadzenie pasażera za znakiem B-35 vs za znakiem B-36',
          cockpitSituationPl:
              'Znajomy prosi: „Wysadź mnie tu przy aptece na 15 sekund”. Przy krawężniku stoi niebieska tarcza z czerwoną obwódką i JEDNĄ ukośną kreską (B-35, bez tabliczek).',
          decisionPromptPl: 'Możesz zatrzymać się na 15 sekund za B-35, by wysadzić pasażera?',
          amateurMistakePl:
              'Pomylenie B-35 z B-36 (albo odwrotnie: zatrzymanie na 15 sekund za znakiem B-36 z krzyżykiem X!).',
          proDriverStepsPl: <String>[
            '1. Jedna kreska (B-35) = zakaz POSTOJU powyżej 1 minuty.',
            '2. Zatrzymanie na 15 sekund w celu wysadzenia pasażera mieści się poniżej 1 minuty — jest w 100% legalne (o ile nie łamiesz art. 49, np. 10 m od pasów!).',
            '3. Gdyby stał tam znak B-36 (dwie skrzyżowane kreski X), nie wolno stanąć nawet na ułamek sekundy.',
          ],
          whyItWorksPl:
              'Wizualny klucz: 1 kreska = 1 minuta luzu na wysadzenie pasażera; X = zero zatrzymania.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/signs/quiz?mode=twin',
        badgeLabelPl: 'Trening Różnic',
        titlePl: 'Pojedynek B-35 vs B-36, B-33 vs B-43 oraz T-25a/b/c',
        descriptionPl:
            'Przećwicz błyskawiczne rozpoznawanie znaków postoju, stref i tabliczek odwołujących.',
        ctaLabelPl: 'Trenuj Bliźniacze Znaki',
      ),
    ),
    7: OskModulePedagogyPack(
      moduleNumber: 7,
      simpleMentalModelPl:
          'Niebieskie koła (C) mówią „MUSISZ pojechać dokładnie tam, gdzie wskazuje biała strzałka”. Ale uważaj na parę C-1..C-4 vs C-5..C-10: znaki C-1..C-4 regulują KIERUNEK jazdy na skrzyżowaniu, a C-9/C-10 mówią tylko, z której strony ominąć wysepkę (azyl)! Na znaku C-13/C-16 (rower + pieszy) KRESKA PIONOWA dzieli chodnik na dwa osobne pasy, a KRESKA POZIOMA oznacza wspólną drogę, gdzie pieszy ma pierwszeństwo!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'C-13/16 kreska PIONOWA (|)', valuePl: 'Oddzielne strony dla roweru i pieszego'),
        OskQuickFactPill(labelPl: 'C-13/16 kreska POZIOMA (—)', valuePl: 'Wspólny ruch — pieszy ma pierwszeństwo!'),
        OskQuickFactPill(labelPl: 'D-3 Jednokierunkowa', valuePl: 'Lewoskręt wykonujesz od LEWEJ krawędzi!'),
        OskQuickFactPill(labelPl: 'C-12 (samo, bez A-7!)', valuePl: 'Rondo równorzędne — wjeżdżający z prawej ma pierwszeństwo!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm07_sc1',
          titlePl: 'Skręt w lewo z ulicy jednokierunkowej (D-3) na egzaminie WORD',
          cockpitSituationPl:
              'Wjeżdżasz za kwadratowym niebieskim znakiem D-3 na ulicę jednokierunkową. Za 80 metrów egzaminator mówi: „Na skrzyżowaniu proszę skręcić w lewo”.',
          decisionPromptPl: 'Do której krawędzi jezdni zbliżasz się przed wykonaniem skrętu w lewo?',
          amateurMistakePl:
              'Skręcenie w lewo ze środka lub z prawej części jezdni jednokierunkowej (jak na ulicy dwukierunkowej!) — jeden z najczęstszych błędów oblewających w WORD!',
          proDriverStepsPl: <String>[
            '1. Zapamiętujesz znak D-3 mijany na początku ulicy (brak aut jadących z naprzeciwka, o ile nie ma kontrapasa rowerowego T-22!).',
            '2. Włączasz lewy kierunkowskaz, sprawdzasz lewe lusterko + martwe pole i zjeżdżasz maksymalnie blisko LEWEJ krawędzi jezdni.',
            '3. Z lewej krawędzi wykonujesz skręt w lewo (i pamiętasz, że na D-3 NIE WOLNO zawracać!).',
          ],
          whyItWorksPl:
              'Na jezdni jednokierunkowej lewa krawędź nie koliduje z ruchem z naprzeciwka — ustawienie przy prawej zablokowałoby całą ulicę i zajechało drogę jadącym prawidłowo lewą stroną.',
        ),
        OskPracticalRoadScenario(
          id: 'm07_sc2',
          titlePl: 'Znak C-2 „nakaz jazdy w prawo za znakiem” przed skrzyżowaniem',
          cockpitSituationPl:
              'Dojeżdżasz do skrzyżowania. Bezpośrednio przed wlotem stoi okrągły niebieski znak C-2 ze strzałką zagiętą w prawo. Sygnalizacji brak.',
          decisionPromptPl: 'Gdzie dokładnie skręcasz i czy włączasz prawy kierunkowskaz?',
          amateurMistakePl:
              'Brak kierunkowskazu („bo przecież nakaz wymusza jedyny kierunek”) albo skręcenie jeszcze przed znakiem w bramę posesji.',
          proDriverStepsPl: <String>[
            '1. „Za znakiem” (C-2) oznacza skręt na najbliższym skrzyżowaniu znajdującym się za tarczą znaku.',
            '2. Obowiązkowo włączasz PRAWY kierunkowskaz — zmiana kierunku jazdy zawsze wymaga sygnalizowania (art. 22 ust. 5 PoRD).',
            '3. Przed wejściem w zakręt przepuszczasz pieszych na przejściu i rowerzystów na przejeździe drogi poprzecznej.',
          ],
          whyItWorksPl:
              'Pieszy stojący za skrzyżowaniem nie widzi tarczy Twojego znaku C-2 — widzi wyłącznie Twój migający kierunkowskaz!',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/signs/quiz?mode=twin',
        badgeLabelPl: 'Pojedynek 8 s',
        titlePl: 'Pojedynek Nakazu vs Informacji (C-5 vs D-3, C-1 vs C-2, C-9 vs C-10)',
        descriptionPl:
            'Odróżnij w ułamku sekundy okrągłe znaki nakazu C od kwadratowych D-3.',
        ctaLabelPl: 'Ćwicz C-5 vs D-3',
      ),
    ),
    8: OskModulePedagogyPack(
      moduleNumber: 8,
      simpleMentalModelPl:
          'Kolor tła drogowskazu od razu zdradza typ drogi: NIEBIESKI = autostrada, ZIELONY = droga ekspresowa lub międzynarodowa/krajowa poza autostradą, ŻÓŁTY = objazd lub tymczasowa organizacja ruchu przy remoncie! A na asfalcie obowiązuje złota hierarchia kolorów: ŻÓŁTE linie tymczasowe ZAWSZE unieważniają BIAŁE linie stałe! Linia podwójna ciągła P-4 to wirtualny betonowy mur — nie wolno jej nawet najechać kołem.',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Żółte vs Białe linie P', valuePl: 'ŻÓŁTE tymczasowe ważniejsze od białych!'),
        OskQuickFactPill(labelPl: 'Linia P-4 i powierzchnia P-21', valuePl: 'Zakaz przekraczania I NAJEŻDŻANIA!'),
        OskQuickFactPill(labelPl: 'Linia P-12 vs P-13 vs P-14', valuePl: 'P-12 prostokąty=STOP • P-13 trójkąty=A-7 • P-14=światła'),
        OskQuickFactPill(labelPl: 'T-6a vs T-6c', valuePl: 'Gruba kreska = pierwszeństwo • Cienka = podporządkowana'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm08_sc1',
          titlePl: 'Roboty drogowe: biała linia ciągła P-4 przekreślona żółtą linią kierującą',
          cockpitSituationPl:
              'Wjeżdżasz w odcinek przebudowy ulicy. Biała podwójna linia ciągła P-4 prowadzi wprost na betonowe zapory, natomiast po skosie przez nią wymalowano wyraźne ŻÓŁTE linie prowadzące na lewą część jezdni.',
          decisionPromptPl: 'Trzymasz się białych linii czy jedziesz dokładnie w korytarzu żółtych linii?',
          amateurMistakePl:
              'Wahanie lub trzymanie się białych linii P-4 w obawie przed ich najechaniem.',
          proDriverStepsPl: <String>[
            '1. Stosujesz § 85 ust. 4 ZSD: tymczasowe oznakowanie poziome barwy ŻÓŁTEJ unieważnia stałe oznakowanie białe.',
            '2. Prowadzisz auto płynnie w pasie wyznaczonym żółtymi liniami, legalnie przecinając starą białą linię P-4.',
            '3. Zwracasz uwagę na żółte tablice objazdowe F-8/F-9 i niższy limit prędkości na odcinku robót.',
          ],
          whyItWorksPl:
              'Zdzieranie białej farby na czas kilkutygodniowego remontu niszczyłoby asfalt — dlatego żółty kolor ma ustawowy priorytet.',
        ),
        OskPracticalRoadScenario(
          id: 'm08_sc2',
          titlePl: 'Rowerzysta przed Tobą, a na środku jezdni podwójna ciągła P-4',
          cockpitSituationPl:
              'Jedziesz wąską ulicą (pas ma 3,0 m szerokości). Przed Tobą jedzie rowerzysta (szerokość 0,7 m), a Twoje auto z lusterkami ma 2,0 m. Po lewej stronie wymalowano podwójną linię ciągłą P-4.',
          decisionPromptPl: 'Wyprzedzasz rowerzystę najeżdżając lekko na P-4 czy jedziesz za nim do linii przerywanej?',
          amateurMistakePl:
              'Najechanie lewymi kołami na podwójną ciągłą P-4 albo przeciśnięcie się obok rowerzysty w odstępie 30 cm (< 1 m)!',
          proDriverStepsPl: <String>[
            '1. Szybki rachunek w głowie: 0,7 m (rower) + min. 1,0 m (obowiązkowy odstęp!) + 2,0 m (auto) = 3,7 m > 3,0 m szerokości pasa.',
            '2. Ponieważ znak P-4 bezwzględnie zabrania przekraczania i NAJEŻDŻANIA linii, nie mieścisz się w pasie.',
            '3. Redukujesz prędkość i spokojnie jedziesz za rowerzystą przez kilkadziesiąt metrów aż do końca linii P-4.',
          ],
          whyItWorksPl:
              'Legalne wyprzedzenie rowerzysty przy P-4 jest możliwe wyłącznie na bardzo szerokim pasie (>= ~3,8 m), gdzie zachowasz >= 1 m odstępu bez dotknięcia P-4.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/signs/quiz',
        badgeLabelPl: 'Trening Oznakowania',
        titlePl: 'Trener Znaków Poziomych P-1..P-25, Tabliczek T i Słupków G',
        descriptionPl:
            'Sprawdź znajomość linii zatrzymania P-12/P-13/P-14, powierzchni wyłączonych P-21 i tablic E/F.',
        ctaLabelPl: 'Sprawdź Znaki Poziome i T',
      ),
    ),
    9: OskModulePedagogyPack(
      moduleNumber: 9,
      simpleMentalModelPl:
          'Na skrzyżowaniu bez świateł i bez znaków pierwszeństwa (równorzędnym) działają tylko 3 żelazne reguły: 1) Ustąp każdemu nadjeżdżającemu z Twojej PRAWEJ strony, 2) Skręcając w LEWO, ustąp dodatkowo temu z naprzeciwka (jadącemu prosto lub w prawo) oraz pieszym/rowerom na drodze poprzecznej, 3) TRAMWAJ na skrzyżowaniu równorzędnym ma ZAWSZE pierwszeństwo przed autami — niezależnie z której strony nadjeżdża i czy skręca!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Równorzędne (lub A-5)', valuePl: 'Wolna prawa strona jedzie pierwsza!'),
        OskQuickFactPill(labelPl: 'Tramwaj na równorzędnym', valuePl: 'ZAWSZE ma pierwszeństwo (nawet z lewej i skręcając!)'),
        OskQuickFactPill(labelPl: 'Skręt w lewo', valuePl: 'Ustąp z przeciwka (prosto/w prawo) + pieszym/rowerom'),
        OskQuickFactPill(labelPl: 'Brak miejsca za skrzyżowaniem', valuePl: 'ZAKAZ wjazdu nawet gdy masz pierwszeństwo (art. 25 ust. 4)!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm09_sc1',
          titlePl: 'Tramwaj nadjeżdżający z LEWEJ strony na skrzyżowaniu równorzędnym',
          cockpitSituationPl:
              'Zbliżasz się do skrzyżowania bez sygnalizacji i bez znaków D-1/A-7 (stoi tylko ostrzegawczy A-5). Ty jedziesz prosto, a z Twojej LEWEJ strony nadjeżdża tramwaj z włączonym prawym lub lewym kierunkowskazem.',
          decisionPromptPl: 'Jedziesz pierwszy (bo jesteś z prawej strony tramwaju) czy ustępujesz tramwajowi?',
          amateurMistakePl:
              'Zastosowanie zasady prawej ręki wobec tramwaju na skrzyżowaniu równorzędnym — błąd za 3 pkt w WORD!',
          proDriverStepsPl: <String>[
            '1. Sprawdzasz brak świateł i brak znaków pierwszeństwa -> skrzyżowanie równorzędne.',
            '2. Stosujesz art. 25 ust. 2 PoRD: pojazd szynowy ma pierwszeństwo w stosunku do innych pojazdów bez względu na to, z której strony nadjeżdża.',
            '3. Zatrzymujesz się i przepuszczasz tramwaj (wyjątkiem byłby jedynie tramwaj wyjeżdżający z pętli lub zajezdni — włączający się do ruchu).',
          ],
          whyItWorksPl:
              'Na małych nieoznakowanych skrzyżowaniach kilkudziesięciotonowy tramwaj nie ma szans wyhamować tak szybko jak auto osobowe.',
        ),
        OskPracticalRoadScenario(
          id: 'm09_sc2',
          titlePl: 'Trzy pojazdy na skrzyżowaniu równorzędnym — kto rozwiązuje węzeł?',
          cockpitSituationPl:
              'Podjeżdżasz na równorzędne skrzyżowanie typu „T” lub „+” i zamierzasz jechać prosto. Z Twojej prawej strony stoi auto A, a z lewej auto B. Auto A ma z kolei po swojej prawej stronie czystą drogę (nikogo tam nie ma).',
          decisionPromptPl: 'Jak w 2 sekundy ustalić kolejność 1 → 2 → 3?',
          amateurMistakePl:
              'Zgadywanie kolejności na czuja zamiast znalezienia pojazdu z „wolną prawą stroną”.',
          proDriverStepsPl: <String>[
            '1. Szukasz kierowcy, który po SWOJEJ PRAWEJ RĘCE nie ma nikogo — to Auto A (jedzie jako 1.).',
            '2. Gdy Auto A odjedzie, Twoja prawa strona staje się pusta — Ty jedziesz jako 2.',
            '3. Auto B (które miało Ciebie po swojej prawej ręce) zamyka stawkę i jedzie jako 3.',
          ],
          whyItWorksPl:
              'Metoda „kto ma pustą prawą rękę?” rozwiązuje 99% zadań egzaminacyjnych w mniej niż 3 sekundy.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/intersection-lab',
        badgeLabelPl: '30 Skrzyżowań 2D',
        titlePl: 'Laboratorium Skrzyżowań — Poziomy 1 i 2 (Równorzędne i Tramwaje)',
        descriptionPl:
            'Klikaj auta w prawidłowej kolejności przejazdu i zobacz animację torów jazdy.',
        ctaLabelPl: 'Trenuj Skrzyżowania Równorzędne',
      ),
    ),
    10: OskModulePedagogyPack(
      moduleNumber: 10,
      simpleMentalModelPl:
          'Łamane pierwszeństwo (D-1 + tabliczka T-6a) rozwiązujesz zawsze w DWÓCH krokach: Krok 1 — podziel wszystkich na dwie ligi: Liga Główna (na grubej czarnej linii) jedzie przed Ligą Podporządkowaną (na cienkich liniach). Krok 2 — jeśli DWA auta są w tej samej lidze (oba na grubej albo oba na cienkiej), rozstrzyga między nimi zwykła ZASADA PRAWEJ RĘKI! A na rondzie? Znak C-12 + A-7 = ustąp tym na rondzie, ale zjeżdżając z ronda ZAWSZE włącz prawy kierunkowskaz!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Łamane T-6a / T-6c', valuePl: '1. Gruba linia > Cienka • 2. W tej samej lidze: prawa ręka!'),
        OskQuickFactPill(labelPl: 'Gdzie stajesz na B-20 STOP?', valuePl: 'Przed P-12 (a gdy brak P-12 — w miejscu widoczności!)'),
        OskQuickFactPill(labelPl: 'Rondo C-12 + A-7', valuePl: 'Na rondzie mają pierwszeństwo • Zjazd = prawy migacz'),
        OskQuickFactPill(labelPl: 'Tramwaj zjeżdżający z ronda', valuePl: 'Ma pierwszeństwo (chyba że sygnalizacja stanowi inaczej)'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm10_sc1',
          titlePl: 'Dwa auta na grubej linii łamanego pierwszeństwa (D-1 + T-6a)',
          cockpitSituationPl:
              'Masz znak D-1 i tabliczkę T-6a, na której gruba linia skręca z dołu w LEWO. Ty jedziesz prosto (zjeżdżasz z głównej w podporządkowaną), a z lewej strony (również po grubej linii!) nadjeżdża auto jadące w Twoją stronę.',
          decisionPromptPl: 'Jedziesz pierwszy (bo jedziesz prosto) czy ustępujesz tamtemu z lewej? A może decyduje prawa ręka?',
          amateurMistakePl:
              'Ustąpienie autu z lewej strony myśląc „ono zostaje na głównej, a ja z niej zjeżdżam” — KLASYCZNA PUŁAPKA WORD!',
          proDriverStepsPl: <String>[
            '1. Krok 1 (Liga): Zarówno Ty, jak i auto z lewej WJEŻDŻACIE na skrzyżowanie z grubej linii (oboje jesteście w Lidze Głównej!). Liczy się wlot, nie wylot!',
            '2. Krok 2 (Prawa ręka): Ty jesteś po PRAWEJ stronie tamtego kierowcy z lewej!',
            '3. Jedziesz PIERWSZY! Reguła prawej ręki rozstrzyga między dwoma autami na drodze z pierwszeństwem.',
          ],
          whyItWorksPl:
              'Pierwszeństwo określa droga, z której WJEŻDŻASZ na skrzyżowanie — przy równym statusie wlotów wraca art. 25 ust. 1 (prawa ręka).',
        ),
        OskPracticalRoadScenario(
          id: 'm10_sc2',
          titlePl: 'Znak B-20 STOP ustawiony 8 metrów przed krawędzią skrzyżowania (brak linii P-12)',
          cockpitSituationPl:
              'Dojeżdżasz do skrzyżowania ze znakiem B-20 STOP. Na asfalcie nie ma białej linii zatrzymania P-12, a spod samego słupka znaku zasłania Ci widok żywopłot.',
          decisionPromptPl: 'Stajesz równo ze słupkiem znaku B-20 czy podjeżdżasz do krawędzi z widocznością i tam stajesz?',
          amateurMistakePl:
              'Zatrzymanie przy słupku znaku (gdzie nic nie widać), a potem wyjechanie na jezdnię główną bez ponownego zatrzymania!',
          proDriverStepsPl: <String>[
            '1. Sprawdzasz asfalt: jeśli JEST linia bezwzględnego zatrzymania P-12, zatrzymujesz się przed P-12.',
            '2. Gdy linii P-12 NIE MA, § 21 ust. 2 ZSD nakazuje zatrzymać się w miejscu, w którym masz dostateczną widoczność na drogę poprzeczną (przed wjazdem na jezdnię!).',
            '3. Zatrzymujesz koła do pełnego 0 km/h w punkcie widoczności, oceniasz ruch z obu stron i ruszasz.',
          ],
          whyItWorksPl:
              'Zatrzymanie w miejscu bez widoczności jest bezużyteczne — przepis chroni Cię przed wjazdem „w ciemno”.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/intersections-broken-priority',
        badgeLabelPl: 'Symulator T-6a..d',
        titlePl: 'Interaktywny Symulator 2D Łamanego Pierwszeństwa i Rond',
        descriptionPl:
            'Przełączaj warianty tabliczek T-6a/T-6c, STOP i C-12 i sprawdzaj kolejność 1→2→3.',
        ctaLabelPl: 'Ćwicz Łamane Pierwszeństwo 2D',
      ),
    ),
    11: OskModulePedagogyPack(
      moduleNumber: 11,
      simpleMentalModelPl:
          'Limit na znaku to prędkość DOPUSZCZALNA (górny sufit w idealną pogodę), a nie obowiązkowa! Prędkość BEZPIECZNA (art. 19) może w gołoledzi lub mgle wynosić nawet 30 km/h przy limicie 90. Zapamiętaj fizykę: w ciągu 1 sekundy reakcji przy 50 km/h przejeżdżasz aż ~14 m ZANIM w ogóle dotkniesz hamulca, a przy 2× większej prędkości droga hamowania rośnie aż 4-KROTNIE (v²). Na autostradzie i ekspresówce trzymaj odstęp minimum v/2 w metrach (np. 120 km/h = min. 60 m)!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Auto osobowe (PL)', valuePl: '20 (D-40) • 50 (D-42) • 90 / 100 / 120 (S-2j) / 140 (A)'),
        OskQuickFactPill(labelPl: 'Auto z przyczepą', valuePl: '50 (miasto) • 70 (1-jezdn.) • 80 km/h (2-jezdn., S i A!)'),
        OskQuickFactPill(labelPl: 'Odstęp na A i S', valuePl: 'Min. połowa prędkości w metrach (v/2, np. 140 -> 70 m)'),
        OskQuickFactPill(labelPl: '2× większa prędkość', valuePl: '2× dłuższa reakcja + 4× dłuższe hamowanie!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm11_sc1',
          titlePl: 'Samochód osobowy z lekką przyczepką na autostradzie A4',
          cockpitSituationPl:
              'Jedziesz autem osobowym z małą przyczepą lekką (DMC 600 kg) po autostradzie (znak D-9). Pogoda idealna, pusta droga.',
          decisionPromptPl: 'Możesz jechać 140 km/h, 100 km/h czy maksymalnie 80 km/h?',
          amateurMistakePl:
              'Jazda 100 lub 140 km/h w przekonaniu, że mała przyczepa lekka nie obniża limitu prędkości.',
          proDriverStepsPl: <String>[
            '1. Samochód z JAKĄKOLWIEK przyczepą (nawet lekką do 750 kg!) tworzy w świetle prawa ZESPÓŁ POJAZDÓW.',
            '2. Zgodnie z art. 20 ust. 3 PoRD zespół pojazdów ma limit 70 km/h poza miastem na drodze jednojezdniowej oraz 80 km/h na dwujezdniowej, ekspresowej i autostradzie!',
            '3. Ustawiasz tempomat maksymalnie na 80 km/h i trzymasz się prawego pasa ruchu.',
          ],
          whyItWorksPl:
              'Przy powyżej 80–90 km/h przyczepa łatwo wpada w niebezpieczne wężykowanie boczne, które potrafi obrócić całe auto.',
        ),
        OskPracticalRoadScenario(
          id: 'm11_sc2',
          titlePl: 'Odstęp v/2 na drodze ekspresowej przy 120 km/h — jak go zmierzyć bez linijki?',
          cockpitSituationPl:
              'Płyniesz lewym lub prawym pasem drogi ekspresowej S8 z prędkością 120 km/h za innym samochodem.',
          decisionPromptPl: 'Ile metrów odstępu wymaga ustawa i jak sprawdzisz to wzrokiem w 1 sekundę?',
          amateurMistakePl:
              'Jazda „na zderzaku” (15–20 m za poprzedzającym autem) — grozi karambolem i mandatem z policyjnego miernika na wiadukcie!',
          proDriverStepsPl: <String>[
            '1. Dzielisz prędkość na pół: 120 ÷ 2 = minimum 60 metrów odstępu (art. 19 ust. 3a PoRD).',
            '2. Na poboczu biało-czerwone słupki prowadzące U-1a stoją dokładnie co 100 metrów — trzymaj dystans nieco większy niż połowa odległości między słupkami!',
            '3. Alternatywnie stosuj „zasadę 2 sekund”: gdy tył auta przed Tobą mija słupek, policz spokojnie „sto dwadzieścia jeden, sto dwadzieścia dwa”.',
          ],
          whyItWorksPl:
              'Przy 120 km/h pokonujesz aż 33,3 metra w każdą sekundę — przy odstępie 20 m uderzysz w auto z przodu, zanim Twoja stopa zdąży dotknąć hamulca!',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/braking-lab',
        badgeLabelPl: 'Fizyka Hamowania',
        titlePl: 'Symulator Fizyki Drogi Zatrzymania (Suchy asfalt vs Deszcz vs Lód)',
        descriptionPl:
            'Przesuń suwak prędkości i zobacz na żywo drogę reakcji, drogę hamowania i prędkość uderzenia w pieszego.',
        ctaLabelPl: 'Otwórz Laboratorium Hamowania',
      ),
    ),
    12: OskModulePedagogyPack(
      moduleNumber: 12,
      simpleMentalModelPl:
          'Wyprzedzanie to najgroźniejszy manewr na drodze — zanim zjedziesz w lewo, sprawdź 3 rzeczy: 1) Czy nikt za Tobą już nie zaczął wyprzedzać, 2) Czy ten przed Tobą nie włączył lewego migacza, 3) Czy masz widoczność i miejsce na powrót bez zajeżdżania drogi. Nigdy nie wyprzedzaj przed/na pasach D-6, przejeździe rowerowym, kolejowym, wierzchołku wzniesienia ani na skrzyżowaniu (wyjątek: rondo i skrzyżowanie ze światłami/policjantem!). A z PRAWEJ strony? W mieście potrzebujesz min. 2 wyznaczonych pasów w jednym kierunku, a poza miastem min. 3 pasów!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Z prawej w mieście (D-42)', valuePl: 'Min. 2 wyznaczone pasy w jednym kierunku'),
        OskQuickFactPill(labelPl: 'Z prawej poza miastem', valuePl: 'Min. 3 wyznaczone pasy w jednym kierunku!'),
        OskQuickFactPill(labelPl: 'Pasem na D-6 (światła S-1)', valuePl: 'Na kierowanym przejściu wyprzedzanie dozwolone!'),
        OskQuickFactPill(labelPl: 'Pojazd uprzywilejowany', valuePl: 'ZAKAZ wyprzedzania w obszarze zabudowanym!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm12_sc1',
          titlePl: 'Wyprzedzanie z prawej strony na 2-pasmowej ekspresówce poza miastem',
          cockpitSituationPl:
              'Jedziesz poza obszarem zabudowanym drogą ekspresową mającą 2 wyznaczone pasy ruchu w Twoim kierunku. Na lewym pasie maruder jedzie 95 km/h, a prawy pas przed Tobą jest pusty.',
          decisionPromptPl: 'Czy wolno Ci wyprzedzić go prawym pasem na dwupasmówce poza miastem?',
          amateurMistakePl:
              'Wyprzedzenie prawym pasem poza miastem przy tylko 2 pasach w jednym kierunku — wykroczenie za 1000 zł i 8 pkt karnych!',
          proDriverStepsPl: <String>[
            '1. Liczysz wyznaczone pasy w Twoim kierunku i sprawdzasz obszar: poza D-42 wyprzedzanie z prawej wymaga CO NAJMNIEJ 3 PASÓW (art. 24 ust. 10 pkt 2 PoRD)!',
            '2. Przy 2 pasach poza miastem NIE wyprzedzasz z prawej strony.',
            '3. W obszarze zabudowanym (D-42) wystarczą 2 wyznaczone pasy w jednym kierunku, by legalnie wyprzedzić prawym pasem.',
          ],
          whyItWorksPl:
              'Przy dużych prędkościach poza miastem kierowca z lewego pasa wracający na prawy nie spodziewa się szybkiego auta w prawym martwym polu.',
        ),
        OskPracticalRoadScenario(
          id: 'm12_sc2',
          titlePl: 'Karetka na sygnale przed Tobą — w mieście vs poza miastem',
          cockpitSituationPl:
              'W obszarze zabudowanym (D-42) jedzie przed Tobą karetka pogotowia z włączonymi niebieskimi błyskami i sygnałem dźwiękowym z prędkością 45 km/h na dwupasmowej alei.',
          decisionPromptPl: 'Czy możesz ją wyprzedzić sąsiednim pasem, jadąc 50 km/h?',
          amateurMistakePl:
              'Wyprzedzenie pojazdu uprzywilejowanego w obszarze zabudowanym.',
          proDriverStepsPl: <String>[
            '1. Stosujesz art. 24 ust. 11 PoRD: ZABRANIA SIĘ wyprzedzania pojazdu uprzywilejowanego na obszarze zabudowanym!',
            '2. Pozostajesz w bezpiecznym odstępie za karetką — może w każdej sekundzie nagle skręcić w bramę szpitala lub pojechać pod prąd.',
            '3. Poza obszarem zabudowanym wyprzedzenie pojazdu uprzywilejowanego jest prawnie dopuszczalne (z najwyższą ostrożnością), ale w mieście absolutnie zakazane.',
          ],
          whyItWorksPl:
              'W mieście karetka szuka konkretnego numeru budynku i wykonuje nagłe manewry przez torowiska czy pasy.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/braking-lab',
        badgeLabelPl: 'Symulator Fizyki',
        titlePl: 'Sprawdź prędkość i dystans potrzebny na bezpieczny manewr',
        descriptionPl:
            'Zobacz, ile metrów pokonuje auto w 3 sekundy przy różnych prędkościach i nawierzchniach.',
        ctaLabelPl: 'Otwórz Symulator Prędkości i Drogi',
      ),
    ),
    13: OskModulePedagogyPack(
      moduleNumber: 13,
      simpleMentalModelPl:
          'Trzy słowa brzmią podobnie, ale znaczą co innego: WYPRZEDZANIE = mijasz jadącego w TYM SAMYM kierunku; WYMIJANIE = mijacie się jadąc Z PRZECIWKA; OMIJANIE = objeżdżasz STOJĄCY obiekt! Śmiertelny grzech na drodze i egzaminie to OMIJANIE auta, które zatrzymało się przed przejściem dla pieszych (1500 zł / 3000 zł w recydywie + 15 pkt + przerwany egzamin!). A „jazda na suwak” obowiązuje TYLKO wtedy, gdy jest korek (znaczne zmniejszenie prędkości) — na pustej drodze kończący się pas ustępuje normalnie!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Omijanie przed D-6', valuePl: 'BEZWZGLĘDNY ZAKAZ (1500 zł + 15 pkt)!'),
        OskQuickFactPill(labelPl: 'Jazda na suwak', valuePl: 'Tylko w zatorze! Z 3->2 środkowy puszcza L, potem P'),
        OskQuickFactPill(labelPl: 'Zmiana pasa z L i P na środkowy', valuePl: 'Wjeżdżający z PRAWEGO pasa ma pierwszeństwo!'),
        OskQuickFactPill(labelPl: 'Zakaz cofania i zawracania', valuePl: 'Tunel, most, wiadukt, autostrada, ekspresowa (cofanie)'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm13_sc1',
          titlePl: 'Samochód dostawczy na prawym pasie zwalnia i staje przed pasami D-6',
          cockpitSituationPl:
              'Jedziesz lewym pasem dwupasmowej ulicy w mieście. Na prawym pasie biały bus zatrzymuje się przed przejściem dla pieszych D-6. Zza busa nie widzisz jeszcze żadnego pieszego.',
          decisionPromptPl: 'Przejeżdżasz wolno obok busa czy bezwzględnie zatrzymujesz się przed przejściem?',
          amateurMistakePl:
              'Przejechanie obok stojącego przed D-6 busa („bo nikogo nie widziałem”) — najczęstsza przyczyna śmiertelnych potrąceń i natychmiastowego przerwania egzaminu WORD!',
          proDriverStepsPl: <String>[
            '1. Widzisz pojazd stojący przed przejściem w tym samym kierunku -> włącza się czerwony alarm w głowie (art. 26 ust. 3 pkt 2 PoRD).',
            '2. Zatrzymujesz swoje auto PRZED przejściem dla pieszych równo z busem lub przed nim.',
            '3. Ruszasz dopiero, gdy masz 100% widoczności na całe przejście i pieszy bezpiecznie je opuścił.',
          ],
          whyItWorksPl:
              'Wysoki bus całkowicie zasłania pieszego wchodzącego z prawej strony — widzisz go dopiero na własnej masce.',
        ),
        OskPracticalRoadScenario(
          id: 'm13_sc2',
          titlePl: 'Kończący się prawy pas — korek vs płynny ruch 70 km/h',
          cockpitSituationPl:
              'Jedziesz prawym pasem, który za 50 m zanika (znak D-14). Scenariusz A: korek 10 km/h. Scenariusz B: luźny ruch, auta na lewym pasie jadą płynnie 70 km/h.',
          decisionPromptPl: 'Kiedy kierowca z lewego pasa MA OBOWIĄZEK wpuścić Cię „na suwak”?',
          amateurMistakePl:
              'Wymuszenie wjazdu „na suwak” przy pełnej prędkości 70 km/h na luźnej drodze („bo mam koniec pasa, więc mi się należy!”).',
          proDriverStepsPl: <String>[
            '1. W korku (Scenariusz A): dojeżdżasz do samego końca swojego pasa, włączasz lewy migacz, a auto na pasie kontynuowanym ma ustawowy obowiązek wpuścić 1 pojazd (art. 22 ust. 4a).',
            '2. Przy płynnym ruchu bez korka (Scenariusz B): jazda na suwak NIE OBOWIĄZUJE!',
            '3. W płynnym ruchu stosujesz zwykłą zmianę pasa (art. 22 ust. 4) — musisz ustąpić jadącym pasem, na który wjeżdżasz.',
          ],
          whyItWorksPl:
              'Suwak rozładowuje korek przy małej prędkości; wymuszanie go przy 70–100 km/h powodowałoby gwałtowne hamowania łańcuchowe.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/yard-simulator',
        badgeLabelPl: 'Plac & Manewry 2D',
        titlePl: 'Symulator Placu Manewrowego WORD (Łuk 2D, Cofanie i 3 Parkowania)',
        descriptionPl:
            'Przećwicz obserwację w lusterkach i przez tylną szybę podczas cofania i parkowania.',
        ctaLabelPl: 'Otwórz Symulator Manewrów 2D',
      ),
    ),
    14: OskModulePedagogyPack(
      moduleNumber: 14,
      simpleMentalModelPl:
          'Wszystkie metry zakazu parkowania z art. 49 zapamiętasz w 3 liczbach: „10 – 15 – 1,5”! 10 METRÓW zakazu zatrzymywania od przejścia dla pieszych, przejazdu rowerowego, skrzyżowania, przejazdu kolejowego oraz zasłanianych znaków/sygnalizatorów. 15 METRÓW od słupka/tablicy przystanku (lub cała długość zatoki!). A na chodniku parkujesz tylko autem o DMC <= 2,5 t (kołami jednego boku lub przedniej osi), zostawiając pieszym minimum 1,5 METRA czystego przejścia!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: '10 metrów zakazu', valuePl: 'Przejście D-6, przejazd D-6a, skrzyżowanie, tory, znak'),
        OskQuickFactPill(labelPl: '15 metrów zakazu', valuePl: 'Od słupka przystanku (lub cała zatoka!)'),
        OskQuickFactPill(labelPl: 'Chodnik (art. 47)', valuePl: 'DMC <= 2,5 t + min. 1,5 m dla pieszych + brak B-36'),
        OskQuickFactPill(labelPl: 'Za przejściem D-6', valuePl: 'Na 2-kierunkowej zakaz 10 m PRZED i ZA! Na 1-kier.: tylko PRZED!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm14_sc1',
          titlePl: 'Parkowanie tuż ZA przejściem dla pieszych — ulica dwukierunkowa vs jednokierunkowa',
          cockpitSituationPl:
              'Szukasz miejsca do zatrzymania w centrum miasta. Widzisz wolną lukę 3 metry ZA przejściem dla pieszych D-6. Raz jesteś na ulicy dwukierunkowej, a raz na jednokierunkowej (D-3).',
          decisionPromptPl: 'Na której z tych ulic wolno Ci stanąć bezpośrednio ZA przejściem dla pieszych?',
          amateurMistakePl:
              'Zatrzymanie 3 m za przejściem na zwykłej ulicy dwukierunkowej — dla kierowców jadących z naprzeciwka Twoje auto stoi 3 m PRZED ich wejściem na pasy i zasłania pieszych!',
          proDriverStepsPl: <String>[
            '1. Na drodze DWUKIERUNKOWEJ (o 1 pasie w stronę): zakaz 10 m obowiązuje ZARÓWNO przed, JAK I za przejściem i przejazdem rowerowym!',
            '2. Na drodze JEDNOKIERUNKOWEJ (D-3) lub dwujezdniowej: zakaz 10 m obowiązuje tylko PRZED przejściem — bezpośrednio za pasami możesz legalnie zaparkować (o ile nie ma skrzyżowania ani B-36).',
            '3. Zawsze odmierz wzrokiem ~2 długości auta osobowego (~9–10 m) przed pasami i skrzyżowaniem.',
          ],
          whyItWorksPl:
              'Na ulicy jednokierunkowej nikt nie nadjeżdża z przeciwka, więc auto stojące za pasami nikomu nie zasłania wchodzącego pieszego.',
        ),
        OskPracticalRoadScenario(
          id: 'm14_sc2',
          titlePl: 'Parkowanie całym samochodem na szerokim chodniku bez tabliczki T-30',
          cockpitSituationPl:
              'Widzisz bardzo szeroki chodnik (5 m). Nie ma znaku D-18 z tabliczką T-30 pokazującą parkowanie całym autem. Wjeżdżasz wszystkimi czterema kołami na chodnik, zostawiając pieszym aż 3 metry.',
          decisionPromptPl: 'Czy zaparkowałeś zgodnie z art. 47 PoRD?',
          amateurMistakePl:
              'Wjechanie wszystkimi 4 kołami na chodnik bez tabliczki T-30 („bo przecież zostało dużo więcej niż 1,5 m!”).',
          proDriverStepsPl: <String>[
            '1. Bez tabliczki T-30 ogólny przepis art. 47 ust. 1 zezwala na postój na drodze dla pieszych wyłącznie kołami JEDNEGO BOKU lub PRZEDNIEJ OSI pojazdu o DMC <= 2,5 t!',
            '2. Postój CAŁYM samochodem (4 kołami) na chodniku jest dozwolony TYLKO w miejscu wyznaczonym odpowiednimi znakami (D-18 + T-30i/d itp.), a przy przedniej osi dodatkowo nie możesz tamować ruchu na jezdni.',
            '3. Zawsze sprawdzasz 3 warunki jednocześnie: brak B-35/B-36, DMC <= 2,5 t oraz >= 1,5 m szerokości dla pieszych.',
          ],
          whyItWorksPl:
              'Chodnik konstrukcyjnie i funkcjonalnie służy pieszym — jazda po nim wszystkimi kołami poza wyznaczoną strefą jest zabroniona.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/yard-simulator',
        badgeLabelPl: 'Trener 3 Parkowań',
        titlePl: 'Wizualny Trener Parkowania: Skośne, Prostopadłe i Równoległe („Koperta”)',
        descriptionPl:
            'Zobacz punkty odniesienia w lusterkach i zasadę 1 korekty na egzaminie państwowym WORD.',
        ctaLabelPl: 'Trenuj 3 Rodzaje Parkowania',
      ),
    ),
    15: OskModulePedagogyPack(
      moduleNumber: 15,
      simpleMentalModelPl:
          'Podziel niechronionych uczestników na 4 proste grupy: 1) PIESZY i UWR (rolki/deskorolka bez silnika) — na pasach D-6 auto ustępuje wchodzącemu, ale TRAMWAJ ustępuje dopiero temu, kto JUŻ JEST na pasach! 2) ROWER — wyprzedzasz min. 1 m, po pasach D-6 musi przeprowadzić rower, a na chodnik wjeżdża tylko w 3 wyjątkach (dziecko <=10 l., chodnik >=2 m przy >50 km/h, ulewa/śnieg). 3) E-HULAJNOGA (max 20 km/h) — na jezdnię tylko przy <=30 km/h, zero pasażerów! 4) UTO (monocykl/segway) — całkowity zakaz wjazdu na jezdnię!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Pieszy wchodzący vs Tramwaj', valuePl: 'Auto ustępuje • Tramwaj MA pierwszeństwo!'),
        OskQuickFactPill(labelPl: 'Odstęp wyprzedzania', valuePl: 'Minimum 1 metr (rower, e-hulajnoga, UTO, kolumna)'),
        OskQuickFactPill(labelPl: 'E-hulajnoga (max 20 km/h)', valuePl: 'DDR -> Jezdnia TYLKO <= 30 km/h -> Chodnik ~6 km/h'),
        OskQuickFactPill(labelPl: 'Biała laska / kule', valuePl: 'Bezwzględny obowiązek ZATRZYMANIA pojazdu!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm15_sc1',
          titlePl: 'Prawy kierunkowskaz i przecięcie czerwonego przejazdu rowerowego D-6a',
          cockpitSituationPl:
              'Masz zielone światło S-1 i skręcasz w prawo w ulicę poprzeczną. Równolegle do Twojej drogi biegnie ścieżka rowerowa C-13, po której z tyłu szybko nadjeżdża rowerzysta na przejazd D-6a.',
          decisionPromptPl: 'Jedziesz pierwszy przed rowerzystą czy zatrzymujesz się przed przejazdem D-6a?',
          amateurMistakePl:
              'Spojrzenie tylko przed maskę i skręt w prawo bez sprawdzenia prawego lusterka oraz martwego pola przez ramię — zajechanie drogi rowerzyście!',
          proDriverStepsPl: <String>[
            '1. Przed każdym skrętem w prawo wykonujesz nawyk WORD: Prawe lusterko + Spojrzenie przez prawe ramię w martwe pole!',
            '2. Stosujesz art. 27 ust. 1a PoRD: skręcając w drogę poprzeczną, MUSISZ ustąpić rowerzyście/e-hulajnodze jadącym na wprost po DDR lub pasie dla rowerów.',
            '3. Zatrzymujesz się przed przejazdem D-6a, przepuszczasz jednoślad i dopiero kończysz skręt.',
          ],
          whyItWorksPl:
              'Rowerzysta lub e-hulajnoga jadąca 20 km/h pokonuje prawie 6 metrów na sekundę i kryje się dokładnie w prawym słupku B samochodu.',
        ),
        OskPracticalRoadScenario(
          id: 'm15_sc2',
          titlePl: 'Pieszy stojący przed przejściem przez torowisko tramwajowe',
          cockpitSituationPl:
              'W pytaniu wideo WORD widzisz pieszego podchodzącego do przejścia D-6 przez wydzielone torowisko (brak sygnalizacji), po którym zbliża się tramwaj.',
          decisionPromptPl: 'Czy pieszy WCHODZĄCY na przejście ma pierwszeństwo przed nadjeżdżającym tramwajem?',
          amateurMistakePl:
              'Kliknięcie „TAK” z automatu („bo pieszy wchodzący ma zawsze pierwszeństwo”) — utrata 3 punktów na egzaminie!',
          proDriverStepsPl: <String>[
            '1. Zapamiętujesz jedyny wyjątek w art. 13 ust. 1a PoRD: „z wyłączeniem tramwaju”!',
            '2. Pieszy wchodzący ma pierwszeństwo przed samochodem, motocyklem i autobusem, ale NIE przed tramwajem.',
            '3. Przed tramwajem pieszy uzyskuje pierwszeństwo dopiero wtedy, gdy JUŻ ZNAJDUJE SIĘ na przejściu.',
          ],
          whyItWorksPl:
              'Stalowe koła na stalowej szynie mają 3-krotnie mniejszą przyczepność niż gumowa opona na asfalcie.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/intersection-lab',
        badgeLabelPl: 'Trening Sytuacyjny',
        titlePl: 'Laboratorium Skrzyżowań — Piesi, Rowerzyści i Tramwaje',
        descriptionPl:
            'Przećwicz pierwszeństwo podczas skręcania przez przejścia D-6, przejazdy D-6a i torowiska.',
        ctaLabelPl: 'Otwórz Laboratorium 2D',
      ),
    ),
    16: OskModulePedagogyPack(
      moduleNumber: 16,
      simpleMentalModelPl:
          'Przed przejazdem kolejowym słupki G-1a/b/c odliczają jak rakieta: 3 paski = 300 m, 2 paski = 200 m, 1 pasek = 100 m! Nigdy nie wjeżdżaj na tory, jeśli: 1) czerwone światło jeszcze mruga (nawet gdy szlaban już poszedł w górę!), 2) szlaban drgnął lub nie stanął pionowo, 3) za torami nie ma miejsca na całe Twoje auto! A gdy widzisz korek i jedzie karetka na sygnale (niebieskie błyski + dźwięk simultaneously!): lewy pas zjeżdża w LEWO, a wszystkie pozostałe pasy w PRAWO (Korytarz Życia)!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Słupki G-1a / b / c', valuePl: '3 pasy = 300 m • 2 = 200 m • 1 = 100 m'),
        OskQuickFactPill(labelPl: 'Utknięcie między rogatkami', valuePl: 'Wyłam półrogatkę zderzakiem! -> Ewakuacja -> 112 (żółta naklejka)'),
        OskQuickFactPill(labelPl: 'Autobus z zatoki w D-42', valuePl: 'Ułatw włączenie (zwolnij/zatrzymaj), szkolny = poza D-42 też!'),
        OskQuickFactPill(labelPl: 'Korytarz życia (art. 9)', valuePl: 'Lewy skrajny pas w LEWO • Reszta pasów w PRAWO!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm16_sc1',
          titlePl: 'Pociąg przejechał, półrogatki podnoszą się do pionu, a czerwone światło mruga',
          cockpitSituationPl:
              'Stoisz jako pierwszy przed przejazdem kolejowym. Pociąg minął przejazd, szlabany uniosły się całkowicie w górę, a auta za Tobą trąbią — jednak czerwone światła na sygnalizatorze nadal migają.',
          decisionPromptPl: 'Ruszasz od razu po podniesieniu rogatki czy czekasz na całkowite zgaśnięcie czerwonego światła?',
          amateurMistakePl:
              'Wjechanie na przejazd po uniesieniu szlabanu przy wciąż migającym czerwonym świetle — mandat 2000 zł (4000 zł w recydywie), 15 pkt karnych i natychmiast oblany egzamin WORD!',
          proDriverStepsPl: <String>[
            '1. Ignorujesz presję z tyłu i trzymasz nogę na hamulcu.',
            '2. Czekasz, aż (A) zapory osiągną pełny pion ORAZ (B) czerwone światło migające CAŁKOWICIE ZGAŚNIE (z drugiego toru może właśnie nadjeżdżać drugi pociąg!).',
            '3. Przed ruszeniem upewniasz się też, że za torami jest wolne miejsce do zjechania z przejazdu.',
          ],
          whyItWorksPl:
              'Automatyka przejazdowa utrzymuje czerwone światło, gdy po sąsiednim torze zbliża się kolejny skład ekspresowy.',
        ),
        OskPracticalRoadScenario(
          id: 'm16_sc2',
          titlePl: 'Karetka z włączonymi TYLKO niebieskimi błyskami (bez syreny dźwiękowej)',
          cockpitSituationPl:
              'Dojeżdżasz na swoim zielonym świetle S-1 do skrzyżowania. Z drogi poprzecznej zbliża się radiowóz z włączonymi niebieskimi światłami błyskowymi, ale BEZ sygnału dźwiękowego.',
          decisionPromptPl: 'Czy taki pojazd jest pojazdem uprzywilejowanym mogącym wjechać na czerwonym?',
          amateurMistakePl:
              'Uznanie w teście WORD, że same niebieskie błyski bez sygnału dźwiękowego czynią pojazd uprzywilejowanym.',
          proDriverStepsPl: <String>[
            '1. W teście teoretycznym pamiętasz art. 53 ust. 2 PoRD: status pojazdu uprzywilejowanego wymaga jednoczesnego wysyłania sygnałów ŚWIETLNYCH (niebieskich) ORAZ DŹWIĘKOWYCH!',
            '2. Bez sygnału dźwiękowego (poza kolumną zamykaną czerwonym/niebieskim) pojazd formalnie nie korzysta z uprzywilejowania.',
            '3. W praktyce na drodze i tak zdejmujesz nogę z gazu zgodnie z zasadą ograniczonego zaufania (art. 4 PoRD), by uniknąć zderzenia.',
          ],
          whyItWorksPl:
              'W hałasie ulicznym lub zza budynku kierowcy słyszą syrenę wcześniej, niż widzą niebieską lampę błyskową.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/signs/quiz?mode=twin',
        badgeLabelPl: 'Trening Znaków G i A',
        titlePl: 'Przejazdy Kolejowe i Tramwajowe: A-9 vs A-10, G-3 vs G-4, G-1a..f',
        descriptionPl:
            'Utrwal rozpoznawanie słupków wskaźnikowych 300/200/100 m i krzyży św. Andrzeja.',
        ctaLabelPl: 'Trenuj Znaki Kolejowe',
      ),
    ),
    17: OskModulePedagogyPack(
      moduleNumber: 17,
      simpleMentalModelPl:
          'Autostrada (D-9) to droga wyłącznie dla szybkich pojazdów samochodowych, które potrafią na prostej rozwinąć >= 40 km/h (zero ciągników, motorowerów, rowerów i pieszych!). Złapałeś awarię? Trójkąt ostrzegawczy: 100 m na A i S, 30–50 m poza miastem, 0–1 m w mieście + obowiązkowo włączone światła awaryjne! Na autostradzie zwykłym autem NIE WOLNO nikogo holować (robi to wyłącznie specjalistyczna pomoc drogowa do najbliższego zjazdu!). A w tunelu poza miastem w korku zatrzymujesz się min. 5 metrów za poprzedzającym autem!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Wjazd na Autostradę (D-9)', valuePl: 'Pojazd samochodowy >= 40 km/h • Zakaz holowania!'),
        OskQuickFactPill(labelPl: 'Trójkąt ostrzegawczy', valuePl: 'A i S: 100 m • Poza miastem: 30–50 m • Miasto: 0–1 m'),
        OskQuickFactPill(labelPl: 'Korek w tunelu (D-37)', valuePl: 'Odstęp postoju min. 5 m (poza miastem: 5 m auto / 8 m ciężarowe)'),
        OskQuickFactPill(labelPl: 'Holowanie (poza A)', valuePl: '30 km/h miasto / 60 poza • Sztywny <=3 m / Giętki 4–6 m • MIJANIA (nie awaryjne!)'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm17_sc1',
          titlePl: 'Awaria kolegi na drodze krajowej — holowanie na linie i pułapka świateł!',
          cockpitSituationPl:
              'Pomagasz znajomemu odholować zepsute auto osobowe na lince giętkiej (5 m) w pochmurny dzień. Znajomy wsiada do holowanego auta i chce włączyć światła awaryjne.',
          decisionPromptPl: 'Jakie światła MUSI włączyć kierowca w pojeździe HOLOWANYM, a jakich włączać mu NIE WOLNO?',
          amateurMistakePl:
              'Włączenie świateł awaryjnych w pojeździe holowanym — całkowity błąd! Przy włączonych awaryjnych inni kierowcy nie widzą, w którą stronę skręcacie!',
          proDriverStepsPl: <String>[
            '1. W pojeździe holującym włączasz światła MIJANIA (nawet w słoneczny dzień — same dzienne DRL nie wystarczą!).',
            '2. W pojeździe holowanym ZAKAZUJESZ włączania świateł awaryjnych! W trudnej przejrzystości/nocy włącza on światła pozycyjne.',
            '3. Z tyłu holowanego auta z lewej strony mocujesz trójkąt ostrzegawczy, obaj sygnalizujecie skręty kierunkowskazami i jedziecie max 30 km/h w mieście / 60 km/h poza nim.',
          ],
          whyItWorksPl:
              'Światła awaryjne migają wszystkimi czterema kierunkowskazami naraz, całkowicie kasując możliwość zasygnalizowania skrętu w lewo lub w prawo.',
        ),
        OskPracticalRoadScenario(
          id: 'm17_sc2',
          titlePl: 'Pożar i zadymienie w tunelu drogowym (znak D-37)',
          cockpitSituationPl:
              'Jedziesz w tunelu i sto metrów przed Tobą wybucha pożar samochodu, a tunel zaczyna wypełniać się dymem.',
          decisionPromptPl: 'Zawracasz w tunelu, zamykasz auto na klucz czy zostawiasz kluczyki w stacyjce?',
          amateurMistakePl:
              'Próba zawracania lub cofania w tunelu albo zamknięcie porzuconego auta na centralny zamek i zabranie kluczyków!',
          proDriverStepsPl: <String>[
            '1. Zatrzymujesz auto maksymalnie blisko prawej krawędzi/na pasie awaryjnym (NIGDY nie zawracasz i nie cofasz w tunelu!).',
            '2. Gasisz silnik, włączasz światła awaryjne i ZOSTAWIASZ KLUCZYKI W STACYJCE (a drzwi niezamknięte na klucz!), by strażacy mogli przestawić Twoje auto.',
            '3. Udajesz się pieszo za zielonymi znakami ewakuacyjnymi do najbliższego wyjścia awaryjnego.',
          ],
          whyItWorksPl:
              'Zamknięty sznur samochodów bez kluczyków zablokowałby wóz gaśniczy straży pożarnej w zadymionym tunelu.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/cheatsheet',
        badgeLabelPl: 'Ściąga PoRD 2026',
        titlePl: 'Interaktywna Ściąga PoRD: Limity A/S, Trójkąt Ostrzegawczy i Holowanie',
        descriptionPl:
            'Powtórz w jednej tabeli wszystkie odległości trójkąta, limity holowania i zakazy w tunelu.',
        ctaLabelPl: 'Otwórz Ściągę PoRD 2026',
      ),
    ),
    18: OskModulePedagogyPack(
      moduleNumber: 18,
      simpleMentalModelPl:
          'Najważniejszy sekret współczesnych aut: gdy jedziesz na światłach dziennych DRL (lub pokrętło jest na „AUTO” w dzień), z TYŁU Twojego samochodu NIE ŚWIECI NIC! Dlatego przy pierwszych kroplach deszczu, we mgle, śniegu oraz PRZED KAŻDYM TUNELEM (D-37) ręcznie włączasz światła MIJANIA! A tylne światło przeciwmgłowe? Włączasz je WYŁĄCZNIE wtedy, gdy mgła ogranicza widoczność poniżej 50 metrów (< 50 m) — i natychmiast wyłączasz po poprawie!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Światła dzienne (DRL)', valuePl: 'Tylko świt–zmierzch + dobra pogoda (tył NIE świeci!)'),
        OskQuickFactPill(labelPl: 'Tunel D-37 / Deszcz / Mgła', valuePl: 'Obowiązkowe światła MIJANIA!'),
        OskQuickFactPill(labelPl: 'Tylne przeciwmgłowe', valuePl: 'TYLKO przy widoczności < 50 m!'),
        OskQuickFactPill(labelPl: 'Przednie przeciwmgłowe', valuePl: 'Mgła/opady LUB nocą na drodze krętej (A-3/A-4 + T-5)'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm18_sc1',
          titlePl: 'Słoneczny dzień i wjazd do krótkiego, jasno oświetlonego tunelu miejskiego',
          cockpitSituationPl:
              'W piękny letni dzień jedziesz na światłach do jazdy dziennej (DRL). Przed Tobą pojawia się niebieski znak D-37 „tunel” o długości 250 m z mocnym oświetleniem LED.',
          decisionPromptPl: 'Zostawiasz DRL, ufasz czujnikowi AUTO czy ręcznie przełączasz na światła mijania przed wjazdem?',
          amateurMistakePl:
              'Wjazd do oświetlonego tunelu na samych światłach dziennych DRL (z ciemnym tyłem pojazdu!).',
          proDriverStepsPl: <String>[
            '1. Jeszcze przed znakiem D-37 ręcznie przełączasz światła na MIJANIA (sprawdzasz zieloną kontrolkę świateł mijania na desce!).',
            '2. W tunelu obowiązuje zakaz jazdy na samych DRL niezależnie od pory dnia i oświetlenia wnętrza.',
            '3. Zdejmujesz też okulary przeciwsłoneczne i zachowujesz bezpieczny odstęp.',
          ],
          whyItWorksPl:
              'Oko kierowcy wjeżdżającego z ostrego słońca do tunelu adaptuje się przez 2–3 sekundy — auto bez tylnych świateł pozycyjnych znika wtedy w mroku.',
        ),
        OskPracticalRoadScenario(
          id: 'm18_sc2',
          titlePl: 'Aquaplaning (klin wodny) w koleinach podczas ulewy przy 90 km/h',
          cockpitSituationPl:
              'Podczas ulewnego deszczu wjeżdżasz w głęboką kałużę w koleinach. Kierownica nagle staje się nienaturalnie „lekka”, a obroty silnika lekko rosną — opony straciły kontakt z asfaltem i płyną na warstwie wody.',
          decisionPromptPl: 'Hamujesz mocno i skręcasz kierownicą czy zdejmujesz nogę z gazu przy prostych kołach?',
          amateurMistakePl:
              'Gwałtowne wciśnięcie hamulca i szarpnięcie kierownicą — w ułamku sekundy po odzyskaniu przyczepności auto zostanie wyrzucone w barierki lub pod ciężarówkę!',
          proDriverStepsPl: <String>[
            '1. Trzymasz kierownicę oburącz IDEALNIE NA WPROST (zgodnie z torem drogi — zero gwałtownych ruchów!).',
            '2. Łagodnie zdejmujesz nogę z pedału gazu (możesz wcisnąć sprzęgło w manualu), NIE wciskając gwałtownie hamulca.',
            '3. Gdy po 1–2 sekundach bieżnik znów złapie asfalt, auto pojedzie stabilnie prosto zamiast wpaść w poślizg.',
          ],
          whyItWorksPl:
              'Gdy przednie koła będą skręcone na wodzie, w chwili dotknięcia suchego asfaltu szarpną przodem auta w bok jak kotwica.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/dashboard-lights',
        badgeLabelPl: 'Kokpit 32 Kontrolek',
        titlePl: 'Wirtualny Kokpit WORD — Rozpoznaj Kontrolki Świateł Mijania, Drogowych i Mgłowych',
        descriptionPl:
            'Naucz się odróżniać zielone, niebieskie i żółte kontrolki świateł przed Zadaniem 1 na placu WORD.',
        ctaLabelPl: 'Otwórz Wirtualny Kokpit',
      ),
    ),
    19: OskModulePedagogyPack(
      moduleNumber: 19,
      simpleMentalModelPl:
          'W przewozie dzieci liczy się WZROST (< 150 cm = fotelik!), a nie wiek! Chcesz posadzić niemowlę w foteliku tyłem do kierunku jazdy na przednim siedzeniu? MUSISZ najpierw wyłączyć przednią poduszkę powietrzną pasażera (Airbag OFF)! W ładunkach zapamiętaj „0,5 m przód / 2,0 m tył” (gdy wystaje z tyłu > 0,5 m, wieszaj biało-czerwone pasy / chorągiewkę). A na zwykłym prawie jazdy Kat. B ciągniesz: 1) każdą przyczepę lekką <= 750 kg (nawet do 4250 kg zestawu!) ALBO 2) cięższą przyczepę, o ile suma DMC zestawu <= 3500 kg!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Fotelik dziecięcy', valuePl: 'Wzrost < 150 cm (wyjątek tył >=135 cm / 3. dziecko)'),
        OskQuickFactPill(labelPl: 'Fotelik tyłem z przodu', valuePl: 'BEZWZGLĘDNIE wyłącz poduszkę Airbag!'),
        OskQuickFactPill(labelPl: 'Wystawanie ładunku', valuePl: 'Przód <= 0,5 m (1,5 m od fotela) • Tył <= 2,0 m (>0,5 m oznacz)'),
        OskQuickFactPill(labelPl: 'Kat. B + przyczepa', valuePl: 'Lekka <=750 kg (zawsze!) LUB zestaw DMC <= 3,5 t (Kod 96: 4,25 t)'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm19_sc1',
          titlePl: 'Fotelik niemowlęcy tyłem do kierunku jazdy na przednim fotelu pasażera',
          cockpitSituationPl:
              'Rodzic jedzie sam z 6-miesięcznym niemowlęciem i chce zamontować nosidełko (tyłem do kierunku jazdy) na przednim fotelu pasażera, by mieć dziecko na oku. W samochodzie jest aktywna czołowa poduszka powietrzna pasażera.',
          decisionPromptPl: 'Czy wolno ruszyć w drogę bez dezaktywacji poduszki powietrznej pasażera?',
          amateurMistakePl:
              'Montaż fotelika tyłem na przednim fotelu z aktywną poduszką Airbag („odsuniemy tylko fotel do tyłu”) — śmiertelne zagrożenie i surowy zakaz w art. 39 ust. 3a PoRD!',
          proDriverStepsPl: <String>[
            '1. Otwierasz schowek lub bok deski rozdzielczej i przekręcasz wyłącznik poduszki pasażera na „PASSENGER AIRBAG OFF” (musi świecić kontrolka wyłączenia!).',
            '2. Jeśli w danym aucie nie da się wyłączyć poduszki pasażera, fotelik tyłem montujesz WYŁĄCZNIE na tylnej kanapie.',
            '3. Pamiętasz, że bez fotelika na przednim siedzeniu nigdy nie wolno przewozić dziecka < 150 cm wzrostu.',
          ],
          whyItWorksPl:
              'Poduszka powietrzna wystrzeliwuje z prędkością ok. 300 km/h — uderzając w oparcie fotelika ustawionego tyłem, łamie kręgosłup szyjny niemowlęcia.',
        ),
        OskPracticalRoadScenario(
          id: 'm19_sc2',
          titlePl: 'Długie deski w bagażniku wystające 1,2 metra za tylny zderzak auta osobowego',
          cockpitSituationPl:
              'Wracasz ze składu budowlanego. Paczka desek jest solidnie przypięta pasami, nie zasłania lamp ani tablicy rejestracyjnej i wystaje z tyłu auta osobowego dokładnie o 1,2 m.',
          decisionPromptPl: 'Możesz tak jechać (skoro limit to 2,0 m) i jak musisz oznakować koniec desek?',
          amateurMistakePl:
              'Przywiązanie zwykłej szarej reklamówki albo jazda bez oznakowania („bo nie przekroczyłem 2 metrów”).',
          proDriverStepsPl: <String>[
            '1. Sprawdzasz limit długości: 1,2 m mieści się w dopuszczalnych 2,0 m wystawania z tyłu (art. 61 ust. 6 PoRD).',
            '2. Ponieważ ładunek wystaje z tyłu o WIĘCEJ NIŻ 0,5 m, w aucie osobowym musisz umieścić na jego końcu CHORĄGIEWKĘ barwy czerwonej min. 50×50 cm (lub tarczę w biało-czerwone pasy)!',
            '3. W niedostatecznej widoczności/nocy na końcu ładunku dodatkowo umieszczasz czerwone światło i czerwony odblask.',
          ],
          whyItWorksPl:
              'Ludzkie oko słabo ocenia głębię wąskiej deski patrząc od tyłu — czerwona chorągiewka 50×50 cm ostrzega auto z tyłu przed nadzianiem się przy dojeździe w korku.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/cheatsheet',
        badgeLabelPl: 'Kompendium Wymiarów',
        titlePl: 'Ściąga Wymiarów Ładunków, Fotelików (150/135 cm) i Przyczep Kat. B',
        descriptionPl:
            'Utrwal wszystkie liczby z art. 39, 61 i 62 PoRD w przejrzystych kartach.',
        ctaLabelPl: 'Otwórz Ściągę Wymiarów i DMC',
      ),
    ),
    20: OskModulePedagogyPack(
      moduleNumber: 20,
      simpleMentalModelPl:
          'Zadanie 1 na placu WORD zdajesz bez stresu dzięki regule „Fotel → Zagłówek → Lusterka → Pasy → Drzwi”! Pod maską losujesz tylko 1 z 5 rzeczy (olej silnikowy, płyn chłodzący, hamulcowy, spryskiwaczy lub klakson) + 1 z 9 świateł zewnętrznych. W czasie jazdy pamiętaj: CZERWONA kontrolka na desce = zagrożenie życia lub zatarcia silnika (natychmiast bezpiecznie stań!), ŻÓŁTA = ostrzeżenie/usterka (jedź ostrożnie do serwisu), ZIELONA/NIEBIESKA = informacja! A w Eco-Drivingu hamując silnikiem (na biegu bez gazu) spalasz dokładnie ZERO litrów paliwa (0,0 l/100 km)!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Kolejność na placu WORD', valuePl: '1. Fotel -> 2. Zagłówek -> 3. Lusterka -> 4. Pasy'),
        OskQuickFactPill(labelPl: 'Bieżnik opony (PL)', valuePl: 'Min. 1,6 mm (i zakaz różnych rzeźb na 1 osi!)'),
        OskQuickFactPill(labelPl: 'Kontrolki: Czerwona vs Żółta', valuePl: 'Czerwona = STOP natychmiast! • Żółta = ostrzeżenie'),
        OskQuickFactPill(labelPl: 'Hamowanie silnikiem', valuePl: 'Spalanie = 0,0 l/100 km (na biegu bez gazu!)'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm20_sc1',
          titlePl: 'Zadanie 1 na placu WORD: „Proszę sprawdzić poziom oleju w silniku oraz światło przeciwmgłowe tylne”',
          cockpitSituationPl:
              'Stajesz na placu manewrowym WORD przed egzaminatorem. Komputer wylosował sprawdzenie poziomu oleju silnikowego oraz działania tylnego światła przeciwmgłowego.',
          decisionPromptPl: 'Jak krok po kroku pokazujesz oba elementy, żeby zaliczyć Zadanie 1 w 60 sekund?',
          amateurMistakePl:
              'Wskazanie samego korka wlewu oleju zamiast bagnetu (wskaźnika prętowego!) albo próba włączenia tylnego przeciwmgłowego bez włączenia zapłonu i świateł mijania!',
          proDriverStepsPl: <String>[
            '1. Olej silnikowy: otwierasz maskę, wskazujesz BAGNET (żółte/pomarańczowe oczko) i mówisz: „Wyciągam bagnet, wycieram do czysta, wkładam do oporu, wyciągam ponownie — ślad oleju musi być między MIN a MAX”.',
            '2. Tylne przeciwmgłowe: przekręcasz zapłon, włączasz światła MIJANIA, a następnie włącznik tylnego przeciwmgłowego (zapala się pomarańczowa kontrolka na desce).',
            '3. Wychodzisz z auta i sprawdzasz fizycznie z tyłu, czy świeci mocna czerwona lampa przeciwmgłowa (w wielu autach jest fabrycznie tylko jedna — po lewej stronie!).',
          ],
          whyItWorksPl:
              'Korek na górze silnika służy tylko do dolewania oleju — poziom w misce olejowej mierzy wyłącznie bagnet (lub komputer pokładowy).',
        ),
        OskPracticalRoadScenario(
          id: 'm20_sc2',
          titlePl: 'Awaryjne hamowanie z systemem ABS przed wybiegającą sarną',
          cockpitSituationPl:
              'Podczas jazdy 80 km/h na drogę wyskakuje przeszkoda. Wciskasz hamulec i nagle pedał hamulca zaczyna głośno chrobotać i mocno bić (pulsować) w Twoją stopę.',
          decisionPromptPl: 'Odpuszczasz hamulec ze strachu przed awarią czy dociskasz go z całej siły razem ze sprzęgłem?',
          amateurMistakePl:
              'Odruchowe puszczenie pedału hamulca lub hamowanie „pulsacyjne” w aucie z ABS — wydłużasz drogę hamowania o kilkanaście metrów!',
          proDriverStepsPl: <String>[
            '1. Rozpoznajesz prawidłowe działanie systemu ABS — chrobotanie i bicie w pedał oznacza, że zawory odblokowują koła kilkanaście razy na sekundę.',
            '2. Dociskasz pedał hamulca Z CAŁEJ SIŁY do podłogi (i wciskasz sprzęgło w manualu, by nie zdusić silnika) — NIE odpuszczasz!',
            '3. Ponieważ koła dzięki ABS nie są zablokowane, możesz jednocześnie płynnie ominąć przeszkodę kierownicą.',
          ],
          whyItWorksPl:
              'Głównym zadaniem ABS jest zachowanie sterowności pojazdu w trakcie pełnego hamowania awaryjnego.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/practical-exam',
        badgeLabelPl: 'Pod Maską 1:1',
        titlePl: 'Interaktywny Trener Zadania 1: Pod Maską + Atlas 5 Aut Egzaminacyjnych WORD',
        descriptionPl:
            'Klikaj zbiorniczki pod maską i sprawdź dokładne rozmieszczenie płynów w autach ze swojego WORD.',
        ctaLabelPl: 'Ćwicz Zadanie 1 Pod Maską',
      ),
    ),
    21: OskModulePedagogyPack(
      moduleNumber: 21,
      simpleMentalModelPl:
          'Ratownictwo ERC 2026 to prosty schemat 4 kroków: 1) BEZPIECZEŃSTWO (własne auto + awaryjne + kamizelka + trójkąt 100 / 30–50 / 1 m + wyłącz zapłon we wraku!), 2) PRZYTOMNOŚĆ I ODDECH przez max 10 sekund (Wzrok-Słuch-Czucie: min. 2 normalne oddechy; pojedyncze chrapnięcie agonalne = BRAK oddechu!), 3) 112 (nigdy nie rozłączaj się pierwszy!) + RKO: u dorosłego od razu 30 uciśnięć : 2 wdechy (5–6 cm, 100–120/min), a u DZIECKA/NIEMOWLĘCIA zacznij od 5 WDECHÓW ratowniczych! 4) Jeśli oddycha normalnie -> pozycja boczna i kontrola co 1 minutę!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Ocena oddechu', valuePl: 'Max 10 sekund (min. 2 oddechy; agonalny = RKO!)'),
        OskQuickFactPill(labelPl: 'RKO Dorosły', valuePl: '30 : 2 • głębokość 5–6 cm • tempo 100–120/min'),
        OskQuickFactPill(labelPl: 'RKO Dziecko / Niemowlę', valuePl: 'START od 5 wdechów! • głębokość 1/3 klatki'),
        OskQuickFactPill(labelPl: 'Kask motocyklisty / Rautek', valuePl: 'Tylko przy zagrożeniu życia / braku oddechu!'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm21_sc1',
          titlePl: 'Nieprzytomny kierowca wydaje pojedyncze, charczące westchnienie co 12 sekund',
          cockpitSituationPl:
              'Po zabezpieczeniu miejsca wypadku odchylasz głowę nieprzytomnego kierowcy (czoło–żuchwa) i przez 10 sekund oceniasz oddech. W 7. sekundzie poszkodowany raz głośno „łapie powietrze jak ryba”, po czym zapada cisza.',
          decisionPromptPl: 'Układasz go na boku (bo wydał westchnienie) czy zaczynasz RKO 30:2?',
          amateurMistakePl:
              'Ułożenie w pozycji bocznej z myślą „przecież raz westchnął, więc oddycha” — poszkodowany umrze w ciągu kilku minut z powodu zatrzymania krążenia!',
          proDriverStepsPl: <String>[
            '1. Rozpoznajesz ODDECH AGONALNY — pojedyncze, nieregularne westchnienia to klasyczny objaw nagłego zatrzymania krążenia (brak min. 2 prawidłowych oddechów w 10 s!).',
            '2. Wzywasz 112 (w trybie głośnomówiącym) i prosisz świadka o przyniesienie AED.',
            '3. Natychmiast układasz dłonie na środku klatki piersiowej i rozpoczynasz 30 uciśnięć (5–6 cm, 100–120/min) : 2 wdechy!',
          ],
          whyItWorksPl:
              'Oddech agonalny to jedynie gasnący odruch pnia mózgu przy zatrzymanym sercu — tylko uciśnięcia mostka pompują krew do mózgu.',
        ),
        OskPracticalRoadScenario(
          id: 'm21_sc2',
          titlePl: 'Wypadek motocyklisty — przytomny vs nieoddychający (kiedy ruszać kask?)',
          cockpitSituationPl:
              'Motocyklista leży na jezdni po kolizji. Scenariusz A: jest nieprzytomny, ale przez uniesiony wizjer wyczuwasz równy, spokojny oddech (3 oddechy w 10 s). Scenariusz B: nie reaguje i NIE oddycha.',
          decisionPromptPl: 'W którym scenariuszu zdejmujesz mu kask z głowy?',
          amateurMistakePl:
              'Zrywanie kasku z głowy każdego motocyklisty zaraz po wypadku — grozi uszkodzeniem rdzenia kręgowego w odcinku szyjnym!',
          proDriverStepsPl: <String>[
            '1. Scenariusz A (oddycha prawidłowo): NIE ZDEJMUJESZ KASKU! Uchylasz tylko szybkę (wizjer), stabilizujesz głowę i czekasz na pogotowie.',
            '2. Scenariusz B (brak oddechu lub wymioty/krwotok z ust): MUSISZ zdjąć kask — życie i oddech mają absolutny priorytet!',
            '3. Kask zdejmujesz najlepiej WE DWIE OSOBY: jedna cały czas stabilizuje szyję i żuchwę od dołu, druga rozpina pasek i powoli zsuwa kask w osi ciała, po czym zaczynacie RKO.',
          ],
          whyItWorksPl:
              'W zamkniętym kasku integralnym nie da się udrożnić dróg oddechowych ani bezpiecznie prowadzić resuscytacji.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/osk/first-aid',
        badgeLabelPl: 'Metronom 110 BPM + AED',
        titlePl: 'Interaktywny Trener Pierwszej Pomocy: Rytm RKO 30:2 i Symulator AED',
        descriptionPl:
            'Poczuj tempo 110 uciśnięć/min, przyklej elektrody AED na tułowiu i rozwiąż 7 scenariuszy wypadku.',
        ctaLabelPl: 'Uruchom Trener RKO i AED',
      ),
    ),
    22: OskModulePedagogyPack(
      moduleNumber: 22,
      simpleMentalModelPl:
          'Cztery twarde granice prawa dla kierowcy 2026: 1) DOKUMENTY — w Polsce jeździsz bez plastiku (CEPiK / mObywatel), ale za granicę MUSISZ zabrać fizyczne prawo jazdy, dowód rejestracyjny i OC! 2) BADANIA SKP „3–2–1” — nowe auto po 3 latach, potem 2, potem co rok (ale auto z gazem LPG, TAXI i „L” co 1 rok od nowości!). 3) ALKOHOL — 0,2–0,5‰ to wykroczenie (stan po użyciu), a > 0,5‰ to przestępstwo (stan nietrzeźwości, do 3 lat więzienia!). 4) PUNKTY — w 1. roku masz limit tylko 20 pkt (bez kursu redukującego!), a 3-miesięczną utratę prawka dostajesz za > +50 km/h w obszarze zabudowanym!',
      quickFacts: <OskQuickFactPill>[
        OskQuickFactPill(labelPl: 'Alkohol we krwi', valuePl: '0,2–0,5‰ wykroczenie • > 0,5‰ przestępstwo (KK)!'),
        OskQuickFactPill(labelPl: 'Punkty karne', valuePl: '1. rok: max 20 pkt (po roku 24) • Kasowanie: 1 rok od opłacenia!'),
        OskQuickFactPill(labelPl: 'Zatrzymanie na 3 mies.', valuePl: '> +50 km/h w D-42 LUB przewóz > +2 osób (od +3!)'),
        OskQuickFactPill(labelPl: 'Egzamin WORD', valuePl: '20 TAK/NIE (20s+15s) + 12 ABC (50s) • Zalicza 68 / 74 pkt'),
      ],
      practicalScenarios: <OskPracticalRoadScenario>[
        OskPracticalRoadScenario(
          id: 'm22_sc1',
          titlePl: 'Świeżo upieczony kierowca (6 mies. stażu) i 21 punktów karnych',
          cockpitSituationPl:
              'Pół roku po zdaniu egzaminu kierowca popełnia błąd przed pasami (15 pkt) oraz przekracza prędkość (7 pkt) — łącznie ma na koncie 22 punkty karne i chce zapisać się do WORD na kurs redukujący 6 punktów.',
          decisionPromptPl: 'Czy w pierwszym roku posiadania prawa jazdy może zbić 6 punktów kursem w WORD?',
          amateurMistakePl:
              'Wiara, że w pierwszym roku od wydania prawa jazdy limit wynosi 24 pkt albo że można pójść na kurs redukujący punkty.',
          proDriverStepsPl: <String>[
            '1. W okresie 1 roku od wydania po raz pierwszy prawa jazdy Twój maksymalny limit to TYLKO 20 PUNKTÓW KARNYCH!',
            '2. Kierowca w 1. roku ma ustawowy zakaz udziału w kursie reedukacyjnym redukującym 6 pkt.',
            '3. Przekroczenie 20 pkt w pierwszym roku skutkuje CAŁKOWITYM COFNIĘCIEM UPRAWNIEŃ — trzeba od zera odbyć kurs w OSK i zdać WORD!',
          ],
          whyItWorksPl:
              'Zaostrzony próg 20 punktów w pierwszym roku chroni początkujących kierowców przed brawurą tuż po odebraniu dokumentu.',
        ),
        OskPracticalRoadScenario(
          id: 'm22_sc2',
          titlePl: 'Weekendowy wyjazd samochodem do Czech lub Niemiec z samym telefonem (mObywatel)',
          cockpitSituationPl:
              'Na co dzień w Polsce nie nosisz portfela — korzystasz z mObywatela. W sobotę spontanicznie przekraczasz granicę w Cieszynie lub Zgorzelcu na zakupy po czeskiej/niemieckiej stronie.',
          decisionPromptPl: 'Czy aplikacja mObywatel i polski CEPiK wystarczą podczas kontroli drogowej za granicą?',
          amateurMistakePl:
              'Wyjazd za granicę bez fizycznych dokumentów („przecież jesteśmy w Unii Europejskiej i strefie Schengen!”).',
          proDriverStepsPl: <String>[
            '1. Zwolnienie z wożenia dokumentów (CEPiK) oraz polska aplikacja mObywatel obowiązują WYŁĄCZNIE na terytorium Rzeczypospolitej Polskiej!',
            '2. Przed każdym przekroczeniem granicy (nawet na 5 km do Czech, Słowacji czy Niemiec) wkładasz do portfela FIZYCZNE prawo jazdy, FIZYCZNY dowód rejestracyjny i potwierdzenie polisy OC.',
            '3. Sprawdzasz też wyposażenie wymagane w kraju docelowym (np. kamizelki dla pasażerów, apteczka DIN).',
          ],
          whyItWorksPl:
              'Zagraniczny patrol policji nie ma dostępu online do wewnętrznej polskiej bazy CEPiK do weryfikacji zatrzymanych dokumentów.',
        ),
      ],
      interactiveLab: OskModuleInteractiveLabSpec(
        routePath: '/compendium/penalty-simulator',
        badgeLabelPl: 'Taryfikator & Recydywa 2×',
        titlePl: 'Symulator Punktów Karnych, Mandatów i Recydywy Drogowej 2026',
        descriptionPl:
            'Przetestuj na żywo podwójne mandaty w recydywie (do 5000 zł), utratę prawka za >50 km/h i limit 20 pkt młodego kierowcy.',
        ctaLabelPl: 'Uruchom Symulator Punktów i Mandatów 2026',
      ),
    ),
  };
}
