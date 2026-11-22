import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';

/// Zakładki główne modułu specjalistycznego Kat. A / A1 / A2 / AM.
enum MotorcycleModuleSection {
  categories(
    id: 'categories',
    shortLabel: '1. Kategorie',
    title: 'Uprawnienia AM, A1, A2, A',
    icon: Icons.badge_outlined,
  ),
  inspection(
    id: 'inspection',
    shortLabel: '2. Obsługa WORD',
    title: 'Kontrola i 5 m do tyłu',
    icon: Icons.build_circle_outlined,
  ),
  maneuvers(
    id: 'maneuvers',
    shortLabel: '3. Plac manewrowy',
    title: 'Zadania na placu WORD',
    icon: Icons.alt_route_rounded,
  ),
  physics(
    id: 'physics',
    shortLabel: '4. Fizyka jazdy',
    title: 'Przeciwskręt i hamowanie',
    icon: Icons.science_outlined,
  );

  final String id;
  final String shortLabel;
  final String title;
  final IconData icon;

  const MotorcycleModuleSection({
    required this.id,
    required this.shortLabel,
    required this.title,
    required this.icon,
  });
}

/// Zadania na placu manewrowym WORD dla kategorii motocyklowych.
enum MotorcycleWordManeuver {
  slowSlalom(
    id: 'slow_slalom',
    title: 'Slalom wolny („Ósemka” + bramki)',
    badge: 'Zadanie 2',
    speedRule: 'Niska prędkość, płynna jazda bez podparcia nogą',
    gearRule: '1. bieg + półsprzęgło i tylny hamulec',
    description:
        'Przejazd po torze w kształcie ósemki w wyznaczonym prostokącie '
        '(5-krotne powtórzenie) oraz przejazd przez bramki i slalom wolny między pachołkami.',
    keyTips: [
      'Patrz daleko w kierunek wyjścia z zakrętu, nigdy pod przednie koło.',
      'Stabilizuj motocykl lekkim przytrzymaniem tylnego hamulca nożnego i stałym gazem.',
      'Podparcie nogą, potrącenie pachołka lub najechanie na linię kończy próbę negatywnie.',
    ],
  ),
  fastSlalom(
    id: 'fast_slalom',
    title: 'Slalom szybki (min. 30 km/h)',
    badge: 'Zadanie 3',
    speedRule: 'Średnia prędkość przejazdu min. 30 km/h',
    gearRule: 'Obowiązkowo na 2. lub 3. biegu!',
    description:
        'Dynamiczny slalom między 5 pachołkami ze średnią prędkością co najmniej '
        '30 km/h, wykonany obowiązkowo na 2. lub 3. biegu.',
    keyTips: [
      'Przejazd na 1. biegu lub poniżej średniej 30 km/h oznacza niezaliczenie próby.',
      'Wykorzystuj lekki przeciwskręt i pracę bioder, utrzymując płynny napęd.',
      'Rozpędź motocykl i wrzuć 2. bieg jeszcze przed wjazdem w bramkę pomiarową.',
    ],
  ),
  obstacleAvoidance(
    id: 'obstacle',
    title: 'Ominięcie przeszkody (min. 50 km/h)',
    badge: 'Zadanie 4',
    speedRule: 'Prędkość najazdowa w bramce min. 50 km/h',
    gearRule: '3. lub 4. bieg, szybki przeciwskręt',
    description:
        'Rozpędzenie motocykla do min. 50 km/h, ominięcie przeszkody z wyznaczonej '
        'strony bez hamowania w trakcie omijania i powrót na pas ruchu.',
    keyTips: [
      'Użyj zdecydowanego przeciwskrętu: pchnięcie prawej manetki pochyla motocykl w prawo.',
      'Nie zaciskaj przedniego hamulca w trakcie gwałtownego pochylenia motocykla.',
      'Skup wzrok na luce obok przeszkody, a nie na samej przeszkodzie.',
    ],
  ),
  hillAndEmergencyBraking(
    id: 'hill_braking',
    title: 'Ruszanie na wzniesieniu i hamowanie awaryjne',
    badge: 'Zadania 5 & 6',
    speedRule: 'Hamowanie awaryjne z prędkości min. 50 km/h',
    gearRule: 'Wzniesienie: tylny hamulec nożny • Awaryjne: 70–80% przód + 20–30% tył',
    description:
        'Płynne ruszenie pod górę bez stoczenia się powyżej 0,2 m oraz gwałtowne, '
        'kontrolowane zatrzymanie w wyznaczonym miejscu z prędkości min. 50 km/h.',
    keyTips: [
      'Na wzniesieniu trzymaj motocykl tylnym hamulcem nożnym — prawa ręka swobodnie operuje gazem.',
      'Podczas hamowania awaryjnego progresywnie dociążaj przód (70–80% siły) i wspomagaj tyłem (20–30%).',
      'Wciśnij sprzęgło tuż przed pełnym zatrzymaniem, aby silnik nie zgasł.',
    ],
  );

  final String id;
  final String title;
  final String badge;
  final String speedRule;
  final String gearRule;
  final String description;
  final List<String> keyTips;

  const MotorcycleWordManeuver({
    required this.id,
    required this.title,
    required this.badge,
    required this.speedRule,
    required this.gearRule,
    required this.description,
    required this.keyTips,
  });
}

