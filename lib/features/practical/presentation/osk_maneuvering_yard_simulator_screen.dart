import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/widgets/engine_bay_interactive_diagram.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';

/// 5 sekcji Interaktywnego Symulatora Placu Manewrowego WORD.
enum YardSimulatorSection {
  task1Draw(
    shortLabel: '1. Losowanie WORD',
    fullTitle: 'Zadanie 1: Losowanie 1 płynu/sygnału + 1 światła (5 min)',
    icon: Icons.casino_rounded,
  ),
  prepSequence(
    shortLabel: '2. 5 Kroków',
    fullTitle: 'Przygotowanie do jazdy (Kolejność 5 kroków)',
    icon: Icons.checklist_rtl_rounded,
  ),
  archManeuver(
    shortLabel: '3. Łuk / Rękaw',
    fullTitle: 'Zadanie 2a: Jazda pasem ruchu do przodu i do tyłu („Łuk”)',
    icon: Icons.turn_right_rounded,
  ),
  parkingTrainer(
    shortLabel: '4. Parkowania WORD',
    fullTitle:
        'Parkowania egzaminacyjne WORD: Prostopadłe, Skośne, Równoległe',
    icon: Icons.local_parking_rounded,
  ),
  hillAndErrors(
    shortLabel: '5. Górka + 12 Błędów',
    fullTitle: 'Zadanie 2b: Wzniesienie („Górka”) i 12 Błędów WORD',
    icon: Icons.terrain_rounded,
  );

  final String shortLabel;
  final String fullTitle;
  final IconData icon;

  const YardSimulatorSection({
    required this.shortLabel,
    required this.fullTitle,
    required this.icon,
  });
}

/// 3 rodzaje parkowania egzaminacyjnego w WORD.
enum WordParkingType {
  perpendicular('Prostopadłe przodem/tyłem', Icons.view_column_rounded),
  diagonal('Skośne przodem', Icons.call_made_rounded),
  parallel('Równoległe tyłem („koperta”)', Icons.compare_arrows_rounded);

  final String label;
  final IconData icon;
  const WordParkingType(this.label, this.icon);
}

/// Kierunek parkowania prostopadłego.
enum WordPerpendicularDirection {
  forward('Przodem'),
  reverse('Tyłem');

  final String label;
  const WordPerpendicularDirection(this.label);
}

@immutable
class WordParkingPhaseGuide {
  final String phaseTitle;
  final String mirrorReference;
  final String steeringAction;
  final String wordExamTip;

  const WordParkingPhaseGuide({
    required this.phaseTitle,
    required this.mirrorReference,
    required this.steeringAction,
    required this.wordExamTip,
  });
}

/// Krok sekwencji przygotowania do jazdy (dokładna kolejność 5 kroków WORD).
@immutable
class YardPrepSequenceStep {
  final int order;
  final String title;
  final String subtitle;
  final String detail;
  final String criticalWarning;
  final IconData icon;

  const YardPrepSequenceStep({
    required this.order,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.criticalWarning,
    required this.icon,
  });
}

const List<YardPrepSequenceStep> _yardPrepSequenceSteps = <YardPrepSequenceStep>[
  YardPrepSequenceStep(
    order: 1,
    title: '1. Fotel kierowcy',
    subtitle: 'Odległość od pedałów + kąt oparcia',
    detail:
        'Wciśnij sprzęgło do samej podłogi — lewa noga musi pozostać lekko ugięta w kolanie. Oparcie ustaw tak, aby nadgarstki wyprostowanych rąk opierały się na górnej krawędzi kierownicy.',
    criticalWarning:
        'Nie reguluj fotela w trakcie jazdy po łuku! Zbyt dalekie odsunięcie fotela powoduje niekontrolowane puszczanie sprzęgła.',
    icon: Icons.event_seat_rounded,
  ),
  YardPrepSequenceStep(
    order: 2,
    title: '2. Zagłówek',
    subtitle: 'Wysokość na linii oczu / środka głowy',
    detail:
        'Ustaw zagłówek tak, aby jego górna krawędź zrównała się z czubkiem głowy, a środek podpierał potylicę na wysokości linii oczu (odległość max 2–4 cm od głowy).',
    criticalWarning:
        'Zbyt niski zagłówek przy uderzeniu w tył auta nie chroni kręgów szyjnych — egzaminator zwraca na to uwagę podczas oceny przygotowania.',
    icon: Icons.airline_seat_recline_normal_rounded,
  ),
  YardPrepSequenceStep(
    order: 3,
    title: '3. Lusterka (lewe, prawe, wewnętrzne)',
    subtitle: 'Ustawienie przy WŁĄCZONYM zapłonie',
    detail:
        'Włącz zapłon (elektryczne lusterka inaczej nie zadziałają). W lusterkach bocznych ustaw ok. 1/4 widoku boku auta (klamki) i szeroki pas za autem. W wewnętrznym musisz widzieć całą tylną szybę.',
    criticalWarning:
        'Ustawienie lusterek po ruszeniu na łuku lub pominięcie prawego lusterka to najczęstszy głupi błąd kończący egzamin!',
    icon: Icons.visibility_rounded,
  ),
  YardPrepSequenceStep(
    order: 4,
    title: '4. Zapięcie pasów bezpieczeństwa',
    subtitle: 'Wyraźne kliknięcie + poprawne ułożenie taśmy',
    detail:
        'Zapnij pas aż do słyszalnego kliknięcia klamry. Pas biodrowy musi leżeć nisko na miednicy, a barkowy przechodzić przez środek obojczyka (nie po szyi i bez skręcenia).',
    criticalWarning:
        'Jeśli ruszysz bez zapiętych pasów bezpieczeństwa — egzamin zostaje natychmiast przerwany z wynikiem NEGATYWNYM!',
    icon: Icons.shield_rounded,
  ),
  YardPrepSequenceStep(
    order: 5,
    title: '5. Upewnienie się, że drzwi są zamknięte',
    subtitle: 'Kontrola zegarów + maska i klapa bagażnika',
    detail:
        'Sprawdź na desce rozdzielczej, czy zgasła czerwona kontrolka otwartych drzwi. Upewnij się, że po Zadaniu 1 dokładnie zatrzasnąłeś pokrywę silnika (maskę).',
    criticalWarning:
        'Niedomknięta maska lub drzwi po sprawdzaniu płynów uruchamia alarm/kontrolkę i przerywa przygotowanie do jazdy.',
    icon: Icons.sensor_door_rounded,
  ),
];

/// Kategorie filtrów dla Tabeli 12 Błędów Przerywających Egzamin WORD.
enum WordCriticalErrorCategory {
  all('Wszystkie (12)'),
  yard('Plac manewrowy'),
  pedestriansAndSigns('Piesi i znaki'),
  speedAndPriority('Prędkość i pierwszeństwo');

  final String label;
  const WordCriticalErrorCategory(this.label);
}

@immutable
class WordCriticalErrorItem {
  final int number;
  final String title;
  final String legalBasis;
  final String consequence;
  final WordCriticalErrorCategory category;

  const WordCriticalErrorItem({
    required this.number,
    required this.title,
    required this.legalBasis,
    required this.consequence,
    required this.category,
  });
}

