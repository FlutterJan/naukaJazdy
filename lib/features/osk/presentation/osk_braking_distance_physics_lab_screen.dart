import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';

/// Warunki nawierzchni jezdni wraz ze współczynnikiem przyczepności `μ`.
enum BrakingRoadSurface {
  dryAsphalt(
    id: 'dry',
    label: 'Suchy asfalt',
    shortLabel: 'Suchy',
    mu: 0.80,
    description: 'Dobra przyczepność, sprawne opony letnie',
    signCode: null,
  ),
  wetAsphalt(
    id: 'wet',
    label: 'Mokry asfalt (deszcz)',
    shortLabel: 'Mokry',
    mu: 0.50,
    description: 'Film wodny wydłuża drogę hamowania o ~60%',
    signCode: 'A-30',
  ),
  packedSnow(
    id: 'snow',
    label: 'Ubity śnieg',
    shortLabel: 'Śnieg',
    mu: 0.25,
    description: 'Niska przyczepność, ryzyko poślizgu przy manewrach',
    signCode: 'A-32',
  ),
  blackIce(
    id: 'ice',
    label: 'Gołoledź / Lód',
    shortLabel: 'Lód',
    mu: 0.10,
    description: 'Ekstremalnie ślisko — droga hamowania rośnie 8×',
    signCode: 'A-32',
  );

  final String id;
  final String label;
  final String shortLabel;
  final double mu;
  final String description;
  final String? signCode;

  const BrakingRoadSurface({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.mu,
    required this.description,
    required this.signCode,
  });
}

/// Stan psychofizyczny kierowcy determinujący czas reakcji `t_r`.
enum DriverReactionProfile {
  rested(
    id: 'rested',
    label: 'Wypoczęty kierowca',
    shortLabel: 'Wypoczęty',
    reactionSeconds: 0.9,
    description: 'Pełna koncentracja, wzrok na drodze',
  ),
  fatiguedOrAlcohol(
    id: 'fatigued',
    label: 'Zmęczenie / po alkoholu',
    shortLabel: 'Zmęczenie',
    reactionSeconds: 1.8,
    description: 'Spowolnione przetwarzanie bodźców i opóźniony ruch stopy',
  ),
  textingSms(
    id: 'sms',
    label: 'Pisanie SMS / ekran telefonu',
    shortLabel: 'Telefon / SMS',
    reactionSeconds: 2.2,
    description: 'Wzrok oderwany od jezdni — jazda „na ślepo”',
  );

  final String id;
  final String label;
  final String shortLabel;
  final double reactionSeconds;
  final String description;

  const DriverReactionProfile({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.reactionSeconds,
    required this.description,
  });
}

/// Szybki preset prędkości zgodny z polskim Prawem o ruchu drogowym.
class BrakingSpeedPreset {
  final int speedKmh;
  final String label;
  final String? signCode;

  const BrakingSpeedPreset({
    required this.speedKmh,
    required this.label,
    this.signCode,
  });
}

const List<BrakingSpeedPreset> kBrakingSpeedPresets = <BrakingSpeedPreset>[
  BrakingSpeedPreset(
    speedKmh: 20,
    label: 'Strefa zamieszkania',
    signCode: 'D-40',
  ),
  BrakingSpeedPreset(
    speedKmh: 50,
    label: 'Miasto',
    signCode: 'D-42',
  ),
  BrakingSpeedPreset(
    speedKmh: 90,
    label: 'Poza miastem',
    signCode: 'D-43',
  ),
  BrakingSpeedPreset(
    speedKmh: 120,
    label: 'Ekspresowa',
    signCode: 'D-7',
  ),
  BrakingSpeedPreset(
    speedKmh: 140,
    label: 'Autostrada',
    signCode: 'D-9',
  ),
];

/// Wynik obliczeń fizycznych dla zadanego zestawu parametrów.
class BrakingPhysicsResult {
  final double speedKmh;
  final double speedMs;
  final double reactionTimeSeconds;
  final double frictionMu;
  final double reactionDistanceMeters;
  final double brakingDistanceMeters;
  final double totalStoppingDistanceMeters;
  final double brakingTimeSeconds;
  final double totalStoppingTimeSeconds;

  const BrakingPhysicsResult({
    required this.speedKmh,
    required this.speedMs,
    required this.reactionTimeSeconds,
    required this.frictionMu,
    required this.reactionDistanceMeters,
    required this.brakingDistanceMeters,
    required this.totalStoppingDistanceMeters,
    required this.brakingTimeSeconds,
    required this.totalStoppingTimeSeconds,
  });

