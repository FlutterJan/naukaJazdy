import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Tryb pracy adaptacyjnego planera nauki AI „Zdaję za X dni”.
enum OskDailyPlanMode {
  /// Spokojne tempo długoterminowe (>= 21 dni do egzaminu).
  longTerm,

  /// Zbalansowane tempo (8..20 dni do egzaminu).
  balanced,

  /// Przyspieszone tempo (4..7 dni do egzaminu).
  express,

  /// Tryb ratunkowy ostatnich 72 godzin (<= 3 dni do egzaminu).
  emergency72h,
}

/// Rodzaj konkretnego zadania wygenerowanego na dziś.
enum OskDailyTaskKind {
  lectureModule,
  weakPointsPractice,
  wordExamSimulation,
  topTrapsDrill,
  twinSignsDuel,
  mistakesCleanup,
}

/// Akcja nawigacyjna przypisana do przycisku uruchomienia zadania.
enum OskDailyTaskActionType {
  openModule,
  openThematicCategory,
  startWordExam,
  openTopTraps,
  openTwinSigns,
  openMistakesReview,
}

/// Pojedyncze zadanie w dziennym planie nauki kursanta.
@immutable
class OskDailyPlanTask {
  final String id;
  final int stepNumber;
  final OskDailyTaskKind kind;
  final OskDailyTaskActionType actionType;
  final String categoryLabelPl;
  final String titlePl;
  final String subtitlePl;
  final String ctaLabelPl;
  final int estimatedMinutes;
  final int? targetModuleNumber;
  final int? targetThematicCategoryIndex;
  final int? targetQuestionCount;

  const OskDailyPlanTask({
    required this.id,
    required this.stepNumber,
    required this.kind,
    required this.actionType,
    required this.categoryLabelPl,
    required this.titlePl,
    required this.subtitlePl,
    required this.ctaLabelPl,
    required this.estimatedMinutes,
    this.targetModuleNumber,
    this.targetThematicCategoryIndex,
    this.targetQuestionCount,
  });
}

/// Dane wejściowe dla algorytmu [OskAiAdaptiveStudyPlannerService].
@immutable
class OskStudyPlannerInput {
  final int daysUntilExam;
  final int completedModulesCount;
  final Set<int> passedModuleNumbers;
  final int unresolvedMistakesCount;
  final int topTrapsMasteredCount;
  final int totalTopTrapsCount;
  final int? weakestCategoryIndex;
  final String? weakestCategoryTitlePl;
  final List<OskModule>? curriculumModules;
  final DateTime? now;

  const OskStudyPlannerInput({
    required this.daysUntilExam,
    required this.completedModulesCount,
    this.passedModuleNumbers = const <int>{},
    this.unresolvedMistakesCount = 0,
    this.topTrapsMasteredCount = 0,
    this.totalTopTrapsCount = 100,
    this.weakestCategoryIndex,
    this.weakestCategoryTitlePl,
    this.curriculumModules,
    this.now,
  });
}

/// Wygenerowany dzienny plan nauki AI od dzisiaj aż do egzaminu WORD / OSK.
@immutable
class OskAdaptiveStudyPlan {
  final int daysUntilExam;
  final OskDailyPlanMode mode;
  final bool isEmergencyMode;
  final String headlinePl;
  final String summaryPl;
  final int totalEstimatedMinutes;
  final int completedModulesCount;
  final int remainingModulesCount;
  final int unresolvedMistakesCount;
  final int topTrapsMasteredCount;
  final int totalTopTrapsCount;
  final int recommendedModulesPerDay;
  final List<OskDailyPlanTask> tasks;
  final DateTime generatedAt;

  const OskAdaptiveStudyPlan({
    required this.daysUntilExam,
    required this.mode,
    required this.isEmergencyMode,
    required this.headlinePl,
    required this.summaryPl,
    required this.totalEstimatedMinutes,
    required this.completedModulesCount,
    required this.remainingModulesCount,
    required this.unresolvedMistakesCount,
    required this.topTrapsMasteredCount,
    required this.totalTopTrapsCount,
    required this.recommendedModulesPerDay,
    required this.tasks,
    required this.generatedAt,
  });
}