/// Dane prawne kategorii motocyklowych w Polsce (stan prawny 2026).
@immutable
class MotorcycleCategorySpec {
  final String code;
  final int minAge;
  final String ageNote;
  final String maxCapacity;
  final String maxPower;
  final String powerToWeight;
  final String vehiclesAllowed;
  final String wordExamNote;

  const MotorcycleCategorySpec({
    required this.code,
    required this.minAge,
    required this.ageNote,
    required this.maxCapacity,
    required this.maxPower,
    required this.powerToWeight,
    required this.vehiclesAllowed,
    required this.wordExamNote,
  });
}

/// Element kontrolno-obsługowy motocykla na placu WORD.
@immutable
class MotorcycleInspectionItem {
  final String id;
  final String title;
  final String specValue;
  final String details;
  final bool isMotorcycleSpecific;

  const MotorcycleInspectionItem({
    required this.id,
    required this.title,
    required this.specValue,
    required this.details,
    required this.isMotorcycleSpecific,
  });
}

/// Katalog merytoryczny modułu motocyklowego zgodny z PoRD 2026.
class MotorcycleModuleCatalog {
  const MotorcycleModuleCatalog._();

  static const List<MotorcycleCategorySpec> categories = [
    MotorcycleCategorySpec(
      code: 'AM',
      minAge: 14,
      ageNote: 'od 14 lat (wymagana zgoda rodzica/opiekuna do 18 r.ż.)',
      maxCapacity: 'do 50 cm³ (spalinowy)',
      maxPower: 'do 4 kW (elektryczny)',
      powerToWeight: 'Prędkość maks. 45 km/h',
      vehiclesAllowed:
          'Motorower (2- lub 3-kołowy do 50 cm³ i 45 km/h) oraz czterokołowiec lekki (masa własna do 350 kg, Vmax 45 km/h).',
      wordExamNote:
          'Egzamin praktyczny odbywa się motorowerem; obowiązują zasady ruchu jak dla pojazdów silnikowych (zakaz jazdy po ścieżkach rowerowych!).',
    ),
    MotorcycleCategorySpec(
      code: 'A1',
      minAge: 16,
      ageNote: 'od 16 lat (zgoda rodzica do 18 r.ż.)',
      maxCapacity: 'do 125 cm³',
      maxPower: 'do 11 kW (15 KM)',
      powerToWeight: 'maks. 0,1 kW/kg',
      vehiclesAllowed:
          'Motocykl do 125 cm³, 11 kW i 0,1 kW/kg, motocykl trójkołowy o mocy do 15 kW oraz pojazdy z kat. AM.',
      wordExamNote:
          'Posiadacz kat. B od min. 3 lat może prowadzić w Polsce motocykle kat. A1 (125 cm³, 11 kW, 0,1 kW/kg), ale na kat. A1 potrzebny jest osobny egzamin na wyższe kategorie.',
    ),
    MotorcycleCategorySpec(
      code: 'A2',
      minAge: 18,
      ageNote: 'od 18 lat',
      maxCapacity: 'bez limitu cm³',
      maxPower: 'do 35 kW (47,6 KM)',
      powerToWeight: 'maks. 0,2 kW/kg',
      vehiclesAllowed:
          'Motocykl o mocy do 35 kW i 0,2 kW/kg, który NIE może powstać z motocykla o mocy ponad dwukrotnie większej (> 70 kW)! + trójkołowce do 15 kW + AM i A1.',
      wordExamNote:
          'Częsta pułapka WORD: motocykl fabrycznie 75 kW zdławiony do 35 kW NIE spełnia wymogów kat. A2 (ponad 2× większa moc bazowa).',
    ),
    MotorcycleCategorySpec(
      code: 'A',
      minAge: 24,
      ageNote: 'od 20 lat (z kat. A2 od min. 2 lat) lub od 24 lat bezpośrednio',
      maxCapacity: 'bez limitu cm³',
      maxPower: 'bez limitu kW',
      powerToWeight: 'bez limitu kW/kg',
      vehiclesAllowed:
          'Każdy motocykl, motocykl trójkołowy o mocy powyżej 15 kW (po ukończeniu 21 lat) oraz pojazdy z kat. AM, A1 i A2.',
      wordExamNote:
          'Ścieżka przyspieszona w wieku 20 lat wymaga posiadania dokumentu kat. A2 przez pełne 24 miesiące przed egzaminem.',
    ),
  ];

