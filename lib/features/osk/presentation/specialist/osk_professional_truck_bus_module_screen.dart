import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';

/// Zakładki główne modułu zawodowego Kat. C / C+E / D.
enum TruckBusModuleSection {
  tachograph(
    id: 'tachograph',
    shortLabel: '1. Tachograf 561/2006',
    title: 'Czas jazdy i przerwy',
    icon: Icons.schedule_rounded,
  ),
  restPeriods(
    id: 'rest',
    shortLabel: '2. Odpoczynki',
    title: 'Odpoczynek dzienny i tygodniowy',
    icon: Icons.hotel_rounded,
  ),
  dimensions(
    id: 'dimensions',
    shortLabel: '3. Wymiary i masy',
    title: 'Gabaryty, masy i osie',
    icon: Icons.straighten_rounded,
  ),
  coupling(
    id: 'coupling',
    shortLabel: '4. Sprzęganie C+E / D',
    title: 'Sprzęganie i rozprzęganie',
    icon: Icons.link_rounded,
  ),
  cargoSecuring(
    id: 'cargo',
    shortLabel: '5. Mocowanie EN 12195',
    title: 'Mocowanie ładunków (EN 12195-1)',
    icon: Icons.inventory_2_rounded,
  ),
  brakesAndBus(
    id: 'brakes_bus',
    shortLabel: '6. Hamulce i Kat. D',
    title: 'Hamulce pneumatyczne i Kat. D',
    icon: Icons.directions_bus_filled_rounded,
  );

  final String id;
  final String shortLabel;
  final String title;
  final IconData icon;

  const TruckBusModuleSection({
    required this.id,
    required this.shortLabel,
    required this.title,
    required this.icon,
  });
}

/// Warianty przerwy w jeździe ciągłej wg Rozporządzenia (WE) nr 561/2006.
enum ContinuousBreakPattern {
  single45(
    id: 'single_45',
    label: '45 min ciągiem',
    firstBlockMin: 45,
    secondBlockMin: 0,
    isCompliant: true,
    explanation:
        'Prawidłowo: jednorazowa przerwa co najmniej 45 minut po maks. 4 h 30 min jazdy.',
  ),
  split15Then30(
    id: 'split_15_30',
    label: '15 min + 30 min',
    firstBlockMin: 15,
    secondBlockMin: 30,
    isCompliant: true,
    explanation:
        'Prawidłowo: podział przerwy jest dopuszczalny WYŁĄCZNIE w kolejności najpierw min. 15 min, a następnie min. 30 min.',
  ),
  split30Then15Invalid(
    id: 'split_30_15',
    label: '30 min + 15 min (PUŁAPKA)',
    firstBlockMin: 30,
    secondBlockMin: 15,
    isCompliant: false,
    explanation:
        'NARUSZENIE WE 561/2006! Kolejność 30 min + 15 min jest niedozwolona. Pierwsza część musi mieć min. 15 min, a druga min. 30 min!',
  ),
  none(
    id: 'none',
    label: 'Brak przerwy',
    firstBlockMin: 0,
    secondBlockMin: 0,
    isCompliant: false,
    explanation:
        'NARUSZENIE! Po 4 h 30 min (270 min) jazdy ciągłej kierowca ma obowiązek odebrać przerwę min. 45 min.',
  );

  final String id;
  final String label;
  final int firstBlockMin;
  final int secondBlockMin;
  final bool isCompliant;
  final String explanation;

  const ContinuousBreakPattern({
    required this.id,
    required this.label,
    required this.firstBlockMin,
    required this.secondBlockMin,
    required this.isCompliant,
    required this.explanation,
  });
}

/// Warianty odpoczynku dziennego wg Rozporządzenia (WE) nr 561/2006.
enum DailyRestVariant {
  regular11(
    id: 'regular_11',
    label: 'Regularny: min. 11 h',
    hours: 11,
    isReduced: false,
    summary: 'Pełny nieprzerwany odpoczynek dzienny trwający co najmniej 11 godzin.',
  ),
  split3Plus9(
    id: 'split_3_9',
    label: 'Dzielony: 3 h + 9 h = 12 h',
    hours: 12,
    isReduced: false,
    summary:
        'Odpoczynek regularny dzielony na 2 części: najpierw min. 3 godziny, potem min. 9 godzin (łącznie 12 h).',
  ),
  reduced9(
    id: 'reduced_9',
    label: 'Skrócony: min. 9 h',
    hours: 9,
    isReduced: true,
    summary:
        'Odpoczynek skrócony (min. 9 h, poniżej 11 h). Dopuszczalny maksymalnie 3 razy między dwoma tygodniowymi okresami odpoczynku.',
  );

  final String id;
  final String label;
  final int hours;
  final bool isReduced;
  final String summary;

  const DailyRestVariant({
    required this.id,
    required this.label,
    required this.hours,
    required this.isReduced,
    required this.summary,
  });
}

/// Warianty odpoczynku tygodniowego wg Rozporządzenia (WE) nr 561/2006.
enum WeeklyRestVariant {
  regular45(
    id: 'regular_45',
    label: 'Regularny: min. 45 h',
    hours: 45,
    summary:
        'Regularny tygodniowy okres odpoczynku: co najmniej 45 godzin nieprzerwanego odpoczynku.',
  ),
  reduced24(
    id: 'reduced_24',
    label: 'Skrócony: min. 24 h',
    hours: 24,
    summary:
        'Skrócony tygodniowy okres odpoczynku: min. 24 godziny. Różnicę (do 45 h) trzeba zrekompensować jednorazowo przed końcem 3. tygodnia.',
  );

  final String id;
  final String label;
  final int hours;
  final String summary;

  const WeeklyRestVariant({
    required this.id,
    required this.label,
    required this.hours,
    required this.summary,
  });
}

/// Wynik walidacji czasu pracy kierowcy wg WE 561/2006 i Pakietu Mobilności.
class TachographWe561Evaluation {
  final bool continuousDrivingOk;
  final bool breakPatternOk;
  final bool dailyExtendedOk;
  final bool week1Ok;
  final bool week2Ok;
  final bool biweeklyOk;
  final bool nightWorkOk;
  final int remainingWeek2Hours;
  final int biweeklyTotalHours;
  final List<String> violations;

  const TachographWe561Evaluation({
    required this.continuousDrivingOk,
    required this.breakPatternOk,
    required this.dailyExtendedOk,
    required this.week1Ok,
    required this.week2Ok,
    required this.biweeklyOk,
    this.nightWorkOk = true,
    required this.remainingWeek2Hours,
    required this.biweeklyTotalHours,
    required this.violations,
  });

  bool get isFullyCompliant => violations.isEmpty;
}

/// Czysty kalkulator norm czasu pracy kierowcy (Rozporządzenie WE 561/2006 + Pakiet Mobilności).
abstract final class TachographWe561Calculator {
  static const int maxContinuousDrivingMinutes = 270; // 4 h 30 min
  static const int minBreakMinutes = 45;
  static const int standardDailyDrivingHours = 9;
  static const int extendedDailyDrivingHours = 10;
  static const int maxExtendedDaysPerWeek = 2;
  static const int maxWeeklyDrivingHours = 56;
  static const int maxBiweeklyDrivingHours = 90;
  static const int maxReducedDailyRestsBetweenWeekly = 3;
  static const int maxNightShiftTotalWorkHours = 10;
  static const int multiManningWindowHours = 30;
  static const int multiManningMinRestHours = 9;
  static const int ferryMaxInterruptions = 2;
  static const int ferryMaxInterruptionMinutes = 60;

  static int remainingHoursForWeek2(int week1Hours) {
    final byBiweekly = maxBiweeklyDrivingHours - week1Hours;
    final clamped = byBiweekly.clamp(0, maxWeeklyDrivingHours);
    return clamped;
  }

