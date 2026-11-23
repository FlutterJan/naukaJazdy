import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Kody znaków drogowych, dla których na ekranie szczegółów wbudowany jest
/// interaktywny symulator skrzyżowań z łamanym pierwszeństwem i rondem.
const Set<String> kBrokenPrioritySimulatorSignCodes = <String>{
  'D-1',
  'A-7',
  'B-20',
  'A-5',
  'T-6A',
  'T-6B',
  'T-6C',
  'T-6D',
  'C-12',
};

/// Zwraca `true`, jeśli dla danego kodu znaku należy pokazać symulator.
bool supportsBrokenPrioritySimulator(String signCode) {
  return kBrokenPrioritySimulatorSignCodes.contains(signCode.trim().toUpperCase());
}

enum SimulatorScenarioType {
  brokenPriorityMain,
  subordinateTwoVehicles,
  equalIntersection,
  roundabout,
}

enum _ApproachDirection {
  south,
  east,
  north,
  west,
}

enum _VehicleKind {
  car,
  tram,
}

@immutable
class _SimulatorVehicleStep {
  final String id;
  final String label;
  final int order;
  final Color color;
  final _ApproachDirection from;
  final List<Offset> normalizedPath;
  final _VehicleKind kind;
  final String explanation;

  const _SimulatorVehicleStep({
    required this.id,
    required this.label,
    required this.order,
    required this.color,
    required this.from,
    required this.normalizedPath,
    required this.explanation,
    this.kind = _VehicleKind.car,
  });
}

@immutable
class _ApproachSignSpec {
  final _ApproachDirection direction;
  final List<String> signCodes;
  final bool isPriority;

  const _ApproachSignSpec({
    required this.direction,
    required this.signCodes,
    this.isPriority = false,
  });
}

@immutable
class _SimulatorScenarioData {
  final SimulatorScenarioType type;
  final String shortTitle;
  final String title;
  final String subtitle;
  final String legalBasis;
  final bool isRoundabout;
  final bool hasPriorityYieldOnRoundabout;
  final List<Offset>? priorityHighlightPolyline;
  final List<_ApproachSignSpec> signs;
  final List<_SimulatorVehicleStep> steps;

  const _SimulatorScenarioData({
    required this.type,
    required this.shortTitle,
    required this.title,
    required this.subtitle,
    required this.legalBasis,
    required this.signs,
    required this.steps,
    this.isRoundabout = false,
    this.hasPriorityYieldOnRoundabout = false,
    this.priorityHighlightPolyline,
  });
}

/// Interaktywny symulator skrzyżowań z łamanym pierwszeństwem (`D-1` + `T-6a` /
/// `A-7` + `T-6c`), skrzyżowaniem równorzędnym (`A-5`) oraz rondem (`C-12` +
/// `A-7` vs samo `C-12` z tramwajem).
class BrokenPriorityIntersectionSimulator extends StatefulWidget {
  /// Opcjonalny kod znaku (np. `D-1`, `A-7`, `A-5`, `C-12`) dobierający
  /// domyślny scenariusz startowy.
  final String? signCode;

  const BrokenPriorityIntersectionSimulator({
    super.key,
    this.signCode,
  });

  @override
  State<BrokenPriorityIntersectionSimulator> createState() =>
      _BrokenPriorityIntersectionSimulatorState();
}