  /// Oblicza prędkość uderzenia w przeszkodę znajdującą się w odległości
  /// [obstacleDistanceMeters] (w km/h). Zwraca `0.0`, jeśli pojazd zdąży się zatrzymać.
  double impactSpeedKmhAt(double obstacleDistanceMeters) {
    if (obstacleDistanceMeters <= 0) {
      return speedKmh;
    }
    if (obstacleDistanceMeters >= totalStoppingDistanceMeters) {
      return 0.0;
    }
    if (obstacleDistanceMeters <= reactionDistanceMeters) {
      return speedKmh;
    }
    final double brakedDistance =
        obstacleDistanceMeters - reactionDistanceMeters;
    final double vSquared = (speedMs * speedMs) -
        (2.0 *
            OskBrakingPhysicsCalculator.gravity *
            frictionMu *
            brakedDistance);
    if (vSquared <= 0.0) {
      return 0.0;
    }
    return math.sqrt(vSquared) * 3.6;
  }

  /// Czy pojazd zatrzyma się bezpiecznie przed przeszkodą na dystansie [distanceMeters].
  bool stopsSafelyBefore(double distanceMeters) =>
      totalStoppingDistanceMeters <= distanceMeters;

  /// Zapas (wartość dodatnia) lub przekroczenie drogi zatrzymania (ujemna) w metrach.
  double marginMetersAt(double distanceMeters) =>
      distanceMeters - totalStoppingDistanceMeters;
}

/// Czysty silnik obliczeń fizyki drogi zatrzymania pojazdu.
class OskBrakingPhysicsCalculator {
  const OskBrakingPhysicsCalculator._();

  /// Standardowe przyspieszenie ziemskie $g = 9.81\text{ m/s}^2$.
  static const double gravity = 9.81;

  /// Wylicza drogę reakcji $s_r = v \cdot t_r$, drogę hamowania
  /// $s_h = \frac{v^2}{2 \cdot g \cdot \mu}$ oraz całkowitą drogę zatrzymania.
  static BrakingPhysicsResult calculate({
    required double speedKmh,
    required double reactionTimeSeconds,
    required double frictionMu,
  }) {
    final double safeSpeedKmh = speedKmh.clamp(0.0, 300.0);
    final double safeReaction = math.max(0.0, reactionTimeSeconds);
    final double safeMu = math.max(0.01, frictionMu);

    final double speedMs = safeSpeedKmh / 3.6;
    final double reactionDistance = speedMs * safeReaction;
    final double brakingDistance =
        (speedMs * speedMs) / (2.0 * gravity * safeMu);
    final double totalDistance = reactionDistance + brakingDistance;
    final double brakingTime = speedMs / (gravity * safeMu);
    final double totalTime = safeReaction + brakingTime;

    return BrakingPhysicsResult(
      speedKmh: safeSpeedKmh,
      speedMs: speedMs,
      reactionTimeSeconds: safeReaction,
      frictionMu: safeMu,
      reactionDistanceMeters: reactionDistance,
      brakingDistanceMeters: brakingDistance,
      totalStoppingDistanceMeters: totalDistance,
      brakingTimeSeconds: brakingTime,
      totalStoppingTimeSeconds: totalTime,
    );
  }
}

/// Alias dla spójności nazewnictwa z `OskBrakingDistancePhysicsLab`.
typedef OskBrakingDistancePhysicsLab = OskBrakingDistancePhysicsLabScreen;

/// Symulator Fizyki Drogi Zatrzymania (`OskBrakingDistancePhysicsLab`).
///
/// Wizualizuje drogę reakcji kierowcy ($s_r = v \cdot t_r$) oraz drogę
/// efektywnego hamowania ($s_h = \frac{v^2}{2g\mu}$) z sylwetkami pieszego
/// w odległości `30 m`, `50 m`, `100 m` i analizą prędkości uderzenia.
class OskBrakingDistancePhysicsLabScreen extends ConsumerStatefulWidget {
  final double initialSpeedKmh;
  final BrakingRoadSurface initialSurface;
  final DriverReactionProfile initialReactionProfile;
  final double initialPedestrianDistanceMeters;

  const OskBrakingDistancePhysicsLabScreen({
    super.key,
    this.initialSpeedKmh = 50.0,
    this.initialSurface = BrakingRoadSurface.dryAsphalt,
    this.initialReactionProfile = DriverReactionProfile.rested,
    this.initialPedestrianDistanceMeters = 35.0,
  });

  @override
  ConsumerState<OskBrakingDistancePhysicsLabScreen> createState() =>
      _OskBrakingDistancePhysicsLabScreenState();
}

