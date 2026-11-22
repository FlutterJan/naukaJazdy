import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/practical/driving_lessons_tracker_screen.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_maneuvering_yard_simulator_screen.dart';
import 'package:nauka_jazdy/features/practical/widgets/engine_bay_interactive_diagram.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Zakładki modułu „Egzamin Praktyczny WORD”.
enum PracticalExamSection {
  yardTask1('Plac: Maska i Światła'),
  preparation('Przygotowanie'),
  maneuvers('Łuk i Górka');

  final String labelPl;
  const PracticalExamSection(this.labelPl);
}

/// Moduł „Egzamin Praktyczny WORD” wspomagający kursantów po zdaniu teorii:
/// 1) Interaktywna komora silnika 5 aut WORD + Symulator Losowania na Placu (płyn + światło)
/// 2) Checklista przygotowania do jazdy (Fotel -> Lusterka -> Pasy -> Drzwi)
/// 3) Schemat i instrukcja jazdy po łuku („Koperta”) oraz ruszania na wzniesieniu.
class PracticalExamScreen extends StatefulWidget {
  final PracticalExamSection initialSection;
  final ExamCarModel initialCar;
  @visibleForTesting
  final int? drawSeed;

  const PracticalExamScreen({
    super.key,
    this.initialSection = PracticalExamSection.yardTask1,
    this.initialCar = ExamCarModel.hyundaiI20,
    this.drawSeed,
  });

  @override
  State<PracticalExamScreen> createState() => _PracticalExamScreenState();
}

class _PracticalExamScreenState extends State<PracticalExamScreen> {
  late PracticalExamSection _activeSection;
  late ExamCarModel _selectedCar;
  late EngineBayHotspotSpec _selectedHotspot;
  WordPlacementDraw? _currentDraw;
  int _drawCounter = 0;

  final Set<int> _checkedPrepSteps = <int>{};

