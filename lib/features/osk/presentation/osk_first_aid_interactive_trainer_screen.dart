import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';

/// Zakładki główne modułu Pierwszej Pomocy Przedmedycznej OSK.
enum FirstAidTrainerTab {
  cprMetronome,
  aedSimulator,
  accidentSimulator,
}

/// Etap interaktywnej obsługi defibrylatora AED.
enum AedSimulationStage {
  placePads,
  analyzingRhythm,
  shockAdvised,
  shockDelivered,
}

/// Aktualna faza cyklu resuscytacji krążeniowo-oddechowej 30:2.
enum CprCyclePhase {
  compressions,
  rescueBreaths,
}

/// Model pojedynczego kroku decyzyjnego w scenariuszu wypadku drogowego.
@immutable
class FirstAidDecisionStep {
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String legalAndMedicalExplanation;

  const FirstAidDecisionStep({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.legalAndMedicalExplanation,
  });
}

/// Model scenariusza ratowniczego na miejscu wypadku drogowego.
@immutable
class FirstAidAccidentScenario {
  final String id;
  final int stepOrder;
  final String title;
  final String subtitle;
  final String situationBrief;
  final IconData icon;
  final List<String> protocolChecklist;
  final List<FirstAidDecisionStep> decisions;

  const FirstAidAccidentScenario({
    required this.id,
    required this.stepOrder,
    required this.title,
    required this.subtitle,
    required this.situationBrief,
    required this.icon,
    required this.protocolChecklist,
    required this.decisions,
  });
}

