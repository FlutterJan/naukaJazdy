import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';

/// Wynik kalkulacji mandatu, punktów karnych i sankcji za przekroczenie prędkości (stan prawny 2026).
@immutable
class SpeedPenaltyCalculation {
  final int excessKmh;
  final String rangeLabel;
  final int baseFinePln;
  final int recidivismFinePln;
  final bool recidivismApplies;
  final int penaltyPoints;
  final bool inBuiltUpArea;
  final bool losesLicenseFor3Months;

  const SpeedPenaltyCalculation({
    required this.excessKmh,
    required this.rangeLabel,
    required this.baseFinePln,
    required this.recidivismFinePln,
    required this.recidivismApplies,
    required this.penaltyPoints,
    required this.inBuiltUpArea,
    required this.losesLicenseFor3Months,
  });

  /// Zwraca aktualną kwotę mandatu przy uwzględnieniu przełącznika recydywy.
  int effectiveFine({required bool isRecidivismActive}) {
    if (isRecidivismActive && recidivismApplies) {
      return recidivismFinePln;
    }
    return baseFinePln;
  }
}

/// Oblicza mandat, stawkę w recydywie (2x od progu >30 km/h), punkty karne (1..15)
/// oraz zatrzymanie prawa jazdy na 3 miesiące wg polskiego taryfikatora 2026.
SpeedPenaltyCalculation calculateSpeedPenalty2026({
  required int excessKmh,
  required bool inBuiltUpArea,
}) {
  final int clamped = excessKmh.clamp(1, 75);
  final bool losesLicense = inBuiltUpArea && clamped > 50;

  if (clamped <= 10) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: 'do 10 km/h',
      baseFinePln: 50,
      recidivismFinePln: 50,
      recidivismApplies: false,
      penaltyPoints: 1,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  if (clamped <= 15) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: '11–15 km/h',
      baseFinePln: 100,
      recidivismFinePln: 100,
      recidivismApplies: false,
      penaltyPoints: 2,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  if (clamped <= 20) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: '16–20 km/h',
      baseFinePln: 200,
      recidivismFinePln: 200,
      recidivismApplies: false,
      penaltyPoints: 3,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  if (clamped <= 25) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: '21–25 km/h',
      baseFinePln: 300,
      recidivismFinePln: 300,
      recidivismApplies: false,
      penaltyPoints: 5,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  if (clamped <= 30) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: '26–30 km/h',
      baseFinePln: 400,
      recidivismFinePln: 400,
      recidivismApplies: false,
      penaltyPoints: 7,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  if (clamped <= 40) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: '31–40 km/h',
      baseFinePln: 800,
      recidivismFinePln: 1600,
      recidivismApplies: true,
      penaltyPoints: 9,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  if (clamped <= 50) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: '41–50 km/h',
      baseFinePln: 1000,
      recidivismFinePln: 2000,
      recidivismApplies: true,
      penaltyPoints: 11,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  if (clamped <= 60) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: '51–60 km/h',
      baseFinePln: 1500,
      recidivismFinePln: 3000,
      recidivismApplies: true,
      penaltyPoints: 13,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  if (clamped <= 70) {
    return SpeedPenaltyCalculation(
      excessKmh: clamped,
      rangeLabel: '61–70 km/h',
      baseFinePln: 2000,
      recidivismFinePln: 4000,
      recidivismApplies: true,
      penaltyPoints: 14,
      inBuiltUpArea: inBuiltUpArea,
      losesLicenseFor3Months: losesLicense,
    );
  }
  return SpeedPenaltyCalculation(
    excessKmh: clamped,
    rangeLabel: 'powyżej 70 km/h',
    baseFinePln: 2500,
    recidivismFinePln: 5000,
    recidivismApplies: true,
    penaltyPoints: 15,
    inBuiltUpArea: inBuiltUpArea,
    losesLicenseFor3Months: losesLicense,
  );
}

/// Pozycja wykroczenia w interaktywnym koszyku konta punktowego kierowcy.
@immutable
class OffenseBasketItem {
  final String id;
  final String titlePl;
  final String legalBasisPl;
  final int points;
  final int baseFinePln;
  final int? recidivismFinePln;
  final IconData icon;

  const OffenseBasketItem({
    required this.id,
    required this.titlePl,
    required this.legalBasisPl,
    required this.points,
    required this.baseFinePln,
    this.recidivismFinePln,
    required this.icon,
  });