class _BrokenPriorityIntersectionSimulatorState
    extends State<BrokenPriorityIntersectionSimulator>
    with SingleTickerProviderStateMixin {
  late int _selectedScenarioIndex;
  bool _roundaboutHasA7 = true;
  bool _isPlaying = false;
  int _activeStepIndex = -1; // -1 = stan początkowy, 0..2 = krok 1..3, 3 = koniec

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _selectedScenarioIndex = _initialScenarioIndexForSign(widget.signCode);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )
      ..addListener(_onAnimationTick)
      ..addStatusListener(_onAnimationStatus);
  }

  @override
  void didUpdateWidget(covariant BrokenPriorityIntersectionSimulator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signCode != widget.signCode) {
      _resetSimulation();
      setState(() {
        _selectedScenarioIndex = _initialScenarioIndexForSign(widget.signCode);
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onAnimationTick);
    _controller.removeStatusListener(_onAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  int _initialScenarioIndexForSign(String? rawCode) {
    final String code = (rawCode ?? '').trim().toUpperCase();
    switch (code) {
      case 'A-7':
      case 'B-20':
      case 'T-6C':
      case 'T-6D':
        return 1;
      case 'A-5':
        return 2;
      case 'C-12':
        return 3;
      case 'D-1':
      case 'T-6A':
      case 'T-6B':
      default:
        return 0;
    }
  }

  bool _shouldReduceMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  void _onAnimationTick() {
    if (!mounted) return;
    final double v = _controller.value;
    final int nextStep;
    if (v < 0.333) {
      nextStep = 0;
    } else if (v < 0.666) {
      nextStep = 1;
    } else if (v < 1.0) {
      nextStep = 2;
    } else {
      nextStep = 3;
    }
    if (nextStep != _activeStepIndex) {
      setState(() {
        _activeStepIndex = nextStep;
      });
    } else {
      setState(() {});
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.completed) {
      setState(() {
        _isPlaying = false;
        _activeStepIndex = 3;
      });
    }
  }

  void _playSequence() {
    HapticService.mediumImpact();
    final bool reduceMotion = _shouldReduceMotion(context);
    _controller.stop();

    if (reduceMotion) {
      _controller.value = 1.0;
      setState(() {
        _isPlaying = false;
        _activeStepIndex = 3;
      });
      return;
    }

    setState(() {
      _isPlaying = true;
      _activeStepIndex = 0;
    });
    _controller.forward(from: 0.0);
  }

  void _stepNext() {
    HapticService.lightImpact();
    _controller.stop();
    setState(() {
      _isPlaying = false;
      if (_activeStepIndex < 3) {
        _activeStepIndex += 1;
      } else {
        _activeStepIndex = 0;
      }
      _controller.value = (_activeStepIndex + 1).clamp(0, 3) / 3.0;
    });
  }

  void _resetSimulation() {
    _controller.stop();
    _controller.value = 0.0;
    setState(() {
      _isPlaying = false;
      _activeStepIndex = -1;
    });
  }

  void _selectScenario(int index) {
    if (_selectedScenarioIndex == index) return;
    HapticService.selectionClick();
    _resetSimulation();
    setState(() {
      _selectedScenarioIndex = index;
    });
  }

  void _toggleRoundaboutVariant(bool hasA7) {
    if (_roundaboutHasA7 == hasA7) return;
    HapticService.selectionClick();
    _resetSimulation();
    setState(() {
      _roundaboutHasA7 = hasA7;
    });
  }

  List<_SimulatorScenarioData> _buildScenarios(AppColorExtension colors) {
    final Color carAColor = colors.primary;
    final Color carBColor = colors.warning;
    final Color carCColor = colors.success;
    final Color tramColor = colors.error;

    return <_SimulatorScenarioData>[
      // 1. Łamane pierwszeństwo (D-1 + T-6a) — dwa pojazdy na drodze głównej
      _SimulatorScenarioData(
        type: SimulatorScenarioType.brokenPriorityMain,
        shortTitle: T.t('1. D-1 + T-6a'),
        title: T.t('Łamane pierwszeństwo (D-1 + T-6a) — dwa pojazdy na głównej'),
        subtitle: T.t(
          'Gdy na drodze z pierwszeństwem spotykają się dwa pojazdy (A i B), o kolejności między nimi decyduje reguła prawej ręki.',
        ),
        legalBasis: T.t(
          'Art. 25 ust. 1 PoRD + T-6a: B i A są na drodze głównej, ale B nadjeżdża z prawej strony pojazdu A.',
        ),
        priorityHighlightPolyline: const <Offset>[
          Offset(0.54, 1.0),
          Offset(0.54, 0.54),
          Offset(1.0, 0.54),
        ],
        signs: const <_ApproachSignSpec>[
          _ApproachSignSpec(
            direction: _ApproachDirection.south,
            signCodes: <String>['D-1', 'T-6a'],
            isPriority: true,
          ),
          _ApproachSignSpec(
            direction: _ApproachDirection.east,
            signCodes: <String>['D-1', 'T-6b'],
            isPriority: true,
          ),
          _ApproachSignSpec(
            direction: _ApproachDirection.north,
            signCodes: <String>['A-7', 'T-6c'],
          ),
          _ApproachSignSpec(
            direction: _ApproachDirection.west,
            signCodes: <String>['A-7', 'T-6c'],
          ),
        ],
        steps: <_SimulatorVehicleStep>[
          _SimulatorVehicleStep(
            id: 'B',
            label: T.t('Pojazd B'),
            order: 1,
            color: carBColor,
            from: _ApproachDirection.east,
            normalizedPath: const <Offset>[
              Offset(0.84, 0.43),
              Offset(0.57, 0.43),
              Offset(0.43, 0.43),
              Offset(0.14, 0.43),
            ],
            explanation: T.t(
              '1. Jedzie pojazd B (jest na drodze z pierwszeństwem i po prawej stronie pojazdu A).',
            ),
          ),
          _SimulatorVehicleStep(
            id: 'A',
            label: T.t('Nasz pojazd A'),
            order: 2,
            color: carAColor,
            from: _ApproachDirection.south,
            normalizedPath: const <Offset>[
              Offset(0.57, 0.84),
              Offset(0.57, 0.50),
              Offset(0.57, 0.14),
            ],
            explanation: T.t(
              '2. Jedzie nasz pojazd A (również jest na drodze z pierwszeństwem, wyprzedza drogę podporządkowaną C).',
            ),
          ),
          _SimulatorVehicleStep(
            id: 'C',
            label: T.t('Pojazd C'),
            order: 3,
            color: carCColor,
            from: _ApproachDirection.north,
            normalizedPath: const <Offset>[
              Offset(0.43, 0.16),
              Offset(0.43, 0.50),
              Offset(0.43, 0.86),
            ],
            explanation: T.t(
              '3. Jedzie pojazd C z drogi podporządkowanej (A-7 + T-6c — ustępuje wszystkim z drogi głównej).',
            ),
          ),
        ],
      ),

      // 2. Wjazd z drogi podporządkowanej (A-7 + T-6c) — dwa pojazdy na podporządkowanej
      _SimulatorScenarioData(
        type: SimulatorScenarioType.subordinateTwoVehicles,
        shortTitle: T.t('2. A-7 + T-6c'),
        title: T.t('Wjazd z podporządkowanej (A-7 + T-6c) — dwa na podporządkowanej'),
        subtitle: T.t(
          'Najpierw jedzie pojazd C z drogi głównej. Między dwoma pojazdami na drogach podporządkowanych (A i B) obowiązuje reguła prawej ręki!',
        ),
        legalBasis: T.t(
          'Art. 25 ust. 1 PoRD + A-7 + T-6c: po przejeździe drogi głównej A ma B po swojej lewej stronie, więc A jedzie przed B.',
        ),
        priorityHighlightPolyline: const <Offset>[
          Offset(0.50, 0.0),
          Offset(0.50, 0.50),
          Offset(1.0, 0.50),
        ],
        signs: const <_ApproachSignSpec>[
          _ApproachSignSpec(
            direction: _ApproachDirection.north,
            signCodes: <String>['D-1', 'T-6a'],
            isPriority: true,
          ),
          _ApproachSignSpec(
            direction: _ApproachDirection.east,
            signCodes: <String>['D-1', 'T-6b'],
            isPriority: true,
          ),
          _ApproachSignSpec(
            direction: _ApproachDirection.south,
            signCodes: <String>['A-7', 'T-6c'],
          ),
          _ApproachSignSpec(
            direction: _ApproachDirection.west,
            signCodes: <String>['B-20', 'T-6c'],
          ),
        ],
        steps: <_SimulatorVehicleStep>[
          _SimulatorVehicleStep(
            id: 'C',
            label: T.t('Pojazd C'),
            order: 1,
            color: carCColor,
            from: _ApproachDirection.north,
            normalizedPath: const <Offset>[
              Offset(0.43, 0.16),
              Offset(0.43, 0.57),
              Offset(0.86, 0.57),
            ],
            explanation: T.t(
              '1. Jedzie pojazd C (porusza się drogą z pierwszeństwem D-1 + T-6a — nikt mu nie przecina toru).',
            ),
          ),
          _SimulatorVehicleStep(
            id: 'A',
            label: T.t('Nasz pojazd A'),
            order: 2,
            color: carAColor,
            from: _ApproachDirection.south,
            normalizedPath: const <Offset>[
              Offset(0.57, 0.84),
              Offset(0.57, 0.50),
              Offset(0.57, 0.14),
            ],
            explanation: T.t(
              '2. Jedzie nasz pojazd A (jest na drodze podporządkowanej A-7, ale znajduje się po prawej stronie pojazdu B).',
            ),
          ),
          _SimulatorVehicleStep(
            id: 'B',
            label: T.t('Pojazd B'),
            order: 3,
            color: carBColor,
            from: _ApproachDirection.west,
            normalizedPath: const <Offset>[
              Offset(0.16, 0.57),
              Offset(0.50, 0.57),
              Offset(0.86, 0.57),
            ],
            explanation: T.t(
              '3. Jedzie pojazd B (zatrzymał się przed B-20; ustępuje C z pierwszeństwa oraz A nadjeżdżającemu z jego prawej strony).',
            ),
          ),
        ],
      ),

      // 3. Skrzyżowanie równorzędne (A-5) — reguła prawej ręki + skręt w lewo
      _SimulatorScenarioData(
        type: SimulatorScenarioType.equalIntersection,
        shortTitle: T.t('3. Równorzędne A-5'),
        title: T.t('Skrzyżowanie równorzędne (A-5) — prawa ręka + skręt w lewo'),
        subtitle: T.t(
          'Brak znaków D-1/A-7 oznacza równą rangę dróg. Skręcając w lewo (pojazd A), ustępujesz zarówno pojazdowi z prawej (B), jak i jadącemu z przeciwka (C).',
        ),
        legalBasis: T.t(
          'Art. 25 ust. 1 i 3 PoRD: C ma wolną prawą stronę → B zwalnia prawą stronę po C → A skręca w lewo jako ostatni.',
        ),
        signs: const <_ApproachSignSpec>[
          _ApproachSignSpec(
            direction: _ApproachDirection.south,
            signCodes: <String>['A-5'],
          ),
          _ApproachSignSpec(
            direction: _ApproachDirection.east,
            signCodes: <String>['A-5'],
          ),
          _ApproachSignSpec(
            direction: _ApproachDirection.north,
            signCodes: <String>['A-5'],
          ),
        ],
        steps: <_SimulatorVehicleStep>[
          _SimulatorVehicleStep(
            id: 'C',
            label: T.t('Pojazd C'),
            order: 1,
            color: carCColor,
            from: _ApproachDirection.north,
            normalizedPath: const <Offset>[
              Offset(0.43, 0.16),
              Offset(0.43, 0.50),
              Offset(0.43, 0.86),
            ],
            explanation: T.t(
              '1. Jedzie pojazd C (jego prawa strona od zachodu jest pusta — jedzie na wprost).',
            ),
          ),
          _SimulatorVehicleStep(
            id: 'B',
            label: T.t('Pojazd B'),
            order: 2,
            color: carBColor,
            from: _ApproachDirection.east,
            normalizedPath: const <Offset>[
              Offset(0.84, 0.43),
              Offset(0.50, 0.43),
              Offset(0.14, 0.43),
            ],
            explanation: T.t(
              '2. Jedzie pojazd B (po przejeździe C jego prawa strona jest wolna, a sam jest po prawej stronie pojazdu A).',
            ),
          ),
          _SimulatorVehicleStep(
            id: 'A',
            label: T.t('Nasz pojazd A'),
            order: 3,
            color: carAColor,
            from: _ApproachDirection.south,
            normalizedPath: const <Offset>[
              Offset(0.57, 0.84),
              Offset(0.57, 0.46),
              Offset(0.46, 0.43),
              Offset(0.14, 0.43),
            ],
            explanation: T.t(
              '3. Jedzie nasz pojazd A (skręca w lewo: musiał ustąpić pojazdowi B z prawej strony oraz pojazdowi C z przeciwka).',
            ),
          ),
        ],
      ),

      // 4. Rondo (C-12 + A-7) vs rondo bez A-7 (tramwaj zjeżdżający z ronda!)
      if (_roundaboutHasA7)
        _SimulatorScenarioData(
          type: SimulatorScenarioType.roundabout,
          shortTitle: T.t('4. Rondo C-12'),
          title: T.t('Rondo z C-12 + A-7 — klasyczny wjazd na rondo'),
          subtitle: T.t(
            'Znak A-7 przed wjazdem nakazuje ustąpić pierwszeństwa wszystkim pojazdom będącym już na rondzie — zarówno tramwajowi T, jak i samochodowi B.',
          ),
          legalBasis: T.t(
            '§ 36 Rozporządzenia + A-7: wjeżdżający A ustępuje pojazdom na obwiedni ronda (T i B).',
          ),
          isRoundabout: true,
          hasPriorityYieldOnRoundabout: true,
          signs: const <_ApproachSignSpec>[
            _ApproachSignSpec(
              direction: _ApproachDirection.south,
              signCodes: <String>['C-12', 'A-7'],
            ),
          ],
          steps: <_SimulatorVehicleStep>[
            _SimulatorVehicleStep(
              id: 'T',
              label: T.t('Tramwaj T'),
              order: 1,
              color: tramColor,
              kind: _VehicleKind.tram,
              from: _ApproachDirection.west,
              normalizedPath: const <Offset>[
                Offset(0.32, 0.56),
                Offset(0.50, 0.68),
                Offset(0.68, 0.56),
                Offset(0.88, 0.56),
              ],
              explanation: T.t(
                '1. Jedzie Tramwaj T (jest na rondzie i zjeżdża z niego w prawo — pojazd A ma przed wjazdem znak A-7).',
              ),
            ),
            _SimulatorVehicleStep(
              id: 'B',
              label: T.t('Pojazd B'),
              order: 2,
              color: carBColor,
              from: _ApproachDirection.north,
              normalizedPath: const <Offset>[
                Offset(0.34, 0.42),
                Offset(0.38, 0.62),
                Offset(0.58, 0.68),
                Offset(0.68, 0.46),
              ],
              explanation: T.t(
                '2. Jedzie pojazd B (porusza się już po rondzie, więc ma pierwszeństwo przed wjeżdżającym A).',
              ),
            ),
            _SimulatorVehicleStep(
              id: 'A',
              label: T.t('Nasz pojazd A'),
              order: 3,
              color: carAColor,
              from: _ApproachDirection.south,
              normalizedPath: const <Offset>[
                Offset(0.57, 0.88),
                Offset(0.63, 0.64),
                Offset(0.68, 0.48),
                Offset(0.58, 0.32),
              ],
              explanation: T.t(
                '3. Wjeżdża nasz pojazd A (dopiero po upewnieniu się, że rondo jest wolne po lewej stronie).',
              ),
            ),
          ],
        )
      else
        _SimulatorScenarioData(
          type: SimulatorScenarioType.roundabout,
          shortTitle: T.t('4. Rondo C-12'),
          title: T.t('Rondo bez A-7 (samo C-12) — PUŁAPKA Z TRAMWAJEM!'),
          subtitle: T.t(
            'Brak A-7 = rondo równorzędne! Samochód A wjeżdżający z prawej ma pierwszeństwo przed autem B na rondzie, ALE musi ustąpić tramwajowi T!',
          ),
          legalBasis: T.t(
            'Art. 25 ust. 1 i 2 PoRD: na rondzie równorzędnym bez A-7 pojazd szynowy (T) zachowuje pierwszeństwo, a między autami A i B działa prawa ręka.',
          ),
          isRoundabout: true,
          hasPriorityYieldOnRoundabout: false,
          signs: const <_ApproachSignSpec>[
            _ApproachSignSpec(
              direction: _ApproachDirection.south,
              signCodes: <String>['C-12'],
            ),
          ],
          steps: <_SimulatorVehicleStep>[
            _SimulatorVehicleStep(
              id: 'T',
              label: T.t('Tramwaj T'),
              order: 1,
              color: tramColor,
              kind: _VehicleKind.tram,
              from: _ApproachDirection.west,
              normalizedPath: const <Offset>[
                Offset(0.32, 0.56),
                Offset(0.50, 0.68),
                Offset(0.68, 0.56),
                Offset(0.88, 0.56),
              ],
              explanation: T.t(
                '1. Jedzie Tramwaj T (zjeżdża z ronda — jako pojazd szynowy na skrzyżowaniu bez A-7 ma bezwzględne pierwszeństwo przed A!).',
              ),
            ),
            _SimulatorVehicleStep(
              id: 'A',
              label: T.t('Nasz pojazd A'),
              order: 2,
              color: carAColor,
              from: _ApproachDirection.south,
              normalizedPath: const <Offset>[
                Offset(0.57, 0.88),
                Offset(0.63, 0.64),
                Offset(0.68, 0.48),
                Offset(0.58, 0.32),
              ],
              explanation: T.t(
                '2. Jedzie nasz pojazd A (brak A-7! Wjeżdżając na rondo, znajdujesz się po PRAWEJ stronie auta B będącego na rondzie).',
              ),
            ),
            _SimulatorVehicleStep(
              id: 'B',
              label: T.t('Pojazd B'),
              order: 3,
              color: carBColor,
              from: _ApproachDirection.north,
              normalizedPath: const <Offset>[
                Offset(0.34, 0.42),
                Offset(0.38, 0.62),
                Offset(0.58, 0.68),
                Offset(0.68, 0.46),
              ],
              explanation: T.t(
                '3. Jedzie pojazd B (na rondzie bez A-7 musi ustąpić pojazdom wjeżdżającym z jego prawej strony!).',
              ),
            ),
          ],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<_SimulatorScenarioData> scenarios = _buildScenarios(colors);
    final _SimulatorScenarioData scenario =
        scenarios[_selectedScenarioIndex.clamp(0, scenarios.length - 1)];

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.space): () {
          if (_isPlaying) {
            _stepNext();
          } else {
            _playSequence();
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyR): _resetSimulation,
        const SingleActivator(LogicalKeyboardKey.digit1): () => _selectScenario(0),
        const SingleActivator(LogicalKeyboardKey.digit2): () => _selectScenario(1),
        const SingleActivator(LogicalKeyboardKey.digit3): () => _selectScenario(2),
        const SingleActivator(LogicalKeyboardKey.digit4): () => _selectScenario(3),
      },
      child: Focus(
        child: AppCard(
          key: const Key('broken_priority_simulator_card'),
          padding: const EdgeInsets.all(16),
          borderRadius: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.alt_route_rounded,
                      color: colors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          T.t('Symulator Łamanego Pierwszeństwa 2D'),
                          style: AppTypography.titleMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          T.t('4 najczęstsze pułapki egzaminacyjne WORD'),
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Selektor 4 scenariuszy WORD
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (int i = 0; i < scenarios.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _ScenarioPillButton(
                        key: Key('simulator_scenario_$i'),
                        label: scenarios[i].shortTitle,
                        isSelected: _selectedScenarioIndex == i,
                        onTap: () => _selectScenario(i),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                scenario.title,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                scenario.subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
              if (scenario.isRoundabout) ...[
                const SizedBox(height: 10),
                _RoundaboutVariantBar(
                  hasA7: _roundaboutHasA7,
                  onChanged: _toggleRoundaboutVariant,
                ),
              ],
              const SizedBox(height: 14),
              // Interaktywna plansza skrzyżowania 2D
              Semantics(
                label: scenario.title,
                child: AspectRatio(
                  aspectRatio: 1.18,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.border),
                      ),
                      child: CustomPaint(
                        key: const Key('simulator_intersection_canvas'),
                        painter: _IntersectionDiagramPainter(
                          scenario: scenario,
                          progress: _controller.value,
                          activeStepIndex: _activeStepIndex,
                          colors: colors,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Przycisk główny + sterowanie krok po kroku
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        key: const Key('simulator_play_button'),
                        onPressed: _playSequence,
                        icon: Icon(
                          _isPlaying
                              ? Icons.replay_rounded
                              : Icons.play_arrow_rounded,
                          size: 20,
                        ),
                        label: Text(
                          T.t('Pokaż kolejność przejazdu (1 → 2 → 3)'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: AppTypography.labelLarge.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    width: 48,
                    child: OutlinedButton(
                      key: const Key('simulator_next_step_button'),
                      onPressed: _stepNext,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(color: colors.border),
                      ),
                      child: Tooltip(
                        message: T.t('Następny krok'),
                        child: Icon(
                          Icons.skip_next_rounded,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    width: 48,
                    child: OutlinedButton(
                      key: const Key('simulator_reset_button'),
                      onPressed: _resetSimulation,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(color: colors.border),
                      ),
                      child: Tooltip(
                        message: T.t('Resetuj symulację'),
                        child: Icon(
                          Icons.restart_alt_rounded,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Komentarz krok po kroku (1 → 2 → 3)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < scenario.steps.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _StepExplanationTile(
                      key: Key('simulator_step_tile_$i'),
                      step: scenario.steps[i],
                      isActive: _activeStepIndex == i,
                      isCompleted: _activeStepIndex > i,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.gavel_rounded,
                      size: 16,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        scenario.legalBasis,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dedykowany ekran pełnoekranowy dla szybkiego wejścia do symulatora
/// z głównego ekranu znaków drogowych (`road_signs_home_screen.dart`).
class BrokenPrioritySimulatorScreen extends StatelessWidget {
  final String? initialSignCode;

  const BrokenPrioritySimulatorScreen({
    super.key,
    this.initialSignCode,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double uiWidth = math.min(MediaQuery.of(context).size.width, 640.0);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.card,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colors.border)),
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: AppBackButton(
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          T.t('Symulator Łamanego Pierwszeństwa'),
          style: AppTypography.titleMedium.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: BrokenPriorityIntersectionSimulator(
              signCode: initialSignCode,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScenarioPillButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ScenarioPillButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? colors.primary : colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? colors.primary : colors.border,
                ),
              ),
              child: Center(
                child: Text(
                  label,
                  style: AppTypography.labelMedium.copyWith(
                    color: isSelected ? Colors.white : colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundaboutVariantBar extends StatelessWidget {
  final bool hasA7;
  final ValueChanged<bool> onChanged;

  const _RoundaboutVariantBar({
    required this.hasA7,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      key: const Key('simulator_roundabout_variant_toggle'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _VariantSegment(
              key: const Key('simulator_roundabout_with_a7'),
              label: T.t('Rondo C-12 + A-7'),
              selected: hasA7,
              onTap: () => onChanged(true),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _VariantSegment(
              key: const Key('simulator_roundabout_without_a7'),
              label: T.t('Samo C-12 (bez A-7)'),
              selected: !hasA7,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _VariantSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _VariantSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? colors.card : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: selected ? Border.all(color: colors.border) : null,
            boxShadow:
                selected && !isDark ? AppColors.lightCardShadows : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.labelMedium.copyWith(
              color: selected ? colors.primary : colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _StepExplanationTile extends StatelessWidget {
  final _SimulatorVehicleStep step;
  final bool isActive;
  final bool isCompleted;

  const _StepExplanationTile({
    super.key,
    required this.step,
    required this.isActive,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Color bgColor = isActive
        ? step.color.withValues(alpha: 0.14)
        : (isCompleted ? colors.successSurface : colors.surfaceElevated);
    final Color borderColor = isActive
        ? step.color
        : (isCompleted ? colors.success : colors.border);

    return AnimatedContainer(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor,
          width: isActive ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: step.color,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${step.order}',
              style: AppTypography.labelMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              step.explanation,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntersectionDiagramPainter extends CustomPainter {
  final _SimulatorScenarioData scenario;
  final double progress;
  final int activeStepIndex;
  final AppColorExtension colors;
  final bool isDark;

  const _IntersectionDiagramPainter({
    required this.scenario,
    required this.progress,
    required this.activeStepIndex,
    required this.colors,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Tło zieleni miejskiej / terenu wokół skrzyżowania
    final Paint grassPaint = Paint()
      ..color = isDark ? const Color(0xFF13221A) : const Color(0xFFDDEEE0);
    canvas.drawRect(Offset.zero & size, grassPaint);

    // 2. Asfalt skrzyżowania lub ronda
    if (scenario.isRoundabout) {
      _paintRoundaboutGeometry(canvas, size);
    } else {
      _paintCrossroadGeometry(canvas, size);
    }

    // 3. Oznaczenia znaków przy wlotach
    for (final signSpec in scenario.signs) {
      _paintApproachSignBadge(canvas, size, signSpec);
    }

    // 4. Wektory toru jazdy (1, 2, 3) + pojazdy w ruchu
    for (int i = 0; i < scenario.steps.length; i++) {
      final _SimulatorVehicleStep step = scenario.steps[i];
      final double localT = _stepProgress(i);
      final bool isHighlighted = activeStepIndex == i || activeStepIndex >= 3;
      _paintTrajectoryVector(canvas, size, step, isHighlighted);
      _paintVehicle(canvas, size, step, localT, isHighlighted);
    }
  }

  double _stepProgress(int index) {
    if (activeStepIndex < 0) return 0.0;
    if (activeStepIndex >= 3) return 1.0;
    if (progress > 0.0) {
      final double start = index / 3.0;
      final double end = (index + 1) / 3.0;
      return ((progress - start) / (end - start)).clamp(0.0, 1.0);
    }
    if (index < activeStepIndex) return 1.0;
    if (index == activeStepIndex) return 0.65;
    return 0.0;
  }

  void _paintCrossroadGeometry(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double roadWidth = math.min(w, h) * 0.30;
    final Offset center = Offset(w * 0.5, h * 0.5);

    final Paint asphaltPaint = Paint()..color = const Color(0xFF334155);
    // Droga pionowa
    canvas.drawRect(
      Rect.fromCenter(center: center, width: roadWidth, height: h),
      asphaltPaint,
    );
    // Droga pozioma
    canvas.drawRect(
      Rect.fromCenter(center: center, width: w, height: roadWidth),
      asphaltPaint,
    );

    // Podświetlenie drogi z pierwszeństwem (łamanego)
    final List<Offset>? priorityLine = scenario.priorityHighlightPolyline;
    if (priorityLine != null && priorityLine.length >= 2) {
      final Path p = Path();
      p.moveTo(priorityLine.first.dx * w, priorityLine.first.dy * h);
      for (int i = 1; i < priorityLine.length; i++) {
        p.lineTo(priorityLine[i].dx * w, priorityLine[i].dy * h);
      }
      final Paint glow = Paint()
        ..color = const Color(0xFFF5B800).withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = roadWidth * 0.42
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(p, glow);
    }

    // Przerywane linie osi jezdni
    final Paint dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..strokeWidth = 2.0;

    _drawDashedLine(
      canvas,
      Offset(center.dx, 0),
      Offset(center.dx, center.dy - roadWidth * 0.52),
      dashPaint,
    );
    _drawDashedLine(
      canvas,
      Offset(center.dx, center.dy + roadWidth * 0.52),
      Offset(center.dx, h),
      dashPaint,
    );
    _drawDashedLine(
      canvas,
      Offset(0, center.dy),
      Offset(center.dx - roadWidth * 0.52, center.dy),
      dashPaint,
    );
    _drawDashedLine(
      canvas,
      Offset(center.dx + roadWidth * 0.52, center.dy),
      Offset(w, center.dy),
      dashPaint,
    );
  }

  void _paintRoundaboutGeometry(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double minDim = math.min(w, h);
    final Offset center = Offset(w * 0.5, h * 0.52);
    final double roadWidth = minDim * 0.26;
    final double outerRadius = minDim * 0.34;
    final double innerRadius = minDim * 0.14;

    final Paint asphaltPaint = Paint()..color = const Color(0xFF334155);
    // 4 wloty
    canvas.drawRect(
      Rect.fromCenter(center: center, width: roadWidth, height: h),
      asphaltPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: center, width: w, height: roadWidth),
      asphaltPaint,
    );
    // Zewnętrzny pierścień ronda
    canvas.drawCircle(center, outerRadius, asphaltPaint);

    // Wyspa środkowa
    final Paint islandPaint = Paint()
      ..color = isDark ? const Color(0xFF1A2E22) : const Color(0xFF86EFAC);
    canvas.drawCircle(center, innerRadius, islandPaint);
    canvas.drawCircle(
      center,
      innerRadius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Tory tramwajowe przecinające dolną część ronda w prawo
    final Paint railPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final Path tramTrack = Path()
      ..moveTo(0, center.dy + 4)
      ..lineTo(w, center.dy + 4);
    canvas.drawPath(tramTrack, railPaint);
    canvas.drawPath(
      Path()
        ..moveTo(0, center.dy + 11)
        ..lineTo(w, center.dy + 11),
      railPaint,
    );
  }

  void _paintTrajectoryVector(
    Canvas canvas,
    Size size,
    _SimulatorVehicleStep step,
    bool isHighlighted,
  ) {
    if (step.normalizedPath.length < 2) return;
    final List<Offset> pts = step.normalizedPath
        .map((p) => Offset(p.dx * size.width, p.dy * size.height))
        .toList();

    final Path path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }

    final Paint vectorPaint = Paint()
      ..color = step.color.withValues(alpha: isHighlighted ? 0.92 : 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = isHighlighted ? 4.0 : 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, vectorPaint);

    // Grot strzałki na końcu toru
    final Offset pPrev = pts[pts.length - 2];
    final Offset pEnd = pts.last;
    final double angle = math.atan2(pEnd.dy - pPrev.dy, pEnd.dx - pPrev.dx);
    const double headLen = 10.0;
    final Path arrow = Path()
      ..moveTo(pEnd.dx, pEnd.dy)
      ..lineTo(
        pEnd.dx - headLen * math.cos(angle - math.pi / 6),
        pEnd.dy - headLen * math.sin(angle - math.pi / 6),
      )
      ..moveTo(pEnd.dx, pEnd.dy)
      ..lineTo(
        pEnd.dx - headLen * math.cos(angle + math.pi / 6),
        pEnd.dy - headLen * math.sin(angle + math.pi / 6),
      );
    canvas.drawPath(arrow, vectorPaint);
  }

  void _paintVehicle(
    Canvas canvas,
    Size size,
    _SimulatorVehicleStep step,
    double t,
    bool isHighlighted,
  ) {
    final List<Offset> pts = step.normalizedPath
        .map((p) => Offset(p.dx * size.width, p.dy * size.height))
        .toList();
    final ({Offset pos, double angle}) pose = _samplePolyline(pts, t);

    canvas.save();
    canvas.translate(pose.pos.dx, pose.pos.dy);
    canvas.rotate(pose.angle);

    final double bodyLen = step.kind == _VehicleKind.tram ? 38.0 : 28.0;
    final double bodyWid = step.kind == _VehicleKind.tram ? 17.0 : 16.0;
    final RRect body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: bodyLen, height: bodyWid),
      const Radius.circular(5),
    );

    if (isHighlighted) {
      canvas.drawRRect(
        body.inflate(3),
        Paint()..color = step.color.withValues(alpha: 0.35),
      );
    }

    canvas.drawRRect(body, Paint()..color = step.color);
    canvas.drawRRect(
      body,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Szyba przednia
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(bodyLen * 0.18, 0),
          width: bodyLen * 0.24,
          height: bodyWid * 0.72,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.restore();

    // Etykieta z numerem kolejności (np. "1·B")
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: '${step.order}·${step.id}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final Offset badgeCenter = pose.pos + const Offset(0, -18);
    final RRect badgeRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: badgeCenter,
        width: tp.width + 10,
        height: tp.height + 5,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(badgeRect, Paint()..color = step.color);
    canvas.drawRRect(
      badgeRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    tp.paint(
      canvas,
      badgeCenter - Offset(tp.width / 2, tp.height / 2),
    );
  }

  void _paintApproachSignBadge(
    Canvas canvas,
    Size size,
    _ApproachSignSpec spec,
  ) {
    final Offset anchor;
    switch (spec.direction) {
      case _ApproachDirection.south:
        anchor = Offset(size.width * 0.74, size.height * 0.80);
      case _ApproachDirection.east:
        anchor = Offset(size.width * 0.80, size.height * 0.26);
      case _ApproachDirection.north:
        anchor = Offset(size.width * 0.26, size.height * 0.20);
      case _ApproachDirection.west:
        anchor = Offset(size.width * 0.20, size.height * 0.76);
    }

    final String text = spec.signCodes.join(' + ');
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: spec.isPriority ? const Color(0xFF111827) : Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final Color bgColor = spec.isPriority
        ? const Color(0xFFF5B800)
        : (text.contains('C-12')
            ? const Color(0xFF0055A5)
            : const Color(0xFFD40000));

    final RRect pill = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: anchor,
        width: tp.width + 12,
        height: tp.height + 8,
      ),
      const Radius.circular(7),
    );
    canvas.drawRRect(pill, Paint()..color = bgColor);
    canvas.drawRRect(
      pill,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    tp.paint(canvas, anchor - Offset(tp.width / 2, tp.height / 2));
  }

  ({Offset pos, double angle}) _samplePolyline(List<Offset> pts, double t) {
    if (pts.length < 2) {
      return (pos: pts.isEmpty ? Offset.zero : pts.first, angle: 0.0);
    }
    double totalLen = 0.0;
    final List<double> segLens = <double>[];
    for (int i = 0; i < pts.length - 1; i++) {
      final double len = (pts[i + 1] - pts[i]).distance;
      segLens.add(len);
      totalLen += len;
    }
    if (totalLen <= 0.0) {
      return (pos: pts.first, angle: 0.0);
    }
    double target = totalLen * t.clamp(0.0, 1.0);
    for (int i = 0; i < segLens.length; i++) {
      final double segLen = segLens[i];
      if (target <= segLen || i == segLens.length - 1) {
        final double localT = segLen > 0 ? (target / segLen).clamp(0.0, 1.0) : 0.0;
        final Offset pos = Offset.lerp(pts[i], pts[i + 1], localT)!;
        final double angle = math.atan2(
          pts[i + 1].dy - pts[i].dy,
          pts[i + 1].dx - pts[i].dx,
        );
        return (pos: pos, angle: angle);
      }
      target -= segLen;
    }
    return (pos: pts.last, angle: 0.0);
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final double total = (end - start).distance;
    const double dash = 8.0;
    const double gap = 6.0;
    double dist = 0.0;
    while (dist < total) {
      final double next = math.min(dist + dash, total);
      final Offset p1 = Offset.lerp(start, end, dist / total)!;
      final Offset p2 = Offset.lerp(start, end, next / total)!;
      canvas.drawLine(p1, p2, paint);
      dist += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _IntersectionDiagramPainter oldDelegate) {
    return oldDelegate.scenario != scenario ||
        oldDelegate.progress != progress ||
        oldDelegate.activeStepIndex != activeStepIndex ||
        oldDelegate.colors != colors ||
        oldDelegate.isDark != isDark;
  }
}