  static const List<MotorcycleInspectionItem> inspectionItems = [
    MotorcycleInspectionItem(
      id: 'chain',
      title: '1. Stan łańcucha napędowego (Dodatkowe względem Kat. B!)',
      specValue: 'Luz 20–30 mm',
      details:
          'Sprawdź zwis (luz) łańcucha w połowie odległości między zębatką przednią a tylną — '
          'prawidłowy luz wynosi zazwyczaj 20–30 mm (wg instrukcji pojazdu). Oceń czystość, '
          'nasmarowanie oraz stan zębów zębatki (brak ostrych „rekinich” zębów).',
      isMotorcycleSpecific: true,
    ),
    MotorcycleInspectionItem(
      id: 'walk_back',
      title: '2. Przemieszczenie motocykla o 5 m do tyłu i podpórka',
      specValue: '5 m do tyłu • wyłączony silnik',
      details:
          'Obowiązkowe zadanie na placu WORD: zejdź z motocykla z wyłączonym silnikiem, '
          'przetocz go bezpiecznie o 5 metrów do tyłu w wyznaczonym stanowisku bez utraty równowagi, '
          'a następnie stabilnie postaw go na podpórce (bocznej lub centralnej).',
      isMotorcycleSpecific: true,
    ),
    MotorcycleInspectionItem(
      id: 'fluids',
      title: '3. Płyny eksploatacyjne (olej, hamulcowy, chłodniczy)',
      specValue: 'Poziom MIN–MAX',
      details:
          'Sprawdź poziom oleju silnikowego (w okienku kontrolnym przy wyprostowanym motocyklu), '
          'poziom płynu hamulcowego w zbiorniczku przy prawej manetce oraz z tyłu, a także '
          'płyn chłodniczy w zbiorniku wyrównawczym (jeśli układ jest chłodzony cieczą).',
      isMotorcycleSpecific: false,
    ),
    MotorcycleInspectionItem(
      id: 'tires',
      title: '4. Ogumienie, koła i układ hamulcowy',
      specValue: 'Bieżnik min. 1,6 mm',
      details:
          'Oceń głębokość bieżnika obu opon (min. 1,6 mm wg PoRD), brak pęknięć, ciał obcych, '
          'wybrzuszeń oraz prawidłowe ciśnienie i brak luzów na klockach/tarczach.',
      isMotorcycleSpecific: false,
    ),
    MotorcycleInspectionItem(
      id: 'lights_gear',
      title: '5. Oświetlenie, sygnał dźwiękowy i strój ochronny WORD',
      specValue: 'Światła mijania 24h + strój',
      details:
          'Sprawdź światła pozycyjne, mijania (obowiązkowe przez całą dobę), drogowe, kierunkowskazy, '
          'światło STOP (osobno z klamki przedniej i dźwigni nożnej!) oraz sygnał dźwiękowy. '
          'Na egzamin wymagane: kask z atestem, obuwie za kostkę, długie spodnie, kurtka z długim rękawem i rękawice.',
      isMotorcycleSpecific: false,
    ),
  ];
}

/// Specjalistyczny Moduł Motocyklowy Kat. A / A1 / A2 / AM.
class OskMotorcycleSpecialistModuleScreen extends ConsumerStatefulWidget {
  /// Opcjonalny callback testowy lub nadpisanie startu treningu pytań Kat. A.
  final VoidCallback? onStartTraining;

  const OskMotorcycleSpecialistModuleScreen({
    super.key,
    this.onStartTraining,
  });

  @override
  ConsumerState<OskMotorcycleSpecialistModuleScreen> createState() =>
      _OskMotorcycleSpecialistModuleScreenState();
}

