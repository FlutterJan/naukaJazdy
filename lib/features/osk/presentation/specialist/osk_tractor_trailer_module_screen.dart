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

/// Zakładki główne modułu specjalistycznego Kat. T oraz przyczep B / B+E.
enum TractorTrailerModuleSection {
  permissions(
    id: 'permissions',
    shortLabel: '1. Uprawnienia i limity',
    title: 'Wiek, zakres Kat. T i prędkości',
    icon: Icons.agriculture_rounded,
  ),
  equipment(
    id: 'equipment',
    shortLabel: '2. Wyposażenie i hamulce',
    title: 'Oznakowanie, pedały i pneumatyka',
    icon: Icons.build_circle_rounded,
  ),
  trailerRules(
    id: 'trailer_rules',
    shortLabel: '3. Zestaw 22 m i B+E',
    title: 'Długość zestawu, przewóz osób i B+E',
    icon: Icons.rv_hookup_rounded,
  ),
  training(
    id: 'training',
    shortLabel: '4. Trening Kat. T',
    title: 'Oficjalna baza pytań WORD',
    icon: Icons.quiz_rounded,
  );

  final String id;
  final String shortLabel;
  final String title;
  final IconData icon;

  const TractorTrailerModuleSection({
    required this.id,
    required this.shortLabel,
    required this.title,
    required this.icon,
  });
}

/// Warianty pojazdów i zestawów do kalkulatora uprawnień oraz limitów.
enum TractorVehiclePreset {
  tractorSolo(
    id: 'tractor_solo',
    label: 'Ciągnik rolniczy (solo)',
    requiredCategory: 'T (lub B)',
    minAge: 16,
    maxSpeedKmh: 30,
    maxLengthMeters: 12.0,
    motorwayAllowed: false,
    expresswayAllowed: false,
    note:
        'Kat. T od 16 lat. Kat. B w Polsce uprawnia do jazdy ciągnikiem bez przyczepy lub z przyczepą lekką (do 750 kg).',
  ),
  tractorOneTrailer(
    id: 'tractor_one_trailer',
    label: 'Ciągnik + 1 przyczepa',
    requiredCategory: 'T (lub B+E)',
    minAge: 16,
    maxSpeedKmh: 30,
    maxLengthMeters: 18.75,
    motorwayAllowed: false,
    expresswayAllowed: false,
    note:
        'Maksymalna prędkość ciągnika rolniczego z przyczepą wynosi 30 km/h, a długość zestawu 18,75 m.',
  ),
  tractorTwoTrailers(
    id: 'tractor_two_trailers',
    label: 'Ciągnik + 2 przyczepy',
    requiredCategory: 'T (lub B+E)',
    minAge: 16,
    maxSpeedKmh: 30,
    maxLengthMeters: 22.0,
    motorwayAllowed: false,
    expresswayAllowed: false,
    note:
        'Zespół ciągnika rolniczego z dwiema przyczepami może mieć maksymalnie 22 m długości. Więcej niż 2 przyczepy są zabronione.',
  ),
  slowMovingVehicle(
    id: 'slow_moving',
    label: 'Pojazd wolnobieżny (+ przyczepy)',
    requiredCategory: 'T (lub B+E)',
    minAge: 16,
    maxSpeedKmh: 25,
    maxLengthMeters: 22.0,
    motorwayAllowed: false,
    expresswayAllowed: false,
    note:
        'Kombajn, koparka czy walec: limit prędkości w Polsce to 25 km/h oraz zakaz wjazdu na autostrady D-9 i drogi ekspresowe D-7.',
  ),
  carLightTrailer(
    id: 'car_light_trailer',
    label: 'Auto kat. B + przyczepa lekka (<= 750 kg)',
    requiredCategory: 'B',
    minAge: 18,
    maxSpeedKmh: 80,
    maxLengthMeters: 18.75,
    motorwayAllowed: true,
    expresswayAllowed: true,
    note:
        'Kat. B pozwala ciągnąć przyczepę lekką do 750 kg DMC (zestaw do 4250 kg). Limit poza obszarem zabudowanym: 70 km/h (jednojezdniowa) / 80 km/h (dwujezdniowa, S, A).',
  ),
  carHeavyTrailerBE(
    id: 'car_heavy_trailer_be',
    label: 'Auto + przyczepa > 750 kg (zespół do 7 t)',
    requiredCategory: 'B+E',
    minAge: 18,
    maxSpeedKmh: 80,
    maxLengthMeters: 18.75,
    motorwayAllowed: true,
    expresswayAllowed: true,
    note:
        'Kat. B+E uprawnia do ciągnięcia przyczepy o DMC do 3,5 t (łączne DMC zespołu do 7000 kg) oraz ciągnika z przyczepami.',
  );

  final String id;
  final String label;
  final String requiredCategory;
  final int minAge;
  final int maxSpeedKmh;
  final double maxLengthMeters;
  final bool motorwayAllowed;
  final bool expresswayAllowed;
  final String note;

  const TractorVehiclePreset({
    required this.id,
    required this.label,
    required this.requiredCategory,
    required this.minAge,
    required this.maxSpeedKmh,
    required this.maxLengthMeters,
    required this.motorwayAllowed,
    required this.expresswayAllowed,
    required this.note,
  });
}

/// Wynik kalkulatora przepisów Kat. T i przyczep B/B+E.
@immutable
class TractorRulesEvaluation {
  final bool ageEligible;
  final int effectiveMaxSpeedKmh;
  final double maxLengthMeters;
  final bool canEnterHighways;
  final String statusSummary;

  const TractorRulesEvaluation({
    required this.ageEligible,
    required this.effectiveMaxSpeedKmh,
    required this.maxLengthMeters,
    required this.canEnterHighways,
    required this.statusSummary,
  });
}

/// Czysty kalkulator logiki egzaminacyjnej WORD dla Kat. T i przyczep B+E.
abstract final class TractorTrailerRulesCalculator {
  static TractorRulesEvaluation evaluate({
    required TractorVehiclePreset preset,
    required int driverAge,
    required bool carryingWorkCrewOnTrailer,
  }) {
    final ageEligible = driverAge >= preset.minAge;
    final canCarryCrew = preset == TractorVehiclePreset.tractorOneTrailer ||
        preset == TractorVehiclePreset.tractorTwoTrailers ||
        preset == TractorVehiclePreset.slowMovingVehicle;

    int speed = preset.maxSpeedKmh;
    if (carryingWorkCrewOnTrailer && canCarryCrew && speed > 20) {
      speed = 20;
    }

    final canEnterHighways =
        preset.motorwayAllowed && preset.expresswayAllowed;

    final String summary;
    if (!ageEligible) {
      summary =
          'Brak wymaganego wieku (${preset.minAge} lat) dla: ${preset.label}.';
    } else if (carryingWorkCrewOnTrailer && !canCarryCrew) {
      summary =
          'Przewóz drużyny roboczej na przyczepie nie dotyczy tego pojazdu.';
    } else if (carryingWorkCrewOnTrailer) {
      summary =
          'Z drużyną roboczą na przyczepie (max 5 osób na miejscach siedzących) limit prędkości spada do 20 km/h.';
    } else {
      summary =
          'Uprawnienia spełnione: max $speed km/h, max długość zestawu ${preset.maxLengthMeters.toStringAsFixed(preset.maxLengthMeters == 22.0 || preset.maxLengthMeters == 12.0 ? 0 : 2).replaceAll('.', ',')} m.';
    }

    return TractorRulesEvaluation(
      ageEligible: ageEligible,
      effectiveMaxSpeedKmh: speed,
      maxLengthMeters: preset.maxLengthMeters,
      canEnterHighways: canEnterHighways,
      statusSummary: summary,
    );
  }