const List<WordCriticalErrorItem> wordCriticalErrorsTable =
    <WordCriticalErrorItem>[
  WordCriticalErrorItem(
    number: 1,
    title: 'Spowodowanie kolizji lub wypadku drogowego',
    legalBasis: 'Zał. nr 2 poz. 1 Rozp. MI ws. egzaminowania',
    consequence:
        'Natychmiastowe przerwanie egzaminu (wynik negatywny), także przy stworzeniu bezpośredniego zagrożenia bezpieczeństwa.',
    category: WordCriticalErrorCategory.speedAndPriority,
  ),
  WordCriticalErrorItem(
    number: 2,
    title:
        'Omijanie pojazdu jadącego w tym samym kierunku, który zatrzymał się przed przejściem dla pieszych',
    legalBasis: 'Art. 26 ust. 3 pkt 2 PoRD',
    consequence:
        'Natychmiastowe przerwanie egzaminu — jedno z najcięższych wykroczeń wobec pieszych.',
    category: WordCriticalErrorCategory.pedestriansAndSigns,
  ),
  WordCriticalErrorItem(
    number: 3,
    title: 'Wyprzedzanie na przejściu dla pieszych lub bezpośrednio przed nim',
    legalBasis: 'Art. 26 ust. 3 pkt 1 PoRD',
    consequence:
        'Natychmiastowe przerwanie egzaminu (nie dotyczy przejścia o ruchu kierowanym sygnalizacją).',
    category: WordCriticalErrorCategory.pedestriansAndSigns,
  ),
  WordCriticalErrorItem(
    number: 4,
    title:
        'Nieustąpienie pierwszeństwa pieszemu na przejściu lub wchodzącemu na przejście',
    legalBasis: 'Art. 26 ust. 1 PoRD',
    consequence:
        'Natychmiastowe przerwanie egzaminu — pieszy wchodzący ma pierwszeństwo przed pojazdem.',
    category: WordCriticalErrorCategory.pedestriansAndSigns,
  ),
  WordCriticalErrorItem(
    number: 5,
    title:
        'Nieustąpienie pierwszeństwa pieszemu przy skręcie w drogę poprzeczną lub cofaniu',
    legalBasis: 'Art. 26 ust. 2 i Art. 23 ust. 1 pkt 3 PoRD',
    consequence:
        'Natychmiastowe przerwanie egzaminu (dotyczy też przejazdu przez chodnik / drogę dla pieszych).',
    category: WordCriticalErrorCategory.pedestriansAndSigns,
  ),
  WordCriticalErrorItem(
    number: 6,
    title:
        'Niezastosowanie się do sygnałów świetlnych lub poleceń osoby kierującej ruchem',
    legalBasis: 'Art. 5 i Art. 9 PoRD',
    consequence:
        'Przejazd na czerwonym świetle lub zignorowanie sygnału policjanta kończy egzamin od razu.',
    category: WordCriticalErrorCategory.pedestriansAndSigns,
  ),
  WordCriticalErrorItem(
    number: 7,
    title: 'Niezastosowanie się do znaku STOP (B-20) — brak całkowitego zatrzymania',
    legalBasis: '§ 21 Rozp. ws. znaków i sygnałów drogowych',
    consequence:
        'Koła pojazdu muszą stanąć do 0 km/h przed linią P-12 lub w miejscu zapewniającym widoczność.',
    category: WordCriticalErrorCategory.pedestriansAndSigns,
  ),
  WordCriticalErrorItem(
    number: 8,
    title:
        'Niezastosowanie się do zakazów (B-1, B-2, B-21/22), nakazów (C-1..C-12) lub linii P-4',
    legalBasis: 'Przekroczenie linii podwójnej ciągłej / wjazd pod zakaz',
    consequence:
        'Natychmiastowe przerwanie egzaminu za wjazd na jezdnię jednokierunkową pod prąd lub przejazd przez P-4.',
    category: WordCriticalErrorCategory.pedestriansAndSigns,
  ),
  WordCriticalErrorItem(
    number: 9,
    title:
        'Nieustąpienie pierwszeństwa przejazdu na skrzyżowaniu lub przy zmianie pasa ruchu',
    legalBasis: 'Art. 22 i Art. 25 PoRD',
    consequence:
        'Wymuszenie pierwszeństwa (zmuszenie innego kierującego do hamowania lub zmiany toru) = wynik negatywny.',
    category: WordCriticalErrorCategory.speedAndPriority,
  ),
  WordCriticalErrorItem(
    number: 10,
    title: 'Naruszenie zakazu zawracania (np. B-23, autostrada, droga ekspresowa, most)',
    legalBasis: 'Art. 22 ust. 6 PoRD',
    consequence:
        'Natychmiastowe przerwanie egzaminu za zawracanie w miejscu zabronionym lub stwarzającym zagrożenie.',
    category: WordCriticalErrorCategory.speedAndPriority,
  ),
  WordCriticalErrorItem(
    number: 11,
    title: 'Przekroczenie dopuszczalnej prędkości o więcej niż 20 km/h',
    legalBasis: 'Zał. nr 2 poz. 11 Rozp. MI ws. egzaminowania',
    consequence:
        'Np. > 70 km/h w obszarze zabudowanym (limit 50) lub > 40 km/h w strefie zamieszkania (limit 20) kończy egzamin.',
    category: WordCriticalErrorCategory.speedAndPriority,
  ),
  WordCriticalErrorItem(
    number: 12,
    title:
        'Plac manewrowy: potrącenie pachołka/tyczki, przejechanie linii ciągłej lub stoczenie > 0,2 m',
    legalBasis: 'Zadanie 2a (Łuk) i Zadanie 2b (Górka)',
    consequence:
        'Najechanie na tyczkę/pachołek, wyjazd poza linię ciągłą pasa albo cofnięcie się na górce o ponad 20 cm przerywa egzamin od razu.',
    category: WordCriticalErrorCategory.yard,
  ),
];

/// Interaktywny Symulator Placu Manewrowego WORD (Zadanie 1 + Przygotowanie + Łuk + Górka + 12 Błędów).
class OskManeuveringYardSimulatorScreen extends StatefulWidget {
  final YardSimulatorSection initialSection;
  final ExamCarModel initialCar;
  @visibleForTesting
  final int? drawSeed;

  const OskManeuveringYardSimulatorScreen({
    super.key,
    this.initialSection = YardSimulatorSection.task1Draw,
    this.initialCar = ExamCarModel.hyundaiI20,
    this.drawSeed,
  });

  @override
  State<OskManeuveringYardSimulatorScreen> createState() =>
      _OskManeuveringYardSimulatorScreenState();
}

