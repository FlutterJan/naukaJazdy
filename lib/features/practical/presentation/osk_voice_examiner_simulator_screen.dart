import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/widgets/engine_bay_interactive_diagram.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';

/// 9 oficjalnych świateł zewnętrznych losowanych w Zadaniu 1 na placu WORD (kat. B).
enum VoiceExaminerLightId {
  position(
    id: 'position',
    name: 'Światła pozycyjne',
    requiredZone: VehicleLightZone.frontAndRear,
    hint: 'Przekręć przełącznik na pozycję 1 (pozycyjne). Świecą z przodu i z tyłu.',
  ),
  lowBeam(
    id: 'low_beam',
    name: 'Światła mijania („krótkie”)',
    requiredZone: VehicleLightZone.frontMain,
    hint: 'Włącz zapłon i przekręć przełącznik świateł na pozycję 2 (mijania).',
  ),
  highBeam(
    id: 'high_beam',
    name: 'Światła drogowe („długie”)',
    requiredZone: VehicleLightZone.frontMain,
    hint: 'Włącz zapłon + światła mijania, a następnie popchnij manetkę świateł drogowych.',
  ),
  brake(
    id: 'brake',
    name: 'Światła hamowania („STOP”)',
    requiredZone: VehicleLightZone.rearBrake,
    hint: 'Włącz zapłon, naciśnij pedał hamulca i poproś egzaminatora o sprawdzenie z tyłu.',
  ),
  reverse(
    id: 'reverse',
    name: 'Światło cofania',
    requiredZone: VehicleLightZone.rearReverse,
    hint: 'Włącz zapłon (BEZ uruchamiania silnika!) i wrzuć bieg wsteczny (R).',
  ),
  indicators(
    id: 'indicators',
    name: 'Kierunkowskazy (lewy i prawy)',
    requiredZone: VehicleLightZone.allSidesBlinkers,
    hint: 'Włącz zapłon i uruchom po kolei lewy oraz prawy kierunkowskaz.',
  ),
  hazard(
    id: 'hazard',
    name: 'Światła awaryjne',
    requiredZone: VehicleLightZone.allSidesBlinkers,
    hint: 'Naciśnij przycisk z czerwonym trójkątem (działają bez zapłonu).',
  ),
  rearFog(
    id: 'rear_fog',
    name: 'Światło przeciwmgłowe tylne',
    requiredZone: VehicleLightZone.rearFog,
    hint: 'Włącz zapłon + światła mijania, a następnie włącz tylne światło przeciwmgłowe.',
  ),
  licensePlate(
    id: 'license_plate',
    name: 'Oświetlenie tablicy rejestracyjnej',
    requiredZone: VehicleLightZone.rearPlate,
    hint: 'Włącz światła pozycyjne lub mijania i sprawdź podświetlenie nad tylną tablicą.',
  );

  final String id;
  final String name;
  final VehicleLightZone requiredZone;
  final String hint;

  const VoiceExaminerLightId({
    required this.id,
    required this.name,
    required this.requiredZone,
    required this.hint,
  });
}

/// Strefa zewnętrzna pojazdu, w której kursant wskazuje świecenie wylosowanego światła.
enum VehicleLightZone {
  frontMain(
    title: 'Przód pojazdu (reflektory główne)',
    subtitle: 'Białe światło z przodu auta',
    icon: Icons.highlight_rounded,
  ),
  frontAndRear(
    title: 'Przód i tył (światła obrysowe/pozycyjne)',
    subtitle: 'Słabsze białe z przodu + czerwone z tyłu + tablica',
    icon: Icons.directions_car_rounded,
  ),
  allSidesBlinkers(
    title: 'Przód, boki (lusterka) i tył (pulsujące)',
    subtitle: 'Pomarańczowe kierunkowskazy na całym obwodzie',
    icon: Icons.compare_arrows_rounded,
  ),
  rearBrake(
    title: 'Tył pojazdu (3 czerwone punkty STOP)',
    subtitle: 'Lewe, prawe i trzecie środkowe światło hamowania',
    icon: Icons.stop_circle_outlined,
  ),
  rearReverse(
    title: 'Tył pojazdu (białe światło w lampie/zderzaku)',
    subtitle: 'Białe światło załączane na biegu wstecznym R',
    icon: Icons.u_turn_left_rounded,
  ),
  rearFog(
    title: 'Tył pojazdu (intensywne czerwone światło)',
    subtitle: 'Mocne czerwone światło po lewej stronie lub obu z tyłu',
    icon: Icons.foggy,
  ),
  rearPlate(
    title: 'Tył pojazdu (nad tylną tablicą rejestracyjną)',
    subtitle: 'Białe podświetlenie tablicy z tyłu auta',
    icon: Icons.badge_outlined,
  );

  final String title;
  final String subtitle;
  final IconData icon;