  /// Ocenia dopuszczalność masową zestawu wg art. 62 PoRD oraz limitu 1,33:1
  /// dla przyczepy z hamulcem najazdowym (kat. B+E / pojazdy terenowe).
  static TrailerMassRatioEvaluation evaluateMassRatio({
    required int towingActualMassKg,
    required int trailerActualMassKg,
    required bool hasOverrunBrake,
    required bool isOffRoadOrBEHomologated,
  }) {
    final safeTowing = towingActualMassKg <= 0 ? 1 : towingActualMassKg;
    final ratio = trailerActualMassKg / safeTowing;
    final maxHomologationRatio =
        hasOverrunBrake && isOffRoadOrBEHomologated ? 1.33 : 1.0;

    // art. 62 ust. 1 pkt 1 PoRD: rzeczywista masa przyczepy <= RMC samochodu
    // osobowego / ciężarowego do 3,5 t (1:1). Wyjątek homologacyjny 1,33:1
    // dotyczy przyczep z hamulcem najazdowym przy odpowiedniej homologacji (np. B+E / terenowe).
    final bool pordRmcOk = trailerActualMassKg <= towingActualMassKg;
    final bool homologationOk = ratio <= maxHomologationRatio + 0.0001;

    final String verdict;
    if (pordRmcOk) {
      verdict =
          'ZGODNE Z ART. 62 PoRD (1:1): Rzeczywista masa przyczepy ($trailerActualMassKg kg) nie przekracza masy pojazdu ciągnącego ($towingActualMassKg kg).';
    } else if (hasOverrunBrake && isOffRoadOrBEHomologated && homologationOk) {
      verdict =
          'WARUNKOWO W LIMICIE HOMOLOGACJI 1,33:1 (B+E / terenowy): Stosunek ${ratio.toStringAsFixed(2).replaceAll('.', ',')} <= 1,33, jednak dla zwykłego auta <= 3,5 t art. 62 PoRD wymaga RMC przyczepy <= RMC auta!';
    } else {
      verdict =
          'PRZEKROCZONY STOSUNEK MASOWY (${ratio.toStringAsFixed(2).replaceAll('.', ',')}:1)! Zestaw niezgodny z art. 62 PoRD i warunkami hamulca najazdowego.';
    }

    return TrailerMassRatioEvaluation(
      ratio: ratio,
      maxAllowedRatio: maxHomologationRatio,
      isPordRmcCompliant: pordRmcOk,
      isHomologationCompliant: homologationOk,
      verdict: verdict,
    );
  }
}

/// Wynik kalkulatora stosunku DMC/RMC przyczepy do pojazdu ciągnącego (art. 62 PoRD).
@immutable
class TrailerMassRatioEvaluation {
  final double ratio;
  final double maxAllowedRatio;
  final bool isPordRmcCompliant;
  final bool isHomologationCompliant;
  final String verdict;

  const TrailerMassRatioEvaluation({
    required this.ratio,
    required this.maxAllowedRatio,
    required this.isPordRmcCompliant,
    required this.isHomologationCompliant,
    required this.verdict,
  });
}

/// Klasyfikacja homologacyjna przyczep (O1–O4) wg Rozporządzenia w sprawie warunków technicznych.
enum TrailerWeightClass {
  o1(
    id: 'o1',
    code: 'O1',
    title: 'O1 — Przyczepa lekka (DMC <= 0,75 t)',
    dmcRange: 'do 750 kg (0,75 t)',
    brakeSystem:
        'Brak obowiązku hamulca roboczego (chyba że konstrukcja/producent wymaga). Wymagane dodatkowe połączenie zabezpieczające (łańcuch/linka) na wypadek wypięcia.',
    licenseNote: 'Wystarczy Kat. B (zestaw do 4250 kg) lub Kat. T.',
  ),
  o2(
    id: 'o2',
    code: 'O2',
    title: 'O2 — Przyczepa średnia (0,75 t < DMC <= 3,5 t)',
    dmcRange: 'powyżej 750 kg do 3500 kg',
    brakeSystem:
        'Obowiązkowy hamulec roboczy (najczęściej najazdowy) + linka zrywna hamulca awaryjnego + hamulec postojowy.',
    licenseNote: 'Kat. B+E (lub Kat. B / Kod 96 przy odpowiednim DMC zespołu <= 3,5 t / 4,25 t) albo Kat. T.',
  ),
  o3(
    id: 'o3',
    code: 'O3',
    title: 'O3 — Przyczepa ciężka (3,5 t < DMC <= 10 t)',
    dmcRange: 'powyżej 3,5 t do 10 t',
    brakeSystem:
        'Hamulec najazdowy niedopuszczalny! Obowiązkowy ciągły hamulec pneumatyczny lub hydrauliczny (jedno- lub dwuprzewodowy z ABS).',
    licenseNote: 'Wymagana Kat. T (ciągnik rolniczy) lub Kat. C+E (samochód ciężarowy).',
  ),
  o4(
    id: 'o4',
    code: 'O4',
    title: 'O4 — Przyczepa bardzo ciężka (DMC > 10 t)',
    dmcRange: 'powyżej 10 t',
    brakeSystem:
        'Obowiązkowy dwuprzewodowy układ pneumatyczny (złącze żółte – sterujące, czerwone – zasilające) z systemem ABS/EBS oraz hamulec postojowy.',
    licenseNote: 'Wymagana Kat. T (zestaw rolniczy) lub Kat. C+E (transport drogowy).',
  );

  final String id;
  final String code;
  final String title;
  final String dmcRange;
  final String brakeSystem;
  final String licenseNote;

  const TrailerWeightClass({
    required this.id,
    required this.code,
    required this.title,
    required this.dmcRange,
    required this.brakeSystem,
    required this.licenseNote,
  });
}

/// Krok procedury bezpiecznego sprzęgania przyczepy z pojazdem.
@immutable
class CouplingChecklistStep {
  final int stepNumber;
  final String id;
  final String title;
  final String description;

  const CouplingChecklistStep({
    required this.stepNumber,
    required this.id,
    required this.title,
    required this.description,
  });
}

