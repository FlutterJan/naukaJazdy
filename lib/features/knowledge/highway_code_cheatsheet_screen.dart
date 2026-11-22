import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/compendium/presentation/osk_penalty_recidivism_simulator_screen.dart';
import 'package:nauka_jazdy/features/knowledge/models/highway_code_cheatsheet_model.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Filtr sekcji w ściądze przedegzaminacyjnej.
enum _CheatsheetSectionFilter {
  all('Wszystkie'),
  speeds('Prędkości'),
  distances('Odstępy'),
  dimensions('Wymiary i 3-2-1'),
  tariffs('Mandaty 2026');

  final String labelPl;
  const _CheatsheetSectionFilter(this.labelPl);
}

enum _TariffCategoryFilter {
  all('Wszystkie'),
  speed('Prędkość (Recydywa)'),
  offenses('Najczęstsze wykroczenia');

  final String labelPl;
  const _TariffCategoryFilter(this.labelPl);
}

/// Uporządkowana ściąga liczbowo-przepisowa przed egzaminem WORD:
/// limity prędkości wg kategorii pojazdu, kalkulator bezpiecznego odstępu,
/// wymiary/masy/badania 3-2-1 oraz aktualny Taryfikator Mandatów i Punktów Karnych 2026.
class HighwayCodeCheatsheetScreen extends StatefulWidget {
  final SpeedVehicleProfile? initialProfile;

  const HighwayCodeCheatsheetScreen({
    super.key,
    this.initialProfile,
  });

  @override
  State<HighwayCodeCheatsheetScreen> createState() =>
      _HighwayCodeCheatsheetScreenState();
}