  static TachographWe561Evaluation evaluate({
    required int continuousMinutes,
    required ContinuousBreakPattern breakPattern,
    required int extended10hDaysUsed,
    required int week1Hours,
    required int week2Hours,
    bool isNightWork = false,
    int totalNightShiftWorkHours = 8,
  }) {
    final violations = <String>[];

    final continuousOk = continuousMinutes <= maxContinuousDrivingMinutes;
    if (!continuousOk) {
      violations.add(
        'Przekroczono limit jazdy ciągłej 4 h 30 min (270 min) — aktualnie $continuousMinutes min.',
      );
    }

    final breakOk = breakPattern.isCompliant || continuousMinutes < maxContinuousDrivingMinutes;
    if (!breakPattern.isCompliant) {
      violations.add(breakPattern.explanation);
    }

    final extendedOk = extended10hDaysUsed <= maxExtendedDaysPerWeek;
    if (!extendedOk) {
      violations.add(
        'Wydłużenie jazdy dziennej do 10 h jest dozwolone maks. 2 razy w tygodniu (wybrano $extended10hDaysUsed).',
      );
    }

    final w1Ok = week1Hours <= maxWeeklyDrivingHours;
    if (!w1Ok) {
      violations.add(
        'Tydzień 1 ($week1Hours h) przekracza maksymalny limit tygodniowy 56 h.',
      );
    }

    final w2Ok = week2Hours <= maxWeeklyDrivingHours;
    if (!w2Ok) {
      violations.add(
        'Tydzień 2 ($week2Hours h) przekracza maksymalny limit tygodniowy 56 h.',
      );
    }

    final biweeklyTotal = week1Hours + week2Hours;
    final biweeklyOk = biweeklyTotal <= maxBiweeklyDrivingHours;
    if (!biweeklyOk) {
      violations.add(
        'Suma dwutygodniowa ($week1Hours h + $week2Hours h = $biweeklyTotal h) przekracza limit 90 h w dwóch kolejnych tygodniach!',
      );
    }

    final nightOk = !isNightWork || totalNightShiftWorkHours <= maxNightShiftTotalWorkHours;
    if (!nightOk) {
      violations.add(
        'Praca w porze nocnej: łączny czas pracy (jazda + inna praca) nie może przekroczyć 10 h w dobie (aktualnie $totalNightShiftWorkHours h)!',
      );
    }

    return TachographWe561Evaluation(
      continuousDrivingOk: continuousOk,
      breakPatternOk: breakOk,
      dailyExtendedOk: extendedOk,
      week1Ok: w1Ok,
      week2Ok: w2Ok,
      biweeklyOk: biweeklyOk,
      nightWorkOk: nightOk,
      remainingWeek2Hours: remainingHoursForWeek2(week1Hours),
      biweeklyTotalHours: biweeklyTotal,
      violations: List<String>.unmodifiable(violations),
    );
  }
}

/// Wynik obliczeń mocowania ładunku wg normy PN-EN 12195-1.
class CargoSecuringEvaluation {
  final int cargoMassKg;
  final double forwardForceDan;
  final double lateralForceDan;
  final double backwardForceDan;
  final double frictionCoeff;
  final int angleDegrees;
  final int stfDan;
  final int requiredStrapsTopOver;

  const CargoSecuringEvaluation({
    required this.cargoMassKg,
    required this.forwardForceDan,
    required this.lateralForceDan,
    required this.backwardForceDan,
    required this.frictionCoeff,
    required this.angleDegrees,
    required this.stfDan,
    required this.requiredStrapsTopOver,
  });
}

/// Kalkulator sił bezwładności i mocowania dociskowego wg normy EN 12195-1.
abstract final class CargoSecuringEn12195Calculator {
  static const double forwardAccelerationG = 0.8; // hamowanie
  static const double lateralAccelerationG = 0.5; // zakręty
  static const double backwardAccelerationG = 0.5; // przyspieszanie
  static const double frictionWithoutMat = 0.25;
  static const double frictionWithAntiSlipMat = 0.60;

  static CargoSecuringEvaluation evaluate({
    required int cargoMassKg,
    required bool useAntiSlipMat,
    required int angleDegrees,
    int stfDan = 500,
  }) {
    final weightDan = cargoMassKg.toDouble(); // 1 kgf ≈ 0,981 daN ≈ 1 daN (norma uproszczona WORD)
    final forward = weightDan * forwardAccelerationG;
    final lateral = weightDan * lateralAccelerationG;
    final backward = weightDan * backwardAccelerationG;

    final mu = useAntiSlipMat ? frictionWithAntiSlipMat : frictionWithoutMat;
    // Siła do zrównoważenia przy hamowaniu do przodu (0,8 G) z uwzględnieniem tarcia:
    // F_needed = (0,8 - mu) * Q / mu (dla mocowania dociskowego od góry z dwiema gałęziami 2 * STF * sin(alpha))
    final sinAlpha = _sinDeg(angleDegrees.clamp(30, 90));
    final netHorizontalRatio = (forwardAccelerationG - mu).clamp(0.0, forwardAccelerationG);
    final requiredNormalForce = netHorizontalRatio == 0
        ? 0.0
        : (netHorizontalRatio * weightDan) / mu;
    final singleStrapVerticalForce = (2.0 * stfDan * sinAlpha).clamp(1.0, 100000.0);
    final straps = requiredNormalForce <= 0
        ? 1
        : (requiredNormalForce / singleStrapVerticalForce).ceil().clamp(1, 30);

    return CargoSecuringEvaluation(
      cargoMassKg: cargoMassKg,
      forwardForceDan: forward,
      lateralForceDan: lateral,
      backwardForceDan: backward,
      frictionCoeff: mu,
      angleDegrees: angleDegrees,
      stfDan: stfDan,
      requiredStrapsTopOver: straps,
    );
  }

  static double _sinDeg(int deg) {
    // Aproksymacja dokładna dla kątów 30..90° (bez importu dart:math jeśli zbędny, lub prosta tabela)
    switch (deg) {
      case 30:
        return 0.50;
      case 45:
        return 0.71;
      case 60:
        return 0.87;
      case 75:
        return 0.97;
      case 90:
        return 1.00;
      default:
        // Liniowa interpolacja między 30° (0.5) a 90° (1.0) w przybliżeniu krzywej sin
        final t = (deg - 30) / 60.0;
        return 0.5 + 0.5 * (t * (1.45 - 0.45 * t));
    }
  }
}

/// Specyfikacja wymiarów i mas pojazdów Kat. C / C+E / D.
class VehicleDimensionSpec {
  final String id;
  final String name;
  final String categoryBadge;
  final String maxLengthLabel;
  final double maxLengthMeters;
  final String maxWidthLabel;
  final String maxHeightLabel;
  final String axleAndMassNote;

  const VehicleDimensionSpec({
    required this.id,
    required this.name,
    required this.categoryBadge,
    required this.maxLengthLabel,
    required this.maxLengthMeters,
    required this.maxWidthLabel,
    required this.maxHeightLabel,
    required this.axleAndMassNote,
  });
}

const List<VehicleDimensionSpec> kTruckBusDimensionsCatalog = [
  VehicleDimensionSpec(
    id: 'single_truck',
    name: 'Pojedynczy pojazd silnikowy (ciężarówka)',
    categoryBadge: 'Kat. C',
    maxLengthLabel: '12,00 m',
    maxLengthMeters: 12.0,
    maxWidthLabel: '2,55 m (chłodnia 2,60 m)',
    maxHeightLabel: '4,00 m',
    axleAndMassNote: 'DMC: 2 osie = 18 t • 3 osie = 25/26 t • 4 osie = 32 t',
  ),
  VehicleDimensionSpec(
    id: 'bus_2_axle',
    name: 'Autobus 2-osiowy',
    categoryBadge: 'Kat. D',
    maxLengthLabel: '13,50 m',
    maxLengthMeters: 13.5,
    maxWidthLabel: '2,55 m',
    maxHeightLabel: '4,00 m',
    axleAndMassNote: 'DMC autobusu 2-osiowego: 19,5 t (nacisk osi napędowej max 11,5 t)',
  ),
  VehicleDimensionSpec(
    id: 'bus_3_plus_axle',
    name: 'Autobus >= 3-osiowy (wieloosiowy)',
    categoryBadge: 'Kat. D',
    maxLengthLabel: '15,00 m',
    maxLengthMeters: 15.0,
    maxWidthLabel: '2,55 m',
    maxHeightLabel: '4,00 m',
    axleAndMassNote: 'DMC autobusu 3-osiowego: 26 t (skrzynia/zawieszenie pneumatyczne)',
  ),
  VehicleDimensionSpec(
    id: 'bus_articulated',
    name: 'Autobus przegubowy',
    categoryBadge: 'Kat. D',
    maxLengthLabel: '18,75 m',
    maxLengthMeters: 18.75,
    maxWidthLabel: '2,55 m',
    maxHeightLabel: '4,00 m',
    axleAndMassNote: 'DMC autobusu przegubowego: 28 t (zawsze zachowuj szeroki promień skrętu)',
  ),
  VehicleDimensionSpec(
    id: 'semi_trailer',
    name: 'Ciągnik siodłowy z naczepą',
    categoryBadge: 'Kat. C+E',
    maxLengthLabel: '16,50 m',
    maxLengthMeters: 16.5,
    maxWidthLabel: '2,55 m (chłodnia 2,60 m)',
    maxHeightLabel: '4,00 m',
    axleAndMassNote: 'DMC zespołu >= 5 osi: 40 t (44 t w transporcie intermodalnym)',
  ),
  VehicleDimensionSpec(
    id: 'truck_with_trailer',
    name: 'Samochód ciężarowy z przyczepą',
    categoryBadge: 'Kat. C+E',
    maxLengthLabel: '18,75 m',
    maxLengthMeters: 18.75,
    maxWidthLabel: '2,55 m (chłodnia 2,60 m)',
    maxHeightLabel: '4,00 m',
    axleAndMassNote: 'DMC zespołu >= 5 osi: 40 t • kontrola uciągu haka i dyszla',
  ),
];