  int effectiveFine(bool isRecidivismActive) {
    if (isRecidivismActive && recidivismFinePln != null) {
      return recidivismFinePln!;
    }
    return baseFinePln;
  }
}

/// Katalog wykroczeń do symulatora konta punktowego 2026.
const List<OffenseBasketItem> kSimulatorOffenseCatalog2026 = <OffenseBasketItem>[
  OffenseBasketItem(
    id: 'overtaking_crosswalk',
    titlePl: 'Wyprzedzanie na przejściu dla pieszych',
    legalBasisPl: 'Art. 26 ust. 3 pkt 1 PoRD • Podwójny mandat w recydywie',
    points: 15,
    baseFinePln: 1500,
    recidivismFinePln: 3000,
    icon: Icons.directions_walk_rounded,
  ),
  OffenseBasketItem(
    id: 'phone_in_hand',
    titlePl: 'Rozmowa przez telefon trzymany w ręku podczas jazdy',
    legalBasisPl: 'Art. 45 ust. 2 pkt 1 PoRD',
    points: 12,
    baseFinePln: 500,
    icon: Icons.phone_android_rounded,
  ),
  OffenseBasketItem(
    id: 'pedestrian_yield',
    titlePl: 'Nieustąpienie pierwszeństwa pieszemu na przejściu',
    legalBasisPl: 'Art. 26 ust. 1 PoRD • Podwójny mandat w recydywie',
    points: 15,
    baseFinePln: 1500,
    recidivismFinePln: 3000,
    icon: Icons.transfer_within_a_station_rounded,
  ),
  OffenseBasketItem(
    id: 'red_light',
    titlePl: 'Przejazd na czerwonym świetle (sygnalizator S-1)',
    legalBasisPl: '§ 95 Rozp. w sprawie znaków i sygnałów drogowych',
    points: 15,
    baseFinePln: 500,
    icon: Icons.traffic_rounded,
  ),
  OffenseBasketItem(
    id: 'railway_crossing',
    titlePl: 'Wjazd na przejazd kolejowy na czerwonym świetle',
    legalBasisPl: 'Art. 28 ust. 3 PoRD • Podwójny mandat w recydywie',
    points: 15,
    baseFinePln: 2000,
    recidivismFinePln: 4000,
    icon: Icons.train_rounded,
  ),
  OffenseBasketItem(
    id: 'speed_31_40',
    titlePl: 'Przekroczenie prędkości o 31–40 km/h',
    legalBasisPl: 'Art. 20 PoRD • Podwójny mandat w recydywie',
    points: 9,
    baseFinePln: 800,
    recidivismFinePln: 1600,
    icon: Icons.speed_rounded,
  ),
  OffenseBasketItem(
    id: 'highway_distance',
    titlePl: 'Niezachowanie bezpiecznego odstępu na S / Autostradzie',
    legalBasisPl: 'Art. 19 ust. 3a PoRD (połowa prędkości w metrach)',
    points: 5,
    baseFinePln: 400,
    icon: Icons.social_distance_rounded,
  ),
  OffenseBasketItem(
    id: 'lights_night',
    titlePl: 'Jazda bez wymaganych świateł od zmierzchu do świtu',
    legalBasisPl: 'Art. 51 ust. 1 PoRD',
    points: 6,
    baseFinePln: 300,
    icon: Icons.highlight_rounded,
  ),
];

/// Interaktywny Symulator Punktów Karnych, Mandatów i Recydywy Drogowej 2026.
class OskPenaltyRecidivismSimulatorScreen extends ConsumerStatefulWidget {
  const OskPenaltyRecidivismSimulatorScreen({super.key});

  @override
  ConsumerState<OskPenaltyRecidivismSimulatorScreen> createState() =>
      _OskPenaltyRecidivismSimulatorScreenState();
}