  const VehicleLightZone({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

/// Wylosowany zestaw egzaminacyjny Zadania 1 (1 z 5 elementów pod maską + 1 z 9 świateł).
@immutable
class VoiceExaminerScenario {
  final ExamCarModel car;
  final EngineBayHotspotId engineElement;
  final VoiceExaminerLightId lightElement;

  const VoiceExaminerScenario({
    required this.car,
    required this.engineElement,
    required this.lightElement,
  });

  factory VoiceExaminerScenario.random(ExamCarModel car, {math.Random? random}) {
    final rng = random ?? math.Random();
    const engineItems = EngineBayHotspotId.values;
    const lightItems = VoiceExaminerLightId.values;
    return VoiceExaminerScenario(
      car: car,
      engineElement: engineItems[rng.nextInt(engineItems.length)],
      lightElement: lightItems[rng.nextInt(lightItems.length)],
    );
  }
}

/// Opcja reguły kontrolnej dla elementu pod maską / sygnału dźwiękowego.
@immutable
class EngineRuleOption {
  final String id;
  final String label;
  final bool isCorrect;

  const EngineRuleOption({
    required this.id,
    required this.label,
    required this.isCorrect,
  });
}

const Map<EngineBayHotspotId, List<EngineRuleOption>> _engineRuleOptionsById = {
  EngineBayHotspotId.engineOil: [
    EngineRuleOption(
      id: 'oil_correct',
      label:
          'Na równym podłożu i wyłączonym silniku: wyjąć bagnet, wytrzeć, włożyć ponownie — ślad pomiędzy MIN a MAX.',
      isCorrect: true,
    ),
    EngineRuleOption(
      id: 'oil_wrong_running',
      label:
          'Sprawdzamy na uruchomionym silniku, odkręcając korek wlewu oleju na górze pokrywy.',
      isCorrect: false,
    ),
    EngineRuleOption(
      id: 'oil_wrong_full',
      label:
          'Olej musi zawsze sięgać powyżej znacznika MAX, aż pod samą szyjkę wlewu.',
      isCorrect: false,
    ),
  ],
  EngineBayHotspotId.coolant: [
    EngineRuleOption(
      id: 'coolant_correct',
      label:
          'Wzrokowo w zbiorniczku wyrównawczym pomiędzy MIN a MAX na zimnym silniku (korka nie odkręcamy na gorącym!).',
      isCorrect: true,
    ),
    EngineRuleOption(
      id: 'coolant_wrong_hot',
      label:
          'Odkręcamy korek zbiorniczka na rozgrzanym silniku i sprawdzamy palcem temperaturę płynu.',
      isCorrect: false,
    ),
    EngineRuleOption(
      id: 'coolant_wrong_dipstick',
      label:
          'Wyciągamy bagnet chłodnicy i wycieramy go szmatką przed ponownym pomiarem.',
      isCorrect: false,
    ),
  ],
  EngineBayHotspotId.brakeFluid: [
    EngineRuleOption(
      id: 'brake_correct',
      label:
          'Wzrokowo na półprzezroczystym zbiorniczku przy podszybiu — poziom pomiędzy znakami MIN a MAX.',
      isCorrect: true,
    ),
    EngineRuleOption(
      id: 'brake_wrong_pump',
      label:
          'Pompuje się pedał hamulca przy otwartym zbiorniczku, aż płyn wyleje się górą.',
      isCorrect: false,
    ),
    EngineRuleOption(
      id: 'brake_wrong_low',
      label:
          'Prawidłowy poziom płynu hamulcowego znajduje się zawsze poniżej kreski MIN.',
      isCorrect: false,
    ),
  ],
  EngineBayHotspotId.washerFluid: [
    EngineRuleOption(
      id: 'washer_correct',
      label:
          'Wzrokowo przez ściankę zbiornika lub po otwarciu niebieskiego korka (płyn widoczny w szyjce / na miarce).',
      isCorrect: true,
    ),
    EngineRuleOption(
      id: 'washer_wrong_min_max',
      label:
          'Poziom sprawdzamy wyłącznie na bagnecie po uruchomieniu silnika i wycieraczek.',
      isCorrect: false,
    ),
    EngineRuleOption(
      id: 'washer_wrong_hot',
      label:
          'Nie wolno otwierać korka spryskiwaczy z powodu wysokiego ciśnienia pary.',
      isCorrect: false,
    ),
  ],
  EngineBayHotspotId.horn: [
    EngineRuleOption(
      id: 'horn_correct',
      label:
          'Wskazać miejsce za przednią atrapą i przy włączonym zapłonie krótko nacisnąć środek kierownicy.',
      isCorrect: true,
    ),
    EngineRuleOption(
      id: 'horn_wrong_off',
      label:
          'Wskazać akumulator i uderzyć w klakson pod maską bez wchodzenia do kabiny.',
      isCorrect: false,
    ),
    EngineRuleOption(
      id: 'horn_wrong_rev',
      label:
          'Uruchomić silnik na wysokich obrotach i przytrzymać pedał hamulca przez 5 sekund.',
      isCorrect: false,
    ),
  ],
};

/// Krok 3: dokładna kolejność przygotowania w kabinie wymagana w PROMPT 54.
enum CockpitOrderItem {
  seat(title: 'Fotel', detail: 'Odległość od sprzęgła i kąt oparcia', icon: Icons.event_seat_rounded),
  headrest(title: 'Zagłówek', detail: 'Środek na wysokości głowy / linii oczu', icon: Icons.airline_seat_recline_normal_rounded),
  mirrors(title: 'Lusterka', detail: 'Wewnętrzne i boczne przy włączonym zapłonie', icon: Icons.visibility_rounded),
  seatbelt(title: 'Pasy', detail: 'Zapięte pewnie, bez skręcenia taśmy', icon: Icons.shield_rounded),
  doors(title: 'Drzwi', detail: 'Kontrola domknięcia drzwi i pokrywy silnika', icon: Icons.sensor_door_rounded);

  final String title;
  final String detail;
  final IconData icon;

  const CockpitOrderItem({
    required this.title,
    required this.detail,
    required this.icon,
  });
}

enum _LightDialMode { off, position, lowBeam }

enum _GearMode { neutral, reverse }

enum _SimulatorStep { engineBay, lights, cockpitOrder, verdict }

/// Interaktywny symulator rozmowy z egzaminatorem WORD na placu manewrowym (Zadanie 1).
class OskVoiceExaminerSimulatorScreen extends StatefulWidget {
  final VoiceExaminerScenario? initialScenario;
  final math.Random? random;
  final Duration timeLimit;

  const OskVoiceExaminerSimulatorScreen({
    super.key,
    this.initialScenario,
    this.random,
    this.timeLimit = const Duration(minutes: 5),
  });

  @override
  State<OskVoiceExaminerSimulatorScreen> createState() =>
      _OskVoiceExaminerSimulatorScreenState();
}

class _OskVoiceExaminerSimulatorScreenState
    extends State<OskVoiceExaminerSimulatorScreen> {
  static const String _passedVerdictText =
      'ZADANIE 1 WYKONANE PRAWIDŁOWO – ZAPRASZAM NA PAS RUCHU (ŁUK)';

  late ExamCarModel _selectedCar;
  late VoiceExaminerScenario _scenario;
  late Duration _remaining;
  Timer? _countdownTimer;

  _SimulatorStep _currentStep = _SimulatorStep.engineBay;
  bool _ttsMuted = false;

  // Krok 1: Pod maską
  EngineBayHotspotId? _selectedHotspot;
  String? _selectedEngineRuleId;

  // Krok 2: Światła zewnętrzne w kabinie + wskazanie strefy
  bool _ignitionOn = false;
  bool _engineRunning = false;
  _LightDialMode _lightDial = _LightDialMode.off;
  bool _highBeamOn = false;
  bool _rearFogOn = false;
  bool _hazardOn = false;
  bool _leftBlinkerChecked = false;
  bool _rightBlinkerChecked = false;
  bool _brakePressed = false;
  bool _askedExaminerToCheckRear = false;
  _GearMode _gear = _GearMode.neutral;
  VehicleLightZone? _selectedLightZone;

  // Krok 3: Kolejność przygotowania w kabinie
  final List<CockpitOrderItem> _cockpitOrderSelection = <CockpitOrderItem>[];

  // Werdykt końcowy
  List<String> _evaluationErrors = <String>[];
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    _selectedCar = widget.initialScenario?.car ?? ExamCarModel.hyundaiI20;
    _scenario = widget.initialScenario ??
        VoiceExaminerScenario.random(_selectedCar, random: widget.random);
    _remaining = widget.timeLimit;
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _speakExaminerCommand();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    QuestionTtsService.instance.stop();
    super.dispose();
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_currentStep == _SimulatorStep.verdict) {
        timer.cancel();
        return;
      }
      if (_remaining.inSeconds <= 1) {
        setState(() {
          _remaining = Duration.zero;
          _timedOut = true;
          _evaluationErrors = <String>[
            'Przekroczono regulaminowy limit 5 minut na wykonanie Zadania 1 na placu manewrowym WORD.',
          ];
          _currentStep = _SimulatorStep.verdict;
        });
        timer.cancel();
        return;
      }
      setState(() {
        _remaining = Duration(seconds: _remaining.inSeconds - 1);
      });
    });
  }

  String _buildExaminerSpeech() {
    return 'Ma Pan lub Pani 5 minut na wykonanie czynności kontrolno-obsługowych '
        'oraz przygotowanie pojazdu do jazdy. '
        'Proszę wskazać i omówić sprawdzenie elementu: ${_scenario.engineElement.title}, '
        'oraz zaprezentować działanie światła: ${_scenario.lightElement.name}.';
  }

  Future<void> _speakExaminerCommand() async {
    if (_ttsMuted) return;
    await QuestionTtsService.instance.speakRaw(
      utteranceKey:
          'voice_examiner_${_scenario.engineElement.name}_${_scenario.lightElement.id}',
      questionText: _buildExaminerSpeech(),
      isYesNo: false,
      answers: const <String>[],
      language: AppLanguage.pl,
    );
  }

  void _startNewDraw({bool keepCar = true, VoiceExaminerScenario? forced}) {
    HapticService.lightImpact();
    setState(() {
      if (!keepCar && forced != null) {
        _selectedCar = forced.car;
      }
      _scenario = forced ??
          VoiceExaminerScenario.random(_selectedCar, random: widget.random);
      _resetStepsState();
      _remaining = widget.timeLimit;
    });
    _startTimer();
    _speakExaminerCommand();
  }

  void _retryCurrentScenario() {
    HapticService.lightImpact();
    setState(() {
      _resetStepsState();
      _remaining = widget.timeLimit;
    });
    _startTimer();
    _speakExaminerCommand();
  }

  void _resetStepsState() {
    _currentStep = _SimulatorStep.engineBay;
    _selectedHotspot = null;
    _selectedEngineRuleId = null;
    _ignitionOn = false;
    _engineRunning = false;
    _lightDial = _LightDialMode.off;
    _highBeamOn = false;
    _rearFogOn = false;
    _hazardOn = false;
    _leftBlinkerChecked = false;
    _rightBlinkerChecked = false;
    _brakePressed = false;
    _askedExaminerToCheckRear = false;
    _gear = _GearMode.neutral;
    _selectedLightZone = null;
    _cockpitOrderSelection.clear();
    _evaluationErrors = <String>[];
    _timedOut = false;
  }

  List<String> _evaluateAllSteps() {
    final errors = <String>[];

    // Krok 1: element pod maską + reguła kontrolna
    if (_selectedHotspot != _scenario.engineElement) {
      errors.add(
        'Krok 1 (Pod maską): wskazano błędny element zamiast „${_scenario.engineElement.title}”.',
      );
    }
    final rules = _engineRuleOptionsById[_scenario.engineElement] ??
        const <EngineRuleOption>[];
    final selectedRule = rules.where((r) => r.id == _selectedEngineRuleId);
    if (selectedRule.isEmpty || !selectedRule.first.isCorrect) {
      errors.add(
        'Krok 1 (Reguła kontrolna): wybrano nieprawidłowy sposób sprawdzenia dla „${_scenario.engineElement.title}”.',
      );
    }

    // Krok 2: włączenie właściwego światła + wskazanie strefy zewnętrznej
    errors.addAll(_evaluateLightsStep());

    // Krok 3: kolejność Fotel -> Zagłówek -> Lusterka -> Pasy -> Drzwi
    const expectedOrder = CockpitOrderItem.values;
    if (_cockpitOrderSelection.length != expectedOrder.length) {
      errors.add(
        'Krok 3 (Przygotowanie w kabinie): nie ustawiono wszystkich 5 elementów (Fotel → Zagłówek → Lusterka → Pasy → Drzwi).',
      );
    } else {
      for (int i = 0; i < expectedOrder.length; i++) {
        if (_cockpitOrderSelection[i] != expectedOrder[i]) {
          errors.add(
            'Krok 3 (Kolejność w kabinie): błędna kolejność na pozycji ${i + 1}. Wymagana sekwencja to: Fotel → Zagłówek → Lusterka → Pasy → Drzwi.',
          );
          break;
        }
      }
    }

    return errors;
  }

  List<String> _evaluateLightsStep() {
    final errors = <String>[];
    final light = _scenario.lightElement;

    switch (light) {
      case VoiceExaminerLightId.position:
        if (_lightDial == _LightDialMode.off) {
          errors.add(
            'Krok 2 (Światła pozycyjne): nie przekręcono przełącznika na światła pozycyjne.',
          );
        }
      case VoiceExaminerLightId.lowBeam:
        if (!_ignitionOn || _lightDial != _LightDialMode.lowBeam) {
          errors.add(
            'Krok 2 (Światła mijania): wymagany jest włączony zapłon oraz przełącznik w pozycji świateł mijania.',
          );
        }
      case VoiceExaminerLightId.highBeam:
        if (!_ignitionOn || _lightDial != _LightDialMode.lowBeam || !_highBeamOn) {
          errors.add(
            'Krok 2 (Światła drogowe): wymagają włączonego zapłonu, świateł mijania oraz popchnięcia manetki świateł drogowych.',
          );
        }
      case VoiceExaminerLightId.brake:
        if (!_ignitionOn || !_brakePressed) {
          errors.add(
            'Krok 2 (Światła STOP): włącz zapłon i naciśnij pedał hamulca roboczego.',
          );
        }
        if (!_askedExaminerToCheckRear) {
          errors.add(
            'Krok 2 (Światła STOP): nie poproszono egzaminatora o sprawdzenie z tyłu pojazdu podczas naciskania pedału hamulca.',
          );
        }
      case VoiceExaminerLightId.reverse:
        if (!_ignitionOn) {
          errors.add(
            'Krok 2 (Światło cofania): nie włączono zapłonu przed wrzuceniem biegu wstecznego R.',
          );
        }
        if (_engineRunning) {
          errors.add(
            'Krok 2 (Światło cofania): sprawdzamy je na włączonym zapłonie BEZ uruchamiania silnika!',
          );
        }
        if (_gear != _GearMode.reverse) {
          errors.add(
            'Krok 2 (Światło cofania): nie wrzucono biegu wstecznego (R).',
          );
        }
      case VoiceExaminerLightId.indicators:
        if (!_ignitionOn || !_leftBlinkerChecked || !_rightBlinkerChecked) {
          errors.add(
            'Krok 2 (Kierunkowskazy): przy włączonym zapłonie należy sprawdzić OBIE strony (lewy i prawy kierunkowskaz).',
          );
        }
      case VoiceExaminerLightId.hazard:
        if (!_hazardOn) {
          errors.add(
            'Krok 2 (Światła awaryjne): nie włączono przycisku świateł awaryjnych (czerwony trójkąt).',
          );
        }
      case VoiceExaminerLightId.rearFog:
        if (!_ignitionOn || _lightDial != _LightDialMode.lowBeam || !_rearFogOn) {
          errors.add(
            'Krok 2 (Przeciwmgłowe tylne): wymagają wcześniej włączonego zapłonu oraz świateł mijania.',
          );
        }
      case VoiceExaminerLightId.licensePlate:
        if (_lightDial == _LightDialMode.off) {
          errors.add(
            'Krok 2 (Tablica rejestracyjna): należy włączyć co najmniej światła pozycyjne lub mijania.',
          );
        }
    }

    if (_selectedLightZone != light.requiredZone) {
      errors.add(
        'Krok 2 (Wskazanie na zewnątrz): wskazano niewłaściwe miejsce świecenia dla „${light.name}” (oczekiwano: ${light.requiredZone.title}).',
      );
    }

    return errors;
  }

  void _finishSimulation() {
    HapticService.mediumImpact();
    final errors = _evaluateAllSteps();
    _countdownTimer?.cancel();
    setState(() {
      _evaluationErrors = errors;
      _currentStep = _SimulatorStep.verdict;
    });
    if (!_ttsMuted) {
      final summary = errors.isEmpty
          ? _passedVerdictText
          : 'Wykryto błędy w Zadaniu 1. Proszę przeanalizować wskazówki i wykonać drugą próbę.';
      QuestionTtsService.instance.speakRaw(
        utteranceKey: 'voice_examiner_verdict',
        questionText: summary,
        isYesNo: false,
        answers: const <String>[],
        language: AppLanguage.pl,
      );
    }
  }

  String _formatDuration(Duration d) {
    final total = d.inSeconds.clamp(0, 3600);
    final mins = (total ~/ 60).toString().padLeft(2, '0');
    final secs = (total % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: FocusTraversalGroup(
          child: CallbackShortcuts(
            bindings: <ShortcutActivator, VoidCallback>{
              const SingleActivator(LogicalKeyboardKey.keyR):
                  _speakExaminerCommand,
            },
            child: Column(
              children: [
                AppHeader(
                  title: 'AI Egzaminator Głosowy – Zadanie 1 na Placu WORD',
                  subtitle:
                      'Symulacja głosowa pod maską, światła zewnętrzne i kolejność w kabinie',
                  actions: [
                    _buildTimerPill(colors),
                    IconButton(
                      key: const Key('voice_examiner_mute_button'),
                      tooltip: _ttsMuted
                          ? 'Włącz lektora egzaminatora'
                          : 'Wycisz lektora egzaminatora',
                      onPressed: () {
                        setState(() => _ttsMuted = !_ttsMuted);
                        if (_ttsMuted) {
                          QuestionTtsService.instance.stop();
                        } else {
                          _speakExaminerCommand();
                        }
                      },
                      icon: Icon(
                        _ttsMuted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth >= 1024;
                      return SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop ? 28 : 16,
                          vertical: 16,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildExaminerHeaderCard(colors, isDesktop),
                                const SizedBox(height: 16),
                                _buildStepProgressStepper(colors),
                                const SizedBox(height: 16),
                                AnimatedSwitcher(
                                  duration: animDuration,
                                  child: KeyedSubtree(
                                    key: ValueKey<_SimulatorStep>(_currentStep),
                                    child: switch (_currentStep) {
                                      _SimulatorStep.engineBay =>
                                        _buildStep1EngineBay(colors, isDesktop),
                                      _SimulatorStep.lights =>
                                        _buildStep2Lights(colors, isDesktop),
                                      _SimulatorStep.cockpitOrder =>
                                        _buildStep3CockpitOrder(colors),
                                      _SimulatorStep.verdict =>
                                        _buildVerdictView(colors),
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimerPill(AppColorExtension colors) {
    final bool isUrgent = _remaining.inSeconds <= 60;
    final Color accent = isUrgent ? colors.error : colors.primary;
    return Semantics(
      label: 'Pozostały czas egzaminu: ${_formatDuration(_remaining)}',
      child: Container(
        key: const Key('voice_examiner_timer'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_rounded, size: 16, color: accent),
            const SizedBox(width: 6),
            Text(
              _formatDuration(_remaining),
              style: AppTypography.labelLarge.copyWith(
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExaminerHeaderCard(AppColorExtension colors, bool isDesktop) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.error.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fiber_manual_record_rounded,
                            size: 12, color: colors.error),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'REC • Kamera i mikrofon WORD',
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<ExamCarModel>(
                      key: const Key('voice_examiner_car_selector'),
                      value: _selectedCar,
                      isDense: true,
                      items: ExamCarModel.values
                          .map(
                            (car) => DropdownMenuItem<ExamCarModel>(
                              value: car,
                              child: Text(
                                car.displayName,
                                style: AppTypography.labelMedium.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (car) {
                        if (car == null) return;
                        setState(() => _selectedCar = car);
                        _startNewDraw(keepCar: true);
                      },
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('voice_examiner_repeat_tts_button'),
                    onPressed: _speakExaminerCommand,
                    icon: const Icon(Icons.record_voice_over_rounded, size: 18),
                    label: const Text('Powtórz komendę [R]'),
                  ),
                  FilledButton.tonalIcon(
                    key: const Key('voice_examiner_redraw_button'),
                    onPressed: () => _startNewDraw(keepCar: true),
                    icon: const Icon(Icons.casino_rounded, size: 18),
                    label: const Text('Losuj nowy zestaw'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '„Ma Pan/Pani 5 minut na wykonanie czynności kontrolno-obsługowych oraz przygotowanie pojazdu do jazdy.”',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _buildDrawnTaskChip(
                      colors: colors,
                      key: const Key('drawn_engine_task_chip'),
                      icon: _scenario.engineElement.icon,
                      label: '1. Pod maską: ${_scenario.engineElement.title}',
                      accent: colors.primary,
                    ),
                    _buildDrawnTaskChip(
                      colors: colors,
                      key: const Key('drawn_light_task_chip'),
                      icon: Icons.lightbulb_outline_rounded,
                      label: '2. Światła: ${_scenario.lightElement.name}',
                      accent: colors.secondary,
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

  Widget _buildDrawnTaskChip({
    required AppColorExtension colors,
    required Key key,
    required IconData icon,
    required String label,
    required Color accent,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: accent),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(color: accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepProgressStepper(AppColorExtension colors) {
    final steps = <(_SimulatorStep, String)>[
      (_SimulatorStep.engineBay, 'Krok 1: Pod maską'),
      (_SimulatorStep.lights, 'Krok 2: Światła'),
      (_SimulatorStep.cockpitOrder, 'Krok 3: Kabina'),
      (_SimulatorStep.verdict, 'Werdykt WORD'),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (int i = 0; i < steps.length; i++)
          _buildStepPill(
            colors: colors,
            step: steps[i].$1,
            label: steps[i].$2,
            isActive: _currentStep == steps[i].$1,
            isCompleted: _currentStep.index > steps[i].$1.index,
          ),
      ],
    );
  }

  Widget _buildStepPill({
    required AppColorExtension colors,
    required _SimulatorStep step,
    required String label,
    required bool isActive,
    required bool isCompleted,
  }) {
    final Color bg = isActive
        ? colors.primary
        : isCompleted
            ? colors.success.withValues(alpha: 0.14)
            : colors.surfaceElevated;
    final Color fg = isActive
        ? Colors.white
        : isCompleted
            ? colors.success
            : colors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? colors.primary : colors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCompleted) ...[
            Icon(Icons.check_circle_rounded, size: 15, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(color: fg),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1EngineBay(AppColorExtension colors, bool isDesktop) {
    final rules = _engineRuleOptionsById[_scenario.engineElement] ??
        const <EngineRuleOption>[];
    final bool canProceed =
        _selectedHotspot != null && _selectedEngineRuleId != null;

    final diagramWidget = AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '1A. Wskaż wylosowany element pod maską (${_selectedCar.displayName})',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Dotknij odpowiedniego numeru na schemacie komory silnika.',
            style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 12),
          EngineBayInteractiveDiagram(
            carModel: _selectedCar,
            selectedHotspot: _selectedHotspot,
            onHotspotTap: (spec) {
              HapticService.selectionClick();
              setState(() => _selectedHotspot = spec.id);
            },
          ),
          if (_selectedHotspot != null) ...[
            const SizedBox(height: 10),
            Text(
              'Wybrano na schemacie: ${_selectedHotspot!.title}',
              style: AppTypography.labelLarge.copyWith(color: colors.primary),
            ),
          ],
        ],
      ),
    );

    final rulesWidget = AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '1B. Wybierz prawidłową regułę kontrolną dla egzaminatora',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 12),
          for (final rule in rules) ...[
            _buildSelectableOptionTile(
              key: Key('engine_rule_${rule.id}'),
              colors: colors,
              selected: _selectedEngineRuleId == rule.id,
              title: rule.label,
              onTap: () {
                HapticService.selectionClick();
                setState(() => _selectedEngineRuleId = rule.id);
              },
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('step1_next_button'),
              onPressed: canProceed
                  ? () {
                      HapticService.lightImpact();
                      setState(() => _currentStep = _SimulatorStep.lights);
                    }
                  : null,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Przejdź do Kroku 2: Światła zewnętrzne'),
            ),
          ),
        ],
      ),
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 5, child: diagramWidget),
          const SizedBox(width: 16),
          Expanded(flex: 5, child: rulesWidget),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        diagramWidget,
        const SizedBox(height: 16),
        rulesWidget,
      ],
    );
  }

  Widget _buildStep2Lights(AppColorExtension colors, bool isDesktop) {
    final cabinControls = AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '2A. Włącz właściwe światło w kabinie (${_scenario.lightElement.name})',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Uważaj na pułapki WORD: kolejność zapłonu, świateł mijania oraz bieg R bez uruchamiania silnika.',
            style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                key: const Key('light_ctrl_ignition'),
                selected: _ignitionOn,
                label: const Text('Zapłon ON'),
                avatar: Icon(
                  Icons.key_rounded,
                  size: 16,
                  color: _ignitionOn ? colors.primary : colors.textSecondary,
                ),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() {
                    _ignitionOn = val;
                    if (!val) {
                      _engineRunning = false;
                      _highBeamOn = false;
                      _rearFogOn = false;
                    }
                  });
                },
              ),
              FilterChip(
                key: const Key('light_ctrl_engine'),
                selected: _engineRunning,
                label: const Text('Silnik uruchomiony'),
                avatar: Icon(
                  Icons.settings_power_rounded,
                  size: 16,
                  color: _engineRunning ? colors.warning : colors.textSecondary,
                ),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() {
                    _engineRunning = val;
                    if (val) _ignitionOn = true;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Przełącznik świateł (lewa manetka):',
            style: AppTypography.labelMedium.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 8),
          SegmentedButton<_LightDialMode>(
            key: const Key('light_ctrl_dial'),
            segments: const [
              ButtonSegment(value: _LightDialMode.off, label: Text('Wył.')),
              ButtonSegment(
                  value: _LightDialMode.position, label: Text('Pozycyjne')),
              ButtonSegment(
                  value: _LightDialMode.lowBeam, label: Text('Mijania')),
            ],
            selected: <_LightDialMode>{_lightDial},
            onSelectionChanged: (sel) {
              HapticService.selectionClick();
              setState(() {
                _lightDial = sel.first;
                if (_lightDial != _LightDialMode.lowBeam) {
                  _highBeamOn = false;
                  _rearFogOn = false;
                }
              });
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                key: const Key('light_ctrl_high_beam'),
                selected: _highBeamOn,
                label: const Text('Drogowe (manetka od siebie)'),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() => _highBeamOn = val);
                },
              ),
              FilterChip(
                key: const Key('light_ctrl_rear_fog'),
                selected: _rearFogOn,
                label: const Text('Przeciwmgłowe tylne'),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() => _rearFogOn = val);
                },
              ),
              FilterChip(
                key: const Key('light_ctrl_hazard'),
                selected: _hazardOn,
                label: const Text('Awaryjne (△)'),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() => _hazardOn = val);
                },
              ),
              FilterChip(
                key: const Key('light_ctrl_left_blinker'),
                selected: _leftBlinkerChecked,
                label: const Text('Kierunkowskaz Lewy'),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() => _leftBlinkerChecked = val);
                },
              ),
              FilterChip(
                key: const Key('light_ctrl_right_blinker'),
                selected: _rightBlinkerChecked,
                label: const Text('Kierunkowskaz Prawy'),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() => _rightBlinkerChecked = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                key: const Key('light_ctrl_brake'),
                selected: _brakePressed,
                label: const Text('Naciśnij pedał hamulca (STOP)'),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() => _brakePressed = val);
                },
              ),
              FilterChip(
                key: const Key('light_ctrl_ask_examiner'),
                selected: _askedExaminerToCheckRear,
                label: const Text('Poproś egzaminatora o sprawdzenie z tyłu'),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() => _askedExaminerToCheckRear = val);
                },
              ),
              FilterChip(
                key: const Key('light_ctrl_reverse_gear'),
                selected: _gear == _GearMode.reverse,
                label: const Text('Wrzuć bieg wsteczny (R)'),
                onSelected: (val) {
                  HapticService.selectionClick();
                  setState(() {
                    _gear = val ? _GearMode.reverse : _GearMode.neutral;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );

    final exteriorZones = AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '2B. Wskaż miejsce świecenia na zewnątrz pojazdu',
            style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 12),
          for (final zone in VehicleLightZone.values) ...[
            _buildSelectableOptionTile(
              key: Key('light_zone_${zone.name}'),
              colors: colors,
              selected: _selectedLightZone == zone,
              title: zone.title,
              subtitle: zone.subtitle,
              icon: zone.icon,
              onTap: () {
                HapticService.selectionClick();
                setState(() => _selectedLightZone = zone);
              },
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _currentStep = _SimulatorStep.engineBay),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Wstecz'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('step2_next_button'),
                  onPressed: _selectedLightZone != null
                      ? () {
                          HapticService.lightImpact();
                          setState(
                            () => _currentStep = _SimulatorStep.cockpitOrder,
                          );
                        }
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Krok 3: Przygotowanie w kabinie'),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 5, child: cabinControls),
          const SizedBox(width: 16),
          Expanded(flex: 5, child: exteriorZones),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cabinControls,
        const SizedBox(height: 16),
        exteriorZones,
      ],
    );
  }

  Widget _buildStep3CockpitOrder(AppColorExtension colors) {
    // Celowo prezentujemy kafelki w kolejności mieszanej, aby kursant sam ułożył:
    // Fotel -> Zagłówek -> Lusterka -> Pasy -> Drzwi.
    const displayOrder = <CockpitOrderItem>[
      CockpitOrderItem.mirrors,
      CockpitOrderItem.seat,
      CockpitOrderItem.doors,
      CockpitOrderItem.headrest,
      CockpitOrderItem.seatbelt,
    ];

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Krok 3: Przygotowanie w kabinie we właściwej kolejności',
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Klikaj czynności po kolei od 1 do 5 przed ruszeniem na pas ruchu (Łuk).',
            style: AppTypography.bodyMedium.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final item in displayOrder)
                _buildCockpitOrderButton(colors, item),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _cockpitOrderSelection.isEmpty
                        ? 'Twoja kolejność: (wybierz 5 kroków powyżej)'
                        : 'Twoja kolejność: ${_cockpitOrderSelection.map((e) => e.title).join(' → ')}',
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                if (_cockpitOrderSelection.isNotEmpty)
                  TextButton.icon(
                    key: const Key('cockpit_order_reset_button'),
                    onPressed: () =>
                        setState(() => _cockpitOrderSelection.clear()),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Resetuj'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _currentStep = _SimulatorStep.lights),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Wstecz'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('step3_finish_button'),
                  onPressed: _cockpitOrderSelection.length ==
                          CockpitOrderItem.values.length
                      ? _finishSimulation
                      : null,
                  icon: const Icon(Icons.verified_rounded),
                  label: const Text('Zakończ Zadanie 1 i odbierz werdykt WORD'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCockpitOrderButton(AppColorExtension colors, CockpitOrderItem item) {
    final int idx = _cockpitOrderSelection.indexOf(item);
    final bool isSelected = idx != -1;
    return InkWell(
      key: Key('cockpit_item_${item.name}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        HapticService.selectionClick();
        setState(() {
          if (isSelected) {
            _cockpitOrderSelection.remove(item);
          } else {
            _cockpitOrderSelection.add(item);
          }
        });
      },
      child: Container(
        constraints: const BoxConstraints(minWidth: 200, minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primary.withValues(alpha: 0.12)
              : colors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? colors.primary : colors.border,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor:
                  isSelected ? colors.primary : colors.surfaceElevated,
              child: Text(
                isSelected ? '${idx + 1}' : '?',
                style: AppTypography.labelMedium.copyWith(
                  color: isSelected ? Colors.white : colors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Icon(item.icon, size: 20, color: colors.textPrimary),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.title,
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    item.detail,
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
    );
  }

  Widget _buildVerdictView(AppColorExtension colors) {
    final bool passed = _evaluationErrors.isEmpty && !_timedOut;
    final Color statusColor = passed ? colors.success : colors.error;

    return AppCard(
      key: const Key('voice_examiner_verdict_card'),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                passed ? Icons.check_circle_rounded : Icons.error_rounded,
                size: 36,
                color: statusColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  passed
                      ? _passedVerdictText
                      : 'WYMAGANA DRUGA PRÓBA / BŁĄD W ZADANIU 1 WORD',
                  style: AppTypography.headlineSmall.copyWith(
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            passed
                ? 'Świetnie! Wszystkie czynności pod maską, światła zewnętrzne oraz sekwencja przygotowania w kabinie zostały wykonane bezbłędnie w limicie 5 minut.'
                : 'Egzaminator w WORD wskazałby poniższe nieprawidłowości i poprosił o ich poprawę w ramach drugiej próby:',
            style: AppTypography.bodyMedium.copyWith(color: colors.textPrimary),
          ),
          if (_evaluationErrors.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final err in _evaluationErrors)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    err,
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (!passed)
                FilledButton.icon(
                  key: const Key('voice_examiner_retry_button'),
                  onPressed: _retryCurrentScenario,
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Wykonaj drugą próbę (ten sam zestaw)'),
                ),
              FilledButton.tonalIcon(
                key: const Key('voice_examiner_new_draw_button'),
                onPressed: () => _startNewDraw(keepCar: true),
                icon: const Icon(Icons.casino_rounded),
                label: const Text('Losuj nowy zestaw WORD'),
              ),
              OutlinedButton.icon(
                key: const Key('voice_examiner_go_to_yard_button'),
                onPressed: () => context.push('/osk/yard-simulator'),
                icon: const Icon(Icons.turn_right_rounded),
                label: const Text('Przejdź na Pas Ruchu (Łuk 2D)'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectableOptionTile({
    required Key key,
    required AppColorExtension colors,
    required bool selected,
    required String title,
    String? subtitle,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? colors.primary.withValues(alpha: 0.1)
              : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? colors.primary : colors.border,
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? colors.primary : colors.textSecondary,
              size: 20,
            ),
            if (icon != null) ...[
              const SizedBox(width: 10),
              Icon(icon, size: 18, color: colors.textPrimary),
            ],
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