class _HighwayCodeCheatsheetScreenState
    extends State<HighwayCodeCheatsheetScreen> {
  _CheatsheetSectionFilter _sectionFilter = _CheatsheetSectionFilter.all;
  late SpeedVehicleProfile _selectedProfile;
  int _calculatorSpeedKmh = 120;
  _TariffCategoryFilter _tariffFilter = _TariffCategoryFilter.all;
  bool _didInitProfileFromSettings = false;

  @override
  void initState() {
    super.initState();
    _selectedProfile =
        widget.initialProfile ?? SpeedVehicleProfile.passengerCarB;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitProfileFromSettings && widget.initialProfile == null) {
      _didInitProfileFromSettings = true;
      try {
        final settings =
            ProviderScope.containerOf(context, listen: false).read(appSettingsProvider);
        T.syncFromLanguage(settings.language);
        _selectedProfile = switch (settings.licenseCategory) {
          LicenseCategory.c => SpeedVehicleProfile.truckC,
          LicenseCategory.d => SpeedVehicleProfile.busD,
          _ => SpeedVehicleProfile.passengerCarB,
        };
      } catch (_) {}
    }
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

  bool _showSection(_CheatsheetSectionFilter section) {
    return _sectionFilter == _CheatsheetSectionFilter.all ||
        _sectionFilter == section;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: AppBackButton(onPressed: _handleBack),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              T.t('Ściąga WORD: Liczby i Przepisy'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              T.t('Prędkości • Odstępy • Wymiary • Mandaty 2026'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: Column(
            children: [
              // Pasek filtrów sekcji
              SizedBox(
                height: 46,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: uiWidth * 0.042,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      for (int i = 0;
                          i < _CheatsheetSectionFilter.values.length;
                          i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Builder(
                          builder: (context) {
                            final f = _CheatsheetSectionFilter.values[i];
                            final bool selected = _sectionFilter == f;
                            return ChoiceChip(
                              key: Key('cheatsheet_section_${f.name}'),
                              selected: selected,
                              onSelected: (_) {
                                HapticService.selectionClick();
                                setState(() => _sectionFilter = f);
                              },
                              label: Text(T.t(f.labelPl)),
                              showCheckmark: false,
                              selectedColor: colors.primary,
                              backgroundColor: colors.card,
                              side: BorderSide(
                                color: selected
                                    ? colors.primary
                                    : colors.border,
                              ),
                              labelStyle: AppTypography.labelMedium.copyWith(
                                color: selected
                                    ? Colors.white
                                    : colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    uiWidth * 0.042,
                    8,
                    uiWidth * 0.042,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_showSection(_CheatsheetSectionFilter.speeds)) ...[
                        _SpeedLimitsSection(
                          key: const Key('speed_limits_section'),
                          selectedProfile: _selectedProfile,
                          onProfileChanged: (profile) {
                            HapticService.selectionClick();
                            setState(() => _selectedProfile = profile);
                          },
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (_showSection(_CheatsheetSectionFilter.distances)) ...[
                        _FollowingDistanceCalculatorSection(
                          speedKmh: _calculatorSpeedKmh,
                          onSpeedChanged: (next) {
                            setState(() => _calculatorSpeedKmh = next);
                          },
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (_showSection(_CheatsheetSectionFilter.dimensions)) ...[
                        const _DimensionsAndDatesSection(),
                        const SizedBox(height: 18),
                      ],
                      if (_showSection(_CheatsheetSectionFilter.tariffs)) ...[
                        _Tariff2026Section(
                          filter: _tariffFilter,
                          onFilterChanged: (next) {
                            HapticService.selectionClick();
                            setState(() => _tariffFilter = next);
                          },
                        ),
                      ],
                    ],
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

class _SectionHeaderRow extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;

  const _SectionHeaderRow({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: accent, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpeedLimitsSection extends StatelessWidget {
  final SpeedVehicleProfile selectedProfile;
  final ValueChanged<SpeedVehicleProfile> onProfileChanged;

  const _SpeedLimitsSection({
    super.key,
    required this.selectedProfile,
    required this.onProfileChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final entries = speedLimitsForProfile(selectedProfile);

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeaderRow(
            icon: Icons.speed_rounded,
            accent: colors.primary,
            title: T.t('Limity prędkości w Polsce'),
            subtitle: T.t('Wybierz typ pojazdu (Art. 20 PoRD)'),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final profile in SpeedVehicleProfile.values)
                ChoiceChip(
                  key: Key('speed_profile_${profile.name}'),
                  selected: selectedProfile == profile,
                  onSelected: (_) => onProfileChanged(profile),
                  avatar: Icon(
                    profile.icon,
                    size: 16,
                    color: selectedProfile == profile
                        ? Colors.white
                        : colors.primary,
                  ),
                  label: Text(T.t(profile.labelPl)),
                  showCheckmark: false,
                  selectedColor: colors.primary,
                  backgroundColor: colors.surfaceElevated,
                  side: BorderSide(
                    color: selectedProfile == profile
                        ? colors.primary
                        : colors.border,
                  ),
                  labelStyle: AppTypography.labelSmall.copyWith(
                    color: selectedProfile == profile
                        ? Colors.white
                        : colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.primary.withValues(alpha: 0.22),
              ),
            ),
            child: Text(
              T.t(selectedProfile.legalNotePl),
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < entries.length; i++) ...[
            if (i > 0) Divider(height: 14, color: colors.border),
            _SpeedLimitRow(entry: entries[i]),
          ],
        ],
      ),
    );
  }
}

class _SpeedLimitRow extends StatelessWidget {
  final RoadSpeedLimitEntry entry;

  const _SpeedLimitRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color pillBg = entry.speedLimitKmh >= 120
        ? colors.successSurface
        : (entry.isWarningTrap
            ? colors.warningSurface
            : colors.surfaceElevated);
    final Color pillFg = entry.speedLimitKmh >= 120
        ? colors.success
        : (entry.isWarningTrap ? colors.warning : colors.primary);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                T.t(entry.roadTypePl),
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                T.t(entry.roadSubtitlePl),
                style: AppTypography.labelSmall.copyWith(
                  color: entry.isWarningTrap
                      ? colors.warning
                      : colors.textSecondary,
                  fontWeight:
                      entry.isWarningTrap ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: pillFg.withValues(alpha: 0.35)),
          ),
          child: Text(
            entry.formattedLimit,
            style: AppTypography.labelLarge.copyWith(
              color: pillFg,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _FollowingDistanceCalculatorSection extends StatelessWidget {
  final int speedKmh;
  final ValueChanged<int> onSpeedChanged;

  const _FollowingDistanceCalculatorSection({
    required this.speedKmh,
    required this.onSpeedChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double minDistanceMeters =
        calculateSafeFollowingDistanceMeters(speedKmh);
    final double mPerSec = calculateMetersPerSecond(speedKmh);
    final String formattedMeters = minDistanceMeters == minDistanceMeters.round()
        ? '${minDistanceMeters.round()} m'
        : '${minDistanceMeters.toStringAsFixed(1)} m';

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeaderRow(
            icon: Icons.social_distance_rounded,
            accent: colors.secondary,
            title: T.t('Kalkulator bezpiecznego odstępu'),
            subtitle:
                T.t('Zasada połowy prędkości na A i S oraz odstępy w tunelach'),
          ),
          const SizedBox(height: 14),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            T.t('Twoja prędkość'),
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          Text(
                            '$speedKmh km/h',
                            key: const Key('distance_speed_value'),
                            style: AppTypography.headlineSmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            T.t('Minimalny odstęp (A / S)'),
                            textAlign: TextAlign.end,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          Text(
                            formattedMeters,
                            key: const Key('distance_result_meters'),
                            style: AppTypography.headlineSmall.copyWith(
                              color: colors.secondary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Slider(
                  key: const Key('distance_speed_slider'),
                  value: speedKmh.toDouble(),
                  min: 50,
                  max: 140,
                  divisions: 18,
                  label: '$speedKmh km/h',
                  activeColor: colors.secondary,
                  onChanged: (v) => onSpeedChanged(v.round()),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final preset in const [80, 100, 120, 140])
                      ActionChip(
                        key: Key('distance_preset_$preset'),
                        label: Text('$preset km/h'),
                        backgroundColor: speedKmh == preset
                            ? colors.secondary.withValues(alpha: 0.16)
                            : colors.card,
                        side: BorderSide(
                          color: speedKmh == preset
                              ? colors.secondary
                              : colors.border,
                        ),
                        onPressed: () {
                          HapticService.selectionClick();
                          onSpeedChanged(preset);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  T.tf(
                    'Przejeżdżasz {mps} m w każdą sekundę — połowa prędkości w metrach daje równe 1,8 s zapasu (wyjątek: manewr wyprzedzania).',
                    {'mps': mPerSec.toStringAsFixed(1)},
                  ),
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            T.t('Odstępy w tunelach (> 500 m poza obszarem zabudowanym):'),
            style: AppTypography.labelLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TunnelRuleTile(
                  distanceLabel: T.t('min. 50 m'),
                  vehicleRule: T.t('Pojazd <= 3,5 t DMC lub autobus'),
                  accent: colors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TunnelRuleTile(
                  distanceLabel: T.t('min. 80 m'),
                  vehicleRule: T.t('Zespół pojazdów lub > 3,5 t DMC'),
                  accent: colors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.warningSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              T.t(
                'Przy zatrzymaniu w każdym tunelu (korek/awaria): zachowaj min. 5 m od poprzedzającego pojazdu (Art. 47a).',
              ),
              style: AppTypography.labelSmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TunnelRuleTile extends StatelessWidget {
  final String distanceLabel;
  final String vehicleRule;
  final Color accent;

  const _TunnelRuleTile({
    required this.distanceLabel,
    required this.vehicleRule,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            distanceLabel,
            style: AppTypography.titleSmall.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            vehicleRule,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textPrimary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _DimensionsAndDatesSection extends StatelessWidget {
  const _DimensionsAndDatesSection();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeaderRow(
            icon: Icons.straighten_rounded,
            accent: colors.warning,
            title: T.t('Ważne wymiary, masy i terminy'),
            subtitle: T.t('Najczęściej losowane wartości liczbowe na WORD'),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < wordKeyDimensionsAndDates.length; i++) ...[
            if (i > 0) Divider(height: 16, color: colors.border),
            _MetricFactRow(fact: wordKeyDimensionsAndDates[i]),
          ],
        ],
      ),
    );
  }
}

class _MetricFactRow extends StatelessWidget {
  final CheatsheetMetricFact fact;

  const _MetricFactRow({required this.fact});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color accent = fact.isWordTrap ? colors.warning : colors.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 78),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.30)),
          ),
          alignment: Alignment.center,
          child: Text(
            T.t(fact.valueHighlight),
            textAlign: TextAlign.center,
            style: AppTypography.titleSmall.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                T.t(fact.categoryLabel).toUpperCase(),
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                T.t(fact.title),
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                T.t(fact.description),
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tariff2026Section extends StatelessWidget {
  final _TariffCategoryFilter filter;
  final ValueChanged<_TariffCategoryFilter> onFilterChanged;

  const _Tariff2026Section({
    required this.filter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final List<TrafficFineEntry> items = switch (filter) {
      _TariffCategoryFilter.speed => speedTariffEntries2026,
      _TariffCategoryFilter.offenses => keyOffenseTariffEntries2026,
      _TariffCategoryFilter.all => <TrafficFineEntry>[
          ...keyOffenseTariffEntries2026,
          ...speedTariffEntries2026,
        ],
    };

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeaderRow(
            icon: Icons.gavel_rounded,
            accent: colors.error,
            title: T.t('Taryfikator Mandatów i Punktów 2026'),
            subtitle: T.t('Stawki podstawowe, recydywa (2x) i punkty karne'),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: colors.errorSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colors.error.withValues(alpha: 0.30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T.t('Limity punktów karnych i recydywa 2026:'),
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  T.t(
                    '• Limit: 24 pkt (20 pkt w 1. roku od uzyskania prawa jazdy). Kasowanie po 12 mies. od opłacenia mandatu.\n'
                    '• Recydywa (2x mandat): powtórzenie wykroczenia w ciągu 2 lat podwaja stawkę.\n'
                    '• *Utrata prawa jazdy na 3 mies. za > +50 km/h w obszarze zabudowanym ORAZ na drogach jednojezdniowych dwukierunkowych poza nim.',
                  ),
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('cheatsheet_open_penalty_simulator_btn'),
              onPressed: () {
                HapticService.lightImpact();
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.push('/compendium/penalty-simulator');
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const OskPenaltyRecidivismSimulatorScreen(),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.calculate_rounded, size: 20),
              label: const Text(
                'Otwórz Symulator Punktów, Mandatów i Recydywy 2026',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: colors.error,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final f in _TariffCategoryFilter.values)
                ChoiceChip(
                  key: Key('tariff_filter_${f.name}'),
                  selected: filter == f,
                  onSelected: (_) => onFilterChanged(f),
                  label: Text(T.t(f.labelPl)),
                  showCheckmark: false,
                  selectedColor: colors.error,
                  backgroundColor: colors.surfaceElevated,
                  side: BorderSide(
                    color: filter == f ? colors.error : colors.border,
                  ),
                  labelStyle: AppTypography.labelSmall.copyWith(
                    color: filter == f ? Colors.white : colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 14, color: colors.border),
            _FineEntryRow(entry: items[i]),
          ],
        ],
      ),
    );
  }
}

class _FineEntryRow extends StatelessWidget {
  final TrafficFineEntry entry;

  const _FineEntryRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool high = entry.isHighSeverity;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                T.t(entry.offense),
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              if (entry.recidivismPln != '—') ...[
                const SizedBox(height: 2),
                Text(
                  T.tf(
                    'Recydywa (w 2 lata): {fine}',
                    {'fine': T.t(entry.recidivismPln)},
                  ),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              T.t(entry.finePln),
              style: AppTypography.titleSmall.copyWith(
                color: high ? colors.error : colors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: high ? colors.errorSurface : colors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                T.t(entry.penaltyPoints),
                style: AppTypography.labelSmall.copyWith(
                  color: high ? colors.error : colors.textSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