const List<CouplingChecklistStep> kTrailerCouplingSteps = [
  CouplingChecklistStep(
    stepNumber: 1,
    id: 'chocks',
    title: 'Kliny pod koła i hamulec postojowy przyczepy',
    description:
        'Podłóż kliny pod koła przyczepy i zaciągnij jej hamulec postojowy, aby nie stoczyła się podczas podjazdu pojazdu ciągnącego.',
  ),
  CouplingChecklistStep(
    stepNumber: 2,
    id: 'hitch',
    title: 'Sprzęg (zaczep kulowy / oczkowy) i koło podporowe',
    description:
        'Połącz zaczep z kulą haka lub sworzniem, upewnij się że zamek całkowicie się zatrzasnął (zabezpiecz zawleczką) i unieś koło podporowe do pozycji transportowej.',
  ),
  CouplingChecklistStep(
    stepNumber: 3,
    id: 'breakaway_cable',
    title: 'Linka zabezpieczająca hamulca najazdowego',
    description:
        'Przypnij linkę zrywną do stałego ucha przy haku lub ramie pojazdu (NIGDY nie owijaj jej luźno wokół samej kuli!). W przyczepie O1 bez hamulca zapnij łańcuch zabezpieczający.',
  ),
  CouplingChecklistStep(
    stepNumber: 4,
    id: 'electric_plug',
    title: 'Złącze elektryczne świateł (7-pin / 13-pin)',
    description:
        'Wepnij wtyczkę elektryczną do oporu i upewnij się, że przewód ma odpowiedni luz na zakrętach, ale nie ociera o nawierzchnię.',
  ),
  CouplingChecklistStep(
    stepNumber: 5,
    id: 'pneumatic_lines',
    title: 'Przewody pneumatyczne: żółty (sterujący) i czerwony (zasilający)',
    description:
        'W układzie dwuprzewodowym oczyść złącza i podłącz: przewód ŻÓŁTY (sterujący) oraz przewód CZERWONY (zasilający), a w układzie jednoprzewodowym przewód czarny. Sprawdź brak syczenia powietrza.',
  ),
  CouplingChecklistStep(
    stepNumber: 6,
    id: 'lights_test',
    title: 'Sprawdzenie świateł, wyjęcie klinów i próba hamulca',
    description:
        'Zweryfikuj działanie wszystkich świateł (pozycyjne, stop, kierunkowskazy, przeciwmgłowe tylne), zwolnij hamulec postojowy przyczepy, wyjmij kliny spod kół i wykonaj próbę hamowania tuż po ruszeniu.',
  ),
];

/// Element obowiązkowego wyposażenia ciągnika rolniczego i przyczepy.
@immutable
class _TractorEquipmentItem {
  final String id;
  final String title;
  final String details;
  final String wordTrap;
  final IconData icon;

  const _TractorEquipmentItem({
    required this.id,
    required this.title,
    required this.details,
    required this.wordTrap,
    required this.icon,
  });
}

const List<_TractorEquipmentItem> _mandatoryEquipmentItems = [
  _TractorEquipmentItem(
    id: 'slow_triangle',
    title: 'Tablica wyróżniająca (trójkąt ze ściętymi wierzchołkami)',
    details:
        'Obowiązkowa z tyłu ciągnika rolniczego i pojazdu wolnobieżnego (oraz na tyle ostatniej przyczepy w zespole). Czerwone odblaskowe obrzeże i pomarańczowy środek.',
    wordTrap:
        'Pułapka WORD: tablicę mocuje się z tyłu po lewej stronie lub na środku — nigdy z przodu pojazdu!',
    icon: Icons.warning_amber_rounded,
  ),
  _TractorEquipmentItem(
    id: 'mirrors',
    title: 'Lusterka zewnętrzne',
    details:
        'Co najmniej dwa lusterka (lub jedno po lewej w starszych konstrukcjach, lecz z przyczepą wymagane lusterka zapewniające pełną widoczność wzdłuż obu boków zestawu).',
    wordTrap:
        'Jeśli szerokość przyczepy zasłania widok, konieczne są wysięgniki poszerzające lusterka.',
    icon: Icons.flip_rounded,
  ),
  _TractorEquipmentItem(
    id: 'extinguisher_triangle',
    title: 'Gaśnica i trójkąt ostrzegawczy',
    details:
        'Ciągnik rolniczy musi posiadać sprawną gaśnicę (min. 1 kg środka gaśniczego ABC w łatwo dostępnym miejscu) oraz homologowany trójkąt ostrzegawczy.',
    wordTrap:
        'Apteczka jest zalecana, ale w pojeździe prywatnym/rolniczym to gaśnica i trójkąt są bezwzględnie obowiązkowe.',
    icon: Icons.fire_extinguisher_rounded,
  ),
  _TractorEquipmentItem(
    id: 'pneumatic_brakes',
    title: 'Układ hamulcowy pneumatyczny (1- i 2-przewodowy)',
    details:
        'Przyczepy rolnicze wykorzystują układ pneumatyczny jednoprzewodowy (złącze czarne) lub dwuprzewodowy (złącze żółte — sterujące oraz czerwone — zasilające).',
    wordTrap:
        'Przed ruszeniem zawsze sprawdź szczelność przewodów, ciśnienie w zbiornikach i działanie hamulców przyczepy!',
    icon: Icons.compress_rounded,
  ),
];

/// Specjalistyczny Moduł Kat. T (Ciągnik rolniczy i pojazd wolnobieżny) oraz Przyczep B / B+E.
class OskTractorTrailerModuleScreen extends ConsumerStatefulWidget {
  final TractorTrailerModuleSection initialSection;
  final void Function(String categoryCode)? onStartTraining;

  const OskTractorTrailerModuleScreen({
    super.key,
    this.initialSection = TractorTrailerModuleSection.permissions,
    this.onStartTraining,
  });

  @override
  ConsumerState<OskTractorTrailerModuleScreen> createState() =>
      _OskTractorTrailerModuleScreenState();
}