  @override
  void initState() {
    super.initState();
    _activeSection = widget.initialSection;
    _selectedCar = widget.initialCar;
    _selectedHotspot = hotspotsForCarModel(_selectedCar).first;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final settings =
          ProviderScope.containerOf(context, listen: false).read(appSettingsProvider);
      T.syncFromLanguage(settings.language);
    } catch (_) {}
  }

  void _selectCar(ExamCarModel nextCar) {
    if (_selectedCar == nextCar) return;
    HapticService.selectionClick();
    final matchingHotspot = hotspotsForCarModel(nextCar).firstWhere(
      (h) => h.id == _selectedHotspot.id,
      orElse: () => hotspotsForCarModel(nextCar).first,
    );
    setState(() {
      _selectedCar = nextCar;
      _selectedHotspot = matchingHotspot;
      if (_currentDraw != null) {
        final refreshedEngine = hotspotsForCarModel(nextCar).firstWhere(
          (h) => h.id == _currentDraw!.engineElement.id,
        );
        _currentDraw = WordPlacementDraw(
          car: nextCar,
          engineElement: refreshedEngine,
          lightElement: _currentDraw!.lightElement,
        );
      }
    });
  }

  void _runWordYardDraw() {
    HapticService.mediumImpact();
    final rng = widget.drawSeed != null
        ? math.Random(widget.drawSeed! + _drawCounter)
        : null;
    _drawCounter += 1;
    final draw = generateWordYardDraw(_selectedCar, random: rng);
    setState(() {
      _currentDraw = draw;
      _selectedHotspot = draw.engineElement;
    });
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
              T.t('Egzamin Praktyczny WORD'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              T.t('Plac manewrowy • Komora silnika • Łuk i Górka'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton(
              tooltip: T.t('Dziennik Moich Jazd'),
              onPressed: () {
                HapticService.lightImpact();
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.push('/knowledge/lessons');
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DrivingLessonsTrackerScreen(),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.edit_calendar_rounded),
            ),
          ),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: Column(
            children: [
              // Pasek 3 głównych sekcji egzaminu praktycznego
              Padding(
                padding: EdgeInsets.fromLTRB(
                  uiWidth * 0.042,
                  4,
                  uiWidth * 0.042,
                  8,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      for (int i = 0;
                          i < PracticalExamSection.values.length;
                          i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Builder(
                          builder: (context) {
                            final sec = PracticalExamSection.values[i];
                            final selected = _activeSection == sec;
                            return ChoiceChip(
                              key: Key('practical_tab_${sec.name}'),
                              selected: selected,
                              onSelected: (_) {
                                HapticService.selectionClick();
                                setState(() => _activeSection = sec);
                              },
                              label: Text(T.t(sec.labelPl)),
                              showCheckmark: false,
                              selectedColor: colors.primary,
                              backgroundColor: colors.card,
                              side: BorderSide(
                                color:
                                    selected ? colors.primary : colors.border,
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
                child: switch (_activeSection) {
                  PracticalExamSection.yardTask1 => _buildYardTaskTab(
                      colors: colors,
                      uiWidth: uiWidth,
                    ),
                  PracticalExamSection.preparation => _buildPreparationTab(
                      colors: colors,
                      uiWidth: uiWidth,
                    ),
                  PracticalExamSection.maneuvers => _buildManeuversTab(
                      colors: colors,
                      uiWidth: uiWidth,
                    ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildYardTaskTab({
    required AppColorExtension colors,
    required double uiWidth,
  }) {
    final hotspots = hotspotsForCarModel(_selectedCar);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        uiWidth * 0.042,
        4,
        uiWidth * 0.042,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Symulator Losowania na Placu WORD (1 element spod maski + 1 światło)
          _WordDrawSimulatorCard(
            selectedCar: _selectedCar,
            currentDraw: _currentDraw,
            onDrawPressed: _runWordYardDraw,
          ),
          const SizedBox(height: 12),

          // Baner otwierający pełny Interaktywny Symulator Placu Manewrowego WORD (Łuk 2D, Górka, 12 Błędów)
          AppCard(
            key: const Key('practical_open_yard_simulator_card'),
            onTap: () {
              HapticService.lightImpact();
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.push('/osk/yard-simulator');
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => OskManeuveringYardSimulatorScreen(
                      initialCar: _selectedCar,
                    ),
                  ),
                );
              }
            },
            padding: const EdgeInsets.all(14),
            borderColor: colors.primary.withValues(alpha: 0.4),
            backgroundColor: colors.primary.withValues(alpha: 0.06),
            child: Row(
              children: [
                Icon(Icons.turn_right_rounded, color: colors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Interaktywny Symulator Placu WORD 2D',
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Zegar 5 min • 5 kroków przygotowania • Łuk 2D z suwakiem • Górka i 12 błędów',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 16, color: colors.primary),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Wybór modelu samochodu egzaminacyjnego WORD (5 modeli)
          Text(
            T.t('Wybierz samochód egzaminacyjny:'),
            style: AppTypography.labelLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (int i = 0; i < ExamCarModel.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Builder(
                    builder: (context) {
                      final model = ExamCarModel.values[i];
                      final selected = _selectedCar == model;
                      return ChoiceChip(
                        key: Key('car_model_${model.name}'),
                        selected: selected,
                        onSelected: (_) => _selectCar(model),
                        label: Text(model.displayName),
                        showCheckmark: false,
                        selectedColor: colors.primary,
                        backgroundColor: colors.card,
                        side: BorderSide(
                          color: selected ? colors.primary : colors.border,
                        ),
                        labelStyle: AppTypography.labelMedium.copyWith(
                          color:
                              selected ? Colors.white : colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            T.t(_selectedCar.engineSubtitle),
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),

          // 3. Interaktywny schemat komory silnika z 5 Hotspotami
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: EngineBayInteractiveDiagram(
              carModel: _selectedCar,
              selectedHotspot: _selectedHotspot.id,
              onHotspotTap: (spec) {
                HapticService.selectionClick();
                setState(() => _selectedHotspot = spec);
              },
            ),
          ),
          const SizedBox(height: 12),

          // Szybka legenda 5 punktów dotykowych (Hotspots)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final spec in hotspots)
                ChoiceChip(
                  key: Key('engine_legend_${spec.id.name}'),
                  selected: _selectedHotspot.id == spec.id,
                  onSelected: (_) {
                    HapticService.selectionClick();
                    setState(() => _selectedHotspot = spec);
                  },
                  avatar: CircleAvatar(
                    radius: 10,
                    backgroundColor: spec.id.accentColor,
                    child: Text(
                      '${spec.id.number}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  label: Text(T.t(spec.id.shortTitle)),
                  showCheckmark: false,
                  selectedColor: spec.id.accentColor.withValues(alpha: 0.16),
                  backgroundColor: colors.card,
                  side: BorderSide(
                    color: _selectedHotspot.id == spec.id
                        ? spec.id.accentColor
                        : colors.border,
                  ),
                  labelStyle: AppTypography.labelSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. Karta szczegółów wskazanego punktu w komorze silnika
          _HotspotInspectionCard(
            key: const Key('hotspot_inspection_card'),
            car: _selectedCar,
            spec: _selectedHotspot,
          ),
        ],
      ),
    );
  }

  Widget _buildPreparationTab({
    required AppColorExtension colors,
    required double uiWidth,
  }) {
    final int doneCount = _checkedPrepSteps.length;
    final int total = wordCockpitPrepSteps.length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        uiWidth * 0.042,
        4,
        uiWidth * 0.042,
        32,
      ),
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
                    Icon(Icons.fact_check_rounded, color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        T.t('Kolejność przygotowania: Fotel → Lusterka → Pasy → Drzwi'),
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: doneCount == total
                            ? colors.successSurface
                            : colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$doneCount / $total',
                        style: AppTypography.labelSmall.copyWith(
                          color: doneCount == total
                              ? colors.success
                              : colors.textSecondary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  T.t('Zaznacz każdy punkt podczas ćwiczeń w „L” lub na placu przed ruszeniem na łuk.'),
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final step in wordCockpitPrepSteps) ...[
            _PrepStepCard(
              step: step,
              isChecked: _checkedPrepSteps.contains(step.order),
              onTap: () {
                HapticService.selectionClick();
                setState(() {
                  if (_checkedPrepSteps.contains(step.order)) {
                    _checkedPrepSteps.remove(step.order);
                  } else {
                    _checkedPrepSteps.add(step.order);
                  }
                });
              },
            ),
            const SizedBox(height: 10),
          ],
          if (_checkedPrepSteps.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () {
                HapticService.lightImpact();
                setState(() => _checkedPrepSteps.clear());
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(T.t('Wyczyść checklistę')),
            ),
        ],
      ),
    );
  }

  Widget _buildManeuversTab({
    required AppColorExtension colors,
    required double uiWidth,
  }) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        uiWidth * 0.042,
        4,
        uiWidth * 0.042,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Czytelny schemat graficzny łuku i górki (CustomPainter)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: const AspectRatio(
                aspectRatio: 1.75,
                child: CustomPaint(
                  painter: _ManeuverDiagramPainter(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (final spec in wordPlacManeuvers) ...[
            _ManeuverGuideCard(spec: spec),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _WordDrawSimulatorCard extends StatelessWidget {
  final ExamCarModel selectedCar;
  final WordPlacementDraw? currentDraw;
  final VoidCallback onDrawPressed;

  const _WordDrawSimulatorCard({
    required this.selectedCar,
    required this.currentDraw,
    required this.onDrawPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      padding: const EdgeInsets.all(16),
      borderColor: colors.primary.withValues(alpha: 0.35),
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
                  Icons.casino_rounded,
                  color: colors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      T.t('Symulator Losowania na Placu WORD'),
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      T.t('Komputer egzaminatora losuje 1 element pod maską + 1 światło'),
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              key: const Key('practical_draw_button'),
              onPressed: onDrawPressed,
              icon: const Icon(Icons.shuffle_rounded, size: 19),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  currentDraw == null
                      ? T.tf('Wylosuj zestaw WORD ({car})', {
                          'car': selectedCar.displayName,
                        })
                      : T.t('Losuj kolejny zestaw WORD'),
                  maxLines: 1,
                ),
              ),
            ),
          ),
          if (currentDraw != null) ...[
            const SizedBox(height: 14),
            Container(
              key: const Key('practical_draw_result'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _DrawResultTag(
                        label:
                            T.tf('1. Maska: {title}', {
                              'title': T.t(currentDraw!.engineElement.id.title),
                            }),
                        color: currentDraw!.engineElement.id.accentColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    T.t(currentDraw!.engineElement.locationHint),
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    T.t(currentDraw!.engineElement.whatToSayToExaminer),
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  Divider(height: 18, color: colors.border),
                  Row(
                    children: [
                      _DrawResultTag(
                        label: T.tf('2. Światła: {name}', {
                          'name': T.t(currentDraw!.lightElement.name),
                        }),
                        color: colors.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    T.tf('Jak włączyć: {text}', {
                      'text': T.t(currentDraw!.lightElement.howToTurnOn),
                    }),
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    T.tf('Gdzie sprawdzić: {text}', {
                      'text': T.t(currentDraw!.lightElement.whereToVerify),
                    }),
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    T.tf('Wskazówka: {text}', {
                      'text': T.t(currentDraw!.lightElement.examTip),
                    }),
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.warning,
                      fontWeight: FontWeight.w700,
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
}

class _DrawResultTag extends StatelessWidget {
  final String label;
  final Color color;

  const _DrawResultTag({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _HotspotInspectionCard extends StatelessWidget {
  final ExamCarModel car;
  final EngineBayHotspotSpec spec;

  const _HotspotInspectionCard({
    super.key,
    required this.car,
    required this.spec,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      padding: const EdgeInsets.all(16),
      borderColor: spec.id.accentColor.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: spec.id.accentColor,
                child: Text(
                  '${spec.id.number}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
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
                      T.t(spec.id.title),
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      car.displayName,
                      style: AppTypography.labelSmall.copyWith(
                        color: spec.id.accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            T.t(spec.locationHint),
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.record_voice_over_rounded,
                    size: 18, color: spec.id.accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    T.t(spec.whatToSayToExaminer),
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < spec.checkSteps.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${i + 1}. ${T.t(spec.checkSteps[i])}',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrepStepCard extends StatelessWidget {
  final CockpitPrepStep step;
  final bool isChecked;
  final VoidCallback onTap;

  const _PrepStepCard({
    required this.step,
    required this.isChecked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      backgroundColor: isChecked ? colors.successSurface : colors.card,
      borderColor: isChecked
          ? colors.success.withValues(alpha: 0.45)
          : colors.border,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isChecked
                  ? colors.success
                  : colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              isChecked ? Icons.check_rounded : step.icon,
              color: isChecked ? Colors.white : colors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T.t(step.title),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  T.t(step.actionSummary),
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textPrimary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  T.tf('Uwaga WORD: {text}', {
                    'text': T.t(step.wordTrapWarning),
                  }),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.warning,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ManeuverGuideCard extends StatelessWidget {
  final ManeuverGuideSpec spec;

  const _ManeuverGuideCard({required this.spec});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              T.t(spec.badge),
              style: AppTypography.labelSmall.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            T.t(spec.title),
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < spec.stepByStep.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${i + 1}. ${T.t(spec.stepByStep[i])}',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                  height: 1.42,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.errorSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              T.t(spec.criticalFailConditions),
              style: AppTypography.labelSmall.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w700,
                height: 1.38,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.warningSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              T.t(spec.secondAttemptRule),
              style: AppTypography.labelSmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManeuverDiagramPainter extends CustomPainter {
  const _ManeuverDiagramPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF1E293B),
    );

    // Lewa połowa: Łuk ("koperta") z liniami i pachołkami
    final Path lanePath = Path()
      ..moveTo(w * 0.06, h * 0.80)
      ..lineTo(w * 0.22, h * 0.80)
      ..quadraticBezierTo(w * 0.42, h * 0.80, w * 0.46, h * 0.20);

    canvas.drawPath(
      lanePath,
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 34
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      lanePath,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Pachołki wokół łuku
    final conePaint = Paint()..color = const Color(0xFFF97316);
    for (final pt in <Offset>[
      Offset(w * 0.05, h * 0.65),
      Offset(w * 0.16, h * 0.65),
      Offset(w * 0.30, h * 0.62),
      Offset(w * 0.37, h * 0.34),
      Offset(w * 0.54, h * 0.18),
      Offset(w * 0.52, h * 0.46),
    ]) {
      canvas.drawCircle(pt, 4.2, conePaint);
    }

    // Linia podziału
    canvas.drawLine(
      Offset(w * 0.58, h * 0.10),
      Offset(w * 0.58, h * 0.90),
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 1.5,
    );

    // Prawa połowa: Górka (wzniesienie)
    final Path hill = Path()
      ..moveTo(w * 0.63, h * 0.78)
      ..lineTo(w * 0.88, h * 0.42)
      ..lineTo(w * 0.96, h * 0.42)
      ..lineTo(w * 0.96, h * 0.78)
      ..close();
    canvas.drawPath(hill, Paint()..color = const Color(0xFF334155));
    canvas.drawLine(
      Offset(w * 0.63, h * 0.78),
      Offset(w * 0.88, h * 0.42),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.5,
    );
    // Samochód na wzniesieniu
    canvas.save();
    canvas.translate(w * 0.78, h * 0.52);
    canvas.rotate(-0.68);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-18, -10, 36, 16),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF3B82F6),
    );
    canvas.restore();

    void label(String text, Offset pos) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white70,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos);
    }

    label(T.t('ŁUK („Koperta”)'), Offset(w * 0.06, h * 0.12));
    label(T.t('GÓRKA (cofnięcie < 20 cm)'), Offset(w * 0.62, h * 0.12));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