/// Adaptacyjny Planer Nauki AI „Zdaję za X dni”.
///
/// Rozpisuje osiągalną w 20–35 minut dzienną listę 3 konkretnych zadań
/// dopasowaną do liczby dni pozostałych do egzaminu, postępu 15 modułów
/// e-wykładów OSK, nierozwiązanych błędów w Centrum Powtórek oraz postępu
/// w Top 100 Pułapek WORD.
class OskAiAdaptiveStudyPlannerService {
  static const OskAiAdaptiveStudyPlannerService instance =
      OskAiAdaptiveStudyPlannerService();

  static const int totalModules = OskCourseCurriculumModel.totalModulesCount;
  static const int emergencyDaysThreshold = 3;

  static const List<String> thematicCategoryTitlesPl = <String>[
    'Znaki ostrzegawcze',
    'Znaki zakazu',
    'Znaki nakazu',
    'Znaki informacyjne',
    'Znaki poziome',
    'Sygnalizacja świetlna',
    'Sygnały dawane przez osoby uprawnione',
    'Pierwszeństwo przejazdu',
    'Prędkość i hamowanie',
    'Manewry na drodze',
    'Zatrzymanie i postój',
    'Zachowanie wobec pieszych i rowerzystów',
    'Włączanie się do ruchu',
    'Używanie świateł i sygnałów dźwiękowych',
    'Ruch na drogach specjalnych',
    'Technika kierowania i obsługa pojazdu',
    'Obowiązki kierowcy i dokumenty',
    'Bezpieczeństwo i wyposażenie pojazdu',
    'Wpływ stanu psychofizycznego na jazdę',
    'Postępowanie w razie wypadku',
    'Pierwsza pomoc',
    'Holowanie i awarie',
  ];

  const OskAiAdaptiveStudyPlannerService();

  /// Oblicza liczbę dni kalendarzowych pozostałych do [examDate].
  /// Gdy data nie jest ustawiona, zwraca domyślny horyzont 14 dni.
  static int computeDaysUntilExam(DateTime? examDate, {DateTime? now}) {
    if (examDate == null) return 14;
    final DateTime ref = now ?? DateTime.now();
    final DateTime today = DateTime(ref.year, ref.month, ref.day);
    final DateTime target = DateTime(examDate.year, examDate.month, examDate.day);
    final int diff = target.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }

  /// Generuje dzienny plan 3 zadań na podstawie aktualnych metryk kursanta.
  OskAdaptiveStudyPlan generateDailyPlan(OskStudyPlannerInput input) {
    final int daysLeft = input.daysUntilExam < 0 ? 0 : input.daysUntilExam;
    final int completedModules = input.completedModulesCount.clamp(0, totalModules);
    final int remainingModules = (totalModules - completedModules).clamp(0, totalModules);
    final int unresolvedMistakes =
        input.unresolvedMistakesCount < 0 ? 0 : input.unresolvedMistakesCount;
    final int totalTraps =
        input.totalTopTrapsCount <= 0 ? 100 : input.totalTopTrapsCount;
    final int trapsMastered = input.topTrapsMasteredCount.clamp(0, totalTraps);
    final DateTime generatedAt = input.now ?? DateTime.now();

    final List<OskModule> modules =
        input.curriculumModules ?? OskCourseCurriculumCatalog.allModules;

    if (daysLeft <= emergencyDaysThreshold) {
      return _buildEmergency72hPlan(
        daysLeft: daysLeft,
        completedModules: completedModules,
        remainingModules: remainingModules,
        unresolvedMistakes: unresolvedMistakes,
        trapsMastered: trapsMastered,
        totalTraps: totalTraps,
        generatedAt: generatedAt,
      );
    }

    final OskDailyPlanMode mode = daysLeft <= 7
        ? OskDailyPlanMode.express
        : (daysLeft <= 20 ? OskDailyPlanMode.balanced : OskDailyPlanMode.longTerm);

    final int recommendedModulesPerDay = remainingModules == 0
        ? 0
        : ((remainingModules / daysLeft).ceil()).clamp(1, 3);

    final OskModule nextModule = _resolveNextModule(
      modules: modules,
      completedModules: completedModules,
      passedModuleNumbers: input.passedModuleNumbers,
    );

    final int weakCategoryIdx = _resolveWeakCategoryIndex(
      explicitIndex: input.weakestCategoryIndex,
      nextModule: nextModule,
    );
    final String weakCategoryTitle = _resolveCategoryTitle(
      weakCategoryIdx,
      explicitTitle: input.weakestCategoryTitlePl,
    );

    final int lectureMinutes = switch (mode) {
      OskDailyPlanMode.longTerm => 10,
      OskDailyPlanMode.balanced => 12,
      OskDailyPlanMode.express => 13,
      OskDailyPlanMode.emergency72h => 10,
    };
    const int practiceMinutes = 10;
    final int examMinutes = mode == OskDailyPlanMode.longTerm ? 10 : 12;

    final OskDailyPlanTask task1 = remainingModules > 0
        ? OskDailyPlanTask(
            id: 'daily_lecture_mod_${nextModule.moduleNumber}',
            stepNumber: 1,
            kind: OskDailyTaskKind.lectureModule,
            actionType: OskDailyTaskActionType.openModule,
            categoryLabelPl: 'Wykład OSK',
            titlePl:
                'Przerób Moduł ${_twoDigits(nextModule.moduleNumber)}: ${nextModule.titlePl} (ok. $lectureMinutes min)',
            subtitlePl: recommendedModulesPerDay > 1
                ? 'Tempo przy $daysLeft dniach do egzaminu: $recommendedModulesPerDay moduły dziennie (${nextModule.slides.length} slajdów + test 80%).'
                : 'Pozostało $remainingModules modułów na $daysLeft dni — spokojne tempo 1 moduł dziennie.',
            ctaLabelPl: 'Otwórz Moduł ${_twoDigits(nextModule.moduleNumber)}',
            estimatedMinutes: lectureMinutes,
            targetModuleNumber: nextModule.moduleNumber,
          )
        : OskDailyPlanTask(
            id: 'daily_lecture_revision_${nextModule.moduleNumber}',
            stepNumber: 1,
            kind: OskDailyTaskKind.topTrapsDrill,
            actionType: OskDailyTaskActionType.openTopTraps,
            categoryLabelPl: 'Powtórka PoRD',
            titlePl:
                'Utrwal Top 100 Pułapek WORD — masz już 15/15 modułów (ok. $lectureMinutes min)',
            subtitlePl:
                'Wszystkie wykłady zaliczone ($trapsMastered/$totalTraps pułapek opanowanych). Skup się na pytaniach za 3 pkt.',
            ctaLabelPl: 'Ćwicz Pułapki',
            estimatedMinutes: lectureMinutes,
          );

    final int questionsBatch = mode == OskDailyPlanMode.express ? 25 : 20;
    final OskDailyPlanTask task2 = unresolvedMistakes >= 12
        ? OskDailyPlanTask(
            id: 'daily_weak_mistakes',
            stepNumber: 2,
            kind: OskDailyTaskKind.mistakesCleanup,
            actionType: OskDailyTaskActionType.openMistakesReview,
            categoryLabelPl: 'Trening Słabych Punktów',
            titlePl:
                'Wyczyść $unresolvedMistakes błędów w Centrum Powtórek i utrwal: $weakCategoryTitle',
            subtitlePl:
                'Zlikwiduj zaległe pomyłki przed egzaminem, aby podnieść pewność w pytaniach za 3 pkt.',
            ctaLabelPl: 'Wyczyść błędy',
            estimatedMinutes: practiceMinutes,
            targetQuestionCount: questionsBatch,
          )
        : OskDailyPlanTask(
            id: 'daily_weak_cat_$weakCategoryIdx',
            stepNumber: 2,
            kind: OskDailyTaskKind.weakPointsPractice,
            actionType: OskDailyTaskActionType.openThematicCategory,
            categoryLabelPl: 'Trening Słabych Punktów',
            titlePl:
                'Rozwiąż $questionsBatch pytań z działu: $weakCategoryTitle',
            subtitlePl: unresolvedMistakes > 0
                ? 'Masz $unresolvedMistakes aktywnych błędów — trening działowy domknie luki z dzisiejszego modułu.'
                : 'Świetna skuteczność (0 zaległych błędów). Utrwal kluczowe scenariusze z działu.',
            ctaLabelPl: 'Rozwiąż $questionsBatch pytań',
            estimatedMinutes: practiceMinutes,
            targetThematicCategoryIndex: weakCategoryIdx,
            targetQuestionCount: questionsBatch,
          );

    final OskDailyPlanTask task3 = OskDailyPlanTask(
      id: 'daily_word_simulation',
      stepNumber: 3,
      kind: OskDailyTaskKind.wordExamSimulation,
      actionType: OskDailyTaskActionType.startWordExam,
      categoryLabelPl: 'Weryfikacja WORD',
      titlePl:
          'Wykonaj 1 pełną symulację egzaminu WORD na min. 68/74 pkt',
      subtitlePl:
          '32 pytania w rygorze czasu państwowego (20 podstawowych + 12 specjalistycznych).',
      ctaLabelPl: 'Start symulacji',
      estimatedMinutes: examMinutes,
    );

    final List<OskDailyPlanTask> tasks = <OskDailyPlanTask>[task1, task2, task3];
    final int totalMinutes = tasks.fold<int>(
      0,
      (int sum, OskDailyPlanTask t) => sum + t.estimatedMinutes,
    );

    final String headlinePl = switch (mode) {
      OskDailyPlanMode.longTerm =>
        'Planer Nauki AI • Zdaję za $daysLeft dni (Spokojne tempo)',
      OskDailyPlanMode.balanced =>
        'Planer Nauki AI • Zdaję za $daysLeft dni (Optymalny rytm)',
      OskDailyPlanMode.express =>
        'Planer Nauki AI • Zdaję za $daysLeft dni (Tryb Ekspresowy)',
      OskDailyPlanMode.emergency72h =>
        '🚨 Tryb Ratunkowy Ostatnich 72 Godzin przed WORD',
    };

    final String summaryPl = remainingModules > 0
        ? 'Plan na dziś (~$totalMinutes min): ukończysz Moduł ${_twoDigits(nextModule.moduleNumber)}, przećwiczysz słabe punkty i sprawdzisz formę w symulacji WORD.'
        : 'Wszystkie 15 modułów zaliczone! Plan na dziś (~$totalMinutes min) szlifuje słabe punkty i gotowość do 68/74 pkt.';

    return OskAdaptiveStudyPlan(
      daysUntilExam: daysLeft,
      mode: mode,
      isEmergencyMode: false,
      headlinePl: headlinePl,
      summaryPl: summaryPl,
      totalEstimatedMinutes: totalMinutes,
      completedModulesCount: completedModules,
      remainingModulesCount: remainingModules,
      unresolvedMistakesCount: unresolvedMistakes,
      topTrapsMasteredCount: trapsMastered,
      totalTopTrapsCount: totalTraps,
      recommendedModulesPerDay: recommendedModulesPerDay,
      tasks: List<OskDailyPlanTask>.unmodifiable(tasks),
      generatedAt: generatedAt,
    );
  }