class _OskTractorTrailerModuleScreenState
    extends ConsumerState<OskTractorTrailerModuleScreen> {
  late TractorTrailerModuleSection _activeSection;
  TractorVehiclePreset _selectedPreset =
      TractorVehiclePreset.tractorTwoTrailers;
  int _driverAge = 16;
  bool _carryingWorkCrew = false;

  // Stan interaktywnych paneli bezpieczeństwa.
  bool _brakePedalsLockedTogether = true;
  bool _differentialLockEngaged = false;

  // Stan konfiguratora długości zestawu (0, 1, 2 lub 3 przyczepy).
  int _trailerCount = 2;

  // Stan klasyfikacji przyczep O1-O4 i kalkulatora art. 62 PoRD.
  TrailerWeightClass _selectedTrailerClass = TrailerWeightClass.o2;
  int _towingMassKg = 1800;
  int _trailerMassKg = 1500;
  bool _hasOverrunBrake = true;
  bool _isOffRoadOrBEHomologated = true;

  // Stan checklisty sprzęgania przyczepy (6 kroków).
  final Set<String> _checkedCouplingSteps = <String>{};

  // Stan szybkiego sprawdzianu wiedzy (indeks pytania -> wybrana odpowiedź).
  final Map<int, int> _quickQuizAnswers = <int, int>{};

  String? _launchingCategory;

  @override
  void initState() {
    super.initState();
    _activeSection = widget.initialSection;
  }

  Duration _animDuration(bool reduceMotion) =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

  void _selectSection(TractorTrailerModuleSection section) {
    if (_activeSection == section) return;
    HapticService.selectionClick();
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
          categoryCode == 'B' ? LicenseCategory.b : LicenseCategory.t;
      final ids = chosen.map((q) => q.id).toList(growable: false);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: licenseEnum.legacyIndex,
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
            'Omów najważniejsze przepisy WORD dla Kategorii T (ciągnik rolniczy '
            'i pojazd wolnobieżny z przyczepami) oraz przyczep B/B+E: wiek 16 lat, '
            'limity 30 km/h i 25 km/h, zakaz D-9/D-7, spięte pedały hamulca na drodze '
            'publicznej, długość zestawu 22 m z dwiema przyczepami i przewóz drużyny roboczej.',
        isYesNo: false,
        answerOptions: [
          'Ciągnik rolniczy (także z przyczepą) max 30 km/h; pojazd wolnobieżny max 25 km/h.',
          'Zespół ciągnika z dwiema przyczepami max 22 m; na drodze publicznej pedały hamulca MUSZĄ być spięte.',
          'Zakaz wjazdu na autostrady D-9 i drogi ekspresowe D-7; drużyna robocza max 5 osób do 20 km/h.',
        ],
        correctAnswer:
            'Kat. T od 16 lat: max 30 km/h (25 km/h wolnobieżny), zestaw do 22 m, spięte pedały hamulca.',
        thematicCategory: 'Kategoria T i Przyczepy B+E — Przepisy WORD',
        explanationPl:
            'Prawo o ruchu drogowym oraz Rozporządzenie w sprawie warunków technicznych pojazdów.',
        licenseCode: 'T',
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.digit1) {
      _selectSection(TractorTrailerModuleSection.permissions);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2) {
      _selectSection(TractorTrailerModuleSection.equipment);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3) {
      _selectSection(TractorTrailerModuleSection.trailerRules);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit4) {
      _selectSection(TractorTrailerModuleSection.training);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyI) {
      _openAiInstructor();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      final next = (_activeSection.index + 1) %
          TractorTrailerModuleSection.values.length;
      _selectSection(TractorTrailerModuleSection.values[next]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      final prev = (_activeSection.index -
              1 +
              TractorTrailerModuleSection.values.length) %
          TractorTrailerModuleSection.values.length;
      _selectSection(TractorTrailerModuleSection.values[prev]);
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
                    Icons.agriculture_rounded,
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
                        'Moduł Kat. T i Przyczepy B+E',
                        style: AppTypography.titleMedium
                            .copyWith(color: c.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Ciągnik rolniczy, pojazd wolnobieżny, zespół 22 m i B/B+E',
                        style: AppTypography.bodySmall
                            .copyWith(color: c.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton.icon(
                  key: const Key('tractor_ai_instructor_button'),
                  onPressed: _openAiInstructor,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('AI Instruktor'),
                  style: TextButton.styleFrom(
                    foregroundColor: c.primary,
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  key: const Key('tractor_start_training_button'),
                  onPressed: _launchingCategory == 'T'
                      ? null
                      : () => _startCategoryTraining('T'),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Trenuj Kat. T'),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildSectionTabs(c, animDur),
              Expanded(
                child: AnimatedSwitcher(
                  duration: animDur,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeOutCubic,
                  child: KeyedSubtree(
                    key: ValueKey(_activeSection),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1180),
                          child: _buildActiveSection(c, animDur),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTabs(AppColorExtension c, Duration animDur) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.card,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: TractorTrailerModuleSection.values.map((section) {
                final selected = section == _activeSection;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    key: Key('tractor_tab_${section.id}'),
                    onTap: () => _selectSection(section),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: animDur,
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? c.primary : c.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? c.primary : c.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            section.icon,
                            size: 18,
                            color: selected ? Colors.white : c.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            section.shortLabel,
                            style: AppTypography.labelLarge.copyWith(
                              color: selected ? Colors.white : c.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveSection(AppColorExtension c, Duration animDur) {
    switch (_activeSection) {
      case TractorTrailerModuleSection.permissions:
        return _buildPermissionsAndLimitsSection(c, animDur);
      case TractorTrailerModuleSection.equipment:
        return _buildEquipmentAndBrakesSection(c, animDur);
      case TractorTrailerModuleSection.trailerRules:
        return _buildTrailerAndCrewSection(c, animDur);
      case TractorTrailerModuleSection.training:
        return _buildTrainingSection(c);
    }
  }

  Widget _buildPermissionsAndLimitsSection(
    AppColorExtension c,
    Duration animDur,
  ) {
    final eval = TractorTrailerRulesCalculator.evaluate(
      preset: _selectedPreset,
      driverAge: _driverAge,
      carryingWorkCrewOnTrailer: _carryingWorkCrew,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeaderCard(
          title: 'Uprawnienia Kat. T (od 16 lat) oraz Limity Prędkości WORD',
          subtitle:
              'Sprawdź wymagany wiek, maksymalną prędkość (30 km/h ciągnik, 25 km/h pojazd wolnobieżny) oraz zakazy wjazdu na autostrady D-9 i drogi ekspresowe D-7.',
          icon: Icons.agriculture_rounded,
          accent: c.primary,
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            final controls = _buildCalculatorControls(c);
            final result = _buildCalculatorResult(c, eval, animDur);
            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: controls),
                  const SizedBox(width: 16),
                  Expanded(flex: 5, child: result),
                ],
              );
            }
            return Column(
              children: [
                controls,
                const SizedBox(height: 16),
                result,
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _buildCategoryComparisonCards(c),
      ],
    );
  }

  Widget _buildCalculatorControls(AppColorExtension c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wybierz pojazd lub zestaw',
            style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: TractorVehiclePreset.values.map((preset) {
              final selected = preset == _selectedPreset;
              return ChoiceChip(
                key: Key('tractor_preset_${preset.id}'),
                label: Text(preset.label),
                selected: selected,
                onSelected: (_) {
                  HapticService.selectionClick();
                  setState(() => _selectedPreset = preset);
                },
                selectedColor: c.primary.withValues(alpha: 0.18),
                labelStyle: AppTypography.labelMedium.copyWith(
                  color: selected ? c.primary : c.textPrimary,
                ),
                side: BorderSide(
                  color: selected ? c.primary : c.border,
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Wiek kursanta / kierowcy',
                style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: c.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$_driverAge lat',
                  style: AppTypography.labelLarge.copyWith(color: c.primary),
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('tractor_age_slider'),
            value: _driverAge.toDouble(),
            min: 14,
            max: 24,
            divisions: 10,
            label: '$_driverAge lat',
            onChanged: (val) => setState(() => _driverAge = val.round()),
          ),
          const SizedBox(height: 8),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              key: const Key('tractor_work_crew_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Przewóz drużyny roboczej na przyczepie',
                style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
              ),
              subtitle: Text(
                'Wyjątek od zakazu przewozu osób na przyczepie (max 5 osób na miejscach siedzących)',
                style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
              ),
              value: _carryingWorkCrew,
              onChanged: (val) {
                HapticService.selectionClick();
                setState(() => _carryingWorkCrew = val);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorResult(
    AppColorExtension c,
    TractorRulesEvaluation eval,
    Duration animDur,
  ) {
    final statusColor = eval.ageEligible ? c.success : c.error;
    final statusBg = eval.ageEligible ? c.successSurface : c.errorSurface;

    return AnimatedContainer(
      duration: animDur,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: statusColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  eval.ageEligible
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: statusColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    eval.statusSummary,
                    style: AppTypography.bodyMedium.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _MetricRow(
            label: 'Wymagana kategoria',
            value: _selectedPreset.requiredCategory,
            valueColor: c.primary,
          ),
          _MetricRow(
            label: 'Minimalny wiek',
            value: '${_selectedPreset.minAge} lat',
            valueColor: eval.ageEligible ? c.textPrimary : c.error,
          ),
          _MetricRow(
            label: 'Maksymalna prędkość w Polsce',
            value: '${eval.effectiveMaxSpeedKmh} km/h',
            valueColor: c.warning,
          ),
          _MetricRow(
            label: 'Maksymalna długość zestawu',
            value:
                '${eval.maxLengthMeters.toStringAsFixed(eval.maxLengthMeters == 22.0 || eval.maxLengthMeters == 12.0 ? 0 : 2).replaceAll('.', ',')} m',
            valueColor: c.textPrimary,
          ),
          _MetricRow(
            label: 'Wjazd na autostradę (D-9) i ekspresówkę (D-7)',
            value: eval.canEnterHighways ? 'DOZWOLONY' : 'ZAKAZ WJAZDU',
            valueColor: eval.canEnterHighways ? c.success : c.error,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _selectedPreset.note,
              style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryComparisonCards(AppColorExtension c) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 880;
        final cards = [
          _PermissionCard(
            badge: 'Kat. T',
            age: 'od 16 lat',
            color: c.primary,
            bullets: const [
              'Ciągnik rolniczy z przyczepą (lub dwiema przyczepami).',
              'Pojazd wolnobieżny z przyczepą (lub przyczepami).',
              'Wszystkie pojazdy kategorii AM (motorower, czterokołowiec lekki).',
              'Prędkość: ciągnik 30 km/h, wolnobieżny 25 km/h.',
            ],
          ),
          _PermissionCard(
            badge: 'Kat. B',
            age: 'od 18 lat',
            color: c.secondary,
            bullets: const [
              'Samochód do 3,5 t + przyczepa lekka (<= 750 kg) -> zestaw do 4250 kg.',
              'Przyczepa inna niż lekka: łączne DMC zespołu <= 3,5 t (lub 4250 kg z kodem 96).',
              'W Polsce uprawnia też do ciągnika rolniczego solo lub z przyczepą lekką!',
            ],
          ),
          _PermissionCard(
            badge: 'Kat. B+E',
            age: 'od 18 lat',
            color: c.success,
            bullets: const [
              'Pojazd kat. B + przyczepa o DMC do 3,5 t (zestaw do 7000 kg).',
              'W Polsce uprawnia do kierowania ciągnikiem rolniczym z przyczepami oraz pojazdem wolnobieżnym z przyczepami.',
              'Limit poza obszarem zabudowanym: 70 km/h / 80 km/h.',
            ],
          ),
        ];

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
              const SizedBox(width: 12),
              Expanded(child: cards[2]),
            ],
          );
        }
        return Column(
          children: [
            cards[0],
            const SizedBox(height: 12),
            cards[1],
            const SizedBox(height: 12),
            cards[2],
          ],
        );
      },
    );
  }

  Widget _buildEquipmentAndBrakesSection(
    AppColorExtension c,
    Duration animDur,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeaderCard(
          title: 'Oznakowanie, Wyposażenie Obowiązkowe i Mechanizmy Ciągnika',
          subtitle:
              'Krytyczne wymagania techniczne na egzaminie WORD: spięte pedały hamulca na drodze publicznej, blokada mechanizmu różnicowego oraz tablica wyróżniająca.',
          icon: Icons.build_circle_rounded,
          accent: c.warning,
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 860;
            final pedalsCard = _buildBrakePedalsCard(c, animDur);
            final diffCard = _buildDifferentialLockCard(c, animDur);
            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: pedalsCard),
                  const SizedBox(width: 16),
                  Expanded(child: diffCard),
                ],
              );
            }
            return Column(
              children: [
                pedalsCard,
                const SizedBox(height: 16),
                diffCard,
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _buildSlowVehiclePlateCard(c),
        const SizedBox(height: 16),
        _buildTrailerClassesCard(c, animDur),
        const SizedBox(height: 16),
        _buildCouplingProcedureCard(c, animDur),
        const SizedBox(height: 16),
        _buildOversizedHarvestHeaderCard(c),
        const SizedBox(height: 16),
        ..._mandatoryEquipmentItems.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              key: Key('tractor_equipment_${item.id}'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: c.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: AppTypography.titleSmall
                              .copyWith(color: c.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.details,
                          style: AppTypography.bodyMedium
                              .copyWith(color: c.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: c.warningSurface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.wordTrap,
                            style: AppTypography.bodySmall.copyWith(
                              color: c.textPrimary,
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
          ),
        ),
      ],
    );
  }

  Widget _buildBrakePedalsCard(AppColorExtension c, Duration animDur) {
    final safeOnRoad = _brakePedalsLockedTogether;
    final accent = safeOnRoad ? c.success : c.error;
    final surface = safeOnRoad ? c.successSurface : c.errorSurface;

    return AnimatedContainer(
      duration: animDur,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.link_rounded, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Rozłączane pedały hamulca (lewe / prawe koło)',
                  style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              key: const Key('tractor_brake_pedals_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                _brakePedalsLockedTogether
                    ? 'Pedały SPIĘTE razem (łącznik zablokowany)'
                    : 'Pedały ROZPIĘTE (hamowanie niezależne)',
                style: AppTypography.labelLarge.copyWith(color: accent),
              ),
              value: _brakePedalsLockedTogether,
              onChanged: (val) {
                HapticService.mediumImpact();
                setState(() => _brakePedalsLockedTogether = val);
              },
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              safeOnRoad
                  ? 'PRAWIDŁOWO NA DRODZE PUBLICZNEJ: Podczas jazdy po drodze publicznej pedały hamulca lewego i prawego koła MUSZĄ być spięte razem!'
                  : 'NIEBEZPIECZNE NA DRODZE PUBLICZNEJ! Rozpięte pedały służą wyłącznie do ciasnego zawracania w polu przy małej prędkości. Na drodze publicznej grożą gwałtownym zarzuceniem zestawu!',
              style: AppTypography.bodySmall.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDifferentialLockCard(AppColorExtension c, Duration animDur) {
    final color = _differentialLockEngaged ? c.warning : c.success;
    final surface =
        _differentialLockEngaged ? c.warningSurface : c.successSurface;

    return AnimatedContainer(
      duration: animDur,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.settings_rounded, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Blokada mechanizmu różnicowego',
                  style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              key: const Key('tractor_diff_lock_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                _differentialLockEngaged
                    ? 'Blokada ZAŁĄCZONA (jazda na wprost w błocie)'
                    : 'Blokada WYŁĄCZONA (droga twarda i zakręty)',
                style: AppTypography.labelLarge.copyWith(color: color),
              ),
              value: _differentialLockEngaged,
              onChanged: (val) {
                HapticService.selectionClick();
                setState(() => _differentialLockEngaged = val);
              },
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _differentialLockEngaged
                  ? 'UWAGA: Z włączoną blokadą NIE WOLNO skręcać ani jechać po twardej nawierzchni (grozi utratą sterowności i uszkodzeniem półosi)!'
                  : 'Tryb normalnej jazdy po drodze publicznej i na zakrętach. Mechanizm różnicowy wyrównuje prędkość kół.',
              style: AppTypography.bodySmall.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlowVehiclePlateCard(AppColorExtension c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            height: 76,
            child: CustomPaint(
              key: const Key('tractor_slow_triangle_painter'),
              painter: _SlowVehicleTrianglePainter(),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tablica wyróżniająca pojazdy wolnobieżne i ciągniki rolnicze',
                  style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Trójkąt równoboczny ze ściętymi wierzchołkami (pomarańczowy środek fluorescencyjny + czerwone odblaskowe obrzeże). Umieszcza się ją z tyłu ciągnika / ostatniej przyczepy na wysokości od 0,25 m do 1,50 m.',
                  style:
                      AppTypography.bodySmall.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrailerClassesCard(AppColorExtension c, Duration animDur) {
    final selected = _selectedTrailerClass;
    return AnimatedContainer(
      duration: animDur,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.category_rounded, color: c.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Klasyfikacja przyczep (O1–O4) i obowiązkowe hamulce',
                  style:
                      AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: TrailerWeightClass.values.map((cls) {
              final isSelected = cls == selected;
              return ChoiceChip(
                key: Key('tractor_trailer_class_${cls.id}'),
                label: Text('${cls.code} (${cls.dmcRange})'),
                selected: isSelected,
                onSelected: (_) {
                  HapticService.selectionClick();
                  setState(() => _selectedTrailerClass = cls);
                },
                selectedColor: c.primary.withValues(alpha: 0.18),
                labelStyle: AppTypography.labelMedium.copyWith(
                  color: isSelected ? c.primary : c.textPrimary,
                ),
                side: BorderSide(
                  color: isSelected ? c.primary : c.border,
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selected.title,
                  style:
                      AppTypography.titleSmall.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Układ hamulcowy: ${selected.brakeSystem}',
                  style:
                      AppTypography.bodySmall.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Uprawnienia: ${selected.licenseNote}',
                  style: AppTypography.bodySmall.copyWith(
                    color: c.primary,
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

  Widget _buildCouplingProcedureCard(AppColorExtension c, Duration animDur) {
    final allChecked =
        _checkedCouplingSteps.length == kTrailerCouplingSteps.length;

    return AnimatedContainer(
      duration: animDur,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: allChecked ? c.success.withValues(alpha: 0.6) : c.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.checklist_rounded, color: c.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Zasady sprzęgania przyczepy z ciągnikiem / samochodem krok po kroku',
                  style:
                      AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: allChecked ? c.successSurface : c.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_checkedCouplingSteps.length}/${kTrailerCouplingSteps.length}',
                  style: AppTypography.labelMedium.copyWith(
                    color: allChecked ? c.success : c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...kTrailerCouplingSteps.map((step) {
            final checked = _checkedCouplingSteps.contains(step.id);
            return Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: Key('tractor_coupling_step_${step.id}'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: checked,
                onChanged: (val) {
                  HapticService.selectionClick();
                  setState(() {
                    if (val ?? false) {
                      _checkedCouplingSteps.add(step.id);
                    } else {
                      _checkedCouplingSteps.remove(step.id);
                    }
                  });
                },
                title: Text(
                  'Krok ${step.stepNumber}: ${step.title}',
                  style: AppTypography.titleSmall.copyWith(
                    color: c.textPrimary,
                    decoration:
                        checked ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(
                  step.description,
                  style:
                      AppTypography.bodySmall.copyWith(color: c.textSecondary),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOversizedHarvestHeaderCard(AppColorExtension c) {
    return Container(
      key: const Key('tractor_oversized_header_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.straighten_rounded, color: c.warning),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pojazdy ponadgabarytowe i maszyny rolnicze z hederem',
                  style:
                      AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _BulletLine(
            text:
                'Obowiązkowy demontaż hedera (zespołu żniwnego): przed wjazdem kombajnem na drogę publiczną należy bezwzględnie zdemontować heder i przewozić go na specjalnym wózku transportowym, a ostre części robocze osłonić.',
          ),
          const _BulletLine(
            text:
                'Próg szerokości 2,55 m (standardowy limit pojazdu drogowego, chłodnia 2,60 m): przekroczenie 2,55 m wymaga dodatkowych świateł obrysowych i oznakowania wystających elementów.',
          ),
          const _BulletLine(
            text:
                'Próg szerokości 3,00 m i zezwolenia (art. 64 PoRD): dla maszyn rolniczych i pojazdów wolnobieżnych powyżej 3,00 m szerokości przejazd drogą publiczną wymaga zezwolenia na przejazd pojazdu nienormatywnego (kat. I–V) oraz ostrzegawczego światła błyskowego barwy żółtej.',
          ),
        ],
      ),
    );
  }

  Widget _buildTrailerAndCrewSection(AppColorExtension c, Duration animDur) {
    final bool legalTrailerCount = _trailerCount <= 2;
    final double allowedLength = _trailerCount == 0
        ? 12.0
        : _trailerCount == 1
            ? 18.75
            : 22.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeaderCard(
          title: 'Długość Zestawu (22 m), Przewóz Osób i Przyczepy B / B+E',
          subtitle:
              'Dopuszczalna liczba przyczep ciągnika rolniczego, warunki wyjątkowego przewozu drużyny roboczej oraz zasady sprzęgania i mas przyczep Kat. B/B+E.',
          icon: Icons.rv_hookup_rounded,
          accent: c.secondary,
        ),
        const SizedBox(height: 16),
        AnimatedContainer(
          duration: animDur,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: legalTrailerCount
                  ? c.border
                  : c.error.withValues(alpha: 0.6),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Konfigurator długości zestawu ciągnika rolniczego',
                style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [0, 1, 2, 3].map((count) {
                  final selected = _trailerCount == count;
                  final label = count == 0
                      ? 'Sam ciągnik (12 m)'
                      : count == 1
                          ? '1 przyczepa (18,75 m)'
                          : count == 2
                              ? '2 przyczepy (22 m)'
                              : '3 przyczepy (ZAKAZ)';
                  return ChoiceChip(
                    key: Key('tractor_trailer_count_$count'),
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) {
                      HapticService.selectionClick();
                      setState(() => _trailerCount = count);
                    },
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: legalTrailerCount ? c.successSurface : c.errorSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  legalTrailerCount
                      ? 'DOZWOLONY ZESTAW: Maksymalna dopuszczalna długość wynosi ${allowedLength.toStringAsFixed(allowedLength == 18.75 ? 2 : 0).replaceAll('.', ',')} m.'
                      : 'ZABRONIONE! Ciągnik rolniczy może ciągnąć maksymalnie 2 przyczepy (łączna długość do 22 m). Zespół z 3 przyczepami nie może wyjechać na drogę publiczną.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.groups_rounded, color: c.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Zakaz przewozu osób na przyczepie (wyjątek: drużyna robocza — art. 63 PoRD)',
                      style: AppTypography.titleMedium
                          .copyWith(color: c.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Co do zasady przewóz osób na przyczepie ciągniętej przez ciągnik rolniczy jest ZABRONIONY. Wyjątkiem (art. 63 ust. 3 PoRD) jest przewóz drużyny roboczej (konwojentów / robotników rolnych) pod łącznym spełnieniem warunków:',
                style: AppTypography.bodyMedium.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: 10),
              const _BulletLine(
                text: 'Maksymalnie 5 osób na jednej przyczepie w skrzyni ładunkowej (wyłącznie na bezpiecznych miejscach siedzących, oddalonych od ładunku).',
              ),
              const _BulletLine(
                text: 'Wysokość burt przyczepy co najmniej 1,10 m (zabezpieczenie przed wypadnięciem).',
              ),
              const _BulletLine(
                text: 'Prędkość zespołu nie może przekraczać 20 km/h.',
              ),
              const _BulletLine(
                text: 'Całkowity zakaz przewożenia osób na dyszlu, błotnikach, na ładunku lub w pozycji stojącej.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildMassRatioCalculatorCard(c, animDur),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.directions_car_rounded, color: c.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Jazda z przyczepą w Kat. B oraz B+E',
                      style: AppTypography.titleMedium
                          .copyWith(color: c.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const _BulletLine(
                text: 'Hamulec najazdowy i linka zabezpieczająca: przed ruszeniem zaczep linkę hamulca awaryjnego do stałego ucha przy haku (nigdy nie owijaj wokół samej kuli!).',
              ),
              const _BulletLine(
                text: 'Rozkład masy: ładunek układaj nad osią przyczepy; właściwy nacisk na kulę haka to ok. 4–7% DMC przyczepy (zbyt mały nacisk powoduje wężykowanie!).',
              ),
              const _BulletLine(
                text: 'Limity prędkości zespołu samochód + przyczepa: 50 km/h (obszar zabudowany), 70 km/h (poza zabudowanym jednojezdniowa), 80 km/h (dwujezdniowa, ekspresowa, autostrada).',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMassRatioCalculatorCard(
    AppColorExtension c,
    Duration animDur,
  ) {
    final massEval = TractorTrailerRulesCalculator.evaluateMassRatio(
      towingActualMassKg: _towingMassKg,
      trailerActualMassKg: _trailerMassKg,
      hasOverrunBrake: _hasOverrunBrake,
      isOffRoadOrBEHomologated: _isOffRoadOrBEHomologated,
    );

    final Color accent = massEval.isPordRmcCompliant
        ? c.success
        : massEval.isHomologationCompliant
            ? c.warning
            : c.error;
    final Color surface = massEval.isPordRmcCompliant
        ? c.successSurface
        : massEval.isHomologationCompliant
            ? c.warningSurface
            : c.errorSurface;

    return AnimatedContainer(
      key: const Key('tractor_mass_ratio_card'),
      duration: animDur,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.balance_rounded, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Stosunek mas przyczepy i pojazdu ciągnącego (art. 62 PoRD)',
                  style:
                      AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Rzeczywista masa całkowita (RMC) przyczepy ciągniętej przez samochód osobowy / ciężarowy do 3,5 t nie może przekraczać RMC pojazdu ciągnącego (1:1). Dla przyczepy z hamulcem najazdowym przy B+E / pojazdach terenowych homologacyjny próg wynosi max 1,33:1.',
            style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rzeczywista masa pojazdu ciągnącego',
                style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
              ),
              Text(
                '$_towingMassKg kg',
                style: AppTypography.labelLarge.copyWith(color: c.primary),
              ),
            ],
          ),
          Slider(
            key: const Key('tractor_towing_mass_slider'),
            value: _towingMassKg.toDouble(),
            min: 1000,
            max: 3500,
            divisions: 25,
            label: '$_towingMassKg kg',
            onChanged: (v) => setState(() => _towingMassKg = v.round()),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rzeczywista masa przyczepy',
                style: AppTypography.labelLarge.copyWith(color: c.textPrimary),
              ),
              Text(
                '$_trailerMassKg kg',
                style: AppTypography.labelLarge.copyWith(color: accent),
              ),
            ],
          ),
          Slider(
            key: const Key('tractor_trailer_mass_slider'),
            value: _trailerMassKg.toDouble(),
            min: 500,
            max: 3500,
            divisions: 30,
            label: '$_trailerMassKg kg',
            onChanged: (v) => setState(() => _trailerMassKg = v.round()),
          ),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              key: const Key('tractor_overrun_brake_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Przyczepa z hamulcem najazdowym (homologacja B+E / terenowy 1,33:1)',
                style: AppTypography.bodyMedium.copyWith(color: c.textPrimary),
              ),
              value: _hasOverrunBrake && _isOffRoadOrBEHomologated,
              onChanged: (val) {
                HapticService.selectionClick();
                setState(() {
                  _hasOverrunBrake = val;
                  _isOffRoadOrBEHomologated = val;
                });
              },
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              massEval.verdict,
              style: AppTypography.bodySmall.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrainingSection(AppColorExtension c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeaderCard(
          title: 'Trening Pytań Specjalistycznych Kat. T (Baza Ministerstwa)',
          subtitle:
              'Uruchom oficjalne pytania egzaminacyjne WORD dla Kategorii T lub powtórz pytania z jazdy z przyczepą (Kat. B).',
          icon: Icons.quiz_rounded,
          accent: c.primary,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ściąga liczbowych pewniaków WORD Kat. T / B+E',
                style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _FactBadge(label: 'Minimalny wiek', value: '16 lat'),
                  _FactBadge(label: 'Max ciągnik rolniczy', value: '30 km/h'),
                  _FactBadge(label: 'Max pojazd wolnobieżny', value: '25 km/h'),
                  _FactBadge(label: 'Z drużyną roboczą', value: '20 km/h (5 os.)'),
                  _FactBadge(label: 'Ciągnik + 2 przyczepy', value: '22 m'),
                  _FactBadge(label: 'Pedały hamulca na drodze', value: 'Spięte'),
                  _FactBadge(label: 'Klasy przyczep', value: 'O1 <= 0,75 t | O2 <= 3,5 t'),
                  _FactBadge(label: 'Stosunek mas (art. 62)', value: '1:1 RMC (1,33:1 B+E)'),
                  _FactBadge(label: 'Przewód pneumatyczny', value: 'Żółty ster. / Czerwony zas.'),
                  _FactBadge(label: 'Szerokość z zezwoleniem', value: '> 2,55 m / > 3,00 m'),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    key: const Key('tractor_training_card_btn_t'),
                    onPressed: _launchingCategory == 'T'
                        ? null
                        : () => _startCategoryTraining('T'),
                    icon: const Icon(Icons.agriculture_rounded),
                    label: const Text('Rozpocznij trening pytań Kat. T'),
                    style: FilledButton.styleFrom(
                      backgroundColor: c.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(220, 52),
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const Key('tractor_training_card_btn_b'),
                    onPressed: _launchingCategory == 'B'
                        ? null
                        : () => _startCategoryTraining('B'),
                    icon: const Icon(Icons.rv_hookup_rounded),
                    label: const Text('Pytania Kat. B (przyczepy)'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(200, 52),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildQuickWordQuizCard(c),
      ],
    );
  }

  Widget _buildQuickWordQuizCard(AppColorExtension c) {
    final int answeredCount = _quickQuizAnswers.length;
    final int correctCount = _quickQuizAnswers.entries
        .where((e) => _kTractorWordQuickQuiz[e.key].correctIndex == e.value)
        .length;

    return Container(
      key: const Key('tractor_quick_quiz_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Szybki sprawdzian wiedzy WORD (Kat. T / B+E)',
                  style:
                      AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: c.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Wynik: $correctCount / ${_kTractorWordQuickQuiz.length} (odp. $answeredCount)',
                  style: AppTypography.labelMedium.copyWith(color: c.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(_kTractorWordQuickQuiz.length, (qIdx) {
            final q = _kTractorWordQuickQuiz[qIdx];
            final selected = _quickQuizAnswers[qIdx];
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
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
                      '${qIdx + 1}. ${q.question}',
                      style: AppTypography.titleSmall
                          .copyWith(color: c.textPrimary),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(q.options.length, (optIdx) {
                        final isChosen = selected == optIdx;
                        final isCorrect = optIdx == q.correctIndex;
                        Color bg = c.card;
                        Color border = c.border;
                        if (selected != null) {
                          if (isCorrect) {
                            bg = c.successSurface;
                            border = c.success;
                          } else if (isChosen) {
                            bg = c.errorSurface;
                            border = c.error;
                          }
                        }
                        return InkWell(
                          key: Key('tractor_quiz_${qIdx}_opt_$optIdx'),
                          onTap: () {
                            HapticService.selectionClick();
                            setState(() => _quickQuizAnswers[qIdx] = optIdx);
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: border),
                            ),
                            child: Text(
                              q.options[optIdx],
                              style: AppTypography.bodySmall.copyWith(
                                color: c.textPrimary,
                                fontWeight: isChosen
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    if (selected != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        q.explanation,
                        style: AppTypography.bodySmall
                            .copyWith(color: c.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

@immutable
class _TractorWordQuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const _TractorWordQuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

const List<_TractorWordQuizQuestion> _kTractorWordQuickQuiz = [
  _TractorWordQuizQuestion(
    question:
        'Do jakiej kategorii homologacyjnej należy przyczepa o DMC 2500 kg i jaki hamulec musi posiadać?',
    options: [
      'O1 — nie wymaga hamulca roboczego',
      'O2 (0,75–3,5 t) — obowiązkowy hamulec roboczy (np. najazdowy) i linka awaryjna',
      'O3 — obowiązkowy hamulec pneumatyczny dwuprzewodowy',
    ],
    correctIndex: 1,
    explanation:
        'Przyczepy o DMC powyżej 0,75 t do 3,5 t to kategoria O2; muszą mieć hamulec roboczy (najazdowy lub ciągły), postojowy oraz linkę zabezpieczającą.',
  ),
  _TractorWordQuizQuestion(
    question:
        'W dwuprzewodowym układzie pneumatycznym przyczepy rolniczej który przewód jest sterujący, a który zasilający?',
    options: [
      'Żółty — sterujący, Czerwony — zasilający',
      'Czerwony — sterujący, Żółty — zasilający',
      'Czarny — sterujący, Niebieski — zasilający',
    ],
    correctIndex: 0,
    explanation:
        'W układzie dwuprzewodowym przewód ŻÓŁTY pełni funkcję sterującą (przekazuje sygnał ciśnienia z pedału hamulca), a CZERWONY zasilającą.',
  ),
  _TractorWordQuizQuestion(
    question:
        'Jaki jest maksymalny stosunek rzeczywistej masy całkowitej przyczepy do RMC samochodu osobowego wg art. 62 PoRD?',
    options: [
      'RMC przyczepy nie może przekraczać RMC pojazdu ciągnącego (1:1)',
      'RMC przyczepy może wynosić do 200% RMC samochodu',
      'Nie ma żadnego ograniczenia masowego',
    ],
    correctIndex: 0,
    explanation:
        'Zgodnie z art. 62 ust. 1 pkt 1 PoRD rzeczywista masa całkowita przyczepy ciągniętej przez samochód osobowy/ciężarowy do 3,5 t nie może przekraczać RMC pojazdu ciągnącego (wyjątek homologacyjny 1,33:1 dotyczy konstrukcji przyczep z hamulcem najazdowym przy B+E/terenowych).',
  ),
  _TractorWordQuizQuestion(
    question:
        'Jaką maksymalną prędkość może rozwinąć ciągnik rolniczy przewożący drużynę roboczą na przyczepie (art. 63 PoRD)?',
    options: [
      '30 km/h dla max 8 osób',
      '20 km/h dla max 5 osób na miejscach siedzących w skrzyni ładunkowej',
      '25 km/h bez limitu osób',
    ],
    correctIndex: 1,
    explanation:
        'Art. 63 PoRD zezwala na przewóz drużyny roboczej na przyczepie ciągnika do 5 osób w skrzyni na miejscach siedzących (burty min. 1,10 m) z prędkością max 20 km/h.',
  ),
  _TractorWordQuizQuestion(
    question:
        'Co należy zrobić z hederem (zespołem żniwnym) kombajnu przed wyjazdem na drogę publiczną?',
    options: [
      'Można jechać z zamontowanym hederem, jeśli włączone są światła awaryjne',
      'Bezwzględnie zdemontować heder i przewozić go na wózku transportowym',
      'Wystarczy podnieść heder na wysokość 1,5 m',
    ],
    correctIndex: 1,
    explanation:
        'Zespół żniwny (heder) musi zostać zdemontowany przed wyjazdem na drogę publiczną i przewożony na wózku transportowym, a powyżej 3,00 m szerokości wymagane jest zezwolenie na pojazd nienormatywny.',
  ),
  _TractorWordQuizQuestion(
    question:
        'W jakiej kolejności prawidłowo wykonujesz sprzęganie przyczepy z pojazdem?',
    options: [
      'Najpierw zdejmij kliny, potem podepnij światła i na końcu zaczep dyszel',
      'Kliny pod koła -> sprzęg/zaczep -> linka zabezpieczająca -> złącze elektryczne -> przewody pneumatyczne -> sprawdzenie świateł i wyjęcie klinów',
      'Owiń linkę hamulca najazdowego wokół kuli haka i nie podkładaj klinów',
    ],
    correctIndex: 1,
    explanation:
        'Bezpieczne sprzęganie zawsze zaczyna się od zabezpieczenia przyczepy klinami, a kończy kontrolą wszystkich świateł, wyjęciem klinów i próbą hamulca.',
  ),
];

class _SectionHeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;

  const _SectionHeaderCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleLarge.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style:
                      AppTypography.bodyMedium.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MetricRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(color: c.textSecondary),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: AppTypography.titleSmall.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final String badge;
  final String age;
  final Color color;
  final List<String> bullets;

  const _PermissionCard({
    required this.badge,
    required this.age,
    required this.color,
    required this.bullets,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge,
                  style: AppTypography.labelLarge.copyWith(color: color),
                ),
              ),
              Text(
                age,
                style: AppTypography.labelMedium.copyWith(color: c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...bullets.map((b) => _BulletLine(text: b)),
        ],
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  final String text;

  const _BulletLine({required this.text});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: c.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactBadge extends StatelessWidget {
  final String label;
  final String value;

  const _FactBadge({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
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
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.titleSmall.copyWith(color: c.primary),
          ),
        ],
      ),
    );
  }
}

/// Wektorowa tablica wyróżniająca pojazdy wolnobieżne i ciągniki rolnicze
/// (trójkąt równoboczny ze ściętymi wierzchołkami: czerwone obrzeże + pomarańczowe wnętrze).
class _SlowVehicleTrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Zewnętrzny sześciokąt będący trójkątem ze ściętymi wierzchołkami.
    final Path outer = Path()
      ..moveTo(w * 0.44, h * 0.06)
      ..lineTo(w * 0.56, h * 0.06)
      ..lineTo(w * 0.96, h * 0.78)
      ..lineTo(w * 0.89, h * 0.92)
      ..lineTo(w * 0.11, h * 0.92)
      ..lineTo(w * 0.04, h * 0.78)
      ..close();

    final Paint borderPaint = Paint()
      ..color = const Color(0xFFD40000)
      ..style = PaintingStyle.fill;
    canvas.drawPath(outer, borderPaint);

    // Wewnętrzne pomarańczowe pole fluorescencyjne.
    final Path inner = Path()
      ..moveTo(w * 0.46, h * 0.22)
      ..lineTo(w * 0.54, h * 0.22)
      ..lineTo(w * 0.82, h * 0.74)
      ..lineTo(w * 0.78, h * 0.80)
      ..lineTo(w * 0.22, h * 0.80)
      ..lineTo(w * 0.18, h * 0.74)
      ..close();

    final Paint innerPaint = Paint()
      ..color = const Color(0xFFFF6D00)
      ..style = PaintingStyle.fill;
    canvas.drawPath(inner, innerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