class _OskMotorcycleSpecialistModuleScreenState
    extends ConsumerState<OskMotorcycleSpecialistModuleScreen> {
  MotorcycleModuleSection _activeSection = MotorcycleModuleSection.categories;
  MotorcycleWordManeuver _selectedManeuver = MotorcycleWordManeuver.slowSlalom;

  // Kalkulator uprawnień w Sekcji 1
  double _candidateAge = 18;
  bool _hasA2ForTwoYears = false;
  double _baseBikePowerKw = 65;

  // Checklista obsługi WORD w Sekcji 2
  final Set<String> _checkedInspectionIds = <String>{};

  // Interaktywny symulator przeciwskrętu w Sekcji 4
  bool _counterSteerPushRight = true;
  double _frontBrakeShare = 75;

  bool _isLaunchingTraining = false;

  Duration _animDuration(bool reduceMotion) =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

  void _selectSection(MotorcycleModuleSection section) {
    if (_activeSection == section) return;
    HapticService.selectionClick();
    setState(() => _activeSection = section);
  }

  List<String> _eligibleCategories() {
    final age = _candidateAge.round();
    final result = <String>[];
    if (age >= 14) result.add('AM');
    if (age >= 16) result.add('A1');
    if (age >= 18) result.add('A2');
    if (age >= 24 || (age >= 20 && _hasA2ForTwoYears)) {
      result.add('A');
    }
    return result;
  }

  Future<void> _startCategoryASpecialistTraining() async {
    HapticService.mediumImpact();
    if (widget.onStartTraining != null) {
      widget.onStartTraining!();
      return;
    }
    if (_isLaunchingTraining) return;
    setState(() => _isLaunchingTraining = true);

    try {
      await QuestionRepository.instance.ensureInitialized();
      final allCategoryA =
          QuestionRepository.instance.getAllQuestionsForLicense('A');

      // Preferuj pytania specjalistyczne (A/B/C), z bezpiecznym fallbackiem.
      final specialistA = allCategoryA
          .where((q) => (q.answers['pl'] ?? const <String>[]).isNotEmpty)
          .toList(growable: false);
      final List<QuestionModel> chosen =
          specialistA.isNotEmpty ? specialistA : allCategoryA;

      if (!mounted) return;
      if (chosen.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Baza pytań Kat. A nie została jeszcze załadowana.',
            ),
          ),
        );
        return;
      }

      final ids = chosen.map((q) => q.id).toList(growable: false);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionScreen(
            kategoriaPrawaJazdy: LicenseCategory.a.index,
            index: List<int>.generate(ids.length, (i) => i),
            akutlanyIndexPyt: 0,
            indexKategorii: 0,
            questionIds: ids,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLaunchingTraining = false);
      }
    }
  }

  void _openAiInstructor() {
    HapticService.lightImpact();
    showAiInstructorSheet(
      context,
      questionContext: const AiQuestionContext(
        questionText:
            'Wyjaśnij zasady egzaminu na kategorię A / A1 / A2 / AM: różnice '
            'wieku i mocy, luz łańcucha 20–30 mm, przemieszczenie motocykla o 5 m '
            'do tyłu, slalom szybki min. 30 km/h na 2. lub 3. biegu, ominięcie '
            'przeszkody przy 50 km/h oraz technikę przeciwskrętu.',
        isYesNo: false,
        answerOptions: [
          'Pchnięcie prawej manetki pochyla motocykl w prawo; 70–80% przód + 20–30% tył.',
          'Luz łańcucha 20–30 mm; przemieszczenie 5 m do tyłu z wyłączonym silnikiem.',
          'Slalom szybki min. 30 km/h na 2. lub 3. biegu; ominięcie min. 50 km/h.',
        ],
        correctAnswer:
            'Pchnięcie prawej manetki pochyla motocykl w prawo; 70–80% siły '
            'hamowania to hamulec przedni.',
        thematicCategory: 'Kategoria A / A1 / A2 / AM — WORD 2026',
        explanationPl:
            'Pytania specjalistyczne Kat. A z bazy Ministerstwa Infrastruktury.',
        licenseCode: 'A',
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.digit1) {
      _selectSection(MotorcycleModuleSection.categories);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2) {
      _selectSection(MotorcycleModuleSection.inspection);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3) {
      _selectSection(MotorcycleModuleSection.maneuvers);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit4) {
      _selectSection(MotorcycleModuleSection.physics);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      final nextIndex =
          (_activeSection.index + 1) % MotorcycleModuleSection.values.length;
      _selectSection(MotorcycleModuleSection.values[nextIndex]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      final prevIndex =
          (_activeSection.index - 1 + MotorcycleModuleSection.values.length) %
              MotorcycleModuleSection.values.length;
      _selectSection(MotorcycleModuleSection.values[prevIndex]);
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
                    Icons.two_wheeler_rounded,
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
                        'Moduł Motocyklowy Kat. A / A1 / A2 / AM',
                        style: AppTypography.titleMedium.copyWith(
                          color: c.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'WORD 2026 • Plac manewrowy, obsługa i fizyka jazdy',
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
                  key: const Key('motorcycle_ai_instructor_button'),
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
                                _buildTrainingCtaCard(c),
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
            for (final section in MotorcycleModuleSection.values) ...[
              Semantics(
                button: true,
                selected: _activeSection == section,
                label: section.shortLabel,
                child: InkWell(
                  key: Key('motorcycle_tab_${section.id}'),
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
              const SizedBox(width: 10),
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
    switch (_activeSection) {
      case MotorcycleModuleSection.categories:
        return _buildCategoriesSection(c, isDesktop);
      case MotorcycleModuleSection.inspection:
        return _buildInspectionSection(c, animDur, isDesktop);
      case MotorcycleModuleSection.maneuvers:
        return _buildManeuversSection(c, animDur, isDesktop);
      case MotorcycleModuleSection.physics:
        return _buildPhysicsSection(c, animDur, isDesktop);
    }
  }

  // ---------------------------------------------------------------------------
  // SEKCJA 1: UPRAWNIENIA I KATEGORIE MOTOCYKLOWE W POLSCE
  // ---------------------------------------------------------------------------

  Widget _buildCategoriesSection(AppColorExtension c, bool isDesktop) {
    final eligible = _eligibleCategories();
    final isA2BaseLegal = _baseBikePowerKw <= 70;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          c,
          title: '1. Uprawnienia i kategorie motocyklowe w Polsce (AM, A1, A2, A)',
          subtitle:
              'Porównanie limitów wieku, pojemności, mocy (kW) i stosunku mocy do masy własnej.',
          signCodes: const ['B-4', 'A-30'],
        ),
        const SizedBox(height: 16),
        // Interaktywny kalkulator uprawnień
        Container(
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
                children: [
                  Icon(Icons.calculate_outlined, color: c.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Kalkulator uprawnień i limitu dławienia Kat. A2',
                      style: AppTypography.titleMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildAgeCalculatorControls(c, eligible)),
                    const SizedBox(width: 20),
                    Expanded(child: _buildA2ThrottleChecker(c, isA2BaseLegal)),
                  ],
                )
              else ...[
                _buildAgeCalculatorControls(c, eligible),
                const SizedBox(height: 16),
                _buildA2ThrottleChecker(c, isA2BaseLegal),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Tabela / siatka porównawcza 4 kategorii
        if (isDesktop)
          Column(
            children: [
              for (int i = 0; i < MotorcycleModuleCatalog.categories.length; i += 2) ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _buildCategoryCard(
                          c,
                          MotorcycleModuleCatalog.categories[i],
                          eligible.contains(
                            MotorcycleModuleCatalog.categories[i].code,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      if (i + 1 < MotorcycleModuleCatalog.categories.length)
                        Expanded(
                          child: _buildCategoryCard(
                            c,
                            MotorcycleModuleCatalog.categories[i + 1],
                            eligible.contains(
                              MotorcycleModuleCatalog.categories[i + 1].code,
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                    ],
                  ),
                ),
                if (i + 2 < MotorcycleModuleCatalog.categories.length)
                  const SizedBox(height: 16),
              ],
            ],
          )
        else
          Column(
            children: [
              for (final spec in MotorcycleModuleCatalog.categories) ...[
                _buildCategoryCard(
                  c,
                  spec,
                  eligible.contains(spec.code),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildAgeCalculatorControls(
    AppColorExtension c,
    List<String> eligible,
  ) {
    return Container(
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
            'Twój wiek: ${_candidateAge.round()} lat',
            style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
          ),
          Slider(
            key: const Key('motorcycle_age_slider'),
            value: _candidateAge,
            min: 14,
            max: 30,
            divisions: 16,
            label: '${_candidateAge.round()} lat',
            onChanged: (v) => setState(() => _candidateAge = v),
          ),
          Material(
            color: Colors.transparent,
            child: SwitchListTile.adaptive(
              key: const Key('motorcycle_a2_two_years_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Posiadam kat. A2 od co najmniej 2 lat',
                style: AppTypography.bodyMedium.copyWith(color: c.textPrimary),
              ),
              subtitle: Text(
                'Odblokowuje kat. A już od 20. roku życia',
                style: AppTypography.bodySmall.copyWith(color: c.textSecondary),
              ),
              value: _hasA2ForTwoYears,
              onChanged: (v) => setState(() => _hasA2ForTwoYears = v),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in ['AM', 'A1', 'A2', 'A'])
                Chip(
                  backgroundColor: eligible.contains(cat)
                      ? c.successSurface
                      : c.card,
                  side: BorderSide(
                    color: eligible.contains(cat) ? c.success : c.border,
                  ),
                  label: Text(
                    eligible.contains(cat)
                        ? '✓ Kat. $cat dostępna'
                        : 'Kat. $cat zablokowana',
                    style: AppTypography.labelMedium.copyWith(
                      color: eligible.contains(cat)
                          ? c.success
                          : c.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildA2ThrottleChecker(
    AppColorExtension c,
    bool isA2BaseLegal,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isA2BaseLegal ? c.successSurface : c.errorSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isA2BaseLegal ? c.success : c.error),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weryfikator dławienia motocykla pod Kat. A2 (35 kW)',
            style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Fabryczna moc motocykla przed zdławieniem: ${_baseBikePowerKw.round()} kW',
            style: AppTypography.bodyMedium.copyWith(color: c.textPrimary),
          ),
          Slider(
            key: const Key('motorcycle_a2_power_slider'),
            value: _baseBikePowerKw,
            min: 35,
            max: 110,
            divisions: 15,
            label: '${_baseBikePowerKw.round()} kW',
            onChanged: (v) => setState(() => _baseBikePowerKw = v),
          ),
          Row(
            children: [
              Icon(
                isA2BaseLegal ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: isA2BaseLegal ? c.success : c.error,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isA2BaseLegal
                      ? 'DOZWOLONE na A2: moc wyjściowa ≤ 70 kW (nie przekracza 2× limitu 35 kW).'
                      : 'ZABRONIONE na A2: motocykl nie może powstać z pojazdu o mocy ponad dwukrotnie większej (> 70 kW)!',
                  style: AppTypography.bodySmall.copyWith(
                    color: isA2BaseLegal ? c.success : c.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(
    AppColorExtension c,
    MotorcycleCategorySpec spec,
    bool isEligible,
  ) {
    return Container(
      key: Key('motorcycle_category_card_${spec.code}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isEligible ? c.primary.withValues(alpha: 0.45) : c.border,
          width: isEligible ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Kat. ${spec.code}',
                  style: AppTypography.titleSmall.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  spec.ageNote,
                  style: AppTypography.labelMedium.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _specPill(c, 'Pojemność: ${spec.maxCapacity}'),
              _specPill(c, 'Moc: ${spec.maxPower}'),
              _specPill(c, spec.powerToWeight),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            spec.vehiclesAllowed,
            style: AppTypography.bodyMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.warningSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.warning.withValues(alpha: 0.4)),
            ),
            child: Text(
              spec.wordExamNote,
              style: AppTypography.bodySmall.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _specPill(AppColorExtension c, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.border),
      ),
      child: Text(
        text,
        style: AppTypography.labelMedium.copyWith(color: c.textPrimary),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SEKCJA 2: CZYNNOŚCI KONTROLNO-OBSŁUGOWE NA PLACU WORD
  // ---------------------------------------------------------------------------

  Widget _buildInspectionSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    final total = MotorcycleModuleCatalog.inspectionItems.length;
    final checkedCount = _checkedInspectionIds.length;
    final progress = total == 0 ? 0.0 : checkedCount / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          c,
          title: '2. Czynności kontrolno-obsługowe motocykla na placu WORD',
          subtitle:
              'Dodatkowy obowiązkowy punkt względem Kat. B: stan łańcucha napędowego (20–30 mm) '
              'oraz przemieszczenie motocykla z wyłączonym silnikiem o 5 metrów do tyłu.',
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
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
                  Expanded(
                    child: Text(
                      'Checklista przedwyjazdowa WORD: $checkedCount / $total zaliczonych',
                      style: AppTypography.titleMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  if (checkedCount > 0)
                    TextButton(
                      onPressed: () =>
                          setState(() => _checkedInspectionIds.clear()),
                      child: const Text('Resetuj'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: c.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    checkedCount == total ? c.success : c.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final item in MotorcycleModuleCatalog.inspectionItems) ...[
          _buildInspectionItemCard(c, item, animDur),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildInspectionItemCard(
    AppColorExtension c,
    MotorcycleInspectionItem item,
    Duration animDur,
  ) {
    final checked = _checkedInspectionIds.contains(item.id);
    return InkWell(
      key: Key('motorcycle_inspection_${item.id}'),
      onTap: () {
        HapticService.selectionClick();
        setState(() {
          if (checked) {
            _checkedInspectionIds.remove(item.id);
          } else {
            _checkedInspectionIds.add(item.id);
          }
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: animDur,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: checked ? c.successSurface : c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: checked
                ? c.success
                : (item.isMotorcycleSpecific ? c.warning : c.border),
            width: item.isMotorcycleSpecific || checked ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: checked,
              onChanged: (_) {
                HapticService.selectionClick();
                setState(() {
                  if (checked) {
                    _checkedInspectionIds.remove(item.id);
                  } else {
                    _checkedInspectionIds.add(item.id);
                  }
                });
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.title,
                        style: AppTypography.titleSmall.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: item.isMotorcycleSpecific
                              ? c.warningSurface
                              : c.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.specValue,
                          style: AppTypography.labelSmall.copyWith(
                            color: item.isMotorcycleSpecific
                                ? c.warning
                                : c.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.details,
                    style: AppTypography.bodyMedium.copyWith(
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
  // SEKCJA 3: SCHEMATY ZADAŃ NA PLACU MANEWROWYM WORD
  // ---------------------------------------------------------------------------

  Widget _buildManeuversSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          c,
          title: '3. Schematy zadań na placu manewrowym WORD dla motocykli',
          subtitle:
              'Wybierz zadanie egzaminacyjne, aby zobaczyć schemat toru, wymagane biegi, '
              'minimalne prędkości i najczęstsze błędy przerywające egzamin.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final m in MotorcycleWordManeuver.values)
              ChoiceChip(
                key: Key('motorcycle_maneuver_chip_${m.id}'),
                selected: _selectedManeuver == m,
                onSelected: (_) {
                  HapticService.selectionClick();
                  setState(() => _selectedManeuver = m);
                },
                label: Text('${m.badge}: ${m.title}'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: _buildManeuverDiagramCard(c, _selectedManeuver),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 6,
                child: _buildManeuverDetailsCard(c, _selectedManeuver),
              ),
            ],
          )
        else ...[
          _buildManeuverDiagramCard(c, _selectedManeuver),
          const SizedBox(height: 14),
          _buildManeuverDetailsCard(c, _selectedManeuver),
        ],
      ],
    );
  }

  Widget _buildManeuverDiagramCard(
    AppColorExtension c,
    MotorcycleWordManeuver maneuver,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Schemat toru WORD — ${maneuver.badge}',
            style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 220,
              width: double.infinity,
              child: CustomPaint(
                painter: _MotorcycleManeuverDiagramPainter(
                  maneuver: maneuver,
                  accentColor: c.primary,
                  warningColor: c.warning,
                  successColor: c.success,
                  errorColor: c.error,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManeuverDetailsCard(
    AppColorExtension c,
    MotorcycleWordManeuver maneuver,
  ) {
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
          Text(
            maneuver.title,
            style: AppTypography.titleLarge.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _specPill(c, maneuver.speedRule),
              _specPill(c, maneuver.gearRule),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            maneuver.description,
            style: AppTypography.bodyMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 14),
          Text(
            'Wskazówki egzaminacyjne WORD:',
            style: AppTypography.titleSmall.copyWith(color: c.primary),
          ),
          const SizedBox(height: 8),
          for (final tip in maneuver.keyTips)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_outline_rounded,
                      size: 18, color: c.success),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tip,
                      style: AppTypography.bodyMedium.copyWith(
                        color: c.textSecondary,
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
  // SEKCJA 4: FIZYKA JAZDY MOTOCYKLEM Z PYTAŃ SPECJALISTYCZNYCH WORD
  // ---------------------------------------------------------------------------

  Widget _buildPhysicsSection(
    AppColorExtension c,
    Duration animDur,
    bool isDesktop,
  ) {
    final rearBrakeShare = 100 - _frontBrakeShare;
    final isRecommendedBrakeRatio =
        _frontBrakeShare >= 70 && _frontBrakeShare <= 80;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          c,
          title: '4. Fizyka jazdy motocyklem z pytań specjalistycznych WORD',
          subtitle:
              'Technika przeciwskrętu, rozkład siły hamowania (70–80% przód + 20–30% tył) '
              'oraz jazda w deszczu po białych pasach i szynach tramwajowych.',
          signCodes: const ['A-15', 'A-21', 'P-10'],
        ),
        const SizedBox(height: 16),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildCounterSteeringCard(c, animDur)),
              const SizedBox(width: 16),
              Expanded(
                child: _buildBrakingDistributionCard(
                  c,
                  rearBrakeShare,
                  isRecommendedBrakeRatio,
                ),
              ),
            ],
          )
        else ...[
          _buildCounterSteeringCard(c, animDur),
          const SizedBox(height: 14),
          _buildBrakingDistributionCard(
            c,
            rearBrakeShare,
            isRecommendedBrakeRatio,
          ),
        ],
        const SizedBox(height: 16),
        _buildRainAndTramTracksCard(c),
      ],
    );
  }

  Widget _buildCounterSteeringCard(AppColorExtension c, Duration animDur) {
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
            children: [
              Icon(Icons.turn_right_rounded, color: c.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Technika przeciwskrętu (Counter-steering)',
                  style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Powyżej ~25 km/h motocykl wchodzi w zakręt przez pochylenie: '
            'pchnięcie prawej manetki do przodu pochyla motocykl w prawo!',
            style: AppTypography.bodyMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('motorcycle_countersteer_left_btn'),
                  onPressed: () {
                    HapticService.selectionClick();
                    setState(() => _counterSteerPushRight = false);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    backgroundColor: !_counterSteerPushRight
                        ? c.primary.withValues(alpha: 0.14)
                        : Colors.transparent,
                  ),
                  child: const Text('Pchnij LEWĄ manetkę'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  key: const Key('motorcycle_countersteer_right_btn'),
                  onPressed: () {
                    HapticService.selectionClick();
                    setState(() => _counterSteerPushRight = true);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    backgroundColor: _counterSteerPushRight
                        ? c.primary.withValues(alpha: 0.14)
                        : Colors.transparent,
                  ),
                  child: const Text('Pchnij PRAWĄ manetkę'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedContainer(
            duration: animDur,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  _counterSteerPushRight
                      ? Icons.turn_right_rounded
                      : Icons.turn_left_rounded,
                  color: c.primary,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _counterSteerPushRight
                        ? 'Wynik: Pchnięcie prawej manetki → przednie koło lekko w lewo → motocykl pochyla się i skręca W PRAWO!'
                        : 'Wynik: Pchnięcie lewej manetki → przednie koło lekko w prawo → motocykl pochyla się i skręca W LEWO!',
                    style: AppTypography.bodyMedium.copyWith(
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
    );
  }

  Widget _buildBrakingDistributionCard(
    AppColorExtension c,
    double rearBrakeShare,
    bool isRecommendedBrakeRatio,
  ) {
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
            children: [
              Icon(Icons.speed_rounded, color: c.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Rozkład siły hamowania na suchym asfalcie',
                  style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Przód: ${_frontBrakeShare.round()}%  |  Tył: ${rearBrakeShare.round()}%',
            style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
          ),
          Slider(
            key: const Key('motorcycle_brake_ratio_slider'),
            value: _frontBrakeShare,
            min: 20,
            max: 95,
            divisions: 15,
            label: '${_frontBrakeShare.round()}% przód',
            onChanged: (v) => setState(() => _frontBrakeShare = v),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:
                  isRecommendedBrakeRatio ? c.successSurface : c.warningSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isRecommendedBrakeRatio ? c.success : c.warning,
              ),
            ),
            child: Text(
              isRecommendedBrakeRatio
                  ? '✓ Optymalny rozkład WORD: 70–80% hamulec przedni + 20–30% hamulec tylny. '
                      'Dociążenie przedniego koła daje mu największą przyczepność.'
                  : 'Uwaga: Wzorcowy rozkład hamowania na suchej nawierzchni to 70–80% przód i 20–30% tył.',
              style: AppTypography.bodySmall.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRainAndTramTracksCard(AppColorExtension c) {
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
          Text(
            'Jazda w deszczu, po białych pasach i szynach tramwajowych',
            style: AppTypography.titleMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 12),
          _physicsBullet(
            c,
            icon: Icons.water_drop_outlined,
            title: 'Białe pasy, przejścia (P-10) i studzienki w deszczu',
            text:
                'Farba znaków poziomych, metalowe pokrywy studzienek i asfaltowe łaty (lepik) '
                'tracą przyczepność w deszczu. Przejeżdżaj je przy wyprostowanym motocyklu bez gwałtownego gazu i hamowania.',
          ),
          const SizedBox(height: 10),
          _physicsBullet(
            c,
            icon: Icons.tram_rounded,
            title: 'Przejazd przez szyny tramwajowe',
            text:
                'Szyny pokonuj pod kątem jak najbardziej zbliżonym do prostego (90°). '
                'Wjazd pod ostrym kątem (szczególnie na mokro) grozi uślizgiem koła wzdłuż szyny.',
          ),
          const SizedBox(height: 10),
          _physicsBullet(
            c,
            icon: Icons.cloudy_snowing,
            title: 'Pierwsze minuty opadu deszczu',
            text:
                'Najbardziej ślisko jest tuż po rozpoczęciu deszczu — woda miesza się z pyłem, '
                'kurzem i resztkami oleju na jezdni, zanim ulewa zmyje nawierzchnię.',
          ),
        ],
      ),
    );
  }

  Widget _physicsBullet(
    AppColorExtension c, {
    required IconData icon,
    required String title,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: c.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.titleSmall.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: AppTypography.bodyMedium.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // WSPÓLNE NAGŁÓWKI I PRZYCISK CTA TRENINGU KAT. A
  // ---------------------------------------------------------------------------

  Widget _buildSectionHeader(
    AppColorExtension c, {
    required String title,
    required String subtitle,
    List<String> signCodes = const <String>[],
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.headlineSmall.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: AppTypography.bodyMedium.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (signCodes.isNotEmpty) ...[
            const SizedBox(width: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final code in signCodes)
                  RoadSignBadge(
                    code: code,
                    size: 46,
                    interactiveZoomOnTap: true,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrainingCtaCard(AppColorExtension c) {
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
            'Gotowy na pytania z oficjalnej bazy Ministerstwa?',
            style: AppTypography.titleLarge.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Przećwicz wyłącznie pytania specjalistyczne dla Kategorii A / A1 / A2 / AM '
            '(technika jazdy, przeciwskręt, limity mocy, obsługa i przewóz pasażera).',
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label:
                'Rozpocznij Trening Pytań Specjalistycznych Kat. A z bazy Ministerstwa',
            child: FilledButton(
              key: const Key('motorcycle_start_training_button'),
              onPressed: _isLaunchingTraining
                  ? null
                  : _startCategoryASpecialistTraining,
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                backgroundColor: Colors.white,
                foregroundColor: c.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isLaunchingTraining
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    )
                  : Text(
                      '🎯 Rozpocznij Trening Pytań Specjalistycznych Kat. A z bazy Ministerstwa',
                      textAlign: TextAlign.center,
                      style: AppTypography.titleSmall.copyWith(
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rysuje schemat 2D wybranego zadania placu manewrowego WORD dla motocykli.
class _MotorcycleManeuverDiagramPainter extends CustomPainter {
  final MotorcycleWordManeuver maneuver;
  final Color accentColor;
  final Color warningColor;
  final Color successColor;
  final Color errorColor;

  const _MotorcycleManeuverDiagramPainter({
    required this.maneuver,
    required this.accentColor,
    required this.warningColor,
    required this.successColor,
    required this.errorColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final pathPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final conePaint = Paint()..color = warningColor;

    switch (maneuver) {
      case MotorcycleWordManeuver.slowSlalom:
        final rect = Rect.fromLTWH(
          size.width * 0.12,
          size.height * 0.18,
          size.width * 0.76,
          size.height * 0.64,
        );
        canvas.drawRect(rect, linePaint);

        // Ósemka
        final leftCenter = Offset(size.width * 0.36, size.height * 0.5);
        final rightCenter = Offset(size.width * 0.64, size.height * 0.5);
        final r = math.min(size.width, size.height) * 0.20;
        canvas.drawCircle(leftCenter, r, pathPaint);
        canvas.drawCircle(rightCenter, r, pathPaint);
        canvas.drawCircle(leftCenter, 5, conePaint);
        canvas.drawCircle(rightCenter, 5, conePaint);
        break;

      case MotorcycleWordManeuver.fastSlalom:
        final p = Path()..moveTo(size.width * 0.08, size.height * 0.5);
        final coneXs = [0.24, 0.40, 0.56, 0.72, 0.86];
        for (int i = 0; i < coneXs.length; i++) {
          final cx = size.width * coneXs[i];
          final cy = size.height * 0.5;
          canvas.drawCircle(Offset(cx, cy), 6, conePaint);
          final yOffset = i.isEven ? -size.height * 0.22 : size.height * 0.22;
          p.quadraticBezierTo(
            cx - size.width * 0.06,
            cy + yOffset,
            cx + size.width * 0.06,
            cy,
          );
        }
        canvas.drawPath(p, pathPaint);
        break;

      case MotorcycleWordManeuver.obstacleAvoidance:
        final p = Path()
          ..moveTo(size.width * 0.08, size.height * 0.55)
          ..lineTo(size.width * 0.36, size.height * 0.55)
          ..quadraticBezierTo(
            size.width * 0.48,
            size.height * 0.20,
            size.width * 0.64,
            size.height * 0.25,
          )
          ..quadraticBezierTo(
            size.width * 0.78,
            size.height * 0.30,
            size.width * 0.92,
            size.height * 0.55,
          );
        canvas.drawPath(p, pathPaint);

        // Przeszkoda
        final obstaclePaint = Paint()..color = errorColor;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(size.width * 0.56, size.height * 0.55),
              width: size.width * 0.14,
              height: size.height * 0.14,
            ),
            const Radius.circular(6),
          ),
          obstaclePaint,
        );
        break;

      case MotorcycleWordManeuver.hillAndEmergencyBraking:
        // Rampa wzniesienia + strefa zatrzymania
        final ramp = Path()
          ..moveTo(size.width * 0.08, size.height * 0.78)
          ..lineTo(size.width * 0.48, size.height * 0.34)
          ..lineTo(size.width * 0.92, size.height * 0.34);
        canvas.drawPath(ramp, linePaint);

        final stopLine = Paint()
          ..color = successColor
          ..strokeWidth = 4;
        canvas.drawLine(
          Offset(size.width * 0.78, size.height * 0.22),
          Offset(size.width * 0.78, size.height * 0.46),
          stopLine,
        );
        canvas.drawCircle(
          Offset(size.width * 0.30, size.height * 0.54),
          7,
          pathPaint,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MotorcycleManeuverDiagramPainter oldDelegate) {
    return oldDelegate.maneuver != maneuver ||
        oldDelegate.accentColor != accentColor;
  }
}