  OskAdaptiveStudyPlan _buildEmergency72hPlan({
    required int daysLeft,
    required int completedModules,
    required int remainingModules,
    required int unresolvedMistakes,
    required int trapsMastered,
    required int totalTraps,
    required DateTime generatedAt,
  }) {
    final int remainingTraps = (totalTraps - trapsMastered).clamp(0, totalTraps);

    final OskDailyPlanTask task1 = OskDailyPlanTask(
      id: 'emergency_top_traps',
      stepNumber: 1,
      kind: OskDailyTaskKind.topTrapsDrill,
      actionType: OskDailyTaskActionType.openTopTraps,
      categoryLabelPl: 'Top 100 Pułapek',
      titlePl: remainingTraps > 0
          ? 'Opanuj ${remainingTraps < 15 ? remainingTraps : 15} krytycznych pytań z Top 100 Pułapek WORD ($trapsMastered/$totalTraps)'
          : 'Powtórz 15 najtrudniejszych pytań z Top 100 Pułapek WORD (100/100)',
      subtitlePl:
          'Najczęstsze haczyki za 3 punkty, na których kursanci tracą punkty w WORD.',
      ctaLabelPl: 'Otwórz Top 100 Pułapek',
      estimatedMinutes: 10,
      targetQuestionCount: 15,
    );

    const OskDailyPlanTask task2 = OskDailyPlanTask(
      id: 'emergency_twin_signs',
      stepNumber: 2,
      kind: OskDailyTaskKind.twinSignsDuel,
      actionType: OskDailyTaskActionType.openTwinSigns,
      categoryLabelPl: 'Bliźniacze Znaki',
      titlePl:
          'Rozegraj pojedynek Bliźniaczych Znaków (25 par mylonych w WORD)',
      subtitlePl:
          'Szybki trening rozróżniania znaków A-7/D-1, B-35/B-36, D-40/D-42 pod presją 8 s.',
      ctaLabelPl: 'Trenuj Bliźniacze Znaki',
      estimatedMinutes: 8,
    );

    final OskDailyPlanTask task3 = OskDailyPlanTask(
      id: 'emergency_mistakes_cleanup',
      stepNumber: 3,
      kind: OskDailyTaskKind.mistakesCleanup,
      actionType: OskDailyTaskActionType.openMistakesReview,
      categoryLabelPl: 'Czyszczenie Błędów',
      titlePl: unresolvedMistakes > 0
          ? 'Wyczyść $unresolvedMistakes własnych błędów w Centrum Powtórek do zera'
          : 'Szybka weryfikacja bezbłędności w Centrum Powtórek (0 zaległych błędów)',
      subtitlePl: unresolvedMistakes > 0
          ? 'Powtórz dokładnie te pytania, w których wcześniej się pomyliłeś.'
          : 'Utrzymaj czyste konto błędów i powtórz zapisane pytania przed egzaminem.',
      ctaLabelPl: 'Centrum Powtórek',
      estimatedMinutes: unresolvedMistakes > 0 ? 12 : 8,
    );

    final List<OskDailyPlanTask> tasks = <OskDailyPlanTask>[task1, task2, task3];
    final int totalMinutes = tasks.fold<int>(
      0,
      (int sum, OskDailyPlanTask t) => sum + t.estimatedMinutes,
    );

    final String timeLabel = daysLeft == 0
        ? 'Egzamin już dziś!'
        : (daysLeft == 1 ? 'Został 1 dzień (24h)' : 'Zostały $daysLeft dni');

    return OskAdaptiveStudyPlan(
      daysUntilExam: daysLeft,
      mode: OskDailyPlanMode.emergency72h,
      isEmergencyMode: true,
      headlinePl: '🚨 Tryb Ratunkowy Ostatnich 72 Godzin przed WORD',
      summaryPl:
          '$timeLabel. Pomijamy długie wykłady — 100% skupienia (~$totalMinutes min) na Top 100 Pułapek, Bliźniaczych Znakach i wyczyszczeniu Twoich błędów.',
      totalEstimatedMinutes: totalMinutes,
      completedModulesCount: completedModules,
      remainingModulesCount: remainingModules,
      unresolvedMistakesCount: unresolvedMistakes,
      topTrapsMasteredCount: trapsMastered,
      totalTopTrapsCount: totalTraps,
      recommendedModulesPerDay: 0,
      tasks: List<OskDailyPlanTask>.unmodifiable(tasks),
      generatedAt: generatedAt,
    );
  }