/// Krok procedury sprzęgania lub rozprzęgania przyczepy na placu WORD.
class CouplingProcedureStep {
  final String id;
  final int stepNumber;
  final String title;
  final String detail;
  final bool isCriticalWordTrap;

  const CouplingProcedureStep({
    required this.id,
    required this.stepNumber,
    required this.title,
    required this.detail,
    this.isCriticalWordTrap = false,
  });
}

const List<CouplingProcedureStep> kCouplingSteps = [
  CouplingProcedureStep(
    id: 'couple_chocks',
    stepNumber: 1,
    title: 'Zabezpiecz koła przyczepy klinami i zaciągnij hamulec postojowy',
    detail:
        'OBOWIĄZKOWO podłuż kliny pod koła przyczepy przed podjazdem pojazdem ciągnącym oraz upewnij się, że hamulec postojowy przyczepy jest zaciągnięty.',
    isCriticalWordTrap: true,
  ),
  CouplingProcedureStep(
    id: 'couple_align',
    stepNumber: 2,
    title: 'Podjedź pojazdem osiowo i wyreguluj wysokość dyszla',
    detail:
        'Ustaw pojazd ciągnący w jednej osi z przyczepą, zatrzymaj się ok. 0,5 m przed dyszlem, sprawdź ucho dyszla i wysokość zaczepu.',
  ),
  CouplingProcedureStep(
    id: 'couple_lock',
    stepNumber: 3,
    title: 'Połącz mechanicznie i sprawdź zamknięcie sworznia / siodła',
    detail:
        'Cofnij płynnie do zatrzaśnięcia zaczepu. Wyjdź z kabiny i wizualnie oraz ręcznie sprawdź wskaźnik ryglowania sworznia.',
    isCriticalWordTrap: true,
  ),
  CouplingProcedureStep(
    id: 'couple_hoses',
    stepNumber: 4,
    title: 'Podłącz przewody pneumatyczne (czerwony, żółty) i elektryczne + ABS',
    detail:
        'Podłącz złącze zasilania (czerwone), sterujące (żółte), przewody elektryczne oświetlenia oraz przewód ABS/EBS.',
  ),
  CouplingProcedureStep(
    id: 'couple_release_chocks',
    stepNumber: 5,
    title: 'Podnieś stopę podporową, usuń kliny i sprawdź światła',
    detail:
        'Zwolnij hamulec postojowy przyczepy, wciągnij nogę podporową, schowaj kliny pod koła na uchwyt i sprawdź działanie wszystkich świateł oraz hamulca roboczego.',
  ),
];

const List<CouplingProcedureStep> kUncouplingSteps = [
  CouplingProcedureStep(
    id: 'uncouple_chocks',
    stepNumber: 1,
    title: 'Zabezpiecz koła przyczepy klinami i zaciągnij hamulec postojowy',
    detail:
        'KRYTYCZNE NA WORD: zanim odłączysz jakikolwiek przewód, podłóż kliny pod koła przyczepy i uruchom jej hamulec postojowy!',
    isCriticalWordTrap: true,
  ),
  CouplingProcedureStep(
    id: 'uncouple_support',
    stepNumber: 2,
    title: 'Opuść nogę podporową (łapy) przyczepy / naczepy',
    detail:
        'Rozłóż i podeprzyj stabilnie przyczepę lub naczepę na równym, utwardzonym podłożu.',
  ),
  CouplingProcedureStep(
    id: 'uncouple_hoses',
    stepNumber: 3,
    title: 'Odłącz przewody elektryczne, ABS i pneumatyczne (żółty, potem czerwony)',
    detail:
        'Odłącz wtyczki elektryczne oraz złącza pneumatyczne i umieść je na gniazdach parkujących, by nie dotykały podłoża.',
  ),
  CouplingProcedureStep(
    id: 'uncouple_unlock',
    stepNumber: 4,
    title: 'Odblokuj zaczep / siodło i odjedź ostrożnie do przodu',
    detail:
        'Otwórz dźwignię sprzęgu i powoli odjedź pojazdem ciągnącym, kontrolując w lusterkach stabilność przyczepy.',
  ),
];

/// Specjalistyczny Moduł Zawodowy Kat. C / C+E / D i Symulator Tachografu (WE 561/2006).
class OskProfessionalTruckBusModuleScreen extends ConsumerStatefulWidget {
  final void Function(String categoryCode)? onStartTraining;

  const OskProfessionalTruckBusModuleScreen({
    super.key,
    this.onStartTraining,
  });

  @override
  ConsumerState<OskProfessionalTruckBusModuleScreen> createState() =>
      _OskProfessionalTruckBusModuleScreenState();
}