class _OskBrakingDistancePhysicsLabScreenState
    extends ConsumerState<OskBrakingDistancePhysicsLabScreen>
    with SingleTickerProviderStateMixin {
  late double _speedKmh;
  late BrakingRoadSurface _surface;
  late DriverReactionProfile _reactionProfile;
  late double _pedestrianDistanceMeters;

  late final AnimationController _simController;
  final FocusNode _keyboardFocusNode = FocusNode();

  static const List<double> _referenceCrosswalksMeters = <double>[
    30.0,
    50.0,
    100.0,
  ];

  static const List<double> _quickObstacleDistances = <double>[
    30.0,
    35.0,
    50.0,
    100.0,
  ];

  @override
  void initState() {
    super.initState();
    _speedKmh = widget.initialSpeedKmh.clamp(20.0, 140.0);
    _surface = widget.initialSurface;
    _reactionProfile = widget.initialReactionProfile;
    _pedestrianDistanceMeters =
        widget.initialPedestrianDistanceMeters.clamp(10.0, 120.0);
    _simController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _simController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  BrakingPhysicsResult get _physics => OskBrakingPhysicsCalculator.calculate(
        speedKmh: _speedKmh,
        reactionTimeSeconds: _reactionProfile.reactionSeconds,
        frictionMu: _surface.mu,
      );

  void _triggerSimulationAnimation() {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    HapticService.lightImpact();
    if (reduceMotion) {
      _simController.value = 1.0;
      return;
    }
    _simController.forward(from: 0.0);
  }

  void _setSpeed(double newSpeed) {
    final double clamped = newSpeed.clamp(20.0, 140.0).roundToDouble();
    if (clamped == _speedKmh) return;
    setState(() {
      _speedKmh = clamped;
    });
  }

  void _setSurface(BrakingRoadSurface surface) {
    if (_surface == surface) return;
    HapticService.selectionClick();
    setState(() {
      _surface = surface;
    });
  }

  void _setReactionProfile(DriverReactionProfile profile) {
    if (_reactionProfile == profile) return;
    HapticService.selectionClick();
    setState(() {
      _reactionProfile = profile;
    });
  }

  void _setPedestrianDistance(double meters) {
    final double clamped = meters.clamp(10.0, 120.0).roundToDouble();
    if (clamped == _pedestrianDistanceMeters) return;
    setState(() {
      _pedestrianDistanceMeters = clamped;
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _setSpeed(_speedKmh - 5);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _setSpeed(_speedKmh + 5);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit1) {
      _setSurface(BrakingRoadSurface.dryAsphalt);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2) {
      _setSurface(BrakingRoadSurface.wetAsphalt);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3) {
      _setSurface(BrakingRoadSurface.packedSnow);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit4) {
      _setSurface(BrakingRoadSurface.blackIce);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      _triggerSimulationAnimation();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _openAiInstructor() {
    final BrakingPhysicsResult res = _physics;
    final double impact = res.impactSpeedKmhAt(_pedestrianDistanceMeters);
    final String summary = impact > 0
        ? 'Przy ${_speedKmh.toInt()} km/h na nawierzchni "${_surface.label}" '
            '(μ=${_surface.mu.toStringAsFixed(2)}) i czasie reakcji '
            '${_reactionProfile.reactionSeconds.toStringAsFixed(1)} s, '
            'droga reakcji wynosi ${res.reactionDistanceMeters.toStringAsFixed(1)} m, '
            'droga hamowania ${res.brakingDistanceMeters.toStringAsFixed(1)} m, '
            'a w pieszego oddalonego o ${_pedestrianDistanceMeters.toInt()} m '
            'pojazd uderzy z prędkością ${impact.toStringAsFixed(1)} km/h.'
        : 'Przy ${_speedKmh.toInt()} km/h pojazd zatrzyma się po '
            '${res.totalStoppingDistanceMeters.toStringAsFixed(1)} m '
            'przed pieszym na ${_pedestrianDistanceMeters.toInt()} m.';

    showAiInstructorSheet(
      context,
      questionContext: AiQuestionContext(
        questionId: 53000 + _speedKmh.toInt(),
        questionText:
            'Wyjaśnij kursantowi fizykę drogi zatrzymania w tej sytuacji: $summary',
        isYesNo: false,
        answerOptions: const <String>[
          'Całkowita droga zatrzymania to suma drogi reakcji (s_r = v·t_r) oraz drogi hamowania (s_h = v²/(2·g·μ)).',
        ],
        correctAnswer:
            'Całkowita droga zatrzymania to suma drogi reakcji (s_r = v·t_r) oraz drogi hamowania (s_h = v²/(2·g·μ)).',
        explanationPl:
            'Wzrost prędkości 2-krotnie wydłuża drogę hamowania aż 4-krotnie (zależność kwadratowa v²).',
        thematicCategory: 'Prędkość i fizyka jazdy',
      ),
    );
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/knowledge');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final BrakingPhysicsResult result = _physics;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: FocusTraversalGroup(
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
            titleSpacing: 8,
            title: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.speed_rounded,
                    color: colors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'Symulator Fizyki Drogi Zatrzymania',
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Droga reakcji + droga hamowania = całkowita droga zatrzymania',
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
            actions: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  key: const Key('physics_lab_ai_button'),
                  onPressed: _openAiInstructor,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('AI Instruktor'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: isDesktop
                ? _buildDesktopLayout(colors, result)
                : _buildMobileLayout(colors, result),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(
    AppColorExtension colors,
    BrakingPhysicsResult result,
  ) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: _buildControlsColumn(colors),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: SingleChildScrollView(
              child: _buildVisualizationColumn(colors, result),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(
    AppColorExtension colors,
    BrakingPhysicsResult result,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildVisualizationColumn(colors, result),
          const SizedBox(height: 16),
          _buildControlsColumn(colors),
        ],
      ),
    );
  }

  Widget _buildControlsColumn(AppColorExtension colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildSpeedCard(colors),
        const SizedBox(height: 16),
        _buildSurfaceCard(colors),
        const SizedBox(height: 16),
        _buildReactionCard(colors),
      ],
    );
  }

  Widget _buildSpeedCard(AppColorExtension colors) {
    return _SectionCard(
      colors: colors,
      title: '1. Prędkość początkowa pojazdu',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '${_speedKmh.toInt()} km/h',
          key: const Key('physics_speed_value'),
          style: AppTypography.titleMedium.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Prędkość w m/s: ${(_speedKmh / 3.6).toStringAsFixed(1)} m/s',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '20 – 140 km/h',
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('physics_speed_slider'),
            value: _speedKmh,
            min: 20,
            max: 140,
            divisions: 120,
            label: '${_speedKmh.toInt()} km/h',
            activeColor: colors.primary,
            onChanged: _setSpeed,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kBrakingSpeedPresets.map((BrakingSpeedPreset preset) {
              final bool selected = _speedKmh.toInt() == preset.speedKmh;
              return _PresetSpeedButton(
                key: Key('speed_preset_${preset.speedKmh}'),
                preset: preset,
                selected: selected,
                colors: colors,
                onTap: () {
                  HapticService.selectionClick();
                  _setSpeed(preset.speedKmh.toDouble());
                },
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildSurfaceCard(AppColorExtension colors) {
    return _SectionCard(
      colors: colors,
      title: '2. Warunki nawierzchni (przyczepność μ)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: BrakingRoadSurface.values.map((BrakingRoadSurface surface) {
          final bool selected = _surface == surface;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _SelectableOptionTile(
              key: Key('surface_option_${surface.id}'),
              selected: selected,
              colors: colors,
              accentColor: _surfaceColor(surface, colors),
              leading: surface.signCode != null
                  ? RoadSignBadge(
                      code: surface.signCode!,
                      size: 36,
                      interactiveZoomOnTap: false,
                    )
                  : Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.wb_sunny_rounded,
                        size: 20,
                        color: colors.warning,
                      ),
                    ),
              title: surface.label,
              subtitle: surface.description,
              badgeText: 'μ = ${surface.mu.toStringAsFixed(2)}',
              onTap: () => _setSurface(surface),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  Widget _buildReactionCard(AppColorExtension colors) {
    return _SectionCard(
      colors: colors,
      title: '3. Czas reakcji kierowcy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: DriverReactionProfile.values
            .map((DriverReactionProfile profile) {
          final bool selected = _reactionProfile == profile;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _SelectableOptionTile(
              key: Key('reaction_option_${profile.id}'),
              selected: selected,
              colors: colors,
              accentColor: colors.warning,
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _reactionIcon(profile),
                  size: 20,
                  color: colors.warning,
                ),
              ),
              title: profile.label,
              subtitle: profile.description,
              badgeText: '${profile.reactionSeconds.toStringAsFixed(1)} s',
              onTap: () => _setReactionProfile(profile),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  Widget _buildVisualizationColumn(
    AppColorExtension colors,
    BrakingPhysicsResult result,
  ) {
    final double impactSpeedKmh =
        result.impactSpeedKmhAt(_pedestrianDistanceMeters);
    final bool isCollision = impactSpeedKmh > 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildSummaryMetricsRow(colors, result),
        const SizedBox(height: 16),
        _buildTrackVisualizationCard(colors, result),
        const SizedBox(height: 16),
        _buildPedestrianImpactCard(
          colors: colors,
          result: result,
          impactSpeedKmh: impactSpeedKmh,
          isCollision: isCollision,
        ),
        const SizedBox(height: 16),
        _buildSurfaceComparisonCard(colors),
      ],
    );
  }

  Widget _buildSummaryMetricsRow(
    AppColorExtension colors,
    BrakingPhysicsResult result,
  ) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: <Widget>[
        _MetricKpiCard(
          key: const Key('metric_reaction_distance'),
          colors: colors,
          accentColor: colors.warning,
          icon: Icons.timer_outlined,
          label: 'Droga reakcji (s_r = v · t_r)',
          value: '${result.reactionDistanceMeters.toStringAsFixed(1)} m',
          sublabel:
              '${_reactionProfile.reactionSeconds.toStringAsFixed(1)} s bez hamowania',
        ),
        _MetricKpiCard(
          key: const Key('metric_braking_distance'),
          colors: colors,
          accentColor: colors.error,
          icon: Icons.car_crash_outlined,
          label: 'Droga hamowania (s_h = v² / 2gμ)',
          value: '${result.brakingDistanceMeters.toStringAsFixed(1)} m',
          sublabel:
              't_h = ${result.brakingTimeSeconds.toStringAsFixed(1)} s (μ=${_surface.mu.toStringAsFixed(2)})',
        ),
        _MetricKpiCard(
          key: const Key('metric_total_distance'),
          colors: colors,
          accentColor: colors.primary,
          icon: Icons.straighten_rounded,
          label: 'Całkowita droga zatrzymania',
          value: '${result.totalStoppingDistanceMeters.toStringAsFixed(1)} m',
          sublabel:
              'Czas łączny: ${result.totalStoppingTimeSeconds.toStringAsFixed(1)} s',
        ),
      ],
    );
  }

  Widget _buildTrackVisualizationCard(
    AppColorExtension colors,
    BrakingPhysicsResult result,
  ) {
    final double maxAxisMeters = math.max(
      115.0,
      ((result.totalStoppingDistanceMeters / 10.0).ceil() * 10.0) + 15.0,
    );

    return _SectionCard(
      colors: colors,
      title: 'Wizualizacja toru jazdy i przejść dla pieszych (30 m, 50 m, 100 m)',
      trailing: FilledButton.icon(
        key: const Key('physics_run_animation_button'),
        onPressed: _triggerSimulationAnimation,
        icon: const Icon(Icons.play_arrow_rounded, size: 18),
        label: const Text('Symuluj przejazd'),
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: <Widget>[
              _LegendItem(
                color: colors.warning,
                label:
                    'Droga reakcji (${result.reactionDistanceMeters.toStringAsFixed(1)} m)',
                colors: colors,
              ),
              _LegendItem(
                color: colors.error,
                label:
                    'Droga hamowania (${result.brakingDistanceMeters.toStringAsFixed(1)} m)',
                colors: colors,
              ),
              _LegendItem(
                color: colors.primary,
                label:
                    'Pieszy testowy (${_pedestrianDistanceMeters.toInt()} m)',
                colors: colors,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 210,
            child: AnimatedBuilder(
              animation: _simController,
              builder: (BuildContext context, _) {
                return CustomPaint(
                  key: const Key('braking_track_canvas'),
                  painter: _BrakingTrackPainter(
                    result: result,
                    maxAxisMeters: maxAxisMeters,
                    referenceCrosswalksMeters: _referenceCrosswalksMeters,
                    selectedPedestrianMeters: _pedestrianDistanceMeters,
                    animationProgress: _simController.value,
                    colors: colors,
                    surface: _surface,
                  ),
                  size: Size.infinite,
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _referenceCrosswalksMeters.map((double meters) {
              final double impact = result.impactSpeedKmhAt(meters);
              final bool safe = impact == 0.0;
              final bool isDark =
                  Theme.of(context).brightness == Brightness.dark;
              final Color fgColor = safe
                  ? (isDark ? colors.success : const Color(0xFF047857))
                  : (isDark ? colors.error : AppColors.onErrorContainerLight);
              return Container(
                key: Key('crosswalk_status_${meters.toInt()}m'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: safe ? colors.successSurface : colors.errorSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: safe
                        ? colors.success.withValues(alpha: 0.45)
                        : colors.error.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      safe
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      size: 18,
                      color: fgColor,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        safe
                            ? 'Przejście ${meters.toInt()} m: Zatrzymano (+${result.marginMetersAt(meters).toStringAsFixed(1)} m)'
                            : 'Przejście ${meters.toInt()} m: Uderzenie ${impact.toStringAsFixed(1)} km/h',
                        style: AppTypography.labelMedium.copyWith(
                          color: fgColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildPedestrianImpactCard({
    required AppColorExtension colors,
    required BrakingPhysicsResult result,
    required double impactSpeedKmh,
    required bool isCollision,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color statusFg = isCollision
        ? (isDark ? colors.error : AppColors.onErrorContainerLight)
        : (isDark ? colors.success : const Color(0xFF047857));
    final double freeFallHeightMeters = isCollision
        ? math.pow(impactSpeedKmh / 3.6, 2) /
            (2.0 * OskBrakingPhysicsCalculator.gravity)
        : 0.0;

    return _SectionCard(
      colors: colors,
      title: 'Analiza zderzenia z pieszym przed maską',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isCollision ? colors.errorSurface : colors.successSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'Odległość: ${_pedestrianDistanceMeters.toInt()} m',
          style: AppTypography.labelLarge.copyWith(
            color: statusFg,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Slider(
            key: const Key('pedestrian_distance_slider'),
            value: _pedestrianDistanceMeters,
            min: 10,
            max: 120,
            divisions: 110,
            label: '${_pedestrianDistanceMeters.toInt()} m',
            activeColor: isCollision ? colors.error : colors.success,
            onChanged: _setPedestrianDistance,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickObstacleDistances.map((double meters) {
              final bool selected =
                  _pedestrianDistanceMeters.toInt() == meters.toInt();
              return ChoiceChip(
                key: Key('pedestrian_preset_${meters.toInt()}m'),
                label: Text('${meters.toInt()} m'),
                selected: selected,
                showCheckmark: false,
                selectedColor: colors.primary,
                backgroundColor: colors.surfaceElevated,
                side: BorderSide(
                  color: selected ? colors.primary : colors.border,
                ),
                labelStyle: AppTypography.labelMedium.copyWith(
                  color: selected ? Colors.white : colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => _setPedestrianDistance(meters),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 12),
          Container(
            key: const Key('pedestrian_impact_banner'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isCollision ? colors.errorSurface : colors.successSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (isCollision ? colors.error : colors.success)
                    .withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  isCollision
                      ? Icons.report_problem_rounded
                      : Icons.verified_rounded,
                  size: 34,
                  color: statusFg,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        isCollision
                            ? 'Prędkość uderzenia w pieszego (${_pedestrianDistanceMeters.toInt()} m): ${impactSpeedKmh.toStringAsFixed(1)} km/h'
                            : 'Pojazd zatrzymał się bezpiecznie przed pieszym (${_pedestrianDistanceMeters.toInt()} m)!',
                        style: AppTypography.titleMedium.copyWith(
                          color: statusFg,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isCollision
                            ? (_pedestrianDistanceMeters <=
                                    result.reactionDistanceMeters
                                ? 'Kierowca nawet nie zdążył nacisnąć pedału hamulca (droga reakcji: ${result.reactionDistanceMeters.toStringAsFixed(1)} m). '
                                    'Energia zderzenia odpowiada upadkowi z wysokości ${freeFallHeightMeters.toStringAsFixed(1)} m.'
                                : 'Brakło ${(-result.marginMetersAt(_pedestrianDistanceMeters)).toStringAsFixed(1)} m. '
                                    'Energia zderzenia odpowiada upadkowi z wysokości ${freeFallHeightMeters.toStringAsFixed(1)} m.')
                            : 'Zapas bezpiecznego dystansu przed przejściem: ${result.marginMetersAt(_pedestrianDistanceMeters).toStringAsFixed(1)} m.',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurfaceComparisonCard(AppColorExtension colors) {
    final List<BrakingPhysicsResult> comparisons = BrakingRoadSurface.values
        .map(
          (BrakingRoadSurface s) => OskBrakingPhysicsCalculator.calculate(
            speedKmh: _speedKmh,
            reactionTimeSeconds: _reactionProfile.reactionSeconds,
            frictionMu: s.mu,
          ),
        )
        .toList(growable: false);

    final double maxTotal = comparisons
        .map((BrakingPhysicsResult r) => r.totalStoppingDistanceMeters)
        .reduce(math.max);

    return _SectionCard(
      colors: colors,
      title:
          'Porównanie nawierzchni dla ${_speedKmh.toInt()} km/h i t_r = ${_reactionProfile.reactionSeconds.toStringAsFixed(1)} s',
      child: Column(
        children: List<Widget>.generate(BrakingRoadSurface.values.length, (i) {
          final BrakingRoadSurface s = BrakingRoadSurface.values[i];
          final BrakingPhysicsResult r = comparisons[i];
          final bool active = s == _surface;
          final double reactionFraction = maxTotal > 0
              ? (r.reactionDistanceMeters / maxTotal).clamp(0.0, 1.0)
              : 0.0;
          final double brakingFraction = maxTotal > 0
              ? (r.brakingDistanceMeters / maxTotal).clamp(0.0, 1.0)
              : 0.0;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _setSurface(s),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: active
                        ? colors.primary.withValues(alpha: 0.08)
                        : colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: active ? colors.primary : colors.border,
                    ),
                  ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '${s.label} (μ = ${s.mu.toStringAsFixed(2)})',
                          style: AppTypography.labelLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${r.totalStoppingDistanceMeters.toStringAsFixed(1)} m',
                          style: AppTypography.labelLarge.copyWith(
                            color: active ? colors.primary : colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints box) {
                        final double w = box.maxWidth;
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            height: 10,
                            color: colors.border,
                            child: Row(
                              children: <Widget>[
                                Container(
                                  width: w * reactionFraction,
                                  color: colors.warning,
                                ),
                                Container(
                                  width: w * brakingFraction,
                                  color: colors.error,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        }),
      ),
    );
  }

  Color _surfaceColor(BrakingRoadSurface surface, AppColorExtension colors) {
    switch (surface) {
      case BrakingRoadSurface.dryAsphalt:
        return colors.success;
      case BrakingRoadSurface.wetAsphalt:
        return colors.primary;
      case BrakingRoadSurface.packedSnow:
        return colors.secondary;
      case BrakingRoadSurface.blackIce:
        return colors.error;
    }
  }

  IconData _reactionIcon(DriverReactionProfile profile) {
    switch (profile) {
      case DriverReactionProfile.rested:
        return Icons.visibility_rounded;
      case DriverReactionProfile.fatiguedOrAlcohol:
        return Icons.bedtime_rounded;
      case DriverReactionProfile.textingSms:
        return Icons.phonelink_erase_rounded;
    }
  }
}

class _SectionCard extends StatelessWidget {
  final AppColorExtension colors;
  final String title;
  final Widget? trailing;
  final Widget child;

  const _SectionCard({
    required this.colors,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
        boxShadow: isDark ? null : AppColors.lightCardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PresetSpeedButton extends StatelessWidget {
  final BrakingSpeedPreset preset;
  final bool selected;
  final AppColorExtension colors;
  final VoidCallback onTap;

  const _PresetSpeedButton({
    super.key,
    required this.preset,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${preset.speedKmh} km/h ${preset.label}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? colors.primary.withValues(alpha: 0.14)
                  : colors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? colors.primary : colors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (preset.signCode != null) ...<Widget>[
                  RoadSignBadge(
                    code: preset.signCode!,
                    size: 24,
                    interactiveZoomOnTap: false,
                  ),
                  const SizedBox(width: 6),
                ],
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${preset.speedKmh} km/h',
                      style: AppTypography.labelMedium.copyWith(
                        color: selected ? colors.primary : colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      preset.label,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectableOptionTile extends StatelessWidget {
  final bool selected;
  final AppColorExtension colors;
  final Color accentColor;
  final Widget leading;
  final String title;
  final String subtitle;
  final String badgeText;
  final VoidCallback onTap;

  const _SelectableOptionTile({
    super.key,
    required this.selected,
    required this.colors,
    required this.accentColor,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color badgeTextColor = !isDark && accentColor == colors.warning
        ? const Color(0xFFB45309)
        : (!isDark && accentColor == colors.success
            ? const Color(0xFF047857)
            : accentColor);

    return Semantics(
      button: true,
      selected: selected,
      label: '$title $badgeText',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? accentColor.withValues(alpha: 0.10)
                  : colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? accentColor : colors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: <Widget>[
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeText,
                    style: AppTypography.labelMedium.copyWith(
                      color: badgeTextColor,
                      fontWeight: FontWeight.w800,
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
}

class _MetricKpiCard extends StatelessWidget {
  final AppColorExtension colors;
  final Color accentColor;
  final IconData icon;
  final String label;
  final String value;
  final String sublabel;

  const _MetricKpiCard({
    super.key,
    required this.colors,
    required this.accentColor,
    required this.icon,
    required this.label,
    required this.value,
    required this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 210, maxWidth: 320),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
          boxShadow: isDark ? null : AppColors.lightCardShadows,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 18, color: accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: AppTypography.headlineSmall.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sublabel,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final AppColorExtension colors;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: colors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _BrakingTrackPainter extends CustomPainter {
  final BrakingPhysicsResult result;
  final double maxAxisMeters;
  final List<double> referenceCrosswalksMeters;
  final double selectedPedestrianMeters;
  final double animationProgress;
  final AppColorExtension colors;
  final BrakingRoadSurface surface;

  _BrakingTrackPainter({
    required this.result,
    required this.maxAxisMeters,
    required this.referenceCrosswalksMeters,
    required this.selectedPedestrianMeters,
    required this.animationProgress,
    required this.colors,
    required this.surface,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPad = 24.0;
    const double rightPad = 24.0;
    final double trackWidth = math.max(1.0, size.width - leftPad - rightPad);
    double xForMeters(double m) =>
        leftPad + (m.clamp(0.0, maxAxisMeters) / maxAxisMeters) * trackWidth;

    const double roadTop = 76.0;
    const double roadHeight = 56.0;
    final Rect roadRect = Rect.fromLTWH(
      leftPad,
      roadTop,
      trackWidth,
      roadHeight,
    );

    // Nawierzchnia asfaltu
    final Color asphaltColor = switch (surface) {
      BrakingRoadSurface.dryAsphalt => const Color(0xFF334155),
      BrakingRoadSurface.wetAsphalt => const Color(0xFF1E293B),
      BrakingRoadSurface.packedSnow => const Color(0xFF64748B),
      BrakingRoadSurface.blackIce => const Color(0xFF0284C7).withValues(alpha: 0.72),
    };
    canvas.drawRRect(
      RRect.fromRectAndRadius(roadRect, const Radius.circular(12)),
      Paint()..color = asphaltColor,
    );

    // Przerywana linia osi jezdni
    final Paint dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2;
    for (double x = leftPad + 12; x < leftPad + trackWidth - 12; x += 22) {
      canvas.drawLine(
        Offset(x, roadTop + roadHeight / 2),
        Offset(math.min(x + 11, leftPad + trackWidth - 8), roadTop + roadHeight / 2),
        dashPaint,
      );
    }

    // Zebra i sylwetki pieszych na 30m, 50m, 100m
    for (final double meters in referenceCrosswalksMeters) {
      final double cx = xForMeters(meters);
      final Paint zebraPaint = Paint()..color = Colors.white.withValues(alpha: 0.65);
      for (int stripe = 0; stripe < 4; stripe++) {
        canvas.drawRect(
          Rect.fromLTWH(cx - 5, roadTop + 6 + stripe * 12.0, 10, 6),
          zebraPaint,
        );
      }
      final bool safe = result.stopsSafelyBefore(meters);
      _drawPedestrianSilhouette(
        canvas: canvas,
        x: cx,
        topY: roadTop - 44,
        color: safe ? colors.success : colors.error,
        label: '${meters.toInt()}m',
      );
    }

    // Wybrany pieszy testowy (np. 35m)
    final double pedX = xForMeters(selectedPedestrianMeters);
    canvas.drawLine(
      Offset(pedX, roadTop - 10),
      Offset(pedX, roadTop + roadHeight + 12),
      Paint()
        ..color = colors.primary
        ..strokeWidth = 2,
    );
    _drawLabel(
      canvas,
      'Pieszy ${selectedPedestrianMeters.toInt()} m',
      Offset(pedX, roadTop + roadHeight + 16),
      colors.primary,
      bold: true,
    );

    // Odcinek żółty: droga reakcji (animowana)
    final double animMeters =
        result.totalStoppingDistanceMeters * animationProgress.clamp(0.0, 1.0);
    final double reactionShownMeters =
        math.min(animMeters, result.reactionDistanceMeters);
    final double brakingShownMeters = math.max(
      0.0,
      animMeters - result.reactionDistanceMeters,
    );

    final double startX = xForMeters(0);
    final double reactionEndX = xForMeters(reactionShownMeters);
    final double totalEndX = xForMeters(reactionShownMeters + brakingShownMeters);

    if (reactionEndX > startX) {
      canvas.drawRect(
        Rect.fromLTWH(
          startX,
          roadTop + 14,
          reactionEndX - startX,
          roadHeight - 28,
        ),
        Paint()..color = colors.warning.withValues(alpha: 0.85),
      );
    }

    if (totalEndX > reactionEndX) {
      canvas.drawRect(
        Rect.fromLTWH(
          reactionEndX,
          roadTop + 14,
          totalEndX - reactionEndX,
          roadHeight - 28,
        ),
        Paint()..color = colors.error.withValues(alpha: 0.88),
      );
    }

    // Sylwetka pojazdu na końcu animacji
    final double carX = totalEndX.clamp(leftPad + 14, leftPad + trackWidth - 14);
    final RRect carRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(carX, roadTop + roadHeight / 2),
        width: 28,
        height: 16,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(carRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      carRect,
      Paint()
        ..color = colors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Podziałka osi w metrach (0 m .. maxAxisMeters)
    const double axisY = roadTop + roadHeight + 42;
    canvas.drawLine(
      const Offset(leftPad, axisY),
      Offset(leftPad + trackWidth, axisY),
      Paint()
        ..color = colors.border
        ..strokeWidth = 1.5,
    );

    for (double m = 0; m <= maxAxisMeters; m += 20) {
      final double tx = xForMeters(m);
      canvas.drawLine(
        Offset(tx, axisY - 4),
        Offset(tx, axisY + 4),
        Paint()
          ..color = colors.textSecondary
          ..strokeWidth = 1.2,
      );
      _drawLabel(
        canvas,
        '${m.toInt()} m',
        Offset(tx, axisY + 8),
        colors.textSecondary,
      );
    }
  }

  void _drawPedestrianSilhouette({
    required Canvas canvas,
    required double x,
    required double topY,
    required Color color,
    required String label,
  }) {
    final Paint paint = Paint()..color = color;
    // Głowa
    canvas.drawCircle(Offset(x, topY + 6), 4.5, paint);
    // Tułów
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, topY + 18), width: 7, height: 13),
        const Radius.circular(3),
      ),
      paint,
    );
    // Nogi
    canvas.drawLine(
      Offset(x - 2, topY + 24),
      Offset(x - 4, topY + 34),
      paint..strokeWidth = 2.2,
    );
    canvas.drawLine(
      Offset(x + 2, topY + 24),
      Offset(x + 4, topY + 34),
      paint..strokeWidth = 2.2,
    );
    _drawLabel(canvas, label, Offset(x, topY - 16), color, bold: true);
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset centerTop,
    Color color, {
    bool bold = false,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(centerTop.dx - tp.width / 2, centerTop.dy),
    );
  }

  @override
  bool shouldRepaint(covariant _BrakingTrackPainter oldDelegate) {
    return oldDelegate.result.totalStoppingDistanceMeters !=
            result.totalStoppingDistanceMeters ||
        oldDelegate.result.reactionDistanceMeters !=
            result.reactionDistanceMeters ||
        oldDelegate.selectedPedestrianMeters != selectedPedestrianMeters ||
        oldDelegate.animationProgress != animationProgress ||
        oldDelegate.surface != surface ||
        oldDelegate.maxAxisMeters != maxAxisMeters;
  }
}