class _OskManeuveringYardSimulatorScreenState
    extends State<OskManeuveringYardSimulatorScreen> {
  static const int _wordTask1TotalSeconds = 300; // 5 minut jak w WORD

  late YardSimulatorSection _activeSection;
  late ExamCarModel _selectedCar;
  late WordPlacementDraw _currentDraw;
  int _drawCounter = 0;

  // Sekcja 1: Zegar 5 minut + weryfikacja odpowiedzi kursanta
  Timer? _countdownTimer;
  int _remainingSeconds = _wordTask1TotalSeconds;
  bool _timerRunning = false;
  EngineBayHotspotId? _pickedHotspotId;
  String? _pickedLightId;

  // Sekcja 2: Sekwencja 5 kroków przygotowania
  final Set<int> _completedPrepOrders = <int>{};
  String? _prepOrderWarning;
  bool _prepDriveCheckPassed = false;

  // Sekcja 3: Suwak postępu auta na łuku (0.0 -> 1.0)
  double _archProgress = 0.0;

  // Sekcja 4: Wizualny Trener 3 Rodzajów Parkowania WORD
  WordParkingType _selectedParkingType = WordParkingType.perpendicular;
  WordPerpendicularDirection _perpendicularDirection =
      WordPerpendicularDirection.forward;
  double _parkingProgress = 0.0;

  // Sekcja 5: Górka (0 = ręczny zaciągnięty, 1 = moment brania, 2 = ruszenie) + filtr błędów
  int _hillStage = 0;
  WordCriticalErrorCategory _errorFilter = WordCriticalErrorCategory.all;

  @override
  void initState() {
    super.initState();
    _activeSection = widget.initialSection;
    _selectedCar = widget.initialCar;
    _currentDraw = _generateNextDraw(_selectedCar);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  WordPlacementDraw _generateNextDraw(ExamCarModel car) {
    final rng = widget.drawSeed != null
        ? math.Random(widget.drawSeed! + _drawCounter)
        : null;
    _drawCounter += 1;
    return generateWordYardDraw(car, random: rng);
  }

  void _startOrPauseTimer() {
    HapticService.selectionClick();
    if (_timerRunning) {
      _countdownTimer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }
    if (_remainingSeconds <= 0) {
      _remainingSeconds = _wordTask1TotalSeconds;
    }
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _timerRunning = false;
        });
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
    setState(() => _timerRunning = true);
  }

  void _resetDrawAndTimer() {
    HapticService.mediumImpact();
    _countdownTimer?.cancel();
    setState(() {
      _currentDraw = _generateNextDraw(_selectedCar);
      _pickedHotspotId = null;
      _pickedLightId = null;
      _remainingSeconds = _wordTask1TotalSeconds;
      _timerRunning = false;
    });
  }

  void _selectCar(ExamCarModel car) {
    if (_selectedCar == car) return;
    HapticService.selectionClick();
    final updatedEngine = hotspotsForCarModel(car).firstWhere(
      (h) => h.id == _currentDraw.engineElement.id,
      orElse: () => hotspotsForCarModel(car).first,
    );
    setState(() {
      _selectedCar = car;
      _currentDraw = WordPlacementDraw(
        car: car,
        engineElement: updatedEngine,
        lightElement: _currentDraw.lightElement,
      );
    });
  }

  void _handlePrepStepTap(int order) {
    HapticService.selectionClick();
    setState(() {
      _prepDriveCheckPassed = false;
      if (_completedPrepOrders.contains(order)) {
        _completedPrepOrders.removeWhere((o) => o >= order);
        _prepOrderWarning = null;
        return;
      }
      final expectedNext = _completedPrepOrders.length + 1;
      if (order != expectedNext) {
        _prepOrderWarning =
            'Błąd kolejności WORD! Najpierw wykonaj krok $expectedNext (${_yardPrepSequenceSteps[expectedNext - 1].title}), zanim przejdziesz do kroku $order.';
        return;
      }
      _completedPrepOrders.add(order);
      _prepOrderWarning = null;
    });
  }

  void _verifyPrepBeforeMoving() {
    HapticService.mediumImpact();
    setState(() {
      if (_completedPrepOrders.length < _yardPrepSequenceSteps.length) {
        _prepDriveCheckPassed = false;
        _prepOrderWarning =
            'UWAGA EGZAMINACYJNA: Jeśli ruszysz bez zapiętych pasów bezpieczeństwa lub będziesz ustawiać lusterka/fotel po ruszeniu na łuku — oblewasz egzamin!';
      } else {
        _prepOrderWarning = null;
        _prepDriveCheckPassed = true;
      }
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.digit1) {
      setState(() => _activeSection = YardSimulatorSection.task1Draw);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2) {
      setState(() => _activeSection = YardSimulatorSection.prepSequence);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3) {
      setState(() => _activeSection = YardSimulatorSection.archManeuver);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit4) {
      setState(() => _activeSection = YardSimulatorSection.parkingTrainer);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit5) {
      setState(() => _activeSection = YardSimulatorSection.hillAndErrors);
      return KeyEventResult.handled;
    }
    if (_activeSection == YardSimulatorSection.archManeuver) {
      if (key == LogicalKeyboardKey.arrowRight) {
        setState(() => _archProgress = (_archProgress + 0.08).clamp(0.0, 1.0));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        setState(() => _archProgress = (_archProgress - 0.08).clamp(0.0, 1.0));
        return KeyEventResult.handled;
      }
    }
    if (_activeSection == YardSimulatorSection.parkingTrainer) {
      if (key == LogicalKeyboardKey.arrowRight) {
        setState(
          () => _parkingProgress = (_parkingProgress + 0.08).clamp(0.0, 1.0),
        );
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        setState(
          () => _parkingProgress = (_parkingProgress - 0.08).clamp(0.0, 1.0),
        );
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/knowledge/practical');
    }
  }

  String _formatSeconds(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = _readReduceMotion(context);
    final double rawWidth = MediaQuery.of(context).size.width;
    final double contentWidth = math.min(rawWidth, 980.0);

    return Focus(
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.card,
          foregroundColor: colors.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: Border(bottom: BorderSide(color: colors.border)),
          automaticallyImplyLeading: false,
          leadingWidth: 60,
          leading: AppBackButton(onPressed: _handleBack),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Symulator Placu Manewrowego WORD',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Zadanie 1 • Przygotowanie • Łuk 2D • Parkowania • Górka • 12 Błędów',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        body: Center(
          child: SizedBox(
            width: contentWidth,
            child: Column(
              children: [
                _buildSectionTabs(colors),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    child: KeyedSubtree(
                      key: ValueKey<YardSimulatorSection>(_activeSection),
                      child: switch (_activeSection) {
                        YardSimulatorSection.task1Draw =>
                          _buildTask1DrawSection(colors, isDark),
                        YardSimulatorSection.prepSequence =>
                          _buildPrepSequenceSection(colors),
                        YardSimulatorSection.archManeuver =>
                          _buildArchManeuverSection(colors, isDark),
                        YardSimulatorSection.parkingTrainer =>
                          _buildParkingTrainerSection(colors, isDark),
                        YardSimulatorSection.hillAndErrors =>
                          _buildHillAndErrorsSection(colors),
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _readReduceMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  Widget _buildSectionTabs(AppColorExtension colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            for (int i = 0; i < YardSimulatorSection.values.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Builder(
                builder: (context) {
                  final sec = YardSimulatorSection.values[i];
                  final selected = _activeSection == sec;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: sec.fullTitle,
                    child: ChoiceChip(
                      key: Key('yard_sim_tab_${sec.name}'),
                      selected: selected,
                      onSelected: (_) {
                        HapticService.selectionClick();
                        setState(() => _activeSection = sec);
                      },
                      avatar: Icon(
                        sec.icon,
                        size: 16,
                        color: selected ? Colors.white : colors.primary,
                      ),
                      label: Text(sec.shortLabel),
                      showCheckmark: false,
                      selectedColor: colors.primary,
                      backgroundColor: colors.card,
                      side: BorderSide(
                        color: selected ? colors.primary : colors.border,
                      ),
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: selected ? Colors.white : colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SEKCJA 1: ZADANIE 1 NA PLACU WORD (LOSOWANIE + ZEGAR 5 MIN + WERYFIKACJA)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildTask1DrawSection(AppColorExtension colors, bool isDark) {
    final hotspots = hotspotsForCarModel(_selectedCar);
    final isEngineCorrect = _pickedHotspotId == _currentDraw.engineElement.id;
    final isLightCorrect = _pickedLightId == _currentDraw.lightElement.id;
    final task1Passed = isEngineCorrect && isLightCorrect;
    final lightChoices = _buildLightQuizChoices();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pasek losowania i zegara 5 minut WORD
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'ZADANIE 1 WORD • LIMIT 5 MIN',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      key: const Key('yard_task1_timer_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _remainingSeconds <= 60
                            ? colors.error.withValues(alpha: 0.14)
                            : colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _remainingSeconds <= 60
                              ? colors.error
                              : colors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: _remainingSeconds <= 60
                                ? colors.error
                                : colors.textPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _formatSeconds(_remainingSeconds),
                            style: AppTypography.titleSmall.copyWith(
                              color: _remainingSeconds <= 60
                                  ? colors.error
                                  : colors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'System egzaminacyjny WORD losuje 1 element pod maską oraz 1 światło zewnętrzne. Masz 5 minut na wskazanie i sprawdzenie obu elementów.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      key: const Key('yard_task1_draw_button'),
                      onPressed: _resetDrawAndTimer,
                      icon: const Icon(Icons.casino_rounded, size: 18),
                      label: const Text('Losuj zestaw WORD'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('yard_task1_timer_toggle_button'),
                      onPressed: _startOrPauseTimer,
                      icon: Icon(
                        _timerRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 18,
                      ),
                      label: Text(
                        _timerRunning ? 'Pauzuj zegar' : 'Start zegar 5:00',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Wybór auta WORD
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (int i = 0; i < ExamCarModel.values.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        ChoiceChip(
                          key: Key('yard_car_${ExamCarModel.values[i].name}'),
                          selected: _selectedCar == ExamCarModel.values[i],
                          onSelected: (_) =>
                              _selectCar(ExamCarModel.values[i]),
                          label: Text(ExamCarModel.values[i].displayName),
                          showCheckmark: false,
                          selectedColor: colors.primary,
                          backgroundColor: colors.surfaceElevated,
                          labelStyle: AppTypography.labelMedium.copyWith(
                            color: _selectedCar == ExamCarModel.values[i]
                                ? Colors.white
                                : colors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Baner wylosowanego zadania + status zaliczenia
          AppCard(
            padding: const EdgeInsets.all(16),
            borderColor: task1Passed ? colors.success : colors.primary,
            backgroundColor: task1Passed
                ? colors.success.withValues(alpha: 0.08)
                : colors.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task1Passed
                      ? 'Zadanie 1 ZALICZONE! (${_formatSeconds(_wordTask1TotalSeconds - _remainingSeconds)} użytego czasu)'
                      : 'Wylosowany zestaw egzaminacyjny (${_selectedCar.displayName}):',
                  key: const Key('yard_task1_status_text'),
                  style: AppTypography.titleSmall.copyWith(
                    color: task1Passed ? colors.success : colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _ChecklistStatusRow(
                  checked: isEngineCorrect,
                  label:
                      '1. Pod maską: ${_currentDraw.engineElement.id.title}',
                ),
                const SizedBox(height: 6),
                _ChecklistStatusRow(
                  checked: isLightCorrect,
                  label: '2. Światło: ${_currentDraw.lightElement.name}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Krok A: Wskazanie elementu pod maską
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Krok A: Wskaż wylosowany element pod maską (${_currentDraw.engineElement.id.title})',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                EngineBayInteractiveDiagram(
                  carModel: _selectedCar,
                  selectedHotspot: _pickedHotspotId,
                  onHotspotTap: (spec) {
                    HapticService.selectionClick();
                    setState(() => _pickedHotspotId = spec.id);
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final h in hotspots)
                      ChoiceChip(
                        key: Key('yard_hotspot_pick_${h.id.name}'),
                        selected: _pickedHotspotId == h.id,
                        onSelected: (_) {
                          HapticService.selectionClick();
                          setState(() => _pickedHotspotId = h.id);
                        },
                        label: Text('${h.id.number}. ${h.id.shortTitle}'),
                        showCheckmark: false,
                        selectedColor: h.id == _currentDraw.engineElement.id
                            ? colors.success
                            : colors.error,
                        backgroundColor: colors.surfaceElevated,
                        labelStyle: AppTypography.labelMedium.copyWith(
                          color: _pickedHotspotId == h.id
                              ? Colors.white
                              : colors.textPrimary,
                        ),
                      ),
                  ],
                ),
                if (_pickedHotspotId != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isEngineCorrect
                          ? colors.success.withValues(alpha: 0.1)
                          : colors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isEngineCorrect ? colors.success : colors.error,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEngineCorrect
                              ? 'Poprawnie wskazano! Co powiedzieć egzaminatorowi:'
                              : 'To nie ten element! Szukaj: ${_currentDraw.engineElement.locationHint}',
                          style: AppTypography.labelLarge.copyWith(
                            color: isEngineCorrect
                                ? colors.success
                                : colors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (isEngineCorrect) ...[
                          const SizedBox(height: 6),
                          Text(
                            _currentDraw.engineElement.whatToSayToExaminer,
                            style: AppTypography.bodyMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final step
                              in _currentDraw.engineElement.checkSteps)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                '• $step',
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Krok B: Weryfikacja sposobu włączenia wylosowanego światła
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Krok B: Jak włączyć i sprawdzić „${_currentDraw.lightElement.name}”?',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                for (final option in lightChoices) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _LightOptionButton(
                      key: Key('yard_light_option_${option.id}'),
                      option: option,
                      selected: _pickedLightId == option.id,
                      isCorrectOption:
                          option.id == _currentDraw.lightElement.id,
                      showFeedback: _pickedLightId != null,
                      onTap: () {
                        HapticService.selectionClick();
                        setState(() => _pickedLightId = option.id);
                      },
                    ),
                  ),
                ],
                if (_pickedLightId != null && isLightCorrect) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.warningSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.warning.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gdzie sprawdzić na zewnątrz: ${_currentDraw.lightElement.whereToVerify}',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pułapka WORD: ${_currentDraw.lightElement.examTip}',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark
                                ? colors.warning
                                : const Color(0xFFB45309),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<ExternalLightCheckItem> _buildLightQuizChoices() {
    final target = _currentDraw.lightElement;
    final distractors = wordExternalLights
        .where((item) => item.id != target.id)
        .take(2)
        .toList();
    final combined = <ExternalLightCheckItem>[target, ...distractors];
    combined.sort((a, b) => a.id.compareTo(b.id));
    return combined;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SEKCJA 2: PRZYGOTOWANIE DO JAZDY (KOLEJNOŚĆ 5 KROKÓW)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildPrepSequenceSection(AppColorExtension colors) {
    final allDone =
        _completedPrepOrders.length == _yardPrepSequenceSteps.length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            borderColor: colors.warning.withValues(alpha: 0.5),
            backgroundColor: colors.warning.withValues(alpha: 0.08),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: colors.warning),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Najczęstszy głupi błąd na placu WORD!',
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Klikaj kolejne kroki dokładnie w kolejności 1 → 2 → 3 → 4 → 5. Jeśli ruszysz bez zapiętych pasów lub ustawisz lusterka po ruszeniu na łuku — oblewasz!',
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
          const SizedBox(height: 14),

          // Wizualna oś 5 kroków
          for (final step in _yardPrepSequenceSteps) ...[
            Builder(
              builder: (context) {
                final done = _completedPrepOrders.contains(step.order);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    key: Key('yard_prep_step_${step.order}'),
                    onTap: () => _handlePrepStepTap(step.order),
                    padding: const EdgeInsets.all(14),
                    borderColor: done ? colors.success : colors.border,
                    backgroundColor: done
                        ? colors.success.withValues(alpha: 0.07)
                        : colors.card,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: done
                                ? colors.success
                                : colors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            done ? Icons.check_rounded : step.icon,
                            color: done ? Colors.white : colors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.title,
                                style: AppTypography.titleSmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                step.subtitle,
                                style: AppTypography.labelSmall.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                step.detail,
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Uwaga: ${step.criticalWarning}',
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],

          if (_prepOrderWarning != null) ...[
            Container(
              key: const Key('yard_prep_warning_box'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.error),
              ),
              child: Text(
                _prepOrderWarning!,
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (_prepDriveCheckPassed) ...[
            Container(
              key: const Key('yard_prep_success_box'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.success),
              ),
              child: Text(
                'Wszystkie 5 kroków wykonane wzorowo! Możesz bezpiecznie uruchomić silnik, włączyć światła i ruszyć na łuk.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('yard_prep_verify_drive_button'),
                  onPressed: _verifyPrepBeforeMoving,
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        allDone ? colors.success : colors.primary,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.directions_car_rounded),
                  label: const Text('Sprawdź gotowość i ruszaj na łuk'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                key: const Key('yard_prep_reset_button'),
                onPressed: () {
                  setState(() {
                    _completedPrepOrders.clear();
                    _prepOrderWarning = null;
                    _prepDriveCheckPassed = false;
                  });
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(88, 48),
                ),
                child: const Text('Reset'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SEKCJA 3: ZADANIE 2a — ŁUK / RĘKAW (KAMERA 2D + SUWAK POSTĘPU)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildArchManeuverSection(AppColorExtension colors, bool isDark) {
    final phase = _describeArchPhase(_archProgress);
    final Color phaseTitleColor = (!isDark && phase.accentColor == const Color(0xFFF59E0B))
        ? const Color(0xFFB45309)
        : phase.accentColor;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Górna kamera 2D: Pas ruchu („Łuk / Rękaw”)',
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${(_archProgress * 100).round()}%',
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Wymiary WORD kat. B: szerokość pasa 2,5 m • koperta 5,0 × 2,5 m • długość ~20 m • pachołki/tyczki na zewnętrznych krawędziach.',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 240,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.border),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: CustomPaint(
                      key: const Key('yard_arch_canvas'),
                      painter: _ManeuveringYardArchPainter(
                        progress: _archProgress,
                        isReverse: _archProgress >= 0.5,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Slider(
                  key: const Key('yard_arch_progress_slider'),
                  value: _archProgress,
                  min: 0.0,
                  max: 1.0,
                  divisions: 20,
                  label: '${(_archProgress * 100).round()}%',
                  onChanged: (value) {
                    setState(() => _archProgress = value);
                  },
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ArchPhaseButton(
                      label: '0% Start',
                      onTap: () => setState(() => _archProgress = 0.0),
                    ),
                    _ArchPhaseButton(
                      label: '25% Łuk przód',
                      onTap: () => setState(() => _archProgress = 0.25),
                    ),
                    _ArchPhaseButton(
                      label: '50% Koperta końcowa',
                      onTap: () => setState(() => _archProgress = 0.50),
                    ),
                    _ArchPhaseButton(
                      label: '75% Łuk tył',
                      onTap: () => setState(() => _archProgress = 0.75),
                    ),
                    _ArchPhaseButton(
                      label: '90% Odkręć koła',
                      onTap: () => setState(() => _archProgress = 0.90),
                    ),
                    _ArchPhaseButton(
                      label: '100% Meta',
                      onTap: () => setState(() => _archProgress = 1.0),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Wskazówka na żywo dla aktualnej pozycji suwaka
          AppCard(
            key: const Key('yard_arch_coaching_card'),
            padding: const EdgeInsets.all(16),
            borderColor: phase.accentColor,
            backgroundColor: Color.alphaBlend(
              phase.accentColor.withValues(alpha: 0.08),
              colors.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  phase.title,
                  style: AppTypography.titleSmall.copyWith(
                    color: phaseTitleColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  phase.instruction,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Gdzie patrzeć: ${phase.mirrorFocus}',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Zasady błędów i drugiej próby na łuku
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dlaczego NIE wolno najechać na linię ani potrącić pachołka?',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  wordPlacManeuvers[0].criticalFailConditions,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  wordPlacManeuvers[0].secondAttemptRule,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  _ArchPhaseAdvice _describeArchPhase(double p) {
    if (p < 0.2) {
      return const _ArchPhaseAdvice(
        title: 'Faza 1: Ruszenie z koperty startowej do przodu',
        instruction:
            'Jedź płynnie na 1. biegu (półsprzęgło) bez zatrzymywania się na trasie. Trzymaj auto pośrodku pasa, obserwując oba lusterka boczne.',
        mirrorFocus: 'Patrz przed siebie + kontroluj oba lusterka boczne.',
        accentColor: Color(0xFF2563EB),
      );
    }
    if (p < 0.45) {
      return const _ArchPhaseAdvice(
        title: 'Faza 2: Pokonywanie łuku do przodu',
        instruction:
            'Na wysokości 2. pachołka wykonaj płynny skręt kierownicą w prawo (ok. pół obrotu – zależnie od modelu auta), pilnując odległości prawego koła od prawej linii ciągłej.',
        mirrorFocus:
            'Prawe lusterko boczne (odległość od prawej linii) + lewe lusterko.',
        accentColor: Color(0xFF0EA5E9),
      );
    }
    if (p < 0.56) {
      return const _ArchPhaseAdvice(
        title: 'Faza 3: Zatrzymanie w kopercie końcowej',
        instruction:
            'Wyprostuj koła i zatrzymaj pojazd całkowicie wewnątrz koperty (przód przed linią końcową, tył za linią początkową koperty). Wrzuć bieg wsteczny (R).',
        mirrorFocus: 'Sprawdź pachołek/linię przed maską oraz tylną szybę.',
        accentColor: Color(0xFF10B981),
      );
    }
    if (p < 0.82) {
      return const _ArchPhaseAdvice(
        title: 'Faza 4: Cofanie po łuku (Kluczowy moment!)',
        instruction:
            'Obserwuj tor jazdy przez TYLNĄ SZYBĘ oraz lusterka boczne (zakaz jazdy na samą kamerę cofania!). Utrzymuj stały odstęp ok. 20–30 cm od prawej linii ciągłej.',
        mirrorFocus:
            'OBOWIĄZKOWO tylna szyba (obrót głowy/tułowia) + prawe i lewe lusterko!',
        accentColor: Color(0xFFF59E0B),
      );
    }
    return const _ArchPhaseAdvice(
      title: 'Faza 5: Odkręcenie kierownicy na prostych kołach i meta',
      instruction:
          'Gdy bok auta ustawi się równolegle do prostych linii wjazdu do koperty startowej, płynnie odkręć kierownicę na proste koła i zatrzymaj się w polu startowym.',
      mirrorFocus:
          'Tylna szyba + oba lusterka (czy oba boki są równoległe do linii koperty).',
      accentColor: Color(0xFF10B981),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SEKCJA 4: GÓRKA + TABELA 12 BŁĘDÓW PRZERYWAJĄCYCH EGZAMIN
  // ═══════════════════════════════════════════════════════════════════════════
  // ═══════════════════════════════════════════════════════════════════════════
  // SEKCJA 4: WIZUALNY TRENER 3 RODZAJÓW PARKOWANIA EGZAMINACYJNEGO W WORD
  // ═══════════════════════════════════════════════════════════════════════════
  List<WordParkingPhaseGuide> _parkingGuidesForCurrentMode() {
    switch (_selectedParkingType) {
      case WordParkingType.perpendicular:
        if (_perpendicularDirection == WordPerpendicularDirection.forward) {
          return const <WordParkingPhaseGuide>[
            WordParkingPhaseGuide(
              phaseTitle: 'Krok 1 (0–25%): Dojazd z dużym odstępem bocznym',
              mirrorReference:
                  'Zachowaj ok. 1,5–2 m odstępu od zaparkowanych aut; włącz kierunkowskaz przed stanowiskiem.',
              steeringAction: 'Koła prosto, powolna jazda na półsprzęgle.',
              wordExamTip:
                  'Zbyt mały odstęp boczny uniemożliwia bezpieczne wejście przodem bez zahaczenia sąsiedniego auta.',
            ),
            WordParkingPhaseGuide(
              phaseTitle:
                  'Krok 2 (25–60%): Punkt odniesienia pod lusterkiem',
              mirrorReference:
                  'Gdy Twoje prawe/lewe lusterko boczne minie bliższą linię stanowiska (ok. połowy szerokości miejsca przed Tobą).',
              steeringAction:
                  'Skręć kierownicę do oporu w stronę stanowiska i kontroluj narożnik maski oraz wewnętrzne lusterko.',
              wordExamTip:
                  'Obserwuj oba lusterka boczne, żeby tylne koło nie najechało na linię lub krawędź sąsiedniego auta.',
            ),
            WordParkingPhaseGuide(
              phaseTitle: 'Krok 3 (60–85%): Wjazd i prostowanie toru',
              mirrorReference:
                  'Gdy w obu lusterkach bocznych linie stanowiska stają się równoległe do boków auta.',
              steeringAction:
                  'Wyprostuj koła (1,5 obrotu kierownicy) i wjedź prosto w głąb stanowiska.',
              wordExamTip:
                  'Pamiętaj: przysługuje Ci maksymalnie 1 korekta przy wjeździe (cofnięcie i ponowny wjazd) oraz 1 korekta przy wyjeździe!',
            ),
            WordParkingPhaseGuide(
              phaseTitle: 'Krok 4 (85–100%): Zatrzymanie przed linią/krawężnikiem',
              mirrorReference:
                  'Sprawdź w lusterku bocznym, czy dolna krawędź lusterka zrównała się z linią końca stanowiska lub krawężnikiem.',
              steeringAction:
                  'Zatrzymaj pojazd równolegle między liniami, wrzuć luz i zaciągnij hamulec postojowy.',
              wordExamTip:
                  'Wyjazd z prostopadłego tyłem: upewnij się przez tylną szybę i lusterka, kierunkowskaz w stronę wyjazdu (1 dopuszczalna korekta).',
            ),
          ];
        }
        return const <WordParkingPhaseGuide>[
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 1 (0–25%): Ustawienie przed stanowiskiem',
            mirrorReference:
                'Jedź ok. 1 m od linii stanowisk; włącz kierunkowskaz w stronę planowanego miejsca.',
            steeringAction:
                'Przejedź stanowisko tak, aby Twoje ramię/słupek B zrównał się ze środkiem kolejnego miejsca (lub ok. 1,5 stanowiska dalej).',
            wordExamTip:
                'Parkowanie prostopadłe tyłem daje znacznie lepszą manewrowość i łatwiejszy wyjazd przodem.',
          ),
          WordParkingPhaseGuide(
            phaseTitle:
                'Krok 2 (25–60%): Punkt odniesienia w lusterku wewnętrznym/bocznym',
            mirrorReference:
                'Wrzuć bieg wsteczny (R), obserwuj w lusterku bocznym róg sąsiedniego auta / linię stanowiska.',
            steeringAction:
                'Gdy tylne koło mija linię stanowiska, skręć kierownicę maksymalnie w stronę miejsca parkingowego.',
            wordExamTip:
                'Kontroluj jednocześnie przeciwległy przedni narożnik auta, aby nie zahaczyć sąsiedniego pojazdu.',
          ),
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 3 (60–85%): Wyrównanie w obu lusterkach',
            mirrorReference:
                'Gdy w lewym i prawym lusterku bocznym widzisz równoległe linie po obu stronach nadwozia.',
            steeringAction:
                'Wyprostuj koła i kontynuuj powolne cofanie prostopadle do tylnej linii.',
            wordExamTip:
                'Dozwolona jest 1 korekta toru jazdy przy wjeździe (podjazd do przodu i ponowne cofnięcie).',
          ),
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 4 (85–100%): Zatrzymanie w obrysie stanowiska',
            mirrorReference:
                'W lusterku bocznym sprawdź, czy tylny zderzak/klamka nie przekracza tylnej linii lub krawężnika.',
            steeringAction: 'Zatrzymaj pojazd, włącz luz i zaciągnij ręczny.',
            wordExamTip:
                'W WORD samochód musi zmieścić się w całości w obrysie wyznaczonego stanowiska (łącznie z lusterkami).',
          ),
        ];
      case WordParkingType.diagonal:
        return const <WordParkingPhaseGuide>[
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 1 (0–25%): Dojazd z bezpiecznym odstępem',
            mirrorReference:
                'Zachowaj ok. 1–1,5 m odstępu od linii stanowisk skośnych (45°); włącz kierunkowskaz.',
            steeringAction: 'Jedź powoli na 1. biegu z kontrolowanym półsprzęgłem.',
            wordExamTip:
                'Stanowisko skośne jest ustawione pod kątem ok. 45° zgodnie z kierunkiem ruchu — wjeżdżasz wyłącznie przodem.',
          ),
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 2 (25–60%): Punkt odniesienia w lusterku bocznym',
            mirrorReference:
                'Gdy Twoje lusterko boczne po stronie stanowiska zrówna się z bliższą linią skośną (lub rogiem sąsiedniego auta).',
            steeringAction:
                'Skręć kierownicę płynnie (ok. 1 pełny obrót) w kierunku stanowiska skośnego.',
            wordExamTip:
                'Nie skręcaj zbyt wcześnie — inaczej tylne koło zetnie bliższą linię skośną!',
          ),
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 3 (60–85%): Ustawienie równoległe do linii skośnych',
            mirrorReference:
                'W obu lusterkach bocznych sprawdź równe odstępy od skośnych linii bocznych.',
            steeringAction:
                'Wyprostuj kierownicę, gdy przód auta wejdzie w oś stanowiska pod kątem 45°.',
            wordExamTip:
                'Przy wjeździe i wyjeździe na egzaminie WORD przysługuje 1 korekta toru jazdy.',
          ),
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 4 (85–100%): Zatrzymanie i wyjazd tyłem',
            mirrorReference:
                'Zatrzymaj się przed linią końcową / krawężnikiem (widocznym tuż pod lusterkiem bocznym).',
            steeringAction:
                'Przy wyjeździe tyłem: włącz kierunkowskaz, wyjedź prosto do momentu minięcia sąsiedniego auta słupkiem B, potem skręć.',
            wordExamTip:
                'Wyjeżdżając tyłem ze skosu, obserwuj szczególnie martwe pole za słupkiem C oraz ruch na pasie za Tobą.',
          ),
        ];
      case WordParkingType.parallel:
        return const <WordParkingPhaseGuide>[
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 1 (0–25%): Ustawienie równolegle do auta przed luką',
            mirrorReference:
                'Zatrzymaj się równolegle ok. 0,5–0,7 m obok auta stojącego przed miejscem („kopertą”); włącz prawy kierunkowskaz.',
            steeringAction:
                'Lusterka lub tylne zderzaki obu aut na jednej linii (w zależności od długości auta), wrzuć bieg wsteczny (R).',
            wordExamTip:
                'Zbyt duży odstęp (> 1 m) sprawi, że auto wyląduje za daleko od krawężnika; zbyt mały (< 0,3 m) grozi kolizją.',
          ),
          WordParkingPhaseGuide(
            phaseTitle:
                'Krok 2 (25–55%): Pierwszy skręt do oporu (tylna szybka)',
            mirrorReference:
                'Cofaj prosto aż w tylnej prawej trójkątnej szybce (lub przy słupku C) zniknie tył/lampa sąsiedniego auta.',
            steeringAction:
                'Skręć kierownicę maksymalnie w prawo i cofaj pod kątem ok. 45° do krawężnika.',
            wordExamTip:
                'W prawym lusterku obserwuj krawężnik, a w lewym lusterku kontroluj zbliżający się przód auta stojącego z tyłu.',
          ),
          WordParkingPhaseGuide(
            phaseTitle:
                'Krok 3 (55–80%): Wyprostowanie kół i punkt w lewym lusterku',
            mirrorReference:
                'W lewym lusterku bocznym zobaczysz oba reflektory auta z tyłu (lub w prawym lusterku tylna klamka zbliża się do krawężnika).',
            steeringAction:
                'Wyprostuj koła i cofnij prosto kilkadziesiąt centymetrów w głąb luki.',
            wordExamTip:
                'Gdy prawy przedni narożnik minie tylny zderzak auta z przodu — czas na kontrę w lewo.',
          ),
          WordParkingPhaseGuide(
            phaseTitle: 'Krok 4 (80–100%): Kontra w lewo i wyrównanie („koperta”)',
            mirrorReference:
                'W prawym lusterku kontroluj równoległość boku auta do krawężnika (odległość max ~20–30 cm).',
            steeringAction:
                'Skręć kierownicę maksymalnie w lewo, wyrównaj auto równolegle między dwoma autami, wyprostuj koła i wyśrodkuj.',
            wordExamTip:
                'WORD: Dozwolona jest 1 korekta przy wjeździe oraz 1 korekta przy wyjeździe! Nie wolno wjechać na krawężnik ani dotknąć aut.',
          ),
        ];
    }
  }

  Widget _buildParkingTrainerSection(AppColorExtension colors, bool isDark) {
    final guides = _parkingGuidesForCurrentMode();
    final int activePhaseIndex = _parkingProgress < 0.25
        ? 0
        : (_parkingProgress < 0.60 ? 1 : (_parkingProgress < 0.85 ? 2 : 3));
    final activeGuide = guides[activePhaseIndex];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Wizualny Trener 3 Rodzajów Parkowania WORD',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final type in WordParkingType.values)
                      ChoiceChip(
                        key: Key('yard_parking_type_${type.name}'),
                        selected: _selectedParkingType == type,
                        onSelected: (_) {
                          HapticService.selectionClick();
                          setState(() {
                            _selectedParkingType = type;
                            _parkingProgress = 0.0;
                          });
                        },
                        avatar: Icon(
                          type.icon,
                          size: 16,
                          color: _selectedParkingType == type
                              ? Colors.white
                              : colors.primary,
                        ),
                        label: Text(type.label),
                        showCheckmark: false,
                        selectedColor: colors.primary,
                        backgroundColor: colors.surfaceElevated,
                        labelStyle: AppTypography.labelMedium.copyWith(
                          color: _selectedParkingType == type
                              ? Colors.white
                              : colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                if (_selectedParkingType == WordParkingType.perpendicular) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'Kierunek wjazdu:',
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      for (final dir in WordPerpendicularDirection.values) ...[
                        ChoiceChip(
                          key: Key('yard_parking_perp_${dir.name}'),
                          selected: _perpendicularDirection == dir,
                          onSelected: (_) {
                            HapticService.selectionClick();
                            setState(() {
                              _perpendicularDirection = dir;
                              _parkingProgress = 0.0;
                            });
                          },
                          label: Text(dir.label),
                          showCheckmark: false,
                          selectedColor: colors.secondary,
                          backgroundColor: colors.surfaceElevated,
                          labelStyle: AppTypography.labelSmall.copyWith(
                            color: _perpendicularDirection == dir
                                ? Colors.white
                                : colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  key: const Key('yard_parking_correction_rule_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.warning.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.rule_rounded,
                        size: 20,
                        color: colors.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Zasada egzaminacyjna WORD: Dopuszczalna jest maksymalnie 1 korekta toru jazdy przy wjeździe oraz 1 korekta przy wyjeździe! Najechanie na linię lub kontakt z sąsiednim pojazdem/pachołkiem = błąd przerywający egzamin.',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 250,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CustomPaint(
                      key: const Key('yard_parking_canvas'),
                      painter: _WordParkingCanvasPainter(
                        parkingType: _selectedParkingType,
                        perpendicularDirection: _perpendicularDirection,
                        progress: _parkingProgress,
                        colors: colors,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Postęp manewru:',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(_parkingProgress * 100).round()}%',
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Korekty WORD: max 1 wjazd / 1 wyjazd',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  key: const Key('yard_parking_progress_slider'),
                  value: _parkingProgress,
                  onChanged: (v) => setState(() => _parkingProgress = v),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      backgroundColor: colors.surfaceElevated,
                      side: BorderSide(color: colors.border),
                      labelStyle: AppTypography.labelSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      label: const Text('0% Dojazd'),
                      onPressed: () => setState(() => _parkingProgress = 0.0),
                    ),
                    ActionChip(
                      backgroundColor: colors.surfaceElevated,
                      side: BorderSide(color: colors.border),
                      labelStyle: AppTypography.labelSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      label: const Text('35% Punkt w lusterku'),
                      onPressed: () => setState(() => _parkingProgress = 0.35),
                    ),
                    ActionChip(
                      backgroundColor: colors.surfaceElevated,
                      side: BorderSide(color: colors.border),
                      labelStyle: AppTypography.labelSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      label: const Text('70% Wyrównanie'),
                      onPressed: () => setState(() => _parkingProgress = 0.70),
                    ),
                    ActionChip(
                      backgroundColor: colors.surfaceElevated,
                      side: BorderSide(color: colors.border),
                      labelStyle: AppTypography.labelSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      label: const Text('100% Finał'),
                      onPressed: () => setState(() => _parkingProgress = 1.0),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            key: const Key('yard_parking_active_guide_box'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                colors.primary.withValues(alpha: 0.06),
                colors.card,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.primary.withValues(alpha: 0.35),
              ),
              boxShadow: isDark ? null : AppColors.lightCardShadows,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activeGuide.phaseTitle,
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                _buildGuideDetailRow(
                  colors: colors,
                  icon: Icons.visibility_rounded,
                  label: 'Punkt odniesienia (lusterka/szyby)',
                  text: activeGuide.mirrorReference,
                ),
                const SizedBox(height: 6),
                _buildGuideDetailRow(
                  colors: colors,
                  icon: Icons.directions_car_rounded,
                  label: 'Ruch kierownicą',
                  text: activeGuide.steeringAction,
                ),
                const SizedBox(height: 6),
                _buildGuideDetailRow(
                  colors: colors,
                  icon: Icons.verified_user_rounded,
                  label: 'Wskazówka egzaminatora WORD',
                  text: activeGuide.wordExamTip,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideDetailRow({
    required AppColorExtension colors,
    required IconData icon,
    required String label,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: text),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHillAndErrorsSection(AppColorExtension colors) {
    final filteredErrors = _errorFilter == WordCriticalErrorCategory.all
        ? wordCriticalErrorsTable
        : wordCriticalErrorsTable
            .where((e) => e.category == _errorFilter)
            .toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Zadanie 2b: Górka
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Zadanie 2b: Ruszanie na wzniesieniu („Górka”)',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Limit WORD: pojazd NIE może cofnąć się do tyłu o więcej niż 0,2 metra (20 cm), a silnik nie może zgasnąć dwukrotnie.',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 148,
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: CustomPaint(
                    key: const Key('yard_hill_canvas'),
                    painter: _HillStartPainter(stage: _hillStage),
                    child: const SizedBox.expand(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('yard_hill_stage_0'),
                      selected: _hillStage == 0,
                      onSelected: (_) => setState(() => _hillStage = 0),
                      label: const Text('1. Ręczny zaciągnięty + 1. bieg'),
                      showCheckmark: false,
                      selectedColor: colors.primary,
                      backgroundColor: colors.surfaceElevated,
                      side: BorderSide(
                        color: _hillStage == 0 ? colors.primary : colors.border,
                      ),
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: _hillStage == 0
                            ? Colors.white
                            : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    ChoiceChip(
                      key: const Key('yard_hill_stage_1'),
                      selected: _hillStage == 1,
                      onSelected: (_) => setState(() => _hillStage = 1),
                      label: const Text('2. Gaz + półsprzęgło (moment brania)'),
                      showCheckmark: false,
                      selectedColor: colors.primary,
                      backgroundColor: colors.surfaceElevated,
                      side: BorderSide(
                        color: _hillStage == 1 ? colors.primary : colors.border,
                      ),
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: _hillStage == 1
                            ? Colors.white
                            : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    ChoiceChip(
                      key: const Key('yard_hill_stage_2'),
                      selected: _hillStage == 2,
                      onSelected: (_) => setState(() => _hillStage = 2),
                      label: const Text('3. Opuść ręczny → Ruszenie (< 20 cm)'),
                      showCheckmark: false,
                      selectedColor: colors.primary,
                      backgroundColor: colors.surfaceElevated,
                      side: BorderSide(
                        color: _hillStage == 2 ? colors.primary : colors.border,
                      ),
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: _hillStage == 2
                            ? Colors.white
                            : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  switch (_hillStage) {
                    0 =>
                      'Zatrzymaj się na wzniesieniu, zaciągnij hamulec postojowy (ręczny), wrzuć 1. bieg i chwyć dźwignię ręcznego (wciśnij przycisk, ale NIE opuszczaj jeszcze dźwigni).',
                    1 =>
                      'Dodaj lekko gazu (ok. 1500–2000 obr./min) i powoli podnoś sprzęgło do „momentu brania” — poczujesz lekkie uniesienie przodu i drganie. Zatrzymaj lewą nogę nieruchomo!',
                    _ =>
                      'Trzymając sprzęgło w punkcie brania, płynnie opuść hamulec ręczny do samego dołu. Auto płynnie ruszy pod górę bez cofnięcia się o ponad 0,2 m (20 cm).',
                  },
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tabela 12 błędów przerywających egzamin
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tabela 12 Błędów Przerywających Egzamin WORD',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Poniższe 12 zachowań skutkuje natychmiastowym przerwaniem egzaminu i wynikiem negatywnym (Załącznik nr 2 Rozporządzenia MI).',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (int i = 0;
                          i < WordCriticalErrorCategory.values.length;
                          i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        ChoiceChip(
                          key: Key(
                            'yard_error_filter_${WordCriticalErrorCategory.values[i].name}',
                          ),
                          selected: _errorFilter ==
                              WordCriticalErrorCategory.values[i],
                          onSelected: (_) => setState(
                            () => _errorFilter =
                                WordCriticalErrorCategory.values[i],
                          ),
                          label: Text(
                            WordCriticalErrorCategory.values[i].label,
                          ),
                          showCheckmark: false,
                          selectedColor: colors.primary,
                          backgroundColor: colors.surfaceElevated,
                          side: BorderSide(
                            color: _errorFilter ==
                                    WordCriticalErrorCategory.values[i]
                                ? colors.primary
                                : colors.border,
                          ),
                          labelStyle: AppTypography.labelMedium.copyWith(
                            color: _errorFilter ==
                                    WordCriticalErrorCategory.values[i]
                                ? Colors.white
                                : colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final err in filteredErrors) ...[
                  Container(
                    key: Key('yard_critical_error_${err.number}'),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.error.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.error,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${err.number}',
                            style: AppTypography.labelMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                err.title,
                                style: AppTypography.labelLarge.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                err.legalBasis,
                                style: AppTypography.labelSmall.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                err.consequence,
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
          ),
        ],
      ),
    );
  }
}

class _ChecklistStatusRow extends StatelessWidget {
  final bool checked;
  final String label;

  const _ChecklistStatusRow({
    required this.checked,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Icon(
          checked ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 18,
          color: checked ? colors.success : colors.textSecondary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: checked ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _LightOptionButton extends StatelessWidget {
  final ExternalLightCheckItem option;
  final bool selected;
  final bool isCorrectOption;
  final bool showFeedback;
  final VoidCallback onTap;

  const _LightOptionButton({
    super.key,
    required this.option,
    required this.selected,
    required this.isCorrectOption,
    required this.showFeedback,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    Color borderColor = colors.border;
    Color bgColor = colors.surfaceElevated;
    if (selected) {
      borderColor = isCorrectOption ? colors.success : colors.error;
      bgColor = (isCorrectOption ? colors.success : colors.error)
          .withValues(alpha: 0.10);
    } else if (showFeedback && isCorrectOption) {
      borderColor = colors.success.withValues(alpha: 0.6);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? (isCorrectOption
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded)
                    : Icons.lightbulb_outline_rounded,
                size: 18,
                color: selected
                    ? (isCorrectOption ? colors.success : colors.error)
                    : colors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  option.howToTurnOn,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchPhaseButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ArchPhaseButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 36),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      child: Text(label, style: AppTypography.labelSmall),
    );
  }
}

class _ArchPhaseAdvice {
  final String title;
  final String instruction;
  final String mirrorFocus;
  final Color accentColor;

  const _ArchPhaseAdvice({
    required this.title,
    required this.instruction,
    required this.mirrorFocus,
    required this.accentColor,
  });
}

/// Rysuje schemat 2D pasa ruchu („Łuk / Rękaw”) z góry wraz z kopertami, pachołkami i autem.
class _ManeuveringYardArchPainter extends CustomPainter {
  final double progress;
  final bool isReverse;

  _ManeuveringYardArchPainter({
    required this.progress,
    required this.isReverse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Tło asfaltu
    final asphaltPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawRect(Offset.zero & size, asphaltPaint);

    // Ścieżka środka pasa: prosta w prawo + łuk w dół-prawo
    final startCenter = Offset(w * 0.14, h * 0.30);
    final straightEnd = Offset(w * 0.46, h * 0.30);
    final arcCenter = Offset(w * 0.46, h * 0.72);
    final arcRadius = h * 0.42;

    // Rysowanie białych linii ciągłych pasa (szerokość 2.5 m -> laneHalfWidth)
    final laneHalf = h * 0.125;
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;

    // Górna i dolna linia odcinka prostego
    canvas.drawLine(
      Offset(w * 0.08, startCenter.dy - laneHalf),
      Offset(straightEnd.dx, straightEnd.dy - laneHalf),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.08, startCenter.dy + laneHalf),
      Offset(straightEnd.dx, straightEnd.dy + laneHalf),
      linePaint,
    );

    // Zewnętrzny i wewnętrzny łuk
    final outerRect = Rect.fromCircle(
      center: arcCenter,
      radius: arcRadius + laneHalf,
    );
    final innerRect = Rect.fromCircle(
      center: arcCenter,
      radius: arcRadius - laneHalf,
    );
    canvas.drawArc(outerRect, -math.pi / 2, math.pi / 2, false, linePaint);
    canvas.drawArc(innerRect, -math.pi / 2, math.pi / 2, false, linePaint);

    // Koperta startowa (lewa) i koperta końcowa (prawy dół)
    final envelopePaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    final startEnv = Rect.fromLTWH(
      w * 0.08,
      startCenter.dy - laneHalf,
      w * 0.14,
      laneHalf * 2,
    );
    canvas.drawRect(startEnv, envelopePaint);

    final endEnv = Rect.fromLTWH(
      arcCenter.dx + arcRadius - laneHalf,
      arcCenter.dy,
      laneHalf * 2,
      h * 0.18,
    );
    canvas.drawRect(endEnv, envelopePaint);
    canvas.drawRect(endEnv, linePaint);
    canvas.drawRect(startEnv, linePaint);

    // Pachołki / tyczki WORD (pomarańczowo-białe punkty)
    final coneOuterPaint = Paint()..color = const Color(0xFFF97316);
    final coneInnerPaint = Paint()..color = Colors.white;
    final cones = <Offset>[
      Offset(w * 0.08, startCenter.dy - laneHalf),
      Offset(w * 0.08, startCenter.dy + laneHalf),
      Offset(w * 0.28, startCenter.dy - laneHalf),
      Offset(w * 0.28, startCenter.dy + laneHalf),
      Offset(straightEnd.dx, straightEnd.dy - laneHalf),
      Offset(straightEnd.dx, straightEnd.dy + laneHalf),
      Offset(
        arcCenter.dx + (arcRadius + laneHalf) * math.cos(-math.pi / 4),
        arcCenter.dy + (arcRadius + laneHalf) * math.sin(-math.pi / 4),
      ),
      Offset(
        arcCenter.dx + (arcRadius - laneHalf) * math.cos(-math.pi / 4),
        arcCenter.dy + (arcRadius - laneHalf) * math.sin(-math.pi / 4),
      ),
      Offset(arcCenter.dx + arcRadius + laneHalf, arcCenter.dy + h * 0.18),
      Offset(arcCenter.dx + arcRadius - laneHalf, arcCenter.dy + h * 0.18),
    ];
    for (final c in cones) {
      canvas.drawCircle(c, 5.2, coneOuterPaint);
      canvas.drawCircle(c, 2.1, coneInnerPaint);
    }

    // Pozycja i kąt auta na podstawie suwaka (0..0.5 przód, 0.5..1.0 powrót tyłem)
    final double pathT = progress <= 0.5 ? (progress * 2.0) : (1.0 - progress) * 2.0;
    late Offset carPos;
    late double carAngle;
    if (pathT <= 0.45) {
      final t = pathT / 0.45;
      carPos = Offset.lerp(startCenter, straightEnd, t)!;
      carAngle = 0.0;
    } else {
      final t = (pathT - 0.45) / 0.55;
      final theta = -math.pi / 2 + t * (math.pi / 2);
      carPos = Offset(
        arcCenter.dx + arcRadius * math.cos(theta),
        arcCenter.dy + arcRadius * math.sin(theta),
      );
      carAngle = theta + math.pi / 2;
    }

    // Rysowanie auta z góry
    canvas.save();
    canvas.translate(carPos.dx, carPos.dy);
    canvas.rotate(carAngle);

    final carBody = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-18, -10, 36, 20),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      carBody,
      Paint()..color = isReverse ? const Color(0xFFF59E0B) : const Color(0xFF3B82F6),
    );
    // Przednia szyba
    canvas.drawRect(
      const Rect.fromLTWH(4, -7.5, 6, 15),
      Paint()..color = const Color(0xFFBAE6FD),
    );
    // Tylna szyba (podświetlana na cofaniu!)
    canvas.drawRect(
      const Rect.fromLTWH(-13, -7, 4, 14),
      Paint()
        ..color = isReverse ? const Color(0xFFFEF08A) : const Color(0xFF93C5FD),
    );
    // Lusterka boczne
    canvas.drawRect(
      const Rect.fromLTWH(2, -13, 4, 3),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      const Rect.fromLTWH(2, 10, 4, 3),
      Paint()..color = Colors.white,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ManeuveringYardArchPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isReverse != isReverse;
  }
}

/// Rysuje profil boczny wzniesienia („Górka”) i limit cofnięcia 0,2 m (20 cm).
class _HillStartPainter extends CustomPainter {
  final int stage;

  _HillStartPainter({required this.stage});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Rampa wzniesienia
    final rampPath = Path()
      ..moveTo(0, h * 0.85)
      ..lineTo(w * 0.82, h * 0.25)
      ..lineTo(w, h * 0.25)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      rampPath,
      Paint()..color = const Color(0xFF334155).withValues(alpha: 0.25),
    );
    canvas.drawLine(
      Offset(0, h * 0.85),
      Offset(w * 0.82, h * 0.25),
      Paint()
        ..color = const Color(0xFF64748B)
        ..strokeWidth = 3,
    );

    // Linia graniczna cofnięcia 0,2 m (20 cm) za tylnym kołem
    final limitX = w * 0.31;
    canvas.drawLine(
      Offset(limitX, h * 0.42),
      Offset(limitX, h * 0.72),
      Paint()
        ..color = const Color(0xFFEF4444)
        ..strokeWidth = 2.5,
    );

    // Pozycja auta zależna od etapu
    final carOffset = switch (stage) {
      0 => Offset(w * 0.44, h * 0.50),
      1 => Offset(w * 0.45, h * 0.49),
      _ => Offset(w * 0.62, h * 0.37),
    };

    canvas.save();
    canvas.translate(carOffset.dx, carOffset.dy);
    canvas.rotate(-0.35);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-26, -16, 52, 18),
        const Radius.circular(6),
      ),
      Paint()
        ..color =
            stage == 2 ? const Color(0xFF10B981) : const Color(0xFF2563EB),
    );
    canvas.drawCircle(
      const Offset(-16, 4),
      6,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawCircle(
      const Offset(16, 4),
      6,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HillStartPainter oldDelegate) {
    return oldDelegate.stage != stage;
  }
}

class _WordParkingCanvasPainter extends CustomPainter {
  final WordParkingType parkingType;
  final WordPerpendicularDirection perpendicularDirection;
  final double progress;
  final AppColorExtension colors;

  const _WordParkingCanvasPainter({
    required this.parkingType,
    required this.perpendicularDirection,
    required this.progress,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Asfalt placu
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF1E293B),
    );

    final Paint linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final Paint parkedCarPaint = Paint()..color = const Color(0xFF64748B);

    switch (parkingType) {
      case WordParkingType.perpendicular:
        _paintPerpendicular(canvas, w, h, linePaint, parkedCarPaint);
      case WordParkingType.diagonal:
        _paintDiagonal(canvas, w, h, linePaint, parkedCarPaint);
      case WordParkingType.parallel:
        _paintParallel(canvas, w, h, linePaint, parkedCarPaint);
    }
  }

  void _paintPerpendicular(
    Canvas canvas,
    double w,
    double h,
    Paint linePaint,
    Paint parkedCarPaint,
  ) {
    // 3 stanowiska prostopadłe u góry
    const double slotW = 74;
    const double slotH = 104;
    final double centerX = w * 0.52;
    for (int i = -1; i <= 1; i++) {
      final double x = centerX + i * slotW;
      canvas.drawRect(
        Rect.fromLTWH(x - slotW / 2, 18, slotW, slotH),
        linePaint,
      );
      if (i != 0) {
        _drawSimpleCar(
          canvas,
          Offset(x, 70),
          math.pi / 2,
          parkedCarPaint,
          isExamCar: false,
        );
      }
    }

    // Pozycja auta egzaminacyjnego
    final double t = progress.clamp(0.0, 1.0);
    late Offset carPos;
    late double angle;
    if (perpendicularDirection == WordPerpendicularDirection.forward) {
      if (t < 0.35) {
        final double k = t / 0.35;
        carPos = Offset(w * 0.16 + k * (centerX - w * 0.16 - 38), h * 0.72);
        angle = 0.0;
      } else {
        final double k = (t - 0.35) / 0.65;
        carPos = Offset(
          (centerX - 38) + k * 38,
          h * 0.72 - k * (h * 0.72 - 72),
        );
        angle = -k * (math.pi / 2);
      }
    } else {
      if (t < 0.35) {
        final double k = t / 0.35;
        carPos = Offset(w * 0.16 + k * (centerX + 52 - w * 0.16), h * 0.72);
        angle = 0.0;
      } else {
        final double k = (t - 0.35) / 0.65;
        carPos = Offset(
          (centerX + 52) - k * 52,
          h * 0.72 - k * (h * 0.72 - 72),
        );
        angle = k * (math.pi / 2);
      }
    }
    _drawSimpleCar(
      canvas,
      carPos,
      angle,
      Paint()..color = colors.primary,
      isExamCar: true,
    );
  }

  void _paintDiagonal(
    Canvas canvas,
    double w,
    double h,
    Paint linePaint,
    Paint parkedCarPaint,
  ) {
    final double centerX = w * 0.54;
    for (int i = -1; i <= 1; i++) {
      final double bx = centerX + i * 78;
      final Path slot = Path()
        ..moveTo(bx - 60, 20)
        ..lineTo(bx + 12, 20)
        ..lineTo(bx + 44, 114)
        ..lineTo(bx - 28, 114)
        ..close();
      canvas.drawPath(slot, linePaint);
      if (i != 0) {
        _drawSimpleCar(
          canvas,
          Offset(bx - 8, 67),
          -math.pi / 4 - math.pi / 2,
          parkedCarPaint,
          isExamCar: false,
        );
      }
    }

    final double t = progress.clamp(0.0, 1.0);
    late Offset carPos;
    late double angle;
    if (t < 0.35) {
      final double k = t / 0.35;
      carPos = Offset(w * 0.15 + k * (centerX - 36 - w * 0.15), h * 0.72);
      angle = 0.0;
    } else {
      final double k = (t - 0.35) / 0.65;
      carPos = Offset(
        (centerX - 36) + k * 28,
        h * 0.72 - k * (h * 0.72 - 67),
      );
      angle = -k * (math.pi / 4);
    }
    _drawSimpleCar(
      canvas,
      carPos,
      angle,
      Paint()..color = colors.primary,
      isExamCar: true,
    );
  }

  void _paintParallel(
    Canvas canvas,
    double w,
    double h,
    Paint linePaint,
    Paint parkedCarPaint,
  ) {
    // Krawężnik u góry
    canvas.drawLine(
      const Offset(20, 28),
      Offset(w - 20, 28),
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..strokeWidth = 6,
    );

    // Linia koperty między 2 autami
    final double gapLeft = w * 0.34;
    final double gapRight = w * 0.66;
    canvas.drawRect(
      Rect.fromLTRB(gapLeft, 28, gapRight, 94),
      linePaint,
    );

    // Dwa zaparkowane auta
    _drawSimpleCar(
      canvas,
      Offset(w * 0.20, 62),
      0.0,
      parkedCarPaint,
      isExamCar: false,
    );
    _drawSimpleCar(
      canvas,
      Offset(w * 0.80, 62),
      0.0,
      parkedCarPaint,
      isExamCar: false,
    );

    // Auto egzaminacyjne: podjazd obok przedniego auta -> cofanie do koperty -> wyrównanie
    final double t = progress.clamp(0.0, 1.0);
    late Offset carPos;
    late double angle;
    if (t < 0.25) {
      final double k = t / 0.25;
      carPos = Offset(w * 0.45 + k * (w * 0.78 - w * 0.45), h * 0.64);
      angle = 0.0;
    } else if (t < 0.70) {
      final double k = (t - 0.25) / 0.45;
      carPos = Offset(
        w * 0.78 - k * (w * 0.78 - w * 0.56),
        h * 0.64 - k * (h * 0.64 - 84),
      );
      angle = -0.52 * math.sin(k * math.pi * 0.65);
    } else {
      final double k = (t - 0.70) / 0.30;
      carPos = Offset(
        w * 0.56 - k * (w * 0.56 - w * 0.50),
        84 - k * (84 - 62),
      );
      angle = -0.45 * (1.0 - k);
    }
    _drawSimpleCar(
      canvas,
      carPos,
      angle,
      Paint()..color = colors.primary,
      isExamCar: true,
    );
  }

  void _drawSimpleCar(
    Canvas canvas,
    Offset center,
    double angle,
    Paint bodyPaint, {
    required bool isExamCar,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final RRect body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 64, height: 32),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, bodyPaint);
    if (isExamCar) {
      // Lusterka boczne oraz przednia szyba dla orientacji
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(10, -12, 14, 24),
          const Radius.circular(3),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      final Paint mirrorPaint = Paint()..color = const Color(0xFFF59E0B);
      canvas.drawRect(const Rect.fromLTWH(8, -20, 6, 4), mirrorPaint);
      canvas.drawRect(const Rect.fromLTWH(8, 16, 6, 4), mirrorPaint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WordParkingCanvasPainter oldDelegate) {
    return oldDelegate.parkingType != parkingType ||
        oldDelegate.perpendicularDirection != perpendicularDirection ||
        oldDelegate.progress != progress;
  }
}