  OskModule _resolveNextModule({
    required List<OskModule> modules,
    required int completedModules,
    required Set<int> passedModuleNumbers,
  }) {
    if (modules.isEmpty) {
      return const OskModule(
        moduleNumber: 1,
        id: 'mod_01',
        titlePl: 'Zasady ogólne ruchu drogowego',
        subtitlePl: 'Podstawy PoRD 2026',
        legalHoursCount: 2,
        relatedThematicCategoryIndices: <int>[7],
      );
    }

    if (passedModuleNumbers.isNotEmpty) {
      for (final OskModule module in modules) {
        if (!passedModuleNumbers.contains(module.moduleNumber)) {
          return module;
        }
      }
      return modules.last;
    }

    final int targetNumber = (completedModules + 1).clamp(1, modules.length);
    for (final OskModule module in modules) {
      if (module.moduleNumber == targetNumber) {
        return module;
      }
    }
    return modules.first;
  }

  int _resolveWeakCategoryIndex({
    required int? explicitIndex,
    required OskModule nextModule,
  }) {
    if (explicitIndex != null &&
        explicitIndex >= 0 &&
        explicitIndex < thematicCategoryTitlesPl.length) {
      return explicitIndex;
    }
    if (nextModule.relatedThematicCategoryIndices.isNotEmpty) {
      final int first = nextModule.relatedThematicCategoryIndices.first;
      if (first >= 0 && first < thematicCategoryTitlesPl.length) {
        return first;
      }
    }
    return 7; // Pierwszeństwo przejazdu (najwyższa waga egzaminacyjna WORD)
  }

  String _resolveCategoryTitle(int index, {String? explicitTitle}) {
    if (explicitTitle != null && explicitTitle.trim().isNotEmpty) {
      return explicitTitle.trim();
    }
    if (index >= 0 && index < thematicCategoryTitlesPl.length) {
      return thematicCategoryTitlesPl[index];
    }
    return 'Pierwszeństwo przejazdu';
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