class _OskProfessionalTruckBusModuleScreenState
    extends ConsumerState<OskProfessionalTruckBusModuleScreen> {
  TruckBusModuleSection _activeSection = TruckBusModuleSection.tachograph;

  // Zakładka 1: Symulator Tachografu WE 561/2006 + G2V2 i pora nocna
  int _continuousDrivingMinutes = 270; // 4h 30min
  ContinuousBreakPattern _breakPattern = ContinuousBreakPattern.split15Then30;
  int _extended10hDaysUsed = 2;
  int _week1Hours = 56;
  int _week2Hours = 34;
  bool _isNightWork = false;
  int _nightShiftTotalWorkHours = 9;

  // Zakładka 2: Odpoczynki + Załoga dwuosobowa + Prom/pociąg
  DailyRestVariant _dailyRestVariant = DailyRestVariant.regular11;
  int _reducedDailyRestsCount = 2;
  WeeklyRestVariant _weeklyRestVariant = WeeklyRestVariant.regular45;
  bool _isMultiManning = false;
  bool _isFerryMode = false;

  // Zakładka 3: Wymiary i masy
  String _selectedDimensionId = kTruckBusDimensionsCatalog.first.id;

  // Zakładka 4: Sprzęganie / Rozprzęganie
  bool _isUncouplingMode = false;
  final Set<String> _completedCouplingSteps = <String>{};

  // Zakładka 5: Mocowanie ładunków (EN 12195-1)
  int _cargoMassKg = 10000;
  bool _useAntiSlipMat = true;
  int _lashingAngleDeg = 60;
  int _strapStfDan = 500;

  // Zakładka 6: Hamulce pneumatyczne / Zwalniacze i Specyfika Kat. D
  bool _isSlipperyDescent = false;

  String? _launchingCategory;

  Duration _animDuration(bool reduceMotion) =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

  void _selectSection(TruckBusModuleSection section) {
    if (_activeSection == section) return;
    HapticService.lightImpact();
    setState(() => _activeSection = section);
  }

  Future<void> _startCategoryTraining(String categoryCode) async {
    HapticService.mediumImpact();
    if (widget.onStartTraining != null) {
      widget.onStartTraining!(categoryCode);
      return;
    }
    if (_launchingCategory != null) return;
    setState(() => _launchingCategory = categoryCode);

    try {
      await QuestionRepository.instance.ensureInitialized();
      final allQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense(categoryCode);
      final specialist = allQuestions
          .where((q) => (q.answers['pl'] ?? const <String>[]).isNotEmpty)
          .toList(growable: false);
      final List<QuestionModel> chosen =
          specialist.isNotEmpty ? specialist : allQuestions;

      if (!mounted) return;
      if (chosen.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Baza pytań Kat. $categoryCode nie została jeszcze załadowana.',
            ),
          ),
        );
        return;
      }

      final licenseEnum =
          categoryCode == 'D' ? LicenseCategory.d : LicenseCategory.c;
      final ids = chosen.map((q) => q.id).toList(growable: false);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: licenseEnum.index,
            index: List<int>.generate(ids.length, (i) => i),
            akutlanyIndexPyt: 0,
            indexKategorii: 0,
            questionIds: ids,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _launchingCategory = null);
      }
    }
  }

  void _openAiInstructor() {
    HapticService.lightImpact();
    showAiInstructorSheet(
      context,
      questionContext: const AiQuestionContext(
        questionText:
            'Wyjaśnij normy czasu pracy kierowcy wg Rozporządzenia (WE) 561/2006 '
            'oraz wymiary pojazdów Kat. C / C+E / D: jazda ciągła 4,5 h i przerwa '
            '45 min (lub 15+30 min), jazda dzienna 9 h / 10 h (2x/tydz.), limit '
            '56 h/tydzień i 90 h/2 tygodnie, odpoczynki 11 h / 3+9 h / 9 h oraz 45 h / 24 h.',
        isYesNo: false,
        answerOptions: [
          'Przerwa dzielona wyłącznie 15 min + 30 min (nigdy 30 + 15).',
          'Tydzień 1 = 56 h -> Tydzień 2 maks. 34 h (limit 90 h / 2 tygodnie).',
          'Długości: ciężarówka 12 m, autobus 2-os. 13,5 m, >=3-os. 15 m, przegub 18,75 m, ciągnik+naczepa 16,50 m.',
        ],
        correctAnswer:
            'Jazda ciągła max 4,5 h -> przerwa 45 min (lub 15 + 30 min); max 56 h/tydz. i 90 h/2 tyg.',
        thematicCategory: 'Kategoria C / C+E / D — Tachograf WE 561/2006',
        explanationPl:
            'Rozporządzenie (WE) nr 561/2006 oraz przepisy PoRD o wymiarach i sprzęganiu przyczep.',
        licenseCode: 'C',
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.digit1) {
      _selectSection(TruckBusModuleSection.tachograph);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2) {
      _selectSection(TruckBusModuleSection.restPeriods);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3) {
      _selectSection(TruckBusModuleSection.dimensions);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit4) {
      _selectSection(TruckBusModuleSection.coupling);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit5) {
      _selectSection(TruckBusModuleSection.cargoSecuring);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit6) {
      _selectSection(TruckBusModuleSection.brakesAndBus);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyI) {
      _openAiInstructor();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      final nextIndex =
          (_activeSection.index + 1) % TruckBusModuleSection.values.length;
      _selectSection(TruckBusModuleSection.values[nextIndex]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      final prevIndex =
          (_activeSection.index - 1 + TruckBusModuleSection.values.length) %
              TruckBusModuleSection.values.length;
      _selectSection(TruckBusModuleSection.values[prevIndex]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDur = _animDuration(reduceMotion);

    return FocusTraversalGroup(
      child: Focus(
        onKeyEvent: _handleKeyEvent,
        child: Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            backgroundColor: c.card,
            foregroundColor: c.textPrimary,
            elevation: 0,
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: c.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.local_shipping_rounded,
                    color: c.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Moduł Zawodowy Kat. C / C+E / D',
                        style: AppTypography.titleMedium.copyWith(
                          color: c.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Symulator Tachografu WE 561/2006 • Wymiary • Sprzęganie WORD',
                        style: AppTypography.bodySmall.copyWith(
                          color: c.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: TextButton.icon(
                  key: const Key('truck_bus_ai_instructor_button'),
                  onPressed: _openAiInstructor,
                  icon: Icon(Icons.auto_awesome_rounded, color: c.primary),
                  label: Text(
                    'AI Instruktor',
                    style: AppTypography.labelLarge.copyWith(color: c.primary),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 1024;
                return Column(
                  children: [
                    _buildSectionTabs(c, animDur, isDesktop),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop ? 28 : 16,
                          vertical: 20,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AnimatedSwitcher(
                                  duration: animDur,
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeOutCubic,
                                  child: KeyedSubtree(
                                    key: ValueKey<String>(_activeSection.id),
                                    child: _buildActiveSectionBody(
                                      c,
                                      animDur,
                                      isDesktop,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                _buildTrainingCtaCard(c, isDesktop),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTabs(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.card,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 28 : 12,
        vertical: 10,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final section in TruckBusModuleSection.values) ...[
              Semantics(
                button: true,
                selected: _activeSection == section,
                label: section.shortLabel,
                child: InkWell(
                  key: Key('truck_bus_tab_${section.id}'),
                  onTap: () => _selectSection(section),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: animDur,
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _activeSection == section
                          ? c.primary
                          : c.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _activeSection == section
                            ? c.primary
                            : c.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          section.icon,
                          size: 18,
                          color: _activeSection == section
                              ? Colors.white
                              : c.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          section.shortLabel,
                          style: AppTypography.labelLarge.copyWith(
                            color: _activeSection == section
                                ? Colors.white
                                : c.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActiveSectionBody(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    return switch (_activeSection) {
      TruckBusModuleSection.tachograph =>
        _buildTachographSection(c, animDur, isDesktop),
      TruckBusModuleSection.restPeriods =>
        _buildRestPeriodsSection(c, animDur, isDesktop),
      TruckBusModuleSection.dimensions =>
        _buildDimensionsSection(c, animDur, isDesktop),
      TruckBusModuleSection.coupling =>
        _buildCouplingSection(c, animDur, isDesktop),
      TruckBusModuleSection.cargoSecuring =>
        _buildCargoSecuringSection(c, animDur, isDesktop),
      TruckBusModuleSection.brakesAndBus =>
        _buildBrakesAndBusSection(c, animDur, isDesktop),
    };
  }

  // ---------------------------------------------------------------------------
  // 1. SYMULATOR TACHOGRAFU WE 561/2006
  // ---------------------------------------------------------------------------
  Widget _buildTachographSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    final eval = TachographWe561Calculator.evaluate(
      continuousMinutes: _continuousDrivingMinutes,
      breakPattern: _breakPattern,
      extended10hDaysUsed: _extended10hDaysUsed,
      week1Hours: _week1Hours,
      week2Hours: _week2Hours,
      isNightWork: _isNightWork,
      totalNightShiftWorkHours: _nightShiftTotalWorkHours,
    );

    final continuousHours = _continuousDrivingMinutes ~/ 60;
    final continuousMins = _continuousDrivingMinutes % 60;
    final continuousLabel =
        '${continuousHours}h ${continuousMins.toString().padLeft(2, '0')} min';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStatusBanner(
          c: c,
          isOk: eval.isFullyCompliant,
          okTitle: 'Zgodne z Rozporządzeniem (WE) nr 561/2006',
          okSubtitle:
              'Jazda ciągła $continuousLabel, przerwa ${_breakPattern.label}, '
              'suma 2-tygodniowa ${eval.biweeklyTotalHours} / 90 h.',
          errorTitle: 'Wykryto naruszenie czasu pracy kierowcy!',
          errorLines: eval.violations,
        ),
        const SizedBox(height: 16),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildContinuousDrivingCard(c, animDur, continuousLabel),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildWeeklyBiweeklyCard(c, animDur, eval),
              ),
            ],
          )
        else ...[
          _buildContinuousDrivingCard(c, animDur, continuousLabel),
          const SizedBox(height: 16),
          _buildWeeklyBiweeklyCard(c, animDur, eval),
        ],
        const SizedBox(height: 16),
        _buildG2v2AndNightWorkCard(c, eval, isDesktop),
      ],
    );
  }

  Widget _buildG2v2AndNightWorkCard(
    AppColorExtension c,
    TachographWe561Evaluation eval,
    bool isDesktop,
  ) {
    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.memory_rounded, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tachograf G2V2, Pakiet Mobilności i Jazda w porze nocnej',
                  style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _infoPillTile(
                c: c,
                icon: Icons.public_rounded,
                title: 'Przekroczenia granic (G2V2)',
                body:
                    'Tachograf 2. generacji (G2V2) automatycznie rejestruje przekroczenie granicy przez GNSS. W starszych tachografach wpisu symbolu kraju dokonuje się na najbliższym bezpiecznym postoju.',
              ),
              _infoPillTile(
                c: c,
                icon: Icons.local_shipping_outlined,
                title: 'Załadunki i rozładunki (G2V2)',
                body:
                    'Kierowca rejestruje w tachografie G2V2 pozycję i operację załadunku, rozładunku lub załadunku/rozładunku — dane służą kontroli kabotażu i delegowania.',
              ),
              _infoPillTile(
                c: c,
                icon: Icons.power_settings_new_rounded,
                title: 'Tryb OUT (poza WE 561/2006)',
                body:
                    'Używany wyłącznie, gdy przejazd nie podlega pod WE 561/2006 (np. teren prywatny, jazda serwisowa/przegląd bez ładunku, transport zwolniony art. 3/13).',
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jazda i praca w porze nocnej (limit 10 h w dobie)',
                      style: AppTypography.titleSmall.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jeżeli praca jest wykonywana w porze nocnej, łączny czas pracy kierowcy (jazda + inna praca) nie może przekroczyć 10 h w danej dobie.',
                      style: AppTypography.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const Key('tachograph_night_work_switch'),
                value: _isNightWork,
                onChanged: (v) {
                  HapticService.lightImpact();
                  setState(() => _isNightWork = v);
                },
              ),
            ],
          ),
          if (_isNightWork) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Łączny czas pracy w dobie nocnej:',
                  style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
                ),
                Text(
                  '$_nightShiftTotalWorkHours / 10 h max',
                  style: AppTypography.titleSmall.copyWith(
                    color: eval.nightWorkOk ? c.success : c.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Slider(
              key: const Key('tachograph_night_work_slider'),
              value: _nightShiftTotalWorkHours.toDouble(),
              min: 4,
              max: 14,
              divisions: 10,
              label: '$_nightShiftTotalWorkHours h',
              onChanged: (v) =>
                  setState(() => _nightShiftTotalWorkHours = v.round()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContinuousDrivingCard(
    AppColorExtension c,
    Duration animDur,
    String continuousLabel,
  ) {
    final overLimit =
        _continuousDrivingMinutes > TachographWe561Calculator.maxContinuousDrivingMinutes;
    final drivingFlex = _continuousDrivingMinutes.clamp(30, 330);
    final break1Flex = _breakPattern.firstBlockMin;
    final break2Flex = _breakPattern.secondBlockMin;

    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Jazda ciągła (max 4,5 h) i przerwa (45 min)',
                  style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Maksymalnie 4 godziny i 30 minut (270 min) jazdy ciągłej. '
            'Następnie obowiązkowa przerwa min. 45 minut lub podział: '
            'najpierw min. 15 min, potem min. 30 min (nigdy 30+15!).',
            style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 14),
          // Wizualna oś czasu jazdy i przerwy
          Text(
            'Wizualna oś czasu bloku jazdy:',
            style: AppTypography.labelMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 36,
              child: Row(
                children: [
                  Expanded(
                    flex: drivingFlex,
                    child: AnimatedContainer(
                      duration: animDur,
                      color: overLimit ? c.error : c.primary,
                      alignment: Alignment.center,
                      child: Text(
                        'Jazda $continuousLabel',
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (break1Flex > 0)
                    Expanded(
                      flex: break1Flex,
                      child: AnimatedContainer(
                        duration: animDur,
                        color: _breakPattern.isCompliant
                            ? c.success
                            : c.warning,
                        alignment: Alignment.center,
                        child: Text(
                          '${break1Flex}m',
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (break2Flex > 0)
                    Expanded(
                      flex: break2Flex,
                      child: AnimatedContainer(
                        duration: animDur,
                        color: _breakPattern.isCompliant
                            ? c.success.withValues(alpha: 0.8)
                            : c.error,
                        alignment: Alignment.center,
                        child: Text(
                          '${break2Flex}m',
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Czas jazdy ciągłej:',
                style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
              ),
              Text(
                continuousLabel,
                style: AppTypography.titleSmall.copyWith(
                  color: overLimit ? c.error : c.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('tachograph_continuous_slider'),
            value: _continuousDrivingMinutes.toDouble(),
            min: 60,
            max: 330,
            divisions: 18,
            label: continuousLabel,
            onChanged: (v) =>
                setState(() => _continuousDrivingMinutes = v.round()),
          ),
          const SizedBox(height: 8),
          Text(
            'Wybierz schemat przerwy:',
            style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final pattern in ContinuousBreakPattern.values)
                ChoiceChip(
                  key: Key('tachograph_break_${pattern.id}'),
                  label: Text(pattern.label),
                  selected: _breakPattern == pattern,
                  selectedColor: pattern.isCompliant
                      ? c.success.withValues(alpha: 0.2)
                      : c.error.withValues(alpha: 0.2),
                  onSelected: (_) {
                    HapticService.lightImpact();
                    setState(() => _breakPattern = pattern);
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _breakPattern.isCompliant
                  ? c.successSurface
                  : c.errorSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _breakPattern.isCompliant ? c.success : c.error,
              ),
            ),
            child: Text(
              _breakPattern.explanation,
              style: AppTypography.bodySmall.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyBiweeklyCard(
    AppColorExtension c,
    Duration animDur,
    TachographWe561Evaluation eval,
  ) {
    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_view_week_rounded, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Jazda dzienna (9h/10h), tygodniowa (56h) i 2-tyg. (90h)',
                  style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Standardowa jazda dzienna to 9 h (wydłużenie do 10 h maks. 2 razy w tygodniu). '
            'Maksymalnie 56 h w jednym tygodniu oraz 90 h łącznie w dwóch kolejnych tygodniach.',
            style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 14),
          // Jazda dzienna 10h
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dni wydłużone do 10 h w tym tygodniu:',
                  style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$_extended10hDaysUsed / 2 dozwolone',
                style: AppTypography.titleSmall.copyWith(
                  color: eval.dailyExtendedOk ? c.success : c.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('tachograph_extended_days_slider'),
            value: _extended10hDaysUsed.toDouble(),
            min: 0,
            max: 4,
            divisions: 4,
            label: '$_extended10hDaysUsed dni po 10 h',
            onChanged: (v) =>
                setState(() => _extended10hDaysUsed = v.round()),
          ),
          const Divider(height: 20),
          // Tydzień 1
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tydzień 1 (max 56 h):',
                style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
              ),
              Text(
                '$_week1Hours h',
                style: AppTypography.titleSmall.copyWith(
                  color: eval.week1Ok ? c.primary : c.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('tachograph_week1_slider'),
            value: _week1Hours.toDouble(),
            min: 0,
            max: 60,
            divisions: 60,
            label: '$_week1Hours h',
            onChanged: (v) => setState(() => _week1Hours = v.round()),
          ),
          // Tydzień 2
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tydzień 2 (pozostały limit: ${eval.remainingWeek2Hours} h):',
                style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
              ),
              Text(
                '$_week2Hours h',
                style: AppTypography.titleSmall.copyWith(
                  color: eval.week2Ok && eval.biweeklyOk ? c.primary : c.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('tachograph_week2_slider'),
            value: _week2Hours.toDouble(),
            min: 0,
            max: 60,
            divisions: 60,
            label: '$_week2Hours h',
            onChanged: (v) => setState(() => _week2Hours = v.round()),
          ),
          const SizedBox(height: 10),
          // Wizualny pasek 2 tygodni (90h)
          Text(
            'Bilans dwutygodniowy: ${eval.biweeklyTotalHours} / 90 h '
            '(90 - $_week1Hours = ${eval.remainingWeek2Hours} h wolne w 2. tyg.)',
            style: AppTypography.labelMedium.copyWith(
              color: eval.biweeklyOk ? c.textPrimary : c.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              minHeight: 16,
              value: (eval.biweeklyTotalHours / 90.0).clamp(0.0, 1.0),
              backgroundColor: c.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(
                eval.biweeklyOk ? c.success : c.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. ODPOCZYNKI DZIENNE I TYGODNIOWE
  // ---------------------------------------------------------------------------
  Widget _buildRestPeriodsSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    final reducedCountViolated = _dailyRestVariant.isReduced &&
        _reducedDailyRestsCount >
            TachographWe561Calculator.maxReducedDailyRestsBetweenWeekly;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStatusBanner(
          c: c,
          isOk: !reducedCountViolated,
          okTitle: 'Normy odpoczynku dziennego i tygodniowego spełnione',
          okSubtitle:
              'Dzienny: ${_dailyRestVariant.label} • Tygodniowy: ${_weeklyRestVariant.label}',
          errorTitle: 'Przekroczono limit skróconych odpoczynków dziennych!',
          errorLines: const [
            'Skrócony odpoczynek dzienny (min. 9 h) można odebrać maksymalnie 3 razy między dwoma tygodniowymi okresami odpoczynku.',
          ],
        ),
        const SizedBox(height: 16),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildDailyRestCard(c, animDur, reducedCountViolated),
              ),
              const SizedBox(width: 16),
              Expanded(child: _buildWeeklyRestCard(c)),
            ],
          )
        else ...[
          _buildDailyRestCard(c, animDur, reducedCountViolated),
          const SizedBox(height: 16),
          _buildWeeklyRestCard(c),
        ],
        const SizedBox(height: 16),
        _buildMobilitySpecialRestCard(c, isDesktop),
      ],
    );
  }

  Widget _buildMobilitySpecialRestCard(AppColorExtension c, bool isDesktop) {
    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.directions_boat_filled_rounded, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Wyjątki Pakietu Mobilności: Prom/Pociąg i Załoga Dwuosobowa',
                  style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                key: const Key('rest_ferry_mode_chip'),
                label: const Text('Zasada promu / pociągu (11 h)'),
                selected: _isFerryMode,
                onSelected: (v) {
                  HapticService.lightImpact();
                  setState(() => _isFerryMode = v);
                },
              ),
              FilterChip(
                key: const Key('rest_multi_manning_chip'),
                label: const Text('Załoga dwuosobowa (9 h w 30 h)'),
                selected: _isMultiManning,
                onSelected: (v) {
                  HapticService.lightImpact();
                  setState(() => _isMultiManning = v);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildFerryRuleBox(c)),
                const SizedBox(width: 12),
                Expanded(child: _buildMultiManningRuleBox(c)),
              ],
            )
          else ...[
            _buildFerryRuleBox(c),
            const SizedBox(height: 12),
            _buildMultiManningRuleBox(c),
          ],
        ],
      ),
    );
  }

  Widget _buildFerryRuleBox(AppColorExtension c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isFerryMode ? c.primary.withValues(alpha: 0.08) : c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _isFerryMode ? c.primary : c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Prom / Pociąg — przerwanie odpoczynku 11 h',
            style: AppTypography.titleSmall.copyWith(
              color: c.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Regularny dzienny okres odpoczynku (min. 11 h) może być przerwany maksymalnie 2 razy innymi czynnościami (wjazd/zjazd), których łączny czas nie może przekroczyć 1 h (60 min). Warunek: kierowca ma dostęp do koi lub kuszetki.',
            style: AppTypography.bodySmall.copyWith(color: c.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiManningRuleBox(AppColorExtension c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isMultiManning ? c.primary.withValues(alpha: 0.08) : c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _isMultiManning ? c.primary : c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Załoga dwuosobowa (Multi-manning)',
            style: AppTypography.titleSmall.copyWith(
              color: c.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Każdy kierowca w załodze musi odebrać nowy odpoczynek dzienny trwający co najmniej 9 h w ciągu 30 h od zakończenia poprzedniego odpoczynku. Przez pierwszą 1 h jazdy obecność drugiego kierowcy jest fakultatywna (może dosiąść w ciągu pierwszej godziny).',
            style: AppTypography.bodySmall.copyWith(color: c.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyRestCard(
    AppColorExtension c,
    Duration animDur,
    bool reducedCountViolated,
  ) {
    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Odpoczynek dzienny (w okresie 24 h)',
            style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Regularny: min. 11 godzin (lub dzielony 3 h + 9 h = 12 h). '
            'Skrócony: min. 9 godzin (maks. 3 razy między odpoczynkami tygodniowymi).',
            style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final variant in DailyRestVariant.values)
                ChoiceChip(
                  key: Key('rest_daily_${variant.id}'),
                  label: Text(variant.label),
                  selected: _dailyRestVariant == variant,
                  onSelected: (_) {
                    HapticService.lightImpact();
                    setState(() => _dailyRestVariant = variant);
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          // Oś 24h
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 32,
              child: Row(
                children: [
                  Expanded(
                    flex: 24 - _dailyRestVariant.hours,
                    child: AnimatedContainer(
                      duration: animDur,
                      color: c.primary,
                      alignment: Alignment.center,
                      child: Text(
                        'Aktywność ${24 - _dailyRestVariant.hours}h',
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: _dailyRestVariant.hours,
                    child: AnimatedContainer(
                      duration: animDur,
                      color: reducedCountViolated ? c.error : c.success,
                      alignment: Alignment.center,
                      child: Text(
                        'Odpoczynek ${_dailyRestVariant.hours}h',
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _dailyRestVariant.summary,
            style: AppTypography.bodyMedium.copyWith(color: c.textPrimary),
          ),
          if (_dailyRestVariant.isReduced) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Liczba skróconych odpoczynków (9 h):',
                    style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$_reducedDailyRestsCount / 3 max',
                  style: AppTypography.titleSmall.copyWith(
                    color: reducedCountViolated ? c.error : c.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Slider(
              key: const Key('rest_reduced_count_slider'),
              value: _reducedDailyRestsCount.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              label: '$_reducedDailyRestsCount razy',
              onChanged: (v) =>
                  setState(() => _reducedDailyRestsCount = v.round()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWeeklyRestCard(AppColorExtension c) {
    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Odpoczynek tygodniowy',
            style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Musi rozpocząć się nie później niż po zakończeniu 6 kolejnych okresów 24-godzinnych od poprzedniego odpoczynku tygodniowego.',
            style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final variant in WeeklyRestVariant.values)
                ChoiceChip(
                  key: Key('rest_weekly_${variant.id}'),
                  label: Text(variant.label),
                  selected: _weeklyRestVariant == variant,
                  onSelected: (_) {
                    HapticService.lightImpact();
                    setState(() => _weeklyRestVariant = variant);
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Wybrany wariant: ${_weeklyRestVariant.label}',
                  style: AppTypography.titleSmall.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _weeklyRestVariant.summary,
                  style: AppTypography.bodyMedium.copyWith(color: c.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. WYMIARY, MASY I OBCIĄŻENIA OSI
  // ---------------------------------------------------------------------------
  Widget _buildDimensionsSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    final selected = kTruckBusDimensionsCatalog.firstWhere(
      (item) => item.id == _selectedDimensionId,
      orElse: () => kTruckBusDimensionsCatalog.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panelCard(
          c: c,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Maksymalne dopuszczalne wymiary pojazdów (PoRD)',
                style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                'Szerokość ogólna: 2,55 m (pojazd izotermiczny / chłodnia: 2,60 m). '
                'Maksymalna wysokość każdego pojazdu i zespołu: 4,00 m.',
                style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final spec in kTruckBusDimensionsCatalog)
                    ChoiceChip(
                      key: Key('dimension_chip_${spec.id}'),
                      label: Text('${spec.name} (${spec.maxLengthLabel})'),
                      selected: spec.id == _selectedDimensionId,
                      onSelected: (_) {
                        HapticService.lightImpact();
                        setState(() => _selectedDimensionId = spec.id);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.primary.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            selected.categoryBadge,
                            style: AppTypography.labelSmall.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            selected.name,
                            style: AppTypography.titleSmall.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Pasek proporcji długości względem 18,75 m
                    Text(
                      'Porównanie długości (max 18,75 m):',
                      style: AppTypography.labelMedium.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        minHeight: 14,
                        value: (selected.maxLengthMeters / 18.75).clamp(0.1, 1.0),
                        backgroundColor: c.border,
                        valueColor: AlwaysStoppedAnimation<Color>(c.primary),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _metricBadge(
                          c,
                          'Długość max',
                          selected.maxLengthLabel,
                        ),
                        _metricBadge(
                          c,
                          'Szerokość max',
                          selected.maxWidthLabel,
                        ),
                        _metricBadge(
                          c,
                          'Wysokość max',
                          selected.maxHeightLabel,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      selected.axleAndMassNote,
                      style: AppTypography.bodyMedium.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.primary.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dopuszczalne naciski na osie w Polsce (PoRD):',
                      style: AppTypography.titleSmall.copyWith(
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '• Pojedyncza oś napędowa: max 11,5 t (11 500 kg) na drogach publicznych.\n'
                      '• Pojedyncza oś nienapędowa: max 10,0 t.\n'
                      '• Przekroczenie nacisku na oś napędową (> 11,5 t) grozi wysoką karą administracyjną ITD i zakazem dalszej jazdy nawet wtedy, gdy całkowite DMC (40 t) nie zostało przekroczone!',
                      style: AppTypography.bodySmall.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricBadge(AppColorExtension c, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(color: c.textSecondary),
          ),
          Text(
            value,
            style: AppTypography.titleSmall.copyWith(
              color: c.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. SPRZĘGANIE I ROZPRZĘGANIE PRZYCZEPY (C+E / D)
  // ---------------------------------------------------------------------------
  Widget _buildCouplingSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    final steps = _isUncouplingMode ? kUncouplingSteps : kCouplingSteps;
    final completedInMode =
        steps.where((s) => _completedCouplingSteps.contains(s.id)).length;

    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Procedura sprzęgania i rozprzęgania na placu WORD',
                      style: AppTypography.titleMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Zabezpieczenie kół przyczepy klinami i kontrola ryglowania to najczęstsza pułapka egzaminacyjna Kat. C+E / D+E.',
                      style: AppTypography.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$completedInMode / ${steps.length}',
                style: AppTypography.titleMedium.copyWith(
                  color: completedInMode == steps.length ? c.success : c.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              ChoiceChip(
                key: const Key('coupling_mode_couple'),
                label: const Text('Sprzęganie (łączenie)'),
                selected: !_isUncouplingMode,
                onSelected: (_) => setState(() => _isUncouplingMode = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                key: const Key('coupling_mode_uncouple'),
                label: const Text('Rozprzęganie (odłączanie)'),
                selected: _isUncouplingMode,
                onSelected: (_) => setState(() => _isUncouplingMode = true),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final step in steps) ...[
            _buildCouplingStepTile(c, step),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildCouplingStepTile(
    AppColorExtension c,
    CouplingProcedureStep step,
  ) {
    final checked = _completedCouplingSteps.contains(step.id);
    return InkWell(
      key: Key('coupling_step_${step.id}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        HapticService.lightImpact();
        setState(() {
          if (checked) {
            _completedCouplingSteps.remove(step.id);
          } else {
            _completedCouplingSteps.add(step.id);
          }
        });
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: checked
              ? c.successSurface
              : (step.isCriticalWordTrap ? c.warningSurface : c.surfaceElevated),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: checked
                ? c.success
                : (step.isCriticalWordTrap ? c.warning : c.border),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: checked,
              onChanged: (_) {
                HapticService.lightImpact();
                setState(() {
                  if (checked) {
                    _completedCouplingSteps.remove(step.id);
                  } else {
                    _completedCouplingSteps.add(step.id);
                  }
                });
              },
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Krok ${step.stepNumber}: ',
                        style: AppTypography.labelLarge.copyWith(
                          color: c.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          step.title,
                          style: AppTypography.titleSmall.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    step.detail,
                    style: AppTypography.bodySmall.copyWith(
                      color: c.textSecondary,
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

  // ---------------------------------------------------------------------------
  // 5. MOCOWANIE ŁADUNKÓW (NORMA EN 12195-1)
  // ---------------------------------------------------------------------------
  Widget _buildCargoSecuringSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    final eval = CargoSecuringEn12195Calculator.evaluate(
      cargoMassKg: _cargoMassKg,
      useAntiSlipMat: _useAntiSlipMat,
      angleDegrees: _lashingAngleDeg,
      stfDan: _strapStfDan,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStatusBanner(
          c: c,
          isOk: _useAntiSlipMat && _lashingAngleDeg >= 45,
          okTitle: 'Optymalne zabezpieczenie ładunku wg PN-EN 12195-1',
          okSubtitle:
              'Masa $_cargoMassKg kg • Mata antypoślizgowa μ=${eval.frictionCoeff.toStringAsFixed(2)} • Kąt $_lashingAngleDeg° • Wymagane pasy dociskowe (STF $_strapStfDan daN): ${eval.requiredStrapsTopOver} szt.',
          errorTitle: 'Wysokie zapotrzebowanie na pasy mocujące!',
          errorLines: [
            if (!_useAntiSlipMat)
              'Brak maty antypoślizgowej (μ = 0,25): tarcie nie równoważy siły hamowania 0,8 G — potrzebujesz aż ${eval.requiredStrapsTopOver} pasów!',
            if (_lashingAngleDeg < 45)
              'Zbyt mały kąt mocowania ($_lashingAngleDeg°): spada składowa pionowa docisku (sin α). Zwiększ kąt lub zastosuj odciąg prosty (LC).',
          ],
        ),
        const SizedBox(height: 16),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildCargoForcesCard(c, eval)),
              const SizedBox(width: 16),
              Expanded(child: _buildCargoStrapsCard(c, eval)),
            ],
          )
        else ...[
          _buildCargoForcesCard(c, eval),
          const SizedBox(height: 16),
          _buildCargoStrapsCard(c, eval),
        ],
      ],
    );
  }

  Widget _buildCargoForcesCard(
    AppColorExtension c,
    CargoSecuringEvaluation eval,
  ) {
    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.compare_arrows_rounded, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Siły działające na ładunek (Norma EN 12195-1)',
                  style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Podczas jazdy w transporcie drogowym na ładunek działają siły bezwładności: '
            '0,8 G do przodu (hamowanie), 0,5 G na boki (zakręty) oraz 0,5 G do tyłu (przyspieszanie).',
            style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Masa ładunku:',
                style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
              ),
              Text(
                '${eval.cargoMassKg} kg',
                style: AppTypography.titleSmall.copyWith(
                  color: c.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('cargo_mass_slider'),
            value: _cargoMassKg.toDouble(),
            min: 1000,
            max: 24000,
            divisions: 23,
            label: '$_cargoMassKg kg',
            onChanged: (v) => setState(() => _cargoMassKg = v.round()),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _metricBadge(
                c,
                'Do przodu (0,8 G)',
                '${eval.forwardForceDan.round()} daN',
              ),
              _metricBadge(
                c,
                'Na boki (0,5 G)',
                '${eval.lateralForceDan.round()} daN',
              ),
              _metricBadge(
                c,
                'Do tyłu (0,5 G)',
                '${eval.backwardForceDan.round()} daN',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Maty antypoślizgowe (μ = 0,60 zamiast 0,25)',
                      style: AppTypography.labelLarge.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Zwiększają tarcie między ładunkiem a podłogą naczepy, radykalnie redukując liczbę pasów.',
                      style: AppTypography.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const Key('cargo_antislip_switch'),
                value: _useAntiSlipMat,
                onChanged: (v) {
                  HapticService.lightImpact();
                  setState(() => _useAntiSlipMat = v);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCargoStrapsCard(
    AppColorExtension c,
    CargoSecuringEvaluation eval,
  ) {
    return _panelCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.straighten_rounded, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Parametry pasów (LC vs STF) i kąt mocowania',
                  style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _infoPillTile(
            c: c,
            icon: Icons.label_important_outline_rounded,
            title: 'LC (Lashing Capacity) vs STF (Standard Tension Force)',
            body:
                '• LC (zdolność mocowania, np. 2500 daN) — maksymalna siła przy mocowaniu odciągowym (prostym, bez docisku).\n'
                '• STF (siła napięcia wstępnego, np. 350–500 daN) — siła docisku uzyskiwana grzechotką przy mocowaniu opasaniem od góry!',
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kąt mocowania pasa od poziomu:',
                style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
              ),
              Text(
                '$_lashingAngleDeg°',
                style: AppTypography.titleSmall.copyWith(
                  color: _lashingAngleDeg >= 45 ? c.primary : c.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('cargo_angle_slider'),
            value: _lashingAngleDeg.toDouble(),
            min: 30,
            max: 90,
            divisions: 4,
            label: '$_lashingAngleDeg°',
            onChanged: (v) => setState(() => _lashingAngleDeg = v.round()),
          ),
          const SizedBox(height: 6),
          Text(
            'Siła napięcia wstępnego pasa (STF):',
            style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final stf in const [350, 500, 750])
                ChoiceChip(
                  key: Key('cargo_stf_$stf'),
                  label: Text('STF $stf daN'),
                  selected: _strapStfDan == stf,
                  onSelected: (_) {
                    HapticService.lightImpact();
                    setState(() => _strapStfDan = stf);
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.primary.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline_rounded, color: c.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Szacowana liczba pasów dociskowych (od góry): ${eval.requiredStrapsTopOver} szt. (zabezpieczenie na 0,8 G do przodu).',
                    style: AppTypography.labelLarge.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. UKŁADY HAMULCOWE PNEUMATYCZNE, ZWALNIACZE I SPECYFIKA KAT. D
  // ---------------------------------------------------------------------------
  Widget _buildBrakesAndBusSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panelCard(
          c: c,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.speed_rounded, color: c.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Układy hamulcowe pneumatyczne i zwalniacze (Retarder / Intarder / Hamulec górski)',
                      style: AppTypography.titleMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Na długich zjazdach z gór nie wolno ciągłym naciskiem "palić" hamulców zasadniczych (tarczowych/bębnowych): przegrzanie okładzin powoduje zjawisko fadingu (utratę skuteczności hamowania), pożar piast/opon oraz nadmierny ubytek sprężonego powietrza w zbiornikach.',
                style: AppTypography.bodySmall.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('brakes_dry_descent_chip'),
                    label: const Text('Długi zjazd górski (suchy asfalt)'),
                    selected: !_isSlipperyDescent,
                    onSelected: (_) {
                      HapticService.lightImpact();
                      setState(() => _isSlipperyDescent = false);
                    },
                  ),
                  ChoiceChip(
                    key: const Key('brakes_slippery_descent_chip'),
                    label: const Text('Śliska nawierzchnia (lód / śnieg)'),
                    selected: _isSlipperyDescent,
                    onSelected: (_) {
                      HapticService.lightImpact();
                      setState(() => _isSlipperyDescent = true);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _isSlipperyDescent ? c.warningSurface : c.successSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isSlipperyDescent ? c.warning : c.success,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSlipperyDescent
                          ? 'UWAGA NA ŚLISKIEJ NAWIERZCHNI: ogranicz użycie retardera!'
                          : 'Prawidłowa technika zjazdu z użyciem zwalniaczy:',
                      style: AppTypography.titleSmall.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isSlipperyDescent
                          ? 'Retarder / intarder oraz hamulec silnikowy (wydechowy/górski) działają WYŁĄCZNIE na koła osi napędowej. Na lodzie lub śniegu gwałtowne włączenie wysokiego stopnia retardera może zablokować oś napędową i wprowadzić zestaw lub autobus w poślizg (scyzoryk)!'
                          : '1. Przed rozpoczęciem zjazdu zredukuj bieg (wyższe obroty silnika zwiększają wydajność hamulca górskiego i chłodzenia cieczą retardera/intardera).\n'
                              '2. Włącz odpowiedni stopień retardera (hydrodynamicznego) lub hamulca silnikowego, utrzymując stałą bezpieczną prędkość.\n'
                              '3. Hamulca zasadniczego (roboczego) używaj tylko doraźnie i krótko (hamowanie impulsowe), aby utrzymać ciśnienie w układzie pneumatycznym i nie przegrzać tarcz.',
                      style: AppTypography.bodySmall.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _panelCard(
          c: c,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.directions_bus_rounded, color: c.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Specyfika egzaminacyjna Kat. D (Autobusy)',
                      style: AppTypography.titleMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _infoPillTile(
                    c: c,
                    icon: Icons.exit_to_app_rounded,
                    title: 'Wyjścia awaryjne i młoteczki',
                    body:
                        'Wyjścia awaryjne (drzwi z zaworem otwarcia awaryjnego, okna wybijane, klapy dachowe) muszą być drożne — bez bagażu. Młoteczki bezpieczeństwa wiszą przy oknach: szybę hartowaną zbija się w rogu (nie w środku!).',
                  ),
                  _infoPillTile(
                    c: c,
                    icon: Icons.fire_extinguisher_rounded,
                    title: 'Gaśnice w autobusie',
                    body:
                        'Autobus (powyżej 22 miejsc) musi być wyposażony w co najmniej 2 gaśnice (jedna w pobliżu miejsca kierowcy, druga w przestrzeni pasażerskiej), łatwo dostępne, oznakowane i z ważną kontrolą okresową.',
                  ),
                  _infoPillTile(
                    c: c,
                    icon: Icons.train_rounded,
                    title: 'Przejazdy kolejowe',
                    body:
                        'Zakaz wjazdu na przejazd kolejowy, jeśli po drugiej stronie nie ma miejsca na cały długi autobus (13,5–18,75 m). Uwaga na mały prześwit i zwis tylny na garbach! Przy awarii rogatek / ograniczonej widoczności kierowca powinien upewnić się otwierając drzwi i nasłuchując.',
                  ),
                  _infoPillTile(
                    c: c,
                    icon: Icons.visibility_off_rounded,
                    title: 'Strefy ślepe i zachodzenie ogona',
                    body:
                        'Autobus ma rozległe martwe pola: bezpośrednio przed przednią szybą (piesi), po prawej stronie wzdłuż drzwi oraz z tyłu. Długi zwis tylny przy ostrym skręcie "zachodzi" na sąsiedni pas lub chodnik nawet o ponad 1 m!',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoPillTile({
    required AppColorExtension c,
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Container(
      width: 360,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // WSPÓLNE KARTY I CTA TRENINGU KAT. C / D
  // ---------------------------------------------------------------------------
  Widget _buildStatusBanner({
    required AppColorExtension c,
    required bool isOk,
    required String okTitle,
    required String okSubtitle,
    required String errorTitle,
    required List<String> errorLines,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isOk ? c.successSurface : c.errorSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isOk ? c.success : c.error),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isOk ? Icons.verified_rounded : Icons.warning_amber_rounded,
            color: isOk ? c.success : c.error,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOk ? okTitle : errorTitle,
                  style: AppTypography.titleSmall.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                if (isOk)
                  Text(
                    okSubtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  )
                else
                  for (final line in errorLines)
                    Text(
                      '• $line',
                      style: AppTypography.bodySmall.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _panelCard({required AppColorExtension c, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }

  Widget _buildTrainingCtaCard(AppColorExtension c, bool isDesktop) {
    final btnC = Semantics(
      button: true,
      label: 'Rozpocznij Trening Pytań Specjalistycznych Kat. C',
      child: FilledButton.icon(
        key: const Key('truck_bus_start_training_c_button'),
        onPressed:
            _launchingCategory != null ? null : () => _startCategoryTraining('C'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          backgroundColor: Colors.white,
          foregroundColor: c.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(Icons.local_shipping_outlined),
        label: Text(
          'Trening Pytań Kat. C / C+E',
          style: AppTypography.titleSmall.copyWith(
            color: c.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    final btnD = Semantics(
      button: true,
      label: 'Rozpocznij Trening Pytań Specjalistycznych Kat. D',
      child: FilledButton.icon(
        key: const Key('truck_bus_start_training_d_button'),
        onPressed:
            _launchingCategory != null ? null : () => _startCategoryTraining('D'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          backgroundColor: Colors.white.withValues(alpha: 0.18),
          foregroundColor: Colors.white,
          side: const BorderSide(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(Icons.directions_bus_outlined),
        label: Text(
          'Trening Pytań Kat. D (Autobusy)',
          style: AppTypography.titleSmall.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c.primary, AppColors.primaryHover],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Gotowy na pytania specjalistyczne Kat. C i Kat. D?',
            style: AppTypography.titleLarge.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Przećwicz oficjalne pytania z bazy Ministerstwa: czas pracy kierowcy WE 561/2006, '
            'tachograf cyfrowy, wymiary, naciski osi i sprzęganie przyczep.',
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 16),
          if (isDesktop)
            Row(
              children: [
                Expanded(child: btnC),
                const SizedBox(width: 12),
                Expanded(child: btnD),
              ],
            )
          else ...[
            btnC,
            const SizedBox(height: 10),
            btnD,
          ],
        ],
      ),
    );
  }
}