/// 7 obowiązkowych scenariuszy ratowniczych zgodnych z ERC i programem OSK (4h).
const List<FirstAidAccidentScenario> kOskFirstAidScenarios = [
  FirstAidAccidentScenario(
    id: 'scene_safety',
    stepOrder: 1,
    title: '1. Zabezpieczenie miejsca wypadku',
    subtitle: 'Bezpieczeństwo własne, trójkąt, światła i zapłon',
    situationBrief:
        'Jesteś świadkiem zderzenia dwóch samochodów poza obszarem zabudowanym (droga jednojezdniowa). Przed Tobą stoi rozbite auto, z którego wydobywa się lekki dym spod maski.',
    icon: Icons.warning_amber_rounded,
    protocolChecklist: [
      'Zatrzymaj pojazd w bezpiecznym miejscu i włącz światła awaryjne.',
      'Załóż kamizelkę odblaskową PRZED wyjściem z samochodu.',
      'Ustaw trójkąt ostrzegawczy: 30–50 m poza obszarem zabudowanym (100 m na autostradzie/ekspresowej, za autem w mieście).',
      'Wyłącz zapłon w rozbitym pojeździe, zaciągnij hamulec postojowy i oceń zagrożenia (wyciek paliwa, ruch).',
    ],
    decisions: [
      FirstAidDecisionStep(
        prompt:
            'Którą czynność musisz wykonać w pierwszej kolejności po zatrzymaniu własnego auta?',
        options: [
          'Włączyć światła awaryjne i założyć kamizelkę odblaskową przed wyjściem na jezdnię',
          'Natychmiast wyciągnąć kierowcę z rozbitego pojazdu bez rozglądania się',
          'Najpierw zadzwonić po lawetę i zrobić zdjęcia do ubezpieczenia',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Zasada nr 1 ratownictwa: własne bezpieczeństwo ratownika. Kamizelka i światła awaryjne chronią Cię przed potrąceniem przez nadjeżdżające pojazdy.',
      ),
      FirstAidDecisionStep(
        prompt:
            'W jakiej odległości za rozbitym autem ustawiasz trójkąt ostrzegawczy poza obszarem zabudowanym?',
        options: [
          'Bezpośrednio za zderzakiem (do 1 m)',
          '30–50 metrów za pojazdem',
          'Dokładnie 150 metrów za pojazdem',
        ],
        correctIndex: 1,
        legalAndMedicalExplanation:
            'PoRD art. 50: poza obszarem zabudowanym trójkąt ustawia się w odległości 30–50 m (na autostradzie i drodze ekspresowej 100 m, a w obszarze zabudowanym za pojazdem lub na nim do 1 m wysokości).',
      ),
      FirstAidDecisionStep(
        prompt:
            'Co robisz po podejściu do rozbitego samochodu przed udzieleniem pomocy poszkodowanemu?',
        options: [
          'Wyłączam zapłon (wyjmuję kluczyk) i zaciągam hamulec postojowy',
          'Odpinam akumulator gołymi rękami, rozrywając klemy',
          'Otwieram korek chłodnicy, żeby schłodzić silnik',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Wyłączenie zapłonu odcina pompę paliwa i ogranicza ryzyko pożaru, a zaciągnięcie hamulca stabilizuje pojazd.',
      ),
    ],
  ),
  FirstAidAccidentScenario(
    id: 'emergency_call',
    stepOrder: 2,
    title: '2. Wezwanie pomocy (112 / 999)',
    subtitle: 'Prawidłowy meldunek dla dyspozytora medycznego',
    situationBrief:
        'Miejsce wypadku jest już zabezpieczone. Musisz jak najszybciej wezwać Zespół Ratownictwa Medycznego i straż pożarną pod numer 112 lub 999.',
    icon: Icons.phone_in_talk_rounded,
    protocolChecklist: [
      'Wybierz 112 (Centrum Powiadamiania Ratunkowego) lub 999 (Pogotowie Ratunkowe).',
      'Podaj kolejno: 1. GDZIE? (miejscowość, nr drogi, słupek pikietażowy/GPS), 2. CO się stało?, 3. ILU poszkodowanych?, 4. JAKI jest ich stan?, 5. KTO dzwoni i nr zwrotny.',
      'Uruchom tryb głośnomówiący, aby mieć wolne ręce do RKO.',
      'NIGDY nie rozłączaj się jako pierwszy — czekaj na potwierdzenie dyspozytora.',
    ],
    decisions: [
      FirstAidDecisionStep(
        prompt:
            'Od jakiej informacji bezwzględnie zaczynasz rozmowę z dyspozytorem 112 / 999?',
        options: [
          'Od dokładnej lokalizacji zdarzenia (GDZIE: miejscowość, droga, kilometr/słupek)',
          'Od podania swojego numeru PESEL i numeru rejestracyjnego auta',
          'Od opisu koloru i marki uszkodzonych samochodów',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Gdyby połączenie zostało przerwane, lokalizacja pozwala dyspozytorowi wysłać pomoc nawet bez dalszych szczegółów.',
      ),
      FirstAidDecisionStep(
        prompt:
            'Który zestaw informacji jest kompletny według standardu wezwania pomocy?',
        options: [
          'Gdzie, co się stało, ilu poszkodowanych, jaki jest ich stan, kto dzwoni',
          'Tylko prośba o karetkę i rozłączenie się, by nie blokować linii',
          'Wyłącznie imię i nazwisko kierowcy sprawcy',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Pięć filarów zgłoszenia (Gdzie – Co – Ilu – Jaki stan – Kto dzwoni) decyduje o liczbie wysyłanych karetek i udziale straży pożarnej.',
      ),
      FirstAidDecisionStep(
        prompt: 'Kiedy możesz zakończyć połączenie z dyspozytorem?',
        options: [
          'Natychmiast po podaniu adresu',
          'Dopiero gdy dyspozytor wyraźnie potwierdzi przyjęcie zgłoszenia i zakończy rozmowę',
          'Po 15 sekundach od wybrania numeru',
        ],
        correctIndex: 1,
        legalAndMedicalExplanation:
            'Dyspozytor może dopytać o kluczowe szczegóły (np. zakleszczenie, krwotok) lub prowadzić Cię instruktażem RKO przez telefon.',
      ),
    ],
  ),
  FirstAidAccidentScenario(
    id: 'consciousness_breathing',
    stepOrder: 3,
    title: '3. Ocena przytomności i oddechu (10 s)',
    subtitle: 'Zasada Wzrok – Słuch – Czucie i oddech agonalny',
    situationBrief:
        'Poszkodowany leży na bezpiecznym poboczu poza pojazdem. Nie porusza się i ma zamknięte oczy. Sprawdzasz jego funkcje życiowe.',
    icon: Icons.visibility_rounded,
    protocolChecklist: [
      'Sprawdź przytomność: głośno zapytaj „Czy mnie słyszysz?” i delikatnie potrząśnij za barki.',
      'Udrożnij drogi oddechowe: jedna ręka na czoło, dwa palce drugiej ręki pod żuchwę i odchyl głowę.',
      'Przez dokładnie 10 sekund oceniaj oddech metodą Wzrok – Słuch – Czucie.',
      'Prawidłowy oddech to min. 2 pełne oddechy w ciągu 10 s. Pojedyncze westchnienia (oddech agonalny) oznaczają ZATRZYMANIE KRĄŻENIA -> zacznij RKO 30:2!',
    ],
    decisions: [
      FirstAidDecisionStep(
        prompt:
            'Jak prawidłowo udrażniasz drogi oddechowe u nieprzytomnego bez podejrzenia urazu szyi?',
        options: [
          'Odchylam głowę ku tyłowi (ręka na czole) i unoszę żuchwę dwoma palcami',
          'Podkładam grubą poduszkę lub zwiniętą kurtkę pod głowę',
          'Przekręcam samą głowę mocno w bok bez unoszenia żuchwy',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'U nieprzytomnego wiotki język opada na tylną ścianę gardła. Rękoczyn czoło–żuchwa natychmiast przywraca drożność dróg oddechowych.',
      ),
      FirstAidDecisionStep(
        prompt:
            'Ile czasu trwa ocena oddechu metodą „Wzrok – Słuch – Czucie” i ile oddechów uznajemy za normę?',
        options: [
          '3 sekundy, wystarczy dowolne drgnięcie klatki piersiowej',
          'Dokładnie 10 sekund — prawidłowy oddech to co najmniej 2 oddechy w tym czasie',
          '60 sekund z przyłożonym lusterkiem do ust',
        ],
        correctIndex: 1,
        legalAndMedicalExplanation:
            'Wytyczne ERC: ocena trwa maksymalnie 10 sekund. Brak oddechu lub pojedyncze westchnienia (oddech agonalny) to wskazanie do natychmiastowego RKO 30:2.',
      ),
    ],
  ),
  FirstAidAccidentScenario(
    id: 'recovery_position',
    stepOrder: 4,
    title: '4. Nieprzytomny, ale oddycha prawidłowo',
    subtitle: 'Pozycja bezpieczna ustalona i kontrola co 1 minutę',
    situationBrief:
        'Po udrożnieniu dróg oddechowych w ciągu 10 sekund wyczułeś 3 spokojne, regularne oddechy. Poszkodowany nadal nie reaguje na głos ani dotyk.',
    icon: Icons.airline_seat_flat_rounded,
    protocolChecklist: [
      'Ułóż poszkodowanego w pozycji bezpiecznej (bocznej ustalonej), aby zapobiec zachłyśnięciu i zapadaniu języka.',
      'Upewnij się, że głowa jest lekko odchylona ku tyłowi, a usta skierowane ku podłożu.',
      'Chroń przed wychłodzeniem — okryj folią termiczną NRC (srebrną stroną do ciała).',
      'Kontroluj oddech poszkodowanego CO 1 MINUTĘ aż do przyjazdu karetki.',
    ],
    decisions: [
      FirstAidDecisionStep(
        prompt:
            'Jakie postępowanie jest właściwe wobec nieprzytomnego z prawidłowym oddechem (brak przeciwwskazań urazowych)?',
        options: [
          'Rozpocząć uciśnięcia klatki piersiowej 30:2 na wszelki wypadek',
          'Ułożyć w pozycji bezpiecznej ustalonej i regularnie kontrolować oddech',
          'Podać wodę do picia i posadzić na krawężniku',
        ],
        correctIndex: 1,
        legalAndMedicalExplanation:
            'Osobie oddychającej nie wykonujemy RKO. Pozycja bezpieczna utrzymuje drożność dróg oddechowych i chroni przed zakrztuszeniem.',
      ),
      FirstAidDecisionStep(
        prompt:
            'Co ile minut musisz ponownie sprawdzać oddech poszkodowanego w pozycji bezpiecznej?',
        options: [
          'Co 1 minutę',
          'Co 15 minut',
          'Nie trzeba sprawdzać aż do przyjazdu karetki',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Stan poszkodowanego może się gwałtownie pogorszyć — kontrola co 1 minutę pozwala natychmiast wykryć zatrzymanie oddechu i przejść do RKO.',
      ),
    ],
  ),
  FirstAidAccidentScenario(
    id: 'motorcycle_bleeding',
    stepOrder: 5,
    title: '5. Motocyklista (kask) i masywny krwotok',
    subtitle: 'Zdejmowanie kasku oraz tamowanie krwawienia zagrażającego życiu',
    situationBrief:
        'Uczestnikiem wypadku jest motocyklista. Z rany na udzie pulsująco wypływa jasnoczerwona krew, a poszkodowany nie reaguje na głos.',
    icon: Icons.sports_motorsports_rounded,
    protocolChecklist: [
      'KASK MOTOCYKLOWY: Nie zdejmuj, jeśli motocyklista jest przytomny i oddycha swobodnie. ZDEJMIJ kask, jeśli jest nieprzytomny i nie oddycha lub ma niedrożne drogi oddechowe (optymalnie w 2 osoby ze stabilizacją szyi).',
      'MASYWNY KRWOTOK: Priorytet — natychmiastowy, mocny ucisk bezpośredni na ranę przez jałowy opatrunek lub gazę.',
      'Jeśli krwotok z kończyny nie ustępuje mimo opatrunku uciskowego -> załóż opaskę uciskową 5–7 cm powyżej rany (nigdy na stawie!) i zapisz godzinę założenia.',
      'Po zatamowaniu krwotoku kontynuuj ocenę przytomności/oddechu i RKO 30:2 w razie zatrzymania krążenia.',
    ],
    decisions: [
      FirstAidDecisionStep(
        prompt: 'Kiedy MUSISZ zdjąć kask poszkodowanemu motocykliście?',
        options: [
          'Zawsze, niezależnie od stanu poszkodowanego',
          'Gdy jest nieprzytomny i nie oddycha lub ma niedrożne drogi oddechowe (wymioty, krwawienie z ust)',
          'Nigdy — kask może zdjąć wyłącznie lekarz w szpitalu',
        ],
        correctIndex: 1,
        legalAndMedicalExplanation:
            'Bez zdjęcia kasku u nieprzytomnego z zatrzymaniem oddechu nie ocenisz skutecznie oddechu ani nie wykonasz oddechów ratowniczych. Jeśli jednak jest przytomny i oddycha swobodnie — kask zostawiamy.',
      ),
      FirstAidDecisionStep(
        prompt:
            'Jak prawidłowo tamujesz masywny krwotok z rany na kończynie w pierwszej sekundzie działania?',
        options: [
          'Stosuję bezpośredni, silny ucisk na ranę (jałowy opatrunek / rękawiczki) i zakładam opatrunek uciskowy',
          'Przemywam ranę wodą utlenioną i czekam na karetkę',
          'Zakładam luźny bandaż elastyczny poniżej rany',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Bezpośredni ucisk na miejsce krwawienia to najszybszy sposób ratowania życia przy krwotoku tętniczym. W skrajnych przypadkach na kończynie stosuje się opaskę uciskową 5–7 cm powyżej rany z zapisaniem godziny.',
      ),
    ],
  ),
  FirstAidAccidentScenario(
    id: 'choking_heimlich',
    stepOrder: 6,
    title: '6. Zadławienie (5 uderzeń + chwyt Heimlicha)',
    subtitle: '5 uderzeń w okolicę międzyłopatkową i 5 uciśnięć nadbrzusza',
    situationBrief:
        'Pasażer podczas postoju na parkingu nagle chwyta się obiema rękami za szyję, nie może mówić, nie kaszle i nie potrafi nabrać powietrza (całkowita niedrożność dróg oddechowych).',
    icon: Icons.front_hand_rounded,
    protocolChecklist: [
      'Jeśli poszkodowany kaszle efektywnie — zachęcaj go do kaszlu i NIE uderzaj w plecy (częściowa niedrożność).',
      'Przy całkowitej niedrożności (nie mówi, nie kaszle): pochyl poszkodowanego do przodu i wykonaj 5 energicznych uderzeń nadgarstkiem w okolicę międzyłopatkową.',
      'Jeśli 5 uderzeń nie usunęło ciała obcego — wykonaj 5 uciśnięć nadbrzusza (chwyt Heimlicha): stań za nim, obejmij w pasie, zaciśnij pięść między pępkiem a mostkiem i pociągnij mocno do siebie i ku górze.',
      'Stosuj naprzemiennie 5 uderzeń międzyłopatkowych i 5 uciśnięć nadbrzusza (u kobiet w ciąży/otyłych: uciśnięcia klatki piersiowej). W razie utraty przytomności: 112 i RKO 30:2.',
    ],
    decisions: [
      FirstAidDecisionStep(
        prompt:
            'Poszkodowany nie może mówić ani kaszleć. Jaką sekwencję ratunkową stosujesz naprzemiennie?',
        options: [
          '5 uderzeń w okolicę międzyłopatkową + 5 uciśnięć nadbrzusza (chwyt Heimlicha)',
          'Podanie szklanki wody i położenie na wznak z uniesionymi nogami',
          'Wyłącznie 30 uciśnięć klatki piersiowej na stojąco',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Wytyczne ERC: przy ciężkim zadławieniu u przytomnego dorosłego wykonujemy naprzemiennie 5 uderzeń w okolicę międzyłopatkową (przy pochyleniu tułowia do przodu) oraz 5 uciśnięć nadbrzusza (chwyt Heimlicha).',
      ),
      FirstAidDecisionStep(
        prompt:
            'Co robisz, jeśli mimo 5 uderzeń międzyłopatkowych i 5 uciśnięć nadbrzusza poszkodowany traci przytomność?',
        options: [
          'Kontynuuję chwyt Heimlicha na siedząco przez kolejne 5 minut',
          'Bezpiecznie układam go na plecach, wzywam 112 i natychmiast rozpoczynam RKO 30:2',
          'Czekam bez ruchu, aż ciało obce samo się przesunie',
        ],
        correctIndex: 1,
        legalAndMedicalExplanation:
            'Utrata przytomności w zadławieniu wymaga natychmiastowego wezwania pogotowia (112/999) i rozpoczęcia resuscytacji krążeniowo-oddechowej (RKO 30:2) — uciśnięcia klatki piersiowej generują wysokie ciśnienie w drogach oddechowych.',
      ),
    ],
  ),
  FirstAidAccidentScenario(
    id: 'burns_first_aid',
    stepOrder: 7,
    title: '7. Oparzenia (chłodzenie 15–20°C i zakazy)',
    subtitle: 'Chłodzenie 15–20 min oraz zakaz zrywania ubrania i maści',
    situationBrief:
        'Kierowca po odkręceniu korka gorącego płynu chłodniczego doznał rozległego oparzenia II stopnia przedramienia i dłoni. Rękaw koszuli miejscami wtopił się w skórę, pojawiły się pęcherze.',
    icon: Icons.local_fire_department_rounded,
    protocolChecklist: [
      'Chłodź oparzoną okolicę bieżącą letnią wodą (~15–20°C) przez 15–20 minut — NIGDY nie używaj lodu ani lodowatej wody (ryzyko odmrożenia i pogłębienia martwicy).',
      'ZAKAZ ZRYWANIA WTOPIENIA: nie odrywaj wtopionego ubrania od rany — ostrożnie rozetnij i usuń wyłącznie luźną odzież dookoła.',
      'ZAKAZ MAŚCI I PĘCHERZY: nigdy nie smaruj oparzenia maściami, kremami, masłem, olejem ani białkiem jaja oraz nie przekłuwaj pęcherzy.',
      'Zdejmij pierścionki i zegarek przed wystąpieniem obrzęku; po schłodzeniu załóż jałowy suchy lub hydrożelowy opatrunek i chroń przed wychłodzeniem (folia NRC).',
    ],
    decisions: [
      FirstAidDecisionStep(
        prompt:
            'Jaką temperaturę wody i czas chłodzenia stosujesz przy oparzeniu termicznym?',
        options: [
          'Chłodzenie letnią wodą (~15–20°C) przez 15–20 minut',
          'Okład z kostek lodu bezpośrednio na skórę przez 2 minuty',
          'Płukanie ciepłą wodą ok. 45°C przez 1 minutę',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Optymalne chłodzenie to bieżąca letnia woda o temperaturze ok. 15–20°C przez 15–20 minut. Woda lodowata lub lód powodują skurcz naczyń i wtórne niedokrwienie tkanek.',
      ),
      FirstAidDecisionStep(
        prompt:
            'Czego BEZWZGLĘDNIE NIE WOLNO robić z wtopionym ubraniem i raną oparzeniową?',
        options: [
          'Zrywać wtopionego ubrania, przekłuwać pęcherzy ani smarować rany maściami/tłuszczem',
          'Zdejmować zegarka i biżuterii z oparzonej dłoni przed obrzękiem',
          'Nakładać jałowego opatrunku po zakończeniu chłodzenia wodą',
        ],
        correctIndex: 0,
        legalAndMedicalExplanation:
            'Zrywanie wtopionego materiału uszkadza głębiej skórę i nasila krwawienie, a smarowanie maściami lub tłuszczem zatrzymuje ciepło w tkankach i zwiększa ryzyko ciężkiego zakażenia.',
      ),
    ],
  ),
];

/// Interaktywny Trener Pierwszej Pomocy Przedmedycznej i Metronom RKO 30:2.
///
/// Przeznaczony zarówno do samodzielnej nauki kursanta w domu, jak i do
/// obowiązkowych 4 godzin zajęć praktycznych z ratownikiem w sali OSK (16:9).
class OskFirstAidInteractiveTrainerScreen extends ConsumerStatefulWidget {
  final FirstAidTrainerTab initialTab;
  final int initialBpm;

  const OskFirstAidInteractiveTrainerScreen({
    super.key,
    this.initialTab = FirstAidTrainerTab.cprMetronome,
    this.initialBpm = 110,
  });

  @override
  ConsumerState<OskFirstAidInteractiveTrainerScreen> createState() =>
      _OskFirstAidInteractiveTrainerScreenState();
}

class _OskFirstAidInteractiveTrainerScreenState
    extends ConsumerState<OskFirstAidInteractiveTrainerScreen> {
  static const int _minBpm = 100;
  static const int _maxBpm = 120;
  static const int _compressionsTarget = 30;
  static const int _breathsTarget = 2;

  late FirstAidTrainerTab _activeTab;
  late int _bpm;

  // Stan metronomu RKO 30:2
  Timer? _metronomeTimer;
  Timer? _elapsedTimer;
  bool _isRunning = false;
  bool _soundPulseEnabled = true;
  CprCyclePhase _phase = CprCyclePhase.compressions;
  int _compressionCount = 0; // 0..30
  int _breathCount = 0; // 0..2
  int _completedCycles = 0;
  int _elapsedSeconds = 0;
  bool _pulseBeatActive = false;

  // Stan symulatora 7 scenariuszy wypadku
  int _selectedScenarioIndex = 0;
  final Map<String, Map<int, int>> _selectedAnswersByScenario = {};
  final Set<String> _completedScenarioIds = {};

  // Stan symulatora Defibrylatora AED
  AedSimulationStage _aedStage = AedSimulationStage.placePads;
  bool _aedRightClaviclePlaced = false;
  bool _aedLeftAxillaryPlaced = false;
  bool _aedShockBlinkOn = true;
  Timer? _aedAnalysisTimer;
  Timer? _aedBlinkTimer;

  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    _bpm = widget.initialBpm.clamp(_minBpm, _maxBpm);
  }

  @override
  void dispose() {
    _metronomeTimer?.cancel();
    _elapsedTimer?.cancel();
    _aedAnalysisTimer?.cancel();
    _aedBlinkTimer?.cancel();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  Duration get _compressionInterval =>
      Duration(milliseconds: (60000 / _bpm).round());

  void _toggleMetronome() {
    if (_isRunning) {
      _pauseMetronome();
    } else {
      _startMetronome();
    }
  }

  void _startMetronome() {
    _metronomeTimer?.cancel();
    _elapsedTimer?.cancel();

    setState(() {
      _isRunning = true;
      if (_phase == CprCyclePhase.compressions && _compressionCount == 0) {
        _compressionCount = 1;
        _pulseBeatActive = true;
      }
    });

    _triggerBeatFeedback(isBreathTransition: false);

    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSeconds++;
      });
    });

    _scheduleNextMetronomeTick();
  }

  void _scheduleNextMetronomeTick() {
    _metronomeTimer?.cancel();
    if (!_isRunning) return;

    final Duration delay = _phase == CprCyclePhase.compressions
        ? _compressionInterval
        : const Duration(milliseconds: 1500);

    _metronomeTimer = Timer(delay, () {
      if (!mounted || !_isRunning) return;
      _advanceMetronomeStep();
      _scheduleNextMetronomeTick();
    });
  }

  void _advanceMetronomeStep() {
    if (_phase == CprCyclePhase.compressions) {
      if (_compressionCount < _compressionsTarget) {
        setState(() {
          _compressionCount++;
          _pulseBeatActive = !_pulseBeatActive;
        });
        _triggerBeatFeedback(isBreathTransition: false);
      } else {
        setState(() {
          _phase = CprCyclePhase.rescueBreaths;
          _breathCount = 1;
          _pulseBeatActive = true;
        });
        _triggerBeatFeedback(isBreathTransition: true);
      }
    } else {
      if (_breathCount < _breathsTarget) {
        setState(() {
          _breathCount++;
          _pulseBeatActive = !_pulseBeatActive;
        });
        _triggerBeatFeedback(isBreathTransition: true);
      } else {
        setState(() {
          _completedCycles++;
          _phase = CprCyclePhase.compressions;
          _compressionCount = 1;
          _breathCount = 0;
          _pulseBeatActive = true;
        });
        _triggerBeatFeedback(isBreathTransition: false);
      }
    }
  }

  void _pauseMetronome() {
    _metronomeTimer?.cancel();
    _elapsedTimer?.cancel();
    setState(() {
      _isRunning = false;
      _pulseBeatActive = false;
    });
  }

  void _resetMetronome() {
    _metronomeTimer?.cancel();
    _elapsedTimer?.cancel();
    setState(() {
      _isRunning = false;
      _phase = CprCyclePhase.compressions;
      _compressionCount = 0;
      _breathCount = 0;
      _completedCycles = 0;
      _elapsedSeconds = 0;
      _pulseBeatActive = false;
    });
    HapticService.selectionClick();
  }

  void _updateBpm(int newBpm) {
    final int clamped = newBpm.clamp(_minBpm, _maxBpm);
    if (clamped == _bpm) return;
    setState(() {
      _bpm = clamped;
    });
    if (_isRunning && _phase == CprCyclePhase.compressions) {
      _scheduleNextMetronomeTick();
    }
  }

  void _triggerBeatFeedback({required bool isBreathTransition}) {
    final settings = ref.read(appSettingsProvider);
    if (settings.hapticsEnabled) {
      if (isBreathTransition) {
        HapticService.heavyImpact();
      } else {
        HapticService.mediumImpact();
      }
    }
    if (_soundPulseEnabled && settings.soundEnabled) {
      try {
        SystemSound.play(
          isBreathTransition ? SystemSoundType.alert : SystemSoundType.click,
        );
      } catch (_) {
        // Ignorujemy platformy bez wsparcia SystemSound.
      }
    }
  }

  void _selectDecisionAnswer(
    FirstAidAccidentScenario scenario,
    int decisionIndex,
    int optionIndex,
  ) {
    final Map<int, int> current = Map<int, int>.from(
      _selectedAnswersByScenario[scenario.id] ?? <int, int>{},
    );
    current[decisionIndex] = optionIndex;

    final bool isCorrect =
        scenario.decisions[decisionIndex].correctIndex == optionIndex;
    if (isCorrect) {
      HapticService.mediumImpact();
    } else {
      HapticService.heavyImpact();
    }

    final bool allCorrect = scenario.decisions.asMap().entries.every(
          (entry) => current[entry.key] == entry.value.correctIndex,
        );

    setState(() {
      _selectedAnswersByScenario[scenario.id] = current;
      if (allCorrect) {
        _completedScenarioIds.add(scenario.id);
      } else {
        _completedScenarioIds.remove(scenario.id);
      }
    });
  }

  String _formatElapsed(int totalSeconds) {
    final int mins = totalSeconds ~/ 60;
    final int secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:'
        '${secs.toString().padLeft(2, '0')}';
  }

  void _placeAedPad({required bool isRightClavicle}) {
    if (_aedStage != AedSimulationStage.placePads) return;
    HapticService.selectionClick();
    setState(() {
      if (isRightClavicle) {
        _aedRightClaviclePlaced = true;
      } else {
        _aedLeftAxillaryPlaced = true;
      }
    });
    if (_aedRightClaviclePlaced && _aedLeftAxillaryPlaced) {
      _startAedRhythmAnalysis();
    }
  }

  void _startAedRhythmAnalysis() {
    _aedAnalysisTimer?.cancel();
    _aedBlinkTimer?.cancel();
    setState(() {
      _aedStage = AedSimulationStage.analyzingRhythm;
      _aedShockBlinkOn = true;
    });

    _aedAnalysisTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _aedStage = AedSimulationStage.shockAdvised;
        _aedShockBlinkOn = true;
      });
      _triggerBeatFeedback(isBreathTransition: true);
      _aedBlinkTimer = Timer.periodic(const Duration(milliseconds: 450), (_) {
        if (!mounted || _aedStage != AedSimulationStage.shockAdvised) return;
        setState(() {
          _aedShockBlinkOn = !_aedShockBlinkOn;
        });
      });
    });
  }

  void _deliverAedShock() {
    if (_aedStage != AedSimulationStage.shockAdvised) return;
    _aedBlinkTimer?.cancel();
    HapticService.heavyImpact();
    setState(() {
      _aedStage = AedSimulationStage.shockDelivered;
      _aedShockBlinkOn = false;
    });
  }

  void _returnFromAedToCpr() {
    _aedAnalysisTimer?.cancel();
    _aedBlinkTimer?.cancel();
    setState(() {
      _activeTab = FirstAidTrainerTab.cprMetronome;
    });
    _startMetronome();
  }

  void _resetAedSimulator() {
    _aedAnalysisTimer?.cancel();
    _aedBlinkTimer?.cancel();
    HapticService.selectionClick();
    setState(() {
      _aedStage = AedSimulationStage.placePads;
      _aedRightClaviclePlaced = false;
      _aedLeftAxillaryPlaced = false;
      _aedShockBlinkOn = true;
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.space &&
        _activeTab == FirstAidTrainerTab.cprMetronome) {
      _toggleMetronome();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyR &&
        _activeTab == FirstAidTrainerTab.cprMetronome) {
      _resetMetronome();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.digit1) {
      setState(() => _activeTab = FirstAidTrainerTab.cprMetronome);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.digit2) {
      setState(() => _activeTab = FirstAidTrainerTab.aedSimulator);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.digit3) {
      setState(() => _activeTab = FirstAidTrainerTab.accidentSimulator);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bool isWide = MediaQuery.sizeOf(context).width >= 1024;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        key: const Key('osk_first_aid_trainer_screen'),
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.card,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 16,
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.errorSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.error.withValues(alpha: 0.3)),
                ),
                child: Icon(
                  Icons.medical_services_rounded,
                  color: colors.error,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pierwsza Pomoc Przedmedyczna & RKO 30:2',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Zajęcia z ratownikiem OSK (4h) • Standard ERC 100–120/min',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _completedScenarioIds.length ==
                            kOskFirstAidScenarios.length
                        ? colors.successSurface
                        : colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _completedScenarioIds.length ==
                              kOskFirstAidScenarios.length
                          ? colors.success.withValues(alpha: 0.4)
                          : colors.border,
                    ),
                  ),
                  child: Text(
                    'Scenariusze: ${_completedScenarioIds.length}/${kOskFirstAidScenarios.length}',
                    style: AppTypography.labelMedium.copyWith(
                      color: _completedScenarioIds.length ==
                              kOskFirstAidScenarios.length
                          ? colors.success
                          : colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              decoration: BoxDecoration(
                color: colors.card,
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TrainerTabButton(
                      key: const Key('tab_rko_metronome'),
                      label: 'Metronom RKO 30:2 ($_bpm BPM)',
                      icon: Icons.favorite_rounded,
                      selected: _activeTab == FirstAidTrainerTab.cprMetronome,
                      onTap: () => setState(
                        () => _activeTab = FirstAidTrainerTab.cprMetronome,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TrainerTabButton(
                      key: const Key('tab_aed_simulator'),
                      label: 'Defibrylator AED',
                      icon: Icons.bolt_rounded,
                      selected: _activeTab == FirstAidTrainerTab.aedSimulator,
                      onTap: () => setState(
                        () => _activeTab = FirstAidTrainerTab.aedSimulator,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TrainerTabButton(
                      key: const Key('tab_accident_simulator'),
                      label:
                          'Wypadek (${kOskFirstAidScenarios.length} Scenariuszy)',
                      icon: Icons.health_and_safety_rounded,
                      selected:
                          _activeTab == FirstAidTrainerTab.accidentSimulator,
                      onTap: () => setState(
                        () => _activeTab = FirstAidTrainerTab.accidentSimulator,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            child: switch (_activeTab) {
              FirstAidTrainerTab.cprMetronome =>
                _buildCprMetronomeView(colors, reduceMotion, isWide),
              FirstAidTrainerTab.aedSimulator =>
                _buildAedSimulatorView(colors, reduceMotion, isWide),
              FirstAidTrainerTab.accidentSimulator =>
                _buildAccidentSimulatorView(colors, isWide),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCprMetronomeView(
    AppColorExtension colors,
    bool reduceMotion,
    bool isWide,
  ) {
    final Widget metronomeStage = _buildMetronomeStageCard(colors, reduceMotion);
    final Widget instructionsCard = _buildErcProtocolCard(colors);

    return SingleChildScrollView(
      key: const Key('rko_metronome_view'),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: metronomeStage),
                    const SizedBox(width: 20),
                    Expanded(flex: 5, child: instructionsCard),
                  ],
                )
              : Column(
                  children: [
                    metronomeStage,
                    const SizedBox(height: 16),
                    instructionsCard,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildMetronomeStageCard(
    AppColorExtension colors,
    bool reduceMotion,
  ) {
    final bool isBreaths = _phase == CprCyclePhase.rescueBreaths;
    final Color activeAccent = isBreaths ? colors.secondary : colors.error;
    final Color activeSurface =
        isBreaths ? colors.surfaceElevated : colors.errorSurface;

    final String phaseHeadline = isBreaths
        ? '2 Oddechy Ratownicze (odchyl głowę, zatkaj nos – 2 wdechy po 1 sekundzie)'
        : 'Uciśnięcia Klatki Piersiowej (głębokość 5–6 cm, środek mostka)';

    final String mainCounter = isBreaths
        ? '$_breathCount / $_breathsTarget'
        : '$_compressionCount / $_compressionsTarget';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isRunning
              ? activeAccent.withValues(alpha: 0.6)
              : colors.border,
          width: _isRunning ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatusChip(
                    label: '$_bpm BPM',
                    color: colors.primary,
                    surface: colors.surfaceElevated,
                  ),
                  _StatusChip(
                    key: const Key('rko_cycles_chip'),
                    label: 'Cykle 30:2: $_completedCycles',
                    color: colors.success,
                    surface: colors.successSurface,
                  ),
                ],
              ),
              _StatusChip(
                label: 'Czas: ${_formatElapsed(_elapsedSeconds)}',
                color: colors.textSecondary,
                surface: colors.surfaceElevated,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            key: const Key('rko_phase_banner'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: activeSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: activeAccent.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(
                  isBreaths ? Icons.air_rounded : Icons.favorite_rounded,
                  color: activeAccent,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    phaseHeadline,
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Semantics(
              label: isBreaths
                  ? 'Oddechy ratownicze $_breathCount z $_breathsTarget'
                  : 'Uciśnięcie $_compressionCount z $_compressionsTarget',
              child: AnimatedScale(
                scale: (_isRunning && _pulseBeatActive && !reduceMotion)
                    ? 0.94
                    : 1.0,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                child: Container(
                  key: const Key('rko_sternum_pulse_circle'),
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: activeSurface,
                    border: Border.all(
                      color: activeAccent,
                      width: _isRunning && _pulseBeatActive ? 6 : 3,
                    ),
                    boxShadow: _isRunning
                        ? [
                            BoxShadow(
                              color: activeAccent.withValues(alpha: 0.22),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isBreaths
                            ? Icons.air_rounded
                            : Icons.pan_tool_alt_rounded,
                        size: 46,
                        color: activeAccent,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        mainCounter,
                        key: const Key('rko_main_counter_text'),
                        style: AppTypography.displayMedium.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isBreaths ? 'WDECHY (1 s)' : 'GŁĘBOKOŚĆ 5–6 CM',
                        style: AppTypography.labelMedium.copyWith(
                          color: activeAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: isBreaths
                  ? (_breathCount / _breathsTarget).clamp(0.0, 1.0)
                  : (_compressionCount / _compressionsTarget).clamp(0.0, 1.0),
              backgroundColor: colors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(activeAccent),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    key: const Key('rko_metronome_toggle_btn'),
                    onPressed: _toggleMetronome,
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          _isRunning ? colors.warning : colors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Icon(
                      _isRunning
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      _isRunning ? 'Pauza [Spacja]' : 'Start RKO 30:2',
                      style: AppTypography.labelLarge.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  key: const Key('rko_metronome_reset_btn'),
                  onPressed: _resetMetronome,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.textPrimary,
                    side: BorderSide(color: colors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Reset [R]'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tempo uciśnięć (standard ERC: 100–120/min):',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$_bpm BPM',
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  key: const Key('rko_bpm_slider'),
                  value: _bpm.toDouble(),
                  min: _minBpm.toDouble(),
                  max: _maxBpm.toDouble(),
                  divisions: _maxBpm - _minBpm,
                  label: '$_bpm BPM',
                  onChanged: (value) => _updateBpm(value.round()),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sygnał dźwiękowy kliku metronomu',
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Switch.adaptive(
                      value: _soundPulseEnabled,
                      onChanged: (val) =>
                          setState(() => _soundPulseEnabled = val),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErcProtocolCard(AppColorExtension colors) {
    final List<({String title, String detail, IconData icon})> rules = [
      (
        title: 'Miejsce ucisku: środek klatki piersiowej',
        detail:
            'Ułóż nadgarstek jednej dłoni na dolnej połowie mostka, drugą dłoń spleć na pierwszej. Ramiona wyprostowane prostopadle do klatki.',
        icon: Icons.center_focus_strong_rounded,
      ),
      (
        title: 'Głębokość 5–6 cm i pełna relaksacja',
        detail:
            'Uciskaj na głębokość 5–6 cm (nie więcej niż 6 cm) i po każdym uciśnięciu pozwól klatce piersiowej całkowicie wrócić do pozycji wyjściowej.',
        icon: Icons.height_rounded,
      ),
      (
        title: '2 Oddechy Ratownicze po 30 uciśnięciach',
        detail:
            'Odchyl głowę, zatkaj skrzydełka nosa, obejmij szczelnie usta poszkodowanego i wykonaj 2 wdechy po ok. 1 sekundzie (obserwuj uniesienie klatki).',
        icon: Icons.air_rounded,
      ),
      (
        title: 'Defibrylator AED i bezpieczeństwo',
        detail:
            'Jeśli jest druga osoba — wyślij ją po AED. Przerwy w uciśnięciach nie mogą przekraczać 10 sekund.',
        icon: Icons.bolt_rounded,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wytyczne ERC — Technika RKO na fantomie OSK',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Utrzymuj równy rytm 110 uciśnięć na minutę podczas 4-godzinnych ćwiczeń z ratownikiem medycznym.',
            style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 16),
          for (final rule in rules) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(rule.icon, color: colors.primary, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rule.title,
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rule.detail,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAedSimulatorView(
    AppColorExtension colors,
    bool reduceMotion,
    bool isWide,
  ) {
    final String voicePrompt = switch (_aedStage) {
      AedSimulationStage.placePads =>
        'Odsłoń klatkę piersiową pacjenta. Naklej 2 elektrody zgodnie ze schematem.',
      AedSimulationStage.analyzingRhythm =>
        'Trwa analiza rytmu – nie dotykaj pacjenta',
      AedSimulationStage.shockAdvised =>
        'Zalecane wyładowanie – wciśnij migający przycisk',
      AedSimulationStage.shockDelivered =>
        'Wyładowanie wykonane! Natychmiast podejmij RKO 30:2 (2 minuty).',
    };

    final Color bannerAccent = switch (_aedStage) {
      AedSimulationStage.placePads => colors.primary,
      AedSimulationStage.analyzingRhythm => colors.warning,
      AedSimulationStage.shockAdvised => colors.error,
      AedSimulationStage.shockDelivered => colors.success,
    };

    final Color bannerSurface = switch (_aedStage) {
      AedSimulationStage.placePads => colors.surfaceElevated,
      AedSimulationStage.analyzingRhythm => colors.warningSurface,
      AedSimulationStage.shockAdvised => colors.errorSurface,
      AedSimulationStage.shockDelivered => colors.successSurface,
    };

    final Widget torsoDiagramCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.accessibility_new_rounded, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Rozmieszczenie 2 elektrod AED na tułowiu',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              _StatusChip(
                label:
                    '${(_aedRightClaviclePlaced ? 1 : 0) + (_aedLeftAxillaryPlaced ? 1 : 0)} / 2 elektrody',
                color: (_aedRightClaviclePlaced && _aedLeftAxillaryPlaced)
                    ? colors.success
                    : colors.primary,
                surface: (_aedRightClaviclePlaced && _aedLeftAxillaryPlaced)
                    ? colors.successSurface
                    : colors.surfaceElevated,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Kliknij oba punkty na sylwetce pacjenta (prawa okolica podobojczykowa oraz lewa linia pachowa poniżej pachy), aby podłączyć AED.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: SizedBox(
              width: 300,
              height: 320,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      key: const Key('aed_torso_canvas'),
                      painter: _AedTorsoPainter(
                        colors: colors,
                        rightClaviclePlaced: _aedRightClaviclePlaced,
                        leftAxillaryPlaced: _aedLeftAxillaryPlaced,
                        analyzing:
                            _aedStage == AedSimulationStage.analyzingRhythm,
                        shockAdvised:
                            _aedStage == AedSimulationStage.shockAdvised,
                      ),
                    ),
                  ),
                  // Elektroda 1: pod prawym obojczykiem pacjenta (lewa strona rysunku)
                  Positioned(
                    left: 72,
                    top: 98,
                    child: _AedPadHotspotButton(
                      key: const Key('aed_pad_right_clavicle'),
                      label: '1',
                      tooltip: 'Prawy podobojczyk (Elektroda 1)',
                      placed: _aedRightClaviclePlaced,
                      colors: colors,
                      onTap: () => _placeAedPad(isRightClavicle: true),
                    ),
                  ),
                  // Elektroda 2: pod lewą pachą pacjenta (prawa strona rysunku)
                  Positioned(
                    right: 54,
                    top: 174,
                    child: _AedPadHotspotButton(
                      key: const Key('aed_pad_left_axillary'),
                      label: '2',
                      tooltip: 'Lewa okolica pachowa (Elektroda 2)',
                      placed: _aedLeftAxillaryPlaced,
                      colors: colors,
                      onTap: () => _placeAedPad(isRightClavicle: false),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                key: const Key('aed_btn_place_right_clavicle'),
                onPressed: _aedRightClaviclePlaced
                    ? null
                    : () => _placeAedPad(isRightClavicle: true),
                icon: Icon(
                  _aedRightClaviclePlaced
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                ),
                label: const Text('Elektroda 1: pod prawym obojczykiem'),
              ),
              OutlinedButton.icon(
                key: const Key('aed_btn_place_left_axillary'),
                onPressed: _aedLeftAxillaryPlaced
                    ? null
                    : () => _placeAedPad(isRightClavicle: false),
                icon: Icon(
                  _aedLeftAxillaryPlaced
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                ),
                label: const Text('Elektroda 2: poniżej lewej pachy'),
              ),
            ],
          ),
        ],
      ),
    );

    final bool blinkHighlighted =
        _aedStage == AedSimulationStage.shockAdvised &&
            (reduceMotion || _aedShockBlinkOn);

    final Widget controlPanelCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: bannerAccent.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.volume_up_rounded, color: bannerAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Komunikat głosowy AED',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                key: const Key('aed_reset_btn'),
                tooltip: 'Resetuj symulator AED',
                onPressed: _resetAedSimulator,
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            key: const Key('aed_voice_prompt_banner'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: bannerSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: bannerAccent.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                if (_aedStage == AedSimulationStage.analyzingRhythm)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: bannerAccent,
                    ),
                  )
                else
                  Icon(
                    _aedStage == AedSimulationStage.shockAdvised
                        ? Icons.bolt_rounded
                        : (_aedStage == AedSimulationStage.shockDelivered
                            ? Icons.verified_rounded
                            : Icons.record_voice_over_rounded),
                    color: bannerAccent,
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    voicePrompt,
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_aedStage == AedSimulationStage.shockAdvised) ...[
            AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: blinkHighlighted
                    ? [
                        BoxShadow(
                          color: colors.error.withValues(alpha: 0.45),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: SizedBox(
                height: 58,
                child: FilledButton.icon(
                  key: const Key('aed_shock_button'),
                  onPressed: _deliverAedShock,
                  style: FilledButton.styleFrom(
                    backgroundColor: blinkHighlighted
                        ? colors.error
                        : colors.error.withValues(alpha: 0.72),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.flash_on_rounded, size: 26),
                  label: Text(
                    'WYŁADOWANIE (SHOCK)',
                    style: AppTypography.titleSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (_aedStage == AedSimulationStage.shockDelivered) ...[
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                key: const Key('aed_return_to_cpr_btn'),
                onPressed: _returnFromAedToCpr,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.success,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.favorite_rounded),
                label: Text(
                  'Powrót do metronomu RKO 30:2',
                  style: AppTypography.labelLarge.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            'Sekwencja pracy z AED (wytyczne ERC):',
            style: AppTypography.titleSmall.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 10),
          _AedStepTile(
            stepNumber: 1,
            title: 'Umieść 2 elektrody na odsłoniętej, suchej klatce piersiowej',
            done: _aedRightClaviclePlaced && _aedLeftAxillaryPlaced,
            active: _aedStage == AedSimulationStage.placePads,
            colors: colors,
          ),
          _AedStepTile(
            stepNumber: 2,
            title: 'Trwa analiza rytmu – nie dotykaj pacjenta',
            done: _aedStage == AedSimulationStage.shockAdvised ||
                _aedStage == AedSimulationStage.shockDelivered,
            active: _aedStage == AedSimulationStage.analyzingRhythm,
            colors: colors,
          ),
          _AedStepTile(
            stepNumber: 3,
            title: 'Zalecane wyładowanie – wciśnij migający przycisk',
            done: _aedStage == AedSimulationStage.shockDelivered,
            active: _aedStage == AedSimulationStage.shockAdvised,
            colors: colors,
          ),
          _AedStepTile(
            stepNumber: 4,
            title: 'Natychmiast wznów uciśnięcia RKO 30:2 na 2 minuty',
            done: false,
            active: _aedStage == AedSimulationStage.shockDelivered,
            colors: colors,
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      key: const Key('aed_simulator_view'),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: torsoDiagramCard),
                    const SizedBox(width: 20),
                    Expanded(flex: 6, child: controlPanelCard),
                  ],
                )
              : Column(
                  children: [
                    torsoDiagramCard,
                    const SizedBox(height: 16),
                    controlPanelCard,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildAccidentSimulatorView(AppColorExtension colors, bool isWide) {
    final FirstAidAccidentScenario activeScenario =
        kOskFirstAidScenarios[_selectedScenarioIndex];
    final Map<int, int> scenarioAnswers =
        _selectedAnswersByScenario[activeScenario.id] ?? <int, int>{};

    final Widget scenarioList = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kolejność Działań na Miejscu Wypadku',
            style: AppTypography.titleSmall.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < kOskFirstAidScenarios.length; i++)
            _buildScenarioNavTile(
              colors: colors,
              scenario: kOskFirstAidScenarios[i],
              index: i,
              selected: i == _selectedScenarioIndex,
              completed: _completedScenarioIds.contains(
                kOskFirstAidScenarios[i].id,
              ),
            ),
        ],
      ),
    );

    final Widget scenarioDetail = Container(
      key: Key('scenario_detail_${activeScenario.id}'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(activeScenario.icon, color: colors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeScenario.title,
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      activeScenario.subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.warningSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
            ),
            child: Text(
              activeScenario.situationBrief,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Procedura ratownicza (krok po kroku):',
            style: AppTypography.titleSmall.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 8),
          for (final item in activeScenario.protocolChecklist)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                    color: colors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Text(
            'Podejmij właściwe decyzje:',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 12),
          for (int d = 0; d < activeScenario.decisions.length; d++)
            _buildDecisionCard(
              colors: colors,
              scenario: activeScenario,
              decisionIndex: d,
              selectedOption: scenarioAnswers[d],
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            children: [
              if (_selectedScenarioIndex > 0)
                OutlinedButton.icon(
                  onPressed: () => setState(() => _selectedScenarioIndex--),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Poprzedni'),
                ),
              if (_selectedScenarioIndex < kOskFirstAidScenarios.length - 1)
                FilledButton.icon(
                  key: const Key('scenario_next_btn'),
                  onPressed: () => setState(() => _selectedScenarioIndex++),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Następny scenariusz'),
                ),
            ],
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      key: const Key('accident_simulator_view'),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: scenarioList),
                    const SizedBox(width: 20),
                    Expanded(flex: 8, child: scenarioDetail),
                  ],
                )
              : Column(
                  children: [
                    scenarioList,
                    const SizedBox(height: 16),
                    scenarioDetail,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildScenarioNavTile({
    required AppColorExtension colors,
    required FirstAidAccidentScenario scenario,
    required int index,
    required bool selected,
    required bool completed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        key: Key('scenario_nav_${scenario.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _selectedScenarioIndex = index),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? colors.primary.withValues(alpha: 0.1)
                : colors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                completed ? Icons.verified_rounded : scenario.icon,
                color: completed
                    ? colors.success
                    : (selected ? colors.primary : colors.textSecondary),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  scenario.title,
                  style: AppTypography.labelLarge.copyWith(
                    color: selected ? colors.primary : colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDecisionCard({
    required AppColorExtension colors,
    required FirstAidAccidentScenario scenario,
    required int decisionIndex,
    required int? selectedOption,
  }) {
    final FirstAidDecisionStep decision = scenario.decisions[decisionIndex];
    final bool hasAnswered = selectedOption != null;
    final bool isCorrect =
        hasAnswered && selectedOption == decision.correctIndex;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Decyzja ${decisionIndex + 1}: ${decision.prompt}',
            style: AppTypography.titleSmall.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 10),
          for (int o = 0; o < decision.options.length; o++) ...[
            Builder(
              builder: (context) {
                final bool isThisSelected = selectedOption == o;
                final bool isThisCorrect = o == decision.correctIndex;
                Color bgColor = colors.card;
                Color borderColor = colors.border;
                if (hasAnswered) {
                  if (isThisCorrect) {
                    bgColor = colors.successSurface;
                    borderColor = colors.success;
                  } else if (isThisSelected) {
                    bgColor = colors.errorSurface;
                    borderColor = colors.error;
                  }
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    key: Key('decision_${scenario.id}_${decisionIndex}_opt_$o'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        _selectDecisionAnswer(scenario, decisionIndex, o),
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: borderColor,
                          width: isThisSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            hasAnswered && isThisCorrect
                                ? Icons.check_circle_rounded
                                : (hasAnswered && isThisSelected
                                    ? Icons.cancel_rounded
                                    : Icons.radio_button_unchecked_rounded),
                            size: 20,
                            color: hasAnswered && isThisCorrect
                                ? colors.success
                                : (hasAnswered && isThisSelected
                                    ? colors.error
                                    : colors.textSecondary),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              decision.options[o],
                              style: AppTypography.bodyMedium.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
          if (hasAnswered)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isCorrect ? colors.successSurface : colors.errorSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                decision.legalAndMedicalExplanation,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrainerTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TrainerTabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? colors.primary : colors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : colors.textPrimary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: AppTypography.labelLarge.copyWith(
                  color: selected ? Colors.white : colors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color surface;

  const _StatusChip({
    super.key,
    required this.label,
    required this.color,
    required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: AppTypography.labelMedium.copyWith(color: color),
      ),
    );
  }
}

class _AedPadHotspotButton extends StatelessWidget {
  final String label;
  final String tooltip;
  final bool placed;
  final AppColorExtension colors;
  final VoidCallback onTap;

  const _AedPadHotspotButton({
    super.key,
    required this.label,
    required this.tooltip,
    required this.placed,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: placed ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 56,
            height: 44,
            decoration: BoxDecoration(
              color: placed
                  ? colors.success.withValues(alpha: 0.92)
                  : colors.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: placed ? colors.success : colors.primary,
                width: 2,
              ),
            ),
            child: Center(
              child: placed
                  ? const Icon(Icons.bolt_rounded, color: Colors.white, size: 22)
                  : Text(
                      label,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AedStepTile extends StatelessWidget {
  final int stepNumber;
  final String title;
  final bool done;
  final bool active;
  final AppColorExtension colors;

  const _AedStepTile({
    required this.stepNumber,
    required this.title,
    required this.done,
    required this.active,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent =
        done ? colors.success : (active ? colors.primary : colors.textSecondary);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: active ? colors.surfaceElevated : colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? colors.primary : colors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            done
                ? Icons.check_circle_rounded
                : (active
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded),
            size: 18,
            color: accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$stepNumber. $title',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AedTorsoPainter extends CustomPainter {
  final AppColorExtension colors;
  final bool rightClaviclePlaced;
  final bool leftAxillaryPlaced;
  final bool analyzing;
  final bool shockAdvised;

  const _AedTorsoPainter({
    required this.colors,
    required this.rightClaviclePlaced,
    required this.leftAxillaryPlaced,
    required this.analyzing,
    required this.shockAdvised,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint bodyPaint = Paint()
      ..color = colors.surfaceElevated
      ..style = PaintingStyle.fill;
    final Paint outlinePaint = Paint()
      ..color = colors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Głowa
    final double cx = size.width / 2;
    canvas.drawCircle(Offset(cx, 36), 24, bodyPaint);
    canvas.drawCircle(Offset(cx, 36), 24, outlinePaint);

    // Szyja i tułów
    final Path torso = Path()
      ..moveTo(cx - 16, 58)
      ..lineTo(cx - 88, 84)
      ..lineTo(cx - 98, 210)
      ..lineTo(cx - 72, 214)
      ..lineTo(cx - 64, 134)
      ..lineTo(cx - 64, 294)
      ..lineTo(cx + 64, 294)
      ..lineTo(cx + 64, 134)
      ..lineTo(cx + 72, 214)
      ..lineTo(cx + 98, 210)
      ..lineTo(cx + 88, 84)
      ..lineTo(cx + 16, 58)
      ..close();

    canvas.drawPath(torso, bodyPaint);
    canvas.drawPath(torso, outlinePaint);

    // Linia mostka (orientacja anatomiczna)
    final Paint sternumPaint = Paint()
      ..color = colors.textSecondary.withValues(alpha: 0.25)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, 92), Offset(cx, 200), sternumPaint);

    // Przewody do naklejonych elektrod
    final Paint wirePaint = Paint()
      ..color = shockAdvised
          ? colors.error
          : (analyzing ? colors.warning : colors.success)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final Offset aedBoxCorner = Offset(18, size.height - 26);
    if (rightClaviclePlaced) {
      final Path p1 = Path()
        ..moveTo(100, 120)
        ..quadraticBezierTo(40, 200, aedBoxCorner.dx, aedBoxCorner.dy);
      canvas.drawPath(p1, wirePaint);
    }
    if (leftAxillaryPlaced) {
      final Path p2 = Path()
        ..moveTo(size.width - 82, 196)
        ..quadraticBezierTo(cx, 280, aedBoxCorner.dx, aedBoxCorner.dy);
      canvas.drawPath(p2, wirePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AedTorsoPainter oldDelegate) {
    return oldDelegate.rightClaviclePlaced != rightClaviclePlaced ||
        oldDelegate.leftAxillaryPlaced != leftAxillaryPlaced ||
        oldDelegate.analyzing != analyzing ||
        oldDelegate.shockAdvised != shockAdvised;
  }
}