class _OskPenaltyRecidivismSimulatorScreenState
    extends ConsumerState<OskPenaltyRecidivismSimulatorScreen> {
  int _excessKmh = 35;
  bool _inBuiltUpArea = true;
  bool _isRecidivism = false;
  bool _isYoungDriver = true;
  final Set<String> _selectedOffenseIds = <String>{};

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/cheatsheet');
    }
  }

  void _stepSpeed(int delta) {
    setState(() {
      _excessKmh = (_excessKmh + delta).clamp(1, 75);
    });
  }

  void _toggleOffense(String id) {
    HapticService.selectionClick();
    setState(() {
      if (_selectedOffenseIds.contains(id)) {
        _selectedOffenseIds.remove(id);
      } else {
        _selectedOffenseIds.add(id);
      }
    });
  }

  void _clearBasket() {
    HapticService.lightImpact();
    setState(() {
      _selectedOffenseIds.clear();
    });
  }

  String _formatPln(int amount) {
    final String raw = amount.toString();
    if (raw.length <= 3) return '$raw zł';
    final int split = raw.length - 3;
    return '${raw.substring(0, split)} ${raw.substring(split)} zł';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    final SpeedPenaltyCalculation calc = calculateSpeedPenalty2026(
      excessKmh: _excessKmh,
      inBuiltUpArea: _inBuiltUpArea,
    );

    final List<OffenseBasketItem> selectedOffenses = kSimulatorOffenseCatalog2026
        .where((item) => _selectedOffenseIds.contains(item.id))
        .toList(growable: false);
    final int basketPoints = selectedOffenses.fold<int>(
      0,
      (sum, item) => sum + item.points,
    );
    final int basketFinePln = selectedOffenses.fold<int>(
      0,
      (sum, item) => sum + item.effectiveFine(_isRecidivism),
    );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _stepSpeed(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _stepSpeed(1),
        const SingleActivator(LogicalKeyboardKey.keyR): () {
          HapticService.selectionClick();
          setState(() => _isRecidivism = !_isRecidivism);
        },
      },
      child: FocusTraversalGroup(
        child: Scaffold(
          backgroundColor: colors.background,
          appBar: AppHeader(
            title: 'Symulator Mandatów i Recydywy 2026',
            subtitle: 'Punkty karne, stawki 2x i limit młodego kierowcy',
            onBackPressed: _handleBack,
            actions: [
              IconButton(
                key: const Key('penalty_sim_reset_btn'),
                tooltip: 'Resetuj symulator',
                onPressed: () {
                  HapticService.lightImpact();
                  setState(() {
                    _excessKmh = 35;
                    _inBuiltUpArea = true;
                    _isRecidivism = false;
                    _isYoungDriver = true;
                    _selectedOffenseIds.clear();
                  });
                },
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool isDesktop = constraints.maxWidth >= 1024;

                final Widget speedCard = _SpeedPenaltyCalculatorCard(
                  excessKmh: _excessKmh,
                  inBuiltUpArea: _inBuiltUpArea,
                  isRecidivism: _isRecidivism,
                  calculation: calc,
                  animDuration: animDuration,
                  formatPln: _formatPln,
                  onExcessChanged: (val) =>
                      setState(() => _excessKmh = val.round().clamp(1, 75)),
                  onBuiltUpChanged: (builtUp) {
                    HapticService.selectionClick();
                    setState(() => _inBuiltUpArea = builtUp);
                  },
                  onRecidivismChanged: (rec) {
                    HapticService.selectionClick();
                    setState(() => _isRecidivism = rec);
                  },
                );

                final Widget basketCard = _YoungDriverPointAccountCard(
                  isYoungDriver: _isYoungDriver,
                  isRecidivism: _isRecidivism,
                  selectedOffenseIds: _selectedOffenseIds,
                  totalPoints: basketPoints,
                  totalFinePln: basketFinePln,
                  animDuration: animDuration,
                  formatPln: _formatPln,
                  onDriverTypeChanged: (young) {
                    HapticService.selectionClick();
                    setState(() => _isYoungDriver = young);
                  },
                  onToggleOffense: _toggleOffense,
                  onClearBasket: _clearBasket,
                );

                if (isDesktop) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1280),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 11, child: speedCard),
                            const SizedBox(width: 20),
                            Expanded(flex: 12, child: basketCard),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      speedCard,
                      const SizedBox(height: 16),
                      basketCard,
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeedPenaltyCalculatorCard extends StatelessWidget {
  final int excessKmh;
  final bool inBuiltUpArea;
  final bool isRecidivism;
  final SpeedPenaltyCalculation calculation;
  final Duration animDuration;
  final String Function(int) formatPln;
  final ValueChanged<double> onExcessChanged;
  final ValueChanged<bool> onBuiltUpChanged;
  final ValueChanged<bool> onRecidivismChanged;

  const _SpeedPenaltyCalculatorCard({
    required this.excessKmh,
    required this.inBuiltUpArea,
    required this.isRecidivism,
    required this.calculation,
    required this.animDuration,
    required this.formatPln,
    required this.onExcessChanged,
    required this.onBuiltUpChanged,
    required this.onRecidivismChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int displayedFine =
        calculation.effectiveFine(isRecidivismActive: isRecidivism);
    final bool showRecidivismDoubled =
        isRecidivism && calculation.recidivismApplies;

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.speed_rounded,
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
                      '1. Kalkulator Przekroczenia Prędkości',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Ustaw przekroczenie (+1..+75 km/h) i strefę drogi',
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

          // Przełącznik Obszar zabudowany (D-42) vs Poza obszarem zabudowanym
          Semantics(
            label: 'Wybór obszaru drogi',
            child: Row(
              children: [
                Expanded(
                  child: _ZoneToggleChip(
                    key: const Key('penalty_sim_zone_builtup'),
                    selected: inBuiltUpArea,
                    icon: Icons.location_city_rounded,
                    title: 'Obszar zabudowany (D-42)',
                    subtitle: 'Limit bazowy 50 km/h',
                    onTap: () => onBuiltUpChanged(true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ZoneToggleChip(
                    key: const Key('penalty_sim_zone_outside'),
                    selected: !inBuiltUpArea,
                    icon: Icons.add_road_rounded,
                    title: 'Poza obszarem zabudowanym',
                    subtitle: 'Droga poza D-42 / D-43',
                    onTap: () => onBuiltUpChanged(false),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Suwak prędkości
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Przekroczenie prędkości:',
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: calculation.losesLicenseFor3Months
                            ? colors.error
                            : (calculation.recidivismApplies
                                ? AppColors.warning
                                : colors.primary),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '+$excessKmh km/h',
                        key: const Key('penalty_sim_excess_value'),
                        style: AppTypography.titleSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: calculation.losesLicenseFor3Months
                        ? colors.error
                        : colors.primary,
                    thumbColor: calculation.losesLicenseFor3Months
                        ? colors.error
                        : colors.primary,
                  ),
                  child: Slider(
                    key: const Key('penalty_sim_speed_slider'),
                    value: excessKmh.toDouble(),
                    min: 1,
                    max: 75,
                    divisions: 74,
                    label: '+$excessKmh km/h',
                    onChanged: onExcessChanged,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [10, 25, 35, 45, 55, 65, 75].map((int preset) {
                    final bool active = excessKmh == preset;
                    return ChoiceChip(
                      key: Key('penalty_sim_preset_$preset'),
                      label: Text('+$preset'),
                      selected: active,
                      showCheckmark: false,
                      onSelected: (_) {
                        HapticService.selectionClick();
                        onExcessChanged(preset.toDouble());
                      },
                      selectedColor: colors.primary,
                      backgroundColor: colors.card,
                      labelStyle: AppTypography.labelSmall.copyWith(
                        color: active ? Colors.white : colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  }).toList(growable: false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Przełącznik Warunki Recydywy
          InkWell(
            key: const Key('penalty_sim_recidivism_toggle'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => onRecidivismChanged(!isRecidivism),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isRecidivism
                    ? colors.errorSurface
                    : colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isRecidivism
                      ? colors.error.withValues(alpha: 0.45)
                      : colors.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.repeat_rounded,
                    color: isRecidivism ? colors.error : colors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Warunki Recydywy (ponowne wykroczenie w ciągu 2 lat)',
                          style: AppTypography.labelLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          calculation.recidivismApplies
                              ? 'Próg >30 km/h: mandat zostaje podwojony (2x)!'
                              : 'Recydywa 2x obowiązuje od progu >30 km/h.',
                          style: AppTypography.bodySmall.copyWith(
                            color: showRecidivismDoubled
                                ? colors.error
                                : colors.textSecondary,
                            fontWeight: showRecidivismDoubled
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    key: const Key('penalty_sim_recidivism_switch'),
                    value: isRecidivism,
                    onChanged: onRecidivismChanged,
                    activeTrackColor: colors.error,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Kafelki wyników: Mandat + Punkty karne
          Row(
            children: [
              Expanded(
                child: AnimatedContainer(
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: showRecidivismDoubled
                        ? colors.errorSurface
                        : colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: showRecidivismDoubled
                          ? colors.error.withValues(alpha: 0.45)
                          : colors.border,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showRecidivismDoubled
                            ? 'Mandat (Recydywa 2x)'
                            : 'Mandat podstawowy',
                        style: AppTypography.labelMedium.copyWith(
                          color: showRecidivismDoubled
                              ? colors.error
                              : colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatPln(displayedFine),
                        key: const Key('penalty_sim_fine_result'),
                        style: AppTypography.headlineLarge.copyWith(
                          color: showRecidivismDoubled
                              ? colors.error
                              : colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        calculation.recidivismApplies
                            ? 'Podstawowy: ${formatPln(calculation.baseFinePln)} • Recydywa: ${formatPln(calculation.recidivismFinePln)}'
                            : 'Próg: ${calculation.rangeLabel} (bez recydywy)',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: calculation.penaltyPoints >= 9
                        ? colors.warningSurface
                        : colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: calculation.penaltyPoints >= 9
                          ? AppColors.warning.withValues(alpha: 0.45)
                          : colors.border,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Punkty karne',
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${calculation.penaltyPoints} pkt',
                        key: const Key('penalty_sim_points_result'),
                        style: AppTypography.headlineLarge.copyWith(
                          color: calculation.penaltyPoints >= 13
                              ? colors.error
                              : colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Próg: ${calculation.rangeLabel}',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Czerwony Alert Utraty Prawa Jazdy na 3 miesiące (>50 km/h w obszarze zabudowanym)
          AnimatedSwitcher(
            duration: animDuration,
            child: calculation.losesLicenseFor3Months
                ? Container(
                    key: const Key('penalty_sim_license_loss_alert'),
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.error,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.gpp_bad_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'UTRATA PRAWA JAZDY NA 3 MIESIĄCE!',
                                style: AppTypography.titleSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Przekroczenie prędkości o +$excessKmh km/h (>50 km/h) w obszarze zabudowanym (D-42) skutkuje natychmiastowym zatrzymaniem prawa jazdy na 3 miesiące (art. 135 PoRD).',
                                style: AppTypography.bodySmall.copyWith(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : (!inBuiltUpArea && excessKmh > 50)
                    ? Container(
                        key: const Key('penalty_sim_outside_50_note'),
                        margin: const EdgeInsets.only(top: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.warningSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.warning,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Uwaga 2026: Poza obszarem zabudowanym na drodze jednojezdniowej dwukierunkowej przekroczenie >50 km/h również grozi zatrzymaniem prawa jazdy na 3 miesiące.',
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textPrimary,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _ZoneToggleChip extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ZoneToggleChip({
    super.key,
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: selected
          ? colors.primary.withValues(alpha: 0.12)
          : colors.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? colors.primary : colors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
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

class _YoungDriverPointAccountCard extends StatelessWidget {
  final bool isYoungDriver;
  final bool isRecidivism;
  final Set<String> selectedOffenseIds;
  final int totalPoints;
  final int totalFinePln;
  final Duration animDuration;
  final String Function(int) formatPln;
  final ValueChanged<bool> onDriverTypeChanged;
  final ValueChanged<String> onToggleOffense;
  final VoidCallback onClearBasket;

  const _YoungDriverPointAccountCard({
    required this.isYoungDriver,
    required this.isRecidivism,
    required this.selectedOffenseIds,
    required this.totalPoints,
    required this.totalFinePln,
    required this.animDuration,
    required this.formatPln,
    required this.onDriverTypeChanged,
    required this.onToggleOffense,
    required this.onClearBasket,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int limit = isYoungDriver ? 20 : 24;
    final bool limitExceeded = totalPoints > limit;
    final double ratio = (totalPoints / limit).clamp(0.0, 1.0);

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.errorSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: colors.error,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '2. Symulator Konta Punktowego Kierowcy',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Limit 20 pkt w 1. roku (Młody kierowca) vs 24 pkt',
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

          // Przełącznik Młody kierowca (20 pkt) vs Doświadczony (24 pkt)
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  key: const Key('penalty_sim_driver_young'),
                  label: const Text('Młody kierowca (1. rok • 20 pkt)'),
                  selected: isYoungDriver,
                  showCheckmark: false,
                  onSelected: (_) => onDriverTypeChanged(true),
                  selectedColor: colors.primary,
                  backgroundColor: colors.surfaceElevated,
                  labelStyle: AppTypography.labelSmall.copyWith(
                    color: isYoungDriver ? Colors.white : colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  key: const Key('penalty_sim_driver_experienced'),
                  label: const Text('Doświadczony (24 pkt)'),
                  selected: !isYoungDriver,
                  showCheckmark: false,
                  onSelected: (_) => onDriverTypeChanged(false),
                  selectedColor: colors.primary,
                  backgroundColor: colors.surfaceElevated,
                  labelStyle: AppTypography.labelSmall.copyWith(
                    color: !isYoungDriver ? Colors.white : colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Pasek stanu konta punktowego
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: limitExceeded ? colors.errorSurface : colors.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: limitExceeded
                    ? colors.error.withValues(alpha: 0.5)
                    : colors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Suma punktów w koszyku:',
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        Text(
                          '$totalPoints / $limit pkt',
                          key: const Key('penalty_sim_basket_points'),
                          style: AppTypography.headlineMedium.copyWith(
                            color: limitExceeded
                                ? colors.error
                                : colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Łączne mandaty:',
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        Text(
                          formatPln(totalFinePln),
                          key: const Key('penalty_sim_basket_fine'),
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: ratio),
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 10,
                        backgroundColor: colors.border,
                        color: limitExceeded
                            ? colors.error
                            : (totalPoints >= limit - 4
                                ? AppColors.warning
                                : colors.success),
                      );
                    },
                  ),
                ),
                if (selectedOffenseIds.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('penalty_sim_clear_basket_btn'),
                      onPressed: onClearBasket,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Wyczyść koszyk wykroczeń'),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Alert przekroczenia limitu (Młody kierowca > 20 pkt lub Doświadczony > 24 pkt)
          AnimatedSwitcher(
            duration: animDuration,
            child: limitExceeded
                ? Container(
                    key: const Key('penalty_sim_revocation_alert'),
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.error,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isYoungDriver
                                    ? 'CAŁKOWITE COFNIĘCIE UPRAWNIEŃ ($totalPoints pkt > 20 pkt)!'
                                    : 'PRZEKROCZONO LIMIT 24 PUNKTÓW ($totalPoints pkt > 24 pkt)!',
                                style: AppTypography.titleSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isYoungDriver
                                    ? 'Przekroczenie limitu 20 pkt w 1. roku od uzyskania prawa jazdy oznacza całkowite cofnięcie uprawnień i konieczność ponownego zdawania egzaminu w WORD od zera (teoria + praktyka)! Młody kierowca nie może redukować punktów kursem w WORD.'
                                    : 'Przekroczenie 24 pkt skutkuje skierowaniem na kontrolne sprawdzenie kwalifikacji (egzamin w WORD) oraz badanie psychologiczne.',
                                style: AppTypography.bodySmall.copyWith(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 14),

          Text(
            'Kliknij wykroczenia, aby dodać je do koszyka (np. 2 wykroczenia tego samego dnia):',
            style: AppTypography.labelMedium.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),

          for (int i = 0; i < kSimulatorOffenseCatalog2026.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _OffenseBasketTile(
              item: kSimulatorOffenseCatalog2026[i],
              selected:
                  selectedOffenseIds.contains(kSimulatorOffenseCatalog2026[i].id),
              isRecidivism: isRecidivism,
              formatPln: formatPln,
              onTap: () => onToggleOffense(kSimulatorOffenseCatalog2026[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _OffenseBasketTile extends StatelessWidget {
  final OffenseBasketItem item;
  final bool selected;
  final bool isRecidivism;
  final String Function(int) formatPln;
  final VoidCallback onTap;

  const _OffenseBasketTile({
    required this.item,
    required this.selected,
    required this.isRecidivism,
    required this.formatPln,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int fine = item.effectiveFine(isRecidivism);
    final bool doubled = isRecidivism && item.recidivismFinePln != null;

    return Material(
      color: selected ? colors.errorSurface : colors.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('penalty_sim_offense_${item.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.error : colors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check_circle_rounded : item.icon,
                color: selected ? colors.error : colors.primary,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.titlePl,
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      item.legalBasisPl,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.error
                          : colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '+${item.points} pkt',
                      style: AppTypography.labelSmall.copyWith(
                        color: selected ? Colors.white : colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    doubled
                        ? '${formatPln(fine)} (2x)'
                        : formatPln(fine),
                    style: AppTypography.labelSmall.copyWith(
                      color: doubled ? colors.error : colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
